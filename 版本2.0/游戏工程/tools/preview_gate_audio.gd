extends SceneTree

func _initialize(): run.call_deferred()
func run():
	var specs=JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/gate/sources.json"))
	var rate=roundi(AudioServer.get_mix_rate())
	var playlist=PackedVector2Array()
	var cues=[]
	for spec in specs:
		var stream=load("res://assets/audio/gate/"+spec.file)
		var playback=stream.instantiate_playback();playback.start()
		var samples=playback.mix_audio(1.0,ceili(stream.get_length()*rate))
		playback.stop()
		var peak=0.0;var energy=0.0
		for sample in samples:
			peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
			energy+=(sample.x*sample.x+sample.y*sample.y)/2
		print(spec.file," duration=",stream.get_length()," decoded=",samples.size()," peak=",peak," rms=",sqrt(energy/maxi(1,samples.size())))
		cues.append({"file":spec.file,"start":float(playlist.size())/rate,"duration":float(samples.size())/rate})
		playlist.append_array(samples)
		var silence=PackedVector2Array();silence.resize(roundi(rate*0.5));playlist.append_array(silence)
	var bytes=PackedByteArray();bytes.resize(playlist.size()*4)
	for i in range(playlist.size()):
		bytes.encode_s16(i*4,clampi(roundi(playlist[i].x*0.75*32767),-32767,32767))
		bytes.encode_s16(i*4+2,clampi(roundi(playlist[i].y*0.75*32767),-32767,32767))
	var wav=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate;wav.stereo=true;wav.data=bytes
	wav.save_to_wav("res://artifacts/gate_audio_selected_preview.wav")
	FileAccess.open("res://artifacts/gate_audio_selected_preview.json",FileAccess.WRITE).store_string(JSON.stringify(cues,"  "))
	print("AUDIO BANK PREVIEW: ",float(playlist.size())/rate," seconds")
	quit()
