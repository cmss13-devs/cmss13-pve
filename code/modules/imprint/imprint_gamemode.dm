// Game mode, the ??? job, and the roles it deals.

/datum/game_mode/imprint
	name = "Imprint"
	config_tag = "Imprint"
	required_players = 0
	votable = FALSE
	toggleable_flags = MODE_NO_JOIN_AS_XENO|MODE_HARDCORE_PERMA|MODE_DISABLE_FS_PORTRAIT
	static_comms_amount = 0
	/// The dead crew are spawned by the op's own landmarks (dressing.dm), stripped of storage. No stock corpses.
	corpses_to_spawn = 0
	requires_comms = FALSE
	role_mappings = list(/datum/job/imprint = JOB_IMPRINT)

/datum/game_mode/imprint/get_roles_list()
	return list(JOB_IMPRINT)

/datum/game_mode/imprint/post_setup()
	. = ..()
	GLOB.imprint.activate()
	for(var/obj/effect/landmark/imprint_joe/joe_spot as anything in GLOB.imprint_joe_spawns)
		imprint_spawn_joe(get_turf(joe_spot))
	// Players are equipped before post_setup, so their faces exist to put on the dead.
	GLOB.imprint.spawn_batch_corpses()
	GLOB.imprint.place_spare_keycard()
	GLOB.imprint.spawn_crew_corpses()
	// After the cold open has played: the station's recorded welcome, still running for nobody.
	addtimer(CALLBACK(GLOB.imprint, TYPE_PROC_REF(/datum/imprint_controller, pa_welcome)), 50 SECONDS)
	message_admins("Imprint: the operation is live. [length(GLOB.imprint_joe_spawns)] Working Joes spawned. Use the Game Master.Imprint verbs to run it.")

/datum/game_mode/imprint/announce()
	return

/datum/game_mode/imprint/announce_bioscans()
	return

/datum/game_mode/imprint/check_queen_status()
	return

/datum/game_mode/imprint/check_win()
	return

/datum/game_mode/imprint/check_finished()
	return round_finished

// ---------------------------------------------------------------------------
// The ??? job

/datum/job/imprint
	title = JOB_IMPRINT
	total_positions = 7
	spawn_positions = 7
	supervisors = "no one"
	selection_class = "job_other"
	flags_startup_parameters = ROLE_NO_ACCOUNT
	gear_preset = /datum/equipment_preset/imprint
	gets_emergency_kit = FALSE
	// The batch wakes together. Late arrivals would land in a cradle mid-op with no cold open timing or role balance;
	// a GM who wants to add someone can still equip them with the "Imprint (base)" preset, which deals a role.
	late_joinable = FALSE
	minimum_playtime_as_job = 0

/datum/job/imprint/set_spawn_positions(count)
	spawn_positions = initial(spawn_positions)

/datum/job/imprint/get_whitelist_status(client/player)
	return WHITELIST_NORMAL

/// No "You are a ???" banner: the cold open cutscene introduces the player instead.
/datum/job/imprint/announce_entry_message(mob/living/carbon/human/new_human, datum/money_account/account, whitelist_status)
	set waitfor = FALSE
	sleep(1 SECONDS)
	if(!new_human?.client)
		return
	var/datum/component/imprint_coherence/coherence = new_human.GetComponent(/datum/component/imprint_coherence)
	imprint_cutscene_cold_open(new_human, coherence?.role)

/datum/job/imprint/generate_entry_conditions(mob/living/carbon/human/new_human, whitelist_status)
	. = ..()
	new_human.nutrition = NUTRITION_NORMAL

/// Spawn landmark for imprint players: place one in each cradle.
/obj/effect/landmark/start/imprint
	name = "imprint cradle spawn"
	icon_state = "x"
	job = /datum/job/imprint

// ---------------------------------------------------------------------------
// Roles

/datum/imprint_role
	/// Internal key (IMPRINT_ROLE_*).
	var/key
	/// What the player is told they are.
	var/display_name
	/// What the role's original knew. Shown to the GM, not the player.
	var/gm_note
	/// Equipment preset path.
	var/preset
	/// Only dealt to a seventh player. Otherwise this role's cradle starts empty.
	var/reserve = FALSE
	/// Has this role been dealt this round?
	var/taken = FALSE
	/// The opening memory shown in the cold open.
	var/cold_open_text = "You remember your last morning. It was an ordinary morning."

/datum/imprint_role/administrator
	key = IMPRINT_ROLE_ADMIN
	display_name = "Station Administrator"
	gm_note = "Who ordered the deep drilling, and why."
	preset = /datum/equipment_preset/imprint/administrator
	cold_open_text = "You remember signing the drilling order. Your hand was steady. Head office wanted results by the end of the quarter, and you wanted to go home."

/datum/imprint_role/medic
	key = IMPRINT_ROLE_MEDIC
	display_name = "Field Medic"
	gm_note = "What happened to the first exposed crew."
	preset = /datum/equipment_preset/imprint/medic
	cold_open_text = "You remember the first patient who stopped sleeping. You wrote 'stress' on the chart. You remember the smell of the infirmary coffee."

/datum/imprint_role/tech
	key = IMPRINT_ROLE_TECH
	display_name = "Maintenance Technician"
	gm_note = "The vent routes and the old service shafts."
	preset = /datum/equipment_preset/imprint/tech
	cold_open_text = "You remember the noise in the pipes. Not the pumps. Something under the pumps, keeping time."

/datum/imprint_role/security
	key = IMPRINT_ROLE_SECURITY
	display_name = "Security Officer"
	gm_note = "The lockdown codes; who they shot."
	preset = /datum/equipment_preset/imprint/security
	cold_open_text = "You remember the weight of your revolver on your hip. You remember thinking, this morning, that you had never once drawn it."

/datum/imprint_role/comms
	key = IMPRINT_ROLE_COMMS
	display_name = "Communications Operator"
	gm_note = "The broadcast schedule and the signal's frequency."
	preset = /datum/equipment_preset/imprint/comms
	cold_open_text = "You remember the tone on the dead channel. Low. Patient. You wrote the frequency down so you would stop listening to it."

/datum/imprint_role/geologist
	key = IMPRINT_ROLE_GEOLOGIST
	display_name = "Xenogeologist"
	gm_note = "What was found at the bottom of the bore."
	preset = /datum/equipment_preset/imprint/geologist
	cold_open_text = "You remember the core sample coming up warm. Ice two kilometres down should not be warm."

/datum/imprint_role/quartermaster
	key = IMPRINT_ROLE_QUARTERMASTER
	display_name = "Quartermaster"
	gm_note = "Where the station hid food and fuel. Normally unplayed: this cradle starts empty."
	preset = /datum/equipment_preset/imprint/quartermaster
	reserve = TRUE
	cold_open_text = "You remember counting ration tins. Forty years of rations, for twelve people, and you remember thinking it would never be enough."

// ---------------------------------------------------------------------------
// No spectators. The op depends on players not knowing what's around the corner, so nobody but the GMs may watch.
// Players who die or break are still ghosts (the broken ones speak through the noise), but nobody can join as an
// observer from the lobby, and the living can't ghost out to look around.

/// Is this client barred from observing? TRUE for anyone without event rights while Imprint is (or is about to be) on.
/proc/imprint_blocks_observing(client/target)
	if(!target || check_client_rights(target, R_EVENT, FALSE))
		return FALSE
	return GLOB.imprint?.active || istype(SSticker?.mode, /datum/game_mode/imprint) || GLOB.master_mode == "Imprint"

/// Sends anyone who chose Observe before the round started back to the lobby.
/datum/imprint_controller/proc/return_observers_to_lobby()
	for(var/mob/dead/observer/ghost as anything in GLOB.observer_list.Copy())
		if(!ghost.client || !ghost.started_as_observer || !imprint_blocks_observing(ghost.client))
			continue
		var/mob/new_player/lobby = new()
		lobby.key = ghost.key
		lobby.client?.change_view(GLOB.world_view_size)
		to_chat(lobby, SPAN_WARNING("Observing is disabled during this operation. Only the game masters can watch."))
		qdel(ghost)

/mob/living/carbon/human/do_ghost()
	if(stat != DEAD && imprint_blocks_observing(client))
		to_chat(src, SPAN_WARNING("You can't ghost out during this operation: it would let you see the whole station. If you need to leave, tell the GM (adminhelp) and log out; your body stays where it is."))
		return
	return ..()
