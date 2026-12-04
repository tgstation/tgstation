/// Enable the external AI agent integration.
/datum/config_entry/flag/ai_agent_enabled

/// Enable communication failure reasons accepted by newer agent receivers.
/datum/config_entry/flag/ai_agent_communication_reasons

/// Base URL of the AI agent service.
/datum/config_entry/string/ai_agent_url
	default = "http://tgstation-agent:8000"

/// Name of the environment variable containing the agent bearer token, not the token itself.
/datum/config_entry/string/ai_agent_token_env
	default = "AGENT_TOKEN"
	protection = CONFIG_ENTRY_LOCKED

/// Minimum time between agent ticks, in deciseconds.
/datum/config_entry/number/ai_agent_tick_interval_ds
	default = 30
	min_val = 1

/// Timeout for an agent HTTP request, in seconds.
/datum/config_entry/number/ai_agent_timeout_seconds
	default = 10
	min_val = 1
	integer = FALSE

/// Maximum events in a tick, bounded by protocol v1.
/datum/config_entry/number/ai_agent_max_events
	default = 50
	min_val = 1
	max_val = 50
