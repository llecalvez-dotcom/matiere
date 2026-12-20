extends RefCounted

const C = preload("campaign.gd")
const PRICES = C.PRICE
const MODULES = C.MODULE
const RATES = C.RATE
const BODIES = C.NAMES
const COSTS = C.COST
const DURATIONS = C.TIME
const KNOWLEDGE = [1,1,2,2,2,3,3,4,4,5,5,6,6,7,7,8,8,10]
const PATH = "user://arche-12.json"
const CLICK_REWARDS = [0,1,0,2,0,3,0,0,4,0,5,0,6,0,7,0,8,0]
const AUTO_REWARDS = [5,0,15,0,15,0,25,30,0,25,0,30,0,35,0,40,0,50]
const FIRST_INVITATION = 480.0
const INVITATION_INTERVAL = 900.0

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
	return float(base)*multiplier()

func research_rank(clicks_upgrade:bool)->int:
	var rank:=0
	for i in solved:
		if (CLICK_REWARDS[int(i)] if clicks_upgrade else AUTO_REWARDS[int(i)])>0: rank+=1
	return rank

func speed() -> int:
	return 30 if fast else 1

func multiplier() -> float:
	return pow(3, bangs)

func power() -> float:
	return 1.0 + 0.05 * refining

func rate() -> float:
	var base: float = RATES[level] * multiplier() * bonus() * 5.0
	var income := 0.0
	var yields := [2.,250.,1500.,1e5,2e7,1e8,2e8,0.,0.,0.,0.,0.,0.,0.,1e11,0.,0.,0.]
	for i in bodies.size(): income += float(bodies[i])*yields[i]*power()
	return base + minf(income, base*0.25*power())

func threshold() -> String:
	return "25"+"0".repeat(4*bangs)

func gain() -> int:
	if bangs>=8 or C.less(cycle_value,threshold()): return 0
	var reward := 5
	var at := threshold()
	while true:
		at=C.plus(at,at)
		if C.less(cycle_value,at): break
		reward+=1
	return reward

func finished() -> bool:
	return sent==total

func update_progress():
	if finished(): progress_text="100 %"
	elif sent=="0": progress_text="0 %"
	else:
		var ratio := float(weighted_sent)*100./float(weighted_total)
		if ratio<.001:
			var exponent := floori(log(ratio)/log(10.))
			progress_text = ("%.3f" % (ratio/pow(10.,exponent))).replace(".",",")+" × 10"+C.exponent(exponent)+" %"
		elif ratio>=99.999999: progress_text="> 99,999999 %"
		else: progress_text=("%.6f" % ratio).replace(".",",").rstrip("0").rstrip(",")+" %"

func earn(amount:float):
	stock += amount
	produced += amount
	factory_wallet=minf(stock,factory_wallet+amount*factory_share)

func click():
	if not solved.has(0): return
	var amount:=click_amount()
	earn(amount)
	clicks.append([Time.get_ticks_msec(),amount])

func upgrade() -> bool:
	if level >= MODULES.size() or stock < PRICES[level] or not solved.has(0):
		return false
	stock -= PRICES[level]
	factory_wallet=minf(factory_wallet,stock)
	level += 1
	return true

func missing(i:int) -> String:
	return C.plus(C.TARGETS[i],credited[i],-1)

func category_unlocked(i:int) -> bool:
	return level>=C.UNLOCK[i] and (i==0 or not C.less(credited[i-1],C.PREVIOUS_REQUIRED[i]))

func construction_duration(i:int,quantity:String="1") -> float:
	var extra_levels := maxi(0,level-C.UNLOCK[i])
	var individual:float = DURATIONS[i]*maxf(.25,pow(1.25,-extra_levels))
	var parallel_delay:=minf(4.0,1.+.45*log(maxf(1.,float(quantity)))/log(10.))
	return individual*parallel_delay*.45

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
	var capacity := "1"+"0".repeat(level-1)
	var limit := left if C.less(left,capacity) else capacity
	if funds>=float(limit)*COSTS[i]: return limit
	var budget:float = floor(funds/COSTS[i])
	if budget<1e14:
		var exact := str(int(budget))
		return limit if C.less(limit,exact) else exact
	var power := floori(log(budget)/log(10.))-5
	var rounded := str(floori(budget/pow(10.,power)))+"0".repeat(power)
	return limit if C.less(limit,rounded) else rounded

func build(index:int, bulk:=false) -> bool:
	if index<0 or index>=BODIES.size() or construction!=-1: return false
	var qty := available(index)
	if qty=="0": return false
	batch = qty if bulk else "1"
	stock = maxf(0,stock-float(batch)*COSTS[index])
	factory_wallet=minf(factory_wallet,stock)
	construction = index
	remaining = construction_duration(index,batch)
	construction_total = remaining
	return true

func advance(dt: float):
	earn(rate()*dt*speed())
	if construction >= 0:
		remaining = maxf(0, remaining-dt)
	advance_factories(dt)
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

func record_launch(index:int,quantity:String):
	bodies[index] = C.plus(bodies[index],quantity)
	credited[index] = C.plus(credited[index],quantity)
	cycle_count = C.plus(cycle_count,quantity)
	sent = C.plus(sent,quantity)
	var value := C.launch_value(index,quantity)
	weighted_sent = C.plus(weighted_sent,value)
	cycle_value = C.plus(cycle_value,value)
	update_progress()
	launches.append(Time.get_ticks_msec())

func launch() -> int:
	if construction == -1 or remaining>0: return -1
	var index := construction
	if C.less(missing(index),batch) or batch=="0": return -1
	record_launch(index,batch)
	construction = -1
	batch = "1"
	return index

func factory_price(index:int)->float:
	return COSTS[index]*4.*pow(3.,factory_ranks[index])

func buy_factory(index:int)->bool:
	if index<0 or index>=BODIES.size() or not category_unlocked(index) or factory_ranks[index]>=5: return false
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
	var waiting:Array=[]
	for i in factory_ranks.size():
		if not factory_enabled[i]: continue
		var order:Dictionary=factory_orders[i]
		if not order.is_empty():
			order.remaining=maxf(0.,float(order.remaining)-dt)
			if order.remaining<=0.:
				var qty:String=order.quantity
				record_launch(i,qty)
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
		factory_wallet=maxf(0.,factory_wallet-spending)
		var duration:float=construction_duration(i,qty)/(1.+.65*(factory_ranks[i]-1))
		factory_orders[i]={"quantity":qty,"remaining":duration,"total":duration}

func can_reset() -> bool:
	return bangs<8 and gain()>=5 and sealed==0 and construction==-1 and not finished()

func reset_cycle() -> bool:
	if not can_reset(): return false
	points += gain()-5
	bangs += 1
	level = 0
	stock = 0
	produced = 0
	bodies.fill("0")
	factory_ranks.fill(0)
	factory_enabled.fill(false)
	for i in factory_orders.size(): factory_orders[i]={}
	factory_events.clear()
	factory_wallet=0.
	visual_layout=[]
	navigation_state={}
	cycle_count = "0"
	cycle_value = "0"
	clicks.clear()
	launches.clear()
	return true

func save_game(path := PATH) -> bool:
	var state := {}
	for key in ["stock","produced","level","bodies","construction","remaining","construction_total","solved","atlas","bangs","points","refining","batch","credited","fast","sound","sealed","challenge","arrived","puzzle_wait","offered","visual_layout","navigation_state","factory_ranks","factory_enabled","factory_orders","factory_share","factory_wallet"]:
		state[key] = get(key)
	state["last_save"] = int(Time.get_unix_time_from_system())
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify(state,"",true,true))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path+".tmp",path) == OK

func load_game(path := PATH):
	# Copy the previous save into the new version without writing to the original.
	if path==PATH and not FileAccess.file_exists(PATH):
		for previous in ["user://arche-11.json","user://arche-10.json","user://arche-09.json","user://arche-08.json","user://arche-07.json","user://arche-06.json","user://arche-051.json","user://arche-05.json"]:
			if FileAccess.file_exists(previous):
				path=previous
				break
	if not FileAccess.file_exists(path): return
	var state = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not state is Dictionary or not state.has("last_save"): return
	arrived = state.get("arrived",false)
	construction_total = float(state.get("construction_total",state.get("remaining",0.0)))
	puzzle_wait = float(state.get("puzzle_wait",FIRST_INVITATION))
	offered = state.get("offered",[])
	for i in offered.size(): offered[i] = int(offered[i])
	for key in ["stock","produced","remaining","sealed"]:
		set(key,float(state.get(key,0)))
	for key in ["level","construction","bangs","points","refining","last_save"]:
		set(key,int(state[key]))
	for key in ["solved","atlas","fast","sound","challenge"]:
		set(key,state[key])
	for i in solved.size():
		solved[i] = int(solved[i])
	batch = state.get("batch","1")
	visual_layout=state.get("visual_layout",null)
	navigation_state=state.get("navigation_state",{})
	factory_ranks=state.get("factory_ranks",factory_ranks)
	factory_enabled=state.get("factory_enabled",factory_enabled)
	factory_orders=state.get("factory_orders",factory_orders)
	factory_share=float(state.get("factory_share",.4))
	factory_wallet=float(state.get("factory_wallet",stock*factory_share))
	for i in factory_ranks.size(): factory_ranks[i]=int(factory_ranks[i])
	# Older saves only recorded the current universe. Ignore their matter-based percentage.
	for i in state.bodies.size():
		var old = state.bodies[i]
		bodies[i] = old if old is String else str(int(old))
		credited[i] = state.credited[i] if state.has("credited") else bodies[i]
	cycle_count = "0"
	cycle_value = "0"
	sent = "0"
	weighted_sent = "0"
	for i in bodies.size():
		cycle_count = C.plus(cycle_count,bodies[i])
		sent = C.plus(sent,credited[i])
		weighted_sent = C.plus(weighted_sent,C.launch_value(i,credited[i]))
		cycle_value = C.plus(cycle_value,C.launch_value(i,bodies[i]))
	update_progress()
	var now := Time.get_unix_time_from_system()
	if not challenge.is_empty() and now >= challenge.deadline:
		sealed = 0
		challenge.clear()
	elif sealed == 0 and now-last_save >= 1:
		sealed = floor(rate()*0.05*minf(14400,now-last_save))
