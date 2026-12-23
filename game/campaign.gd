extends RefCounted

# The stellar subtotal is already covered by its four populations.
# Use canonical decimal integers even when one launch represents > 2^63 bodies.
const NAMES = ["Débris","Astéroïde","Comète","Satellite naturel","Planète rocheuse","Sous-Neptune","Géante gazeuse","Naine rouge","Étoile orangée","Étoile solaire","Étoile massive","Naine blanche","Étoile à neutrons","Trou noir stellaire","Nébuleuse planétaire","Système stellaire","Galaxie","Amas de galaxies"]
const TARGETS = ["10000000000000000000000000000000000",
	"10000000000000000000000000000",
	"1000000000000000000000000000000000",
	"100000000000000000000000",
	"6000000000000000000000",
	"3000000000000000000000",
	"1000000000000000000000",
	"7300000000000000000000",
	"1300000000000000000000",
	"600000000000000000000",
	"800000000000000000000",
	"1000000000000000000000",
	"10000000000000000000",
	"40000000000000000000",
	"1000000000000000",
	"7000000000000000000000",
	"2000000000000",
	"1000000000"]
const UNLOCK = [1,3,5,6,8,9,10,11,12,13,14,15,18,19,21,23,28,31]
const COST = [275.,6e4,1e6,1e8,1e10,5e10,1e11,1e12,5e14,1e15,1e16,2e16,1e17,1e18,1e20,1e17,1e25,1e28]
# Times at first unlock. Larger lots add a bounded logarithmic duration.
const TIME = [12.,62.,95.,130.,180.,205.,240.,270.,300.,330.,360.,390.,450.,510.,570.,630.,690.,810.]
const PREVIOUS_REQUIRED = ["0","10","3","3","3","2","2","2","2","2","2","2","2","2","2","2","2","2"]
# Each object is worth ten times the preceding family, for campaign and prestige only.
static func launch_value(i:int, quantity:String="1") -> String:
	return "0" if quantity=="0" else quantity+"0".repeat(i)

const PRICE = [50.0,
	750.0,
	22000.0,
	180000.0,
	2400000.0,
	24000000.0,
	390000000.0,
	4200000000.0,
	222716439046.4699 * 3.5,
	1984962352379.7358 * 5.0,
	17690995587186.027 * 6.5,
	157671164135995.4 * 7.5,
	4215737188585363.5 * 9.0,
	3.757279724252018e+16 * 9.0,
	3.3486790790705197e+17 * 9.0,
	2.984513370730443e+18 * 9.0,
	8.239124162592337e+19 * 12.0,
	7.343127139310819e+20 * 12.0,
	6.544568951746123e+21 * 12.0,
	5.8328532179247065e+22 * 12.0,
	1.5595607707415595e+24 * 15.0,
	1.38996e+25 * 15.0,
	1.238803153968379e+26 * 15.0,
	1.1040844731373588e+27 * 15.0,
	2.9520489673877148e+28 * 18.0,
	2.631016411601051e+29 * 18.0,
	2.3448958450847326e+30 * 18.0,
	2.089890621757687e+31 * 18.0,
	5.587850931715357e+32 * 20.0,
	4.9801773850428273e+33 * 20.0,
	4.438587766491875e+34 * 20.0,
	3.955895510874876e+35 * 20.0,
	1.0577086755678902e+37 * 20.0,
	9.426838493720822e+37 * 20.0,
	8.401678651163971e+38 * 20.0]
const MODULE = ["Collecteur initial",
	"Condensation",
	"Extraction rocheuse",
	"Réseau de collecteurs",
	"Collecte cométaire",
	"Extraction lunaire",
	"Raffinage minéral",
	"Industrie planétaire",
	"Compression atmosphérique",
	"Programme de fusion",
	"Réplicateurs stellaires",
	"Collecte radiative",
	"Ingénierie solaire",
	"Séries stellaires",
	"Évolution stellaire",
	"Assemblage des systèmes",
	"Fabrication en cohortes",
	"Formation des résidus compacts",
	"Accrétion contrôlée",
	"Recyclage stellaire",
	"Collecte des nébuleuses",
	"Chaînes interstellaires",
	"Automatisation interstellaire",
	"Production des amas stellaires",
	"Réplicateurs intergalactiques",
	"Fabrication massive",
	"Réseau de transfert",
	"Assemblage des galaxies",
	"Raffinage galactique",
	"Colonies de fabrication",
	"Assemblage des amas",
	"Générateurs cosmiques",
	"Collecte du gaz diffus",
	"Construction universelle",
	"Synthèse de l’univers"]
const RATE = [0.,1.,17.825018762674908,
	158.86564694485628,
	1415.8915687682747,
	12619.14688960386,
	112468.26503806982,
	1002374.467254543,
	8933671.84301925,
	79621434.11069939,
	709626778.4671491,
	6324555320.336759,
	56367658625.28899,
	502377286301.91437,
	4477442277136.676,
	39905246299377.49,
	355655882007784.56,
	3169786384922222.0,
	2.825075089245499e+16,
	2.517850823588322e+17,
	2.2440369086039306e+18,
	2e+19,
	1.782501876267488e+20,
	1.5886564694485579e+21,
	1.415891568768269e+22,
	1.2619146889603782e+23,
	1.1246826503806981e+24,
	1.002374467254543e+25,
	8.933671843019234e+25,
	7.962143411069906e+26,
	7.096267784671463e+27,
	6.324555320336759e+28,
	5.636765862528899e+29,
	5.023772863019144e+30,
	4.477442277136657e+31,
	3.990524629937733e+32]
const NOTES = [
	"","",
	"La chaleur d’une étoile peut libérer du gaz et des poussières du noyau glacé d’une comète.",
	"Un satellite naturel orbite autour d’un autre corps, par exemple la Lune autour de la Terre.",
	"Les planètes rocheuses possèdent une surface solide. Le fer et les silicates constituent une grande partie de la Terre.",
	"Une sous-Neptune est plus petite que Neptune. Sa taille seule ne suffit pas à en déterminer la composition.",
	"Jupiter est principalement formée d’hydrogène et d’hélium. Ses bandes dessinent les courants de son atmosphère.",
	"Peu lumineuses, les naines rouges consomment leur hydrogène très lentement.",
	"Une étoile orangée de la séquence principale est plus froide que le Soleil.",
	"Dans le cœur du Soleil, la fusion transforme des noyaux d’hydrogène en hélium et libère de l’énergie.",
	"Les étoiles massives consomment leur combustible très vite. Certaines finissent en supernova.",
	"Une naine blanche est le cœur dense et chaud laissé par une étoile de masse modérée.",
	"Une étoile à neutrons concentre plus d’une masse solaire dans une sphère d’une vingtaine de kilomètres.",
	"Un trou noir stellaire peut naître de l’effondrement d’une étoile massive. Le rayonnement visible provient du gaz environnant.",
	"Une nébuleuse planétaire est une enveloppe de gaz expulsée par une étoile en fin de vie.",
	"La gravitation peut maintenir plusieurs étoiles ensemble. Un système binaire en réunit deux.",
	"Une galaxie rassemble des étoiles, du gaz, de la poussière et de la matière noire liés par la gravitation.",
	"Les amas rassemblent des galaxies et un gaz très chaud qui rayonne en rayons X."
]

static func less(a:String,b:String) -> bool:
	return a.length()<b.length() or (a.length()==b.length() and a<b)

static func plus(a:String,b:String,signum:=1) -> String:
	# For subtraction the caller guarantees a >= b.
	var carry := 0
	var out := ""
	for i in range(1,maxi(a.length(),b.length())+1):
		var digit := carry
		if i<=a.length(): digit+=int(a[-i])
		if i<=b.length(): digit+=signum*int(b[-i])
		out = str(posmod(digit,10))+out
		carry = floori(digit/10.)
	if carry>0: out = "1"+out
	assert(carry>=0)
	out=out.lstrip("0")
	return "0" if out.is_empty() else out

static func compact(digits:String) -> String:
	if digits.length()<=6: return digits
	var tail := digits.substr(1,3).rstrip("0")
	return digits[0]+("" if tail=="" else ","+tail)+" × 10"+exponent(digits.length()-1)

## Mantisse et puissance de dix. log(1000)/log(10) vaut 2,9999… : sans précaution,
## mille s'écrirait 10,00 × 10².
static func scientific(value:float,digits:=2) -> String:
	var power:=floori(log(value)/log(10.)+1e-9)
	var figure:=value/pow(10.,power)
	if figure>=10.-.5*pow(10.,-digits):
		power+=1
		figure/=10.
	return ("%.*f" % [digits,figure]).replace(".",",")+" × 10"+exponent(power)

static func exponent(value:int) -> String:
	var out := "⁻" if value<0 else ""
	for ch in str(absi(value)): out+="⁰¹²³⁴⁵⁶⁷⁸⁹"[int(ch)]
	return out

# Exact decimal partitioning: equal full salvos plus at most one object difference.
static func divide_small(quantity:String, divisor:int) -> Dictionary:
	var quotient := ""
	var remainder := 0
	for ch in quantity:
		var digit := remainder*10+int(ch)
		quotient += str(floori(float(digit)/divisor))
		remainder = digit%divisor
	quotient=quotient.lstrip("0")
	return {"quotient":"0" if quotient=="" else quotient,"remainder":remainder}

static func salvo_quantities(quantity:String, limit:=90) -> Array:
	var shots:=limit if not less(quantity,str(limit)) else int(quantity)
	if shots<=0: return []
	var split:=divide_small(quantity,shots)
	var result:=[]
	for i in shots:
		result.append(plus(split.quotient,"1") if i<split.remainder else split.quotient)
	return result
