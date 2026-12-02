# Étape 9 — Comportements plus vivants

But : que les comportements naissent des rencontres entre poissons, et non d'un calcul sur tout le bac. Sources : `docs/RECHERCHE_COMPORTEMENT.md`.

## 1. Banc par voisins proches (guppys, Endler, Corydoras)
- Chaque poisson ne voit que ses voisins à moins de 160 px (*choix de jeu*), et au plus les 6 plus proches.
- Trois zones, selon Couzin :
  - répulsion à moins d'une longueur de corps (déjà fait par `_separate`) ;
  - alignement jusqu'à 3 longueurs : il prend un peu le cap moyen de ses voisins ;
  - attraction au-delà : il va vers leur centre.
- Comme mesuré par Herbert-Read, il règle surtout sa distance en accélérant ou en freinant.
- La fonction `school_center` (centre de tout le bac) disparaît. Un poisson isolé cherche le voisin le plus proche qu'il voit.
- Les guppys préfèrent les guppys, les Corydoras préfèrent les Corydoras. Un Endler compte comme un guppy.
- Ce qui doit en sortir sans être écrit : plusieurs petits bancs qui se forment, se rejoignent ou se séparent.

## 2. Chasse visible des alevins
- Le tirage horaire actuel décide maintenant d'une **tentative** de chasse, plus d'une mort :
  - un adulte de 2,5 cm ou plus part vers un alevin qu'il voit, à moins de 120 px ;
  - l'alevin repère le chasseur à 70 px et fuit vers la plante ou la mousse la plus proche ;
  - s'il l'atteint, il est sauvé, car il est caché ;
  - le chasseur le mange s'il arrive à moins de 10 px, et abandonne au bout de 4 s.
- La couverture végétale protège donc par la géométrie : plus il y a de plantes, plus le refuge est près.
- La faim rend plus chasseur, comme chez Barki : la probabilité de tentative est multipliée par 1 + faim.
- Hors ligne, ou au-delà de x60, aucune chasse n'est jouée : le tirage reste instantané, avec un taux de réussite selon la couverture, comme aujourd'hui.
- Un test règle le taux de tentatives pour que les pertes restent proches des pertes actuelles.

## 3. Fuite quand on touche la vitre
- Toucher l'eau hors d'un poisson, sans outil actif, provoque une fuite rapide (C-start) chez les poissons à moins de 250 px :
  - le corps se plie fort (shader) ;
  - le poisson file à l'opposé du point touché, à 1,5 × sa vitesse maximale, pendant 0,6 à 1 s.
- Après la fuite, le banc reste agité pendant 30 s, comme chez Bode : les poissons réfléchissent plus souvent (0,15 s au lieu de 0,4 s) et se serrent.
- Les Corydoras plongent au sol. Les crevettes reculent d'un bond (*choix de jeu*). Les escargots ne réagissent pas.
- Accoutumance :
  - chaque toucher dans les 5 minutes réduit la réaction (× 0,5) ;
  - après 5 minutes sans toucher, la réaction redevient complète.

## 4. Femelles harcelées
- Chaque femelle a un **stress** de 0 à 1 :
  - chaque parade le monte de 0,02 ;
  - chaque tentative en douce le monte de 0,05, car elle coûte plus cher (Yang) ;
  - il redescend de moitié en 6 h (*choix de jeu*).
- Effets du stress :
  - une femelle courtisée évite les mâles : son point de destination s'éloigne d'eux, vers d'autres femelles ou les plantes (Darden & Croft) ;
  - au-dessus de 0,5, elle mange moins bien : elle ne vise pas une miette quand un mâle est à moins de 40 px ;
  - au-dessus de 0,7 pendant plus de 2 jours, sa santé baisse un peu et ses portées sont un peu plus petites (*choix de jeu*).
- Avec autant de mâles que de femelles, l'effet doit rester presque nul, comme chez Jerry. Il se voit surtout avec 2 mâles ou plus par femelle.
- La fiche de la femelle affiche « harcelée » quand son stress dépasse 0,5. Le conseil d'élevage de la boutique le mentionne.

## 5. Ordre à la mangeoire
- Quand deux poissons visent la même miette, le plus gros la prend :
  - le plus petit change de cible s'il est moins près que le gros de 20 % ;
  - quand deux poissons sont à portée de la même miette, `try_eat` la donne au plus gros.
- Quand la nourriture manque, les alevins et les mâles, plus petits, mangent moins et grandissent moins vite. Cela doit émerger sans être écrit.

## Vérification
- Nouvel outil `tools/test_behavior.gd`, sans écran, qui mesure :
  - le nombre de bancs (groupes de poissons proches) au fil du temps ;
  - la survie des alevins sans plantes, avec quelques plantes et avec beaucoup de plantes ;
  - la nourriture prise par les femelles avec 1 mâle pour 2 femelles, puis 3 mâles pour 1 femelle ;
  - la part de nourriture par taille, avec repas rares.
- GIF de la fuite au toucher et d'une chasse.
- Les tests existants doivent passer : `test_guppy`, `test_species`, `test_touch`, `test_save`.

## Hors étape
- Chasse des bébés crevettes et des alevins de Corydoras : le tirage reste tel quel.
- Territoire, mémoire des lieux, apprentissage : rien de tout cela.

## Résultats (tools/test_behavior.gd)
- Bancs : 1 à 4 groupes qui se forment, se séparent et se rejoignent en une minute ; voisin le plus proche 65 à 100 px.
- Chasse (60 tentatives) : sans plantes 100 % des alevins pris, plantes de départ 63 %, beaucoup de plantes 15 % ; le tirage hors écran donne 100 / 65 / 15 %. La cachette d'une touffe grandit avec ses tiges (25 px + 3 par tige, 60 px au plus).
- Harcèlement : 1 mâle pour 2 femelles, stress 0 ; 3 mâles pour 1 femelle, stress 1 après 3 jours, santé plafonnée à 80 %, et 7,5 miettes par femelle sur 6 repas au lieu de 9,8.
- Mangeoire, repas rares : grandes femelles 4 à 7 miettes, mâles 1 à 2, jeunes moins de 1.
- Écarts au cahier : la gêne immédiate (parades) dure ~20 s et règle la fuite et le repas ; le stress durable suit le rapport mâles / femelles (sinon il dépendrait de la vitesse du jeu). Pour suivre la proie, un poisson pressé plonge franchement et ne freine plus à l'arrivée.
