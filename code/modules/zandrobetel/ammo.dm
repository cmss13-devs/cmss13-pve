/obj/item/ammo_magazine/rocket/upp/frag
	name = "\improper FRG-12 frag grenade"
	desc = "A rocket-propelled grenade for the UPP standard-issue HJRA-12 Handheld Anti-Tank Grenade Launcher. This one is a light-weight fragmenting grenade."
	icon = 'code/modules/zandrobetel/icons/ammo.dmi'
	icon_state = "hjra_frag"

	default_ammo = /datum/ammo/rocket/frag
	gun_type = /obj/item/weapon/gun/launcher/rocket/upp

/datum/ammo/rocket/frag
	name = "frag rocket"
	damage_falloff = 0
	flags_ammo_behavior = AMMO_EXPLOSIVE|AMMO_ROCKET|AMMO_STRIKES_SURFACE_ONLY|AMMO_HITS_TARGET_TURF

	accuracy = HIT_ACCURACY_TIER_8
	accuracy_var_low = PROJECTILE_VARIANCE_TIER_9
	accurate_range = 9
	max_range = 11
	damage = 75
	shrapnel_chance = 5
	shrapnel_type = /obj/item/large_shrapnel/at_rocket_dud
	penetration= ARMOR_PENETRATION_TIER_10

/datum/ammo/rocket/frag/on_hit_mob(mob/mob, obj/projectile/projectile)
	var/turf/turf = get_turf(mob)
	mob.ex_act(100, projectile.dir, projectile.weapon_cause_data, 100)
	mob.apply_effect(3, WEAKEN)
	mob.apply_effect(3, PARALYZE)
	if(iscarbon(mob)) // Doesn't matter how built-different you are, it's an explosive rocket-propelled projectile hitting you.
		mob.ex_act(75, null, projectile.weapon_cause_data, 100)
	cell_explosion(turf, 50, 30, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, projectile.weapon_cause_data)
	create_shrapnel(turf, 48, , ,/datum/ammo/bullet/shrapnel/heavy, projectile.weapon_cause_data)
	smoke.set_up(1, turf)
	smoke.start()

/datum/ammo/rocket/frag/on_hit_obj(obj/object, obj/projectile/projectile)
	var/turf/turf = get_turf(object)
	object.ex_act(100, projectile.dir, projectile.weapon_cause_data, 30)
	cell_explosion(turf, 50, 30, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, projectile.weapon_cause_data)
	create_shrapnel(turf, 48, , ,/datum/ammo/bullet/shrapnel/heavy, projectile.weapon_cause_data)
	smoke.set_up(1, turf)
	smoke.start()

/datum/ammo/rocket/frag/on_hit_turf(turf/turf, obj/projectile/projectile)
	var/hit_something = 0
	for(var/mob/mob in turf)
		mob.ex_act(50, projectile.dir, projectile.weapon_cause_data, 30)
		mob.apply_effect(3, WEAKEN)
		mob.apply_effect(3, PARALYZE)
		hit_something = 1
		continue
	if(!hit_something)
		for(var/obj/object in turf)
			if(object.density)
				object.ex_act(100, projectile.dir, projectile.weapon_cause_data, 30)
				hit_something = 1
				continue
	if(!hit_something)
		turf.ex_act(100, projectile.dir, projectile.weapon_cause_data, 30)

	cell_explosion(turf, 50, 30, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, projectile.weapon_cause_data)
	create_shrapnel(turf, 48, , ,/datum/ammo/bullet/shrapnel/heavy, projectile.weapon_cause_data)
	smoke.set_up(1, turf)
	smoke.start()

/datum/ammo/rocket/frag/do_at_max_range(obj/projectile/projectile)
	var/turf/turf = get_turf(projectile)
	var/hit_something = 0
	for(var/mob/mob in turf)
		mob.ex_act(100, projectile.dir, projectile.weapon_cause_data, 30)
		mob.apply_effect(3, WEAKEN)
		mob.apply_effect(3, PARALYZE)
		hit_something = 1
		break
	if(!hit_something)
		for(var/obj/object in turf)
			if(object.density)
				object.ex_act(100, projectile.dir, projectile.weapon_cause_data, 30)
				hit_something = 1
				break
	if(!hit_something)
		turf.ex_act(100, projectile.dir, projectile.weapon_cause_data)
	cell_explosion(turf, 50, 30, EXPLOSION_FALLOFF_SHAPE_LINEAR, null, projectile.weapon_cause_data)
	create_shrapnel(turf, 48, , ,/datum/ammo/bullet/shrapnel/heavy, projectile.weapon_cause_data)
	smoke.set_up(1, turf)
	smoke.start()

/obj/item/ammo_magazine/rocket/upp/thermobaric
	name = "\improper TBRG-12 thermobaric grenade"
	desc = "A rocket-propelled grenade for the UPP standard-issue HJRA-12 Handheld Anti-Tank Grenade Launcher. Burns fast, burns bright."
	caliber = "88mm"
	icon = 'code/modules/zandrobetel/icons/ammo.dmi'
	icon_state = "hjra_thermobar"
	default_ammo = /datum/ammo/rocket/wp/thermobaric
	gun_type = /obj/item/weapon/gun/launcher/rocket/upp

/datum/ammo/rocket/wp/thermobaric
	name = "thermobaric grenade"
	flags_ammo_behavior = AMMO_ROCKET|AMMO_EXPLOSIVE|AMMO_STRIKES_SURFACE
	damage_type = BURN

	accuracy_var_low = PROJECTILE_VARIANCE_TIER_6
	accurate_range = 8
	damage = 150
	max_range = 10

/datum/ammo/rocket/wp/thermobaric/set_bullet_traits()
	. = ..()
	LAZYADD(traits_to_give, list(
		BULLET_TRAIT_ENTRY(/datum/element/bullet_trait_incendiary)
	))

/datum/ammo/rocket/wp/thermobaric/drop_flame(turf/turf, datum/cause_data/cause_data)
	playsound(turf, 'sound/weapons/gun_flamethrower3.ogg', 75, 1, 7)
	if(!istype(turf)) return
	smoke.set_up(1, turf)
	smoke.start()
	var/datum/reagent/napalm/thermobar/reagent = new()
	new /obj/flamer_fire(turf, cause_data, reagent, 3)

/datum/ammo/rocket/wp/upp/on_hit_mob(mob/mob, obj/projectile/projectile)
	drop_flame(get_turf(mob), projectile.weapon_cause_data)

/datum/ammo/rocket/wp/upp/on_hit_obj(obj/object, obj/projectile/projectile)
	drop_flame(get_turf(object), projectile.weapon_cause_data)

/datum/ammo/rocket/wp/upp/on_hit_turf(turf/turf, obj/projectile/projectile)
	drop_flame(turf, projectile.weapon_cause_data)

/datum/ammo/rocket/wp/upp/do_at_max_range(obj/projectile/projectile)
	drop_flame(get_turf(projectile), projectile.weapon_cause_data)

/obj/item/ammo_magazine/smg/pps43/ap
	name = "\improper Type-19 stick AP magazine (7.62x25mm)"
	desc = "A stick magazine for the Type-19 submachinegun, containing armor-piercing rounds."
	icon_state = "insasu_stickmag"
	default_ammo = /datum/ammo/bullet/smg/ap
	ammo_band_color = AMMO_BAND_COLOR_AP
	ammo_band_icon = "+insasu_stickmag_band"
	ammo_band_icon_empty = "+insasu_stickmag_band"
	bonus_overlay = "insasu_stickmag_overlay_ap"