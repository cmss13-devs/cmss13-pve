// What low coherence does to a player. Everything here is shown to that one player only.

/atom/movable/screen/fullscreen/imprint_grain
	icon = 'icons/mob/hud/screen1.dmi'
	screen_loc = "WEST,SOUTH to EAST,NORTH"
	icon_state = "noise"
	layer = FULLSCREEN_IMPAIRED_LAYER
	alpha = 25

/atom/movable/screen/fullscreen/imprint_break
	icon = 'icons/mob/hud/screen1.dmi'
	screen_loc = "WEST,SOUTH to EAST,NORTH"
	icon_state = "noise"
	layer = FULLSCREEN_FLASH_LAYER
	color = "#ff1a1a"
	alpha = 170

/// Past-room figure spot. At the lowest coherence, a player who can see one of these may see a crew member
/// standing here as they were forty years ago. Set role to show that role's original; leave it null for anyone.
/obj/effect/landmark/imprint_past
	name = "imprint past figure"
	icon_state = "x2"
	var/role

/obj/effect/landmark/imprint_past/Initialize(mapload, ...)
	. = ..()
	GLOB.imprint_past_spots += src
	invisibility = INVISIBILITY_MAXIMUM

/obj/effect/landmark/imprint_past/Destroy()
	GLOB.imprint_past_spots -= src
	return ..()

GLOBAL_LIST_EMPTY(imprint_past_spots)

GLOBAL_LIST_INIT(imprint_hallucination_sounds, list(
	'sound/hallucinations/behind_you1.ogg',
	'sound/hallucinations/behind_you2.ogg',
	'sound/hallucinations/turn_around1.ogg',
	'sound/hallucinations/turn_around2.ogg',
	'sound/hallucinations/over_here1.ogg',
	'sound/hallucinations/over_here2.ogg',
	'sound/hallucinations/im_here1.ogg',
	'sound/hallucinations/far_noise.ogg',
	'sound/effects/creak1.ogg',
	'sound/effects/creak2.ogg',
	'sound/effects/doorcreaky.ogg',
	'sound/effects/glassknock.ogg',
	'sound/machines/door_open.ogg',
	'sound/machines/door_close.ogg',
))

// ---------------------------------------------------------------------------
// Screen grain and the Hum

/datum/component/imprint_coherence/proc/update_grain()
	if(!owner)
		return
	if(tier <= 0 || !is_active())
		owner.clear_fullscreen("imprint_grain", 10)
		return
	var/atom/movable/screen/fullscreen/grain = owner.overlay_fullscreen("imprint_grain", /atom/movable/screen/fullscreen/imprint_grain)
	if(!grain)
		return
	var/static/list/tier_alpha = list(25, 45, 70, 100)
	animate(grain, alpha = tier_alpha[tier], time = 2 SECONDS)

/datum/component/imprint_coherence/proc/clear_effects()
	if(!owner)
		return
	owner.clear_fullscreen("imprint_grain", 0)
	owner.clear_fullscreen("imprint_break", 0)
	if(hearing_hum)
		SEND_SOUND(owner, sound(null, channel = IMPRINT_SOUND_CHANNEL_HUM))
		hearing_hum = FALSE

/datum/component/imprint_coherence/proc/should_hear_hum()
	if(!is_active())
		return FALSE
	var/area/here = get_area(owner)
	if(istype(here, /area/imprint/void) || istype(here, /area/imprint/hollow))
		return TRUE
	if(listening_to_hum())
		return TRUE
	if(GLOB.imprint.surge_active)
		for(var/obj/item/device/radio/imprint/radio in owner.contents)
			if(radio.on)
				return TRUE
	return FALSE

/datum/component/imprint_coherence/proc/update_hum()
	// Once an ending plays, the cutscene owns the hum channel.
	if(!owner?.client || GLOB.imprint.ending_played)
		return
	var/should = should_hear_hum()
	if(should == hearing_hum)
		return
	hearing_hum = should
	if(should)
		var/volume = GLOB.imprint.surge_active ? 100 : 60
		SEND_SOUND(owner, sound(IMPRINT_SOUND_HUM, repeat = TRUE, wait = FALSE, volume = volume, channel = IMPRINT_SOUND_CHANNEL_HUM))
	else
		SEND_SOUND(owner, sound(null, channel = IMPRINT_SOUND_CHANNEL_HUM))

// ---------------------------------------------------------------------------
// Per-tick effects

/datum/component/imprint_coherence/proc/run_tick_effects()
	if(!owner.client)
		return
	if(tier >= 2 && prob(20))
		hallucinate_sound()
	if(tier >= 3)
		if(prob(15))
			hallucinate_figure()
		else if(prob(10))
			hallucinate_teammate_corpse()
	if(tier >= 4)
		// Rolled independently, so each effect turns up within a minute or two at this tier.
		if(prob(15))
			hallucinate_past()
		if(prob(20))
			hallucinate_item()
		if(prob(8))
			hallucinate_foreign_memory()

// ---------------------------------------------------------------------------
// Image helpers

/datum/component/imprint_coherence/proc/flash_image(image/shown, duration)
	if(!owner?.client || !shown)
		return
	active_images += shown
	owner.client.images += shown
	addtimer(CALLBACK(src, PROC_REF(fade_image), shown), max(duration - 1 SECONDS, 1))
	addtimer(CALLBACK(src, PROC_REF(remove_image), shown), duration)

/datum/component/imprint_coherence/proc/fade_image(image/shown)
	animate(shown, alpha = 0, time = 1 SECONDS)

/datum/component/imprint_coherence/proc/remove_image(image/shown)
	active_images -= shown
	owner?.client?.images -= shown

/datum/component/imprint_coherence/proc/clear_images()
	for(var/image/shown as anything in active_images)
		owner?.client?.images -= shown
	active_images.Cut()

/// Other active players, for borrowing appearances.
/datum/component/imprint_coherence/proc/other_players()
	var/list/others = list()
	for(var/mob/living/carbon/human/player as anything in GLOB.imprint.get_players())
		if(player != owner)
			others += player
	return others

// ---------------------------------------------------------------------------
// Hallucinations. Each can also be fired by the GM.

/// A sound from somewhere nearby that nobody else hears.
/datum/component/imprint_coherence/proc/hallucinate_sound()
	var/turf/source = pick_hidden_turf(3, 7)
	if(!source)
		source = get_turf(owner)
	playsound_client(owner.client, pick(GLOB.imprint_hallucination_sounds), source, 50)

/// A crew member standing somewhere they are not, watching.
/datum/component/imprint_coherence/proc/hallucinate_figure()
	var/list/others = other_players()
	var/turf/spot = pick_visible_turf(4, 7)
	if(!spot)
		return
	var/image/figure = image(loc = spot)
	if(length(others))
		var/mob/living/carbon/human/borrowed = pick(others)
		figure.appearance = borrowed.appearance
	else
		figure.appearance = owner.appearance
	figure.loc = spot
	figure.dir = get_dir(spot, owner)
	figure.color = "#9a9a9a"
	figure.alpha = 210
	flash_image(figure, rand(3, 6) SECONDS)

/// A nearby teammate, for a moment, is a corpse on the floor.
/datum/component/imprint_coherence/proc/hallucinate_teammate_corpse()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/other in view(7, owner))
		if(other != owner && other.stat == CONSCIOUS && (other in GLOB.imprint.get_players()))
			candidates += other
	if(!length(candidates))
		return
	var/mob/living/carbon/human/teammate = pick(candidates)
	var/image/corpse = image(loc = teammate)
	corpse.appearance = teammate.appearance
	corpse.loc = teammate
	corpse.override = TRUE
	var/matrix/lying = matrix()
	lying.Turn(90)
	corpse.transform = lying
	corpse.color = "#7d7d7d"
	flash_image(corpse, 2.5 SECONDS)

/// The room as it was: an original crew member at their station.
/datum/component/imprint_coherence/proc/hallucinate_past()
	var/list/spots = list()
	for(var/obj/effect/landmark/imprint_past/spot as anything in GLOB.imprint_past_spots)
		if(spot.z == owner.z && get_dist(spot, owner) <= 7 && (get_turf(spot) in view(7, owner)))
			spots += spot
	if(!length(spots))
		return
	var/obj/effect/landmark/imprint_past/spot = pick(spots)
	var/mob/living/carbon/human/borrowed
	for(var/mob/living/carbon/human/player as anything in GLOB.imprint.get_players())
		var/datum/component/imprint_coherence/other = player.GetComponent(/datum/component/imprint_coherence)
		if(spot.role && other?.role?.key == spot.role)
			borrowed = player
			break
	if(!borrowed)
		borrowed = pick(GLOB.imprint.get_players())
	if(!borrowed)
		return
	var/image/figure = image(loc = get_turf(spot))
	figure.appearance = borrowed.appearance
	figure.loc = get_turf(spot)
	figure.dir = spot.dir
	figure.color = "#c9b48f"
	figure.alpha = 190
	flash_image(figure, rand(4, 7) SECONDS)

/// Something in an empty pocket or hand that is not really there.
/datum/component/imprint_coherence/proc/hallucinate_item()
	var/client/viewer = owner.client
	var/datum/custom_hud/ui_datum = GLOB.custom_huds_list[viewer.prefs.UI_style]
	if(!ui_datum)
		return
	var/list/free_slots = list()
	if(!owner.l_hand)
		free_slots += ui_datum.ui_lhand
	if(!owner.r_hand)
		free_slots += ui_datum.ui_rhand
	if(!length(free_slots))
		return
	var/atom/movable/screen/fake = new
	fake.screen_loc = pick(free_slots)
	fake.layer = ABOVE_HUD_LAYER
	fake.plane = ABOVE_HUD_PLANE
	switch(rand(1, 3))
		if(1)
			fake.icon = 'icons/obj/items/chemistry.dmi'
			fake.icon_state = "beakerlarge"
			fake.name = "ice core sample"
		if(2)
			fake.icon = 'icons/obj/items/storage/medical.dmi'
			fake.icon_state = "firstaid"
			fake.name = "field medkit"
		if(3)
			fake.icon = 'icons/obj/items/weapons/guns/guns_by_faction/colony.dmi'
			fake.icon_state = "sw357"
			fake.name = ".38 revolver"
	viewer.add_to_screen(fake)
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_remove_fake_item), viewer, fake), rand(5, 9) SECONDS)

/proc/imprint_remove_fake_item(client/viewer, atom/movable/screen/fake)
	viewer?.remove_from_screen(fake)
	qdel(fake)

/// Another role's memory, as if it were this player's own.
/datum/component/imprint_coherence/proc/hallucinate_foreign_memory()
	var/list/other_roles = list()
	for(var/key in GLOB.imprint.roles)
		var/datum/imprint_role/other_role = GLOB.imprint.roles[key]
		if(other_role != role)
			other_roles += other_role
	if(!length(other_roles))
		return
	var/datum/imprint_role/other_role = pick(other_roles)
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_show_memory), owner, other_role.cold_open_text)

// ---------------------------------------------------------------------------
// Turf picking

/// A turf in view, at least min_dist away.
/datum/component/imprint_coherence/proc/pick_visible_turf(min_dist, max_dist)
	var/list/candidates = list()
	for(var/turf/open/spot in view(max_dist, owner))
		if(get_dist(spot, owner) < min_dist)
			continue
		if(spot.density)
			continue
		candidates += spot
	return length(candidates) ? pick(candidates) : null

/// A turf in range but out of sight, for sounds from behind walls.
/datum/component/imprint_coherence/proc/pick_hidden_turf(min_dist, max_dist)
	var/list/candidates = list()
	var/list/seen = view(max_dist, owner)
	for(var/turf/open/spot in range(max_dist, owner))
		if(get_dist(spot, owner) < min_dist || (spot in seen))
			continue
		candidates += spot
	if(!length(candidates))
		return pick_visible_turf(min_dist, max_dist)
	return pick(candidates)
