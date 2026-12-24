#!/usr/bin/env python3
"""Las musicas y los ruidos, sacados ejecutando el motor del cartucho: el numero en 0xEAC0 y luego la rutina de cada cuadro (0xB25E), sesenta
veces por segundo. Lo que escribe en el PSG va a tools/psg_sintesis.py.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
from bios import Msx  # noqa: E402

PIEZAS = [("musica_principio", 0x8E), ("musica_escenas", 0x87), ("musica_nodriza", 0x8C), ("musica_nodriza_con_la_voz_muda", 0x18C), ("musica_game_over", 0x8F), ("fx_tiro", 0x82), ("fx_tiro_enemigo", 0x81),
          ("fx_explosion_enemigo", 0x8B), ("fx_explosion_nave", 0x8A), ("fx_deposito", 0x85), ("fx_potencia", 0x86), ("fx_pitido", 0x89), ("fx_golpe_nodriza", 0x90),
          ("fx_estallido_nodriza", 0x8D), ("fx_88_sin_uso", 0x88)]


class Motor(Msx):
    def __init__(self):
        super().__init__(F.ROM, 0x4000)
        self.escr = []

    def _bios(self):
        if self.pc == 0x0093:
            self.escr.append((self.a & 15, self.e))
        super()._bios()

    def cuadro(self):
        self.escr = []
        self.llama(0xB25E)
        return self.escr


CALLA = [(8, 0), (9, 0), (10, 0)]


def captura(n):
    """(cuadros, cuadro al que vuelve o None). La segunda voz de la 8C empieza por una nota de duracion 0 (0xB9EB), que el motor alarga 65.536
    cuadros: no suena nunca. 18C es la misma con esa nota saltada a mano."""
    m = Motor()
    m.mem[0xEAC0] = n & 255
    out, vistos = [], {}
    while True:
        out.append(m.cuadro())
        r = m.mem
        if n == 0x18C and len(out) == 1:
            r[0xEAEE], r[0xEAEF] = r[0xEAF0] + 1, 0
        if not any(r[0xEAC4 + 32 * i] & 0x80 for i in range(6)):
            return out + [CALLA], None
        e = bytes(r[0xEAC1:0xEB84]) if n != 0x8C else bytes(r[0xEAC4:0xEAE4]) + bytes(r[0xEB04:0xEB24])
        if e in vistos:
            return out, vistos[e]
        vistos[e] = len(out)
        assert len(out) < 30000, hex(n)


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, d in PIEZAS:
        c, vuelta = captura(d)
        assert not ps.sonido_mudo(c), n
        print("%-32s %02X %5d cuadros, %5.1f s%s" % (n, d, len(c), len(c) / 60, "" if vuelta is None else ", vuelve al %d (%.1f s de bucle)" % (vuelta, (len(c) - vuelta) / 60)), flush=True)
        c, k = ps.desarrolla(c, vuelta)
        ps.a_mp3(ps.sintetiza(c + [[]] * (0 if k else 12), 60, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"), k)


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "work/web")
