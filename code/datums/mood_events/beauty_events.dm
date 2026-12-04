#define SCREENTEXT_ID_ROOM_QUALITY "room quality"

/datum/mood_event/horridroom
	description = "This room looks terrible!"
	mood_change = -5
	screentext_id = SCREENTEXT_ID_ROOM_QUALITY

/datum/mood_event/badroom
	description = "This room looks really bad."
	mood_change = -3
	screentext_id = SCREENTEXT_ID_ROOM_QUALITY

/datum/mood_event/ehroom
	description = "This room looks kinda bad."
	mood_change = -1
	screentext_id = SCREENTEXT_ID_ROOM_QUALITY

/datum/mood_event/decentroom
	description = "This room looks alright."
	mood_change = 1
	screentext_id = SCREENTEXT_ID_ROOM_QUALITY

/datum/mood_event/goodroom
	description = "This room looks really pretty!"
	mood_change = 3
	screentext_id = SCREENTEXT_ID_ROOM_QUALITY

/datum/mood_event/greatroom
	description = "This room is beautiful!"
	mood_change = 5
	screentext_id = SCREENTEXT_ID_ROOM_QUALITY

#undef SCREENTEXT_ID_ROOM_QUALITY
