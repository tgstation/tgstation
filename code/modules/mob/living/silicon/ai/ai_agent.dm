GLOBAL_LIST_INIT(ai_agent_names, world.file2list("strings/names/ai_agent.txt"))

#define AI_AGENT_SPEECH_DEDUPE_WINDOW (15 SECONDS)
#define AI_AGENT_ALARM_EVENT_CAMERA_LIMIT 5

/obj/item/radio/headset/silicon/ai/agent_controlled

/obj/item/radio/headset/silicon/ai/agent_controlled/talk_into(atom/movable/talking_movable, message, channel, list/spans, datum/language/language, list/message_mods)
	var/list/agent_transmission = LAZYACCESS(message_mods, "ai_agent_transmission")
	if(!islist(agent_transmission))
		return ..()
	if(SEND_SIGNAL(talking_movable, COMSIG_MOVABLE_USING_RADIO, src) & COMPONENT_CANNOT_USE_RADIO)
		return NONE
	if(SEND_SIGNAL(src, COMSIG_RADIO_NEW_MESSAGE, talking_movable, message, channel) & COMPONENT_CANNOT_USE_RADIO)
		return NONE

	if(!spans)
		spans = list(talking_movable.speech_span)
	if(!language)
		language = talking_movable.get_selected_language()
	var/list/radio_mods = message_mods.Copy()
	radio_mods -= "ai_agent_transmission"
	agent_transmission["accepted"] = talk_into_impl(talking_movable, message, channel, LAZYLISTDUPLICATE(spans), language, radio_mods)
	return ITALICS | REDUCE_RANGE

// Keep in sync with /obj/item/radio/proc/talk_into_impl; agent actions need its result synchronously.
/obj/item/radio/headset/silicon/ai/agent_controlled/talk_into_impl(atom/movable/talking_movable, message, channel, list/spans, datum/language/language, list/message_mods)
	if(!broadcasting || !on || !talking_movable || !message || wires.is_cut(WIRE_TX))
		return FALSE
	if(!talking_movable.try_speak(message, ignore_spam = TRUE, filterproof = TRUE))
		return FALSE

	if(use_command)
		spans |= SPAN_COMMAND

	var/radio_message = message
	if(LAZYACCESS(message_mods, WHISPER_MODE))
		radio_message = stars(radio_message)
		spans |= SPAN_ITALICS

	flick_overlay_view(overlay_mic_active, 5 SECONDS)

	var/freq
	if(channel && channels && channels.len > 0)
		if(channel == MODE_DEPARTMENT)
			channel = channels[1]
		freq = LAZYACCESS(secure_radio_connections, channel)
		if(!channels[channel])
			return FALSE
	else
		freq = frequency
		channel = null

	if(is_within_radio_jammer_range(src) && !(special_channels & RADIO_SPECIAL_SYNDIE))
		return FALSE

	var/atom/movable/virtualspeaker/speaker = new(null, talking_movable, src)
	var/datum/signal/subspace/vocal/signal = new(src, freq, speaker, language, radio_message, spans, message_mods)

	if((special_channels & RADIO_SPECIAL_CENTCOM) && (freq == FREQ_CENTCOM || freq == FREQ_STATUS_DISPLAYS))
		signal.data["compression"] = 0
		signal.transmission_method = TRANSMISSION_SUPERSPACE
		signal.levels = list(0)
		signal.broadcast()
		return TRUE

	if(isliving(talking_movable))
		var/mob/living/talking_living = talking_movable
		var/volume_modifier = talking_living.client?.prefs.read_preference(/datum/preference/numeric/volume/sound_radio_noise)
		if(radio_noise && !HAS_TRAIT(talking_living, TRAIT_DEAF) && volume_modifier && signal.frequency != FREQ_COMMON && \
			!LAZYACCESS(message_mods, MODE_SEQUENTIAL) && COOLDOWN_FINISHED(src, audio_cooldown))
			COOLDOWN_START(src, audio_cooldown, 0.5 SECONDS)
			var/sound/radio_noise = sound('sound/items/radio/radio_talk.ogg', volume = volume_modifier)
			radio_noise.frequency = get_rand_frequency_low_range()
			SEND_SOUND(talking_living, radio_noise)

	signal.send_to_receivers()
	return !!signal.data["done"]

/mob/living/silicon/ai/agent_controlled
	is_agent_controlled = TRUE
	radio = /obj/item/radio/headset/silicon/ai/agent_controlled
	var/list/pending_events = list()
	var/dropped_events = 0
	var/control_generation = 0
	var/last_agent_laws
	var/list/speech_seen = list()

/mob/living/silicon/ai/agent_controlled/Initialize(mapload, mob/target_ai, datum/ai_laws/base_laws, obj/machinery/ai_law_rack/base/default_link, force_mind_move = FALSE)
	if(length(GLOB.ai_agent_names))
		real_name = pick(GLOB.ai_agent_names)
		name = real_name
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	last_agent_laws = agent_law_fingerprint()
	RegisterSignal(src, COMSIG_MOVABLE_HEAR, PROC_REF(on_agent_hear))

/mob/living/silicon/ai/agent_controlled/alarm_triggered(datum/source, alarm_type, area/source_area)
	SIGNAL_HANDLER
	. = ..()
	capture_agent_alarm_event("triggered", alarm_type, source_area)
	return .

/mob/living/silicon/ai/agent_controlled/alarm_cleared(datum/source, alarm_type, area/source_area)
	SIGNAL_HANDLER
	. = ..()
	capture_agent_alarm_event("cleared", alarm_type, source_area)
	return .

/mob/living/silicon/ai/agent_controlled/proc/capture_agent_alarm_event(alarm_state, alarm_type, area/source_area)
	if(!can_capture_agent_events() || QDELETED(source_area) || \
		!(alarm_type in list(ALARM_ATMOS, ALARM_FIRE, ALARM_POWER, ALARM_CAMERA, ALARM_BURGLAR, ALARM_MOTION)))
		return
	var/clean_area_name = sanitize_agent_text(get_area_name(source_area, TRUE), 128)
	if(!length(clean_area_name))
		clean_area_name = "Unknown"
	var/list/cameras = list()
	for(var/obj/machinery/camera/camera as anything in source_area.cameras)
		if(QDELETED(camera))
			continue
		if(length(cameras) >= AI_AGENT_ALARM_EVENT_CAMERA_LIMIT)
			break
		var/camera_name = sanitize_agent_text(camera.c_tag, 32)
		if(!length(camera_name))
			camera_name = "Unknown"
		cameras += list(list(
			"ref" = REF(camera),
			"name" = camera_name,
		))
	var/event_text = "[alarm_type] alarm [alarm_state] in [clean_area_name]."
	enqueue_agent_event(list(
		"type" = "alert",
		"time" = world.time / 10,
		"text" = event_text,
		"alarm_state" = alarm_state,
		"alarm_type" = alarm_type,
		"area" = clean_area_name,
		"cameras" = cameras,
	))

/mob/living/silicon/ai/agent_controlled/Login()
	control_generation++
	ai_tracking_tool?.reset_tracking()
	return ..()

/mob/living/silicon/ai/agent_controlled/create_modularInterface()
	. = ..()
	UnregisterSignal(modularInterface, COMSIG_MODULAR_PDA_MESSAGE_RECEIVED)
	RegisterSignal(modularInterface, COMSIG_MODULAR_PDA_MESSAGE_RECEIVED, PROC_REF(on_agent_pda_message))

/mob/living/silicon/ai/agent_controlled/proc/on_agent_pda_message(obj/item/modular_computer/source, datum/signal/subspace/messaging/tablet_message/signal, sender_job, sender_name)
	SIGNAL_HANDLER
	if(!can_capture_agent_events() || QDELETED(source) || QDELETED(signal) || source != modularInterface || \
		source.loc != src || IS_UNCONSCIOUS(src) || !is_literate())
		return
	var/datum/computer_file/program/messenger/inbox = locate() in source.stored_files
	if(QDELETED(inbox) || !inbox.sending_and_receiving)
		return
	var/message = sanitize_agent_text(signal.data["message"], 487)
	if(!length(message))
		return
	var/list/event = list(
		"type" = "pda",
		"time" = world.time / 10,
		"source" = sanitize_agent_text(sender_name, 128),
		"text" = "PDA message: [message]",
	)
	if(istext(sender_job))
		event["job"] = sanitize_agent_text(sender_job, 128)
	// A delivered sender ref is a reply address, not proof of the displayed sender's identity.
	var/sender_ref = signal.data["ref"]
	if(!signal.data["rigged"] && !signal.data["automated"] && istext(sender_ref) && length(sender_ref) <= 64)
		var/datum/computer_file/program/messenger/sender = GLOB.pda_messengers[sender_ref]
		if(!QDELETED(sender) && !QDELETED(sender.computer) && !sender.invisible && sender != inbox)
			event["ref"] = sender_ref
			if(isliving(sender.computer.loc))
				event["speaker_ref"] = REF(sender.computer.loc)
	enqueue_agent_event(event)

/// Keyless perspective resets must clear tracking because the parent skips its reset signal without a client.
/mob/living/silicon/ai/agent_controlled/reset_perspective(atom/new_eye)
	if(!client)
		ai_tracking_tool?.reset_tracking()
	return ..()

/// A keyless agent only follows a tracked mob while it could still act; otherwise tracking is torn down.
/mob/living/silicon/ai/agent_controlled/on_track_target(datum/trackable/source, mob/living/target)
	if(client)
		return ..()
	if(!SSai_agent?.has_active_agent() || !SSai_agent.actions_enabled || SSai_agent.agent_ai != src || incapacitated || control_disabled)
		ai_tracking_tool.reset_tracking()
		return
	return ..()

/mob/living/silicon/ai/agent_controlled/proc/agent_law_statement_locked()
	return law_ui.ui_data(src)["locked"]

/mob/living/silicon/ai/agent_controlled/proc/can_capture_agent_events()
	return CONFIG_GET(flag/ai_agent_enabled) && is_agent_controlled && !client && stat != DEAD && SSai_agent?.agent_ai == src

/mob/living/silicon/ai/agent_controlled/proc/clear_agent_events()
	pending_events = list()
	dropped_events = 0
	speech_seen = list()
	last_agent_laws = agent_law_fingerprint()

/mob/living/silicon/ai/agent_controlled/proc/trim_agent_events()
	var/overflow = length(pending_events) - CONFIG_GET(number/ai_agent_max_events)
	if(overflow > 0)
		pending_events.Cut(1, overflow + 1)
		dropped_events += overflow

/mob/living/silicon/ai/agent_controlled/proc/enqueue_agent_event(list/event)
	pending_events += list(event)
	trim_agent_events()

/mob/living/silicon/ai/agent_controlled/proc/agent_law_fingerprint()
	if(QDELETED(laws))
		return null
	return json_encode(list(laws.zeroth, laws.hacked, laws.inherent, laws.supplied))

/// Announcements/rack updates catch rapid changes; polling also catches direct list and VV edits.
/mob/living/silicon/ai/agent_controlled/proc/observe_agent_laws()
	if(!can_capture_agent_events())
		return
	var/current_laws = agent_law_fingerprint()
	if(current_laws == last_agent_laws)
		return
	last_agent_laws = current_laws
	enqueue_agent_event(list(
		"type" = "law_change",
		"time" = world.time / 10,
		"text" = "Active AI laws changed; use the complete current laws supplied with this tick.",
	))

/mob/living/silicon/ai/agent_controlled/announce_law_change(announce = TRUE)
	observe_agent_laws()
	return ..()

/mob/living/silicon/ai/agent_controlled/lawset_updated_sync_borgs(datum/source, obj/machinery/ai_law_rack/rack, announce = TRUE)
	. = ..()
	observe_agent_laws()

/mob/living/silicon/ai/agent_controlled/proc/on_agent_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	var/list/message_mods = hearing_args[HEARING_MESSAGE_MODE]
	if(message_mods?[MODE_CUSTOM_SAY_ERASE_INPUT])
		return
	capture_agent_speech(
		hearing_args[HEARING_SPEAKER],
		hearing_args[HEARING_RAW_MESSAGE],
		hearing_args[HEARING_RADIO_FREQ],
		hearing_args[HEARING_RADIO_FREQ_NAME],
		null,
		message_mods,
	)

/mob/living/silicon/ai/agent_controlled/proc/sanitize_agent_text(text, limit)
	if(!istext(text))
		return ""
	var/static/regex/control_characters = regex(@"[\x00-\x1f\x7f]", "g")
	var/plain_text = STRIP_HTML_FULL(html_decode(text), length(text) + 1)
	return copytext_char(control_characters.Replace(plain_text, ""), 1, limit + 1)

/// Accept only text already translated/filtered by the normal hearing or relay path.
/mob/living/silicon/ai/agent_controlled/proc/capture_agent_speech(atom/movable/speaker, text, radio_freq, radio_freq_name, relayed_job, list/message_mods)
	if(!can_capture_agent_events() || QDELETED(speaker) || stat || HAS_TRAIT(src, TRAIT_DEAF))
		return
	if(message_mods?["ai_agent_controller_speech"] && !CONFIG_GET(flag/ai_agent_hear_controller_speech))
		return
	if(HAS_TRAIT(speaker, TRAIT_SIGN_LANG) && is_blind())
		return
	var/atom/movable/original_speaker = speaker.GetSource() || speaker
	if(original_speaker == src)
		return
	// Poly's headset can make its repeated squawks look like crew radio; filter the actual mob, not its display name or text.
	if(istype(original_speaker, /mob/living/basic/parrot/poly))
		return
	var/obj/effect/overlay/holo_pad_hologram/hologram = original_speaker
	if(istype(hologram))
		var/obj/machinery/holopad/active_pad = current
		if(hologram.Impersonation == src || (istype(active_pad) && active_pad.masters[src] == hologram))
			return
	observe_agent_laws()
	var/channel
	if(radio_freq)
		channel = get_radio_name(radio_freq, radio_freq_name)
		if(!radio_freq_name && !GLOB.reserved_radio_frequencies["[radio_freq]"])
			for(var/default_channel, frequency in GLOB.default_radio_channels)
				if(frequency == radio_freq)
					channel = default_channel
					break
		channel = sanitize_agent_text(channel, 128)
	var/clean_text = sanitize_agent_text(text, 500)
	if(!length(clean_text))
		return
	var/event_id = message_mods?["ai_agent_event_id"]
	var/static/regex/event_id_format = regex(@"^[A-Za-z0-9_-]{1,64}$")
	if(!istext(event_id) || !event_id_format.Find(event_id))
		event_id = null
	// Use true utterance identity where available; retain the bounded legacy heuristic for paths
	// that cannot yet propagate IDs.
	var/key = event_id \
		? json_encode(list("event_id", event_id)) \
		: json_encode(list("legacy", REF(original_speaker), radio_freq, text))
	var/expiry_time = world.time - AI_AGENT_SPEECH_DEDUPE_WINDOW
	while(length(speech_seen))
		var/list/oldest_seen = speech_seen[1]
		if(oldest_seen["time"] >= expiry_time)
			break
		speech_seen.Cut(1, 2)
	for(var/list/seen as anything in speech_seen)
		if(seen["key"] == key)
			return
	speech_seen += list(list("key" = key, "time" = world.time))
	if(length(speech_seen) > 100)
		speech_seen.Cut(1, 2)
	var/obj/item/radio/source_radio = speaker.GetRadio()
	var/concealed = HAS_TRAIT(speaker, TRAIT_UNKNOWN_VOICE) || HAS_TRAIT(original_speaker, TRAIT_UNKNOWN_VOICE) || source_radio?.anonymize
	var/speaker_name = concealed ? "Unknown" : sanitize_agent_text(speaker.get_message_voice(), 128)
	var/job = relayed_job || speaker.GetJob()
	if(!job && isliving(speaker))
		var/mob/living/living_speaker = speaker
		job = living_speaker.job
	var/list/event = list(
		"type" = radio_freq ? "radio" : "speech",
		"time" = world.time / 10,
		"source" = length(speaker_name) ? speaker_name : "Unknown",
		"text" = clean_text,
	)
	if(event_id)
		event["event_id"] = event_id
	if(!concealed && isliving(original_speaker))
		event["speaker_ref"] = REF(original_speaker)
	if(!concealed && istext(job))
		event["job"] = sanitize_agent_text(job, 128)
	if(radio_freq)
		event["channel"] = channel
	enqueue_agent_event(event)

#undef AI_AGENT_ALARM_EVENT_CAMERA_LIMIT
#undef AI_AGENT_SPEECH_DEDUPE_WINDOW
