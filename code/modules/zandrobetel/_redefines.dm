/obj/item/device/binoculars/civ
	desc = "A pair of cheap civilian binoculars, don't expect proper magnification out of these."
	zoom_offset = 8
	view_range = 9

/obj/item/clothing/head/helmet/marine/veteran/UPP/old
	built_in_visors = list()

/obj/item/weapon/gun/rifle/mar40/set_gun_config_values()
	..()
	set_fire_delay(3)
	recoil = 0
	scatter = 3

/obj/item/weapon/gun/rifle/mar40/carbine/set_gun_config_values()
	..()
	recoil = 0
	set_fire_delay(2)
	scatter = 2

/obj/item/weapon/gun/rifle/mar40/lmg/set_gun_config_values()
	..()
	recoil = 0
	set_fire_delay(2)

/obj/item/weapon/gun/smg/pps43/set_gun_config_values()
	..()
	scatter = 3
	burst_scatter_mult = 3

/obj/item/weapon/gun/rifle/m20a
	start_automatic = TRUE

/obj/item/weapon/gun/rifle/m20a/set_gun_config_values()
	..()
	scatter = SCATTER_AMOUNT_TIER_8
	burst_scatter_mult = SCATTER_AMOUNT_TIER_10

/obj/item/clothing/head/helmet/marine/veteran/UPP/old
	flags_marine_helmet = HELMET_GARB_OVERLAY|HELMET_DAMAGE_OVERLAY

/obj/item/ammo_magazine/rocket
	reload_delay = 25

/obj/item/ammo_magazine/rocket/upp
	reload_delay = 15