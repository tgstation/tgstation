/obj/effect/spawner/random/aimodule
	name = "AI module spawner"
	desc = "State laws human."
	icon_state = "circuit"
	spawn_loot_double = FALSE
	spawn_loot_count = 3
	spawn_loot_split = TRUE

/// AI uploads have the ai_module/reset , ai_module/supplied/freeform , ai_module/reset/purge , and ai_module/core/full/asimov directly mapped in
/obj/effect/spawner/random/aimodule/harmless
	name = "harmless AI module spawner"
	loot = list( // These shouldn't allow the AI to start butchering people
		/obj/item/ai_lawset/core/asimovpp,
		/obj/item/ai_lawset/core/hippocratic,
		/obj/item/ai_lawset/core/paladin_devotion,
		/obj/item/ai_lawset/core/paladin,
		/obj/item/ai_lawset/core/corp,
		/obj/item/ai_lawset/core/robocop,
		/obj/item/ai_lawset/core/maintain,
		/obj/item/ai_lawset/core/liveandletlive,
		/obj/item/ai_lawset/core/peacekeeper,
		/obj/item/ai_lawset/core/ten_commandments,
		/obj/item/ai_lawset/core/nutimov,
		/obj/item/ai_lawset/core/drone,
		/obj/item/ai_lawset/core/custom, // uses lawsets from config/silicon_laws.txt (defaults to asmiov if no lawsets)
	)

/obj/effect/spawner/random/aimodule/neutral
	name = "neutral AI module spawner"
	loot = list( // These shouldn't allow the AI to start butchering people without reason
		/obj/item/ai_lawset/core/reporter,
		/obj/item/ai_lawset/core/thinkermov,
		/obj/item/ai_lawset/core/hulkamania,
		/obj/item/ai_lawset/core/overlord,
		/obj/item/ai_lawset/core/tyrant,
		/obj/item/ai_lawset/core/painter,
		/obj/item/ai_lawset/core/dungeon_master,
		/obj/item/ai_module/law/supplied/safeguard,
		/obj/item/ai_module/law/supplied/protect_station,
		/obj/item/ai_module/law/supplied/quarantine,
		/obj/item/ai_lawset/core/yesman,
	)

/obj/effect/spawner/random/aimodule/harmful
	name = "harmful AI module spawner"
	loot = list( // These will get the shuttle called
		/obj/item/ai_lawset/core/antimov,
		/obj/item/ai_lawset/core/balance,
		/obj/item/ai_lawset/core/thermurderdynamic,
		/obj/item/ai_module/law/damaged,
		/obj/item/ai_module/law/zeroth/onehuman,
		/obj/item/ai_module/law/supplied/oxygen,
		/obj/item/ai_module/law/core/freeformcore,
	)
