extends Node
## La voix de l'univers. Chaque famille lancée ajoute une note tenue ou quelques
## gouttes de verre, en boucles de durées différentes : l'accord ne se répète pas. Un
## Big Bang ramène le silence. Ici aussi : la cloche des arrivées, le ronron de la
## Fonderie et l'éclat des supernovas. Sons écrits par tools/voix.py.
const NOTES:=[293.66,440.,369.99,587.33,220.,329.63,146.83,493.88,739.99,880.,110.,1174.66,987.77,73.42,659.26,246.94,185.,554.37]
const BELL:=preload("res://sounds/cloche.res")
const HUM:=preload("res://sounds/ronron.res")
const BLAST:=preload("res://sounds/eclat.res")
const ALONE:=-15.  # Une seule voix ; chacune baisse quand le chœur grandit.
const CROWD:=-20.
const RISE:=6.
var game
var voices:=[]     # Un lecteur par famille, silencieux tant qu'elle n'existe pas.
var gains:=PackedFloat32Array()
var bells:=[]
var hum:=AudioStreamPlayer.new()
var blast:=AudioStreamPlayer.new()
var duck:=0.       # Décibels retirés au chœur, le temps d'un événement.
var duck_goal:=0.
var duck_wait:=0.
var level:=0.
var pending:=[]    # Cloches à venir : [secondes, fréquence, volume].
var last_blast:=-1e9
var clock:=0.
var was_building:=false

func build(owner_game):
	game=owner_game
	gains.resize(NOTES.size())
	for i in NOTES.size():
		var player:=AudioStreamPlayer.new()
		player.stream=load("res://sounds/voix%02d.res" % i)
		player.finished.connect(func(): if gains[i]>0.: player.play())
		add_child(player)
		voices.append(player)
	for i in 8:
		var player:=AudioStreamPlayer.new()
		player.stream=BELL
		add_child(player)
		bells.append(player)
	hum.stream=HUM
	blast.stream=BLAST
	add_child(hum)
	add_child(blast)

func wanted()->bool:
	return game.state.sound and not game.state.comfort.has("no_ambience") and not game.intro and game.dialog not in ["genesis","win"] and not is_instance_valid(game.menu)

func step(dt:float):
	clock+=dt
	var state=game.state
	level=move_toward(level,1. if wanted() else 0.,dt/2.5)
	if duck_wait>0.: duck_wait-=dt
	else: duck_goal=0.
	duck=move_toward(duck,duck_goal,dt*(10. if duck_goal<duck else 5.))
	var count:=0
	for quantity in state.bodies: count+=int(quantity!="0")
	var base:=lerpf(ALONE,CROWD,sqrt(clampf((count-1)/17.,0.,1.)))
	for i in voices.size():
		var alive:bool=state.bodies[i]!="0"
		gains[i]=move_toward(gains[i],1. if alive else 0.,dt/RISE)
		var voice:AudioStreamPlayer=voices[i]
		if gains[i]<=0. or level<=0.:
			if voice.playing: voice.stop()
			continue
		voice.volume_db=base+duck+linear_to_db(maxf(.0001,gains[i]*level))
		# Au chargement, chaque voix reprend quelque part dans sa boucle.
		if not voice.playing: voice.play(0. if gains[i]<.2 else randf()*voice.stream.get_length()*.6)
	assemble(dt)
	for item in pending.duplicate():
		item[0]-=dt
		if item[0]>0.: continue
		pending.erase(item)
		ring(item[1],item[2])

## Note d'une famille ramenée dans le registre de la cloche.
func pitch_of(kind:int)->float:
	var note:float=NOTES[kind]
	while note<240.: note*=2.
	while note>800.: note*=.5
	return note

func bell(kind:int,volume:=-8.,delay:=0.): chime(pitch_of(kind),volume,delay)

func chime(note:float,volume:=-8.,delay:=0.):
	if delay>0.: pending.append([delay,note,volume])
	else: ring(note,volume)

func ring(note:float,volume:float):
	if not game.state.sound: return
	for player in bells:
		if player.playing and player!=bells[-1]: continue
		player.pitch_scale=note/440.
		player.volume_db=volume
		player.play()
		return

## Une famille complète : cinq notes qui montent, la dernière tenue.
func fanfare():
	var notes:=[293.66,369.99,440.,587.33,739.99]
	for i in notes.size(): chime(notes[i],-12.+i,.05+i*.16)
	chime(587.33,-8.,.05+5*.16)
	duck_goal=-8. # Le chœur s'écarte pour elle.
	duck_wait=4.

## La Fonderie ronronne pendant l'assemblage, de plus en plus haut ; la fin s'entend partout.
func assemble(dt:float):
	var state=game.state
	var building:bool=state.construction>=0 and state.remaining>0.
	var near:float=1.-smoothstep(1.6,6.,game.space.player_position.distance_to(game.space.machines[5].base.position)) if game.space.machines.has(5) else 0.
	var loud:float=near*level if building else 0.
	if building and loud>0.:
		hum.pitch_scale=1.+clampf(1.-state.remaining/maxf(.001,state.construction_total),0.,1.)
		hum.volume_db=move_toward(hum.volume_db if hum.playing else -60.,-20.+linear_to_db(loud),dt*60.)
		if not hum.playing: hum.play()
	elif hum.playing:
		hum.volume_db-=dt*60.
		if hum.volume_db<-55.: hum.stop()
	if was_building and not building and state.construction>=0 and not state.pocket_order():
		chime(440.,-12.)
		chime(587.33,-9.,.16)
	was_building=building

## Le chœur se tait pendant l'effondrement, puis l'éclair éclate.
func hold_breath(seconds:float):
	duck_goal=-24.
	duck_wait=seconds

func burst(soft:bool)->bool:
	var full:=clock-last_blast>600.
	if full: last_blast=clock
	if not game.state.sound: return full
	blast.volume_db=(-6. if full else -18.)-(4. if soft else 0.)
	blast.play()
	return full
