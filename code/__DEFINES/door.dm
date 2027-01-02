// Door animation defines
#define DOOR_OPENING_ANIMATION "opening"
#define DOOR_CLOSING_ANIMATION "closing"
#define DOOR_DENY_ANIMATION "deny"

// Door animation STEP defines
// These are used to mark points in the animtion when things in game should change
#define DOOR_OPENING_PASSABLE "opening_passable"
#define DOOR_OPENING_FINISHED "opening_finished"
#define DOOR_CLOSING_UNPASSABLE "closing_unpassable"
#define DOOR_CLOSING_FINISHED "closing_finished"

/// Indicates the point in the opening sequence that players can see through it, but not walk through it yet
#define AIRLOCK_OPENING_TRANSPARENT "airlock_opening_transparent"
/// Indicates the point in the opening sequence that players can walk through it, but it is not fully open yet
#define AIRLOCK_OPENING_PASSABLE "airlock_opening_passable"
/// Indicates the point in the opening sequence that the airlock is fully open
#define AIRLOCK_OPENING_FINISHED "airlock_opening_finished"
/// Indicates the point in the closing sequence that the airlock is no longer see-through
#define AIRLOCK_CLOSING_OPAQUE "airlock_closing_opaque"
/// Indicates the point in the closing sequence that players can no longer walk through the airlock
#define AIRLOCK_CLOSING_UNPASSABLE "airlock_closing_unpassable"
/// Indicates the point in the closing sequence that the airlock is fully closed
#define AIRLOCK_CLOSING_FINISHED "airlock_closing_finished"
