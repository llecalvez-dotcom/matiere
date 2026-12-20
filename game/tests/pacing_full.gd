extends SceneTree

const Economy=preload("res://economy.gd")
const C=preload("res://campaign.gd")
const R=preload("res://research.gd")
var elapsed:=0.
var research_time:=480.
var invest:=false

func _initialize():
	run.call_deferred()

func advance(s,seconds:float):
	if seconds<=0.: return
	s.advance(seconds)
	s.earn(3.*s.click_amount()*seconds)
	elapsed+=seconds
	while elapsed>=research_time:
		for i in R.NAMES.size():
			if s.level>=R.LEVELS[i] and not s.solved.has(i):
				s.solved.append(i)
				break
		research_time+=900.

func fund(s,cost:float):
	while s.stock<cost:
		var income:float=s.rate()+3.*s.click_amount()
		var delay:=maxf(.001,(cost-s.stock)/income+.001)
		# Allow scheduled experiments to modify the rate during long intervals.
		advance(s,minf(delay,maxf(.001,research_time-elapsed)))

func upgrade_to(s,level:int):
	while s.level<level:
		if s.known_collector==s.level:
			fund(s,s.laboratory_cost(s.collector_total_price()*.15))
			assert(s.study("collector:"+str(s.level),s.collector_total_price()*.15))
			s.known_collector+=1
		fund(s,s.collector_build_price())
		assert(s.upgrade())
		if invest and s.click_rank<10 and s.level>=2+s.click_rank*3:
			var cost:float=s.click_upgrade_price(s.click_rank)*.5
			if s.known_click_rank==s.click_rank:
				fund(s,s.laboratory_cost(cost))
				assert(s.study("click:"+str(s.click_rank),cost))
				s.known_click_rank+=1
			fund(s,cost)
			s.stock-=cost
			s.click_rank+=1
		if s.level>=1 and not s.built.has("foundry"):
			if not s.researched.has("foundry"):
				fund(s,20.)
				assert(s.study("foundry",20.))
			fund(s,20.)
			assert(s.build_technology("foundry",20.))
		for i in C.UNLOCK.size():
			if s.level<C.UNLOCK[i] or i<=s.foundry_rank: continue
			if i>s.known_foundry:
				var physical_law: String="fusion" if i==7 else ("relativity" if i==13 else "")
				if physical_law!="" and not s.researched.has(physical_law):
					fund(s,s.laboratory_cost(C.COST[i]*.02))
					assert(s.study(physical_law,C.COST[i]*.02))
				fund(s,s.laboratory_cost(C.COST[i]*.05))
				assert(s.study("forge:"+str(i),C.COST[i]*.05))
				s.known_foundry=i
			fund(s,C.COST[i]*.05)
			s.stock-=C.COST[i]*.05
			s.foundry_rank=i

func dispatch(s,kind:int,qty:float):
	fund(s,qty*s.COSTS[kind])
	assert(s.build(kind,true))
	advance(s,s.remaining+.001)
	assert(s.launch()==kind)

func unlock_available(s):
	for i in range(1,C.NAMES.size()):
		if s.level<C.UNLOCK[i]: break
		while C.less(s.credited[i-1],C.PREVIOUS_REQUIRED[i]):
			dispatch(s,i-1,float(C.PREVIOUS_REQUIRED[i])-float(s.credited[i-1]))

func simulate(resets:int,automate:=false,spend:=false):
	invest=spend
	elapsed=0.
	research_time=480.
	var s=Economy.new()
	s.solved=[0]
	for cycle in resets:
		var cap:=mini(35,maxi(6,4+4*cycle))
		upgrade_to(s,cap)
		unlock_available(s)
		while s.gain()<5:
			var best:=-1
			var ratio:=INF
			for i in C.NAMES.size():
				if s.category_unlocked(i) and s.missing(i)!="0":
					var price:float=s.COSTS[i]/pow(10.,i)
					if price<ratio:
						best=i
						ratio=price
			assert(best>=0)
			var remaining:=float(C.plus(s.threshold(),s.cycle_value,-1))
			var needed:=maxf(1.,ceil(remaining/pow(10.,best))+1.)
			var qty:=minf(needed,minf(pow(10.,s.level-1),float(s.missing(best))))
			dispatch(s,best,qty)
		assert(s.reset_cycle())
		if invest:
			for category in [0,2,3,1,4]:
				while s.can_prestige(category): assert(s.buy_prestige(category))
		print("Big Bang ",cycle+1," à ",round(elapsed/36.)/100.," h")
	upgrade_to(s,35)
	unlock_available(s)
	if automate:
		s.factory_share=1.
		for kind in C.NAMES.size():
			if not s.automation_eligible(kind): dispatch(s,kind,float(s.AUTO_REQUIRED[kind]))
			fund(s,s.factory_price(kind)*1.1)
			s.stock-=s.factory_price(kind)*.1
			assert(s.buy_factory(kind))
		var steps:=0
		while not s.finished() and steps<100000:
			advance(s,1.)
			s.factory_events.clear()
			steps+=1
	else:
		for kind in C.NAMES.size():
			while s.missing(kind)!="0":
				dispatch(s,kind,minf(pow(10.,s.level-1),float(s.missing(kind))))
	assert(s.finished() and s.sent==s.total)
	return elapsed/3600.

func run():
	print("Simulation manuelle (3 clics/s, expériences au calendrier, pas de production hors ligne)")
	print("8 Big Bang : ",simulate(8)," h")
	print("8 Big Bang avec les 18 automates au dernier cycle : ",simulate(8,true)," h")
	# No-reset route is intentionally much slower, while remaining possible.
	print("8 Big Bang avec améliorations et automates : ",simulate(8,true,true)," h")
	print("0 Big Bang : ",simulate(0)," h")
	quit()
