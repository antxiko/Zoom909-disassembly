#!/usr/bin/env python3
"""El cartucho y tools/pinta.py a la vez: cuando el cartucho llega a una rutina que escribe en la VRAM, el pintor hace lo mismo por su cuenta.
Despues se comparan las dos VRAM.

    espejo.py partida.txt [cada]      sin partida, el titulo y las muestras
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maquina as M  # noqa: E402
from pinta import Pintor  # noqa: E402

RUTINAS = {
    0x4CCA: "vram_a_cero", 0x4C6E: "letras", 0x4CF1: "borra_pantalla", 0x4104: "pon_logo", 0x4121: "color_logo", 0x4496: "dibujos_del_titulo", 0x41F1: "abre_rotulo",
    0x4240: "letras_del_titulo", 0x446C: "borra_play", 0x447E: "play_1", 0x448A: "play_2", 0x4600: "sube_sprites", 0x4651: "esconde_todos", 0x7154: "esconde_enemigos",
    0x47D8: "dibujos_del_fondo", 0x45BF: "pinta_fondo", 0x50B3: "sube_deposito", 0x5057: "deposito", 0x4687: "pinta_panel", 0x4944: "aciertos", 0x476D: "panel_derecho",
    0xE59E: "vuelta", 0x5155: "marcador", 0x496B: "start_jugador", 0xE61F: "que_jugador", 0xE60A: "game_over", 0x4986: "quita_rotulo", 0x499D: "empty", 0x49DC: "pon_power",
    0x4A01: "borra_power", 0x4C4D: "pon_pausa", 0x4C36: "quita_pausa", 0x5200: "suelo", 0x5263: "cielo", 0x52CD: "postes", 0x5418: "rejilla", 0x5504: "cierre", 0x56A4: "muro",
    0x57DE: "tira", 0x556C: "tamano_nodriza", 0x562B: "nodriza", 0x566A: "puntos_rotos", 0x5E04: "estallido", 0x5E13: "sin_estallido", 0xE531: "sprites", 0x728A: "calificacion",
    0x72F8: "quita_cuenta", 0x7306: "sin_premio", 0x7328: "especial", 0x63A4: None}


class Espejo(M.Maquina):
    def __init__(self, rom=None):
        super().__init__(rom)
        self.p = Pintor()
        self.hechas = set()
        for a in RUTINAS:
            self._para[a] = 1

    def _corre(self, tope, *finales):
        """Hasta una de `finales`, atendiendo por el camino a las rutinas que pintan."""
        for a in finales:
            self._para[a] = 1
        fin = self.cuadro + tope
        r = self.mem.__getitem__
        while self.cuadro < fin:
            self.d.corre(fin - self.cuadro)
            a = self._parado.value
            if a < 0:
                break
            if a in RUTINAS:
                self.hechas.add(a)
                if a == 0x63A4:
                    self.p.sube_dibujo(r(self.z.iy + 2), self.z.hl)
                else:
                    getattr(self.p, RUTINAS[a])(r)
            if a in finales:
                break
        for x in finales:
            self._para[x] = int(x in RUTINAS)
        return self._parado.value if self._parado.value in finales else None

    def hasta(self, *dirs, tope=20000):
        return self._corre(tope, *dirs)

    def vueltas(self, n, *finales, cual=M.CUADRO):
        for _ in range(n):
            a = self._corre(20000, cual, *finales)
            if a != cual:
                return a
        return cual

    def distintos(self):
        """Direcciones de la VRAM que no coinciden, hasta el final de la tabla de sprites (0x3B80). Detras no hay nada que se vea, y al irse la
        nave nodriza el cartucho deja alguna basura: 0x71DD esconde los sprites sin cortar la interrupcion."""
        v, p = bytes(self.vram)[:0x3B80], bytes(self.p.v[:0x3B80])
        return [] if v == p else [i for i in range(0x3B80) if v[i] != p[i]]

    def dibujo(self):
        """256 x 192 indices de color, pintados desde la VRAM del pintor."""
        import ctypes as ct
        o = (ct.c_uint8 * (256 * 192))()
        self.d.pantalla_de(o, (ct.c_uint8 * 0x4000).from_buffer(self.p.v), self.vr, 1)
        return bytes(o)


def coteja(pasos, m, cada=1, avisa=10):
    """Recorre un generador que avanza un cuadro cada vez. Devuelve (cuadros cotejados, cuadros con algo distinto)."""
    n = malos = 0
    for i, _ in enumerate(pasos):
        if i % cada:
            continue
        n += 1
        d = m.distintos()
        if d:
            malos += 1
            if malos <= avisa:
                print("cuadro %d (escena %d, estado %02X): %d distintos, %s" % (m.cuadro, m.mem[M.ESCENA], m.mem[M.ESTADO], len(d), " ".join("%04X" % x for x in d[:12])))
    return n, malos


def titulo(m, cuadros):
    m._ns.value = 0
    assert m.hasta(M.F.W(0x4002)) is not None
    m.vueltas(3)
    for _ in range(cuadros):
        m.vueltas(1)
        yield


if __name__ == "__main__":
    import jugador
    m = Espejo()
    cada = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    if len(sys.argv) > 1 and sys.argv[1] != "-":
        m.enciende()
        r = coteja(jugador.repite(m, jugador.lee(sys.argv[1])), m, cada)
    else:
        r = coteja(titulo(m, 6000), m, cada)
    print("%d cuadros cotejados, %d con algo distinto; %d rutinas de %d" % (r + (len(m.hechas), len(RUTINAS))))
    print("sin pasar:", " ".join("%04X" % a for a in sorted(set(RUTINAS) - m.hechas)))
