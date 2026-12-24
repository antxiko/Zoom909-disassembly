"""Lo que se comprueba leyendo la ROM y el listado, sin ejecutar el juego. Sin numpy ni PIL."""
import json
import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import partituras as P  # noqa: E402
from formatos import B, ROM, W, b  # noqa: E402


def lee(*r):
    with open(os.path.join(RAIZ, *r), encoding="utf-8") as f:
        return f.read()


def texto(a, n):
    """Las letras del cartucho en ASCII: 61 a 6A son cifras y dos puntos, 5B a 5F, la (C) y SEGA."""
    t = "".join(chr(c) for c in B(a, n))
    for x, y in (("[@\\]^_", "(C) SEGA"), ("j", ":"), ("n", "!"), ("Q", '"'), ("@", " ")):
        t = t.replace(x, y)
    return "".join(chr(ord(c) - 0x30) if "`" <= c <= "i" else c for c in t).strip()


class Listado(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.asm = lee("src", "zoom909.asm")
        cls.notas = lee("src", "zoom909.notes")
        cls.traza = json.loads(lee("work", "zoom909.trace.json"))
        cls.ins = {}
        for ln in cls.asm.splitlines():
            m = re.match(r"\t(?!def)([^;]*);([0-9a-f]{4})\b(.*)", ln)
            if m:
                cls.ins[int(m.group(2), 16)] = (m.group(1).strip(), m.group(3).strip())

    def test_cobertura(self):
        cod = sum(z - a for k, a, z in self.traza["blocks"] if k == "c")
        self.assertEqual((cod, 0x8000 - cod), (13091, 19677))
        self.assertEqual(len(self.ins), 6092)
        self.assertGreater(sum(";" in c for _, c in self.ins.values()) / len(self.ins), 0.50)

    def test_datos_sin_huecos_ni_pisados(self):
        v = [0] * 0x8000
        rangos = [(a, z) for k, a, z in self.traza["blocks"] if k == "c"] + [(int(a, 16), int(z, 16)) for a, z in re.findall(r"^D 0x(\w+) 0x(\w+)", self.notas, re.M)]
        for a, z in rangos:
            for i in range(a, z):
                v[i - 0x4000] += 1
        self.assertEqual([hex(i + 0x4000) for i, n in enumerate(v) if n != 1], [])

    def test_quien_firma(self):
        self.assertEqual(texto(0x4515, 25), "ORIGINAL GAME:(C) SEGA 1982")
        self.assertEqual(texto(0x452E, 29), "REPROGRAMMED GAME:(C) SEGA 1985")
        for x in (b"PONY", b"CANYON", b"BUCK", b"ROGERS"):
            self.assertNotIn(x, ROM)

    def test_textos(self):
        self.assertEqual([texto(0x73C5 + 10 * i, 10) for i in range(5)], ["CRAZY!", "FAIR!", "GOOD!", "VERY GOOD!", "SPLENDID!"])
        self.assertEqual((texto(0x73F7, 13), texto(0x73B3, 18), texto(0x4A1F, 12)), ("SPECIAL BONUS", "SORRY NO BONUS!", "ROUND UP!!"))

    def test_niveles(self):
        self.assertEqual([B(0x4DA6 + 6 * i, 6).hex(" ") for i in range(7)], [
            "02 09 70 04 03 02", "03 09 70 03 02 02", "03 0e 70 03 02 02", "04 0e 70 03 02 02", "04 13 70 03 02 02", "04 13 70 03 01 01", "04 14 70 02 01 01"])

    def test_premios(self):
        v = [10 * int(B(0x5140 + 3 * i, 3)[::-1].hex()) for i in range(7)]
        self.assertEqual(v, [100, 200, 500, 1000, 3000, 50, 1000000])

    def test_todo_llega_a_la_vez(self):
        """Suelo, postes y muros tardan 68 cuadros del horizonte a la nave."""
        self.assertEqual((17 * 4, 34 * 2, 17 * 4), (68, 68, 68))
        self.assertEqual(((0x793B - 0x7919) // 2, (0x79C5 - 0x795F) // 3, (0x7BF6 - 0x7AF7) // 15), (17, 34, 17))

    def test_caminos(self):
        fin = 0x8863
        for i in range(26):
            self.assertIn(b(W(0x8CA2 + 3 * i)), (0, 1, 2, 3, 4))
        u = set()
        for i in range(26):
            a, n = W(0x8CA2 + 3 * i), b(0x8CA4 + 3 * i)
            u |= set(range(a, a + 6 * n))
        self.assertEqual((min(u), max(u) + 1, len(u)), (fin, 0x8C9B, 0x8C9B - fin))

    def test_sin_uso(self):
        """Ninguna instruccion nombra las direcciones de lo que damos por sobrante."""
        for a, z in ((0x4DA1, 0x4DA6), (0x490A, 0x490F), (0x5A1F, 0x5A24), (0x5C9C, 0x5CA4), (0x86DF, 0x86E5), (0x8775, 0x877F), (0x8C9B, 0x8CA2), (0x932A, 0x938A), (0xB25A, 0xB25E),
                     (0xB77B, 0xB78E), (0xB83F, 0xB85C), (0x4BF2, 0x4C00), (0x51CB, 0x51D3), (0x6206, 0x6229)):
            n = [hex(d) for d, (t, _) in self.ins.items() for x in re.findall(r"0([0-9a-f]{4})h", t) if a <= int(x, 16) < z and not a <= d < z]
            self.assertEqual(n, [], hex(a))

    def test_nadie_pide_88_ni_91(self):
        """Todos los numeros que llegan a 0xEAC0 desde el juego."""
        p = {int(x, 16) for d, (t, _) in self.ins.items() if d < 0x7434 for x in re.findall(r"^ld a,0(8[1-f]|9[01])h$", t)}
        self.assertFalse(p & {0x91}, p)
        self.assertEqual([hex(d) for d, (t, _) in self.ins.items() if t == "ld a,088h"], ["0x67a4", "0x67a9"])      # ahi es una linea de la pantalla

    def test_restos_de_otro_chip(self):
        self.assertEqual(B(0xB78A, 4).hex(), "9fbfdfff")

    def test_sonidos(self):
        self.assertEqual(sorted(P.cabeceras()), [0x81, 0x82] + list(range(0x85, 0x91)))
        self.assertEqual(b(0xB9EB), 0)
        self.assertEqual(W(0xB8FE + 1 + 9 + 3), 0xB9EB)

    def test_no_quedan_nombres_de_otros(self):
        for f in ("src/zoom909.notes", "Makefile", "work/INFORME-WEB.md", "tools/escenas.py", "tools/pinta.py", "tools/maquina.py", "tools/maquina.c", "tools/formatos.py", "tools/sonidos.py",
                  "tools/imagenes.py", "tools/jugador.py", "tools/espejo.py", "tools/partituras.py"):
            t = lee(*f.split("/")).lower()
            for x in ("hal lab", "butamaru", "circuito", "edificio", "pinguino", "golf", "swing", "conso" + "la", "conso" + "le"):
                self.assertNotIn(x, t, f)


if __name__ == "__main__":
    unittest.main()
