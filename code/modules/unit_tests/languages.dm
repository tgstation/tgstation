/datum/unit_test/foreigner

/datum/unit_test/foreigner/Run()
	var/mob/living/carbon/human/dummy/consistent/dummy = EASY_ALLOCATE()
	dummy.add_quirk(/datum/quirk/foreigner)

	TEST_ASSERT(dummy.has_language(/datum/language/uncommon, UNDERSTOOD_LANGUAGE), "Foreigner human can't understand uncommon")
	TEST_ASSERT(dummy.has_language(/datum/language/uncommon, SPOKEN_LANGUAGE), "Foreigner human can't speak uncommon")

	TEST_ASSERT(!dummy.has_language(/datum/language/common, UNDERSTOOD_LANGUAGE), "Foreigner human can understand common")
	TEST_ASSERT(!dummy.has_language(/datum/language/common, SPOKEN_LANGUAGE), "Foreigner human can speak common")

	var/mob/living/carbon/human/dummy/consistent/dummy_moth = EASY_ALLOCATE()
	dummy_moth.set_species(/datum/species/moth)
	dummy_moth.add_quirk(/datum/quirk/foreigner)

	TEST_ASSERT(dummy_moth.has_language(/datum/language/moffic, UNDERSTOOD_LANGUAGE), "Foreigner moth can't understand moffic")
	TEST_ASSERT(dummy_moth.has_language(/datum/language/moffic, SPOKEN_LANGUAGE), "Foreigner moth can't speak moffic")

	TEST_ASSERT(!dummy_moth.has_language(/datum/language/common, UNDERSTOOD_LANGUAGE), "Foreigner moth can understand common")
	TEST_ASSERT(!dummy_moth.has_language(/datum/language/common, SPOKEN_LANGUAGE), "Foreigner moth can speak common")


	var/mob/living/carbon/human/dummy/consistent/dummy_poor_lizard = EASY_ALLOCATE()
	dummy_poor_lizard.set_species(/datum/species/lizard)
	dummy_poor_lizard.add_quirk(/datum/quirk/foreigner)

	TEST_ASSERT(dummy_poor_lizard.has_language(/datum/language/draconic, UNDERSTOOD_LANGUAGE), "Foreigner lizard (default) can't understand draconic")
	TEST_ASSERT(dummy_poor_lizard.has_language(/datum/language/draconic, SPOKEN_LANGUAGE), "Foreigner lizard (default) can't speak draconic")

	TEST_ASSERT(!dummy_poor_lizard.has_language(/datum/language/draconic/imperial, UNDERSTOOD_LANGUAGE), "Foreigner lizard (default) can understand high draconic")
	TEST_ASSERT(!dummy_poor_lizard.has_language(/datum/language/draconic/imperial, SPOKEN_LANGUAGE), "Foreigner lizard (default) can speak high draconic")

	TEST_ASSERT(!dummy_poor_lizard.has_language(/datum/language/common, UNDERSTOOD_LANGUAGE), "Foreigner lizard (default) can understand common")
	TEST_ASSERT(!dummy_poor_lizard.has_language(/datum/language/common, SPOKEN_LANGUAGE), "Foreigner lizard (default) can speak common")

	var/mob/living/carbon/human/dummy/consistent/dummy_rich_lizard = EASY_ALLOCATE()
	dummy_rich_lizard.dna.features[DRACONIC_DIALECT] = DIALECT_IMPERIAL
	dummy_rich_lizard.set_species(/datum/species/lizard)
	dummy_rich_lizard.add_quirk(/datum/quirk/foreigner)

	TEST_ASSERT(dummy_rich_lizard.has_language(/datum/language/draconic/imperial, UNDERSTOOD_LANGUAGE), "Foreigner lizard (alt) can't understand high draconic")
	TEST_ASSERT(dummy_rich_lizard.has_language(/datum/language/draconic/imperial, SPOKEN_LANGUAGE), "Foreigner lizard (alt) can't speak high draconic")

	TEST_ASSERT(!dummy_rich_lizard.has_language(/datum/language/draconic, UNDERSTOOD_LANGUAGE), "Foreigner lizard (alt) can understand normal draconic")
	TEST_ASSERT(!dummy_rich_lizard.has_language(/datum/language/draconic, SPOKEN_LANGUAGE), "Foreigner lizard (alt) can speak normal draconic")

	TEST_ASSERT(!dummy_rich_lizard.has_language(/datum/language/common, UNDERSTOOD_LANGUAGE), "Foreigner lizard (alt) can understand common")
	TEST_ASSERT(!dummy_rich_lizard.has_language(/datum/language/common, SPOKEN_LANGUAGE), "Foreigner lizard (alt) can speak common")
