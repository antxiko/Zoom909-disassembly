# The three dimensions

An MSX cannot zoom a drawing or move the screen. All of this is tricks.

## The ground stays still

![the ground](imagenes/anim_suelo.gif)

The drawing of the ground never changes. **What changes is the colour of a few lines** (`franjas_del_suelo`, 0x51F9). There are 17 steps, and the stripe gets fatter as it comes down: one line at the horizon, nine when it reaches the ship.

![the 17 steps](imagenes/suelo_17_pasos.png)

*All 17, side by side.*

The sky of the plain is the same, but the other way round and at half the speed:

![the sky](imagenes/anim_cielo.gif)

## The posts are redrawn

![the posts](imagenes/anim_postes.gif)

The walls are made of 36 empty characters. A post is a strip of dots written into them (`postes`, 0x52C7). It is erased and written again a little further on, and a little wider.

## The barriers are 17 drawings

![the 17 barriers](imagenes/muros_17_tamanos.png)

They come ready made. So that they do not grow in jumps, the edges are touched up dot by dot at each step.

![on both sides](imagenes/muros_lados_y_vueltas.png)

**Ground, posts and barriers take exactly the same time** from the horizon to the ship: 68 frames, just over a second. That is why they look like part of the same thing.

## The grid is a single character

![the grid](imagenes/anim_rejilla.gif)

The whole screen of space is full of **the same square repeated** (`rejilla`, 0x5341). The vertical line is its drawing; the horizontal one, its colour. Changing that square moves all 528 in view at once, and in any direction.

![the eight steps](imagenes/rejilla_8_pasos.png)

![space opens](imagenes/cierre_12_pasos.png)

*The change from the plain to space, in twelve drawings.*

## The ships grow in jumps

Each has five drawings, one per distance. The shots do too, but the other way round: they shrink on their way to the horizon.

## The shadow

It is two black sprites that go under the ship. Nothing more.
