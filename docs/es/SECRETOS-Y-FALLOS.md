# Secretos y fallos

## El millón

![el millón](../imagenes/premio_especial.gif)

**Acaba una vuelta con menos de 60 aciertos y destruye la nave nodriza.** Te dirá CRAZY!, que estás loco, y te dará **1.000.000 de puntos** (`crazy`, 0x72BF).

No es fácil: hay que pasar tres escenas esquivando casi todo. Lo hemos hecho solo con las teclas, con 59 aciertos: 1.033.700 puntos en la primera vuelta. Jugando a acertar, esa misma vuelta da 109.700.

No hemos encontrado claves ni menús escondidos.

## Los puntos que faltan

En el espacio, los tres enemigos **tenían que valer 500, 500 y 200**. Dan todos 100. El programa los convierte en explosión y después mira qué eran para saber cuánto pagar: ya solo ve una explosión (`enemigo_espacio_destruido`, 0x6BD9).

Hay una excepción por casualidad. Con la Pow, si chocas con uno mientras apuntas **a la derecha y un poco abajo**, da 500.

*Medido cambiando la memoria, para llegar antes.*

## La voz muda

A la música de la nave nodriza le falta una voz. Se puede oír en [el sonido](EL-SONIDO.html).

## El tamaño que se salta

El obstáculo y la F tienen cinco dibujos, uno por distancia. La cuenta **se salta siempre el segundo** (`crece_objeto`, 0x637E). Están en [los dibujos](LOS-DIBUJOS.html).

## Lo que se quedó sin usar

- El rótulo **SCENE**: el juego iba a decir en qué escena estás.
- Un sonido, y uno de los 26 caminos.
- Bordes redondeados para el suelo:

![los bordes](../imagenes/bordes_sin_uso.png)

*Los colores se los hemos puesto nosotros.*

- **Las órdenes para callar un chip que el MSX no tiene**: cuatro bytes, 9F BF DF FF (`DATA_resto_sn76489`, 0xB78A), que es como se silencia el SN76489. *Suposición nuestra:* vienen de otra versión de Sega.

## Las otras copias

Las cintas italianas quitaron la firma y el logotipo de Sega.

![Zapper](../imagenes/copia_zapper.png)

*«Zapper», con rótulo nuevo y en italiano.*

![Astro Eroe](../imagenes/copia_astro_eroe.png)

*«Astro Eroe» desordenó el rótulo hasta que no se lee, y firmó «Galassia Nera».*

![Firefox y Zark](../imagenes/copia_firefox_y_zark.png)

*«Firefox» y «Zark» son la misma: borraron el rótulo y no pusieron otro.*

![en castellano](../imagenes/copia_espanol.png)

![en portugués](../imagenes/copia_portugues.png)

*Y dos traducciones, al castellano y al portugués.*
