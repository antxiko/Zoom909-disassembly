#!/usr/bin/env python3
"""La pantalla de Zoom 909 dibujada desde la ROM. Cada metodo transcribe la rutina que dice su titulo: escribe en una VRAM propia lo que
saca de la ROM, y del cartucho solo recibe variables (fichas, escena, contadores), nunca su VRAM. tools/espejo.py llama a cada metodo cuando el
cartucho llega a esa rutina, y coteja las dos VRAM.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from formatos import B, W, b  # noqa: E402

N, SAT = 0x3800, 0x3B00


def fc(f, c):
    return N + 32 * f + c


class Pintor:
    def __init__(self):
        self.v = bytearray(0x4000)

    # ------------------------------------------------------------ las rutinas de 0xE500
    def copia(self, de, hl, n):
        self.v[de:de + n] = B(hl, n)

    def rellena(self, de, h, n):
        self.v[de:de + n] = bytes([h]) * n

    def texto(self, de, hl, n):
        """0xE510: a cada letra se le suma 0xC0."""
        self.v[de:de + n] = bytes(x + 0xC0 & 255 for x in B(hl, n))

    def bloque(self, de, hl, filas, cols):
        """0x4040."""
        for f in range(filas):
            self.copia(de + 32 * f, hl + cols * f, cols)

    def macizo(self, de, h, filas, cols):
        """0x4CDA."""
        for f in range(filas):
            self.rellena(de + 32 * f, h, cols)

    def lista(self, de, hl):
        """0x44C7."""
        for i in range(b(hl)):
            for _ in range(b(hl + 3 + 3 * i)):
                self.copia(de, W(hl + 1 + 3 * i), 8)
                de += 8

    # ------------------------------------------------------------ arranque y titulo
    def vram_a_cero(self, r):
        """0x4CCA."""
        self.v[:] = bytes(0x4000)

    def letras(self, r):
        """0x4C6E."""
        for t in (0, 0x800, 0x1000):
            self.copia(t, 0x909A, 0x180)
            self.rellena(0x2000 + t, 0xF0, 0x180)

    def borra_pantalla(self, r):
        """0x4CF1."""
        self.rellena(N, 0, 0x300)

    def pon_logo(self, r):
        """0x40EE."""
        self.copia(0x0E40, 0x9A9A, 0xC0)
        self.bloque(0x392C, 0x415A, 3, 8)

    def color_logo(self, r):
        """0x4121."""
        p = r(0xE0A6)
        for k in range(3):
            for i in range(8):
                self.copia(0x2E40 + 64 * k + 8 * i, 0x4172 + p + 8 * k, 8)

    def dibujos_del_titulo(self, r):
        """0x4496."""
        self.borra_pantalla(r)
        for t in (0x180, 0x980):
            self.copia(t, 0x954A, 0x2A8)
            self.copia(0x2000 + t, 0x97F2, 0x2A8)
        self.letras(r)

    def abre_rotulo(self, r):
        """0x41DD: E0C9 columnas a cada lado."""
        c = r(0xE0C9)
        for f in range(6):
            self.copia(0x386F - c + 32 * f, 0x4286 + 11 * f, c + 1)
            self.copia(0x3870 + 32 * f, 0x42C8 + 10 - c + 11 * f, c + 1)

    def letras_del_titulo(self, r):
        """0x4240."""
        self.copia(0x393B, 0x44EF, 2)
        self.texto(0x39AA, 0x44F7, 12)
        self.texto(0x3A4A, 0x4509, 12)
        self.texto(0x3AA4, 0x4515, 25)
        self.texto(0x3AE2, 0x452E, 29)

    def play_1(self, r):
        """0x447E."""
        self.texto(0x396D, 0x44F1, 6)

    def play_2(self, r):
        """0x448A."""
        self.texto(0x3A0D, 0x4503, 6)

    def borra_play(self, r):
        """0x446C."""
        self.rellena(r(0xE073) << 8 | r(0xE074), 0, 6)

    # ------------------------------------------------------------ montar la escena
    def sprites_de_escena(self, escena):
        """0x4600."""
        p, de = W(0x46D1 + 2 * escena), 0x1800
        for i in range(b(p)):
            n = W(p + 3 + 4 * i)
            self.copia(de, W(p + 1 + 4 * i), n)
            de += n

    def sube_sprites(self, r):
        self.sprites_de_escena(r(0xE016))

    def esconde(self, desde, cuantos):
        """0x4656."""
        self.v[desde:desde + 4 * cuantos] = bytes((0xD8, 0, 0, 0)) * cuantos

    def esconde_todos(self, r):
        """0x4651."""
        self.esconde(SAT, 32)

    def esconde_enemigos(self, r):
        """0x7154."""
        if r(0xE016) == 2:
            self.esconde(0x3B0C, 30 - 0)                              # 30 desde el 3: dos se salen de la tabla
        else:
            self.esconde(0x3B08, 25)

    def dibujos_del_fondo(self, r):
        """0x47D8."""
        self.fondo_de_vuelta(r(0xE017))

    def fondo_de_vuelta(self, vuelta):
        c, h = self.copia, self.rellena
        h(0x0200, 0xFF, 0x30)
        for t in (0x4E0, 0xCE0, 0x14E0):
            c(t, 0x9C1A, 0x320)
            c(0x2000 + t, 0x9F3A, 0x320)
        c(0x0980, 0x926A, 0x58)
        h(0x09D8, 0, 0x120)
        h(0x0AF8, 0, 0x38)
        c(0x1180, 0x92C2, 8)
        for i in range(4):
            c(0x1188 + 0x50 * i, 0x92CA, 0x50)
        c(0x1198, 0x931A, 8)
        c(0x11B8, 0x9322, 8)
        h(0x12C8, 0, 0x120)
        h(0x13E8, 0, 0x38)
        c(0x2180, 0x938A, 0x80)
        h(0x2200, 0, 0x30)
        c(0x2980, 0x93A2, 0x58)
        h(0x29D8, 0xE4, 0x120)
        h(0x2AF8, 0x4F, 0x38)
        p = 0x94A2 if vuelta else 0x93FA
        c(0x3180, p, 0x58)
        for i in range(3):
            c(0x31D8 + 0x50 * i, p + 0x58, 0x50)
        h(0x32C8, 0xE4, 0x120)
        h(0x33E8, 0x4F, 0x30)

    def fondo(self, escena):
        """0x45BF."""
        self.macizo(N, 0, 24, 24)
        f = 0x45E8 + 6 * escena
        cols, filas, de, hl = b(f), b(f + 1), W(f + 2), W(f + 4)
        if escena < 2:
            self.bloque(de, hl, filas, cols)
        else:
            self.macizo(de, hl >> 8, filas, cols)

    def pinta_fondo(self, r):
        self.fondo(r(0xE016))

    def sube_deposito(self, r):
        """0x50B3."""
        self.copia(0x0178, 0x921A, 0x50)
        self.lista(0x2180, 0x50CF)

    def deposito(self, r):
        """0x5057: 64 rayas, llenas a cero."""
        gastadas = r(0xE021)
        self.lista(0x2180, 0x50D6 if gastadas > 0x30 else 0x50CF)
        lleno, sueltos = divmod(gastadas, 8)
        filas = [0xFF] * lleno + ([(1 << sueltos) - 1] if sueltos else []) + [0] * ((64 - gastadas) // 8)
        for i, x in enumerate(filas):
            self.rellena(0x180 + 8 * i, x, 8)

    def pinta_panel(self, r):
        """0x4680."""
        self.copia(0x3805, 0x50E8, 15)
        self.texto(0x3825, 0x46AF, 12)

    def numero(self, de, n):
        """0xE5C7: tres cifras."""
        c, d, u = n // 100, n // 10 % 10, n % 10
        self.v[de:de + 3] = bytes((0x20 + c if c else 0, 0x20 + d if c or d else 0, 0x20 + u))

    def aciertos(self, r):
        """0x4944."""
        self.numero(0x3831, r(0xE018) | r(0xE019) << 8)

    def panel_derecho(self, r):
        """0x476D."""
        for de, hl, n in ((0x383A, 0x4901, 3), (0x38BA, 0x4904, 3)) + (((0x393A, 0x4907, 3),) if r(0xE00E) & 0x40 else ()) + ((0x39D9, 0x490F, 5),):
            self.texto(de, hl, n)
        self.copia(0x3AB9, 0x4914, 6)
        self.copia(0x3AFA, 0x491A, 4)

    def vuelta(self, r):
        """0xE59E."""
        n = r(0xE017) + 1
        self.v[0x3A1A:0x3A1C] = bytes((0x20 + n // 10 if n > 9 else 0, 0x20 + n % 10))

    def puntos(self, de, tres):
        """0x5185: seis cifras en BCD, sin ceros delante, y un cero fijo."""
        t = "".join("%02x" % x for x in tres).lstrip("0")
        self.v[de:de + 7] = bytes([0] * (6 - len(t)) + [0x20 + int(c) for c in t] + [0x20])

    def marcador(self, r):
        """0x5155."""
        for hl, de, si in ((0xE030, 0x38F8, 1), (0xE050, 0x3978, r(0xE00E) & 0x40), (0xE003, 0x3878, 1), (0xE010, 0x38EA, 1)):
            if si and r(hl) & 0x80:
                self.puntos(de, (r(hl + 3), r(hl + 2), r(hl + 1)))

    # ------------------------------------------------------------ rotulos
    def rotulo_start(self, r):
        """0x496B."""
        self.texto(0x398D, 0x4A0C, 7)

    def que_jugador(self, r):
        """0x7553 (en la RAM, E61F): donde diga DE."""
        de = self.donde_jugador
        self.texto(de, 0x4A2B, 8)
        self.v[de + 8] = 0x21 if r(0xE091) == 0x30 else 0x22

    def start_jugador(self, r):
        self.donde_jugador = 0x3984
        self.rotulo_start(r)

    def game_over(self, r):
        """0x753E."""
        self.donde_jugador = 0x3967
        self.texto(0x39A6, 0x4A13, 12)

    def quita_rotulo(self, r):
        """0x4986."""
        self.texto(0x3967, 0x4A1F, 12)

    def empty(self, r):
        """0x499D."""
        self.texto(0x3888, 0x4A3E, 9)

    def pon_power(self, r):
        """0x49DC."""
        self.texto(0x3887, 0x4A33, 11)

    def borra_power(self, r):
        """0x4A01."""
        self.rellena(0x3887, 0xC0, 11)

    def pon_pausa(self, r):
        """0x4C4D."""
        self.texto(0x3A58, 0x4C5D, 8)

    def quita_pausa(self, r):
        """0x4C36."""
        self.rellena(0x3A58, 0, 8)

    # ------------------------------------------------------------ el fondo que se mueve
    def franja(self, paso, color):
        """0x5214."""
        d, n = b(0x7919 + paso), b(0x791A + paso)
        for i in range(5):
            self.rellena(0x3188 + 16 * i + d, color, n)

    def suelo(self, r):
        """0x5200: tres parejas de franjas."""
        for i in range(3):
            self.franja(r(0xE0A6 + 2 * i), r(0xE02B))
            self.franja(r(0xE0A7 + 2 * i), 0x4D)

    def cielo(self, r):
        """0x5263."""
        for i in range(3):
            for k, c in ((0, 0), (1, 0x44)):
                p = 0x793B + r(0xE0AD + 2 * i + k)
                self.rellena(0x2200 + b(p), c, b(p + 1))

    def postes(self, r):
        """0x52CD."""
        for de, bc in ((0x12C8, 0x795F), (0x09D8, 0x79C5), (0x1358, 0x7A2B), (0x0A68, 0x7A91)):
            for i in range(3):
                for k in (1, 0):
                    p = bc + r(0xE0B5 + 2 * i + k)
                    self.rellena(de + b(p), 0 if k else b(p + 2), b(p + 1))

    def rejilla(self, r):
        """0x5418 y 0x5446."""
        for t in (0x600, 0xE00, 0x1600):
            self.copia(0x2000 + t, 0x5437 + r(0xE0C0), 8)
            self.rellena(t, b(0x5466 + r(0xE0BF)), 8)

    def cierre(self, r):
        """0x5504."""
        p = 0x551D + r(0xE0EE)
        self.macizo(W(p + 2), r(0xE0F9), b(p + 1), b(p))

    # ------------------------------------------------------------ los muros
    def muro(self, r):
        """0x56A4: el tamano E0BD (de 15 en 15), con los colores de E0FC y E0FE."""
        p, a = 0x7AF7 + r(0xE0BD), r(0xE0BC)
        cols, filas = b(p), b(p + 1)
        for q, si in ((p + 2, a & 8 or not a & 4), (p + 6, a & 8 or a & 4)):
            if si:
                self.bloque(W(q), W(q + 2), filas, cols)
        corre, bordes, l1, l2 = b(p + 10), W(p + 11), b(p + 13), b(p + 14)
        color, hueco = r(0xE0FC) | r(0xE0FD) << 8, r(0xE0FE)
        for i in range(3):
            self.copia(0x2B00 + 8 * i, color + corre, 8)
            self.copia(0x33E8 + 24 + 8 * i, color + 16 - corre, 8)
        self.rellena(0x2B18, hueco, 24)
        self.rellena(0x33E8, hueco, 24)
        self.copia(0x0B08, bordes, 16)
        self.rellena(0x0B18, l1, 8)
        self.rellena(0x0B20, l2, 8)
        self.rellena(0x13F0, l2, 8)
        self.rellena(0x13F8, l1, 8)
        self.v[0x1400:0x1410] = B(bordes, 16)[::-1]

    def tira(self, r):
        """0x57DE: al pasar el muro, el fondo que tapaba, en tres tiras."""
        a, paso = r(0xE0BC), r(0xE0BE)
        entero = a & 8
        f = 0x5849 + (paso * 0x12 if paso < 2 else 0x24) + (0 if entero else 6 if a & 4 else 12)
        cols, filas, de, hl = b(f), b(f + 1), W(f + 2), W(f + 4)
        if not entero:
            self.bloque(de, hl, filas, cols)
            return
        for i in range(filas):
            self.rellena(de + 32 * i, b(hl + i), cols)
        if paso >= 2:
            self.bloque(0x3840, 0x7709, 6, 24)

    # ------------------------------------------------------------ la nave nodriza
    def tamano_nodriza(self, r):
        """0x5565: borra un tamano y pone el siguiente."""
        n = r(0xE02E) | r(0xE02F) << 8
        t, p = r(n + 12), 0x5600 if r(n + 14) & 1 else 0x55DC
        self.macizo(W(p + t + 2), 0, b(p + t + 1), b(p + t))
        p += t + 6
        self.bloque(W(p + 2), W(p + 4), b(p + 1), b(p))

    def nodriza(self, r):
        """0x562F."""
        n = r(0xE02E) | r(0xE02F) << 8
        self.bloque(0x3900 | r(n + 15), 0x8693, 4, 10)

    def puntos_rotos(self, r):
        """0x566A."""
        n = r(0xE02E) | r(0xE02F) << 8
        for bit, d in ((0x80, 0x46), (0x40, 6), (0x20, 0x40), (0x10, 0)):
            if r(n + 13) & bit:
                self.bloque((0x3900 | r(n + 15)) + 1 + d, 0x86BB, 2, 2)

    def estallido(self, r):
        """0x5E05."""
        n = r(0xE02E) | r(0xE02F) << 8
        self.bloque(0x3901 + r(n + 15), 0x86BF, 4, 8)

    def sin_estallido(self, r):
        """0x5E13."""
        n = r(0xE02E) | r(0xE02F) << 8
        self.macizo(0x3901 + r(n + 15), 0, 4, 8)

    # ------------------------------------------------------------ los sprites
    def sube_dibujo(self, patron, hl):
        """0x63A4."""
        self.copia(0x1800 + 8 * patron, hl, 32)

    def sprites(self, r):
        """0x7465: de las fichas a la tabla de atributos."""
        if r(0xE016) == 2 or r(0xE114) == 0x1C:
            o = [r(0xE110 + 16 * i + k) for i in range(20) for k in range(4)] + [0xD0] * 0x30
        else:
            o = [r(0xE120 + 16 * i + k) for i in range(24) for k in range(4)] + [r(0xE110 + k) for k in range(4)] + [r(0xE0E2 + k) for k in range(8)] + [0xD0] * 0x20
        self.v[SAT:SAT + len(o)] = bytes(o)

    # ------------------------------------------------------------ el recuento
    def calificacion(self, r):
        """0x728A."""
        self.macizo(0x3840, 0, 22, 24)
        n = r(0xE018) | r(0xE019) << 8
        i = 0 if n < 60 else 1 if n < 180 else 2 if n < 200 else 3 if n < 230 else 4
        self.texto(0x38A8, 0x73C5 + 10 * i, 10)
        self.texto(0x38E4, 0x73A1, 18)

    def quita_cuenta(self, r):
        """0x72F8."""
        self.rellena(0x3831, 0, 4)

    def sin_premio(self, r):
        """0x7306."""
        self.texto(0x38E4, 0x73B3, 18)

    def especial(self, r):
        """0x7328."""
        self.rellena(0x38E4, 0, 18)
        self.texto(0x38E6, 0x73F7, 13)
        self.copia(0x3926, 0x7404, 12)
