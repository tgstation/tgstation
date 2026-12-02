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
	TEST_ASSERT(ai.can_see(target), "Client-less carded AI should use the default world view size")

/datum/unit_test/ai_clientless_interactions

/datum/unit_test/ai_clientless_interactions/Run()
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/silicon/ai/ai = allocate(
		/mob/living/silicon/ai,
		run_loc_floor_bottom_left,
		user,
		/datum/ai_laws/default/asimov,
	)
	var/obj/item/wrench = allocate(/obj/item/wrench)
	ai.is_llm_controlled = TRUE

	TEST_ASSERT_EQUAL(ai.wrench_act(user, wrench), ITEM_INTERACT_BLOCKING, \
		"An active LLM AI should retain control of its floor bolts"
	)

	var/list/examine_text = ai.examine(user)
	TEST_ASSERT(!findtext(jointext(examine_text, " "), "Core.exe has stopped responding"), \
		"An LLM AI should not appear unresponsive merely because it has no client"
	)
