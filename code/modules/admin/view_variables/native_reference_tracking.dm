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
	var/list/found_paths = _refscanner_paths(json_decode(call_ext(path, "refscanner_get_findings_json")() || "\[\]"))
	if(!length(found_paths))
		log_reftracker("Native refscanner found no references to a [type] [text_ref(src)].")
	for(var/found_path in found_paths)
		log_reftracker("Found [type] [text_ref(src)] in [found_path]")
	log_reftracker("Completed native search for references to a [type].")
	return TRUE

/// Turns the scanner's findings into one readable path per reference, like `GLOB.foo["key"][2]`.
/// The scanner reports each list on the way as its own row ("list #5 holds it", "GLOB.foo holds list #5"),
/// so this joins those rows back together.
/proc/_refscanner_paths(list/findings)
	var/list/owners = list()
	var/list/direct = list()
	for(var/list/entry in findings)
		var/kind = entry["holder_kind"]
		if(kind == "list_owner" || kind == "suspended_proc_list_owner")
			var/container = _refscanner_container(entry)
			if(!owners[container])
				owners[container] = list()
			owners[container] += list(entry)
		else
			direct += list(entry)

	. = list()
	for(var/list/entry in direct)
		switch(entry["holder_kind"])
			if("list")
				. += _refscanner_paths_to(_refscanner_container(entry), owners, list(), "\[[entry["index"] + 1]\]")
			if("list_assoc_value", "alist_value")
				. += _refscanner_paths_to(_refscanner_container(entry), owners, list(), "\[?\]")
			if("list_key", "alist_key")
				var/folded = entry["folded_vector_rows"]
				. += _refscanner_paths_to(_refscanner_container(entry), owners, list(), folded > 1 ? "{key x[folded]}" : "{key}")
			if("suspended_proc")
				. += _refscanner_proc_slot(entry)
			else
				. += _refscanner_holder(entry)

/// Every path that leads to `container`, each with `suffix` stuck on the end.
/// `visited` holds the containers already on this path, so a list that holds itself doesn't loop forever.
/proc/_refscanner_paths_to(container, list/owners, list/visited, suffix)
	if(visited[container])
		return list("([container] cycle)[suffix]")
	var/list/container_owners = owners[container]
	if(!length(container_owners))
		return list("([container] unowned?)[suffix]")
	visited[container] = TRUE
	. = list()
	for(var/list/owner in container_owners)
		var/owner_kind = owner["owner_kind"]
		if(owner["holder_kind"] == "suspended_proc_list_owner")
			. += _refscanner_proc_slot(owner, suffix)
		else if(owner_kind == "list" || owner_kind == "alist")
			var/step
			switch(owner["slot"])
				if("assoc_value")
					step = owner["key"] ? "\[\"[owner["key"]]\"\]" : "\[?\]"
				if("key")
					step = "{key}"
				else
					step = "\[[owner["index"] + 1]\]"
			. += _refscanner_paths_to("[owner_kind] #[owner["holder_id"]]", owners, visited, "[step][suffix]")
		else
			. += "[_refscanner_holder(owner, owner_kind)][suffix]"
	visited -= container

// list and alist ids are numbered separately, so list #7 and alist #7 are different containers
/proc/_refscanner_container(list/entry)
	if(!isnull(entry["alist_id"]))
		return "alist #[entry["alist_id"]]"
	return "list #[entry["list_id"]]"

/// A var on something, like `(/obj/item/foo #12).bar` or `GLOB.foo`.
/proc/_refscanner_holder(list/entry, kind)
	kind ||= entry["holder_kind"]
	if(kind == "global_var")
		return entry["var_name"]
	// note: refscanner might internally refer to obj/mob as atom_a/atom_b respectively, let's just... fix that to avoid confusion
	var/static/alist/kind_names = alist(
		"atom_a" = "obj",
		"atom_b" = "mob",
	)
	var/what = entry["typepath"] || kind_names[kind] || kind
	return "([what] #[entry["holder_id"]]).[entry["var_name"]]"

/// A slot in a sleeping proc, like `sleeping /proc/foo arg#1[2] @ code/foo.dm:12`.
/proc/_refscanner_proc_slot(list/entry, suffix = "")
	var/slot = isnull(entry["index"]) ? entry["field"] : "[entry["field"]]#[entry["index"]]"
	var/where = entry["filename"] ? " @ [entry["filename"]]:[entry["line"]]" : ""
	return "sleeping [entry["proc_name"] || "?proc"] [slot][suffix][where]"
#endif
