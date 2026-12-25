extends SceneTree
# Convertit les sons de tools/effets_sonores.py et tools/voix.py en ressources légères (QOA).
func _initialize():
	var from:=OS.get_cmdline_user_args()[0]
	for file in DirAccess.get_files_at(from):
		if not file.ends_with(".wav"): continue
		var sound:=AudioStreamWAV.load_from_file(from.path_join(file),{"compress/mode":2})
		if file in ["alarm.wav","ronron.wav"]:
			sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
			sound.loop_end=int(sound.get_length()*sound.mix_rate)
		print(file," ",ResourceSaver.save(sound,"res://sounds/"+file.get_basename()+".res",ResourceSaver.FLAG_COMPRESS)," ",snappedf(sound.get_length(),.01)," s")
	quit()
