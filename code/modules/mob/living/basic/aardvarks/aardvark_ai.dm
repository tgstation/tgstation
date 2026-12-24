/datum/ai_controller/basic_controller/aardvark
	behavior_tree_json = "code/modules/mob/living/basic/aardvarks/aardvark.bt.json"
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_PET_TARGETING_STRATEGY = /datum/targeting_strategy/basic/not_friends,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
