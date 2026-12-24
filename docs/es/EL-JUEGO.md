# El juego

Una nave vista por detrás, y cuatro escenas que se repiten. **No hay final.** Los nombres de las escenas son nuestros.

## La trinchera

![la trinchera](../imagenes/juego_trinchera.gif)

![los muros](../imagenes/juego_muros.gif)

*Vienen naves y, después, muros por un lado o por el otro.*

![el final de la trinchera](../imagenes/fin_trinchera.gif)

## La llanura

![la llanura](../imagenes/juego_llanura.gif)

*Más naves, y un obstáculo rojo cada cuatro segundos.*

![despega](../imagenes/despegue.gif)

*Al acabar, la nave se aleja y el espacio se abre desde el centro.*

## El espacio

![el espacio](../imagenes/juego_espacio.gif)

*La nave está en el medio y gira en dieciséis direcciones.*

## La nave nodriza

![la nave nodriza](../imagenes/juego_nodriza.gif)

*Está contada en [su página](LA-NAVE-NODRIZA.html).*

Cada una de las tres primeras dura 66 segundos. Y después, otra vez la trinchera, con el suelo amarillo:

![la segunda vuelta](../imagenes/vuelta_2.gif)

## No hay vidas

![un choque](../imagenes/choque.gif)

**Hay combustible.** Un depósito dura casi dos minutos. Cada choque se lleva un cuarto, y contra un muro o un obstáculo, más. Al llegar a cero, se acabó.

![fin de la partida](../imagenes/game_over.gif)

Se recupera cogiendo las **F**. Salen cada diez aciertos, y según avanzas, cada más. Al acabar cada escena se llena solo.

## Los controles

| | Un jugador | El segundo jugador |
|---|---|---|
| Mover | flechas | E, X, S, F |
| Disparar | espacio o GRAPH | CTRL o TAB |
| En el espacio, girar | izquierda y derecha | S y F |
| En el espacio, empujar | GRAPH | TAB |
| Pausa | STOP | STOP |

También vale el mando. Dejando el botón apretado dispara solo.

![la pausa](../imagenes/pausa.gif)

![dos jugadores](../imagenes/dos_jugadores.gif)

*Con dos jugadores, al chocar le toca al otro.*

## La Pow

![la potencia](../imagenes/potencia.gif)

Sale en el espacio cuando está lleno de enemigos. Durante **diez segundos** no te pasa nada, y el que choca contigo explota.

## La calificación

![el recuento](../imagenes/recuento.gif)

Al acabar la vuelta te pone nota. **Solo cuenta los aciertos** (`calificacion`, 0x728A):

| Aciertos | |
|---|---|
| 230 o más | SPLENDID! |
| de 200 a 229 | VERY GOOD! |
| de 180 a 199 | GOOD! |
| de 60 a 179 | FAIR! |
| menos de 60 | **CRAZY!** Y aquí hay [un secreto](SECRETOS-Y-FALLOS.html) |

Cada acierto son 50 puntos más, y cada raya de combustible que sobre al acabar una escena, otros 50.

## Más difícil cada vez

| Vuelta | Naves por oleada | Segundos entre oleadas |
|---|---|---|
| 1 | 2 | 3 |
| 2 y 3 | 3 | 3 |
| 4 | 4 | 3 |
| 5 en adelante | 4 | 2 |

También van más deprisa. **Desde la séptima ya no cambia nada.** Hemos jugado ocho vueltas enteras, sin un choque: 1.155.100 puntos en 32 minutos.

*Las teclas las elige un programa nuestro, y están en `tools/partidas/`.*
