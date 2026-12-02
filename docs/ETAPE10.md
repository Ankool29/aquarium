# Étape 10 — Effets animés (VFX PixelLab)

But : des petits effets animés en pixel art qui rendent visibles les actions et les événements du bac. Pas de recherche biologique : ce sont des effets d'image, ils ne changent pas la simulation.

## Fabrication
- PixelLab, API web `POST /v2/vfx` (le même outil que le VFX Creator du site), en artiste « lite » : 1 génération par effet. Une retouche coûte aussi 1 génération.
- La clé est donnée seulement en ligne de commande, jamais dans le dépôt.
- Chaque effet est une planche d'images (PNG + JSON), rangée dans `art/vfx/<nom>/`. Il est aussi enregistré dans « My effects » sur le compte PixelLab, où il reste retouchable avec les curseurs.
- Taille : 128 px au plus, fond transparent, couleurs douces qui vont avec le bac (eau bleu-vert, sable clair).

## Les sept effets
| Effet | Taille, durée | Où, quand |
|---|---|---|
| Onde au toucher | 96 px, 0,5 s, une fois | à l'endroit où on touche l'eau (avec la fuite de l'étape 9) |
| Nuage de nourriture | 96 px, 1 s, une fois | à la surface quand on nourrit ; les miettes qui coulent restent celles d'aujourd'hui |
| Bulles de CO2 | 32 × 128 px, en boucle | filet de fines bulles au diffuseur quand le CO2 est allumé |
| Bulle qui éclate en surface | 32 px, 0,3 s, une fois | quand une bulle du bulleur atteint la surface |
| Nuage de sable | 48 px, 0,6 s, une fois | quand un Corydoras commence à fouiller le sable (au plus un tous les 2 s par poisson) |
| Mue de crevette | 48 px, 0,6 s, une fois | à la mue d'une crevette, en jeu (pas pendant le rattrapage hors ligne) |
| Éclosion des œufs de Corydoras | 48 px, 0,6 s, une fois | quand un paquet d'œufs éclot sur la vitre |

Coût prévu : 7 générations, plus quelques retouches.

## Dans le jeu
- Un seul lecteur d'effets dans `tank.gd` : `vfx(nom, position 3D)`.
- L'effet est placé avec la projection 2.5D (taille et voile selon la profondeur) et rendu net, avec le shader du décor.
- Quand l'effet est fini, il disparaît.
- Au plus 30 effets en même temps. Au-delà de x60, seuls l'onde et la nourriture restent, pour ne pas surcharger le téléphone.

## Vérification
- Un GIF avec les sept effets dans le bac.
- Les tests existants passent.
- Le coût en générations est noté ici.

## Résultats
- 7 effets générés du premier coup : **7 générations**, sans retouche. Ils sont rangés dans `art/vfx/` et lus par `scripts/vfx.gd`.
- Ils sont aussi dans « My effects » sur pixellab.ai, sous les noms `aquarium_onde`, `aquarium_nourriture`, `aquarium_co2`, `aquarium_bulle_eclate`, `aquarium_sable`, `aquarium_mue` et `aquarium_eclosion`.
- Les effets sont affichés 1,5 fois plus grands que leur planche (la nourriture 2 fois, la bulle 1,2 fois) pour rester lisibles sur le téléphone.
- Les bulles de CO2 s'affichent quand le CO2 est allumé et que c'est le jour.
- Les tests existants passent.
