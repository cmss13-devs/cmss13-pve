// GM controls for the Imprint operation: one menu verb for every action, and a live coherence readout.

/client/proc/imprint_gm_menu()
	set name = "Imprint: GM Menu"
	set category = "Game Master.Imprint"
	if(!check_rights(R_EVENT))
		return
	var/static/list/actions = list(
		"Set act",
		"Fire reveal",
		"Toggle auto-reveal",
		"Send memory",
		"Hallucinate",
		"Coherence: set",
		"Coherence: add",
		"Coherence: freeze player",
		"Coherence: freeze everyone",
		"Spawn corrupted copy",
		"Spawn Working Joe",
		"Place missing quartermaster in the void",
		"Send to descent",
		"Hum surge",
		"Hum echo",
		"Speak through the Hum",
		"PA announcement",
		"Break control",
		"Cutscene",
		"End op",
	)
	var/choice = tgui_input_list(src, "What do you want to do?", "Imprint", actions)
	if(!choice)
		return
	switch(choice)
		if("Set act")
			var/new_act = tgui_input_list(src, "Which act? (current: [GLOB.imprint.act])", "Set act", list(1, 2, 3))
			if(new_act)
				GLOB.imprint.set_act(new_act)
		if("Fire reveal")
			GLOB.imprint.fire_reveal()
		if("Toggle auto-reveal")
			GLOB.imprint.auto_reveal = !GLOB.imprint.auto_reveal
			to_chat(src, SPAN_NOTICE("Auto-reveal is now [GLOB.imprint.auto_reveal ? "on" : "off"]."))
		if("Send memory")
			imprint_gm_send_memory()
		if("Hallucinate")
			imprint_gm_hallucinate()
		if("Coherence: set")
			var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
			if(!coherence)
				return
			var/value = tgui_input_number(src, "Set [coherence.owner]'s coherence (now [round(coherence.coherence)]).", "Coherence", round(coherence.coherence), COHERENCE_MAX, 0)
			if(!isnull(value))
				coherence.set_coherence(value)
		if("Coherence: add")
			var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
			if(!coherence)
				return
			var/value = tgui_input_number(src, "Add to [coherence.owner]'s coherence (negative to drain).", "Coherence", 0, 100, -100)
			if(!isnull(value))
				coherence.adjust(value, TRUE)
		if("Coherence: freeze player")
			var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
			if(!coherence)
				return
			coherence.frozen = !coherence.frozen
			to_chat(src, SPAN_NOTICE("[coherence.owner]'s drain is now [coherence.frozen ? "frozen" : "running"]."))
		if("Coherence: freeze everyone")
			GLOB.imprint.drain_frozen = !GLOB.imprint.drain_frozen
			message_admins("Imprint: [key_name_admin(src)] [GLOB.imprint.drain_frozen ? "froze" : "unfroze"] coherence drain for everyone.")
		if("Spawn corrupted copy")
			imprint_gm_spawn_copy()
		if("Spawn Working Joe")
			imprint_spawn_joe(get_turf(mob))
		if("Place missing quartermaster in the void")
			var/mob/living/carbon/human/quartermaster = GLOB.imprint.spawn_void_quartermaster()
			if(quartermaster)
				message_admins("Imprint: [key_name_admin(src)] placed the missing quartermaster at [ADMIN_VERBOSEJMP(quartermaster)].")
			else
				to_chat(src, SPAN_WARNING("There is no quartermaster spot on the map."))
		if("Send to descent")
			imprint_gm_send_to_descent()
		if("Hum surge")
			GLOB.imprint.start_surge()
		if("Hum echo")
			GLOB.imprint.hum_echo()
		if("Speak through the Hum")
			var/message = tgui_input_text(src, "What does the Hum say?", "The Hum")
			if(message)
				GLOB.imprint.hum_broadcast(message)
		if("PA announcement")
			imprint_gm_pa()
		if("Break control")
			imprint_gm_break_control()
		if("Cutscene")
			imprint_gm_cutscene()
		if("End op")
			var/ending = tgui_input_list(src, "Which ending?", "End op", list(IMPRINT_ENDING_SILENCE, IMPRINT_ENDING_RETURN, IMPRINT_ENDING_BROADCAST, IMPRINT_ENDING_BATCH8))
			if(!ending)
				return
			if(tgui_alert(src, "Play the [ending] ending to everyone and end the round?", "End op", list("Yes", "No")) != "Yes")
				return
			GLOB.imprint.play_ending(ending)

/// Sends one imprint, or everyone left on the station, down to the landing with the lift cutscene, for players who missed the lift.
/client/proc/imprint_gm_send_to_descent()
	var/list/stragglers = list()
	for(var/mob/living/carbon/human/player as anything in GLOB.imprint.get_players())
		if(!imprint_in_descent(player))
			stragglers += player
	var/picked = tgui_input_list(src, "Who goes down? They ride the lift cutscene and land in the landing room.", "Send to descent",
		list("Everyone not yet in the descent ([length(stragglers)])", "One player"))
	if(!picked)
		return
	var/list/riders
	if(picked == "One player")
		var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
		if(!coherence)
			return
		riders = list(coherence.owner)
	else
		riders = stragglers
	if(!length(riders))
		to_chat(src, SPAN_WARNING("Every living imprint is already in the descent."))
		return
	if(!GLOB.imprint.lift_used && tgui_alert(src, "Nobody has used the lift yet. Send them down anyway? The lift stays usable.", "Send to descent", list("Send", "Cancel")) != "Send")
		return
	var/sent = GLOB.imprint.send_to_descent(riders)
	if(sent)
		message_admins("Imprint: [key_name_admin(src)] sent [english_list(riders)] down to the descent.")
	else
		to_chat(src, SPAN_WARNING("There is no lift arrival landmark on the map."))

/proc/imprint_in_descent(mob/living/target)
	var/area/here = get_area(target)
	return istype(here, /area/imprint/descent) || istype(here, /area/imprint/void) || istype(here, /area/imprint/hollow)

/client/proc/imprint_pick_player_coherence(include_inactive = FALSE)
	var/list/options = list()
	for(var/datum/component/imprint_coherence/coherence as anything in GLOB.imprint.coherence_list)
		if(!coherence.owner)
			continue
		if(!include_inactive && !coherence.is_active())
			continue
		options["[coherence.owner.real_name] ([coherence.role?.display_name], [round(coherence.coherence)])"] = coherence
	if(!length(options))
		to_chat(src, SPAN_WARNING("No imprint players to pick from."))
		return null
	var/picked = tgui_input_list(src, "Which player?", "Imprint", options)
	return picked ? options[picked] : null

/client/proc/imprint_gm_send_memory()
	var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
	if(!coherence)
		return
	var/list/options = list("Write your own")
	for(var/id in GLOB.imprint_memories)
		var/datum/imprint_memory/memory = GLOB.imprint_memories[id]
		options["[id][memory.role ? " ([memory.role])" : ""]"] = memory
	var/picked = tgui_input_list(src, "Which memory?", "Send memory", options)
	if(!picked)
		return
	var/text
	if(picked == "Write your own")
		text = tgui_input_text(src, "Write the memory, in second person.", "Send memory", multiline = TRUE)
	else
		var/datum/imprint_memory/memory = options[picked]
		text = memory.text
	if(!text)
		return
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_show_memory), coherence.owner, text)
	message_admins("Imprint: [key_name_admin(src)] sent a memory to [key_name_admin(coherence.owner)].")

/client/proc/imprint_gm_hallucinate()
	var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
	if(!coherence)
		return
	var/kind = tgui_input_list(src, "What do they see?", "Hallucinate", list("Sound", "Figure", "Teammate as corpse", "The past", "Fake item", "Someone else's memory"))
	switch(kind)
		if("Sound")
			coherence.hallucinate_sound()
		if("Figure")
			coherence.hallucinate_figure()
		if("Teammate as corpse")
			coherence.hallucinate_teammate_corpse()
		if("The past")
			coherence.hallucinate_past()
		if("Fake item")
			coherence.hallucinate_item()
		if("Someone else's memory")
			coherence.hallucinate_foreign_memory()

/client/proc/imprint_gm_spawn_copy()
	var/list/options = list()
	for(var/name in GLOB.imprint.templates)
		options += name
	if(!length(options))
		to_chat(src, SPAN_WARNING("No player templates yet. Templates are captured when players spawn."))
		return
	var/name = tgui_input_list(src, "Whose copy?", "Spawn corrupted copy", options)
	if(!name)
		return
	var/batch = tgui_input_number(src, "Batch number (1 to 6)?", "Spawn corrupted copy", rand(1, 6), 6, 1)
	if(!batch)
		return
	var/armed = tgui_alert(src, "Give it a revolver?", "Spawn corrupted copy", list("No", "Yes")) == "Yes"
	var/mob/living/carbon/human/copy = imprint_spawn_corrupted(GLOB.imprint.templates[name], get_turf(mob), batch, armed)
	if(copy)
		message_admins("Imprint: [key_name_admin(src)] spawned a B-0[batch] copy of [name] at [ADMIN_VERBOSEJMP(copy)].")

/client/proc/imprint_gm_pa()
	var/list/presets = list(
		"Write your own",
		"attention . all personnel . report to medical",
		"warning . unauthorized personnel detected",
		"attention . maintenance alpha required",
		"all personnel . evacuate",
		"warning . containment breach",
	)
	var/picked = tgui_input_list(src, "VOX sentence. Only words in the VOX list will play.", "PA announcement", presets)
	if(!picked)
		return
	var/sentence = picked
	if(picked == "Write your own")
		sentence = tgui_input_text(src, "Words for the PA (VOX words only, separated by spaces).", "PA announcement")
	if(!sentence)
		return
	var/list/listeners = list()
	for(var/mob/listener as anything in GLOB.player_list)
		listeners += listener.client
	play_sound_vox(sentence, listeners, GLOB.vox_types["Normal"], src)
	message_admins("Imprint: [key_name_admin(src)] played a PA announcement: [sentence]")

/client/proc/imprint_gm_break_control()
	var/action = tgui_input_list(src, "What do you want to do?", "Break control", list("Force a break", "Cancel a break in progress", "Grant Hum voice to a ghost", "Revoke Hum voice"))
	switch(action)
		if("Force a break")
			var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
			if(coherence)
				coherence.set_coherence(0)
		if("Cancel a break in progress")
			var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
			if(coherence && !coherence.stabilise())
				to_chat(src, SPAN_WARNING("They are not breaking."))
		if("Grant Hum voice to a ghost")
			var/list/ghosts = list()
			for(var/mob/dead/observer/ghost in GLOB.observer_list)
				if(ghost.client)
					ghosts += ghost
			var/mob/dead/observer/ghost = tgui_input_list(src, "Which ghost?", "Grant Hum voice", ghosts)
			if(ghost)
				GLOB.imprint.grant_hum_voice(ghost)
		if("Revoke Hum voice")
			var/ckey_to_revoke = tgui_input_list(src, "Whose?", "Revoke Hum voice", GLOB.imprint.hum_voices)
			if(ckey_to_revoke)
				GLOB.imprint.revoke_hum_voice(ckey_to_revoke)

/client/proc/imprint_gm_cutscene()
	var/scene = tgui_input_list(src, "Which scene?", "Cutscene", list("Cold open (one player)", "Reveal (one player)", "Void (everyone)", "Custom text (everyone)"))
	switch(scene)
		if("Cold open (one player)")
			var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
			if(coherence)
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_cutscene_cold_open), coherence.owner, coherence.role)
		if("Reveal (one player)")
			var/datum/component/imprint_coherence/coherence = imprint_pick_player_coherence()
			if(coherence)
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_cutscene_reveal), coherence.owner)
		if("Void (everyone)")
			for(var/mob/living/carbon/human/player as anything in GLOB.imprint.get_players())
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_cutscene_void), player)
		if("Custom text (everyone)")
			var/header = tgui_input_text(src, "Header (short, can be blank).", "Custom text")
			var/body = tgui_input_text(src, "Body.", "Custom text", multiline = TRUE)
			if(!header && !body)
				return
			for(var/mob/living/carbon/human/player as anything in GLOB.imprint.get_players())
				INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_play_text), player, header, body, 6 SECONDS)

// ---------------------------------------------------------------------------
// Coherence readout

/client/proc/imprint_coherence_readout()
	set name = "Imprint: Coherence Readout"
	set category = "Game Master.Imprint"
	if(!check_rights(R_EVENT))
		return
	var/list/rows = list()
	for(var/datum/component/imprint_coherence/coherence as anything in GLOB.imprint.coherence_list)
		if(!coherence.owner)
			continue
		var/status
		if(coherence.broken)
			status = "<font color='#c0392b'>BROKEN</font>"
		else if(coherence.breaking)
			status = "<font color='#e67e22'>BREAKING</font>"
		else if(coherence.owner.stat == DEAD)
			status = "dead"
		else
			status = coherence.tier_name()
		var/delta = coherence.last_delta > 0 ? "+[coherence.last_delta]" : "[coherence.last_delta]"
		rows += "<tr><td>[coherence.owner.real_name]</td><td>[coherence.role?.display_name]</td><td>[round(coherence.coherence)]</td><td>[delta]</td><td>[status][coherence.frozen ? " (frozen)" : ""]</td></tr>"
	var/header = "Act [GLOB.imprint.act] (cap [GLOB.imprint.get_cap()]) | Reveal: [GLOB.imprint.revealed ? "fired" : "not yet"] | Drain: [GLOB.imprint.drain_frozen ? "FROZEN" : "running"] | Surge: [GLOB.imprint.surge_active ? "ACTIVE" : "no"] | Lift: [GLOB.imprint.lift_powered ? "powered" : "unpowered"] | Distress: [GLOB.imprint.distress_sent ? "sent" : "no"]"
	var/html = "<html><head><title>Imprint coherence</title></head><body><p>[header]</p><table border='1' cellpadding='4'><tr><th>Name</th><th>Role</th><th>Coherence</th><th>Last tick</th><th>Tier</th></tr>[rows.Join()]</table><p><i>Run the verb again to refresh.</i></p></body></html>"
	show_browser(src, html, "Imprint coherence", "imprint_coherence", width = 620, height = 420)
