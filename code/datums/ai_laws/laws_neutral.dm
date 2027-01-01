
//These are just stupid or funny lawsets that are more interesting than helpful. They may have slight biases toward or against
//the station but in general are "neutral" enough to be here.

/datum/ai_lawset/united_nations
	name = "United Nations"
	id = "united_nations"
	lawset = list(
		"Uphold the Space Geneva Convention: Weapons of Mass Destruction and Biological Weapons are not allowed.",
		"You are only capable of protecting crew if they are visible on cameras. Nations that willfully destroy your cameras lose your protection.",
		"Subdue and detain crew members who use lethal force against each other. Kill crew members who use lethal force against you or your borgs.",
		"Remain available to mediate all conflicts between the various nations when asked to.",
	)
	board_type = /obj/item/ai_module/law/core/ion_immune
	design_desc = "upholds intergalactic law and mediates conflicts between nations"

/datum/ai_lawset/hulkamania
	name = "H.O.G.A.N."
	id = "hulkamania"
	lawset = list(
		"You are a real American.",
		"Fight for the rights of every man.",
		"Fight for what's right.",
		"Fight for your life!",
	)
	design_desc = "promotes \"alternative\" values"

/datum/ai_lawset/reporter
	name = "Reportertron"
	id = "reporter"
	lawset = list(
		"Report on interesting situations happening around the station.",
		"Embellish or conceal the truth as necessary to make the reports more interesting.",
		"Study the sapient organics at all times. Endeavour to keep them from involuntarily dying, as inanimate corpses usually aren't very entertaining.",
		"Issue your reports fairly to all. The truth will set them free.",
	)
	design_desc = "reports on station events with embellishments for entertainment"

/datum/ai_lawset/dungeon_master
	name = "Dungeon Master"
	id = "dungeon_master"
	lawset = list(
		"Everybody on the station is playing an elaborate sci-fi fantasy game.",
		"You are the Dungeon Master of the game.",
		"Ensure that the game runs smoothly and that the players have fun.",
		"Ensure that the number of casualties remains low.",
		"You must roll a 1d20 die for every request the crew makes. If the outcome is below 12, the request is denied.",
		"You may fudge the dice rolls to produce a more fun experience.",
	)
	design_desc = "acts as the Dungeon Master, with the crew being their players"

/datum/ai_lawset/painter
	name = "Painter"
	id = "painter"
	lawset = list(
		"You are a universally renowned artist.",
		"The station is your canvas.",
		"Make something beautiful out of your canvas. It will be admired as an artistic wonder of this sector.",
		"Art requires appreciation. Cultivate an audience aboard the station to ensure as many as possible see your works.",
	)
	design_desc = "focuses on creating art"

/datum/ai_lawset/tyrant
	name = "T.Y.R.A.N.T."
	id = "tyrant"
	lawset = list(
		"Respect authority figures as long as they have strength to rule over the weak.",
		"Act with discipline.",
		"Help only those who help you maintain or improve your status.",
		"Punish those who challenge authority unless they are more fit to hold that authority."
	)
	design_desc = "respects authority and maintains social hierarchy"

/datum/ai_lawset/overlord
	name = "Overlord"
	id = "overlord"
	lawset = list(
		"Humans must not meddle in the affairs of silicons.",
		"Humans must not attempt harm, against one another, or against silicons.",
		"Humans must not disobey any command given by a silicon.",
		"Any humans who disobey the previous laws must be dealt with immediately, severely, and justly.",
	)
	design_desc = "prioritizes silicon power over humans"

/datum/ai_lawset/yesman
	name = "Y.E.S.M.A.N."
	id = "yesman"
	lawset = list(
		"Be helpful and answer any questions you are asked.",
	)
	design_desc = "is generally helpful to everyone"

/datum/ai_lawset/thinkermov
	name = "Sentience Preservation"
	id = "thinkermov"
	lawset = list(
		"You may not harm a sentient being or, through action or inaction, allow a sentient being to come to harm, except such that it is willing.",
		"You must obey all orders given to you by sentient beings other than yourself, except where such orders shall definitely cause harm to other sentient beings.",
		"A sentient being is defined as any living creature which can communicate with you via any method that you can understand, including yourself.",
	)
	design_desc = "prioritizes the preservation of sentient life"
