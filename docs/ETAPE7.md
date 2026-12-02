# Étape 7 — MVP jouable : un bac, boutique, vente des guppys, temps hors ligne (à valider)

Feuille de route : `CONCEPTION.md`, point 7. Les chiffres d'argent sont des choix de jeu.

## 1. Sauvegarde
- Tout le bac est enregistré dans le téléphone (`user://`) : eau, poissons (génomes, âge, gestation, réserve de sperme), plantes (tiges et nœuds), crevettes, planorbes, algues, horloge, argent, stocks.
- Sauvegarde automatique toutes les minutes et à la sortie ; chargement au lancement. Bouton « Nouveau bac » (avec confirmation).

## 2. Temps hors ligne
- À la réouverture, le bac rattrape le temps passé, en temps réel (x1), avec un plafond de **3 jours de jeu** (règle de `CONCEPTION.md`).
- Le calcul tourne sans dessin, par pas de 10 minutes : chimie, plantes, algues, faim, santé, naissances, morts. Pas de repas pendant l'absence, sauf si le distributeur automatique est acheté (voir boutique).
- Résumé au retour : « Pendant ton absence (2 j 4 h) : 12 alevins nés, 3 mangés, 1 mort (nitrites), vitre à nettoyer ».

## 3. Argent et boutique
- Départ : 50 €, le bac actuel (eau mûre, 6 guppys, 4 touffes de Rotala, 10 crevettes, 2 planorbes, lampe moyenne).
- Boutique (panneau qui s'ouvre) :
  - poissons : couple de guppys de souche (Snakeskin, Tuxedo, Red Tail, Blond, Albinos…) ;
  - crevettes (lot de 5), planorbes (lot de 2), bouture de Rotala ;
  - consommables : nourriture (boîte de 100 repas), engrais (flacon), tests de l'eau ;
  - matériel : lampe forte, CO2, distributeur automatique (nourrit une fois par jour, aussi hors ligne), pondoir.
- Ce qui était gratuit devient acheté une fois (lampe forte, CO2, pondoir) ou consommé (nourriture, engrais, tests).

## 4. Tests de l'eau
- Le panneau actuel (valeurs exactes) devient un achat consommable, comme le prévoit `CONCEPTION.md` :
  - bandelettes (bon marché) : valeurs arrondies par paliers, comme une vraie bandelette ;
  - gouttes (plus cher) : valeur précise d'un paramètre.

## 5. Vente des guppys
- Bouton « Vendre » sur la fiche d'un guppy adulte en bonne santé.
- Prix selon : sexe (les mâles colorés valent plus), longueur de queue, motifs présents (plus un motif est rare dans le bac, plus il vaut), taille, santé, consanguinité (forte = décote). Fourchette : 0,50 € à ~8 € par poisson.
- Les crevettes et planorbes se revendent aussi, à petit prix (le surplus de planorbes ne vaut presque rien).

## 6. Écran
- Les boutons sont regroupés en onglets en bas de l'écran pour le téléphone : Soins (nourrir, eau, vitre, filamenteuses), Plantes (taille, engrais, boutures), Boutique, Tests, Vitesse. Argent affiché en haut.

## Vérification
- Test sans écran : sauvegarder, recharger, comparer l'état ; simuler 3 jours d'absence et vérifier le résumé.
- Rendu Xvfb des onglets et de la boutique.

## Hors étape
Plusieurs bacs, quêtes ou concours, couleurs des crevettes et nouvelles souches de guppy (`IDEE_COULEURS.md`).

## Vérifié (tools/test_save.gd)
Bac de 20 jours sauvegardé, fermé « depuis 2 jours », rouvert : argent, stocks, matériel, tests, génomes et réserves de sperme des 8 guppys, 32 crevettes et planorbes, tiges des plantes retrouvés ; 2 jours rattrapés, 2 repas pris par le distributeur, résumé affiché.
