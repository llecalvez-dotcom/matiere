extends RefCounted

const PRICES = [50.0, 1460.0, 49018.8, 436880.53]
const MODULES = ["Collecteur initial", "Condensation", "Extraction rocheuse", "Réseau de collecteurs"]
const RATES = [0.0, 1.0, 17.825, 158.866, 1415.89]
const BODIES = ["Débris", "Astéroïde"]
const COSTS = [1000, 100000]
const DURATIONS = [2.0, 10.0]
const KNOWLEDGE = [1,1,2,2,2,3,3,4]
const PATH = "user://arche.json"

var stock := 0.0
var produced := 0.0
var level := 0
var bodies := [0,0]
var construction := -1
var remaining := 0.0
var solved := []
var atlas := []
var bangs := 0
var points := 0
var refining := 0
var best := 0.0
var fast := true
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
	var k := knowledge()
	if k == 18: return 1.25
	if k >= 6: return 1.15
	if k >= 2: return 1.05
	return 1.0

func speed() -> int:
	return 30 if fast else 1

func multiplier() -> float:
	return pow(3, bangs)

func power() -> float:
	return 1.0 + 0.05 * refining

func rate() -> float:
	var base: float = RATES[level] * multiplier() * bonus()
	var income: float = (bodies[0]*2 + bodies[1]*250) * power()
	return base + minf(income, base*0.25*power())

func gain() -> int:
	return int(10 * pow(maxf(0, log(maxf(1, produced))/log(10)-5), 2))

func earn(amount: float):
	stock += amount
	produced += amount
	if bangs == 0 and produced > 0:
		var ratio: float = 1 if level == 4 else clampf(stock / PRICES[level], 0, 1)
		var stage := minf(4,level+ratio)
		best = maxf(best, 0.0000001 if produced <= 1 else stage*0.75)

func click():
	earn(multiplier())
	clicks.append([Time.get_ticks_msec(),multiplier()])

func upgrade() -> bool:
	if level >= 4 or stock < PRICES[level] or (level == 3 and not solved.has(6)):
		return false
	stock -= PRICES[level]
	level += 1
	earn(0)
	return true

func build(index: int) -> bool:
	if index < 0 or index >= 2 or construction != -1 or level < 1+2*index or stock < COSTS[index]:
		return false
	stock -= COSTS[index]
	construction = index
	remaining = DURATIONS[index]/pow(1.25,level)
	return true

func advance(dt: float):
	earn(rate()*dt*speed())
	if construction >= 0:
		remaining = maxf(0, remaining-dt)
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

func launch() -> int:
	if construction == -1 or remaining > 0: return -1
	var index := construction
	bodies[index] += 1
	launches.append(Time.get_ticks_msec())
	construction = -1
	return index

func can_reset() -> bool:
	return level == 4 and solved.has(6) and gain()+points >= 5 and sealed == 0 and construction == -1 and bangs < 8

func reset_cycle() -> bool:
	if not can_reset(): return false
	points += gain()-5
	bangs += 1
	level = 0
	stock = 0
	produced = 0
	bodies = [0,0]
	clicks.clear()
	launches.clear()
	best = 3.0
	return true

func save_game(path := PATH) -> bool:
	var state := {}
	for key in ["stock","produced","level","bodies","construction","remaining","solved","atlas","bangs","points","refining","best","fast","sound","sealed","challenge","arrived"]:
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
	if not FileAccess.file_exists(path): return
	var state = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not state is Dictionary or not state.has("last_save"): return
	arrived = state.get("arrived",false)
	for key in ["stock","produced","remaining","best","sealed"]:
		set(key,float(state.get(key,0)))
	for key in ["level","construction","bangs","points","refining","last_save"]:
		set(key,int(state[key]))
	for key in ["bodies","solved","atlas","fast","sound","challenge"]:
		set(key,state[key])
	for i in solved.size():
		solved[i] = int(solved[i])
	bodies = [int(bodies[0]),int(bodies[1])]
	var now := Time.get_unix_time_from_system()
	if not challenge.is_empty() and now >= challenge.deadline:
		sealed = 0
		challenge.clear()
	elif sealed == 0 and now-last_save >= 1:
		sealed = floor(rate()*0.05*minf(14400,now-last_save))
