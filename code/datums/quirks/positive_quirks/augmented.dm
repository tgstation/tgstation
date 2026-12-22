/datum/quirk/augmented
	name = "Brain In A Jar"
	desc = "By your own wishes or by a tragic accident, your body and all organs but your brain are fully robotic. Be careful of EMPs."
	icon = FA_ICON_ROBOT
	quirk_flags = QUIRK_HUMAN_ONLY|QUIRK_CHANGES_APPEARANCE
	value = 8
	medical_record_text = "Patient, for whatever reason, has fully robotic limbs and organs."
	hardcore_value = 0

	mail_goodies = list(/obj/item/weldingtool/mini, /obj/item/stack/cable_coil/five)

/datum/quirk/augmented/is_species_appropriate(datum/species/mob_species)
	if(ispath(mob_species, /datum/species/plasmaman) || ispath(mob_species, /datum/species/ethereal) || ispath(mob_species, /datum/species/jelly))
		return FALSE
	return ..()

/datum/quirk/augmented/add_unique(client/client_source)
	var/mob/living/carbon/human/human_holder = quirk_holder

	// get a list of the organs we are going to replace
	var/static/list/organ_slots = list(
		ORGAN_SLOT_HEART = /obj/item/organ/heart/cybernetic,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs/cybernetic,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/cybernetic,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/cybernetic,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/robot,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/robotic,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/cybernetic,
	)
	var/list/possible_organ_slots = organ_slots.Copy()
	if(!CAN_HAVE_BLOOD(human_holder))
		possible_organ_slots -= ORGAN_SLOT_HEART
	if(HAS_TRAIT(human_holder, TRAIT_NOBREATH))
		possible_organ_slots -= ORGAN_SLOT_LUNGS
	if(HAS_TRAIT(human_holder, TRAIT_LIVERLESS_METABOLISM))
		possible_organ_slots -= ORGAN_SLOT_LIVER
	if(HAS_TRAIT(human_holder, TRAIT_NOHUNGER))
		possible_organ_slots -= ORGAN_SLOT_STOMACH
	if(!length(organ_slots))
		return
	if(isfelinid(human_holder)) // if you're a felinid, get cat ears and cat fangs
		possible_organ_slots[ORGAN_SLOT_EARS] = /obj/item/organ/ears/cat/cybernetic
		possible_organ_slots[ORGAN_SLOT_FANGS] = /obj/item/organ/fangs/cat/cybernetic

	// replace organs
	for(var/i in possible_organ_slots)
		var/organ_path = possible_organ_slots[i]
		var/obj/item/organ/new_organ = new organ_path()
		new_organ.Insert(human_holder, special = TRUE, movement_flags = DELETE_IF_REPLACED)
	var/obj/item/organ/has_appendix = human_holder.get_organ_slot(ORGAN_SLOT_APPENDIX)
	if(has_appendix)
		has_appendix.Remove(human_holder) // No organic organs left, ideally.

	// replace all limbs with cybernetic limbs
	if(human_holder.get_bodypart(BODY_ZONE_L_ARM))
		human_holder.del_and_replace_bodypart(new /obj/item/bodypart/arm/left/robot, special = TRUE)
	if(human_holder.get_bodypart(BODY_ZONE_R_ARM))
		human_holder.del_and_replace_bodypart(new /obj/item/bodypart/arm/right/robot, special = TRUE)
	if(!iscerulean(human_holder)) // don't try to mess with legs on ceruleans
		if(human_holder.get_bodypart(BODY_ZONE_L_LEG))
			human_holder.del_and_replace_bodypart(new /obj/item/bodypart/leg/left/robot, special = TRUE)
		if(human_holder.get_bodypart(BODY_ZONE_R_LEG))
			human_holder.del_and_replace_bodypart(new /obj/item/bodypart/leg/right/robot, special = TRUE)
	if(human_holder.get_bodypart(BODY_ZONE_CHEST))
		human_holder.del_and_replace_bodypart(new /obj/item/bodypart/chest/robot, special = TRUE)
	if(human_holder.get_bodypart(BODY_ZONE_HEAD))
		human_holder.del_and_replace_bodypart(new /obj/item/bodypart/head/robot, special = TRUE)

/datum/quirk/augmented/post_add()
	to_chat(quirk_holder, span_bolddanger("Your body and organs are all robotic, and needs to be repaired differently than if they were organic. \n Any EMP will make them stop working entirely."))


/datum/quirk/augmented/remove()
	if(QDELING(quirk_holder))
		return

	var/mob/living/carbon/human/human_holder = quirk_holder
	human_holder.reset_to_original_bodypart(BODY_ZONE_L_ARM)
	human_holder.reset_to_original_bodypart(BODY_ZONE_R_ARM)
	if(!iscerulean(human_holder))
		human_holder.reset_to_original_bodypart(BODY_ZONE_L_LEG)
		human_holder.reset_to_original_bodypart(BODY_ZONE_R_LEG)
	human_holder.reset_to_original_bodypart(BODY_ZONE_CHEST)
	human_holder.reset_to_original_bodypart(BODY_ZONE_HEAD)
