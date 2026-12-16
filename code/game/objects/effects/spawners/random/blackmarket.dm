//clothing
//no clothing for the time being

//consumables

/obj/effect/spawner/random/edible_food
	name = "scam spawner"
	loot = list(
		/obj/item/food/cake/birthday/energy,
		/obj/item/food/pizza/arnold,
		/obj/item/food/sustenance_bar/mint,
		/obj/item/food/mint,
		/obj/item/food/sandwich/death,
		/obj/item/food/grown/berries/death,
		/mob/living/basic/goose/vomit,
		/obj/item/storage/box/gum/bubblegum,
		/obj/item/reagent_containers/cup/bottle/spewium,
		/obj/item/pizzabox,
		/obj/item/pizzabox/margherita,
		/obj/item/pizzabox/meat,
		/obj/item/pizzabox/mushroom,
		/obj/item/pizzabox/pineapple,
		/obj/item/pizzabox/vegetable,
		/obj/item/pizzabox/bomb/armed,
		/obj/structure/closet/crate/secure/freezer/pizza,
		/obj/item/book/granter/action/spell/summon_cheese,
		/obj/item/gun/magic/wand/pizza,
		/obj/item/storage/box/donkpockets/donkpocketgondola,
		/obj/item/food/meat/steak/gondola,
		/obj/item/food/meat/cutlet/gondola,
	)

//misc

/obj/effect/spawner/random/blackmarketpirate
	name = "Pirate booty spawner"
	loot = list(
		/obj/item/clothing/head/costume/pirate/armored = 10,
		/obj/item/clothing/shoes/pirate/armored = 10,
		/obj/item/clothing/suit/costume/pirate/armored = 10,
		/obj/item/book/granter/crafting_recipe/trash_cannon = 10,
		/obj/item/claymore/cutlass/old = 10,
		/obj/item/stack/cannonball/fourteen = 10,
		/obj/structure/fermenting_barrel/gunpowder = 10,
		/obj/item/stack/cannonball/emp = 7,
		/obj/effect/mob_spawn/corpse/human/old_pirate_captain = 5,
		/obj/effect/mob_spawn/corpse/human/pirate/ranged = 5,
		/obj/item/stack/cannonball/shellball/seven = 5,
		/obj/effect/mob_spawn/corpse/human/pirate/ranged/space = 2,
		/obj/item/claymore/cutlass = 2,
		/obj/structure/cannon = 2,
		/obj/item/stack/cannonball/the_big_one = 1,
	)

/obj/effect/spawner/random/napad_magazines
	name = "napad magazines spawner"
	spawn_loot_count = 3
	loot = list(
		/obj/item/ammo_box/magazine/napad,
	)

/obj/effect/spawner/costume/damaged_marine_armor
	name = "damaged marine armor spawner"
	items = list(
		/obj/item/clothing/head/helmet/marine/sulaco,
		/obj/item/clothing/suit/armor/vest/marine/sulaco,
	)

/obj/effect/spawner/costume/marine_armor
	name = "marine armor spawner"
	items = list(
		/obj/item/clothing/head/helmet/marine,
		/obj/item/clothing/suit/armor/vest/marine,
		/obj/item/clothing/under/rank/centcom/military,
		/obj/item/clothing/gloves/combat,
		/obj/item/clothing/shoes/combat/coldres,
	)

/obj/effect/spawner/random/blackmarkettacticallite
	name = "Tactical item spawner"
	loot = list(
		/obj/item/storage/medkit/tactical_lite = 10,
		/obj/structure/chair/office/tactical = 10,
		/obj/effect/spawner/costume/damaged_marine_armor = 10,
		/obj/item/clothing/under/rank/centcom/military = 10,
		/obj/item/toy/sword = 10,
		/obj/item/shield/improvised = 10,
		/obj/item/gun/ballistic/shotgun/riot = 10,
		/obj/effect/spawner/random/armory/buckshot/sketchy = 10,
	)

/obj/effect/spawner/random/blackmarkettactical
	name = "Tactical item spawner"
	loot = list(
		/obj/item/storage/medkit/tactical/premium = 10,
		/obj/effect/spawner/costume/marine_armor = 10,
		/obj/item/knife/combat = 10,
		/obj/item/shield/ballistic = 10,
		/obj/item/gun/ballistic/automatic/napad = 10,
		/obj/effect/spawner/random/napad_magazines = 10,
	)

/obj/effect/spawner/random/scam_spawner
	name = "scam spawner"
	loot = list(
		/obj/item/stack/spacecash/c50 = 99,
		/obj/effect/spawner/random/nt_prince_ransom = 1,
	)

/obj/effect/spawner/random/nt_prince_ransom
	name = "Princes ransom"
	spawn_loot_count = 5
	loot = list(
		/obj/item/stack/spacecash/c10000,
	)

/obj/effect/spawner/random/galatron_prize
	name = "Galatron loot spawner"
	loot = list(
		/obj/item/stack/rods/fifty,
		/obj/item/stack/sheet/bluespace_crystal/fifty,
		/obj/item/stack/sheet/cardboard/fifty,
		/obj/item/stack/sheet/glass/fifty,
		/obj/item/stack/sheet/hauntium/fifty,
		/obj/item/stack/sheet/iron/fifty,
		/obj/item/stack/sheet/meat/fifty,
		/obj/item/stack/sheet/mineral/bamboo/fifty,
		/obj/item/stack/sheet/mineral/diamond/fifty,
		/obj/item/stack/sheet/mineral/gold/fifty,
		/obj/item/stack/sheet/mineral/plasma/fifty,
		/obj/item/stack/sheet/mineral/silver/fifty,
		/obj/item/stack/sheet/mineral/titanium/fifty,
		/obj/item/stack/sheet/mineral/uranium/fifty,
		/obj/item/stack/sheet/pizza/fifty,
		/obj/item/stack/sheet/plasmarglass/fifty,
		/obj/item/stack/sheet/plasteel/fifty,
		/obj/item/stack/sheet/plastic/fifty,
		/obj/item/stack/sheet/plastitaniumglass/fifty,
		/obj/item/stack/sheet/rglass/fifty,
		/obj/item/stack/sheet/runed_metal/fifty,
		/obj/item/stack/sheet/titaniumglass/fifty,
		/obj/item/stack/sheet/mineral/mythril{amount = 50},
		/obj/item/stack/sheet/mineral/runite{amount = 50},
		/obj/item/stack/sheet/mineral/metal_hydrogen{amount = 50},
		/obj/item/stack/sheet/mineral/adamantine{amount = 50},
		/obj/item/stack/sheet/mineral/abductor{amount = 50},
		/obj/item/stack/sheet/mineral/coal{amount = 50},
		/obj/item/stack/sheet/cloth{amount = 50},
		/obj/item/stack/sheet/bronze{amount = 50},
	)

//tools

/obj/effect/spawner/costume/round_ender
	name = "trtht nke"
	items = list(
		/obj/item/clothing/mask/gas/clown_hat,
		/obj/machinery/nuclearbomb,
		/obj/item/disk/nuclear,
		/obj/item/paper/fluff/junkmail_redpill/true,
		/obj/item/paper/fluff/junkmail_redpill/true,
		/obj/item/paper/fluff/junkmail_redpill/true,
		/obj/item/paper/fluff/junkmail_redpill/true,
		/obj/item/paper/fluff/junkmail_redpill/true,
	)

/obj/effect/spawner/random/boom_box_fill
	name = "scam spawner"
	loot = list(
		/obj/structure/closet/bombcloset = 100,
		/obj/item/grenade/clusterbuster/random = 100,
		/obj/item/grenade/chem_grenade/metalfoam = 100,
		/obj/effect/spawner/random/entertainment/colorful_grenades = 100,
		/obj/effect/spawner/random/armory/barrier_grenades = 100,
		/obj/item/grenade/mirage = 100,
		/obj/item/grenade/smokebomb = 100,
		/obj/item/grenade/firecracker = 100,
		/obj/item/sticker/syndicate/bomb = 100,
		/obj/item/storage/box/firecrackers = 100,
		/obj/machinery/syndicatebomb/emp = 100,
		/obj/machinery/syndicatebomb/nukie/empty = 100,
		/obj/item/grenade/gluon = 50,
		/obj/item/grenade/frag = 50,
		/obj/item/grenade/c4 = 50,
		/obj/item/spear/explosive = 25,
		/obj/item/bombcore/miniature = 25,
		/obj/item/grenade/syndieminibomb/concussion = 10,
		/obj/item/grenade/chem_grenade/holy = 10,
		/obj/item/storage/backpack/duffelbag/syndie/c4 = 10,
		/obj/item/pizzabox/bomb/armed = 10,
		/obj/item/mine/explosive/heavy = 10,
		/obj/effect/spawner/costume/round_ender = 1,
	)

//weaponss

/obj/effect/spawner/random/scam_sword_spawner
	name = "scam spawner"
	spawn_loot_count = 5
	loot = list(
		/obj/item/claymore/scamore = 495,
		/obj/item/claymore = 1,
		/obj/item/claymore/cutlass = 1,
		/obj/item/nullrod/claymore/talking/chainsword = 1,
		/obj/item/claymore/gladius = 1,
		/obj/item/katana = 1,
	)
