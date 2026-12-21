///how much projectile damage is lost when using a bad fuel
#define BAD_FUEL_DAMAGE_TAX 20
///extra chance it explodes upon firing
#define BAD_FUEL_EXPLODE_PROBABILTY 10

/obj/structure/cannon
	name = "cannon"
	desc = "Holemaker Deluxe: A sporty model with a good stop power. Any cannon enthusiast should be expected to start here."
	density = TRUE
	anchored = TRUE
	icon = 'icons/obj/weapons/cannons.dmi'
	icon_state = "falconet_patina"
	max_integrity = 300
	///whether the cannon can be unwrenched from the ground.
	var/anchorable_cannon = TRUE
	var/obj/item/loaded_item = null
	var/charge_ignited = FALSE
	var/fire_delay = 1.5 SECONDS
	var/charge_size = 15
	var/fire_sound = 'sound/items/weapons/gun/general/cannon.ogg'
	/// List of types we can load into cannons.
	/// Not at typecache because this is not particularly hot and I think it'd be funny if it was VVable
	var/list/loadables = list(/obj/item/stack/cannonball, /obj/item/ammo_casing/mm40, /obj/item/ammo_casing/a40mm, /obj/item/ammo_casing/rocket)

/obj/structure/cannon/Initialize(mapload)
	. = ..()

	create_reagents(charge_size)
	AddElement(/datum/element/simple_rotation)

/obj/structure/cannon/examine(mob/user)
	. = ..()
	. += span_notice("[src] accepts gunpowder or welding fuel.")
	. += span_warning("Using welding fuel will weaken the force of the projectile fired.")

/obj/structure/cannon/proc/fire()
	for(var/mob/shaken_mob in urange(10, src))
		if(!IS_UNCONSCIOUS_OR_CRIT(shaken_mob))
			shake_camera(shaken_mob, 3, 1)

		playsound(src, fire_sound, 50, TRUE)
		flick(icon_state + "_fire", src)

	var/obj/projectile/fired_projectile
	if(istype(loaded_item, /obj/item/stack/cannonball))
		var/obj/item/stack/cannonball/loaded_cannonball = loaded_item
		fired_projectile = new loaded_cannonball.projectile_type(loc)
	else if(istype(loaded_item, /obj/item/ammo_casing))
		var/obj/item/ammo_casing/loaded_casing = loaded_item
		fired_projectile = loaded_casing.loaded_projectile
		fired_projectile.forceMove(loc)
		loaded_casing.loaded_projectile = null

	if(!isnull(fired_projectile))
		if(reagents.has_reagent(/datum/reagent/fuel, charge_size))
			fired_projectile.damage = max(2, fired_projectile.damage - BAD_FUEL_DAMAGE_TAX)
		fired_projectile.firer = src
		fired_projectile.fired_from = src
		fired_projectile.fire(dir2angle(dir))

	reagents.remove_all()
	charge_ignited = FALSE
	QDEL_NULL(loaded_item)

/obj/structure/cannon/wrench_act(mob/living/user, obj/item/tool)
	. = ..()
	if(!anchorable_cannon)
		return FALSE
	default_unfasten_wrench(user, tool)
	return ITEM_INTERACT_SUCCESS

/obj/structure/cannon/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(charge_ignited)
		balloon_alert(user, "it's gonna fire!")
		return ITEM_INTERACT_BLOCKING

	if(is_type_in_list(tool, loadables))
		if(!isnull(loaded_item))
			balloon_alert(user, "already loaded!")
			return ITEM_INTERACT_BLOCKING

		if(isstack(tool))
			var/obj/item/stack/loading = tool
			loaded_item = loading.split_stack(1)
			balloon_alert(user, "loaded a [loading.singular_name]")
		else if(user.transferItemToLoc(tool, src))
			loaded_item = tool
			balloon_alert(user, "loaded a [tool]")
		else
			balloon_alert(user, "failed to load [tool]!")
		return ITEM_INTERACT_SUCCESS

	var/ignition_message = tool.ignition_effect(src, user)

	if(ignition_message)
		if(!reagents.has_reagent(/datum/reagent/gunpowder,charge_size) && !reagents.has_reagent(/datum/reagent/fuel,charge_size))
			balloon_alert(user, "needs [reagents.maximum_volume]u of charge!")
			return ITEM_INTERACT_BLOCKING

		visible_message(ignition_message)
		user.log_message("fired a cannon", LOG_ATTACK)
		log_game("[key_name(user)] fired a cannon in [AREACOORD(src)]")
		addtimer(CALLBACK(src, PROC_REF(fire)), fire_delay)
		charge_ignited = TRUE
		return ITEM_INTERACT_SUCCESS

	if(is_reagent_container(tool))
		var/obj/item/reagent_containers/powder_keg = tool
		if(!powder_keg.is_open_container())
			return NONE // reagent containers transfer elsewhere in the chain, be free

		if(istype(powder_keg, /obj/item/rag))
			return NONE

		if(!powder_keg.reagents.total_volume)
			balloon_alert(user, "[powder_keg] is empty!")
			return ITEM_INTERACT_BLOCKING

		if(reagents.total_volume == reagents.maximum_volume)
			balloon_alert(user, "[src] is full!")
			return ITEM_INTERACT_BLOCKING

		var/has_enough_gunpowder = powder_keg.reagents.has_reagent(/datum/reagent/gunpowder, charge_size)
		var/has_enough_alt_fuel = powder_keg.reagents.has_reagent(/datum/reagent/fuel, charge_size)
		if(!has_enough_gunpowder && !has_enough_alt_fuel)
			balloon_alert(user, "[powder_keg] needs 15u of charge to load!")
			to_chat(user, span_warning("[powder_keg] doesn't have at least 15u of gunpowder to fill [src]!"))
			return ITEM_INTERACT_BLOCKING

		if(has_enough_gunpowder)
			powder_keg.reagents.trans_to(src, charge_size, target_id = /datum/reagent/gunpowder)
			balloon_alert(user, "[src] loaded with gunpowder")
			return ITEM_INTERACT_SUCCESS

		//if(has_enough_alt_fuel) but we already know it does if we're here
		powder_keg.reagents.trans_to(src, charge_size, target_id = /datum/reagent/fuel)
		balloon_alert(user, "[src] loaded with welding fuel")
		return ITEM_INTERACT_SUCCESS
	return NONE

/obj/structure/cannon/trash
	name = "trash cannon"
	desc = "Okay, sure, you could call it a toolbox welded to an opened oxygen tank cabled to a skateboard, but it's a TRASH CANNON to us."
	icon_state = "garbagegun"
	anchored = FALSE
	anchorable_cannon = FALSE
	custom_materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 11.65, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 1.5)
	var/fires_before_deconstruction = 5

/obj/structure/cannon/trash/fire()
	var/explode_chance = istype(loaded_item, /obj/item/ammo_casing) ? 80 : 10
	var/used_alt_fuel = reagents.has_reagent(/datum/reagent/fuel, charge_size)
	if(used_alt_fuel)
		explode_chance += BAD_FUEL_EXPLODE_PROBABILTY
	. = ..()
	fires_before_deconstruction--
	if(used_alt_fuel)
		fires_before_deconstruction--
	if(prob(explode_chance))
		visible_message(span_userdanger("[src] explodes!"))
		explosion(src, heavy_impact_range = 1, light_impact_range = 5, flame_range = 5)
		return
	if(fires_before_deconstruction <= 0)
		visible_message(span_warning("[src] falls apart from operation!"))
		qdel(src)

/obj/structure/cannon/trash/Destroy()
	new /obj/item/stack/sheet/iron/five(src.loc)
	new /obj/item/stack/rods(src.loc)
	. = ..()

///A cannon found from the fishing mystery box.
/obj/structure/cannon/mystery_box
	icon_state = "mystery_box_cannon" //east facing sprite for the presented item, it'll be changed back to normal on init
	dir = EAST
	anchored = FALSE

/obj/structure/cannon/mystery_box/Initialize(mapload)
	. = ..()
	icon_state = "falconet_patina"
	reagents.add_reagent(/datum/reagent/gunpowder, charge_size)
	loaded_item = new /obj/item/stack/cannonball(src, 1)

#undef BAD_FUEL_DAMAGE_TAX
#undef BAD_FUEL_EXPLODE_PROBABILTY
