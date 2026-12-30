/datum/human_ai_squad_preset/generic_rebels
	faction = "Generic Rebels"

/datum/human_ai_squad_preset/generic_rebels/patrol
	name = "Rebels, Patrol"
	desc = "2 guys armed with shitty guns."
	ai_to_spawn = list(
		/datum/equipment_preset/generic_rebel/soldier = 2,
	)

/datum/human_ai_squad_preset/generic_rebels/squad
	name = "Rebels, Squad"
	desc = "3 guys armed with shitty guns."
	ai_to_spawn = list(
		/datum/equipment_preset/generic_rebel/soldier = 2,
		/datum/equipment_preset/generic_rebel/sl = 1
	)

/datum/human_ai_squad_preset/generic_rebels/shotgun
	name = "Rebels, Shotgun Patrol"
	desc = "2 guys armed with a shotgun and a rifle."
	ai_to_spawn = list(
		/datum/equipment_preset/generic_rebel/soldier = 1,
		/datum/equipment_preset/generic_rebel/shotgunner = 1
	)

/datum/human_ai_squad_preset/generic_rebels/platoon
	name = "Rebels, Platoon"
	desc = "6 guys armed with a bunch of bullshit."
	ai_to_spawn = list(
		/datum/equipment_preset/generic_rebel/soldier = 3,
		/datum/equipment_preset/generic_rebel/shotgunner = 1,
		/datum/equipment_preset/generic_rebel/sl = 1,
		/datum/equipment_preset/generic_rebel/medic = 1
	)
