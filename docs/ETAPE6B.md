# Étape 6 bis — animations plus fluides (demandée par le joueur)

## Contenu
- **Virages des poissons** : la vue principale reste la plus proche du cap (8 vues PixelLab) ; près de la frontière entre deux vues, le shader passe de l'une à l'autre par un tramage 4×4 pixel par pixel (pas de transparence, pas de flou), et le raccourci des vues trois-quarts du mâle varie en continu. Aucune image en plus.
- **Marche des crevettes** : 8 images de marche par direction (64 images, PixelLab « animate-with-text-v3 » à partir des 8 vues) : pattes et antennes. 10 images/s en marche, 3 images/s en broutant, phase différente pour chaque crevette.

## Pas fait
16 vraies vues de poisson (risque d'incohérence entre les vues générées), animation de l'escargot.
