/*
 * ED pour macOS : dessin au pixel pres.
 *
 * La police VGA est faite de carres : a 16 points (x1) ou 32 points (x2),
 * chaque pixel VGA tombe sur un nombre entier de pixels de l'ecran. On
 * coupe donc tout lissage (anticrenelage, lissage des polices, position
 * des caracteres a une fraction de pixel) : les bords restent nets.
 */
#import <Cocoa/Cocoa.h>

static inline void ed_pixels(void)
{
    NSGraphicsContext *g = [NSGraphicsContext currentContext];
    CGContextRef c = g.CGContext;

    g.shouldAntialias = NO;
    g.imageInterpolation = NSImageInterpolationNone;
    CGContextSetShouldAntialias(c, false);
    CGContextSetAllowsAntialiasing(c, false);
    CGContextSetShouldSmoothFonts(c, false);
    CGContextSetAllowsFontSmoothing(c, false);
    CGContextSetShouldSubpixelPositionFonts(c, false);
    CGContextSetShouldSubpixelQuantizeFonts(c, false);
    CGContextSetInterpolationQuality(c, kCGInterpolationNone);
}
