/*
 * ED pour macOS : la fenetre d'un document.
 *
 * Cadre facon DOS, texte de 80 colonnes en police VGA, barre d'etat.
 * Les commandes de la fenetre (taille, aller a la ligne) arrivent par la
 * chaine des repondeurs.
 */
#import <Cocoa/Cocoa.h>

@interface EDWindowController : NSWindowController <NSWindowDelegate, NSTextViewDelegate>

/* Fenetre d'ED au premier plan, ou nil */
+ (EDWindowController *)current;

/* Aide d'un element de menu dans la barre d'etat (nil : message normal) */
- (void)showMenuHelp:(NSString *)help;

- (void)edGotoLine:(id)sender;
- (void)edSize1:(id)sender;
- (void)edSize2:(id)sender;

@end
