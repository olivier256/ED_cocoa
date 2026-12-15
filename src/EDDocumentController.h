/*
 * ED pour macOS : une seule fenetre, comme ED sous DOS.
 *
 * Creer ou ouvrir un document ferme d'abord celui qui est ouvert (il est
 * deja enregistre automatiquement ; un document Sans titre modifie fait
 * poser la question habituelle de macOS).
 */
#import <Cocoa/Cocoa.h>

@interface EDDocumentController : NSDocumentController

/* Vrai pendant qu'un document en remplace un autre : ne pas quitter ED */
@property (nonatomic, readonly) BOOL replacing;

@end
