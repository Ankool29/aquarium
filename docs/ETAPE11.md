# Étape 11 — Revue du code et optimisations

But : que le bac reste fluide sur le téléphone quand il est plein (80 guppys, 40 Corydoras, crevettes), sans rien changer au jeu.

## Mesures (bac de test : 60 guppys, 24 Corydoras, 12 bestioles, sans écran, sur PC)
| Poste | Temps |
|---|---|
| Image complète à x1 (scripts seuls) | 3,8 ms |
| Image complète à x3600 | 5,0 ms |
| Écartement entre poissons (`_separate`), à chaque image | 1,0 ms |
| Nage des 84 poissons (`_process`) | 1,5 ms |
| Chimie et vie (`_sim_step`), une fois par pas | 1,5 ms |
| Recherche des voisins, pour tous les poissons | 1,7 ms (étalée sur 0,4 s) |
| **Repas : recherche des miettes par 60 guppys** | **9,3 ms d'un coup** |

Sur le téléphone, GDScript est sans doute 2 à 3 fois plus lent : un repas peut faire sauter des images. Le rendu des plantes ne se mesure pas sans écran.

## Ce que je corrige
1. **Repas** :
   - la liste des poissons affamés est faite une fois par image, au lieu d'être refaite par chaque poisson pour chaque miette ;
   - la règle « le plus gros d'abord » ne compare que les 3 miettes les plus proches.
2. **Poissons qui réfléchissent tous en même temps** : le délai de réflexion démarre au hasard (0 à 0,4 s). Les poissons ne pensent plus tous sur la même image, ce qui supprime les pics.
3. **Écartement et voisins** : une grille de cases de 80 px pour ne comparer que les poissons proches. Le comportement reste le même, avec environ 5 fois moins de calculs dans un bac plein.
4. **Petits gaspillages à chaque image** :
   - les œufs de Corydoras recréent un tirage au sort à chaque dessin : leurs positions sont calculées une fois à la ponte ;
   - les coussins de mousse sont replacés à chaque image : ils ne le seront plus que quand ils grandissent ;
   - la Vallisneria redemande un dessin à chaque pas de chimie : ce n'est plus fait qu'une fois par image.
5. **Plantes** : elles sont redessinées 30 fois par seconde pour leur balancement. Je passe à 20 fois par seconde ; le balancement est lent, la différence ne se verra pas.
6. **Compteur de performance** : dans le panneau Infos, une ligne « i/s et ms par image ». Tu pourras me donner les vrais chiffres du téléphone.
7. **Banc d'essai** : `tools/bench.gd` refait les mesures ci-dessus, avant et après.

## Ce que je ne fais pas (à décider plus tard)
- Découper `tank.gd` (2 233 lignes) : sortir l'interface et la boutique (environ 760 lignes) dans `scripts/tank_ui.gd`. Le code serait plus facile à suivre, mais le changement est gros, sans effet pour le joueur et avec un risque de casse.
- Je n'ai trouvé aucune fonction inutilisée.

## Vérification
- `tools/bench.gd` avant et après : le repas doit tomber sous 2 ms, l'image complète baisser.
- Les tests passent : `test_behavior` (mêmes bancs, chasses et ordre à la mangeoire), `test_guppy`, `test_species`, `test_save`, `test_touch`.

## Résultats (tools/bench.gd, même bac)
| Poste | Avant | Après |
|---|---|---|
| Image complète à x1 | 3,8 ms | 2,7 à 2,9 ms |
| Image complète à x3600 | 5,0 ms | 3,4 à 3,9 ms |
| Repas, 60 guppys d'un coup | 9,3 ms | 1,7 ms ; et les guppys ne réfléchissent plus tous sur la même image |
| Écartement | 1,0 ms | 0,6 à 0,9 ms (le bac est petit pour la grille) |
| Voisins, tous les poissons | 1,7 ms | 1,4 à 1,8 ms, étalés |

- `sort_custom` (tri avec une fonction) est lent en GDScript : les 3 miettes et les 6 voisins les plus proches sont maintenant choisis à la main.
- Défauts trouvés et corrigés pendant la revue :
  - la Vallisneria ne se balançait pas à x1, car elle n'était redessinée qu'à chaque pas de chimie, soit toutes les 10 minutes de jeu ;
  - après un rechargement, l'heure du dernier toucher était reprise de l'ancienne partie, ce qui affaiblissait à tort la première fuite.
- Les tests passent. Les chasses restent dans la marge du hasard : sur trois essais, plantes de départ 55 à 60 %, beaucoup de plantes 18 à 23 %, sans plantes 98 à 100 %.
