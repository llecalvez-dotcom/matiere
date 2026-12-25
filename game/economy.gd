extends RefCounted

const C = preload("campaign.gd")
const PRICES = C.PRICE
const MODULES = C.MODULE
const RATES = C.RATE
const BODIES = C.NAMES
const COSTS = C.COST
const DURATIONS = C.TIME
const PATH = "user://arche-19.json"
const Experiments = preload("experiments.gd")
# Dix-huit premières expériences, puis les suivantes (experiments.gd).
static var KNOWLEDGE:Array = [1,1,2,2,2,3,3,4,4,5,5,6,6,7,7,8,8,10]+Experiments.knowledge()
static var CLICK_REWARDS:Array = [0,1,0,2,0,3,0,0,4,0,5,0,6,0,7,0,8,0]+Experiments.click_rewards()
static var AUTO_REWARDS:Array = [5,0,15,0,15,0,25,30,0,25,0,30,0,35,0,40,0,50]+Experiments.auto_rewards()
const FIRST_INVITATION = 480.0
const INVITATION_INTERVAL = 900.0

const AUTO_REQUIRED=[10,5,4,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3]
# Manual fabrication choices; the final 0 means the largest possible order.
const LOTS=[1,3,10,50,0]
# Petites actions possibles à distance, depuis la barre du bas. Tout le reste
# (gros lots, grands corps, constructions, plans, Big Bang) se fait sur place.
const POCKET_KINDS:=4 # Débris, astéroïdes, comètes et satellites naturels.
const POCKET_LOTS=[1,3]
const PURGE_DELAY:=60.
const PURGE_SECONDS:=5. # Un filtre vidé rend cinq secondes de production.
var purge_wait:=0.
var comfort:Dictionary={} # Feuille suivie et alertes choisies par le joueur.
# Études en cours dans les chambres du laboratoire : {key, cost, remaining, total}.
const STUDY_BAYS:=2
const YIELD:=12. # Rythme général de la production.
const WORK:=.25 # Part des durées de fabrication de référence.
const HAND:=.0075 # Secondes de production récoltées par clic.
const OFFLINE_FROM:=300. # Absence minimale, en secondes, pour sceller un stock.
const LAW_TIME:={"pole:industry":9.,"foundry":8.,"archives":8.,"automates":12.,"inertia":15.,"angular":20.,"gravity":25.,"kepler":35.,"fusion":45.,"radiation":50.,"relativity":70.}
var studies:Array=[]
var study_events:Array=[] # Études terminées, à annoncer.
const PRESTIGE_NAMES=["Collecte", "Clics", "Fabrication", "Automates", "Recherche"]
var prestige_ranks=[0,0,0,0,0]
var prestige_earned:=0
var big_bang_discovered:=false
var researched:Dictionary={}
var built:Dictionary={}
var click_rank:=0
var known_click_rank:=0
var known_collector:=0
var collector_paid:=0. # Matière déjà versée dans le niveau suivant du collecteur.
var drain:=-1.         # Matière dépensée par les automates chaque seconde, lissée.
var spent:=0.
var foundry_rank:=-1
var known_foundry:=-1
var milestones:Array=[]
var milestone_events:Array=[]

var stock := 0.0
var produced := 0.0
var level := 0
var bodies := []
var visual_layout:Variant=null
var navigation_state:Dictionary={}
var factory_ranks:Array=[]
var factory_enabled:Array=[]
var factory_orders:Array=[]
var factory_events:Array=[]
var factory_share:=.4
var factory_wallet:=0.
var credited := []
var manual_sent:Array=[]
var automatic_sent:Array=[]
var legacy_sent:Array=[]
var batch := "1"
var cycle_count := "0"
var sent := "0"
var total := "0"
var weighted_sent := "0"
var weighted_total := "0"
var cycle_value := "0"
var progress_text := "0 %"

func _init():
	for i in C.TARGETS.size():
		bodies.append("0")
		credited.append("0")
		manual_sent.append("0")
		automatic_sent.append("0")
		legacy_sent.append("0")
		factory_ranks.append(0)
		factory_enabled.append(false)
		factory_orders.append({})
		total=C.plus(total,C.TARGETS[i])
		weighted_total=C.plus(weighted_total,C.launch_value(i,C.TARGETS[i]))

var construction := -1
var remaining := 0.0
var construction_total := 0.0
var solved := []
var atlas := []
var bangs := 0
var points := 0
var refining := 0
var fast := false
var puzzle_wait := FIRST_INVITATION
var offered := []
var sound := true
var graphics_detail:=false
var arrived := false
var sealed := 0.0
var challenge := {}
var last_save := 0
var launches := []
var clicks := []

func knowledge() -> int:
	var total := 0
	for i in solved:
		total += KNOWLEDGE[int(i)]
	return total

func bonus() -> float:
	var bonus_percent:=0
	for i in solved: bonus_percent+=AUTO_REWARDS[int(i)]
	return 1.0+bonus_percent/100.

func click_amount()->float:
	var base:=1
	for i in solved: base+=CLICK_REWARDS[int(i)]
	# La main suit la production : sans cela, clics, branche « Clics » et avantage
	# « Main sûre » ne vaudraient plus rien dès le premier collecteur.
	var follows:=rate()*HAND*(1.+(base-1)/100.)
	return (float(base)*multiplier()*pow(1.04,click_rank)+follows)*craft(2)*(10. if boon("clics")>0. else 1.)*pow(1.12,prestige_ranks[1])*(1.+.20*perk("main"))

## Avantage permanent acheté dans le carnet de défis (challenges.gd).
func perk(id:String)->int:
	var feats=comfort.get("feats",{})
	return int(feats.get("perks",{}).get(id,0)) if feats is Dictionary else 0

func research_rank(clicks_upgrade:bool)->int:
	var rank:=0
	for i in solved:
		if (CLICK_REWARDS[int(i)] if clicks_upgrade else AUTO_REWARDS[int(i)])>0: rank+=1
	return rank

## Une coque fissurée perd de l'air : chaque brèche coûte 12 % de production,
## moins avec l'avantage « Blindage ».
func hull()->float:
	return 1.-[.12,.08,.05][mini(2,perk("blindage"))]*mini(3,comfort.get("breaches",[]).size())

func speed() -> int:
	# Réservé aux essais lancés depuis les sources : l’application vendue l’ignore.
	return 30 if fast and OS.is_debug_build() else 1

func multiplier() -> float:
	return pow(3, bangs)

# Maturité : un univers qu'on laisse grandir sans Big Bang concentre de plus en
# plus de matière. C'est ce qui rend la victoire possible sans renaissance ; un
# joueur qui déclenche ses Big Bang tôt n'en profite presque pas.
const MATURITY:=1.09   # par point de Big Bang laissé en attente
const MATURE_FROM:=20 # au-delà de ce nombre de points
var maturity_key:=""
var maturity_now:=1.
var gain_now:=0
var point_now:="0"
func maturity()->float:
	weigh()
	return maturity_now

func rate() -> float:
	var base: float = RATES[level] * multiplier() * maturity() * bonus() * YIELD * pow(1.04,click_rank) * pow(1.05,prestige_ranks[0]) * (1.+.05*milestones.size()) * (1.+LEVEL_GAIN*collector_share())
	return base*craft(0)*hull()*(2. if boon("production")>0. else 1.)

## Effets passagers offerts par les rencontres : {nom: secondes restantes}. Ils se cumulent.
var boons:={}
var harvesting:=false
func boon(key:String)->float: return float(boons.get(key,0.))

func grant(key:String,seconds:float): boons[key]=maxf(boon(key),0.)+seconds

func advance_boons(dt:float):
	for key in boons.keys():
		if key=="clics" and not harvesting: continue # Il attend la première récolte.
		boons[key]-=dt
		if boons[key]<=0.:
			boons.erase(key)
			if key=="clics": harvesting=false

# ---- Échelons ----
## Un échelon par zéro de plus dans une famille : 1, 10, 100… Chaque échelon donne
## +1 % à un métier. C'est ainsi que l'univers lancé change la façon de jouer ; tout
## se relit dans `bodies`, rien n'est enregistré.
const CRAFTS:=[0,0,0,0,1,1,1,2,2,2,2,3,3,3,4,4,4,4]
const CRAFT_NAMES:=["Collecte","Plans moins chers","Clics","Fabrication","Tous les échelons"]
const CRAFT_EFFECTS:=["collecte","plans moins chers","clics","fabrication et automates","effet de tous les échelons"]
const RUNG:=.01
## Univers proposés après un Big Bang : chacun double les échelons d'un métier.
const LAW_FEEDS:=[0,2,2,3,4] # Ce que chaque échelon du métier doublé ajoute à la collecte.
const LAWS:=["Poussiéreux","Fertile","Lumineux","Dense","Structuré"]
var rung_count:=PackedInt32Array([0,0,0,0,0])
var rung_key:=[]

func rungs(i:int)->int:
	return 0 if bodies[i]=="0" else mini(bodies[i].length(),rungs_of(i))

func rungs_of(i:int)->int: return C.TARGETS[i].length()

func rung_sum(goal:=false)->int:
	var total_rungs:=0
	for i in bodies.size(): total_rungs+=rungs_of(i) if goal else rungs(i)
	return total_rungs

## Objets encore nécessaires pour l'échelon suivant de cette famille.
func to_next_rung(i:int)->String:
	if bodies[i]=="0": return "1"
	var next:="1"+"0".repeat(bodies[i].length())
	if not C.less(next,C.TARGETS[i]): next=C.TARGETS[i]
	return C.plus(next,bodies[i],-1) if C.less(bodies[i],next) else "0"

## Ce que rapporte un échelon de cette famille dans cet univers, en pour cent.
func rung_worth(index:int)->float:
	var kind:int=CRAFTS[index]
	return 100.*RUNG*(2. if law()==kind else 1.)*(1. if kind==4 else craft(4))

func law()->int: return int(comfort.get("law",-1))

func craft(kind:int)->float:
	if rung_key!=bodies:
		rung_key=bodies.duplicate()
		rung_count.fill(0)
		for i in bodies.size(): rung_count[CRAFTS[i]]+=rungs(i)
	var tie:=1.+RUNG*rung_count[4]*(2. if law()==4 else 1.)
	if kind==4: return tie
	# Tous les univers se valent : celui qui double un autre métier nourrit aussi la collecte.
	if kind==0 and law()>0: return 1.+RUNG*(rung_count[0]+10+LAW_FEEDS[law()]*rung_count[law()])*tie
	return 1.+RUNG*rung_count[kind]*tie*(2. if law()==kind else 1.)

func threshold() -> String:
	return "25"+"0".repeat(4*bangs)

func gain() -> int:
	weigh()
	return gain_now

## Points, prochain seuil et maturité ne changent qu'avec la valeur lancée : jusqu'à
## 120 doublements de 35 chiffres, trop longs à refaire à chaque image.
func weigh():
	var key:=cycle_value+"/"+str(bangs)
	if key==maturity_key: return
	maturity_key=key
	var at:=threshold()
	var passed:=0
	while not C.less(cycle_value,at):
		at=C.plus(at,at)
		passed+=1
	point_now=at
	gain_now=4+passed if passed>0 and bangs<8 else 0
	maturity_now=pow(MATURITY,maxi(0,gain_now-MATURE_FROM))

func finished() -> bool:
	return sent==total

func update_progress():
	if finished(): progress_text="100 %"
	elif sent=="0": progress_text="0 %"
	else:
		var ratio := float(weighted_sent)*100./float(weighted_total)
		if ratio<.001:
			progress_text=C.scientific(ratio,3)+" %"
		elif ratio>=99.999999: progress_text="> 99,999999 %"
		else: progress_text=("%.6f" % ratio).replace(".",",").rstrip("0").rstrip(",")+" %"

func earn(amount:float):
	stock += amount
	produced += amount
	factory_wallet=minf(stock,factory_wallet+amount*factory_share)

func click():
	if not solved.has(0): return
	harvesting=boon("clics")>0.
	var amount:=click_amount()
	earn(amount)
	clicks.append([Time.get_ticks_msec(),amount])

## Le collecteur se remplit de matière : le joueur verse ce qu'il a, quand il veut. Chaque
## versement augmente tout de suite la production ; à 100 %, le niveau est construit.
const POUR_FROM:=4      # Avant, les collecteurs, très courts, se construisent d'un seul coup.
const HIGH_FROM:=8      # Dès ce niveau, le prix augmente pour compenser les échelons.
const HIGH_PRICE:=[3.4,9.0] # Du niveau 8 au niveau 30.
const POUR_TIME:=150.   # Secondes de production à partir desquelles verser vaut le détour.
const LEVEL_GAIN:=.45   # Production gagnée entre un niveau vide et un niveau rempli.

func collector_total_price()->float:
	# Un niveau déjà commencé avant la version 0.30 garde son ancien prix.
	return PRICES[level]*(1. if level<HIGH_FROM else 2. if int(comfort.get("old_price",-1))==level else lerpf(HIGH_PRICE[0],HIGH_PRICE[1],clampf((level-HIGH_FROM)/22.,0.,1.)))

## Le plan du prochain niveau ne coûte jamais plus que quelques minutes de production.
func collector_plan_price()->float:
	if level<POUR_FROM: return collector_total_price()*.15
	return collector_total_price()*clampf(POUR_TIME*rate()/(collector_total_price()*.85),1./60.,.15)

## Prix du niveau suivant, plan étudié compris.
func collector_price()->float:
	return collector_total_price()*(.85 if known_collector>level else 1.)

## Ce qui reste à verser.
func collector_build_price()->float: return maxf(0.,collector_price()-collector_paid)

## Part du niveau suivant déjà versée, de 0 à 1.
func collector_share()->float:
	return clampf(collector_paid/collector_price(),0.,1.) if level<PRICES.size() and collector_paid>0. else 0.

## Vrai si ce niveau se remplit peu à peu.
func collector_open()->bool: return level>=POUR_FROM and level<PRICES.size() and known_collector>level

## Ce qu'un clic verserait maintenant ; 0 si la réserve est vide.
func collector_pour()->float:
	var rest:=collector_build_price()
	if stock>=rest: return rest
	return stock if collector_open() and stock>=rate() else 0.

## Vrai s'il vaut la peine d'y aller : de quoi finir, ou quelques minutes de production.
func collector_ready()->bool:
	return level<PRICES.size() and (stock>=collector_build_price() or collector_open() and stock>=rate()*POUR_TIME)

## Vrai si de la matière vient d'être versée, ou le niveau construit.
func upgrade() -> bool:
	if level >= MODULES.size() or not solved.has(0): return false
	var amount:=collector_pour()
	if amount<=0.: return false
	if stock>=collector_build_price():
		level+=1
		collector_paid=0.
	else: collector_paid+=amount
	stock=maxf(0.,stock-amount)
	factory_wallet=minf(factory_wallet,stock)
	return true

## Matière offerte directement au collecteur. Elle ne finit jamais un niveau toute seule.
func collector_gift(amount:float)->bool:
	if not collector_open(): return false
	collector_paid=minf(collector_price()*.999,collector_paid+amount)
	return true

## Dépense probable des automates tant qu'on ne l'a pas mesurée.
func expected_drain()->float:
	for i in factory_ranks.size(): if factory_ranks[i]>0 and factory_enabled[i]: return rate()*speed()*factory_share
	return 0.

## Matière qui s'ajoute vraiment à la réserve chaque seconde, automates déduits.
func net_income()->float:
	var gross:=rate()*speed()
	return maxf(gross*.1,gross-(drain if drain>=0. else expected_drain()))

func missing(i:int) -> String:
	return C.plus(C.TARGETS[i],credited[i],-1) if C.less(credited[i],C.TARGETS[i]) else "0"

func category_unlocked(i:int) -> bool:
	return level>=C.UNLOCK[i] and (i==0 or not C.less(credited[i-1],C.PREVIOUS_REQUIRED[i]))

func construction_duration(i:int,quantity:String="1") -> float:
	var extra_levels := maxi(0,level-C.UNLOCK[i])
	var individual:float = DURATIONS[i]*maxf(.25,pow(1.25,-extra_levels))
	var parallel_delay:=minf(4.0,1.+.45*log(maxf(1.,float(quantity)))/log(10.))
	return individual*parallel_delay*WORK/pow(1.10,prestige_ranks[2])/pow(1.08,perk("atelier"))/craft(3)

## À la main, l'assemblage dure toujours assez pour être regardé, jamais plus de trois
## minutes : le canon ne reste pas longtemps occupé.
const SHOW_TIME:=5.
const MANUAL_MAX:=180.
func manual_duration(i:int,quantity:String="1")->float:
	return clampf(construction_duration(i,quantity),SHOW_TIME/pow(1.08,perk("atelier")),MANUAL_MAX)

func reserved(i:int)->String:
	var result:="0"
	if construction==i: result=batch
	if not factory_orders[i].is_empty(): result=C.plus(result,factory_orders[i].quantity)
	return result

func available(i:int,budget_override:float=-1.) -> String:
	var funds:=stock if budget_override<0. else minf(stock,budget_override)
	if funds<COSTS[i] or not category_unlocked(i): return "0"
	var left:=missing(i)
	var held:=reserved(i)
	if not C.less(held,left): return "0"
	left=C.plus(left,held,-1)
	# Bound each parallel order by the current factory and the remaining target.
	# Hand-made orders always allow 50 objects; larger ones follow the collector.
	var capacity := "1"+"0".repeat(level-1)
	if budget_override<0. and C.less(capacity,str(LOTS[-2])): capacity=str(LOTS[-2])
	# Un lot ne dépasse jamais un dixième de l'objectif : une famille ne se finit pas d'un coup.
	var share:=C.plus(C.divide_small(C.TARGETS[i],10).quotient,"1")
	if C.less(share,capacity): capacity=share
	var limit := left if C.less(left,capacity) else capacity
	if funds>=float(limit)*COSTS[i]: return limit
	var budget:float = floor(funds/COSTS[i])
	if budget<1e14:
		var exact := str(int(budget))
		return limit if C.less(limit,exact) else exact
	var power := floori(log(budget)/log(10.))-5
	var rounded := str(floori(budget/pow(10.,power)))+"0".repeat(power)
	return limit if C.less(limit,rounded) else rounded

# Objects in a manual order: 0 asks for as many as possible. A fixed lot is never
# silently reduced, except when fewer objects remain to complete the family.
func lot_size(i:int,wanted:int)->String:
	var most:=available(i)
	if wanted<=0 or most=="0": return most
	var asked:=lot_request(i,wanted)
	return "0" if C.less(most,asked) else asked

func lot_request(i:int,wanted:int)->String:
	var left:=missing(i)
	var held:=reserved(i)
	left=C.plus(left,held,-1) if C.less(held,left) else "0"
	return left if C.less(left,str(wanted)) else str(wanted)

func build(index:int, lot:=1) -> bool:
	if index<0 or index>=BODIES.size() or construction!=-1: return false
	var qty := lot_size(index,lot)
	if qty=="0": return false
	batch = qty
	stock = maxf(0,stock-float(batch)*COSTS[index])
	factory_wallet=minf(factory_wallet,stock)
	construction = index
	remaining = manual_duration(index,batch)
	construction_total = remaining
	return true

func pocket_can(i:int,lot:int)->bool:
	return i>=0 and i<POCKET_KINDS and pocket_lots().has(lot) and built.has("foundry") and i<=foundry_rank and construction==-1 and lot_size(i,lot)!="0"

## Lots possibles depuis la barre du bas.
func pocket_lots()->Array:
	return POCKET_LOTS+[10] if perk("poche")>0 else POCKET_LOTS

func pocket_build(i:int,lot:int)->bool:
	return pocket_can(i,lot) and build(i,lot)

# Seule une petite commande peut aussi être lancée depuis la barre.
func pocket_order()->bool:
	return construction>=0 and construction<POCKET_KINDS and not C.less(str(pocket_lots()[-1]),batch)

func purge_seconds()->float:
	return PURGE_SECONDS+5.*perk("filtre")

func purge()->float:
	if level==0 or purge_wait>0.: return 0.
	var amount:=rate()*purge_seconds()
	earn(amount)
	purge_wait=PURGE_DELAY
	return amount

# Valeur de cycle à atteindre pour gagner un point de plus au Big Bang.
func next_point()->String:
	weigh()
	return point_now

# ---- Études ----

func study_bays()->int:
	return STUDY_BAYS+perk("paillasse")

func studying(key:String)->bool:
	return studies.any(func(item): return item.key==key)

## Durée d'une étude, en secondes : quelques secondes au début, une minute à la fin.
func study_time(key:String)->float:
	var parts:=key.split(":")
	var base:float=LAW_TIME.get(key,20.)
	match parts[0]:
		"collector": base=6.+1.5*int(parts[1])
		"forge": base=10.+3.*int(parts[1])
		"auto": base=8.+1.5*int(parts[1])+3.*int(parts[2])
		"click": base=10.+3.*int(parts[1])
	return base*pow(.85,perk("methode"))

## Le coût est payé au début ; retirer une feuille le rend entièrement.
func begin_study(key:String,cost:float)->bool:
	var price:=laboratory_cost(cost)
	if researched.has(key) or studying(key) or studies.size()>=study_bays() or stock<price: return false
	stock-=price
	factory_wallet=minf(factory_wallet,stock)
	var length:=study_time(key)
	studies.append({"key":key,"cost":price,"remaining":length,"total":length})
	return true

func cancel_study(key:String)->bool:
	for item in studies:
		if item.key!=key: continue
		stock+=float(item.cost)
		studies.erase(item)
		return true
	return false

func advance_studies(dt:float):
	for item in studies.duplicate():
		item.remaining=maxf(0.,float(item.remaining)-dt)
		if item.remaining>0.: continue
		studies.erase(item)
		learn(item.key)
		study_events.append(item.key)

## Un plan ou une loi acquis.
func learn(key:String):
	researched[key]=true
	if key.begins_with("collector:"): known_collector=maxi(known_collector,int(key.get_slice(":",1))+1)
	elif key.begins_with("forge:"): known_foundry=maxi(known_foundry,int(key.get_slice(":",1)))
	elif key.begins_with("click:"): known_click_rank=maxi(known_click_rank,int(key.get_slice(":",1))+1)

func advance(dt: float):
	advance_studies(dt*speed())
	purge_wait=maxf(0.,purge_wait-dt)
	earn(rate()*dt*speed())
	if construction >= 0:
		remaining = maxf(0, remaining-dt)
	advance_factories(dt)
	if dt>0.:
		drain=lerpf(maxf(0.,drain) if drain>=0. else expected_drain(),spent/dt,1.-exp(-dt/30.))
		spent=0.
	advance_births(dt*speed())
	advance_boons(dt)
	var cutoff := Time.get_ticks_msec()-60000
	while not launches.is_empty() and launches[0] <= cutoff:
		launches.pop_front()
	while not clicks.is_empty() and clicks[0][0] <= cutoff:
		clicks.pop_front()

func per_minute() -> float:
	var value := rate()*speed()*60
	for event in clicks:
		value += event[1]
	return value

## Une étoile lancée finit par mourir et laisse un astre de plus, sans rien coûter :
## une étoile massive devient étoile à neutrons ou trou noir, une étoile solaire
## naine blanche. Les envois proches sont regroupés.
const LIVES:={9:[5400.,120.],10:[420.,20.]} # Durée de vie, regroupement en secondes.
var birth_events:Array=[]

func expect_birth(index:int,quantity:String):
	if not LIVES.has(index): return
	var births:Array=comfort.get("births",[])
	for item in births:
		if int(item[1])==index and float(item[0])>LIVES[index][0]-LIVES[index][1]:
			item[2]=C.plus(str(item[2]),quantity)
			return
	births.append([LIVES[index][0],index,quantity])
	comfort["births"]=births

func advance_births(dt:float):
	var births:Array=comfort.get("births",[])
	for item in births.duplicate():
		item[0]=float(item[0])-dt
		if item[0]>0.: continue
		var star:=int(item[1])
		var remnants:Array=[[11,str(item[2])]] if star==9 else []
		if star==10:
			# Un tiers de trous noirs, deux tiers d'étoiles à neutrons.
			var parts:Dictionary=C.divide_small(str(item[2]),3)
			var holes:String=parts.quotient
			if parts.remainder>0 and randi()%3<parts.remainder: holes=C.plus(holes,"1")
			remnants=[[12,C.plus(str(item[2]),holes,-1)],[13,holes]]
		births.erase(item)
		for part in remnants:
			var born:String=part[1]
			var left:=C.plus(missing(part[0]),reserved(part[0]),-1) if C.less(reserved(part[0]),missing(part[0])) else "0"
			# Une chaîne nourrit l'autre sans la remplacer : la moitié de l'objectif au plus.
			var half:String=C.divide_small(C.TARGETS[part[0]],2).quotient
			var room:=C.plus(half,credited[part[0]],-1) if C.less(credited[part[0]],half) else "0"
			if C.less(room,left): left=room
			if C.less(left,born): born=left
			if born=="0": continue
			record_launch(part[0],born,true)
			birth_events.append({"kind":part[0],"quantity":born,"star":star})

## Le joueur a-t-il déjà lancé lui-même un astre de cette famille ? Les naissances ne comptent pas.
func handmade(index:int)->bool: return manual_sent[index]!="0" or legacy_sent[index]!="0"

func record_launch(index:int,quantity:String,automatic:=false):
	expect_birth(index,quantity)
	if automatic: automatic_sent[index]=C.plus(automatic_sent[index],quantity)
	else: manual_sent[index]=C.plus(manual_sent[index],quantity)
	bodies[index] = C.plus(bodies[index],quantity)
	credited[index] = C.plus(credited[index],quantity)
	cycle_count = C.plus(cycle_count,quantity)
	sent = C.plus(sent,quantity)
	var value := C.launch_value(index,quantity)
	weighted_sent = C.plus(weighted_sent,value)
	cycle_value = C.plus(cycle_value,value)
	update_progress()
	if missing(index)=="0" and not milestones.has(index):
		milestones.append(index)
		milestone_events.append(index)
		earn(rate()*120.)
	launches.append(Time.get_ticks_msec())

func launch() -> int:
	if construction == -1 or remaining>0: return -1
	var index := construction
	if C.less(missing(index),batch) or batch=="0": return -1
	record_launch(index,batch)
	construction = -1
	batch = "1"
	return index

func automation_eligible(index:int)->bool:
	return factory_ranks[index]>0 or not C.less(C.plus(manual_sent[index],legacy_sent[index]),str(AUTO_REQUIRED[index]))

func click_upgrade_price(rank:int)->float:
	return maxf(100.,C.PRICE[mini(1+rank*3,C.PRICE.size()-1)]*.10)

func laboratory_cost(amount:float)->float:
	return amount/pow(1.15,prestige_ranks[4])/craft(1)

func build_technology(key:String,cost:float)->bool:
	if not researched.has(key) or built.has(key) or stock<cost: return false
	stock-=cost
	factory_wallet=minf(factory_wallet,stock)
	built[key]=true
	if key=="foundry": first_plan()
	return true

## La Fonderie est livrée avec le plan des débris : rien à étudier avant de fabriquer.
func first_plan():
	known_foundry=maxi(0,known_foundry)
	foundry_rank=maxi(0,foundry_rank)

func prestige_price(index:int)->int:
	return 2+2*int(prestige_ranks[index])

func can_prestige(index:int)->bool:
	if not allocating(): return false
	var rank:int=prestige_ranks[index]
	return rank<5 and bangs>=rank+1 and prestige_earned>=(rank+1)*5 and points>=prestige_price(index)

func buy_prestige(index:int)->bool:
	if not can_prestige(index): return false
	points-=prestige_price(index)
	prestige_ranks[index]+=1
	return true

## Reprend un niveau placé pendant cette répartition.
func refund_prestige(index:int)->bool:
	if not allocating() or prestige_ranks[index]<=0: return false
	prestige_ranks[index]-=1
	points+=prestige_price(index)
	return true

func factory_price(index:int)->float:
	return COSTS[index]*4.*pow(3.,factory_ranks[index])

func buy_factory(index:int)->bool:
	if index<0 or index>=BODIES.size() or not category_unlocked(index) or factory_ranks[index]>=5 or not automation_eligible(index): return false
	var price:=factory_price(index)
	if stock<price: return false
	stock-=price
	factory_wallet=minf(stock,maxf(factory_wallet,stock*factory_share))
	factory_ranks[index]+=1
	factory_enabled[index]=true
	return true

func toggle_factory(index:int):
	if index>=0 and index<BODIES.size() and factory_ranks[index]>0:
		factory_enabled[index]=not factory_enabled[index]

func advance_factories(dt:float):
	if boon("automates")>0.: dt*=5.
	var waiting:Array=[]
	for i in factory_ranks.size():
		if not factory_enabled[i]: continue
		var order:Dictionary=factory_orders[i]
		if not order.is_empty():
			order.remaining=maxf(0.,float(order.remaining)-dt)
			if order.remaining<=0.:
				var qty:String=order.quantity
				record_launch(i,qty,true)
				factory_events.append({"kind":i,"quantity":qty})
				factory_orders[i]={}
		if missing(i)=="0":
			factory_enabled[i]=false
			continue
		if factory_orders[i].is_empty():
			waiting.append(i)
	# Share material among idle machines that can start a batch.
	for index in waiting.size():
		var i:int=waiting[index]
		var funds:=minf(stock,factory_wallet)
		var qty:=available(i,funds/float(waiting.size()-index))
		if qty=="0": continue
		var spending:float=float(qty)*COSTS[i]
		stock=maxf(0.,stock-spending)
		spent+=spending
		factory_wallet=maxf(0.,factory_wallet-spending)
		var duration:float=construction_duration(i,qty)/((1.+.65*(factory_ranks[i]-1))*pow(1.10,prestige_ranks[3])*pow(1.08,perk("convoi")))
		factory_orders[i]={"quantity":qty,"remaining":duration,"total":duration}

func can_reset() -> bool:
	return bangs<8 and gain()>=5 and challenge.is_empty() and construction==-1 and not finished()

## Big Bang : tout repart de zéro, plans et progression compris. Restent les points,
## les bonus permanents, les expériences résolues et les pages de l'Atlas.
func reset_cycle() -> bool:
	if not can_reset(): return false
	var story:Array=comfort.get("universes",[])
	story.append({"sent":sent,"progress":progress_text,"points":gain()})
	comfort["universes"]=story
	prestige_earned += gain()
	points += gain()
	bangs += 1
	level = 0
	click_rank=0
	built.clear()
	foundry_rank=-1
	stock = 0
	sealed = 0 # Le stock hors ligne est de la matière : il disparaît avec le reste.
	produced = 0
	bodies.fill("0")
	comfort.erase("births")
	comfort.erase("gain_seen")
	comfort.erase("old_price")
	comfort.erase("law")
	boons.clear()
	harvesting=false
	factory_ranks.fill(0)
	factory_enabled.fill(false)
	for i in factory_orders.size(): factory_orders[i]={}
	factory_events.clear()
	factory_wallet=0.
	visual_layout=[]
	navigation_state={}
	comfort.erase("goal")
	comfort.erase("sky_turn")
	cycle_count = "0"
	cycle_value = "0"
	clicks.clear()
	launches.clear()
	researched.clear()
	studies.clear()
	study_events.clear()
	known_click_rank=0
	known_collector=0
	collector_paid=0.
	drain=-1.
	known_foundry=-1
	for list in [credited,manual_sent,automatic_sent,legacy_sent]: list.fill("0")
	sent="0"
	weighted_sent="0"
	milestones.clear()
	milestone_events.clear()
	update_progress()
	# Le nouvel univers attend que les points soient répartis, et sa nature choisie.
	comfort["allocate"]=true
	if bangs>=2:
		var offer:=range(LAWS.size())
		offer.shuffle()
		comfort["law_offer"]=offer.slice(0,3)
	return true

## Vrai entre un Big Bang et la validation des bonus : rien d'autre n'est permis.
func allocating()->bool:
	return comfort.has("allocate")

func affordable()->bool:
	for i in PRESTIGE_NAMES.size(): if can_prestige(i): return true
	return false

## Dès le deuxième Big Bang, le joueur choisit son univers parmi trois.
func choosing_law()->bool: return comfort.has("law_offer") and law()<0

func finish_allocation()->bool:
	if affordable() or choosing_law(): return false
	comfort.erase("allocate")
	comfort.erase("law_offer")
	return true

func snapshot_save()->Dictionary:
	var state:={}
	for key in ["stock","produced","level","bodies","construction","remaining","construction_total","solved","atlas","bangs","points","refining","batch","credited","manual_sent","automatic_sent","legacy_sent","fast","sound","graphics_detail","sealed","challenge","arrived","puzzle_wait","offered","visual_layout","navigation_state","factory_ranks","factory_enabled","factory_orders","factory_share","factory_wallet","prestige_ranks","prestige_earned","big_bang_discovered","researched","built","click_rank","known_click_rank","known_collector","collector_paid","foundry_rank","known_foundry","milestones","milestone_events","comfort","studies","purge_wait"]:
		var value=get(key)
		if key!="visual_layout" and (value is Array or value is Dictionary): value=value.duplicate(true)
		state[key]=value
	state.comfort["tarif"]=30
	state["last_save"]=int(Time.get_unix_time_from_system())
	return state

# Compact immutable sky records for the disk. In-memory records remain named
# dictionaries for the game, and older save layouts are still accepted.
func encode_layout(layout:Array)->Array:
	var compact:Array=[]
	compact.resize(layout.size())
	for i in layout.size():
		var entry:Dictionary=layout[i]
		var flags:=0
		if entry.get("factory",false): flags|=1
		if entry.get("population_sample",false): flags|=2
		if entry.get("expanded",false): flags|=4
		if entry.get("sky",false): flags|=8
		var direction:Array=entry.direction
		compact[i]=[entry.kind,entry.quantity,entry.get("slot",0),entry.distance,direction[0],direction[1],direction[2],
			entry.get("visual_factor",2.35 if int(entry.kind)==13 else 1.),flags,entry.get("stellar_age",0.),entry.get("motion_start",0.),entry.get("orbital",{}),entry.get("interaction",{}),entry.get("free_model",false)]
	return compact

func decode_layout(layout:Array)->Array:
	var records:Array=[]
	records.resize(layout.size())
	for i in layout.size():
		var row:Array=layout[i]
		var flags:=int(row[8])
		records[i]={"kind":int(row[0]),"quantity":str(row[1]),"slot":int(row[2]),"distance":float(row[3]),
			"direction":[row[4],row[5],row[6]],"visual_factor":float(row[7]),"factory":bool(flags&1),
			"population_sample":bool(flags&2),"expanded":bool(flags&4),"sky":bool(flags&8),"stellar_age":float(row[9]),"motion_start":float(row[10]) if row.size()>10 else 0.,"orbital":row[11] if row.size()>11 else {},"interaction":row[12] if row.size()>12 else {},"free_model":row[13] if row.size()>13 else false}
	return records

func persist_snapshot(snapshot:Dictionary,path:String)->bool:
	if snapshot.visual_layout is Array:
		snapshot.visual_layout=encode_layout(snapshot.visual_layout)
		snapshot["layout_format"]=2
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return false
	var bytes:=JSON.stringify(snapshot,"",true,true).to_utf8_buffer()
	snapshot.erase("visual_layout") # Libéré ici, hors du fil du jeu : 10 ms avec 80 000 astres.
	var ok:=file.store_buffer(bytes)
	file.flush()
	ok=ok and file.get_error()==OK
	file.close()
	# Un disque plein tronque parfois sans le dire : seule la taille écrite fait foi.
	file=FileAccess.open(path+".tmp",FileAccess.READ)
	ok=ok and file!=null and file.get_length()==bytes.size()
	return ok and DirAccess.rename_absolute(path+".tmp",path)==OK

func save_game(path:=PATH)->bool:
	return persist_snapshot(snapshot_save(),path)

# Une sauvegarde illisible est mise de côté, et la copie prise au dernier
# chargement réussi la remplace.
const BACKUP:=".secours"
const DAMAGED:=".abimee"
const NEWER:=".recente"
var lapsed:=false # Le défi hors ligne a expiré pendant l'absence.
var recovered:="" # "", "secours", "perdue" ou "récente"
var keep_backup:=false # Les tests n'en laissent pas derrière eux.

static func read_save(path:String):
	if not FileAccess.file_exists(path): return null
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK: return null
	var data=parser.data
	return data if data is Dictionary and data.has("last_save") and data.get("bodies") is Array else null

func load_game(path := PATH):
	var wanted:=path
	# Windows efface l'ancien fichier avant de renommer le nouveau : une coupure entre
	# les deux ne laisse que l'écriture complète.
	if not FileAccess.file_exists(path) and read_save(path+".tmp")!=null: DirAccess.copy_absolute(path+".tmp",path)
	# Copy the previous save into the new version without writing to the original.
	if path==PATH and not FileAccess.file_exists(PATH):
		for previous in ["user://arche-18.json","user://arche-17.json","user://arche-16.json","user://arche-15.json","user://arche-14.json","user://arche-13.json","user://arche-12.json","user://arche-11.json","user://arche-10.json","user://arche-09.json","user://arche-08.json","user://arche-07.json","user://arche-06.json","user://arche-051.json","user://arche-05.json"]:
			if FileAccess.file_exists(previous):
				path=previous
				break
	if not FileAccess.file_exists(path): return
	var state = read_save(path)
	if state==null:
		DirAccess.copy_absolute(path,path+DAMAGED)
		state=read_save(path+BACKUP)
		recovered="perdue" if state==null else "secours"
		if state==null: return
	elif path==wanted and (path==PATH or keep_backup): DirAccess.copy_absolute(path,path+BACKUP)
	arrived = state.get("arrived",false)
	graphics_detail=state.get("graphics_detail",false)
	construction_total = float(state.get("construction_total",state.get("remaining",0.0)))
	puzzle_wait = float(state.get("puzzle_wait",FIRST_INVITATION))
	offered = state.get("offered",[])
	for i in offered.size(): offered[i] = int(offered[i])
	for key in ["stock","produced","remaining","sealed"]:
		set(key,float(state.get(key,0)))
	for key in ["level","construction","bangs","points","refining","last_save"]:
		set(key,int(state.get(key,get(key))))
	for key in ["solved","atlas","fast","sound","challenge"]:
		if state.has(key): set(key,state[key])
	for i in solved.size():
		solved[i] = int(solved[i])
	purge_wait=clampf(float(state.get("purge_wait",0.)),0.,PURGE_DELAY)
	batch = state.get("batch","1")
	visual_layout=state.get("visual_layout",null)
	if state.get("layout_format",0)==2 and visual_layout is Array: visual_layout=decode_layout(visual_layout)
	navigation_state=state.get("navigation_state",{})
	if state.get("comfort") is Dictionary: comfort=state.comfort
	var older:bool=not comfort.has("tarif") # Écrite avant la version 0.30.
	if state.get("studies") is Array: studies=state.studies.filter(func(item): return item is Dictionary and item.has_all(["key","cost","remaining","total"]))
	factory_ranks=state.get("factory_ranks",factory_ranks)
	factory_enabled=state.get("factory_enabled",factory_enabled)
	factory_orders=state.get("factory_orders",factory_orders)
	factory_share=float(state.get("factory_share",.4))
	factory_wallet=float(state.get("factory_wallet",stock*factory_share))
	for i in factory_ranks.size(): factory_ranks[i]=int(factory_ranks[i])
	for key in ["prestige_earned","click_rank","known_click_rank","known_collector","foundry_rank","known_foundry"]:
		if state.has(key): set(key,int(state[key]))
	for key in ["prestige_ranks","big_bang_discovered","researched","built","milestones","milestone_events"]:
		if state.has(key): set(key,state[key])
	if not state.has("researched") and (level>0 or bangs>0):
		known_collector=level
		for key in ["collector","foundry","archives","automates"]:
			researched[key]=true
			built[key]=true
		for i in C.UNLOCK.size():
			if level>=C.UNLOCK[i]: foundry_rank=i
		known_foundry=foundry_rank
		big_bang_discovered=level>=6 or bangs>0
		prestige_earned=points+bangs*5
	if built.has("foundry"): first_plan()
	if older and level>=HIGH_FROM: comfort["old_price"]=level
	# Écrite par une version plus récente : l'original est mis de côté, et on garde ce
	# que cette version sait montrer.
	if state.bodies.size()>bodies.size() or level>C.PRICE.size() or state.get("layout_format",0)>2 or solved.any(func(i): return i>=KNOWLEDGE.size()):
		DirAccess.copy_absolute(path,path+NEWER)
		recovered="récente"
		level=mini(level,C.PRICE.size())
		known_collector=mini(known_collector,C.PRICE.size())
		foundry_rank=mini(foundry_rank,bodies.size()-1)
		known_foundry=mini(known_foundry,bodies.size()-1)
		if construction>=bodies.size(): construction=-1
		solved=solved.filter(func(i): return i<KNOWLEDGE.size())
		for list in [factory_ranks,factory_enabled,factory_orders]: list.resize(bodies.size())
		for key in ["credited","manual_sent","automatic_sent","legacy_sent"]: if state.get(key) is Array: state[key].resize(bodies.size())
		if state.get("layout_format",0)>2: visual_layout=null # Le ciel se replace seul.
		elif visual_layout is Array: visual_layout=visual_layout.filter(func(entry): return int(entry.kind)<bodies.size())
	# Older saves only recorded the current universe. Ignore their matter-based percentage.
	for i in mini(state.bodies.size(),bodies.size()):
		var old = state.bodies[i]
		bodies[i] = old if old is String else str(int(old))
		credited[i] = state.credited[i] if state.has("credited") else bodies[i]
	# Earlier versions stored the exact combined totals but not the source.
	# Keep them as a separate historical column instead of guessing.
	if state.has("manual_sent") and state.has("automatic_sent"):
		manual_sent=state.manual_sent
		automatic_sent=state.automatic_sent
		legacy_sent=state.get("legacy_sent",legacy_sent)
	else:
		legacy_sent=credited.duplicate()
	cycle_count = "0"
	cycle_value = "0"
	sent = "0"
	weighted_sent = "0"
	for i in bodies.size():
		cycle_count = C.plus(cycle_count,bodies[i])
		sent = C.plus(sent,credited[i])
		weighted_sent = C.plus(weighted_sent,C.launch_value(i,credited[i]))
		cycle_value = C.plus(cycle_value,C.launch_value(i,bodies[i]))
	# JSON relit les entiers en décimaux, et `has` les distingue : sans conversion, chaque
	# lancement ajoutait 5 % par famille complète. Les listes déjà gonflées sont réparées.
	var complete:=milestones.map(func(i): return int(i))
	milestones=[]
	for i in bodies.size():
		if missing(i)=="0" or complete.has(i): milestones.append(i)
	milestone_events=milestone_events.map(func(i): return int(i)).filter(func(i): return i<bodies.size())
	for i in prestige_ranks.size(): prestige_ranks[i]=int(prestige_ranks[i])
	# Avant la 0.33, un niveau se payait en étapes : ce qui était payé le reste.
	collector_paid=float(state.get("collector_paid",0.))
	if level>=C.PRICE.size(): collector_paid=0.
	elif not state.has("collector_paid") and int(state.get("collector_step",0))>0:
		collector_paid=collector_price()*float(state.collector_step)/maxf(1.,float(state.get("collector_parts",3)))
	collector_paid=clampf(collector_paid,0.,collector_price()*.999) if level<C.PRICE.size() else 0.
	update_progress()
	var now := Time.get_unix_time_from_system()
	# Une étude lancée se poursuit pendant l'absence du joueur.
	for item in studies: item.remaining=maxf(.5,float(item.remaining)-maxf(0.,now-last_save))
	if not challenge.is_empty() and now >= challenge.deadline:
		lapsed=sealed>0
		sealed = 0
		challenge.clear()
	elif challenge.is_empty() and now-last_save>=OFFLINE_FROM:
		# Un vieux stock laissé de côté ne s'ajoute pas, mais ne bloque pas un meilleur.
		sealed = maxf(sealed,floor(rate()*0.05*minf(14400,now-last_save)))
