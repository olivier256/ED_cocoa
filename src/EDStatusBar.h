/*
 * ED pour macOS : barre d'etat, en bas de la fenetre, comme dans ED 5.
 * A gauche : message (blanc sur cyan, ou blanc sur rouge si c'est un
 * avertissement) ; au bout de la meme zone : info (nombre de mots, ou
 * sélection). A droite, apres un trait : ligne et colonne du curseur
 * (noir sur cyan).
 */
#import <Cocoa/Cocoa.h>

@interface EDStatusBar : NSView

@property (nonatomic, strong) NSFont *font;
@property (nonatomic) CGFloat cellW;            /* largeur d'un caractere */
@property (nonatomic, copy) NSString *message;
@property (nonatomic) BOOL warning;
@property (nonatomic, copy) NSString *info;
@property (nonatomic, copy) NSString *position;

@end
