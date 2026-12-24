# Secrets and bugs

## The million

![the million](imagenes/premio_especial.gif)

**Finish a lap with fewer than 60 hits and destroy the mother ship.** It will say CRAZY! and give you **1,000,000 points** (`crazy`, 0x72BF).

It is not easy: you have to get through three scenes dodging nearly everything. We did it with the keys alone, with 59 hits: 1,033,700 points on the first lap. Playing to hit things, that same lap gives 109,700.

We have found no codes or hidden menus.

## The missing points

In space, the three enemies **were meant to be worth 500, 500 and 200**. They all give 100. The program turns them into an explosion and then looks at what they were to know how much to pay: by then it only sees an explosion (`enemigo_espacio_destruido`, 0x6BD9).

There is one exception, by chance. With the Pow, if you hit one while pointing **right and slightly down**, it gives 500.

*Measured by changing memory, to get there sooner.*

## The silent voice

The mother ship's music is missing a voice. You can hear it in [the sound](THE-SOUND.html).

## The size it skips

The obstacle and the F have five drawings, one per distance. The count **always skips the second** (`crece_objeto`, 0x637E). They are in [the pictures](THE-PICTURES.html).

## What was left unused

- The label **SCENE**: the game was going to say which scene you are in.
- A sound, and one of the 26 paths.
- Rounded edges for the ground:

![the edges](imagenes/bordes_sin_uso.png)

*The colours are ours.*

- **The orders to silence a chip the MSX does not have**: four bytes, 9F BF DF FF (`DATA_resto_sn76489`, 0xB78A), which is how the SN76489 is silenced. *A guess of ours:* they come from another Sega version.

## The other copies

The Italian tapes removed Sega's signature and logo.

![Zapper](imagenes/copia_zapper.png)

*"Zapper", with new lettering and in Italian.*

![Astro Eroe](imagenes/copia_astro_eroe.png)

*"Astro Eroe" scrambled the lettering until it cannot be read, and signed "Galassia Nera".*

![Firefox and Zark](imagenes/copia_firefox_y_zark.png)

*"Firefox" and "Zark" are the same: they erased the lettering and put no other.*

![in Spanish](imagenes/copia_espanol.png)

![in Portuguese](imagenes/copia_portugues.png)

*And two translations, into Spanish and Portuguese.*
