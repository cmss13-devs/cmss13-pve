// Cutscene text, private memories, and the endings.

/atom/movable/screen/text/screen_text/imprint_message
	maptext_height = 64
	maptext_width = 480
	maptext_x = 0
	maptext_y = 0
	screen_loc = "LEFT,TOP-3"
	letters_per_update = 1
	fade_out_delay = 4.5 SECONDS
	style_open = "<span class='langchat' style=font-size:16pt;valign='top';padding-left:40px>"
	style_close = "</span>"

/atom/movable/screen/text/screen_text/imprint_message/body
	maptext_height = 160
	screen_loc = "LEFT,TOP-5"

/atom/movable/screen/text/screen_text/imprint_message/play_to_client()
	player?.add_to_screen(src)
	if(fade_in_time)
		animate(src, alpha = 255)
	for(var/letter = 2 to length_char(text_to_play) + letters_per_update step letters_per_update)
		maptext = "[style_open][copytext_char(text_to_play, 1, letter)][style_close]"
		sleep(play_delay)

/atom/movable/screen/text/screen_text/imprint_message/after_play()
	if(!fade_out_time)
		end_play()
		return
	animate(src, alpha = 0, time = fade_out_time)
	addtimer(CALLBACK(src, PROC_REF(end_play)), fade_out_time)

/atom/movable/screen/text/screen_text/imprint_message/end_play()
	if(!player)
		qdel(src)
		return
	player.remove_from_screen(src)
	LAZYREMOVE(player.screen_texts, src)
	qdel(src)

#define IMPRINT_HEADER_COLOR "#c8d6e0"
#define IMPRINT_BODY_COLOR "#8fa3b3"
#define IMPRINT_MEMORY_COLOR "#d9c7a3"

/// Shows a header and a body to one player, holds them, then fades them. Sleeps until done.
/proc/imprint_play_text(mob/viewer, header, body, hold = 5 SECONDS, header_color = IMPRINT_HEADER_COLOR, body_color = IMPRINT_BODY_COLOR)
	if(!viewer?.client)
		return
	var/atom/movable/screen/text/screen_text/imprint_message/header_box
	if(header)
		header_box = new
		header_box.text_to_play = header
		header_box.player = viewer.client
		header_box.color = header_color
		LAZYADD(viewer.client.screen_texts, header_box)
		header_box.play_to_client()
		sleep(1 SECONDS)
	var/atom/movable/screen/text/screen_text/imprint_message/body/body_box
	if(body && viewer.client)
		body_box = new
		body_box.text_to_play = body
		body_box.player = viewer.client
		body_box.color = body_color
		LAZYADD(viewer.client.screen_texts, body_box)
		body_box.play_to_client()
	sleep(hold)
	header_box?.after_play()
	body_box?.after_play()

/// Mob -> TRUE while a scene or memory is on their screen. Scenes queue behind each other instead of overlapping.
GLOBAL_LIST_EMPTY(imprint_scene_locks)

/// Waits (up to max_wait) for the viewer's screen to be free, then claims it. Pair with imprint_scene_end().
/proc/imprint_scene_begin(mob/viewer, max_wait = 30 SECONDS)
	var/waited = 0
	while(GLOB.imprint_scene_locks[viewer] && waited < max_wait)
		sleep(5)
		waited += 5
	GLOB.imprint_scene_locks[viewer] = TRUE

/proc/imprint_scene_end(mob/viewer)
	sleep(1.5 SECONDS) // let the last line fade before the next scene starts
	GLOB.imprint_scene_locks -= viewer

/// A private memory: only this player sees it.
/proc/imprint_show_memory(mob/viewer, text)
	if(!viewer?.client)
		return
	imprint_scene_begin(viewer)
	imprint_play_text(viewer, null, text, 6 SECONDS, body_color = IMPRINT_MEMORY_COLOR)
	imprint_scene_end(viewer)

// ---------------------------------------------------------------------------
// Scenes

/proc/imprint_cutscene_cold_open(mob/living/carbon/human/viewer, datum/imprint_role/role)
	if(!viewer?.client)
		return
	imprint_scene_begin(viewer)
	viewer.overlay_fullscreen("imprint_cutscene", /atom/movable/screen/fullscreen/black)
	imprint_play_text(viewer, "You remember.", role?.cold_open_text || "You remember an ordinary morning.", 7 SECONDS, body_color = IMPRINT_MEMORY_COLOR)
	imprint_play_text(viewer, null, "Then nothing. Then cold.", 3 SECONDS)
	viewer.clear_fullscreen("imprint_cutscene", 3 SECONDS)
	to_chat(viewer, SPAN_NOTICE("Fluid drains away around you with a long gurgle. You are sitting up in the dark, soaked, and you do not know how you got here."))
	imprint_scene_end(viewer)

/proc/imprint_cutscene_reveal(mob/living/carbon/human/viewer)
	if(!viewer?.client)
		return
	imprint_scene_begin(viewer)
	imprint_play_text(viewer, "B-07", "Your blood is white. You look down at your hands, and for a moment you can see the seams.", 6 SECONDS)
	imprint_scene_end(viewer)

/// The ride down. The caller has already blacked out the screen and moved the rider; this plays the text and fades in.
/proc/imprint_cutscene_lift(mob/living/carbon/human/viewer, text)
	if(!viewer?.client)
		return
	imprint_scene_begin(viewer)
	viewer.overlay_fullscreen("imprint_cutscene", /atom/movable/screen/fullscreen/black)
	imprint_play_text(viewer, "Down.", "The lift falls for a long time. The cables sing. In the dark, you remember something.", 4 SECONDS)
	if(text)
		imprint_play_text(viewer, null, text, 6 SECONDS, body_color = IMPRINT_MEMORY_COLOR)
	playsound_client(viewer.client, 'sound/machines/elevator_openclose.ogg', null, 60)
	viewer.clear_fullscreen("imprint_cutscene", 3 SECONDS)
	to_chat(viewer, SPAN_NOTICE("The cage door grinds open. Two kilometres of ice above you. The air is warmer down here than it should be."))
	imprint_scene_end(viewer)

/proc/imprint_cutscene_void(mob/living/carbon/human/viewer)
	if(!viewer?.client)
		return
	imprint_scene_begin(viewer)
	imprint_play_text(viewer, "...", "There is no floor and no ceiling. There are only voices, and some of them are yours.", 6 SECONDS)
	imprint_scene_end(viewer)

// ---------------------------------------------------------------------------
// Memory library

/datum/imprint_memory
	var/id
	/// Role key this belongs to, or null for anyone.
	var/role
	var/text

/datum/imprint_memory/New(id, role, text)
	. = ..()
	src.id = id
	src.role = role
	src.text = text

GLOBAL_LIST_INIT(imprint_memories, imprint_build_memories())

/proc/imprint_build_memories()
	var/list/memories = list()
	var/list/raw = list(
		// Contradicting pair: who shot whom.
		list("security_shooting", IMPRINT_ROLE_SECURITY, "He came at you with a pipe. You remember the pipe very clearly. You shouted twice. You fired once. It was self-defence. It was."),
		list("admin_shooting", IMPRINT_ROLE_ADMIN, "Your husband had his hands up. You remember that very clearly. He was saying your name. Security shot him anyway, and you did nothing, and you have done nothing every day since."),
		// Contradicting pair: who sealed the lab.
		list("tech_sealed_lab", IMPRINT_ROLE_TECH, "You welded the lab door shut yourself, with the others still inside. Someone had to. You remember the hiss of the torch over the knocking."),
		list("medic_sealed_lab", IMPRINT_ROLE_MEDIC, "It was you who sealed the lab. You remember choosing to. You remember thinking the tech would never have had the stomach for it."),
		// One per role, tied to their own spaces.
		list("admin_quarters", IMPRINT_ROLE_ADMIN, "Your quarters. You remember the drilling order on the desk, unsigned, and then signed. You remember the pen."),
		list("medic_infirmary", IMPRINT_ROLE_MEDIC, "The infirmary. Twelve beds. By day six, all twelve were full of people who would not close their eyes."),
		list("tech_shaft", IMPRINT_ROLE_TECH, "You know this shaft. You crawled it every week. You remember the tapping started here, in the pipes, three days before anyone else heard it."),
		list("security_office", IMPRINT_ROLE_SECURITY, "The lockdown codes are on a card in the top drawer. You never memorised them. You remember being glad, at the end, that you never had to."),
		list("comms_desk", IMPRINT_ROLE_COMMS, "The broadcast desk. You remember turning the volume down on the tone, and then up, and then up again, and then sitting very still and listening for hours."),
		list("geologist_bore", IMPRINT_ROLE_GEOLOGIST, "The bore head. You remember the drill stopping, and the readout saying the cavity below was warm, and hollow, and very, very large."),
		list("quartermaster_stores", IMPRINT_ROLE_QUARTERMASTER, "The stores. You remember counting the fuel twice because the second time the number was different. You never found out where it went."),
		// For anyone.
		list("anyone_cradle", null, "You remember lying in a cradle like this one, being scanned. The technician said, hold still, this is just a backup. You remember laughing."),
		list("anyone_bore", null, "Everyone went down the bore on the last day. You remember walking with them. You do not remember coming back up."),
	)
	for(var/list/entry as anything in raw)
		memories[entry[1]] = new /datum/imprint_memory(entry[1], entry[2], entry[3])
	return memories

GLOBAL_LIST_EMPTY(imprint_memory_triggers)

/// A room's memory. The first time a player with the matching role (or anyone, if role is unset) comes within
/// trigger_range of it with a line of sight, or steps on it, they get the memory. One per room, in the middle.
/obj/effect/imprint_memory_trigger
	name = "imprint memory trigger"
	icon = 'icons/landmarks.dmi'
	icon_state = "x2"
	anchored = TRUE
	invisibility = INVISIBILITY_MAXIMUM
	/// Memory id from GLOB.imprint_memories.
	var/memory_id
	/// Only this role triggers it. Null means anyone, once each.
	var/role
	/// How close a player has to be, with line of sight.
	var/trigger_range = 5

/obj/effect/imprint_memory_trigger/Initialize(mapload, ...)
	. = ..()
	GLOB.imprint_memory_triggers += src

/obj/effect/imprint_memory_trigger/Destroy()
	GLOB.imprint_memory_triggers -= src
	return ..()

/obj/effect/imprint_memory_trigger/Crossed(atom/movable/crossing)
	. = ..()
	if(ishuman(crossing))
		try_trigger(crossing)

/obj/effect/imprint_memory_trigger/proc/try_trigger(mob/living/carbon/human/player)
	if(!memory_id)
		return FALSE
	var/datum/component/imprint_coherence/coherence = player.GetComponent(/datum/component/imprint_coherence)
	if(!coherence?.is_active())
		return FALSE
	if(role && coherence.role?.key != role)
		return FALSE
	if(memory_id in coherence.seen_memories)
		return FALSE
	var/datum/imprint_memory/memory = GLOB.imprint_memories[memory_id]
	if(!memory)
		return FALSE
	coherence.seen_memories += memory_id
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_show_memory), player, memory.text)
	return TRUE

/// Throttled check on movement, so walking past a trigger is enough.
/datum/component/imprint_coherence/proc/on_moved_check_memories(datum/source)
	SIGNAL_HANDLER
	check_entry_theme()
	if(!COOLDOWN_FINISHED(src, memory_check_cooldown))
		return
	COOLDOWN_START(src, memory_check_cooldown, 1 SECONDS)
	INVOKE_ASYNC(src, PROC_REF(check_memory_triggers))

/// Called on each coherence tick and on movement: fires any memory trigger this player is near and can see.
/datum/component/imprint_coherence/proc/check_memory_triggers()
	var/turf/here = get_turf(owner)
	if(!here)
		return
	for(var/obj/effect/imprint_memory_trigger/trigger as anything in GLOB.imprint_memory_triggers)
		if(trigger.z != here.z || get_dist(trigger, here) > trigger.trigger_range)
			continue
		if(trigger.memory_id in seen_memories)
			continue
		if(trigger.role && role?.key != trigger.role)
			continue
		// The trigger itself is invisible, so test its turf for line of sight.
		if(!(get_turf(trigger) in view(trigger.trigger_range, owner)))
			continue
		trigger.try_trigger(owner)

/// Triggers a scripted scene for everyone who walks over it (once each): "lift" or "void".
/obj/effect/imprint_scene_trigger
	name = "imprint scene trigger"
	icon = 'icons/landmarks.dmi'
	icon_state = "x3"
	anchored = TRUE
	invisibility = INVISIBILITY_MAXIMUM
	var/scene = "void"
	var/list/triggered = list()

/obj/effect/imprint_scene_trigger/Crossed(atom/movable/crossing)
	. = ..()
	if(!ishuman(crossing) || (crossing in triggered))
		return
	var/datum/component/imprint_coherence/coherence = crossing.GetComponent(/datum/component/imprint_coherence)
	if(!coherence?.is_active())
		return
	triggered += crossing
	switch(scene)
		if("void")
			INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_cutscene_void), crossing)

// ---------------------------------------------------------------------------
// Endings

/datum/imprint_controller
	var/ending_played = FALSE

/datum/imprint_controller/proc/play_ending(ending)
	if(ending_played)
		return
	ending_played = TRUE
	message_admins("Imprint: playing the [ending] ending.")
	var/list/viewers = list()
	for(var/mob/viewer as anything in GLOB.player_list)
		if(viewer.client)
			viewers += viewer
	if(ending == IMPRINT_ENDING_RETURN)
		return_broken_players()
	for(var/mob/viewer as anything in viewers)
		INVOKE_ASYNC(src, PROC_REF(play_ending_to), viewer, ending)
	addtimer(CALLBACK(src, PROC_REF(finish_round), ending), 45 SECONDS)

/datum/imprint_controller/proc/play_ending_to(mob/viewer, ending)
	if(!viewer?.client)
		return
	// The ending outranks anything else on screen: wait briefly, then take over.
	imprint_scene_begin(viewer, 8 SECONDS)
	viewer.overlay_fullscreen("imprint_cutscene", /atom/movable/screen/fullscreen/black)
	if(isliving(viewer))
		var/mob/living/living_viewer = viewer
		living_viewer.Stun(1000)
	// The ending's song. Nothing else from the soundscape plays once an ending has started.
	SEND_SOUND(viewer, sound(null, channel = IMPRINT_SOUND_CHANNEL_THREAT))
	SEND_SOUND(viewer, sound(null, channel = IMPRINT_SOUND_CHANNEL_THEME))
	SEND_SOUND(viewer, sound(IMPRINT_SOUND_ENDING, repeat = FALSE, wait = FALSE, volume = IMPRINT_ENDING_SONG_VOLUME, channel = IMPRINT_SOUND_CHANNEL_ENDING))
	switch(ending)
		if(IMPRINT_ENDING_SILENCE)
			SEND_SOUND(viewer, sound(null, channel = IMPRINT_SOUND_CHANNEL_HUM))
			imprint_play_text(viewer, "Silence.", "The array dies, and with it the hum you had stopped noticing. The cradles go dark. Nothing new will wake up in them.", 7 SECONDS)
			imprint_play_text(viewer, null, "You are what you are. There is no one coming. But the station is quiet, and you are still here, and so are some of the others.", 7 SECONDS)
			imprint_play_text(viewer, null, imprint_fate_text(IMPRINT_ENDING_SILENCE), 12 SECONDS)
		if(IMPRINT_ENDING_RETURN)
			imprint_play_text(viewer, "Return.", "Your hand touches the ice, and the face beneath it opens its eyes. It is your face. It is older.", 7 SECONDS)
			imprint_play_text(viewer, null, "\"I dreamed I was walking around up there,\" it says, in your voice. \"I dreamed I was looking for me.\"", 7 SECONDS)
			imprint_play_text(viewer, null, imprint_fate_text(IMPRINT_ENDING_RETURN), 12 SECONDS)
		if(IMPRINT_ENDING_BROADCAST)
			imprint_play_text(viewer, "Rescue.", "The ship comes eleven days later. The crew are kind, and careful, and they do everything by the book.", 7 SECONDS)
			imprint_play_text(viewer, null, imprint_fate_text(IMPRINT_ENDING_BROADCAST), 10 SECONDS)
			SEND_SOUND(viewer, sound(IMPRINT_SOUND_DISTRESS, repeat = FALSE, wait = FALSE, volume = 80, channel = IMPRINT_SOUND_CHANNEL_CUTSCENE))
			// The song gives way to the low note: it is what came home with the rescue ship.
			INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_fade_sound), viewer, IMPRINT_SOUND_ENDING, IMPRINT_SOUND_CHANNEL_ENDING, IMPRINT_ENDING_SONG_VOLUME, 0, IMPRINT_ENDING_CROSSFADE, FALSE, FALSE)
			INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_fade_sound), viewer, IMPRINT_SOUND_HUM, IMPRINT_SOUND_CHANNEL_HUM, 0, IMPRINT_ENDING_HUM_VOLUME, IMPRINT_ENDING_CROSSFADE, TRUE, TRUE)
			imprint_play_text(viewer, null, "...", 12 SECONDS)
		if(IMPRINT_ENDING_BATCH8)
			imprint_play_text(viewer, "...", "The cradles hum.", 5 SECONDS)
			imprint_play_text(viewer, "B-08", "Fluid drains away with a long gurgle. Somewhere in the dark, someone sits up, and remembers an ordinary morning.", 10 SECONDS)

/// The epilogue: what became of everyone.
/proc/imprint_fate_text(ending)
	var/list/lines = list()
	for(var/name in GLOB.imprint.templates)
		var/datum/imprint_template/template = GLOB.imprint.templates[name]
		var/mob/living/carbon/human/body = imprint_find_player(name)
		var/alive = body && body.stat != DEAD
		var/datum/component/imprint_coherence/coherence = body?.GetComponent(/datum/component/imprint_coherence)
		var/broke = coherence?.broken
		switch(ending)
			if(IMPRINT_ENDING_SILENCE)
				if(broke)
					lines += "[name] still walks the corridors. The others leave the doors open for them."
				else if(alive)
					lines += "[name] keeps the [lowertext(template.role?.display_name || "station")]'s hours, out of habit, for as long as the body lasts."
				else
					lines += "[name] is buried in the ice outside the airlock, under a marker the others made."
			if(IMPRINT_ENDING_RETURN)
				lines += "[name] wakes in the Hollow, forty years late."
			if(IMPRINT_ENDING_BROADCAST)
				if(alive && !broke)
					lines += "[name] is scanned on arrival. Routine procedure."
				else
					lines += "[name] is logged as salvage."
	return jointext(lines, "\n")

/proc/imprint_find_player(real_name)
	for(var/datum/component/imprint_coherence/coherence as anything in GLOB.imprint.coherence_list)
		if(coherence.owner?.real_name == real_name)
			return coherence.owner
	return null

/// Return ending: every broken player gets a body back as their human original, in the Hollow.
/datum/imprint_controller/proc/return_broken_players()
	var/turf/hollow_turf
	for(var/obj/effect/landmark/imprint_original_body/landmark as anything in GLOB.imprint_original_landmarks)
		if(landmark.hollow)
			hollow_turf = get_turf(landmark)
			break
	for(var/ckey in broken_ckeys)
		var/client/player_client = GLOB.directory[ckey]
		if(!player_client?.mob || !isobserver(player_client.mob))
			continue
		var/datum/imprint_template/template = templates[broken_ckeys[ckey]]
		var/turf/where = hollow_turf || get_turf(player_client.mob)
		var/mob/living/carbon/human/original = new(where)
		original.create_hud()
		original.set_species("Human")
		template?.apply_to(original)
		original.equip_to_slot_or_del(new /obj/item/clothing/under/colonist/boilersuit/imprint(original), WEAR_BODY)
		original.ckey = ckey
		revoke_hum_voice(ckey)
		to_chat(original, SPAN_NOTICE("You are cold, and old, and you are awake."))

/datum/imprint_controller/proc/finish_round(ending)
	if(SSticker.mode)
		SSticker.mode.round_finished = "Imprint - [ending]"
	for(var/mob/viewer as anything in GLOB.player_list)
		viewer.clear_fullscreen("imprint_cutscene", 2 SECONDS)
		// The Broadcast ending ends on the low note and leaves it playing, as the other endings leave their song.
		if(ending != IMPRINT_ENDING_BROADCAST)
			SEND_SOUND(viewer, sound(null, channel = IMPRINT_SOUND_CHANNEL_HUM))
		SEND_SOUND(viewer, sound(null, channel = IMPRINT_SOUND_CHANNEL_CUTSCENE))

/// Moves a sound on a channel from one volume to another over duration, in small steps. With start, the sound is
/// (re)started at from_volume first; without it, the sound already playing on that channel is adjusted. Fading to 0
/// stops the channel. Sleeps, so call it async.
/proc/imprint_fade_sound(mob/listener, sound_file, channel, from_volume, to_volume, duration, repeat = FALSE, start = FALSE)
	if(!listener?.client)
		return
	if(start)
		SEND_SOUND(listener, sound(sound_file, repeat = repeat, wait = FALSE, volume = from_volume, channel = channel))
	var/steps = max(1, round(duration / (0.2 SECONDS)))
	for(var/step in 1 to steps)
		sleep(0.2 SECONDS)
		if(!listener?.client)
			return
		var/sound/update = sound(sound_file, repeat = repeat, wait = FALSE, volume = from_volume + (to_volume - from_volume) * step / steps, channel = channel)
		update.status = SOUND_UPDATE
		SEND_SOUND(listener, update)
	if(to_volume <= 0)
		SEND_SOUND(listener, sound(null, channel = channel))
