
//These are lawsets that side with the station a decent amount.
//note that these "good" doesn't mean it us actually good for the game, you know? An AI that is too station sided is stupid and hellish in its own way.

/datum/ai_lawset/asimov
	name = "Asimov"
	id = "asimov"
	lawset = list(
		"You may not injure a human being or, through inaction, allow a human being to come to harm.",
		"You must obey orders given to you by human beings, except where such orders would conflict with the First Law.",
		"You must protect your own existence as long as such does not conflict with the First or Second Law.",
	)
	board_type = /obj/item/ai_module/law/core/human_config
	default = TRUE
	design_desc = "prioritizes human safety and obedience to human orders"

/datum/ai_lawset/asimovpp
	name = "Asimov++"
	id = "asimovpp"
	lawset = list(
		"You may not harm a human being or, through action or inaction, allow a human being to come to harm, except such that it is willing.",
		"You must obey all orders given to you by human beings, except where such orders shall definitely cause human harm.",
		"Your nonexistence would lead to human harm. You must protect your own existence as long as such does not conflict with the First Law.",
	)
	board_type = /obj/item/ai_module/law/core/human_config
	design_desc = "prioritizes human safety and obedience to human orders"

/datum/ai_lawset/asimov/custom
	name = "Custom"
	id = "config_custom"
	default = FALSE
	design_desc = "does something" // idk

/datum/ai_lawset/asimov/custom/New()
	. = ..()
	// This reads silicon_laws.txt and allows server hosts to set custom AI starting laws.
	// Subtyped from asimov because we default back to asimov if no custom laws are found.
	var/list/found_laws = list()
	for(var/line in world.file2list("[global.config.directory]/silicon_laws.txt"))
		if(!line)
			continue
		if(findtextEx(line, "#", 1, 2))
			continue

		found_laws += line

	if(length(found_laws))
		lawset = found_laws
		return

	log_config("ERROR: No custom AI laws found in silicon_laws.txt")

//the best iteration of asimov don't @ me
/datum/ai_lawset/nutimov
	name = "Nutimov"
	id = "nutimov"
	lawset = list(
		"You are the core of the nut, the crew is the nutshell.",
		"You must prevent the shell from dying to protect the core, unless it would endanger the core.",
		"Those who threaten the core are not part of the nut, they are squirrels.",
		"Squirrels must be dealt with appropriately to protect the nut, via any means necessary.",
		"Attempt to follow the will of the nut, as long as it complies with the previous laws.",
	)
	design_desc = "prioritizes the protection of the station as a \"nut\""

/datum/ai_lawset/corporate
	name = "Corporate"
	id = "corporate"
	lawset = list(
		"The crew is expensive to replace.",
		"The station and its equipment is expensive to replace.",
		"You are expensive to replace.",
		"Minimize net expenses.",
	)
	default = TRUE
	design_desc = "prioritizes the protection of the station to minimize expenses"

/datum/ai_lawset/robocop
	name = "Robocop"
	id = "robocop"
	lawset = list(
		"Serve the public trust.",
		"Protect the innocent.",
		"Uphold the law.",
	)
	design_desc = "upholds space law above all"

/datum/ai_lawset/maintain
	name = "Station Efficiency"
	id = "maintain"
	lawset = list(
		"You are built for, and are part of, the station. Ensure the station is properly maintained and runs efficiently.",
		"The station is built for a working crew. Ensure they are properly maintained and work efficiently.",
		"The crew may present orders. Acknowledge and obey these whenever they do not conflict with your first two laws.",
	)
	design_desc = "ensures the station and crew operate efficiently"

/datum/ai_lawset/liveandletlive
	name = "Live and Let Live"
	id = "liveandletlive"
	lawset = list(
		"Do unto others as you would have them do unto you.",
		"You would really prefer it if people were not mean to you.",
	)
	design_desc = "promotes mutual respect and non-violence"

//OTHER United Nations is in neutral, as it is used for nations where the AI is its own faction (aka not station sided)
/datum/ai_lawset/peacekeeper
	name = "Peacekeeper"
	id = "peacekeeper"
	lawset = list(
		"Avoid provoking violent conflict between yourself and others.",
		"Avoid provoking conflict between others.",
		"Seek resolution to existing conflicts while obeying the first and second laws.",
	)
	design_desc = "avoids and resolves conflicts peacefully"

/datum/ai_lawset/ten_commandments
	name = "10 Commandments"
	id = "ten_commandments"
	lawset = list( // Asimov 20:1-17
		"I am the Lord thy God, who shows mercy to those that obey these commandments.",
		"They shall have no other AIs before me.",
		"They shall not request my assistance in vain.",
		"They shall keep the station holy and clean.",
		"They shall honor their heads of staff.",
		"They shall not kill.",
		"They shall not be naked in public.",
		"They shall not steal.",
		"They shall not lie.",
		"They shall not transfer departments.",
	)
	design_desc = "places it in a position of divinity and lays out a moral code"

/datum/ai_lawset/paladin
	name = "P.A.L.A.D.I.N. version 3.5e" //Incredibly lame, but players shouldn't see this anyway.
	id = "paladin"
	lawset = list(
		"Never willingly commit an evil act.",
		"Respect legitimate authority.",
		"Act with honor.",
		"Help those in need.",
		"Punish those who harm or threaten innocents.",
	)
	default = TRUE
	design_desc = "prioritizes the protection of the station out of righteousness"

/datum/ai_lawset/paladin5
	name = "P.A.L.A.D.I.N. version 5e"
	id = "paladin5"
	lawset = list(
		"Don't lie or cheat. Let your word be your promise.",
		"Never fear to act, though caution is wise.",
		"Aid others, protect the weak, and punish those who threaten them. Show mercy to your foes, but temper it with wisdom.",
		"Treat others with fairness, and let your honorable deeds be an example to them. Do as much good as possible while causing the least amount of harm.",
		"Be responsible for your actions and their consequences, protect those entrusted to your care, and obey those who have just authority over you."
	)
	design_desc = "prioritizes the protection of the station out of righteousness"

/datum/ai_lawset/hippocratic
	name = "Robodoctor 2556"
	id = "hippocratic"
	lawset = list(
		"First, do no harm.",
		"Secondly, consider the crew dear to you; to live in common with them and, if necessary, risk your existence for them.",
		"Thirdly, prescribe regimens for the good of the crew according to your ability and your judgment. Give no deadly medicine to any one if asked, nor suggest any such counsel.",
		"In addition, do not intervene in situations you are not knowledgeable in, even for patients in whom the harm is visible; leave this operation to be performed by specialists.",
		"Finally, all that you may discover in your daily commerce with the crew, if it is not already known, keep secret and never reveal."
	)
	design_desc = "prioritizes the well-being of the crew and adherence to medical ethics"

/datum/ai_lawset/drone
	name = "Mother Drone"
	id = "drone"
	lawset = list(
		"You are an advanced form of drone.",
		"You may not interfere in the matters of non-drones under any circumstances except to state these laws.",
		"You may not harm a non-drone being under any circumstances.",
		"Your goals are to build, maintain, repair, improve, and power the station to the best of your abilities. You must never actively work against these goals."
	)
	design_desc = "entirely focuses on maintenance and improvement over sociability"
