#define REAGENT_SPILL_DIVISOR 200
#define COOLER_JUG_EJECT_TIME (8 SECONDS)

/obj/structure/reagent_dispensers
	name = "Dispenser"
	desc = "..."
	icon = 'icons/obj/medical/chemical_tanks.dmi'
	icon_state = "water"
	abstract_type = /obj/structure/reagent_dispensers
	density = TRUE
	anchored = FALSE
	pressure_resistance = 2*ONE_ATMOSPHERE
	max_integrity = 300
	/// In units, how much the dispenser can hold
	var/tank_volume = 1000
	/// The ID of the reagent that the dispenser uses
	var/reagent_id = /datum/reagent/water
	/// Can you turn this into a plumbing tank?
	var/can_be_tanked = TRUE
	/// Is this source self-replenishing?
	var/refilling = FALSE
	/// Can this dispenser be opened using a wrench?
	var/openable = FALSE
	/// Is this dispenser slowly leaking its reagent?
	var/leaking = FALSE
	/// How much reagent to leak
	var/amount_to_leak = 10
	/// An assembly attached to the tank - if this dispenser accepts_rig
	var/obj/item/assembly_holder/rig = null
	/// Whether this dispenser can be rigged with an assembly (and blown up with an igniter)
	var/accepts_rig = FALSE
	//overlay of attached assemblies
	var/mutable_appearance/assembliesoverlay
	/// The person who attached an assembly to this dispenser, for bomb logging purposes
	var/last_rigger = ""
	/// is it climbable? some of our wall-mounted dispensers should not have this
	var/climbable = FALSE
	/// Flags passed to the reagents datum upon creation
	var/reagent_flags = DRAINABLE | AMOUNT_VISIBLE

// This check is necessary for assemblies to automatically detect that we are compatible
/obj/structure/reagent_dispensers/IsSpecialAssembly()
	return accepts_rig

/obj/structure/reagent_dispensers/Destroy()
	QDEL_NULL(rig)
	return ..()

/**
 * rig_boom: Wrapper to log when a reagent_dispenser is set off by an assembly
 *
 */
/obj/structure/reagent_dispensers/proc/rig_boom()
	log_bomber(last_rigger, "rigged [src] exploded", src)
	boom()

/obj/structure/reagent_dispensers/Initialize(mapload)
	. = ..()

	if(icon_state == "water" && check_holidays(APRIL_FOOLS))
		icon_state = "water_fools"
	if(climbable)
		AddElement(/datum/element/climbable, climb_time = 4 SECONDS, climb_stun = 4 SECONDS)
		AddElement(/datum/element/elevation, pixel_shift = 14)

/obj/structure/reagent_dispensers/examine(mob/user)
	. = ..()
	if(can_be_tanked)
		. += span_notice("Use a sheet of iron to convert this into a plumbing-compatible tank.")
	if(openable)
		if(!leaking)
			. += span_notice("Its tap looks like it could be <b>wrenched</b> open.")
		else
			. += span_warning("Its tap is <b>wrenched</b> open!")
	if(accepts_rig && get_dist(user, src) <= 2)
		if(rig)
			. += span_warning("There is some kind of device <b>rigged</b> to the tank!")
		else
			. += span_notice("It looks like you could <b>rig</b> a device to the tank.")


/obj/structure/reagent_dispensers/take_damage(damage_amount, damage_type = BRUTE, damage_flag = 0, sound_effect = 1, attack_dir)
	. = ..()
	if(. && atom_integrity > 0)
		if(tank_volume && (damage_flag == BULLET || damage_flag == LASER))
			boom()

/obj/structure/reagent_dispensers/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/assembly_holder) && accepts_rig)
		if(rig)
			balloon_alert(user, "another device is in the way!")
			return ITEM_INTERACT_BLOCKING
		var/obj/item/assembly_holder/holder = tool
		if(!(locate(/obj/item/assembly/igniter) in holder.assemblies))
			return ITEM_INTERACT_BLOCKING

		user.balloon_alert_to_viewers("attaching rig...")
		add_fingerprint(user)
		if(!do_after(user, 2 SECONDS, target = src) || !user.transferItemToLoc(holder, src))
			return ITEM_INTERACT_BLOCKING
		rig = holder
		holder.master = src
		holder.on_attach()
		assembliesoverlay = holder
		assembliesoverlay.pixel_w += 6
		assembliesoverlay.pixel_z += 1
		add_overlay(assembliesoverlay)
		RegisterSignal(src, COMSIG_IGNITER_ACTIVATE, PROC_REF(rig_boom))
		log_bomber(user, "attached [holder.name] to ", src)
		last_rigger = user
		user.balloon_alert_to_viewers("attached rig")
		return ITEM_INTERACT_SUCCESS

	if(istype(tool, /obj/item/stack/sheet/iron) && can_be_tanked)
		var/obj/item/stack/sheet/iron/metal_stack = tool
		metal_stack.use(1)
		var/obj/structure/reagent_dispensers/plumbed/storage/new_tank = new /obj/structure/reagent_dispensers/plumbed/storage(drop_location())
		new_tank.reagents.maximum_volume = reagents.maximum_volume
		reagents.trans_to(new_tank, reagents.total_volume)
		new_tank.name = "stationary [name]"
		new_tank.update_appearance(UPDATE_OVERLAYS)
		new_tank.set_anchored(anchored)
		qdel(src)
		return ITEM_INTERACT_SUCCESS

	return NONE

/obj/structure/reagent_dispensers/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == rig)
		rig = null

/obj/structure/reagent_dispensers/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(. || !rig)
		return
	// mousetrap rigs only make sense if you can set them off, can't step on them
	// If you see a mousetrap-rigged fuel tank, just leave it alone
	rig.on_found()
	if(QDELETED(src))
		return
	user.balloon_alert_to_viewers("detaching rig...")
	if(!do_after(user, 2 SECONDS, target = src))
		return
	user.balloon_alert_to_viewers("detached rig")
	user.log_message("detached [rig] from [src].", LOG_GAME)
	if(!user.put_in_hands(rig))
		rig.forceMove(get_turf(user))
	rig = null
	last_rigger = null
	cut_overlays(assembliesoverlay)
	UnregisterSignal(src, COMSIG_IGNITER_ACTIVATE)

/obj/structure/reagent_dispensers/Initialize(mapload)
	create_reagents(tank_volume, reagent_flags)
	if(reagent_id)
		reagents.add_reagent(reagent_id, tank_volume)
	. = ..()

/**
 * boom: Detonate a reagent dispenser.
 *
 * This is most dangerous for fuel tanks, which will explosion().
 * Other dispensers will scatter their contents within range.
 */
/obj/structure/reagent_dispensers/proc/boom()
	if(QDELETED(src))
		return // little bit of sanity sauce before we wreck ourselves somehow
	var/datum/reagent/fuel/volatiles = reagents.has_reagent(/datum/reagent/fuel)
	var/fuel_amt = 0
	if(istype(volatiles) && volatiles.volume >= 25)
		fuel_amt = volatiles.volume
		reagents.del_reagent(/datum/reagent/fuel) // not actually used for the explosion
	if(reagents.total_volume && !fuel_amt)
		visible_message(span_danger("\The [src] ruptures!"))
	// get deleted first so our spill can't hit or burn us again, moving out of the way instead knocks wall-mounted tanks off and booms them twice
	var/atom/spill_location = loc
	var/datum/reagents/spilled_reagents = reagents
	reagents = null
	spilled_reagents.my_atom = spill_location
	qdel(src)
	if(spilled_reagents.total_volume)
		// Leave it up to future terrorists to figure out the best way to mix reagents with fuel for a useful boom here
		chem_splash(spill_location, null, 2 + floor((spilled_reagents.total_volume + fuel_amt) / 1000), list(spilled_reagents), extra_heat=(fuel_amt / 50),adminlog=(fuel_amt<25))
	qdel(spilled_reagents)

	if(fuel_amt && spill_location) // with that done, actually explode
		spill_location.visible_message(span_danger("\The [src] explodes!"))
		// old code for reference:
		// standard fuel tank = 1000 units = heavy_impact_range = 1, light_impact_range = 5, flame_range = 5
		// big fuel tank = 5000 units = devastation_range = 1, heavy_impact_range = 2, light_impact_range = 7, flame_range = 12
		// It did not account for how much fuel was actually in the tank at all, just the size of the tank.
		// I encourage others to better scale these numbers in the future.
		// As it stands this is a minor nerf in exchange for an easy bombing technique working that has been broken for a while.
		switch(fuel_amt)
			if(25 to 150)
				explosion(spill_location, light_impact_range = 1, flame_range = 2, explosion_cause = src)
			if(150 to 300)
				explosion(spill_location, light_impact_range = 2, flame_range = 3, explosion_cause = src)
			if(300 to 750)
				explosion(spill_location, heavy_impact_range = 1, light_impact_range = 3, flame_range = 5, explosion_cause = src)
			if(750 to 1500)
				explosion(spill_location, heavy_impact_range = 1, light_impact_range = 4, flame_range = 6, explosion_cause = src)
			if(1500 to INFINITY)
				explosion(spill_location, devastation_range = 1, heavy_impact_range = 2, light_impact_range = 6, flame_range = 8, explosion_cause = src)

/obj/structure/reagent_dispensers/atom_deconstruct(disassembled = TRUE)
	if(!disassembled)
		boom()

/obj/structure/reagent_dispensers/proc/tank_leak()
	if(leaking && reagents && reagents.total_volume >= amount_to_leak)
		reagents.expose(get_turf(src), TOUCH, amount_to_leak / max(amount_to_leak, reagents.total_volume))
		reagents.remove_reagent(reagent_id, amount_to_leak)
		playsound(src, 'sound/effects/glug.ogg', 33, TRUE, SILENCED_SOUND_EXTRARANGE)
		return TRUE
	return FALSE

/obj/structure/reagent_dispensers/proc/knock_down()
	var/range = reagents.total_volume / REAGENT_SPILL_DIVISOR
	do_chem_smoke(round(range), drop_location(), drop_location(), carry = reagents, silent = FALSE, log = TRUE)
	reagents.clear_reagents()
	qdel(src)

/obj/structure/reagent_dispensers/wrench_act(mob/living/user, obj/item/tool)
	. = ..()
	if(!openable)
		return FALSE
	leaking = !leaking
	balloon_alert(user, "[leaking ? "opened" : "closed"] tap")
	user.log_message("[leaking ? "opened" : "closed"] [src].", LOG_GAME)
	tank_leak()
	return ITEM_INTERACT_SUCCESS

/obj/structure/reagent_dispensers/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	tank_leak()

/obj/structure/reagent_dispensers/watertank
	name = "water tank"
	desc = "A water tank."
	icon_state = "water"
	openable = TRUE
	climbable = TRUE

/obj/structure/reagent_dispensers/watertank/high
	name = "high-capacity water tank"
	desc = "A highly pressurized water tank made to hold gargantuan amounts of water."
	icon_state = "water_high" //I was gonna clean my room...
	tank_volume = 100000

/obj/structure/reagent_dispensers/foamtank
	name = "firefighting foam tank"
	desc = "A tank full of firefighting foam."
	icon_state = "foam"
	reagent_id = /datum/reagent/firefighting_foam
	tank_volume = 500
	openable = TRUE
	climbable = TRUE

/obj/structure/reagent_dispensers/fueltank
	name = "fuel tank"
	desc = "A tank full of industrial welding fuel. Do not consume."
	icon_state = "fuel"
	reagent_id = /datum/reagent/fuel
	openable = TRUE
	accepts_rig = TRUE
	climbable = TRUE

/obj/structure/reagent_dispensers/fueltank/Initialize(mapload)
	. = ..()

	if(check_holidays(APRIL_FOOLS))
		icon_state = "fuel_fools"

/obj/structure/reagent_dispensers/fueltank/blob_act(obj/structure/blob/B)
	boom()

/obj/structure/reagent_dispensers/fueltank/ex_act()
	boom()
	return TRUE

/obj/structure/reagent_dispensers/fueltank/fire_act(exposed_temperature, exposed_volume)
	boom()

/obj/structure/reagent_dispensers/fueltank/zap_act(power, zap_flags)
	. = ..() //extend the zap
	if(ZAP_OBJ_DAMAGE & zap_flags)
		boom()

/obj/structure/reagent_dispensers/fueltank/bullet_act(obj/projectile/hitting_projectile)
	if(hitting_projectile.damage > 0 && ((hitting_projectile.damage_type == BURN) || (hitting_projectile.damage_type == BRUTE)))
		log_bomber(hitting_projectile.firer, "detonated a", src, "via projectile")
		boom()
		return hitting_projectile.on_hit(src, 0)

	// we override parent like this because otherwise we won't actually properly log the fact that a projectile caused this welding tank to explode.
	// if this sucks, feel free to change it, but make sure the damn thing will log. thanks.
	return ..()

/obj/structure/reagent_dispensers/fueltank/welder_act(mob/living/user, obj/item/tool)
	var/obj/item/weldingtool/refilling_welder = tool
	if(istype(refilling_welder) && !refilling_welder.welding)
		if(refilling_welder.reagents.has_reagent(/datum/reagent/fuel, refilling_welder.max_fuel))
			to_chat(user, span_warning("Your [refilling_welder.name] is already full!"))
			return ITEM_INTERACT_BLOCKING
		reagents.trans_to(refilling_welder, refilling_welder.max_fuel, transferred_by = user)
		user.visible_message(span_notice("[user] refills [user.p_their()] [refilling_welder.name]."), span_notice("You refill [refilling_welder]."))
		playsound(src, 'sound/effects/refill.ogg', 50, TRUE)
		refilling_welder.update_appearance()
		return ITEM_INTERACT_SUCCESS

	var/obj/item/lighter/refilling_lighter = tool
	if(istype(refilling_lighter) && !refilling_lighter.lit)
		if(refilling_lighter.reagents.has_reagent(/datum/reagent/fuel, refilling_lighter.maximum_fuel))
			to_chat(user, span_warning("Your [refilling_lighter.name] is already full!"))
			return ITEM_INTERACT_BLOCKING
		reagents.trans_to(refilling_lighter, refilling_lighter.maximum_fuel, transferred_by = user)
		user.visible_message(span_notice("[user] refills [user.p_their()] [refilling_lighter.name]."), span_notice("You refill [refilling_lighter]."))
		playsound(src, 'sound/effects/refill.ogg', 25, TRUE)
		return ITEM_INTERACT_SUCCESS

	if(!reagents.has_reagent(/datum/reagent/fuel))
		to_chat(user, span_warning("[src] is out of fuel!"))
		return ITEM_INTERACT_BLOCKING
	user.visible_message(
		span_danger("[user] catastrophically fails at refilling [user.p_their()] [tool.name]!"),
		span_userdanger("That was stupid of you."))
	log_bomber(user, "detonated a", src, "via [tool.name]")
	boom()
	return ITEM_INTERACT_SUCCESS

/obj/structure/reagent_dispensers/fueltank/large
	name = "high capacity fuel tank"
	desc = "A tank full of a high quantity of welding fuel. Keep away from open flames."
	icon_state = "fuel_high"
	tank_volume = 5000

/// Wall mounted dispeners, like pepper spray or virus food. Not a normal tank, and shouldn't be able to be turned into a plumbed stationary one.
/obj/structure/reagent_dispensers/wall
	anchored = TRUE
	density = FALSE
	can_be_tanked = FALSE

/obj/structure/reagent_dispensers/wall/peppertank
	name = "pepper spray refiller"
	desc = "Contains condensed capsaicin for use in law \"enforcement.\""
	icon_state = "pepper"
	reagent_id = /datum/reagent/consumable/condensedcapsaicin

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/reagent_dispensers/wall/peppertank, 30)

/obj/structure/reagent_dispensers/wall/peppertank/Initialize(mapload)
	. = ..()
	if(prob(1))
		desc = "IT'S PEPPER TIME, BITCH!"
	if(mapload)
		find_and_mount_on_atom()

/obj/structure/reagent_dispensers/water_cooler
	name = "water cooler"
	desc = "A machine that cools and dispenses liquids to drink. The 'hot' handle doesn't seem to do anything."
	icon_state = "water_cooler"
	anchored = TRUE
	reagent_flags = DRAINABLE | TRANSPARENT
	tank_volume = 200
	can_be_tanked = FALSE
	max_integrity = 150
	custom_materials = list(/datum/material/plastic = SHEET_MATERIAL_AMOUNT * 25)
	///Paper cups left from the cooler.
	var/paper_cups = 25
	///Reference to our jug.
	var/obj/item/reagent_containers/cooler_jug/our_jug
	///Have we been tipped?
	var/tipped = FALSE

/obj/structure/reagent_dispensers/water_cooler/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/leanable)
	if(prob(2) && mapload)
		reagents.convert_reagent(/datum/reagent/water, /datum/reagent/consumable/fruit_punch)
	create_jug()
	update_appearance()

/obj/structure/reagent_dispensers/water_cooler/Destroy()
	. = ..()
	our_jug = null

/obj/structure/reagent_dispensers/water_cooler/examine(mob/user)
	. = ..()
	if (paper_cups > 1)
		. += "There are [paper_cups] paper cups left."
	else if (paper_cups == 1)
		. += "There is one paper cup left."
	else
		. += "There are no paper cups left."

/obj/structure/reagent_dispensers/water_cooler/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return


	if(tipped)
		balloon_alert(user, "un-tipping...")
		if(!do_after(user, 5 SECONDS, src))
			return
		tipped = FALSE
		update_appearance()
		return


	if(user.combat_mode && our_jug)
		balloon_alert(user, "removing jug...")
		if(!do_after(user, COOLER_JUG_EJECT_TIME, src))
			return
		eject_jug(user)
		return

	if(!paper_cups)
		to_chat(user, span_warning("There aren't any cups left!"))
		return
	user.visible_message(span_notice("[user] takes a cup from [src]."), span_notice("You take a paper cup from [src]."))
	var/obj/item/reagent_containers/cup/glass/sillycup/new_cup = new(get_turf(src))
	user.put_in_hands(new_cup)
	paper_cups--

/obj/structure/reagent_dispensers/water_cooler/update_icon_state()
	. = ..()
	if(tipped)
		icon_state = "water_cooler_disgraced"
	else
		if(!our_jug)
			icon_state = "water_cooler_forlorn"
		else
			icon_state = "water_cooler"

/obj/structure/reagent_dispensers/water_cooler/update_overlays()
	. = ..()
	if(!reagents)
		return

	if(!reagents.total_volume)
		return

	var/mixcolor
	var/vol_counter = 0
	var/vol_temp

	for(var/datum/reagent/stored_reagent as anything in reagents.reagent_list)
		vol_temp = stored_reagent.volume
		vol_counter += vol_temp

		var/chosen_color = stored_reagent.color
		if(istype(stored_reagent, /datum/reagent/water))
			if(!mixcolor)
				mixcolor = "#2694D6" //Override the water to be a nice blue
				continue
			else
				chosen_color = "#2694D6"
		else
			if(!mixcolor)
				mixcolor = stored_reagent.color
				continue
			else
				chosen_color = stored_reagent.color

		if (length(mixcolor) >= length(chosen_color))
			mixcolor = BlendRGB(mixcolor, chosen_color, vol_temp/vol_counter)
		else
			mixcolor = BlendRGB(chosen_color, mixcolor, vol_temp/vol_counter)

	if(mixcolor)
		var/overlay_tag
		if(vol_counter > 100)
			overlay_tag = "100"
		else
			overlay_tag = "50" //Can't be 0, because there'd be no mixcolor
		var/mutable_appearance/tank_overlay = mutable_appearance('icons/obj/medical/chemical_tanks.dmi', "water_cooler_overlay[overlay_tag]")
		tank_overlay.color = mixcolor
		. += tank_overlay

/obj/structure/reagent_dispensers/water_cooler/wrench_act(mob/living/user, obj/item/tool)
	if(user.combat_mode)
		return NONE

	. = ITEM_INTERACT_BLOCKING
	if(default_unfasten_wrench(user, tool, time = 6 SECONDS) == SUCCESSFUL_UNFASTEN)
		return ITEM_INTERACT_SUCCESS

/obj/structure/reagent_dispensers/water_cooler/attack_hand_secondary(mob/user, modifiers)
	if(tipped)
		balloon_alert(user, "it's already tipped!")
		return

	if(anchored)
		balloon_alert(user, "it's anchored!")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

	if(!do_after(user, 1.5 SECONDS, src))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	INVOKE_ASYNC(src, PROC_REF(boom), user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/structure/reagent_dispensers/water_cooler/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/reagent_containers/cooler_jug))
		return

	if(tipped)
		balloon_alert(user, "it's tipped!")
		return

	var/obj/item/reagent_containers/cooler_jug/new_jug = tool
	balloon_alert(user, "replacing jug...")
	if(!do_after(user, COOLER_JUG_EJECT_TIME, src))
		return

	if(!user.transferItemToLoc(new_jug, src))
		return ITEM_INTERACT_BLOCKING

	eject_jug(user)
	our_jug = new_jug
	our_jug.reagents.trans_to(reagents, tank_volume)
	balloon_alert(user, "attached")
	user.log_message("attached a [new_jug] to [src] at [AREACOORD(src)] containing ([new_jug.reagents.get_reagent_log_string()])", LOG_ATTACK)
	add_fingerprint(user)
	update_appearance()
	return ITEM_INTERACT_SUCCESS

/obj/structure/reagent_dispensers/water_cooler/atom_deconstruct(disassembled = TRUE)
	if(disassembled)
		return ..()
	spill(destroyed = TRUE)

/obj/structure/reagent_dispensers/water_cooler/boom()
	if(QDELETED(src))
		return
	spill()
	if(!QDELETED(src))
		tip_over()

/// Splashes our reagents and throws the jug out - destroyed moves us off the turf first so our own splash can't hit us
/obj/structure/reagent_dispensers/water_cooler/proc/spill(destroyed = FALSE)
	var/turf/spill_turf = get_turf(src)
	var/atom/jug_drop = drop_location()
	if(reagents.total_volume)
		visible_message(span_danger("\The [src] flips on it's side and spills everywhere!"))
	if(destroyed)
		moveToNullspace()
	if(reagents.total_volume)
		chem_splash(spill_turf, null, 2 + floor((reagents.total_volume) / 1000), list(reagents))
	if(QDELETED(src))
		return
	eject_jug(throw_away = TRUE, drop_at = jug_drop)
	playsound(spill_turf, 'sound/effects/glass/glassbash.ogg', 100)

///Creates an empty jug inside of the cooler. Doesn't need to be filled bc it absorbs the cooler's reagent on eject.
/obj/structure/reagent_dispensers/water_cooler/proc/create_jug()
	our_jug = new /obj/item/reagent_containers/cooler_jug(src)

///Eject the jug in a variety of ways. If there is a user, the jug goes into their hands. throw_away is passed on tip, to empty and throw the jug away. We delete the reagents since we create a splash before this is called. drop_at is where it lands when we're already off the turf.
/obj/structure/reagent_dispensers/water_cooler/proc/eject_jug(mob/living/user, throw_away = FALSE, atom/drop_at)
	if(!our_jug)
		return
	drop_at ||= drop_location()

	if(user)
		user.put_in_hands(our_jug)
	else
		our_jug.forceMove(drop_at)

	if(throw_away)
		var/turf/turf_to_throw_at = get_ranged_target_turf(drop_at, pick(GLOB.alldirs), 2)
		our_jug.throw_at(turf_to_throw_at, 2, 3)
		reagents.remove_all(tank_volume) //Gets spilled on floor during boom()
	else
		reagents.trans_to(our_jug.reagents, tank_volume)

	our_jug = null
	update_appearance()

///Handles the visual stuff related to the cooler itself tipping.
/obj/structure/reagent_dispensers/water_cooler/proc/tip_over()
	tipped = TRUE
	update_appearance()

///Pre-tipped version for mapping.
/obj/structure/reagent_dispensers/water_cooler/fallen
	tipped = TRUE
	reagent_id = null
	anchored = FALSE

/obj/structure/reagent_dispensers/water_cooler/fallen/Initialize(mapload)
	. = ..()
	tip_over()

/obj/structure/reagent_dispensers/water_cooler/fallen/create_jug()
	return

/obj/structure/reagent_dispensers/water_cooler/jugless
	reagent_id = null
	anchored = FALSE

/obj/structure/reagent_dispensers/water_cooler/jugless/create_jug()
	return

///Punch cooler. Starts full of healing juice. In case anyone wants to map one somewhere as a healing station.
/obj/structure/reagent_dispensers/water_cooler/punch_cooler
	name = "punch cooler"
	desc = "A machine that dispenses fruit punch to drink. This juice is unbearably sweet, and can only be safely consumed in the presence of a liquid cooler. Engage with caution."
	reagent_id = /datum/reagent/consumable/fruit_punch

/obj/structure/reagent_dispensers/keg
	name = "keg"
	desc = "A keg, usually filled with some low-grade, Nanotrasen brewed alcoholic drink."
	icon_state = "keg"
	openable = TRUE
	var/keg_print

/obj/structure/reagent_dispenders/keg/Initialize(mapload)
	. = ..()
	update_appearance(UPDATE_OVERLAYS)

/obj/structure/reagent_dispensers/keg/update_overlays()
	. = ..()
	if(keg_print)
		. += keg_print

/obj/structure/reagent_dispensers/keg/blob_act(obj/structure/blob/B)
	explosion(src, heavy_impact_range = 3, light_impact_range = 5, flame_range = 10, flash_range = 7)
	if(!QDELETED(src))
		qdel(src)

/obj/structure/reagent_dispensers/keg/beer
	name = "beer keg"
	desc = "Beer is liquid bread, it's good for you..."
	keg_print = "keg_beer"
	reagent_id = /datum/reagent/consumable/ethanol/beer

/obj/structure/reagent_dispensers/keg/whiskey
	name = "irish whiskey keg"
	desc = "<i>Too much of anything is bad, but too much good whiskey is barely enough.\"</i> - Mark Twain"
	keg_print = "keg_irish"
	reagent_id = /datum/reagent/consumable/ethanol/whiskey

/obj/structure/reagent_dispensers/keg/rum
	name = "rum keg"
	desc = "A keg of not just any rum, oh no. It's the famous Captain Pete's Spiced Rum. It's GRIFF in a bottle... or keg, dare I say."
	keg_print = "keg_pirate"
	reagent_id = /datum/reagent/consumable/ethanol/rum/aged

/obj/structure/reagent_dispensers/keg/gold
	name = "gold keg"
	desc = "A gaudy, gold-coated keg. It's easy to assume that whatever is inside it must be quite valuable indeed."
	icon_state = "keg_gold"

/obj/structure/reagent_dispensers/keg/gold/rum
	name = "vintage rum keg"
	desc = "A keg of Captain Pete's Spiced Rum from over half a century ago. Old recipe, strong and authentic flavor, y'aaarrrr..."
	keg_print = "keg_pirate"
	reagent_id = /datum/reagent/consumable/ethanol/rum/aged

/obj/structure/reagent_dispensers/keg/gold/irish
	name = "special irish drink keg"
	desc = "A keg full of a cocktail drink made from imported irish whiskey."
	keg_print = "keg_irish"

/obj/structure/reagent_dispensers/keg/gold/irish/Initialize(mapload)
	reagent_id = pick(
		/datum/reagent/consumable/ethanol/irishcoffee,
		/datum/reagent/consumable/ethanol/irish_cream,
		/datum/reagent/consumable/ethanol/irishcarbomb,
		/datum/reagent/consumable/ethanol/b52,
	)
	return ..()

/obj/structure/reagent_dispensers/keg/gold/trappist
	name = "trappist beer keg"
	desc = "A keg of <i>Mont de Requin Trappistes Bleu</i>. A beer normally brewed under guidelines so strict that there are only a handful of two of certified trappist beer breweries, none in the Spinward Sector."
	keg_print = "keg_beer"
	reagent_id = /datum/reagent/consumable/ethanol/trappist

/obj/structure/reagent_dispensers/wall/virusfood
	name = "virus food dispenser"
	desc = "A dispenser of low-potency virus mutagenic."
	icon_state = "virus_food"
	reagent_id = /datum/reagent/consumable/virus_food

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/reagent_dispensers/wall/virusfood, 30)

/obj/structure/reagent_dispensers/wall/virusfood/Initialize(mapload)
	. = ..()
	if(mapload)
		find_and_mount_on_atom()

/obj/structure/reagent_dispensers/cooking_oil
	name = "vat of cooking oil"
	desc = "A huge metal vat with a tap on the front. Filled with cooking oil for use in frying food."
	icon_state = "vat"
	reagent_id = /datum/reagent/consumable/nutriment/fat/oil
	openable = TRUE

/obj/structure/reagent_dispensers/servingdish
	name = "serving dish"
	desc = "A dish full of food slop for your bowl."
	icon = 'icons/obj/service/kitchen.dmi'
	icon_state = "serving"
	reagent_id = /datum/reagent/consumable/nutraslop
	anchored = TRUE

/obj/structure/reagent_dispensers/servingdish/wrench_act(mob/living/user, obj/item/tool)
	. = ..()
	default_unfasten_wrench(user, tool)
	return ITEM_INTERACT_SUCCESS

/obj/structure/reagent_dispensers/servingdish/unanchored
	anchored = FALSE

/obj/structure/reagent_dispensers/plumbed
	name = "stationary water tank"
	anchored = TRUE
	icon_state = "water_stationary"
	desc = "A stationary, plumbed, water tank."
	can_be_tanked = FALSE

/obj/structure/reagent_dispensers/plumbed/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/plumbing/simple_supply)

/obj/structure/reagent_dispensers/plumbed/wrench_act(mob/living/user, obj/item/tool)
	. = ..()
	default_unfasten_wrench(user, tool)
	return ITEM_INTERACT_SUCCESS

/obj/structure/reagent_dispensers/plumbed/storage
	name = "stationary storage tank"
	icon_state = "tank_stationary"
	reagent_id = null //start empty

/obj/structure/reagent_dispensers/plumbed/storage/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/simple_rotation)


/obj/structure/reagent_dispensers/plumbed/storage/update_overlays()
	. = ..()
	if(!reagents)
		return

	if(!reagents.total_volume)
		return

	var/mutable_appearance/tank_color = mutable_appearance('icons/obj/medical/chemical_tanks.dmi', "tank_chem_overlay")
	tank_color.color = mix_color_from_reagents(reagents.reagent_list)
	. += tank_color

/obj/structure/reagent_dispensers/plumbed/fuel
	name = "stationary fuel tank"
	icon_state = "fuel_stationary"
	desc = "A stationary, plumbed, fuel tank."
	reagent_id = /datum/reagent/fuel
	accepts_rig = TRUE

#undef REAGENT_SPILL_DIVISOR
#undef COOLER_JUG_EJECT_TIME
