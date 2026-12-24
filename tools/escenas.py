#!/usr/bin/env python3
"""Los GIF de partida: el cartucho juega con las teclas de tools/partidas y cada imagen la dibuja tools/pinta.py desde la ROM; la VRAM del
cartucho solo se compara, y si algo no coincide, falla. escenas.py [nombre...]"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import espejo  # noqa: E402
import jugador  # noqa: E402
import vdp  # noqa: E402
from maquina import ACIERTOS, ESCENA, ESTADO, SEGUNDOS, VUELTA, imagen  # noqa: E402,F401
from PIL import Image  # noqa: E402

SALE = "work/web"
AQUI = os.path.dirname(os.path.abspath(__file__))
CADA = 3                                                               # 20 imagenes por segundo


class Trozo:
    """Empieza cuando `desde(r)` y dura `cuadros`, o hasta que `hasta(r)`. antes: cuadros de margen (se guarda una cola)."""

    def __init__(self, nombre, desde, cuadros, hasta=None, antes=0, cada=CADA, foto=None):
        self.nombre, self.desde, self.quedan, self.hasta, self.antes, self.cada, self.foto = nombre, desde, cuadros, hasta, antes, cada, foto
        self.g, self.vivo, self.n, self.i = vdp.Gif(), False, 0, 0

    def cuadro(self, i, r, dibuja, cola):
        if self.quedan <= 0:
            return
        if not self.vivo:
            if not self.desde(r):
                return
            self.vivo, self.i = True, i
            for j, im in cola[-self.antes // self.cada:] if self.antes else []:
                self.g.pon(im, self.cada)
        if self.n % self.cada == 0:
            self.g.pon(dibuja(), self.cada)
        self.n += 1
        self.quedan -= 1
        if self.hasta and self.hasta(r):
            self.quedan = 0

    def guarda(self):
        assert self.vivo, self.nombre
        self.g.guarda(os.path.join(SALE, self.nombre + ".gif"))
        print("%s.gif: desde el cuadro %d, %d imagenes, %.1f s, %d KB" % (self.nombre, self.i, len(self.g), self.n / 60, os.path.getsize(os.path.join(SALE, self.nombre + ".gif")) // 1024))


def rueda(pasos, m, trozos):
    r = m.mem.__getitem__
    cola, hechos = [], 0
    for i, _ in enumerate(pasos):
        hecho = [None]

        def dibuja():
            if hecho[0] is None:
                d = m.distintos()
                assert not d, ("cuadro %d" % i, ["%04X" % x for x in d[:8]])
                hecho[0] = imagen(m.dibujo())
            return hecho[0]
        if any(t.antes and not t.vivo for t in trozos) and i % CADA == 0:
            cola = (cola + [(i, dibuja())])[-40:]
        for t in trozos:
            t.cuadro(i, r, dibuja, cola)
        hechos += hecho[0] is not None
        if all(t.quedan <= 0 for t in trozos):
            break
    for t in trozos:
        t.guarda()
    return hechos


def partida(nombre):
    m = espejo.Espejo()
    m.enciende()
    return jugador.repite(m, jugador.lee(os.path.join(AQUI, "partidas", nombre + ".txt"))), m


def en(e, s=0, v=0):
    return lambda r: r(ESCENA) == e and r(VUELTA) == v and r(SEGUNDOS) >= s and r(ESTADO) & 0x1E == 2


def larga():
    fin = lambda e, v=0: (lambda r: r(ESCENA) == e and r(VUELTA) == v and r(ESTADO) & 0x10)            # noqa: E731
    pasos, m = partida("larga")
    return rueda(pasos, m, [
        Trozo("juego_trinchera", en(0, 4), 600), Trozo("juego_muros", en(0, 36), 600), Trozo("fin_trinchera", fin(0), 330, lambda r: r(ESCENA) == 1 and r(SEGUNDOS) >= 2),
        Trozo("juego_llanura", en(1, 5), 720), Trozo("despegue", lambda r: r(0xE114) == 0x1C, 480, lambda r: r(ESCENA) == 2 and r(SEGUNDOS) >= 1),
        Trozo("juego_espacio", en(2, 4), 720), Trozo("potencia", lambda r: r(0xE115) & 2 and r(ESCENA) == 2, 640, antes=60),
        Trozo("juego_nodriza", lambda r: r(ESCENA) == 3 and r(ESTADO) & 0x1E == 2, 1500, lambda r: r(0xE265) & 1), Trozo("nodriza_destruida", lambda r: r(ESCENA) == 3 and r(0xE265) & 1, 460),
        Trozo("recuento", lambda r: r(ESTADO) & 8, 900, lambda r: r(VUELTA) == 1 and r(SEGUNDOS) >= 1), Trozo("vuelta_2", en(0, 8, 1), 480)])


def crazy():
    pasos, m = partida("crazy")
    return rueda(pasos, m, [Trozo("premio_especial", lambda r: r(ESTADO) & 8, 1000, lambda r: r(VUELTA) == 1)])


def huye():
    pasos, m = partida("huye")
    return rueda(pasos, m, [Trozo("nodriza_se_va", lambda r: r(ESCENA) == 3 and r(0xE26E) & 2, 900, lambda r: r(VUELTA) == 1)])


def quieto():
    """Sin tocar nada: choca, y se acaba el combustible."""
    m = espejo.Espejo()
    m.enciende()

    def pasos():
        m.empieza()
        while True:
            m.vueltas(1)
            yield 0
    return rueda(pasos(), m, [Trozo("choque", lambda r: r(0xE114) == 0x10, 150, antes=60, cada=3), Trozo("game_over", lambda r: r(ESTADO) & 4 and r(0xE021) >= 64, 600, lambda r: not r(ESTADO) & 0x80)])


def choque_espacio():
    """En el espacio, sin tocar nada."""
    m = espejo.Espejo()
    m.enciende()

    def pasos():
        m.empieza()
        for n, v in jugador.lee(os.path.join(AQUI, "partidas", "larga.txt")):
            m.pulsa_bits(v if m.mem[ESCENA] < 2 else 0)
            for _ in range(n):
                m.vueltas(1)
                yield 0
    return rueda(pasos(), m, [Trozo("choque_espacio", lambda r: r(0xE114) == 0x12, 150, antes=60)])


def arranque():
    m = espejo.Espejo()
    return rueda(espejo.titulo(m, 6000), m, [Trozo("arranque", lambda r: r(0xE0A5) & 1 and r(0xE070), 460, cada=2), Trozo("muestra", lambda r: r(0xE077) & 0x80 and r(ESTADO) & 2, 900, lambda r: r(0xE070))])


def pausa():
    m = espejo.Espejo()
    m.enciende()

    def pasos():
        m.empieza()
        for i in range(400):
            m.pulsa(*(["stop"] if 100 <= i < 106 or 260 <= i < 266 else []))
            m.vueltas(1)
            yield 0
    return rueda(pasos(), m, [Trozo("pausa", lambda r: r(0xE001), 200, antes=60)])


def dos():
    m = espejo.Espejo()
    m.enciende()

    def pasos():
        m.empieza("2")
        while True:
            m.vueltas(1)
            yield 0
    k = rueda(pasos(), m, [Trozo("dos_jugadores", lambda r: r(ESTADO) & 4, 260, antes=30)])
    return k


TODAS = [arranque, larga, crazy, huye, quieto, choque_espacio, pausa, dos]

if __name__ == "__main__":
    os.makedirs(SALE, exist_ok=True)
    n = 0
    for f in TODAS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            n += f()
    print(n, "cuadros dibujados desde la ROM, ninguno distinto de la VRAM del cartucho")
