extends RefCounted
## Les dix-huit premières expériences, puis celles de experiments.gd.
## Leur numéro est enregistré dans les sauvegardes.

const Experiments=preload("experiments.gd")
const FIRST_SET:=18

const FIRST_NAMES = ["L’atome minimal","Deux noyaux, même élément","Les pièces de l’eau","Neutralité","La chaîne de condensation","Bilan de réaction","Protocole des débris","Chaîne parallèle","Les orbites","La lumière des étoiles","Un photon en voyage","Le destin du Soleil","Densité extrême","Le combustible de la fusion","L’effondrement massif","Horizon des événements","Décalage spectral","Cartographie cosmique"]
const FIRST_LEVELS = [0,1,1,2,2,2,3,3,5,8,11,13,16,18,21,24,28,32]
const ORDER_PUZZLES=[4,11,14]
const TASKS = [
	"Un atome, c’est un noyau entouré d’électrons. Le plus simple est l’hydrogène-1 : son noyau n’a qu’une particule, un proton (+). Ajoute ce qu’il faut d’électrons (−) pour que les charges s’annulent.",
	"Tout noyau d’hydrogène a un seul proton. Le chiffre de H-1, H-2 ou H-3 compte toutes les particules du noyau. Combien de neutrons chacun contient-il ?",
	"Avec 7 atomes H et 4 atomes O, fabrique exactement trois molécules H₂O. Combien d’atomes de chaque élément te reste-t-il ?",
	"Distribue 5 électrons entre deux noyaux de charges +3 et +2. Les deux atomes doivent être neutres.",
	"Reconstitue la chaîne du flux de matière. Sélectionne les trois modules dans le sens du trajet, de la collecte au stockage.",
	"Équilibre la réaction H₂ + O₂ → H₂O. Règle les trois coefficients pour utiliser les plus petits entiers positifs possibles.",
	"Répartis les trois fragments entre deux bacs de capacité 5. Clique sur chaque fragment pour l’affecter au bac A ou B.",
	"Avec un budget de 17, obtiens le plus grand débit possible. Sous chaque lettre : le prix de la machine, puis son débit par seconde. A et B peuvent être prises en double.",
	"Deux planètes orbitent autour de la même étoile. D’après la loi de Kepler, P² est proportionnel à a³. La seconde a une orbite 4 fois plus grande. Combien de fois sa période est-elle plus longue ?",
	"À luminosité identique, la lumière reçue décroît comme l’inverse du carré de la distance. De combien faut-il diviser le flux quand la distance est multipliée par 2 puis par 3 ?",
	"Un photon traverse trois régions successives de 2, 5 et 9 années-lumière. Combien d’années le trajet complet dure-t-il, vu de la Terre ?",
	"Remets dans l’ordre les principales phases de l’évolution d’une étoile semblable au Soleil, après sa naissance.",
	"Deux boules ont la même masse, mais la seconde a un rayon dix fois plus petit. Elle est donc plus dense : 10 fois, 100 fois, davantage ? Donne le nombre de zéros.",
	"Voici deux noyaux de deutérium (H-2) et un noyau de tritium (H-3). Combien de protons et de neutrons contiennent-ils en tout ?",
	"Classe les étapes d’une étoile massive dont l’effondrement produit un résidu compact.",
	"Pour un trou noir non tournant, le rayon de Schwarzschild est proportionnel à la masse. Un trou noir de 3 masses solaires grossit jusqu’à 12. Par quel facteur son rayon est-il multiplié ?",
	"Une raie émise à 400 nm est observée à 600 nm. Calcule z = (observée − émise) / émise et exprime le résultat en dixièmes.",
	"Budget de 27 crédits. Choisis au maximum trois récepteurs A, trois B et deux C. Les coûts et débits sont indiqués. Maximise le nombre de régions cartographiées par seconde."
]
const FIELDS = [
	["Protons +","Neutrons","Électrons −"],["H-1","H-2","H-3"],["H restant","O restant"],["Noyau +3","Noyau +2"],
	["Réservoir","Collecteur","Condenseur"],["H₂","O₂","H₂O"],["2","3","5"],["A    3  /  4","B    5  /  7","C    6  /  10","D    8  /  13"],
	["Facteur période"],["Distance ×2","Distance ×3"],["Années"],["Naine blanche","Géante rouge","Séquence principale","Nébuleuse planétaire"],
	["Nombre de zéros"],["Protons","Neutrons"],["Supernova","Séquence principale","Supergéante","Résidu compact"],["Facteur"],["Dixièmes"],["A  4 / 7","B  7 / 13","C  9 / 16"]
]
const LIMITS = [[3,3,3],[2,2,2],[7,4],[5,5],[],[5,5,5],[],[2,2,1,1],[12],[10,12],[24],[],[6],[8,8],[],[10],[10],[3,3,2]]
const FIRST_HINTS = [
	"L’hydrogène-1 a un proton et aucun neutron. Un seul électron annule la charge du proton.",
	"Retire le proton de chaque total : ce qui reste, ce sont les neutrons.",
	"Chaque molécule consomme deux H et un O. Retire trois fois cette recette du stock.",
	"Un électron compense une charge positive. Regarde chaque noyau séparément.",
	"Le réservoir reçoit la matière déjà condensée.",
	"Il faut autant d’atomes de chaque élément des deux côtés. Commence par les deux atomes d’oxygène de O₂.",
	"Un fragment remplit un bac à lui seul. Les deux autres s’additionnent.",
	"Essaie les deux machines les plus puissantes ensemble, puis utilise le budget restant.",
	"4³ = 4 × 4 × 4 = 64. Quel nombre, multiplié par lui-même, donne 64 ?",
	"Le carré de 2 vaut 4. Procède de même avec 3.",
	"Une année-lumière est la distance parcourue par la lumière en une année.",
	"La géante perd ses couches externes, qui forment une nébuleuse. Son cœur reste seul.",
	"Le volume suit le cube du rayon : il est divisé par 10 × 10 × 10. La masse, elle, ne change pas.",
	"Le deutérium contient 1 proton et 1 neutron ; le tritium 1 proton et 2 neutrons.",
	"La fusion stable précède l’expansion, puis l’effondrement.",
	"Divise la masse finale par la masse initiale.",
	"Soustrais 400 de 600, puis divise par 400 et multiplie par 10.",
	"Compare les combinaisons remplissant le budget de 27. Deux B coûtent 14 ; que peut-on ajouter avec les 13 crédits restants ?"
]
const FIRST_NOTES = [
	"Voici l’hydrogène, l’atome le plus léger et le plus répandu de l’univers. Un proton au centre, un électron autour : c’est tout.",
	"Les isotopes d’un élément partagent le même nombre de protons. Leur nombre de neutrons change.",
	"Dans une molécule d’eau, un atome d’oxygène est lié à deux atomes d’hydrogène.",
	"Une charge électrique nulle signifie que les charges des protons et des électrons se compensent.",
	"Dans cet atelier, la matière passe du collecteur au condenseur puis au réservoir. Un goulot d’étranglement limite le débit de toute la chaîne.",
	"Dans une réaction chimique ordinaire, les atomes sont réarrangés. Chaque côté de cette équation contient quatre H et deux O.",
	"Le tri répartit la masse entre deux destinations. Les deux bacs reçoivent chacun cinq unités.",
	"Le mélange A, C et D donne 27 unités par seconde pour 17 crédits. L’optimum dépend du budget et de la capacité de chaque machine.",
	"La troisième loi de Kepler relie la période d’une orbite à la taille de son demi-grand axe.",
	"Une source lumineuse isotrope répartit son énergie sur des sphères d’aire croissante.",
	"La lumière nous révèle le passé : l’année-lumière mesure une distance.",
	"Une étoile comparable au Soleil se dilate, expulse ses couches externes puis laisse une naine blanche.",
	"La densité est la masse divisée par le volume. Une petite taille peut correspondre à une densité extrême.",
	"Le deutérium et le tritium sont les noyaux les plus faciles à faire fusionner sur Terre. Le Soleil, lui, part de l’hydrogène-1.",
	"Certaines étoiles massives laissent une étoile à neutrons ou un trou noir après l’effondrement.",
	"Le rayon de Schwarzschild est proportionnel à la masse dans le cas idéal sans rotation ni charge.",
	"Le décalage spectral mesure le changement relatif de longueur d’onde.",
	"La combinaison d’un récepteur A, deux B et un C donne 49 régions par seconde pour 27 crédits. Cette optimisation illustre la planification d’un relevé."
]
const FIRST_SOLUTIONS = [[1,0,1],[0,1,2],[1,1],[3,2],[1,2,0],[2,1,2],[1,1,2],[1,0,1,1],[8],[4,9],[16],[2,1,3,0],[3],[3,4],[1,2,0,3],[4],[5],[1,2,1]]

static var NAMES:Array = FIRST_NAMES+Experiments.column("title")
static var LEVELS:Array = FIRST_LEVELS+Experiments.column("level")
static var HINTS:Array = FIRST_HINTS+Experiments.column("hint")
static var NOTES:Array = FIRST_NOTES+Experiments.column("note")
static var SEQUENCE:Array = by_level()

# Ordre des invitations : du plus simple au plus avancé.
static func by_level() -> Array:
	var order := range(LEVELS.size())
	order.sort_custom(func(a,b): return a<b if LEVELS[a]==LEVELS[b] else LEVELS[a]<LEVELS[b])
	return order

static func experiment(index: int) -> Dictionary:
	return Experiments.LIST[index-FIRST_SET] if index>=FIRST_SET else {}

static func valid(index: int,answer: Array) -> bool:
	if index >= FIRST_SET: return Experiments.valid(Experiments.LIST[index-FIRST_SET],answer)
	if index == 6: return answer == [1,1,2] or answer == [2,2,1]
	return answer == FIRST_SOLUTIONS[index]

# Ce que le premier atome a de juste ou de faux, dit sans vocabulaire de physicien.
static func atom_state(answer: Array) -> String:
	if answer[0]+answer[1]+answer[2]==0: return "Commence par le noyau."
	var charge:int=answer[0]-answer[2]
	return "Noyau : %s   ·   Charge : %s" % [["vide","1 particule"][answer[0]+answer[1]] if answer[0]+answer[1]<2 else "%d particules" % (answer[0]+answer[1]),"neutre" if charge==0 else ("+%d" % charge if charge>0 else "−%d" % -charge)]

static func atom_advice(answer: Array) -> String:
	if answer[0]==0: return "Le noyau n’a pas de proton. Il lui en faut un."
	if answer[0]>1: return "Avec %d protons, c’est %s. L’hydrogène n’en a qu’un." % [answer[0],"de l’hélium" if answer[0]==2 else "du lithium"]
	if answer[1]>0: return "C’est un hydrogène plus lourd. Le noyau de l’hydrogène-1 n’a pas de neutron."
	if answer[2]==0: return "Il manque un électron pour annuler la charge du proton."
	return "Trop d’électrons : un seul suffit pour annuler la charge du proton."

static func solution(index: int) -> Array:
	return Experiments.solve(Experiments.LIST[index-FIRST_SET]) if index>=FIRST_SET else FIRST_SOLUTIONS[index]

static func generate_atoms() -> Dictionary:
	# Nombres de neutrons pour H-1 à H-3, He-3/4 et Li-6/7.
	var neutrons := {1:[0,1,2], 2:[1,2], 3:[3,4]}
	var p := randi_range(1,3)
	var choices: Array = neutrons[p].duplicate()
	choices.shuffle()
	var a: int = choices[0]
	var b: int = choices[1]
	var other := p%3+1
	var atoms := [[p,a,p],[p,b,p],[p,a,p-1],
		[other,neutrons[other][0],other],[other,neutrons[other][1],other]]
	# Les trois éléments ont des sommes distinctes sauf H-2 + H-3 et He-3 + He-4.
	if a+b == atoms[3][1]+atoms[4][1]: atoms[4][2] = other-1
	atoms.shuffle()
	return {"atoms":atoms, "target":a+b, "deadline":Time.get_unix_time_from_system()+30}

static func valid_atoms(challenge: Dictionary,picks: Array) -> bool:
	if picks.size()!=2 or picks[0]==picks[1]: return false
	var a = challenge.atoms[picks[0]]
	var b = challenge.atoms[picks[1]]
	return a[0]==b[0] and a[0]==a[2] and b[0]==b[2] and a[1]+b[1]==challenge.target
