/*
 * ED pour macOS : le cadre de la fenetre, comme dans ED 5.
 *
 * Toute la fenetre est une grille de caracteres VGA :
 *   rangee 0           ┌──── NOM ────┐   (nom du fichier en negatif)
 *   rangees 1 a rows   │ texte       ↑   (barre de defilement a droite)
 *   rangee rows + 1    └─────────────┘
 *   rangee rows + 2    barre d'etat
 * La barre de defilement remplace celle de macOS ; elle est cliquable.
 */
#import <Cocoa/Cocoa.h>

@interface EDFrameView : NSView

@property (nonatomic, strong) NSFont *font;
@property (nonatomic) CGFloat cellW, cellH;     /* taille d'un caractere */
@property (nonatomic) int cols;                 /* colonnes de texte */
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSScrollView *scroll;
@property (nonatomic, strong) NSView *status;

- (NSInteger)rows;              /* rangees de texte pour la hauteur actuelle */
- (void)placeSubviews;

@end
