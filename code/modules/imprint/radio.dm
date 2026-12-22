// Radios. Players talk on the station band through the normal radio network, with static at range.
// Memory broadcasters and the Hum are delivered straight to the radio's holder: what you hear depends on how
// close the dial is to the frequency and how close you are to the source.
// The dial runs 144.1 to 148.9 in 0.2 steps (1441 to 1489, odd numbers only).

/obj/item/device/radio/imprint
	name = "station radio"
	desc = "A battered Seegson handheld radio with a big tuning dial. Someone has scratched <i>146.1 = everyone</i> on the back."
	frequency = PUB_FREQ
	freqlock = FALSE
	freerange = FALSE
	broadcasting = FALSE
	listening = TRUE
	canhear_range = 1
	/// Frequency to go back to after a surge.
	var/pre_surge_frequency
	/// Set while a surge holds the dial.
	var/surge_locked = FALSE

/obj/item/device/radio/imprint/Initialize()
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_IMPRINT_SURGE, PROC_REF(on_surge))

/// The whole dial, 144.1 to 148.9, matching what sanitize_frequency allows.
/obj/item/device/radio/imprint/ui_data(mob/user)
	. = ..()
	.["minFrequency"] = 1441
	.["maxFrequency"] = 1489

/obj/item/device/radio/imprint/set_frequency(new_frequency)
	if(surge_locked && new_frequency != GLOB.imprint.hum_frequency)
		var/mob/holder = get_holder()
		if(holder)
			to_chat(holder, SPAN_WARNING("The dial will not turn. Something is holding it."))
		return
	. = ..()
	update_holder_hum()

/obj/item/device/radio/imprint/attack_self(mob/user)
	. = ..()
	update_holder_hum()

/obj/item/device/radio/imprint/pickup(mob/user)
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(update_holder_hum)), 1)

/obj/item/device/radio/imprint/dropped(mob/user)
	. = ..()
	var/datum/component/imprint_coherence/coherence = user?.GetComponent(/datum/component/imprint_coherence)
	addtimer(CALLBACK(coherence, TYPE_PROC_REF(/datum/component/imprint_coherence, update_hum)), 1)

/obj/item/device/radio/imprint/proc/get_holder()
	return ismob(loc) ? loc : null

/obj/item/device/radio/imprint/proc/update_holder_hum()
	var/mob/holder = get_holder()
	var/datum/component/imprint_coherence/coherence = holder?.GetComponent(/datum/component/imprint_coherence)
	coherence?.update_hum()

/obj/item/device/radio/imprint/proc/on_surge(datum/source, started)
	SIGNAL_HANDLER
	if(started)
		pre_surge_frequency = frequency
		set_frequency(GLOB.imprint.hum_frequency)
		surge_locked = TRUE
	else
		surge_locked = FALSE
		if(pre_surge_frequency)
			set_frequency(pre_surge_frequency)
		pre_surge_frequency = null

/// How clearly this radio picks up a source on a given frequency, from a given distance.
/// 2 = clear, 1 = every other word, 0 = static only, -1 = nothing.
/obj/item/device/radio/imprint/proc/get_clarity(source_frequency, distance, range)
	if(!on || !listening)
		return -1
	var/frequency_gap = abs(frequency - source_frequency)
	var/clarity
	if(frequency_gap == 0)
		clarity = 2
	else if(frequency_gap <= 2)
		clarity = 1
	else if(frequency_gap <= 6)
		clarity = 0
	else
		return -1
	if(distance > range)
		clarity--
	return clarity

/// Delivers a line from a broadcaster (or the Hum) to whoever holds this radio.
/obj/item/device/radio/imprint/proc/receive_line(speaker_name, line, clarity)
	var/mob/holder = get_holder()
	if(!holder?.client)
		return
	switch(clarity)
		if(2)
			to_chat(holder, "<span class='radio'>[icon2html(src, holder)] <b>[speaker_name]</b> (recording): \"[line]\"</span>", type = MESSAGE_TYPE_RADIO)
		if(1)
			to_chat(holder, "<span class='radio'>[icon2html(src, holder)] <b>...</b> (recording): \"[imprint_every_other_word(line)]\"</span>", type = MESSAGE_TYPE_RADIO)
		if(0)
			to_chat(holder, "<span class='radio'>[icon2html(src, holder)] <i>[pick("kssshh", "khhhhh", "tsshhh")]...</i></span>", type = MESSAGE_TYPE_RADIO)

/// The comms operator's receiver: same dial, plus a signal meter that twitches near a source.
/obj/item/device/radio/imprint/receiver
	name = "comms receiver"
	desc = "A heavier handheld set with a needle signal meter under the dial. The comms operator's own. A strip of tape on the side reads <i>DO NOT LISTEN ON 147.3</i>."

/obj/item/device/radio/imprint/receiver/receive_line(speaker_name, line, clarity)
	. = ..()
	var/mob/holder = get_holder()
	if(holder && clarity < 2)
		to_chat(holder, SPAN_NOTICE("[src]'s signal needle [clarity >= 1 ? "swings hard" : "twitches"]."))

/proc/imprint_every_other_word(line)
	var/list/words = splittext(line, " ")
	for(var/i in 1 to length(words))
		if(i % 2 == 0)
			words[i] = "..."
	return jointext(words, " ")

/// Garbles station band messages between players who are far apart.
/datum/imprint_controller/proc/radio_distance_static(mob/listener, mob/speaker, message)
	if(!active || !listener || !speaker || listener == speaker)
		return message
	if(listener.z != speaker.z)
		return stars(message, 50)
	var/distance = get_dist(listener, speaker)
	if(distance <= IMPRINT_RADIO_CLEAR_RANGE)
		return message
	return stars(message, max(100 - (distance - IMPRINT_RADIO_CLEAR_RANGE) * 3, 30))

// ---------------------------------------------------------------------------
// Memory broadcasters

/// Loops a script of lines on one frequency. Place it on the map and fill in lines in the map editor or in a
/// subtype. Lines are "Speaker|Text"; a line without a speaker uses speaker_name.
/obj/structure/imprint_broadcaster
	name = "tape deck"
	desc = "An old reel-to-reel deck, still turning. There is no speaker on it, only an antenna."
	icon = 'icons/obj/items/walkman.dmi'
	icon_state = "taperecorder_idle"
	anchored = TRUE
	density = FALSE
	var/broadcast_frequency = 1453
	var/speaker_name = "Unknown"
	var/list/lines = list("...")
	/// Seconds between lines.
	var/line_delay = 6
	var/line_index = 0
	var/next_line = 0
	var/broadcast_range = IMPRINT_BROADCAST_RANGE
	var/enabled = TRUE

/obj/structure/imprint_broadcaster/Initialize(mapload, ...)
	. = ..()
	GLOB.imprint.broadcasters += src
	START_PROCESSING(SSobj, src)

/obj/structure/imprint_broadcaster/Destroy()
	GLOB.imprint.broadcasters -= src
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/imprint_broadcaster/get_examine_text(mob/user)
	. = ..()
	if(isobserver(user))
		. += SPAN_NOTICE("Broadcasting on [format_frequency(broadcast_frequency)].")

/obj/structure/imprint_broadcaster/process(delta_time)
	if(!enabled || !length(lines) || world.time < next_line)
		return
	next_line = world.time + line_delay SECONDS
	line_index = (line_index % length(lines)) + 1
	var/raw = lines[line_index]
	var/speaker = speaker_name
	var/text = raw
	var/split = findtext(raw, "|")
	if(split)
		speaker = copytext(raw, 1, split)
		text = copytext(raw, split + 1)
	for(var/obj/item/device/radio/imprint/radio as anything in imprint_radios_near(src, broadcast_range + 3))
		var/clarity = radio.get_clarity(broadcast_frequency, get_dist(radio, src), broadcast_range)
		if(clarity >= 0)
			radio.receive_line(speaker, text, clarity)

/// Every imprint radio within range, carried or on the floor.
/proc/imprint_radios_near(atom/center, range)
	var/list/found = list()
	for(var/atom/movable/thing in range(range, center))
		if(istype(thing, /obj/item/device/radio/imprint))
			found += thing
		else if(ismob(thing))
			for(var/obj/item/device/radio/imprint/carried in thing.contents)
				found += carried
	return found

// ---------------------------------------------------------------------------
// The Hum

/// Sends a message through the Hum: to every radio tuned to it (anywhere), or every radio that is on during a surge.
/datum/imprint_controller/proc/hum_broadcast(message)
	for(var/mob/living/carbon/human/player as anything in get_players())
		var/heard = FALSE
		for(var/obj/item/device/radio/imprint/radio in player.contents)
			if(!radio.on)
				continue
			if(surge_active || (radio.listening && radio.frequency == hum_frequency))
				heard = TRUE
				break
		if(heard || istype(get_area(player), /area/imprint/void))
			to_chat(player, "<span style='color:#9b59b6;font-style:italic'>Beneath the hum, something speaks: \"[message]\"</span>", type = MESSAGE_TYPE_RADIO)

/// Plays back something a player said earlier, slightly wrong, on the Hum frequency.
/datum/imprint_controller/proc/hum_echo()
	var/list/logs = list()
	for(var/name in templates)
		var/datum/imprint_template/template = templates[name]
		if(length(template.speech_log))
			logs += template
	if(!length(logs))
		return
	var/datum/imprint_template/template = pick(logs)
	hum_broadcast(corrupt_text(pick(template.speech_log), 5))
