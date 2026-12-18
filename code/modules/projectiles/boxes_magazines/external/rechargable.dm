/obj/item/ammo_box/magazine/recharge
	name = "power pack"
	desc = "A rechargeable, detachable battery that serves as a magazine for laser rifles."
	icon_state = "oldrifle-20"
	base_icon_state = "oldrifle"
	ammo_type = /obj/item/ammo_casing/laser
	caliber = CALIBER_LASER
	max_ammo = 20

/obj/item/ammo_box/magazine/recharge/Initialize(mapload)
	RegisterSignal(src, COMSIG_ITEM_CAN_INSERT_WEAPON_CHARGER, PROC_REF(can_insert_charger))
	RegisterSignal(src, COMSIG_ITEM_CHARGE_FROM_WEAPON_CHARGER, PROC_REF(charge_from_charger))

/obj/item/ammo_box/magazine/recharge/update_desc()
	. = ..()
	desc = "[initial(desc)] It has [length(stored_ammo)] shot\s left."

/obj/item/ammo_box/magazine/recharge/update_icon_state()
	. = ..()
	icon_state = "[base_icon_state]-[round(ammo_count(), 4)]"

/obj/item/ammo_box/magazine/recharge/attack_self() //No popping out the "bullets"
	return

/obj/item/ammo_box/magazine/recharge/proc/can_insert_charger(obj/charger, mob/user)
	return TRUE

/obj/item/ammo_box/magazine/recharge/proc/charge_from_charger(obj/charge_source, recharge_coeff, seconds_per_tick, available_energy)
	for(var/charge_iterations in 1 to recharge_coeff)
		if(stored_ammo.len < max_ammo)
			stored_ammo += new ammo_type(power_pack)
			charge_source.use_energy(active_power_usage * seconds_per_tick)
			if(stored_ammo.len >= max_ammo)
				return WEAPON_CHARGER_ITEM_FULLY_CHARGED
			return WEAPON_CHARGER_ITEM_NOT_CHARGED_YET
