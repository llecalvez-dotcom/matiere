extends "res://interface.gd"
## L'écran du carnet : défis du moment, défis au long cours, avantages.
const Challenges=preload("challenges.gd")
const C=preload("campaign.gd")
var game
var live:Array=[]
var clock:=0.

func build(owner_game):
	game=owner_game
	var feats:Challenges=game.feats
	var page:String=game.log_page
	var waiting:int=feats.ready.size()+game.missions.ready_count()
	segments(self,[["defis","Défis   %d" % waiting if waiting>0 else "Défis"],["echelons","Échelons"],["avantages","Avantages"]],page,0,0,480,42,game.open_log,15)
	var purse:=label(self,"%d insigne%s" % [feats.insignia(),"s" if feats.insignia()>1 else ""],900,0,220,42,19,SAND,true,2)
	icon(self,"badge",1120.-heavy.get_string_size(purse.text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x-38.,6,SAND,1.05)
	if page=="avantages": perks(feats)
	elif page=="echelons": rungs()
	else: board(feats,waiting)
	refresh()

func _process(dt):
	clock-=dt
	if clock<=0.:
		clock=.3
		refresh()

func refresh():
	for update_part in live: update_part.call()

func heading(text:String,y:float):
	label(self,text,2,y,500,24,14,MUTED,true)

func confirm(parent,text:String,x,y,w,h,callback:Callable)->Button:
	# Un seul bouton plein par écran : « Tout valider » quand il est là.
	var main:bool=parent==self or game.feats.ready.size()+game.missions.ready_count()<=1
	var btn:=action(parent,text,x,y,w,h,callback,main,15)
	if not main: btn.add_theme_color_override("font_color",SAGE)
	return btn

func board(feats:Challenges,waiting:int):
	if waiting>1: confirm(self,"Tout valider   %d" % waiting,504,2,190,38,game.claim_everything)
	heading("Du moment",50)
	var missions=game.missions
	var wide:=(1120.-24.)/3.
	for i in missions.pages.size():
		var here:Dictionary=missions.pages[i]
		var ready:=here.has("type")
		var won:bool=here.get("won",false)
		var card:=tile(self,i*(wide+12.),78,wide,108,func(): game.close_dialog(); missions.go(i),false,24)
		card.disabled=not ready or won
		if won: card.add_theme_stylebox_override("disabled",soft(CHOSEN,Color(SAGE,.8),24))
		icon(card,missions.TYPES[here.type][2] if ready else "check",14,15,SAGE if ready else MUTED,1.)
		var title:=label(card,missions.words(here)[0] if ready else "Prochain défi",52,8,wide-66.,26,15,WHITE,true)
		title.clip_text=true
		var note:=label(card,"",52,34,wide-66.,20,14,MUTED)
		note.clip_text=true
		if not ready:
			live.append(func(): note.text="Dans %d s" % ceili(here.rest) if here.rest>0. else "À ton retour dans l’Arche")
			continue
		var line:=gauge(card,16,66,wide-32.,4.)
		label(card,"+"+game.number(missions.gift(here))+" matière",16,77,190,24,14,SAND,true)
		if won:
			note.text="Réussi"
			note.add_theme_color_override("font_color",SAGE)
			line.set_value(1.,SAGE)
			confirm(card,"Valider",wide-126.,73,112,29,game.claim_page.bind(i))
		else:
			label(card,"Y aller",wide-120.,77,104,24,14,SAGE,true,2)
			live.append(func():
				line.set_value(missions.share(here))
				note.text=(missions.count(here)+"   ·   " if missions.count(here)!="" else "")+missions.words(here)[1])
	heading("Au long cours",196)
	var tabs:=[]
	for i in feats.CHAPTERS.size():
		var here:=feats.ready.keys().filter(func(id): return feats.LIST[id][0]==i).size()
		tabs.append([i,feats.CHAPTERS[i]+("   %d" % here if here>0 else "")])
	segments(self,tabs,game.log_chapter,0,224,1120,42,func(value): game.log_chapter=value; game.open_log("defis"),15)
	var place:=0
	for id in feats.LIST:
		if feats.LIST[id][0]!=game.log_chapter: continue
		challenge(feats,id,(place%2)*566.,278.+floori(place/2.)*124.)
		place+=1

func challenge(feats:Challenges,id:String,x:float,y:float):
	var item:Array=feats.LIST[id]
	var over:bool=feats.complete(id)
	var won:bool=feats.ready.has(id)
	var card:=panel(self,x,y,554,114,CHOSEN if won else TILE,Color(SAGE,.8) if won else CLEAR,24)
	icon(card,item[1],22,20,WHITE,1.05)
	label(card,item[2],74,9,300,26,16,WHITE,true)
	var steps:Array=item[4]
	if steps.size()>1: pips(card,540.-steps.size()*18.,17,steps.size()*18.,steps.size(),feats.tier(id),11.)
	var text:=label(card,feats.words(id),74,34,466,22,14,MUTED)
	text.clip_text=true
	var line:=gauge(card,16,72,522,4.,1. if over else 0.)
	if over:
		label(card,"Terminé",16,83,200,26,14,SAND,true)
		return
	icon(card,"badge",14,83,SAND,.8)
	label(card,"+%d" % feats.prize(id),42,83,60,26,15,SAND,true)
	if won:
		line.set_value(1.,SAGE)
		confirm(card,"Valider",418,80,122,28,game.claim_feat.bind(id))
		return
	var note:=label(card,"",250,83,288,26,14,MUTED,false,2)
	live.append(func():
		var value:=feats.value(id)
		line.set_value(value/maxf(1.,feats.goal(id)))
		note.text="%s / %s" % [figure(value),figure(feats.goal(id))])

func figure(value:float)->String:
	return amount("%.0f" % value) if value<1e15 else game.number(value)

## Ce que l'univers lancé apporte : cinq métiers, renforcés par leurs familles.
func rungs():
	var s=game.state
	portraits=game.portraits
	heading("Un échelon par zéro de plus : 1, 10, 100… Chacun donne +1 %. Un Big Bang les remet à zéro.",50)
	for craft in 5:
		var card:=panel(self,0,86+craft*113,1120,103,TILE,CLEAR,24)
		icon(card,["collector","lab","atom","foundry","bang"][craft],24,37,WHITE,1.05)
		label(card,s.CRAFT_NAMES[craft],78,22,250,30,19,WHITE,true)
		var bonus:float=(s.craft(craft)-1.)*100.
		if craft==1: bonus=100.-100./s.craft(1) # Des plans moins chers : une baisse.
		label(card,("−" if craft==1 and bonus>0. else "+")+"%s %%" % ("%.1f" % bonus).replace(".",",").trim_suffix(",0")+("   ·   doublé par cet univers" if s.law()==craft else ""),78,52,330,28,17,SAND if bonus>0. else MUTED,true)
		var kinds:=range(18).filter(func(i): return s.CRAFTS[i]==craft)
		for k in kinds.size():
			var kind:int=kinds[k]
			var x:float=440.+k*164.
			var known:bool=s.credited[kind]!="0" or s.atlas.has(C.NAMES[kind])
			medallion(card,kind,x,18,48,s.bodies[kind]!="0")
			label(card,"%d / %d" % [s.rungs(kind),s.rungs_of(kind)],x+58,18,92,48,16,WHITE if s.bodies[kind]!="0" else FADED,true)
			fit_line(label(card,"",x,72,150,22,14,MUTED if known else FADED),C.NAMES[kind] if known else "À découvrir",150.,14)

func perks(feats:Challenges):
	heading("Ils restent acquis après un Big Bang",50)
	var place:=0
	for id in feats.PERKS:
		var item:Array=feats.PERKS[id]
		var rank:=feats.rank(id)
		var most:int=item[3].size()
		var card:=panel(self,(place%2)*566.,80.+floori(place/2.)*113.,554,103,TILE,CLEAR,24)
		icon(card,item[0],22,20,WHITE,1.05)
		label(card,item[1],74,9,300,26,16,WHITE,true)
		label(card,item[2],74,34,300,22,14,MUTED)
		pips(card,74,72,most*18.,most,rank,11.)
		var now:=feats.effect(id,rank)
		label(card,now if rank>=most else (feats.effect(id,1) if rank==0 else "%s   →   %s" % [now,feats.effect(id,rank+1)]),172,64,372,28,14,SAND if rank>0 else MUTED,true)
		if rank>=most: label(card,"Acquis",412,12,126,38,15,SAND,true,2)
		else:
			var btn:=action(card,"      %d" % feats.price(id),446,12,94,40,game.buy_perk.bind(id),true,17)
			btn.disabled=not feats.can_buy(id)
			btn.tooltip_text="Échanger des insignes"
			icon(btn,"badge",16,7,FADED if btn.disabled else INK,.9)
		place+=1
