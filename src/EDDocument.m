/*
 * ED pour macOS : un document texte.
 *
 * Fichiers en UTF-8 avec fins de ligne LF. A la lecture, une marque BOM
 * est retiree et les fins CR LF ou CR deviennent LF ; le document est
 * alors marque modifie, et l'enregistrement automatique reecrit le
 * fichier au format d'ED.
 */
#import "EDDocument.h"
#import "EDWindowController.h"
#import "EDStyle.h"
#import "EDLines.h"

@implementation EDDocument {
    NSTextStorage *printStore;          /* garde le texte imprime en vie */
}

+ (BOOL)autosavesInPlace
{
    return YES;
}

- (instancetype)init
{
    self = [super init];
    if (self) _storage = [[NSTextStorage alloc] init];
    return self;
}

- (void)makeWindowControllers
{
    [self addWindowController:[[EDWindowController alloc] init]];
}

/* ------------------------------------------------------------------ */
/* Lecture                                                             */
/* ------------------------------------------------------------------ */

static NSError *notUTF8(NSString *name)
{
    return [NSError errorWithDomain:NSCocoaErrorDomain
                               code:NSFileReadInapplicableStringEncodingError
                           userInfo:@{
        NSLocalizedDescriptionKey:
            [NSString stringWithFormat:@"« %@ » n'est pas un texte UTF-8.", name],
        NSLocalizedRecoverySuggestionErrorKey:
            @"ED n'ouvre que les fichiers texte en UTF-8." }];
}

/* Decode ; *off recoit 3 si une marque BOM a ete sautee */
static NSString *decode(NSData *d, NSUInteger *off)
{
    const unsigned char *p = d.bytes;
    NSUInteger len = d.length;

    *off = (len >= 3 && p[0] == 0xEF && p[1] == 0xBB && p[2] == 0xBF) ? 3 : 0;
    return [[NSString alloc] initWithBytes:p + *off length:len - *off
                                  encoding:NSUTF8StringEncoding];
}

+ (NSError *)checkURL:(NSURL *)url
{
    NSError *err = nil;
    NSData *d = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe
                                        error:&err];
    NSUInteger off;

    if (!d) return err;
    return decode(d, &off) ? nil : notUTF8(url.lastPathComponent);
}

- (BOOL)readFromData:(NSData *)data ofType:(NSString *)type error:(NSError **)error
{
    NSUInteger off;
    NSString *s = decode(data, &off), *lf;
    NSAttributedString *as;

    if (!s) {
        if (error) *error = notUTF8(self.fileURL.lastPathComponent ?: @"Ce fichier");
        return NO;
    }
    lf = ed_to_lf(s);

    as = [[NSAttributedString alloc] initWithString:lf
                                         attributes:self.textAttributes ?: @{}];
    [self.storage beginEditing];
    [self.storage replaceCharactersInRange:NSMakeRange(0, self.storage.length)
                      withAttributedString:as];
    [self.storage endEditing];

    self.loadNote = nil;
    if (lf != s || off) {
        self.loadNote = lf != s ? @"Fins de ligne converties en LF."
                                : @"Marque BOM retirée.";
        /* Apres la lecture : l'enregistrement automatique reecrira le fichier */
        dispatch_async(dispatch_get_main_queue(), ^{
            [self updateChangeCount:NSChangeDone];
        });
    }
    return YES;
}

/* ------------------------------------------------------------------ */
/* Ecriture                                                            */
/* ------------------------------------------------------------------ */

/* UTF-8 sans BOM ; les CR colles depuis ailleurs deviennent LF */
- (NSData *)dataOfType:(NSString *)type error:(NSError **)error
{
    return [ed_to_lf(self.storage.string) dataUsingEncoding:NSUTF8StringEncoding
                                       allowLossyConversion:YES];
}

/* Pas de menu "Format" dans la boite Enregistrer ; toute extension permise */
- (BOOL)shouldRunSavePanelWithAccessoryView
{
    return NO;
}

- (BOOL)prepareSavePanel:(NSSavePanel *)p
{
    p.allowsOtherFileTypes = YES;
    p.extensionHidden = NO;
    p.canSelectHiddenExtension = NO;
    return YES;
}

/* ------------------------------------------------------------------ */
/* Impression : noir sur blanc, police VGA, 78 colonnes a la largeur   */
/* de la page, lignes coupees comme a l'ecran (a 77)                   */
/* ------------------------------------------------------------------ */

- (NSPrintOperation *)printOperationWithSettings:(NSDictionary *)settings
                                           error:(NSError **)error
{
    NSPrintInfo *pi = [self.printInfo copy];
    NSLayoutManager *lm = [[NSLayoutManager alloc] init];
    NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
    NSFont *ref = ed_font(16), *pf;
    NSTextContainer *tc;
    NSTextView *pv;
    NSPrintOperation *op;
    CGFloat w, sz, cw, ratio;
    NSRect used;

    [pi.dictionary addEntriesFromDictionary:settings];
    pi.horizontalPagination = NSPrintingPaginationModeFit;
    pi.verticalPagination = NSPrintingPaginationModeAutomatic;
    pi.verticallyCentered = NO;

    ratio = [@"M" sizeWithAttributes:@{ NSFontAttributeName: ref }].width / 16;
    w = pi.paperSize.width - pi.leftMargin - pi.rightMargin;
    sz = floor(w / ED_COLS / ratio);
    pf = ed_font(sz);
    cw = [@"M" sizeWithAttributes:@{ NSFontAttributeName: pf }].width;

    lm.usesFontLeading = NO;
    ps.minimumLineHeight = ps.maximumLineHeight = ceil([lm defaultLineHeightForFont:pf]);
    ps.lineBreakMode = NSLineBreakByWordWrapping;
    ps.tabStops = @[];
    ps.defaultTabInterval = 8 * cw;

    printStore = [[NSTextStorage alloc] initWithString:self.storage.string attributes:@{
        NSFontAttributeName: pf,
        NSForegroundColorAttributeName: [NSColor blackColor],
        NSParagraphStyleAttributeName: ps }];
    [printStore addLayoutManager:lm];
    tc = [[NSTextContainer alloc] initWithSize:NSMakeSize(ED_WRAP * cw, CGFLOAT_MAX)];
    tc.lineFragmentPadding = 0;
    [lm addTextContainer:tc];
    pv = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, ED_COLS * cw, 100)
                             textContainer:tc];
    pv.drawsBackground = NO;
    [lm ensureLayoutForTextContainer:tc];
    used = [lm usedRectForTextContainer:tc];
    [pv setFrameSize:NSMakeSize(ED_COLS * cw, MAX(used.size.height, 1))];

    op = [NSPrintOperation printOperationWithView:pv printInfo:pi];
    op.jobTitle = self.displayName;
    return op;
}

@end
