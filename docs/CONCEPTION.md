# Conception — décisions validées

Source complète : étude de faisabilité (doc Claude « Étude de faisabilité — Simulation d'aquarium mobile »), annotée par le joueur le 1er décembre 2026.

## Priorités
1. **Génétique des poissons** (guppys) : cœur du jeu. Gènes liés au Y (passent du père aux fils), au X, gènes ordinaires souvent récessifs, traits additifs (taille, intensité des couleurs, forme de la caudale), coût de la consanguinité.
2. **Eau, substrat, lumière** : simulés par bilans chimiques globaux (pas de mécanique des fluides), réalistes et sourcés.
3. **Poissons** : besoins simples (faim, stress, envie de se reproduire, santé) et choix d'action par priorités, banc par boids. Pas d'apprentissage, pas de cerveau, pas de biologie avancée.
4. **Plantes** : cohérentes seulement (pousse, taille, bouturage, ramification), version très simplifiée des principes du bonsaï, feuilles en sprites.

## Règles
- Recherche approfondie et sourcée avant de coder chaque système et chaque espèce.
- Rythme lent et contemplatif, temps accélérable, temps qui continue jeu fermé avec un plafond.
- Le joueur ne voit pas les valeurs de l'eau directement : il utilise des tests (bandelettes imprécises, gouttes précises).

## Rendu
- Scène 3D Godot (vraie profondeur) peuplée de sprites PixelLab, caméra de face qui pivote d'environ 30° au plus.
- Poissons en couches (corps, caudale, dorsale, masques de motifs) en niveaux de gris, coloriées par les gènes via shader.
- Exigence : nage fluide et poissons nets. Sprites de 96 à 128 px pour un guppy adulte, affichés sans réduction ; 3 ou 4 plans de profondeur à échelle fixe ; positions au sous-pixel à 60 i/s, virages en courbe ; corps posé sur une bande déformable qui ondule par shader.

## Feuille de route
1. Chimie de l'eau seule (recherche faite : `RECHERCHE_EAU.md`).
2. Prototype visuel : coin de bac + guppy en couches, nage fluide.
3. Recherche guppy, puis guppys vivants.
4. Génétique et reproduction des guppys.
5. Une plante cohérente (à tiges).
6. Recherche puis espèces utiles (Neocaridina, un escargot), algues.
7. MVP jouable : un bac, boutique, vente des guppys, temps hors ligne.
