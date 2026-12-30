/datum/language/draconic
	name = "Draconic"
	desc = "The common language of Lizardfolk, composed of sibilant hisses and rattles. \
		This particular dialect is most often spoken by spacers and frontier colonists, \
		created after decades of isolation from Tizira." // also spoken by ashwalkers... and dragons, apparently
	key = "o"
	flags = LANGUAGE_TONGUELESS_SPEECH
	space_chance = 12
	sentence_chance = 0
	between_word_sentence_chance = 10
	between_word_space_chance = 75
	additional_syllable_low = 0
	additional_syllable_high = 3
	syllables = list(
		"za", "az", "ze", "ez", "zi", "iz", "zo", "oz", "zu", "uz", "zs", "sz",
		"ha", "ah", "he", "eh", "hi", "ih", "ho", "oh", "hu", "uh", "hs", "sh",
		"la", "al", "le", "el", "li", "il", "lo", "ol", "lu", "ul", "ls", "sl",
		"ka", "ak", "ke", "ek", "ki", "ik", "ko", "ok", "ku", "uk", "ks", "sk",
		"sa", "as", "se", "es", "si", "is", "so", "os", "su", "us", "ss", "ss",
		"ra", "ar", "re", "er", "ri", "ir", "ro", "or", "ru", "ur", "rs", "sr",
		"a",  "a",  "e",  "e",  "i",  "i",  "o",  "o",  "u",  "u",  "s",  "s"
	)
	special_characters = list("-")
	icon_state = "lizard"
	default_priority = 90
	default_name_syllable_min = 3
	default_name_syllable_max = 5
	random_name_spacer = "-"

	mutual_understanding = list(
		/datum/language/sign_language/lizard = 100,
		/datum/language/draconic/imperial = 80,
	)

/datum/language/draconic/get_random_name(
	gender = NEUTER,
	name_count = default_name_count,
	syllable_min = default_name_syllable_min,
	syllable_max = default_name_syllable_max,
	force_use_syllables = FALSE,
)
	if(force_use_syllables)
		return ..()
	if(gender != MALE && gender != FEMALE)
		gender = pick(MALE, FEMALE)

	if(gender == MALE)
		return "[pick(GLOB.lizard_names_male)][random_name_spacer][pick(GLOB.lizard_names_male)]"
	return "[pick(GLOB.lizard_names_female)][random_name_spacer][pick(GLOB.lizard_names_female)]"

/datum/language/draconic/imperial
	name = "High Draconic"
	desc = "The common language of Lizardfolk, composed of sibilant hisses and rattles. \
		Also known as 'The Emperor's Draconic' or 'Imperial Draconic', this particular dialect is spoken by Lizardfolk native to Tizira."
	key = "l"
	syllables = list(
		"ta", "te", "ti", "to", "tu", "ez", "la", "ro", "fe", "ss", "es", "me", "da",
		"ra", "re", "ri", "ll", "as", "fa", "mer", "za", "ze", "ssa", "ko", "ka", "de",
		"ba", "be", "ma", "bi", "sk", "hi", "hs", "ke", "ssi", "le", "mo", "is", "ek", "a",
		"e", "i", "o", "u", "u", "ru", "sa", "sr", "rs", "us"
	)
	icon_state = "lizardred"
	default_priority = 85

	mutual_understanding = list(
		/datum/language/sign_language/lizard = 100,
		/datum/language/draconic = 80,
	)
