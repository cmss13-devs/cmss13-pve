// Map dressing that respects the op's scarcity: containers that hold only what is mapped into them, small curated
// caches, crew corpses with nothing to loot for storage, brighter ceiling lights, and shortcut hatches.

// ---------------------------------------------------------------------------
// Containers. Stock lockers and closets fill themselves (tool closets hand out welders and toolbelts, supply
// crates hold hundreds of flares). These look the same and hold only what the map puts in them.

/obj/structure/closet/imprint
	name = "locker"
	desc = "A dented steel locker."
	icon_state = "closed"
	icon_closed = "closed"
	icon_opened = "open"

/obj/structure/closet/imprint/personal
	name = "personal locker"
	desc = "A crew locker. The name card on the door has been peeled off."
	icon_state = "secure"
	icon_closed = "secure"
	icon_opened = "secureopen"

/obj/structure/closet/imprint/tool
	name = "tool closet"
	desc = "A tool closet. Someone has already been through it."
	icon_state = "toolcloset"
	icon_closed = "toolcloset"
	icon_opened = "toolclosetopen"

/obj/structure/closet/imprint/emergency
	name = "emergency closet"
	desc = "An emergency closet. The seal is broken."
	icon_state = "emergency"
	icon_closed = "emergency"
	icon_opened = "emergencyopen"

/obj/structure/closet/imprint/fire
	name = "fire-safety closet"
	desc = "A fire-safety closet."
	icon_state = "firecloset"
	icon_closed = "firecloset"
	icon_opened = "fireclosetopen"

/obj/structure/closet/imprint/cabinet
	name = "cabinet"
	desc = "A wooden wardrobe."
	icon_state = "cabinet_closed"
	icon_closed = "cabinet_closed"
	icon_opened = "cabinet_open"

/obj/structure/closet/imprint/medical
	name = "medicine closet"
	desc = "A white medicine closet. The shelves are almost bare."
	icon_state = "secure_closed_medical_white"
	icon_closed = "secure_closed_medical_white"
	icon_opened = "secure_open_medical_white"

/// A supply crate with a handful of flares, instead of the stock three hundred and twenty.
/obj/structure/closet/crate/imprint_flares
	name = "flare crate"
	desc = "A crate of emergency flares. Most of them are gone."

/obj/structure/closet/crate/imprint_flares/Initialize()
	. = ..()
	for(var/i in 1 to rand(2, 4))
		new /obj/item/device/flashlight/flare(src)

/// A crate of junk: what the station had in storage after forty years of nobody restocking it.
/obj/structure/closet/crate/imprint_junk
	name = "crate"
	desc = "A plastic supply crate."

/obj/structure/closet/crate/imprint_junk/Initialize()
	. = ..()
	var/static/list/junk = list(/obj/item/stack/cable_coil/cut, /obj/item/trash/cigbutt, /obj/item/bedsheet, /obj/item/tool/crowbar,
		/obj/item/trash/plate, /obj/item/reagent_container/food/drinks/cans/waterbottle, /obj/item/clothing/gloves/yellow,
		/obj/item/paper/imprint/inventory_slip)
	for(var/i in 1 to rand(0, 2))
		var/junk_type = pick(junk)
		new junk_type(src)

// ---------------------------------------------------------------------------
// Lights

/// Ceiling tube for Kessler Deep: a little brighter than stock, so a room lit from its walls has no dark middle.
/obj/structure/machinery/light/imprint
	brightness = 8
	light_power = 1.2

// ---------------------------------------------------------------------------
// The original crew's dead

GLOBAL_LIST_EMPTY(imprint_crew_corpse_spots)

/// A dead member of the original crew. Spawned at round start in a stock corpse outfit, with every container,
/// radio and weapon stripped so bodies are scenery and clues, not loot.
/obj/effect/landmark/imprint_crew_corpse
	name = "imprint crew corpse"
	icon_state = "x"
	var/equip_path = /datum/equipment_preset/corpse/bluecollar
	/// Their name on the badge. Random if unset.
	var/corpse_name
	/// Their job on the badge.
	var/corpse_job = "Kessler Deep Staff"
	/// Extra examine text: how they died, what they were holding.
	var/death_note

/obj/effect/landmark/imprint_crew_corpse/Initialize(mapload, ...)
	. = ..()
	GLOB.imprint_crew_corpse_spots += src

/obj/effect/landmark/imprint_crew_corpse/Destroy()
	GLOB.imprint_crew_corpse_spots -= src
	return ..()

/obj/effect/landmark/imprint_crew_corpse/proc/spawn_corpse()
	var/mob/living/carbon/human/body = new(get_turf(src))
	body.create_hud()
	arm_equipment(body, equip_path, TRUE, FALSE)
	imprint_strip_for_scarcity(body)
	if(corpse_name)
		body.change_real_name(body, corpse_name)
	var/obj/item/card/id/badge = body.wear_id
	if(istype(badge))
		badge.registered_name = body.real_name
		badge.assignment = corpse_job
		badge.name = "[body.real_name]'s Kessler Deep badge ([corpse_job])"
	body.dir = dir
	if(death_note)
		body.AddComponent(/datum/component/imprint_examine_note, death_note)
	return body

/// Removes everything from a body that would give a player storage, a radio, light, a weapon or a tool. Used on
/// crew corpses and Working Joes.
/proc/imprint_strip_for_scarcity(mob/living/carbon/human/body)
	for(var/obj/item/equipped as anything in body.get_equipped_items() + list(body.l_store, body.r_store, body.s_store, body.l_hand, body.r_hand))
		if(!equipped)
			continue
		if(istype(equipped, /obj/item/storage) || istype(equipped, /obj/item/device) || istype(equipped, /obj/item/weapon) \
			|| istype(equipped, /obj/item/ammo_magazine) || istype(equipped, /obj/item/clothing/suit/storage) || istype(equipped, /obj/item/tool) \
			|| istype(equipped, /obj/item/maintenance_jack))
			qdel(equipped)
	var/obj/item/clothing/under/uniform = body.w_uniform
	if(istype(uniform))
		for(var/obj/item/clothing/accessory/accessory as anything in uniform.accessories)
			if(istype(accessory, /obj/item/clothing/accessory/storage))
				uniform.remove_accessory(body, accessory)
				qdel(accessory)
	body.regenerate_icons()

/// Adds a line to a mob's examine text.
/datum/component/imprint_examine_note
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/note

/datum/component/imprint_examine_note/Initialize(note)
	if(!ismob(parent))
		return COMPONENT_INCOMPATIBLE
	src.note = note
	RegisterSignal(parent, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))

/datum/component/imprint_examine_note/proc/on_examine(datum/source, mob/user, list/examine_text)
	SIGNAL_HANDLER
	examine_text += SPAN_NOTICE(note)

// ---------------------------------------------------------------------------
// Shortcuts

/// A maintenance hatch bolted on one side. It only unbolts from the side named by bolt_dir (the direction from the
/// hatch to the bolt). Shortcuts are bolted at the far end, so they can be opened on the way back, never used to
/// skip a lock.
/obj/structure/machinery/door/airlock/almayer/maint/colony/imprint_shortcut
	name = "bolted hatch"
	desc = "A heavy maintenance hatch, bolted shut."
	locked = TRUE
	req_access = list()
	req_one_access = list()
	var/bolt_dir = NORTH

/obj/structure/machinery/door/airlock/almayer/maint/colony/imprint_shortcut/get_examine_text(mob/user)
	. = ..()
	if(locked)
		. += SPAN_NOTICE(bolt_side(user) ? "A big sliding bolt holds it shut. It is on your side." : "It is bolted from the other side. You can hear the bolt rattle when you push.")

/obj/structure/machinery/door/airlock/almayer/maint/colony/imprint_shortcut/proc/bolt_side(mob/user)
	return get_dir(src, user) & bolt_dir

/obj/structure/machinery/door/airlock/almayer/maint/colony/imprint_shortcut/attack_hand(mob/user)
	if(!locked)
		return ..()
	if(!bolt_side(user))
		playsound(src, 'sound/effects/metalhit.ogg', 25, TRUE)
		to_chat(user, SPAN_WARNING("The hatch is bolted from the other side. It rattles, but it will not open from here."))
		return
	user.visible_message(SPAN_NOTICE("[user] starts working the bolt on [src]."), SPAN_NOTICE("You start working the stiff bolt back."))
	if(!do_after(user, 2 SECONDS, INTERRUPT_ALL, BUSY_ICON_GENERIC, src))
		return
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	to_chat(user, SPAN_NOTICE("The bolt slides back with a bang. The shortcut is open, both ways, for good."))
	unlock(TRUE)
	INVOKE_ASYNC(src, PROC_REF(open), TRUE)
