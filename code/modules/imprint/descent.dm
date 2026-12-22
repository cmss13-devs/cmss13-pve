// The descent (Act 3): the wrong station, the void and the Hollow.
// Rooms that describe themselves differently to each role, a corridor that loops, and the frozen originals,
// whose touch is the Return ending's trigger.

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
	desc = "The ice stops, and below it there is nothing. Not darkness: nothing. The Hum is coming from here. It is coming from everywhere, but mostly from here."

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

// ---------------------------------------------------------------------------
// The corridor that loops

/// Walking over this sends an imprint back to the matching target, a few times, before it lets them through.
/obj/effect/imprint_geometry_loop
	name = "imprint geometry loop"
	icon = 'icons/landmarks.dmi'
	icon_state = "x3"
	anchored = TRUE
	invisibility = INVISIBILITY_MAXIMUM
	/// Matches an /obj/effect/landmark/imprint_loop_target.
	var/loop_id
	/// How many times each imprint is sent back before the corridor lets them through.
	var/loops = 2
	var/list/passes = list()

/obj/effect/imprint_geometry_loop/Crossed(atom/movable/crossing)
	. = ..()
	if(!ishuman(crossing) || !loop_id)
		return
	var/mob/living/carbon/human/walker = crossing
	var/datum/component/imprint_coherence/coherence = walker.GetComponent(/datum/component/imprint_coherence)
	if(!coherence?.is_active())
		return
	var/count = passes[walker.real_name] || 0
	if(count >= loops)
		return
	var/obj/effect/landmark/imprint_loop_target/target
	for(var/obj/effect/landmark/imprint_loop_target/candidate in GLOB.landmarks_list)
		if(candidate.loop_id == loop_id)
			target = candidate
			break
	if(!target)
		return
	passes[walker.real_name] = count + 1
	walker.forceMove(get_turf(target))
	if(count + 1 == loops)
		to_chat(walker, SPAN_WARNING("<i>This corridor again. You are sure of it now. You have walked it [loops + 1] times.</i>"))
	else
		to_chat(walker, SPAN_NOTICE("<i>The corridor is longer than it looked.</i>"))

/obj/effect/landmark/imprint_loop_target
	name = "imprint loop target"
	icon_state = "x3"
	var/loop_id
