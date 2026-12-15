/*
 * ED pour macOS : le cadre de la fenetre et sa barre de defilement.
 *
 * Couleurs d'ED 5 : cadre gris sur bleu (0x17), nom du fichier bleu sur
 * gris (0x71), barre de defilement noir sur gris (0x70) avec un curseur
 * noir (0x00).
 *
 * Barre de defilement : clic sur une fleche = une ligne, sur le rail =
 * une page (repete tant que le bouton reste enfonce), curseur a faire
 * glisser. Le curseur montre la partie du texte affichee.
 */
#import "EDFrameView.h"
#import "EDPixels.h"

#define REPEAT_DELAY  0.35
#define REPEAT_PERIOD 0.05

static NSColor *rgb(int r, int g, int b)
{
    return [NSColor colorWithSRGBRed:r / 255.0 green:g / 255.0
                                blue:b / 255.0 alpha:1.0];
}

#define C_BLUE  rgb(0x00, 0x00, 0xAA)
#define C_GRAY  rgb(0xAA, 0xAA, 0xAA)
#define C_BLACK rgb(0x00, 0x00, 0x00)

@implementation EDFrameView

- (BOOL)isFlipped { return YES; }       /* rangee 0 en haut, comme a l'ecran */
- (BOOL)isOpaque  { return YES; }

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setFont:(NSFont *)f  { _font = f;  self.needsDisplay = YES; }
- (void)setCellW:(CGFloat)w  { _cellW = w; self.needsDisplay = YES; }
- (void)setCellH:(CGFloat)h  { _cellH = h; self.needsDisplay = YES; }
- (void)setCols:(int)c       { _cols = c;  self.needsDisplay = YES; }

- (void)setTitle:(NSString *)t
{
    _title = [t copy];
    self.needsDisplay = YES;
}

/* Le cadre suit le defilement et la hauteur du texte */
- (void)setScroll:(NSScrollView *)s
{
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];

    [nc removeObserver:self];
    _scroll = s;
    if (!s) return;
    s.contentView.postsBoundsChangedNotifications = YES;
    [nc addObserver:self selector:@selector(scrolled:)
               name:NSViewBoundsDidChangeNotification object:s.contentView];
    if (s.documentView) {
        s.documentView.postsFrameChangedNotifications = YES;
        [nc addObserver:self selector:@selector(scrolled:)
                   name:NSViewFrameDidChangeNotification object:s.documentView];
    }
}

- (NSInteger)rows
{
    NSInteger r;

    if (self.cellH <= 0) return 1;
    r = (NSInteger)floor(self.bounds.size.height / self.cellH + 0.01) - 3;
    return r < 1 ? 1 : r;
}

- (void)placeSubviews
{
    NSInteger r = [self rows];

    self.scroll.frame = NSMakeRect(self.cellW, self.cellH,
                                   self.cols * self.cellW, r * self.cellH);
    self.status.frame = NSMakeRect(0, (r + 2) * self.cellH,
                                   self.bounds.size.width, self.cellH);
}

- (void)resizeSubviewsWithOldSize:(NSSize)old
{
    [self placeSubviews];
}

- (void)setFrameSize:(NSSize)s
{
    [super setFrameSize:s];
    self.needsDisplay = YES;            /* le trait du bas a bouge */
}

/* ------------------------------------------------------------------ */
/* Dessin                                                              */
/* ------------------------------------------------------------------ */

static NSString *repeat(NSString *c, NSInteger n)
{
    return n > 0 ? [@"" stringByPaddingToLength:(NSUInteger)n withString:c
                                startingAtIndex:0] : @"";
}

/* Rangee du curseur dans le rail (0 = juste sous la fleche du haut) */
- (NSInteger)thumbRow
{
    NSInteger track = [self rows] - 2;
    NSClipView *cv = self.scroll.contentView;
    CGFloat max = self.scroll.documentView.frame.size.height - cv.bounds.size.height;
    CGFloat f = max > 0 ? cv.bounds.origin.y / max : 0;

    if (track < 1) return -1;
    if (f < 0) f = 0;
    if (f > 1) f = 1;
    return lround(f * (track - 1));
}

- (void)drawCell:(NSString *)s col:(NSInteger)c row:(NSInteger)r
              fg:(NSColor *)fg bg:(NSColor *)bg
{
    NSRect cell = NSMakeRect(c * self.cellW, r * self.cellH,
                             s.length * self.cellW, self.cellH);

    [bg setFill];
    NSRectFill(cell);
    [s drawAtPoint:cell.origin
    withAttributes:@{ NSFontAttributeName: self.font,
                      NSForegroundColorAttributeName: fg }];
}

- (void)drawRect:(NSRect)dirty
{
    NSInteger r = [self rows], c = self.cols, sb = c + 1, i, thumb;
    NSString *h = repeat(@"─", c), *t;

    ed_pixels();

    [C_BLUE setFill];
    NSRectFill(dirty);
    if (!self.font || self.cellW <= 0) return;

    /* Cadre */
    [self drawCell:[NSString stringWithFormat:@"┌%@┐", h] col:0 row:0
                fg:C_GRAY bg:C_BLUE];
    [self drawCell:[NSString stringWithFormat:@"└%@┘", h] col:0 row:r + 1
                fg:C_GRAY bg:C_BLUE];
    for (i = 1; i <= r; i++)
        [self drawCell:@"│" col:0 row:i fg:C_GRAY bg:C_BLUE];

    /* Nom du fichier, en negatif, au milieu du trait du haut */
    if (self.title.length) {
        t = self.title;
        if ((NSInteger)t.length > c - 4)
            t = [@"…" stringByAppendingString:[t substringFromIndex:t.length - (NSUInteger)(c - 5)]];
        t = [NSString stringWithFormat:@" %@ ", t];
        [self drawCell:t col:(c + 2 - (NSInteger)t.length) / 2 row:0
                    fg:C_BLUE bg:C_GRAY];
    }

    /* Barre de defilement */
    if (r >= 2) {
        [self drawCell:@"↑" col:sb row:1 fg:C_BLACK bg:C_GRAY];
        for (i = 2; i < r; i++)
            [self drawCell:@"░" col:sb row:i fg:C_BLACK bg:C_GRAY];
        [self drawCell:@"↓" col:sb row:r fg:C_BLACK bg:C_GRAY];
        thumb = [self thumbRow];
        if (thumb >= 0)
            [self drawCell:@" " col:sb row:thumb + 2 fg:C_BLACK bg:C_BLACK];
    } else {
        [self drawCell:@"│" col:sb row:1 fg:C_GRAY bg:C_BLUE];
    }
}

- (void)scrolled:(NSNotification *)n
{
    [self setNeedsDisplayInRect:NSMakeRect((self.cols + 1) * self.cellW, 0,
                                           self.cellW, self.bounds.size.height)];
}

/* ------------------------------------------------------------------ */
/* Souris sur la barre de defilement                                   */
/* ------------------------------------------------------------------ */

- (void)scrollTo:(CGFloat)y
{
    NSClipView *cv = self.scroll.contentView;
    CGFloat max = self.scroll.documentView.frame.size.height - cv.bounds.size.height;

    if (y > max) y = max;
    if (y < 0) y = 0;
    [cv scrollToPoint:NSMakePoint(cv.bounds.origin.x, y)];
    [self.scroll reflectScrolledClipView:cv];
}

/* Une ligne (fleches) ou une page (rail) ; rien quand le curseur atteint la souris */
- (void)stepAt:(NSInteger)row
{
    NSClipView *cv = self.scroll.contentView;
    CGFloat y = cv.bounds.origin.y;
    CGFloat page = cv.bounds.size.height - self.cellH;
    NSInteger r = [self rows], t;

    if (row == 1)
        y -= self.cellH;
    else if (row == r)
        y += self.cellH;
    else {
        t = [self thumbRow] + 2;
        if (row < t)      y -= page;
        else if (row > t) y += page;
        else return;
    }
    [self scrollTo:y];
}

- (void)repeatAt:(NSInteger)row
{
    NSEvent *ev;

    [self stepAt:row];
    [NSEvent startPeriodicEventsAfterDelay:REPEAT_DELAY withPeriod:REPEAT_PERIOD];
    while ((ev = [self.window nextEventMatchingMask:NSEventMaskLeftMouseUp |
                                                    NSEventMaskLeftMouseDragged |
                                                    NSEventMaskPeriodic])) {
        if (ev.type == NSEventTypeLeftMouseUp) break;
        if (ev.type == NSEventTypePeriodic) [self stepAt:row];
    }
    [NSEvent stopPeriodicEvents];
}

- (void)dragThumb:(NSEvent *)ev
{
    NSInteger track = [self rows] - 2;
    NSClipView *cv = self.scroll.contentView;
    CGFloat top = 2 * self.cellH + self.cellH / 2, f, max;
    NSPoint p;

    do {
        if (ev.type == NSEventTypeLeftMouseUp) break;
        p = [self convertPoint:ev.locationInWindow fromView:nil];
        f = track > 1 ? (p.y - top) / ((track - 1) * self.cellH) : 0;
        if (f < 0) f = 0;
        if (f > 1) f = 1;
        max = self.scroll.documentView.frame.size.height - cv.bounds.size.height;
        [self scrollTo:f * max];
    } while ((ev = [self.window nextEventMatchingMask:NSEventMaskLeftMouseUp |
                                                     NSEventMaskLeftMouseDragged]));
}

- (void)mouseDown:(NSEvent *)e
{
    NSPoint p = [self convertPoint:e.locationInWindow fromView:nil];
    NSInteger r = [self rows];
    NSInteger col = (NSInteger)floor(p.x / self.cellW);
    NSInteger row = (NSInteger)floor(p.y / self.cellH);

    if (col != self.cols + 1 || row < 1 || row > r || r < 2) {
        [super mouseDown:e];
        return;
    }
    if (row > 1 && row < r && row - 2 == [self thumbRow])
        [self dragThumb:e];
    else
        [self repeatAt:row];
}

@end
