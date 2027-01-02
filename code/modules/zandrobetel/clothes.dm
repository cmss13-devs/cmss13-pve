/obj/item/clothing/mask/rebreather/scarf/keffiyeh
	name = "keffiyeh"
	desc = "A traditional headscarf worn for protection from the elements and to conceal the face. Typically made of cotton, it can provide shade from the sun, guard against dust, and serve as camouflage in arid environments. Often worn by soldiers and civilians alike in desert and hostile regions, the keffiyeh has become a symbol of cultural identity and resilience."
	icon_state = "keffiyeh"
	item_state = "keffiyeh"
	original_state = "keffiyeh"
	icon = 'code/modules/zandrobetel/icons/masks.dmi'
	item_icons = list(
		WEAR_FACE = 'code/modules/zandrobetel/icons/mask_mob.dmi'
	)
	flags_inventory = COVERMOUTH|ALLOWREBREATH|ALLOWCPR
	flags_inv_hide = HIDEFACE|HIDEALLHAIR|HIDEEARS
	flags_cold_protection = BODY_FLAG_HEAD
	min_cold_protection_temperature = ICE_PLANET_MIN_COLD_PROT
	pulled = FALSE
	actions_types = list(/datum/action/item_action/toggle)

/obj/item/clothing/mask/rebreather/scarf/keffiyeh/ui_action_click()
	pull_keffiyeh_down()

/obj/item/clothing/mask/rebreather/scarf/keffiyeh/verb/pull_keffiyeh_down()
	set name = "Pull Up/Down"
	set category = "Object"
	set src in usr
	if(usr.stat == DEAD)
		return

	pulled = !pulled
	if(pulled)
		to_chat(usr, SPAN_NOTICE("You pull \the [src] down."))
		icon_state += "_down"
		flags_inv_hide = HIDEFACE|HIDELOWHAIR
	else
		to_chat(usr, SPAN_NOTICE("You pull \the [src] up."))
		icon_state = original_state
		flags_inv_hide = HIDEFACE|HIDEALLHAIR|HIDEEARS
	if(ishuman(loc))
		var/mob/living/carbon/human/H = loc
		if(H.wear_mask == src)
			H.update_hair()

	update_clothing_icon(src)

/obj/item/clothing/mask/rebreather/scarf/keffiyeh/white
	icon_state = "keffiyeh_white"
	item_state = "keffiyeh_white"
	original_state = "keffiyeh_white"

/obj/item/clothing/suit/marine/faction/UPP/light/with_jacket
	desc = "Vintage UPP armor system Vadasz. Provides basic ballistic/shrapnel protection for armor crew or rear echelon forces with wraparound soft armor and ceramic composite chestplate. Lightweight, but lacking protection class and coverage. Still issued to the Territorial Guard and People's Armed Police tactical teams, and utilized by some spetznaz. This one has a windbreaker over it."
	icon_state = "upp_armor_light_warm"
	item_state = "upp_armor_light_warm"
	icon = 'code/modules/zandrobetel/icons/suits.dmi'
	item_icons = list(
		WEAR_JACKET = 'code/modules/zandrobetel/icons/suit_mob.dmi'
	)

/obj/item/clothing/suit/marine/faction/UPP/light/with_jacket/Initialize()
	. = ..()
	var/color = pick("green", "brown", "gray")
	icon_state = "upp_armor_light_warm_[color]"
	item_state = "upp_armor_light_warm_[color]"
	if(ishuman(loc))
		var/mob/living/carbon/human/wearer = loc
		wearer.update_inv_wear_suit()

/obj/item/clothing/head/helmet/marine/veteran/canc/blue
	icon = 'code/modules/zandrobetel/icons/hats.dmi'
	item_icons = list(
		WEAR_HEAD = 'code/modules/zandrobetel/icons/hat_mob.dmi'
	)

/obj/item/clothing/suit/marine/faction/UPP/CANC/blue
	icon = 'code/modules/zandrobetel/icons/suits.dmi'
	item_icons = list(
		WEAR_JACKET = 'code/modules/zandrobetel/icons/suit_mob.dmi'
	)

/obj/item/clothing/under/marine/veteran/canc/blue
	icon = 'code/modules/zandrobetel/icons/uniforms.dmi'
	item_icons = list(
		WEAR_BODY = 'code/modules/zandrobetel/icons/uniform_mob.dmi'
	)

/obj/item/clothing/mask/balaclava/threehole/white
	name = "white three-hole balaclava"
	desc = "This one is white and is certainly used by professional arctic troopers. Who else would wear a white 'clava?"
	icon_state = "balaclava_threehole_white"
	item_state = "balaclava_threehole_white"

/obj/item/clothing/mask/rebreather/scarf/white
	name = "White Balaclava"
	icon_state = "balaclava_white"
	item_state = "balaclava_white"
	original_state = "balaclava_white"