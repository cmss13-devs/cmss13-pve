// The descent (Act 3): the wrong station, the void and the Hollow.
// Rooms that describe themselves differently to each role, the one-way crossing into the void, the voices in it,
// and the frozen originals, whose touch is the Return ending's trigger.

// ---------------------------------------------------------------------------
// Areas and turfs

/// Wrong-station rooms rebuilt from a memory: lit and warm, unlike everything around them.
/area/imprint/descent/memory
	name = "???"
	icon_state = "away3"
	lightswitch = TRUE

/// The cavity the crew walked into on day nine.
/turf/closed/void/imprint_cavity
	name = "the cavity"
	desc = "The ice stops, and below it there is nothing. Not darkness: nothing. The low note you have been hearing all along is coming from here. It is coming from everywhere, but mostly from here."

/obj/structure/prop/ice_colony/ice_crystal/imprint
	desc = "A spar of clear ice as tall as a person. There is a shape inside it, very small, like a word written on a grain of rice."

// ---------------------------------------------------------------------------
// The frozen originals

/// Ice over an original in the Hollow. An imprint touching their own original is the Return ending's trigger.
/obj/structure/imprint_ice_shell
	name = "ice"
	desc = "Old, clear ice."
	icon = 'icons/turf/ice.dmi'
	icon_state = "ice_wall"
	alpha = 150
	density = TRUE
	anchored = TRUE
	layer = ABOVE_MOB_LAYER
	var/original_name

/obj/structure/imprint_ice_shell/get_examine_text(mob/user)
	. = ..()
	if(original_name)
		. += SPAN_NOTICE("Someone is frozen into the ice, standing, eyes closed. A name is scratched into the ice above them: <b>[original_name]</b>.")
		. += SPAN_NOTICE("Very faintly, under the ice, they are breathing.")

/obj/structure/imprint_ice_shell/attack_hand(mob/living/carbon/human/user)
	if(!istype(user) || !original_name)
		return ..()
	var/datum/component/imprint_coherence/coherence = user.GetComponent(/datum/component/imprint_coherence)
	if(!coherence?.is_active())
		to_chat(user, SPAN_NOTICE("The ice is very cold."))
		return
	if(user.real_name != original_name)
		to_chat(user, SPAN_NOTICE("You put your hand on the ice. The face under it is [original_name]'s. It does not open its eyes for you."))
		return
	user.visible_message(SPAN_NOTICE("[user] puts a hand flat against the ice, over a face exactly like [user.p_their()] own."),
		SPAN_NOTICE("You put your hand flat against the ice. Under it is your own face, older. Its eyes move behind the lids."))
	GLOB.imprint.touch_original(user)

/datum/imprint_controller
	/// real_name of each imprint who has touched their own original in the Hollow.
	var/list/originals_touched = list()

/datum/imprint_controller/proc/touch_original(mob/living/carbon/human/user)
	if(originals_touched[user.real_name])
		return
	originals_touched[user.real_name] = TRUE
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_show_memory), user,
		"For a moment you are lying in the ice, dreaming that you are standing in front of it with your hand on the glass. You cannot tell which of you is dreaming.")
	var/players = length(get_players())
	var/touched = 0
	for(var/mob/living/carbon/human/player as anything in get_players())
		if(originals_touched[player.real_name])
			touched++
	message_admins("Imprint: [key_name_admin(user)] touched their own original in the Hollow ([touched] of [players] living imprints have).")
	if(touched >= players)
		message_admins("Imprint: every living imprint has touched their original. The Return ending is ready (Imprint: GM Menu > End op).")

// ---------------------------------------------------------------------------
// Rooms that are different for each role

GLOBAL_LIST_EMPTY(imprint_variant_seen)

/// Tells each imprint, privately and once, what this wrong-station room looks like to them.
/obj/effect/imprint_variant_trigger
	name = "imprint room variant"
	icon = 'icons/landmarks.dmi'
	icon_state = "x2"
	anchored = TRUE
	invisibility = INVISIBILITY_MAXIMUM
	/// Shared by every trigger in the same room, so a player hears it once whichever door they use.
	var/room_id = "room"
	var/default_text = "A room."
	/// Role key to text.
	var/list/variants = list()

/obj/effect/imprint_variant_trigger/Crossed(atom/movable/crossing)
	. = ..()
	if(!ishuman(crossing))
		return
	var/mob/living/carbon/human/walker = crossing
	var/datum/component/imprint_coherence/coherence = walker.GetComponent(/datum/component/imprint_coherence)
	if(!coherence?.is_active())
		return
	var/list/seen = GLOB.imprint_variant_seen[room_id]
	if(!seen)
		seen = list()
		GLOB.imprint_variant_seen[room_id] = seen
	if(walker.real_name in seen)
		return
	seen += walker.real_name
	var/text = variants[coherence.role?.key] || default_text
	to_chat(walker, SPAN_NOTICE("<i>[text]</i>"))

/obj/effect/imprint_variant_trigger/kitchen
	room_id = "kitchen"
	default_text = "A kitchen: yellow wallpaper, a radio on the counter, the smell of something burnt. This is not on the station. This is not on any station."
	variants = list(
		IMPRINT_ROLE_ADMIN = "Your mother's kitchen. The radio on the counter is reading out the station's shift schedule.",
		IMPRINT_ROLE_MEDIC = "The kitchen of the flat you shared in nursing school. Someone has set the table for seven.",
		IMPRINT_ROLE_SECURITY = "Your kitchen. You are certain of it. There is a hole in the plaster at head height, and you know exactly when you made it.",
		IMPRINT_ROLE_COMMS = "A kitchen you have only ever heard, never seen. You know it from the sound of the kettle.",
		IMPRINT_ROLE_GEOLOGIST = "A kitchen built inside the bore. There is ice where the windows should be.",
		IMPRINT_ROLE_TECH = "The mess kitchen upstairs, except the door is on the wrong side and the wallpaper is yellow.",
		IMPRINT_ROLE_QUARTERMASTER = "You stocked this kitchen. You counted the plates. There is one plate too many.",
	)

/obj/effect/imprint_variant_trigger/ward
	room_id = "ward"
	default_text = "The infirmary, rebuilt from someone's memory. The beds are too close together, and someone has put a kitchen counter in the middle of it."
	variants = list(
		IMPRINT_ROLE_MEDIC = "Your ward. Every bed is made with hospital corners, the way you did them. Every pillow has a dent in it.",
		IMPRINT_ROLE_ADMIN = "The ward where you sat with your husband on day six. His bed is the one by the window. There is no window.",
		IMPRINT_ROLE_SECURITY = "You do not remember this room. Everyone else seems to.",
	)

/obj/effect/imprint_variant_trigger/school
	room_id = "school"
	default_text = "A schoolroom. Kessler Deep never had a school."
	variants = list(
		IMPRINT_ROLE_ADMIN = "Your daughter's classroom, from the colony before this one. Her drawings are on the wall. So are yours.",
		IMPRINT_ROLE_GEOLOGIST = "The lecture hall where you learned what ice remembers.",
		IMPRINT_ROLE_COMMS = "Behind the door you just came through, very quietly, children are reciting something in unison.",
	)

/obj/effect/imprint_variant_trigger/chapel
	room_id = "chapel"
	default_text = "A chapel. There was never a chapel on the station. The pews are full of dust in the shape of people sitting."
	variants = list(
		IMPRINT_ROLE_SECURITY = "The chapel from your home town. You stood guard outside it once and never went in. You are in now.",
		IMPRINT_ROLE_MEDIC = "You have sat in rooms like this, waiting for news. The news is always the same.",
		IMPRINT_ROLE_QUARTERMASTER = "You know how many candles are in the store cupboard. Every one of them is here.",
	)

/obj/effect/imprint_variant_trigger/quarters
	room_id = "quarters"
	default_text = "Crew quarters, but every locker has your name on it."
	variants = list(
		IMPRINT_ROLE_TECH = "Your bunk. The morgue tray in the corner has always been there. You have always slept next to it.",
	)

/obj/effect/imprint_variant_trigger/cradles
	room_id = "cradles"
	default_text = "The cradle hall again. Seven cradles, open and wet. The labels say B-08."

/obj/effect/imprint_variant_trigger/hub
	room_id = "hub"
	default_text = "The hub, small enough to cross in four steps. The lift in the middle goes down. It always goes down."

// ---------------------------------------------------------------------------
// Fixtures of the wrong station

/// The lift in the copy of the hub. It goes nowhere, and something answers it.
/obj/structure/machinery/imprint_lift_console/false_lift
	desc = "A single large lever marked <i>DESCEND</i>. You have already descended."

/obj/structure/machinery/imprint_lift_console/false_lift/attack_hand(mob/user)
	playsound(src, 'sound/effects/creak1.ogg', 40, TRUE)
	to_chat(user, SPAN_WARNING("The lever goes down. Nothing moves. Far below you, something pulls a lever back."))

/// A cradle in the copy of the cradle hall, waiting for the next batch.
/obj/structure/imprint_cradle/batch8
	desc = "A coffin-sized tank, drained and open. The label reads <i>PRINT LOT B-08</i>. It is wet, and waiting."
	icon_state = "hypersleep_open"
	spawn_cradle = FALSE

/// The lift car at the bottom of the bore. It is not going back up.
/obj/structure/machinery/imprint_lift_console/arrived
	name = "lift control"
	desc = "The lift's lower control: a single large lever marked <i>ASCEND</i>. It is locked in place. Above it, the cable drum has been cut through."

/obj/structure/machinery/imprint_lift_console/arrived/attack_hand(mob/user)
	playsound(src, 'sound/effects/metalhit.ogg', 30, TRUE)
	to_chat(user, SPAN_WARNING("The lever will not move. Someone cut the cable drum a long time ago, from down here, so that nobody could go back up."))

// ---------------------------------------------------------------------------
// The crossing into the void: a point of no return

/// Stepping on this moves an imprint the same distance along an identical stretch of void that has no door behind
/// it. The void is black, so the move is seamless: the first time they look back, the door is simply gone.
/// Whatever they are pulling comes with them.
/obj/effect/imprint_void_crossing
	name = "imprint void crossing"
	icon = 'icons/landmarks.dmi'
	icon_state = "x3"
	anchored = TRUE
	invisibility = INVISIBILITY_MAXIMUM
	var/offset_x = 0
	var/offset_y = 0

/obj/effect/imprint_void_crossing/Crossed(atom/movable/crossing)
	. = ..()
	if(!isliving(crossing))
		return
	var/mob/living/walker = crossing
	var/turf/target = locate(x + offset_x, y + offset_y, z)
	if(!target)
		return
	var/atom/movable/pulled = walker.pulling
	walker.forceMove(target)
	if(pulled && !pulled.anchored)
		var/turf/behind = get_step(target, get_dir(walker, pulled) || SOUTH)
		pulled.forceMove(isturf(behind) && !behind.density ? behind : target)
		walker.start_pulling(pulled)
	if(ishuman(walker))
		var/datum/component/imprint_coherence/coherence = walker.GetComponent(/datum/component/imprint_coherence)
		if(coherence?.is_active())
			message_admins("Imprint: [key_name_admin(walker)] crossed into the void. They cannot go back.")

// ---------------------------------------------------------------------------
// Voices in the void

/datum/imprint_controller
	var/next_void_echo = 0

/// Every few seconds, everyone in the void hears something: a log someone left at an alcove terminal, or a line
/// somebody said out loud earlier in the op.
/datum/imprint_controller/proc/void_echoes()
	if(world.time < next_void_echo)
		return
	next_void_echo = world.time + rand(6, 11) SECONDS
	var/list/listeners = list()
	for(var/mob/living/carbon/human/player as anything in get_players())
		if(istype(get_area(player), /area/imprint/void))
			listeners += player
	if(!length(listeners))
		return
	var/list/pool = list()
	for(var/list/entry as anything in recorded_logs)
		pool += list(list(entry["speaker"], entry["message"], TRUE))
	for(var/name in templates)
		var/datum/imprint_template/template = templates[name]
		var/count = length(template.speech_log)
		for(var/i in max(1, count - 15) to count)
			if(count)
				pool += list(list(name, template.speech_log[i], FALSE))
	if(!length(pool))
		return
	var/list/chosen = pick(pool)
	for(var/mob/living/carbon/human/listener as anything in listeners)
		var/whose = chosen[1] == listener.real_name ? "your own voice" : "[chosen[1]]'s voice"
		to_chat(listener, "<span style='color:#9b59b6;font-style:italic'>Out of the dark, close to your ear, [whose][chosen[3] ? ", as if played back from a log terminal" : ""]: \"[corrupt_text(chosen[2], 3)]\"</span>")
