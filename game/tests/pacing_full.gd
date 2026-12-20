extends SceneTree

const Economy=preload("res://economy.gd")
const C=preload("res://campaign.gd")
const R=preload("res://research.gd")
var elapsed:=0.
var research_time:=480.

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
		fund(s,s.PRICES[s.level])
		assert(s.upgrade())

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

func simulate(resets:int,automate:=false):
	elapsed=0.
	research_time=480.
	var s=Economy.new()
	s.solved=[0]
	for cycle in resets:
		var cap:=mini(35,4+4*cycle)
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
		print("Big Bang ",cycle+1," à ",round(elapsed/36.)/100.," h")
	upgrade_to(s,35)
	unlock_available(s)
	if automate:
		s.factory_share=1.
		for kind in C.NAMES.size():
			fund(s,s.factory_price(kind))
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
	print("0 Big Bang : ",simulate(0)," h")
	quit()
