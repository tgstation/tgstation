/datum/unit_test/throw_damage

/datum/unit_test/throw_damage/Run()
	var/obj/structure/window/window = EASY_ALLOCATE()
	var/obj/item/storage/toolbox/toolbox = EASY_ALLOCATE()
	window.hitby(toolbox)
	var/expected_damage = round(toolbox.throwforce * toolbox.demolition_mod * ((100 - window.get_armor_rating(MELEE)) / 100), DAMAGE_PRECISION)
	TEST_ASSERT_EQUAL(round(window.max_integrity - window.get_integrity(), 0.01), round(expected_damage, 0.01), "Window integrity loss does not match expected damage dealt (factoring in armor and demolition modifier)")
