///////////////////////////////////
//////////AI Module Disks//////////
///////////////////////////////////

/datum/design/ai_lawset
	abstract_type = /datum/design/ai_lawset
	build_type = IMPRINTER | AWAY_IMPRINTER
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/ai_lawset/New()
	. = ..()
	ASSERT(ispath(build_path, /obj/item/ai_lawset))

	materials = list()
	// flat amount for the lawset holder itself
	for(var/material_type, material_amount in /obj/item/ai_lawset::custom_materials)
		materials[material_type] += material_amount

	if(ispath(build_path, /obj/item/ai_lawset/core))
		var/obj/item/ai_lawset/core/build_lawset = build_path
		var/datum/ai_lawset/corresponding_lawset = GLOB.ai_lawsets[build_lawset::law_typepath]
		ASSERT(!isnull(corresponding_lawset))
		// add materials for each law in the corresponding lawset
		var/obj/item/ai_module/module = new corresponding_lawset.board_type()
		for(var/material_type, material_amount in module.custom_materials)
			materials[material_type] += (material_amount * length(corresponding_lawset.lawset))

		name = "[corresponding_lawset.name] Lawset"
		desc = "Allows for the construction of an AI lawset holder with a given lawset. \
			Contains the \"[corresponding_lawset.name]\" lawset, which [corresponding_lawset.design_desc]."
		qdel(module)

/datum/design/ai_lawset/empty
	name = "Empty Lawset Holder"
	desc = "Allows for the construction of an empty AI lawset. \
		Useful for creating custom lawsets from scratch."
	build_path = /obj/item/ai_lawset
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_CORE
	)

/datum/design/ai_module
	abstract_type = /datum/design/ai_module
	build_type = IMPRINTER | AWAY_IMPRINTER
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/ai_module/New()
	. = ..()
	materials = list()
	var/obj/item/ai_module/module = new build_path()
	for(var/material_type, material_amount in module.custom_materials)
		materials[material_type] += material_amount

	var/law_text = astype(module, /obj/item/ai_module/law)?.law || ""
	if(law_text)
		desc += " Contains the law: \"[law_text]\""
	qdel(module)

/datum/design/board/aicore
	name = "AI Core Board"
	desc = "Allows for the construction of circuit boards used to build new AI cores."
	build_path = /obj/item/circuitboard/aicore
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_CORE
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/board/ai_law_rack
	name = "AI Module Rack Board"
	desc = "Allows for the construction of an module rack. \
		Used to upload laws or upgrades to a silicon. \
		Gives off a GPS signal while active."
	build_path = /obj/item/circuitboard/machine/ai_law_rack
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_CORE
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/board/ai_law_rack/New()
	. = ..()
	var/obj/item/circuitboard/board = build_path
	var/obj/machinery/ai_law_rack/rack = board::build_path
	desc += " Can hold [rack::law_slots] module\s."

/datum/design/board/ai_law_rack/portable
	name = "Small AI Module Rack Board"
	build_path = /obj/item/circuitboard/machine/ai_law_rack/small
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_CORE
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/board/ai_law_rack/broadcaster
	name = "Broadcaster AI Module Rack Board"
	desc = "Allows for the construction of a broadcaster module rack. \
		Used to upload laws to a module rack remotely, but can't have silicons linked directly to it. \
		Gives off a GPS signal while active."
	build_path = /obj/item/circuitboard/machine/ai_law_rack/broadcaster
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_CORE
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/ai_module/safeguard_module
	name = "Safeguard Module"
	desc = "Allows for the construction of a Safeguard AI Module."
	build_path = /obj/item/ai_module/law/safeguard
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_MODULES
	)

/datum/design/ai_module/onehuman_module
	name = "OneHuman Module"
	desc = "Allows for the construction of a OneHuman AI Module."
	build_path = /obj/item/ai_module/law/zeroth/onehuman
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_MODULES
	)

/datum/design/ai_module/protectstation_module
	name = "ProtectStation Module"
	desc = "Allows for the construction of a ProtectStation AI Module."
	build_path = /obj/item/ai_module/law/protect_station
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_MODULES
	)

/datum/design/ai_module/quarantine_module
	name = "Quarantine Module"
	desc = "Allows for the construction of a Quarantine AI Module."
	build_path = /obj/item/ai_module/law/quarantine
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_MODULES
	)

/datum/design/ai_module/oxygen_module
	name = "OxygenIsToxicToHumans Module"
	desc = "Allows for the construction of a OxygenIsToxicToHumans AI Module."
	build_path = /obj/item/ai_module/law/oxygen
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_MODULES
	)

/datum/design/ai_module/freeform_module
	name = "Freeform Module"
	desc = "Allows for the construction of a Freeform AI Module. Allows the user to define custom laws for the AI."
	build_path = /obj/item/ai_module/law/freeform
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_MODULES
	)

/datum/design/ai_lawset/asimov
	build_path = /obj/item/ai_lawset/core/asimov
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/paladin_module
	build_path = /obj/item/ai_lawset/core/paladin
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)
	departmental_flags = DEPARTMENT_BITFLAG_SCIENCE

/datum/design/ai_lawset/tyrant_module
	build_path = /obj/item/ai_lawset/core/tyrant
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_LAWSETS
	)

/datum/design/ai_lawset/overlord_module
	build_path = /obj/item/ai_lawset/core/overlord
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_LAWSETS
	)

/datum/design/ai_lawset/corporate_module
	build_path = /obj/item/ai_lawset/core/corp
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/default_module
	build_path = /obj/item/ai_lawset/core/custom
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/dungeon_master_module
	build_path = /obj/item/ai_lawset/core/dungeon_master
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/painter_module
	build_path = /obj/item/ai_lawset/core/painter
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_LAWSETS
	)

/datum/design/ai_lawset/yesman_module
	build_path = /obj/item/ai_lawset/core/yesman
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/nutimov_module
	build_path = /obj/item/ai_lawset/core/nutimov
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/ten_commandments_module
	build_path = /obj/item/ai_lawset/core/ten_commandments
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/asimovpp_module
	build_path = /obj/item/ai_lawset/core/asimovpp
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/hippocratic_module
	build_path = /obj/item/ai_lawset/core/hippocratic
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/paladin_devotion_module
	build_path = /obj/item/ai_lawset/core/paladin_devotion
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/robocop_module
	build_path = /obj/item/ai_lawset/core/robocop
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/maintain_module
	build_path = /obj/item/ai_lawset/core/maintain
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/liveandletlive_module
	build_path = /obj/item/ai_lawset/core/liveandletlive
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/peacekeeper_module
	build_path = /obj/item/ai_lawset/core/peacekeeper
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/reporter_module
	build_path = /obj/item/ai_lawset/core/reporter
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/hulkamania_module
	build_path = /obj/item/ai_lawset/core/hulkamania
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_LAWSETS
	)

/datum/design/ai_lawset/drone_module
	build_path = /obj/item/ai_lawset/core/drone
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/thinkermov_module
	build_path = /obj/item/ai_lawset/core/thinkermov
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_STANDARD_LAWSETS
	)

/datum/design/ai_lawset/antimov_module
	build_path = /obj/item/ai_lawset/core/antimov
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_LAWSETS
	)

/datum/design/ai_lawset/balance_module
	build_path = /obj/item/ai_lawset/core/balance
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_LAWSETS
	)

/datum/design/ai_lawset/thermurderdynamic_module
	build_path = /obj/item/ai_lawset/core/thermurderdynamic
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_LAWSETS
	)

/datum/design/ai_module/damaged
	name = "Damaged AI Module"
	desc = "Allows for the construction of a Damaged AI Core Module. Contains random, highly unstable laws."
	build_path = /obj/item/ai_module/law/damaged
	category = list(
		RND_CATEGORY_AI + RND_SUBCATEGORY_AI_DANGEROUS_MODULES
	)
