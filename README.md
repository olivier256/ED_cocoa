# ED pour macOS (Cocoa)

Portage Cocoa de [ED](https://github.com/olivier256/ED), l'éditeur de texte
pour MS-DOS. Une vraie application macOS, avec les menus de macOS, mais
l'allure d'ED 5 : police VGA 8×16, texte gris sur bleu, 80 colonnes dans un
cadre semi-graphique, barre d'état cyan en bas.

## Ce qui vient d'ED, ce qui vient de macOS

| | |
|---|---|
| **D'ED** | Police PxPlus IBM VGA 8×16, couleurs d'EDIT (gris sur bleu, sélection bleu sur gris). Curseur souligné clignotant, comme le curseur matériel VGA. Cadre ┌─┐ avec le nom du fichier en négatif et barre de défilement DOS (↑ ░ ↓, cliquable : flèches, rail, curseur à faire glisser). « Écran » de 80 colonnes comme sous DOS : le cadre en prend 2, le texte 78. Les lignes sont coupées après le dernier espace, à l'affichage seulement, à 77 colonnes comme dans ED pour DOS : aucune lettre en dernière colonne, qui reste au curseur. Barre d'état disposée comme celle d'EDIT : « Editeur MS-DOS » à gauche, ou l'aide de la commande surlignée quand on parcourt les menus ; trait en colonne 62, `ligne:colonne` en colonnes 70 à 78. Une seule fenêtre : ouvrir un fichier remplace le document en cours, et fermer la fenêtre quitte ED. |
| **De macOS** | Les documents (NSDocument) avec **enregistrement automatique** : macOS écrit le fichier au fil de la frappe, garde les versions précédentes (Fichier ▸ Revenir à), rouvre les documents au lancement et ne pose plus la question « Enregistrer les modifications ? ». Le moteur de texte (NSTextView, TextKit 1 avec mise en page non contiguë pour les gros fichiers). Annulation sur autant de niveaux que voulu, presse-papiers, boîte Rechercher et remplacer (casse, mot entier), Renommer, Déplacer vers, impression. |

Fichiers : **UTF-8 et fins de ligne LF uniquement**. À l'ouverture, une marque
BOM est retirée et les fins de ligne CR LF ou CR deviennent LF (le texte est
alors marqué modifié et réécrit au format d'ED par l'enregistrement
automatique). Un fichier qui n'est pas en UTF-8 est refusé, et le document en
cours reste ouvert.

## Menus et raccourcis

| Fichier | | Édition | | Recherche | |
|---|---|---|---|---|---|
| Nouveau | ⌘N | Annuler | ⌘Z | Rechercher et remplacer | ⌘F |
| Ouvrir | ⌘O | Rétablir | ⇧⌘Z | Suivant | ⌘G |
| Ouvrir récent | | Couper | ⌘X | Précédent | ⇧⌘G |
| Fermer (quitte ED) | ⌘W | Copier | ⌘C | Rechercher la sélection | ⌘E |
| Enregistrer | ⌘S | Coller | ⌘V | Aller à la ligne | ⌘L |
| Enregistrer sous | ⇧⌘S | Tout sélectionner | ⌘A | | |
| Renommer, Déplacer vers, Revenir à | | | | | |
| Mise en page | ⇧⌘P | | | | |
| Imprimer | ⌘P | | | | |

Présentation : Taille normale ⌘1, Taille double ⌘2. Le texte est dessiné
au pixel près, sans lissage : à ×2, chaque pixel VGA devient un carré de
2×2 points.

## Compilation

macOS 13 ou plus récent, Mac à puce Apple, Xcode (ou les Command Line Tools).

```
make          # construit ED.app
make run      # construit puis lance ED.app
make clean
```

Le numéro de version n'est défini qu'à un endroit, le fichier `VERSION` ;
le `Makefile` le recopie dans `Info.plist`. L'application est signée
« ad hoc » (`codesign -s -`), ce qui suffit pour la lancer sur le Mac qui l'a
compilée.

## Sources

| Fichier | Rôle |
|---|---|
| `src/main.m` | Point d'entrée |
| `src/EDApp.m` | Application : lancement, police, aide des menus, À propos |
| `src/EDDocument.m` | Document : lecture et écriture (UTF-8, LF), impression |
| `src/EDDocumentController.m` | Une seule fenêtre à la fois |
| `src/EDWindowController.m` | Fenêtre : texte, tailles, barre d'état, aller à la ligne |
| `src/EDStyle.h` | Couleurs, police, dimensions |
| `src/EDMenus.m` | Barre de menus (construite sans .nib) |
| `src/EDFrameView.m` | Cadre et barre de défilement façon DOS |
| `src/EDStatusBar.m` | Barre d'état |
| `src/EDLines.m` | Comptage des lignes, conversion en LF |
| `src/EDPixels.h` | Dessin au pixel près (sans lissage) |
| `Info.plist` | Description de l'application (types de documents…) |
| `fonts/` | Police PxPlus IBM VGA 8×16 et sa licence |
| `icon/` | Icône (`ED.icns`) et le script Python qui la dessine |

## Police

PxPlus IBM VGA 8×16, de *The Ultimate Oldschool PC Font Pack* par VileR
([int10h.org](https://int10h.org/oldschool-pc-fonts/)), sous licence
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Elle est
fournie telle quelle, sans modification (voir `fonts/LISEZMOI.txt`).

## Historique

- **2.3.0** — Barre d'état comme celle d'EDIT : « Editeur MS-DOS » à gauche,
  trait et `ligne:colonne` aux mêmes colonnes ; plus de compteur de mots.
- **2.2.0** — Largeur comme sous DOS : 80 colonnes en tout, cadre compris,
  soit 78 colonnes de texte, coupées à 77 (aucune lettre en dernière colonne).
- **2.1.0** — Curseur d'EDIT : souligné de deux lignes de pixels, qui clignote
  au rythme de la carte VGA, à la place du trait vertical de macOS.
- **2.0.0** — Documents NSDocument avec enregistrement automatique en place
  (versions, Renommer, Déplacer vers, réouverture au lancement), toujours une
  seule fenêtre. Barre d'état : « ED cocoa », aide des menus façon EDIT,
  nombre de mots ou contenu de la sélection. Numéro de version dans le
  fichier `VERSION`.
- **1.2.0** — Boîte de dialogue Rechercher et remplacer au lieu de la barre ;
  deux tailles (normale et double) ; dessin au pixel près, sans lissage ;
  icône ; plus de page des raccourcis (tout est dans les menus).
- **1.1.0** — Cadre façon DOS : traits semi-graphiques, nom du fichier dans le
  trait du haut, barre de défilement DOS cliquable à la place de celle de macOS.
- **1.0.0** — Premier portage Cocoa, à partir d'ED 5.0.2.
