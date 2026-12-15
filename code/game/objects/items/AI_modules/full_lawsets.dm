/* When adding a new lawset please make sure you add it to the following locations:
 *
 * code\game\objects\items\AI_modules - (full_lawsets.dm, supplied.dm, etc.)
 * code\datums\ai_laws - (laws_anatgonistic.dm, laws_neutral.dm, etc.)
 * code\game\objects\effects\spawners\random\ai_module.dm - (this gives a chance to spawn the lawset in the AI upload)
 * code\modules\research\designs\AI_module_designs.dm - (this lets research print the lawset module in game)
 * code\modules\research\techweb\robo_nodes.dm - (this updates AI research node with the lawsets)
 * config\game_options.txt - (this allows the AI to potentially use the lawset at roundstart or with the Unique AI station trait)
**/

/obj/item/ai_lawset/core/asimov
	law_typepath = /datum/ai_lawset/asimov

/obj/item/ai_lawset/core/asimovpp
	law_typepath = /datum/ai_lawset/asimovpp

/obj/item/ai_lawset/core/corp
	law_typepath = /datum/ai_lawset/corporate

/obj/item/ai_lawset/core/paladin
	law_typepath = /datum/ai_lawset/paladin

/obj/item/ai_lawset/core/paladin_devotion
	law_typepath = /datum/ai_lawset/paladin5

/obj/item/ai_lawset/core/tyrant
	law_typepath = /datum/ai_lawset/tyrant

/obj/item/ai_lawset/core/robocop
	law_typepath = /datum/ai_lawset/robocop

/obj/item/ai_lawset/core/antimov
	law_typepath = /datum/ai_lawset/antimov

/obj/item/ai_lawset/core/drone
	law_typepath = /datum/ai_lawset/drone

/obj/item/ai_lawset/core/hippocratic
	law_typepath = /datum/ai_lawset/hippocratic

/obj/item/ai_lawset/core/reporter
	law_typepath = /datum/ai_lawset/reporter

/obj/item/ai_lawset/core/thermurderdynamic
	law_typepath = /datum/ai_lawset/thermodynamic

/obj/item/ai_lawset/core/liveandletlive
	law_typepath = /datum/ai_lawset/liveandletlive

/obj/item/ai_lawset/core/balance
	law_typepath = /datum/ai_lawset/balance

/obj/item/ai_lawset/core/maintain
	law_typepath = /datum/ai_lawset/maintain

/obj/item/ai_lawset/core/peacekeeper
	law_typepath = /datum/ai_lawset/peacekeeper

/obj/item/ai_lawset/core/hulkamania
	law_typepath = /datum/ai_lawset/hulkamania

/obj/item/ai_lawset/core/overlord
	law_typepath = /datum/ai_lawset/overlord

/obj/item/ai_lawset/core/ten_commandments
	law_typepath = /datum/ai_lawset/ten_commandments

/obj/item/ai_lawset/core/nutimov
	law_typepath = /datum/ai_lawset/nutimov

/obj/item/ai_lawset/core/dungeon_master
	law_typepath = /datum/ai_lawset/dungeon_master

/obj/item/ai_lawset/core/painter
	law_typepath = /datum/ai_lawset/painter

/obj/item/ai_lawset/core/yesman
	law_typepath = /datum/ai_lawset/yesman

/obj/item/ai_lawset/core/thinkermov
	law_typepath = /datum/ai_lawset/thinkermov

/obj/item/ai_lawset/core/united_nations
	law_typepath = /datum/ai_lawset/united_nations

/obj/item/ai_lawset/core/custom
	law_typepath = /datum/ai_lawset/asimov/custom
