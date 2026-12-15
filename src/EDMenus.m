/*
 * ED pour macOS : barre de menus, construite sans .nib.
 *
 * Seul "A propos d'ED" vise l'application. Les autres commandes (target
 * nil) suivent la chaine des repondeurs : vue de texte, fenetre, document,
 * controleur de documents ; chacun active ou grise les siennes.
 *
 * Chaque element a un texte d'aide, affiche dans la barre d'etat quand
 * il est surligne, comme dans EDIT et ED 5.
 */
#import "EDMenus.h"

#define CMD   NSEventModifierFlagCommand
#define SHIFT NSEventModifierFlagShift
#define OPT   NSEventModifierFlagOption

static NSMapTable<NSMenuItem *, NSString *> *helps;     /* element -> aide */
static id<NSMenuDelegate> menuDelegate;

static NSMenuItem *item(NSMenu *m, NSString *title, SEL action,
                        NSString *key, NSEventModifierFlags mods, id target,
                        NSString *help)
{
    NSMenuItem *i = [m addItemWithTitle:title action:action
                          keyEquivalent:key ? key : @""];
    i.keyEquivalentModifierMask = key ? mods : 0;
    i.target = target;
    if (help) [helps setObject:help forKey:i];
    return i;
}

static void sep(NSMenu *m)
{
    [m addItem:[NSMenuItem separatorItem]];
}

static NSMenu *submenu(NSMenu *bar, NSString *title)
{
    NSMenuItem *i = [bar addItemWithTitle:title action:NULL keyEquivalent:@""];
    NSMenu *m = [[NSMenu alloc] initWithTitle:title];

    m.delegate = menuDelegate;
    i.submenu = m;
    return m;
}

static NSMenuItem *find(NSMenu *m, NSString *title, NSInteger tag,
                        NSString *key, NSEventModifierFlags mods, NSString *help)
{
    NSMenuItem *i = item(m, title, @selector(performFindPanelAction:),
                         key, mods, nil, help);
    i.tag = tag;
    return i;
}

NSString *ed_menu_help(NSMenuItem *i)
{
    return i ? [helps objectForKey:i] : nil;
}

NSMenu *ed_menus(id t, id<NSMenuDelegate> d)
{
    NSMenu *bar = [[NSMenu alloc] initWithTitle:@""];
    NSMenu *m, *svc, *rec;
    NSMenuItem *i;

    helps = [NSMapTable weakToStrongObjectsMapTable];
    menuDelegate = d;

    /* ED */
    m = submenu(bar, @"ED");
    item(m, @"À propos d'ED", @selector(edAbout:), nil, 0, t,
         @"Affiche la version d'ED");
    sep(m);
    i = item(m, @"Services", NULL, nil, 0, nil,
             @"Services de macOS pour le texte sélectionné");
    svc = [[NSMenu alloc] initWithTitle:@"Services"];
    i.submenu = svc;
    NSApp.servicesMenu = svc;
    sep(m);
    item(m, @"Masquer ED", @selector(hide:), @"h", CMD, nil,
         @"Masque la fenêtre d'ED");
    item(m, @"Masquer les autres", @selector(hideOtherApplications:),
         @"h", CMD | OPT, nil, @"Masque les autres applications");
    item(m, @"Tout afficher", @selector(unhideAllApplications:), nil, 0, nil,
         @"Affiche toutes les applications");
    sep(m);
    item(m, @"Quitter ED", @selector(terminate:), @"q", CMD, nil,
         @"Quitte ED");

    /* Fichier : commandes de NSDocument (enregistrement automatique) */
    m = submenu(bar, @"Fichier");
    item(m, @"Nouveau", @selector(newDocument:), @"n", CMD, nil,
         @"Commence un nouveau document");
    item(m, @"Ouvrir…", @selector(openDocument:), @"o", CMD, nil,
         @"Charge un fichier existant");
    i = item(m, @"Ouvrir récent", NULL, nil, 0, nil,
             @"Recharge un fichier ouvert récemment");
    rec = [[NSMenu alloc] initWithTitle:@"Ouvrir récent"];
    rec.delegate = d;
    /* macOS remplit ce menu, qu'il reconnait a "Effacer le menu" */
    item(rec, @"Effacer le menu", @selector(clearRecentDocuments:), nil, 0, nil,
         @"Vide la liste des fichiers récents");
    i.submenu = rec;
    sep(m);
    item(m, @"Fermer", @selector(performClose:), @"w", CMD, nil,
         @"Ferme le document et quitte ED");
    item(m, @"Enregistrer", @selector(saveDocument:), @"s", CMD, nil,
         @"Enregistre tout de suite (ED enregistre aussi tout seul)");
    item(m, @"Enregistrer sous…", @selector(saveDocumentAs:), @"s", CMD | SHIFT, nil,
         @"Enregistre le document sous un autre nom");
    item(m, @"Renommer…", @selector(renameDocument:), nil, 0, nil,
         @"Change le nom du fichier");
    item(m, @"Déplacer vers…", @selector(moveDocument:), nil, 0, nil,
         @"Range le fichier dans un autre dossier");
    item(m, @"Revenir à", @selector(revertDocumentToSaved:), nil, 0, nil,
         @"Retrouve une version précédente du document");
    sep(m);
    item(m, @"Mise en page…", @selector(runPageLayout:), @"p", CMD | SHIFT, nil,
         @"Choisit le papier et l'orientation pour l'impression");
    item(m, @"Imprimer…", @selector(printDocument:), @"p", CMD, nil,
         @"Imprime le texte");

    /* Édition */
    m = submenu(bar, @"Édition");
    item(m, @"Annuler", @selector(undo:), @"z", CMD, nil,
         @"Annule la dernière modification");
    item(m, @"Rétablir", @selector(redo:), @"z", CMD | SHIFT, nil,
         @"Rétablit la modification annulée");
    sep(m);
    item(m, @"Couper", @selector(cut:), @"x", CMD, nil,
         @"Supprime la sélection et la copie dans le presse-papiers");
    item(m, @"Copier", @selector(copy:), @"c", CMD, nil,
         @"Copie la sélection dans le presse-papiers");
    item(m, @"Coller", @selector(paste:), @"v", CMD, nil,
         @"Insère le contenu du presse-papiers");
    item(m, @"Supprimer", @selector(delete:), nil, 0, nil,
         @"Supprime la sélection");
    item(m, @"Tout sélectionner", @selector(selectAll:), @"a", CMD, nil,
         @"Sélectionne tout le texte");

    /* Recherche : boite de dialogue Rechercher (avec Remplacer) du systeme de texte */
    m = submenu(bar, @"Recherche");
    find(m, @"Rechercher et remplacer…", NSFindPanelActionShowFindPanel,
         @"f", CMD, @"Recherche ou remplace du texte");
    find(m, @"Rechercher le suivant", NSFindPanelActionNext, @"g", CMD,
         @"Recherche l'occurrence suivante");
    find(m, @"Rechercher le précédent", NSFindPanelActionPrevious,
         @"g", CMD | SHIFT, @"Recherche l'occurrence précédente");
    find(m, @"Rechercher la sélection", NSFindPanelActionSetFindString,
         @"e", CMD, @"Recherche le texte sélectionné");
    sep(m);
    item(m, @"Aller à la ligne…", @selector(edGotoLine:), @"l", CMD, nil,
         @"Place le curseur au début d'une ligne");

    /* Présentation */
    m = submenu(bar, @"Présentation");
    item(m, @"Taille normale", @selector(edSize1:), @"1", CMD, nil,
         @"Affiche le texte en taille normale");
    item(m, @"Taille double", @selector(edSize2:), @"2", CMD, nil,
         @"Affiche le texte en taille double");

    /* Fenêtre */
    m = submenu(bar, @"Fenêtre");
    item(m, @"Placer dans le Dock", @selector(performMiniaturize:),
         @"m", CMD, nil, @"Range la fenêtre dans le Dock");
    item(m, @"Réduire/agrandir", @selector(performZoom:), nil, 0, nil,
         @"Donne à la fenêtre toute la hauteur de l'écran, ou la rétablit");
    sep(m);
    item(m, @"Tout ramener au premier plan", @selector(arrangeInFront:),
         nil, 0, nil, @"Ramène la fenêtre d'ED devant les autres");
    NSApp.windowsMenu = m;

    /* Aide : macOS y met son champ de recherche dans les menus */
    m = submenu(bar, @"Aide");
    NSApp.helpMenu = m;

    return bar;
}
