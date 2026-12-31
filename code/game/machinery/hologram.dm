#define CAN_HEAR_MASTERS (1<<0)
#define CAN_HEAR_ACTIVE_HOLOCALLS (1<<1)
#define CAN_HEAR_RECORD_MODE (1<<2)
#define CAN_HEAR_HOLOCALL_USER (1<<3)
#define CAN_HEAR_ALL_FLAGS (CAN_HEAR_MASTERS|CAN_HEAR_ACTIVE_HOLOCALLS|CAN_HEAR_RECORD_MODE|CAN_HEAR_HOLOCALL_USER)
#define TURRET_TRANSFORMATION_ANIM_TIME 9

/* Holograms!
 * Contains:
 * Holopad
 * Hologram
 * Other stuff
 */

/*
Revised. Original based on space ninja hologram code. Which is also mine. /N
How it works:
AI clicks on holopad in camera view. View centers on holopad.
AI clicks again on the holopad to display a hologram. Hologram stays as long as AI is looking at the pad and it (the hologram) is in range of the pad.
AI can use the directional keys to move the hologram around, provided the above conditions are met and the AI in question is the holopad's master.
Any number of AIs can use a holopad. /Lo6
AI may cancel the hologram at any time by clicking on the holopad once more.

Possible to do for anyone motivated enough:
	Give an AI variable for different hologram icons.
	Itegrate EMP effect to disable the unit.
*/


/*
 * Holopad
 */

#define HOLOPAD_PASSIVE_POWER_USAGE 1
#define HOLOGRAM_POWER_USAGE 2

/obj/machinery/holopad
	name = "holopad"
	desc = "It's a floor-mounted device for projecting holographic images."
	icon = 'icons/obj/machines/floor.dmi'
	icon_state = "holopad0"
	base_icon_state = "holopad"
	/// The plane is set such that it shows up without being covered by pipes/wires in a map editor, we change this on initialize.
	layer = MAP_SWITCH(ABOVE_OPEN_TURF_LAYER, LOW_OBJ_LAYER)
	plane = MAP_SWITCH(FLOOR_PLANE, GAME_PLANE)
	req_access = list(ACCESS_KEYCARD_AUTH) //Used to allow for forced connecting to other (not secure) holopads. Anyone can make a call, though.
	max_integrity = 300
	armor_type = /datum/armor/machinery_holopad
	circuit = /obj/item/circuitboard/machine/holopad
	interaction_flags_atom = parent_type::interaction_flags_atom | INTERACT_ATOM_IGNORE_MOBILITY
	interaction_flags_click = ALLOW_SILICON_REACH
	// Blue, dim light
	light_power = 0.8
	light_color = LIGHT_COLOR_BLUE
	/// associative lazylist of the form: list(owner of a hologram = hologram representing that owner).
	var/list/masters
	/// Holoray-owner link
	var/list/holorays
	/// To prevent request spam. ~Carn
	var/last_request = 0
	/// Change to change how far the AI can move away from the holopad before deactivating
	var/holo_range = 5
	/// Array of /datum/holocalls that are calling US. this is only filled for holopads answering calls from another holopad
	var/list/holo_calls
	/// Currently outgoing holocall, cannot call any other holopads unless this is null.
	/// creating a new holocall from us to another holopad sets this var to that holocall datum
	var/datum/holocall/outgoing_call
	/// Record disk
	var/obj/item/disk/holodisk/disk
	/// Currently replaying a recording
	var/replay_mode = FALSE
	/// Currently looping a recording
	var/loop_mode = FALSE
	/// Currently recording
	var/record_mode = FALSE
	/// Recording start time
	var/record_start = 0
	/// User that inititiated the recording
	var/record_user
	/// Replay hologram
	var/obj/effect/overlay/holo_pad_hologram/replay_holo
	/// Calls will be automatically answered after a couple rings, here for debugging
	var/static/force_answer_call = FALSE
	var/static/list/holopads = list()
	var/obj/effect/overlay/holoray/ray
	var/ringing = FALSE
	var/offset = FALSE
	var/on_network = TRUE
	/// For pads in secure areas; do not allow forced connecting
	var/secure = FALSE
	/// If we are currently calling another holopad
	var/calling = FALSE
	/// Whether this pad is currently projecting a pointing arrow
	var/pointing = FALSE
	///bitfield. used to turn on and off hearing sensitivity depending on if we can act on Hear() at all - meant for lowering the number of unessesary hearable atoms
	var/can_hear_flags = NONE

/datum/armor/machinery_holopad
	melee = 50
	bullet = 20
	laser = 20
	energy = 20
	fire = 50

/obj/machinery/holopad/Initialize(mapload)
	. = ..()

	var/static/list/hovering_mob_typechecks = list(
		/mob/living/silicon = list(
			SCREENTIP_CONTEXT_ALT_LMB = "Disconnect all active calls",
		)
	)
	AddElement(/datum/element/contextual_screentip_mob_typechecks, hovering_mob_typechecks)
	set_wires(new /datum/wires/holopad(src))

	if(on_network)
		holopads += src

/obj/machinery/holopad/secure
	name = "secure holopad"
	desc = "It's a floor-mounted device for projecting holographic images. This one will refuse to auto-connect incoming calls."
	secure = TRUE

/obj/machinery/holopad/secure/Initialize(mapload)
	. = ..()
	var/obj/item/circuitboard/machine/holopad/board = circuit
	board.secure = TRUE
	board.build_path = /obj/machinery/holopad/secure

/obj/machinery/holopad/tutorial
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	on_network = FALSE
	///Proximity monitor associated with this atom, needed for proximity checks.
	var/datum/proximity_monitor/proximity_monitor
	var/proximity_range = 1

/obj/machinery/holopad/tutorial/Initialize(mapload)
	. = ..()
	if(proximity_range)
		proximity_monitor = new(src, proximity_range)
	if(mapload)
		var/obj/item/disk/holodisk/new_disk = locate(/obj/item/disk/holodisk) in src.loc
		if(new_disk && !disk)
			new_disk.forceMove(src)
			disk = new_disk

	AddElement(/datum/element/tool_blocker, TOOL_SCREWDRIVER)
	AddElement(/datum/element/tool_blocker, TOOL_CROWBAR)

/obj/machinery/holopad/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(!loc)
		return
	// move any relevant holograms, basically non-AI, and rays with the pad
	for(var/mob/living/user as anything in holorays)
		var/obj/effect/overlay/holoray/ray = holorays[user]
		ray.abstract_move(loc)
	var/list/non_call_masters = masters?.Copy()
	for(var/datum/holocall/holocall as anything in holo_calls)
		if(!holocall.user || !LAZYACCESS(masters, holocall.user))
			continue
		non_call_masters -= holocall.user
		// moving the eye moves the holo which updates the ray too
		holocall.eye.setLoc(locate(clamp(x + (holocall.hologram.x - old_loc.x), 1, world.maxx), clamp(y + (holocall.hologram.y - old_loc.y), 1, world.maxy), z))
	for(var/datum/holo_master as anything in non_call_masters)
		var/obj/effect/holo = masters[holo_master]
		update_holoray(holo_master, holo.loc)

/obj/machinery/holopad/tutorial/attack_hand(mob/user, list/modifiers)
	if(!istype(user))
		return
	if(user.incapacitated || !is_operational)
		return
	if(replay_mode)
		replay_stop()
	else if(disk?.record)
		replay_start()

/obj/machinery/holopad/tutorial/HasProximity(atom/movable/AM)
	if (!isliving(AM))
		return
	if(!replay_mode && (disk?.record))
		replay_start()

/obj/machinery/holopad/Destroy()
	if(outgoing_call)
		outgoing_call.ConnectionFailure(src)

	for(var/datum/holocall/holocall_to_disconnect as anything in holo_calls)
		holocall_to_disconnect.ConnectionFailure(src)

	if(replay_mode)
		replay_stop()
	if(record_mode)
		record_stop()

	for (var/I in masters)
		clear_holo(I)

	QDEL_NULL(disk)

	holopads -= src
	return ..()

/obj/machinery/holopad/power_change()
	. = ..()
	if (!powered())
		if(replay_mode)
			replay_stop()
		if(record_mode)
			record_stop()
		if(outgoing_call)
			outgoing_call.ConnectionFailure(src)

/obj/machinery/holopad/atom_break()
	. = ..()
	if(outgoing_call)
		outgoing_call.ConnectionFailure(src)

/obj/machinery/holopad/on_deconstruction(dissassembled)
	disk?.forceMove(drop_location())
	return ..()

/obj/machinery/holopad/RefreshParts()
	. = ..()
	var/holograph_range = 4
	for(var/datum/stock_part/capacitor/capacitor in component_parts)
		holograph_range += 1 * capacitor.tier
	holo_range = holograph_range

/obj/machinery/holopad/examine(mob/user)
	. = ..()
	if(isAI(user) || in_range(user, src) || isobserver(user))
		. += span_notice("The status display reads: Current projection range: <b>[holo_range]</b> units.")

	if(!isAI(user))
		return

	. += span_info("Use :[/datum/saymode/holopad::key] to speak through the projection.")
	. += span_info("Right-click to project or cancel a projection.")
	. += span_info("Alt-click to hangup all active and incomming calls.")
	. += span_info("Ctrl-click to end projection without jumping to your last location.")

/obj/machinery/holopad/wrench_act(mob/living/user, obj/item/tool)
	. = ..()
	default_unfasten_wrench(user, tool)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/holopad/set_anchored(anchorvalue)
	. = ..()
	if(isnull(.) || anchorvalue)
		return

	if(outgoing_call)
		outgoing_call.ConnectionFailure(src) //disconnect the call if we got unwrenched.

	for(var/datum/holocall/holocall_to_disconnect as anything in holo_calls)
		holocall_to_disconnect.ConnectionFailure(src)

	if(replay_mode)
		replay_stop()
	if(record_mode)
		record_stop()

/obj/machinery/holopad/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, tool)

/obj/machinery/holopad/crowbar_act(mob/living/user, obj/item/tool)
	return default_pry_open(user, tool, close_after_pry = TRUE, closed_density = FALSE, deconstruct_on_fail = TRUE)

/obj/machinery/holopad/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/disk/holodisk))
		if(disk)
			to_chat(user,span_warning("There's already a disk inside [src]!"))
			return
		if (!user.transferItemToLoc(tool, src))
			return
		to_chat(user,span_notice("You insert [tool] into [src]."))
		disk = tool
		return ITEM_INTERACT_SUCCESS
	return NONE

/obj/machinery/holopad/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == disk)
		disk = null

/obj/machinery/holopad/ui_status(mob/user, datum/ui_state/state)
	if(!is_operational)
		return UI_CLOSE
	if(outgoing_call && !calling)
		return UI_CLOSE
	return ..()

/obj/machinery/holopad/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Holopad", name)
		ui.open()

/obj/machinery/holopad/ui_data(mob/user)
	var/list/data = list()
	data["calling"] = calling
	data["on_network"] = on_network
	data["on_cooldown"] = last_request + 200 < world.time ? FALSE : TRUE
	data["allowed"] = allowed(user)
	data["disk"] = disk ? TRUE : FALSE
	data["disk_record"] = disk?.record ? TRUE : FALSE
	data["replay_mode"] = replay_mode
	data["loop_mode"] = loop_mode
	data["record_mode"] = record_mode
	data["holo_calls"] = list()
	for(var/I in holo_calls)
		var/datum/holocall/HC = I
		var/list/call_data = list(
			"caller" = HC.user,
			"connected" = HC.connected_holopad == src ? TRUE : FALSE,
			"ref" = REF(HC)
		)
		data["holo_calls"] += list(call_data)
	return data

/obj/machinery/holopad/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("AIrequest")
			if(isAI(usr))
				var/mob/living/silicon/ai/ai_user = usr
				ai_user.eyeobj.setLoc(get_turf(src))
				to_chat(usr, span_info("AIs can not request AI presence. Jumping instead."))
				return
			if(last_request + 200 < world.time)
				last_request = world.time
				to_chat(usr, span_info("You requested an AI's presence."))
				var/area/area = get_area(src)
				for(var/mob/living/silicon/ai/AI in GLOB.silicon_mobs)
					if(!AI.client)
						continue
					to_chat(AI, span_info("Your presence is requested at <a href='byond://?src=[REF(AI)];jump_to_holopad=[REF(src)]'>\the [area]</a>. <a href='byond://?src=[REF(AI)];project_to_holopad=[REF(src)]'>Project Hologram?</a>"))
				return TRUE
			else
				to_chat(usr, span_info("A request for AI presence was already sent recently."))
				return
		if("holocall")
			if(outgoing_call)
				return
			if(usr.loc == loc)
				var/list/callnames = list()
				for(var/I in holopads)
					var/area/A = get_area(I)
					if(A)
						LAZYADD(callnames[A], I)
				callnames -= get_area(src)
				var/result = tgui_input_list(usr, "Choose an area to call", "Holocall", sort_names(callnames))
				if(isnull(result))
					return
				if(QDELETED(usr) || outgoing_call)
					return
				if(usr.loc == loc)
					var/input = text2num(params["headcall"])
					var/headcall = input == 1 ? TRUE : FALSE
					var/datum/holocall/holo_call = new(usr, src, callnames[result], headcall)
					if(QDELETED(holo_call)) //can delete itself if the target pad was destroyed
						return FALSE
					calling = TRUE
					return TRUE
			else
				to_chat(usr, span_warning("You must stand on the holopad to make a call!"))
		if("connectcall")
			var/datum/holocall/call_to_connect = locate(params["holopad"]) in holo_calls
			if(!QDELETED(call_to_connect))
				call_to_connect.Answer(src)
				return TRUE
		if("disconnectcall")
			var/datum/holocall/call_to_disconnect = locate(params["holopad"]) in holo_calls
			if(!QDELETED(call_to_disconnect))
				call_to_disconnect.Disconnect(src)
				return TRUE
		if("rejectall")
			for(var/datum/holocall/call_to_reject as anything in holo_calls)
				if(call_to_reject.connected_holopad == src) // do not kill the current connection
					continue
				call_to_reject.Disconnect(src)
			return TRUE
		if("disk_eject")
			if(disk && !replay_mode)
				disk.forceMove(drop_location())
				return TRUE
		if("replay_mode")
			if(replay_mode)
				replay_stop()
				return TRUE
			else
				replay_start()
				return TRUE
		if("loop_mode")
			loop_mode = !loop_mode
			return TRUE
		if("record_mode")
			if(record_mode)
				record_stop()
				return TRUE
			else
				record_start(usr)
				return TRUE
		if("record_clear")
			record_clear()
			return TRUE
		if("offset")
			offset++
			if(offset > 4)
				offset = FALSE
			var/turf/new_turf
			if(!offset)
				new_turf = get_turf(src)
			else
				new_turf = get_step(src, GLOB.cardinals[offset])
			move_hologram(disk.record, new_turf)
			return TRUE
		if("hang_up")
			if(outgoing_call)
				outgoing_call.Disconnect(src)
				return TRUE

//setters
/**
 * setter for can_hear_flags. handles adding or removing the given flag on can_hear_flags and then adding hearing sensitivity or removing it depending on the final state
 * this is necessary because holopads are a significant fraction of the hearable atoms on station which increases the cost of procs that iterate through hearables
 * so we need holopads to not be hearable until it is needed
 *
 * * flag - one of the can_hear_flags flag defines
 * * set_flag - boolean, if TRUE sets can_hear_flags to that flag and might add hearing sensitivity if can_hear_flags was NONE before,
 * if FALSE unsets the flag and possibly removes hearing sensitivity
 */
/obj/machinery/holopad/proc/set_can_hear_flags(flag, set_flag = TRUE)
	if(!(flag & CAN_HEAR_ALL_FLAGS))
		return FALSE //the given flag doesnt exist

	if(set_flag)
		if(can_hear_flags == NONE)//we couldnt hear before, so become hearing sensitive
			become_hearing_sensitive()

		can_hear_flags |= flag
		return TRUE

	else
		can_hear_flags &= ~flag
		if(can_hear_flags == NONE)
			lose_hearing_sensitivity()

		return TRUE

///setter for adding/removing holocalls to this holopad. used to update the holo_calls list and can_hear_flags
///adds the given holocall if add_holocall is TRUE, removes if FALSE
/obj/machinery/holopad/proc/set_holocall(datum/holocall/holocall_to_update, add_holocall = TRUE)
	if(!istype(holocall_to_update))
		return FALSE

	if(add_holocall)
		set_can_hear_flags(CAN_HEAR_ACTIVE_HOLOCALLS)
		LAZYADD(holo_calls, holocall_to_update)

	else
		LAZYREMOVE(holo_calls, holocall_to_update)
		if(!LAZYLEN(holo_calls))
			set_can_hear_flags(CAN_HEAR_ACTIVE_HOLOCALLS, FALSE)

	update_appearance()
	return TRUE

/**
 * hangup_all_calls: Disconnects all current holocalls from the holopad
 */
/obj/machinery/holopad/proc/hangup_all_calls()
	for(var/datum/holocall/holocall_to_disconnect as anything in holo_calls)
		holocall_to_disconnect.Disconnect(src)

/obj/machinery/holopad/attack_ai_secondary(mob/living/silicon/ai/user)
	if (!istype(user))
		return SECONDARY_ATTACK_CONTINUE_CHAIN
	if (!on_network)
		return SECONDARY_ATTACK_CONTINUE_CHAIN
	/*There are pretty much only three ways to interact here.
	I don't need to check for client since they're clicking on an object.
	This may change in the future but for now will suffice.*/
	if(!LAZYLEN(masters) || !masters[user])//If there is no hologram, possibly make one.
		activate_holo(user)
	else//If there is a hologram, remove it, and jump to your last location.
		clear_holo(user)
		if(user.lastloc)//only jump to your last location if your lastloc is set, which only sets if you projected from a request message.
			user.eyeobj.setLoc(user.lastloc)
			user.lastloc = null
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/machinery/holopad/AICtrlClick(mob/living/silicon/ai/user)
	if (!istype(user))
		return
	if (!on_network)
		return
	if(!LAZYLEN(masters) || !masters[user])//If there is no hologram, then this button does nothing.
		return
	else//If there is a hologram, remove it, but dont jump to your last location.
		user.lastloc = null
		clear_holo(user)
	return

//this really should not be processing by default with how common holopads are
//everything in here can start processing if need be once first set and stop processing after being unset
/obj/machinery/holopad/process()
	if(LAZYLEN(masters))
		for(var/datum/master as anything in masters)
			if(!is_operational || !validate_user(master))
				clear_holo(master)

	if(outgoing_call)
		outgoing_call.Check()

	var/are_ringing = FALSE

	for(var/datum/holocall/holocall as anything in holo_calls)
		if(holocall.connected_holopad == src)
			continue

		if(force_answer_call && world.time > (holocall.call_start_time + (HOLOPAD_MAX_DIAL_TIME / 2)))
			holocall.Answer(src)
			break
		if(holocall.head_call && !secure)
			holocall.Answer(src)
			break
		if(outgoing_call)
			holocall.Disconnect(src)//can't answer calls while calling
		else
			playsound(src, 'sound/machines/beep/twobeep.ogg', 100) //bring, bring!
			are_ringing = TRUE

	if(ringing != are_ringing)
		ringing = are_ringing
		update_appearance()

/obj/machinery/holopad/proc/activate_holo(mob/living/user)
	var/mob/living/silicon/ai/AI = user
	if(!istype(AI))
		AI = null

	if(is_operational)//If the projector has power
		if(AI && istype(AI.current, /obj/machinery/holopad))
			to_chat(user, "[span_danger("ERROR:")] \black Image feed in progress.")
			return

		// What to pull our appearance out of
		var/obj/effect/overlay/holo_pad_hologram/hologram = new(loc)//Spawn a blank effect at the location.
		var/atom/work_off = AI?.hologram_appearance || user

		hologram.icon = work_off.icon
		hologram.icon_state = work_off.icon_state
		hologram.copy_overlays(work_off, TRUE)
		hologram.makeHologram(color_override = AI?.ai_holocolor)

		if(AI)
			AI.eyeobj.setLoc(get_turf(src)) //ensure the AI camera moves to the holopad
		else //make it like real life
			hologram.Impersonation = user
			hologram.transform = get_hologram_size_transform(user)
			RegisterSignal(user, COMSIG_LIVING_POST_UPDATE_TRANSFORM, PROC_REF(on_caller_resize))
		hologram.mouse_opacity = MOUSE_OPACITY_TRANSPARENT//So you can't click on it.
		hologram.layer = FLY_LAYER //Above all the other objects/mobs. Or the vast majority of them.
		SET_PLANE_EXPLICIT(hologram, ABOVE_GAME_PLANE, src)
		hologram.set_anchored(TRUE)//So space wind cannot drag it.
		hologram.name = "[user.name] (Hologram)"//If someone decides to right click.
		set_holo(user, hologram)

		set_holo(user, hologram)
		visible_message(span_notice("A holographic image of [user] flickers to life before your eyes!"))

		return hologram
	else
		to_chat(user, "[span_danger("ERROR:")] Unable to project hologram.")

/*This is the proc for special two-way communication between AI and holopad/people talking near holopad.
For the other part of the code, check silicon say.dm. Particularly robot talk.*/
/obj/machinery/holopad/Hear(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq, radio_freq_name, radio_freq_color, list/spans, list/message_mods = list(), message_range)
	. = ..()
	if(speaker && LAZYLEN(masters) && !radio_freq)//Master is mostly a safety in case lag hits or something. Radio_freq so AIs dont hear holopad stuff through radios.
		for(var/mob/living/silicon/ai/master in masters)
			if(masters[master] && speaker != master)
				master.relay_speech(speaker, message_language, raw_message, radio_freq, spans, message_mods)

	for(var/datum/holocall/holocall_to_update as anything in holo_calls)
		if(holocall_to_update.connected_holopad == src)//if we answered this call originating from another holopad
			if(speaker == holocall_to_update.hologram && holocall_to_update.user.client?.prefs.read_preference(/datum/preference/toggle/enable_runechat))
				holocall_to_update.user.create_chat_message(speaker, message_language, raw_message, spans)
			else
				holocall_to_update.user.Hear(speaker, message_language, raw_message, radio_freq, radio_freq_name, radio_freq_color, spans, message_mods, message_range = INFINITY)

	if(outgoing_call?.hologram && speaker == outgoing_call.user)
		outgoing_call.hologram.say(raw_message, spans = spans, sanitize = FALSE, language = message_language, message_mods = message_mods)

	if(record_mode && speaker == record_user)
		record_message(speaker, raw_message, message_language)

/obj/machinery/holopad/proc/SetLightsAndPower()
	var/total_users = LAZYLEN(masters) + LAZYLEN(holo_calls)
	update_use_power(total_users > 0 ? ACTIVE_POWER_USE : IDLE_POWER_USE)
	update_mode_power_usage(ACTIVE_POWER_USE, initial(active_power_usage) + HOLOPAD_PASSIVE_POWER_USAGE + (HOLOGRAM_POWER_USAGE * total_users))
	if(total_users || replay_mode)
		set_light(2)
	else
		set_light(0)
	update_appearance()

/obj/machinery/holopad/update_icon_state()
	if(panel_open)
		icon_state = "[base_icon_state]_open"
		return ..()
	var/total_users = LAZYLEN(masters) + LAZYLEN(holo_calls)
	if(ringing)
		icon_state = "[base_icon_state]_ringing"
		return ..()
	if(panel_open)
		icon_state = "[base_icon_state]_open"
		return ..()
	icon_state = "[base_icon_state][(total_users || replay_mode) ? 1 : 0]"
	return ..()

/obj/machinery/holopad/update_overlays()
	. = ..()

	var/default_color = COLOR_AI_HOLOGRAM_BLUE
	if(masters || replay_mode)
		var/mutable_appearance/hololine_overlay = mutable_appearance(icon, "holopad1_mask")
		for(var/mob/living/silicon/ai/AI as anything in masters)
			if(istype(AI) && AI.ai_holocolor)
				default_color = AI.ai_holocolor
				break
		hololine_overlay.color = default_color
		. += hololine_overlay
		. += emissive_appearance(icon, "holopad1_mask", src, alpha = src.alpha)
	if(ringing)
		. += mutable_appearance(icon, "holopad_ringing_mask")
		. += emissive_appearance(icon, "holopad_ringing_mask", src, alpha = src.alpha)

/obj/machinery/holopad/proc/set_holo(datum/owner, obj/effect/overlay/holo_pad_hologram/h)
	LAZYSET(masters, owner, h)
	LAZYSET(holorays, owner, new /obj/effect/overlay/holoray(loc))
	set_can_hear_flags(CAN_HEAR_MASTERS)
	var/mob/living/silicon/ai/AI = owner
	if(istype(AI))
		AI.current = src
		if(AI.ai_holocolor)
			var/obj/effect/overlay/holoray/ray = holorays[owner]
			ray.color = AI.ai_holocolor
	SetLightsAndPower()
	update_holoray(owner, get_turf(loc))
	return TRUE

/obj/machinery/holopad/proc/clear_holo(datum/owner)
	qdel(masters[owner])
	unset_holo(owner)
	return TRUE
/**
 * Called by holocall to inform outgoing_call that the receiver picked up.
 */
/obj/machinery/holopad/proc/callee_picked_up()
	calling = FALSE
	set_can_hear_flags(CAN_HEAR_HOLOCALL_USER)

/**
 * Called by holocall to inform outgoing_call that the call is terminated.
 */
/obj/machinery/holopad/proc/callee_hung_up()
	set_can_hear_flags(CAN_HEAR_HOLOCALL_USER, set_flag = FALSE)
	calling = FALSE
	outgoing_call = null

/obj/machinery/holopad/proc/get_hologram_size_transform(mob/living/source)
	var/size = source.current_size
	var/matrix/size_transform = matrix()
	size_transform.Scale(size)
	size_transform.Translate(0, source.get_transform_translation_size(size))
	return size_transform

/obj/machinery/holopad/proc/on_caller_resize(mob/living/source, resize)
	SIGNAL_HANDLER
	var/obj/effect/overlay/holo_pad_hologram/hologram = masters?[source]
	if(hologram && resize != RESIZE_DEFAULT_SIZE)
		animate(hologram, transform = get_hologram_size_transform(source), time = UPDATE_TRANSFORM_ANIMATION_TIME, easing = SINE_EASING)

/obj/machinery/holopad/proc/unset_holo(mob/living/user)
	UnregisterSignal(user, COMSIG_LIVING_POST_UPDATE_TRANSFORM)
	var/mob/living/silicon/ai/AI = user
	if(istype(AI) && AI.current == src)
		AI.current = null
	LAZYREMOVE(masters, user) // Discard AI from the list of those who use holopad
	if(!LAZYLEN(masters))
		set_can_hear_flags(CAN_HEAR_MASTERS, set_flag = FALSE)
	qdel(holorays[user])
	LAZYREMOVE(holorays, user)
	SetLightsAndPower()
	return TRUE

//Try to transfer hologram to another pad that can project on T
/obj/machinery/holopad/proc/transfer_to_nearby_pad(turf/T, datum/holo_owner)
	var/obj/effect/overlay/holo_pad_hologram/h = masters[holo_owner]
	if(!h || h.HC) //Holocalls can't change source.
		return FALSE
	for(var/pad in holopads)
		var/obj/machinery/holopad/another = pad
		if(another == src)
			continue
		if(another.validate_location(T))
			unset_holo(holo_owner)
			if(another.masters && another.masters[holo_owner])
				another.clear_holo(holo_owner)
			another.set_holo(holo_owner, h)
			return TRUE
	return FALSE

/obj/machinery/holopad/proc/validate_user(datum/owner)
	if(QDELETED(owner))
		return FALSE
	if(!isliving(owner))
		return TRUE
	var/mob/living/user = owner
	if(user.incapacitated || !user.client)
		return FALSE
	return TRUE

//Can we display holos there
//Area check instead of line of sight check because this is a called a lot if AI wants to move around.
/obj/machinery/holopad/proc/validate_location(turf/T,check_los = FALSE)
	if(T.z == z && get_dist(T, src) <= holo_range && T.loc == get_area(src))
		return TRUE
	else
		return FALSE

/obj/machinery/holopad/proc/move_hologram(datum/owner, turf/new_turf)
	if(!LAZYLEN(masters) || !masters[owner])
		return TRUE
	var/obj/effect/overlay/holo_pad_hologram/holo = masters[owner]
	var/transferred = FALSE
	if(!validate_location(new_turf))
		if(!transfer_to_nearby_pad(new_turf, owner))
			return FALSE
		else
			transferred = TRUE
	//All is good.
	holo.abstract_move(new_turf)
	SET_PLANE(holo, ABOVE_GAME_PLANE, new_turf)
	if(!transferred)
		update_holoray(owner, new_turf)
	return TRUE


/obj/machinery/holopad/proc/update_holoray(datum/holo_owner, turf/new_turf)
	var/obj/effect/overlay/holo_pad_hologram/holo = masters[holo_owner]
	var/obj/effect/overlay/holoray/ray = holorays[holo_owner]
	var/disty = holo.y - ray.y
	var/distx = holo.x - ray.x
	var/newangle
	if(!disty)
		if(distx >= 0)
			newangle = 90
		else
			newangle = 270
	else
		newangle = arctan(distx/disty)
		if(disty < 0)
			newangle += 180
		else if(distx < 0)
			newangle += 360
	var/matrix/M = matrix()
	if (get_dist(get_turf(holo),new_turf) <= 1)
		animate(ray, transform = turn(M.Scale(1,sqrt(distx*distx+disty*disty)),newangle),time = 1)
	else
		ray.transform = turn(M.Scale(1,sqrt(distx*distx+disty*disty)),newangle)

/// Project a holographic pointing arrow from this holopad toward a target
/obj/machinery/holopad/proc/holo_point(atom/target, invisibility = 0)
	if(pointing)
		return
	var/turf/pad_turf = get_turf(src)
	var/turf/target_turf = get_turf(target)
	if(!pad_turf || !target_turf)
		return
	pointing = TRUE
	var/obj/effect/temp_visual/point/holo/visual = new(pad_turf, invisibility)
	var/obj/effect/overlay/holoray/ray = new(pad_turf)
	var/disty = target_turf.y - pad_turf.y
	var/distx = target_turf.x - pad_turf.x
	var/distance = sqrt(distx*distx + disty*disty)
	var/angle
	if(!disty)
		angle = (distx >= 0) ? 90 : 270
	else
		angle = arctan(distx/disty)
		if(disty < 0)
			angle += 180
		else if(distx < 0)
			angle += 360
	var/matrix/M = matrix()
	ray.transform = turn(M.Scale(1, distance), angle)
	animate(visual, pixel_x = (target_turf.x - pad_turf.x) * ICON_SIZE_X + target.pixel_x, pixel_y = (target_turf.y - pad_turf.y) * ICON_SIZE_Y + target.pixel_y, time = 1.7, easing = EASE_OUT)
	set_light(2)
	icon_state = "[base_icon_state]1"
	addtimer(CALLBACK(src, PROC_REF(clear_holo_point), ray), 2.5 SECONDS)
	return visual

/// Called after the holo-point expires to restore the holopad's state
/obj/machinery/holopad/proc/clear_holo_point(obj/effect/overlay/holoray/ray)
	qdel(ray)
	pointing = FALSE
	SetLightsAndPower()

// RECORDED MESSAGES

/obj/machinery/holopad/proc/setup_replay_holo(datum/holorecord/record)
	var/obj/effect/overlay/holo_pad_hologram/hologram = new(loc)//Spawn a blank effect at the location.
	var/image/work_off = record.caller_image
	hologram.icon = work_off.icon
	hologram.icon_state = work_off.icon_state
	hologram.transform = work_off.transform
	hologram.copy_overlays(work_off, TRUE)
	hologram.makeHologram()

	var/datum/language_holder/holder = hologram.get_language_holder()
	holder.selected_language = record.language
	hologram.mouse_opacity = MOUSE_OPACITY_TRANSPARENT//So you can't click on it.
	hologram.layer = FLY_LAYER//Above all the other objects/mobs. Or the vast majority of them.
	SET_PLANE_EXPLICIT(hologram, ABOVE_GAME_PLANE, src)
	hologram.set_anchored(TRUE)//So space wind cannot drag it.
	hologram.name = "[record.caller_name] (Hologram)"//If someone decides to right click.
	set_holo(record, hologram)

	visible_message(span_notice("A holographic image of [record.caller_name] flickers to life before your eyes!"))
	return hologram

/obj/machinery/holopad/proc/replay_start()
	if(!disk)
		say("Please insert the disc to play the recording.")
		return

	if(!disk.record)
		say("There is no record on the disc. Please check the disk.")
		return

	if(!replay_mode)
		replay_mode = TRUE
		replay_holo = setup_replay_holo(disk.record)
		SetLightsAndPower()
		replay_entry(1)

/obj/machinery/holopad/proc/replay_stop()
	if(!disk || !disk.record)
		return FALSE
	if(replay_mode)
		replay_mode = FALSE
		offset = FALSE
		clear_holo(disk.record)
		QDEL_NULL(replay_holo)
		SetLightsAndPower()

/obj/machinery/holopad/proc/record_start(mob/living/user)
	if(!user || !disk || disk.record)
		return
	disk.record = new
	record_mode = TRUE
	set_can_hear_flags(CAN_HEAR_RECORD_MODE)
	record_start = world.time
	record_user = user
	disk.record.set_caller_image(user)
	disk.record.caller_image.transform = get_hologram_size_transform(user)

/obj/machinery/holopad/proc/record_message(mob/living/speaker,message,language)
	if(!record_mode)
		return
	//make this command so you can have multiple languages in single record
	if((!disk.record.caller_name || disk.record.caller_name == "Unknown") && istype(speaker))
		disk.record.caller_name = speaker.name
	if(!disk.record.language)
		disk.record.language = language
	else if(language != disk.record.language)
		disk.record.entries += list(list(HOLORECORD_LANGUAGE,language))

	var/current_delay = 0
	for(var/E in disk.record.entries)
		var/list/entry = E
		if(entry[1] != HOLORECORD_DELAY)
			continue
		current_delay += entry[2]

	var/time_delta = world.time - record_start - current_delay

	if(time_delta >= 1)
		disk.record.entries += list(list(HOLORECORD_DELAY,time_delta))
	disk.record.entries += list(list(HOLORECORD_SAY,message))
	if(length(disk.record.entries) >= HOLORECORD_MAX_LENGTH)
		record_stop()

/obj/machinery/holopad/proc/replay_entry(entry_number)
	if(!replay_mode)
		return
	if (!length(disk.record.entries)) // check for zero entries such as photographs and no text recordings
		return // and pretty much just display them statically untill manually stopped
	if(length(disk.record.entries) < entry_number)
		if(loop_mode)
			entry_number = 1
		else
			replay_stop()
			return
	var/list/entry = disk.record.entries[entry_number]
	var/command = entry[1]
	switch(command)
		if(HOLORECORD_SAY)
			var/message = entry[2]
			if(replay_holo)
				replay_holo.say(message, sanitize = FALSE)
		if(HOLORECORD_SOUND)
			playsound(src,entry[2],50,TRUE)
		if(HOLORECORD_DELAY)
			addtimer(CALLBACK(src, PROC_REF(replay_entry),entry_number+1),entry[2])
			return
		if(HOLORECORD_LANGUAGE)
			var/datum/language_holder/holder = replay_holo.get_language_holder()
			holder.selected_language = entry[2]
		if(HOLORECORD_PRESET)
			var/preset_type = entry[2]
			var/datum/preset_holoimage/H = new preset_type
			var/image/work_off = H.build_image()
			replay_holo.icon = work_off.icon
			replay_holo.icon_state = work_off.icon_state
			replay_holo.copy_overlays(work_off, TRUE)
		if(HOLORECORD_RENAME)
			replay_holo.name = entry[2] + " (Hologram)"
	.(entry_number+1)

/obj/machinery/holopad/proc/record_stop()
	if(record_mode)
		record_mode = FALSE
		record_user = null
		set_can_hear_flags(CAN_HEAR_RECORD_MODE, FALSE)

/obj/machinery/holopad/proc/record_clear()
	if(disk?.record)
		QDEL_NULL(disk.record)

/obj/machinery/holopad/proc/turret_transformation()
	flick("holopad_turret_intro",src)
	playsound(src, 'sound/items/weapons/ring.ogg', 100)
	addtimer(CALLBACK(src, PROC_REF(turret_resolve)), TURRET_TRANSFORMATION_ANIM_TIME)

/obj/machinery/holopad/proc/turret_resolve()
	new /obj/machinery/porta_turret/holopad(loc)
	qdel(src)

/obj/effect/overlay/holo_pad_hologram
	// Adds KEEP_TOGETHER to ensure we render overlays right
	appearance_flags = TILE_BOUND|PIXEL_SCALE|LONG_GLIDE|KEEP_TOGETHER
	initial_language_holder = /datum/language_holder/universal
	var/mob/living/Impersonation
	var/datum/holocall/HC

/obj/effect/overlay/holo_pad_hologram/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/holographic_nature)

/obj/effect/overlay/holo_pad_hologram/Destroy()
	Impersonation = null
	if(!QDELETED(HC))
		HC.Disconnect(HC.calling_holopad)
	HC = null
	return ..()

/obj/effect/overlay/holo_pad_hologram/Process_Spacemove(movement_dir = 0, continuous_move = FALSE)
	return TRUE

/obj/effect/overlay/holo_pad_hologram/examine(mob/user)
	if(Impersonation)
		return Impersonation.examine(user)
	return ..()

/obj/effect/overlay/holoray
	name = "holoray"
	icon = 'icons/effects/96x96.dmi'
	icon_state = "holoray"
	layer = FLY_LAYER
	plane = ABOVE_GAME_PLANE
	density = FALSE
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	pixel_x = -32
	pixel_y = -32
	alpha = 100
	var/atom/movable/render_step/emissive/glow

/obj/effect/overlay/holoray/Initialize(mapload)
	. = ..()
	if(!render_target)
		var/static/uid = 0
		render_target = "holoray#[uid]"
		uid++
	// Let's GLOW BROTHER! (Doing it like this is the most robust option compared to duped overlays)
	glow = new(null, src)
	add_overlay(glow)
	LAZYADD(update_overlays_on_z, glow)

/obj/effect/overlay/holoray/Destroy(force)
	. = ..()
	QDEL_NULL(glow)

#undef TURRET_TRANSFORMATION_ANIM_TIME
#undef CAN_HEAR_ACTIVE_HOLOCALLS
#undef CAN_HEAR_ALL_FLAGS
#undef CAN_HEAR_HOLOCALL_USER
#undef CAN_HEAR_MASTERS
#undef CAN_HEAR_RECORD_MODE
#undef HOLOGRAM_POWER_USAGE
#undef HOLOPAD_PASSIVE_POWER_USAGE
