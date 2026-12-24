"""La ROM de Zoom 909 y sus tablas."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(RAIZ, "zoom909.rom"), "rb") as _f:
    ROM = _f.read()


def b(a):
    return ROM[a - 0x4000]


def W(a):
    return b(a) | b(a + 1) << 8


def B(a, n):
    return ROM[a - 0x4000:a - 0x4000 + n]
