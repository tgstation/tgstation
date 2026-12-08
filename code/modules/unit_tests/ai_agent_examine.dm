/// Restore the examine config even if a test assertion aborts Run().
/datum/ai_agent_test_examine_guard
	var/datum/config_entry/flag/entry
	var/old_value

/datum/ai_agent_test_examine_guard/New(enabled = TRUE)
	. = ..()
	entry = config.entries_by_type[/datum/config_entry/flag/ai_agent_examine_enabled]
	old_value = entry.config_entry_value
	entry.config_entry_value = enabled

/datum/ai_agent_test_examine_guard/Destroy()
	entry.config_entry_value = old_value
	entry = null
	return ..()

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/examine_test
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/examine_test

/datum/unit_test/ai_agent_examine_action

/datum/unit_test/ai_agent_examine_action/proc/examine(datum/controller/subsystem/ai_agent/controller, target_ref)
	var/list/results = controller.handle_tick_actions(list(list("type" = "examine", "target_ref" = target_ref)))
	return results[1]

/datum/unit_test/ai_agent_examine_action/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/turf/seen_turf = run_loc_floor_bottom_left
	var/turf/unseen_turf = run_loc_floor_top_right
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, seen_turf, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/examine_test/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/examine_test)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "examine"
	controller.actions_enabled = TRUE
	allocate(/datum/ai_agent_test_agent_guard, ai)
	ai.eyeobj.setLoc(seen_turf)
	controller.test_eye_visible_turfs = list(seen_turf)
	controller.hidden_camera_turf = unseen_turf
	var/mob/living/carbon/human/crew = allocate(/mob/living/carbon/human/consistent, seen_turf)
	crew.mind_initialize()
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, seen_turf)
	door.invisibility = 0

	// Disabled by default config.
	var/datum/ai_agent_test_examine_guard/off_guard = new(FALSE)
	controller.build_tick_snapshot()
	TEST_ASSERT_EQUAL(examine(controller, REF(door))["reason"], "disabled", "Examine must be gated by config")
	TEST_ASSERT(!("examine_text" in examine(controller, REF(door))), "Disabled examine must not send text")
	qdel(off_guard)
	allocate(/datum/ai_agent_test_examine_guard)

	// Visible snapshot entities can be examined, and a client-less AI is fine.
	controller.action_cooldowns = list()
	TEST_ASSERT_NULL(ai.client, "The test AI must be client-less")
	var/list/result = examine(controller, REF(door))
	TEST_ASSERT(result["ok"], "A visible snapshot entity must be examinable: [result["reason"]]")
	TEST_ASSERT(istext(result["examine_text"]), "A successful examine must carry text")
	TEST_ASSERT(length_char(result["examine_text"]) <= 1000, "Examine text must be capped")
	result = examine(controller, REF(door))
	TEST_ASSERT_EQUAL(result["reason"], "cooldown", "Repeated examines of one target must be cooled down")
	controller.action_cooldowns = list()
	TEST_ASSERT(examine(controller, REF(crew))["ok"], "Visible crew must be examinable")

	var/obj/structure/closet/locker = allocate(/obj/structure/closet, seen_turf)
	TEST_ASSERT(locker.insert(crew), "The crew member must enter the closed locker")
	TEST_ASSERT_EQUAL(crew.loc, locker, "The crew member must enter the closed locker")
	controller.action_cooldowns = list()
	TEST_ASSERT_EQUAL(examine(controller, REF(crew))["reason"], "not_visible", "A hidden locker occupant must not be examinable")
	crew.forceMove(seen_turf)

	// Truncation and markup stripping.
	controller.action_cooldowns = list()
	door.desc = "<b>[repeat_string(2000, "a")]</b>\n<i>tail</i>"
	result = examine(controller, REF(door))
	TEST_ASSERT_EQUAL(length_char(result["examine_text"]), 1000, "Long examine text must be truncated to the protocol limit")
	TEST_ASSERT(!findtext(result["examine_text"], "<") && !findtext(result["examine_text"], "\n"), "Markup and newlines must be removed")

	// Invisible, out-of-view, stale and malformed refs are rejected.
	controller.action_cooldowns = list()
	door.invisibility = INVISIBILITY_MAXIMUM
	TEST_ASSERT_EQUAL(examine(controller, REF(door))["reason"], "not_visible", "Invisible targets must be rejected")
	door.invisibility = 0
	controller.action_cooldowns = list()
	var/obj/machinery/door/airlock/far_door = allocate(/obj/machinery/door/airlock, unseen_turf)
	far_door.invisibility = 0
	controller.build_tick_snapshot()
	TEST_ASSERT_EQUAL(examine(controller, REF(far_door))["reason"], "invalid_ref", "Entities outside the snapshot must be rejected")
	controller.snapshot_entity_refs[REF(far_door)] = TRUE
	TEST_ASSERT_EQUAL(examine(controller, REF(far_door))["reason"], "not_visible", "Out-of-view targets must be rejected even if listed")
	controller.hidden_camera_turf = seen_turf
	controller.action_cooldowns = list()
	TEST_ASSERT_EQUAL(examine(controller, REF(door))["reason"], "not_visible", "Targets that lose camera coverage must be rejected")
	controller.hidden_camera_turf = unseen_turf
	var/stale_ref = REF(door)
	qdel(door)
	controller.action_cooldowns = list()
	TEST_ASSERT_EQUAL(examine(controller, stale_ref)["reason"], "invalid_ref", "Stale refs must be rejected")
	TEST_ASSERT_EQUAL(examine(controller, "not-a-ref")["reason"], "invalid_ref", "Malformed refs must be rejected")
	var/list/bad_args = controller.handle_tick_actions(list(list("type" = "examine")))
	TEST_ASSERT_EQUAL(bad_args[1]["reason"], "invalid_args", "A missing target_ref is invalid")
