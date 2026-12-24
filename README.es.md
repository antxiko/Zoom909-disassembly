# Zoom 909 - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Zoom 909** (Sega / Pony Canyon, 1985) para MSX, un cartucho de 32 KB.

- **100 %** del binario explicado: 13.091 bytes de código y 19.677 de datos con nombre; ni un byte sin asignar.
- **53,5 %** de las instrucciones comentadas, 781 rutinas y etiquetas.
- El listado reensambla en el volcado **byte a byte** (`make verify`).
- Cómo se hace un túnel en tres dimensiones en un MSX, truco a truco: [LAS TRES DIMENSIONES](docs/es/LAS-TRES-DIMENSIONES.md).
- El millón de puntos por acertar poco: [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md). Las cuatro escenas y los puntos: [EL JUEGO](docs/es/EL-JUEGO.md).
- Cada imagen y cada sonido sale de leer la ROM o de ejecutarla en un MSX emulado por nosotros.

La web: <https://antxiko.github.io/Zoom909-disassembly/es/>
(en inglés: <https://antxiko.github.io/Zoom909-disassembly/>).

## Rehacerlo

La imagen del original no se distribuye. Pon la tuya en la raíz como `zoom909.rom` (sha1 `07db3e3f...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación. Lee [AVISO-LEGAL.md](AVISO-LEGAL.md).
