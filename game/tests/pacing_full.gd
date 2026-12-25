extends SceneTree
## Durée simulée d'une campagne complète, avec la vraie économie du jeu.
## godot --headless --path game --script res://tests/pacing_full.gd            (tous les profils)
## godot --headless --path game --script res://tests/pacing_full.gd -- 4 typique (un seul)
## Ce n'est pas une partie humaine : le joueur simulé ne se trompe pas et ne
## s'absente pas. « extra » : part de production gagnée avec le carnet de bord, les
## rencontres et les tâches de bord ; « perks » : heures pour gagner tous les avantages du carnet.
## Le profil « typique » clique moins et perd un quart du temps.
const Economy=preload("res://economy.gd")
const C=preload("res://campaign.gd")
const R=preload("res://research.gd")
const PROFILES:={
	"assidu":{"clicks":3.,"waste":0.,"extra":.25,"perks":14.,"invest":true,"automate":true},
	"typique":{"clicks":1.,"waste":.25,"extra":.14,"perks":26.,"invest":true,"automate":true},
	"manuel":{"clicks":3.,"waste":0.,"extra":.13,"perks":26.,"invest":false,"automate":false}}
var elapsed:=0.
var research_time:=480.
var profile:Dictionary
var journal:=[]
# Attentes entre deux gestes utiles : acheter, étudier, fabriquer, lancer.
const LONG:=300.
var last_act:=0.
var waits:=[]

func act(what:String,s):
	if elapsed-last_act>1.: waits.append([elapsed-last_act,"%d min %d s, %s, niveau %d, %d Big Bang" % [int((elapsed-last_act)/60.),int(fmod(elapsed-last_act,60.)),what,s.level,s.bangs]])
	last_act=elapsed

func _initialize():
	run.call_deferred()

func advance(s,seconds:float):
	if seconds<=0.: return
	s.advance(seconds)
	s.earn((profile.clicks*s.click_amount()+profile.extra*s.rate())*seconds)
	elapsed+=seconds*(1.+profile.waste)
	var rank:=mini(5,floori(elapsed/3600./profile.perks*5.))
	if rank!=s.perk("atelier"): s.comfort["feats"]={"perks":{"main":rank,"methode":rank,"atelier":rank,"convoi":rank}}
	while elapsed>=research_time:
		for i in R.SEQUENCE:
			if s.level>=R.LEVELS[i] and not s.solved.has(i):
				s.solved.append(i)
				break
		research_time+=Economy.INVITATION_INTERVAL

func fund(s,cost:float):
	while s.stock<cost:
		var income:float=s.rate()*(1.+profile.extra)+profile.clicks*s.click_amount()
		var delay:=maxf(.001,(cost-s.stock)/income+.001)
		advance(s,minf(delay,maxf(.001,research_time-elapsed)))

func study(s,key:String,cost:float):
	if s.researched.has(key): return
	fund(s,s.laboratory_cost(cost))
	act("étude",s)
	assert(s.begin_study(key,cost))
	while s.studying(key): advance(s,minf(2.,s.studies[-1].remaining+.001))
	s.study_events.clear()

func raise_station(s,key:String,cost:float):
	study(s,key,cost)
	if s.built.has(key): return
	fund(s,cost)
	act("machine",s)
	assert(s.build_technology(key,cost))

func open_forges(s):
	for i in C.UNLOCK.size():
		if s.level<C.UNLOCK[i] or i<=s.foundry_rank: continue
		if i>s.known_foundry:
			if i==7: study(s,"fusion",C.COST[7]*.02)
			if i==13: study(s,"relativity",C.COST[13]*.02)
			study(s,"forge:"+str(i),C.COST[i]*.05)
		fund(s,C.COST[i]*.05)
		act("plan de la Fonderie",s)
		s.stock-=C.COST[i]*.05
		s.foundry_rank=i

func climb(s,level:int):
	while s.level<level:
		if s.known_collector==s.level:
			study(s,"collector:"+str(s.level),s.collector_plan_price())
		var from:int=s.level
		while s.level==from:
			var whole:float=s.collector_price()
			var amount:float=minf(s.collector_build_price(),s.rate()*s.POUR_TIME) if s.collector_open() else s.collector_build_price()
			fund(s,amount)
			act("versement",s)
			var parts:float=maxf(1.,whole/amount)
			assert(s.upgrade())
			if s.level==from: populate(s,parts)
		if s.level==1: study(s,"pole:industry",100.)
		raise_station(s,"foundry",20.)
		if s.level==2: raise_station(s,"automates",150.)
		if profile.invest and s.click_rank<10 and s.level>=2+s.click_rank*3:
			var cost:float=s.click_upgrade_price(s.click_rank)*.5
			if s.known_click_rank==s.click_rank:
				study(s,"click:"+str(s.click_rank),cost)
			fund(s,cost)
			s.stock-=cost
			s.click_rank+=1
		open_forges(s)
		unlock_available(s)
		populate(s)

# Entre deux collecteurs, le joueur lance le corps dont le prochain échelon est le
# moins cher, pour un dixième du prochain prix.
func populate(s,parts:=1.):
	if s.level>=C.PRICE.size(): return
	var budget:float=s.collector_total_price()*.10/parts
	var best:=best_value(s)
	if best<0: return
	var most:=minf(budget/C.COST[best],minf(pow(10.,s.level-1),float(s.missing(best))))
	if most>=1.: dispatch(s,best,floorf(most))

func best_value(s)->int:
	var best:=-1
	var ratio:=INF
	for i in C.NAMES.size():
		if s.category_unlocked(i) and i<=s.foundry_rank and s.missing(i)!="0":
			var price:float=C.COST[i]*float(s.to_next_rung(i))
			if price<ratio:
				best=i
				ratio=price
	return best

func dispatch(s,kind:int,qty:float):
	# Une grosse commande part en plusieurs lots, comme le ferait un joueur.
	var left:=minf(qty,float(s.missing(kind)))
	while left>=1.:
		var income:float=s.rate()*(1.+profile.extra)+profile.clicks*s.click_amount()
		var lot:=clampf(floorf((s.stock+income*150.)/C.COST[kind]),1.,left)
		fund(s,lot*C.COST[kind])
		if s.missing(kind)=="0": return # Des étoiles mortes ont fini la famille entre-temps.
		act("fabrication",s)
		assert(s.build(kind,0))
		lot=float(s.batch)
		advance(s,s.remaining+.001)
		act("lancement",s)
		assert(s.launch()==kind)
		left-=lot

func unlock_available(s):
	for i in range(1,C.NAMES.size()):
		if s.level<C.UNLOCK[i]: break
		while C.less(s.credited[i-1],C.PREVIOUS_REQUIRED[i]):
			dispatch(s,i-1,float(C.PREVIOUS_REQUIRED[i])-float(s.credited[i-1]))

func simulate(resets:int,name:String)->float:
	profile=PROFILES[name]
	elapsed=0.
	research_time=Economy.FIRST_INVITATION
	journal=[]
	waits=[]
	last_act=0.
	var s=Economy.new()
	s.solved=[0]
	for cycle in resets:
		# Le joueur attend plus longtemps quand il prévoit moins de renaissances.
		var cap:=mini(34,maxi(6,4+4*cycle))
		climb(s,cap)
		unlock_available(s)
		while s.gain()<5:
			var best:=best_value(s)
			assert(best>=0)
			var needed:=maxf(1.,ceil(float(C.plus(s.threshold(),s.cycle_value,-1))/pow(10.,best))+1.)
			dispatch(s,best,minf(needed,minf(pow(10.,s.level-1),float(s.missing(best)))))
		assert(s.reset_cycle())
		if profile.invest:
			for category in [0,2,3,1,4]:
				while s.can_prestige(category): assert(s.buy_prestige(category))
		# Dès le deuxième Big Bang, le joueur choisit son univers parmi trois.
		if cycle>0: s.comfort["law"]=[0,1,4,3][cycle%4]
		journal.append(snappedf(elapsed/3600.,.01))
	climb(s,35)
	unlock_available(s)
	if profile.automate:
		s.factory_share=1.
		for kind in C.NAMES.size():
			if s.missing(kind)=="0": continue
			if not s.automation_eligible(kind): dispatch(s,kind,float(Economy.AUTO_REQUIRED[kind]))
			fund(s,s.factory_price(kind)*1.1)
			s.stock-=s.factory_price(kind)*.1
			act("automate",s)
			assert(s.buy_factory(kind))
		var steps:=0
		while not s.finished() and steps<400000:
			advance(s,2.)
			s.factory_events.clear()
			steps+=1
			if steps%60!=0: continue
			# En regardant finir ses automates, le joueur améliore ceux qu'il peut payer.
			for kind in C.NAMES.size():
				if s.missing(kind)=="0" or s.factory_ranks[kind]>=5 or s.stock<s.factory_price(kind): continue
				if s.buy_factory(kind): act("automate",s)
				break
	else:
		for kind in C.NAMES.size():
			while s.missing(kind)!="0": dispatch(s,kind,minf(pow(10.,s.level-1),float(s.missing(kind))))
	act("dernier envoi",s)
	assert(s.finished() and s.sent==s.total)
	return elapsed/3600.

func run():
	var args:=OS.get_cmdline_user_args()
	var cases:=[[8,"typique"],[8,"assidu"],[8,"manuel"],[4,"typique"],[0,"typique"]]
	if args.size()>=2: cases=[[int(args[0]),args[1]]]
	var results:={}
	var longest:={}
	for item in cases:
		var hours:=simulate(item[0],item[1])
		results["%d %s" % item]=hours
		longest["%d %s" % item]=waits.map(func(entry): return entry[0]).max()
		waits.sort_custom(func(a,b): return a[0]>b[0])
		var long:=waits.filter(func(item): return item[0]>LONG)
		print("   attentes de plus de 5 min : %d, %.1f h en tout. Les plus longues : %s" % [long.size(),long.reduce(func(sum,item): return sum+item[0],0.)/3600.," · ".join(waits.slice(0,4).map(func(item): return item[1]))])
		print("%d Big Bang · %s : %.1f h   (renaissances à %s h)" % [item[0],item[1],hours,", ".join(journal.map(func(value): return str(value)))])
	var sound:=true
	if args.is_empty():
		# Objectif du créateur : 15 à 25 h avec plusieurs Big Bang ; sans aucun,
		# nettement plus long, mais possible.
		for name in results:
			if name!="0 typique": sound=sound and results[name]>=15. and results[name]<=25.
		sound=sound and results["0 typique"]>1.4*results["8 typique"] and results["0 typique"]<80.
		sound=sound and maturity_rules()
		# Avec plusieurs Big Bang, il y a toujours un geste utile à moins de cinq minutes.
		for name in longest:
			if name!="0 typique": sound=sound and longest[name]<=LONG
		print("Rythme de campagne conforme" if sound else "Rythme de campagne hors objectif")
	quit(0 if sound else 1)

# La maturité ne récompense que l'attente, et disparaît au Big Bang.
func maturity_rules()->bool:
	var s=Economy.new()
	s.solved=[0]
	s.level=12
	var young:float=s.maturity()
	s.cycle_value=s.threshold()
	var ready:float=s.maturity()
	s.cycle_value="1"+"0".repeat(20)
	var old:float=s.maturity()
	var before:float=s.rate()
	var fine:bool=young==1. and ready==1. and old>10. and s.reset_cycle() and s.maturity()==1. and before>0.
	s.bangs=8
	s.cycle_value="1"+"0".repeat(60)
	return fine and s.maturity()==1.
