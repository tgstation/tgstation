#ifdef REFERENCE_TRACKING
/// Path to the native datum refscanner library. null until we've tried loading it, FALSE if it isn't available.
GLOBAL_VAR(native_refscanner)
GLOBAL_PROTECT(native_refscanner)

/// Loads the native refscanner from https://github.com/auxtools/byond-runtime the first time it's called.
/// Returns the library path, or FALSE if it isn't there and the DM reference search should be used instead.
/proc/native_refscanner()
	if(!isnull(GLOB.native_refscanner))
		return GLOB.native_refscanner
	var/path
	try
		path = world.system_type == MS_WINDOWS ? "datum_refscanner.dll" : __detect_auxtools("datum_refscanner")
		var/init_error = call_ext(path, "refscanner_init")()
		if(init_error)
			CRASH(init_error)
	catch(var/exception/load_error)
		log_reftracker("Couldn't load the native refscanner, using the DM one: [load_error]")
		GLOB.native_refscanner = FALSE
		return FALSE
	GLOB.native_refscanner = path

	var/list/coverage = json_decode(call_ext(path, "refscanner_get_coverage")())
	if(!coverage["complete"])
		log_reftracker("Native refscanner has partial coverage on build [coverage["build"]], not scanned: [jointext(coverage["unavailable"], ", ")]")

	// vis_locs is a backlink, it doesn't hold a reference
	var/ignore_error = call_ext(path, "refscanner_set_ignore")(jointext(list("/obj.vis_locs", "/mob.vis_locs"), "\n"))
	if(ignore_error)
		log_reftracker("Native refscanner ignore rules were rejected: [ignore_error]")
	return path

/// Looks for references to us with the native refscanner. Returns FALSE if the scan couldn't run.
/datum/proc/_native_search_references()
	var/path = GLOB.native_refscanner
	log_reftracker("Beginning native search for references to a [type].")
	call_ext(path, "refscanner_clear")()
	var/scan_error = call_ext(path, "refscanner_scan_now")(text_ref(src))
	if(scan_error)
		log_reftracker("Native refscanner failed on a [type], using the DM one: [scan_error]")
		return FALSE

	// reading the findings empties the hidden count, so this has to go first
	var/hidden = text2num(call_ext(path, "refscanner_get_hidden_count")())
	if(hidden)
		log_reftracker("[hidden] row(s) hidden by the native refscanner ignore rules")
	var/list/findings = json_decode(call_ext(path, "refscanner_get_findings_json")() || "\[\]")
	if(!length(findings))
		log_reftracker("Native refscanner found no references to a [type] [text_ref(src)].")
	for(var/list/entry in findings)
		log_reftracker("Found [type] [text_ref(src)] in [_refscanner_fmt_entry(entry)]")
	log_reftracker("Completed native search for references to a [type].")
	return TRUE

/proc/_refscanner_fmt_entry(list/entry)
	var/kind = entry["holder_kind"]
	switch(kind)
		if("list")
			return "list #[entry["list_id"]] \[index [entry["index"]]\] (len=[entry["length"]], refs=[entry["ref_count"]])"

		if("list_assoc_value")
			return "list #[entry["list_id"]] (assoc value) (len=[entry["length"]], refs=[entry["ref_count"]])"

		if("list_key")
			var/folded = entry["folded_vector_rows"]
			var/extra = folded > 1 ? " in [folded] element slots" : ""
			return "list #[entry["list_id"]] \[key[extra]\] (len=[entry["length"]], refs=[entry["ref_count"]])"

		if("alist_value")
			return "alist #[entry["alist_id"]] (value) (len=[entry["length"]], refs=[entry["ref_count"]])"

		if("alist_key")
			return "alist #[entry["alist_id"]] \[key\] (len=[entry["length"]], refs=[entry["ref_count"]])"

		if("list_owner")
			var/owner_desc
			var/owner_kind = entry["owner_kind"]
			if(owner_kind == "list" || owner_kind == "alist")
				if(entry["slot"] == "assoc_value")
					var/key_part = entry["key"] ? " key \"[entry["key"]]\"" : ""
					owner_desc = "[owner_kind] #[entry["holder_id"]] \[assoc value[key_part]\]"
				else if(entry["slot"] == "key")
					owner_desc = "alist #[entry["holder_id"]] \[key\]"
				else
					owner_desc = "list #[entry["holder_id"]] \[index [entry["index"]]\]"
			else
				owner_desc = _refscanner_fmt_holder(owner_kind, entry["holder_id"], entry["typepath"], entry["var_name"])
			return "[owner_desc] -> [_refscanner_fmt_held(entry)]"

		if("suspended_proc", "suspended_proc_list_owner")
			var/proc_name = entry["proc_name"] || "?proc"
			var/loc = entry["filename"] ? "[entry["filename"]]:[entry["line"]]" : "?"
			var/slot = isnull(entry["index"]) ? ".[entry["field"]]" : "[entry["field"]]#[entry["index"]]"
			if(kind == "suspended_proc")
				return "sleeping proc [proc_name] [slot] @ [loc]"
			return "sleeping proc [proc_name] [slot] @ [loc] -> [_refscanner_fmt_held(entry)]"

		else
			return _refscanner_fmt_holder(kind, entry["holder_id"], entry["typepath"], entry["var_name"])

// list and alist ids are numbered separately, so list #7 and alist #7 are different containers
/proc/_refscanner_fmt_held(list/entry)
	if(!isnull(entry["alist_id"]))
		return "alist #[entry["alist_id"]]"
	return "list #[entry["list_id"]]"

/proc/_refscanner_fmt_holder(kind, holder_id, typepath, var_name)
	var/static/list/prefixes = list(
		"atom_a" = "obj",
		"atom_b" = "mob",
		"global_var" = "global",
	)
	var/label = "[prefixes[kind] || kind] #[holder_id]"
	if(typepath)
		label += " ([typepath])"
	if(var_name)
		label += ".[var_name]"
	return label
#endif
