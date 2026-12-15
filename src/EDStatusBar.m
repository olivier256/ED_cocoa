/*
 * ED pour macOS : barre d'etat.
 */
#import "EDStatusBar.h"
#import "EDPixels.h"

#define RIGHT_CELLS 12                  /* " 00001:001 " plus le trait */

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

- (void)setInfo:(NSString *)s
{
    _info = [s copy];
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
    CGFloat div = b.size.width - RIGHT_CELLS * cw;
    NSColor *cyan = rgb(0x00, 0xAA, 0xAA);
    NSColor *red  = rgb(0xAA, 0x00, 0x00);
    NSColor *white = rgb(0xFF, 0xFF, 0xFF);
    NSColor *black = rgb(0x00, 0x00, 0x00);
    NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
    NSDictionary *left, *right;
    CGFloat iw = 0;

    ed_pixels();

    ps.lineBreakMode = NSLineBreakByTruncatingMiddle;
    left  = @{ NSFontAttributeName: f, NSForegroundColorAttributeName: white,
               NSParagraphStyleAttributeName: ps };
    right = @{ NSFontAttributeName: f, NSForegroundColorAttributeName: black };

    [(self.warning ? red : cyan) setFill];
    NSRectFill(NSMakeRect(0, 0, div, b.size.height));
    [cyan setFill];
    NSRectFill(NSMakeRect(div, 0, b.size.width - div, b.size.height));

    /* Info au bout de la zone de gauche, le message dans ce qui reste */
    if (self.info.length) {
        iw = [self.info sizeWithAttributes:left].width;
        [self.info drawAtPoint:NSMakePoint(div - cw - iw, y) withAttributes:left];
        iw += 2 * cw;
    }
    if (self.message)
        [self.message drawInRect:NSMakeRect(cw, y, MAX(0, div - 2 * cw - iw), lh)
                  withAttributes:left];

    /* Trait vertical, comme le 0xB3 d'ED 5 */
    [black setFill];
    NSRectFill(NSMakeRect(floor(div + cw / 2), 0, MAX(1, floor(cw / 8)),
                          b.size.height));

    if (self.position)
        [self.position drawAtPoint:NSMakePoint(div + 2 * cw, y)
                    withAttributes:right];
}

@end
