# Étape 4 — génétique et reproduction des guppys (lancée par le joueur)

Sources : `RECHERCHE_GUPPY.md`. « Choix de jeu » = non sourcé.

## Génome
- **Sexe** : mâle XY, femelle XX.
- **Gènes liés au sexe, exprimés seulement chez le mâle** (la femelle les porte sans les montrer) :
  - sur le Y seul : Snakeskin corps (Ssb), Snakeskin queue (Sst) ;
  - sur X et Y, dominants : queue rouge (Rdt), queue variegated à taches noires (Var), Tuxedo, arrière du corps noir (Bcp) ;
  - sur le X seul, dominant : queue vert-jaune (Grt).
  - Échange entre X et Y chez le père : 2 % par gène partagé (choix de jeu ; la recherche signale des gènes qui « se recombinent entre X et Y »).
- **Gènes ordinaires récessifs, exprimés dans les deux sexes** : blond (b), doré (g), albinos (a), bleu (r, sans rouge ni jaune).
- **Caractères à plusieurs gènes** (additifs) : longueur de la queue (5 gènes), quantité d'orange (4), taille (3).
- **Charge génétique** : 6 gènes à allèle défavorable rare et récessif ; homozygote = consanguinité visible : moins de sperme, portées plus petites, queue plus courte (Zajitschek & Brooks 2010).

## Reproduction
- Maturité : mâle 7 semaines, femelle 10 à 20 semaines. Croissance de 0,7 cm à la naissance jusqu'à la taille adulte vers 6 mois, plus vite au chaud.
- Accouplement : parade en S du mâle ; la femelle accepte plus volontiers un mâle orange à grande queue, un mâle nouveau, et surtout si elle est vierge ; parfois accouplement « en douce » sans parade.
- Stockage du sperme : plusieurs mâles, réserve qui diminue de moitié en 2 mois environ (jusqu'à 8 mois).
- Gestation : 28 jours à 25 °C, plus courte au chaud (choix de jeu : ×2 pour +10 °C), plus courte avec plusieurs pères. Portée de 10 à 40 selon la taille de la femelle, plus grande avec plusieurs pères. Chaque alevin a un père tiré dans la réserve de sperme.
- Femelle gestante : ventre qui gonfle, tache plus sombre.
- Les adultes mangent les alevins (moins s'il y a des plantes) ; un **pondoir** protège la femelle qui met bas et ses petits.
- Vieillesse : vers 2 à 3 ans, plus tôt au chaud.

## Rendu
- Les couleurs du mâle sont recalculées par le shader à partir des gènes (teinte de queue, motifs Snakeskin, taches, Tuxedo, orange, longueur de queue) ; les couleurs apparaissent chez les jeunes mâles vers 5 à 7 semaines.
- Les femelles montrent la couleur de fond (blond, doré, albinos, bleu).
- Alevins et jeunes : sprite femelle réduit.

## Interface
- Fiche du poisson : sexe, âge, taille, phénotype en clair, parents, génération, gestation.
- Bouton « Voir les gènes » (mode éleveur, triche assumée) ; « Pondoir » pour la femelle sélectionnée ; « Retirer » le poisson.
- Vitesse jusqu'à 1 jour par 24 s (x3600). Nourriture proportionnelle à la population. Population plafonnée à 80 poissons.

## Vérifié
- `tools/test_genome.gd` (4 000 croisements) : 49,6 % de fils ; Snakeskin chez 100 % des fils et 0 fille ; 2,0 % de filles reçoivent un gène du Y par échange X-Y ; 49,6 % des fils tachetés (Var maternel) ; 25,0 % de blonds pour Bb × Bb.
- `tools/test_guppy.gd -- 90` : premières portées vers le 30e jour, première génération adulte vers le 50e, la population grandit lentement car les adultes mangent la plupart des alevins hors du pondoir ; l'eau reste correcte avec un repas par jour et 25 % d'eau par semaine.
