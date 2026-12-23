extends SceneTree
## Comptes de la partie : matière et quotas exacts pendant des milliers de gestes au
## hasard, reprises comprises ; familles complètes, stock hors ligne, grands nombres,
## Fonderie dont le plan n'est pas encore payé, textes du Big Bang.
## godot --headless --path game --script res://tests/accounts.gd
const Economy=preload("res://economy.gd")
const C=preload("res://campaign.gd")
const SAVE="user://test-comptes.json"
var failures:=0

func _initialize(): run.call_deferred()

func check(fine:bool,text:String):
	if fine: return
	failures+=1
	print("ÉCHEC  ",text)

func reopened(s)->Economy:
	check(s.save_game(SAVE),"La partie s'enregistre")
	var copy=Economy.new()
	copy.load_game(SAVE)
	return copy

func run():
	for i in 40: chance(i)
	reload()
	absence()
	figures()
	await foundry()
	for suffix in ["",".secours",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(SAVE+suffix)
	print("Comptes de la partie : OK" if failures==0 else "%d échec(s)" % failures)
	quit(1 if failures>0 else 0)

# ---- Rien ne se dépense deux fois, rien ne se perd ----

func orders_cost(s)->float:
	var total:=0.
	for i in 18: if not s.factory_orders[i].is_empty(): total+=float(s.factory_orders[i].quantity)*C.COST[i]
	return total

func chance(number:int):
	var random:=RandomNumberGenerator.new()
	random.seed=number
	var s=Economy.new()
	s.solved=[0]
	s.level=random.randi_range(3,35)
	s.bangs=random.randi_range(0,7)
	s.foundry_rank=17
	s.factory_share=[.4,.7,1.][number%3]
	var pick:=func()->int: return random.randi_range(0,17)
	# Des familles toutes proches de leur objectif, d'autres à peine commencées.
	for i in 18:
		s.credited[i]=C.plus(C.TARGETS[i],str(random.randi_range(1,400)),-1) if random.randf()<.4 else "12"
		s.manual_sent[i]=s.credited[i]
		s.bodies[i]=s.credited[i]
		s.sent=C.plus(s.sent,s.credited[i])
	for turn in 160:
		s.stock=maxf(s.stock,C.COST[pick.call()]*random.randf_range(0.,900.))
		var before:float=s.stock
		var kind:int=pick.call()
		match random.randi_range(0,7):
			0,1:
				if s.build(kind,Economy.LOTS.pick_random()):
					check(absf(before-s.stock-float(s.batch)*C.COST[kind])<=before*1e-9,"Une commande coûte son prix")
			2:
				if s.construction>=0:
					s.remaining=0.
					var had:String=s.credited[s.construction]
					var most:String=C.plus(had,s.batch)
					var made:int=s.launch()
					check(made>=0 and s.credited[made]==most and s.construction==-1,"Un lot fini se lance toujours en entier")
			3:
				var price:float=s.factory_price(kind)
				if s.buy_factory(kind): check(absf(before-s.stock-price)<=before*1e-9,"Un automate coûte son prix")
			4: s.toggle_factory(kind)
			5:
				if s.begin_study("forge:%d" % kind,before*.1) and random.randf()<.7:
					check(s.cancel_study("forge:%d" % kind) and is_equal_approx(s.stock,before),"Une étude retirée est remboursée")
			6:
				var copy=reopened(s)
				check(absf(copy.stock-s.stock)<=s.stock*1e-12 and absf(copy.factory_wallet-s.factory_wallet)<=s.stock*1e-12 and copy.construction==s.construction and copy.batch==s.batch and copy.credited==s.credited and copy.sent==s.sent and is_equal_approx(orders_cost(copy),orders_cost(s)),"La reprise rend les mêmes comptes")
				s=copy
			_:
				# Seules la production et les nouvelles commandes changent le stock.
				var income:float=s.produced
				var known:Array=s.factory_orders.duplicate()
				s.advance(random.randf_range(.05,30.))
				income=s.produced-income
				var paid:=0.
				for i in 18: if not s.factory_orders[i].is_empty() and not is_same(s.factory_orders[i],known[i]): paid+=float(s.factory_orders[i].quantity)*C.COST[i]
				check(absf(before+income-paid-s.stock)<=(before+income)*1e-9,"Le stock suit exactement production et commandes")
		var all:="0"
		for i in 18:
			check(not C.less(C.TARGETS[i],C.plus(s.credited[i],s.reserved(i))),"Envois et commandes ne dépassent jamais l'objectif")
			check(C.plus(C.plus(s.manual_sent[i],s.automatic_sent[i]),s.legacy_sent[i])==s.credited[i],"Origines et total concordent")
			all=C.plus(all,s.credited[i])
		check(all==s.sent and s.stock>=0. and s.factory_wallet<=s.stock*(1.+1e-9),"Total des envois et budget des automates")
		if failures>5: return

# ---- Reprises ----

func reload():
	var s=Economy.new()
	s.solved=[0]
	s.level=12
	for i in 3: s.record_launch(i,C.TARGETS[i])
	var flow:float=s.rate()
	for i in 3: s=reopened(s)
	check(s.milestones==[0,1,2] and is_equal_approx(s.rate(),flow),"Une famille complète ne compte qu'une fois, même après trois reprises : %s" % [s.milestones])

func absence():
	var s=Economy.new()
	s.solved=[0]
	s.level=9
	for item in [[60,0.,false],[3600,0.,true],[3600,7.,true]]:
		s.sealed=item[1]
		var data:Dictionary=s.snapshot_save()
		data.last_save-=item[0]
		check(s.persist_snapshot(data,SAVE),"La partie s'enregistre")
		var back=Economy.new()
		back.load_game(SAVE)
		var due:float=s.rate()*.05*item[0]
		check(absf(back.sealed-due)<=due*.01 if item[2] else back.sealed==0.,"Absence de %d s : %s scellés" % [item[0],back.sealed])

func figures():
	for power in range(9,60):
		var text:=C.scientific(float("1e%d" % power))
		check(text=="1,00 × 10"+C.exponent(power),"10 puissance %d s'écrit %s" % [power,text])
	check(C.scientific(9.999e12)=="1,00 × 10¹³" and C.scientific(1e-6,3)=="1,000 × 10⁻⁶" and C.scientific(4.56e10)=="4,56 × 10¹⁰","Arrondis des grands nombres")
	var s=Economy.new()
	s.bangs=2
	s.cycle_value=s.threshold()
	check(s.gain()==5 and s.next_point()=="5000000000","Cinq points au seuil")
	s.cycle_value=C.plus(s.next_point(),"1",-1)
	check(s.gain()==5,"Pas de point avant le doublement")
	s.cycle_value=s.next_point()
	check(s.gain()==6 and s.next_point()=="10000000000","Un point au doublement")
	s.bangs=8
	check(s.gain()==0 and s.maturity()==1.,"Plus de gain après huit Big Bang")
	# La récolte à la main garde un sens quand la production s'envole.
	s.solved=[0]
	s.level=20
	var plain:float=s.click_amount()
	s.prestige_ranks[1]=5
	check(plain>=s.rate()*s.HAND and is_equal_approx(s.click_amount(),plain*pow(1.12,5)),"La main suit la production")

# ---- À bord ----

func foundry():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	if game.intro: game.enter_ship()
	game.close_dialog()
	var s=game.state
	s.sound=false
	s.solved=[0]
	s.puzzle_wait=1e9
	s.level=6
	for key in ["pole:industry","foundry","forge:3"]: s.researched[key]=true
	s.built["foundry"]=true
	s.foundry_rank=2
	s.known_foundry=3
	for i in 3:
		s.credited[i]="20"
		s.bodies[i]="20"
	# Le plan étudié ne se paie pas encore : la Fonderie doit quand même servir.
	s.stock=1000.
	game.forge_choice=0
	game.use_machine(5)
	check(game.dialog=="forge" and s.foundry_rank==2,"La Fonderie s'ouvre sans pouvoir payer le plan suivant")
	game.build_or_launch(0)
	check(s.construction==0,"On y fabrique toujours un débris")
	s.remaining=0.
	game.use_machine(5)
	check(s.construction==-1 and s.credited[0]=="21","Et on y lance le lot terminé")
	game.close_dialog()
	game.forge_choice=3
	game.forge()
	check(game.launch_button.disabled and game.launch_button.text.begins_with("Manque"),"Le plan à poser annonce ce qui manque : "+game.launch_button.text)
	s.stock=C.COST[3]*.06
	game.refresh_forge()
	check(not game.launch_button.disabled and game.launch_button.text=="Installer son plan","Il se pose dès que la matière suffit")
	game.build_or_launch(3)
	check(s.foundry_rank==3 and is_equal_approx(s.stock,C.COST[3]*.01) and game.forge_choice==3,"Le plan posé est payé une fois")
	# Les derniers exemplaires déjà commandés par un automate.
	s.stock=1e9
	s.credited[1]=C.plus(C.TARGETS[1],"2",-1)
	s.factory_ranks[1]=1
	s.factory_orders[1]={"quantity":"2","remaining":9.,"total":9.}
	game.choose_family(1)
	check(game.launch_button.disabled and game.launch_button.text=="Confié aux Automates","Un quota déjà commandé ne réclame pas de matière : "+game.launch_button.text)
	game.close_dialog()
	# Un univers mûr dit tout de même ce qui empêche le Big Bang.
	s.big_bang_discovered=true
	s.cycle_value="1"+"0".repeat(20)
	s.construction=0
	s.remaining=5.
	game.big_bang()
	check(s.maturity()>1. and game.status.text.contains("fabrication"),"Le Big Bang bloqué dit pourquoi : "+game.status.text)
	game.close_dialog()
	game.queue_free()
	await process_frame
