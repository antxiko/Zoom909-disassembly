#!/usr/bin/env python3
"""Juega solo, buscando en copias de la maquina: prueba direcciones durante un rato y se queda con la que mas suma. Lo que sale es una
lista de teclas (cuadros y bits de 0xE008) que repite.py vuelve a jugar desde el titulo, solo con el teclado y sin tocar la memoria.

    jugador.py salida.txt vueltas modo semilla       modo: puntos, crazy (menos de 60 aciertos), huye (no tira a la nave nodriza), o un tope de aciertos
"""
import random
import sys

from maquina import ESCENA, ESTADO, GASTO, VUELTA, Maquina

A, B, I, D, MOTOR, TIRO = 1, 2, 4, 8, 16, 32
RUMBOS = [0, A, B, I, D, A | I, A | D, B | I, B | D]
ESPACIO = [0, I, D, MOTOR, I | MOTOR, D | MOTOR]
PASO = 8


class Jugador:
    def __init__(self, vueltas, modo, semilla=1):
        self.m, self.vueltas, self.modo, self.azar = Maquina(), vueltas, modo, random.Random(semilla)
        self.tope = {"puntos": 9999, "huye": 9999, "crazy": 59}.get(modo) or int(modo)
        self.teclas = []
        self.notas = []

    def valor(self):
        """Puntos, aciertos, combustible y la nave nodriza."""
        m = self.m
        ac = m.w(0xE018)
        v = m.puntos() + 25 * (64 - m.mem[GASTO])
        falta = self.tope - ac
        v += 120 * ac if falta > 0 else 120 * self.tope - 3000 * (-falta)
        if m.mem[ESTADO] & 4 or m.mem[0xE114] in (0x10, 0x12):
            v -= 6000
        muro = m.mem[0xE0BC] or m.mem[0xE0BB]                          # el lado que deja libre el muro que viene
        if m.mem[ESCENA] == 0 and muro in (1, 3, 5, 7):
            x = m.mem[0xE111]
            v -= 30 * max(0, 92 - x if muro & 4 else x - 84)
        if m.mem[ESCENA] == 3:
            n = 0xE260
            todos = m.mem[n + 13] & 0xF0 == 0xF0
            v += m.mem[n + 10] * (250 if todos else -150) if m.mem[n + 4] else 0
            v += 2000 if m.mem[n + 5] & 1 else 0
        return v

    def decide(self):
        m, z = self.m, self.azar
        espacio = m.mem[ESCENA] == 2
        dirs = ESPACIO if espacio else RUMBOS
        # cerca del tope de aciertos se deja de tirar, salvo contra la nave nodriza
        tiro = TIRO if m.w(0xE018) < self.tope - 2 or m.mem[ESCENA] == 3 else 0
        if self.modo == "huye" and m.mem[ESCENA] == 3:
            tiro = 0
        e = m.guarda_corto()
        mejor = None
        for a in dirs:
            segundas = [a, 0] + [z.choice(dirs) for _ in range(3 if not espacio else 4)]
            fuegos = [tiro] if tiro and self.tope > 1000 else {tiro, 0}
            for c in segundas:
                for t in fuegos:
                    m.recupera_corto(e)
                    m.pulsa_bits(a | t)
                    m.vueltas(PASO)
                    m.pulsa_bits(c | t)
                    m.vueltas(14)
                    v = self.valor()
                    m.pulsa_bits(t)
                    m.vueltas(34)
                    v = 0.3 * v + 0.7 * self.valor() + z.random()
                    if mejor is None or v > mejor[0]:
                        mejor = (v, a | t)
        m.recupera_corto(e)
        return mejor[1]

    def anda(self, n, bits):
        self.m.pulsa_bits(bits)
        self.m.vueltas(n)
        if self.teclas and self.teclas[-1][1] == bits:
            self.teclas[-1][0] += n
        else:
            self.teclas.append([n, bits])

    def juega(self, salida):
        m = self.m
        m.enciende()
        m.empieza()
        antes = None
        while m.mem[VUELTA] < self.vueltas and m.mem[ESTADO] & 0x80:
            e = (m.mem[VUELTA], m.mem[ESCENA], m.mem[ESTADO] & 0x1C)
            if e != antes:
                self.notas.append("# cuadro %d: vuelta %d, escena %d, estado %02X, %d puntos, %d aciertos, %d rayas gastadas" % (m.cuadro, e[0] + 1, e[1], e[2], m.puntos(), m.w(0xE018), m.mem[GASTO]))
                print(self.notas[-1], flush=True)
                antes = e
                self.guarda(salida)
            if m.mem[ESTADO] & 0x1C or not m.mem[ESTADO] & 2 or m.mem[0xE114] not in (1, 2):
                self.anda(4, 0)
            else:
                self.anda(PASO, self.decide())
        self.anda(60, 0)
        self.guarda(salida)
        print("fin:", m.puntos(), "puntos", m.cuadro)

    def guarda(self, salida):
        with open(salida, "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(self.notas) + "\n" + "\n".join("%d %d" % tuple(t) for t in self.teclas) + "\n")


def lee(fichero):
    with open(fichero, encoding="utf-8") as f:
        return [tuple(int(x) for x in ln.split()) for ln in f if ln.strip() and ln[0] != "#"]


def repite(m, teclas):
    """Desde el titulo, con esas teclas. Un paso por cuadro: devuelve los bits apretados."""
    m.empieza()
    for n, v in teclas:
        m.pulsa_bits(v)
        for _ in range(n):
            m.vueltas(1)
            yield v


if __name__ == "__main__":
    Jugador(int(sys.argv[2]), sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 1).juega(sys.argv[1])
