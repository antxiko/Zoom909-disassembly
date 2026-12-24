"""Recorre las partituras del motor de sonido: de cada sonido, sus voces y los bytes que lee cada una. No ejecuta nada."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from formatos import W, b  # noqa: E402

PARAMETROS = {0: 1, 1: 1, 2: 0, 3: 0, 4: 1, 5: 2, 6: 0, 7: 0, 8: 0, 9: 0, 10: 2, 11: 0, 12: 4, 13: 0, 14: 1, 15: 0}   # ordenes E0 a EF (0xB65F)
VOLUMENES = 0xBE58


def cabeceras():
    """{numero: cabecera}: la que cada rutina de 0xB2D6 pone en HL. El 91 no lleva."""
    o = {}
    for i in range(14):
        a = W(0xB2D6 + 2 * i)
        while not (b(a) == 0x21 and b(a + 2) >= 0xB8 and b(a + 3) == 0x11):
            a += 1
        o[b(0xB2C7 + i)] = W(a + 1)
    return o


def lee_voz(p, marcas):
    """{direccion: cuantos bytes} de una partitura, siguiendo saltos, llamadas y repeticiones."""
    o, st = {}, [(p, marcas & 8, marcas & 32)]
    while st:
        p, suelto, desliza = st.pop()
        while p not in o:
            c = b(p)
            if c >= 0xE0:
                k = c & 31
                n = 1 + PARAMETROS[k]
                o[p] = n
                suelto = 1 if k == 8 else 0 if k == 9 else suelto
                desliza = 1 if k == 6 else 0 if k == 7 else desliza
                if k in (2, 11, 13, 15):
                    break
                if k == 5:
                    p = W(p + 1)
                    continue
                if k in (10, 12):
                    st.append((W(p + (1 if k == 10 else 3)), suelto, desliza))
            elif suelto:
                n = 5 if desliza else 3
            elif c < 0x80:
                n = 1
            else:
                n = 2 if desliza else 1
                if desliza or b(p + n) < 0x80:
                    n += 1
            o[p] = n
            p += n
    return o


def mapa():
    v = {}
    for c in cabeceras().values():
        for i in range(b(c)):
            v.update(lee_voz(W(c + 1 + 9 * i + 3), b(c + 1 + 9 * i)))
    return v
