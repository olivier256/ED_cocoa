/*
 * ED pour macOS : l'application (delegue de NSApp).
 */
#import <Cocoa/Cocoa.h>

@interface EDApp : NSObject <NSApplicationDelegate, NSMenuDelegate>

- (void)edAbout:(id)sender;

@end
