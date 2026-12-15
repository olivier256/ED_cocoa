/*
 * ED pour macOS : l'application.
 *
 * Application a documents (NSDocument) avec enregistrement automatique en
 * place, mais une seule fenetre a la fois, comme ED sous DOS (voir
 * EDDocumentController). Fermer la fenetre quitte ED.
 *
 * Ce qui reste d'ED : police VGA 8x16, gris sur bleu, cadre semi-graphique,
 * 80 colonnes avec coupure a l'affichage seulement, barre d'etat avec
 * l'aide des menus, le nombre de mots et ligne:colonne ; fichiers en
 * UTF-8 avec fins de ligne LF.
 */
#import <Cocoa/Cocoa.h>
#import <CoreText/CoreText.h>
#import "EDApp.h"
#import "EDMenus.h"
#import "EDStyle.h"
#import "EDDocumentController.h"
#import "EDWindowController.h"

@implementation EDApp

- (void)applicationWillFinishLaunching:(NSNotification *)n
{
    NSURL *u = [[NSBundle mainBundle] URLForResource:ED_FONT withExtension:@"ttf"];

    /* Le premier controleur cree devient le controleur partage */
    (void)[[EDDocumentController alloc] init];

    if (u)
        CTFontManagerRegisterFontsForURL((__bridge CFURLRef)u,
                                         kCTFontManagerScopeProcess, NULL);
    [NSWindow setAllowsAutomaticWindowTabbing:NO];
    NSApp.mainMenu = ed_menus(self, self);
}

- (void)applicationDidFinishLaunching:(NSNotification *)n
{
    if (@available(macOS 14.0, *))
        [NSApp activate];
    else
        [NSApp activateIgnoringOtherApps:YES];
}

/* ED quitte quand on ferme sa fenetre (EDWindowController s'en charge) */
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)a
{
    return NO;
}

- (BOOL)applicationSupportsSecureRestorableState:(NSApplication *)a
{
    return YES;
}

/* ------------------------------------------------------------------ */
/* Aide des menus dans la barre d'etat, comme dans EDIT                */
/* ------------------------------------------------------------------ */

- (void)menu:(NSMenu *)m willHighlightItem:(NSMenuItem *)i
{
    NSString *h = ed_menu_help(i);

    if (!h && [i.representedObject isKindOfClass:[NSURL class]])   /* Ouvrir recent */
        h = [[i.representedObject path] stringByAbbreviatingWithTildeInPath];
    [[EDWindowController current] showMenuHelp:h];
}

- (void)menuDidClose:(NSMenu *)m
{
    [[EDWindowController current] showMenuHelp:nil];
}

/* ------------------------------------------------------------------ */
/* A propos                                                            */
/* ------------------------------------------------------------------ */

- (void)edAbout:(id)sender
{
    NSString *c = @"Portage Cocoa de l'éditeur ED pour MS-DOS.\n"
                  @"Police PxPlus IBM VGA 8x16 par VileR (int10h.org), "
                  @"sous licence CC BY-SA 4.0.";
    NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
    NSAttributedString *as;

    ps.alignment = NSTextAlignmentCenter;
    as = [[NSAttributedString alloc] initWithString:c attributes:@{
        NSFontAttributeName: [NSFont systemFontOfSize:[NSFont smallSystemFontSize]],
        NSForegroundColorAttributeName: [NSColor labelColor],
        NSParagraphStyleAttributeName: ps }];
    [NSApp orderFrontStandardAboutPanelWithOptions:@{ NSAboutPanelOptionCredits: as }];
}

@end
