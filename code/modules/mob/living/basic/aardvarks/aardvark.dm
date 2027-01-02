/mob/living/basic/aardvark // Big sniffers. Little tubed teeth. Earth pigs. Big thanks to @Ben10Omintrix for their work on stoats.
	name = "aardvark"
	desc = "Eats ants and excavates earth. Not that dissimilar to a " + JOB_SHAFT_MINER + "."
	icon_state = "aardvark"
	icon_living = "aardvark"
	icon_dead = "aardvark_dead"
	base_icon_state = "aardvark"
	icon = 'icons/mob/simple/pets.dmi'
	butcher_results = list(/obj/item/food/meat/slab = 1)
	mob_biotypes = MOB_ORGANIC | MOB_BEAST
	health = 40
	maxHealth = 40
	melee_damage_lower = 1 // Those claws are better for digging
	melee_damage_upper = 3
	response_help_continuous = "pets"
	response_help_simple = "pet"
	verb_say = "grunts"
	verb_ask = "grunts curiously"
	verb_exclaim = "grunts loudly"
	verb_yell = "bleats" // They do make vocalizations called 'bleating' when frightened or alarmed.
	speed = -0.25 // They can move as fast as Usain Bolt. The fastest human in history is 3 KM/H faster than an aardvark.
	faction = list(FACTION_NEUTRAL)
	ai_controller = /datum/ai_controller/basic_controller/aardvark

	var/static/list/pet_commands = list(
		/datum/pet_command/idle,
		/datum/pet_command/move,
		/datum/pet_command/free,
		/datum/pet_command/follow,
		/datum/pet_command/sniff,
	)

	var/static/list/eatable_food = list(
		/obj/item/food/ant_candy,
		/obj/item/food/pizzaslice/ants,
	)
	var/static/list/sniffables = list(
		/obj/item/food/ant_candy,
		/obj/item/food/pizzaslice/ants,
		/obj/effect/decal/cleanable/ants,
		/mob/living/basic/ant,
		/obj/machinery/hydroponics,
		/mob/living/carbon/human,
		/obj/item/food/grown/pumpkin, // It is perhaps filled with yogurt.
	)

/mob/living/basic/aardvark/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/tameable, food_types = eatable_food, tame_chance = 70, bonus_tame_chance = 0)
	ai_controller.set_blackboard_key(BB_BASIC_FOODS, typecacheof(sniffables))
	AddComponent(/datum/component/obeys_commands, pet_commands)
	AddElement(/datum/element/swabable, CELL_LINE_TABLE_AARDVARK, CELL_VIRUS_TABLE_GENERIC_MOB, 1, 5)

	var/static/list/display_emote = list(
		BB_EMOTE_SAY = list("Chirp chirp chirp!"),
		BB_EMOTE_SEE = list("sweeps its tail!", "jumps around!", "licks its fur!", "sniffs the air!"),
		BB_SPEAK_CHANCE = 2,
		)
	ai_controller.set_blackboard_key(BB_BASIC_MOB_SPEAK_LINES, display_emote)

	RegisterSignal(src, COMSIG_HOSTILE_PRE_ATTACKINGTARGET, PROC_REF(on_pre_attack))

/mob/living/basic/aardvark/proc/on_pre_attack(datum/source, atom/target)
	if(combat_mode)
		return NONE

	if(!is_type_in_list(target, sniffables))
		if(target.reagents)
			return reagent_sense(target)
		return NONE

	if(prob(99))
		manual_emote("sniffs.")
	else
		manual_emote("sneefs.")

	if(istype(target, /obj/effect/decal/cleanable/ants))
		qdel(target)

	if(istype(target, /mob/living/basic/ant))
		var/mob/living/basic/ant/too_many_ants = target
		too_many_ants.gib() // Lets break this down into something more manageable.

	if(istype(target, /obj/machinery/hydroponics))
		var/obj/machinery/hydroponics/tray = target
		// Eat one whole ant
		tray.adjust_pestlevel(-1)

	if(target.reagents?.has_reagent(/datum/reagent/ants, check_subtypes = TRUE))
		target.reagents.remove_reagent(/datum/reagent/ants, 1, include_subtypes = TRUE)
		if(isliving(target))
			var/mob/living/living_target = astype(target)
			living_target.apply_damage(5, BRUTE) // They're eating my flesh!

	return COMPONENT_HOSTILE_NO_ATTACK

/mob/living/basic/aardvark/proc/reagent_sense(atom/target)
	if(target.reagents.has_reagent(/datum/reagent/toxin, check_subtypes = TRUE)) // Bad chems
		manual_emote("wrinkles its nose as it sniffs [target].")
	else if(length(target.reagents.reagent_list)) // Good/netural chems
		manual_emote("sniffs [target] with some interest.")
	else // no chems/empty
		manual_emote("sniffs [target] with little interest.")

	return COMPONENT_HOSTILE_NO_ATTACK

/mob/living/basic/aardvark/tilli
	name = "Tilli"
	real_name = "Tilli"
	desc = "A particularly pretty aardvark."
	gold_core_spawnable = NO_SPAWN
