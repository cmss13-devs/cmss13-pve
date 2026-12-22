// Breaking: what happens at zero coherence. The player has a short window to be stabilised; otherwise their
// body turns hostile under AI control and the player becomes the Hum's voice.

/datum/component/imprint_coherence
	/// Timer for the end of the break window.
	var/break_timer

/datum/component/imprint_coherence/proc/start_break()
	if(breaking || broken || !is_active())
		return
	breaking = TRUE
	owner.overlay_fullscreen("imprint_break", /atom/movable/screen/fullscreen/imprint_break)
	to_chat(owner, SPAN_HIGHDANGER("You can hear it clearly now."))
	owner.visible_message(SPAN_DANGER("[owner] shudders violently and goes rigid."), null, null, 5)
	owner.drop_held_items()
	owner.emote("scream")
	message_admins("Imprint: [key_name_admin(owner)] is breaking. [IMPRINT_BREAK_WINDOW / 10] seconds to stabilise.")
	break_timer = addtimer(CALLBACK(src, PROC_REF(finish_break)), IMPRINT_BREAK_WINDOW, TIMER_STOPPABLE)

/// Pulls a breaking player back. Returns TRUE if they were breaking.
/datum/component/imprint_coherence/proc/stabilise()
	if(!breaking)
		return FALSE
	deltimer(break_timer)
	break_timer = null
	breaking = FALSE
	owner.clear_fullscreen("imprint_break", 20)
	coherence = 0
	set_coherence(IMPRINT_STABILISE_RESTORE)
	to_chat(owner, SPAN_NOTICE("The noise recedes. Not gone. Further away."))
	message_admins("Imprint: [key_name_admin(owner)] was stabilised.")
	return TRUE

/datum/component/imprint_coherence/proc/finish_break()
	if(broken)
		return
	deltimer(break_timer)
	break_timer = null
	breaking = FALSE
	broken = TRUE
	clear_images()
	clear_effects()

	for(var/mob/living/carbon/human/witness as anything in GLOB.imprint.get_players())
		if(witness == owner || !(witness in viewers(7, owner)))
			continue
		var/datum/component/imprint_coherence/witness_coherence = witness.GetComponent(/datum/component/imprint_coherence)
		witness_coherence?.adjust(-20)

	var/mob/living/carbon/human/body = owner
	var/player_ckey = body.ckey
	var/mob/dead/observer/ghost = body.ghostize(FALSE)
	if(ghost)
		GLOB.imprint.grant_hum_voice(ghost)
	if(player_ckey)
		GLOB.imprint.broken_ckeys[player_ckey] = body.real_name

	body.faction = FACTION_IMPRINT_CORRUPTED
	body.faction_group = list(FACTION_IMPRINT_CORRUPTED)
	var/datum/component/human_ai/ai_component = body.AddComponent(/datum/component/human_ai)
	ai_component?.ai_brain?.has_nightvision = TRUE
	body.speed = 1
	body.AddComponent(/datum/component/imprint_wanderer, 8, GLOB.imprint_copy_emotes)
	body.visible_message(SPAN_DANGER("[body] stops shaking. [body.p_they(TRUE)] turn[body.p_s()] slowly to look at you."), null, null, 7)
	message_admins("Imprint: [key_name_admin(body)] has broken. Their body is now hostile.")

// ---------------------------------------------------------------------------
// The Hum's voice

/datum/imprint_controller
	/// ckey -> real_name of players who broke. Used by the Return ending.
	var/list/broken_ckeys = list()
	/// ckeys allowed to speak as the Hum.
	var/list/hum_voices = list()

/datum/imprint_controller/proc/grant_hum_voice(mob/dead/observer/ghost)
	if(!ghost?.ckey)
		return
	hum_voices |= ghost.ckey
	add_verb(ghost.client, list(/client/proc/imprint_hum_speak, /client/proc/imprint_hum_suggest))
	to_chat(ghost, SPAN_HIGHDANGER("Your body is not yours any more."))
	to_chat(ghost, SPAN_NOTICE("You are part of the noise under the ice now. You can speak through it with <b>Speak through the noise</b>: anyone tuned to 147.3 hears you, and during a surge everyone does. You can whisper ideas for hallucinations to the GM with <b>Suggest to the GM</b>. Stay in character, and stay unsettling."))

/datum/imprint_controller/proc/revoke_hum_voice(ckey)
	hum_voices -= ckey
	var/client/voice_client = GLOB.directory[ckey]
	if(voice_client)
		remove_verb(voice_client, list(/client/proc/imprint_hum_speak, /client/proc/imprint_hum_suggest))

/client/proc/imprint_hum_speak()
	set name = "Speak through the noise"
	set category = "Imprint"
	if(!(ckey in GLOB.imprint.hum_voices))
		return
	var/message = tgui_input_text(src, "What does it say?", "Speak through the noise")
	if(!message)
		return
	GLOB.imprint.hum_broadcast(message)
	log_say("IMPRINT HUM ([key_name(src)]): [message]")
	message_admins("Imprint Hum ([key_name_admin(src)]): [message]")

/client/proc/imprint_hum_suggest()
	set name = "Suggest to the GM"
	set category = "Imprint"
	if(!(ckey in GLOB.imprint.hum_voices))
		return
	var/message = tgui_input_text(src, "What would you like the GM to do to someone?", "Suggest to the GM")
	if(!message)
		return
	message_admins(SPAN_NOTICE("Imprint Hum suggestion from [key_name_admin(src)]: [message]"))
	to_chat(src, SPAN_NOTICE("Sent to the GM."))

// ---------------------------------------------------------------------------
// Stabilisers

/obj/item/imprint_stabiliser
	name = "cognitive stabiliser"
	desc = "A Seegson autoinjector. The label says <i>COGNITIVE STABILISER - IMPRINT USE ONLY - ADMINISTER AT ONSET</i>. Below that, in someone's handwriting: <i>buys you time. not much.</i>"
	icon = 'icons/obj/imprint/imprint.dmi'
	icon_state = "stabiliser"
	item_state = "hypo"
	w_class = SIZE_TINY
	var/used = FALSE

/obj/item/imprint_stabiliser/attack(mob/living/carbon/human/target, mob/living/user)
	if(!istype(target))
		return ..()
	if(used)
		to_chat(user, SPAN_WARNING("[src] is empty."))
		return TRUE
	var/datum/component/imprint_coherence/coherence = target.GetComponent(/datum/component/imprint_coherence)
	if(!coherence || coherence.broken)
		to_chat(user, SPAN_WARNING("Nothing happens. Whatever this was for, it is past that now."))
		return TRUE
	used = TRUE
	icon_state = "stabiliser_empty"
	name = "used [initial(name)]"
	playsound(target, 'sound/items/hypospray.ogg', 50, TRUE)
	user.visible_message(SPAN_NOTICE("[user] jabs [src] into [target == user ? "[user.p_their()] own" : "[target]'s"] neck."), \
		SPAN_NOTICE("You jab [src] into [target == user ? "your" : "[target]'s"] neck."))
	if(!coherence.stabilise())
		coherence.adjust(20, TRUE)
		to_chat(target, SPAN_NOTICE("A cold, clean feeling spreads behind your eyes. The edges of things get sharper."))
	return TRUE

/obj/item/storage/imprint_stabiliser_case
	name = "stabiliser case"
	desc = "A small hard case with foam cut-outs for injectors."
	icon = 'icons/obj/items/storage/medical.dmi'
	icon_state = "syringe_case"
	w_class = SIZE_SMALL
	storage_slots = 2
	max_w_class = SIZE_TINY
	can_hold = list(/obj/item/imprint_stabiliser)

/obj/item/storage/imprint_stabiliser_case/fill_preset_inventory()
	new /obj/item/imprint_stabiliser(src)
	new /obj/item/imprint_stabiliser(src)
