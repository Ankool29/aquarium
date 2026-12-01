# Étape 5 — une plante cohérente : la Rotala (lancée par le joueur)

Recherche : `RECHERCHE_PLANTE.md`. Le joueur veut des plantes cohérentes (pousse, taille, bouturage, ramification), pas une botanique exacte.

## Contenu
- **Touffes de Rotala** simulées (4 au départ) à la place des sprites fixes. Chaque tige est une suite de nœuds portant une paire de feuilles PixelLab (paires croisées : une sur deux vue de profil).
- **Pousse** pendant l'éclairage seulement, selon la loi du minimum : lumière au sommet de la tige, CO2, azote, phosphore, potassium, fer, température. Au plus ~0,7 cm/jour en moyenne (lumière forte, CO2, engrais).
- **Lumière** : réglage faible / moyen / fort (60 / 120 / 220 µmol à la surface), atténuée avec la profondeur ; éclairage de 10 h à 19 h.
- **Forme** : entre-nœuds plus longs en lumière faible (tiges dégingandées) et au chaud ; ramifications spontanées quand la plante pousse vite ; arrivée à la surface, la tige s'étale.
- **Taille** (bouton « Taille ») : toucher une tige coupe au-dessus du nœud touché ; deux pousses repartent sous la coupe ; le haut devient une bouture qui flotte.
- **Bouturage** : toucher le sable replante une bouture flottante (dans la touffe voisine ou en nouvelle touffe) ; elle pousse au ralenti la première semaine, le temps de s'enraciner.
- **Couleur et carences** : sommets rouges sous lumière forte et nitrates bas ; vieilles feuilles qui jaunissent puis tombent en manque d'azote ; trous et jaunissement en manque de potassium ; jeunes feuilles pâles en manque de fer ; bas de tige dégarni à l'ombre. Les feuilles tombées pourrissent dans l'eau.
- **Eau** : nouvelles valeurs PO4, K, Fe ; les plantes prennent l'azote (d'abord l'ammonium), le phosphore, le potassium et le fer, produisent de l'oxygène et consomment du CO2 ; « Engrais » (dose complète) ; « CO2 » (injection pendant l'éclairage, ~25-30 mg/L) ; le pH baisse avec le CO2.
- Tests d'eau : PO4, K, Fe, CO2, nombre de tiges, vitesse de pousse, et ce qui freine les plantes.

## Hors étape
Substrat nourricier (sol technique), autres espèces de plantes, algues (étape 6), ombre portée des plantes sur les poissons.

## Vérifié (tools/test_plants.gd, 20-30 jours)
- Sans CO2, lumière moyenne, sans engrais : ~0,17 cm/jour, freinée par le fer.
- CO2, lumière forte, engrais deux fois par semaine : ~0,6 cm/jour, freinée par la lumière en bas des touffes ; CO2 ~13 mg/L, pH ~7,1.
- `tools/test_prune.gd` : une coupe donne +2 pousses et une bouture ; toucher le sable la replante.
