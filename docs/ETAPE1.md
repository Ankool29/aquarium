# Étape 1 — la chimie de l'eau seule (validé)

## But
Vérifier que l'eau du bac se comporte comme un vrai aquarium : cyclage, toxicité, KH qui s'épuise, pH qui suit le CO2. Aucun graphisme de bac, aucun vrai poisson. Tous les chiffres viennent de `RECHERCHE_EAU.md`.

## Contenu
- **Un bac** : volume réglable (60 L par défaut), température fixée par le chauffage (25 °C par défaut), eau du robinet de départ (KH 6, GH 8, pH 7,5, NO3 10 mg/L).
- **Filtre** : débit et surface de support pour les bactéries (support neuf = quelques bactéries seulement).
- **Variables suivies** : TAN, NO2, NO3 (en azote), O2, CO2, KH, GH, pH calculé, température ; populations de bactéries AOB et NOB.
- **Pas de calcul** : 10 minutes de jeu ; le temps défile en x1, x60, x600, 1 h/s et 1 jour/s (pour voir un cyclage entier en moins d'une minute).
- **Charge fictive** à la place des poissons : une « biomasse » réglable (en grammes) qui respire (O2 → CO2) et excrète de l'ammoniaque de fond, plus ce qui vient de la nourriture (3,5 % du poids distribué en TAN, le reste non mangé se décompose).
- **Bactéries** : croissance lente (temps de génération de l'ordre de la journée), vitesse de Monod plafonnée par population et surface du filtre, consomment O2 (4,57 mg/mg N) et KH (7,14 mg CaCO3/mg N), meurent lentement sans nourriture ou sans oxygène.
- **pH** : pH = 7 − log10(CO2 / (3 × KH)), borné, avec un décalage acide réglable (pour plus tard : sol technique, bois). KH proche de 0 → pH qui dérive fortement.
- **Gaz** : O2 et CO2 tendent vers l'équilibre avec l'air selon le brassage du filtre ; saturation en O2 selon la température.
- **Actions** : nourrir (dose), changer x % d'eau, ajouter de l'ammoniaque (cyclage sans poisson), ensemencer avec une masse filtrante mûre, ajouter du sel (chlorure), régler biomasse, brassage, température.
- **Écran** : courbes défilantes (NH3 toxique, NO2, NO3, O2, pH, KH, bactéries), valeurs actuelles, date de jeu, vitesse du temps. Écran en paysage.

## Hors étape
Plantes, lumière et photosynthèse, substrat, vrais poissons et leur santé, algues, tests d'eau visuels, graphismes PixelLab, sauvegarde, temps hors ligne.

## Critères de réussite
- Bac neuf + ammoniaque dosée tous les jours : ammoniaque qui baisse et nitrites qui montent vers 5–10 jours, cyclage complet en environ 6 à 7 semaines.
- Même bac ensemencé avec une masse mûre : cyclé en quelques jours.
- Bac cyclé laissé sans ammoniaque : bactéries qui déclinent après quelques jours.
- Sans changements d'eau, NO3 qui monte et KH qui baisse ; pH qui chute quand le KH s'épuise.
- À TAN égale, NH3 toxique environ dix fois plus élevé à pH 8 qu'à pH 7.
- Calcul instantané sur le téléphone, même en x3600.

## Décisions
- Tout le jeu en paysage.
- Godot 4.7 : seul moteur complet dont l'éditeur tourne sur le téléphone ; on garde.

## Réglage vérifié (tools/test_water.gd, sous Godot 4.7.1)
- Cyclage sans poisson (ammoniaque +1 mg/L par jour si besoin, 30 % d'eau par semaine) : l'ammoniaque baisse vers le 8e-16e jour, les nitrites culminent vers 27 mg/L et sont éliminés vers le 38e-40e jour.
- Bac ensemencé : ammoniaque traitée dès le 1er jour, nitrites sous 1 mg/L.
- Bac cyclé sans ammoniaque : les bactéries perdent environ 8 % par jour.
- NH3 toxique 9,5 fois plus élevé à pH 8 qu'à pH 7.
- Dosage lourd : le KH s'effondre vers 0 et le pH chute (vrai phénomène de « KH crash »).
