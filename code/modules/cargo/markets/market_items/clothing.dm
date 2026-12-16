/datum/market_item/clothing
	category = "Clothing"
	abstract_path = /datum/market_item/clothing

/datum/market_item/clothing/ninja_mask
	name = "Space Ninja Mask"
	desc = "Apart from being acid, lava, fireproof and being hard to take off someone it does nothing special on its own."
	item = /obj/item/clothing/mask/gas/ninja
	price_min = CARGO_CRATE_VALUE
	price_max = CARGO_CRATE_VALUE * 2.5
	stock_max = 3
	availability_prob = 40

/datum/market_item/clothing/durathread_vest
	name = "Durathread Vest"
	desc = "Don't let them tell you this stuff is \"Like asbestos\" or \"Pulled from the market for safety concerns\". It could be the difference between a robusting and a retaliation."
	item = /obj/item/clothing/suit/armor/vest/durathread
	price_min = CARGO_CRATE_VALUE
	price_max = CARGO_CRATE_VALUE * 2
	stock_max = 4
	availability_prob = 50

/datum/market_item/clothing/durathread_helmet
	name = "Durathread Helmet"
	desc = "Customers ask why it's called a helmet when it's just made from armoured fabric and I always say the same thing: No refunds."
	item = /obj/item/clothing/head/helmet/durathread
	price_min = CARGO_CRATE_VALUE * 0.5
	price_max = CARGO_CRATE_VALUE
	stock_max = 4
	availability_prob = 50

/datum/market_item/tool/medsechud
	name = "MedSec HUD"
	desc = "A mostly defunct combination of security and health scanner HUDs. They don't produce these around anymore."
	item = /obj/item/clothing/glasses/hud/medsechud
	price_min = CARGO_CRATE_VALUE * 2
	price_max = CARGO_CRATE_VALUE * 3.5
	stock_max = 3
	availability_prob = 50

/datum/market_item/clothing/full_spacesuit_set
	name = "\improper Nanotrasen Branded Spacesuit Box"
	desc = "A few boxes of \"Old Style\" space suits fell off the back of a space truck."
	item = /obj/item/storage/box
	price_min = CARGO_CRATE_VALUE * 1.875
	price_max = CARGO_CRATE_VALUE * 4
	stock_max = 3
	availability_prob = 30

/datum/market_item/clothing/full_spacesuit_set/spawn_item(loc)
	var/obj/item/storage/box/B = ..()
	B.name = "Spacesuit Box"
	B.desc = "It has an NT logo on it."
	new /obj/item/clothing/suit/space(B)
	new /obj/item/clothing/head/helmet/space(B)
	return B

/datum/market_item/clothing/chameleon_hat
	name = "Chameleon Hat"
	desc = "Pick any hat you want with this Handy device. Not Quality Tested."
	item = /obj/item/clothing/head/chameleon/broken
	price_min = CARGO_CRATE_VALUE * 0.5
	price_max = CARGO_CRATE_VALUE
	stock_max = 2
	availability_prob = 70

/datum/market_item/clothing/rocket_boots
	name = "Rocket Boots"
	desc = "We found a pair of jump boots and overclocked the hell out of them. No liability for grievous harm to or with a body."
	item = /obj/item/clothing/shoes/bhop/rocket
	price_min = CARGO_CRATE_VALUE * 5
	price_max = CARGO_CRATE_VALUE * 10
	stock_max = 1
	availability_prob = 40

/datum/market_item/clothing/rocket_gloves
	name = "Rocket Gloves"
	desc = "We found a pair of gloves and one of our chuckle heads decided to attach some rockets to them, no refunds."
	item = /obj/item/clothing/gloves/tackler/rocket
	price_min = CARGO_CRATE_VALUE * 5
	price_max = CARGO_CRATE_VALUE * 10
	stock_max = 1
	availability_prob = 40

/datum/market_item/clothing/anti_sec_pin
	name = "Subversive Pin"
	desc = "Exclusive and fashionable red pin from a limited run, proclaiming your allegiance to enemies of the Nanotrasen corporation. \
		Contains an RFID chip which interferes with common scanning equipment, to ensure that they know you are serious. Share them with your friends!"
	item = /obj/item/clothing/accessory/anti_sec_pin
	price_min = CARGO_CRATE_VALUE * 0.5
	price_max = CARGO_CRATE_VALUE * 1.5
	stock_max = 5
	availability_prob = 70

/datum/market_item/clothing/floortileset
	name = "Floor-tile Camouflage Uniform"
	desc = "Hey there, looking to surprise somebody? Spy? Steal? Then you're lucky, meet our newest \
		floor-tile 'NT SCUM' styled camouflage fatigues. This is the ultimate \
		espionage uniform used by the very best. Providing the best \
		flexibility, with our latest Camo-tech threads. Perfect for \
		risky espionage hallway operations. Enjoy our product!"
	item = /obj/item/storage/box/floor_camo
	price_min = CARGO_CRATE_VALUE * 0.5
	price_max = CARGO_CRATE_VALUE
	stock_max = 3
	availability_prob = 40

/datum/market_item/clothing/collar_bomb
	name = "Collar Bomb Kit"
	desc = "An unpatented and questionably ethical kit consisting of a low-yield explosive collar and a remote to trigger it."
	item = /obj/item/storage/box/collar_bomb
	price_min = CARGO_CRATE_VALUE * 3.5
	price_max = CARGO_CRATE_VALUE * 4.5
	stock_max = 3
	availability_prob = 60

/datum/market_item/clothing/totally_normal_pet_collar
	name = "Strange Pet Collar"
	desc = "We found these in the back of a militarized shuttle destined for New Osaka. Who the hell transports pet collars \
		in an armored vessel? Whatever, if Cybersun Industries didn't want you to have them, that must mean they're REAL special! \
		Which is why we're charging you extra for them."
	item = /obj/item/clothing/neck/petcollar/wearable/cyber
	price_min = CARGO_CRATE_VALUE * 5
	price_max = CARGO_CRATE_VALUE * 10
	stock_max = 5
	availability_prob = 20

/datum/market_item/clothing/press_badge
	name = "Press Badge"
	desc = "Makes bullets magically attract towards your head, stolen off of a dead curator."
	item = /obj/item/clothing/accessory/press_badge
	price_min = CARGO_CRATE_VALUE * 0.5
	price_max = CARGO_CRATE_VALUE * 1
	stock_max = 1
	availability_prob = 20

/datum/market_item/clothing/combat_gloves
	name = "Combat Gloves"
	desc = "Combat gloves, these things are way more common then you would think they are but they're still useful."
	item = /obj/item/clothing/gloves/tackler/combat/insulated
	price_min = CARGO_CRATE_VALUE * 2
	price_max = CARGO_CRATE_VALUE * 4
	stock_max = 2
	availability_prob = 20

/datum/market_item/clothing/old_atmospheric_gas_mask
	name = "Old atmospheric gas mask"
	desc = "Back in the day, Nanotrasen used to make their gas masks, different. This one is one of those old gas masks, it has all the benefits as a normal atmospheric gas mask- and you can weld with it."
	item = /obj/item/clothing/mask/gas/atmos/weldingprotect
	price_min = CARGO_CRATE_VALUE * 5
	price_max = CARGO_CRATE_VALUE * 10
	stock_max = 1
	availability_prob = 10

/datum/market_item/clothing/tinfoil_hat
	name = "Tinfoil Hat"
	desc = "A tinfoil hat! It will protect you from mind control!"
	item = /obj/item/clothing/head/costume/foilhat
	price_min = CARGO_CRATE_VALUE * 5
	price_max = CARGO_CRATE_VALUE * 10
	stock_max = 1
	availability_prob = 10

/datum/market_item/clothing/no_slip_chameleon_shoes
	name = "No-Slip Chameleon Shoes"
	desc = "A pair of chameleon shoes that provide extra traction- unfortunately the chameleon part is broken but these are still some of the best things you can wear on your feet."
	item = /obj/item/clothing/shoes/chameleon/noslip/broken
	price_min = CARGO_CRATE_VALUE * 20
	price_max = CARGO_CRATE_VALUE * 40
	stock_max = 1
	availability_prob = 10

/datum/market_item/clothing/maid_outfit
	name = "Maid Outfit"
	desc = "I'm not putting a description here for this you read the name you know what it is."
	item = /obj/effect/spawner/costume/maid
	price_min = CARGO_CRATE_VALUE * 20
	price_max = CARGO_CRATE_VALUE * 40
	stock_max = 3
	availability_prob = 75

/datum/market_item/clothing/surplus_armor
	name = "Surplus Armor"
	desc = "Old crappy Russian armor, it beats durathread."
	item = /obj/item/clothing/suit/armor/vest/russian
	price_min = CARGO_CRATE_VALUE * 3
	price_max = CARGO_CRATE_VALUE * 6
	stock_min = 2
	stock_max = 4
	availability_prob = 60

/datum/market_item/clothing/surplus_armor_helmet
	name = "Surplus Helmet"
	desc = "Old crappy press helmet, so we found like fourty of these things behind in a dumpster near a NT cloning facility, stylistically they are better than those Russian helmets."
	item = /obj/item/clothing/head/helmet/press
	price_min = CARGO_CRATE_VALUE * 3
	price_max = CARGO_CRATE_VALUE * 6
	stock_min = 2
	stock_max = 4
	availability_prob = 60

/datum/market_item/clothing/modsuit_tie
	name = "MODsuit tie"
	desc = "Okay okay hear me out, its a MODsuit- except it's a tie. It's bigger than you think it is, but not that big."
	item = /obj/item/mod/control/pre_equipped/portable_suit
	price_min = CARGO_CRATE_VALUE * 5
	price_max = CARGO_CRATE_VALUE * 10
	stock = 1
	availability_prob = 30
