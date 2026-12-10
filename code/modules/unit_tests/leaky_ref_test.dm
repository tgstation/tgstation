GLOBAL_LIST_EMPTY(leaked_refs)
GLOBAL_LIST_EMPTY(leaked_ref_groups)

/obj/effect/stupid_leaky_object

/obj/effect/stupid_leaky_object/Initialize(mapload)
	. = ..()
	GLOB.leaked_refs += src
	GLOB.leaked_ref_groups["group"] = list(list(src))
