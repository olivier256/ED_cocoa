/*
 * ED pour macOS : un document texte (NSDocument).
 *
 * Enregistrement automatique en place : macOS ecrit le fichier lui-meme
 * au fil de la frappe, garde les versions precedentes ("Revenir a") et
 * ne pose plus la question "Enregistrer les modifications ?".
 */
#import <Cocoa/Cocoa.h>

@interface EDDocument : NSDocument

@property (nonatomic, readonly) NSTextStorage *storage;     /* le texte */
@property (nonatomic, copy) NSDictionary *textAttributes;   /* fixes par la fenetre */
@property (nonatomic, copy) NSString *loadNote;             /* a afficher apres lecture */

/* nil si le fichier est lisible par ED (UTF-8), sinon l'erreur */
+ (NSError *)checkURL:(NSURL *)url;

@end
