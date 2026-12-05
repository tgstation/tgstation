/obj/item/sensor_device
	name = "handheld crew monitor" //Thanks to Gun Hog for the name!
	desc = "A miniature machine that tracks suit sensors across the station."
	icon = 'icons/obj/devices/scanner.dmi'
	icon_state = "crew_monitor"
	inhand_icon_state = "electronic"
	worn_icon_state = "electronic"
	lefthand_file = 'icons/mob/inhands/items/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/items/devices_righthand.dmi'
	interaction_flags_atom = parent_type::interaction_flags_atom | INTERACT_ATOM_ALLOW_USER_LOCATION | INTERACT_ATOM_IGNORE_MOBILITY
	interaction_flags_mouse_drop = ALLOW_RESTING
	w_class = WEIGHT_CLASS_SMALL
	slot_flags = ITEM_SLOT_BELT
	custom_price = PAYCHECK_CREW * 5
	custom_premium_price = PAYCHECK_CREW * 6
	sound_vary = TRUE
	pickup_sound = /datum/sound_effect/generic_device_pickup
	drop_sound = /datum/sound_effect/generic_device_drop

/obj/item/sensor_device/attack_self(mob/user)
	GLOB.crewmonitor.show(user,src,has_map = FALSE) //Proc already exists, just had to call it

/obj/item/sensor_device/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/drag_to_activate)
