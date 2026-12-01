# Étape 2 — un coin de bac et un guppy qui nage (lancée par le joueur)

## But
Valider le style graphique et, surtout, une nage fluide et nette : pas de « bouillie de pixels ». Pas de gameplay.

## Contenu
- **Décor** : fond d'eau en dégradé avec rayons de lumière animés (shader), sable, une roche, une plante à tiges. Sprites PixelLab.
- **Profondeur** : trois plans (fond, milieu, avant) à échelle fixe ; le plan du fond est plus bleuté et légèrement voilé.
- **Échelle des pixels** : 1 pixel de sprite = 1 pixel logique (écran logique 1280 × 720, soit ×2 sur le téléphone) ; filtrage « nearest », jamais de réduction non entière.
- **Un guppy mâle** (sprite PixelLab d'environ 128 px de long) :
  - pilotage « steering » : il choisit des points à explorer, accélère, ralentit et vire en courbe ; positions au sous-pixel, 60 i/s ;
  - le corps ondule par shader, peu à la tête et fort vers la queue, plus vite quand il nage vite ;
  - demi-tour : écrasement horizontal rapide puis retournement, pas de saut sec ;
  - il change de plan de profondeur de temps en temps (passe devant ou derrière la plante).
- **Bulles** montant d'un diffuseur.
- Toucher l'écran : le guppy vient voir l'endroit touché.
- Bouton pour revenir au banc d'essai de l'eau (étape 1).

## Hors étape
Génétique et couleurs par gènes (étape 4), plusieurs poissons, comportement, lien avec la chimie de l'eau, caméra qui pivote.

## Critères de réussite
- La nage paraît naturelle et continue, sans à-coups ni scintillement des pixels.
- Le poisson reste net à l'arrêt comme en mouvement.
- Fluide à 60 i/s sur le téléphone.
