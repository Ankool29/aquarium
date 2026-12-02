# Étape 8 — premières nouvelles espèces (validée)

Recherche : `RECHERCHE_ESPECES_1.md`. Quatre espèces, chacune vendue en boutique avec sa fiche d'élevage.

## Endler (poisson, génétique)
- Même génome que le guppy, plus un **indice d'espèce** (part Endler de 0 à 1), moyenne des deux parents : hybrides fertiles, croisements guppy × Endler possibles dans le bac.
- Plus petit (≈ 2,5 cm), portées de 5 à 25 petits tous les ~23 jours, maturité plus rapide ; valeurs intermédiaires chez les hybrides.
- Mâles colorés par les mêmes gènes que le guppy (motifs liés au Y) ; souches Endler pures en boutique.
- Sprites : ceux du guppy, réduits ; à refaire avec PixelLab seulement si ça ne passe pas.
- Vente : une lignée Endler pure (indice ≥ 0,95) vaut plus qu'un hybride.

## Corydoras bronze (poisson de fond)
- Sprites PixelLab, 8 vues comme les guppys ; nage près du sable, fouille le sol (paillettes tombées, restes), remonte parfois respirer à la surface.
- Grégaire : santé qui baisse s'ils sont moins de 6.
- Eau 25–28 °C idéale ; vit de 5 à 10 ans et plus.
- Ponte : déclenchée par un grand changement d'eau (25 % ou plus) chez des adultes bien nourris ; position en « T », 100 à 200 œufs collés sur la vitre (visibles), dont une partie mangée par les adultes ; éclosion en 3 à 7 jours selon la température ; petits au fond.
- Vendu par 6.

## Vallisneria (plante en rubans)
- Nouvelle forme de plante : rosette de rubans dessinés (pas de sprite), qui montent jusqu'à la surface et s'y couchent en ondulant.
- Nouveaux pieds par stolons sous le sable, à quelques centimètres : le massif s'étend tout seul, à éclaircir (toucher un pied en mode Taille pour l'arracher).
- Pousse rapide en eau dure, freinée si le KH est bas ; prend nitrates et phosphates comme la Rotala.

## Mousse de Java (refuge)
- Coussin de mousse (sprites PixelLab) posé sur la roche ou le sable, qui grossit lentement selon la lumière (1 à 4 cm par mois) ; se taille.
- Plus il y a de mousse, moins les alevins et bébés crevettes sont mangés ; elle produit du biofilm pour les crevettes.

## Vérification
- `tools/test_genome.gd` : croisements guppy × Endler (indice moyen, fertilité).
- Nouveau test sans écran : ponte des Corydoras après changement d'eau, extension de la Vallisneria, effet de la mousse sur les alevins mangés.
- Rendu Xvfb du bac avec les quatre espèces.

## Hors étape
Platy, porte-épée, Otocinclus, autres plantes de `IDEES_ESPECES.md`.

## Vérifié (tools/test_species.gd, 40 jours)
- Corydoras : ponte au premier changement d'eau (≈ 380 œufs en paquets sur la vitre), un peu plus de la moitié mangés par les adultes, ~25 petits éclos ; ponte suivante 10 jours plus tard.
- Vallisneria : rubans de 18 cm en 40 jours (~0,7 cm/jour), premiers stolons ; pousse qui ralentit quand le KH tombe sous 3.
- Mousse : 3 cm → 7,6 cm en 40 jours en lumière moyenne.
- Endler : hybrides guppy × Endler dès la première portée ; quelques Endler purs quand deux Endler s'accouplent.
- Sauvegarde : Corydoras, Vallisneria et mousse retrouvés après rechargement (`tools/test_save.gd`).
