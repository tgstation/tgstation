/mob/living/silicon/ai/examine(mob/user)
	. = list()
	if(stat == DEAD)
		. += span_warning("[p_They()] appear[p_s()] to be non functional.")
	. += span_notice("[p_Their()] floor <b>bolts</b> are [is_anchored ? "tightened" : "loose"].")
	if(is_anchored)
		if(!opened)
			if(!emagged)
				. += span_notice("[p_Their()] access panel is [stat == DEAD ? "damaged" : "closed and locked"], but could be <b>pried</b> open.")
			else
				. += span_warning("[p_Their()] access panel lock is sparking, the cover can be <b>pried</b> open.")
		else
			. += span_notice("[p_Their()] neural network connection could be <b>cut</b>, the access panel cover can be <b>pried</b> back into place.")
	if(stat != DEAD)
		if (get_brute_loss())
			if (get_brute_loss() < 30)
				. += span_warning("[p_They()] look[p_s()] slightly dented.")
			else
				. += span_warning("<B>[p_They()] look[p_s()] severely dented!</B>")
		if (get_fire_loss())
			if (get_fire_loss() < 30)
				. += span_warning("[p_They()] look[p_s()] slightly charred.")
			else
				. += span_warning("<B>[p_Their()] casing is melted and heat-warped!</B>")
		if(deployed_shell)
			. += "The wireless networking light is blinking."
		else if (!shunted && !client)
			if(is_agent_controlled)
				// Ownership does not establish service or model readiness.
				. += "This AI is controlled by an external AI agent."
			else
				. += "[src]Core.exe has stopped responding! NTOS is searching for a solution to the problem..."

	. += ..()
