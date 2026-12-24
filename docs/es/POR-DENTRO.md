# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `zoom909.rom` (32.768 bytes, sha1 `07db3e3ffb16c138f9da12cacde48bf7522a188c`):

    make comprueba    # el sha256 del volcado
    make              # el listado, el reensamblado byte a byte y las comprobaciones
    make test         # las pruebas (las del juego necesitan gcc y una BIOS de MSX)
    make web          # las páginas, con Jekyll

## Las cifras

| | |
|---|---|
| bytes | 32.768 |
| de ellos, código | 13.091 |
| y datos, con nombre | 19.677 |
| bytes sin identificar | 0 |
| instrucciones | 6.092 |
| instrucciones comentadas | 3.261 (53,5 %) |
| rutinas y etiquetas | 781 |

## Las comprobaciones

**146.372 cuadros** de tres partidas, y otros 6.000 de la portada, pintados desde la ROM y comparados con el cartucho ejecutado: 0 puntos distintos.

Todo está medido en nuestro emulador, no en un MSX. En la trinchera el programa ya va justo y pierde uno de cada siete cuadros; en un ordenador de verdad podría perder alguno más.

## De dónde viene

Es la versión para MSX de una recreativa de Sega de 1982. *Zoom 909* es [el nombre japonés](https://en.wikipedia.org/wiki/Buck_Rogers:_Planet_of_Zoom) de *Buck Rogers: Planet of Zoom*.

En Europa salió para MSX un *Buck Rogers*, de Philips. **Es otro programa**: no comparten ni un trozo de 16 bytes.

El motor de sonido, el azar y parte de los controles son casi iguales que en Doki Doki Penguin Land, G.P. World y Zaxxon, también de Sega. Con el primero comparte además el logotipo.

## La memoria

| Zona | Qué hay |
|---|---|
| 0xE00E | el estado de la partida |
| 0xE015 | por dónde va la escena |
| 0xE028 | si toca el premio especial |
| 0xE0A5 | el paso del suelo |
| 0xE0AC | el paso del cielo |
| 0xE0C5 | cómo corre la rejilla |
| 0xE164 | las fichas de los enemigos |
