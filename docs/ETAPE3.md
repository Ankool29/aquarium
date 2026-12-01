# Étape 3 — guppys vivants (lancée par le joueur)

Recherche faite avant de coder : `RECHERCHE_GUPPY.md`.

## Contenu
- 3 mâles (~3 cm) et 3 femelles (~5 cm, sprite PixelLab dédié, 8 vues). Masse d'après FishBase (0,4 g et 2 g).
- Le bac utilise la vraie chimie de l'étape 1 : les poissons respirent et excrètent selon leur masse, la nourriture mangée et perdue fait de l'ammoniaque. Eau déjà cyclée au départ.
- Temps de jeu x1, x60, x600 ; lumière de 9 h à 21 h (la scène s'assombrit la nuit).
- Besoins : faim (ration quotidienne ≈ 3 % du poids), santé.
- Santé selon l'eau : NH3 calé sur la CL50 96 h du guppy (1,03 mg/L mâle, 1,34 femelle), nitrites au-delà de 0,1 mg/L (le sel protège), température hors 22–28 °C, pH hors 6,8–8,4, oxygène sous 2 mg/L, jeûne prolongé. Guérison lente en bonne eau.
- Comportement par priorités : manque d'oxygène → surface ; nourriture → elle est chassée ; nuit ou maladie → repos près du fond ; mâles → poursuite des femelles et parade en S (sigmoïde) de près ; sinon nage en groupe lâche dans le haut et le milieu de l'eau.
- Poisson mort : il coule ventre en l'air et son corps pourrit dans l'eau.
- Interface : Nourrir (15 paillettes qui coulent), Changer 25 % d'eau, Tests d'eau, toucher un poisson pour voir sexe, santé, faim et ce qui le fait souffrir.

## Hors étape
Reproduction et génétique (étape 4), âge et croissance, maladies, couleurs différentes par poisson.

## Vérifié (tools/test_guppy.gd, 2 semaines de jeu, un repas par jour, 25 % d'eau par semaine)
Les 6 poissons restent en bonne santé, NH3 ≈ 0,004 mg/L, nitrites ≈ 0,2 mg/L, nitrates qui montent lentement.
