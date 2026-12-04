GLOBAL_LIST_INIT(ai_agent_names, world.file2list("strings/names/ai_agent.txt"))

/mob/living/silicon/ai/agent_controlled
	is_agent_controlled = TRUE
	var/list/pending_events = list()
	var/dropped_events = 0
	var/control_generation = 0
	var/last_agent_laws
	var/speech_seen_at = -1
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

/mob/living/silicon/ai/agent_controlled/Login()
	control_generation++
	return ..()

/mob/living/silicon/ai/agent_controlled/proc/can_capture_agent_events()
	return CONFIG_GET(flag/ai_agent_enabled) && is_agent_controlled && !client && stat != DEAD && SSai_agent?.agent_ai == src

/mob/living/silicon/ai/agent_controlled/proc/clear_agent_events()
	pending_events = list()
	dropped_events = 0
	speech_seen = list()
	speech_seen_at = -1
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
	)

/mob/living/silicon/ai/agent_controlled/proc/sanitize_agent_text(text, limit)
	if(!istext(text))
		return ""
	var/static/regex/control_characters = regex(@"[\x00-\x1f\x7f]", "g")
	var/plain_text = STRIP_HTML_FULL(html_decode(text), length(text) + 1)
	return copytext_char(control_characters.Replace(plain_text, ""), 1, limit + 1)

/// Accept only text already translated/filtered by the normal hearing or relay path.
/mob/living/silicon/ai/agent_controlled/proc/capture_agent_speech(atom/movable/speaker, text, radio_freq, radio_freq_name, relayed_job)
	if(!can_capture_agent_events() || QDELETED(speaker) || stat || HAS_TRAIT(src, TRAIT_DEAF))
		return
	if(HAS_TRAIT(speaker, TRAIT_SIGN_LANG) && is_blind())
		return
	var/atom/movable/original_speaker = speaker.GetSource() || speaker
	if(original_speaker == src)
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
	// Multiple eyes/pads/radios may relay the same utterance in the same game tick.
	if(speech_seen_at != world.time)
		speech_seen_at = world.time
		speech_seen.Cut()
	var/key = json_encode(list(REF(original_speaker), radio_freq, text))
	if(key in speech_seen)
		return
	speech_seen += key
	// Keep duplicate tracking bounded even during a flood.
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
	if(!concealed && istext(job))
		event["job"] = sanitize_agent_text(job, 128)
	if(radio_freq)
		event["channel"] = channel
	enqueue_agent_event(event)
