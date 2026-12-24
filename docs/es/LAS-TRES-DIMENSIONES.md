# Las tres dimensiones

Un MSX no sabe ampliar un dibujo ni mover la pantalla. Todo esto son trucos.

## El suelo está quieto

![el suelo](../imagenes/anim_suelo.gif)

El dibujo del suelo no cambia nunca. **Lo que cambia es el color de unas pocas líneas** (`franjas_del_suelo`, 0x51F9). Hay 17 pasos, y la franja engorda según baja: una línea en el horizonte, nueve al llegar a la nave.

![los 17 pasos](../imagenes/suelo_17_pasos.png)

*Los 17, uno al lado del otro.*

El cielo de la llanura es igual, pero al revés y a la mitad de velocidad:

![el cielo](../imagenes/anim_cielo.gif)

## Los postes se redibujan

![los postes](../imagenes/anim_postes.gif)

Las paredes están hechas con 36 caracteres vacíos. Un poste es una tira de puntos escrita en ellos (`postes`, 0x52C7). Se borra y se escribe otra vez un poco más allá, y un poco más ancha.

## Los muros son 17 dibujos

![los 17 muros](../imagenes/muros_17_tamanos.png)

Ya vienen hechos. Para que no crezcan a saltos, los bordes se retocan punto a punto en cada paso.

![por los dos lados](../imagenes/muros_lados_y_vueltas.png)

**Suelo, postes y muros tardan exactamente lo mismo** del horizonte a la nave: 68 cuadros, algo más de un segundo. Por eso parecen parte de la misma cosa.

## La rejilla es un solo carácter

![la rejilla](../imagenes/anim_rejilla.gif)

Toda la pantalla del espacio está llena de **la misma casilla repetida** (`rejilla`, 0x5341). La raya vertical es su dibujo; la horizontal, su color. Cambiando esa casilla se mueven a la vez las 528 que hay a la vista, y en cualquier dirección.

![los ocho pasos](../imagenes/rejilla_8_pasos.png)

![el espacio se abre](../imagenes/cierre_12_pasos.png)

*El paso de la llanura al espacio, en doce dibujos.*

## Las naves crecen a saltos

Cada una tiene cinco dibujos, uno por distancia. Los disparos, igual, pero al revés: se hacen pequeños camino del horizonte.

## La sombra

Son dos sprites negros que van debajo de la nave. Nada más.
