// Equipment presets for each role, and the starting items that only exist for this operation.

/datum/equipment_preset/imprint
	name = "Imprint (base)"
	flags = IMPRINT_PRESET_EXTRA
	faction = FACTION_IMPRINT
	skills = /datum/skills/civilian
	languages = list(LANGUAGE_ENGLISH)
	idtype = /obj/item/card/id/lanyard
	assignment = "Kessler Deep Staff"
	rank = JOB_IMPRINT
	// Every crew badge opens the station's ordinary doors. The op's real locks (keycard, keypads, the unpowered
	// habitation door) ignore access entirely.
	access = list(ACCESS_CIVILIAN_PUBLIC, ACCESS_CIVILIAN_MEDBAY, ACCESS_CIVILIAN_RESEARCH, ACCESS_CIVILIAN_ENGINEERING,
		ACCESS_CIVILIAN_LOGISTICS, ACCESS_CIVILIAN_BRIG, ACCESS_CIVILIAN_COMMAND)
	paygrades = list(PAY_SHORT_CIV = JOB_PLAYTIME_TIER_0)
	always_minimap_visible = FALSE

/// The ??? job's preset. Round start equips it directly (RoleAuthority.equip_role skips job.equip_job), so the role
/// is dealt here: the base preset hands over to the dealt role's preset and registers the player.
/datum/equipment_preset/imprint/load_preset(mob/living/carbon/human/new_human, randomise = FALSE, count_participant = FALSE, client/mob_client, show_job_gear = TRUE, late_join)
	if(type != /datum/equipment_preset/imprint || !new_human.mind)
		return ..()
	var/datum/imprint_role/role = GLOB.imprint.deal_role()
	if(!role)
		message_admins("Imprint: [key_name_admin(new_human)] joined but every role is taken. Giving them the base preset.")
		return ..()
	arm_equipment(new_human, role.preset, randomise, count_participant, mob_client, show_job_gear, late_join)
	GLOB.imprint.register_player(new_human, role)

/datum/equipment_preset/imprint/load_race(mob/living/carbon/human/new_human, client/mob_client)
	new_human.set_species(SPECIES_IMPRINT)

/datum/equipment_preset/imprint/load_id(mob/living/carbon/human/new_human, client/mob_client)
	. = ..()
	var/obj/item/card/id/badge = new_human.wear_id
	if(!istype(badge))
		return
	badge.name = "[new_human.real_name]'s Kessler Deep badge"
	badge.desc = "A Seegson staff lanyard. The photo is yours. On the back, in small print under the barcode: <i>PRINT LOT B-07</i>."

// No personal loadout items: what you wake up with is all you have.
/datum/equipment_preset/imprint/do_vanity(mob/living/carbon/human/new_human, client/mob_client)
	return

/datum/equipment_preset/imprint/load_gear(mob/living/carbon/human/new_human, client/mob_client)
	new_human.equip_to_slot_or_del(new /obj/item/clothing/under/colonist/boilersuit/imprint(new_human), WEAR_BODY)
	new_human.equip_to_slot_or_del(new /obj/item/clothing/shoes/white(new_human), WEAR_FEET)
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/imprint(new_human), WEAR_WAIST)
	load_role_gear(new_human)

/// Role-specific items. Overridden by each role preset.
/datum/equipment_preset/imprint/proc/load_role_gear(mob/living/carbon/human/new_human)
	return

/datum/equipment_preset/imprint/administrator
	name = "Imprint - Station Administrator"
	flags = IMPRINT_PRESET_EXTRA
	assignment = "Station Administrator"

/datum/equipment_preset/imprint/administrator/load_role_gear(mob/living/carbon/human/new_human)
	new_human.equip_to_slot_or_del(new /obj/item/imprint_keycard(new_human), WEAR_L_STORE)

/datum/equipment_preset/imprint/medic
	name = "Imprint - Field Medic"
	flags = IMPRINT_PRESET_EXTRA
	assignment = "Field Medic"

/datum/equipment_preset/imprint/medic/load_role_gear(mob/living/carbon/human/new_human)
	new_human.equip_to_slot_or_del(new /obj/item/imprint_repair_kit(new_human), WEAR_L_STORE)
	new_human.equip_to_slot_or_del(new /obj/item/storage/imprint_stabiliser_case(new_human), WEAR_R_STORE)

/datum/equipment_preset/imprint/tech
	name = "Imprint - Maintenance Technician"
	flags = IMPRINT_PRESET_EXTRA
	assignment = "Maintenance Technician"

/datum/equipment_preset/imprint/tech/load_role_gear(mob/living/carbon/human/new_human)
	new_human.equip_to_slot_or_del(new /obj/item/tool/weldingtool(new_human), WEAR_L_STORE)
	new_human.equip_to_slot_or_del(new /obj/item/tool/wrench(new_human), WEAR_R_STORE)

/datum/equipment_preset/imprint/security
	name = "Imprint - Security Officer"
	flags = IMPRINT_PRESET_EXTRA
	assignment = "Security Officer"

/datum/equipment_preset/imprint/security/load_role_gear(mob/living/carbon/human/new_human)
	new_human.equip_to_slot_or_del(new /obj/item/weapon/gun/revolver/small(new_human), WEAR_L_STORE)

/datum/equipment_preset/imprint/comms
	name = "Imprint - Communications Operator"
	flags = IMPRINT_PRESET_EXTRA
	assignment = "Communications Operator"

/datum/equipment_preset/imprint/comms/load_gear(mob/living/carbon/human/new_human, client/mob_client)
	new_human.equip_to_slot_or_del(new /obj/item/clothing/under/colonist/boilersuit/imprint(new_human), WEAR_BODY)
	new_human.equip_to_slot_or_del(new /obj/item/clothing/shoes/white(new_human), WEAR_FEET)
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/imprint/receiver(new_human), WEAR_WAIST)

/datum/equipment_preset/imprint/geologist
	name = "Imprint - Xenogeologist"
	flags = IMPRINT_PRESET_EXTRA
	assignment = "Xenogeologist"

/datum/equipment_preset/imprint/geologist/load_role_gear(mob/living/carbon/human/new_human)
	new_human.equip_to_slot_or_del(new /obj/item/imprint_core_sample(new_human), WEAR_L_STORE)

/datum/equipment_preset/imprint/quartermaster
	name = "Imprint - Quartermaster"
	flags = IMPRINT_PRESET_EXTRA
	assignment = "Quartermaster"

/datum/equipment_preset/imprint/quartermaster/load_role_gear(mob/living/carbon/human/new_human)
	new_human.equip_to_slot_or_del(new /obj/item/tool/kitchen/knife(new_human), WEAR_L_STORE)

// ---------------------------------------------------------------------------
// Starting items

/obj/item/clothing/under/colonist/boilersuit/imprint
	name = "cradle-issue jumpsuit"
	desc = "A plain work jumpsuit, still faintly damp. The size tag inside the collar reads <i>B-07</i>."

/// The medic's repair kit. Synthetic bodies are repaired, not treated: each use patches brute and burn damage.
/obj/item/imprint_repair_kit
	name = "field medkit"
	desc = "A field medkit. Most of what was in it is gone. What is left is sealant, wire, and a small soldering iron, which is strange for a medkit."
	icon = 'icons/obj/items/storage/medical.dmi'
	icon_state = "firstaid"
	w_class = SIZE_SMALL
	var/uses = 3
	var/heal_amount = 30

/obj/item/imprint_repair_kit/get_examine_text(mob/user)
	. = ..()
	. += SPAN_NOTICE("It has enough left for [uses] more use\s.")

/obj/item/imprint_repair_kit/attack(mob/living/carbon/human/target, mob/living/user)
	if(!istype(target))
		return ..()
	if(uses <= 0)
		to_chat(user, SPAN_WARNING("[src] is empty."))
		return TRUE
	user.visible_message(SPAN_NOTICE("[user] starts working on [target == user ? "[user.p_them()]self" : target] with [src]."), \
		SPAN_NOTICE("You start working on [target == user ? "yourself" : target] with [src]."))
	if(!do_after(user, 5 SECONDS, INTERRUPT_ALL, BUSY_ICON_FRIENDLY, target, INTERRUPT_MOVED, BUSY_ICON_MEDICAL))
		return TRUE
	if(uses <= 0)
		return TRUE
	uses--
	target.heal_overall_damage(heal_amount, heal_amount, TRUE)
	target.updatehealth()
	user.visible_message(SPAN_NOTICE("[user] finishes patching [target]."), SPAN_NOTICE("You finish. The wounds close with a smell like hot plastic."))
	return TRUE

/obj/item/imprint_core_sample
	name = "ice core sample"
	desc = "A sealed cylinder of ice, labelled in your own handwriting: <i>BORE 4 - 2,041 m</i>. It is warm to the touch. It should not be."
	icon = 'icons/obj/items/chemistry.dmi'
	icon_state = "beakerlarge"
	w_class = SIZE_SMALL
