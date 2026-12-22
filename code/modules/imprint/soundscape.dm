// The station's soundscape. There are no looping area tracks. Instead:
//  - now and then, each player hears one sound from the station somewhere nearby (a creak, a pipe, a knock);
//  - when a player can see something hostile, a threat theme fades in, and fades out a little after it is gone.
// Both run from the controller's process, once a second, per player.

// ---------------------------------------------------------------------------
// Random sounds. Each area can have its own list; an empty list means silence there.

/// Sounds heard around the station. Add or remove files here.
GLOBAL_LIST_INIT(imprint_station_sounds, list(
	'sound/effects/creak1.ogg',
	'sound/effects/creak2.ogg',
	'sound/effects/creak3.ogg',
	'sound/effects/metal_creaking.ogg',
	'sound/effects/pipe_hissing.ogg',
	'sound/effects/doorcreaky.ogg',
	'sound/effects/clang.ogg',
	'sound/effects/tankhiss1.ogg',
	'sound/soundscape/aicore/aicore_rumble1.ogg',
	'sound/soundscape/aicore/aicore_rumble2.ogg',
))

/// Sounds heard in the ice caves.
GLOBAL_LIST_INIT(imprint_cave_sounds, list(
	'sound/effects/creak1.ogg',
	'sound/effects/creak3.ogg',
	'sound/effects/wind/wind_2_1.ogg',
	'sound/effects/wind/wind_3_1.ogg',
	'sound/effects/wind/wind_4_1.ogg',
	'sound/soundscape/rocksfalling1.ogg',
	'sound/soundscape/rocksfalling2.ogg',
))

/area/imprint
	/// Name of the GLOB list of random sounds heard here, or null for none.
	var/imprint_sound_list = "imprint_station_sounds"
	/// A track played once per player, the first time they step into this area. Subareas inherit it but share the
	/// parent's track, so moving between them doesn't replay it.
	var/imprint_entry_theme

/area/imprint/caves
	imprint_sound_list = "imprint_cave_sounds"

/area/imprint/outside
	imprint_sound_list = "imprint_cave_sounds"

/area/imprint/safe
	imprint_sound_list = null

/area/imprint/void
	imprint_sound_list = null

/area/imprint/hollow
	imprint_sound_list = null

/datum/component/imprint_coherence
	/// world.time of the next random sound.
	var/next_random_sound = 0
	/// world.time the player last saw something hostile.
	var/last_threat_seen = 0
	/// The threat theme is playing (or fading in).
	var/threat_playing = FALSE
	/// Current volume of the threat theme, before the player's ambience volume setting.
	var/threat_volume = 0
	/// The theme picked for the current encounter.
	var/threat_sound
	/// Bumped on every fade, so a newer fade cancels an older one.
	var/threat_fade_token = 0
	/// Entry themes this player has already heard.
	var/list/heard_entry_themes = list()
	/// The area the player was last in, to spot crossings.
	var/area/last_area

/// Called once a second by the controller.
/datum/component/imprint_coherence/proc/update_soundscape()
	if(!owner?.client || owner.stat == DEAD || broken || GLOB.imprint.ending_played)
		if(threat_playing)
			stop_threat(fade = FALSE)
		return
	play_random_sound()
	update_threat()

/datum/component/imprint_coherence/proc/play_random_sound()
	if(!next_random_sound)
		next_random_sound = world.time + rand(IMPRINT_RANDOM_SOUND_MIN, IMPRINT_RANDOM_SOUND_MAX) / 2
		return
	if(world.time < next_random_sound)
		return
	next_random_sound = world.time + rand(IMPRINT_RANDOM_SOUND_MIN, IMPRINT_RANDOM_SOUND_MAX)
	var/area/imprint/here = get_area(owner)
	if(!istype(here) || !here.imprint_sound_list)
		return
	var/list/sounds = GLOB.vars[here.imprint_sound_list]
	if(!length(sounds))
		return
	// Somewhere a few tiles off in a random direction, so it has a side and a distance.
	var/turf/centre = get_turf(owner)
	var/distance = rand(3, 7)
	var/turf/origin = locate(clamp(centre.x + rand(-distance, distance), 1, world.maxx), clamp(centre.y + rand(-distance, distance), 1, world.maxy), centre.z)
	playsound_client(owner.client, pick(sounds), origin || centre, rand(30, 50), TRUE, VOLUME_AMB)

// ---------------------------------------------------------------------------
// Threat theme

/// Something that is trying to hurt the player, alive, and in view.
/datum/component/imprint_coherence/proc/threat_in_view()
	if(istype(get_area(owner), /area/imprint/safe))
		return FALSE
	for(var/mob/living/carbon/human/other in view(7, owner))
		if(other.stat == DEAD || other == owner)
			continue
		if(other.faction == FACTION_IMPRINT_CORRUPTED)
			return TRUE
		if(other.faction == FACTION_IMPRINT_JOES && GLOB.imprint.surge_active)
			return TRUE
	return FALSE

/datum/component/imprint_coherence/proc/update_threat()
	if(threat_in_view())
		last_threat_seen = world.time
		if(!threat_playing)
			start_threat()
		return
	if(threat_playing && world.time - last_threat_seen > IMPRINT_THREAT_LINGER)
		stop_threat()

/datum/component/imprint_coherence/proc/start_threat()
	threat_playing = TRUE
	// A fresh start picks a new theme. Coming back during a fade-out keeps the one already playing.
	if(threat_volume <= 0 || !threat_sound)
		// A threat cuts off any entry theme, so two tracks never play over each other.
		SEND_SOUND(owner, sound(null, channel = IMPRINT_SOUND_CHANNEL_THEME))
		threat_sound = pick(IMPRINT_SOUND_THREATS)
		SEND_SOUND(owner, sound(threat_sound, repeat = TRUE, wait = FALSE, volume = 0, channel = IMPRINT_SOUND_CHANNEL_THREAT))
	INVOKE_ASYNC(src, PROC_REF(fade_threat), IMPRINT_THREAT_VOLUME, IMPRINT_THREAT_FADE_IN)

/datum/component/imprint_coherence/proc/stop_threat(fade = TRUE)
	threat_playing = FALSE
	if(fade && owner?.client)
		INVOKE_ASYNC(src, PROC_REF(fade_threat), 0, IMPRINT_THREAT_FADE_OUT)
		return
	threat_fade_token++
	threat_volume = 0
	if(owner)
		SEND_SOUND(owner, sound(null, channel = IMPRINT_SOUND_CHANNEL_THREAT))

/// Moves the theme's volume to target over duration, in small steps.
/datum/component/imprint_coherence/proc/fade_threat(target, duration)
	var/token = ++threat_fade_token
	var/start = threat_volume
	var/steps = max(1, round(duration / (0.2 SECONDS)))
	for(var/step in 1 to steps)
		sleep(duration / steps)
		if(token != threat_fade_token || QDELETED(src) || !owner?.client)
			return
		threat_volume = start + (target - start) * step / steps
		var/pref = owner.client.volume_preferences ? owner.client.volume_preferences[VOLUME_AMB] : 1
		var/sound/update = sound(threat_sound, repeat = TRUE, wait = FALSE, volume = threat_volume * pref, channel = IMPRINT_SOUND_CHANNEL_THREAT)
		update.status = SOUND_UPDATE
		SEND_SOUND(owner, update)
	if(target <= 0)
		threat_volume = 0
		SEND_SOUND(owner, sound(null, channel = IMPRINT_SOUND_CHANNEL_THREAT))

// ---------------------------------------------------------------------------
// No "psychotic" filter when knocked out: it is the same muffled sound the op is avoiding everywhere else.

/mob/living/carbon/human/on_knockedout_trait_gain(datum/source)
	SIGNAL_HANDLER
	. = ..()
	if(GLOB.imprint?.active && sound_environment_override == SOUND_ENVIRONMENT_PSYCHOTIC)
		sound_environment_override = SOUND_ENVIRONMENT_NONE
		client?.soundOutput?.update_mob_environment_override()

// ---------------------------------------------------------------------------
// Entry themes.

/area/imprint/hub
	imprint_entry_theme = IMPRINT_SOUND_THEME_HUB

/area/imprint/habitation
	imprint_entry_theme = IMPRINT_SOUND_THEME_HABITATION

/// Called on every step. Plays an area's entry theme the first time this player crosses into it.
/datum/component/imprint_coherence/proc/check_entry_theme()
	var/area/imprint/here = get_area(owner)
	if(here == last_area)
		return
	var/area/imprint/came_from = last_area
	last_area = here
	if(!istype(here) || !here.imprint_entry_theme || !owner.client || !is_active() || GLOB.imprint.ending_played)
		return
	// Moving between a wing and its own subareas isn't entering it.
	if(istype(came_from) && came_from.imprint_entry_theme == here.imprint_entry_theme)
		return
	if(here.imprint_entry_theme in heard_entry_themes)
		return
	// Mid-encounter, the threat theme wins. The entry theme waits for the next time they come in.
	if(threat_playing)
		return
	heard_entry_themes += here.imprint_entry_theme
	var/pref = owner.client.volume_preferences ? owner.client.volume_preferences[VOLUME_AMB] : 1
	SEND_SOUND(owner, sound(here.imprint_entry_theme, repeat = FALSE, wait = FALSE, volume = IMPRINT_THEME_VOLUME * pref, channel = IMPRINT_SOUND_CHANNEL_THEME))
