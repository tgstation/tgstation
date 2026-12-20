// Contains mob factions that are not handled by special role defines (for example, viscerators having ROLE_SYNDICATE)

// Default factions

/// Acts as a default faction for most violent creatures
#define FACTION_HOSTILE "hostile"
/// Acts as a default faction for most peaceful creatures
#define FACTION_NEUTRAL "neutral"

// Creature factions

/// Ashwalker related creatures
#define FACTION_ASHWALKER "ashwalker"
/// Bears of all varieties
#define FACTION_BEAR "bear"
/// Blood worms
#define FACTION_BLOOD_WORM "blood_worm"
/// Megafauna bosses of mining
#define FACTION_BOSS "boss"
/// CARPS
#define FACTION_CARP "carp"
/// Creatures summoned by chemical reactions
#define FACTION_CHEMICAL_SUMMON "chemical_summon"
/// Clown creatures and the Clown themselves
#define FACTION_CLOWN "clowns"
/// Headslugs
#define FACTION_CREATURE "creature"
/// Cats
#define FACTION_CAT "cat"
/// Faithless and shadowpeople
#define FACTION_FAITHLESS "faithless"
/// Gnomes
#define FACTION_GNOME "gnomes"
/// Gondolas
#define FACTION_GONDOLA "gondola"
/// Slaughterdemons
#define FACTION_HELL "hell"
/// Hivebots
#define FACTION_HIVEBOT "hivebot"
/// Illusionary creatures
#define FACTION_ILLUSION "illusion"
/// Creatures of the never finished jungle planet, and gorillas
#define FACTION_JUNGLE "jungle"
/// Small lizards
#define FACTION_LIZARD "lizard"
/// Maint creatures have mutual respect for each other.
#define FACTION_MAINT_CREATURES "maint_creatures"
/// Animated objects and statues
#define FACTION_MIMIC "mimic"
/// Beasts found on the various mining environments
#define FACTION_MINING "mining"
/// Watchers don't like any creatures other than each other
#define FACTION_WATCHER "watcher"
/// Monkeys and gorillas
#define FACTION_MONKEY "monkey"
/// Mushrooms and mushroompeople
#define FACTION_MUSHROOM "mushroom"
/// Nanotrasen private security
#define FACTION_NANOTRASEN_PRIVATE "nanotrasen_private"
/// Mobs from the Netherworld
#define FACTION_NETHER "nether"
/// Mobs spawned by the emagged orion arcade
#define FACTION_ORION "orion"
/// Penguins and their chicks
#define FACTION_PENGUIN "penguin"
/// Plants, lots of overlap with vines
#define FACTION_PLANTS "plants"
/// Rats and mice
#define FACTION_RAT "rats"
/// Creatures from Space Russia
#define FACTION_RUSSIAN "russian"
/// Creatures affiliated with the AI and Cyborgs
#define FACTION_SILICON "silicon"
/// Spooky scary skeletons
#define FACTION_SKELETON "skeleton"
/// Slimey creatures
#define FACTION_SLIME "slime"
/// Spiders and their webs
#define FACTION_SPIDER "spiders"
/// Specifically blood spiders, they hate everyone
#define FACTION_BLOOD_SPIDER "blood_spider"
/// Currently used only by floating eyeballs
#define FACTION_SPOOKY "spooky"
/// Statues that move around when nobody is watching them
#define FACTION_STATUE "statue"
/// Stick creatures summoned by the Paperwizard, and the wizard themselves
#define FACTION_STICKMAN "stickman"
/// Creatures ignored by various turrets
#define FACTION_TURRET "turret"
/// Vines, lots of overlap with plants
#define FACTION_VINES "vines"
///raptor factions
#define FACTION_RAPTOR "raptor"
///holy faction, for anything part of the church
#define FACTION_HOLY "holy"
/// Creatures that are spawned on the escape shuttle
#define FACTION_SHUTTLE "shuttle"

// Antagonist factions

/// Cultists and their constructs
#define FACTION_CULT "cult"
/// Define for the heretic faction applied to heretics and heretic mobs.
#define FACTION_HERETIC "heretics"
/// Mainly used by pirate simplemobs. However I placed them here instead, as its also used by players
#define FACTION_PIRATE "pirate"

/// Generates a mob faction for the passed owner, used by stabilized pink extracts
#define FACTION_PINK_EXTRACT(owner) "pink_[owner]"

/**
 * SET_FACTION_AND_ALLIES_FROM(destination, source)
 * Sets the atom's faction and allies to match that of the provided type's.
 *
 * This is equivalent to:
 *   destination.set_faction(source.get_faction())
 *    destination.set_allies(source.allies)
 *
 * This is a macro (not a proc) to avoid proc call overhead in hot paths.
 */
#define SET_FACTION_AND_ALLIES_FROM(destination, source) \
	do { \
		(destination).set_faction((source).get_faction()); \
		(destination).set_allies(LAZYLISTDUPLICATE((source).allies)); \
	} while(FALSE)

/**
 * APPLY_FACTION_AND_ALLIES_FROM(destination, source)
 * Adds the provided type's factions and allies to the atom's current factions and allies.
 *
 * This is equivalent to:
 *   destination.add_faction(source.get_faction())
 *    destination.add_ally(source.allies)
 *
 * This is a macro (not a proc) to avoid proc call overhead in hot paths.
 */
#define APPLY_FACTION_AND_ALLIES_FROM(destination, source) \
	do { \
		(destination).add_faction((source).get_faction()); \
		(destination).add_ally(LAZYLISTDUPLICATE((source).allies)); \
	} while(FALSE)

/**
 * Compare two lists of factions, resolving to TRUE if both lists share at least one faction.
 * If exact match is set, we only resolve to TRUE if ALL factions in faction_A are also present in faction_B.
 * NB: that this means the order you check factions matters - checking A and B is not the same as checking B and A
 *
 * If allies lists are provided, the macro will also resolve to TRUE if there is any overlap between allies_A and allies_B,
 * regardless of the exact_match flag.
 */
#define FACTION_CHECK(faction_A, faction_B, allies_A, allies_B, exact_match) \
( \
	ALLY_CHECK(allies_A, allies_B, FALSE/* we're ignoring exact_match here intentionally! */) || \
	( (exact_match) ? \
		( LAZYLEN(faction_A) && ( LAZYLEN((faction_A) & (faction_B)) == LAZYLEN(faction_A) ) ) \
	: \
		( LAZYLEN((faction_A) & (faction_B)) ) ) \
)

/**
 * Compares two lists of allies, resolving to TRUE if there is any overlap.
 * If exact_match is set, we only resolve to TRUE if ALL allies in allies_A are also present in allies_B.
 *
 * NB: exact_match will VERY OFTEN fail for allies as mobs are allied to themselves.
 * Only use it if you know what you're doing (you will almost certainly want to do a faction check instead).
 */
#define ALLY_CHECK(allies_A, allies_B, exact_match) \
( \
	(exact_match) ? \
		( LAZYLEN(allies_A) && ( LAZYLEN((allies_A) & (allies_B)) == LAZYLEN(allies_A) ) ) \
	: \
		( LAZYLEN((allies_A) & (allies_B)) ) \
)
