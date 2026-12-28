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
- `scripts/depth_view.gd` (`DepthView`) : projection 2.5D en perspective (échelle en 1/distance, sol qui converge vers un horizon) : (x, hauteur, profondeur) -> écran, profondeur du sable touché (`depth_at`), voile d’eau, ordre d’affichage. Bande de sable de 190 px avec la tranche vue à travers la vitre avant (`shaders/sand.gdshader`).
- `scripts/fish.gd` (`Fish`) : nage 3D d'un poisson (cap qui tourne, 8 vues PixelLab dans `art/guppy/`, effort, inclinaison, ombre), pilote `shaders/fish_swim.gdshader` (ondulation, tramage entre deux vues voisines pendant les virages, rendu net à toute échelle). Décor : `shaders/pixel_sharp.gdshader`.
- `scripts/genome.gd` (`Genome`) : génome du guppy (X/Y, gènes liés au sexe exprimés chez le mâle, récessifs de fond, caractères à plusieurs gènes, charge de consanguinité), croisement, phénotype en clair, génotype.
- `scripts/guppy.gd` (`Guppy`, hérite de `Fish`) : besoins, santé selon l'eau, comportement, croissance, maturité, accouplement, réserve de sperme, gestation, couleurs du shader selon les gènes. Sprites femelle (et alevins) dans `art/guppy_f/`.
- `scripts/plant.gd` (`StemPlant`) : touffe de Rotala : tiges = nœuds + entre-nœuds, pousse (loi du minimum), ramification, taille (`cut`), bouture (`plant_cutting`), état des feuilles (carences, rouge), dessin (tiges + feuilles PixelLab `art/rotala/` via `shaders/leaf.gdshader`).
- `scripts/tank.gd` : le bac vivant : chimie `WaterSim`, horloge et vitesses, jour et nuit, nourriture, fondateurs, crevettes et planorbes (broutage, éclosions, bébés crevettes mangés), algues, choix de la femelle (`try_mate`), naissances, alevins mangés, pondoir, fiche (gènes, pondoir, vendre, retirer), bouton Outils qui déploie le bouton Infos (compteurs) et les onglets Soins / Plantes / Boutique / Tests, plantes (taille, boutures, engrais, CO2, lumière), décor, bulles. Scène principale : `scenes/tank.tscn`. Sprites PixelLab dans `art/`.
- `scripts/critter.gd` (`Critter`) : crevette Neocaridina et planorbe : marche d'un point de broutage à l'autre (sable, roche, plantes, vitre du fond), croissance, faim, santé selon l'eau (NH3, NO2, GH, pH, température), mue, femelle grainée, pontes d'escargot. Sprites `art/shrimp/` (vues `rot_*`, marche `walk_<direction>_<image>`), `art/snail/`.
- `scripts/cory.gd` (`Cory`, hérite de `Fish`) : Corydoras bronze : fouille le sable en groupe, remonte respirer, mange restes et pastilles (`tank.scavenge`), santé selon l'eau et le groupe, ponte après un grand changement d'eau (`cory_spawn`, œufs `cory_eggs` sur la vitre). Sprites `art/cory/`.
- `scripts/vallis.gd` (`Vallis`) : pied de Vallisneria : rubans dessinés qui montent et se couchent en surface, pousse (lumière, azote, phosphore, KH), stolons, arrachage en mode Taille.
- Mousse de Java : coussins `mosses` (dans `tank.gd`, sprites `art/moss/`) qui grossissent selon la lumière, cachent les petits (`cover()`) et nourrissent le biofilm.
- Endler : part Endler `Genome.wingei` (moyenne des parents, hybrides fertiles) qui règle taille, maturité, portées et gestation dans `guppy.gd`.
- `scripts/algae.gd` (`Algae`) : diatomées, film vert, filamenteuses (mg), silicates, biofilm ; pousse selon lumière, nutriments, CO2 et vigueur des plantes ; broutage. Vitre : `shaders/algae_glass.gdshader`.
- `scripts/economy.gd` (`Economy`) : argent de départ, stocks, catégories, articles et souches de la boutique avec leurs conseils d'élevage, prix de vente des guppys (queue, rareté des motifs, santé, consanguinité), lectures des bandelettes et des gouttes.
- `scripts/ui_theme.gd` (`UiTheme`) : thème de l'interface (boutons et panneaux arrondis translucides, pastilles). Icônes PixelLab 64 px dans `art/ui/` ; boutons à icône `_ibtn`, pastilles de stock `_badge`, boutique par catégories (`_shop_show`), cartes `_card` et fiche de droite `_shop_select` (aperçu des couples de guppys avec le shader de leurs gènes, conseil, Acheter) dans `tank.gd`.
- `scripts/vfx.gd` (`Vfx`) : effets animés PixelLab de l'étape 10 (planches `art/vfx/`, faits avec l'API `/v2/vfx`), joués par `tank.vfx(nom, position 3D)` : onde au toucher, nourriture, bulles de CO2, bulle qui éclate, sable des Corydoras, mue, éclosion.
- `scripts/save_game.gd` (`SaveGame`) : copie des variables simples d'un objet, écriture dans `user://bac.save`. Le bac (`tank.gd`) sauvegarde chaque minute et à la sortie, recharge au lancement et rattrape le temps passé jeu fermé (x1, 3 jours au plus, `_catch_up`) avec un résumé.
- `tools/test_behavior.gd` : étape 9, bancs par voisins (`neighbours`), chasse des alevins (`hunt`, `refuge`, `hidden`), harcèlement (`harass`, `stress`), ordre à la mangeoire, en x1 sans écran. Toucher l'eau : `tap_glass` (fuite `startle`, accoutumance).
- `tools/bench.gd` : performances d'un bac plein, temps par image et par poste (`_build_grid` : grille des poissons et liste des affamés, refaites à chaque image).
- `tools/test_save.gd` : sauvegarde, rechargement, 2 jours d'absence (`-- save`). Les outils `--script` partent d'un bac neuf sans sauvegarde ni boutique, sauf avec `-- save` ; option `-- nosave` pour un rendu.
- `tools/test_species.gd` : Corydoras, Vallisneria, mousse, Endler et hybrides en accéléré (`-- jours`).
- `tools/test_inverts.gd` : crevettes, planorbes et algues en accéléré (`-- jours lampe co2 repas_par_jour`).
- `tools/test_guppy.gd` : bac en accéléré sans écran, population et phénotypes (`godot --headless --fixed-fps 60 --script res://tools/test_guppy.gd -- 150`).
- `tools/test_plants.gd` : pousse des plantes selon CO2 / lumière / engrais (`-- jours co2 lumière engrais`).
- `tools/test_prune.gd` : taille et replantation au toucher (avec `xvfb-run`).
- `tools/test_genome.gd` : hérédité (Y vers les fils, échanges X-Y, proportions mendéliennes).
- `tools/test_touch.gd` : toucher un poisson (avec `xvfb-run` et une fenêtre 1280x720).
- `tools/test_water.gd` : vérification des critères de l'eau sans écran (`godot --headless --script res://tools/test_water.gd`).

## Ailleurs
- `docs/CONCEPTION.md` : décisions de conception.
- `docs/RECHERCHE_EAU.md` : chiffres sourcés pour l'eau, le substrat et la lumière.
- `docs/RECHERCHE_PLANTE.md` : Rotala : croissance, taille, couleur, carences, photosynthèse, sourcés.
- `docs/RECHERCHE_INVERTEBRES_ALGUES.md` : crevette Neocaridina, planorbe, algues, sourcés.
- `docs/RECHERCHE_ESPECES_1.md` : Endler, Corydoras bronze, Vallisneria, mousse de Java, sourcés.
- `docs/RECHERCHE_COULEURS.md` : génétique des couleurs des crevettes, gènes des souches domestiques de guppy, sourcés.
- `docs/RECHERCHE_COMPORTEMENT.md` : bancs, cannibalisme et refuges, fuite et accoutumance, harcèlement, compétition selon la taille, sourcés.
- `docs/RECHERCHE_GUPPY.md` : eau, corps, reproduction, comportement et génétique du guppy, sourcés.
- `docs/ETAPEx.md` : cahiers d'étape. Lis seulement le cahier de l'étape en cours.

## Test
Le joueur teste sur téléphone : `git pull` puis ouverture dans l'éditeur Godot Android.
Aperçu visuel possible sans téléphone : `xvfb-run` + `--rendering-method gl_compatibility --write-movie`. Si Godot n'est pas installé dans l'environnement de Claude, le télécharger depuis les versions GitHub de godotengine pour vérifier les scripts sans écran ; sinon vérifier la syntaxe à la relecture.
