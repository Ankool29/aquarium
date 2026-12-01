# Étape 7 — couleurs : génétique des crevettes et palette des guppys (à valider)

Recherche : `RECHERCHE_COULEURS.md`.

## A. Crevettes
- Chaque crevette a un génome (sur le modèle de `Genome`, sans X/Y) :
  - gènes récessifs face au sauvage : rouge, jaune, bleu ; un modificateur orange (lignée rouge) ; un gène de motif Rili ;
  - grade : 4 gènes additifs de couverture (Cherry → Sakura → Fire Red → Painted) ;
  - charge de consanguinité, comme les guppys.
- Hérédité mendélienne : deux lignées croisées → petits bruns, puis dispersion et retour au brun en 2 à 3 générations sans tri.
- Expression : femelles plus vives ; fond sombre (réglage du sable) et eau stable plus vifs ; eau mauvaise → pâlit pendant 1 à 2 semaines.
- Couleurs à l'écran par shader (teinte, saturation, transparence, motif Rili) sur les sprites actuels.
- Fiche de la crevette : couleur et grade en clair, gènes, bouton « Retirer » pour trier.
- Départ : 10 crevettes rouges de grade Sakura. Bouton « + 5 crevettes » : choix de la lignée (rouge, jaune, bleue, sauvage).

## B. Guppys : nouvelle palette
- Nouveaux gènes : Purple Body, Asian Blau, Moscow (Y), Japan Blue (Y), Coral Red (Y), Magenta, Ivory, Metal Gold, Pink, Kohaku, Dumbo, avec leurs hérédités sourcées.
- Le shader colore par zones : tête et avant du corps, arrière, queue, nageoires pectorales (Dumbo).
- Femelles : un peu de couleur pour Kohaku, Purple Body, albinos et fonds de corps.
- Achats de fondateurs : quelques souches toutes faites (Moscow bleu, Japan Blue, Albino Full Red, Koi, Purple, Panda Moscow).

## Vérification
- `tools/test_genome.gd` étendu : proportions sur 4 000 croisements pour chaque nouveau gène, retour au brun chez les crevettes.
- Rendus Xvfb : planche de toutes les souches de guppy et couleurs de crevettes.

## Hors étape
Couleurs violet, noir, vert, blanc des crevettes (origines incertaines), double épée, rubans, « Swallow ».
