/*
 * ED pour macOS : barre de menus.
 */
#import <Cocoa/Cocoa.h>

/*
 * Construit la barre de menus. app recoit "A propos d'ED" ; les autres
 * commandes suivent la chaine des repondeurs (vue de texte, fenetre,
 * document, controleur de documents). delegate devient le delegue de
 * chaque menu (aide dans la barre d'etat).
 */
NSMenu *ed_menus(id app, id<NSMenuDelegate> delegate);

/* Texte d'aide d'un element de menu, comme dans EDIT ; nil s'il n'en a pas */
NSString *ed_menu_help(NSMenuItem *item);
