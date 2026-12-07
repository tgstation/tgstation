#define SPELLBOOK_CATEGORY_DEFENSIVE "Defensive"
// Defensive wizard spells
/datum/spellbook_entry/magicm
	name = "Magic Missile"
	desc = "Fires several, slow moving, magic projectiles at nearby targets."
	spell_type = /datum/action/cooldown/spell/aoe/magic_missile
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/disabletech
	name = "Disable Tech"
	desc = "Disables all weapons, cameras and most other technology in range."
	spell_type = /datum/action/cooldown/spell/emp/disable_tech
	category = SPELLBOOK_CATEGORY_DEFENSIVE
	cost = 1

/datum/spellbook_entry/repulse
	name = "Repulse"
	desc = "Throws everything around the user away."
	spell_type = /datum/action/cooldown/spell/aoe/repulse/wizard
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/lightning_packet
	name = "Thrown Lightning"
	desc = "Forged from eldrich energies, a packet of pure power, \
		known as a spell packet will appear in your hand, that when thrown will stun the target."
	spell_type = /datum/action/cooldown/spell/conjure_item/spellpacket
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/timestop
	name = "Time Stop"
	desc = "Stops time for everyone except for you, allowing you to move freely \
		while your enemies and even projectiles are frozen."
	spell_type = /datum/action/cooldown/spell/timestop
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/smoke
	name = "Smoke"
	desc = "Spawns a cloud of choking smoke at your location."
	spell_type = /datum/action/cooldown/spell/smoke
	category = SPELLBOOK_CATEGORY_DEFENSIVE
	cost = 1

/datum/spellbook_entry/forcewall
	name = "Force Wall"
	desc = "Create a magical barrier that only you can pass through."
	spell_type = /datum/action/cooldown/spell/forcewall
	category = SPELLBOOK_CATEGORY_DEFENSIVE
	cost = 1

/datum/spellbook_entry/lichdom
	name = "Bind Soul"
	desc = "A dark necromantic pact that can forever bind your soul to an item of your choosing, \
		turning you into an immortal Lich. So long as the item remains intact, you will revive from death, \
		no matter the circumstances. Be wary - with each revival, your body will become weaker, and \
		it will become easier for others to find your item of power."
	spell_type =  /datum/action/cooldown/spell/lichdom
	category = SPELLBOOK_CATEGORY_DEFENSIVE
	no_coexistence_typecache = list(/datum/action/cooldown/spell/splattercasting, /datum/spellbook_entry/perks/wormborn, /datum/spellbook_entry/ghostliness)

/datum/spellbook_entry/chuunibyou
	name = "Chuuni Invocations"
	desc = "Makes all your spells shout invocations, and the invocations become... stupid. You heal slightly after casting a spell."
	spell_type =  /datum/action/cooldown/spell/chuuni_invocations
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/spacetime_dist
	name = "Spacetime Distortion"
	desc = "Entangle the strings of space-time in an area around you, \
		randomizing the layout and making proper movement impossible. The strings vibrate..."
	spell_type = /datum/action/cooldown/spell/spacetime_dist
	category = SPELLBOOK_CATEGORY_DEFENSIVE
	cost = 1

/datum/spellbook_entry/the_traps
	name = "The Traps!"
	desc = "Summon a number of traps around you. They will damage and enrage any enemies that step on them."
	spell_type = /datum/action/cooldown/spell/conjure/the_traps
	category = SPELLBOOK_CATEGORY_DEFENSIVE
	cost = 1

/datum/spellbook_entry/bees
	name = "Lesser Summon Bees"
	desc = "This spell magically kicks a transdimensional beehive, \
		instantly summoning a swarm of bees to your location. These bees are NOT friendly to anyone."
	spell_type = /datum/action/cooldown/spell/conjure/bee
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/duffelbag
	name = "Bestow Cursed Duffel Bag"
	desc = "A curse that firmly attaches a demonic duffel bag to the target's back. \
		The duffel bag will make the person it's attached to take periodical damage \
		if it is not fed regularly, and regardless of whether or not it's been fed, \
		it will slow the person wearing it down significantly."
	spell_type = /datum/action/cooldown/spell/touch/duffelbag
	category = SPELLBOOK_CATEGORY_DEFENSIVE
	cost = 1

/datum/spellbook_entry/item/staffhealing
	name = "Staff of Healing"
	desc = "An altruistic staff that can heal the lame and raise the dead."
	item_path = /obj/item/gun/magic/staff/healing
	cost = 1
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/item/lockerstaff
	name = "Staff of the Locker"
	desc = "A staff that shoots lockers. It eats anyone it hits on its way, leaving a welded locker with your victims behind."
	item_path = /obj/item/gun/magic/staff/locker
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/item/scryingorb
	name = "Scrying Orb"
	desc = "An incandescent orb of crackling energy. Using it will allow you to release your ghost while alive, allowing you to spy upon the station and talk to the deceased. In addition, buying it will permanently grant you X-ray vision."
	item_path = /obj/item/scrying
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/item/wands
	name = "Wand Assortment"
	desc = "A collection of wands that allow for a wide variety of utility. \
		Wands have a limited number of charges, so be conservative with their use. \
		Comes in a handy belt, or a fancy bandolier if you are already wearing one."
	item_path = /obj/item/storage/belt/wands/full
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/item/wands/try_equip_item(mob/living/carbon/human/user, obj/item/to_equip)
	if (!istype(user.belt, /obj/item/storage/belt/wands))
		var/was_equipped = user.equip_to_slot_if_possible(to_equip, ITEM_SLOT_BELT, disable_warning = TRUE)
		to_chat(user, span_notice("\A [to_equip.name] has been summoned [was_equipped ? "on your waist" : "at your feet"]."))
		return

	// If you already have a wand belt you get a cool bandolier instead for your copious amount of wands
	var/obj/item/storage/belt/wand_bandolier/bandolier = new(user.drop_location())

	for (var/obj/item/wand_presumably in to_equip.atom_storage.real_location)
		bandolier.atom_storage.attempt_insert(wand_presumably, user, messages = FALSE)

	qdel(to_equip)

	var/was_equipped = user.equip_to_slot_if_possible(bandolier, ITEM_SLOT_SUITSTORE, disable_warning = TRUE)
	to_chat(user, span_notice("\A [bandolier.name] has been summoned [was_equipped ? "across your chest" : "at your feet"]."))

/datum/spellbook_entry/item/wands/discount
	name = "Wand Assortment (Bargain Bin)"
	desc = "A random collection of wands sourced from apprentice wandmaking studies. \
		You're never quite sure what you're going to get. \
		Comes in a handy belt, or a fancy bandolier if you are already wearing one."
	cost = 1
	item_path = /obj/item/storage/belt/wands/full/discount
	category = SPELLBOOK_CATEGORY_DEFENSIVE

/datum/spellbook_entry/item/armor
	name = "Mastercrafted Armor Set"
	desc = "An artefact suit of armor that allows you to cast spells \
		while providing protection from space and (incoming) magic. \
		Also grants you a powerful battlemage shield, which entirely blocks up to fifteen attacks - \
		though takes a significant amount of time to recharge after being depleted. \
		You can spend more spell points to upgrade the suit which both improves the recharge time and grants additional effects."
	item_path = /obj/item/mod/control/pre_equipped/enchanted
	category = SPELLBOOK_CATEGORY_DEFENSIVE
	upgradeable = TRUE

/datum/spellbook_entry/item/armor/try_upgrade_item(mob/living/carbon/human/user, obj/item/to_upgrade)
	var/obj/item/mod/control/suit = to_upgrade
	if(!istype(suit))
		return FALSE

	var/tier = times + 1
	var/obj/item/mod/module/energy_shield/wizard/shield = locate() in suit.modules
	if(!isnull(shield))
		// if the cost of the suit or amount of points available changes, this will scale accordingly
		var/multiplier = (cost / (/obj/item/spellbook::uses - cost))

		var/base_recharge = initial(shield.recharge_start_delay)
		shield.recharge_start_delay = max(10 SECONDS, base_recharge - (base_recharge * multiplier * (tier - 1)))

		var/base_charge = initial(shield.charge_increment_delay)
		shield.charge_increment_delay = max(1 SECONDS, base_charge - (base_charge * multiplier * (tier - 1)))

		// refresh the shield comp
		if(shield.part_activated)
			shield.disable_shielding()
			shield.enable_shielding()

	// same as before, if the cost of the suit or amount of points available changes, this will scale accordingly
	var/max = floor(/obj/item/spellbook::uses / cost)

	if(tier == ceil(max * 0.4))
		install_module(user, suit, /obj/item/mod/module/night, "night vision")

	if(tier == ceil(max * 0.6))
		install_module(user, suit, /obj/item/mod/module/rad_protection, "protection from radiation")
		install_module(user, suit, /obj/item/mod/module/status_readout, "a status readout")

	if(tier == ceil(max * 0.8))
		install_module(user, suit, /obj/item/mod/module/visor/thermal, "thermal vision")

	if(tier == max)
		install_module(user, suit, /obj/item/mod/module/noslip, "improved traction")

	return TRUE

/datum/spellbook_entry/item/armor/proc/install_module(mob/living/carbon/human/user, obj/item/mod/control/suit, module_type, bonus_text = "something")
	ASSERT(ispath(module_type, /obj/item/mod/module))

	if(locate(module_type) in suit.modules)
		return FALSE
	var/obj/item/mod/module/module_instance = new module_type(user.drop_location())
	if(!suit.install(module_instance))
		return FALSE
	to_chat(user, span_green("Your [name] now grants you <b>[bonus_text]</b>."))
	return TRUE

/datum/spellbook_entry/item/armor/try_equip_item(mob/living/carbon/human/user, obj/item/to_equip)
	var/obj/item/mod/control/mod = to_equip
	var/obj/item/mod/module/storage/storage = locate() in mod.modules
	var/obj/item/back = user.back
	if(back)
		if(!user.dropItemToGround(back))
			return
		for(var/obj/item/item as anything in back.contents)
			item.forceMove(storage)
	if(!user.equip_to_slot_if_possible(mod, mod.slot_flags, qdel_on_fail = FALSE, disable_warning = TRUE))
		return
	if(!user.dropItemToGround(user.wear_suit) || !user.dropItemToGround(user.head))
		return
	mod.quick_activation()
	var/obj/item/mod/module/eradication_lock/lock_module = locate() in mod.modules
	lock_module.used()

#undef SPELLBOOK_CATEGORY_DEFENSIVE
