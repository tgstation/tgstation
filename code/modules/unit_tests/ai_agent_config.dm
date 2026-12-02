/datum/unit_test/ai_agent_event_limit

/datum/unit_test/ai_agent_event_limit/Run()
	var/datum/config_entry/number/ai_agent_max_events/entry = config.entries_by_type[/datum/config_entry/number/ai_agent_max_events]
	TEST_ASSERT_NOTNULL(entry, "AI agent event limit config should be registered")
	var/original_value = entry.config_entry_value
	var/lower_valid = entry.ValidateAndSet("0")
	var/lower_value = entry.config_entry_value
	var/in_range_valid = entry.ValidateAndSet("49")
	var/in_range_value = entry.config_entry_value
	var/upper_valid = entry.ValidateAndSet("51")
	var/upper_value = entry.config_entry_value
	var/invalid_valid = entry.ValidateAndSet("not a number")
	var/after_invalid = entry.config_entry_value
	entry.config_entry_value = original_value

	TEST_ASSERT(lower_valid && lower_value == 1, "Event limit should clamp to at least one")
	TEST_ASSERT(in_range_valid && in_range_value == 49, "Event limit should retain a valid configured value")
	TEST_ASSERT(upper_valid && upper_value == 50, "Event limit should not exceed the protocol maximum")
	TEST_ASSERT(!invalid_valid && after_invalid == 50, "Invalid event limits should be rejected without changing the value")

/datum/unit_test/ai_agent_tick_interval

/datum/unit_test/ai_agent_tick_interval/Run()
	var/datum/config_entry/number/ai_agent_tick_interval_ds/entry = config.entries_by_type[/datum/config_entry/number/ai_agent_tick_interval_ds]
	TEST_ASSERT_NOTNULL(entry, "AI agent tick interval config should be registered")
	var/original_value = entry.config_entry_value
	var/valid = entry.ValidateAndSet("0")
	var/interval = entry.config_entry_value
	entry.config_entry_value = original_value

	TEST_ASSERT(valid && interval > 0, "AI agent tick interval must remain positive")
