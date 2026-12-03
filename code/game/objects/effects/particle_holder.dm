///objects can only have one particle on them at a time, so we use these abstract effects to hold and display the effects. You know, so multiple particle effects can exist at once.
///also because some objects do not display particles due to how their visuals are built
/obj/effect/abstract/particle_holder
	name = "particle holder"
	desc = "How are you reading this? Please make a bug report :)"
	appearance_flags = KEEP_APART|KEEP_TOGETHER|TILE_BOUND|PIXEL_SCALE|LONG_GLIDE|RESET_COLOR //movable appearance_flags plus KEEP_APART and KEEP_TOGETHER
	vis_flags = VIS_INHERIT_PLANE
	layer = ABOVE_ALL_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	/// Holds info about how this particle emitter works
	/// See \code\__DEFINES\particles.dm
	var/particle_flags = NONE

	var/atom/parent

/obj/effect/abstract/particle_holder/Initialize(mapload, particle_path = /particles/smoke, particle_flags = NONE)
	. = ..()
	if(!loc)
		stack_trace("particle holder was created with no loc!")
		return INITIALIZE_HINT_QDEL

	if(PLANE_TO_TRUE(loc.plane) == FLOOR_PLANE)
		vis_flags &= ~VIS_INHERIT_PLANE // don't yoink the floor plane. we'll just sit on game plane, it's fine

	// We nullspace ourselves because some objects use their contents (e.g. storage) and some items may drop everything in their contents on deconstruct.
	parent = loc
	loc = null

	// Mouse opacity can get set to opaque by some objects when placed into the object's contents (storage containers).
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	src.particle_flags = particle_flags
	particles = new particle_path()
	// /atom doesn't have vis_contents, /turf and /atom/movable do
	var/atom/movable/lie_about_areas = parent
	lie_about_areas.vis_contents += src
	RegisterSignal(parent, COMSIG_QDELETING, PROC_REF(parent_deleted))

	if(particle_flags & PARTICLE_ATTACH_MOB)
		RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	on_move(parent, null, NORTH)

/obj/effect/abstract/particle_holder/Destroy(force)
	QDEL_NULL(particles)
	parent = null
	return ..()

/// Non movables don't delete contents on destroy, so we gotta do this
/obj/effect/abstract/particle_holder/proc/parent_deleted(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/// signal called when a parent that's been hooked into this moves
/// does a variety of checks to ensure overrides work out properly
/obj/effect/abstract/particle_holder/proc/on_move(atom/movable/attached, atom/oldloc, direction)
	SIGNAL_HANDLER

	if(!(particle_flags & PARTICLE_ATTACH_MOB))
		return

	//remove old
	if(ismob(oldloc))
		var/mob/particle_mob = oldloc
		particle_mob.vis_contents -= src

	// If we're sitting in a mob, we want to emit from it too, for vibes and shit
	if(ismob(attached.loc))
		var/mob/particle_mob = attached.loc
		particle_mob.vis_contents += src

/// Sets the particles position to the passed coordinates
/obj/effect/abstract/particle_holder/proc/set_particle_position(x = 0, y = 0, z = 0)
	particles.position = list(x, y, z)


/// Delay qdel for fadeout, maybe broken by straight edit particles vars
/obj/effect/abstract/particle_holder/fadeout
	/// The cache of delay_qdel_time
	var/delay_qdel_time = 0

/obj/effect/abstract/particle_holder/fadeout/Initialize(mapload, particle_path = /particles/smoke, particle_flags = NONE)
	. = ..()
	update_delay_qdel_time(particle_path)

/// Calculate delay_qdel_time, so we can update to ensure fadeout
/// no using fade_into_nothing, for we define effect in subtype
/obj/effect/abstract/particle_holder/fadeout/proc/update_delay_qdel_time(particle_path)
	var/particles_lifespan = particles.lifespan
	if(isgenerator(particles_lifespan))
		var/generator_args = return_generator_args(particles_lifespan)
//		for(var/generator_arg as anything in generator_args)
//			text2num(generator_arg)
		delay_qdel_time = LAZYMIN(generator_args, 0)
	else
		delay_qdel_time = particles_lifespan

/obj/effect/abstract/particle_holder/fadeout/parent_deleted(datum/source)
	SIGNAL_HANDLER
	QDEL_IN(src, delay_qdel_time)

/obj/effect/abstract/particle_holder/fadeout/Destroy(force)
	if(force)
		return ..()
	sleep(delay_qdel_time)
	return ..()

/// Sets spawning to 0, and spreads out particles
/obj/effect/abstract/particle_holder/fadeout/spread_out

/obj/effect/abstract/particle_holder/fadeout/spread_out/Destroy(force)
	if(force)
		return ..()

	particles.spawning = 0
	particles.velocity = generator(GEN_SPHERE, 2, 6, NORMAL_RAND)
	return ..()
