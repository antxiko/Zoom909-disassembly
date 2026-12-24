"""Lo que se comprueba ejecutando el cartucho. Hace falta la BIOS (tools/maquina.py): sin ella, falla."""
import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import espejo  # noqa: E402
import imagenes  # noqa: E402
import jugador  # noqa: E402
import sonidos  # noqa: E402
from maquina import ESCENA, ESTADO, GASTO, SEGUNDOS, VUELTA, Maquina  # noqa: E402

ACIERTOS = 0xE018


def partida(n):
    return jugador.lee(os.path.join(RAIZ, "tools", "partidas", n + ".txt"))


def escena(e):
    """Hasta esa escena por el camino del juego, adelantando el reloj."""
    m = Maquina()
    m.enciende()
    m.empieza()
    while m.mem[ESCENA] != e:
        m.mem[SEGUNDOS], m.mem[GASTO] = 65, 0
        m.vueltas(200)
        while m.mem[ESTADO] & 0x1C or m.mem[0xE114] == 0x1C:
            m.vueltas(5)
    if e == 3:
        while not m.mem[0xE26D] & 1:
            m.mem[GASTO] = 0
            m.vueltas(1)
    return m


class Partidas(unittest.TestCase):
    """Con las teclas y sin tocar la memoria."""

    def juega(self, n):
        m = espejo.Espejo()
        m.enciende()
        self.assertEqual(m.distintos(), [])
        n, malos = espejo.coteja(jugador.repite(m, partida(n)), m)
        self.assertEqual(malos, 0)
        return m, n

    def test_larga(self):
        m, n = self.juega("larga")
        self.assertEqual((m.mem[VUELTA], m.puntos(), n), LARGA)

    def test_crazy(self):
        m, n = self.juega("crazy")
        self.assertEqual((m.mem[VUELTA], m.puntos()), (1, 1033700))

    def test_huye(self):
        m, n = self.juega("huye")
        self.assertEqual(m.mem[VUELTA], 1)
        self.assertIn(0x7306, m.hechas)                                # "SORRY NO BONUS!"

    def test_titulo_y_muestras(self):
        m = espejo.Espejo()
        n, malos = espejo.coteja(espejo.titulo(m, 6000), m)
        self.assertEqual((n, malos), (6000, 0))

    def test_sin_tocar_nada(self):
        m = espejo.Espejo()
        m.enciende()
        m.empieza()
        for _ in range(3000):
            m.vueltas(1)
            self.assertEqual(m.distintos(), [])
            if not m.mem[ESTADO] & 0x80:
                break
        self.assertTrue({0xE60A, 0x499D} <= m.hechas)                  # GAME OVER y EMPTY


class Reglas(unittest.TestCase):
    """Con la memoria tocada para llegar antes."""

    def test_calificaciones(self):
        m = escena(3)
        g = m.guarda()
        for n, d, especial in ((0, 0x73C5, 1), (59, 0x73C5, 1), (60, 0x73CF, 0), (179, 0x73CF, 0), (180, 0x73D9, 0), (199, 0x73D9, 0), (200, 0x73E3, 0), (229, 0x73E3, 0), (230, 0x73ED, 0), (300, 0x73ED, 0)):
            m.recupera(g)
            m.mem[ACIERTOS], m.mem[ACIERTOS + 1], m.mem[0xE26A] = n & 255, n >> 8, 6
            m.mem[0xE265] |= 1
            m.hasta(0x4E14)
            p, queda = m.puntos(), 64 - m.mem[GASTO]
            m.hasta(0x72C6)
            self.assertEqual(m.z.hl, d, n)
            m.hasta(0x7350)
            # una raya de mas: la cuenta llega hasta pasarse de 64
            self.assertEqual(m.puntos() - p, 50 * (n + queda) + 1000000 * especial, n)

    def test_espacio_siempre_100(self):
        for rumbo, vale in ((0, 100), (5, 500), (10, 100)):
            m = escena(2)
            m.vueltas(90)
            m.mem[0xE115] |= 2
            m.mem[0xE13E], m.mem[0xE13F], m.mem[0xE119], m.mem[0xE112] = 60, 10, rumbo, 4 * rumbo
            p, h = m.puntos(), m.w(ACIERTOS)
            for k in range(400):
                for a in range(0xE160, 0xE250, 16):
                    if a != 0xE180:
                        m.mem[a], m.mem[a + 4] = 0xD8, 0
                if m.mem[0xE184] != 9:
                    m.mem[0xE184], m.mem[0xE185] = 9, 0
                elif k > 5:
                    m.mem[0xE180] = m.mem[0xE181] = 0x58
                m.vueltas(1)
                if m.w(ACIERTOS) != h:
                    break
            self.assertEqual(m.puntos() - p, vale, rumbo)

    def test_bolas_no_chocan(self):
        m = escena(3)
        for a in range(0xE180, 0xE1C0, 16):
            m.mem[a + 4] = 0
        for _ in range(200):
            m.mem[0xE07E] &= 0xFE
            for i in range(15, 21):
                if m.mem[0xE114 + 16 * i] == 0x19:
                    m.mem[0xE110 + 16 * i], m.mem[0xE111 + 16 * i] = m.mem[0xE110], m.mem[0xE111]
            m.mem[GASTO] = 0
            m.vueltas(1)
        self.assertEqual(m.mem[0xE114], 1)

    def test_caminos(self):
        """Los 26 dibujados, contra el cartucho."""
        for e, cuales in ((0, range(16)), (3, range(16, 26))):
            m = escena(e)
            g, r = m.guarda(), m.mem
            for c in cuales:
                m.recupera(g)
                for a in range(0xE140, 0xE250):
                    r[a] = 0
                for a in range(0xE180, 0xE250, 16):
                    r[a] = 0xD8
                r[0xE07E], r[0xE0F4], r[0xE184], r[0xE0F0] = 2, c, 6, 0
                m.hasta(0x67BD)
                y, x, t = r[0xE180], r[0xE181], []
                while m.hasta(0x67CA, 0x67E3, 0x61E6) == 0x67CA:
                    r[GASTO], r[0xE110] = 0, 0x90 if e else 0x20
                    t.append((r[0xE180], r[0xE181] + (8 if r[0xE185] & 0x40 else 0) & 255))
                s = [q[:2] for q in imagenes.camino(c, y, x)]
                u = [[q for i, q in enumerate(w) if not i or q != w[i - 1]] for w in (t, s)]
                n = min(map(len, u))
                self.assertGreater(n, 10, c)
                self.assertEqual(u[0][:n], u[1][:n], c)

    def test_voz_muda(self):
        """La segunda voz de la musica de la nave nodriza se queda en la nota de duracion cero."""
        m = sonidos.Motor()
        m.mem[0xEAC0] = 0x8C
        for _ in range(3600):
            for reg, _v in m.cuadro():
                self.assertNotIn(reg, (2, 3))
        self.assertEqual(m.mem[0xEAE7] | m.mem[0xEAE8] << 8, 0xB9EC)


LARGA = (8, 1155100, 116644)

if __name__ == "__main__":
    unittest.main()
