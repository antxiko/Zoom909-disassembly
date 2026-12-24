# The game

A ship seen from behind, and four scenes that repeat. **There is no ending.** The names of the scenes are ours.

## The trench

![the trench](imagenes/juego_trinchera.gif)

![the walls](imagenes/juego_muros.gif)

*Ships come and, later, walls on one side or the other.*

![the end of the trench](imagenes/fin_trinchera.gif)

## The plain

![the plain](imagenes/juego_llanura.gif)

*More ships, and a red obstacle every four seconds.*

![it takes off](imagenes/despegue.gif)

*At the end, the ship moves away and space opens from the centre.*

## Space

![space](imagenes/juego_espacio.gif)

*The ship is in the middle and turns in sixteen directions.*

## The mother ship

![the mother ship](imagenes/juego_nodriza.gif)

*It is told on [its own page](THE-MOTHER-SHIP.html).*

Each of the first three lasts 66 seconds. And then the trench again, with yellow ground:

![the second lap](imagenes/vuelta_2.gif)

## There are no lives

![a crash](imagenes/choque.gif)

**There is fuel.** A tank lasts nearly two minutes. Each crash takes a quarter, and against a wall or an obstacle, more. At zero, it is over.

![game over](imagenes/game_over.gif)

You get it back by picking up the **F**s. They come every ten hits, and more as you go on. At the end of each scene it fills up by itself.

## The controls

| | One player | The second player |
|---|---|---|
| Move | arrows | E, X, S, F |
| Shoot | space or GRAPH | CTRL or TAB |
| In space, turn | left and right | S and F |
| In space, thrust | GRAPH | TAB |
| Pause | STOP | STOP |

The joystick works too. Keep the button down and it shoots by itself.

![the pause](imagenes/pausa.gif)

![two players](imagenes/dos_jugadores.gif)

*With two players, when you crash it is the other's turn.*

## The Pow

![the power](imagenes/potencia.gif)

It comes out in space when it is full of enemies. For **ten seconds** nothing happens to you, and whoever hits you explodes.

## The mark

![the count](imagenes/recuento.gif)

At the end of the lap it gives you a mark. **Only the hits count** (`calificacion`, 0x728A):

| Hits | |
|---|---|
| 230 or more | SPLENDID! |
| 200 to 229 | VERY GOOD! |
| 180 to 199 | GOOD! |
| 60 to 179 | FAIR! |
| fewer than 60 | **CRAZY!** And here there is [a secret](SECRETS-AND-BUGS.html) |

Each hit is 50 more points, and each line of fuel left at the end of a scene, another 50.

## Harder each time

| Lap | Ships per wave | Seconds between waves |
|---|---|---|
| 1 | 2 | 3 |
| 2 and 3 | 3 | 3 |
| 4 | 4 | 3 |
| 5 onwards | 4 | 2 |

They also go faster. **From the seventh on nothing changes any more.** We played eight whole laps without a crash: 1,155,100 points in 32 minutes.

*The keys are chosen by a program of ours, and are in `tools/partidas/`.*
