# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `zoom909.rom` (32,768 bytes, sha1 `07db3e3ffb16c138f9da12cacde48bf7522a188c`):

    make comprueba    # the sha256 of the dump
    make              # the listing, the byte for byte rebuild and the checks
    make test         # the tests (the ones on the game need gcc and an MSX BIOS)
    make web          # the pages, with Jekyll

The listing, the names and the comments are in Spanish.

## The figures

| | |
|---|---|
| bytes | 32,768 |
| of which, code | 13,091 |
| and data, named | 19,677 |
| unidentified bytes | 0 |
| instructions | 6,092 |
| commented instructions | 3,261 (53.5%) |
| routines and labels | 781 |

## The checks

**146,372 frames** from three games, and another 6,000 from the title, painted from the ROM and compared with the cartridge running: 0 pixels of difference.

Everything is measured on our emulator, not on an MSX. In the trench the program is already cutting it fine and drops one frame in seven; on a real computer it might drop a few more.

## Where it comes from

It is the MSX version of a 1982 Sega arcade game. *Zoom 909* is [the Japanese name](https://en.wikipedia.org/wiki/Buck_Rogers:_Planet_of_Zoom) of *Buck Rogers: Planet of Zoom*.

In Europe a *Buck Rogers* came out for the MSX, by Philips. **It is another program**: they do not share a single piece of 16 bytes.

The sound engine, the chance and part of the controls are almost the same as in Doki Doki Penguin Land, G.P. World and Zaxxon, also by Sega. With the first it shares the logo too.

## The memory

| Zone | What is there |
|---|---|
| 0xE00E | the state of the game |
| 0xE015 | where the scene has got to |
| 0xE028 | whether the special bonus is due |
| 0xE0A5 | the step of the ground |
| 0xE0AC | the step of the sky |
| 0xE0C5 | how the grid runs |
| 0xE164 | the enemies' records |
