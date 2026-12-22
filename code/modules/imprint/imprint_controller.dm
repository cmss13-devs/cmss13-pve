// The Imprint operation's central state. One instance, created at world start; it stays idle until the
// first imprint player is registered.

GLOBAL_DATUM_INIT(imprint, /datum/imprint_controller, new)

/datum/imprint_controller
	/// Current act, 1 to 3.
	var/act = 1
	/// Maximum coherence for each act.
	var/list/act_caps = list(100, 85, 70)
	/// Whether the players have learned they are synthetic.
	var/revealed = FALSE
	/// If TRUE, the reveal fires on its own the first time an imprint bleeds.
	var/auto_reveal = TRUE
	/// If TRUE, coherence does not drain (recovery still works). GM safety net.
	var/drain_frozen = FALSE
	/// If TRUE, a Hum surge is in progress.
	var/surge_active = FALSE

	/// Every living imprint player's coherence component.
	var/list/datum/component/imprint_coherence/coherence_list = list()
	/// Role keys not yet dealt this round.
	var/list/role_pool
	/// Role key -> /datum/imprint_role
	var/list/roles = list()
	/// real_name -> /datum/imprint_template, captured when each player spawns.
	var/list/templates = list()
	/// Recording terminal logs: list of list("speaker", "message").
	var/list/recorded_logs = list()
	/// All memory broadcasters on the map.
	var/list/obj/structure/imprint_broadcaster/broadcasters = list()
	/// Frequency the Hum lives on.
	var/hum_frequency = 1473
	/// Time accumulated towards the next coherence tick.
	var/tick_progress = 0
	/// Has this controller started processing?
	var/active = FALSE

/datum/imprint_controller/New()
	. = ..()
	for(var/role_path in subtypesof(/datum/imprint_role))
		var/datum/imprint_role/role = new role_path
		roles[role.key] = role
	reset_role_pool()

/datum/imprint_controller/proc/activate()
	if(active)
		return
	active = TRUE
	START_PROCESSING(SSprocessing, src)
	return_observers_to_lobby()

/datum/imprint_controller/process(delta_time)
	void_echoes()
	for(var/datum/component/imprint_coherence/coherence as anything in coherence_list)
		coherence.update_soundscape()
	tick_progress += delta_time SECONDS
	if(tick_progress < IMPRINT_TICK)
		return
	tick_progress = 0
	for(var/datum/component/imprint_coherence/coherence as anything in coherence_list)
		coherence.tick()

/datum/imprint_controller/proc/get_cap()
	return act_caps[clamp(act, 1, length(act_caps))]

/datum/imprint_controller/proc/set_act(new_act)
	act = clamp(new_act, 1, length(act_caps))
	for(var/datum/component/imprint_coherence/coherence as anything in coherence_list)
		coherence.adjust(0) // re-clamps to the new cap
	message_admins("Imprint: act set to [act].")

// ---------------------------------------------------------------------------
// Roles

/datum/imprint_controller/proc/reset_role_pool()
	role_pool = list()
	for(var/key in roles)
		var/datum/imprint_role/role = roles[key]
		role.taken = FALSE
		if(!role.reserve)
			role_pool += key

/// Picks a random undealt role. The reserve role (the quartermaster, whose cradle is otherwise empty) is only
/// dealt once every other role is taken. Returns null when every role is taken.
/datum/imprint_controller/proc/deal_role()
	var/datum/imprint_role/role
	if(length(role_pool))
		role = roles[pick_n_take(role_pool)]
	else
		for(var/key in roles)
			var/datum/imprint_role/reserve_role = roles[key]
			if(reserve_role.reserve && !reserve_role.taken)
				role = reserve_role
				break
	if(role)
		role.taken = TRUE
		if(role.reserve)
			SEND_GLOBAL_SIGNAL(COMSIG_GLOB_IMPRINT_RESERVE_DEALT, role)
	return role

// ---------------------------------------------------------------------------
// Players

/datum/imprint_controller/proc/register_player(mob/living/carbon/human/player, datum/imprint_role/role)
	activate()
	player.AddComponent(/datum/component/imprint_coherence, role)
	imprint_force_walk(player)
	// Equipment happens before the job code moves the player to their spawn point, so wait a tick.
	addtimer(CALLBACK(src, PROC_REF(place_in_cradle), player, role), 1)
	var/datum/imprint_template/template = capture_template(player, role)
	place_originals(template)

/datum/imprint_controller/proc/capture_template(mob/living/carbon/human/player, datum/imprint_role/role)
	var/datum/imprint_template/template = new(player, role)
	templates[player.real_name] = template
	return template

/// Living, unbroken imprint players.
/datum/imprint_controller/proc/get_players()
	var/list/players = list()
	for(var/datum/component/imprint_coherence/coherence as anything in coherence_list)
		if(!QDELETED(coherence.owner) && coherence.is_active())
			players += coherence.owner
	return players

// ---------------------------------------------------------------------------
// The reveal

/datum/imprint_controller/proc/fire_reveal(mob/source)
	if(revealed)
		return
	revealed = TRUE
	message_admins("Imprint: the reveal has fired[source ? " (first wound: [key_name_admin(source)])" : ""].")
	for(var/mob/living/carbon/human/player as anything in get_players())
		var/datum/species/synthetic/imprint/species = player.species
		if(istype(species))
			species.on_reveal(player)
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(imprint_cutscene_reveal), player)

// ---------------------------------------------------------------------------
// Hum surges

/datum/imprint_controller/proc/start_surge(length = IMPRINT_SURGE_LENGTH)
	if(surge_active)
		return
	surge_active = TRUE
	message_admins("Imprint: Hum surge started.")
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_IMPRINT_SURGE, TRUE)
	set_joes_hostile(TRUE)
	for(var/datum/component/imprint_coherence/coherence as anything in coherence_list)
		if(!coherence.is_active())
			continue
		coherence.adjust(-15, TRUE)
		coherence.update_hum()
		to_chat(coherence.owner, SPAN_HIGHDANGER("Every radio on the station opens at once, and the same low note pours out of all of them."))
	for(var/obj/structure/machinery/light/light in GLOB.machines)
		if(!is_ground_level(light.z) || prob(50))
			continue
		INVOKE_ASYNC(light, TYPE_PROC_REF(/obj/structure/machinery/light, flicker), rand(4, 8))
	addtimer(CALLBACK(src, PROC_REF(end_surge)), length)

/datum/imprint_controller/proc/end_surge()
	if(!surge_active)
		return
	surge_active = FALSE
	set_joes_hostile(FALSE)
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_IMPRINT_SURGE, FALSE)
	for(var/datum/component/imprint_coherence/coherence as anything in coherence_list)
		coherence.update_hum()
	message_admins("Imprint: Hum surge ended.")

// ---------------------------------------------------------------------------
// The station PA

/// A station PA message: a chime and a line of text to every imprint player.
/datum/imprint_controller/proc/pa_announce(text)
	for(var/mob/living/carbon/human/player as anything in get_players())
		if(!player.client)
			continue
		playsound_client(player.client, 'sound/misc/notice2.ogg', null, 50)
		to_chat(player, "<span class='big' style='color:#b8c98a'><b>STATION PA:</b> [text]</span>")

/// Plays once, after the players wake. Orients them without telling them what they are.
/datum/imprint_controller/proc/pa_welcome()
	pa_announce("\"Good morning, Kessler Deep! Print lot B-07 is complete. Welcome back to work. Please report to your supervisor for today's duties. Feeling foggy? That's perfectly normal after printing. Remember: a rested mind is a coherent mind. Shielded rest alcoves are marked in amber, in every wing. Have a productive shift.\"")
	for(var/mob/living/carbon/human/player as anything in get_players())
		to_chat(player, SPAN_NOTICE("<i>The recording clicks off. It sounds like it has been playing to an empty station for a very long time.</i>"))

/datum/imprint_controller/proc/spawn_crew_corpses()
	for(var/obj/effect/landmark/imprint_crew_corpse/spot as anything in GLOB.imprint_crew_corpse_spots)
		spot.spawn_corpse()
