/datum/unit_test/ai_clientless_visibility

/datum/unit_test/ai_clientless_visibility/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/silicon/ai/ai = allocate(
		/mob/living/silicon/ai,
		run_loc_floor_bottom_left,
		target,
		/datum/ai_laws/default/asimov,
	)
	var/obj/item/aicard/card = allocate(/obj/item/aicard)
	ai.forceMove(card)

	TEST_ASSERT_NULL(ai.client, "Test AI should have no client")
	var/list/view_size = getviewsize(world.view)
	var/radius = round(max(view_size[1], view_size[2]) * 0.5)
	TEST_ASSERT(radius > 0, "The world view must have a nonzero radius for this test")
	var/turf/inside = locate(run_loc_floor_bottom_left.x + radius, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/turf/outside = locate(run_loc_floor_bottom_left.x + radius + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	TEST_ASSERT_NOTNULL(inside, "The test z-level must contain the inside boundary turf")
	TEST_ASSERT_NOTNULL(outside, "The test z-level must contain the outside boundary turf")
	TEST_ASSERT_EQUAL(get_dist(ai, inside), radius, "The inside turf should be at the world view boundary")
	TEST_ASSERT_EQUAL(get_dist(ai, outside), radius + 1, "The outside turf should be just beyond the world view boundary")
	TEST_ASSERT(ai.can_see(inside), "Client-less carded AI should see the world view boundary")
	TEST_ASSERT(!ai.can_see(outside), "Client-less carded AI should not see beyond the world view boundary")

/datum/unit_test/ai_clientless_eye_movement

/datum/unit_test/ai_clientless_eye_movement/Run()
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/silicon/ai/ai = allocate(
		/mob/living/silicon/ai,
		run_loc_floor_bottom_left,
		user,
		/datum/ai_laws/default/asimov,
	)
	TEST_ASSERT_NULL(ai.client, "Test AI should have no client")
	TEST_ASSERT_NOTNULL(ai.eyeobj, "AI should have a camera eye")
	var/turf/destination = get_step(run_loc_floor_bottom_left, EAST)
	TEST_ASSERT_NOTNULL(destination, "Test area must have an adjacent turf")

	ai.eyeobj.setLoc(destination)
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), destination, "Client-less AI eye should move to the destination")
	TEST_ASSERT(destination in ai.eyeobj.get_visible_turfs(), "Client-less AI eye should report its destination as visible")
	ai.eyeobj.setLoc(run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), run_loc_floor_bottom_left, "Client-less AI eye should move back to the core")
