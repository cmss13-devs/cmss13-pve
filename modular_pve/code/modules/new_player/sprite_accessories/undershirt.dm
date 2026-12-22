GLOBAL_LIST_INIT_TYPED(undershirt_m, /datum/sprite_accessory/undershirt, setup_undershirt(MALE))
GLOBAL_LIST_INIT_TYPED(undershirt_f, /datum/sprite_accessory/undershirt, setup_undershirt(FEMALE))
GLOBAL_LIST_INIT_TYPED(undershirt_restricted, /datum/sprite_accessory/undershirt, setup_undershirt(null, TRUE))

/proc/setup_undershirt(restricted_gender, restricted)
	var/list/undershirt_list = list()
	for(var/undershirt_type in subtypesof(/datum/sprite_accessory/undershirt))
		var/datum/sprite_accessory/undershirt/undershirt_datum = new undershirt_type
		if(restricted_gender && undershirt_datum.gender != restricted_gender && (undershirt_datum.gender == MALE || undershirt_datum.gender == FEMALE))
			continue
		if(restricted && !undershirt_datum.restricted)
			continue
		if(undershirt_datum.camo_conforming)
			undershirt_list["[undershirt_datum.name] (Camo Conforming)"] = undershirt_datum
			var/datum/sprite_accessory/undershirt/classic_datum = new undershirt_type
			classic_datum.generate_non_conforming("c")
			undershirt_list[classic_datum.name] = classic_datum
			var/datum/sprite_accessory/undershirt/jungle_datum = new undershirt_type
			jungle_datum.generate_non_conforming("j")
			undershirt_list[jungle_datum.name] = jungle_datum
			var/datum/sprite_accessory/undershirt/desert_datum = new undershirt_type
			desert_datum.generate_non_conforming("d")
			undershirt_list[desert_datum.name] = desert_datum
			var/datum/sprite_accessory/undershirt/snow_datum = new undershirt_type
			snow_datum.generate_non_conforming("s")
			undershirt_list[snow_datum.name] = snow_datum
		else
			undershirt_list[undershirt_datum.name] = undershirt_datum
	return undershirt_list

/datum/sprite_accessory/undershirt
	icon = 'icons/mob/humans/undershirt.dmi'
	var/camo_conforming = FALSE
	var/restricted = FALSE

/datum/sprite_accessory/undershirt/proc/get_image(mob_gender)
	var/selected_icon_state = icon_state
	if(camo_conforming)
		switch(SSmapping.configs[GROUND_MAP].camouflage_type)
			if("classic")
				selected_icon_state = "c_" + selected_icon_state
			if("jungle")
				selected_icon_state = "j_" + selected_icon_state
			if("desert")
				selected_icon_state = "d_" + selected_icon_state
			if("snow")
				selected_icon_state = "s_" + selected_icon_state

	if(gender == PLURAL)
		selected_icon_state += mob_gender == MALE ? "_m" : "_f"
	return image(icon, selected_icon_state)

/datum/sprite_accessory/undershirt/proc/generate_non_conforming(camo_key)
	camo_conforming = FALSE
	icon_state = "[camo_key]_[icon_state]"
	switch(camo_key)
		if("c")
			name += " (Classic)"
		if("j")
			name += " (Jungle)"
		if("d")
			name += " (Desert)"
		if("s")
			name += " (Snow)"

// Plural

/datum/sprite_accessory/undershirt/marine // Beginning of modular changes
	name = "USCM Undershirt"
	icon_state = "undershirt_uscm_short"

/datum/sprite_accessory/undershirt/marine/sleeveless
	name = "USCM Undershirt (Sleeveless)"
	icon_state = "undershirt_uscm"

/datum/sprite_accessory/undershirt/black
	name = "Black Undershirt"
	icon_state = "undershirt_black_short"

/datum/sprite_accessory/undershirt/black/sleeveless
	name = "Black Undershirt (Sleeveless)"
	icon_state = "undershirt_black"

/datum/sprite_accessory/undershirt/white
	name = "White Undershirt"
	icon_state = "undershirt_short"

/datum/sprite_accessory/undershirt/white/sleeveless
	name = "White Undershirt (Sleeveless)"
	icon_state = "undershirt"

/datum/sprite_accessory/undershirt/grey
	name = "Grey Undershirt"
	icon_state = "undershirt_grey_short"

/datum/sprite_accessory/undershirt/grey/sleeveless
	name = "Grey Undershirt (Sleeveless)"
	icon_state = "undershirt_grey"

/datum/sprite_accessory/undershirt/red
	name = "Red Undershirt"
	icon_state = "undershirt_uscm_red"

/datum/sprite_accessory/undershirt/yellow
	name = "Yellow Undershirt"
	icon_state = "undershirt_uscm_yellow"

/datum/sprite_accessory/undershirt/blue
	name = "Blue Undershirt"
	icon_state = "undershirt_uscm_blue"

// Male
/datum/sprite_accessory/undershirt/none
	name = "None"
	icon_state = "none"
	gender = NEUTER

// Female
/datum/sprite_accessory/undershirt/bra
	name = "White Bra"
	icon_state = "bra_white"
	gender = FEMALE

/datum/sprite_accessory/undershirt/bra/white
	name = "Black Bra"
	icon_state = "bra_black"

/datum/sprite_accessory/undershirt/sports_bra
	name = "USCM Sports Bra"
	icon_state = "sports_uscm"
	gender = FEMALE

/datum/sprite_accessory/undershirt/sports_bra/white
	name = "White Sports Bra"
	icon_state = "sports_white"

/datum/sprite_accessory/undershirt/sports_bra/black
	name = "Black Sports Bra"
	icon_state = "sports_black"

// Restricted, End of modular changes

/datum/sprite_accessory/undershirt/telnyashka
	name = "Naval Infantry Telnyashka"
	icon_state = "telnyashka_blue"
	restricted = TRUE

/datum/sprite_accessory/undershirt/telnyashka/territorial
	name = "Territorial Guard Telnyashka"
	icon_state = "telnyashka_green"
	restricted = TRUE

/datum/sprite_accessory/undershirt/telnyashka/interior
	name = "Interior Forces Telnyashka"
	icon_state = "telnyashka_red"
	restricted = TRUE

/datum/sprite_accessory/undershirt/army // Beginning of modular changes
	name = "US Army Undershirt"
	icon_state = "undershirt_army_short"
	restricted = TRUE

/datum/sprite_accessory/undershirt/army/sleeveless
	name = "US Army Undershirt (Sleeveless)"
	icon_state = "undershirt_army"
	restricted = TRUE

/datum/sprite_accessory/undershirt/black/long // End of modular changes
	name = "Black Undershirt (Long Sleeve)"
	icon_state = "undershirt_black_long"
	restricted = TRUE
