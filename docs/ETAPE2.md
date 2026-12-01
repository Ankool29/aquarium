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

## Étape 2 bis — profondeur et vrai demi-tour (retour du joueur : nage pas assez détaillée, pas d'effet de profondeur, demi-tour « feuille de papier »)
- Le poisson nage en 3D : position (x, hauteur, profondeur) et cap qui tourne en douceur ; il ralentit pour tourner serré.
- 8 vues PixelLab du même guppy (profil, trois-quarts, face, dos) : le demi-tour passe par la vue de face ou de dos au lieu d'un écrasement.
- Profondeur : taille de 100 % (vitre avant) à 60 % (fond), voile d'eau, ombre sur le sable qui s'efface quand il monte, décor placé à plusieurs profondeurs.
- Rendu net à toute échelle (« sharp bilinear ») : chaque pixel reste un carré plein, sans bouillie.
- Nage plus détaillée : ondulation continue plus ample, caudale qui s'ouvre et se referme, effort de nage (fort à l'accélération, faible en glisse), inclinaison quand il monte ou descend.
