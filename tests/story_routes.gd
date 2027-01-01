extends Node


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# An interrupted coroutine (including an assertion) must fail in CI.
	get_tree().create_timer(30, true, false, true).timeout.connect(get_tree().quit.bind(1))
	var world = load("res://scenes/world.tscn").instantiate()
	add_child(world)
	var story = world.get_node("Investigation")
	var station = story.get_node("TapeStation")
	var journal = story.journal
	var phone = world.get_node("Haunting/Telephone")
	var radio = world.get_node("Haunting/Radio")
	var west = world.get_node("Survival/WestCupboard")
	var east = world.get_node("Survival/EastDrawer")
	var voice = load("res://script/story/voice.gd")
	for locale in ["ar", "en"]:
		TranslationServer.set_locale(locale)
		assert(Language.arabic == (locale == "ar"))
		assert(tr("SETTINGS") == ("الإعدادات" if locale == "ar" else "SETTINGS"))
		for id in journal.Evidence.FILES:
			journal.read_entry(id)
			await get_tree().process_frame
			if journal.Evidence.FILES[id].kind == "Recording":
				assert(not journal.audio.playing and not journal.sheet.has_node("TapeDeck"))
			for child in journal.sheet.get_children():
				if child is Label and child.position.y < 200:
					assert(child.get_rect().end.y < 925, id + " overflows the notebook")
		journal.open_clock()
		journal.close()
	var director = world.get_node("Haunting")
	director.begin()
	assert(director.calls == ["call1"])
	director.next_ring = 0.0
	story.player.controls_enabled = true
	director._physics_process(0.25)
	assert(phone.ringing and phone.pending_call == "call1")
	for i in 7:
		phone.cycle.custom_step(4.5)
	assert(phone.ringing and phone.cycle.is_running())
	phone.use_by_player(story.player)
	assert(not phone.ringing and not phone.bell.playing and not phone.indicator.emission_enabled)
	await get_tree().process_frame
	world.get_node("Haunting/CallDialog")._close()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ray := PhysicsRayQueryParameters3D.create(Vector3(-2.1, 3.45, -26.18),
		station.global_position + Vector3.UP * 0.37, 5)
	ray.collide_with_areas = true
	assert(world.get_world_3d().direct_space_state.intersect_ray(ray).get("collider") == station)
	assert(phone.pending_call.is_empty())
	assert(is_inf(director.next_ring))
	assert(not story.submit())
	assert(radio.available() == 2)
	for number in [1, 2]:
		radio.transmit()
		assert(radio.station == number)
		radio.silence()
	story.inspect("zero")
	story.inspect("letter")
	assert(story.found.is_empty())
	station.use_by_player(story.player)
	assert(journal.visible and not journal.audio.playing)
	journal.close()
	story.inspect("home")
	story.inspect("wash")
	assert(radio.available() == 3)
	radio.transmit()
	assert(radio.station == 3)
	radio.silence()
	story.upstairs.required_key = ""
	journal.close()
	east.use_by_player(story.player)
	await get_tree().create_timer(0.5).timeout
	assert(east.opened and east.cell.visible and not east.hidden_item.visible)
	east.use_by_player(story.player)
	assert(east.looted)
	east.use_by_player(story.player)
	await get_tree().create_timer(0.5).timeout
	assert(east._locked())
	west.use_by_player(story.player)
	await get_tree().create_timer(0.7).timeout
	assert(west.opened and not west.hidden_item.visible)
	for id in ["owner", "diary"]:
		story.inspect(id)
	journal.close()
	story.inspect("relay")
	assert(not journal.visible and story.chapter == 1 and story.has_unplayed_tape())
	assert(story.get_node("relay").collision_layer == 0)
	station.use_by_player(story.player)
	get_viewport().gui_get_focus_owner().pressed.emit()
	assert(journal.audio.playing and "relay" in story.played)
	assert(director.calls == ["call2"])
	var scheduled: float = director.next_ring
	story.inspect("diary")
	assert(director.next_ring == scheduled)
	assert(story.chapter == 2 and west.hidden_item.visible and not east.hidden_item.visible)
	west.use_by_player(story.player)
	assert("letter" in story.found)
	story.adjust(3, 16)
	assert(not story.submit())
	story.adjust(0, 1)
	var passed: bool = story.submit()
	assert(passed and not story.submit())
	assert(director.calls == ["call2", "call3"] and radio.available() == 4)
	story._advance(3)
	journal.close()
	story.inspect("last")
	assert(east._locked() and not story.exit.exit_ready and not journal.visible)
	station.use_by_player(story.player)
	get_viewport().gui_get_focus_owner().pressed.emit()
	assert(story.exit.exit_ready)
	journal.close()
	assert(not east._locked())
	east.use_by_player(story.player)
	await get_tree().create_timer(0.5).timeout
	assert(east.hidden_item.visible)
	assert(Inventory.has_item("Front Door Key"))
	east.use_by_player(story.player)
	assert("zero" in story.found and "zero" not in story.played)
	for locale in ["ar", "en"]:
		TranslationServer.set_locale(locale)
		for id in journal.Evidence.TapeProps.TAPES:
			station.use_by_player(story.player)
			journal._insert(id)
			var deck = journal.sheet.get_node("TapeDeck")
			for page in deck.page_count():
				deck.play_page(page)
				await get_tree().process_frame
				assert(deck.page == page)
				assert(deck.transcript.get_rect().end.y <= deck.progress.position.y,
					"%s %s page %d covers transport" % [locale, id, page])
			journal.audio.stop()
			await get_tree().process_frame
			assert(deck.channel == deck.OFF)
			journal.close()
		assert(story.played.size() == 3 and not story.has_unplayed_tape())
		journal.open_log()
		await get_tree().process_frame
		for child in journal.sheet.get_children():
			if child is Button and child.position.y >= 500 and child.position.y < 840:
				assert(child.size.y <= 44, "Evidence rows overlap: %s" % child.size.y)
		journal.close()
		story.inspect("last")
		assert(journal.visible and not journal.audio.playing)
		journal.confirm_escape()
	journal.close()
	radio.transmit()
	assert(radio.station == 4)
	await get_tree().process_frame
	radio.silence()
	Engine.time_scale = 30
	for route in ["freedom", "sacrifice", "replacement"]:
		if route == "sacrifice":
			story.played.erase("zero")
		elif route == "replacement":
			story.played.append("zero")
			TranslationServer.set_locale("ar")
		await journal._finish(route == "freedom")
		assert(journal.sheet.get_child(0).caption.text == journal.sheet.get_child(0).ENDINGS[route][1])
		print("ENDING ", route)
	for locale in ["en", "ar"]:
		TranslationServer.set_locale(locale)
		for id in voice.SCRIPT.data:
			assert(voice._audio_locale(id) == locale, "Missing audio: %s/%s" % [locale, id])
			var cues: Array = voice.cues(id)
			assert(voice.lines(id).size() == cues.size())
			assert(voice.clip(id).get_length() > cues[-1])
			for i in range(1, cues.size()):
				assert(cues[i] > cues[i - 1])
	print("Both locales, 03:17 and all endings passed.")
	Engine.time_scale = 1
	get_tree().paused = false
	journal.audio.stop()
	world.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	get_tree().quit()
