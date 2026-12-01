# Recherche : eau, substrat, lumière

Chiffres retenus pour la simulation, avec leur source. « Choix de jeu » = non sourcé, réglé par les tests.

## Unités
- Interne : azote suivi en mg/L de N (TAN-N, NO2-N, NO3-N). Affichage des tests en mg/L du composé (NH3/NH4, NO2, NO3). Conversions : NO2 = NO2-N × 3,29 ; NO3 = NO3-N × 4,43 ; NH4 = TAN-N × 1,29.
- Dureté : 1 °d = 17,85 mg/L CaCO3 = 0,178 mmol/L. https://en.wikipedia.org/wiki/DKH

## Ammoniaque toxique (Emerson et al., 1975, valable 0–50 °C)
pKa = 0,09018 + 2729,92 / T(K) ; f(NH3) = 1 / (10^(pKa − pH) + 1).
À 25 °C : pKa ≈ 9,25 ; f ≈ 0,6 % à pH 7, 5,4 % à pH 8.
https://search.r-project.org/CRAN/refmans/AmmoniaConcentration/html/ammonia.html
Mortalités constatées entre 0,2 et 1,0 mg/L de NH3 libre. https://vin.com/doc/?id=8249984

## Production d'ammoniaque
- TAN ≈ 3 à 5 % du poids de nourriture (protéines 30–55 %) ; 3,5 % valeur de conception.
  https://www.globalseafood.org/advocate/flow-rate-estimation-for-ras/
  https://www.globalseafood.org/advocate/review-unit-processes-in-ras-systems/
- Excrétion de fond même à jeun (saumon : ~36 mg TAN par kg de poisson et par jour).
  https://ask.ifas.ufl.edu/FA031 — https://agris.fao.org/search/en/records/65de48cf0f3e94b9e5ccf6ae
- Restes, feuilles mortes, cadavres → ammoniaque. Vitesse : choix de jeu.

## Nitrification
- AOB (Nitrosomonas, Nitrosospira) : NH4 → NO2. NOB (Nitrobacter, Nitrospira) : NO2 → NO3.
- Par mg de N oxydé : 4,57 mg O2 et 7,14 mg d'alcalinité CaCO3 consommés (≈ 0,4 °dKH par mg/L de N).
  https://www.cwea.org/news/how-alkalinity-affects-nitrification/
- Cinétique Monod R = Rmax·S/(Ks+S) ; quasi linéaire jusqu'à 2,5–4 mg/L de TAN puis plafond.
  https://www.globalseafood.org/advocate/tan-other-water-quality-factors-affect-nitrification-rates-in-biofilters/
- Ordre de grandeur : 0,24–0,27 g N/m²/jour de support vers 24–27 °C, croissant avec la température.
  https://riunet.upv.es/bitstream/10251/98652/2/Influence%20of%20filter%20medium%20type....pdf
- Temps de génération : Nitrobacter 13–43 h à 28 °C ; Nitrosospira 20–138 h.
  https://pmc.ncbi.nlm.nih.gov/articles/PMC4277589/table/T1 — https://pmc.ncbi.nlm.nih.gov/articles/PMC348910/table/t5
- O2 ≥ 1 mg/L nécessaire ; quasi nulle sous 0,5 mg/L.

## Cyclage observé (critères de validation)
| Situation | Durée | Source |
|---|---|---|
| Bac neuf sans aide | 6–7 semaines | https://www.petco.com/content/content-hub/home/articlePages/caresheets/nitrogen-cycle.html |
| Avec poissons | NH3 en hausse dès le 3e jour | https://kb.rspca.org.au/Why-is-an-understanding-of-the-nitrogen-cycle-important-when-setting-up-a-fish-aquarium_454.html |
| NH3 baisse / NO2 monte | après 5–10 jours | https://gensou.sg/?p=19378 |
| Masse filtrante mûre | quelques jours | https://gensou.sg/?p=19378 |
| Bac cyclé sans ammoniaque | bactéries déclinent après quelques jours | https://gensou.sg/aquarium-cycling-timeline/ |

## Nitrites et nitrates
- NO2 : viser 0, stress au-delà de 0,1 mg/L. CL50 96 h poissons 0,25–100 mg/L NO2-N selon l'espèce.
  https://www.practicalfishkeeping.co.uk/features/frequently-asked-questions-on-nitrite/
  https://www.globalseafood.org/advocate/nitrite-toxicity-affected-by-species-susceptibility-environmental-conditions/
- Chlorure protecteur si Cl ≥ 3 à 6 × NO2. https://addl.purdue.edu/newsletters/1998/spring/nitrate.shtml
- NO3 : CL50 96 h > 100 mg/L NO3-N. Seuil de stress chronique : choix de jeu.

## Oxygène (saturation eau douce, niveau de la mer)
20 °C : 9,1 — 25 °C : 8,3 — 30 °C : 7,6 mg/L. https://ojs.test.flvc.org/edis/article/download/118423/116357/173270
Échange avec l'air ∝ (Csat − C) × brassage (coefficient : choix de jeu).

## CO2, KH, pH
CO2 (mg/L) ≈ 3 × KH × 10^(7 − pH), soit pH = 7 − log10(CO2 / (3 × KH)).
Faussé par acides humiques (sol technique, bois) et phosphates → décalage acide ajouté.
Sans injection ≈ 2–3 mg/L CO2 ; injecté 25–35 mg/L. Sans KH, pH instable.
https://www.2hraquarist.com/en-au/blogs/choosing-co2-why/the-wrong-way-to-read-the-ph-kh-chart
https://aquariumscience.org/index.php/15-6-2-kh-ph-co2-relationships
https://natureaquariums.com/blogs/news/planted-aquarium-fertilization

## Substrat
- Sol technique : pH vers 5,8–6,5, retire le KH, relargue de l'ammoniaque 14–28 jours (parfois des mois selon la marque), retient les nutriments (échange cationique). https://gensou.sg/?p=41434
- Sable, gravier : inertes.

## Lumière (PAR au fond, µmol/m²/s)
Faible 15–40 (sans CO2) ; moyen 40–70 (CO2 recommandé) ; fort 70–120+ (CO2 indispensable). Au-delà de 100, algues difficiles.
Photopériode : 5–6 h bac neuf, 7–8 h sans CO2, 8–9 h avec ; > 12 h inutile et risqué.
https://gensou.sg/aquascape-lighting-spectrum-guide/ — https://www.2hraquarist.com/blogs/par-levels — https://www.2hraquarist.com/blogs/light-3pillars/planted-tank-light-hours
Atténuation par cm d'eau : choix de jeu.

## Nutriments des plantes (mg/L)
NO3 10–25 ; K 5–10 ; PO4 0,1–1 ; Fe 0,05–0,1 ; Mg > 10. Croissance limitée par le facteur le plus rare.
https://www.aquasabi.com/aquascaping-wiki/nutrients/fertilizing-a-planted-aquarium-part-iii

## Laissé au réglage
Décomposition des restes, échanges gazeux, atténuation de la lumière, seuils de stress par espèce, mortalité des bactéries sans ammoniaque. À rechercher avec les espèces : consommation de GH par crevettes et escargots.
