#!/usr/bin/env python3
"""Las imagenes que no son partida, dibujadas desde la ROM con tools/pinta.py: aqui no se ejecuta el cartucho. imagenes.py [carpeta]"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vdp  # noqa: E402
from formatos import B, W, b  # noqa: E402
from pinta import Pintor, fc  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

SALE = "work/web"
REGS = bytes([2, 0xE2, 0x0E, 0xFF, 3, 0x76, 3, 0])                      # 0x4058, con R1 y R7 como en la partida
GRIS = (40, 40, 40)


class Datos(dict):
    """La RAM que hace falta, dicha a mano: lo que no se diga vale 0."""

    def __call__(self, a):
        return self.get(a, 0)

    def pon(self, a, *v):
        for i, x in enumerate(v):
            self[a + i] = x
        return self


def guarda(im, nombre, amplia=1):
    im = im.convert("RGB")
    if amplia > 1:
        im = im.resize((im.width * amplia, im.height * amplia), Image.NEAREST)
    im.save(os.path.join(SALE, nombre))
    print(nombre, im.size)


def pantalla(p, sprites=True, regs=REGS):
    return vdp.imagen(bytes(p.v), regs, 1, sprites).convert("RGB")


def rotula(d, xy, t, c=(230, 230, 230)):
    d.text(xy, t, fill=c)


def escena(e, vuelta=0, pasos=70, nave=True, jugadores=1):
    """La escena montada y con sus animaciones corridas `pasos` cuadros."""
    p, r = Pintor(), Datos()
    r[0xE016], r[0xE017], r[0xE091], r[0xE00E] = e, vuelta, 0x30, 0x80
    col = B(0x44E5 if vuelta else 0x44EA, 5)
    r.pon(0xE029, *col)
    p.letras(r)
    p.sprites_de_escena(e)
    p.dibujos_del_fondo(r)
    p.fondo(e)
    p.sube_deposito(r)
    p.deposito(r)
    p.pinta_panel(r)
    p.aciertos(r)
    p.panel_derecho(r)
    p.vuelta(r)
    r.pon(0xE030, 0x80).pon(0xE003, 0x80)
    p.marcador(r)
    r.pon(0xE0A5, *B(0x46BB, 7)).pon(0xE0AC, *B(0x46C2, 8)).pon(0xE0B4, *B(0x46CA, 7))
    for _ in range(pasos):
        anima(p, r)
    if nave and e != 2:
        for i in range(3):
            r.pon(0xE110 + 16 * i, *B(0x5B9E + 4 * i, 4))
        r.pon(0xE0E2, *(B(0x5B8E, 8) if e < 2 else B(0x5B96, 8)))
    elif nave:
        r.pon(0xE110, *B(0x5BC2, 4))
    for i in range(3 if e != 2 else 1, 25):
        r[0xE110 + 16 * i] = 0xD8
    if e == 2:
        p.rejilla(r)
    p.sprites(r)
    return p, r


def anima(p, r):
    """0x51F9, 0x5255 y 0x52C7: las cuentas y los indices de las animaciones."""
    e = r(0xE016)
    if e < 2:
        r[0xE0A5] -= 1
        toca = r(0xE0A5) == 0
        if toca:
            r[0xE0A5] = 4
            p.suelo(r)
            for i in range(6):
                r[0xE0A6 + i] = (r(0xE0A6 + i) + 2) % 0x22
        if e == 0 and not r(0xE0A5) & 1:
            p.postes(r)
            for i in range(6):
                r[0xE0B5 + i] = (r(0xE0B5 + i) + 3) % 0x66
    if e == 1:
        r[0xE0AC] -= 1
        if r(0xE0AC) == 0:
            r[0xE0AC] = 8
            if r(0xE0B3) == 1 and r(0xE0AD) == 0x0C:
                r.pon(0xE0AF, 0, 2)
                r[0xE0B3] = 2
            elif r(0xE0B3) == 2 and r(0xE0AD) == 0x18:
                r.pon(0xE0B1, 0, 2)
                r[0xE0B3] = 0
            p.cielo(r)
            for i in range(6):
                r[0xE0AD + i] = (r(0xE0AD + i) + 2) % 0x24


# ------------------------------------------------------------ sprites sueltos
def dibujo(p, piezas, ancho, alto, fondo=GRIS, doble=False):
    """[(linea, columna, patron, color)] sobre un fondo liso; el primero, encima."""
    im = Image.new("RGB", (ancho, alto), fondo)
    k = 2 if doble else 1
    for y, x, pat, col in reversed(piezas):
        if not col:
            continue
        for q in range(32):
            v = p.v[0x1800 + 8 * (pat & 0xFC) + q]
            for i in range(8):
                if v & 0x80 >> i:
                    for dy in range(k):
                        for dx in range(k):
                            px, py = x + (q // 16 * 8 + i) * k + dx, y + q % 16 * k + dy
                            if 0 <= px < ancho and 0 <= py < alto:
                                im.putpixel((px, py), vdp.PALETA[col])
    return im


def con_sprites_de(e, sueltos=()):
    p = Pintor()
    p.sprites_de_escena(e)
    for patron, hl in sueltos:
        p.sube_dibujo(patron, hl)
    return p


def tira(ims, sep=4, fondo=GRIS):
    o = Image.new("RGB", (sum(i.width for i in ims) + sep * (len(ims) + 1), max(i.height for i in ims) + 2 * sep), fondo)
    x = sep
    for i in ims:
        o.paste(i, (x, sep))
        x += i.width + sep
    return o


def apila(ims, sep=4, fondo=GRIS):
    o = Image.new("RGB", (max(i.width for i in ims), sum(i.height for i in ims) + sep * (len(ims) - 1)), fondo)
    y = 0
    for i in ims:
        o.paste(i, (0, y))
        y += i.height + sep
    return o


def ancha(p, tabla, tam, col):
    """0x62E0: uno o dos sprites, segun el tamano."""
    q = W(tabla + 2 * tam)
    n = b(q)
    return dibujo(p, [(0, 16 * i if n > 1 else 8, b(q + 1 + i), col) for i in range(n)], 32, 16)


def anim(nombre, ims, cuadros, amplia=4):
    """Un GIF de imagenes (iguales de tamano) con los cuadros del MSX que dura cada una."""
    g = vdp.Gif()
    for im, n in zip(ims, cuadros if isinstance(cuadros, (list, tuple)) else [cuadros] * len(ims)):
        g.pon(im.convert("RGB").resize((im.width * amplia, im.height * amplia), Image.NEAREST).quantize(32, dither=0), n)
    g.guarda(os.path.join(SALE, nombre))
    print(nombre, len(ims), "imagenes")


# ------------------------------------------------------------ cada imagen
def titulo():
    p, r = Pintor(), Datos()
    p.dibujos_del_titulo(r)
    r[0xE0C9] = 10
    p.abre_rotulo(r)
    p.letras_del_titulo(r)
    p.play_1(r)
    p.play_2(r)
    guarda(pantalla(p, False), "titulo.png", 2)


def escenas():
    for e, n in enumerate(("trinchera", "llanura", "espacio", "nodriza")):
        for v in (0, 1):
            if e > 1 and v:
                continue
            p, r = escena(e, v, 203)
            if e == 3:
                p.bloque(0x3986, 0x8693, 4, 10)
                for i in range(4):
                    r.pon(0xE1C0 + 16 * i, *B((0x5F99, 0x5FAE, 0x5FC3, 0x5FD8)[i], 4))
                    r[0xE1C3 + 16 * i] = 15
                p.sprites(r)
            guarda(pantalla(p), "escena_%d_%s%s.png" % (e, n, "_vuelta_2" if v else ""), 2)


def muros():
    ims = []
    for k in range(17):
        p, r = escena(0, 0, 203, nave=False)
        c = 0x7C56 + 24 * (k % 3)
        r.pon(0xE0BD, 15 * k).pon(0xE0FC, c & 255, c >> 8).pon(0xE0FE, b(c + 10)).pon(0xE0BC, 1 if k < 16 else 9)
        p.muro(r)
        ims.append(pantalla(p, False).crop((0, 56, 192, 192)))
    o = Image.new("RGB", (6 * 196, 3 * 140), GRIS)
    for i, im in enumerate(ims):
        o.paste(im, (i % 6 * 196, i // 6 * 140))
    guarda(o, "muros_17_tamanos.png")
    # los cinco tamanos en los que un tiro choca
    ims = []
    for v in (0, 1):
        for lado in (1, 5, 9):
            p, r = escena(0, v, 203, nave=False)
            c = (0x7BF6 if v else 0x7C56) + 24 * (15 % 3)
            r.pon(0xE0BD, 0xE1).pon(0xE0FC, c & 255, c >> 8).pon(0xE0FE, b(c + 10)).pon(0xE0BC, lado)
            p.muro(r)
            ims.append(pantalla(p, False).crop((0, 56, 192, 192)))
    guarda(apila([tira(ims[:3]), tira(ims[3:])]), "muros_lados_y_vueltas.png")


def franjas():
    """Lo unico que se mueve en el suelo: los colores de cinco parejas de caracteres."""
    ims = []
    for n in range(17):
        p, r = escena(1, 0, 136 + 4 * n, nave=False)
        ims.append(pantalla(p, False).crop((0, 128, 192, 192)))
    anim("anim_suelo.gif", ims, 4, 2)
    o = Image.new("RGB", (17 * 34, 64 * 3), GRIS)
    for n, im in enumerate(ims):
        o.paste(im.crop((0, 0, 32, 64)).resize((32, 192), Image.NEAREST), (34 * n, 0))
    guarda(o, "suelo_17_pasos.png", 2)
    ims = []
    for n in range(18):
        p, r = escena(1, 0, 288 + 8 * n, nave=False)
        ims.append(pantalla(p, False).crop((0, 16, 192, 64)))
    anim("anim_cielo.gif", ims, 8, 2)
    ims = []
    for n in range(34):
        p, r = escena(0, 0, 136 + 2 * n, nave=False)
        ims.append(pantalla(p, False).crop((0, 56, 192, 192)))
    anim("anim_postes.gif", ims, 2, 2)


def rejilla():
    ims = []
    for k in range(8):
        p, r = escena(2, 0, 0, nave=False)
        r[0xE0BF], r[0xE0C0] = k, k
        p.rejilla(r)
        ims.append(pantalla(p, False).crop((0, 16, 64, 80)))
    anim("anim_rejilla.gif", ims, 1, 4)
    guarda(tira([i.crop((0, 0, 16, 16)) for i in ims], 2), "rejilla_8_pasos.png", 6)


def cierre():
    ims = []
    for k in range(12):
        p, r = escena(1, 0, 203, nave=False)
        r[0xE0F9] = 0xC0
        for j in range(k + 1):
            r[0xE0EE] = 4 * j
            p.cierre(r)
        r.pon(0xE0BF, 0).pon(0xE0C0, 0)
        p.rejilla(r)
        ims.append(pantalla(p, False).crop((0, 0, 192, 192)))
    guarda(apila([tira(ims[i:i + 6]) for i in (0, 6)]), "cierre_12_pasos.png")


def nave():
    p = con_sprites_de(0)
    base = [tuple(B(0x5B9E + 4 * i, 4)) for i in range(3)]
    def una(lista, motor=10):
        q = [b(lista + 1 + i) for i in range(3)]
        return dibujo(p, [(4, 8, q[0], motor), (4, 0, q[1], 15), (4, 16, q[2], 15)], 32, 24)
    assert [x[1] - 0x50 for x in base] == [8, 0, 16]
    sombra = dibujo(p, [(4, 0, b(0x5B90), 1), (4, 16, b(0x5B94), 1)], 32, 24, (33, 176, 59))
    guarda(tira([una(0x86E5), una(0x86EF), una(0x86EA), sombra]), "nave.png", 4)
    anim("anim_motor.gif", [una(0x86E5, c) for c in B(0x647C, 3)], 3)
    # el despegue: 0x613D
    ims = []
    for i in range(5):
        q = W(0x613D + 2 * i)
        n = b(q)
        ims.append(dibujo(p, [(0, x, b(q + 1 + k), 15 if n == 1 else (10 if k == 0 else 15)) for k, x in enumerate((8, 0, 16)[:n])] if n > 1 else [(0, 8, b(q + 1), 15)], 32, 20))
    guarda(tira(ims), "despegue.png", 4)
    # la explosion: tres piezas al doble de grandes, 0x5E71 y 0x5E99
    ims = []
    for lista, colores in ((0x5E62, B(0x5E67 + 1, 3)), (0x5E6C, (15, 15, 15))):
        q = [(b(lista + 1 + i), colores[i]) for i in range(3)]
        pos = [(base[i][0] + (b(0x5E99 + 2 * i) ^ 0x80) - 0x80 - 0x90, base[i][1] + (b(0x5E9A + 2 * i) ^ 0x80) - 0x80 - 0x38) for i in range(3)]
        ims.append(dibujo(p, [(pos[i][0], pos[i][1], q[i][0], q[i][1]) for i in range(3)], 72, 48, doble=True))
    guarda(tira(ims), "explosion_nave.png", 3)


def nave_espacio():
    p = con_sprites_de(2)
    ims, llamas = [], []
    for k in range(16):
        n = (24, 24, b(0x8705 + k), 15)
        ims.append(dibujo(p, [n], 64, 64).crop((20, 20, 44, 44)))
        y, x = b(0x6029 + 2 * k) - 0x58 + 24, b(0x602A + 2 * k) - 0x58 + 24
        llamas.append(dibujo(p, [n, (y, x, b(0x6011 + k), b(0x6022 + k % 7))], 64, 64).crop((8, 8, 56, 56)))
    guarda(tira(ims[:8], 2), "nave_espacio_1.png", 3)
    guarda(apila([tira(ims[:8], 2), tira(ims[8:], 2)]), "nave_espacio_16_rumbos.png", 3)
    os.remove(os.path.join(SALE, "nave_espacio_1.png"))
    anim("anim_nave_gira.gif", llamas, 5)
    ims = [dibujo(p, [(24, 24, b(0x8705), 15), (b(0x6029) - 0x58 + 24, b(0x602A) - 0x58 + 24, b(0x6011), c)], 64, 64).crop((8, 8, 56, 56)) for c in B(0x6022, 7)]
    anim("anim_llama.gif", ims, 1)
    ims = [dibujo(p, [(0, 0, b(0x8705), c)], 16, 16) for c in B(0x6480, 3)]
    anim("anim_nave_con_potencia.gif", ims, 1, 6)
    ims = [dibujo(p, [(0, 0, q, c)], 16, 16) for q, c in zip([b(0x5F78 + i // 9) for i in range(36)], [b(0x5F81 + i % 4) for i in range(36)])]
    anim("anim_explosion_nave_espacio.gif", ims, 1, 6)


def enemigos():
    p = con_sprites_de(0)
    filas = []
    for t, tabla, c1, c2 in ((5, 0x8715, b(0x44EA), b(0x44E5)), (6, 0x8735, 7, 7), (7, 0x8755, b(0x44EB), b(0x44E6))):
        f = [ancha(p, tabla, k, c1) for k in range(5)]
        if c2 != c1:
            f.append(ancha(p, tabla, 4, c2))
        filas.append(tira(f))
        anim("anim_enemigo_%d.gif" % t, [ancha(p, tabla, k, c1) for k in range(5)], [18, 18, 12, 12, 12])
    guarda(apila(filas), "enemigos_5_6_7.png", 3)
    # las explosiones por tamano: 0x877F
    filas = []
    for k in (2, 1, 0):
        q = W(0x877F + 2 * k)
        ims = [dibujo(p, [(0, 0, b(q + 2 + 2 * i), b(q + 3 + 2 * i))], 16, 16) for i in range(3)]
        filas.append(tira(ims))
        anim("anim_explosion_%s.gif" % ("cerca", "media", "lejos")[k], ims, b(q) + 1, 6)
    guarda(tira(filas), "explosiones.png", 4)
    # tiro
    ims = [dibujo(p, [(0, 0, q, 6)], 16, 16) for q in (0x24, 0x28, 0x2C, 0x30, 0x34)]
    guarda(tira(ims), "tiro.png", 4)
    anim("anim_tiro.gif", ims, 7, 6)


def sueltos():
    """El obstaculo y el deposito: 32 bytes que se cambian en la VRAM."""
    filas = []
    for n, tabla, patron, colores in (("obstaculo", 0x6988, 0x68, (6,)), ("deposito", 0x697E, 0x6C, tuple(B(0x5D93, 14)))):
        ims, dur = [], []
        for k in range(4, -1, -1):
            p = con_sprites_de(0, [(patron, W(tabla + 2 * k))])
            ims.append(dibujo(p, [(0, 0, patron, 6 if n == "obstaculo" else 9)], 16, 16))
            dur.append(8)
        filas.append(tira(ims))
        if n == "obstaculo":
            anim("anim_obstaculo.gif", [ims[0]] + ims[2:], 24, 6)     # el segundo se lo salta 0x637E
        else:
            q = []
            for k in (4, 2, 1, 0):
                p = con_sprites_de(0, [(patron, W(tabla + 2 * k))])
                q += [dibujo(p, [(0, 0, patron, colores[(7 * i + k) % 14])], 16, 16) for i in range(6)]
            anim("anim_deposito.gif", q, 4, 6)
    guarda(apila(filas), "obstaculo_y_deposito.png", 4)


def del_espacio():
    p = con_sprites_de(2)
    filas = []
    for t, dib, c in ((9, 0x6DE2, 14), (10, 0x6DEA, 4)):
        ims = [dibujo(p, [(0, 0, b(dib + k), c)], 16, 16) for k in range(8)]
        filas.append(tira(ims))
        anim("anim_enemigo_%d.gif" % t, ims, 11 if t == 10 else 7, 6)
    q = [dibujo(p, [(0, 0, b(0x6DF2 + i % 2), b(0x5D37 + i % 7))], 16, 16) for i in range(14)]
    filas.append(tira(q[:8]))
    anim("anim_enemigo_11.gif", q, 2, 6)
    guarda(apila(filas), "enemigos_del_espacio.png", 4)
    ims = [dibujo(p, [(0, 0, 0x90, c)], 16, 16) for c in B(0x5D93, 14)]
    anim("anim_deposito_espacio.gif", ims, 1, 6)
    ims2 = [dibujo(p, [(0, 0, 0x94, c)], 16, 16) for c in B(0x5D6D, 14)]
    anim("anim_potencia.gif", ims2, 1, 6)
    guarda(tira([ims[3], ims2[3], dibujo(p, [(0, 0, 0x88, 15)], 16, 16), dibujo(p, [(0, 0, 0x8C, 11)], 16, 16)]), "premios_y_tiros_espacio.png", 5)
    ims = [dibujo(p, [(0, 0, b(0x5F73 + i // 9), b(0x5F7D + i % 3))], 16, 16) for i in range(27)]
    anim("anim_explosion_espacio.gif", ims, 1, 6)
    ims = [dibujo(p, [(0, 0, 0x8C, c)], 16, 16) for c in B(0x70D1, 3)]
    anim("anim_tiro_enemigo.gif", ims, 3, 6)


def nodriza():
    r = Datos()
    ims = []
    for t in range(1, 6):                                              # el primero de los seis solo se borra: nunca se pinta
        p, r = escena(3, 0, 0, nave=False)
        q = 0x55DC + 6 * t
        p.bloque(W(q + 2), W(q + 4), b(q + 1), b(q))
        ims.append(pantalla(p, False).crop((0, 32, 192, 152)))
    guarda(apila([tira(ims[:3]), tira(ims[3:])]), "nodriza_llega.png")
    p, r = escena(3, 0, 0, nave=False)
    zona = (40, 88, 152, 136)
    p.bloque(0x3986, 0x8693, 4, 10)
    ims = [pantalla(p, False).crop(zona)]
    r.pon(0xE02E, 0x60, 0xE2).pon(0xE26F, 0x86)
    for v in (0x10, 0x30, 0x70, 0xF0):
        r[0xE26D] = v
        p.puntos_rotos(r)
        ims.append(pantalla(p, False).crop(zona))
    p.estallido(r)
    ims.append(pantalla(p, False).crop(zona))
    guarda(apila([tira(ims[:3]), tira(ims[3:])]), "nodriza_puntos_y_estallido.png", 2)
    p = con_sprites_de(3)
    ims = [dibujo(p, [(0, 0, 0xD0 if i % 2 else 0xD4, b(0x71F7 + i % 13))], 16, 16) for i in range(26)]
    anim("anim_punto_debil.gif", ims, 1, 6)
    ims = [dibujo(p, [(0, 0, b(0x6060 + i // 5), b(0x6059 + i % 5))], 16, 16) for i in range(25)]
    anim("anim_explosion_pequena.gif", ims, 1, 6)
    ims, dur = [], []
    for k in range(4, -1, -1):
        q = 0x8D8B + 3 * k
        ims.append(dibujo(p, [(0, 0, b(q), b(q + 2))], 16, 16))
        dur.append(8)
    anim("anim_bola.gif", ims, dur, 6)
    guarda(tira(ims), "bolas.png", 4)


def camino(i, y, x):
    """0x6147: [(linea, columna, tamano)] cuadro a cuadro del camino i, desde (y, x)."""
    d, n = W(0x8CA2 + 3 * i), b(0x8CA4 + 3 * i)
    con = lambda v: -(v & 0x7F) if v & 0x80 else v                      # noqa: E731
    o = [(y, x, 0)]
    for t in range(n - 1, -1, -1):
        tam, pasos, dy, fy, dx, fx = B(d + 6 * t, 6)
        sy = sx = 0
        for _ in range(pasos):
            # la parte entera lleva signo y magnitud; la fraccion se suma a un byte y lo que rebosa va con ella
            sy = (sy & 255) + fy
            sx = (sx & 255) + fx
            y, x = (y + con(dy + (sy >> 8) & 255)) & 255, (x + con(dx + (sx >> 8) & 255)) & 255
            if y < 0x10 or x < 0x0C or x >= 0xA8:
                return o
            o.append((y, x, tam))
    return o


COLOR_TAM = [(84, 85, 237), (66, 235, 245), (94, 220, 120), (230, 206, 128), (255, 121, 120)]


def caminos():
    for n, cual, y, x in (("caminos_trinchera_y_llanura.png", range(16), 0x76, 0x59), ("caminos_nodriza.png", range(16, 26), 0x68, 0x50)):
        ims = []
        for i in cual:
            im = Image.new("RGB", (192, 192), (0, 0, 0))
            d = ImageDraw.Draw(im)
            d.rectangle((0, 16, 191, 191), outline=(70, 70, 70))
            pts = [(q[1] + 8, q[0] + 8, q[2]) for q in camino(i, y, x)]
            for a, c in zip(pts, pts[1:]):
                d.line((a[0], a[1], c[0], c[1]), fill=COLOR_TAM[c[2]])
            for a in pts[::6]:
                k = 1 + a[2]
                d.ellipse((a[0] - k, a[1] - k, a[0] + k, a[1] + k), outline=COLOR_TAM[a[2]])
            rotula(d, (4, 2), "%d" % i)
            ims.append(im)
        filas = [tira(ims[k:k + 5]) for k in range(0, len(ims), 5)]
        guarda(apila(filas), n)


def letras():
    p, r = Pintor(), Datos()
    p.letras(r)
    p.sube_deposito(r)
    p.borra_pantalla(r)
    for c in range(0x39):
        p.v[fc(1 + c // 16 * 2, 1 + c % 16 * 1)] = c
    guarda(pantalla(p, False).crop((0, 0, 144, 72)), "letras.png", 4)
    # los bordes que nadie apunta
    im = Image.new("RGB", (12 * 10 + 2, 12), GRIS)
    for k in range(12):
        for f in range(8):
            for i in range(8):
                im.putpixel((2 + 10 * k + i, 2 + f), (201, 91, 186) if b(0x932A + 8 * k + f) & 0x80 >> i else (33, 176, 59))
    guarda(im, "bordes_sin_uso.png", 6)


def rotulos():
    ims = []
    for n in (59, 60, 180, 200, 230):
        p, r = escena(3, 0, 0, nave=False)
        r.pon(0xE018, n)
        p.calificacion(r)
        r.pon(0xE010, 0x80)
        p.marcador(r)
        ims.append(pantalla(p, False).crop((16, 32, 176, 88)))
    p, r = escena(3, 0, 0, nave=False)
    r.pon(0xE018, 59)
    p.calificacion(r)
    p.especial(r)
    p.quita_rotulo(r)
    ims.append(pantalla(p, False).crop((16, 32, 176, 104)))
    p, r = escena(3, 0, 0, nave=False)
    p.sin_premio(r)
    ims.append(pantalla(p, False).crop((16, 32, 176, 88)))
    guarda(apila([tira(ims[:4]), tira(ims[4:])]), "calificaciones.png", 2)
    ims = []
    for f, e in (("start_jugador", 0), ("empty", 1), ("pon_power", 2), ("pon_pausa", 0), ("game_over", 0), ("quita_rotulo", 3)):
        p, r = escena(e, 0, 203)
        getattr(p, f)(r)
        if f in ("start_jugador", "game_over"):
            p.que_jugador(r)
        if f == "empty":
            r[0xE021] = 64
            p.deposito(r)
        ims.append(pantalla(p))
    guarda(apila([tira(ims[:3]), tira(ims[3:])]), "rotulos.png")


def logo():
    p, r = Pintor(), Datos()
    ims = []
    p.pon_logo(r)
    for k in range(24):
        r[0xE0A6] = k
        p.color_logo(r)
        ims.append(pantalla(p, False).crop((88, 64, 168, 104)))
    anim("anim_logo_sega.gif", ims, 1, 4)


TODAS = [titulo, escenas, muros, franjas, rejilla, cierre, nave, nave_espacio, enemigos, sueltos, del_espacio, nodriza, caminos, letras, rotulos, logo]

if __name__ == "__main__":
    if len(sys.argv) > 1 and "/" in sys.argv[1]:
        SALE = sys.argv.pop(1)
    os.makedirs(SALE, exist_ok=True)
    for f in TODAS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
