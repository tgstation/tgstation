/particles/nightmare_up
	icon = 'icons/effects/particles/nightmare.dmi'
	icon_state = list("zMove_1" = 1, "zMove_2" = 4, "zMove_3" = 8)
	width = 100
	height = 100
	count = 240
	spawning = 80
	lifespan = 0.6 SECONDS
	fade = 0.1 SECONDS
	fadein = 0.4 SECONDS
	velocity = list(0, -20, 0)
	position = generator(GEN_SPHERE, 12, 12, NORMAL_RAND)
	drift = generator(GEN_SPHERE, 0, -0.08, NORMAL_RAND)
	friction = 0.8
	gravity = list(0, 10)

/particles/nightmare_down
	icon = 'icons/effects/particles/nightmare.dmi'
	icon_state = list("zMove_1" = 1, "zMove_2" = 4, "zMove_3" = 8)
	width = 100
	height = 100
	count = 240
	spawning = 80
	lifespan = 0.6 SECONDS
	fade = 0.1 SECONDS
	fadein = 0.4 SECONDS
	velocity = list(0, 50, 0)
	position = generator(GEN_SPHERE, 12, 12, NORMAL_RAND)
	drift = generator(GEN_SPHERE, 0, -0.08, NORMAL_RAND)
	friction = 0.8
	gravity = list(0, -10)

/particles/nightmare_reveal
	icon = 'icons/effects/particles/nightmare.dmi'
	icon_state = list("reveal_1" = 1, "reveal_2" = 4, "reveal_3" = 8)
	width = 1000
	height = 1000
	count = 240
	spawning = 80
	lifespan = 0.6 SECONDS
	fadein = 0.2 SECONDS
	velocity = list(0, 0, 0)
	position = generator(GEN_SPHERE, 12, 12, NORMAL_RAND)
	drift = generator(GEN_SPHERE, 0, 0, NORMAL_RAND)
	friction = 0.2
	gravity = list(0, 0)
