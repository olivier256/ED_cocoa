/*
 * ED pour macOS : barre d'etat, en bas de la fenetre, comme dans ED 5.
 * Disposition d'EDIT de MS-DOS, sur 80 colonnes : message en blanc a
 * partir de la colonne 1 (blanc sur rouge si c'est un avertissement),
 * trait vertical noir en colonne 62, ligne:colonne du curseur en noir
 * dans les colonnes 70 a 78. Les colonnes se comptent depuis la droite :
 * la disposition tient a toute largeur.
 */
#import <Cocoa/Cocoa.h>

@interface EDStatusBar : NSView

@property (nonatomic, strong) NSFont *font;
@property (nonatomic) CGFloat cellW;            /* largeur d'un caractere */
@property (nonatomic, copy) NSString *message;
@property (nonatomic) BOOL warning;
@property (nonatomic, copy) NSString *position;

@end
