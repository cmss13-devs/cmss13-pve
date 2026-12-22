// The corrupted: earlier imprint batches wearing the players' faces, and the station's Working Joes.

// ---------------------------------------------------------------------------
// Templates: each player's look, captured at spawn

/datum/imprint_template
	var/real_name
	var/datum/imprint_role/role
	var/gender
	var/age
	var/skin_color
	var/body_type
	var/body_size
	var/r_eyes
	var/g_eyes
	var/b_eyes
	var/r_hair
	var/g_hair
	var/b_hair
	var/r_facial
	var/g_facial
	var/b_facial
	var/r_skin
	var/g_skin
	var/b_skin
	var/h_style
	var/f_style
	var/grad_style
	var/r_gradient
	var/g_gradient
	var/b_gradient
	/// The player's speech log (the same list their coherence component writes to).
	var/list/speech_log

/datum/imprint_template/New(mob/living/carbon/human/source, datum/imprint_role/role)
	. = ..()
	src.role = role
	real_name = source.real_name
	gender = source.gender
	age = source.age
	skin_color = source.skin_color
	body_type = source.body_type
	body_size = source.body_size
	r_eyes = source.r_eyes
	g_eyes = source.g_eyes
	b_eyes = source.b_eyes
	r_hair = source.r_hair
	g_hair = source.g_hair
	b_hair = source.b_hair
	r_facial = source.r_facial
	g_facial = source.g_facial
	b_facial = source.b_facial
	r_skin = source.r_skin
	g_skin = source.g_skin
	b_skin = source.b_skin
	h_style = source.h_style
	f_style = source.f_style
	grad_style = source.grad_style
	r_gradient = source.r_gradient
	g_gradient = source.g_gradient
	b_gradient = source.b_gradient
	var/datum/component/imprint_coherence/coherence = source.GetComponent(/datum/component/imprint_coherence)
	speech_log = coherence ? coherence.speech_log : list()

/datum/imprint_template/proc/apply_to(mob/living/carbon/human/target)
	target.gender = gender
	target.age = age
	target.skin_color = skin_color
	target.body_type = body_type
	target.body_size = body_size
	target.r_eyes = r_eyes
	target.g_eyes = g_eyes
	target.b_eyes = b_eyes
	target.r_hair = r_hair
	target.g_hair = g_hair
	target.b_hair = b_hair
	target.r_facial = r_facial
	target.g_facial = g_facial
	target.b_facial = b_facial
	target.r_skin = r_skin
	target.g_skin = g_skin
	target.b_skin = b_skin
	target.h_style = h_style
	target.f_style = f_style
	target.grad_style = grad_style
	target.r_gradient = r_gradient
	target.g_gradient = g_gradient
	target.b_gradient = b_gradient
	target.real_name = real_name
	target.name = real_name
	target.update_body()
	target.update_hair()
	target.regenerate_icons()

/// A line this person once said, or something from their memories if they have said nothing yet.
/datum/imprint_template/proc/pick_line()
	if(length(speech_log))
		return pick(speech_log)
	var/list/fallback = splittext(role?.cold_open_text || "...", ". ")
	return pick(fallback)

// ---------------------------------------------------------------------------
// Corrupted copies

/obj/item/clothing/under/colonist/boilersuit/imprint/batch
	desc = "A plain work jumpsuit, stiff with old stains."

/// Spawns a hostile copy of a player. batch is 1 to 6; armed gives them a revolver.
/proc/imprint_spawn_corrupted(datum/imprint_template/template, turf/where, batch, armed = FALSE)
	if(!template || !where)
		return
	if(!batch)
		batch = rand(1, 6)
	var/mob/living/carbon/human/copy = new(where)
	copy.create_hud() // a mob without a HUD cannot equip anything
	copy.set_species(SPECIES_IMPRINT)
	template.apply_to(copy)
	var/obj/item/clothing/under/colonist/boilersuit/imprint/batch/suit = new(copy)
	suit.desc += " The size tag inside the collar reads <i>B-0[batch]</i>."
	copy.equip_to_slot_or_del(suit, WEAR_BODY)
	copy.equip_to_slot_or_del(new /obj/item/clothing/shoes/white(copy), WEAR_FEET)
	var/obj/item/weapon/gun/revolver/small/gun
	if(armed)
		gun = new(copy)
		copy.equip_to_slot_or_del(gun, WEAR_R_HAND)
	copy.set_languages(list(LANGUAGE_ENGLISH))
	copy.faction = FACTION_IMPRINT_CORRUPTED
	copy.faction_group = list(FACTION_IMPRINT_CORRUPTED)
	var/datum/component/human_ai/ai_component = copy.AddComponent(/datum/component/human_ai)
	ai_component?.ai_brain?.has_nightvision = TRUE
	ai_component?.ai_brain?.appraise_inventory()
	// The AI only notices guns it picks up or finds in suit storage. This one was put in its hand before the AI
	// existed, so hand it over explicitly or it never shoots.
	if(gun && !QDELETED(gun))
		ai_component?.ai_brain?.set_primary_weapon(gun)
	copy.AddComponent(/datum/component/imprint_corrupted, template, batch)
	// Same walking pace as the players, a little slower, so a careful group can always get away.
	imprint_force_walk(copy)
	copy.speed = 1
	copy.AddComponent(/datum/component/imprint_wanderer, 8, GLOB.imprint_copy_emotes)
	return copy

/datum/component/imprint_corrupted
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/datum/imprint_template/template
	var/batch = 1
	var/rise_timer
	var/next_line = 0

/datum/component/imprint_corrupted/Initialize(datum/imprint_template/template, batch)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	src.template = template
	src.batch = batch
	next_line = world.time + rand(10, 30) SECONDS
	START_PROCESSING(SSobj, src)

/datum/component/imprint_corrupted/Destroy(force, silent)
	STOP_PROCESSING(SSobj, src)
	deltimer(rise_timer)
	template = null
	return ..()

/datum/component/imprint_corrupted/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MOB_DEATH, PROC_REF(on_death))
	RegisterSignal(parent, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))

/datum/component/imprint_corrupted/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_MOB_DEATH, COMSIG_PARENT_EXAMINE))

/datum/component/imprint_corrupted/process(delta_time)
	var/mob/living/carbon/human/copy = parent
	if(copy.stat != CONSCIOUS || world.time < next_line)
		return
	var/players_near = FALSE
	for(var/mob/living/carbon/human/player in view(7, copy))
		if(player.faction == FACTION_IMPRINT)
			players_near = TRUE
			break
	if(!players_near)
		next_line = world.time + 10 SECONDS
		return
	next_line = world.time + rand(15, 40) SECONDS
	var/line = template?.pick_line()
	if(line)
		INVOKE_ASYNC(copy, TYPE_PROC_REF(/mob/living/carbon/human, say), corrupt_text(line, 4))

/datum/component/imprint_corrupted/proc/on_examine(datum/source, mob/user, list/examine_text)
	SIGNAL_HANDLER
	examine_text += SPAN_DANGER("[source.p_their(TRUE)] eyes do not quite track you. [source.p_they(TRUE)] look[source.p_s()] exactly like [template?.real_name || "someone you know"].")

/datum/component/imprint_corrupted/proc/on_death(datum/source)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/copy = parent
	if(!can_rise(copy))
		return
	rise_timer = addtimer(CALLBACK(src, PROC_REF(rise)), rand(IMPRINT_RISE_MIN, IMPRINT_RISE_MAX), TIMER_STOPPABLE)

/// A copy stays down if its head is gone or its body is burned badly enough.
/datum/component/imprint_corrupted/proc/can_rise(mob/living/carbon/human/copy)
	if(QDELETED(copy))
		return FALSE
	var/obj/limb/head = copy.get_limb("head")
	if(!head || (head.status & LIMB_DESTROYED))
		return FALSE
	if(copy.getFireLoss() >= 120)
		return FALSE
	return TRUE

/datum/component/imprint_corrupted/proc/rise()
	rise_timer = null
	var/mob/living/carbon/human/copy = parent
	if(copy.stat != DEAD || !can_rise(copy))
		return
	copy.revive()
	copy.visible_message(SPAN_DANGER("[copy]'s fingers twitch. Then, slowly, [copy.p_they()] sit[copy.p_s()] up."), null, null, 7)
	playsound(copy, 'sound/effects/creak1.ogg', 40, TRUE)

// ---------------------------------------------------------------------------
// Working Joes

/datum/equipment_preset/synth/working_joe/imprint
	name = "Imprint - Kessler Deep Working Joe"
	flags = IMPRINT_PRESET_EXTRA
	faction = FACTION_IMPRINT_JOES
	faction_group = list(FACTION_IMPRINT_JOES)

/// The stock Joe preset clears underwear, but synthetic species still draw it, so update_body runtimes on every
/// redraw. Give them valid (hidden) underwear instead.
/datum/equipment_preset/synth/working_joe/imprint/load_gear(mob/living/carbon/human/new_human)
	. = ..()
	var/list/underwear_list = new_human.gender == MALE ? GLOB.underwear_m : GLOB.underwear_f
	var/list/undershirt_list = new_human.gender == MALE ? GLOB.undershirt_m : GLOB.undershirt_f
	new_human.underwear = underwear_list[1]
	new_human.undershirt = undershirt_list[1]

/// Spawns a maintenance Working Joe under AI control when the round starts.
/obj/effect/landmark/imprint_joe
	name = "imprint working joe spawn"
	icon_state = "x3"

/obj/effect/landmark/imprint_joe/Initialize(mapload, ...)
	. = ..()
	GLOB.imprint_joe_spawns += src

/obj/effect/landmark/imprint_joe/Destroy()
	GLOB.imprint_joe_spawns -= src
	return ..()

GLOBAL_LIST_EMPTY(imprint_joe_spawns)

/proc/imprint_spawn_joe(turf/where)
	var/mob/living/carbon/human/joe = new(where)
	arm_equipment(joe, /datum/equipment_preset/synth/working_joe/imprint, TRUE, FALSE)
	// No toolbelt, satchel or jack for the players to take: nothing on a Joe is worth looting.
	imprint_strip_for_scarcity(joe)
	var/datum/component/human_ai/ai_component = joe.AddComponent(/datum/component/human_ai)
	ai_component?.ai_brain?.has_nightvision = TRUE
	ai_component?.ai_brain?.appraise_inventory()
	imprint_force_walk(joe)
	joe.AddComponent(/datum/component/imprint_wanderer, 6, GLOB.imprint_joe_emotes)
	return joe

// ---------------------------------------------------------------------------
// AI factions

/datum/human_ai_faction/imprint_corrupted
	faction = FACTION_IMPRINT_CORRUPTED
	friendly_factions = list(FACTION_IMPRINT_JOES)
	enter_combat_lines = list("There you are.", "I remember you.", "Why are you wearing my face?", "We were looking for you.")
	exit_combat_lines = list("Where did you go?", "Come back.", "It's alright. It's quiet now.")
	squad_member_death_lines = list("...", "Again.", "Get up.")

/datum/human_ai_faction/imprint_joes
	faction = FACTION_IMPRINT_JOES
	friendly_factions = list(FACTION_IMPRINT_CORRUPTED)
	neutral_factions = list(FACTION_IMPRINT)
	enter_combat_lines = list("You are not authorised to be here.", "Please remain calm.", "Hostility is not permitted.")
	exit_combat_lines = list("Order has been restored.", "Returning to scheduled maintenance.")

/// During a surge the Joes stop tolerating the crew. Hooked up by the controller.
/datum/imprint_controller/proc/set_joes_hostile(hostile)
	var/datum/human_ai_faction/joes = SShuman_ai.human_ai_factions[FACTION_IMPRINT_JOES]
	if(!joes)
		return
	if(hostile)
		joes.remove_neutral_faction(FACTION_IMPRINT)
	else
		joes.add_neutral_faction(FACTION_IMPRINT)
