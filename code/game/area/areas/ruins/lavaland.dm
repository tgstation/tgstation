//Lavaland Ruins
//NOTICE: /unpowered means you never get power. Thanks Fikou

/area/ruin/powered/beach

/area/ruin/lavaland_phone_booth
	name = "\improper Phone Booth"
	icon_state = "lavaland_phone_booth"
	sound_environment = SOUND_AREA_SMALL_ENCLOSED
	mood_bonus = 5
	mood_message = "This reinforced booth is a small hold against the ash."
	ambience_index = AMBIENCE_PHONE_BOOTH

/area/ruin/powered/clownplanet
	name = "\improper Clown Biodome"
	ambientsounds = list('sound/music/lobby_music/clown.ogg')

/area/ruin/unpowered/gaia
	name = "\improper Patch of Eden"

/area/ruin/powered/snow_biodome

/area/ruin/powered/gluttony

/area/ruin/powered/golem_ship
	name = "\improper Free Golem Ship"

/area/ruin/powered/greed

/area/ruin/unpowered/hierophant
	name = "\improper Hierophant's Arena"

/area/ruin/powered/pride

/area/ruin/powered/seedvault

/area/ruin/unpowered/elephant_graveyard
	name = "\improper Elephant Graveyard"

/area/ruin/powered/graveyard_shuttle
	name = "\improper Elephant Graveyard"

/area/ruin/syndicate_lava_base
	name = "\improper Secret Base"
	ambience_index = AMBIENCE_DANGER
	ambient_buzz = 'sound/ambience/lavaland/magma.ogg'
	sound_environment = SOUND_AREA_SMALL_ENCLOSED

/area/ruin/unpowered/cultaltar
	name = "\improper Cult Altar"
	area_flags = CULT_PERMITTED
	area_flags_mapping = NONE
	ambience_index = AMBIENCE_SPOOKY

/area/ruin/thelizardsgas_lavaland
	name = "\improper The Lizard's Gas"
	icon_state = "lizardgas"
	sound_environment = SOUND_ENVIRONMENT_ROOM
	ambient_buzz = 'sound/ambience/lavaland/magma.ogg'

//Syndicate lavaland base

/area/ruin/syndicate_lava_base/engineering
	name = "Syndicate Lavaland Engineering"
	icon_state = "lavaland_syndicate_engineering"
	sound_environment = SOUND_AREA_LARGE_ENCLOSED

/area/ruin/syndicate_lava_base/medbay
	name = "Syndicate Lavaland Medbay"
	icon_state = "lavaland_syndicate_medbay"

/area/ruin/syndicate_lava_base/arrivals
	name = "Syndicate Lavaland Arrivals"
	icon_state = "lavaland_syndicate_arrivals"
	sound_environment = SOUND_AREA_STANDARD_STATION

/area/ruin/syndicate_lava_base/bar
	name = "\improper Syndicate Lavaland Bar"
	icon_state = "lavaland_syndicate_bar"
	sound_environment = SOUND_AREA_SMALL_SOFTFLOOR

/area/ruin/syndicate_lava_base/main
	name = "\improper Syndicate Lavaland Primary Hallway"
	icon_state = "lavaland_syndicate_main"
	sound_environment = SOUND_AREA_STANDARD_STATION

/area/ruin/syndicate_lava_base/cargo
	name = "\improper Syndicate Lavaland Cargo Bay"
	icon_state = "lavaland_syndicate_cargo"
	sound_environment = SOUND_AREA_LARGE_ENCLOSED

/area/ruin/syndicate_lava_base/chemistry
	name = "Syndicate Lavaland Chemistry"
	icon_state = "lavaland_syndicate_chemistry"

/area/ruin/syndicate_lava_base/virology
	name = "Syndicate Lavaland Virology"
	icon_state = "lavaland_syndicate_virology"

/area/ruin/syndicate_lava_base/testlab
	name = "\improper Syndicate Lavaland Experimentation Lab"
	icon_state = "lavaland_syndicate_testlab"

/area/ruin/syndicate_lava_base/dormitories
	name = "\improper Syndicate Lavaland Dormitories"
	icon_state = "lavaland_syndicate_dormitories"
	sound_environment = SOUND_AREA_WOODFLOOR

/area/ruin/syndicate_lava_base/telecomms
	name = "\improper Syndicate Lavaland Telecommunications"
	icon_state = "lavaland_syndicate_telecomms"
	sound_environment = SOUND_AREA_SMALL_SOFTFLOOR

//Xeno Nest

/area/ruin/unpowered/xenonest
	name = "The Hive"
	always_unpowered = TRUE
	power_environ = FALSE
	power_equip = FALSE
	power_light = FALSE
	ambient_buzz = 'sound/ambience/lavaland/magma.ogg'

//ash walker nest
/area/ruin/unpowered/ash_walkers
	ambient_buzz = 'sound/ambience/lavaland/magma.ogg'
/area/ruin/unpowered/ratvar
	outdoors = TRUE
	ambient_buzz = 'sound/ambience/lavaland/magma.ogg'
