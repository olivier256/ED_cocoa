/*
 * ED pour macOS : barre d'etat.
 */
#import "EDStatusBar.h"
#import "EDPixels.h"

/* Depuis le bord droit, en cases : sur 80 colonnes, trait en 62 et
 * nombres en 70 a 78, comme dans EDIT */
#define SEP_FROM_RIGHT 18
#define POS_FROM_RIGHT 10

static NSColor *rgb(int r, int g, int b)
{
    return [NSColor colorWithSRGBRed:r / 255.0 green:g / 255.0
                                blue:b / 255.0 alpha:1.0];
}

@implementation EDStatusBar

- (BOOL)isOpaque { return YES; }

- (void)setFont:(NSFont *)f      { _font = f;  self.needsDisplay = YES; }
- (void)setCellW:(CGFloat)w      { _cellW = w; self.needsDisplay = YES; }
- (void)setWarning:(BOOL)w       { _warning = w; self.needsDisplay = YES; }

- (void)setMessage:(NSString *)m
{
    _message = [m copy];
    self.needsDisplay = YES;
}

- (void)setPosition:(NSString *)p
{
    _position = [p copy];
    self.needsDisplay = YES;
}

- (void)drawRect:(NSRect)dirty
{
    NSRect b = self.bounds;
    NSFont *f = self.font ? self.font : [NSFont userFixedPitchFontOfSize:12];
    CGFloat cw = self.cellW > 0 ? self.cellW : 8;
    CGFloat lh = ceil(f.ascender - f.descender);
    CGFloat y = floor((b.size.height - lh) / 2);
    NSInteger ncols = (NSInteger)floor(b.size.width / cw + 0.01);
    CGFloat sep = (ncols - SEP_FROM_RIGHT) * cw;    /* colonne du trait */
    CGFloat pos = (ncols - POS_FROM_RIGHT) * cw;    /* debut des nombres */
    NSColor *cyan = rgb(0x00, 0xAA, 0xAA);
    NSColor *red  = rgb(0xAA, 0x00, 0x00);
    NSColor *white = rgb(0xFF, 0xFF, 0xFF);
    NSColor *black = rgb(0x00, 0x00, 0x00);
    NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
    NSDictionary *left, *right;

    ed_pixels();

    ps.lineBreakMode = NSLineBreakByTruncatingMiddle;
    left  = @{ NSFontAttributeName: f, NSForegroundColorAttributeName: white,
               NSParagraphStyleAttributeName: ps };
    right = @{ NSFontAttributeName: f, NSForegroundColorAttributeName: black };

    [(self.warning ? red : cyan) setFill];
    NSRectFill(NSMakeRect(0, 0, sep, b.size.height));
    [cyan setFill];
    NSRectFill(NSMakeRect(sep, 0, b.size.width - sep, b.size.height));

    if (self.message)
        [self.message drawInRect:NSMakeRect(cw, y, MAX(0, sep - 2 * cw), lh)
                  withAttributes:left];

    /* Trait vertical : le caractere 0xB3 de la police VGA */
    [@"│" drawAtPoint:NSMakePoint(sep, y) withAttributes:right];

    if (self.position)
        [self.position drawAtPoint:NSMakePoint(pos, y) withAttributes:right];
}

@end
