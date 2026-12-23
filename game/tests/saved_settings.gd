extends SceneTree
## Volume doux et éclairs adoucis doivent être repris au lancement suivant.
const SAVE="user://test-reglages.json"

func _initialize(): run.call_deferred()

func open_game():
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	return game

func close_game(game):
	game.queue_free()
	await process_frame
	await process_frame

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game=await open_game()
	assert(is_equal_approx(game.space.rocks.stellar_show.softness,1.))
	game.set_volume(1)
	game.choose("soft_flashes",true)
	game.apply_comfort()
	game.toggle_screen()
	game.save(true)
	await close_game(game)
	# Un nouveau lancement repart du volume du moteur.
	AudioServer.set_bus_volume_db(0,0.)
	game=await open_game()
	assert(game.state.comfort.has("quiet") and game.state.comfort.has("soft_flashes"))
	assert(game.state.comfort.has("fullscreen"))
	assert(is_equal_approx(AudioServer.get_bus_volume_db(0),-14.))
	assert(is_equal_approx(game.space.rocks.stellar_show.softness,.28))
	await close_game(game)
	DirAccess.remove_absolute(SAVE)
	print("Réglages repris au lancement")
	quit()
