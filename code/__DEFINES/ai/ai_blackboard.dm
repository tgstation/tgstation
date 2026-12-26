
//Generic BB keys
///Use this if you need a generic variable for a target; Use this if you don't have multiple different things to target in your ai (PROTIP: YOU BASICALLY NEVER DO!)
#define BB_CURRENT_TARGET "Current Target"
///Use this if you need a generic variable for a hiding location;
#define BB_CURRENT_TARGET_HIDING_LOCATION "Current Target Hiding Location"
///For any battle screech cooldowns
#define BB_BATTLE_SCREECH_COOLDOWN "Battle Screech Cooldown"
///Target for snitching (calling reinforcements on) but dont want to atatck.
#define BB_CALL_REINFORCEMENTS_TARGET "Call reinforcements target"
///Generic target for hunting
#define BB_HUNT_TARGET_LIST "Hunt Target List"
///Target of current movement.alist
#define BB_CURRENT_MOVEMENT_TARGET "Current target movement"
///The pawn controlled by this controller
#define BB_MY_PAWN "Literally me"

///Cooldown on venting (sus)
#define BB_VENTING_COOLDOWN "Venting Cooldown"

#define BB_CURRENT_MIN_MOVE_DISTANCE "min_move_distance"
///time until we should next eat, set by the generic hunger subtree
#define BB_NEXT_HUNGRY "BB_NEXT_HUNGRY"
///When looking for food, ignore drinks
#define BB_IGNORE_DRINKS "bb_ignore_drinks"
///what we're going to eat next
#define BB_FOOD_TARGET "bb_food_target"
///How close a mob must be for us to select it as a target, if that is less than how far we can maintain it as a target
#define BB_AGGRO_RANGE "BB_aggro_range"
///If defined, mobs will use this distance instead of default aggro range to locate new targets
#define BB_AGGRO_GRAB_RANGE "BB_aggro_grab_range"
///are we hungry? determined by the udder component
#define BB_CHECK_HUNGRY "BB_check_hungry"
///are we ready to breed?
#define BB_BREED_READY "BB_breed_ready"
///maximum kids we can have
#define BB_MAX_CHILDREN "BB_max_children"
///our current happiness level
#define BB_BASIC_HAPPINESS "BB_basic_happiness"
///can this mob heal?
#define BB_BASIC_MOB_HEALER "BB_basic_mob_healer"
///list of things we will not try and target
#define BB_TEMPORARY_IGNORE_TARGETS "temporary_ignore_targets"

//stealing
///chance we steal something
#define BB_STEAL_CHANCE "steal_chance"
///chance we develop a guilty concious and leave our stolen item behind
#define BB_GUILTY_CONSCIOUS_CHANCE "guilty_concious_rate"
///the item we will steal
#define BB_ITEM_TO_STEAL "item_to_steal"
///be stoat do crime
#define BB_WANTS_TO_COMMIT_THEFT "BB_WANTS_TO_COMMIT_THEFT"
///last stolen item
#define BB_LAST_STOLEN_ITEM "BB_LAST_STOLEN_ITEM"
/// Associative list of target typepaths to selection weights for theft.
#define BB_STEAL_TARGET_PRIORITIES "BB_steal_target_priorities"
/// Selection weight for theft targets which do not match a configured priority type.
#define BB_STEAL_FALLBACK_PRIORITY "BB_steal_fallback_priority"

///the owner we will try to play with
#define BB_OWNER_TARGET "BB_owner_target"
///the list of interactions we can have with the owner
#define BB_INTERACTIONS_WITH_OWNER "BB_interactions_with_owner"

///The trait checked by ai_behavior/update_targets/prioritize_trait to return a target with a trait over the rest.
#define BB_TARGET_PRIORITY_TRAIT "target_priority_trait"

/// Store a single or list of emotes at this key
#define BB_EMOTE_KEY "BB_emotes"
/// Chance to perform an emote per second
#define BB_EMOTE_CHANCE "BB_EMOTE_CHANCE"

/// Something the mob will say when calling reinforcements
#define BB_REINFORCEMENTS_SAY "BB_reinforcements_say"
/// Something the mob will remote when calling reinforcements
#define BB_REINFORCEMENTS_EMOTE "BB_reinforcements_emote"
/// Does this mob call reinforcements?
#define BB_CALLS_REINFORCEMENTS "BB_calls_reinforcements"

///Turf we want a mob to move to
#define BB_TRAVEL_DESTINATION "BB_travel_destination"

///song instrument blackboard, set by instrument subtrees
#define BB_SONG_INSTRUMENT "BB_SONG_INSTRUMENT"
///song lines blackboard, set by default on controllers
#define BB_SONG_LINES "song_lines"
///mob doesn't use hand code so we're assuming its instrument is up its ass
#define BB_INSTRUMENT_UP_ASS "Has its instrument up its ass"

///bane ai used by example script
#define BB_BANE_BATMAN "BB_bane_batman"
//yep that's it

/// Are we a panicking goose?
#define BB_GOOSE_PANICKED "BB_goose_panicked"
/// Are we a panicking goose?
#define BB_GOOSE_VOMIT_CHANCE "BB_goose_vomit_chance"

/// Set TRUE to suppress a mob's idle wandering (e.g. while under external/deadchat control).
#define BB_DISABLE_IDLE "BB_disable_idle"

/// Set TRUE on a mob's controller by /datum/component/tameable once it has been tamed.
#define BB_TAMED "BB_tamed"

//Hunting BB keys
///key that holds our current hunting target
#define BB_CURRENT_HUNTING_TARGET "BB_current_hunting_target"
///key that holds our less priority hunting target
#define BB_LOW_PRIORITY_HUNTING_TARGET "BB_low_priority_hunting_target"
///key that holds the cooldown for our hunting subtree
#define BB_HUNTING_COOLDOWN(type) "BB_HUNTING_COOLDOWN_[type]"
///cooldown key for the cockroach's ant hunt
#define BB_ROACH_HUNT_COOLDOWN "BB_roach_hunt_cooldown"
///cooldown key for the mouse's cheese hunt
#define BB_MOUSE_CHEESE_HUNT_COOLDOWN "BB_mouse_cheese_hunt_cooldown"
///cooldown key for the mouse's cable hunt
#define BB_MOUSE_CABLE_HUNT_COOLDOWN "BB_mouse_cable_hunt_cooldown"
///Whether we're hungry for a cable
#define BB_MOUSE_WANTS_TO_EAT_CABLE "BB_mouse_wants_to_eat_cable"

///Basic Mob Keys

/// How long to wait before attacking a target in range
#define BB_BASIC_MOB_MELEE_DELAY "BB_basic_melee_delay"
/// Key used to store the time we can actually attack
#define BB_BASIC_MOB_MELEE_COOLDOWN_TIMER "BB_basic_melee_cooldown_timer"

#define BB_TARGETING_STRATEGY "targeting_strategy"
#define BB_TARGET_PRIORITY_STRATEGY "target_priority_strategy"
#define BB_HUNT_TARGETING_STRATEGY "hunt_targeting_strategy"
///some behaviors that check current_target also set this on deep crit mobs
#define BB_BASIC_MOB_EXECUTION_TARGET "BB_basic_execution_target"
/// Target atom written by escape-captivity BT decorators (pawn_buckled_to_obj, pawn_contained_in_obj)
#define BB_BASIC_MOB_ESCAPE_TARGET "BB_basic_mob_escape_target"
///Blackboard key for a whitelist typecache of "things we can target while trying to move"
#define BB_OBSTACLE_TARGETING_WHITELIST "BB_targeting_whitelist"
/// Key for the minimum status at which we want to target mobs (does not need to be specified if STABLE)
#define BB_TARGET_MINIMUM_STAT "BB_target_minimum_stat"
/// If set, unconscious mobs will be treated as hard crit for the purposes of targeting and attacking. (So you can have a mob fooled by someone sleeping)
#define BB_TREAT_UNCONSCIOUS_AS_HARDCRIT "BB_treat_unconscious_as_hardcrit"
/// Flag for whether to target only wounded mobs
#define BB_TARGET_WOUNDED_ONLY "BB_target_wounded_only"
/// What typepath the holding object targeting strategy should look for
#define BB_TARGET_HELD_ITEM "BB_target_held_item"
/// How likely is this mob to move when idle per tick?
#define BB_BASIC_MOB_IDLE_WALK_CHANCE "BB_basic_idle_walk_chance"

/// whether we can have fuck
#define BB_FUCKS "can we fuck?"

/// Minimum range to keep target within
#define BB_RANGED_SKIRMISH_MIN_DISTANCE "BB_ranged_skirmish_min_distance"
/// Maximum range to keep target within
#define BB_RANGED_SKIRMISH_MAX_DISTANCE "BB_ranged_skirmish_max_distance"

/// When shooting enemies, what method do I use to determine if I can shoot them right now?
#define BB_RANGED_CAN_SHOOT_METHOD "BB_ranged_can_shoot_method"
/// Always try to shoot
#define CAN_SHOOT_METHOD_ALWAYSSHOOT 1
/// Use can_see to determine if enemy is currently shootable
#define CAN_SHOOT_METHOD_CANSEE 2
/// Use los_check to determine if enemy is currently shootable
#define CAN_SHOOT_METHOD_LOSCHECK 3
/// Moveflags to use when determining when to shoot via can_shoot_method = CAN_SHOOT_METHOD_LOSCHECK
#define BB_RANGED_PROJECTILE_MOVE_FLAGS "BB_ranged_projectile_move_flags"

/// Blackboard key storing how long your targeting strategy has held a particular target
#define BB_BASIC_MOB_HAS_TARGET_TIME "BB_basic_mob_has_target_time"

///Targeting keys for something to run away from, if you need to store this separately from current target
#define BB_BASIC_MOB_FLEE_TARGET "BB_basic_flee_target"
#define BB_BASIC_MOB_FLEE_TARGET_HIDING_LOCATION "BB_basic_flee_target_hiding_location"
#define BB_FLEE_TARGETING_STRATEGY "flee_targeting_strategy"
#define BB_BASIC_MOB_FLEE_DISTANCE "BB_basic_flee_distance"
#define DEFAULT_BASIC_FLEE_DISTANCE 9
/// Computed flee destination turf set by find_flee_location and consumed by move_to_target
#define BB_FLEE_LOCATION "BB_flee_location"

/// Generic key for a non-specific targeted action
#define BB_TARGETED_ACTION "BB_TARGETED_action"
/// Generic key for a non-specific action
#define BB_GENERIC_ACTION "BB_generic_action"

/// Generic key for a shapeshifting action
#define BB_SHAPESHIFT_ACTION "BB_shapeshift_action"

///How long have we spent with no target?
#define BB_TARGETLESS_TIME "BB_targetless_time"

///Tipped blackboards
///Bool that means a basic mob will start reacting to being tipped in its planning
#define BB_BASIC_MOB_TIP_REACTING "BB_basic_tip_reacting"
///the motherfucker who tipped us
#define BB_BASIC_MOB_TIPPER "BB_basic_tip_tipper"

/// Is there something that scared us into being stationary? If so, hold the reference here
#define BB_STATIONARY_CAUSE "BB_thing_that_made_us_stationary"
///How long should we remain stationary for?
#define BB_STATIONARY_SECONDS "BB_stationary_time_in_seconds"
///Should we move towards the target that triggered us to be stationary?
#define BB_STATIONARY_MOVE_TO_TARGET "BB_stationary_move_to_target"
/// What targets will trigger us to be stationary? Must be a list.
#define BB_STATIONARY_TARGETS "BB_stationary_targets"
/// How often can we get spooked by a target?
#define BB_STATIONARY_COOLDOWN "BB_stationary_cooldown"

/// Assoc list of mobs who have damaged us -> Moment at which they damaged us
#define BB_BASIC_MOB_RETALIATE_LIST "BB_basic_mob_shitlist"

/// Chance to randomly acquire a new target
#define BB_RANDOM_AGGRO_CHANCE "BB_random_aggro_chance"
/// Chance to randomly drop all of our targets
#define BB_RANDOM_DEAGGRO_CHANCE "BB_random_deaggro_chance"

/// Flag to set on if you want your mob to STOP running away
#define BB_BASIC_MOB_STOP_FLEEING "BB_basic_stop_fleeing"

///list of foods this mob likes
#define BB_BASIC_FOODS "BB_basic_foods"

///key holding any food we've found
#define BB_TARGET_FOOD "BB_TARGET_FOOD"

///key holding emotes we play after eating
#define BB_EAT_EMOTES "BB_eat_emotes"

///key holding the next time we eat
#define BB_NEXT_FOOD_EAT "BB_next_food_eat"

///key holding our eating cooldown
#define BB_EAT_FOOD_COOLDOWN "BB_eat_food_cooldown"

/// Blackboard key for a held item
#define BB_SIMPLE_CARRY_ITEM "BB_SIMPLE_CARRY_ITEM"

///key holding a range to look for stuff in
#define BB_SEARCH_RANGE "BB_search_range"

///Mob the MOD is trying to attach to
#define BB_MOD_TARGET "BB_mod_target"
///The module the AI was created from
#define BB_MOD_MODULE "BB_mod_module"

///Only target mobs with these traits
#define BB_TARGET_ONLY_WITH_TRAITS "BB_target_only_with_traits"

///should we skip the faction check for the targeting strategy?
#define BB_ALWAYS_IGNORE_FACTION "BB_always_ignore_factions"
///are we in some kind of temporary state of ignoring factions when targeting? can result in volatile results if multiple behaviours touch this
#define BB_TEMPORARILY_IGNORE_FACTION "BB_temporarily_ignore_factions"

///A list of what can the mob speak randomly
#define BB_BASIC_MOB_SPEAK_LINES "BB_speech_lines"
#define BB_EMOTE_SAY "emote_say"
#define BB_EMOTE_HEAR "emote_hear"
#define BB_EMOTE_SEE "emote_see"
#define BB_EMOTE_SOUND "emote_sound"
#define BB_SPEAK_CHANCE "emote_chance"

/// A target that has called this mob for reinforcements
#define BB_BASIC_MOB_REINFORCEMENT_TARGET "BB_basic_mob_reinforcement_target"
/// The next time at which this mob can call for reinforcements
#define BB_BASIC_MOB_REINFORCEMENTS_COOLDOWN "BB_basic_mob_reinforcements_cooldown"
/// Soft-reinforcements requests which will cause the mob to prioritize the attacker
#define BB_MINING_MOB_REINFORCEMENTS_REQUESTS "BB_mining_mob_reinforcements_requests"

/// the direction we started when executing stare at things
#define BB_STARTING_DIRECTION "BB_startdir"

///Text we display when we befriend someone
#define BB_FRIENDLY_MESSAGE "friendly_message"

//fishing!

///our fishing target
#define BB_FISHING_TARGET "BB_fishing_target"

///key holding the list of things we are able to fish from
#define BB_FISHABLE_LIST "BB_fishable_list"

///key holding our cooldown between fishing attempts
#define BB_FISHING_COOLDOWN "BB_fishing_cooldown"

///key that holds the next time we will start fishing
#define BB_FISHING_TIMER "BB_fishing_timer"

///key that holds the next time we will start drilling ice
#define BB_ICE_DRILLING_TIMER "BB_ice_drilling_timer"

///are we ONLY allowed to fish when we're hungry?
#define BB_ONLY_FISH_WHILE_HUNGRY "BB_only_fish_while_hungry"

///drillable ice we can make holes in
#define BB_DRILLABLE_ICE "BB_drillable_ice"


//emotions we displays depending on our happiness
///emotions we display when happy
#define BB_HAPPY_EMOTIONS "happy_emotions"
///emotions we display when neutral
#define BB_MODERATE_EMOTIONS "moderate_emotions"
///emotions we display when depressed
#define BB_SAD_EMOTIONS "sad_emotions"

// Keys used by one and only one behavior
// Used to hold state without making bigass lists
/// For /datum/ai_behavior/update_targets, what if any field are we using currently
#define BB_FIND_TARGETS_FIELD(type) "bb_find_targets_field_[type]"

///Currently enraged
#define BB_BASIC_MOB_ENRAGE "BB_enraged"
///Previous melee cooldown
#define BB_BASIC_MOB_PREVIOUS_MELEE_COOLDOWN "BB_previous_melee_cooldown"
