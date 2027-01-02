/// Tests that jumpsuits don't end up with different coverage after being adjusted and back
/datum/unit_test/adjust_jumpsuit/Run()
	var/list/type_paths_to_check = valid_subtypesof(/obj/item/clothing/under)
	for(var/type_path in type_paths_to_check)
		var/obj/item/clothing/under/each_jumpsuit = allocate(type_path)
		if(!each_jumpsuit.can_adjust)
			continue
		var/old_coverage = each_jumpsuit.body_parts_covered
		each_jumpsuit.toggle_jumpsuit_adjust() // fold it down
		each_jumpsuit.toggle_jumpsuit_adjust() // fold it back
		TEST_ASSERT_EQUAL(old_coverage, each_jumpsuit.body_parts_covered, "[each_jumpsuit.name] was folded down and back and has different body part coverages than when it started.")
