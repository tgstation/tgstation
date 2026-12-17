/obj/item/mine
	name = "dummy mine"
	desc = "Better stay away from that thing."
	density = FALSE
	icon = 'icons/obj/weapons/grenade.dmi'
	icon_state = "landmine-inactive"
	base_icon_state = "landmine"
	throwforce = 5
	throw_range = 2
	throw_speed = 1
	obj_flags = CAN_BE_HIT
	max_integrity = 30
	/// We manually check to see if we've been triggered in case multiple atoms cross us
	/// in the time between the mine being triggered and it actually deleting, to avoid a race condition with multiple detonations
	VAR_FINAL/triggered = FALSE
	/// Whether the mine is about to be armed
	VAR_FINAL/arming = FALSE
	/// Whether the mine is fully armed and ready to detonate
	VAR_FINAL/armed = FALSE
	/// If TRUE, on mapload the mine will automatically arm itself.
	/// For mappers to add unarmed mines to their maps
	var/arm_on_mapload = TRUE
	/// Who's got their foot on the mine's pressure plate
	/// Stepping on the mine will set this to the first mob who stepped over it
	/// The mine will not detonate via movement unless the first mob steps off of it
	VAR_FINAL/datum/weakref/foot_on_mine
	/// The amount of time it takes for the mine to become armed after being activated
	var/arm_time = 3 SECONDS
	/// Whether the mine should detonate instantly when triggered.
	var/instant_detonate = FALSE

/obj/item/mine/Initialize(mapload, spawn_armed = FALSE)
	. = ..()
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
		COMSIG_ATOM_EXITED = PROC_REF(on_exited),
	)
	AddElement(/datum/element/connect_loc, loc_connections)
	ADD_TRAIT(src, TRAIT_NO_THROW_HITPUSH, INNATE_TRAIT)

	if(armed)
		update_appearance()
	else if((mapload && arm_on_mapload) || spawn_armed)
		set_armed(TRUE)

/obj/item/mine/examine(mob/user)
	. = ..()
	if(!armed)
		. += span_info("It appears to be inactive...")

	var/atom/movable/unlucky_sod = foot_on_mine?.resolve()
	if(user == unlucky_sod)
		. += span_bolddanger("The pressure plate is depressed. Any movement you make will set it off now.")
	else if(!isnull(unlucky_sod))
		. += span_danger("The pressure plate is depressed by [unlucky_sod]. Any move they make'll set it off now.")

/obj/item/mine/update_icon_state()
	. = ..()
	if(armed)
		icon_state = base_icon_state
	else
		icon_state = "[base_icon_state]-inactive"

/obj/item/mine/update_overlays()
	. = ..()
	if(armed)
		. += emissive_appearance(icon, "[base_icon_state]-em", src, alpha = src.alpha)

/// The effect of the mine
/obj/item/mine/proc/mine_effect(mob/victim)
	return

/// If the landmine was previously inactive, this beeps and displays a message marking it active
/obj/item/mine/proc/now_armed()
	set_armed(TRUE)
	playsound(src, 'sound/machines/nuke/angry_beep.ogg', 40, FALSE, -2)
	audible_message(span_grey("[src] beeps softly, indicating it is now active."), hearing_distance = COMBAT_MESSAGE_RANGE)

/obj/item/mine/proc/set_armed(new_armed)
	if(armed == new_armed)
		return
	armed = new_armed
	update_appearance()

/obj/item/mine/attack_self(mob/user, modifiers)
	. = ..()
	if(.)
		return TRUE
	if(arming)
		return FALSE

	if(armed)
		if(prob(99))
			triggermine(user)
		else
			set_armed(FALSE)
	else
		to_chat(user, span_warning("You activate [src]. <b>You have [DisplayTimeText(arm_time)] before it's armed!</b>"))
		arming = TRUE
		addtimer(CALLBACK(src, PROC_REF(now_armed)), arm_time)
	return TRUE

/obj/item/mine/attack_hand(mob/user, list/modifiers)
	if(isturf(loc) && armed && prob(99))
		triggermine(user)
		return TRUE

	// ok you just picked up a live landmine... now what?
	return ..()

/obj/item/mine/dropped(mob/user, silent)
	. = ..()
	if(user && armed && prob(80))
		triggermine(user)

/obj/item/mine/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	if(pulledby && armed)
		triggermine(pulledby)

/obj/item/mine/throw_at(atom/target, range, speed, mob/thrower, spin, diagonals_first, datum/callback/callback, force, gentle, quickstart, throw_type_path)
	if(armed && isturf(loc) && prob(50))
		triggermine((thrower in loc) ? thrower : null)
		return

	return ..()

/obj/item/mine/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	. = ..()
	if(armed && isturf(loc) && prob(80))
		triggermine(hit_atom)

/// Can this mine trigger on the passed movable?
/obj/item/mine/proc/can_trigger(atom/movable/on_who)
	if(triggered || !isturf(loc) || iseffect(on_who) || !armed)
		return FALSE

	if(on_who.anchored || HAS_TRAIT(on_who, TRAIT_WALLMOUNTED))
		return FALSE

	if(isdead(on_who)) //no ghosties.
		return FALSE

	if(astype(on_who, /mob/living)?.incorporeal_move || (on_who.movement_type & MOVETYPES_NOT_TOUCHING_GROUND))
		return foot_on_mine ? IS_WEAKREF_OF(on_who, foot_on_mine) : FALSE //Only go boom if their foot was on the mine PRIOR to flying/phasing. You fucked up, you live with the consequences.

	return TRUE

/obj/item/mine/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER

	if(arrived == src || !can_trigger(arrived))
		return
	if(instant_detonate)
		visible_message(span_danger("[icon2html(src, viewers(src))] *click*"))
		playsound(src, 'sound/machines/click.ogg', 60, TRUE)
		triggermine(arrived)
		return

	// Someone already on it
	if(foot_on_mine?.resolve())
		return

	var/gonna_blow
	if(arrived.flags_1 & ON_BORDER_1)
		if(arrived.dir == get_dir(old_loc, src)) //see if a partial tile atom has passed the mine
			gonna_blow = TRUE
		else
			return //it didn't actually touch the mine, don't blow

	visible_message(span_danger("[icon2html(src, viewers(src))] *click*"))
	playsound(src, 'sound/machines/click.ogg', 60, TRUE)
	if(gonna_blow)
		RegisterSignal(arrived, COMSIG_MOVABLE_MOVED, PROC_REF(triggermine)) //wait for it to finish the movement before blowing so it takes proper damage
		return

	foot_on_mine = WEAKREF(arrived)


/obj/item/mine/proc/on_exited(datum/source, atom/movable/gone, direction)
	SIGNAL_HANDLER

	if(gone == src || !can_trigger(gone))
		return

	if(!foot_on_mine && gone.flags_1 & ON_BORDER_1)
		if(gone.dir == REVERSE_DIR(direction)) //see if a north facing border atom (ie window) travels south (and other directions as needed)
			visible_message(span_danger("[icon2html(src, viewers(src))] *click*"))
			playsound(src, 'sound/machines/click.ogg', 60, TRUE)
			triggermine() //it "passed" over the mine briefly, triggering it in the process
		return //either it blew up the mine, or it didn't and we don't have to worry about anything else.

	// Check that the guy who's on it is stepping off
	if(foot_on_mine && !IS_WEAKREF_OF(gone, foot_on_mine))
		return

	triggermine(gone)
	foot_on_mine = null

/obj/item/mine/atom_break(damage_flag)
	if(prob(50) && armed)
		triggermine()
	return ..()

/obj/item/mine/atom_destruction(damage_flag)
	if(armed)
		triggermine()
	return ..()

/// When something sets off a mine
/obj/item/mine/proc/triggermine(atom/movable/triggerer)
	if(triggered) //too busy detonating to detonate again
		return
	if(triggerer)
		visible_message(span_danger("[triggerer] sets off [icon2html(src, viewers(src))] [src]!"))
	else
		visible_message(span_danger("[icon2html(src, viewers(src))] [src] detonates!"))

	do_sparks(3, TRUE, src)
	mine_effect(triggerer)
	triggered = TRUE
	SEND_SIGNAL(src, COMSIG_MINE_TRIGGERED, triggerer)
	qdel(src)

/obj/item/mine/explosive
	name = "explosive mine"
	/// The devastation range of the resulting explosion.
	var/range_devastation = 0
	/// The heavy impact range of the resulting explosion.
	var/range_heavy = 1
	/// The light impact range of the resulting explosion.
	var/range_light = 2
	/// The flame range of the resulting explosion.
	var/range_flame = 0
	/// The flash range of the resulting explosion.
	var/range_flash = 3

/obj/item/mine/explosive/mine_effect(mob/victim)
	explosion(src, range_devastation, range_heavy, range_light, range_flame, range_flash)

/obj/item/mine/explosive/light
	name = "low-yield explosive mine"
	range_heavy = 0
	range_light = 3
	range_flash = 2

/obj/item/mine/explosive/heavy
	name = "high-yield explosive mine"

/obj/item/mine/explosive/flame
	name = "incendiary explosive mine"
	range_heavy = 0
	range_light = 1
	range_flame = 3

/obj/item/mine/explosive/flash
	name = "blinding explosive mine"
	range_heavy = 0
	range_light = 1
	range_flash = 6

/obj/item/mine/stun
	name = "stun mine"
	var/stun_time = 80

/obj/item/mine/stun/mine_effect(mob/living/victim)
	if(isliving(victim) && Adjacent(victim))
		victim.Paralyze(stun_time)

/obj/item/mine/kickmine
	name = "kick mine"
	instant_detonate = TRUE

/obj/item/mine/kickmine/mine_effect(mob/victim)
	if(isliving(victim) && victim.client && Adjacent(victim))
		to_chat(victim, span_userdanger("You have been kicked FOR NO REISIN!"))
		qdel(victim.client)

/obj/item/mine/gas
	name = "oxygen mine"
	instant_detonate = TRUE
	var/gas_amount = 360
	var/gas_type = GAS_O2

/obj/item/mine/gas/mine_effect(mob/victim)
	atmos_spawn_air("[gas_type]=[gas_amount]")

/obj/item/mine/gas/plasma
	name = "plasma mine"
	gas_type = GAS_PLASMA

/obj/item/mine/gas/n2o
	name = "\improper N2O mine"
	gas_type = GAS_N2O

/obj/item/mine/gas/water_vapor
	name = "chilled vapor mine"
	gas_amount = 500
	gas_type = GAS_WATER_VAPOR

/obj/item/mine/sound
	name = "honkblaster 1000"
	instant_detonate = TRUE
	var/sound = 'sound/items/bikehorn.ogg'

/obj/item/mine/sound/mine_effect(mob/victim)
	playsound(loc, sound, 100, TRUE)

/obj/item/mine/sound/bwoink
	name = "bwoink mine"
	sound = 'sound/effects/adminhelp.ogg'

/// These mines spawn pellet_clouds around them when triggered
/obj/item/mine/shrapnel
	name = "shrapnel mine"
	/// The type of projectiles we're shooting out of this
	var/shrapnel_type = /obj/projectile/bullet/shrapnel
	/// Broadly, how many pellets we're spawning, the total is n! - (n-1)! pellets, so don't set it too high. For reference, 15 is probably pushing it at MAX
	var/shrapnel_magnitude = 3
	/// If TRUE, we spawn extra pellets to eviscerate the person who stepped on it, otherwise it just spawns a ring of pellets around the tile we're on (making setting it off an offensive move)
	var/shred_triggerer = FALSE

/obj/item/mine/shrapnel/mine_effect(mob/victim)
	return

/obj/item/mine/shrapnel/triggermine(atom/movable/AM)
	AddComponent(/datum/component/pellet_cloud, projectile_type=shrapnel_type, magnitude=shrapnel_magnitude)
	return ..()

/obj/item/mine/shrapnel/sting
	name = "stinger mine"
	shrapnel_type = /obj/projectile/bullet/pellet/stingball

/obj/item/mine/shrapnel/capspawn
	name = "\improper AP mine"
	desc = "A defensive landmine filled with 'AP shrapnel', good for defending cramped spaces without breaching hulls. The AP stands for 'Asset Protection', though it's still plenty nasty against any fool who sets it off."
	shrapnel_type = /obj/projectile/bullet/pellet/capmine
	shrapnel_magnitude = 4
	shred_triggerer = TRUE
	light_range = 1.6
	light_power = 2
	light_color = COLOR_VIVID_RED

/obj/item/mine/shrapnel/capspawn/now_armed()
	. = ..()
	set_light_on(TRUE)
