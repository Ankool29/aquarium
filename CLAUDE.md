# Aquarium — notes pour Claude

Jeu mobile de simulation d'aquarium d'eau douce : régler l'eau, le substrat et la lumière, choisir des espèces compatibles, élever et sélectionner des guppys.
Cœur du projet : la génétique des poissons (guppys). L'eau est simulée par bilans chimiques. Les plantes sont seulement cohérentes (pousse, taille, bouturage, ramification). Les poissons n'ont ni apprentissage ni biologie avancée.
Godot 4, GDScript, cible mobile (Galaxy S25 Ultra), rendu 2.5D avec sprites PixelLab. Le joueur parle français : réponses, commentaires et docs en français.

## Façon de travailler
- Applique la skill `ponytail` sur toute tâche de code si elle est disponible : plus petit changement qui règle le problème.
- Aucun code sans cahier d'étape validé par le joueur.
- Ne lis que les fichiers utiles à la tâche. Commence par ce plan, pas par une exploration du dépôt.
- Réponses courtes : ce qui a changé et comment le tester, sans récapituler chaque étape.
- Chaque système (eau, substrat, lumière) et chaque nouvelle espèce passe d'abord par une recherche approfondie et sourcée, consignée dans `docs/`, avant d'être codé.
- Poissons : nage fluide (sous-pixel, 60 i/s, corps qui ondule par shader), sprites assez grands, jamais de « bouillie de pixels ».
- Mets à jour `docs/A_CORRIGER.md` quand un défaut connu est corrigé ou découvert.
- Ne jamais mettre la clé PixelLab dans le dépôt (dépôt public).

## Plan du code
(vide pour l'instant : sera rempli à l'étape 1)

## Ailleurs
- `docs/CONCEPTION.md` : décisions de conception.
- `docs/RECHERCHE_EAU.md` : chiffres sourcés pour l'eau, le substrat et la lumière.
- `docs/ETAPEx.md` : cahiers d'étape. Lis seulement le cahier de l'étape en cours.

## Test
Le joueur teste sur téléphone : `git pull` puis ouverture dans l'éditeur Godot Android.
Pas de Godot dans l'environnement de Claude : vérifie la syntaxe GDScript à la relecture.
