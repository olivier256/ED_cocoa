/*
 * ED pour macOS : la fenetre d'un document.
 *
 * Le texte vient du document (son NSTextStorage) ; la fenetre lui
 * accroche sa mise en page (TextKit 1, non contigue pour les gros
 * fichiers) et sa vue. Annulation, presse-papiers et boite Rechercher
 * sont ceux de macOS ; l'annulation passe par le document, qui sait
 * ainsi quand le texte est modifie.
 */
#import "EDWindowController.h"
#import "EDDocument.h"
#import "EDDocumentController.h"
#import "EDStatusBar.h"
#import "EDFrameView.h"
#import "EDLines.h"
#import "EDPixels.h"
#import "EDStyle.h"

#define ED_SIZEKEY     @"EDTaille"      /* preferences : 0 normale, 1 double */
#define ED_FRAMEKEY    @"EDFenetre"     /* position de la fenetre */
#define ED_MSG_SECS    4.0              /* duree d'un message d'information */
#define ED_COUNT_DELAY 0.15             /* compte des mots apres la frappe */

static const CGFloat ed_sizes[] = { 16, 32 };       /* x1, x2 : pixels VGA entiers */
#define ED_NSIZES ((int)(sizeof ed_sizes / sizeof ed_sizes[0]))

/*
 * Vue de texte dessinee au pixel pres, sans lissage, avec le curseur
 * d'EDIT : un souligne de deux lignes de pixels (lignes 13 et 14 de la
 * case de 16), de la couleur du texte, qui clignote comme le curseur
 * materiel VGA (bascule tous les 16 balayages a 70 Hz). Le trait vertical
 * de macOS est masque. Le curseur se cache quand il y a une selection ou
 * que la fenetre n'est pas au premier plan.
 */
#define BLINK_SECS (16.0 / 70.0)
#define CUR_TOP    13                   /* lignes de pixels, sur 16 */
#define CUR_LINES  2

@interface EDTextView : NSTextView
@property (nonatomic) CGFloat cellW;
@end

@implementation EDTextView {
    NSTimer *blink;
    BOOL     blinkOn;
    NSRect   lastCursor;
}

/* Pas de trait vertical de macOS */
- (BOOL)shouldDrawInsertionPoint
{
    return NO;
}

- (void)drawInsertionPointInRect:(NSRect)r color:(NSColor *)c turnedOn:(BOOL)on
{
}

/* Case du caractere sous le curseur, dans les coordonnees de la vue */
- (NSRect)cursorCell
{
    NSLayoutManager *lm = self.layoutManager;
    NSTextContainer *tc = self.textContainer;
    NSString *s = self.string;
    NSUInteger loc = self.selectedRange.location, len = s.length, gi;
    NSRect lf, r;
    NSPoint o = self.textContainerOrigin;
    CGFloat cw = self.cellW > 0 ? self.cellW : 8;

    if (!lm || !tc) return NSZeroRect;
    if (loc < len) {
        gi = [lm glyphIndexForCharacterAtIndex:loc];
        lf = [lm lineFragmentRectForGlyphAtIndex:gi effectiveRange:NULL];
        r = NSMakeRect(lf.origin.x + [lm locationForGlyphAtIndex:gi].x,
                       lf.origin.y, cw, lf.size.height);
    } else if (len == 0 || [s characterAtIndex:len - 1] == '\n') {
        [lm ensureLayoutForCharacterRange:NSMakeRange(len, 0)];
        lf = lm.extraLineFragmentRect;
        if (NSIsEmptyRect(lf)) {
            CGFloat h = ceil([lm defaultLineHeightForFont:self.font]);
            lf = NSMakeRect(0, len ? [lm usedRectForTextContainer:tc].size.height : 0, cw, h);
        }
        r = NSMakeRect(lf.origin.x, lf.origin.y, cw, lf.size.height);
    } else {
        gi = [lm glyphIndexForCharacterAtIndex:len - 1];
        lf = [lm lineFragmentRectForGlyphAtIndex:gi effectiveRange:NULL];
        r = NSMakeRect(lf.origin.x + [lm locationForGlyphAtIndex:gi].x + cw,
                       lf.origin.y, cw, lf.size.height);
    }
    return NSOffsetRect(r, o.x, o.y);
}

/* Le souligne, dans la case (vue retournee : y vers le bas) */
- (NSRect)cursorRect
{
    NSRect c = [self cursorCell];
    CGFloat px = c.size.height / 16;    /* un pixel VGA */

    return NSMakeRect(c.origin.x, c.origin.y + CUR_TOP * px, c.size.width, CUR_LINES * px);
}

- (BOOL)cursorVisible
{
    return blinkOn && self.selectedRange.length == 0 &&
           self.window.isKeyWindow && self.window.firstResponder == self;
}

- (void)refreshCursor
{
    NSRect r = [self cursorRect];

    if (!NSEqualRects(r, lastCursor))
        [self setNeedsDisplayInRect:lastCursor avoidAdditionalLayout:YES];
    [self setNeedsDisplayInRect:r avoidAdditionalLayout:YES];
    lastCursor = r;
}

- (void)viewDidMoveToWindow
{
    __weak EDTextView *me = self;

    [super viewDidMoveToWindow];
    [blink invalidate];
    blink = nil;
    if (!self.window) return;
    blinkOn = YES;
    blink = [NSTimer timerWithTimeInterval:BLINK_SECS repeats:YES block:^(NSTimer *t) {
        EDTextView *v = me;
        if (!v) { [t invalidate]; return; }
        v->blinkOn = !v->blinkOn;
        [v refreshCursor];
    }];
    [[NSRunLoop currentRunLoop] addTimer:blink forMode:NSRunLoopCommonModes];
}

- (void)setSelectedRanges:(NSArray<NSValue *> *)ranges affinity:(NSSelectionAffinity)a
           stillSelecting:(BOOL)still
{
    [super setSelectedRanges:ranges affinity:a stillSelecting:still];
    [self refreshCursor];
}

- (void)didChangeText
{
    [super didChangeText];
    [self refreshCursor];
}

- (BOOL)becomeFirstResponder
{
    BOOL ok = [super becomeFirstResponder];
    [self refreshCursor];
    return ok;
}

- (BOOL)resignFirstResponder
{
    BOOL ok = [super resignFirstResponder];
    [self refreshCursor];
    return ok;
}

- (void)drawRect:(NSRect)r
{
    NSRect c;

    ed_pixels();
    [super drawRect:r];
    if (![self cursorVisible]) return;
    c = [self cursorRect];
    if (!NSIntersectsRect(c, r)) return;
    [self.textColor ?: C_GRAY setFill];
    NSRectFill(c);
}

@end

@implementation EDWindowController {
    NSWindow        *win;
    NSScrollView    *scroll;
    EDTextView      *text;
    NSLayoutManager *layout;
    NSTextContainer *container;
    EDStatusBar     *status;
    EDFrameView     *frame;             /* contenu de la fenetre : cadre facon DOS */

    NSFont          *font;
    CGFloat          cellW, cellH;      /* taille d'un caractere a l'ecran */
    int              sizeIdx;

    NSUInteger       cacheLoc, cacheLine;   /* ligne connue d'une position */
    NSString        *countInfo;         /* "1 203 mots" ou la selection */
    BOOL             menuHelp;          /* la barre montre l'aide d'un menu */
}

+ (EDWindowController *)current
{
    id wc = NSApp.mainWindow.windowController;
    return [wc isKindOfClass:[EDWindowController class]] ? wc : nil;
}

- (NSTextStorage *)store
{
    return ((EDDocument *)self.document).storage;
}

/* ------------------------------------------------------------------ */
/* Construction                                                        */
/* ------------------------------------------------------------------ */

- (instancetype)init
{
    NSInteger s;

    self = [super initWithWindow:nil];
    if (!self) return nil;

    layout = [[NSLayoutManager alloc] init];
    layout.allowsNonContiguousLayout = YES;
    layout.usesFontLeading = NO;
    container = [[NSTextContainer alloc] initWithSize:NSMakeSize(640, CGFLOAT_MAX)];
    container.widthTracksTextView  = NO;
    container.heightTracksTextView = NO;
    container.lineFragmentPadding  = 0;
    [layout addTextContainer:container];

    text = [[EDTextView alloc] initWithFrame:NSMakeRect(0, 0, 640, 400)
                               textContainer:container];
    text.delegate = self;
    text.richText = NO;
    text.importsGraphics = NO;
    text.usesFontPanel = NO;
    text.usesRuler = NO;
    text.allowsUndo = YES;
    text.usesFindBar = NO;
    text.usesFindPanel = YES;           /* boite de dialogue, pas la barre */
    text.allowsDocumentBackgroundColorChange = NO;
    text.smartInsertDeleteEnabled = NO;
    text.automaticQuoteSubstitutionEnabled = NO;
    text.automaticDashSubstitutionEnabled = NO;
    text.automaticTextReplacementEnabled = NO;
    text.automaticSpellingCorrectionEnabled = NO;
    text.automaticLinkDetectionEnabled = NO;
    text.automaticDataDetectionEnabled = NO;
    text.automaticTextCompletionEnabled = NO;
    text.continuousSpellCheckingEnabled = NO;
    text.grammarCheckingEnabled = NO;
    if (@available(macOS 14.0, *))
        text.inlinePredictionType = NSTextInputTraitTypeNo;
    if (@available(macOS 15.0, *))
        text.writingToolsBehavior = NSWritingToolsBehaviorNone;

    text.drawsBackground = YES;
    text.backgroundColor = C_BLUE;
    text.textColor = C_GRAY;
    text.insertionPointColor = [NSColor clearColor];   /* curseur d'EDIT dessine a part */
    text.selectedTextAttributes = @{
        NSBackgroundColorAttributeName: C_GRAY,         /* bleu sur gris */
        NSForegroundColorAttributeName: C_BLUE };
    text.verticallyResizable = YES;
    text.horizontallyResizable = NO;
    text.autoresizingMask = NSViewWidthSizable;

    scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 640, 400)];
    scroll.hasVerticalScroller = NO;    /* remplacee par celle du cadre */
    scroll.hasHorizontalScroller = NO;
    scroll.borderType = NSNoBorder;
    scroll.drawsBackground = YES;
    scroll.backgroundColor = C_BLUE;
    scroll.verticalScrollElasticity = NSScrollElasticityNone;
    scroll.documentView = text;

    status = [[EDStatusBar alloc] initWithFrame:NSMakeRect(0, 0, 640, 16)];

    frame = [[EDFrameView alloc] initWithFrame:NSMakeRect(0, 0, 656, 448)];
    frame.cols = ED_COLS;
    frame.scroll = scroll;
    frame.status = status;
    [frame addSubview:scroll];
    [frame addSubview:status];

    win = [[NSWindow alloc]
           initWithContentRect:NSMakeRect(0, 0, 656, 448)
                     styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                               NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable
                       backing:NSBackingStoreBuffered
                         defer:YES];
    win.tabbingMode = NSWindowTabbingModeDisallowed;
    win.collectionBehavior = NSWindowCollectionBehaviorFullScreenNone;
    win.backgroundColor = C_BLUE;
    win.contentView = frame;
    win.delegate = self;
    self.window = win;
    self.shouldCascadeWindows = NO;

    s = [[NSUserDefaults standardUserDefaults] integerForKey:ED_SIZEKEY];
    sizeIdx = (s >= 0 && s < ED_NSIZES) ? (int)s : 0;
    [self applyFont:ED_ROWS];
    [win center];
    [win setFrameUsingName:ED_FRAMEKEY];    /* la place d'avant */
    [self applyFont:[self visibleRows]];    /* recale sur la grille */
    [win setFrameAutosaveName:ED_FRAMEKEY];

    return self;
}

/* Le document arrive (ou s'en va) : on accroche la mise en page a son texte */
- (void)setDocument:(id)d
{
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];

    if (layout.textStorage) {
        [nc removeObserver:self name:NSTextStorageDidProcessEditingNotification
                    object:layout.textStorage];
        [layout.textStorage removeLayoutManager:layout];
    }
    [super setDocument:d];
    if (!d) return;

    [self.store addLayoutManager:layout];
    [nc addObserver:self selector:@selector(storageEdited:)
               name:NSTextStorageDidProcessEditingNotification object:self.store];
    [self applyAttributes];
    cacheLoc = 0;
    cacheLine = 1;
    text.selectedRange = NSMakeRange(0, 0);
    [win makeFirstResponder:text];
    [self updateCount];
    [self updatePosition];
    if (((EDDocument *)d).loadNote)
        [self flash:((EDDocument *)d).loadNote warning:NO];
    else
        [self restoreMessage];
}

/* Fenetre fermee par l'utilisateur : ED s'arrete, comme sous DOS */
- (void)windowWillClose:(NSNotification *)n
{
    EDDocumentController *dc =
        (EDDocumentController *)[NSDocumentController sharedDocumentController];

    if ([dc isKindOfClass:[EDDocumentController class]] && dc.replacing) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (dc.documents.count == 0 && !dc.replacing)
            [NSApp terminate:nil];
    });
}

/* L'annulation est celle du document : il sait ainsi quand le texte est modifie */
- (NSUndoManager *)windowWillReturnUndoManager:(NSWindow *)w
{
    return [self.document undoManager];
}

/* Le nom du document va aussi dans le trait du haut du cadre */
- (NSString *)windowTitleForDocumentDisplayName:(NSString *)name
{
    frame.title = name;
    return name;
}

/* ------------------------------------------------------------------ */
/* Police et geometrie                                                 */
/* ------------------------------------------------------------------ */

- (NSDictionary *)textAttributes
{
    NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];

    ps.minimumLineHeight = cellH;       /* grille fixe, comme en mode texte */
    ps.maximumLineHeight = cellH;
    ps.lineBreakMode = NSLineBreakByWordWrapping;
    ps.tabStops = @[];
    ps.defaultTabInterval = 8 * cellW;
    return @{ NSFontAttributeName: font,
              NSForegroundColorAttributeName: C_GRAY,
              NSParagraphStyleAttributeName: ps };
}

/* Police et couleurs sur tout le texte (aussi apres un "Revenir a") */
- (void)applyAttributes
{
    NSDictionary *attrs = [self textAttributes];
    NSTextStorage *st = self.store;

    ((EDDocument *)self.document).textAttributes = attrs;
    text.font = font;
    text.defaultParagraphStyle = attrs[NSParagraphStyleAttributeName];
    text.typingAttributes = attrs;
    if (st.length) {
        [st beginEditing];
        [st setAttributes:attrs range:NSMakeRange(0, st.length)];
        [st endEditing];
    }
}

- (NSUInteger)visibleRows
{
    NSInteger r = [frame rows];

    return r < ED_MINROWS ? ED_MINROWS : (NSUInteger)r;
}

/*
 * Police de la taille sizeIdx, puis toute la geometrie, en cases de
 * caractere : 80 colonnes en tout, soit le cadre (une case de chaque
 * cote) et 78 colonnes de texte, coupees a 77,
 * rows rangees, la barre d'etat dessous. La fenetre ne s'elargit pas a
 * la main ; en hauteur elle avance d'une rangee a la fois.
 */
- (void)applyFont:(NSUInteger)rows
{
    NSSize content;
    NSRect fr, cr, vf;
    CGFloat vw, titleH;
    NSInteger maxRows;

    font  = ed_font(ed_sizes[sizeIdx]);
    cellW = [@"M" sizeWithAttributes:@{ NSFontAttributeName: font }].width;
    cellH = ceil([layout defaultLineHeightForFont:font]);
    if (self.document) [self applyAttributes];

    text.textContainerInset = NSZeroSize;   /* le texte touche le cadre, comme sous DOS */
    text.cellW = cellW;
    container.size = NSMakeSize(ED_WRAP * cellW, CGFLOAT_MAX);   /* coupure a 77 */
    vw = ED_COLS * cellW;
    text.minSize = NSMakeSize(vw, 0);
    text.maxSize = NSMakeSize(vw, CGFLOAT_MAX);
    [text setFrameSize:NSMakeSize(vw, text.frame.size.height)];

    status.font = font;
    status.cellW = cellW;
    frame.font = font;
    frame.cellW = cellW;
    frame.cellH = cellH;

    /* Pas plus haut que l'ecran : cadre (2 rangees) et barre d'etat (1) en plus */
    fr = win.frame;
    cr = [win contentRectForFrameRect:fr];
    titleH = fr.size.height - cr.size.height;
    vf = (win.screen ? win.screen : [NSScreen mainScreen]).visibleFrame;
    maxRows = (NSInteger)floor((vf.size.height - titleH) / cellH) - 3;
    if (maxRows < ED_MINROWS) maxRows = ED_MINROWS;
    if ((NSInteger)rows > maxRows) rows = (NSUInteger)maxRows;
    if (rows < ED_MINROWS) rows = ED_MINROWS;

    content = NSMakeSize((ED_COLS + 2) * cellW, (rows + 3) * cellH);
    win.contentMinSize = NSMakeSize(content.width, (ED_MINROWS + 3) * cellH);
    win.contentMaxSize = NSMakeSize(content.width, CGFLOAT_MAX);
    win.contentResizeIncrements = NSMakeSize(1, cellH);

    /* Le coin haut gauche reste en place */
    cr = NSMakeRect(cr.origin.x, NSMaxY(cr) - content.height,
                    content.width, content.height);
    fr = [win frameRectForContentRect:cr];
    fr = [win constrainFrameRect:fr toScreen:win.screen];
    [win setFrame:fr display:YES];

    [frame placeSubviews];
    frame.needsDisplay = YES;
}

- (void)setSizeIndex:(int)i
{
    NSUInteger rows = [self visibleRows];
    NSRange sel = text.selectedRange;

    if (i < 0 || i >= ED_NSIZES || i == sizeIdx) return;
    sizeIdx = i;
    [[NSUserDefaults standardUserDefaults] setInteger:i forKey:ED_SIZEKEY];
    [self applyFont:rows];
    [text scrollRangeToVisible:sel];
}

- (void)edSize1:(id)sender { [self setSizeIndex:0]; }
- (void)edSize2:(id)sender { [self setSizeIndex:1]; }

/* ------------------------------------------------------------------ */
/* Barre d'etat                                                        */
/* ------------------------------------------------------------------ */

- (void)restoreMessage
{
    menuHelp = NO;
    status.warning = NO;
    status.message = ED_NAME;
    status.info = countInfo;
}

/* Message temporaire ; un avertissement reste jusqu'a la frappe suivante */
- (void)flash:(NSString *)m warning:(BOOL)w
{
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(restoreMessage)
                                               object:nil];
    menuHelp = NO;
    status.warning = w;
    status.message = m;
    status.info = countInfo;
    if (!w)
        [self performSelector:@selector(restoreMessage) withObject:nil
                   afterDelay:ED_MSG_SECS];
}

/* Aide de l'element de menu surligne, comme dans EDIT */
- (void)showMenuHelp:(NSString *)h
{
    if (!h) {
        if (menuHelp) [self restoreMessage];
        return;
    }
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(restoreMessage)
                                               object:nil];
    menuHelp = YES;
    status.warning = NO;
    status.info = nil;
    status.message = h;
}

/*
 * Mots du texte, ou, s'il y a une selection, ce qu'elle contient. Calcule
 * un instant apres la derniere frappe : sur un gros fichier, on ne relit
 * pas tout le texte a chaque touche.
 */
- (void)scheduleCount
{
    [NSObject cancelPreviousPerformRequestsWithTarget:self
                                             selector:@selector(updateCount)
                                               object:nil];
    [self performSelector:@selector(updateCount) withObject:nil
               afterDelay:ED_COUNT_DELAY];
}

- (void)updateCount
{
    NSString *s = self.store.string;
    NSRange sel = text.selectedRange;
    NSUInteger w, c, l;

    if (!s) return;
    if (sel.length == 0 || NSMaxRange(sel) > s.length) {
        ed_count(s, NSMakeRange(0, s.length), &w, NULL, NULL);
        countInfo = [NSString stringWithFormat:@"%@ mot%@", ed_num(w), w > 1 ? @"s" : @""];
    } else {
        ed_count(s, sel, &w, &c, &l);
        if (l > 0 && [s characterAtIndex:NSMaxRange(sel) - 1] == '\n')
            l--;                        /* selection de lignes entieres */
        l++;
        countInfo = [NSString stringWithFormat:@"Sélection : %@ ligne%@, %@ mot%@, %@ car.",
                     ed_num(l), l > 1 ? @"s" : @"",
                     ed_num(w), w > 1 ? @"s" : @"", ed_num(c)];
    }
    if (!menuHelp) status.info = countInfo;
}

/* Ligne et colonne du curseur, a partir de la derniere position connue */
- (void)updatePosition
{
    NSString *s = self.store.string;
    NSUInteger loc = text.selectedRange.location, ls;

    if (!s) return;
    if (loc > s.length) loc = s.length;
    if (cacheLoc > s.length) { cacheLoc = 0; cacheLine = 1; }
    if (loc >= cacheLoc)
        cacheLine += ed_count_lf(s, cacheLoc, loc);
    else
        cacheLine -= ed_count_lf(s, loc, cacheLoc);
    cacheLoc = loc;

    ls = [s lineRangeForRange:NSMakeRange(loc, 0)].location;
    status.position = [NSString stringWithFormat:@"%05lu:%03lu",
                       (unsigned long)cacheLine, (unsigned long)(loc - ls + 1)];
}

/* Avant une frappe : la position connue recule au debut de la modification */
- (BOOL)textView:(NSTextView *)tv shouldChangeTextInRange:(NSRange)r
                                        replacementString:(NSString *)rs
{
    if (r.location < cacheLoc) {
        cacheLine -= ed_count_lf(self.store.string, r.location, cacheLoc);
        cacheLoc = r.location;
    }
    return YES;
}

/*
 * Toute autre modification avant la position connue (annuler, Revenir a,
 * fichier change sur le disque) l'oublie ; un texte remplace en entier
 * reprend la police d'ED.
 */
- (void)storageEdited:(NSNotification *)n
{
    NSTextStorage *st = self.store;

    if ((st.editedMask & NSTextStorageEditedCharacters) &&
        st.editedRange.location < cacheLoc) {
        cacheLoc = 0;
        cacheLine = 1;
    }
    if (!text.undoManager.isUndoing && !text.undoManager.isRedoing &&
        (st.editedMask & NSTextStorageEditedCharacters) &&
        st.editedRange.location == 0 && st.editedRange.length == st.length &&
        st.length > 0 && ![[st attribute:NSFontAttributeName atIndex:0
                          effectiveRange:NULL] isEqual:font])
        dispatch_async(dispatch_get_main_queue(), ^{
            [self applyAttributes];
            [self updateCount];
            [self updatePosition];
        });
}

- (void)textDidChange:(NSNotification *)n
{
    if (status.warning) [self restoreMessage];
    [self updatePosition];
    [self scheduleCount];
}

- (void)textViewDidChangeSelection:(NSNotification *)n
{
    [self updatePosition];
    [self scheduleCount];
}

/* ------------------------------------------------------------------ */
/* Aller a la ligne                                                    */
/* ------------------------------------------------------------------ */

- (void)edGotoLine:(id)sender
{
    NSString *s = self.store.string;
    NSUInteger total = ed_count_lf(s, 0, s.length) + 1, p;
    NSAlert *a = [[NSAlert alloc] init];
    NSTextField *f = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 160, 24)];
    NSButton *b;
    NSInteger n;

    a.messageText = @"Aller à la ligne";
    a.informativeText = [NSString stringWithFormat:@"Numéro de ligne (1 à %lu) :",
                         (unsigned long)total];
    f.stringValue = [NSString stringWithFormat:@"%lu", (unsigned long)cacheLine];
    a.accessoryView = f;
    [a addButtonWithTitle:@"Aller"];
    b = [a addButtonWithTitle:@"Annuler"];
    b.keyEquivalent = @"\033";
    [a layout];
    a.window.initialFirstResponder = f;
    if ([a runModal] != NSAlertFirstButtonReturn) return;

    n = f.integerValue;
    if (n < 1) n = 1;
    p = ed_line_start(s, (NSUInteger)n);
    text.selectedRange = NSMakeRange(p, 0);
    [text scrollRangeToVisible:NSMakeRange(p, 0)];
    [win makeFirstResponder:text];
}

/* ------------------------------------------------------------------ */
/* Menus actifs ou grises                                              */
/* ------------------------------------------------------------------ */

- (BOOL)validateMenuItem:(NSMenuItem *)m
{
    SEL a = m.action;

    if (a == @selector(edSize1:)) {
        m.state = sizeIdx == 0 ? NSControlStateValueOn : NSControlStateValueOff;
        return YES;
    }
    if (a == @selector(edSize2:)) {
        m.state = sizeIdx == 1 ? NSControlStateValueOn : NSControlStateValueOff;
        return YES;
    }
    return YES;
}

@end
