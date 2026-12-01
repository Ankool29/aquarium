# Étape 6 — l'équipe de nettoyage et les algues (lancée par le joueur)

Recherche : `RECHERCHE_INVERTEBRES_ALGUES.md`. Espèces utiles choisies : la crevette Neocaridina (Red Cherry) et le planorbe. Les algues sont des populations qui concurrencent les plantes.

## Contenu
- **Crevettes Neocaridina** (10 au départ, sprites PixelLab 8 directions) : elles marchent d'un point de broutage à l'autre (sable, roche, plantes) et font parfois un petit bond.
  - Croissance de ~1 mm à 3,2 cm (mâle) ou 3,8 cm (femelle), maturité vers 75 jours à 25 °C, plus vite au chaud.
  - Mue régulière ; la femelle s'accouple juste après la mue s'il y a un mâle adulte, porte 15 à 40 œufs (« grainée ») pendant ~30 jours, puis libère des petites crevettes déjà formées.
  - Très sensibles : deux fois plus touchées que le guppy par l'ammoniaque, et par les nitrites dès 0,05 mg/L. Mue ratée si le GH descend sous 4.
  - Les guppys adultes mangent les bébés crevettes ; des plantes nombreuses les cachent.
- **Planorbes** (2 au départ, arrivés avec les plantes) : rampent lentement sur le sable, la roche, les plantes et la vitre du fond.
  - Hermaphrodites : un escargot bien nourri pond régulièrement (~10 œufs, éclosion en ~14 jours, pontes visibles).
  - Leur nombre suit la nourriture : trop nourrir le bac les fait pulluler, sans restes ils dépérissent.
- **Nourriture des brouteurs** : paillettes tombées sur le sable, restes en décomposition, biofilm, puis algues. Un brouteur ne racle chaque jour qu'une petite part des algues, et à peine les filamenteuses.
- **Algues**, trois populations :
  - diatomées brunes : bac neuf, silicates de l'eau du robinet qu'elles épuisent, lumière faible ;
  - film vert : lumière et nutriments, freiné par des plantes qui poussent bien ;
  - filamenteuses : lumière forte et nutriments quand les plantes manquent de CO2.
  - Elles prennent azote et phosphore, produisent de l'oxygène le jour ; mortes, elles pourrissent.
  - À l'écran : film brun ou vert sur la vitre avant, touffes de filaments sur la roche et le sable.
- **Boutons** : « + 5 crevettes », « + 2 planorbes », « Nettoyer la vitre », « Retirer les filamenteuses ». Le changement d'eau rapporte des silicates.
- Fiche d'une crevette ou d'un escargot au toucher (âge, taille, santé, faim, œufs) ; compteurs en haut ; tests d'eau : GH et algues.

## Hors étape
Autres espèces utiles (Otocinclus, Corydoras, Neritina), algues « barbe noire » et cyanobactéries, coloration et génétique des crevettes, feuilles mortes mangées par les escargots.

## Vérifié (tools/test_inverts.gd)


Résultats sur 50 jours (60 L, 6 guppys, 10 crevettes, 2 planorbes, 25 % d'eau par semaine) :
- Un repas par jour, lumière moyenne : vitre presque propre (les brouteurs tiennent les algues), planorbes vers 20 puis affamés, première génération de crevettes vers le jour 40 ; une partie des bébés est mangée par les guppys et la nourriture devient le facteur limitant.
- Trois repas par jour : les planorbes pullulent (80, le maximum, au jour 50), poussée de diatomées (~1 000 mg) jusqu'à épuisement des silicates, puis film vert ; nitrites et phosphates montent.
- Lumière forte sans CO2 : les filamenteuses s'installent et grossissent malgré le broutage.
