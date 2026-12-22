# MATIÈRE — Catalogue des 72 énigmes principales

> Document historique. Depuis la 0.20, ces énigmes sont jouables sous une forme adaptée : voir `game/experiments.gd` et [donnees-actuelles.md](donnees-actuelles.md). Les points de connaissance, chapitres et protocoles obligatoires décrits ici ne s'appliquent pas.

Spécification de conception V0.3. Les solutions sont incluses pour guider l’implémentation des interactions et les validateurs. Les textes en français seront localisables. Chaque entrée est également décrite dans [le catalogue JSON](../design/puzzles.json).

## Règles communes

- Six familles : assemblage, connexion, séquences, gravité, optimisation et déduction. Les problèmes fournissent les données utiles et évaluent le raisonnement. La mémoire de faits scientifiques ne doit pas être un prérequis. Les simulations 3D suivent les contraintes explicites de la consigne; les expériences simplifiées sont signalées dans les explications.
- Neuf chapitres, huit énigmes par chapitre. Chaque chapitre comporte deux découvertes, trois intermédiaires, deux difficiles et une experte.
- 9 protocoles scientifiques obligatoires, un par chapitre; ils ouvrent uniquement le dernier module du chapitre. Les 63 autres sont facultatives. La production automatique continue pendant leur résolution; le joueur peut quitter le laboratoire et retrouver son travail. Une erreur ou un abandon ne retire aucune ressource.
- Les énigmes principales sont sans chronomètre; le temps inscrit est une médiane de conception à mesurer pendant les tests. Les consignes et les indices restent disponibles. Après 45 secondes, un indice de méthode est proposé; après 120 secondes, un indice de solution partielle est disponible à la demande. Les indices ne diminuent pas la récompense.
- Chaque premier succès attribue une fois des points de connaissance propres au chapitre et ouvre la fiche scientifique correspondante. Ces points, les solutions et les fiches sont acquis définitivement et survivent aux Big Bang. Une répétition permet de revoir la solution et ne rapporte aucun point supplémentaire.
- L’acceptation doit être automatique à partir de la configuration réelle du puzzle, sans dépendre d’une formulation textuelle. Une solution valide alternative est toujours acceptée. Une valeur numérique exacte est validée par égalité rationnelle lorsque possible; une valeur calculée en simulation est acceptée à ±1 % si le puzzle ne spécifie pas d’arrondi. Le joueur doit disposer d’une prévisualisation et d’un bouton de validation.

## Difficulté et économie des récompenses

| Niveau | Nom | Temps indicatif | Connaissance par premier succès |
|---:|---|---:|---:|
| 1 | Découverte | 25–45 s | 1 K |
| 2 | Intermédiaire | 45–90 s | 2 K |
| 3 | Difficile | 90–150 s | 3 K |
| 4 | Expert | 150–240 s | 4 K |

Chaque chapitre contient 18 K au total, soit 162 K dans le jeu. Les points sont cumulés, sans dépense, et déclenchent des certifications entièrement permanentes pour les niveaux de production de leur chapitre. En reconstruisant une technologie d’un chapitre connu après un Big Bang, la certification de ce chapitre s’applique automatiquement. Les certifications de chapitres différents ne se multiplient pas.

| K du chapitre | Bonus de production industrielle du chapitre |
|---:|---:|
| 0–1 | ×1,00 |
| 2–5 | ×1,05 |
| 6–17 | ×1,15 |
| 18 | ×1,25 |

Les paliers s’inspirent directement des bonus de recherche utilisés dans l’équilibrage V0.2. Ils s’appliquent après le niveau 2, dès l’obtention du seuil, au rendement industriel du chapitre concerné. Si le joueur n’achève que les protocoles obligatoires, les technologies restantes restent accessibles et la production continue à un rendement moindre. Les opérations d’évolution stellaire ne dépendent jamais d’une solution. Les énigmes associées aux étoiles donnent des connaissances et certifications, les récompenses physiques garanties de l’évolution continuent automatiquement.

## Déblocages et récompenses

### Chapitre 1 — Matière élémentaire

**0 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 11.2 min. Protocole obligatoire : E07, requis pour acheter le niveau 4.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E01 | 0 | L'atome minimal | Assemblage | 1 | 25 s | 1 K |
| E02 | 1 | Deux noyaux, même élément | Déduction | 1 | 35 s | 1 K |
| E03 | 1 | Les pièces de l'eau | Assemblage | 2 | 55 s | 2 K |
| E04 | 2 | Neutralité | Déduction | 2 | 60 s | 2 K |
| E05 | 2 | La chaîne de condensation | Connexion | 2 | 70 s | 2 K |
| E06 | 2 | Bilan de réaction | Assemblage | 3 | 110 s | 3 K |
| E07 | 3 | Protocole des débris | Optimisation | 3 | 125 s | 3 K + niveau 4 accessible |
| E08 | 3 | Chaîne parallèle | Optimisation | 4 | 190 s | 4 K |

#### E01 — L'atome minimal

**Consigne.** Construire un atome neutre d'hydrogène-1 avec des jetons proton, neutron et électron.

**Validation.** 1 proton, 0 neutron, 1 électron.

**Fiche scientifique.** Le proton définit l'hydrogène et l'électron équilibre sa charge. Le protium ne possède pas de neutron. [OpenStax – Atomic Structure and Symbolism](https://openstax.org/books/chemistry-2e/pages/2-3-atomic-structure-and-symbolism)

#### E02 — Deux noyaux, même élément

**Consigne.** Relier H-1, H-2 et H-3 à trois modèles portant tous 1 proton et respectivement 0, 1 et 2 neutrons.

**Validation.** H-1→0, H-2→1, H-3→2 neutrons.

**Fiche scientifique.** Les isotopes d'un élément ont le même nombre de protons, mais des nombres de neutrons différents. [OpenStax – Atomic Structure and Symbolism](https://openstax.org/books/chemistry-2e/pages/2-3-atomic-structure-and-symbolism)

#### E03 — Les pièces de l'eau

**Consigne.** Former exactement trois molécules H₂O avec 7 H et 4 O. Indiquer les atomes inutilisés.

**Validation.** 6 H et 3 O assemblés, 1 H et 1 O restants.

**Fiche scientifique.** La formule moléculaire dénombre les atomes de chaque élément dans une molécule. [OpenStax – Atomic Structure and Symbolism](https://openstax.org/books/chemistry-2e/pages/2-3-atomic-structure-and-symbolism)

#### E04 — Neutralité

**Consigne.** Répartir 5 électrons entre deux noyaux de charges +3 et +2 pour obtenir deux atomes neutres. Les électrons sont indistinguables.

**Validation.** 3 électrons autour de +3 et 2 autour de +2.

**Fiche scientifique.** Un atome neutre possède autant d'électrons que de protons. [OpenStax – Atomic Structure and Symbolism](https://openstax.org/books/chemistry-2e/pages/2-3-atomic-structure-and-symbolism)

#### E05 — La chaîne de condensation

**Consigne.** Connecter un collecteur à un condenseur puis à un réservoir en utilisant les flèches. Deux ports de sortie et deux entrées sont présents, les liens ne peuvent se croiser.

**Validation.** Collecteur→condenseur→réservoir.

**Fiche scientifique.** L'exercice représente un circuit de transport des ressources; il simplifie les procédés réels.

#### E06 — Bilan de réaction

**Consigne.** Équilibrer H₂ + O₂ → H₂O avec des coefficients entiers strictement positifs, les plus petits possibles.

**Validation.** 2 H₂ + 1 O₂ → 2 H₂O.

**Fiche scientifique.** Les atomes se conservent lors d'une réaction chimique ordinaire. [OpenStax – Atomic Structure and Symbolism](https://openstax.org/books/chemistry-2e/pages/2-3-atomic-structure-and-symbolism)

#### E07 — Protocole des débris

**Consigne.** Trois blocs de masse 2, 3 et 5 représentent 10 unités. Les déposer dans deux bacs de capacité 5 chacun, chacun étant utilisé une seule fois.

**Validation.** Bac A : 5; bac B : 2+3 (ordre interchangeable).

**Fiche scientifique.** Addition des masses dans ce modèle fermé. Le protocole débloque le réseau de collecteurs.

#### E08 — Chaîne parallèle

**Consigne.** Budget 17. Machines A(coût3,débit4), B(5,7), C(6,10), D(8,13). Au plus deux A, deux B, une C et une D. Sélectionner la composition au meilleur débit.

**Validation.** C+D+A : coût 17, débit 27 (optimum).

**Fiche scientifique.** Une capacité additive sous contrainte de budget est un modèle d'optimisation industrielle.

### Chapitre 2 — Débris et corps mineurs

**1 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 12.0 min. Protocole obligatoire : E15, requis pour acheter le niveau 8.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E09 | 4 | Trois familles minérales | Déduction | 1 | 35 s | 1 K |
| E10 | 4 | La glace qui s'échappe | Séquences | 1 | 35 s | 1 K |
| E11 | 5 | Tri par densité | Déduction | 2 | 60 s | 2 K |
| E12 | 5 | Le chemin de minerai | Connexion | 2 | 70 s | 2 K |
| E13 | 5 | Recycler sans gaspiller | Optimisation | 2 | 75 s | 2 K |
| E14 | 6 | Crêtes et courants | Déduction | 3 | 110 s | 3 K |
| E15 | 7 | Le transport minéral | Connexion | 3 | 130 s | 3 K + niveau 8 accessible |
| E16 | 7 | Extraction sous budget | Optimisation | 4 | 205 s | 4 K |

#### E09 — Trois familles minérales

**Consigne.** Associer carboné, rocheux et métallique aux échantillons dominés par carbone/argile, silicates et fer-nickel.

**Validation.** Carboné→argile/carbone; rocheux→silicates; métallique→fer-nickel.

**Fiche scientifique.** Les familles C, S et M sont des classes larges d'astéroïdes. [NASA – Asteroid Facts](https://science.nasa.gov/solar-system/asteroids/facts/)

#### E10 — La glace qui s'échappe

**Consigne.** Ordonner quatre cartes d'une comète en approche : noyau froid, échauffement, sublimation, formation de la chevelure.

**Validation.** Froid→échauffement→sublimation→chevelure.

**Fiche scientifique.** Une comète peut libérer gaz et poussières quand elle se rapproche d'une étoile. [NASA – Comet Facts](https://science.nasa.gov/solar-system/comets/facts/)

#### E11 — Tri par densité

**Consigne.** Trois blocs possèdent (masse, volume) : A(12,4), B(10,5), C(9,3). Le séparateur accepte une densité ≥3. Choisir les blocs.

**Validation.** A et C, densité 3 chacun; B vaut 2.

**Fiche scientifique.** La masse volumique est le rapport masse/volume.

#### E12 — Le chemin de minerai

**Consigne.** Acheminer A→D dans un graphe; liens A-B 2, A-C 4, B-C 1, B-D 5, C-D 2. Minimiser le coût de transport.

**Validation.** A-B-C-D, coût 5.

**Fiche scientifique.** Le graphe est un modèle de transport du minerai; les poids représentent les coûts du jeu.

#### E13 — Recycler sans gaspiller

**Consigne.** Trier 18 unités de minerai contenant 9 roche, 6 métal, 3 glace; remplir 3 modules de 6 unités, avec un module contenant exclusivement du métal et un contenant la glace.

**Validation.** Métal seul 6; roche seule 6; roche 3 + glace 3.

**Fiche scientifique.** La séparation conserve les quantités d'entrée.

#### E14 — Crêtes et courants

**Consigne.** Trois détecteurs répondent à Fe, Si, C. A=(1,1,0), B=(0,1,1), C=(1,0,0). Le collecteur recherche un mélange contenant Fe et Si sans C. Sélectionner l'échantillon unique.

**Validation.** A.

**Fiche scientifique.** Un signal chimique peut révéler plusieurs constituants; les signatures données sont synthétiques. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

#### E15 — Le transport minéral

**Consigne.** Le réseau A→B capacité 4, A→C 3, B→D 2, B→C 2, C→D 5 doit livrer 7 unités/s de A à D. Définir les cinq débits entiers.

**Validation.** A-B 4, A-C 3, B-D 2, B-C 2, C-D 5.

**Fiche scientifique.** La conservation de flux à chaque nœud est une règle de réseau. Débloque l'industrie planétaire.

#### E16 — Extraction sous budget

**Consigne.** Six sites utilisables une fois : A(coût4,rendement8), B(5,11), C(6,13), D(3,6), E(7,16), F(8,17). Budget 17. Sélectionner le meilleur ensemble.

**Validation.** A+C+E : coût 17, rendement 37 (optimum).

**Fiche scientifique.** Une contrainte d'investissement oblige à comparer les rendements combinés.

### Chapitre 3 — Planètes et orbites

**2 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 12.2 min. Protocole obligatoire : E23, requis pour acheter le niveau 12.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E17 | 8 | La plus dense | Déduction | 1 | 35 s | 1 K |
| E18 | 8 | Une lune en mouvement | Gravité | 1 | 40 s | 1 K |
| E19 | 9 | Loi du carré inverse | Gravité | 2 | 55 s | 2 K |
| E20 | 9 | Le bon équilibre orbital | Gravité | 2 | 70 s | 2 K |
| E21 | 9 | Quatre tours | Séquences | 2 | 75 s | 2 K |
| E22 | 10 | Transit d'une planète | Déduction | 3 | 120 s | 3 K |
| E23 | 11 | Système stable de démonstration | Gravité | 3 | 130 s | 3 K + niveau 12 accessible |
| E24 | 11 | Résonance 2:1 | Gravité | 4 | 210 s | 4 K |

#### E17 — La plus dense

**Consigne.** Comparer trois planètes homogènes (masse, volume) : A(4,2), B(9,3), C(12,6). Sélectionner la densité maximale.

**Validation.** B, densité 3; A et C valent 2.

**Fiche scientifique.** Des masses différentes peuvent correspondre à des masses volumiques différentes. [NASA – Solar System Facts](https://science.nasa.gov/solar-system/solar-system-facts/)

#### E18 — Une lune en mouvement

**Consigne.** Sur une orbite elliptique fixée, placer le marqueur de vitesse maximale aux quatre points proposés : périastre, aphastre et deux quadratures.

**Validation.** Périastre.

**Fiche scientifique.** Un objet orbite plus vite lorsqu'il passe près de l'astre central. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E19 — Loi du carré inverse

**Consigne.** Une source ponctuelle fournit 36 unités de flux à distance 1. Régler les trois capteurs à distances 1, 2 et 3 sur leur flux théorique.

**Validation.** 36, 9, 4.

**Fiche scientifique.** Le flux isotrope décroît comme l'inverse du carré de la distance. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E20 — Le bon équilibre orbital

**Consigne.** Dans les unités du jeu G=1 et masse centrale M=16, choisir v circulaire pour r=4 parmi 1,2,3,4.

**Validation.** v=2, car v²=GM/r=4.

**Fiche scientifique.** La vitesse circulaire dépend de la masse centrale et du rayon orbital. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E21 — Quatre tours

**Consigne.** Deux satellites orbitent le même corps. Les demi-grands axes sont 1 et 4 unités; le premier a une période de 2. Déduire la période du second.

**Validation.** 16, parce que T₂/T₁=4^(3/2)=8.

**Fiche scientifique.** La troisième loi de Kepler relie la période au demi-grand axe. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E22 — Transit d'une planète

**Consigne.** Étoile de rayon 10, planète opaque de rayon inconnu, baisse de lumière uniforme de 4 % lors d'un transit central. Choisir le rayon parmi 1, 2, 3, 4.

**Validation.** 2, car (2/10)²=0,04.

**Fiche scientifique.** Un modèle simple de transit relie profondeur et rapport des rayons. [NASA – What’s a transit?](https://science.nasa.gov/exoplanets/whats-a-transit/)

#### E23 — Système stable de démonstration

**Consigne.** Autour d'une étoile G=M=1, associer les rayons 1,4,9 aux vitesses circulaires 1,1/2,1/3. Attribuer une vitesse tangentielle dans le même sens à chaque planète-test.

**Validation.** r1→1; r4→1/2; r9→1/3, toutes tangentielles.

**Fiche scientifique.** Les orbites circulaires de corps-tests sont obtenues par v=√(GM/r). Débloque la collecte radiative. Les interactions PLANÈTE-PLANÈTE sont ignorées ici. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E24 — Résonance 2:1

**Consigne.** Trois planètes sont alignées à t=0. L’intérieure a P=6. Choisir les périodes des deux autres parmi 8, 9, 12, 18 pour des rapports 2:1 et 3:1 avec l’intérieure. Trouver le premier nouvel alignement des trois sur la même demi-droite.

**Validation.** P médiane=12, P extérieure=18. Les conjonctions avec l’intérieure se répètent tous les 12 et 9; premier alignement des trois à t=36.

**Fiche scientifique.** Les résonances orbitales correspondent à des rapports simples de périodes; elles peuvent influencer la dynamique. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

### Chapitre 4 — Fusion et systèmes stellaires

**3 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 12.2 min. Protocole obligatoire : E31, requis pour acheter le niveau 16.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E25 | 12 | Couleur et température | Déduction | 1 | 30 s | 1 K |
| E26 | 12 | Fusion du Soleil | Assemblage | 1 | 40 s | 1 K |
| E27 | 13 | Spectre d'hydrogène | Déduction | 2 | 60 s | 2 K |
| E28 | 13 | Le réseau des panneaux | Connexion | 2 | 70 s | 2 K |
| E29 | 13 | En équilibre | Gravité | 2 | 85 s | 2 K |
| E30 | 14 | Cycle du Soleil | Séquences | 3 | 110 s | 3 K |
| E31 | 15 | Le système double | Gravité | 3 | 130 s | 3 K + niveau 16 accessible |
| E32 | 15 | Énergie distribuée | Optimisation | 4 | 205 s | 4 K |

#### E25 — Couleur et température

**Consigne.** Associer les corps noirs de référence 3 000 K, 6 000 K et 12 000 K aux couleurs dominantes rougeâtre, blanc-jaunâtre et bleuâtre.

**Validation.** 3 000→rougeâtre; 6 000→blanc-jaunâtre; 12 000→bleuâtre.

**Fiche scientifique.** Les étoiles plus chaudes émettent relativement davantage de lumière aux longueurs d'onde courtes. [NASA – Star Types](https://science.nasa.gov/universe/stars/types/)

#### E26 — Fusion du Soleil

**Consigne.** Le bilan simplifié de la chaîne proton-proton dispose de 4 noyaux H. Sélectionner le noyau final parmi H, He-4, C-12.

**Validation.** He-4; deux positrons, deux neutrinos et de l'énergie font également partie du bilan simplifié.

**Fiche scientifique.** La fusion solaire transforme des noyaux d'hydrogène en hélium par plusieurs réactions. [NASA – Star Types](https://science.nasa.gov/universe/stars/types/)

#### E27 — Spectre d'hydrogène

**Consigne.** Bibliothèque de motifs synthétiques H=[2,5,9], He=[3,6,10], C=[1,4,8]. Le spectre contient [2,5,9]. Identifier l'élément.

**Validation.** H.

**Fiche scientifique.** Les données sont schématiques; les véritables raies spectrales permettent d'identifier des éléments. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

#### E28 — Le réseau des panneaux

**Consigne.** Trois panneaux fournissent 3,4 et 5 unités/s; deux batteries demandent exactement 7 et 5. Chaque panneau n'alimente qu'une batterie.

**Validation.** Batterie 7 : 3+4; batterie 5 : panneau 5.

**Fiche scientifique.** La collecte et la répartition d'énergie sont modélisées par des flux additifs.

#### E29 — En équilibre

**Consigne.** Le modèle d'une enveloppe stellaire utilise une force gravitationnelle 12 vers l'intérieur et une force de pression ajustable parmi 6,9,12,15 vers l'extérieur. Choisir l'équilibre.

**Validation.** 12 vers l'extérieur.

**Fiche scientifique.** Une étoile stable présente un équilibre hydrostatique entre gravité et gradient de pression; ici réduit à une couche. [NASA – Star Types](https://science.nasa.gov/universe/stars/types/)

#### E30 — Cycle du Soleil

**Consigne.** Sur la branche d'une étoile solaire, ordonner protoétoile, séquence principale, géante rouge, naine blanche; rattacher l'éjection des couches externes au passage vers le résidu.

**Validation.** Protoétoile→séquence principale→géante rouge→naine blanche; éjection à la transition finale.

**Fiche scientifique.** Une étoile semblable au Soleil produit un résidu compact, la naine blanche, et expulse ses couches externes. [NASA – Star Lifecycle](https://science.nasa.gov/mission/webb/star-lifecycle/)

#### E31 — Le système double

**Consigne.** Deux étoiles de masses m1=3 et m2=1 sont séparées de 8 unités. Placer le barycentre en mesurant depuis l'étoile de masse 3; vérifier m1×d1=m2×d2.

**Validation.** d1=2 et d2=6.

**Fiche scientifique.** Les corps d'un système binaire orbitent autour de leur centre de masse. Débloque l'assemblage des systèmes. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E32 — Énergie distribuée

**Consigne.** Deux générateurs 9 et 7. Charges indivisibles A=6 (valeur8), B=5 (7), C=4 (6), D=3 (5). Chaque générateur dessert une ou plusieurs charges sans dépasser sa puissance. Maximiser la valeur totale.

**Validation.** B+C=9 sur le générateur 9, A=6 sur le générateur 7, D non alimentée; valeur maximale 21. Permuter les générateurs uniquement si les capacités restent respectées.

**Fiche scientifique.** Un réseau discrétisé doit répartir les charges selon la capacité; les valeurs sont des paramètres du jeu.

### Chapitre 5 — Résidus et accrétion

**4 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 12.5 min. Protocole obligatoire : E39, requis pour acheter le niveau 20.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E33 | 16 | La naine blanche | Déduction | 1 | 35 s | 1 K |
| E34 | 16 | Une impulsion régulière | Séquences | 1 | 40 s | 1 K |
| E35 | 17 | Résidus d'étoiles massives | Déduction | 2 | 65 s | 2 K |
| E36 | 17 | Le disque chauffé | Séquences | 2 | 65 s | 2 K |
| E37 | 17 | La masse qui manque | Assemblage | 2 | 80 s | 2 K |
| E38 | 18 | Le pulsar double | Séquences | 3 | 115 s | 3 K |
| E39 | 19 | Aucun déficit d'énergie | Optimisation | 3 | 140 s | 3 K + niveau 20 accessible |
| E40 | 19 | Le noyau invisible | Déduction | 4 | 210 s | 4 K |

#### E33 — La naine blanche

**Consigne.** Choisir le résidu d'une étoile semblable au Soleil parmi géante rouge, naine blanche, pulsar et trou noir.

**Validation.** Naine blanche.

**Fiche scientifique.** La naine blanche est le noyau résiduel chaud d'une étoile de faible ou moyenne masse. [NASA – Star Lifecycle](https://science.nasa.gov/mission/webb/star-lifecycle/)

#### E34 — Une impulsion régulière

**Consigne.** Quatre impulsions sont observées à t=2,6,10,14 s. Choisir la prochaine impulsion parmi 16,18,20,22.

**Validation.** 18 s, période 4 s.

**Fiche scientifique.** Une étoile à neutrons observée comme pulsar peut présenter des impulsions périodiques. [NASA – Stars in an Exoplanet World](https://science.nasa.gov/exoplanets/stars/)

#### E35 — Résidus d'étoiles massives

**Consigne.** Deux scénarios calculés donnent une pression suffisante pour stabiliser le cœur A et un effondrement complet du cœur B. Associer étoile à neutrons et trou noir.

**Validation.** A→étoile à neutrons; B→trou noir.

**Fiche scientifique.** Le résultat dépend des propriétés du cœur et des pertes de masse, pas d'un seuil universel unique pour la masse initiale. [NASA – Star Lifecycle](https://science.nasa.gov/mission/webb/star-lifecycle/)

#### E36 — Le disque chauffé

**Consigne.** Ordonner gaz capturé, disque en rotation, dissipation d'énergie, rayonnement récupéré.

**Validation.** Gaz capturé→disque→dissipation→rayonnement récupéré.

**Fiche scientifique.** La matière en accrétion peut rayonner fortement en perdant de l'énergie orbitale. [NASA – Stars in an Exoplanet World](https://science.nasa.gov/exoplanets/stars/)

#### E37 — La masse qui manque

**Consigne.** Modèle de supernova à bilan de masse normalisé, étoile 12, résidu 2, perte équivalente réservée à l'énergie 1. Déduire la matière éjectée.

**Validation.** 9 unités.

**Fiche scientifique.** Le bilan est un exercice simplifié de conservation masse-énergie; il ne représente pas un rendement stellaire réel. [NASA – Star Lifecycle](https://science.nasa.gov/mission/webb/star-lifecycle/)

#### E38 — Le pulsar double

**Consigne.** Deux pulsars de périodes 3 et 5 s émettent ensemble à t=0. Trouver la première récurrence simultanée et les deux prochains instants d'impulsion de chacun.

**Validation.** t=15; pulsar A : 3,6; B : 5,10.

**Fiche scientifique.** Des périodes régulières peuvent être comparées par leurs multiples dans une simulation de signaux. [NASA – Stars in an Exoplanet World](https://science.nasa.gov/exoplanets/stars/)

#### E39 — Aucun déficit d'énergie

**Consigne.** Demande 28, les étoiles renouvelées donnent 16. Cinq collecteurs supplémentaires A(énergie2,combustible2), B(4,3), C(8,5), D(5,4), E(7,6). Chaque appareil est activé 0 ou 1 fois. Livrer au moins 12 en consommant le moins.

**Validation.** B+C : 12 unités supplémentaires, 8 de combustible (optimum).

**Fiche scientifique.** Le disque d'accrétion convertit une part de l'énergie disponible en rayonnement; le rendement donné est fictif. Débloque le recyclage stellaire. [NASA – Stars in an Exoplanet World](https://science.nasa.gov/exoplanets/stars/)

#### E40 — Le noyau invisible

**Consigne.** A présente des impulsions à t=2,7,12 s, masse 1,4 et rayon 2. B a une surface chaude sans fusion, masse 0,6 et rayon 1 000. C possède un disque lumineux et aucune surface visible. Associer pulsar, naine blanche et trou noir actif; déduire la période de A, puis comparer les densités relatives M/r³ de A et B.

**Validation.** A pulsar, période 5 s; B naine blanche; C trou noir actif. A est plus dense (1,4/8 > 0,6/10^9). Les rayons sont normalisés pour l’exercice.

**Fiche scientifique.** Un trou noir ne se révèle pas directement par une surface lumineuse. Le contexte observationnel est volontairement distinctif. [NASA – Stars in an Exoplanet World](https://science.nasa.gov/exoplanets/stars/)

### Chapitre 6 — Nébuleuses et amas stellaires

**5 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 12.9 min. Protocole obligatoire : E47, requis pour acheter le niveau 24.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E41 | 20 | Une nébuleuse en formation | Séquences | 1 | 35 s | 1 K |
| E42 | 20 | Absorption ou émission | Déduction | 1 | 40 s | 1 K |
| E43 | 21 | Réservoirs de gaz | Optimisation | 2 | 60 s | 2 K |
| E44 | 21 | Filaments de transit | Connexion | 2 | 75 s | 2 K |
| E45 | 21 | Empreinte moléculaire | Déduction | 2 | 80 s | 2 K |
| E46 | 22 | Formation d'un amas | Gravité | 3 | 120 s | 3 K |
| E47 | 23 | Recycler les couches perdues | Optimisation | 3 | 145 s | 3 K + niveau 24 accessible |
| E48 | 23 | Spectre décalé | Déduction | 4 | 220 s | 4 K |

#### E41 — Une nébuleuse en formation

**Consigne.** Classer gaz diffus, nuage dense, effondrement local, protoétoile dans l'ordre de formation simplifié.

**Validation.** Gaz diffus→nuage dense→effondrement→protoétoile.

**Fiche scientifique.** Certaines régions denses des nuages moléculaires s'effondrent sous leur gravité et forment des étoiles. [NASA – Decoding Nebulae](https://science.nasa.gov/universe/stories/quick-reads/decoding-nebulae/)

#### E42 — Absorption ou émission

**Consigne.** Trois graphes : A continuum sans raies, B continuum avec creux, C fond sombre avec pics. Désigner le spectre d'émission de gaz peu dense.

**Validation.** C.

**Fiche scientifique.** Un gaz peu dense excité produit des raies d'émission dans des conditions adaptées. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

#### E43 — Réservoirs de gaz

**Consigne.** Les bacs A=8, B=5, C=3. Prélever exactement 11 unités en vidant uniquement des bacs entiers, avec le minimum de bacs.

**Validation.** A+C, deux bacs.

**Fiche scientifique.** Modèle de collecte de matière sous contrainte discrète.

#### E44 — Filaments de transit

**Consigne.** Connecter S→A ou B puis →T. Capacités S-A 5, S-B 4, A-T 3, B-T 4, A-B 2 (sens A→B). Trouver le flux maximal.

**Validation.** 7 unités; par exemple S-A 3, S-B 4, A-T 3, B-T 4, A-B 0. La coupe vers T limite à 7.

**Fiche scientifique.** Un flux ne peut excéder la capacité des entrées au terminal; c'est un modèle de transport de gaz.

#### E45 — Empreinte moléculaire

**Consigne.** Bibliothèque synthétique H₂=(1,4), CO=(2,6), H₂O=(3,7). Signal observé (1,2,4,6), sans bruit. Identifier les deux composants.

**Validation.** H₂ et CO.

**Fiche scientifique.** Les signatures spectrales schématiques représentent des diagnostics de composition; les vraies molécules ont des spectres complexes. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

#### E46 — Formation d'un amas

**Consigne.** Trois paires d'étoiles ont le même écart r=1 et masses (2,2),(3,1),(4,1). Avec G=1, classer les forces mutuelles décroissantes, égalités autorisées.

**Validation.** Paires 1 et 3 : F=4, puis paire 2 : F=3.

**Fiche scientifique.** La force gravitationnelle entre deux masses ponctuelles vaut Gm₁m₂/r². [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E47 — Recycler les couches perdues

**Consigne.** Une réserve de gaz 20 alimente un lot A coût6/rendement9, B coût8/rendement13, C coût10/rendement15. Chaque processus est utilisable au plus 2 fois. Maximiser le rendement.

**Validation.** 2A+B : coût 20, rendement maximal 31. 2C donne 30; valider toute combinaison atteignant 31 sous le budget.

**Fiche scientifique.** Le recyclage de gaz alimente de nouvelles générations. Débloque la production des amas stellaires. [NASA – Decoding Nebulae](https://science.nasa.gov/universe/stories/quick-reads/decoding-nebulae/)

#### E48 — Spectre décalé

**Consigne.** Spectre observé [110,165,220,250]. Bibliothèque synthétique H=[100,150,200], He=[100,150,250], C=[100,125,200]. Un seul modèle de trois raies partage un facteur multiplicatif commun; une raie parasite est présente. Identifier le modèle, le décalage z et la raie parasite.

**Validation.** H, facteur 1,10, z=0,10 vers le rouge; 250 est la raie parasite.

**Fiche scientifique.** Les longueurs d'onde peuvent être décalées vers le rouge. Un z commun ne suffit pas à lui seul à identifier la cause; le modèle décrit seulement la mesure. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

### Chapitre 7 — Galaxies

**6 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 13.3 min. Protocole obligatoire : E55, requis pour acheter le niveau 28.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E49 | 24 | Le centre de masse | Gravité | 1 | 40 s | 1 K |
| E50 | 24 | Types de galaxies | Déduction | 1 | 40 s | 1 K |
| E51 | 25 | Luminosité apparente | Déduction | 2 | 70 s | 2 K |
| E52 | 25 | L'atelier à quatre branches | Connexion | 2 | 75 s | 2 K |
| E53 | 25 | Masse totale d'un disque | Assemblage | 2 | 85 s | 2 K |
| E54 | 26 | Courbe de rotation | Déduction | 3 | 130 s | 3 K |
| E55 | 27 | Assembler la spirale | Optimisation | 3 | 140 s | 3 K + niveau 28 accessible |
| E56 | 27 | Observer une galaxie | Déduction | 4 | 220 s | 4 K |

#### E49 — Le centre de masse

**Consigne.** Deux amas de masses 2 et 2 sont placés aux positions x=0 et x=10. Placer le centre de masse sur la règle.

**Validation.** x=5.

**Fiche scientifique.** Le centre de masse pondère les positions par les masses. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E50 — Types de galaxies

**Consigne.** Associer trois silhouettes explicites à spirale, elliptique et irrégulière : disque à bras, ovale lisse, forme asymétrique sans structure régulière.

**Validation.** Disque à bras→spirale; ovale lisse→elliptique; asymétrique→irrégulière.

**Fiche scientifique.** Les galaxies présentent différentes morphologies; les silhouettes du jeu sont simplifiées. [NASA – Galaxies](https://science.nasa.gov/universe/galaxies/)

#### E51 — Luminosité apparente

**Consigne.** Deux sources de luminosités intrinsèques L=16 et 9 se trouvent à distances d=4 et d=3. Avec flux normalisé L/d², comparer.

**Validation.** Égalité, flux 1 chacune.

**Fiche scientifique.** La luminosité intrinsèque et la luminosité apparente sont liées par la dilution géométrique. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

#### E52 — L'atelier à quatre branches

**Consigne.** Quatre apports 2,3,5,7 doivent alimenter trois nœuds demandant 7,5,5 sans partage. Assigner les apports.

**Validation.** 7 seul; 5 seul; 2+3 au dernier nœud, les deux nœuds 5 interchangeables.

**Fiche scientifique.** Une allocation de capacités indépendantes est un exercice de planification de flux.

#### E53 — Masse totale d'un disque

**Consigne.** Un modèle de galaxie contient 12 paquets d'étoiles, 3 paquets de gaz et 5 paquets de poussière, masses unitaires 3,2,1. Calculer la masse ordinaire modélisée.

**Validation.** 47 unités : 36+6+5.

**Fiche scientifique.** Une galaxie comprend plusieurs composantes de matière ordinaire; la matière noire n'est pas incluse dans cet exercice. [NASA – Galaxies](https://science.nasa.gov/universe/galaxies/)

#### E54 — Courbe de rotation

**Consigne.** Dans un modèle sphérique simplifié G=1, les vitesses mesurées valent 2 aux rayons 1, 4, 9. Calculer M(r)=rv²/G à chaque rayon, puis dire si la masse enfermée augmente.

**Validation.** 4,16,36; elle augmente.

**Fiche scientifique.** Une courbe plate peut indiquer davantage de masse enfermée aux rayons plus grands dans ce modèle simplifié; les galaxies réelles ne sont pas toutes sphériques. [NASA – Galaxies](https://science.nasa.gov/universe/galaxies/)

#### E55 — Assembler la spirale

**Consigne.** Trois zones demandent exactement 5, 6 et 7 paquets d'étoiles. Paquets indivisibles disponibles de tailles 5, 4, 3, 2, 2, 2. Former les trois ensembles; tous les paquets utilisés.

**Validation.** Exemples valides : 5 seul; 4+2=6; 3+2+2=7. Ou 3+2=5; 4+2=6; 5+2=7. Ou 5 seul; 2+2+2=6; 4+3=7. Valider toute partition exacte utilisant les six paquets une fois.

**Fiche scientifique.** Les galaxies regroupent des populations stellaires; les tailles sont des jetons de jeu. Débloque l'assemblage des galaxies. [NASA – Galaxies](https://science.nasa.gov/universe/galaxies/)

#### E56 — Observer une galaxie

**Consigne.** Six filtres synthétiques couvrent des composantes : A jeunes+anciennes(coût3), B jeunes+poussière(4), C jeunes+gaz chaud(4), D anciennes+poussière(3), E poussière+gaz chaud(2), F anciennes+gaz chaud(5). Chaque composante doit être observée dans au moins deux filtres distincts. Minimiser le coût.

**Validation.** A+C+D+E : coût 12; chacun des quatre composants apparaît dans exactement deux filtres. Optimum unique.

**Fiche scientifique.** L'astronomie multi-longueurs d'onde révèle des composantes différentes; les associations sont simplifiées et les bandes peuvent se chevaucher. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

### Chapitre 8 — Amas et toile cosmique

**7 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 13.6 min. Protocole obligatoire : E63, requis pour acheter le niveau 32.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E57 | 28 | Les masses du groupe | Gravité | 1 | 40 s | 1 K |
| E58 | 28 | Les voisins les plus visibles | Déduction | 1 | 45 s | 1 K |
| E59 | 29 | Cartographie d'un filament | Connexion | 2 | 70 s | 2 K |
| E60 | 29 | Décalages des galaxies | Déduction | 2 | 75 s | 2 K |
| E61 | 29 | Le réseau d'amas | Connexion | 2 | 85 s | 2 K |
| E62 | 30 | Lentille gravitationnelle | Déduction | 3 | 130 s | 3 K |
| E63 | 31 | Réseau des superstructures | Optimisation | 3 | 150 s | 3 K + niveau 32 accessible |
| E64 | 31 | Reconstituer la toile | Connexion | 4 | 220 s | 4 K |

#### E57 — Les masses du groupe

**Consigne.** Deux galaxies de masses normalisées 3 et 6 sont séparées par 3 unités. Avec G=1, comparer F=Mm/r² aux valeurs 1,2,3,6.

**Validation.** F=2.

**Fiche scientifique.** La gravitation relie également les galaxies à grande échelle. [NASA – Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/)

#### E58 — Les voisins les plus visibles

**Consigne.** Trois galaxies de luminosité 4,9,16 sont aux distances 2,1,4. Classer le flux apparent du plus élevé au plus faible avec L/d².

**Validation.** 9 à distance1, puis 4 à distance2 et 16 à distance4 ex æquo.

**Fiche scientifique.** Le flux décroît avec la distance à luminosité égale. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

#### E59 — Cartographie d'un filament

**Consigne.** Relier A à F avec ces liens non orientés : AB, BC, CF, AD, DE, EF, BE. Le coût vaut 1 par lien sauf BE qui vaut 5. Donner tous les chemins de coût minimal.

**Validation.** A-B-C-F et A-D-E-F, coût 3; l'ordre inverse est équivalent.

**Fiche scientifique.** Les structures cosmiques peuvent être représentées comme des graphes de connectivité; les liens ici sont artificiels. [NASA – Galaxies](https://science.nasa.gov/universe/galaxies/)

#### E60 — Décalages des galaxies

**Consigne.** Une même raie de référence 500 nm est observée à 510 nm pour A, 525 nm pour B, et 490 nm pour C. Calculer les z et les ranger.

**Validation.** C=-0,02; A=0,02; B=0,05.

**Fiche scientifique.** Le décalage spectral z mesure le changement relatif de longueur d'onde. [NASA – Spectroscopy 101](https://science.nasa.gov/mission/webb/science-overview/science-explainers/spectroscopy-101-beyond-temperature-and-composition/)

#### E61 — Le réseau d'amas

**Consigne.** Deux routes d'alimentation vers un nœud : A 8 unités/s, B 12; trois extracteurs indivisibles 7,5,8. Répartir pour utiliser tout le débit.

**Validation.** A→8, B→7+5.

**Fiche scientifique.** La conservation des flux est un exercice de répartition de capacité.

#### E62 — Lentille gravitationnelle

**Consigne.** Un simulateur présente : trajectoire droite sans masse, déviation avec une masse intermédiaire, déviation accrue quand la masse augmente à géométrie fixe. Associer les images A=forte courbure, B=droite, C=faible courbure aux masses 0,1,2.

**Validation.** B→0, C→1, A→2.

**Fiche scientifique.** La masse courbe l'espace-temps et peut dévier la lumière; l'ordre est valable pour cette géométrie fixée. [NASA – How Gravity Warps Light](https://science.nasa.gov/universe/stories/quick-reads/how-gravity-warps-light/)

#### E63 — Réseau des superstructures

**Consigne.** Budget 14, chaque route au plus une fois : A(coût6,gain13), B(5,11), C(4,9), D(3,5). Maximiser la valeur.

**Validation.** A+B+D : coût14/gain29; A+C+D coût13/gain27; B+C+D coût12/gain25; A+B+C dépasse le budget.

**Fiche scientifique.** Un réseau de transfert abstrait est optimisé sous contraintes. Débloque les générateurs cosmiques.

#### E64 — Reconstituer la toile

**Consigne.** Relier six nœuds A à F en réseau connexe sans cycles. Coûts AB=4, AC=2, AD=7, BC=3, BD=5, CE=6, DE=1, DF=4, EF=2, BF=8. Minimiser le coût.

**Validation.** DE, AC, EF, BC, BD : coût 13, cinq arêtes.

**Fiche scientifique.** Un arbre couvrant minimal sert ici à optimiser les transferts. La toile cosmique réelle a aussi des cycles et des structures irrégulières. [NASA – Galaxies](https://science.nasa.gov/universe/galaxies/)

### Chapitre 9 — Univers observable

**8 Big Bang nécessaires.** Temps total de résolution à titre indicatif : 13.8 min. Protocole obligatoire : E71, requis pour acheter le niveau 35.

| ID | Déblocage niveau | Énigme | Famille | Difficulté | Durée indicative | Récompense |
|---|---:|---|---|---:|---:|---|
| E65 | 32 | Matière ordinaire répartie | Assemblage | 1 | 40 s | 1 K |
| E66 | 32 | Lire la puissance de dix | Séquences | 1 | 40 s | 1 K |
| E67 | 33 | Construire sans double comptage | Optimisation | 2 | 70 s | 2 K |
| E68 | 33 | Le temps de la lumière | Déduction | 2 | 75 s | 2 K |
| E69 | 33 | Expansion simplifiée | Déduction | 2 | 85 s | 2 K |
| E70 | 34 | Planification de la dernière récolte | Optimisation | 3 | 140 s | 3 K |
| E71 | 34 | Le dernier registre | Déduction | 3 | 150 s | 3 K + niveau 35 accessible |
| E72 | 34 | Le modèle de l'univers | Optimisation | 4 | 230 s | 4 K |

#### E65 — Matière ordinaire répartie

**Consigne.** Bilan fictif : matière totale 100, matière dans objets 12, gaz diffus 88. Placer les deux stocks sans compter les objets une seconde fois.

**Validation.** 12 dans objets, 88 dans gaz diffus, total 100.

**Fiche scientifique.** Une grande partie de la matière ordinaire est diffuse; les proportions proposées sont celles de cet exercice. [Nature Astronomy – A gas-rich cosmic web revealed by the partitioning of the missing baryons](https://www.nature.com/articles/s41550-025-02566-y)

#### E66 — Lire la puissance de dix

**Consigne.** Classer 10⁶, 10²², 10¹², 10⁸⁰ du plus petit au plus grand.

**Validation.** 10⁶, 10¹², 10²², 10⁸⁰.

**Fiche scientifique.** La notation scientifique permet de représenter les très grandes populations. [NASA – Hubble Constant and Tension](https://science.nasa.gov/mission/hubble/science/hubble-constant-and-tension/)

#### E67 — Construire sans double comptage

**Consigne.** Trois galaxies ont 5,7 et 9 milliards d'étoiles; deux catalogues couvrent (A,B) et (B,C). Combien d'étoiles distinctes contient leur union?

**Validation.** 21 milliards, B est compté une seule fois.

**Fiche scientifique.** La hiérarchie des catalogues regroupés évite de compter deux fois une population. [NASA – Galaxies](https://science.nasa.gov/universe/galaxies/)

#### E68 — Le temps de la lumière

**Consigne.** Classer des signaux reçus maintenant émis à des distances pédagogiques 1,10,100 millions d'années-lumière dans l'ordre d'ancienneté décroissante, en ignorant l'expansion.

**Validation.** 100,10,1 millions d'années.

**Fiche scientifique.** Observer un objet éloigné implique de voir un événement plus ancien; l'expansion cosmique est ignorée dans ce modèle local. [NASA – Cosmic Distances](https://science.nasa.gov/solar-system/cosmic-distances/)

#### E69 — Expansion simplifiée

**Consigne.** Dans un modèle local v=70d avec v en km/s et d en Mpc, comparer d=2,5 et 10 et calculer les vitesses.

**Validation.** 140,350,700 km/s.

**Fiche scientifique.** La loi de Hubble-Lemaître décrit en régime local une relation entre distance et vitesse de récession; 70 est une constante pédagogique arrondie. [NASA – Hubble Constant and Tension](https://science.nasa.gov/mission/hubble/science/hubble-constant-and-tension/)

#### E70 — Planification de la dernière récolte

**Consigne.** Demandes distinctes : débris 8, comètes 6, gaz 10. Cinq lots indivisibles 8,6,4,3,3. Chaque lot va à un seul objectif. Former trois stocks exacts.

**Validation.** Débris 8; comètes 6; gaz 4+3+3.

**Fiche scientifique.** Un bilan de production agrégé permet de répartir les lots sans créer ni compter deux fois les mêmes ressources.

#### E71 — Le dernier registre

**Consigne.** Trois catalogues de 4, 3 et 8 milliards d’étoiles. Intersections AB=1, AC=2, BC=1 milliard; l’intersection des trois vaut 0,5 milliard. Déduire le nombre distinct en corrigeant tous les recouvrements.

**Validation.** 4+3+8−1−2−1+0,5=11,5 milliards; ajouter une fois l’intersection triple après avoir retranché les trois intersections doubles.

**Fiche scientifique.** Les recensements combinés exigent la correction des recouvrements. Débloque la synthèse de l'univers. [NASA – Hubble Constant and Tension](https://science.nasa.gov/mission/hubble/science/hubble-constant-and-tension/)

#### E72 — Le modèle de l'univers

**Consigne.** Six installations A coût4/gain9, B5/12, C7/17, D8/18, E6/14, F3/5. Budget 20, sélectionner exactement trois installations distinctes dont au moins B ou D. Maximiser le gain et déterminer le reliquat.

**Validation.** B+C+D : coût 20, gain 47, reliquat 0 (optimum).

**Fiche scientifique.** L'ultime puzzle synthétise l'allocation de ressources; il reste facultatif et son score enrichit l'Atlas.

## Conception des interactions

- Assemblage : glisser-déposer ou sélectionner puis placer; jetons identifiés par forme, signe et étiquette.
- Connexion : cliquer une sortie puis une entrée, déplacer ou retirer les arêtes; afficher capacités et flux.
- Séquences : réorganiser des cartes; les valeurs symétriques ou permutables sont validées par règle.
- Gravité : orbites et trajectoires en 3D ou vue orthographique de précision, curseurs numériques, aperçu avant validation.
- Optimisation : liste d’objets et budget restant, comparaison des rendements sans afficher l’optimum avant succès.
- Déduction : associations de données visuelles, tableaux et réponses numériques à sélectionner; les indices scientifiques nécessaires sont inclus.

Le HUD de production, le pourcentage global et les notifications de création restent visibles sous une forme compacte. Les modèles et indicateurs ne reposent pas exclusivement sur des couleurs; toutes les actions requièrent un clic simple ou une manipulation accessible au trackpad.

## Énigmes hors ligne

Le [document des neuf générateurs chronométrés](enigmes-hors-ligne.md) décrit les variantes procédurales, les solutions d’exemple et les conditions de sélection. Ces défis sont distincts des 72 énigmes de campagne et n’attribuent aucun K.
