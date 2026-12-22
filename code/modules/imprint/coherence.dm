// Coherence: a hidden 0-100 value per imprint player. It drains in the dark, near the corrupted, on the Hum
// frequency and when hurt; it recovers in safe rooms and near other players. Falling through each tier turns
// on a new set of effects (coherence_effects.dm). At zero, the player breaks (breaking.dm).

/datum/component/imprint_coherence
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/mob/living/carbon/human/owner
	var/datum/imprint_role/role
	var/coherence = COHERENCE_MAX
	/// 0 = clear, 1 = grain, 2 = sounds, 3 = figures, 4 = past
	var/tier = 0
	/// GM freeze for this player only.
	var/frozen = FALSE
	/// In the 10-second window before breaking.
	var/breaking = FALSE
	/// Has broken. The component stays for the GM readout but does nothing.
	var/broken = FALSE
	/// Everything this player has said, for the corrupted copies and the void.
	var/list/speech_log = list()
	/// Images currently shown to this player only.
	var/list/image/active_images = list()
	/// Is the Hum loop currently playing to this player?
	var/hearing_hum = FALSE
	/// Last tick's change, for the GM readout.
	var/last_delta = 0
	/// Memory triggers this player has already seen.
	var/list/seen_memories = list()
	COOLDOWN_DECLARE(memory_check_cooldown)

/datum/component/imprint_coherence/Initialize(datum/imprint_role/role)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	owner = parent
	src.role = role
	coherence = GLOB.imprint.get_cap()
	GLOB.imprint.coherence_list += src

/datum/component/imprint_coherence/Destroy(force, silent)
	GLOB.imprint.coherence_list -= src
	clear_images()
	clear_effects()
	owner = null
	return ..()

/datum/component/imprint_coherence/RegisterWithParent()
	RegisterSignal(owner, COMSIG_HUMAN_IMPRINT_PRE_SAY, PROC_REF(on_say))
	RegisterSignal(owner, COMSIG_HUMAN_TAKE_DAMAGE, PROC_REF(on_damage))
	RegisterSignal(owner, COMSIG_MOB_DEATH, PROC_REF(on_death))
	RegisterSignal(owner, COMSIG_MOB_LOGIN, PROC_REF(on_login))
	RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved_check_memories))

/datum/component/imprint_coherence/UnregisterFromParent()
	UnregisterSignal(owner, list(COMSIG_HUMAN_IMPRINT_PRE_SAY, COMSIG_HUMAN_TAKE_DAMAGE, COMSIG_MOB_DEATH, COMSIG_MOB_LOGIN, COMSIG_MOVABLE_MOVED))

/// Is this component still driving a live player?
/datum/component/imprint_coherence/proc/is_active()
	return owner && !broken && owner.stat != DEAD

/datum/component/imprint_coherence/proc/in_safe_room()
	return istype(get_area(owner), /area/imprint/safe)

/// Called every IMPRINT_TICK by the controller.
/datum/component/imprint_coherence/proc/tick()
	if(!is_active())
		return
	var/delta = 0
	var/turf/here = get_turf(owner)
	if(in_safe_room())
		delta += 2
	else
		if(here && here.get_lumcount() < 0.2)
			delta -= 1
		if(corrupted_in_view())
			delta -= 2
		if(listening_to_hum())
			delta -= 3
		if(coherence < 60 && ally_nearby())
			delta += 0.5
	if((GLOB.imprint.drain_frozen || frozen) && delta < 0)
		delta = 0
	last_delta = delta
	adjust(delta)
	update_hum()
	check_memory_triggers()
	if(!in_safe_room() && !breaking)
		run_tick_effects()

/// Changes coherence. Negative values are ignored while drain is frozen, unless forced.
/datum/component/imprint_coherence/proc/adjust(amount, force = FALSE)
	if(broken)
		return
	if(amount < 0 && !force && (GLOB.imprint.drain_frozen || frozen))
		amount = 0
	coherence = clamp(coherence + amount, 0, GLOB.imprint.get_cap())
	update_tier()
	if(coherence <= 0 && !breaking)
		start_break()

/datum/component/imprint_coherence/proc/set_coherence(value)
	if(broken)
		return
	coherence = clamp(value, 0, GLOB.imprint.get_cap())
	update_tier()
	if(coherence <= 0 && !breaking)
		start_break()

/datum/component/imprint_coherence/proc/get_tier_for(value)
	if(value > COHERENCE_TIER_GRAIN)
		return 0
	if(value > COHERENCE_TIER_SOUNDS)
		return 1
	if(value > COHERENCE_TIER_FIGURES)
		return 2
	if(value > COHERENCE_TIER_PAST)
		return 3
	return 4

/datum/component/imprint_coherence/proc/update_tier()
	var/new_tier = get_tier_for(coherence)
	if(new_tier == tier)
		return
	var/worse = new_tier > tier
	tier = new_tier
	update_grain()
	if(!owner || !is_active())
		return
	if(worse)
		switch(tier)
			if(1)
				to_chat(owner, SPAN_WARNING("Everything has picked up a faint grain, like an old recording played too many times. You tell yourself it is the cold."))
			if(2)
				to_chat(owner, SPAN_WARNING("You keep catching sounds at the edge of hearing. Light helps. Company helps. The warm alcoves help most. You are not sure how you know that."))
			if(3)
				to_chat(owner, SPAN_DANGER("Your thoughts are coming apart at the seams, and you are starting to see people who are not there. Get somewhere warm and lit. Get near the others."))
			if(4)
				to_chat(owner, SPAN_HIGHDANGER("You are no longer sure which of your memories are yours. If nobody pulls you back soon, something else is going to be wearing you."))
	else if(tier < 2)
		to_chat(owner, SPAN_NOTICE("Your head clears. The grain on everything thins out."))

/datum/component/imprint_coherence/proc/tier_name()
	switch(tier)
		if(0)
			return "clear"
		if(1)
			return "grain"
		if(2)
			return "sounds"
		if(3)
			return "figures"
		if(4)
			return "past"

// ---------------------------------------------------------------------------
// Drain and recovery checks

/datum/component/imprint_coherence/proc/corrupted_in_view()
	for(var/mob/living/carbon/human/other in view(7, owner))
		if(other.stat == DEAD || other == owner)
			continue
		if(other.faction == FACTION_IMPRINT_CORRUPTED)
			return TRUE
	return FALSE

/datum/component/imprint_coherence/proc/listening_to_hum()
	for(var/obj/item/device/radio/imprint/radio in owner.contents)
		if(radio.on && radio.listening && radio.frequency == GLOB.imprint.hum_frequency)
			return TRUE
	return FALSE

/datum/component/imprint_coherence/proc/ally_nearby()
	var/turf/here = get_turf(owner)
	if(!here || here.get_lumcount() < 0.2)
		return FALSE
	for(var/mob/living/carbon/human/other in range(3, owner))
		if(other == owner || other.stat != CONSCIOUS)
			continue
		var/datum/component/imprint_coherence/other_coherence = other.GetComponent(/datum/component/imprint_coherence)
		if(other_coherence?.is_active())
			return TRUE
	return FALSE

// ---------------------------------------------------------------------------
// Signals

/datum/component/imprint_coherence/proc/on_damage(datum/source, list/damage_data, damage_type)
	SIGNAL_HANDLER
	if(!is_active() || !damage_data)
		return
	if(damage_data["damage"] >= 10)
		adjust(-5)

/datum/component/imprint_coherence/proc/on_say(datum/source, list/speech_data)
	SIGNAL_HANDLER
	var/message = speech_data["message"]
	if(!message)
		return
	speech_log += message
	if(length(speech_log) > 200)
		speech_log.Cut(1, 2)
	if(is_active() && tier >= 3 && prob(35))
		speech_data["message"] = corrupt_text(message, tier >= 4 ? 12 : 6)

/datum/component/imprint_coherence/proc/on_death(datum/source)
	SIGNAL_HANDLER
	clear_images()
	clear_effects()

/datum/component/imprint_coherence/proc/on_login(datum/source)
	SIGNAL_HANDLER
	hearing_hum = FALSE
	// A new client has no theme playing: let the soundscape start it again if needed.
	threat_playing = FALSE
	threat_volume = 0
	update_grain()
	update_hum()

/// Swaps neighbouring letters at random: "I'm fine" -> "I'm fnie".
/proc/corrupt_text(text, swap_chance = 6)
	var/list/letters = list()
	var/text_length = length_char(text)
	for(var/i in 1 to text_length)
		letters += copytext_char(text, i, i + 1)
	for(var/i in 1 to text_length - 1)
		if(!prob(swap_chance))
			continue
		var/current = letters[i]
		var/next = letters[i + 1]
		if(current == " " || next == " ")
			continue
		letters[i] = next
		letters[i + 1] = current
	return jointext(letters, "")
