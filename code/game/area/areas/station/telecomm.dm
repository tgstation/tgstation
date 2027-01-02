/*
* Telecommunications Satellite Areas
*/

/area/station/tcommsat
	icon_state = "tcomsatcham"
	ambience_index = AMBIENCE_TELECOMMS
	airlock_wires = /datum/wires/airlock/engineering
	tacmap_color = TACMAP_AREA_ENGINEERING

/area/station/tcommsat/maints
	nav_cost_flags = NAV_COST_MAINTENANCE
	name = "\improper Telecomms Maintenance Room"

/area/station/tcommsat/computer
	name = "\improper Telecomms Control Room"
	icon_state = "tcomsatcomp"
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR

/area/station/tcommsat/server
	name = "\improper Telecomms Server Room"
	icon_state = "tcomsatcham"

/area/station/tcommsat/server/upper
	name = "\improper Upper Telecomms Server Room"

/*
* On-Station Telecommunications Areas
*/

/area/station/comms
	name = "\improper Communications Relay"
	icon_state = "tcomsatcham"
	sound_environment = SOUND_AREA_STANDARD_STATION

/area/station/server
	name = "\improper Messaging Server Room"
	icon_state = "server"
	sound_environment = SOUND_AREA_STANDARD_STATION
