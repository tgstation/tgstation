/datum/preference/honorifics

	savefile_key = "honorifics"
	savefile_identifier = PREFERENCE_CHARACTER
	can_randomize = FALSE

/datum/preference/honorifics/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return

/datum/preference/honorifics/deserialize(input, datum/preferences/preferences)
	if(!islist(input))
		return null

	var/list/input_list = input
	var/list/preferred_honorifics = input_list.Copy()
	for(var/trim_type, pref_info in preferred_honorifics)
		var/datum/id_trim/real_trim = SSid_access.trim_singletons_by_path[trim_type]
		if((pref_info[HONORIFIC_TITLE] in real_trim?.honorifics) && (pref_info[HONORIFIC_POSITION] & real_trim?.honorific_positions))
			continue
		preferred_honorifics -= trim_type

	if(!length(preferred_honorifics))
		return null

	return preferred_honorifics

/datum/preference/honorifics/serialize(input)
	return (islist(input) && length(input)) ? input : null

/datum/preference/honorifics/is_valid(value, datum/preferences/preferences)
	return islist(value) || isnull(value)

/datum/preference/honorifics/create_default_value()
	return null
