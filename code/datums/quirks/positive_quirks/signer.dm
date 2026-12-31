/datum/quirk/item_quirk/signer
	name = "Signer"
	desc = "You possess communication skills in Galactic Sign Language, and possibly even a sign language native to your culture."
	icon = FA_ICON_HANDS
	value = 4
	quirk_flags = QUIRK_HUMAN_ONLY|QUIRK_CHANGES_APPEARANCE
	medical_record_text = "Patient can communicate with sign language."
	mail_goodies = list(/obj/item/clothing/gloves/radio)

	VAR_PRIVATE/list/granted_languages = list(/datum/language/sign_language/common)

/datum/quirk/item_quirk/signer/add(client/client_source)
	if(islizard(quirk_holder))
		granted_languages += /datum/language/sign_language/lizard
	else if(ismoth(quirk_holder))
		granted_languages += /datum/language/sign_language/moth
	// mirrored in foreigner because we may have been added first
	else if(quirk_holder.has_quirk(/datum/quirk/foreigner))
		granted_languages += /datum/language/sign_language/uncommon

	for(var/language_type in granted_languages)
		quirk_holder.grant_language(language_type, ALL, LANGUAGE_QUIRK)
	quirk_holder.set_active_language(/datum/language/sign_language/common)

/datum/quirk/item_quirk/signer/add_unique(client/client_source)
	var/obj/item/clothing/gloves/gloves_type = /obj/item/clothing/gloves/radio
	if(isplasmaman(quirk_holder))
		gloves_type = /obj/item/clothing/gloves/color/plasmaman/radio
	give_item_to_holder(gloves_type, list(LOCATION_GLOVES, LOCATION_HANDS))

/datum/quirk/item_quirk/signer/remove()
	if(QDELETED(quirk_holder))
		return
	for(var/language_type in granted_languages)
		quirk_holder.remove_language(language_type, ALL, LANGUAGE_QUIRK)
	quirk_holder.get_selected_language()
