# Étape 7 bis — graphismes de l'interface (à valider)

Demande du joueur : de petites icônes à la place des boutons carrés, et un aperçu des poissons dans la boutique.
Maquette : icônes PixelLab d'essai sur une capture du jeu (`apercu_interface.png`).

## Contenu
- **Icônes PixelLab** 32×32, affichées à 64 px (×2, pixels nets), même style pour toutes (~25) :
  - onglets : soins, plantes, boutique, tests ;
  - soins : nourrir, eau, vitre (raclette), filamenteuses (pince) ;
  - plantes : taille (ciseaux), engrais, CO2, lumière (faible / moyen / fort), jeter les boutures ;
  - tests : bandelette, pipette ;
  - haut : vitesse (sablier), argent (pièce), menu (engrenage) ;
  - fiche : gènes (ADN), pondoir, vendre (pièce), retirer (épuisette).
- **Boutons** : carrés arrondis translucides bleu-vert foncé, icône au centre, petit texte dessous, pastille orange pour le stock restant (repas, engrais, bandelettes, gouttes). Grisés quand l'action est impossible.
- **Boutique** en cartes : aperçu, nom, prix en pastille ; carte grisée si l'argent manque ou si le matériel est déjà acheté.
  - couples de guppys : le mâle et la femelle dessinés avec le vrai shader de couleurs de leurs gènes, la queue qui ondule ;
  - crevettes, planorbes, bouture : leurs sprites du jeu ;
  - objets : leurs icônes.
- **Panneaux** (fiche du poisson, tests, résumé d'absence, boutique) : même fond arrondi translucide.
- Un seul thème Godot pour tout (`scripts/ui_theme.gd`).

## Hors étape
Police pixel, sons de l'interface, animations des boutons.
