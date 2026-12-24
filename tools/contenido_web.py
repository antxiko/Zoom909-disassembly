#!/usr/bin/env python3
"""EL CONTENIDO de la web de este juego: lo unico que es de este juego. Las cifras las comprueba tests/test_web.py."""

NOMBRE = 'Zoom 909'
EDITOR = 'Sega'
ANIO = 1985
REPOSITORIO = 'https://github.com/antxiko/Zoom909-disassembly'
SHA1 = '07db3e3ffb16c138f9da12cacde48bf7522a188c'
TAM = 32768
CODIGO = 13091
DATOS = 19677
RUTINAS = 781
INSTRUCCIONES = 6092
COMENTARIOS = 3261


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {'es': '<em>Zoom 909</em> es un juego de Sega de 1985 para MSX. Todos los derechos sobre el juego siguen siendo de sus '
       'titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen del original no se '
       'distribuye.',
 'en': '<em>Zoom 909</em> is a 1985 Sega game for the MSX. All rights in the game remain with their holders. This is '
       'preservation, study and documentation work, and the image of the original is not distributed.'}

PORTADA = {'es': {'titulo': 'Zoom 909 - desensamblado comentado',
        'claim': 'Una nave vista por detr&aacute;s que corre por un t&uacute;nel, en un ordenador que no sabe ampliar ni mover '
                 'la pantalla. Aqu&iacute; est&aacute; <b>c&oacute;mo lo hace, truco a truco</b>. Y su secreto: si destruyes la '
                 'nave nodriza <b>habiendo acertado poco</b>, te llama <b>CRAZY!</b> y te da <b>un mill&oacute;n de puntos</b>.',
        'ficha': ['Sega - <b>(c) 1982, 1985</b>',
                  'editado por <b>Pony Canyon</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Volcado <b>07db3e3f...</b>'],
        'aviso': '<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>leer la ROM</b> o de '
                 '<b>ejecutarla</b> en un emulador nuestro. Lo jugado, solo con las teclas.'},
 'en': {'titulo': 'Zoom 909 - commented disassembly',
        'claim': 'A ship seen from behind racing down a tunnel, on a computer that cannot zoom or move the screen. Here is '
                 '<b>how it does it, trick by trick</b>. And its secret: destroy the mother ship <b>having hit very little</b>, '
                 'and it calls you <b>CRAZY!</b> and gives you <b>a million points</b>.',
        'ficha': ['Sega - <b>(c) 1982, 1985</b>',
                  'published by <b>Pony Canyon</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Dump <b>07db3e3f...</b>'],
        'aviso': '<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>reading the ROM</b> or '
                 '<b>running it</b> on an emulator of ours. What is played is played with the keys alone.'}}

PAGINAS = [[('THE-GAME.html',
   'EL-JUEGO.html',
   'The game',
   'El juego',
   'the four scenes, the controls, the fuel and the points',
   'las cuatro escenas, los controles, el combustible y los puntos'),
  ('THE-ENEMIES.html',
   'LOS-ENEMIGOS.html',
   'The enemies',
   'Los enemigos',
   'the ones on the ground, the ones in space and their paths',
   'los del suelo, los del espacio y sus caminos'),
  ('THE-MOTHER-SHIP.html',
   'LA-NAVE-NODRIZA.html',
   'The mother ship',
   'La nave nodriza',
   'how it comes, how to destroy it and what happens if it gets away',
   'c&oacute;mo llega, c&oacute;mo se destruye y qu&eacute; pasa si se va'),
  ('THE-PICTURES.html',
   'LOS-DIBUJOS.html',
   'The pictures',
   'Los dibujos',
   'the title, the ship and the labels',
   'la portada, la nave y los r&oacute;tulos'),
  ('THE-SOUND.html',
   'EL-SONIDO.html',
   'The sound',
   'El sonido',
   'the music, the effects and a voice you never hear',
   'la m&uacute;sica, los efectos y una voz que no se oye'),
  ('THE-TEXTS.html', 'LOS-TEXTOS.html', 'The texts', 'Los textos', 'all of them, translated', 'todos, traducidos')],
 [('SECRETS-AND-BUGS.html',
   'SECRETOS-Y-FALLOS.html',
   'Secrets and bugs',
   'Secretos y fallos',
   'the million, the points that go missing, the leftovers and the other copies',
   'el mill&oacute;n, los puntos que faltan, los restos y las otras copias')],
 [('THE-THREE-DIMENSIONS.html',
   'LAS-TRES-DIMENSIONES.html',
   'The three dimensions',
   'Las tres dimensiones',
   'how the tunnel, the plain and the grid are made',
   'c&oacute;mo se hacen el t&uacute;nel, la llanura y la rejilla'),
  ('UNDER-THE-HOOD.html',
   'POR-DENTRO.html',
   'Under the hood',
   'Por dentro',
   'rebuilding the ROM, the figures and the relatives',
   'rehacer la ROM, las cifras y los parientes')]]

VIEJAS = {}

LOGOTIPO = 'titulo.png'
