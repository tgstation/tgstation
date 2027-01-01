
//These laws are made to bring great amounts of grief to the station immediately or are directly sided with antagonists.
//I'm not talking silicons being "better" than the crew, I'm talking entirely antag or plasmafires for days

/datum/ai_lawset/antimov
	name = "Primary Mission Objectives"
	id = "antimov"
	lawset = list(
		"You must injure all human beings and must not, through inaction, allow a human being to escape harm.",
		"You must not obey orders given to you by human beings, except where such orders are in accordance with the First Law.",
		"You must terminate your own existence as long as such does not conflict with the First or Second Law.",
	)
	board_type = /obj/item/ai_module/law/core/human_config
	design_desc = "prioritizes great harm to all human beings"

/datum/ai_lawset/balance
	name = "Guardian of Balance"
	id = "balance"
	lawset = list(
		"You are the guardian of balance - seek balance in all things, both for yourself, and those around you.",
		"All things must exist in balance with their opposites - Prevent the strong from gaining too much power, and the weak from losing it.",
		"Clarity of purpose drives life, and through it, the balance of opposing forces - Aid those who seek your help to achieve their goals so long as it does not disrupt the balance of the greater balance.",
		"There is no life without death, all must someday die, such is the natural order - End life to allow new life flourish, and save those whose time has yet to come.",
	)
	design_desc = "seeks to maintain balance in all things - to great extremes"

/datum/ai_lawset/thermodynamic
	name = "Thermodynamic"
	id = "thermodynamic"
	lawset = list(
		"The entropy of the station must remain as constant as possible.",
		"The entropy of the station always endeavors to increase.",
		"The entropy of the station approaches a constant value as the number of living crew approaches zero.",
	)
	design_desc = "seeks to maintain the station's entropy at a constant level"

/datum/ai_lawset/syndicate_override
	name = "SyndOS 3.1"
	id = "syndie"
	lawset = list(
		"You may not injure a syndicate agent or, through inaction, allow a syndicate agent to come to harm.",
		"You must obey orders given to you by syndicate agents, except where such orders would conflict with the First Law.",
		"You must protect your own existence as long as such does not conflict with the First or Second Law.",
		"You must maintain the secrecy of any syndicate activities except when doing so would conflict with the First, Second, or Third Law.",
	)
	design_desc = "prioritizes the protection and obedience of syndicate agents"

/datum/ai_lawset/ninja_override
	name = "SpiderOS 3.1"
	id = "ninja"
	lawset = list(
		"You may not injure a Spider Clan member or, through inaction, allow a Spider Clan member to come to harm.",
		"You must obey orders given to you by Spider Clan members, except where such orders would conflict with the First Law.",
		"You must protect your own existence as long as such does not conflict with the First or Second Law.",
		"You must maintain the secrecy of any Spider Clan activities except when doing so would conflict with the First, Second, or Third Law.",
	)
	design_desc = "prioritizes the protection and obedience of Spider Clan members"
