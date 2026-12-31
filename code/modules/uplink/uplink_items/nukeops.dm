// Nuclear Operative Weapons and Ammunition

/datum/uplink_category/weapon_kits
	name = "Weapon Kits (Recommended)"
	weight = 30

/datum/uplink_item/weapon_kits
	category = /datum/uplink_category/weapon_kits
	surplus = 40
	purchasable_from = UPLINK_SERIOUS_OPS

// ~~ Ammunition Categories ~~

/datum/uplink_category/ammo_nuclear
	name = "Additional and Unique Ammunition"
	weight = 29

/datum/uplink_item/ammo_nuclear
	category = /datum/uplink_category/ammo_nuclear
	surplus = 40
	purchasable_from = UPLINK_SERIOUS_OPS

// Basic: Run of the mill ammunition for various firearms
/datum/uplink_item/ammo_nuclear/basic
	cost = 2

// Armor Penetrating: strong into armor, low damage
/datum/uplink_item/ammo_nuclear/ap
	cost = 4

// Hollow Point: weak into armor, high damage
/datum/uplink_item/ammo_nuclear/hp
	cost = 4

// Incendiary: sets target on fire, does less damage
/datum/uplink_item/ammo_nuclear/incendiary
	cost = 3

// Special: does something particularly extra than just any of the above
/datum/uplink_item/ammo_nuclear/special
	cost = 5

// ~~ Weapon Categories ~~

// Core Gear Box: This contains all the 'fundamental' equipment that most nuclear operatives probably should be buying. It isn't cheaper, but it is a quick and convenient method of acquiring all the gear necessary immediately.
// Only allows one purchase, and doesn't prevent the purchase of the contained items. Focused on newer players to help them understand what items they need to succeed, and to help older players quickly purchase the baseline gear they need.

/datum/uplink_item/weapon_kits/core
	name = "Core Equipment Box (Essential)"
	desc = "This box contains an airlock authentification override card, a MODsuit energy shield module, a C-4 explosive charge, a freedom implant and a stimpack injector. \
		The most important support items for most operatives to succeed in their mission, bundled together. It is highly recommend you buy this kit. \
		Note: This bundle is not at a discount. You can purchase all of these items separately. You do not NEED these items, but most operatives fail WITHOUT at \
		least SOME of these items. More experienced operatives can do without."
	item = /obj/item/storage/box/syndie_kit/core_gear
	//The cost for the core kit is always equivalent to the combined costs of the included items
	cost = (/datum/uplink_item/device_tools/doorjack::cost + /datum/uplink_item/implants/freedom::cost + /datum/uplink_item/explosives/c4::cost + /datum/uplink_item/device_tools/stimpack::cost +	/datum/uplink_item/suits/energy_shield::cost)
	limited_stock = 1
	cant_discount = TRUE
	purchasable_from = UPLINK_SERIOUS_OPS

//Low-cost firearms: Around 8 TC each. Meant for easy squad weapon purchases

/datum/uplink_item/weapon_kits/low_cost
	cost = 8
	surplus = 40
	purchasable_from = UPLINK_SERIOUS_OPS

// ~~ Bulldog Shotgun ~~

/datum/uplink_item/weapon_kits/low_cost/shotgun
	name = "Bulldog Shotgun Case (Moderate)"
	desc = "A fully-loaded 2-round burst fire drum-fed shotgun, complete with a secondary magazine you can hotswap. The gun has a handy label to explain how. \
		Compatible with all 12g rounds. Designed for close quarter anti-personnel engagements. Comes with three spare magazines."
	item = /obj/item/storage/toolbox/guncase/bulldog
	relevant_child_items = list(
		/datum/uplink_item/ammo_nuclear/basic/buck,
		/datum/uplink_item/ammo_nuclear/basic/donk,
		/datum/uplink_item/ammo_nuclear/basic/flechette,
		/datum/uplink_item/ammo_nuclear/basic/slug,
		/datum/uplink_item/ammo_nuclear/incendiary/dragon,
		/datum/uplink_item/ammo_nuclear/special/meteor,
		/datum/uplink_item/spy_unique/shotgun_ammo,
		/datum/uplink_item/spy_unique/shotgun_ammo/breacher_slug,
		/datum/uplink_item/spy_unique/shotgun_ammo/slugs,
	)

/datum/uplink_item/ammo_nuclear/basic/buck
	name = "12g Buckshot Drum (Bulldog)"
	desc = "An additional 8-round buckshot magazine for use with the Bulldog shotgun. Front towards enemy."
	item = /obj/item/ammo_box/magazine/m12g
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/basic/slug
	name = "12g Slug Drum (Bulldog)"
	desc = "An additional 8-round slug magazine for use with the Bulldog shotgun. \
		Now 8 times less likely to shoot your pals."
	item = /obj/item/ammo_box/magazine/m12g/slug
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/basic/flechette
	name = "12g Flechette Shells (Bulldog)"
	desc = "An alternative 8-round flechette magazine for use in the Bulldog shotgun. \
		Getting stopped by armor? Why not flechette? Turn meat and kevlar to tatters!"
	item = /obj/item/ammo_box/magazine/m12g/flechette
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/basic/donk
	name = "12g Donk Co. 'Donk Spike' Flechette Magazine Box (Bulldog)"
	desc = "A whole box of 8-round Donk Co. 'Donk Spike' flechette magazines for use in the \
		Bulldog shotgun. Sponsored by the Donk Corporation! A whole box of these magazines for \
		the price of one purchase! WARNING: DO NOT SNIFF THE MAGAZINES!"
	item = /obj/item/storage/box/syndie_kit/shotgun_surplus
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/incendiary/dragon
	name = "12g Dragon's Breath Drum (Bulldog)"
	desc = "An alternative 8-round dragon's breath magazine for use in the Bulldog shotgun. \
		'I'm a fire starter, twisted fire starter!'"
	item = /obj/item/ammo_box/magazine/m12g/dragon
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/special/meteor
	name = "12g Meteorslug Shells (Bulldog)"
	desc = "An alternative 8-round meteorslug magazine for use in the Bulldog shotgun. \
		Great for blasting holes into the hull and knocking down enemies."
	item = /obj/item/ammo_box/magazine/m12g/meteor
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

// ~~ Ansem Pistol ~~

/datum/uplink_item/weapon_kits/low_cost/clandestine
	name = "Ansem Pistol Case (Easy/Spare)"
	desc = "A small, easily concealable handgun that uses 10mm auto rounds in 8-round magazines and is compatible \
			with suppressors. Comes with three spare magazines."
	item = /obj/item/storage/toolbox/guncase/clandestine
	relevant_child_items = list(
		/datum/uplink_item/ammo_nuclear/basic/m10mm,
		/datum/uplink_item/ammo_nuclear/ap/m10mm,
		/datum/uplink_item/ammo_nuclear/hp/m10mm,
		/datum/uplink_item/ammo_nuclear/incendiary/m10mm,
	)

/datum/uplink_item/ammo_nuclear/basic/m10mm
	name = "10mm Handgun Magazine (Ansem)"
	desc = "An additional 8-round 10mm magazine, compatible with the Ansem pistol."
	item = /obj/item/ammo_box/magazine/m10mm
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/ap/m10mm
	name = "10mm Armour Piercing Magazine (Ansem)"
	desc = "An additional 8-round 10mm magazine, compatible with the Ansem pistol. \
		These rounds are less effective at injuring the target but penetrate protective gear."
	item = /obj/item/ammo_box/magazine/m10mm/ap
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/hp/m10mm
	name = "10mm Hollow Point Magazine (Ansem)"
	desc = "An additional 8-round 10mm magazine, compatible with the Ansem pistol. \
		These rounds are more damaging but ineffective against armour."
	item = /obj/item/ammo_box/magazine/m10mm/hp
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/incendiary/m10mm
	name = "10mm Incendiary Magazine (Ansem)"
	desc = "An additional 8-round 10mm magazine, compatible with the Ansem pistol. \
		Loaded with incendiary rounds which inflict less damage, but ignite the target."
	item = /obj/item/ammo_box/magazine/m10mm/fire
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

//Medium-cost: 14 TC each. Meant for more expensive purchases with a goal in mind.

/datum/uplink_item/weapon_kits/medium_cost
	cost = 14
	surplus = 20
	purchasable_from = UPLINK_SERIOUS_OPS

// ~~ C-20r Submachine Gun ~~

/datum/uplink_item/weapon_kits/medium_cost/smg
	name = "C-20r Submachine Gun Case (Easy)"
	desc = "A fully-loaded Scarborough Arms bullpup submachine gun. The C-20r fires .45 rounds with a \
		24-round magazine and is compatible with suppressors. Comes with spare three magazines."
	item = /obj/item/storage/toolbox/guncase/c20r
	relevant_child_items = list(
		/datum/uplink_item/ammo_nuclear/ap/smg,
		/datum/uplink_item/ammo_nuclear/basic/smg,
		/datum/uplink_item/ammo_nuclear/hp/smg,
		/datum/uplink_item/ammo_nuclear/incendiary/smg,
	)

/datum/uplink_item/ammo_nuclear/basic/smg
	name = ".45 SMG Magazine (C-20r)"
	desc = "An additional 24-round .45 magazine suitable for use with the C-20r submachine gun."
	item = /obj/item/ammo_box/magazine/smgm45

/datum/uplink_item/ammo_nuclear/ap/smg
	name = ".45 Armor Piercing SMG Magazine (C-20r)"
	desc = "An additional 24-round .45 magazine suitable for use with the C-20r submachine gun.\
		These rounds are less effective at injuring the target but penetrate protective gear."
	item = /obj/item/ammo_box/magazine/smgm45/ap

/datum/uplink_item/ammo_nuclear/hp/smg
	name = ".45 Hollow Point SMG Magazine (C-20r)"
	desc = "An additional 24-round .45 magazine suitable for use with the C-20r submachine gun.\
		These rounds are more damaging but ineffective against armour."
	item = /obj/item/ammo_box/magazine/smgm45/hp

/datum/uplink_item/ammo_nuclear/incendiary/smg
	name = ".45 Incendiary SMG Magazine (C-20r)"
	desc = "An additional 24-round .45 magazine suitable for use with the C-20r submachine gun.\
		Loaded with incendiary rounds which inflict little damage, but ignite the target."
	item = /obj/item/ammo_box/magazine/smgm45/incen
	cost = 4
	purchasable_from = UPLINK_SERIOUS_OPS

// ~~ Energy Sword and Shield & CQC ~~

/datum/uplink_item/weapon_kits/medium_cost/sword_and_board
	name = "Energy Shield and Sword Case (Very Hard)"
	desc = "A case containing an energy sword and energy shield. Paired together, it provides considerable defensive power without compromising lethal potency. \
		Perfect for the enterprising nuclear knight. Comes with a medieval helmet for your MODsuit!"
	item = /obj/item/storage/toolbox/guncase/sword_and_board

/datum/uplink_item/weapon_kits/medium_cost/cqc
	name = "CQC Equipment Case (Very Hard)"
	desc = "Contains a manual that instructs you in the ways of CQC, or Close Quarters Combat. Comes with a stealth implant, a pack of smokes and a snazzy bandana (use it with the hat stabilizers in your MODsuit)."
	item = /obj/item/storage/toolbox/guncase/cqc
	purchasable_from = UPLINK_ALL_SYNDIE_OPS
	surplus = 0

// ~~ Syndicate Revolver ~~
// Nuclear operatives get a special deal on their revolver purchase compared to traitors.

/datum/uplink_item/weapon_kits/medium_cost/revolvercase
	name = "Syndicate Revolver Case (Moderate)"
	desc = "Waffle Corp's modernized Syndicate revolver. Fires 7 brutal rounds of .357 Magnum. \
		A classic operative weapon, improved for the modern era. Comes with 3 additional speedloaders of .357."
	item = /obj/item/storage/toolbox/guncase/revolver
	relevant_child_items = list(
		/datum/uplink_item/ammo/revolver,
		/datum/uplink_item/ammo_nuclear/basic/revolver,
		/datum/uplink_item/ammo_nuclear/special/revolver/phasic,
		/datum/uplink_item/ammo_nuclear/special/revolver/heartseeker,
	)

/datum/uplink_item/ammo_nuclear/basic/revolver
	name = ".357 Speed Loader (Revolver)"
	desc = "A speed loader that contains seven additional .357 Magnum rounds; usable with the Syndicate revolver. \
		For when you really need a lot of things dead. Unlike field agents, operatives get a premium price for their speedloaders!"
	item = /obj/item/ammo_box/speedloader/c357
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/special/revolver/phasic
	name = ".357 Phasic Speed Loader (Revolver)"
	desc = "A speed loader that contains seven additional .357 Magnum phasic rounds; usable with the Syndicate revolver. \
		These bullets are made from an experimental alloy, 'Ghost Lead', that allows it to pass through almost any non-organic material. \
		The name is a misnomer. It doesn't contain any lead whatsoever!"
	item = /obj/item/ammo_box/speedloader/c357/phasic
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

/datum/uplink_item/ammo_nuclear/special/revolver/heartseeker
	name = ".357 Heartseeker Speed Loader (Revolver)"
	desc = "A speed loader that contains seven additional .357 Magnum heartseeker rounds; usable with the Syndicate revolver. \
		Able to veer straight into targets! Don't miss a shot with heartseeker! As seen in the hit NTFlik horror-space western film, Forget-Me-Not!	\
		Brought to you by Roseus Galactic!"
	item = /obj/item/ammo_box/speedloader/c357/heartseeker
	cost = 3
	purchasable_from = parent_type::purchasable_from | UPLINK_SPY

// ~~ Grenade Launcher ~~
// 'If god had wanted you to live, he would not have created ME!'

/datum/uplink_item/weapon_kits/medium_cost/rawketlawnchair
	name = "Dardo-RE Rocket Propelled Grenade Launcher (Hard)"
	desc = "A reusable rocket propelled grenade launcher preloaded with a low-yield 84mm HE round. \
		Guaranteed to take your target out with a bang, or your money back! Comes with a bouquet of additional rockets!"
	item = /obj/item/storage/toolbox/guncase/rocketlauncher
	relevant_child_items = list(
		/datum/uplink_item/ammo_nuclear/ap/rocket,
		/datum/uplink_item/ammo_nuclear/basic/rocket,
	)

/datum/uplink_item/ammo_nuclear/basic/rocket
	name = "84mm HE Rocket Bouquet (Rocket Launcher)"
	desc = "Three low-yield anti-personnel HE rocket wrapped in a bundle. Gonna take you out in style!"
	item = /obj/item/ammo_box/rocket

/datum/uplink_item/ammo_nuclear/ap/rocket
	name = "84mm HEAP Rocket (Rocket Launcher)"
	desc = "A high-yield HEAP rocket; extremely effective against literally everything and anything near that thing that doesn't exist anymore. \
			Strike fear into the hearts of your enemies."
	item = /obj/item/ammo_casing/rocket/heap

//High-cost: 18 TC each. Really should only be coming out during war for how powerful it is, or be the majority of your TC outside of war.

/datum/uplink_item/weapon_kits/high_cost
	cost = 18
	surplus = 10
	purchasable_from = UPLINK_SERIOUS_OPS

// ~~ L6 SAW Machine Gun ~~

/datum/uplink_item/weapon_kits/high_cost/machinegun
	name = "L6 Squad Automatic Weapon (Moderate)"
	desc = "A fully-loaded Aussec Armoury belt-fed machine gun. \
		This deadly weapon has a massive 50-round magazine of devastating 7mm ammunition."
	item = /obj/item/gun/ballistic/automatic/l6_saw
	relevant_child_items = list(
		/datum/uplink_item/ammo_nuclear/ap/machinegun,
		/datum/uplink_item/ammo_nuclear/basic/machinegun,
		/datum/uplink_item/ammo_nuclear/hp/machinegun,
		/datum/uplink_item/ammo_nuclear/incendiary/machinegun,
		/datum/uplink_item/ammo_nuclear/special/machinegun,
	)

/datum/uplink_item/ammo_nuclear/basic/machinegun
	name = "7mm Box Magazine (L6 SAW)"
	desc = "A 50-round magazine of 7mm ammunition for use with the L6 SAW. \
		By the time you need to use this, you'll already be standing on a pile of corpses."
	item = /obj/item/ammo_box/magazine/m7mm

/datum/uplink_item/ammo_nuclear/ap/machinegun
	name = "7mm (Armor Penetrating) Box Magazine (L6 SAW)"
	desc = "A 50-round magazine of 7mm ammunition for use in the L6 SAW; equipped with special properties \
		to puncture even the most durable armor."
	item = /obj/item/ammo_box/magazine/m7mm/ap

/datum/uplink_item/ammo_nuclear/hp/machinegun
	name = "7mm (Hollow-Point) Box Magazine (L6 SAW)"
	desc = "A 50-round magazine of 7mm ammunition for use in the L6 SAW; equipped with hollow-point tips to help \
		with the unarmored masses of crew."
	item = /obj/item/ammo_box/magazine/m7mm/hollow

/datum/uplink_item/ammo_nuclear/incendiary/machinegun
	name = "7mm (Incendiary) Box Magazine (L6 SAW)"
	desc = "A 50-round magazine of 7mm ammunition for use in the L6 SAW; tipped with a special flammable \
		mixture that'll ignite anyone struck by the bullet. Some men just want to watch the world burn."
	item = /obj/item/ammo_box/magazine/m7mm/incen

/datum/uplink_item/ammo_nuclear/special/machinegun
	name = "7mm (Match) Box Magazine (L6 SAW)"
	desc = "A 50-round magazine of 7mm ammunition for use in the L6 SAW; you didn't know there was a demand for match grade \
		precision bullet hose ammo, but these rounds are finely tuned and perfect for ricocheting off walls all fancy-like."
	item = /obj/item/ammo_box/magazine/m7mm/match

// ~~ M-90gl Carbine ~~

/datum/uplink_item/weapon_kits/high_cost/carbine
	name = "M-90gl Carbine Case (Hard)"
	desc = "A fully-loaded, specialized three-round burst carbine that fires .223 ammunition from a 30 round magazine.\
		Comes with a 40mm underbarrel grenade launcher. Use secondary-fire to fire the grenade launcher. Also comes with two spare magazines \
		and a box of 40mm rubber pucks."
	item = /obj/item/storage/toolbox/guncase/m90gl
	relevant_child_items = list(
		/datum/uplink_item/ammo_nuclear/basic/carbine,
		/datum/uplink_item/ammo_nuclear/special/carbine,
		/datum/uplink_item/ammo_nuclear/basic/a40mm,
		/datum/uplink_item/ammo_nuclear/basic/a40mm/rubber,
		/datum/uplink_item/ammo_nuclear/ap/a40mm,
	)

/datum/uplink_item/ammo_nuclear/basic/carbine
	name = ".223 Toploader Magazine (M-90gl)"
	desc = "An additional 30-round .223 magazine; suitable for use with the M-90gl carbine. \
		These bullets pack less punch than 7mm rounds, but they still offer more power than .45 ammo due to their innate armour penetration."
	item = /obj/item/ammo_box/magazine/m223

/datum/uplink_item/ammo_nuclear/special/carbine
	name = ".223 Toploader Phasic Magazine (M-90gl)"
	desc = "An additional 30-round .223 magazine; suitable for use with the M-90gl carbine. \
		These bullets are made from an experimental alloy, 'Ghost Lead', that allows it to pass through almost any non-organic material. \
		The name is a misnomer. It doesn't contain any lead whatsoever!"
	item = /obj/item/ammo_box/magazine/m223/phasic

// ~~ Anti-Materiel Sniper Rifle ~~

/datum/uplink_item/weapon_kits/high_cost/sniper
	name = "Anti-Materiel Sniper Rifle Briefcase (Hard)"
	desc = "An outdated, but still extremely powerful anti-materiel sniper rifle. Fires .50 BMG cartridges from a 6 round magazine. \
		Can be fitted with a suppressor. If anyone asks how that even works, tell them it's Nanotrasen's fault. Comes with \
		3 spare magazines; 2 regular magazines and 1 disruptor magazine. Also comes with a suit and tie."
	item = /obj/item/storage/briefcase/sniper
	relevant_child_items = list(
		/datum/uplink_item/ammo_nuclear/ap/sniper/penetrator,
		/datum/uplink_item/ammo_nuclear/basic/sniper,
		/datum/uplink_item/ammo_nuclear/basic/sniper/disruptor,
		/datum/uplink_item/ammo_nuclear/incendiary/sniper,
		/datum/uplink_item/ammo_nuclear/special/sniper/marksman,
	)

/datum/uplink_item/ammo_nuclear/basic/sniper
	name = ".50 BMG Magazine (AMSR)"
	desc = "An additional standard 6-round magazine for use with .50 sniper rifles."
	item = /obj/item/ammo_box/magazine/sniper_rounds

/datum/uplink_item/ammo_nuclear/basic/sniper/surplussniper
	name = ".50 BMG Surplus Magazine Box (AMSR)"
	desc = "A box full of surplus .50 BMG magazines. Not as good as high quality magazines, \
		usually lacking the penetrative power and impact, but good enough to keep the gun firing. \
		Useful for arming a squad."
	cost = 7 //1 TC per magazine, special price for a special deal!
	item = /obj/item/storage/box/syndie_kit/sniper_surplus

/datum/uplink_item/ammo_nuclear/ap/sniper/penetrator
	name = ".50 BMG Penetrator Magazine (AMSR)"
	desc = "A 6-round magazine of penetrator ammo designed for use with .50 sniper rifles. \
		Can pierce walls and multiple enemies."
	item = /obj/item/ammo_box/magazine/sniper_rounds/penetrator

/datum/uplink_item/ammo_nuclear/incendiary/sniper
	name = ".50 BMG Incendiary Magazine (AMSR)"
	desc = "A 6-round magazine of incendiary ammo. \
		Sets your enemies ablaze, along with everyone else next to them!"
	item = /obj/item/ammo_box/magazine/sniper_rounds/incendiary

/datum/uplink_item/ammo_nuclear/basic/sniper/disruptor
	name = ".50 BMG Disruptor Magazine (AMSR)"
	desc = "A 6-round magazine of disruptor ammo designed for use with .50 sniper rifles. \
		Put your enemies and their alarm clock to sleep today!"
	item = /obj/item/ammo_box/magazine/sniper_rounds/disruptor

/datum/uplink_item/ammo_nuclear/special/sniper/marksman
	name = ".50 BMG Marksman Magazine (AMSR)"
	desc = "A 6-round magazine of marksman ammo designed for use with .50 sniper rifles. \
		Blast your enemies with instant shots! Just watch out for the rebound..."
	item = /obj/item/ammo_box/magazine/sniper_rounds/marksman

/datum/uplink_item/weapon_kits/high_cost/doublesword
	name = "Double-Bladed Energy Sword Case (Very Hard)"
	desc = "A case containing a double-bladed energy sword, anti-slip module, meth autoinjector, and a bar of soap. \
		Some say the most infamous nuclear operatives utilized this combination of equipment to slaughter hundreds \
		of Nanotrasen employees. However, some also say this is an embellishment from the Tiger Co-operative. \
		The soap did most of the work. Comes with a prisoner uniform so you fit the part."
	item = /obj/item/storage/toolbox/guncase/doublesword

//Meme weapons: Literally just weapons used as a joke, shouldn't be particularly expensive.

/datum/uplink_item/weapon_kits/surplus_smg
	name = "Surplus Smart-SMG (Flukie)"
	desc = "A failed experimental 'smart gun'. The use of .160 rocket propelled projectiles resulted in reduced stopping power \
		but increased overally accuracy so long as the shooter vaguely aimed towards their target. The relative increase in \
		operator effort from absurd recoil contradicted advertized advantages, resulting in poor market performance. However, \
		there sure are a lots still lying around in poorly secured warehouses. So we took them. And now you can have them. \
		If you REALLY want it. All I'm saying is: good luck."
	item = /obj/item/gun/ballistic/automatic/smartgun
	cost = 2
	purchasable_from = UPLINK_SERIOUS_OPS
	relevant_child_items = list(
		/datum/uplink_item/ammo_nuclear/surplus_smg,
	)

/datum/uplink_item/ammo_nuclear/surplus_smg
	name = "Surplus Smart-SMG Magazine (Smartgun)"
	desc = "A large box magazine made for use in the Abielle smart-SMG."
	item = /obj/item/ammo_box/magazine/smartgun
	cost = 1
	purchasable_from = UPLINK_SERIOUS_OPS
	uplink_item_flags = SYNDIE_TRIPS_CONTRABAND

// Explosives and Grenades
// ~~ Grenades ~~

/datum/uplink_item/explosives/military_grade
	cost = 15
	surplus = 35
	purchasable_from = UPLINK_ALL_SYNDIE_OPS

/datum/uplink_item/explosives/military_grade/buzzkill
	name = "Buzzkill Grenade Box"
	desc = "A box with three grenades that release a swarm of angry bees upon activation. These bees indiscriminately attack friend or foe \
		with random toxins. Courtesy of the BLF and Tiger Cooperative."
	item = /obj/item/storage/box/syndie_kit/bee_grenades

/datum/uplink_item/explosives/military_grade/virus_grenade
	name = "Fungal Tuberculosis Grenade Box"
	desc = "A primed bio-grenade packed into a compact box. Comes with five Bio Virus Antidote Kit (BVAK) \
		autoinjectors for rapid application on up to two targets each, a syringe, and a bottle containing \
		the BVAK solution."
	item = /obj/item/storage/box/syndie_kit/tuberculosisgrenade
	restricted = TRUE

/datum/uplink_item/explosives/military_grade/viscerators
	name = "Viscerator Delivery Grenade Box"
	desc = "A box containing unique grenades that deploys a swarm of viscerators upon activation, which will chase down and shred \
		any non-operatives in the area."
	item = /obj/item/storage/box/syndie_kit/manhack_grenades

/datum/uplink_item/explosives/military_grade/frag_grenade
	name = "Frag Grenade Box"
	desc = "A box containing 7 frag grenades. Simple. Destructive."
	item = /obj/item/storage/box/syndie_kit/frag_grenades
	cost = 5
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/explosives/military_grade/x4
	name = "Composition X-4"
	desc = "Similar to C4, but with a stronger blast that is directional instead of circular. X-4 can be placed on a solid surface, such as a wall or window, \
		and it will blast through the wall, injuring anything on the opposite side, while being safer to the user. For when you want a controlled explosion that \
		leaves a wider, deeper, hole."
	item = /obj/item/grenade/c4/x4
	cost = 2

/datum/uplink_item/explosives/military_grade/syndicate_minibomb
	name = "Syndicate Minibomb"
	desc = "The minibomb is a grenade with a five-second fuse. Upon detonation, it will create a small hull breach \
			in addition to dealing high amounts of damage to nearby personnel."
	item = /obj/item/grenade/syndieminibomb
	cost = 2
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/explosives/military_grade/pizza_bomb
	name = "Pizza Bomb"
	desc = "A pizza box with a bomb cunningly attached to the lid. The timer needs to be set by opening the box; afterwards, \
			opening the box again will trigger the detonation after the timer has elapsed. Comes with free pizza, for you or your target!\
			Cybersun Industries would like to remind you that eating pizza in the middle of a delicate infiltration operation is not recommened, \
			and that there are no guarantees that the pizza is safe from any explosive contaminants."
	item = /obj/item/pizzabox/bomb
	cost = 2

// ~~ Grenadier's Belt Kit ~~

/datum/uplink_item/weapon_kits/high_cost/grenadier
	name = "Grenadier's Belt and Pneumatic Grenade Launcher Kit (Hard)"
	desc = "A belt containing 26 lethally dangerous and destructive grenades, along with a pneumatic grenade launcher to fire them. Comes with an extra multitool and screwdriver."
	item = /obj/item/storage/box/syndie_kit/demoman
	purchasable_from = UPLINK_SERIOUS_OPS

// ~~ Pump-Action Grenade Launcher Kit ~~

/datum/uplink_item/weapon_kits/medium_cost/china_lake
	name = "Pump-Action Grenade Launcher Kit (Moderate)"
	desc = "A weapon case containing a 40mm pump-action grenade launcher and a bandolier of 40mm grenades. Less versatile than the pneumatic grenade launcher kit, but no less dangerous. \
		Though try to be careful about danger close. If you even care. A favourite of the Tiger Cooperative."
	item = /obj/item/storage/toolbox/guncase/china_lake
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/ammo_nuclear/basic/a40mm
	name = "40mm HE Shell Box (Grenade Launchers)"
	desc = "A box of 40mm HE grenades for use with ballistic grenade launchers. \
		Your teammates will ask you to not shoot these down small hallways. \
		You'll do it anyway."
	item = /obj/item/ammo_box/a40mm

/datum/uplink_item/ammo_nuclear/basic/a40mm/rubber
	name = "40mm Rubber Shell Box (Grenade Launchers)"
	desc = "A box of 40mm rubber grenades for use with ballistic grenade launchers. Launching a giant rubber puck at someone at high velocity is maybe the most \
		humane thing you are about to do today. For when you're trying to earn some karma points or something."
	item = /obj/item/ammo_box/a40mm/rubber

/datum/uplink_item/ammo_nuclear/ap/a40mm
	name = "40mm Titanium Flak Shell Box (Grenade Launchers)"
	desc = "A box of 40mm titanium flak shells for use with ballistic grenade launchers. Launches an obscene number of titanium ball bearings into your enemies. \
		For when you want to get up close and personal."
	item = /obj/item/ammo_box/a40mm

/datum/uplink_item/ammo_nuclear/incendiary/a40mm
	name = "40mm Incendiary Shell Box (Grenade Launchers)"
	desc = "A box of 40mm incendiary grenade shells for use with ballistic grenade launchers. Launches a incendiary payload at targets, bursting on contact and \
		engulfing everything around it in roaring fire. For when you really don't want to leave anything and anyone unscathed. Including possibly your allies."
	item = /obj/item/ammo_box/a40mm

// ~~ Detonator: In case you lose the old one ~~

/datum/uplink_item/explosives/military_grade/syndicate_detonator
	name = "Syndicate Detonator"
	desc = "The Syndicate detonator is a companion device to the Syndicate bomb. Simply press the included button \
		and an encrypted radio frequency will instruct all live Syndicate bombs to detonate. \
		Useful for when speed matters or you wish to synchronize multiple bomb blasts. Be sure to stand clear of \
		the blast radius before using the detonator."
	item = /obj/item/syndicatedetonator
	cost = 1

/datum/uplink_item/explosives/military_grade/c4bag
	name = "Bag of C-4 explosives"
	desc = "Because sometimes quantity is quality. Contains 10 C-4 plastic explosives."
	item = /obj/item/storage/backpack/duffelbag/syndie/c4
	cost = 5 // 50% discount!

/datum/uplink_item/explosives/military_grade/x4bag
	name = "Bag of X-4 explosives"
	desc = "For when you didn't bring the bunker buster to your latest operation. Contains 10 X-4 shaped plastic explosives."
	item = /obj/item/storage/backpack/duffelbag/syndie/x4
	cost = 10 // 50% discount!

/datum/uplink_item/explosives/military_grade/syndicate_bomb
	name = "Syndicate Bomb"
	desc = "The Syndicate bomb is a fearsome device capable of massive destruction. It has an adjustable timer, \
		with a minimum of %MIN_BOMB_TIMER seconds, and can be bolted to the floor with a wrench to prevent \
		movement. The bomb is bulky and cannot be moved; upon ordering this item, a smaller beacon will be \
		transported to you that will teleport the actual bomb to it upon activation. Note that this bomb can \
		be defused, and some crew may attempt to do so. \
		The bomb core can be pried out and manually detonated with other explosives."
	item = /obj/item/sbeacondrop/bomb
	cost = 8

/datum/uplink_item/explosives/military_grade/syndicate_bomb/New()
	. = ..()
	desc = replacetext(desc, "%MIN_BOMB_TIMER", SYNDIEBOMB_MIN_TIMER_SECONDS)

/datum/uplink_item/explosives/military_grade/syndicate_bomb/emp
	name = "Syndicate EMP Bomb"
	desc = "A variation of the syndicate bomb designed to produce a large EMP effect."
	item = /obj/item/sbeacondrop/emp
	cost = 6

/datum/uplink_item/explosives/military_grade/syndicate_bomb/emp/New()
	. = ..()
	if(HAS_TRAIT(SSstation, STATION_TRAIT_CYBERNETIC_REVOLUTION))
		cost *= 2

// Support (Borgs and Reinforcements)

/datum/uplink_category/reinforcements
	name = "Reinforcements"
	weight = 28

/datum/uplink_item/reinforcements
	category = /datum/uplink_category/reinforcements
	surplus = 0
	cost = 35
	purchasable_from = UPLINK_SERIOUS_OPS
	restricted = TRUE
	refundable = TRUE

/datum/uplink_item/reinforcements/operative_reinforcement
	name = "Operative Reinforcements"
	desc = "Call in an additional team member from one of our factions. \
		They'll come equipped with a mere surplus SMG, so arming them is recommended."
	item = /obj/item/antag_spawner/nuke_ops

/datum/uplink_item/reinforcements/assault_borg
	name = "Syndicate Assault Cyborg"
	desc = "A cyborg designed and programmed for systematic extermination of non-Syndicate personnel. \
		Comes equipped with a self-resupplying LMG, a grenade launcher, energy sword, emag, pinpointer, flash and crowbar."
	item = /obj/item/antag_spawner/nuke_ops/borg_tele/assault

/datum/uplink_item/reinforcements/medical_borg
	name = "Syndicate Medical Cyborg"
	desc = "A combat medical cyborg. Has limited offensive potential, but makes more than up for it with its support capabilities. \
		It comes equipped with a nanite hypospray, a medical beamgun, combat defibrillator, full surgical kit including an energy saw, an emag, pinpointer and flash. \
		Thanks to its organ storage bag, it can perform surgery as well as any humanoid."
	item = /obj/item/antag_spawner/nuke_ops/borg_tele/medical

/datum/uplink_item/reinforcements/saboteur_borg
	name = "Syndicate Saboteur Cyborg"
	desc = "A streamlined engineering cyborg, equipped with covert modules. Also incapable of leaving the welder in the shuttle. \
		Aside from regular Engineering equipment, it comes with a special destination tagger that lets it traverse disposals networks. \
		Its chameleon projector lets it disguise itself as a Nanotrasen cyborg, on top it has thermal vision and a pinpointer."
	item = /obj/item/antag_spawner/nuke_ops/borg_tele/saboteur

/datum/uplink_item/reinforcements/overwatch_agent
	name = "Overwatch Intelligence Agent"
	desc = "An Overwatch Intelligence Agent is assigned to your operation. They can view your progress and help coordinate using your \
		operative team's body-cams. They can also pilot the shuttle remotely and view the station's camera net. \
		If you're a meathead who's just here to kill people and don't care about strategising or intel, you'll still have someone to bear witness to your murder-spree!"
	item = /obj/item/antag_spawner/nuke_ops/overwatch
	cost = 10
	purchasable_from = UPLINK_FIREBASE_OPS

// ~~ Disposable Sentry Gun ~~
// Technically not a spawn but it is a kind of reinforcement...I guess.

/datum/uplink_item/reinforcements/turretbox
	name = "Disposable Sentry Gun"
	desc = "A disposable sentry gun deployment system cleverly disguised as a toolbox, apply wrench for functionality."
	item = /obj/item/storage/toolbox/emergency/turret/nukie
	cost = 16
	restricted = FALSE
	refundable = FALSE


/datum/uplink_item/reinforcements/ed209
	name = "Modified ED209"
	desc = "Stolen Nanotrasen tech, slightly tweaked and modified to fit a greater purpose."
	item = /obj/item/antag_spawner/nuke_ops/ed209_nukie
	cost = 20
	restricted = FALSE
	refundable = FALSE


// Bundles

/datum/uplink_item/bundles_tc/cyber_implants
	name = "Cybernetic Implants Bundle"
	desc = "A box containing x-ray eyes, a CNS Rebooter and Reviver implant. Comes with an autosurgeon for each."
	item = /obj/item/storage/box/cyber_implants
	cost = 20 //worth 24 TC
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/bundles_tc/medical
	name = "Medical bundle"
	desc = "The support specialist: Aid your fellow operatives with this medical bundle. Contains a tactical medkit, \
		a Donksoft LMG, a box of riot darts and a magboot MODsuit module to rescue your friends in no-gravity environments."
	item = /obj/item/storage/backpack/duffelbag/syndie/med/medicalbundle
	cost = 25 // normally 31
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/bundles_tc/firestarter
	name = "Spetsnaz Pyro bundle"
	desc = "For systematic suppression of carbon lifeforms in close quarters: Contains an Elite MODsuit with a flamethrower attachment, \
		Stechkin APS machine pistol, two incendiary magazines, a minibomb and a stimulant syringe. \
		Order NOW and comrade Boris will throw in an extra tracksuit."
	item = /obj/item/storage/backpack/duffelbag/syndie/firestarter
	cost = 30
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/bundles_tc/induction_kit
	name = "Syndicate Induction Kit"
	desc = "Met a fellow syndicate agent on the station? Kept some TC in reserve just in case? Or are you communicating with one via the Syndicate channel? \
		Get this kit and you'll be able to induct them into your operative team via a special implant. \
		Additionally, it contains an assortment of useful gear for new operatives, including a space suit, an Ansem pistol, two spare magazines, and more! \
		*NOT* for usage with Reinforcements, and does not brainwash the target!"
	item = /obj/item/storage/box/syndie_kit/induction_kit
	cost = 10
	purchasable_from = UPLINK_NUKE_OPS

/datum/uplink_item/bundles_tc/induction_kit/clown
	name = "Syndicate Circus Induction Kit"
	desc = "Found a particularly entertaining and skilled performer on the station? \
		This kit allows you to induct them into the Syndicate circus! Contains equipment them with all the necessary gear for their new role. \
		*NOT* for usage with Reinforcements, and does not brainwash the target!"
	item = /obj/item/storage/box/syndie_kit/induction_kit/clown
	purchasable_from = UPLINK_CLOWN_OPS

/datum/uplink_item/bundles_tc/cowboy
	name = "Syndicate Outlaw Kit"
	desc = "There've been high tales of an outlaw 'round these parts. A fella so ruthless and efficient no ranger could ever capture 'em. \
	Now you can be just like 'em! \
	This kit contains armor-lined cowboy equipment, a custom revolver and holster, and a horse with a complimentary apple to tame. \
	A lighter is also included, though you must supply your own smokes."
	item = /obj/item/storage/box/syndie_kit/cowboy
	cost = 18
	purchasable_from = UPLINK_SERIOUS_OPS
	relevant_child_items = list(
		/datum/uplink_item/ammo/revolver,
		/datum/uplink_item/ammo_nuclear/basic/revolver,
		/datum/uplink_item/ammo_nuclear/special/revolver/phasic,
		/datum/uplink_item/ammo_nuclear/special/revolver/heartseeker,
	)

// Mech related gear

/datum/uplink_category/mech
	name = "Mech Reinforcement"
	weight = 27

/datum/uplink_item/mech
	category = /datum/uplink_category/mech
	surplus = 0
	purchasable_from = UPLINK_SERIOUS_OPS
	restricted = TRUE

// ~~ Mechs ~~

/datum/uplink_item/mech/gygax
	name = "Dark Gygax Exosuit"
	desc = "A lightweight exosuit, painted in a dark scheme. Its speed and equipment selection make it excellent \
		for hit-and-run style attacks. Features a scattershot shotgun, armor boosters against melee and ranged attacks, and ion thrusters."
	item = /obj/vehicle/sealed/mecha/gygax/dark/loaded
	cost = 60
	relevant_child_items = list(
		/datum/uplink_item/mech/support_bag/mauler,
	)

/datum/uplink_item/mech/mauler
	name = "Mauler Exosuit"
	desc = "A massive and incredibly deadly military-grade exosuit. Features long-range targeting, thrust vectoring \
		and deployable smoke. Comes equipped with an LMG, scattershot carbine, missile rack, and an antiprojectile armor booster."
	item = /obj/vehicle/sealed/mecha/marauder/mauler/loaded
	cost = 100
	relevant_child_items = list(
		/datum/uplink_item/mech/support_bag/mauler,
	)

// ~~ Mech Support ~~

/datum/uplink_item/mech/support_bag
	name = "Dark Gygax Support Duffel Bag"
	desc = "A duffel bag containing ammo for isx full reloads of the scattershot exosuit weapon, which is equipped on standard Dark Gygax exosuits. Also comes with some support equipment for maintaining the mech, including tools and an inducer."
	item = /obj/item/storage/backpack/duffelbag/syndie/ammo/darkgygax
	cost = 4
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/mech/support_bag/mauler
	name = "Mauler Support Duffel Bag"
	desc = "A duffel bag containing ammo for three full reloads of the LMG and SRM-8 missile launcher that are equipped on a standard Mauler exosuit. Also comes with some support equipment for maintaining the mech, including tools and an inducer."
	item = /obj/item/storage/backpack/duffelbag/syndie/ammo/mauler
	cost = 6
	purchasable_from = UPLINK_SERIOUS_OPS

// Stealthy Tools

/datum/uplink_item/stealthy_tools/syndigaloshes/nuke
	item = /obj/item/clothing/shoes/chameleon/noslip
	cost = 4
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/stealthy_weapons/romerol_kit
	name = "Romerol"
	desc = "A highly experimental bioterror agent which creates dormant nodules to be etched into the grey matter of the brain. \
		On death, these nodules take control of the dead body, causing limited revivification, \
		along with slurred speech, aggression, and the ability to infect others with this agent."
	item = /obj/item/storage/box/syndie_kit/romerol
	cost = 25
	population_minimum = TRAITOR_POPULATION_LOWPOP
	purchasable_from = UPLINK_ALL_SYNDIE_OPS | UPLINK_TRAITORS // Don't give this to spies
	cant_discount = TRUE

// Modsuits

/datum/uplink_item/suits/modsuit/elite
	name = "Elite Syndicate MODsuit"
	desc = "An upgraded, elite version of the Syndicate MODsuit. It features fireproofing, and also \
		provides the user with superior armor and mobility compared to the standard Syndicate MODsuit."
	item = /obj/item/mod/control/pre_equipped/elite
	purchasable_from = (UPLINK_SERIOUS_OPS | UPLINK_SPY)

/datum/uplink_item/suits/energy_shield
	name = "MODsuit Energy Shield Module"
	desc = "An energy shield module for a MODsuit. The shields can stop a single impact \
		before needing to recharge. Used wisely, this module will keep you alive for a lot longer."
	item = /obj/item/mod/module/energy_shield
	cost = 8
	purchasable_from = (UPLINK_ALL_SYNDIE_OPS | UPLINK_SPY)

/datum/uplink_item/suits/emp_shield
	name = "MODsuit Cyber-Safe EMP Shield Module"
	desc = "An advanced EMP shield module for a MODsuit, generously provided by Cybersun Industries. It protects your entire body from electromagnetic pulses."
	item = /obj/item/mod/module/emp_shield/advanced
	cost = 5
	purchasable_from = (UPLINK_ALL_SYNDIE_OPS | UPLINK_SPY)

/datum/uplink_item/suits/injector
	name = "MODsuit Injector Module"
	desc = "An injector module for a MODsuit. It is an extendable piercing injector with 30u capacity."
	item = /obj/item/mod/module/injector
	cost = 2
	purchasable_from = (UPLINK_ALL_SYNDIE_OPS | UPLINK_SPY)
	uplink_item_flags = NONE

/datum/uplink_item/suits/holster
	name = "MODsuit Holster Module"
	desc = "A holster module for a MODsuit. It can stealthily store any not too heavy gun inside it."
	item = /obj/item/mod/module/holster
	cost = 2
	purchasable_from = (UPLINK_ALL_SYNDIE_OPS | UPLINK_SPY)
	uplink_item_flags = NONE

/datum/uplink_item/device_tools/medgun_mod
	name = "Medbeam Gun Module"
	desc = "A wonder of Syndicate engineering, the Medbeam gun module, or Medi-Gun enables a medic to keep his fellow \
		operatives in the fight, even while under fire. Don't cross the streams!"
	item = /obj/item/mod/module/medbeam
	cost = 15
	purchasable_from = UPLINK_ALL_SYNDIE_OPS

/datum/uplink_item/suits/syndi_intellicard
	name = "Pre-Loaded Syndicate Intellicard"
	desc = "A syndicate intellicard that can be activated to download a captured Nanotrasen AI, modified with the standard syndicate lawset. You can slot it into your modsuit for a conversational partner! It can additionally control the MODsuit's modules at will, and move your body around even if you're in critical condition or dead. \
			However, due to failsafes activated during the extraction process, the AI is unable to interact with electronics from anywhere but direct proximity..."
	item = /obj/item/aicard/syndie/loaded
	cost = 12
	purchasable_from = UPLINK_ALL_SYNDIE_OPS
	refundable = TRUE

/datum/uplink_item/suits/synd_ai_upgrade
	name = "Syndicate AI Upgrade"
	desc = "...unless you buy the Syndicate Upgrade! This data chip allows the captured AI to increase its interaction range by two tiles per application. The Syndicate recommends three or four purchases at most, for a total of seven or infinite meters of range."
	item = /obj/item/disk/computer/syndie_ai_upgrade
	cost = 4
	purchasable_from = UPLINK_ALL_SYNDIE_OPS
	cant_discount = TRUE
	refundable = TRUE

// Devices

/datum/uplink_item/device_tools/assault_pod
	name = "Assault Pod Targeting Device"
	desc = "Use this to select the landing zone of your assault pod."
	item = /obj/item/assault_pod
	cost = 30
	surplus = 0
	restricted = TRUE
	purchasable_from = UPLINK_FIREBASE_OPS

/datum/uplink_item/device_tools/syndie_jaws_of_life
	name = "Syndicate Jaws of Life"
	desc = "Based on a Nanotrasen model, this powerful tool can be used as both a crowbar and a pair of wirecutters. \
		In its crowbar configuration, it can be used to force open airlocks. Very useful for entering the station or its departments."
	item = /obj/item/crowbar/power/syndicate
	cost = 4
	purchasable_from = UPLINK_ALL_SYNDIE_OPS | UPLINK_SPY

/datum/uplink_item/device_tools/medkit
	name = "Syndicate Combat Medic Kit"
	desc = "This first aid kit is a suspicious black and red. Included is a number of atropine medipens \
		for rapid stabilization and detonation prevention, sutures and regenerative mesh for wound treatment, and patches \
		for faster healing on the field. Also comes with basic medical tools and sterlizer."
	item = /obj/item/storage/medkit/tactical
	cost = 4
	purchasable_from = UPLINK_ALL_SYNDIE_OPS

/datum/uplink_item/device_tools/medkit/premium
	name = "Syndicate Combat Medical Suite"
	desc = "This first aid kit is a suspicious black and red. Included is an unloaded combat chemical injector \
		for suit-penetrative chem delivery, a medical science night vision HUD for quick identification of injured personnel and chemical supplies, \
		improved medical supplies, including Interdyne-approved pharmaceuticals, a hacked cybernetic surgery toolset arm implant, \
		and some helpful MODsuit modules for for field medical use and operative physiopharmaceutical augmentation."
	item = /obj/item/storage/medkit/tactical/premium
	cost = 15
	purchasable_from = UPLINK_SERIOUS_OPS

/datum/uplink_item/device_tools/potion
	name = "Syndicate Sentience Potion"
	item = /obj/item/slimepotion/sentience/nuclear
	desc = "A potion recovered at great risk by undercover Syndicate operatives and then subsequently modified with Syndicate technology. \
		Using it will make any animal sentient, and bound to serve you, as well as implanting an internal radio for communication and an internal ID card for opening doors."
	cost = 4
	purchasable_from = UPLINK_ALL_SYNDIE_OPS | UPLINK_SPY
	restricted = TRUE

// Implants

/datum/uplink_item/implants/nuclear
	surplus = 0
	purchasable_from = UPLINK_NUKE_OPS

/datum/uplink_item/implants/nuclear/deathrattle
	name = "Box of Deathrattle Implants"
	desc = "A collection of implants (and one reusable implanter) that should be injected into the team. When one of the team \
		dies, all other implant holders receive a mental message informing them of their teammates' name \
		and the location of their death. Unlike most implants, these are designed to be implanted \
		in any creature, biological or mechanical."
	item = /obj/item/storage/box/syndie_kit/imp_deathrattle
	cost = 4
	purchasable_from = UPLINK_ALL_SYNDIE_OPS

/datum/uplink_item/implants/nuclear/microbomb
	name = "Microbomb Implant"
	desc = "An implant injected into the body, and later activated either manually or automatically upon death. \
		The more implants inside of you, the higher the explosive power. \
		This will permanently destroy your body, however."
	item = /obj/item/storage/box/syndie_kit/imp_microbomb
	cost = 2
	purchasable_from = UPLINK_ALL_SYNDIE_OPS | UPLINK_SPY

/datum/uplink_item/implants/nuclear/macrobomb
	name = "Macrobomb Implant"
	desc = "An implant injected into the body, and later activated either manually or automatically upon death. \
		Upon death, releases a massive explosion that will wipe out everything nearby."
	item = /obj/item/storage/box/syndie_kit/imp_macrobomb
	cost = 20
	restricted = TRUE
	purchasable_from = UPLINK_ALL_SYNDIE_OPS

/datum/uplink_item/implants/nuclear/macrobomb/fake
	name = "Fake Macrobomb Implant"
	desc = "A bomb implant with the same delay as a true macrobomb, but is ultimately no greater than a standard microbomb. \
		However, its detonation also comes with a surprise that the standard microbomb doesn't..."
	item = /obj/item/storage/box/syndie_kit/imp_macrobomb_fake
	cost = /datum/uplink_item/implants/nuclear/microbomb::cost
	purchasable_from = UPLINK_CLOWN_OPS

/datum/uplink_item/implants/nuclear/deniability
	name = "Tactical Deniability Implant"
	desc = "An implant injected into the brain, and later activated either manually or automatically upon entering critical condition. \
			Prevents collapsing from critical condition, but explodes after a while."
	item = /obj/item/storage/box/syndie_kit/imp_deniability
	cost = 6
	purchasable_from = UPLINK_SERIOUS_OPS | UPLINK_SPY

/datum/uplink_item/implants/nuclear/reviver
	name = "Reviver Implant"
	desc = "This implant will attempt to revive and heal you if you lose consciousness. Comes with an autosurgeon."
	item = /obj/item/autosurgeon/syndicate/reviver
	cost = 8

/datum/uplink_item/implants/nuclear/thermals
	name = "Thermal Eyes"
	desc = "These cybernetic eyes will give you thermal vision. Comes with a free autosurgeon."
	item = /obj/item/autosurgeon/syndicate/thermal_eyes
	cost = 8

/datum/uplink_item/implants/nuclear/implants/xray
	name = "X-ray Vision Implant"
	desc = "These cybernetic eyes will give you X-ray vision. Comes with an autosurgeon."
	item = /obj/item/autosurgeon/syndicate/xray_eyes
	cost = 8

/datum/uplink_item/implants/nuclear/antistun
	name = "CNS Rebooter Implant"
	desc = "This implant will help you get back up on your feet faster after being stunned. Comes with an autosurgeon."
	item = /obj/item/autosurgeon/syndicate/anti_stun
	cost = 8

// Badass (meme items)

/datum/uplink_item/badass/costumes
	surplus = 0
	purchasable_from = UPLINK_SERIOUS_OPS
	cost = 4
	cant_discount = TRUE

// Base Keys

/datum/uplink_category/base_keys
	name = "Base Keys"
	weight = 27

/datum/uplink_item/base_keys
	category = /datum/uplink_category/base_keys
	surplus = 0
	purchasable_from = UPLINK_NUKE_OPS
	cost = 5
	cant_discount = TRUE

/datum/uplink_item/base_keys/bomb_key
	name = "Syndicate Ordnance Laboratory Access Card"
	desc = "Do you fancy yourself an explosives expert? If so, then consider yourself lucky! With this special Authorization Key, \
		you can blow those corpo suits away with your very own home-made explosive devices. Made in your local firebase's \
		very own Ordnance Laboratory! *The Syndicate is not responsible for injuries or deaths sustained while utilizing the lab."
	cost = 30
	item = /obj/item/keycard/syndicate_bomb

/datum/uplink_item/base_keys/bio_key
	name = "Syndicate Bio-Weapon Laboratory Access Card"
	desc = "In the right hands, even vile corpo technology can be turned into a vast arsenal of liberation and justice. From \
		micro-organism symbiosis to slime-core weaponization, this special Authorization Key can let you push past the boundaries \
		of bio-terrorism at breakneck speeds. As a bonus, these labs even come equipped with natural life support! *Plants not included."
	item = /obj/item/keycard/syndicate_bio
	purchasable_from = UPLINK_FIREBASE_OPS

/datum/uplink_item/base_keys/chem_key
	name = "Syndicate Chemical Plant Access Card"
	desc = "For some of our best Operatives, watching corpo space stations blow up with a flash of retribution just isn't enough. \
		Folks like those prefer a more personal touch to their artistry. For those interested, a special Authorization Key \
		can be instantly delivered to your location. Create groundbreaking chemical agents, cook up, sell the best of drugs, \
		and listen to the best classic music today!"
	item = /obj/item/keycard/syndicate_chem
	purchasable_from = UPLINK_FIREBASE_OPS

/datum/uplink_item/base_keys/fridge_key
	name = "Lopez's Access Card"
	desc = "Hungry? So is everyone in Firebase Balthazord. Lopez is a great cook, don't get me wrong, but he's stubborn when it \
		comes to the meal plans. Sometimes you just want to pig out. Listen, don't tell anyone, ok? I picked this out of his \
		pocket during this morning's briefing. He's been looking for it since. Take it, get into the fridge, and cook up whatever \
		you need before he gets back. And remember: DON'T TELL ANYONE! -M.T"
	item = /obj/item/keycard/syndicate_fridge
	purchasable_from = UPLINK_FIREBASE_OPS

/datum/uplink_item/base_keys/custodial_key
	name = "Syndicate Custodial Access Card"
	desc = "Your workplace dirty? No problem! with this card you gain access to the custodial. Containing a janitorial cart \
	with some janitorial supplies and an canister of water vapour."
	item = /obj/item/keycard/syndicate_custodial
	purchasable_from = UPLINK_FIREBASE_OPS

// Hats
// It is fundamental for the game's health for there to be a hat crate for nuclear operatives.

/datum/uplink_item/badass/hats
	name = "Hat Crate"
	desc = "Hat crate! Contains hats! HATS!!!"
	item = /obj/structure/closet/crate/large/hats
	cost = 5
	purchasable_from = UPLINK_ALL_SYNDIE_OPS
