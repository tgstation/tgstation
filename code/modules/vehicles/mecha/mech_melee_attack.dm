/**
 * ## Mech melee attack
 * Called when a mech melees a target with fists
 * Handles damaging the target & associated effects
 * return value is number of damage dealt. returning a value puts our mech onto attack cooldown.
 * Arguments:
 * * mecha_attacker: Mech attacking this target
 * * user: mob that initiated the attack from inside the mech as a controller
 */
/atom/proc/mech_melee_attack(obj/vehicle/sealed/mecha/mecha_attacker, mob/living/user)
	return FALSE

/turf/closed/wall/mech_melee_attack(obj/vehicle/sealed/mecha/mecha_attacker, mob/living/user)
	if(!user?.combat_mode)
		return FALSE

	mecha_attacker.do_attack_animation(src)
	switch(mecha_attacker.damtype)
		if(BRUTE)
			playsound(src, mecha_attacker.brute_attack_sound, 50, TRUE)
		if(BURN)
			playsound(src, mecha_attacker.burn_attack_sound, 50, TRUE)
		else
			return FALSE
	combat_message(
		attacker = mecha_attacker,
		defender = src,
		to_attacker = "You hit [src]!",
		to_blind_attacker = "You hit [src]!",
		to_viewers = "[mecha_attacker] hits [src]!",
		to_blind_viewers = "You hear a smash!",
	)
	if(prob(hardness + mecha_attacker.force) && mecha_attacker.force > 20)
		dismantle_wall(TRUE)
		playsound(src, mecha_attacker.destroy_wall_sound, 100, TRUE)
	else
		add_dent(WALL_DENT_HIT)
	return TRUE

/obj/structure/mech_melee_attack(obj/vehicle/sealed/mecha/mecha_attacker, mob/living/user)
	if(!user?.combat_mode)
		return FALSE

	mecha_attacker.do_attack_animation(src)
	switch(mecha_attacker.damtype)
		if(BRUTE)
			playsound(src, 'sound/items/weapons/punch4.ogg', 50, TRUE)
		if(BURN)
			playsound(src, 'sound/items/tools/welder.ogg', 50, TRUE)
		else
			return FALSE
	combat_message(
		attacker = mecha_attacker,
		defender = src,
		to_attacker = "You hit [src]!",
		to_blind_attacker = "You hit something!",
		to_viewers = "[mecha_attacker] hits [src]!",
		to_blind_viewers = "You hear a smash!",
	)
	// multiplied by 3 so we can hit objs hard but not be overpowered against mobs.
	take_damage(mecha_attacker.force * 3, mecha_attacker.damtype, "melee", FALSE, get_dir(src, mecha_attacker))
	return TRUE

/obj/machinery/mech_melee_attack(obj/vehicle/sealed/mecha/mecha_attacker, mob/living/user)
	if(!user?.combat_mode)
		return FALSE

	mecha_attacker.do_attack_animation(src)
	switch(mecha_attacker.damtype)
		if(BRUTE)
			playsound(src, mecha_attacker.brute_attack_sound, 50, TRUE)
		if(BURN)
			playsound(src, mecha_attacker.burn_attack_sound, 50, TRUE)
		else
			return FALSE
	combat_message(
		attacker = mecha_attacker,
		defender = src,
		to_attacker = "You hit [src]!",
		to_blind_attacker = "You hit something!",
		to_viewers = "[mecha_attacker] hits [src]!",
		to_blind_viewers = "You hear a smash!",
	)
	// multiplied by 3 so we can hit objs hard but not be overpowered against mobs.
	take_damage(mecha_attacker.force * 3, mecha_attacker.damtype, "melee", FALSE, get_dir(src, mecha_attacker))
	return TRUE

/obj/structure/window/mech_melee_attack(obj/vehicle/sealed/mecha/mecha_attacker, mob/living/user)
	if(!user?.combat_mode)
		return FALSE
	if(!can_be_reached())
		return FALSE

	mecha_attacker.do_attack_animation(src)
	switch(mecha_attacker.damtype)
		if(BRUTE)
			playsound(src, mecha_attacker.brute_attack_sound, 50, TRUE)
		if(BURN)
			playsound(src, mecha_attacker.burn_attack_sound, 50, TRUE)
		else
			return FALSE
	combat_message(
		attacker = mecha_attacker,
		defender = src,
		to_attacker = "You smash [src]!",
		to_blind_attacker = "You smash something!",
		to_viewers = "[mecha_attacker] smashes [src]!",
		to_blind_viewers = "You hear something shatter!",
	)
	// Additionally destroy any grilles
	for(var/obj/structure/grille/grille in loc)
		grille.take_damage(mecha_attacker.force * 10, mecha_attacker.damtype, "melee", FALSE, get_dir(src, mecha_attacker))
	take_damage(mecha_attacker.force * 100, mecha_attacker.damtype, "melee", FALSE, get_dir(src, mecha_attacker))
	return TRUE

/obj/vehicle/mech_melee_attack(obj/vehicle/sealed/mecha/mecha_attacker, mob/living/user)
	if(!user?.combat_mode)
		return FALSE

	mecha_attacker.do_attack_animation(src)
	switch(mecha_attacker.damtype)
		if(BRUTE)
			playsound(src, 'sound/items/weapons/punch4.ogg', 50, TRUE)
		if(BURN)
			playsound(src, 'sound/items/tools/welder.ogg', 50, TRUE)
		else
			return FALSE
	combat_message(
		attacker = mecha_attacker,
		defender = src,
		to_attacker = "You hit [src]!",
		to_blind_attacker = "You hit something!",
		to_viewers = "[mecha_attacker] hits [src]!",
		to_blind_viewers = "You hear a smash!",
	)
	take_damage(mecha_attacker.force, mecha_attacker.damtype, "melee", FALSE, get_dir(src, mecha_attacker))
	return TRUE

/mob/living/mech_melee_attack(obj/vehicle/sealed/mecha/mecha_attacker, mob/living/user)
	if(!user?.combat_mode)
		if(!isnull(user))
			log_combat(user, src, "pushed", mecha_attacker)
		step_away(src, mecha_attacker)
		combat_message(
			attacker = mecha_attacker,
			defender = src,
			to_attacker = "You push [src] out of the way.",
			to_defender = "[mecha_attacker] pushes you out of the way.",
			to_blind_attacker = "You push something out of the way.",
			to_blind_defender = "Something pushes you out of the way.",
			to_viewers = "[mecha_attacker] pushes [src] out of the way.",
			to_blind_viewers = "You hear aggressive shuffling.",
			dangerous = FALSE,
		)
		return TRUE

	if(!isnull(user) && HAS_TRAIT(user, TRAIT_PACIFISM))
		to_chat(user, span_warning("You don't want to harm other living beings!"))
		return FALSE

	mecha_attacker.do_attack_animation(src)
	if(mecha_attacker.damtype == BRUTE)
		step_away(src, mecha_attacker, 15)

	var/attack_damage = rand(mecha_attacker.force * 0.5, mecha_attacker.force)
	var/def_zone = get_random_valid_zone(user?.zone_selected, even_weights = TRUE)
	if(check_block(mecha_attacker, attack_damage, "the [mecha_attacker.attack_verbs[1]]", attack_type = OVERWHELMING_ATTACK))
		return TRUE

	if(mecha_attacker.damtype == BRUTE || mecha_attacker.damtype == BURN)
		attack_damage = apply_damage(
			damage = attack_damage,
			damagetype = mecha_attacker.damtype,
			def_zone = def_zone,
			blocked = run_armor_check(def_zone, MELEE),
			attacking_item = mecha_attacker,
			attack_direction = get_dir(mecha_attacker, src),
			damage_flags = DAMAGE_RETURN_CALCULATED,
		)

	mecha_attacker.melee_attack_effect(src, attack_damage, def_zone)
	switch(mecha_attacker.damtype)
		if(BRUTE)
			playsound(src, mecha_attacker.brute_attack_sound, 50, TRUE)
		if(BURN)
			playsound(src, mecha_attacker.burn_attack_sound, 50, TRUE)
		if(TOX)
			playsound(src, mecha_attacker.tox_attack_sound, 50, TRUE)

	combat_message(
		attacker = mecha_attacker,
		defender = src,
		to_attacker = "You [mecha_attacker.attack_verbs[1]] [src]!",
		to_defender = "[mecha_attacker] [mecha_attacker.attack_verbs[2]] you!",
		to_blind_attacker = "You [mecha_attacker.attack_verbs[1]] something!",
		to_blind_defender = "Something [mecha_attacker.attack_verbs[2]] you!",
		to_viewers = "[mecha_attacker] [mecha_attacker.attack_verbs[1]] [src]!",
		to_blind_viewers = "You hear a sickening sound of flesh [mecha_attacker.attack_verbs[3]] flesh!",
		dangerous = TRUE,
	)
	return TRUE
