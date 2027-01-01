// Actul Structure

/obj/structure/machinery/nuclearbomb/tadm
	name = "\improper Tactical Atomic Demolition Munition"
	desc = "Commonly referred to as a 'nuclear landmine' and colloquially as 'Heinz' for its cylindrical shape. The Mk-214 TADM is designed for discrete deployment in an area of operations to completely clear a several-mile radius around the blast point."
	icon = 'modular_pve/icons/obj/items/marine-items.dmi'
	icon_state = "tadm"
	pixel_x = 0
	var/source_type = /obj/item/tadm

/obj/structure/machinery/nuclearbomb/tadm/attackby(obj/item/item, mob/user)
	if(HAS_TRAIT(item, TRAIT_TOOL_MULTITOOL))
		if(user.action_busy)
			return
		if(!skillcheck(user, SKILL_ENGINEER, SKILL_ENGINEER_NOVICE))
			to_chat(user, SPAN_WARNING("You do not know how to pack up [src] using a security tuner..."))
			return
		user.visible_message(SPAN_NOTICE("[user] starts packing up [src]."), \
			SPAN_NOTICE("You begin packing up [src]..."))
		playsound(loc, 'sound/items/Crowbar.ogg', 25, 1)
		if(do_after(user, 5 SECONDS, INTERRUPT_NO_NEEDHAND, BUSY_ICON_FRIENDLY, src))
			collapse(usr)
		else
			to_chat(user, SPAN_WARNING("You stop packing up [src]."))
	return ..()

/obj/structure/machinery/nuclearbomb/tadm/proc/collapse(mob/living/carbon/human/user)
	var/obj/item/tadm = new source_type(loc)
	if(istype(user))
		user.visible_message(SPAN_NOTICE("[user] packs up [src]."),
			SPAN_NOTICE("You pack up [src]."))
		user.put_in_active_hand(tadm)
	qdel(src)

// ADM in hands
/obj/item/tadm
	name = "Mk-214 Tactical Atomic Demolition Munition"
	desc = "A packed-up TADM awaiting deployment to bring some serious pain. Includes the console and arming keys for the warhead."
	w_class = SIZE_LARGE
	unacidable = TRUE
	flags_equip_slot = SLOT_BACK
	flags_item = SMARTGUNNER_BACKPACK_OVERRIDE
	icon_state = "tadmpacked"
	item_state = "tadmpacked"
	icon = 'modular_pve/icons/obj/items/marine-items.dmi'
	item_icons = list(
		WEAR_BACK = 'modular_pve/icons/mobs/human/onmob/back.dmi'
	)

/obj/item/tadm/attack_self(mob/user)
	. = ..()

	if(SSinterior.in_interior(user))
		to_chat(usr, SPAN_WARNING("It's too cramped in here to deploy \a [src]."))
		return
	var/turf/Tile = get_step(user, user.dir)
	var/blocked = FALSE
	for(var/obj/Obj in Tile)
		if(Obj.density)
			blocked = TRUE
			break
	for(var/mob/Mob in Tile)
		blocked = TRUE
		break
	if(istype(Tile, /turf/open))
		var/turf/open/floor = Tile
		if(!floor.allow_construction)
			to_chat(user, SPAN_WARNING("You cannot deploy \a [src] here, find a more secure surface!"))
			return FALSE
	else
		blocked = TRUE
	if(blocked)
		to_chat(usr, SPAN_WARNING("You need a clear, open area to deploy \a [src], something is blocking the way in front of you!"))
		return

	if(usr.action_busy)
		return
	user.visible_message(SPAN_NOTICE("[user] begins deploying [src]."),
			SPAN_NOTICE("You begin deploying [src]."))
	playsound(loc, list('sound/handling/armorequip_1.ogg', 'sound/handling/armorequip_2.ogg'), 25, 1)
	if(!do_after(user, 5 SECONDS, INTERRUPT_ALL|BEHAVIOR_IMMOBILE, BUSY_ICON_BUILD))
		to_chat(user, SPAN_WARNING("You were interrupted."))
		return
	user.visible_message(SPAN_NOTICE("[user] has finished deploying [src]."),
			SPAN_NOTICE("You finish deploying [src]."))

	var/obj/structure/machinery/nuclearbomb/tadm/planted = new(Tile)
	planted.update_icon()
	qdel(src)
