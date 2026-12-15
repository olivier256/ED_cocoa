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

/*
 * Comptes sur [r] : mots (suites de caracteres sans espace, comme wc -w),
 * caracteres (sans compter deux fois une paire de substitution) et LF.
 */
void ed_count(NSString *s, NSRange r, NSUInteger *words, NSUInteger *chars,
              NSUInteger *lfs);

/* Nombre avec un espace entre les milliers : "1 203" */
NSString *ed_num(NSUInteger n);
