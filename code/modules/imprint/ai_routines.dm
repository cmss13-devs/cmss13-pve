// Idle behaviour for the station's AI bodies, and walking.
// Stock human AI stands still when it has no target or order. Working Joes should look busy, and corrupted copies
// that lose a target (for example at a safe room door) should drift away instead of camping the doorway.

/// Imprints cannot run: their legs were never taught to. Applied to players, copies and Joes alike.
#define TRAIT_IMPRINT_NO_RUN "imprint_no_run"

/mob/living/carbon/human/toggle_mov_intent()
	if(HAS_TRAIT(src, TRAIT_IMPRINT_NO_RUN))
		if(m_intent != MOVE_INTENT_WALK)
			set_movement_intent(MOVE_INTENT_WALK)
		to_chat(src, SPAN_WARNING("You try to run, and your legs will not do it. They walk, carefully, as if they are still learning how."))
		return FALSE
	return ..()

/// Locks a mob to walking.
/proc/imprint_force_walk(mob/living/carbon/human/walker)
	ADD_TRAIT(walker, TRAIT_IMPRINT_NO_RUN, TRAIT_SOURCE_SPECIES)
	walker.set_movement_intent(MOVE_INTENT_WALK)

// ---------------------------------------------------------------------------
// Wandering

/// Makes an AI mob wander near where it spawned while it has nothing better to do.
/datum/component/imprint_wanderer
	dupe_mode = COMPONENT_DUPE_UNIQUE
	/// Where it drifts around.
	var/turf/home
	/// How far from home it goes.
	var/range = 6
	/// Only pick spots in the same area as home.
	var/restrict_area = TRUE
	/// Current destination, or null while idling.
	var/turf/destination
	/// Earliest time to pick the next destination.
	var/next_pick = 0
	/// Visible messages it sometimes does on arriving. "%NAME%" is replaced with the mob.
	var/list/idle_emotes

/datum/component/imprint_wanderer/Initialize(range = 6, list/idle_emotes)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	home = get_turf(parent)
	src.range = range
	src.idle_emotes = idle_emotes
	next_pick = world.time + rand(2, 8) SECONDS

/datum/component/imprint_wanderer/Destroy(force, silent)
	home = null
	destination = null
	return ..()

/datum/component/imprint_wanderer/proc/pick_destination()
	destination = null
	if(!home)
		return
	var/area/home_area = get_area(home)
	var/list/spots = list()
	for(var/turf/open/spot in range(range, home))
		if(restrict_area && get_area(spot) != home_area)
			continue
		if(istype(get_area(spot), /area/imprint/safe) || (locate(/obj/structure/imprint_safe_threshold) in spot))
			continue
		var/blocked = FALSE
		for(var/atom/movable/thing in spot)
			if(thing.density)
				blocked = TRUE
				break
		if(!blocked)
			spots += spot
	if(length(spots))
		destination = pick(spots)

/datum/component/imprint_wanderer/proc/arrive(reached)
	destination = null
	next_pick = world.time + rand(6, 16) SECONDS
	var/mob/living/carbon/human/walker = parent
	if(reached && length(idle_emotes) && prob(35) && walker.stat == CONSCIOUS)
		walker.visible_message(SPAN_NOTICE(replacetext(pick(idle_emotes), "%NAME%", "[walker]")), null, null, 5)

/datum/ai_action/imprint_wander
	name = "Imprint Wander"
	action_flags = ACTION_USING_LEGS

/datum/ai_action/imprint_wander/get_weight(datum/human_ai_brain/brain)
	if(brain.in_combat || brain.current_target || brain.current_order || length(brain.to_pickup))
		return 0
	var/datum/component/imprint_wanderer/wanderer = brain.tied_human?.GetComponent(/datum/component/imprint_wanderer)
	if(!wanderer)
		return 0
	if(!wanderer.destination && world.time < wanderer.next_pick)
		return 0
	return 2

/datum/ai_action/imprint_wander/trigger_action()
	. = ..()
	var/mob/living/carbon/human/walker = brain.tied_human
	var/datum/component/imprint_wanderer/wanderer = walker?.GetComponent(/datum/component/imprint_wanderer)
	if(!wanderer || brain.in_combat || brain.current_target)
		return ONGOING_ACTION_COMPLETED
	if(!wanderer.destination)
		if(world.time < wanderer.next_pick)
			return ONGOING_ACTION_COMPLETED
		wanderer.pick_destination()
		if(!wanderer.destination)
			wanderer.next_pick = world.time + 10 SECONDS
			return ONGOING_ACTION_COMPLETED
	if(get_dist(walker, wanderer.destination) > 0)
		if(!brain.move_to_next_turf(wanderer.destination, wanderer.range * 3))
			wanderer.arrive(FALSE)
			return ONGOING_ACTION_COMPLETED
		if(get_dist(walker, wanderer.destination) > 0)
			return ONGOING_ACTION_UNFINISHED
	wanderer.arrive(TRUE)
	return ONGOING_ACTION_COMPLETED

GLOBAL_LIST_INIT(imprint_joe_emotes, list(
	"%NAME% mops the same patch of floor, slowly, over and over. The floor is already clean.",
	"%NAME% stops, tilts its head as if listening to something, then carries on.",
	"%NAME% wipes down a surface that has nothing on it.",
	"%NAME% hums. It is the same note as the one in the pipes.",
	"%NAME% checks a panel, nods to itself, and checks it again.",
))

GLOBAL_LIST_INIT(imprint_copy_emotes, list(
	"%NAME% stands very still, swaying slightly.",
	"%NAME% runs a hand along the wall, as if looking for a door that used to be there.",
	"%NAME% turns in a slow circle, looking for someone.",
	"%NAME% mouths something to nobody.",
))

#undef TRAIT_IMPRINT_NO_RUN
