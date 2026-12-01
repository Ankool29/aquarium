# Aquarium — notes pour Claude

Jeu mobile de simulation d'aquarium d'eau douce : régler l'eau, le substrat et la lumière, choisir des espèces compatibles, élever et sélectionner des guppys.
Cœur du projet : la génétique des poissons (guppys). L'eau est simulée par bilans chimiques. Les plantes sont seulement cohérentes (pousse, taille, bouturage, ramification). Les poissons n'ont ni apprentissage ni biologie avancée.
Godot 4.7, GDScript, écran en paysage, cible mobile (Galaxy S25 Ultra), rendu 2.5D avec sprites PixelLab. Le joueur parle français : réponses, commentaires et docs en français.

## Façon de travailler
- Applique la skill `ponytail` sur toute tâche de code si elle est disponible : plus petit changement qui règle le problème.
- Aucun code sans cahier d'étape validé par le joueur.
- Ne lis que les fichiers utiles à la tâche. Commence par ce plan, pas par une exploration du dépôt.
- Réponses courtes : ce qui a changé et comment le tester, sans récapituler chaque étape.
- Chaque système (eau, substrat, lumière) et chaque nouvelle espèce passe d'abord par une recherche approfondie et sourcée, consignée dans `docs/`, avant d'être codé.
- Poissons : nage fluide (sous-pixel, 60 i/s, corps qui ondule par shader), sprites assez grands, jamais de « bouillie de pixels ».
- Mets à jour `docs/A_CORRIGER.md` quand un défaut connu est corrigé ou découvert.
- Ne jamais mettre la clé PixelLab dans le dépôt (dépôt public).

## Plan du code
- `scripts/water_sim.gd` (`WaterSim`) : chimie de l'eau par bilans (azote en mg/L de N, temps en jours) : cycle de l'azote, bactéries AOB/NOB, O2, CO2, KH, pH, chlorure ; actions du joueur.
- `scripts/chart.gd` (`Chart`) : courbe défilante.
- `scripts/main.gd` : banc d'essai de l'étape 1 (courbes, vitesses du temps, boutons). Scène : `scenes/main.tscn`.
- `scripts/depth_view.gd` (`DepthView`) : projection 2.5D (x, hauteur, profondeur) -> écran, échelle, voile d'eau, ordre d'affichage.
- `scripts/fish.gd` (`Fish`) : nage 3D d'un poisson (cap qui tourne, 8 vues PixelLab dans `art/guppy/`, effort, inclinaison, ombre), pilote `shaders/fish_swim.gdshader` (ondulation + rendu net à toute échelle). Décor : `shaders/pixel_sharp.gdshader`.
- `scripts/guppy.gd` (`Guppy`, hérite de `Fish`) : besoins (faim, santé selon l'eau) et comportement par priorités (surface, nourriture, repos, poursuite et parade, banc). Sprites femelle dans `art/guppy_f/` (vues de face et de dos inversées).
- `scripts/tank.gd` : le bac vivant : chimie `WaterSim`, horloge et vitesses, jour et nuit, nourriture, guppys, interface (nourrir, eau, tests, poisson sélectionné), décor, bulles. Scène principale : `scenes/tank.tscn`. Sprites PixelLab dans `art/`.
- `tools/test_guppy.gd` : deux semaines de bac en accéléré sans écran (`godot --headless --fixed-fps 60 --script res://tools/test_guppy.gd`).
- `tools/test_water.gd` : vérification des critères de l'eau sans écran (`godot --headless --script res://tools/test_water.gd`).

## Ailleurs
- `docs/CONCEPTION.md` : décisions de conception.
- `docs/RECHERCHE_EAU.md` : chiffres sourcés pour l'eau, le substrat et la lumière.
- `docs/RECHERCHE_GUPPY.md` : eau, corps, reproduction, comportement et génétique du guppy, sourcés.
- `docs/ETAPEx.md` : cahiers d'étape. Lis seulement le cahier de l'étape en cours.

## Test
Le joueur teste sur téléphone : `git pull` puis ouverture dans l'éditeur Godot Android.
Aperçu visuel possible sans téléphone : `xvfb-run` + `--rendering-method gl_compatibility --write-movie`. Si Godot n'est pas installé dans l'environnement de Claude, le télécharger depuis les versions GitHub de godotengine pour vérifier les scripts sans écran ; sinon vérifier la syntaxe à la relecture.
