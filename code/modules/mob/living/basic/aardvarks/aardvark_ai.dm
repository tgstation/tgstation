/datum/ai_controller/basic_controller/aardvark
	behavior_tree_json = "code/modules/mob/living/basic/aardvarks/aardvark.bt.json"
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic/of_size/smaller,
		BB_PET_TARGETING_STRATEGY = /datum/targeting_strategy/basic/not_friends,
		BB_GUILTY_CONSCIOUS_CHANCE = 5,
		BB_STEAL_CHANCE = 25,
		BB_STEAL_TARGET_PRIORITIES = list(
			/obj/item/disk/nuclear = 70,
			/obj/item/card/id = 50,
			/obj/item/gun = 30,
			/obj/item/grenade = 30,
		),
		BB_STEAL_FALLBACK_PRIORITY = 5,
		BB_BABIES_PARTNER_TYPES = list(/mob/living/basic/aardvark),
		BB_BABIES_CHILD_TYPES = list(/mob/living/basic/aardvark/calf),
		BB_FUCKS = TRUE
	)
	ai_movement = /datum/ai_movement/basic_avoidance

/datum/ai_controller/basic_controller/aardvark/calf
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic/of_size/smaller,
		BB_PET_TARGETING_STRATEGY = /datum/targeting_strategy/basic/not_friends,
		BB_GUILTY_CONSCIOUS_CHANCE = 5,
		BB_STEAL_CHANCE = 2,
		BB_STEAL_TARGET_PRIORITIES = list(
			/obj/item/disk/nuclear = 500,
			/obj/item/card/id = 50,
			/obj/item/gun = 30,
			/obj/item/grenade = 30,
		),
		BB_STEAL_FALLBACK_PRIORITY = 5,
		BB_FUCKS = FALSE
	)
	ai_movement = /datum/ai_movement/basic_avoidance

/// Finds something sniffable, eating it if it's bugs
/datum/bt_node/ai_behavior/hunt_target/aardvark_sniff
	always_reset_target = TRUE

/datum/bt_node/ai_behavior/hunt_target/find_hive/target_caught(mob/living/hunter, /obj/hive_target)
	if(!length(hive.honeycombs))
		return
	var/obj/item/food/honeycomb/honey_food = pick_n_take(hive.honeycombs)
	if(isnull(honey_food))
		return
	honey_food.forceMove(get_turf(src))
