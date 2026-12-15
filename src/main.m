/*
 * ED pour macOS : point d'entree.
 * Pas de fichier .nib : les menus et la fenetre sont construits par le code.
 */
#import <Cocoa/Cocoa.h>
#import "EDApp.h"

int main(int argc, const char *argv[])
{
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        EDApp *ed = [[EDApp alloc] init];   /* garde en vie par cette variable */

        app.delegate = ed;
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        [app run];
    }
    return 0;
}
