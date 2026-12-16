/datum/market_item/weapon
	category = "Weapons"
	abstract_path = /datum/market_item/weapon

/datum/market_item/weapon/bear_trap
	name = "Bear Trap"
	desc = "Get the janitor back at his own game with this affordable prank kit."
	item = /obj/item/restraints/legcuffs/beartrap

	price_min = CARGO_CRATE_VALUE * 1.5
	price_max = CARGO_CRATE_VALUE * 2.75
	stock_max = 3
	availability_prob = 40

/datum/market_item/weapon/shotgun_dart
	name = "Box of XL Shotgun Darts"
	desc = "These handy darts can be filled up with any chemical and be shot with a shotgun! \
		Prank your friends by shooting them with laughter! \
		Not recommended for commercial use."
	item = /obj/item/storage/box/large_dart

	price_min = CARGO_CRATE_VALUE * 1.375
	price_max = CARGO_CRATE_VALUE * 2.875
	stock_max = 4
	availability_prob = 40

/datum/market_item/weapon/buckshot
	name = "Box of Buckshot Shells"
	desc = "It wasn't easy since buckshot is so heavily taxed nowadays, but we managed to find \
		a large cache of it... somewhere. A word of caution, the stuff may be a tad old."
	stock_max = 7
	availability_prob = 35
	item = /obj/effect/spawner/random/armory/buckshot/sketchy
	price_min = CARGO_CRATE_VALUE * 1
	price_max = CARGO_CRATE_VALUE * 3

/datum/market_item/weapon/strilka
	name = "Ammobox of .310 Strilka"
	desc = "Listen, .310 Strilka isn't exactly rare, but if you want it to come through \
		any source that isn't the Third Soviet diehards, then you get what you get. \
		Some of this is the good stuff. Some of it is surplus. We make no promises, okay?"
	stock_max = 7
	availability_prob = 35
	item = /obj/effect/spawner/random/armory/strilka
	price_min = CARGO_CRATE_VALUE
	price_max = CARGO_CRATE_VALUE * 2

/datum/market_item/weapon/sks_kit
	name = "Sakhno SKS semi-automatic rifle"
	desc = "That's right baby, it's a SKS parts kit! Okay, not one of those ancient originals, but it \
		may as well be ancient at this point. Just slap it together in some corner in maint and you've \
		got yourself a fully constructed SKS! It doesn't even jam! Why the fuck did they make those Third \
		Soviet soldiers use the Sakhno M2442 Army anyway? This thing is the shit! That means good. BUY IT."
	item = /obj/item/weaponcrafting/gunkit/sks
	price_min = CARGO_CRATE_VALUE * 1
	price_max = CARGO_CRATE_VALUE * 3
	stock_max = 5
	availability_prob = 90

/datum/market_item/weapon/bone_spear
	name = "Bone Spear"
	desc = "Authentic tribal spear, made from real bones! A steal at any price, especially if you're a caveman."
	item = /obj/item/spear/bonespear

	price_min = CARGO_CRATE_VALUE
	price_max = CARGO_CRATE_VALUE * 1.5
	stock_max = 3
	availability_prob = 60

/datum/market_item/weapon/chainsaw
	name = "Chainsaw"
	desc = "A lumberjack's best friend, perfect for cutting trees or limbs efficiently."
	item = /obj/item/chainsaw

	price_min = CARGO_CRATE_VALUE * 1.75
	price_max = CARGO_CRATE_VALUE * 3
	stock_max = 1
	availability_prob = 35

/datum/market_item/weapon/switchblade
	name = "Switchblade"
	desc = "Tunnel Snakes rule!"
	item = /obj/item/switchblade

	price_min = CARGO_CRATE_VALUE * 1.25
	price_max = CARGO_CRATE_VALUE * 1.75
	stock_max = 3
	availability_prob = 45

/datum/market_item/weapon/carpenter_hammer
	name = "Carpenter hammer"
	desc = "When you really want to look like a psycho..."
	item = /obj/item/carpenter_hammer

	price_min = CARGO_CRATE_VALUE * 1
	price_max = CARGO_CRATE_VALUE * 1.25
	stock_max = 2
	availability_prob = 65

/datum/market_item/weapon/emp_grenade
	name = "EMP Grenade"
	desc = "Use this grenade for SHOCKING results!"
	item = /obj/item/grenade/empgrenade

	price_min = CARGO_CRATE_VALUE * 0.5
	price_max = CARGO_CRATE_VALUE * 2
	stock_max = 2
	availability_prob = 50

/datum/market_item/weapon/fisher
	name = "SC/FISHER Saboteur Handgun"
	desc = "A self-recharging, compact pistol that disrupts lights, cameras, APCs, turrets and more, if only temporarily. Also usable in melee."
	item = /obj/item/gun/energy/recharge/fisher

	price_min = CARGO_CRATE_VALUE * 2
	price_max = CARGO_CRATE_VALUE * 4
	stock_max = 1
	availability_prob = 75

/datum/market_item/weapon/dimensional_bomb
	name = "Multi-Dimensional Bomb Core"
	desc = "A special bomb core, one of a kind, for all your 'terraforming gone wrong' purposes."
	item = /obj/item/bombcore/dimensional
	price_min = CARGO_CRATE_VALUE * 40
	price_max = CARGO_CRATE_VALUE * 50
	stock_max = 1
	availability_prob = 15

/datum/market_item/weapon/giant_wrench_parts
	name = "Big Slappy parts"
	desc = "Cheap illegal Big Slappy parts. The fastest and statistically most dangerous wrench."
	item = /obj/item/weaponcrafting/giant_wrench
	price_min = CARGO_CRATE_VALUE * 2
	price_max = CARGO_CRATE_VALUE * 5
	stock_max = 1
	availability_prob = 25

/datum/market_item/weapon/liberator
	name = "illegal 3D printer designs"
	desc = "Designs for a dirt cheap 3D printable gun, well known for exploding in unfortunate assistants' hands."
	item = /obj/item/disk/design_disk/liberator
	price_min = CARGO_CRATE_VALUE * 2
	price_max = CARGO_CRATE_VALUE * 5
	stock_max = 1
	availability_prob = 35

/datum/market_item/weapon/surplus_esword
	name = "Pattern I 'Iaito' Energy Sword"
	desc = "A mass-produced energy sword. It is functionally worse than a milspec energy sword commonly found amongst paramilitary organizations. \
		But hey, better than nothing. Does have some power supply problems, but nothing that a bit of percussive maintenance can't fix."
	item = /obj/item/melee/energy/sword/surplus
	price_min = CARGO_CRATE_VALUE * 2
	price_max = CARGO_CRATE_VALUE * 5
	stock_max = 2
	availability_prob = 80

/datum/market_item/weapon/earthcracker
	name = "E-1 Earthcracker"
	desc = "Surplus mining equipment from one of the many, nameless asteroid mining companies bought out by Nanotrasen in this sector.\
		While they were decent enough at mining asteroids, these things really shine at leaving large cracks on station-class hulls when deployed these days."
	item = /obj/item/earthcracker/small
	price_min = CARGO_CRATE_VALUE
	price_max = CARGO_CRATE_VALUE * 3
	stock_max = 1
	availability_prob = 30

/datum/market_item/weapon/scam_sword
	name = "Fine hand crafted sword"
	desc = "Me and my ashkin wife have been hand crafting these swords for decades and now its time for us to retire after an amazing career \
	we thank all of our consistent customers out there and we hope you enjoy these final pieces as we clean out our shop and retire we are selling \
	them in bulk to get rid of things quickly, get them while they are in stock!"
	item = /obj/effect/spawner/random/scam_sword_spawner
	price_min = CARGO_CRATE_VALUE * 2
	price_max = CARGO_CRATE_VALUE * 5
	stock_min = 5
	stock_max = 20
	availability_prob = 50

/datum/market_item/weapon/claw_hammer//can be combined with 40mm cannon shell for funny
	name = "Claw Hammer"
	desc = "A sturdy hammer thats perfect for brutally bashing in the heads of your enemies!"
	item = /obj/item/crowbar/hammer
	price_min = CARGO_CRATE_VALUE
	price_max = CARGO_CRATE_VALUE * 1.5
	stock_max = 1
	availability_prob = 50

/datum/market_item/weapon/cannon_shell//can be combined with claw hammer for funny
	name = "40mm Cannon Shell"
	desc = "Not to be confused with a 40mm grenade, this thing is just laying around we would just be happy if you took it off our hands."
	item = /obj/item/ammo_casing/mm40
	price_min = CARGO_CRATE_VALUE
	price_max = CARGO_CRATE_VALUE * 2
	stock = 1
	availability_prob = 50

/datum/market_item/weapon/golden_revolver
	name = "Genuine three five seven revolver"
	desc = "The genuine article for all of those gunslinging and crime fighting cowboys out there a three five seven revolver or your money back! Not really, we dont do refunds."
	item = /obj/item/gun/ballistic/revolver/golden
	price_min = CARGO_CRATE_VALUE * 5
	price_max = CARGO_CRATE_VALUE * 10
	stock = 1
	availability_prob = 10

/datum/market_item/weapon/troll_revolver
	name = "Genuine three five seven revolver"
	desc = "The genuine article for all of those gunslinging and crime fighting cowboys out there a three five seven revolver or your money back! Not really, we dont do refunds."
	item = /obj/item/gun/ballistic/revolver/reverse/mateba
	price_min = CARGO_CRATE_VALUE * 5
	price_max = CARGO_CRATE_VALUE * 10
	stock = 1
	availability_prob = 10

/datum/market_item/weapon/pea_shooter_revolver
	name = "Peashooter revolver"
	desc = "This thing is a peashooter revolver, you could literally use any other weapon these things are less than worthless."
	item = /obj/item/gun/ballistic/revolver/reverse/mateba
	price_min = PAYCHECK_CREW * 0.5
	price_max = PAYCHECK_CREW * 1
	stock = 20
	availability_prob = 50
