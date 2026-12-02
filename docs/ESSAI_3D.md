# Essai 3D (prototype, demandé par le joueur)

Question : garder les animaux et les plantes en sprites PixelLab dans un décor en vraie 3D, vu de trois-quarts par une caméra fixe.
Ouverture : Menu → « Essai 3D ». Le jeu n'est pas modifié.

- `scenes/essai3d.tscn`, `scripts/essai3d.gd` : bac 60 × 32 × 30 cm en verre, cadre noir, eau teintée, rampe, meuble, mur ; sable en relief ; roche ; lumière du dessus avec ombres.
- Caméra fixe : 28° sur le côté, 24° au-dessus.
- Sprites tournés vers la caméra ; la vue (parmi 8) dépend du cap du poisson vu de la caméra. Queue qui ondule (`shaders/sprite3d.gdshader`), ombre ronde sur le sable (`shaders/blob_shadow.gdshader`).
- Crevettes qui marchent sur le relief du sable ; touffes de Rotala : tiges en fines boîtes, feuilles PixelLab en plans tournés vers la caméra, qui se balancent.
- Sable en grains de pixel art avec reflets de lumière mouvants (`shaders/sand3d.gdshader`).

Pas dans l'essai : couleurs génétiques des guppys, simulation (eau, croissance, reproduction), interface.
