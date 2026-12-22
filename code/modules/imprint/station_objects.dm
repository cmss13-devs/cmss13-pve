// Kessler Deep's interactive pieces: cradles, keycard and keypad doors, fuses and the lift, the arrays that
// drive the endings, and the originals' bodies.

// ---------------------------------------------------------------------------
// Cradles

/obj/structure/imprint_cradle
	name = "imprint cradle"
	desc = "A coffin-sized tank of cloudy fluid, cabled into the floor. A label on the lid reads <i>PRINT LOT B-07</i>."
	icon = 'icons/obj/structures/machinery/cryogenics.dmi'
	icon_state = "hypersleep_closed"
	density = FALSE
	anchored = TRUE
	// The cradle fluid glows faintly: the only light in the hall until the lab breaker is thrown.
	light_range = 2
	light_power = 0.6
	light_color = "#7fb7d9"
	/// The reserve role's cradle: empty and open when the round starts unless a seventh player is dealt that role.
	var/reserve = FALSE
	var/occupied = FALSE
	/// Players can be placed in this cradle at round start.
	var/spawn_cradle = TRUE

/obj/structure/imprint_cradle/Initialize(mapload, ...)
	. = ..()
	if(spawn_cradle)
		GLOB.imprint_cradles += src
	if(reserve)
		icon_state = "hypersleep_open"
		desc = "A coffin-sized tank, drained. The lid is open. Wet footprints lead away from it, toward the door."

/obj/structure/imprint_cradle/Destroy()
	GLOB.imprint_cradles -= src
	return ..()

GLOBAL_LIST_EMPTY(imprint_cradles)

/// Puts a newly spawned player into a free cradle that matches their role.
/datum/imprint_controller/proc/place_in_cradle(mob/living/carbon/human/player, datum/imprint_role/role)
	var/list/free = list()
	for(var/obj/structure/imprint_cradle/cradle as anything in GLOB.imprint_cradles)
		if(cradle.occupied || cradle.reserve != role.reserve)
			continue
		free += cradle
	if(!length(free))
		for(var/obj/structure/imprint_cradle/cradle as anything in GLOB.imprint_cradles)
			if(!cradle.occupied)
				free += cradle
	if(!length(free))
		return
	var/obj/structure/imprint_cradle/cradle = pick(free)
	cradle.occupied = TRUE
	player.forceMove(get_turf(cradle))
	addtimer(VARSET_CALLBACK(cradle, icon_state, "hypersleep_open"), 12 SECONDS)

// ---------------------------------------------------------------------------
// The administrator's keycard and the doors it opens

/obj/item/imprint_keycard
	name = "damaged master keycard"
	desc = "The station administrator's master keycard. It is cracked across the magnetic strip. It might still work, if you are patient."
	icon = 'icons/obj/items/card.dmi'
	icon_state = "gold"
	w_class = SIZE_TINY

/// Left in the observation booth when nobody is dealt the administrator, so the lab is never a dead end.
/obj/item/imprint_keycard/spare
	name = "spare master keycard"
	desc = "A spare of the administrator's master keycard, signed out to the observation booth. Its strip is cracked too. It might still work, if you are patient."

/obj/effect/landmark/imprint_spare_keycard
	name = "imprint spare keycard"
	icon_state = "x2"

/// Called at round start, after every player is equipped: if no one holds the administrator's keycard, leave the spare.
/datum/imprint_controller/proc/place_spare_keycard()
	var/datum/imprint_role/administrator = roles[IMPRINT_ROLE_ADMIN]
	if(administrator?.taken)
		return
	var/obj/effect/landmark/imprint_spare_keycard/spot = locate() in GLOB.landmarks_list
	if(!spot)
		message_admins("Imprint: nobody is the administrator and the map has no spare keycard spot. Nobody can open the lab door.")
		return
	new /obj/item/imprint_keycard/spare(get_turf(spot))
	message_admins("Imprint: nobody is the administrator, so the spare keycard is in the lab's observation booth.")

/// A bolted door with a card reader. The damaged master keycard opens it on the second swipe.
/obj/structure/machinery/door/airlock/almayer/generic/imprint_keycard
	name = "secured door"
	locked = TRUE
	var/swipes = 0

/obj/structure/machinery/door/airlock/almayer/generic/imprint_keycard/attackby(obj/item/attacking_item, mob/user)
	if(!istype(attacking_item, /obj/item/imprint_keycard))
		return ..()
	if(!locked)
		to_chat(user, SPAN_NOTICE("The reader is already green."))
		return TRUE
	swipes++
	if(swipes < 2)
		playsound(src, 'sound/machines/terminal_error.ogg', 25, TRUE)
		to_chat(user, SPAN_WARNING("The reader blinks red. The strip is cracked; maybe try again."))
		return TRUE
	playsound(src, 'sound/machines/terminal_success.ogg', 25, TRUE)
	to_chat(user, SPAN_NOTICE("The reader thinks about it for a long moment, then blinks green."))
	unlock(TRUE)
	INVOKE_ASYNC(src, PROC_REF(open), TRUE)
	return TRUE

/// A bolted door with a keypad. The code is usually read out on a memory broadcast somewhere else.
/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad
	name = "keypad door"
	locked = TRUE
	var/code = "0000"

/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad/attack_hand(mob/user)
	if(!locked)
		return ..()
	var/entered = tgui_input_text(user, "The keypad glows faintly. Enter a code.", "Keypad", max_length = 12)
	if(!entered || !user.Adjacent(src))
		return
	if(entered != code)
		playsound(src, 'sound/machines/terminal_error.ogg', 25, TRUE)
		to_chat(user, SPAN_WARNING("The keypad buzzes."))
		return
	playsound(src, 'sound/machines/terminal_success.ogg', 25, TRUE)
	unlock(TRUE)
	INVOKE_ASYNC(src, PROC_REF(open), TRUE)

// ---------------------------------------------------------------------------
// Fuses and the bore lift

/obj/item/imprint_fuse
	name = "lift fuse"
	desc = "A heavy ceramic cartridge fuse, as long as your forearm. Stencilled: <i>BORE LIFT - MAIN</i>."
	icon = 'icons/obj/items/stock_parts.dmi'
	icon_state = "capacitor"
	w_class = SIZE_MEDIUM

/obj/structure/machinery/imprint_fuse_panel
	name = "lift fuse panel"
	desc = "Three empty fuse sockets under a cracked plastic cover. Without them, the bore lift is dead."
	icon = 'icons/obj/structures/machinery/power.dmi'
	icon_state = "bbox_off"
	density = TRUE
	anchored = TRUE
	use_power = USE_POWER_NONE
	var/fuses = 0

/obj/structure/machinery/imprint_fuse_panel/get_examine_text(mob/user)
	. = ..()
	. += SPAN_NOTICE("[fuses] of 3 sockets are filled.")
	if(fuses < 3)
		. += SPAN_NOTICE("A laminated notice is cable-tied to the cover: <i>LOCKDOWN 7-B. LIFT FUSES HELD SEPARATELY. A: MEDICAL (MORGUE COLD STORE). B: HABITATION (ADMINISTRATOR). C: COMMS (BROADCAST DESK).</i>")

/obj/structure/machinery/imprint_fuse_panel/attackby(obj/item/attacking_item, mob/user)
	if(!istype(attacking_item, /obj/item/imprint_fuse))
		return ..()
	if(fuses >= 3)
		to_chat(user, SPAN_NOTICE("Every socket is full."))
		return TRUE
	if(!do_after(user, 2 SECONDS, INTERRUPT_ALL, BUSY_ICON_BUILD, src))
		return TRUE
	user.drop_inv_item_to_loc(attacking_item, src)
	fuses++
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	to_chat(user, SPAN_NOTICE("The fuse seats with a heavy clunk. [fuses] of 3."))
	if(fuses >= 3)
		icon_state = "bbox_on"
		visible_message(SPAN_NOTICE("Somewhere below the floor, a motor coughs and starts to turn."))
		GLOB.imprint.lift_powered = TRUE
		message_admins("Imprint: all three fuses are in. The bore lift is powered.")
	return TRUE

/datum/imprint_controller
	var/lift_powered = FALSE
	var/lift_used = FALSE
	var/distress_sent = FALSE

/// The bore lift's control. Takes everyone standing in the lift area down to the descent.
/obj/structure/machinery/imprint_lift_console
	name = "lift control"
	desc = "A single large lever marked <i>DESCEND</i>."
	icon = 'icons/obj/structures/machinery/computer.dmi'
	icon_state = "terminal1"
	density = FALSE
	anchored = TRUE
	use_power = USE_POWER_NONE

/obj/structure/machinery/imprint_lift_console/attack_hand(mob/user)
	if(!GLOB.imprint.lift_powered)
		to_chat(user, SPAN_WARNING("The lever moves, but nothing happens. There is no power."))
		return
	if(GLOB.imprint.lift_used)
		to_chat(user, SPAN_WARNING("The lever is locked in the down position."))
		return
	if(tgui_alert(user, "Descend? Everyone standing in the lift goes down. There is no coming back up.", "Bore lift", list("Descend", "Not yet")) != "Descend")
		return
	if(GLOB.imprint.lift_used)
		return
	if(!GLOB.imprint.descend())
		to_chat(user, SPAN_WARNING("The lever will not engage. Nobody is standing in the lift."))

/obj/effect/landmark/imprint_lift_arrival
	name = "imprint lift arrival"
	icon_state = "x"

/// Sends everyone standing in the lift down. Returns FALSE, leaving the lift unused, if nobody is aboard.
/datum/imprint_controller/proc/descend()
	var/obj/effect/landmark/imprint_lift_arrival/arrival = locate() in GLOB.landmarks_list
	if(!arrival)
		message_admins("Imprint: the lift was used, but there is no lift arrival landmark on the map.")
		return FALSE
	var/area/imprint/lift/lift_area = locate() in world
	var/list/riders = list()
	for(var/mob/living/rider in lift_area)
		riders += rider
	if(!length(riders))
		return FALSE
	lift_used = TRUE
	if(act < 3)
		set_act(3)
	message_admins("Imprint: the lift is descending with [length(riders)] aboard.")
	for(var/mob/living/rider as anything in riders)
		INVOKE_ASYNC(src, PROC_REF(ride_lift), rider, get_turf(arrival))
	return TRUE

/// Sends riders down without the lift, for the GM to bring stragglers. Returns FALSE if the map has no arrival landmark.
/datum/imprint_controller/proc/send_to_descent(list/riders)
	var/obj/effect/landmark/imprint_lift_arrival/arrival = locate() in GLOB.landmarks_list
	if(!arrival)
		return FALSE
	for(var/mob/living/rider as anything in riders)
		INVOKE_ASYNC(src, PROC_REF(ride_lift), rider, get_turf(arrival))
	return TRUE

/datum/imprint_controller/proc/ride_lift(mob/living/rider, turf/arrival)
	var/datum/component/imprint_coherence/coherence = rider.GetComponent(/datum/component/imprint_coherence)
	var/memory_text
	var/shown_id
	if(coherence?.role?.lift_memory_id)
		var/datum/imprint_memory/memory = GLOB.imprint_memories[coherence.role.lift_memory_id]
		memory_text = memory?.text
		shown_id = coherence.role.lift_memory_id
	if(!memory_text)
		var/datum/imprint_memory/memory = GLOB.imprint_memories["anyone_bore"]
		memory_text = memory?.text
		shown_id = "anyone_bore"
	// The landing has a trigger for the same memory: don't play it twice.
	if(coherence && shown_id)
		coherence.seen_memories |= shown_id
	// Black out first, then move, then play the scene: nobody sees the top floor after the fade.
	ADD_TRAIT(rider, TRAIT_IMMOBILIZED, "imprint_lift")
	rider.overlay_fullscreen("imprint_cutscene", /atom/movable/screen/fullscreen/black)
	playsound_client(rider.client, 'sound/machines/elevator_move.ogg', null, 60)
	sleep(1.5 SECONDS)
	var/list/landing = list()
	for(var/turf/open/spot in range(1, arrival))
		if(!spot.density)
			landing += spot
	rider.forceMove(length(landing) ? pick(landing) : arrival)
	if(rider.client)
		imprint_cutscene_lift(rider, memory_text)
	else
		rider.clear_fullscreen("imprint_cutscene", 0)
	REMOVE_TRAIT(rider, TRAIT_IMMOBILIZED, "imprint_lift")

/datum/imprint_role
	/// Memory shown on the lift ride down. Defaults to the shared "anyone_bore" memory.
	var/lift_memory_id

/datum/imprint_role/administrator
	lift_memory_id = "admin_shooting"

/datum/imprint_role/security
	lift_memory_id = "security_shooting"

/datum/imprint_role/tech
	lift_memory_id = "tech_sealed_lab"

/datum/imprint_role/medic
	lift_memory_id = "medic_sealed_lab"

// ---------------------------------------------------------------------------
// Ending targets

/// The array that prints the imprints. Destroying it is the Silence ending. It sits in a sealed chamber off the
/// cradle hall (see the array door below); forcing that door is the deliberate step, so nothing guards it inside.
/obj/structure/imprint_resonance_array
	name = "resonance array"
	desc = "A tall column of stacked copper rings around a core of cold blue light, humming. Thick cables run from its base, under the door, to every cradle in the hall. It is warm."
	icon = 'icons/obj/imprint/imprint_array.dmi'
	icon_state = "array"
	// The sprite is 64 pixels wide: centre it on its tile.
	pixel_x = -16
	density = TRUE
	anchored = TRUE
	health = 400
	light_range = 3
	light_power = 0.9
	light_color = "#7fe3f5"
	var/destroyed = FALSE

/obj/structure/imprint_resonance_array/Initialize(mapload, ...)
	. = ..()
	update_icon()

/obj/structure/imprint_resonance_array/update_icon()
	overlays.Cut()
	icon_state = destroyed ? "array_dead" : "array"

/obj/structure/imprint_resonance_array/get_examine_text(mob/user)
	. = ..()
	if(destroyed)
		return
	. += SPAN_NOTICE("A stencilled plate on the base: <b>IMPRINT RESONANCE ARRAY A. PRINTS AND SUSTAINS ALL CRADLES IN THE HALL. DO NOT INTERRUPT DURING A PRINT CYCLE.</b>")
	. += SPAN_NOTICE("Its hum is the same note you keep hearing everywhere else, only quieter, and steadier, like something keeping time.")
	. += SPAN_WARNING("If it stopped, nothing new would ever wake up in those cradles: not the next batch, and not another you.")

/obj/structure/imprint_resonance_array/attackby(obj/item/attacking_item, mob/living/user)
	. = ..()
	if(!attacking_item.force)
		return
	take_array_damage(attacking_item.force, user)

/obj/structure/imprint_resonance_array/bullet_act(obj/projectile/bullet)
	take_array_damage(bullet.damage, bullet.firer)
	return TRUE

/obj/structure/imprint_resonance_array/proc/take_array_damage(amount, mob/source)
	if(destroyed)
		return
	health -= amount
	playsound(src, 'sound/effects/metalhit.ogg', 40, TRUE)
	if(health > 0)
		if(prob(25))
			visible_message(SPAN_WARNING("[src]'s hum stutters. Somewhere, every cradle in the hall flickers."))
		return
	destroyed = TRUE
	update_icon()
	set_light(0)
	visible_message(SPAN_DANGER("[src] shrieks, and then, for the first time in forty years, it is silent."))
	for(var/obj/structure/imprint_cradle/cradle in range(14, src))
		cradle.set_light(0)
	message_admins("Imprint: the resonance array was destroyed[source ? " by [key_name_admin(source)]" : ""]. Use the Imprint GM menu to play the Silence ending when ready.")

/// The cable bundles running from each cradle to the array. Decoration that points the way: the generator picks
/// the icon state from which neighbours the cable joins (1 north, 2 south, 4 east, 8 west).
/obj/effect/decal/imprint_cable
	name = "cable bundle"
	desc = "A thick bundle of insulated cable, clamped to the floor. It is warm, and every few seconds something pulses along it."
	icon = 'icons/obj/imprint/imprint.dmi'
	icon_state = "cable_3"
	layer = ABOVE_TURF_LAYER
	anchored = TRUE

/// The door to the array chamber. Its motor has been pulled and its bolts dropped. Only the maintenance jack from
/// the engineering workshop forces it; nothing else (tools, hands, guns, explosives) moves it.
/obj/structure/machinery/door/airlock/almayer/secure/colony/imprint_array_door
	name = "array chamber door"
	desc = "A heavy secure door stencilled <b>RESONANCE ARRAY A. AUTHORISED STAFF ONLY.</b> The cables from every cradle in the hall run underneath it."
	locked = TRUE
	unacidable = TRUE
	no_panel = TRUE
	not_weldable = TRUE
	req_access = list()
	req_one_access = list()
	var/forced = FALSE

/obj/structure/machinery/door/airlock/almayer/secure/colony/imprint_array_door/get_examine_text(mob/user)
	. = ..()
	if(!forced)
		. += SPAN_NOTICE("The bolts are down and the door motor has been pulled out of the frame: there is an empty socket where it was. A maintenance jack in the seam might force it. Nothing smaller will.")
		. += SPAN_NOTICE("Through the seam you can feel warmth, and hear something humming on the other side.")

/obj/structure/machinery/door/airlock/almayer/secure/colony/imprint_array_door/attack_hand(mob/user)
	if(!locked)
		return ..()
	playsound(src, 'sound/effects/metalhit.ogg', 25, TRUE)
	to_chat(user, SPAN_WARNING("The door will not move. Its motor is gone and its bolts are down."))

/obj/structure/machinery/door/airlock/almayer/secure/colony/imprint_array_door/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/imprint_door_spreader))
		if(!locked)
			to_chat(user, SPAN_NOTICE("[src] has already been forced."))
			return
		user.visible_message(SPAN_NOTICE("[user] jams [attacking_item] into the seam of [src] and starts pumping."), SPAN_NOTICE("You jam the jack into the seam and start pumping the handle."))
		playsound(src, 'sound/machines/hydraulics_1.ogg', 40, TRUE)
		if(!do_after(user, 6 SECONDS, INTERRUPT_ALL, BUSY_ICON_BUILD, src))
			return
		forced = TRUE
		playsound(src, 'sound/effects/metal_crash.ogg', 40, TRUE)
		user.visible_message(SPAN_WARNING("[src]'s bolts shear with a bang, and it grinds open."), SPAN_WARNING("The bolts shear with a bang. The door grinds open, and warm air rolls out."))
		message_admins("Imprint: [key_name_admin(user)] forced open the array chamber.")
		unlock(TRUE)
		INVOKE_ASYNC(src, PROC_REF(open), TRUE)
		return
	if(locked)
		to_chat(user, SPAN_WARNING("[attacking_item] does nothing to [src]. The bolts are down and the motor is gone. You would need a maintenance jack."))
		return
	return ..()

/obj/structure/machinery/door/airlock/almayer/secure/colony/imprint_array_door/ex_act(severity, explosion_direction, datum/cause_data/cause_data)
	return

/// Forces the array chamber door. Kept in the engineering workshop. Unlike the stock maintenance jack it opens
/// nothing else, so it can't skip the station's keypads and bolted hatches.
/obj/item/imprint_door_spreader
	name = "maintenance jack"
	desc = "A heavy hand-pumped jack for forcing jammed bulkheads. A tag wired to the handle: <i>PROPERTY OF KESSLER DEEP ENGINEERING. ONE ON STATION. SIGN IT OUT.</i> It's built for bulkheads whose motors have been pulled; an ordinary powered door just pushes back."
	icon = 'icons/obj/items/items.dmi'
	icon_state = "maintenance_jack"
	item_state = "maintenance_jack"
	// The stock jack's worn sprite is drawn on the back, so it doubles for the back slot.
	item_icons = list(
		WEAR_BACK = 'icons/mob/humans/onmob/suit_slot.dmi',
	)
	flags_equip_slot = SLOT_BACK
	hitsound = "swing_hit"
	w_class = SIZE_LARGE
	force = MELEE_FORCE_NORMAL

/// The comms array. Sending the distress call sets up the Broadcast ending.
/obj/structure/machinery/imprint_comms_array
	name = "long-range transmitter"
	desc = "The station's long-range distress transmitter. The handset is off the hook."
	icon = 'icons/obj/structures/machinery/computer.dmi'
	icon_state = "comm"
	density = TRUE
	anchored = TRUE
	use_power = USE_POWER_NONE

/obj/structure/machinery/imprint_comms_array/get_examine_text(mob/user)
	. = ..()
	. += SPAN_NOTICE("The screen reads: <b>OUTBOUND CARRIER: 147.3 (LOCKED BY OPERATOR OVERRIDE)</b>. You do not remember who set it.")
	. += SPAN_WARNING("Someone has written across the glass in marker, pressing hard enough to tear the felt: <b>IT GOES WITH YOU. DO NOT SEND.</b>")

/obj/structure/machinery/imprint_comms_array/attack_hand(mob/user)
	if(GLOB.imprint.distress_sent)
		to_chat(user, SPAN_NOTICE("The call is already going out, on a loop. Something else is underneath it."))
		return
	var/warning = "The screen: OUTBOUND CARRIER LOCKED TO 147.3. Anything sent from here goes out on the same frequency as the tone, mixed with it, to anyone listening between here and home.\n\nAcross the glass, in marker: IT GOES WITH YOU. DO NOT SEND.\n\nSend a distress call anyway? (This is a final choice for the whole group.)"
	if(tgui_alert(user, warning, "Long-range transmitter", list("Send it", "Step away")) != "Send it")
		return
	if(GLOB.imprint.distress_sent || !user.Adjacent(src))
		return
	var/message = tgui_input_text(user, "Speak into the handset.", "Distress call", "This is Kessler Deep. We need help.")
	if(!message || GLOB.imprint.distress_sent)
		return
	GLOB.imprint.distress_sent = TRUE
	playsound(src, 'sound/machines/terminal_success.ogg', 40, TRUE)
	user.visible_message(SPAN_NOTICE("[user] speaks into the transmitter's handset."), SPAN_NOTICE("You speak into the handset. Under your voice, faintly, the low note from 147.3 comes through the earpiece, and for a moment it sounds pleased."))
	message_admins("Imprint: [key_name_admin(user)] sent the distress call: \"[message]\". Use the Imprint GM menu to play the Broadcast ending when ready.")

// ---------------------------------------------------------------------------
// The originals

/// Where an original's body lies. Set role to an IMPRINT_ROLE_* key, or "random" to take any role not yet
/// placed by another random landmark. In the Hollow (hollow = TRUE) the body is alive, asleep and frozen into
/// the ice; anywhere else it is a corpse. The body appears when that role's player spawns.
/obj/effect/landmark/imprint_original_body
	name = "imprint original body"
	icon_state = "x"
	var/role = "random"
	var/hollow = FALSE
	var/spawned = FALSE

/obj/effect/landmark/imprint_original_body/Initialize(mapload, ...)
	. = ..()
	GLOB.imprint_original_landmarks += src

/obj/effect/landmark/imprint_original_body/Destroy()
	GLOB.imprint_original_landmarks -= src
	return ..()

GLOBAL_LIST_EMPTY(imprint_original_landmarks)

/datum/imprint_controller/proc/place_originals(datum/imprint_template/template)
	var/obj/effect/landmark/imprint_original_body/hollow_spot
	var/obj/effect/landmark/imprint_original_body/random_spot
	for(var/obj/effect/landmark/imprint_original_body/landmark as anything in GLOB.imprint_original_landmarks)
		if(landmark.spawned)
			continue
		if(landmark.role == template.role?.key)
			landmark.spawned = TRUE
			spawn_original(template, get_turf(landmark), landmark.hollow)
			if(landmark.hollow)
				hollow_spot = landmark
		else if(landmark.role == "random" && !random_spot && !landmark.hollow)
			random_spot = landmark
	if(random_spot && prob(50))
		random_spot.spawned = TRUE
		spawn_original(template, get_turf(random_spot), FALSE)
	return hollow_spot

/proc/spawn_original(datum/imprint_template/template, turf/where, alive)
	var/mob/living/carbon/human/original = new(where)
	original.create_hud() // a mob without a HUD cannot equip anything
	original.set_species("Human")
	template.apply_to(original)
	original.equip_to_slot_or_del(new /obj/item/clothing/under/colonist/boilersuit/imprint(original), WEAR_BODY)
	var/obj/item/clothing/under/uniform = original.w_uniform
	if(uniform)
		uniform.name = "Seegson work jumpsuit"
		uniform.desc = "A faded work jumpsuit. The name tape says [template.real_name]."
	if(alive)
		original.color = "#cfe6ff"
		original.Sleeping(1000000)
		original.desc = "Frozen into the ice to the chest. Their skin is blue-white. Very faintly, under the ice, they are breathing."
		var/obj/structure/imprint_ice_shell/shell = new(where)
		shell.original_name = template.real_name
		shell.name = "ice ([template.real_name])"
	else
		original.apply_damage(200, BRUTE, "chest")
		original.death(create_cause_data("gunshot wound"))
	return original

// ---------------------------------------------------------------------------
// Door codes. Rolled fresh each round, so players from an earlier run cannot skip the wings.

/datum/imprint_controller
	var/list/door_codes = list()

/datum/imprint_controller/proc/get_code(code_key)
	if(!door_codes[code_key])
		door_codes[code_key] = "[rand(1, 9)][rand(0, 9)][rand(0, 9)][rand(0, 9)]"
	return door_codes[code_key]

/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad
	/// If set, the code comes from GLOB.imprint.get_code(code_key) instead of the code var.
	var/code_key

/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad/Initialize(mapload, ...)
	. = ..()
	if(code_key)
		code = GLOB.imprint.get_code(code_key)

/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad/medical
	name = "medical lockdown door"
	code_key = "medical"

/obj/structure/machinery/door/airlock/almayer/generic/imprint_keypad/comms
	name = "comms wing door"
	code_key = "comms"

/// The security office's card of lockdown codes. Opens the medical wing.
/obj/item/paper/imprint_lockdown_card
	name = "lockdown code card"

/obj/item/paper/imprint_lockdown_card/Initialize(mapload, photo_list)
	info = "KESSLER DEEP SECURITY. SECURITY USE ONLY.\n\nLockdown order 7-B, medical wing override.\nEnter at the keypad on the medical wing door, west of the atrium.\n\nOverride code: \[b\][GLOB.imprint.get_code("medical")]\[/b\]\n\nDo not memorize. Do not remove from the drawer. Do not open the wing for anyone who is humming."
	return ..()

/// A door bolted until its wing's breaker is thrown.
/obj/structure/machinery/door/airlock/almayer/generic/imprint_unpowered
	name = "habitation door"
	desc = "Bolted. The indicator above it is dark, showing a lack of power to the door motor."
	locked = TRUE
	id = "imprint_habitation"

/obj/structure/machinery/imprint_breaker/habitation
	name = "habitation breaker"
	area_types = list(/area/imprint/habitation, /area/imprint/habitation/admin)
	door_id = "imprint_habitation"

/obj/structure/machinery/imprint_breaker/medical
	name = "medical breaker"
	area_types = list(/area/imprint/medical, /area/imprint/medical/morgue)

/obj/structure/machinery/imprint_breaker/comms
	name = "comms breaker"
	area_types = list(/area/imprint/comms)

/obj/structure/machinery/imprint_breaker/engineering
	name = "engineering breaker"
	area_types = list(/area/imprint/engineering)

/obj/structure/machinery/imprint_breaker/lab
	name = "lab breaker"
	area_types = list(/area/imprint/lab)

// ---------------------------------------------------------------------------
// Mapped broadcasters. Odd frequencies only: the radio rounds to odd numbers.

/// The tape deck in the administrator's quarters. Carries the comms wing's code.
/obj/structure/imprint_broadcaster/habitation_tape
	name = "tape deck"
	broadcast_frequency = 1447
	speaker_name = "Administrator"

/obj/structure/imprint_broadcaster/habitation_tape/Initialize(mapload, ...)
	var/code = GLOB.imprint.get_code("comms")
	var/spoken = ""
	for(var/i in 1 to length(code))
		spoken += "[i > 1 ? ", " : ""][copytext(code, i, i + 1)]"
	lines = list(
		"Administrator|Personal log, day seven.",
		"Administrator|Comms has locked themselves in the wing again. If anyone needs the door, the code is [spoken].",
		"Administrator|Head office says keep drilling. I said yes. I keep saying yes.",
		"Administrator|My husband asked me tonight what the tone is. I told him it was the drill.",
		"Administrator|Repeat: the comms door is [spoken]. Do not let them turn the volume up.",
	)
	return ..()

/// A dead intercom in the morgue, still talking.
/obj/structure/imprint_broadcaster/morgue_intercom
	name = "dead intercom"
	desc = "A wall intercom with its casing cracked open. The speaker is gone. Its antenna is still warm."
	icon = 'icons/obj/items/radio.dmi'
	icon_state = "intercom"
	broadcast_frequency = 1457
	speaker_name = "Medic"
	lines = list(
		"Medic|Morgue log. Two more in, both gunshot. I am not writing down who did it.",
		"Medic|The cold store is the only room where I cannot hear it.",
		"Medic|I put the spare lift fuse in drawer four, behind the tags. Nobody will look there.",
		"Medic|They are not dead the way people are dead. They are waiting.",
	)

/// The broadcast desk in comms: the operator's logs of the Hum.
/obj/structure/imprint_broadcaster/comms_desk
	name = "reel recorder"
	broadcast_frequency = 1481
	speaker_name = "Comms"
	lines = list(
		"Comms|Day one. A carrier tone at one four seven point three. Steady. Probably the drill.",
		"Comms|Day three. The tone has a rhythm now. Something like breathing.",
		"Comms|Day five. I played it back slow. There are words in it. They are our words.",
		"Comms|Day eight. It asked me to send it home. I said this is not your home. It said, not yet.",
		"Comms|Day nine. If you are hearing this, do not use the long-range transmitter. Do not.",
	)

// ---------------------------------------------------------------------------
// Map dressing

/obj/structure/imprint_cradle/reserve
	reserve = TRUE

/// A cradle in the medical print bay. Never used as a spawn: the GM uses it for the B-06 set piece.
/obj/structure/imprint_cradle/print_bay
	desc = "A coffin-sized tank of cloudy fluid. Something in it is taking shape. The label reads <i>PRINT LOT B-06</i>."
	spawn_cradle = FALSE

/// The warm light that marks a safe alcove.
/obj/structure/machinery/light/small/imprint_warm
	name = "alcove lamp"
	desc = "A small amber lamp. It is the warmest thing you have seen down here."
	light_color = "#ffb066"
	brightness = 5

/// A corpse from an earlier batch, wearing a random player's face. Spawned once the players have spawned.
/obj/effect/landmark/imprint_batch_corpse
	name = "imprint batch corpse"
	icon_state = "x"

/obj/effect/landmark/imprint_batch_corpse/Initialize(mapload, ...)
	. = ..()
	GLOB.imprint_batch_corpse_spots += src

/obj/effect/landmark/imprint_batch_corpse/Destroy()
	GLOB.imprint_batch_corpse_spots -= src
	return ..()

GLOBAL_LIST_EMPTY(imprint_batch_corpse_spots)

/datum/imprint_controller/proc/spawn_batch_corpses()
	var/list/template_list = list()
	for(var/name in templates)
		template_list += templates[name]
	if(!length(template_list))
		return
	for(var/obj/effect/landmark/imprint_batch_corpse/spot as anything in GLOB.imprint_batch_corpse_spots)
		var/datum/imprint_template/template = pick(template_list)
		var/batch = rand(1, 6)
		var/mob/living/carbon/human/corpse = new(get_turf(spot))
		corpse.create_hud() // a mob without a HUD cannot equip anything
		corpse.set_species(SPECIES_IMPRINT)
		template.apply_to(corpse)
		var/obj/item/clothing/under/colonist/boilersuit/imprint/batch/suit = new(corpse)
		suit.desc += " The size tag inside the collar reads <i>B-0[batch]</i>."
		corpse.equip_to_slot_or_del(suit, WEAR_BODY)
		corpse.apply_damage(150, BRUTE, pick("chest", "head"))
		corpse.death(create_cause_data("blunt trauma"))

// ---------------------------------------------------------------------------
// The missing quartermaster, sitting in the void

/// Where the GM places the missing quartermaster imprint when the reserve role went undealt.
/obj/effect/landmark/imprint_quartermaster_spot
	name = "imprint quartermaster spot"
	icon_state = "x2"

/// Makes a mob mutter a list of lines while a player is near. Used for the quartermaster in the void.
/datum/component/imprint_mutterer
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/list/lines
	var/next_line = 0

/datum/component/imprint_mutterer/Initialize(list/lines)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	src.lines = lines
	START_PROCESSING(SSobj, src)

/datum/component/imprint_mutterer/Destroy(force, silent)
	STOP_PROCESSING(SSobj, src)
	return ..()

/datum/component/imprint_mutterer/process(delta_time)
	var/mob/living/carbon/human/speaker = parent
	if(world.time < next_line || speaker.stat != CONSCIOUS || !length(lines))
		return
	next_line = world.time + rand(12, 25) SECONDS
	for(var/mob/living/carbon/human/listener in range(7, speaker))
		if(listener.client && listener != speaker)
			speaker.say(pick(lines))
			return

/datum/imprint_controller/proc/spawn_void_quartermaster()
	var/obj/effect/landmark/imprint_quartermaster_spot/spot = locate() in GLOB.landmarks_list
	if(!spot)
		return null
	var/mob/living/carbon/human/quartermaster = new(get_turf(spot))
	quartermaster.create_hud()
	quartermaster.set_species(SPECIES_IMPRINT)
	quartermaster.gender = pick(MALE, FEMALE)
	quartermaster.change_real_name(quartermaster, random_name(quartermaster.gender))
	var/obj/item/clothing/under/colonist/boilersuit/imprint/suit = new(quartermaster)
	suit.desc += " The size tag inside the collar reads <i>B-07</i>."
	quartermaster.equip_to_slot_or_del(suit, WEAR_BODY)
	quartermaster.set_languages(list(LANGUAGE_ENGLISH))
	quartermaster.faction = FACTION_IMPRINT
	// The chair only exists while someone is sitting in it.
	var/obj/structure/bed/chair/chair = locate() in get_turf(spot)
	if(!chair)
		chair = new(get_turf(spot))
		chair.dir = spot.dir
	chair.buckle_mob(quartermaster, quartermaster)
	quartermaster.AddComponent(/datum/component/imprint_mutterer, list(
		"I counted it again. Forty litres. I counted it again.",
		"No, I told you, the others went up. I stayed for the count.",
		"You are late. Everyone else got here hours ago.",
		"Do you hear it too? It is so much quieter down here.",
		"Batch seven. Is that us? I thought we were six.",
		"Sit down. You can sit down. Nobody is going to make you get up.",
	))
	return quartermaster
