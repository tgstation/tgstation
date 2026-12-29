/datum/techweb_node/robotics
	display_name = "Robotics"
	description = "Programmable machines that make our lives lazier."
	node_flags = parent_type::node_flags | TECHWEB_NODE_STARTER
	unlocked_designs = list(
		/datum/design/board/navbeacon,
		/datum/design/board/mechfab,
		/datum/design/paicard,
	)

/datum/techweb_node/exodrone
	display_name = "Exploration Drones"
	description = "Adapted arcade machines to covertly harness gamers' skills in controlling real drones for practical purposes."
	prerequisite_nodes = list(/datum/techweb_node/robotics)
	unlocked_designs = list(
		/datum/design/board/exodrone_console,
		/datum/design/board/exodrone_launcher,
		/datum/design/board/exoscanner,
		/datum/design/board/exoscanner_console,
	)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)

// AI root node
/datum/techweb_node/ai
	display_name = "Artificial Intelligence"
	description = "Exploration of AI systems, more intelligent than the entire crew put together."
	prerequisite_nodes = list(/datum/techweb_node/robotics)
	unlocked_designs = list(
		/datum/design/ai_lawset/asimov,
		/datum/design/ai_lawset/corporate_module,
		/datum/design/ai_lawset/default_module,
		/datum/design/ai_lawset/drone_module,
		/datum/design/ai_lawset/nutimov_module,
		/datum/design/ai_lawset/paladin_module,
		/datum/design/ai_lawset/robocop_module,
		/datum/design/ai_module/freeform_module,
		/datum/design/ai_module/oxygen_module,
		/datum/design/ai_module/protectstation_module,
		/datum/design/ai_module/quarantine_module,
		/datum/design/ai_module/safeguard_module,
		/datum/design/board/ai_law_rack,
		/datum/design/board/ai_law_rack/broadcaster,
		/datum/design/board/ai_law_rack/portable,
		/datum/design/board/aicore,
		/datum/design/board/aifixer,
		/datum/design/boris_ai_controller,
		/datum/design/intellicard,
		/datum/design/mecha_tracking_ai_control,
	)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_1_POINTS)
	announce_channels = list(RADIO_CHANNEL_SCIENCE)

/datum/techweb_node/ai/New()
	. = ..()
	if(HAS_TRAIT(SSstation, STATION_TRAIT_HUMAN_AI))
		unlocked_designs -= list(
			/datum/design/board/aicore,
			/datum/design/board/aifixer,
			/datum/design/boris_ai_controller,
			/datum/design/intellicard,
			/datum/design/mecha_tracking_ai_control,
		)
	else if(HAS_TRAIT(SSstation, STATION_TRAIT_UNIQUE_AI))
		research_costs[TECHWEB_POINT_TYPE_GENERIC] *= 3

/datum/techweb_node/ai_laws
	display_name = "Advanced AI Upgrades"
	description = "Delving into sophisticated AI directives, with hopes that they won't lead to humanity's extinction."
	prerequisite_nodes = list(/datum/techweb_node/ai)
	unlocked_designs = list(
		/datum/design/ai_power_transfer,
		/datum/design/ai_lawset/antimov_module,
		/datum/design/ai_lawset/asimovpp_module,
		/datum/design/ai_lawset/balance_module,
		/datum/design/ai_module/damaged,
		/datum/design/ai_lawset/dungeon_master_module,
		/datum/design/ai_lawset/hippocratic_module,
		/datum/design/ai_lawset/hulkamania_module,
		/datum/design/ai_lawset/liveandletlive_module,
		/datum/design/ai_lawset/maintain_module,
		/datum/design/ai_module/onehuman_module,
		/datum/design/ai_lawset/overlord_module,
		/datum/design/ai_lawset/painter_module,
		/datum/design/ai_lawset/paladin_devotion_module,
		/datum/design/ai_lawset/peacekeeper_module,
		/datum/design/ai_lawset/reporter_module,
		/datum/design/ai_lawset/ten_commandments_module,
		/datum/design/ai_lawset/thermurderdynamic_module,
		/datum/design/ai_lawset/thinkermov_module,
		/datum/design/ai_lawset/tyrant_module,
		/datum/design/ai_lawset/yesman_module,
	)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = TECHWEB_TIER_3_POINTS)
	announce_channels = list(RADIO_CHANNEL_SCIENCE, RADIO_CHANNEL_COMMAND)
