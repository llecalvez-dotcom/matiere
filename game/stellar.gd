extends RefCounted

# Representative lifetimes for the simulation, compressed independently of real time.
# References: https://science.nasa.gov/universe/stars/ and /stars/types/
const GAME_LIFETIME=[43200.,7200.,5400.,420.]
const ACTUAL_LIFETIME=["Jusqu’à plusieurs milliers de milliards d’années","Plusieurs dizaines de milliards d’années","Environ 10 milliards d’années","Quelques millions à quelques dizaines de millions d’années"]
const COLORS=[Color("f48d68"),Color("ffb66c"),Color("fff1ba"),Color("b8daff"),Color("f3f5ff"),Color("9dd5ff")]

static func is_star(kind:int)->bool:
	return kind>=7 and kind<=10

static func lifetime(kind:int)->float:
	return GAME_LIFETIME[kind-7]

static func stage(kind:int,age:float)->int:
	var fraction:=age/lifetime(kind)
	if fraction>=1.: return 3
	if fraction>=.94: return 2
	if fraction>=.78: return 1
	return 0

static func stage_name(kind:int,phase:int)->String:
	if phase==0: return "Fusion de l’hydrogène"
	if kind==7:
		return ["","Étoile vieillissante","Épuisement du combustible","Résidu théorique"][phase]
	if kind==10:
		return ["","Supergéante","Effondrement et supernova","Résidu compact"][phase]
	return ["","Géante rouge","Éjection de l’enveloppe","Naine blanche"][phase]

static func discovery(kind:int,phase:int)->String:
	return ["Naine rouge","Étoile orangée","Étoile solaire","Étoile massive"][kind-7]+" · "+stage_name(kind,phase)

static func explanation(kind:int,phase:int)->String:
	if phase==0: return "La fusion de l’hydrogène soutient l’étoile pendant la majeure partie de sa vie."
	if kind==7:
		return ["","Les naines rouges de faible masse consomment leur combustible très lentement. L’Univers est encore trop jeune pour qu’on en ait vu vieillir une seule : leur fin de vie est une prédiction des modèles.","D’après les modèles, une petite naine rouge ne devient pas géante. Elle se réchauffe, brille davantage, et ne rejette pas de nébuleuse.","Il devrait rester une petite naine blanche faite surtout d’hélium, qui se refroidit lentement. Ce sera dans plusieurs milliers de milliards d’années."][phase]
	if kind==10:
		return ["","Les couches externes peuvent se dilater en supergéante.","Le cœur de certaines étoiles massives s’effondre, déclenchant une explosion qui disperse des éléments.","Le cœur survivant forme une étoile à neutrons ou un trou noir selon sa masse et son évolution."][phase]
	return ["","Lorsque l’hydrogène central est épuisé, une étoile de masse comparable au Soleil peut se dilater en géante rouge.","Elle peut expulser ses couches externes et éclairer le gaz environnant.","Le cœur compact restant devient une naine blanche qui se refroidit progressivement."][phase]

# Dilatation visible de l'étoile à chaque phase. Une naine rouge ne devient pas géante.
static func swell(kind:int,phase:int)->float:
	if kind==7 or phase==0: return 1.
	return [1.,2.3,1.5,.34][phase] if kind<10 else [1.,2.8,3.,.02][phase]

# Découvertes supplémentaires, liées à ce que l'étoile laisse derrière elle.
const LEGACY:={
	"Naissance d’un pulsar":{"kind":12,"body":"Le cœur effondré tourne plusieurs fois par seconde, comme une patineuse qui ramène ses bras. Ses pôles magnétiques émettent deux faisceaux qui balaient l’espace. Quand l’un d’eux passe sur nous, on reçoit un battement."},
	"Naissance d’un trou noir":{"kind":13,"body":"Le cœur était trop lourd pour être retenu, même par les neutrons. Il s’effondre sur lui-même, et plus rien ne sort d’en deçà de son horizon, pas même la lumière. L’enveloppe de l’étoile, elle, continue sa route."},
	"Poussière d’étoiles":{"kind":14,"body":"Chaque supernova disperse de l’oxygène, du silicium et du fer. Ces éléments se mêlent au gaz voisin et entrent dans la composition d’autres étoiles, de planètes et d’êtres vivants. Le calcium de tes os vient de là."},
}

static func legacy(kind:int,slot:int)->String:
	return "Naissance d’un trou noir" if remnant_kind(kind,slot)==13 else "Naissance d’un pulsar"

static func phase_color(kind:int,phase:int)->Color:
	if phase==1: return Color("ff8664")
	if phase==2: return Color("fbd6a3")
	if phase==3: return Color("b8d5fa")
	return COLORS[kind-7]


static func remnant_kind(kind:int,slot:int)->int:
	if kind==10: return 13 if slot%3==0 else 12
	return 11
