extends SceneTree

func _initialize(): run.call_deferred()
func run():
	var scene=load("res://scenes/opening_carriage.tscn").instantiate()
	root.add_child(scene)
	var capture=AudioEffectCapture.new()
	capture.buffer_length=1.0
	var effect_index=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,capture)
	var chunks=[]
	var samples=0
	var pictures=0
	var peak=0.0
	var music_checkpoints=[]
	for frame in range(1500):
		await physics_frame
		if frame in [360,720,1200]: music_checkpoints.append(scene.sound.music.get_playback_position())
		var available=capture.get_frames_available()
		if available>0:
			var chunk=capture.get_buffer(available)
			chunks.append(chunk);samples+=chunk.size()
		if frame>=180 and frame<450 and frame%9==0:
			await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_png("res://artifacts/opening_motion_%02d.png"%pictures)
			pictures+=1
	var bytes=PackedByteArray();bytes.resize(samples*4)
	var at=0
	for chunk in chunks:
		for sample in chunk:
			peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
			bytes.encode_s16(at*4,clampi(roundi(sample.x*32767),-32768,32767))
			bytes.encode_s16(at*4+2,clampi(roundi(sample.y*32767),-32768,32767))
			at+=1
	var wav=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.stereo=true;wav.mix_rate=roundi(AudioServer.get_mix_rate());wav.data=bytes
	wav.save_to_wav("res://artifacts/opening_audio_preview_r2.wav")
	AudioServer.remove_bus_effect(0,effect_index)
	print("CAPTURE: ",pictures," pictures; ",samples," audio frames; mix peak ",peak)
	print("MUSIC: length=",scene.sound.music.stream.get_length()," checkpoints=",music_checkpoints)
	var music_ok=music_checkpoints.size()==3 and music_checkpoints[0]>5 and music_checkpoints[1]>10 and music_checkpoints[2]>18
	scene.sound.shutdown();await create_timer(0.2).timeout
	scene.queue_free();await create_timer(0.2).timeout
	quit(0 if samples>0 and peak>0 and peak<1.0 and music_ok else 1)
