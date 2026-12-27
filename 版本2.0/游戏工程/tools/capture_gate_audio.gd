extends SceneTree

func _initialize(): run.call_deferred()
func run():
	var capture=AudioEffectCapture.new();capture.buffer_length=1
	var effect_index=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,capture)
	var scene=load("res://scenes/opening_gate.tscn").instantiate()
	root.add_child(scene);await process_frame;scene.set_process(false)
	var chunks=[];var count=0;var peak=0.0
	for frame in range(1800):
		await physics_frame
		if frame in [720,840,900,1020]:
			var paragraph={720:37,840:41,900:43,1020:59}[frame]
			scene.show_line(scene.story.lines.find_custom(func(line): return line.source_paragraph==paragraph))
		if frame==1200:
			scene.shown=scene.story.lines[scene.line_index].text.length();scene.advance_dialogue()
		scene.step(1.0/60)
		var available=capture.get_frames_available()
		if available>0:
			var samples=capture.get_buffer(available);chunks.append(samples);count+=samples.size()
	var bytes=PackedByteArray();bytes.resize(count*4)
	var at=0
	for samples in chunks:
		for sample in samples:
			peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
			bytes.encode_s16(at*4,clampi(roundi(sample.x*32767),-32767,32767))
			bytes.encode_s16(at*4+2,clampi(roundi(sample.y*32767),-32767,32767));at+=1
	var wav=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.stereo=true;wav.mix_rate=roundi(AudioServer.get_mix_rate());wav.data=bytes
	wav.save_to_wav("res://artifacts/gate_audio_scene_preview.wav")
	print("CAPTURE: seconds=",float(count)/wav.mix_rate," peak=",peak," mud=",scene.effects.mud_steps," wood=",scene.effects.wood_steps," stone=",scene.effects.stone_steps," chains=",scene.effects.chain_starts)
	var passed=count>wav.mix_rate*28 and peak>0.001 and peak<0.95 and scene.effects.mud_steps>0 and scene.effects.wood_steps>0
	scene.sound.shutdown();scene.effects.shutdown();await create_timer(0.2).timeout
	AudioServer.remove_bus_effect(0,effect_index)
	scene.queue_free();await process_frame
	quit(0 if passed else 1)
