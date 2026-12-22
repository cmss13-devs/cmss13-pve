// Areas for Kessler Deep, and the safe rooms: warm light, music, a locker shared between all of them, and a
// terminal for leaving logs. The corrupted will not enter or target anyone inside.

/area/imprint
	name = "Kessler Deep"
	icon_state = "lv626"
	ceiling = CEILING_DEEP_UNDERGROUND
	// Deep ceilings mute area ambience entirely unless muffling is turned off.
	ceiling_muffle = FALSE
	powernet_name = "ground"
	minimap_color = MINIMAP_AREA_COLONY
	requires_power = FALSE
	unlimited_power = TRUE
	is_resin_allowed = FALSE
	weather_enabled = FALSE
	ambience_exterior = IMPRINT_AMBIENCE_CORRIDOR
	sound_environment = SOUND_ENVIRONMENT_ROOM

/// Rooms that start dark. A breaker in the room (or linked to it) turns the lights on.
/area/imprint/dark
	lightswitch = FALSE

/area/imprint/lab
	name = "Imprint Laboratory"
	icon_state = "research"
	lightswitch = FALSE
	ambience_exterior = IMPRINT_AMBIENCE_LAB

/area/imprint/hub
	name = "Central Atrium"
	icon_state = "hallC"
	sound_environment = SOUND_ENVIRONMENT_AUDITORIUM

/area/imprint/corridor
	name = "Service Corridor"
	icon_state = "hallS"
	sound_environment = SOUND_ENVIRONMENT_HALLWAY

/area/imprint/maintenance
	name = "Maintenance Shaft"
	icon_state = "maintcentral"
	lightswitch = FALSE
	sound_environment = SOUND_ENVIRONMENT_SEWER_PIPE

/area/imprint/medical
	name = "Medical Wing"
	icon_state = "medbay"
	lightswitch = FALSE
	ambience_exterior = IMPRINT_AMBIENCE_MEDICAL

/area/imprint/medical/morgue
	name = "Morgue"
	icon_state = "morgue"
	ambience_exterior = IMPRINT_AMBIENCE_MORGUE
	sound_environment = SOUND_ENVIRONMENT_STONEROOM

/area/imprint/habitation
	name = "Habitation Wing"
	icon_state = "crew_quarters"
	lightswitch = FALSE
	ambience_exterior = IMPRINT_AMBIENCE_HABITATION
	sound_environment = SOUND_ENVIRONMENT_LIVINGROOM

/area/imprint/habitation/admin
	name = "Administrator's Quarters"
	icon_state = "captain"

/area/imprint/comms
	name = "Communications Wing"
	icon_state = "tcomsatcham"
	lightswitch = FALSE
	ambience_exterior = IMPRINT_AMBIENCE_COMMS

/area/imprint/engineering
	name = "Engineering and Mining"
	icon_state = "engine"
	lightswitch = FALSE
	ambience_exterior = IMPRINT_AMBIENCE_ENGINEERING

/area/imprint/caves
	name = "Ice Caves"
	icon_state = "cave"
	lightswitch = FALSE
	ambience_exterior = IMPRINT_AMBIENCE_CAVES
	sound_environment = SOUND_ENVIRONMENT_CAVE

/area/imprint/lift
	name = "Bore Lift"
	icon_state = "shuttle"
	sound_environment = SOUND_ENVIRONMENT_AUDITORIUM

/area/imprint/descent
	name = "???"
	icon_state = "away1"
	ceiling = CEILING_DEEP_UNDERGROUND_METAL
	lightswitch = FALSE
	ambience_exterior = IMPRINT_AMBIENCE_DESCENT
	sound_environment = SOUND_ENVIRONMENT_STONE_CORRIDOR

/area/imprint/void
	name = "???"
	icon_state = "space"
	lightswitch = FALSE
	// The Hum plays here instead (coherence_effects.dm).
	ambience_exterior = null
	sound_environment = SOUND_ENVIRONMENT_PADDED_CELL

/area/imprint/hollow
	name = "The Hollow"
	icon_state = "away2"
	lightswitch = FALSE
	ambience_exterior = null
	sound_environment = SOUND_ENVIRONMENT_CAVE

/area/imprint/outside
	name = "Kessler Deep Surface"
	icon_state = "away"
	ceiling = CEILING_NONE
	weather_enabled = TRUE
	ambience_exterior = IMPRINT_AMBIENCE_CAVES
	sound_environment = SOUND_ENVIRONMENT_PLAIN

// ---------------------------------------------------------------------------
// Safe rooms

/area/imprint/safe
	name = "Shielded Rest Alcove"
	icon_state = "maint_engineering"
	lightswitch = TRUE
	ambience_exterior = IMPRINT_SOUND_SAFE_ROOM
	sound_environment = SOUND_ENVIRONMENT_CARPETED_HALLWAY

/area/imprint/safe/Entered(atom/movable/arrived, atom/old_loc)
	. = ..()
	if(!ishuman(arrived))
		return
	var/mob/living/carbon/human/entering = arrived
	if(entering.faction != FACTION_IMPRINT)
		return
	ADD_TRAIT(entering, TRAIT_IMPRINT_SAFE, TRAIT_SOURCE_IMPRINT_AREA)
	var/datum/component/imprint_coherence/coherence = entering.GetComponent(/datum/component/imprint_coherence)
	coherence?.clear_images()
	if(coherence?.is_active() && !istype(get_area(old_loc), /area/imprint/safe))
		to_chat(entering, SPAN_NOTICE("<b>The door seals behind you, and the noise in your head drops away.</b> The walls in here are lined with copper mesh. Whatever is out there cannot reach you in here. You can think."))

/area/imprint/safe/Exited(atom/movable/departed, direction)
	. = ..()
	if(!ishuman(departed))
		return
	REMOVE_TRAIT(departed, TRAIT_IMPRINT_SAFE, TRAIT_SOURCE_IMPRINT_AREA)
	var/mob/living/carbon/human/leaving = departed
	var/datum/component/imprint_coherence/coherence = leaving.GetComponent(/datum/component/imprint_coherence)
	if(coherence?.is_active() && !istype(get_area(leaving), /area/imprint/safe))
		to_chat(leaving, SPAN_WARNING("You step out of the alcove. The pressure comes back, behind your eyes, like a held breath."))

/// Put this on every doorway into a safe room. Corrupted imprints and hostile Joes cannot step onto it and will
/// not path through it. A structure, not an effect: movement and AI pathing only consult structures.
/obj/structure/imprint_safe_threshold
	name = "safe room threshold"
	icon = 'icons/landmarks.dmi'
	icon_state = "x"
	anchored = TRUE
	density = FALSE
	invisibility = INVISIBILITY_MAXIMUM
	can_block_movement = TRUE
	unacidable = TRUE

/obj/structure/imprint_safe_threshold/proc/keeps_out(atom/movable/mover)
	if(!ishuman(mover))
		return FALSE
	var/mob/living/carbon/human/walker = mover
	return (walker.mob_flags & AI_CONTROLLED) && walker.faction != FACTION_IMPRINT

/obj/structure/imprint_safe_threshold/BlockedPassDirs(atom/movable/mover, target_dir)
	if(keeps_out(mover))
		return BLOCKED_MOVEMENT
	return NO_BLOCKED_MOVEMENT

/obj/structure/imprint_safe_threshold/human_ai_obstacle(mob/living/carbon/human/ai_human, datum/human_ai_brain/brain, direction, turf/target)
	if(keeps_out(ai_human))
		return INFINITY
	return 0

/obj/structure/imprint_safe_threshold/ex_act(severity)
	return

/// A sign by each alcove door, so the safe rooms can be found and read as safe.
/obj/structure/sign/imprint_alcove
	name = "rest alcove sign"
	desc = "An enamel sign, amber on brown: <b>SHIELDED REST ALCOVE</b>. Under it, smaller: <i>Copper-lined. Signal-quiet. If you are hearing things, come in and sit down.</i> Someone has scratched a tally of marks into the paint. There are a lot of them."
	icon = 'icons/obj/structures/props/semiotic_standard.dmi'
	icon_state = "lifesupport"
	color = "#ffc27a"

// ---------------------------------------------------------------------------
// The shared locker

/// Holds whatever is stored in the alcove lockers while they are all closed.
/obj/imprint_shared_storage
	name = "shared alcove storage"
	invisibility = INVISIBILITY_MAXIMUM
	anchored = TRUE

GLOBAL_DATUM_INIT(imprint_shared_storage, /obj/imprint_shared_storage, new)

/obj/structure/closet/imprint_shared
	name = "alcove locker"
	desc = "A maintenance locker. Every alcove has one, and the stencil on each says the same thing: <i>CONTENTS SHARED - RETURN WHAT YOU TAKE</i>."
	icon_state = "secureeng"
	icon_closed = "secureeng"
	icon_opened = "secureengopen"
	store_mobs = FALSE

/obj/structure/closet/imprint_shared/Initialize()
	. = ..()
	// Anything mapped into a shared locker goes into the shared pool.
	for(var/obj/item/stored in src)
		stored.forceMove(GLOB.imprint_shared_storage)

/obj/structure/closet/imprint_shared/open()
	. = ..()
	if(!.)
		return
	for(var/obj/item/stored in GLOB.imprint_shared_storage)
		stored.forceMove(loc)

/obj/structure/closet/imprint_shared/close()
	. = ..()
	if(!.)
		return
	for(var/obj/item/stored in src)
		stored.forceMove(GLOB.imprint_shared_storage)

// ---------------------------------------------------------------------------
// Recording terminals

/obj/structure/machinery/imprint_recorder
	name = "log terminal"
	desc = "A wall terminal for personal logs, networked to every alcove on the station. The screen shows a blinking cursor and the words <i>SPEAK AFTER THE TONE</i>."
	icon = 'icons/obj/structures/machinery/computer.dmi'
	icon_state = "terminal1"
	density = FALSE
	anchored = TRUE
	use_power = USE_POWER_NONE

/obj/structure/machinery/imprint_recorder/get_examine_text(mob/user)
	. = ..()
	var/count = length(GLOB.imprint.recorded_logs)
	. += SPAN_NOTICE("[count ? "[count] log\s stored across the alcove network." : "No logs stored."] Anything recorded here can be played back at any alcove.")

/obj/structure/machinery/imprint_recorder/attack_hand(mob/living/carbon/human/user)
	if(!istype(user))
		return
	var/list/options = list("Record a log")
	if(length(GLOB.imprint.recorded_logs))
		options += "Play back the logs"
	var/choice = tgui_input_list(user, "The terminal waits.", "Log terminal", options)
	if(!choice || !user.Adjacent(src))
		return
	if(choice == "Play back the logs")
		play_back(user)
		return
	var/message = tgui_input_text(user, "Leave a log. Anyone at any alcove can play it back.", "Log terminal", multiline = TRUE)
	if(!message || !user.Adjacent(src))
		return
	var/area/here = get_area(src)
	GLOB.imprint.recorded_logs += list(list("speaker" = user.real_name, "message" = message, "where" = here?.name || "an alcove", "time" = worldtime2text()))
	playsound(src, 'sound/machines/terminal_prompt_confirm.ogg', 25, TRUE)
	to_chat(user, SPAN_NOTICE("The terminal chirps. <i>LOG SAVED. LOG AVAILABLE AT ALL ALCOVES.</i>"))
	log_say("IMPRINT LOG ([key_name(user)]): [message]")

/obj/structure/machinery/imprint_recorder/proc/play_back(mob/user)
	playsound(src, 'sound/machines/terminal_prompt.ogg', 25, TRUE)
	var/list/lines = list("<span class='notice'><b>The terminal plays back every log on the network, oldest first.</b></span>")
	for(var/list/entry as anything in GLOB.imprint.recorded_logs)
		lines += "<span class='radio'><b>[entry["speaker"]]</b> ([entry["where"]], [entry["time"]]): \"[entry["message"]]\"</span>"
	to_chat(user, jointext(lines, "\n"))

// ---------------------------------------------------------------------------
// Breakers: bring a dark area's lights up

/obj/structure/machinery/imprint_breaker
	name = "breaker panel"
	desc = "A heavy wall-mounted breaker. The handle is down."
	icon = 'icons/obj/structures/machinery/power.dmi'
	icon_state = "light0"
	density = FALSE
	anchored = TRUE
	use_power = USE_POWER_NONE
	// A red indicator, so the breaker can be found in a dark room.
	light_range = 1
	light_power = 0.8
	light_color = "#ff4a3a"
	/// Area types this breaker powers. Empty means the area it sits in.
	var/list/area_types
	/// Doors with this id unbolt when the breaker is thrown.
	var/door_id
	var/thrown = FALSE

/obj/structure/machinery/imprint_breaker/attack_hand(mob/user)
	if(thrown)
		to_chat(user, SPAN_NOTICE("The breaker is already up."))
		return
	user.visible_message(SPAN_NOTICE("[user] hauls on [src]'s handle."), SPAN_NOTICE("You haul on the handle."))
	if(!do_after(user, 3 SECONDS, INTERRUPT_ALL, BUSY_ICON_GENERIC, src))
		return
	throw_breaker()

/obj/structure/machinery/imprint_breaker/proc/throw_breaker()
	if(thrown)
		return
	thrown = TRUE
	icon_state = "light1"
	set_light(0)
	desc = "A heavy wall-mounted breaker. The handle is up."
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	playsound(src, 'sound/machines/hydraulics_1.ogg', 40, TRUE)
	var/list/targets = list()
	if(length(area_types))
		for(var/area/area_type as anything in area_types)
			var/area/target = locate(area_type)
			if(target)
				targets += target
	else
		targets += get_area(src)
	for(var/area/target as anything in targets)
		target.lightswitch = TRUE
		for(var/obj/structure/machinery/light/light in target)
			light.power_change()
	if(door_id)
		for(var/obj/structure/machinery/door/airlock/door in GLOB.machines)
			if(door.id == door_id)
				INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/machinery/door/airlock, unlock))
