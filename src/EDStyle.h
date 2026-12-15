/*
 * ED pour macOS : constantes d'allure, partagees par les fichiers.
 */
#import <Cocoa/Cocoa.h>

#define ED_SCREEN   80                  /* largeur de l'"ecran", cadre compris */
#define ED_COLS     (ED_SCREEN - 2)     /* zone de texte : 78 colonnes */
/* Largeur de coupure : une colonne de moins que la zone de texte, comme
 * LAYW dans ED pour DOS. Aucune lettre en derniere colonne : elle reste
 * au curseur apres une rangee pleine (ou a l'espace de fin). */
#define ED_WRAP     (ED_COLS - 1)
#define ED_ROWS     25                  /* hauteur de depart, en rangees */
#define ED_MINROWS  4
#define ED_FONT     @"PxPlus_IBM_VGA_8x16"
#define ED_NAME     @"Editeur MS-DOS"   /* a gauche de la barre d'etat, comme EDIT */

static inline NSColor *ed_rgb(int r, int g, int b)
{
    return [NSColor colorWithSRGBRed:r / 255.0 green:g / 255.0
                                blue:b / 255.0 alpha:1.0];
}

#define C_BLUE  ed_rgb(0x00, 0x00, 0xAA)
#define C_GRAY  ed_rgb(0xAA, 0xAA, 0xAA)
#define C_WHITE ed_rgb(0xFF, 0xFF, 0xFF)

/* Police VGA de cette taille ; police a chasse fixe du systeme a defaut */
static inline NSFont *ed_font(CGFloat size)
{
    NSFont *f = [NSFont fontWithName:ED_FONT size:size];

    return f ? f : [NSFont monospacedSystemFontOfSize:size * 0.75
                                               weight:NSFontWeightRegular];
}
