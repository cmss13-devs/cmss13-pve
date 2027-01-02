/datum/equipment_preset/generic_rebel
	name = "Generic Rebel"
	languages = list(LANGUAGE_ENGLISH)
	flags = EQUIPMENT_PRESET_EXTRA
	faction = FACTION_UA_REBEL
	faction_group = FACTION_LIST_UA_REBEL
	skills = /datum/skills/trooper
	paygrades = list(PAY_SHORT_REB = JOB_PLAYTIME_TIER_0)
	origin_override = ORIGIN_CIVILIAN

/datum/equipment_preset/generic_rebel/New()
	. = ..()
	access = get_access(ACCESS_LIST_CLF_BASE)

/datum/equipment_preset/generic_rebel/proc/add_map_camo_stuff(mob/living/carbon/human/new_human)
	var/balaclava_mode
	switch(SSmapping.configs[GROUND_MAP].camouflage_type)
		if("classic")
			if(prob(50))
				balaclava_mode = pick(/obj/item/clothing/mask/balaclava/threehole, /obj/item/clothing/mask/rebreather/scarf, /obj/item/clothing/mask/rebreather/scarf/tan)
				new_human.equip_to_slot_or_del(new balaclava_mode, WEAR_FACE)
		if("desert")
			balaclava_mode = pick(/obj/item/clothing/mask/rebreather/scarf/keffiyeh, /obj/item/clothing/mask/rebreather/scarf/keffiyeh/white, /obj/item/clothing/mask/rebreather/scarf/tacticalmask/tan, /obj/item/clothing/mask/rebreather/scarf/tacticalmask/green)
			new_human.equip_to_slot_or_del(new balaclava_mode, WEAR_FACE)
		if("snow")
			balaclava_mode = pick(/obj/item/clothing/mask/balaclava/threehole, /obj/item/clothing/mask/rebreather/scarf, /obj/item/clothing/mask/rebreather/scarf/tan)
			var/random_gloves = pick(/obj/item/clothing/gloves/marine, /obj/item/clothing/gloves/marine/brown, /obj/item/clothing/gloves/marine/brown/fingerless, /obj/item/clothing/gloves/marine/fingerless)
			new_human.equip_to_slot_or_del(new balaclava_mode, WEAR_FACE)
			new_human.equip_to_slot_or_del(new random_gloves, WEAR_HANDS)
			new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/light/with_jacket(new_human), WEAR_JACKET)
		else
			if(prob(50))
				balaclava_mode = pick(/obj/item/clothing/mask/balaclava/threehole, /obj/item/clothing/mask/rebreather/scarf, /obj/item/clothing/mask/rebreather/scarf/tan)
				new_human.equip_to_slot_or_del(new balaclava_mode, WEAR_FACE)

/datum/equipment_preset/generic_rebel/soldier
	name = "Generic Rebel, Soldier"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/soldier/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back
	add_generic_rebel_uniform(new_human)
	add_random_satchel(new_human)
	//face
	add_map_camo_stuff(new_human)
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	//head
	if(prob(80))
		new_human.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/marine/veteran/UPP/old(new_human), WEAR_HEAD)
		if(prob(40))
			add_helmet_accessory(new_human)
			if(prob(40))
				add_helmet_accessory(new_human)
	//uniform
	//jacket
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/light(new_human), WEAR_JACKET)
	add_generic_misc_gear(new_human)
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets

	add_generic_rebel_gun(new_human)

/datum/equipment_preset/generic_rebel/machinegunner
	name = "Generic Rebel, Machinegunner"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/machinegunner/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back
	add_generic_rebel_uniform(new_human)
	add_random_satchel(new_human)
	//face
	add_map_camo_stuff(new_human)
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	//head
	if(prob(80))
		new_human.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/marine/veteran/UPP/old(new_human), WEAR_HEAD)
		if(prob(40))
			add_helmet_accessory(new_human)
			if(prob(40))
				add_helmet_accessory(new_human)
	//uniform
	//jacket
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/standard(new_human), WEAR_JACKET)
	add_generic_misc_gear(new_human)
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets
	new_human.equip_to_slot_or_del(new /obj/item/weapon/gun/rifle/mar40/lmg, WEAR_J_STORE)
	if(prob(75))
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine(new_human), WEAR_WAIST)
	else
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine/upp(new_human), WEAR_WAIST)
	for(var/i in 0 to 5)
		new_human.equip_to_slot_or_del(new /obj/item/ammo_magazine/rifle/mar40/lmg(new_human), WEAR_IN_BELT)

/datum/equipment_preset/generic_rebel/shotgunner
	name = "Generic Rebel, Shotgunner"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/shotgunner/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back
	add_random_satchel(new_human)
	//face
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	add_map_camo_stuff(new_human)
	//head
	new_human.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/marine/veteran/UPP/old(new_human), WEAR_HEAD)
	if(prob(40))
		add_helmet_accessory(new_human)
		if(prob(40))
			add_helmet_accessory(new_human)
	//uniform
	add_generic_rebel_uniform(new_human)
	//jacket
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/standard(new_human), WEAR_JACKET)
	add_generic_misc_gear(new_human)
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets

	var/shotgun = pick(/obj/item/weapon/gun/shotgun/double/sawn, /obj/item/weapon/gun/shotgun/pump/dual_tube/cmb, /obj/item/weapon/gun/shotgun/pump/stock)
	new_human.equip_to_slot_or_del(new shotgun, WEAR_J_STORE)
	if(prob(75))
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine(new_human), WEAR_WAIST)
	else
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine/upp(new_human), WEAR_WAIST)
	for(var/i in 0 to 5)
		new_human.equip_to_slot_or_del(new /obj/item/ammo_magazine/handful/shotgun/buckshot(new_human), WEAR_IN_BELT)

/datum/equipment_preset/generic_rebel/marksman
	name = "Generic Rebel, Marksman"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/marksman/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back
	add_random_satchel(new_human)
	//face
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	add_map_camo_stuff(new_human)
	//head
	if(prob(80))
		var/cool_hat = pick(/obj/item/clothing/head/cmcap/boonie, /obj/item/clothing/head/cmcap, /obj/item/clothing/head/headband, /obj/item/clothing/head/cmcap/flap)
		new_human.equip_to_slot_or_del(new cool_hat(new_human), WEAR_HEAD)

	//uniform
	add_generic_rebel_uniform(new_human)
	//jacket
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/light(new_human), WEAR_JACKET)
	add_generic_misc_gear(new_human)
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets

	new_human.equip_to_slot_or_del(new /obj/item/weapon/gun/rifle/l42a/abr40, WEAR_J_STORE)
	if(prob(75))
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine(new_human), WEAR_WAIST)
	else
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine/upp(new_human), WEAR_WAIST)
	for(var/i in 0 to 5)
		new_human.equip_to_slot_or_del(new /obj/item/ammo_magazine/rifle/l42a/abr40(new_human), WEAR_IN_BELT)

/datum/equipment_preset/generic_rebel/rocketeer
	name = "Generic Rebel, Rocket Launcher (High Explosive)"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/rocketeer/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back

	//face
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	add_map_camo_stuff(new_human)
	//head
	new_human.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/marine/veteran/UPP/old(new_human), WEAR_HEAD)
	if(prob(40))
		add_helmet_accessory(new_human)
		if(prob(40))
			add_helmet_accessory(new_human)
	//uniform
	add_generic_rebel_uniform(new_human)
	//jacket
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/light(new_human), WEAR_JACKET)
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets

	new_human.equip_to_slot_or_del(new /obj/item/weapon/gun/launcher/rocket/upp/frag, WEAR_BACK)
	new_human.equip_to_slot_or_del(new /obj/item/storage/backpack/general_belt(new_human), WEAR_WAIST)
	for(var/i in 0 to 2)
		new_human.equip_to_slot_or_del(new /obj/item/ammo_magazine/rocket/upp/frag(new_human), WEAR_IN_BELT)

	add_generic_misc_gear(new_human)
	add_generic_rebel_gun(new_human)

/datum/equipment_preset/generic_rebel/rocketeer/at
	name = "Generic Rebel, Rocket Launcher (Anti-Tank)"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/rocketeer/at/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back

	//face
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	add_map_camo_stuff(new_human)
	//head
	new_human.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/marine/veteran/UPP/old(new_human), WEAR_HEAD)
	if(prob(40))
		add_helmet_accessory(new_human)
		if(prob(40))
			add_helmet_accessory(new_human)
	//uniform
	add_generic_rebel_uniform(new_human)
	//jacket
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/standard(new_human), WEAR_JACKET)
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets

	new_human.equip_to_slot_or_del(new /obj/item/weapon/gun/launcher/rocket/upp, WEAR_BACK)
	new_human.equip_to_slot_or_del(new /obj/item/storage/backpack/general_belt(new_human), WEAR_WAIST)
	for(var/i in 0 to 2)
		new_human.equip_to_slot_or_del(new /obj/item/ammo_magazine/rocket/upp/at(new_human), WEAR_IN_BELT)
	add_generic_misc_gear(new_human)
	add_generic_rebel_gun(new_human)


/datum/equipment_preset/generic_rebel/medic
	name = "Generic Rebel, Medic"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/medic/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back

	//face
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	add_map_camo_stuff(new_human)
	//head
	new_human.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/construction(new_human), WEAR_HEAD)
	//uniform
	add_generic_rebel_uniform(new_human)
	//jacket
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/light(new_human), WEAR_JACKET)
	new_human.equip_to_slot_or_del(new /obj/item/reagent_container/food/drinks/flask/canteen(new_human), WEAR_R_STORE)
	add_generic_misc_gear(new_human)
	add_random_satchel(new_human)
	new_human.equip_to_slot_or_del(new /obj/item/storage/belt/medical/full/rebel(new_human), WEAR_WAIST)
	var/obj/item/clothing/accessory/armband/med/armband = new(new_human)
	var/obj/item/clothing/suit/marine/suit = new_human.wear_suit
	suit.attach_accessory(new_human, armband, TRUE)
	add_generic_rebel_gun(new_human)

/datum/equipment_preset/generic_rebel/medic/unarmed
	name = "Generic Rebel, Medic (Unarmed)"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/medic/unarmed/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back

	//face
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	add_map_camo_stuff(new_human)
	//head
	new_human.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/construction(new_human), WEAR_HEAD)
	//uniform
	add_generic_rebel_uniform(new_human)
	//jacket
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets
	new_human.equip_to_slot_or_del(new /obj/item/reagent_container/food/drinks/flask/canteen(new_human), WEAR_R_STORE)
	add_generic_misc_gear(new_human)
	add_random_satchel(new_human)
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/light(new_human), WEAR_JACKET)
	new_human.equip_to_slot_or_del(new /obj/item/storage/belt/medical/full/rebel(new_human), WEAR_WAIST)
	var/obj/item/clothing/accessory/armband/med/armband = new(new_human)
	var/obj/item/clothing/suit/marine/suit = new_human.wear_suit
	suit.attach_accessory(new_human, armband, TRUE)

/datum/equipment_preset/generic_rebel/sl
	name = "Generic Rebel, Squad Leader"
	flags = EQUIPMENT_PRESET_EXTRA

/datum/equipment_preset/generic_rebel/sl/load_gear(mob/living/carbon/human/new_human)
	new_human.undershirt = "undershirt"
	//back
	add_generic_rebel_uniform(new_human)
	add_random_satchel(new_human)
	//face
	add_map_camo_stuff(new_human)
	new_human.equip_to_slot_or_del(new /obj/item/device/radio/headset/distress/rebel_ua(new_human), WEAR_L_EAR)
	//head
	if(prob(80))
		new_human.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/marine/veteran/UPP/old(new_human), WEAR_HEAD)
		if(prob(40))
			add_helmet_accessory(new_human)
			if(prob(40))
				add_helmet_accessory(new_human)
	//uniform
	//jacket
	new_human.equip_to_slot_or_del(new /obj/item/clothing/suit/marine/faction/UPP/standard(new_human), WEAR_JACKET)
	add_generic_misc_gear(new_human)
	//limbs
	add_generic_rebel_shoes(new_human)
	//pockets

	add_generic_rebel_gun(new_human)
	var/obj/item/clothing/accessory/armband/armband = new(new_human)
	var/obj/item/clothing/suit/marine/suit = new_human.wear_suit
	suit.attach_accessory(new_human, armband, TRUE)
	new_human.equip_to_slot_or_del(new /obj/item/explosive/grenade/high_explosive/stick(new_human), WEAR_IN_BACK)
	new_human.equip_to_slot_or_del(new /obj/item/explosive/grenade/high_explosive/stick(new_human), WEAR_IN_BACK)

//////////////////////////
//////////////////////////
//////////////////////////
/datum/equipment_preset/proc/add_generic_rebel_uniform(mob/living/carbon/human/new_human)
	if(!istype(new_human))
		return
	var/random_uniform = pick(
		/obj/item/clothing/under/colonist/boilersuit/khaki,
		/obj/item/clothing/under/colonist/boilersuit/grey,
		/obj/item/clothing/under/marine/standard/army,
		/obj/item/clothing/under/marine/officer/boiler,
		/obj/item/clothing/under/marine/veteran/UPP)
	new_human.equip_to_slot_or_del(new random_uniform, WEAR_BODY)

/datum/equipment_preset/proc/add_generic_rebel_shoes(mob/living/carbon/human/new_human)
	if(!istype(new_human))
		return
	var/random_shoes = pick(
		/obj/item/clothing/shoes/marine/brown/knife,
		/obj/item/clothing/shoes/marine/knife,
	)
	new_human.equip_to_slot_or_del(new random_shoes, WEAR_FEET)

/datum/equipment_preset/proc/add_generic_rebel_gun(mob/living/carbon/human/new_human)
	if(!istype(new_human))
		return
	var/random_gun
	var/magazine
	if(prob(20))
		random_gun = pick(
		/obj/item/weapon/gun/rifle/mar40,
		/obj/item/weapon/gun/rifle/mar40/carbine,
	)
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine/mar40(new_human), WEAR_WAIST)
	else
		random_gun = pick(/obj/item/weapon/gun/rifle/l42a/abr40/stripped, /obj/item/weapon/gun/smg/m39, /obj/item/weapon/gun/smg/pps43/ap, /obj/item/weapon/gun/rifle/m20a)
	switch(random_gun)
		if(/obj/item/weapon/gun/rifle/l42a/abr40/stripped)
			magazine = /obj/item/ammo_magazine/rifle/l42a/abr40
		if(/obj/item/weapon/gun/smg/m39)
			magazine = /obj/item/ammo_magazine/smg/m39
		if(/obj/item/weapon/gun/smg/pps43/ap)
			magazine = /obj/item/ammo_magazine/smg/pps43/ap
		if(/obj/item/weapon/gun/rifle/m20a)
			magazine = /obj/item/ammo_magazine/rifle/m20a
	new_human.equip_to_slot_or_del(new random_gun, WEAR_J_STORE)
	if(prob(75))
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine(new_human), WEAR_WAIST)
	else
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine/upp(new_human), WEAR_WAIST)
	for(var/i in 0 to 3)
		new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_BELT)
	new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_JACKET)
	new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_JACKET)

/datum/equipment_preset/generic_rebel/rocketeer/add_generic_rebel_gun(mob/living/carbon/human/new_human)
	if(!istype(new_human))
		return
	var/magazine
	var/random_gun = pick(/obj/item/weapon/gun/smg/m39, /obj/item/weapon/gun/smg/pps43/ap)
	switch(random_gun)
		if(/obj/item/weapon/gun/smg/m39)
			magazine = /obj/item/ammo_magazine/smg/m39
		if(/obj/item/weapon/gun/smg/pps43/ap)
			magazine = /obj/item/ammo_magazine/smg/pps43/ap
	new_human.equip_to_slot_or_del(new random_gun, WEAR_J_STORE)
	new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_JACKET)
	new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_JACKET)

/datum/equipment_preset/generic_rebel/medic/add_generic_rebel_gun(mob/living/carbon/human/new_human)
	if(!istype(new_human))
		return
	var/magazine
	var/random_gun = pick(/obj/item/weapon/gun/smg/m39, /obj/item/weapon/gun/smg/pps43/ap)
	switch(random_gun)
		if(/obj/item/weapon/gun/smg/m39)
			magazine = /obj/item/ammo_magazine/smg/m39
		if(/obj/item/weapon/gun/smg/pps43/ap)
			magazine = /obj/item/ammo_magazine/smg/pps43/ap
	new_human.equip_to_slot_or_del(new random_gun, WEAR_J_STORE)
	new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_JACKET)
	new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_JACKET)

/datum/equipment_preset/generic_rebel/sl/add_generic_rebel_gun(mob/living/carbon/human/new_human)
	if(!istype(new_human))
		return
	var/magazine
	var/random_gun = pick(/obj/item/weapon/gun/rifle/m20a, /obj/item/weapon/gun/rifle/rmc_f90)
	switch(random_gun)
		if(/obj/item/weapon/gun/rifle/l42a/abr40/stripped)
			magazine = /obj/item/ammo_magazine/rifle/l42a/abr40
		if(/obj/item/weapon/gun/rifle/m20a)
			magazine = /obj/item/ammo_magazine/rifle/m20a
	new_human.equip_to_slot_or_del(new random_gun, WEAR_J_STORE)
	if(prob(75))
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine(new_human), WEAR_WAIST)
	else
		new_human.equip_to_slot_or_del(new /obj/item/storage/belt/marine/upp(new_human), WEAR_WAIST)
	for(var/i in 0 to 3)
		new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_BELT)
	new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_JACKET)
	new_human.equip_to_slot_or_del(new magazine(new_human), WEAR_IN_JACKET)

/datum/equipment_preset/proc/add_generic_misc_gear(mob/living/carbon/human/new_human)
	if(!istype(new_human))
		return
	var/medical_pocket = pick(/obj/item/reagent_container/hypospray/autoinjector/bicaridine/skillless/one_use, /obj/item/storage/pill_bottle/packet/tricordrazine, /obj/item/stack/medical/bruise_pack,\
							  /obj/item/stack/medical/splint, /obj/item/storage/pill_bottle/packet/paracetamol)
	var/list/edc_pocket_list = list(/obj/item/tool/crowbar/red, /obj/item/tool/wrench, /obj/item/tool/wirecutters, /obj/item/tool/screwdriver, /obj/item/explosive/grenade/smokebomb/upp, /obj/item/device/radio/off,\
						  /obj/item/device/flashlight, /obj/item/storage/fancy/cigarettes/lucky_strikes, /obj/item/device/flashlight/flare, /obj/item/tool/weldingtool/simple, /obj/item/explosive/grenade/high_explosive/stick)
	var/edc_loot1 = pick(edc_pocket_list)
	var/edc_loot2 = pick(edc_pocket_list)
	var/backpack_food = pick(/obj/item/reagent_container/food/snacks/chips, /obj/item/reagent_container/food/snacks/wrapped/barcardine, /obj/item/reagent_container/food/snacks/wrapped/booniebars,\
							/obj/item/reagent_container/food/snacks/microwavable/packaged_burger, /obj/item/reagent_container/food/snacks/microwavable/packaged_burrito, /obj/item/reagent_container/food/snacks/microwavable/packaged_hdogs,\
							/obj/item/storage/box/mre/upp, /obj/item/storage/box/mre/hdr, /obj/item/storage/box/mre/wy, /obj/item/storage/box/mre)
	var/list/backpack_misc = list(/obj/item/reagent_container/food/drinks/flask/detflask, /obj/item/device/binoculars/civ, /obj/item/map, /obj/item/tool/extinguisher/mini, /obj/item/prop/colony/folded_bedroll, /obj/item/tool/shovel/etool/folded,\
							/obj/item/tool/weldpack/minitank/microtank, /obj/item/tool/hatchet, /obj/item/reagent_container/food/drinks/cans/waterbottle)
	var/backpack_misc_loot = pick(backpack_misc)
	var/backpack_misc_loot2 = pick(backpack_misc)
	var/backpack_loot = pick(/obj/item/spacecash/c100, /obj/item/stack/sheet/mineral/diamond, /obj/item/stack/sheet/mineral/gold, /obj/item/reagent_container/food/drinks/bottle/whiskey)

	new_human.equip_to_slot_or_del(new medical_pocket(new_human), WEAR_L_STORE)
	new_human.equip_to_slot_or_del(new edc_loot1(new_human), WEAR_R_STORE)
	new_human.equip_to_slot_or_del(new backpack_food(new_human), WEAR_IN_BACK)
	new_human.equip_to_slot_or_del(new backpack_misc_loot(new_human), WEAR_IN_BACK)
	if(prob(20))
		new_human.equip_to_slot_or_del(new backpack_loot(new_human), WEAR_IN_BACK)
	var/chosen_webbing
	if(prob(50))
		chosen_webbing = pick(/obj/item/clothing/accessory/storage/webbing/m3/uppsmall, /obj/item/clothing/accessory/storage/webbing/m3/small)
		new_human.equip_to_slot_or_del(new chosen_webbing(new_human), WEAR_ACCESSORY)
		new_human.equip_to_slot_or_del(new edc_loot2(new_human), WEAR_IN_JACKET)
		new_human.equip_to_slot_or_del(new backpack_misc_loot2(new_human), WEAR_IN_JACKET)
	else
		chosen_webbing = pick(/obj/item/clothing/accessory/storage/webbing/m3/mag, /obj/item/clothing/accessory/storage/webbing/m3/uppmags)
		new_human.equip_to_slot_or_del(new chosen_webbing(new_human), WEAR_ACCESSORY)

/datum/equipment_preset/proc/add_helmet_accessory(mob/living/carbon/human/new_human)
	if(!istype(new_human))
		return
	var/helmet_accessory = pick(/obj/item/clothing/head/headband/red, /obj/item/storage/fancy/cigarettes/lucky_strikes, /obj/item/prop/helmetgarb/trimmed_wire, /obj/item/prop/helmetgarb/rosary, /obj/item/stack/medical/bruise_pack,\
	/obj/item/clothing/glasses/mgoggles, /obj/item/prop/helmetgarb/gunoil, /obj/item/toy/deck, /obj/item/prop/helmetgarb/prescription_bottle, /obj/item/clothing/mask/cigarette/cigar, /obj/item/toy/deck/uno)
	new_human.equip_to_slot_or_del(new helmet_accessory(new_human), WEAR_IN_HELMET)