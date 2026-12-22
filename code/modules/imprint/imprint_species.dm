// The imprint body: a cheap synthetic tuned to human toughness. It feels pain, gets stunned and goes into
// crit like a person, but bleeds white, needs no air or food, and is repaired with welders and cable.

/datum/species/synthetic/imprint
	name = SPECIES_IMPRINT
	name_plural = "imprints"
	unarmed_type = /datum/unarmed_attack/punch
	pain_type = /datum/pain/human
	stamina_type = /datum/stamina
	mob_inherent_traits = list()
	rarity_value = 1
	knock_down_reduction = 1
	// Imprints are locked to walking (ai_routines.dm); this makes the walk brisk rather than a crawl.
	slowdown = IMPRINT_WALK_SLOWDOWN
	stun_reduction = 1
	acid_blood_dodge_chance = 0
	flags = NO_BREATHE|NO_CLONE_LOSS|NO_BLOOD|NO_POISON|IS_SYNTHETIC|NO_CHEM_METABOLIZATION|NO_NEURO|HAS_UNDERWEAR|HAS_HARDCRIT
	inherent_verbs = list()

/datum/species/synthetic/imprint/handle_post_spawn(mob/living/carbon/human/imprint)
	. = ..()
	imprint.set_languages(list(LANGUAGE_ENGLISH))
	GLOB.alive_human_list |= imprint
	imprint.RegisterSignal(imprint, COMSIG_HUMAN_TAKE_DAMAGE, TYPE_PROC_REF(/mob/living/carbon/human, imprint_check_first_wound))

/// Called for every imprint when the reveal fires.
/datum/species/synthetic/imprint/proc/on_reveal(mob/living/carbon/human/imprint)
	to_chat(imprint, SPAN_HIGHDANGER("Your blood is white. It was always going to be white."))

/// The first imprint to take a real hit triggers the reveal for everyone, if auto-reveal is on.
/mob/living/carbon/human/proc/imprint_check_first_wound(datum/source, list/damage_data, damage_type)
	SIGNAL_HANDLER
	if(GLOB.imprint.revealed || !GLOB.imprint.auto_reveal)
		return
	// Batch corpses, corrupted copies and the void quartermaster share the imprint body; only a player's wound counts.
	var/datum/component/imprint_coherence/coherence = GetComponent(/datum/component/imprint_coherence)
	if(!coherence?.is_active())
		return
	if(damage_type != BRUTE)
		return
	if(!damage_data || damage_data["damage"] < 5)
		return
	addtimer(CALLBACK(GLOB.imprint, TYPE_PROC_REF(/datum/imprint_controller, fire_reveal), src), 3 SECONDS)
