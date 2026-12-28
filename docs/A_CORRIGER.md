# À corriger

Défauts connus, mis à jour au fil de l'eau.

- Évitement entre poissons : simple écartement ; dans un bac très peuplé, de légers chevauchements restent possibles.
- Couleurs génétiques de face / de dos : la queue ou le corps prend toute la couleur, c'est une approximation.
- Étape 5 : la plante ne tire rien du sable (pas encore de sol nourricier) ; les boutures flottantes n'ombragent pas le bac.
- Étape 5 : beaucoup de tiges à l'écran = beaucoup de dessins (20 par seconde depuis l'étape 11) ; à surveiller avec le compteur de performance du panneau Infos.
- Étape 6 : les escargots ne mangent pas encore les feuilles mortes des plantes ; les algues ne se voient que sur la vitre avant, la roche et le sable (pas sur les feuilles).
- Étape 6 : vitesses des algues et du broutage = choix de jeu à régler en jouant.
- Étape 6 bis : les images de marche des crevettes varient un peu de teinte d'une image à l'autre (génération PixelLab) ; l'escargot n'est pas animé.
- Étape 7 : la boutique cache le milieu du bac quand elle est ouverte (corrigé en 7 bis : icônes, cartes avec aperçu).
- Étape 8 : la Vallisneria est dessinée en rubans unis (pas de sprite PixelLab) ; la mousse ne s'étend pas d'un support à l'autre.
- Étape 6 : crevettes et escargots marchent en ligne droite vers un point de plante ou de roche, parfois un peu au-dessus de la feuille réelle (ils s'écartent maintenant entre eux).
- Étape 7 : pendant le temps hors ligne, les poissons restent à leur place (accouplements tirés au sort, puis choix de la femelle comme en jeu).
- Police par défaut de Godot ; les Endler utilisent les sprites du guppy réduits (les femelles Endler, grises, sont proches de la réalité).
- Étape 9 : chasse jouée à l'écran seulement jusqu'à x60 ; au-delà et hors ligne, tirage selon la couverture (calé sur les chasses : mêmes pertes à ±5 %). Bébés crevettes et alevins de Corydoras restent au tirage.
- Étape 9 : un alevin chassé est petit à l'écran, la poursuite se voit peu ; le pliage en C de la fuite n'est rendu que par une nage plus forte.
- Étape 9 : les crevettes reculent d'un bond au toucher, mais ne fuient pas les poissons.
- Étape 10 : la mue, l'éclosion et le nuage de sable sont discrets à l'écran ; à agrandir ou à retoucher sur pixellab.ai (« My effects ») si on ne les voit pas sur le téléphone. Le diffuseur de CO2 lui-même n'a pas de sprite.
- Corrigé (étape 11) : Vallisneria figée à x1 ; heure du dernier toucher reprise d'une ancienne partie ; pic de calcul au repas.
