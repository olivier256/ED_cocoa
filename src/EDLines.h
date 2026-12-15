/*
 * ED pour macOS : comptage des lignes (fins de ligne LF).
 */
#import <Foundation/Foundation.h>

/* Nombre de LF dans [a, b[ */
NSUInteger ed_count_lf(NSString *s, NSUInteger a, NSUInteger b);

/* Position du debut de la ligne n (1 = premiere) ; fin du texte si n est trop grand */
NSUInteger ed_line_start(NSString *s, NSUInteger n);

/* CR LF et CR seuls remplaces par LF */
NSString *ed_to_lf(NSString *s);
