/obj/item/device/actual_pdt_locator
	name = "PDT-locator"
	icon = 'icons/obj/items/experimental_tools.dmi'
	icon_state = "crew_monitor"
	flags_equip_slot = SLOT_WAIST
	w_class = SIZE_SMALL
	var/datum/radar/pdt_tracker/radar

/obj/item/device/actual_pdt_locator/attack_self(mob/user)
	..()
	radar.tgui_interact(user)

/obj/item/device/actual_pdt_locator/Initialize(mapload, obj/item/clothing/accessory/wrist/pdt_bracelet/bracelet)
	. = ..()
	radar = new /datum/radar/pdt_tracker(src)

/obj/item/device/actual_pdt_locator/Destroy()
	QDEL_NULL(radar)
	. = ..()

/datum/radar/pdt_tracker
	var/obj/item/device/actual_pdt_locator/typed_holder

/datum/radar/pdt_tracker/New(atom/holder)
	. = ..()
	typed_holder = holder

/datum/radar/pdt_tracker/scan()
	. = ..()
	objects = list()
	for(var/obj/item/implant/pdt/implant in global.pdt_implants_list)
		if(!implant)
			return
		objects += list(list(
			ref = REF(implant),
			name = implant.name,
		))

/datum/radar/pdt_tracker/find_atom()
	return locate(selected) in global.pdt_implants_list

/obj/item/implant/pdt
	name = "personal-data transmitter implant"
	desc = "Transmits data, duh."
	w_class = SIZE_TINY

var/global/pdt_implants_list = list()
/obj/item/implant/pdt/get_data()
	var/dat = {"
<b>Implant Specifications:</b><BR>
<b>Name:</b> Weyland-Yutani Employee Management Implant<BR>
<b>Life:</b> Ten years.<BR>
<b>Important Notes:</b> Personnel injected are marked as WY employee and are subject to WY overwatch.<BR>
<HR>
<b>Implant Details:</b><BR>
<b>Function:</b> Marks the host as WY employee and allow special monitoring functions.<BR>
<b>Integrity:</b> Implant will last approximately ten years."}
	return dat

/obj/item/implant/pdt/implanted(mob/M)
	global.pdt_implants_list += src
	name = "[M.real_name]'s personal data transmitter"
	return 1

/obj/item/implanter/pdt
	name = "PDT-implanter"

/obj/item/implanter/pdt/Initialize(mapload, ...)
	. = ..()
	imp = new /obj/item/implant/pdt( src )
	update()

/obj/item/tool/implant_extractor
	name = "Weyland-Yutani implant extractor"
	desc = "A nifty combination tool, consisting of scalpels, drills, tweezers and a vacuum pump all designed to extract unwanted implants, and not always voluntarily."
	icon = 'icons/obj/items/surgery_tools.dmi'
	icon_state = "predator_drill"

/obj/item/tool/implant_extractor/attack(mob/living/carbon/human/target, mob/living/carbon/human/user)
	if(!ishuman_strict(target))
		return ..()

	if(ishuman(user))
		if(user.stat || user.blinded || user.body_position == LYING_DOWN)
			return
	if(user.action_busy)
		return
	if(do_after(user, 30, INTERRUPT_ALL, BUSY_ICON_HOSTILE, target, INTERRUPT_MOVED, BUSY_ICON_HOSTILE))
		var/obj/limb/limb = target.get_limb(user.zone_selected)
		if(!limb)
			return
		if(!length(limb.implants))
			to_chat(user, SPAN_WARNING("No implants detected."))
			playsound(get_turf(target), 'sound/machines/buzz-sigh.ogg', 40, 1)
			return
		to_chat(user, SPAN_NOTICE("Implants detected. Incising..."))
		user.visible_message(SPAN_WARNING("[user] begins making an incision on [target]'s [user.zone_selected]!"))
		playsound(get_turf(target), 'sound/surgery/scalpel2.ogg', 80, 1)
		if(do_after(user, 30, INTERRUPT_ALL, BUSY_ICON_HOSTILE, target, INTERRUPT_MOVED, BUSY_ICON_HOSTILE))
			target.incision_depths[user.zone_selected] = SURGERY_DEPTH_SHALLOW
			user.add_blood(target.get_blood_color(), BLOOD_HANDS)
			to_chat(user, SPAN_NOTICE("Incision complete. Drilling..."))
			user.visible_message(SPAN_WARNING("[user] begins drilling into [target]'s [user.zone_selected]! Gnarly."))
			playsound(get_turf(target), 'sound/surgery/saw.ogg', 40, 1)
			if(do_after(user, 40, INTERRUPT_ALL, BUSY_ICON_HOSTILE, target, INTERRUPT_MOVED, BUSY_ICON_HOSTILE))
				user.add_blood(target.get_blood_color(), BLOOD_HANDS)
				to_chat(user, SPAN_NOTICE("Drilling complete. Extracting..."))
				user.visible_message(SPAN_WARNING("[user] begins scooping an implant out of [target]'s [user.zone_selected]!"))
				playsound(get_turf(target), 'sound/surgery/organ1.ogg', 40, 1)
				if(do_after(user, 20, INTERRUPT_ALL, BUSY_ICON_HOSTILE, target, INTERRUPT_MOVED, BUSY_ICON_HOSTILE))
					var/obj/item/removed = pick(limb.implants)
					limb.implants -= removed
					removed.forceMove(get_turf(target))
					user.put_in_hands(removed)
					removed.blood_color = target.get_blood_color()
					user.visible_message(SPAN_WARNING("[user] scoops out an implant out of [target]'s [user.zone_selected]!"))
					to_chat(user, SPAN_NOTICE("Extraction complete. Have a WY day!"))
					playsound(get_turf(target), 'sound/machines/ping.ogg', 40, 1)