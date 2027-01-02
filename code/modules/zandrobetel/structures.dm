/obj/structure/gun_rack/ag80/small
	icon = 'code/modules/zandrobetel/icons/structures.dmi'
	icon_state = "ag80_small"
	max_stored = 2
	initial_stored = 2

/obj/structure/closet/crate/secure/upp/snow
	name = "snow gear crate"

/obj/structure/closet/crate/secure/upp/snow/Initialize()
	. = ..()
	for(var/i in 0 to 5)
		new /obj/item/clothing/mask/balaclava/threehole/white(src)
	for(var/i in 0 to 5)
		new /obj/item/clothing/mask/rebreather/scarf/white(src)
	for(var/i in 0 to 5)
		new /obj/item/clothing/accessory/poncho/snow_smock(src)
	for(var/i in 0 to 5)
		new /obj/item/clothing/mask/tornscarf/snow(src)
	for(var/i in 0 to 5)
		new /obj/item/clothing/head/ushanka(src)