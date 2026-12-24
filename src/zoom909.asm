; ==========================================================================
; Zoom 909 - ROM de 32 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; Direcciones que solo aparecen como VALOR -en un `ld`, no en
; un salto-: son punteros que el codigo se pasa o numeros que
; casualmente coinciden con una direccion. No hay nada que
; trazar en ellas; el equ existe para que el listado ensamble.
; ----------------------------------------------------------------------
l5b0bh:	equ 0x05b0b
l6850h:	equ 0x06850

; ----------------------------------------------------------------------
; DATOS cabecera: Cabecera del cartucho: "AB" e INIT en 0x4010
;   0x4000..0x4010  (16 bytes)

; ----------------------------------------------------------------------
; =====  Cabecera del cartucho y arranque  =====
; ----------------------------------------------------------------------
DATA_cabecera:
	defb 041h,042h,010h,040h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4000  AB.@............

; ======================================================================
; CODIGO 0x4010..0x4058  (72 bytes)
; ======================================================================


arranque:		; INIT: pila, memoria a cero, ranuras, gancho de la interrupcion y rutinas en RAM
	di			;4010   ; nada de interrupciones mientras se monta
	ld sp,0e400h		;4011   ; la pila, por debajo de las rutinas de la RAM
	im 1		;4014   ; la BIOS atiende la interrupcion en 0x38
	ld hl,0e000h		;4016   ; 4 KB de variables
	ld de,0e001h		;4019   ; la pausa
	ld bc,00fffh		;401c
	ld (hl),000h		;401f   ; a cero
	ldir		;4021   ; desde 0xE000 hasta 0xEFFF
	call 00138h		;4023   ; BIOS RSLREG - Reads the primary slot register
	and 00ch		;4026   ; la ranura de la pagina 1, que es la del cartucho
	rrca			;4028   ; bajada a los bits 0 y 1
	rrca			;4029
	ld h,080h		;402a   ; pagina 2: la mitad de arriba del cartucho
	call 00024h		;402c   ; BIOS ENASLT - Switches to specified slot and page definitively | los 32 KB a la vista
	ld a,0c3h		;402f   ; 0xC3 es jp
	ld (0fd9ah),a		;4031   ; gancho H.KEYI: lo llama cada interrupcion
	ld hl,04f85h		;4034   ; a donde salta
	ld (0fd9bh),hl		;4037
	call copia_a_ram		;403a   ; las rutinas de VRAM, a 0xE500, con el puerto de este ordenador
	jp enciende		;403d
pinta_bloque:		; B filas de C caracteres desde HL a la pantalla DE
	push bc			;4040   ; se devuelve todo como estaba
	push de			;4041
	push hl			;4042
fila_de_bloque:		; Una fila
	push bc			;4043
	ld b,000h		;4044   ; solo las columnas
	call 0e589h		;4046   ; copia_a_vram (74bd) | a la VRAM
	add hl,bc			;4049   ; lo que viene detras
	push hl			;404a
	ld hl,00020h		;404b   ; una fila de pantalla
	add hl,de			;404e
	ex de,hl			;404f
	pop hl			;4050   ; HL vuelve a ser el dibujo
	pop bc			;4051
	djnz fila_de_bloque		;4052   ; la fila siguiente
	pop hl			;4054
	pop de			;4055
	pop bc			;4056
	ret			;4057

; ----------------------------------------------------------------------
; DATOS valores_vdp: Los ocho registros del VDP: SCREEN 2, nombres en 0x3800,
;   patrones en 0, colores en 0x2000, atributos de sprite en 0x3B00, patrones
;   de sprite en 0x1800 y borde 1
;   0x4058..0x4060  (8 bytes)
DATA_valores_vdp:
	defb 002h,080h,00eh,0ffh,003h,076h,003h,001h	; 4058  .....v..

; ======================================================================
; CODIGO 0x4060..0x415a  (250 bytes)
; ======================================================================


mira_pausa:		; STOP: para y sigue
	push af			;4060
	ld a,007h		;4061   ; fila 7 del teclado
	call 00141h		;4063   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 4,a		;4066   ; bit 4: STOP
	jr nz,stop_suelto		;4068   ; suelto
	ld a,(0efffh)		;406a   ; sigue apretado desde antes?
	or a			;406d   ; distinto de cero: si
	jr nz,sin_cambio_de_pausa		;406e   ; entonces no cuenta otra vez
	ld a,(0e00eh)		;4070   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	rlca			;4073   ; el bit 7, al acarreo: hay partida?
	jr nc,sin_cambio_de_pausa		;4074   ; no: sin pausa
	rrca			;4076   ; los bits, a su sitio
	bit 1,a		;4077   ; la escena esta en marcha?
	jr z,sin_cambio_de_pausa		;4079
	and 01dh		;407b   ; choque, fin de escena o fin de vuelta
	jr nz,sin_cambio_de_pausa		;407d   ; no se para en esos momentos
	ld a,(0e002h)		;407f   ; cuadros desde la ultima pausa, hasta 16
	cp 010h		;4082   ; dieciseis cuadros por lo menos
	jr c,sin_cambio_de_pausa		;4084   ; demasiado pronto
	xor a			;4086
	ld (0e002h),a		;4087   ; cuadros desde la ultima pausa, hasta 16
	ld a,(0e001h)		;408a   ; la pausa
	cpl			;408d   ; de 00 a FF y al reves
	ld (0e001h),a		;408e   ; la pausa
	ld a,055h		;4091   ; cualquier cosa que no sea cero
	ld (0efffh),a		;4093   ; STOP sigue apretado
sin_cambio_de_pausa:		; Nada que hacer
	pop af			;4096
	ret			;4097
stop_suelto:		; Se apunta que se ha soltado
	xor a			;4098
	ld (0efffh),a		;4099   ; STOP sigue apretado
	pop af			;409c
	ret			;409d

; ----------------------------------------------------------------------
; =====  Bucle de fuera: titulo, partida y vuelta a empezar  =====
; ----------------------------------------------------------------------
enciende:		; Sonido mudo, variables a cero y pantalla encendida
	call volumenes_a_cero		;409e   ; tres volumenes a cero
	ld hl,0e000h		;40a1   ; la primera variable
	ld de,0e001h		;40a4   ; desde la primera
	ld bc,00400h		;40a7   ; 1025 bytes
	ld (hl),000h		;40aa   ; a cero
	ldir		;40ac
	call prepara_vdp		;40ae   ; registros, VRAM en blanco y letras
	ld a,(00006h)		;40b1   ; el puerto del VDP que dice la BIOS
	inc a			;40b4   ; el de ordenes
	ld c,a			;40b5
	ld a,0e2h		;40b6   ; pantalla encendida, interrupciones y sprites de 16 x 16
	out (c),a		;40b8
	ld a,081h		;40ba   ; al registro 1
	out (c),a		;40bc
vuelve_a_empezar:		; Se vuelve aqui al acabar una partida
	ld a,003h		;40be   ; como si la muestra anterior fuera la de la 3: la primera sera la de la 0
	ld (0e076h),a		;40c0   ; la escena de la muestra
	call titulo		;40c3   ; titulo y muestras, hasta que alguien pulsa
	call rotulo_start		;40c6   ; "START"
	ld a,(00006h)		;40c9
	inc a			;40cc
	ld c,a			;40cd
	ld a,000h		;40ce   ; borde del color del fondo, 0
	out (c),a		;40d0
	ld a,087h		;40d2   ; al registro 7
	out (c),a		;40d4
	call partida		;40d6   ; la partida entera
	jr vuelve_a_empezar		;40d9   ; fin de la partida: otra vez al titulo

; ----------------------------------------------------------------------
; =====  El logotipo de SEGA  =====
; ----------------------------------------------------------------------
logo_sega:		; En cada interrupcion del titulo: lo pone, y le cambia el color
	ld a,(0e070h)		;40db   ; distinto de cero: en la presentacion
	or a			;40de   ; solo en el titulo
	ret z			;40df
	ld hl,0e0a5h		;40e0   ; la cuenta de las franjas del suelo; en el titulo, las marcas del logotipo
	ld a,(hl)			;40e3
	bit 1,(hl)		;40e4   ; bit 1: ya ha acabado
	ret nz			;40e6
	rrca			;40e7   ; bit 0: ya esta puesto
	jr nc,pon_logo		;40e8   ; no: a ponerlo
	rrca			;40ea
	jr nc,color_del_logo		;40eb   ; si: a darle color
	ret			;40ed
pon_logo:		; Los 24 caracteres del logotipo, tres filas de ocho
	set 0,(hl)		;40ee   ; ya esta puesto
	ld a,0a0h		;40f0   ; 160 cuadros en pantalla
	ld (0e0a8h),a		;40f2   ; los cuadros del logotipo
	ld hl,09a9ah		;40f5   ; sus dibujos
	ld bc,000c0h		;40f8   ; 24 caracteres
	ld de,00e40h		;40fb   ; caracteres C8 a DF del segundo tercio
	call 0e589h		;40fe   ; copia_a_vram (74bd)
	call borra_pantalla		;4101   ; pantalla en blanco
	ld hl,0415ah		;4104   ; datos: nombres logo
	ld de,0392ch		;4107   ; fila 9, columna 12
	ld bc,00308h		;410a   ; tres filas de ocho
	call pinta_bloque		;410d   ; a la pantalla
	call volumenes_a_cero		;4110   ; sin sonido
	jp calla_todo		;4113   ; y sin voces
color_del_logo:		; Cada cuadro, los colores un paso mas alla
	ld hl,0e0a8h		;4116   ; los cuadros del logotipo
	dec (hl)			;4119   ; un cuadro menos
	jr nz,pon_color_logo		;411a
	ld hl,0e0a5h		;411c   ; se acabaron
	set 1,(hl)		;411f   ; bit 1: el logotipo ya puede quitarse
pon_color_logo:		; El paso, de 0 a 24
	ld hl,0e0a6h		;4121   ; el paso de color del logotipo
	ld a,(hl)			;4124
	inc (hl)			;4125   ; el siguiente, para la otra vez
	cp 018h		;4126   ; al llegar a 24
	jr nz,tres_filas_de_color		;4128
	ld (hl),000h		;412a   ; vuelta a empezar
tres_filas_de_color:		; Las tres filas del logotipo, con ocho pasos de diferencia
	ld h,000h		;412c   ; el paso, como indice
	ld l,a			;412e
	ld de,04172h		;412f   ; datos: colores logo
	add hl,de			;4132
	ld de,02e40h		;4133   ; colores del caracter C8
	call color_de_una_fila		;4136
	ld de,00008h		;4139   ; ocho pasos mas alla
	add hl,de			;413c
	ld de,02e80h		;413d   ; colores del caracter D0
	call color_de_una_fila		;4140
	ld de,00008h		;4143
	add hl,de			;4146
	ld de,02ec0h		;4147   ; colores del caracter D8
color_de_una_fila:		; Los mismos ocho colores en ocho caracteres
	call 0e500h		;414a   ; apunta_vram (7434)
	ld b,008h		;414d   ; ocho caracteres
ocho_lineas:		; Un caracter
	push bc			;414f
	ld bc,00008h		;4150   ; ocho lineas
	call 0e58ch		;4153   ; copia_seguida (74c0)
	pop bc			;4156
	djnz ocho_lineas		;4157
	ret			;4159

; ----------------------------------------------------------------------
; DATOS nombres_logo: Los 24 caracteres del logotipo, C8 a DF
;   0x415a..0x4172  (24 bytes)
DATA_nombres_logo:
	defb 0c8h,0c9h,0cah,0cbh,0cch,0cdh,0ceh,0cfh	; 415a  ........
	defb 0d0h,0d1h,0d2h,0d3h,0d4h,0d5h,0d6h,0d7h	; 4162  ........
	defb 0d8h,0d9h,0dah,0dbh,0dch,0ddh,0deh,0dfh	; 416a  ........

; ----------------------------------------------------------------------
; DATOS colores_logo: Los colores del logotipo: azul oscuro, azul, celeste y
;   blanco, ida y vuelta
;   0x4172..0x41a2  (48 bytes)
DATA_colores_logo:
	defb 040h,040h,040h,050h,050h,050h,070h,070h	; 4172  @@@PPPpp
	defb 070h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,070h	; 417a  p......p
	defb 070h,070h,050h,050h,050h,040h,040h,040h	; 4182  ppPPP@@@
	defb 040h,040h,040h,050h,050h,050h,070h,070h	; 418a  @@@PPPpp
	defb 070h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,070h	; 4192  p......p
	defb 070h,070h,050h,050h,050h,040h,040h,040h	; 419a  ppPPP@@@

; ======================================================================
; CODIGO 0x41a2..0x4286  (228 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Entrada al titulo: el logotipo y el rotulo que se abre  =====
; ----------------------------------------------------------------------
espera_presentacion:		; Hasta que el logotipo se va y el rotulo del juego acaba de abrirse
	ld a,0ffh		;41a2   ; a la interrupcion: solo titulo
	ld (0e070h),a		;41a4   ; distinto de cero: en la presentacion
cuadro_de_presentacion:		; Un cuadro
	ei			;41a7   ; a esperar la interrupcion
	halt			;41a8
	ld a,(0e0a5h)		;41a9   ; la cuenta de las franjas del suelo; en el titulo, las marcas del logotipo
	bit 1,a		;41ac   ; el logotipo ha acabado?
	jr z,cuadro_de_presentacion		;41ae   ; todavia no
	ld iy,0e0c8h		;41b0   ; la ficha del rotulo
	bit 0,(iy+000h)		;41b4   ; ya ha empezado a abrirse?
	jr z,empieza_rotulo		;41b8
	bit 5,(iy+000h)		;41ba   ; bit 5: ya esta entero, con sus letras
	ret nz			;41be
	inc (iy+001h)		;41bf   ; una columna mas
	set 7,(iy+000h)		;41c2   ; a pintarlo
	ld a,00ah		;41c6   ; diez columnas a cada lado
	cp (iy+001h)		;41c8   ; las columnas abiertas
	jr nc,cuadro_de_presentacion		;41cb   ; aun no son todas
	set 6,(iy+000h)		;41cd   ; bit 6: el rotulo esta entero, faltan las letras
	jr cuadro_de_presentacion		;41d1
empieza_rotulo:		; Quita el logotipo y manda abrir el rotulo
	di			;41d3   ; sin interrupciones mientras se escribe en la VRAM
	ld (iy+000h),081h		;41d4   ; en marcha, y a pintar
	call borra_pantalla		;41d8   ; pantalla en blanco
	jr cuadro_de_presentacion		;41db
abre_rotulo:		; En la interrupcion: el rotulo ZOOM 909 se abre desde el centro
	ld a,(0e070h)		;41dd   ; distinto de cero: en la presentacion
	or a			;41e0   ; solo en el titulo
	ret z			;41e1
	ld iy,0e0c8h		;41e2   ; las marcas del rotulo; despues, el camino del obstaculo
	bit 6,(iy+000h)		;41e6   ; entero?
	jr nz,letras_del_titulo		;41ea   ; si: a las letras
	bit 7,(iy+000h)		;41ec   ; hay columna nueva?
	ret z			;41f0
	res 7,(iy+000h)		;41f1   ; una vez por columna
	ld a,00bh		;41f5   ; once
	sub (iy+002h)		;41f7   ; menos lo que diga la ficha, que es siempre 0
	ld e,(iy+001h)		;41fa   ; las columnas abiertas
	ld d,000h		;41fd
	ld hl,0386fh		;41ff   ; fila 3, columna 15
	sbc hl,de		;4202   ; hacia la izquierda, una columna mas cada vez
	ex de,hl			;4204   ; donde empieza la mitad izquierda
	ld b,006h		;4205   ; seis filas
	ld c,(iy+001h)		;4207   ; las columnas abiertas
	inc c			;420a   ; de una a once columnas
	ld hl,04286h		;420b   ; la mitad izquierda
	call pinta_mitad		;420e   ; pintada
	ld hl,042c8h		;4211   ; la mitad derecha
	ld a,00ah		;4214   ; diez
	sub (iy+001h)		;4216   ; las columnas abiertas
	ld e,a			;4219
	ld d,000h		;421a
	add hl,de			;421c   ; empieza tantas columnas mas tarde
	ld de,03870h		;421d   ; fila 3, columna 16
	call pinta_mitad		;4220
pinta_mitad:		; B filas de C caracteres; en la ROM, once por fila
	push bc			;4223   ; se devuelve como estaba
	push de			;4224
	push hl			;4225
fila_de_mitad:		; Una fila
	push bc			;4226
	ld b,000h		;4227
	call 0e589h		;4229   ; copia_a_vram (74bd) | a la VRAM
	push bc			;422c
	ld bc,0000bh		;422d   ; once caracteres por fila en la ROM
	add hl,bc			;4230
	pop bc			;4231
	push hl			;4232
	ld hl,00020h		;4233   ; una fila de pantalla
	add hl,de			;4236
	ex de,hl			;4237
	pop hl			;4238
	pop bc			;4239
	djnz fila_de_mitad		;423a   ; la siguiente
	pop hl			;423c
	pop de			;423d
	pop bc			;423e
	ret			;423f
letras_del_titulo:		; "TM", las dos lineas de teclas y las dos de Sega
	set 5,(iy+000h)		;4240   ; bit 5: hecho
	ld hl,044efh		;4244   ; el "TM"
	ld de,0393bh		;4247   ; fila 9, columna 27
	ld bc,00002h		;424a   ; dos caracteres
	call 0e589h		;424d   ; copia_a_vram (74bd)
	ld hl,044f7h		;4250   ; "PUSH "1" KEY"
	ld de,039aah		;4253   ; fila 13, columna 10
	ld bc,0000ch		;4256   ; doce letras
	call 0e510h		;4259   ; texto_a_vram (7444)
	ld hl,04509h		;425c   ; "PUSH "2" KEY"
	ld de,03a4ah		;425f   ; fila 18, columna 10
	ld bc,0000ch		;4262
	call 0e510h		;4265   ; texto_a_vram (7444)
	ld hl,04515h		;4268   ; "ORIGINAL GAME:"
	ld de,03aa4h		;426b   ; fila 21, columna 4
	ld bc,00019h		;426e   ; veinticinco
	call 0e510h		;4271   ; texto_a_vram (7444)
	ld hl,0452eh		;4274   ; "REPROGRAMMED GAME:"
	ld de,03ae2h		;4277   ; fila 23, columna 2
	ld bc,0001dh		;427a   ; veintinueve
	call 0e510h		;427d   ; texto_a_vram (7444)
	call pon_play_1		;4280   ; "PLAY" de uno
	jp pon_play_2		;4283   ; "PLAY" de dos

; ----------------------------------------------------------------------
; DATOS rotulo_izquierda: Mitad izquierda del rotulo ZOOM 909: seis filas de
;   once
;   0x4286..0x42c8  (66 bytes)
DATA_rotulo_izquierda:
	defb 030h,030h,030h,031h,032h,033h,034h,032h,033h,035h,036h	; 4286  00012342356
	defb 040h,040h,040h,041h,042h,043h,044h,042h,043h,045h,046h	; 4291  @@@ABCDBCEF
	defb 050h,050h,050h,051h,052h,053h,054h,052h,053h,055h,056h	; 429c  PPPQRSTRSUV
	defb 060h,061h,062h,063h,064h,063h,063h,064h,063h,065h,066h	; 42a7  `abcdccdcef
	defb 06fh,070h,071h,072h,073h,074h,075h,073h,074h,076h,000h	; 42b2  opqrstustv.
	defb 081h,063h,063h,063h,000h,000h,000h,000h,000h,000h,000h	; 42bd  .ccc.......

; ----------------------------------------------------------------------
; DATOS rotulo_derecha: Mitad derecha
;   0x42c8..0x430a  (66 bytes)
DATA_rotulo_derecha:
	defb 037h,000h,038h,039h,03ah,03bh,03ch,03dh,03eh,030h,03fh	; 42c8  7.89:;<=>0?
	defb 047h,000h,048h,049h,04ah,04bh,04ch,04dh,04eh,040h,04fh	; 42d3  G.HIJKLMN@O
	defb 057h,000h,058h,059h,05ah,05bh,05ch,05dh,05eh,050h,05fh	; 42de  W.XYZ[\]^P_
	defb 067h,000h,068h,069h,06ah,06bh,06ch,063h,06dh,06eh,063h	; 42e9  g.hijklcmnc
	defb 077h,000h,078h,079h,07ah,07bh,07ch,07dh,07eh,07fh,080h	; 42f4  w.xyz{|}~..
	defb 000h,000h,000h,000h,000h,000h,000h,000h,082h,079h,07ah	; 42ff  .........yz

; ======================================================================
; CODIGO 0x430a..0x44e5  (475 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El titulo y las muestras  =====
; ----------------------------------------------------------------------
titulo:		; Presentacion, espera de tecla y muestras
	di			;430a   ; sin interrupciones
	call dibujos_del_titulo		;430b   ; dibujos y colores del rotulo
	call espera_presentacion		;430e   ; logotipo y rotulo
	di			;4311   ; sin interrupciones mientras se escribe en la VRAM
	xor a			;4312   ; se acabo la presentacion
	ld (0e070h),a		;4313   ; distinto de cero: en la presentacion
	ld a,087h		;4316   ; la melodia de las escenas
	ld (0eac0h),a		;4318   ; pedida
	ld bc,08f99h		;431b   ; un byte antes de la lista de la muestra
	ld (0e07ah),bc		;431e   ; por donde va la lista de teclas
	ld hl,00100h		;4322   ; una vuelta de cuenta y ninguna tecla
	ld (0e07ch),hl		;4325   ; cuadros que quedan y teclas
	ld hl,00280h		;4328   ; 640 cuadros de espera
	ld (0e078h),hl		;432b   ; cuadros de espera en el titulo
	ld hl,0e077h		;432e   ; la muestra
	ld (hl),080h		;4331   ; bit 7: en modo de muestra
espera_tecla:		; Un cuadro del titulo
	ei			;4333   ; a esperar la interrupcion
	halt			;4334
	ld hl,0e00eh		;4335   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 7,(hl)		;4338   ; bit 7: alguien ha pulsado 1 o 2
	jp nz,han_pulsado		;433a   ; a la partida
	exx			;433d   ; guarda HL
	ld hl,(0e078h)		;433e   ; cuadros de espera en el titulo
	dec hl			;4341   ; un cuadro menos
	ld a,h			;4342
	or l			;4343
	ld (0e078h),hl		;4344   ; cuadros de espera en el titulo
	jr nz,espera_tecla		;4347   ; sigue esperando
	exx			;4349
	set 6,(hl)		;434a   ; bit 6: dos jugadores, para que se vea su marcador
	di			;434c   ; sin interrupciones mientras se escribe en la VRAM
	ld a,082h		;434d   ; pantalla apagada
	call 0e509h		;434f   ; registro_1 (743d)
	call volumenes_a_cero		;4352   ; sin sonido
	call borra_pantalla		;4355   ; pantalla en blanco
	ld a,(0e076h)		;4358   ; la escena de la muestra anterior
	or a			;435b   ; era la 0?
	jr z,muestra_del_jefe		;435c   ; entonces toca la 3
	xor a			;435e   ; si no, la 0
	jr pon_escena_muestra		;435f
muestra_del_jefe:		; La escena 3
	ld a,003h		;4361
pon_escena_muestra:		; La misma para los tres juegos de datos
	ld (0e076h),a		;4363   ; la escena de la muestra
	ld (0e016h),a		;4366   ; la escena, de 0 a 3
	ld (0e036h),a		;4369   ; la escena del jugador 1
	call datos_por_jugador		;436c   ; colores de la primera vuelta
	call arranca_escena		;436f   ; monta la escena
	ld a,080h		;4372   ; bit 7: hay que pintarlo
	ld (0e030h),a		;4374   ; los datos del jugador 1
	ld (0e050h),a		;4377   ; los datos del jugador 2
	ld (0e003h),a		;437a   ; el record: bit 7, a pintar
	call pantalla_de_partida		;437d   ; panel y pantalla de juego
cuadro_de_muestra:		; La muestra: la misma partida con teclas de la ROM
	ei			;4380   ; a esperar la interrupcion
	halt			;4381
	ld hl,0e00eh		;4382   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	ld a,(0e077h)		;4385   ; la muestra: 7, en marcha; 0, acabada
	rrca			;4388   ; bit 0: se acabo la lista
	jr c,fin_de_muestra		;4389   ; a otra cosa
	bit 7,(hl)		;438b   ; han pulsado 1 o 2?
	jr nz,fin_de_muestra		;438d
	bit 2,(hl)		;438f   ; choque
	jr nz,fin_de_muestra		;4391
	bit 4,(hl)		;4393   ; fin de escena
	jr nz,fin_de_muestra		;4395
	bit 3,(hl)		;4397   ; fin de vuelta
	jr nz,fin_de_muestra		;4399
	call un_cuadro_de_juego		;439b   ; enemigos, objetos y choques
	jr cuadro_de_muestra		;439e
fin_de_muestra:		; Vuelta al titulo
	di			;43a0   ; sin interrupciones mientras se escribe en la VRAM
	ld a,(hl)			;43a1
	and 0c0h		;43a2   ; solo quedan los bits de tecla pulsada
	ld (hl),a			;43a4
	call borra_partida		;43a5   ; borra el estado de la partida
	call sin_objetos		;43a8   ; objetos y sprites fuera
	jp titulo		;43ab
han_pulsado:		; Parpadea "PLAY" y empieza
	call calla_todo		;43ae   ; sin voces
	ld hl,0e071h		;43b1   ; el parpadeo de PLAY
	set 7,(hl)		;43b4   ; bit 7: a parpadear
	ld hl,0e075h		;43b6   ; cuadros de parpadeo
	dec (hl)			;43b9   ; da la vuelta: 256 cuadros
	jp nz,espera_tecla		;43ba   ; aun no
	di			;43bd   ; sin interrupciones mientras se escribe en la VRAM
	ld hl,0e071h		;43be   ; el parpadeo de PLAY
	ld de,0e072h		;43c1   ; el parpadeo, desde el segundo byte
	ld bc,00005h		;43c4   ; seis bytes
	ld (hl),000h		;43c7
	ldir		;43c9
	ld hl,0e030h		;43cb   ; el marcador del jugador 1
	ld de,0e031h		;43ce   ; los datos del jugador 1, desde el segundo byte
	ld bc,0001bh		;43d1   ; 28 bytes
	ld (hl),000h		;43d4
	ldir		;43d6
	ld hl,0e050h		;43d8   ; el del jugador 2
	ld de,0e051h		;43db   ; los datos del jugador 2, desde el segundo byte
	ld bc,0001bh		;43de
	ld (hl),000h		;43e1
	ldir		;43e3
	xor a			;43e5   ; fin del modo de muestra
	ld (0e077h),a		;43e6   ; la muestra: 7, en marcha; 0, acabada
	ld hl,0e00eh		;43e9   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	ld a,080h		;43ec   ; bit 7: a pintar
	bit 6,(hl)		;43ee   ; dos jugadores?
	jr z,marcadores		;43f0   ; uno
	ld (0e050h),a		;43f2   ; los datos del jugador 2
marcadores:		; Los puntos, a pintar
	ld (0e030h),a		;43f5   ; los datos del jugador 1
	ld (0e003h),a		;43f8   ; el record: bit 7, a pintar
	ld a,001h		;43fb   ; la primera oleada, en el segundo 1
	ld (0e01dh),a		;43fd   ; cuando toca la proxima oleada
	ld (0e03dh),a		;4400   ; la proxima oleada del jugador 1
	ld (0e05dh),a		;4403   ; la proxima oleada del jugador 2
	call datos_por_jugador		;4406   ; los colores de la primera vuelta
	jp pantalla_de_partida		;4409   ; panel y pantalla
datos_por_jugador:		; Colores de la primera vuelta y sitio de la nave nodriza, para los tres juegos de datos
	ld hl,044eah		;440c   ; los de la primera vuelta
	ld de,0e029h		;440f   ; el que esta jugando
	ld bc,00005h		;4412
	ldir		;4415
	ld hl,044eah		;4417   ; otra vez los mismos
	ld de,0e049h		;441a   ; el jugador 1
	ld bc,00005h		;441d
	ldir		;4420
	ld hl,044eah		;4422   ; datos: colores vuelta 1
	ld de,0e069h		;4425   ; el jugador 2
	ld bc,00005h		;4428
	ldir		;442b
	ld hl,0e260h		;442d   ; ficha de la nave nodriza
	ld (0e02eh),hl		;4430   ; donde esta la ficha de la nave nodriza
	ld (0e04eh),hl		;4433   ; la nave nodriza del jugador 1
	ld hl,0e270h		;4436   ; el jugador 2 tiene otra ficha
	ld (0e06eh),hl		;4439   ; la nave nodriza del jugador 2
	ret			;443c

; ----------------------------------------------------------------------
; =====  "PLAY" parpadeando  =====
; ----------------------------------------------------------------------
parpadea_play:		; En cada interrupcion, tras elegir
	ld ix,0e071h		;443d   ; el parpadeo de PLAY
	bit 7,(ix+000h)		;4441   ; hay que parpadear?
	ret z			;4445
	dec (ix+001h)		;4446   ; cinco cuadros
	ret p			;4449
	ld (ix+001h),005h		;444a   ; la espera
	bit 6,(ix+000h)		;444e   ; estaba puesto?
	jr nz,borra_play		;4452   ; si: a borrarlo
	set 6,(ix+000h)		;4454   ; ahora si
	ld a,(0e00eh)		;4458   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 6,a		;445b   ; dos jugadores?
	push af			;445d
	call z,pon_play_1		;445e   ; "PLAY" de la linea del 1
	pop af			;4461
	call nz,pon_play_2		;4462   ; "PLAY" de la linea del 2
	ld (ix+002h),d		;4465   ; donde se ha escrito
	ld (ix+003h),e		;4468   ; donde esta, byte bajo
	ret			;446b
borra_play:		; Seis espacios donde estuviera
	res 6,(ix+000h)		;446c   ; sus marcas
	ld d,(ix+002h)		;4470   ; donde esta
	ld e,(ix+003h)		;4473   ; donde esta, byte bajo
	ld h,000h		;4476   ; caracter 0
	ld bc,00006h		;4478
	jp 0e523h		;447b   ; rellena (7457)
pon_play_1:		; Fila 11, columna 13
	ld hl,044f1h		;447e   ; "PLAY"
	ld de,0396dh		;4481   ; fila 11, columna 13
	ld bc,00006h		;4484
	jp 0e510h		;4487   ; texto_a_vram (7444)
pon_play_2:		; Fila 16, columna 13
	ld hl,04503h		;448a   ; la segunda "PLAY"
	ld de,03a0dh		;448d   ; fila 16, columna 13
	ld bc,00006h		;4490
	jp 0e510h		;4493   ; texto_a_vram (7444)
dibujos_del_titulo:		; Los 85 caracteres del rotulo, con sus colores, y las letras
	ld a,082h		;4496   ; pantalla apagada
	call 0e509h		;4498   ; registro_1 (743d)
	call borra_pantalla		;449b   ; en blanco
	ld de,00180h		;449e   ; desde el caracter 30, primer tercio
	ld hl,0954ah		;44a1   ; los dibujos del rotulo
	ld bc,002a8h		;44a4   ; 85 caracteres
	call 0e589h		;44a7   ; copia_a_vram (74bd)
	ld de,00980h		;44aa   ; segundo tercio
	call 0e589h		;44ad   ; copia_a_vram (74bd)
	ld de,02180h		;44b0   ; colores del primer tercio
	ld hl,097f2h		;44b3   ; los colores del rotulo
	call 0e589h		;44b6   ; copia_a_vram (74bd)
	ld de,02980h		;44b9   ; y del segundo
	call 0e589h		;44bc   ; copia_a_vram (74bd)
	call letras		;44bf   ; las letras
	ld a,0e2h		;44c2   ; pantalla encendida
	jp 0e509h		;44c4   ; registro_1 (743d)
sube_lista:		; Lista en HL: cuantos, y por cada uno el dibujo y las veces que se repite
	push hl			;44c7
	call 0e500h		;44c8   ; apunta_vram (7434) | donde
	ld b,(hl)			;44cb   ; cuantos trozos
	inc hl			;44cc
un_trozo:		; Un trozo
	push bc			;44cd
	ld e,(hl)			;44ce   ; de donde sale
	inc hl			;44cf
	ld d,(hl)			;44d0
	inc hl			;44d1
	ld b,(hl)			;44d2   ; cuantas veces
	inc hl			;44d3
	ex de,hl			;44d4   ; HL es el dibujo
repite_trozo:		; Ocho bytes, tantas veces
	push bc			;44d5
	ld bc,00008h		;44d6   ; un caracter
	call 0e58ch		;44d9   ; copia_seguida (74c0)
	pop bc			;44dc
	djnz repite_trozo		;44dd
	ex de,hl			;44df
	pop bc			;44e0
	djnz un_trozo		;44e1
	pop hl			;44e3
	ret			;44e4

; ----------------------------------------------------------------------
; DATOS colores_vuelta_2: Desde la segunda vuelta: color de las naves de tipo
;   5, el de las de tipo 7, el de las franjas del suelo y donde empiezan los
;   colores de los muros
;   0x44e5..0x44ea  (5 bytes)
DATA_colores_vuelta_2:
	defb 00ch,004h,04ah	; 44e5
	defw 07bf6h	; 44e8  -> DATA_colores_muro_2

; ----------------------------------------------------------------------
; DATOS colores_vuelta_1: Lo mismo para la primera vuelta
;   0x44ea..0x44ef  (5 bytes)
DATA_colores_vuelta_1:
	defb 00ah,004h,04ch	; 44ea
	defw 07c56h	; 44ed  -> DATA_colores_muro_1

; ----------------------------------------------------------------------
; DATOS marca_tm: "TM", dos caracteres
;   0x44ef..0x44f1  (2 bytes)
DATA_marca_tm:
	defb 083h,084h	; 44ef

; ----------------------------------------------------------------------
; DATOS texto_uno: "PLAY  " y "PUSH "1" KEY" (a cada letra se le suma 0xC0 al
;   pintarla)
;   0x44f1..0x4503  (18 bytes)
DATA_texto_uno:
	defb 061h,040h,050h,04ch,041h,059h	; 44f1
	defb 050h,055h,053h,048h,040h,051h,061h,051h,040h,04bh,045h,059h	; 44f7  PUSH@QaQ@KEY

; ----------------------------------------------------------------------
; DATOS texto_dos: "PLAY  " y "PUSH "2" KEY"
;   0x4503..0x4515  (18 bytes)
DATA_texto_dos:
	defb 062h,040h,050h,04ch,041h,059h	; 4503
	defb 050h,055h,053h,048h,040h,051h,062h,051h,040h,04bh,045h,059h	; 4509  PUSH@QbQ@KEY

; ----------------------------------------------------------------------
; DATOS texto_original: "ORIGINAL GAME:(C) SEGA 1982"; 5C a 5F son las cuatro
;   letras de SEGA
;   0x4515..0x452e  (25 bytes)
DATA_texto_original:
	defb 04fh,052h,049h,047h,049h,04eh,041h,04ch,040h,047h,041h,04dh,045h,06ah,05bh,040h,05ch,05dh,05eh,05fh,040h,061h,069h,068h,062h	; 4515  ORIGINAL@GAMEj[@\]^_@aihb

; ----------------------------------------------------------------------
; DATOS texto_reprogramado: "REPROGRAMMED GAME:(C) SEGA 1985"
;   0x452e..0x454b  (29 bytes)
DATA_texto_reprogramado:
	defb 052h,045h,050h,052h,04fh,047h,052h,041h,04dh,04dh,045h,044h,040h,047h,041h,04dh,045h,06ah,05bh,040h,05ch,05dh,05eh,05fh,040h,061h,069h,068h,065h	; 452e  REPROGRAMMED@GAMEj[@\]^_@aihe

; ======================================================================
; CODIGO 0x454b..0x45e8  (157 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Montar una escena  =====
; ----------------------------------------------------------------------
monta_escena:		; Con la pantalla apagada
	ld a,082h		;454b   ; pantalla apagada
	call 0e509h		;454d   ; registro_1 (743d)
	call cambia_sprites		;4550   ; objetos fuera y sprites de la escena
	call monta_fondo		;4553   ; dibujos del fondo y panel
	call franjas_del_suelo		;4556   ; una pasada de las franjas del suelo
	call postes		;4559   ; y otra de los postes
	ld a,0e2h		;455c   ; pantalla encendida
	jp 0e509h		;455e   ; registro_1 (743d)
cambia_sprites:		; Quita los objetos y sube los sprites de la escena
	call sin_objetos		;4561   ; objetos a cero
	call sube_sprites		;4564   ; los dibujos de sprite
	jp pon_nave		;4567   ; y pone la nave
monta_fondo:		; Contadores de las animaciones, dibujos y pantalla
	ld ix,0e010h		;456a   ; los datos del que juega
	ld hl,046bbh		;456e   ; franjas del suelo: contador e indices
	ld de,0e0a5h		;4571   ; siete bytes
	ld bc,00007h		;4574
	ldir		;4577
	ld de,0e0ach		;4579   ; la cuenta de las franjas del cielo
	ld hl,046c2h		;457c   ; franjas del cielo
	ld bc,00008h		;457f
	ldir		;4582
	ld hl,046cah		;4584   ; los postes
	ld de,0e0b4h		;4587   ; la cuenta de las lineas
	ld bc,00007h		;458a
	ldir		;458d
	ld hl,044eah		;458f   ; primera vuelta
	ld de,07c56h		;4592   ; los colores de sus muros
	ld bc,07c9fh		;4595   ; hasta donde llegan
	ld a,(0e017h)		;4598   ; la vuelta, desde 0
	or a			;459b   ; la vuelta 0?
	jr z,L_45A7		;459c
	ld hl,044e5h		;459e   ; de la segunda en adelante
	ld de,07bf6h		;45a1   ; datos: colores muro 2
	ld bc,07c3fh		;45a4
L_45A7:
	ld (0e0fch),de		;45a7   ; por donde van los colores del muro
	ld (0e0ffh),bc		;45ab   ; donde se acaban
	ld a,04ch		;45af   ; color del primer muro
	ld (0e0feh),a		;45b1   ; el color de sus huecos
	ld de,0e029h		;45b4   ; colores del jugador
	ld bc,00005h		;45b7   ; cinco bytes
	ldir		;45ba
	call dibujos_del_fondo		;45bc   ; los dibujos del fondo
pinta_fondo:		; El cuadro de juego: 24 filas de 24
	ld de,03800h		;45bf   ; esquina de arriba
	ld h,000h		;45c2   ; en blanco
	ld bc,01818h		;45c4   ; 24 filas de 24
	call rellena_bloque		;45c7
	ld hl,045e8h		;45ca   ; como se pinta cada escena
	ld a,(ix+006h)		;45cd   ; la escena
	call ficha_de_bloque		;45d0
	ld a,(ix+006h)		;45d3   ; la escena
	cp 002h		;45d6   ; las escenas 0 y 1 llevan dibujo
	jr c,fondo_dibujado		;45d8   ; las 2 y 3 se rellenan
	call rellena_bloque		;45da   ; relleno
	jr panel_y_animacion		;45dd
fondo_dibujado:		; El bloque de la ROM
	call pinta_bloque		;45df
panel_y_animacion:		; Ademas del fondo
	call pinta_panel		;45e2   ; FUEL y HIT ENEMIES
	jp anima_fondo		;45e5   ; un paso de las animaciones

; ----------------------------------------------------------------------
; DATOS fondos: Por escena: columnas, filas, donde y el dibujo (en la 2 y la
;   3, el caracter con el que se rellena)
;   0x45e8..0x4600  (24 bytes)
DATA_fondos:
	defb 018h,010h	; 45e8
	defw 03900h,07589h	; 45ea  -> 0x3900 DATA_suelo
	defw 01618h,03840h	; 45ee
	defw 07709h,01618h	; 45f2  -> DATA_llanura 0x1618
	defw 03840h,0c000h	; 45f6
	defw 01618h,03840h	; 45fa
	defw 00000h	; 45fe

; ======================================================================
; CODIGO 0x4600..0x4669  (105 bytes)
; ======================================================================


sube_sprites:		; Los dibujos de sprite de la escena, a 0x1800
	ld de,01800h		;4600
	push de			;4603
	ld a,(0e016h)		;4604   ; la escena
	add a,a			;4607   ; por dos
	ld de,046d1h		;4608   ; una lista por escena
	ld h,000h		;460b
	ld l,a			;460d
	add hl,de			;460e
	ld e,(hl)			;460f
	inc hl			;4610
	ld d,(hl)			;4611   ; HL, la lista
	ex de,hl			;4612
	pop de			;4613
	push hl			;4614   ; seguidos desde 0x1800
	call 0e500h		;4615   ; apunta_vram (7434)
	ld b,(hl)			;4618   ; cuantos trozos
	inc hl			;4619
trozo_de_sprites:		; De donde y cuantos bytes
	push bc			;461a
	ld e,(hl)			;461b   ; origen
	inc hl			;461c
	ld d,(hl)			;461d
	inc hl			;461e   ; cuantos
	ld c,(hl)			;461f
	inc hl			;4620
	ld b,(hl)			;4621
	inc hl			;4622
	ex de,hl			;4623
	call 0e594h		;4624   ; copia_sin_guardar (74c8) | a la VRAM
	ex de,hl			;4627
	pop bc			;4628
	djnz trozo_de_sprites		;4629
	pop hl			;462b
	ret			;462c
sin_objetos:		; Ni fichas ni sprites
	call borra_fichas		;462d
	jp esconde_sprites		;4630
borra_fichas:		; Las 25 fichas y lo de al lado
	ld hl,0e0c8h		;4633   ; las marcas del rotulo; despues, el camino del obstaculo
	ld de,0e0c9h		;4636   ; lo de detras
	ld (hl),000h		;4639   ; a cero
	ld bc,00048h		;463b   ; 73 bytes
	ldir		;463e
	ld b,019h		;4640   ; 25 fichas
borra_ficha:		; B fichas desde HL
	push bc			;4642
	ld (hl),0d8h		;4643   ; linea 216: no se ve
	inc hl			;4645
	ld b,00fh		;4646   ; los otros quince
borra_campo:		; A cero
	ld (hl),000h		;4648   ; 0
	inc hl			;464a
	djnz borra_campo		;464b
	pop bc			;464d
	djnz borra_ficha		;464e
	ret			;4650
esconde_sprites:		; Los 32, en la linea 216
	ld de,03b00h		;4651   ; la tabla de atributos
	ld b,020h		;4654   ; treinta y dos
esconde_desde:		; B sprites desde DE
	call 0e500h		;4656   ; apunta_vram (7434)
	ld hl,04669h		;4659   ; linea 216
un_sprite_fuera:		; Uno
	push bc			;465c
	push hl			;465d
	ld bc,00004h		;465e   ; cuatro bytes
	call 0e58ch		;4661   ; copia_seguida (74c0)
	pop hl			;4664
	pop bc			;4665
	djnz un_sprite_fuera		;4666
	ret			;4668

; ----------------------------------------------------------------------
; DATOS sprite_fuera: Un sprite que no se ve
;   0x4669..0x466d  (4 bytes)
DATA_sprite_fuera:
	defb 0d8h,000h,000h,000h	; 4669

; ======================================================================
; CODIGO 0x466d..0x467c  (15 bytes)
; ======================================================================


pon_nave:		; La ficha del jugador, segun la escena
	ld hl,0467ch		;466d   ; datos: tipo de nave
	ld a,(0e016h)		;4670   ; la escena, de 0 a 3
	ld d,000h		;4673
	ld e,a			;4675
	add hl,de			;4676
	ld a,(hl)			;4677   ; 1: vista desde atras; 2: desde arriba
	ld (0e114h),a		;4678   ; el tipo de la nave
	ret			;467b

; ----------------------------------------------------------------------
; DATOS tipo_de_nave: Escenas 0, 1 y 3: la nave desde atras; en la 2, desde
;   arriba
;   0x467c..0x4680  (4 bytes)
DATA_tipo_de_nave:
	defb 001h,001h,002h,001h	; 467c

; ======================================================================
; CODIGO 0x4680..0x46af  (47 bytes)
; ======================================================================


pinta_panel:		; FUEL y HIT ENEMIES
	ld ix,0e010h		;4680   ; los datos del que juega
	call sube_deposito		;4684   ; los dibujos del deposito
	ld de,03805h		;4687   ; fila 0, columna 5
	ld hl,050e8h		;468a   ; FUEL y el deposito
	ld bc,0000fh		;468d   ; quince
	call 0e589h		;4690   ; copia_a_vram (74bd)
	ld de,03825h		;4693   ; fila 1, columna 5
	ld hl,046afh		;4696   ; "HIT ENEMIES:"
	ld bc,0000ch		;4699   ; doce
	call 0e510h		;469c   ; texto_a_vram (7444)
	ld a,(ix+005h)		;469f   ; las marcas del jugador
	and 007h		;46a2   ; se quedan los tres primeros bits
	set 0,a		;46a4   ; y a pintar los aciertos
	ld (ix+005h),a		;46a6   ; las marcas del jugador
	call pinta_aciertos		;46a9   ; los aciertos
	jp deposito		;46ac   ; el deposito, como este

; ----------------------------------------------------------------------
; DATOS texto_aciertos: "HIT ENEMIES:"
;   0x46af..0x46bb  (12 bytes)
DATA_texto_aciertos:
	defb 048h,049h,054h,040h,045h,04eh,045h,04dh,049h,045h,053h,06ah	; 46af  HIT@ENEMIESj

; ----------------------------------------------------------------------
; DATOS inicio_franjas: Contador de las franjas del suelo y sus seis indices
;   0x46bb..0x46c2  (7 bytes)
DATA_inicio_franjas:
	defb 001h,000h,002h,00ch,00eh,018h,01ah	; 46bb

; ----------------------------------------------------------------------
; DATOS inicio_cielo: Contador de las franjas del cielo, seis indices y cual
;   falta por salir
;   0x46c2..0x46ca  (8 bytes)
DATA_inicio_cielo:
	defb 001h,000h,002h,000h,002h,000h,002h,001h	; 46c2  ........

; ----------------------------------------------------------------------
; DATOS inicio_postes: Contador de los postes y seis indices
;   0x46ca..0x46d1  (7 bytes)
DATA_inicio_postes:
	defb 001h,003h,000h,021h,01eh,03fh,03ch	; 46ca

; ----------------------------------------------------------------------
; DATOS sprites_por_escena: La lista de sprites de cada escena
;   0x46d1..0x46d9  (8 bytes)
DATA_sprites_por_escena:
	defw 046d9h,046d9h,0470eh,0472fh	; 46d1  -> DATA_sprites_0_y_1 DATA_sprites_0_y_1 DATA_sprites_2 DATA_sprites_3

; ----------------------------------------------------------------------
; DATOS sprites_0_y_1: Trece trozos: de donde y cuantos bytes
;   0x46d9..0x470e  (53 bytes)
DATA_sprites_0_y_1:
	defb 00dh	; 46d9
	defw 0a25ah,00120h	; 46da  -> DATA_sprites_A25A 0x0120
	defw 0a45ah,000a0h	; 46de  -> DATA_sprites_A45A 0x00a0
	defw 0a93ah,000c0h	; 46e2  -> DATA_sprites_A93A 0x00c0
	defw 0a87ah,000c0h	; 46e6  -> DATA_sprites_A87A 0x00c0
	defw 0a7dah,00020h	; 46ea  -> DATA_sprites_A7DA 0x0020
	defw 0aa9ah,00020h	; 46ee  -> DATA_sprites_AA9A 0x0020
	defw 0aa9ah,00020h	; 46f2  -> DATA_sprites_AA9A 0x0020
	defw 0a53ah,000e0h	; 46f6  -> DATA_sprites_A53A 0x00e0
	defw 0a61ah,000e0h	; 46fa  -> DATA_sprites_A61A 0x00e0
	defw 0a9fah,000a0h	; 46fe  -> DATA_sprites_A9FA 0x00a0
	defw 0a37ah,000e0h	; 4702  -> DATA_sprites_A37A 0x00e0
	defw 0a6fah,000e0h	; 4706  -> DATA_sprites_A6FA 0x00e0
	defw 0a4fah,00040h	; 470a  -> DATA_sprites_A4FA 0x0040

; ----------------------------------------------------------------------
; DATOS sprites_2: Ocho trozos
;   0x470e..0x472f  (33 bytes)
DATA_sprites_2:
	defb 008h	; 470e
	defw 0ab3ah,00200h	; 470f  -> DATA_sprites_AB3A 0x0200
	defw 0ad7ah,00100h	; 4713  -> DATA_sprites_AD7A 0x0100
	defw 0ae7ah,00100h	; 4717  -> DATA_sprites_AE7A 0x0100
	defw 0af7ah,00040h	; 471b  -> DATA_sprites_AF7A 0x0040
	defw 0ad3ah,00040h	; 471f  -> DATA_sprites_AD3A 0x0040
	defw 0b1bah,00040h	; 4723  -> DATA_sprites_B1BA 0x0040
	defw 0b1fah,00060h	; 4727  -> DATA_sprites_B1FA 0x0060
	defw 0afbah,00200h	; 472b  -> DATA_sprites_AFBA 0x0200

; ----------------------------------------------------------------------
; DATOS sprites_3: Once trozos
;   0x472f..0x475c  (45 bytes)
DATA_sprites_3:
	defb 00bh	; 472f
	defw 0a25ah,00120h	; 4730  -> DATA_sprites_A25A 0x0120
	defw 0a45ah,000a0h	; 4734  -> DATA_sprites_A45A 0x00a0
	defw 0a93ah,000c0h	; 4738  -> DATA_sprites_A93A 0x00c0
	defw 0a87ah,000c0h	; 473c  -> DATA_sprites_A87A 0x00c0
	defw 0a7dah,00020h	; 4740  -> DATA_sprites_A7DA 0x0020
	defw 0aa9ah,00020h	; 4744  -> DATA_sprites_AA9A 0x0020
	defw 0aa9ah,00020h	; 4748  -> DATA_sprites_AA9A 0x0020
	defw 0a53ah,000e0h	; 474c  -> DATA_sprites_A53A 0x00e0
	defw 0a61ah,000e0h	; 4750  -> DATA_sprites_A61A 0x00e0
	defw 0a9fah,000a0h	; 4754  -> DATA_sprites_A9FA 0x00a0
	defw 09b5ah,000c0h	; 4758  -> DATA_sprites_9B5A 0x00c0

; ======================================================================
; CODIGO 0x475c..0x4901  (421 bytes)
; ======================================================================


pantalla_de_partida:		; El panel de la derecha y la escena
	ld a,082h		;475c   ; pantalla apagada
	call 0e509h		;475e   ; registro_1 (743d)
	call borra_pantalla		;4761   ; en blanco
	call cambia_sprites		;4764   ; sprites
	call monta_fondo		;4767   ; fondo
	call pinta_marcador		;476a   ; los puntos
	ld de,0383ah		;476d   ; fila 1, columna 26
	ld hl,04901h		;4770   ; "TOP"
	ld bc,00003h		;4773   ; tres letras
	call 0e510h		;4776   ; texto_a_vram (7444)
	ld de,038bah		;4779   ; fila 5, columna 26
	ld hl,04904h		;477c   ; "1UP"
	ld bc,00003h		;477f
	call 0e510h		;4782   ; texto_a_vram (7444)
	ld a,(0e00eh)		;4785   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 6,a		;4788   ; dos jugadores?
	jr z,L_4798		;478a
	ld de,0393ah		;478c   ; fila 9, columna 26
	ld hl,04907h		;478f   ; "2UP"
	ld bc,00003h		;4792
	call 0e510h		;4795   ; texto_a_vram (7444)
L_4798:
	ld de,039d9h		;4798   ; fila 14, columna 25
	ld hl,0490fh		;479b   ; "ROUND"
	ld bc,00005h		;479e   ; cinco
	call 0e510h		;47a1   ; texto_a_vram (7444)
	ld de,03ab9h		;47a4   ; fila 21, columna 25
	ld hl,04914h		;47a7   ; "(C) SEGA"
	ld bc,00006h		;47aa
	call 0e589h		;47ad   ; copia_a_vram (74bd)
	ld de,03afah		;47b0   ; fila 23, columna 26
	ld hl,0491ah		;47b3   ; "1985"
	ld bc,00004h		;47b6
	call 0e589h		;47b9   ; copia_a_vram (74bd)
	ld hl,0e030h		;47bc   ; empieza el jugador 1
	ld (0e091h),hl		;47bf   ; los datos de que jugador
	ld hl,0e035h		;47c2   ; las marcas del jugador 1
	ld de,0e015h		;47c5   ; su estado, al que juega
	ld bc,0001bh		;47c8   ; 28 bytes
	ldir		;47cb
	call reloj_a_cero		;47cd   ; el reloj de la escena
	call 0e59eh		;47d0   ; pinta_vuelta (74d2) | el numero de vuelta
	ld a,0e2h		;47d3   ; pantalla encendida
	jp 0e509h		;47d5   ; registro_1 (743d)
dibujos_del_fondo:		; Los caracteres de las escenas en los tres tercios
	ld de,00200h		;47d8   ; primer tercio, caracter 40
	ld h,0ffh		;47db   ; macizos: solo cambiara su color
	ld bc,00030h		;47dd   ; seis caracteres
	call 0e523h		;47e0   ; rellena (7457)
	ld de,004e0h		;47e3   ; desde el 9C
	ld hl,09c1ah		;47e6   ; dibujos de la explosion y de la nave nodriza
	ld bc,00320h		;47e9   ; cien caracteres
	call 0e589h		;47ec   ; copia_a_vram (74bd)
	ld de,00980h		;47ef   ; segundo tercio, desde el 30
	ld hl,0926ah		;47f2   ; el horizonte
	ld bc,00058h		;47f5   ; once caracteres
	call 0e589h		;47f8   ; copia_a_vram (74bd)
	ld de,009d8h		;47fb   ; los postes
	ld bc,00120h		;47fe   ; 36 caracteres
	ld h,000h		;4801   ; vacias
	call 0e523h		;4803   ; rellena (7457)
	ld de,00af8h		;4806   ; los siete de los muros
	ld bc,00038h		;4809
	ld h,000h		;480c   ; vacios
	call 0e523h		;480e   ; rellena (7457)
	ld de,00ce0h		;4811   ; el 9C del segundo tercio
	ld hl,09c1ah		;4814   ; datos: dibujos nodriza
	ld bc,00320h		;4817
	call 0e589h		;481a   ; copia_a_vram (74bd)
	ld de,01180h		;481d   ; tercer tercio, caracter 30
	ld hl,092c2h		;4820   ; vacio
	ld bc,00008h		;4823
	call 0e589h		;4826   ; copia_a_vram (74bd)
	ld b,004h		;4829   ; cuatro veces
franjas_de_caracteres:		; Las diez filas del suelo
	push bc			;482b
	ld hl,092cah		;482c   ; diez caracteres
	ld bc,00050h		;482f
	call 0e58ch		;4832   ; copia_seguida (74c0)
	pop bc			;4835
	djnz franjas_de_caracteres		;4836
	ld de,01198h		;4838   ; caracter 33
	ld hl,0931ah		;483b   ; el borde redondeado
	ld bc,00008h		;483e
	call 0e589h		;4841   ; copia_a_vram (74bd)
	ld de,011b8h		;4844   ; caracter 37
	ld hl,09322h		;4847   ; datos: borde 37
	call 0e589h		;484a   ; copia_a_vram (74bd)
	ld de,012c8h		;484d   ; los postes, abajo
	ld bc,00120h		;4850
	ld h,000h		;4853
	call 0e523h		;4855   ; rellena (7457)
	ld de,013e8h		;4858   ; los siete de los muros
	ld bc,00038h		;485b
	ld h,000h		;485e
	call 0e523h		;4860   ; rellena (7457)
	ld de,014e0h		;4863   ; el 9C del tercer tercio
	ld hl,09c1ah		;4866   ; datos: dibujos nodriza
	ld bc,00320h		;4869
	call 0e589h		;486c   ; copia_a_vram (74bd)
	ld de,02180h		;486f   ; colores: primer tercio
	ld hl,0938ah		;4872   ; los del panel
	ld bc,00080h		;4875
	call 0e589h		;4878   ; copia_a_vram (74bd)
	ld de,02200h		;487b   ; las seis filas del cielo
	ld h,000h		;487e
	ld bc,00030h		;4880
	call 0e523h		;4883   ; rellena (7457)
	ld de,024e0h		;4886   ; los colores de la explosion y la nave nodriza
	ld hl,09f3ah		;4889   ; datos: colores nodriza
	ld bc,00320h		;488c
	call 0e589h		;488f   ; copia_a_vram (74bd)
	ld de,02980h		;4892   ; segundo tercio
	ld hl,093a2h		;4895   ; el horizonte
	ld bc,00058h		;4898
	call 0e589h		;489b   ; copia_a_vram (74bd)
	ld bc,00120h		;489e   ; 36 caracteres
	ld h,0e4h		;48a1   ; blanco sobre azul oscuro
	call 0e526h		;48a3   ; rellena_seguido (745a)
	ld de,02af8h		;48a6   ; los siete de los muros
	ld bc,00038h		;48a9
	ld h,04fh		;48ac
	call 0e523h		;48ae   ; rellena (7457)
	ld de,02ce0h		;48b1   ; colores del 9C
	ld hl,09f3ah		;48b4   ; datos: colores nodriza
	ld bc,00320h		;48b7
	call 0e589h		;48ba   ; copia_a_vram (74bd)
	ld hl,093fah		;48bd   ; los del suelo en la primera vuelta
	ld a,(0e017h)		;48c0   ; la vuelta, desde 0
	or a			;48c3   ; es la primera?
	jr z,colores_del_suelo		;48c4
	ld hl,094a2h		;48c6   ; los de despues
colores_del_suelo:		; Tercer tercio
	ld de,03180h		;48c9   ; caracter 30
	ld bc,00058h		;48cc
	call 0e589h		;48cf   ; copia_a_vram (74bd)
	add hl,bc			;48d2   ; lo que sigue
	ld b,003h		;48d3   ; tres veces lo mismo
franja_de_color:		; Diez caracteres
	push bc			;48d5
	ld bc,00050h		;48d6
	call 0e58ch		;48d9   ; copia_seguida (74c0)
	pop bc			;48dc
	djnz franja_de_color		;48dd
	ld de,032c8h		;48df   ; los postes
	ld bc,00120h		;48e2
	ld h,0e4h		;48e5   ; blanco sobre azul oscuro
	call 0e523h		;48e7   ; rellena (7457)
	ld de,033e8h		;48ea   ; los siete de los muros
	ld bc,00030h		;48ed
	ld h,04fh		;48f0
	call 0e523h		;48f2   ; rellena (7457)
	ld de,034e0h		;48f5   ; colores del 9C
	ld hl,09f3ah		;48f8   ; datos: colores nodriza
	ld bc,00320h		;48fb
	jp 0e589h		;48fe   ; copia_a_vram (74bd)

; ----------------------------------------------------------------------
; DATOS texto_top: "TOP"
;   0x4901..0x4904  (3 bytes)
DATA_texto_top:
	defb 054h,04fh,050h	; 4901

; ----------------------------------------------------------------------
; DATOS texto_1up: "1UP"
;   0x4904..0x4907  (3 bytes)
DATA_texto_1up:
	defb 061h,055h,050h	; 4904

; ----------------------------------------------------------------------
; DATOS texto_2up: "2UP"
;   0x4907..0x490a  (3 bytes)
DATA_texto_2up:
	defb 062h,055h,050h	; 4907

; ----------------------------------------------------------------------
; DATOS texto_scene: "SCENE": no lo pinta nadie
;   0x490a..0x490f  (5 bytes)
DATA_texto_scene:
	defb 053h,043h,045h,04eh,045h	; 490a

; ----------------------------------------------------------------------
; DATOS texto_round: "ROUND"
;   0x490f..0x4914  (5 bytes)
DATA_texto_round:
	defb 052h,04fh,055h,04eh,044h	; 490f

; ----------------------------------------------------------------------
; DATOS texto_c_sega: "(C)" y las cuatro letras de SEGA
;   0x4914..0x491a  (6 bytes)
DATA_texto_c_sega:
	defb 01bh,000h,01ch,01dh,01eh,01fh	; 4914

; ----------------------------------------------------------------------
; DATOS texto_1985: "1985", en cifras del marcador
;   0x491a..0x491e  (4 bytes)
DATA_texto_1985:
	defb 021h,029h,028h,025h	; 491a

; ======================================================================
; CODIGO 0x491e..0x4a0c  (238 bytes)
; ======================================================================


cuenta_acierto:		; Un enemigo mas; cada tantos, un deposito de combustible
	ld hl,0e015h		;491e   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	set 0,(hl)		;4921   ; a pintar los aciertos
	ld hl,(0e018h)		;4923   ; los aciertos de la vuelta
	inc hl			;4926   ; uno mas
	ld (0e018h),hl		;4927   ; los aciertos de la vuelta
	ld hl,0e026h		;492a   ; aciertos desde el ultimo deposito
	inc (hl)			;492d   ; los que van desde el ultimo deposito
	ld a,(0e084h)		;492e   ; los que hacen falta, segun la vuelta
	cp (hl)			;4931
	ret nc			;4932   ; aun no
	ld (hl),000h		;4933   ; a cero
	ld a,00dh		;4935   ; el siguiente objeto sera un deposito
	ld (0e027h),a		;4937   ; el objeto ganado
	ret			;493a

; ----------------------------------------------------------------------
; =====  Rotulos  =====
; ----------------------------------------------------------------------
pinta_aciertos:		; Si han cambiado
	ld de,03831h		;493b   ; fila 1, columna 17
	ld hl,0e015h		;493e   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	bit 0,(hl)		;4941   ; hay que pintarlos?
	ret z			;4943
	res 0,(hl)		;4944   ; ya no
	call 0e500h		;4946   ; apunta_vram (7434) | a la VRAM
	ld hl,(0e018h)		;4949   ; cuantos
	jp 0e5c7h		;494c   ; tres_cifras (74fb) | en decimal
rotulo_start:		; "START", y la musica del principio la primera vez
	di			;494f   ; sin interrupciones mientras se escribe en la VRAM
	ld c,003h		;4950   ; tres tiempos de espera
	ld ix,0e010h		;4952   ; los datos del que juega
	bit 1,(ix+005h)		;4956   ; ya se ha tocado?
	jr nz,pon_start		;495a
	set 1,(ix+005h)		;495c   ; las marcas del jugador
	set 2,(ix+005h)		;4960   ; las marcas del jugador
	ld a,08eh		;4964   ; la musica del principio
	ld (0eac0h),a		;4966   ; el sonido pedido
	ld c,008h		;4969   ; ocho tiempos
pon_start:		; Con la ronda debajo
	ld a,c			;496b
	ld (0e080h),a		;496c   ; la espera
	ld a,080h		;496f
	ld (0e01fh),a		;4971   ; a pintar el deposito
	ld de,0398dh		;4974   ; fila 12, columna 13
	ld hl,04a0ch		;4977   ; " START "
	ld bc,00007h		;497a   ; siete
	call 0e510h		;497d   ; texto_a_vram (7444)
	ld de,03984h		;4980   ; fila 12, columna 4
	jp 0e61fh		;4983   ; que_jugador (7553) | y "PLAYER"
quita_rotulo:		; Doce letras en blanco
	di			;4986   ; sin interrupciones mientras se escribe en la VRAM
	ld hl,04a1fh		;4987   ; "ROUND UP!!"
	ld de,03967h		;498a   ; fila 11, columna 7
	ld bc,0000ch		;498d   ; doce
	call 0e510h		;4990   ; texto_a_vram (7444)
	ei			;4993   ; interrupciones otra vez
	ret			;4994
rotulo_empty:		; " EMPTY!": sin combustible
	ld a,(0e016h)		;4995   ; la escena, de 0 a 3
	cp 002h		;4998   ; en el espacio
	call z,quita_power		;499a   ; quita el de POWER UP
	ld de,03888h		;499d   ; fila 4, columna 8
	ld hl,04a3eh		;49a0   ; datos: texto empty
	ld bc,00009h		;49a3   ; nueve
	jp 0e510h		;49a6   ; texto_a_vram (7444)
rotulo_power:		; "PLAYER POWER UP!", parpadeando en el espacio
	ld ix,0e0eah		;49a9   ; el rotulo de POWER UP: 7 en marcha, 6 se acaba, 0 puesto
	ld a,(0e00eh)		;49ad   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 4,a		;49b0   ; no al acabar la escena
	ret nz			;49b2
	ld a,(0e016h)		;49b3   ; la escena, de 0 a 3
	cp 002h		;49b6   ; solo en el espacio
	ret nz			;49b8
	ld a,(ix+000h)		;49b9   ; sus marcas
	or a			;49bc   ; sin nada que decir
	jr z,quita_power		;49bd
	bit 7,(ix+000h)		;49bf   ; en marcha?
	ret z			;49c3
	bit 6,(ix+000h)		;49c4   ; se acaba?
	jr nz,quita_power		;49c8
	dec (ix+002h)		;49ca   ; once cuadros
	ret p			;49cd
	ld (ix+002h),00ah		;49ce   ; otros once
	bit 0,(ix+000h)		;49d2   ; puesto?
	jr nz,borra_power		;49d6   ; si: a borrarlo
	set 0,(ix+000h)		;49d8   ; no: a ponerlo
	ld hl,04a33h		;49dc   ; "POWER UP!"
	ld de,03887h		;49df   ; fila 4, columna 7
	ld bc,0000bh		;49e2   ; once
	jp 0e510h		;49e5   ; texto_a_vram (7444)
quita_power:		; Borra la ficha y el rotulo
	ld ix,0e0eah		;49e8   ; el rotulo de POWER UP: 7 en marcha, 6 se acaba, 0 puesto
	ld hl,0e0eah		;49ec   ; el rotulo de POWER UP: 7 en marcha, 6 se acaba, 0 puesto
	ld de,0e0ebh		;49ef   ; lo de detras
	ld bc,00003h		;49f2   ; cuatro bytes
	ld (hl),000h		;49f5   ; a cero
	ldir		;49f7
borra_power:		; Once letras
	set 5,(ix+000h)		;49f9   ; hay que volver a pintar
	res 0,(ix+000h)		;49fd   ; sus marcas
	ld h,0c0h		;4a01   ; espacio
	ld de,03887h		;4a03   ; fila 4, columna 7
	ld bc,0000bh		;4a06
	jp 0e523h		;4a09   ; rellena (7457)

; ----------------------------------------------------------------------
; DATOS texto_start: " START "
;   0x4a0c..0x4a13  (7 bytes)
DATA_texto_start:
	defb 040h,053h,054h,041h,052h,054h,040h	; 4a0c

; ----------------------------------------------------------------------
; DATOS texto_game_over: " GAME  OVER "
;   0x4a13..0x4a1f  (12 bytes)
DATA_texto_game_over:
	defb 040h,047h,041h,04dh,045h,040h,040h,04fh,056h,045h,052h,040h	; 4a13  @GAME@@OVER@

; ----------------------------------------------------------------------
; DATOS texto_round_up: " ROUND UP!! "
;   0x4a1f..0x4a2b  (12 bytes)
DATA_texto_round_up:
	defb 040h,052h,04fh,055h,04eh,044h,040h,055h,050h,06eh,06eh,040h	; 4a1f  @ROUND@UPnn@

; ----------------------------------------------------------------------
; DATOS texto_player: " PLAYER "
;   0x4a2b..0x4a33  (8 bytes)
DATA_texto_player:
	defb 040h,050h,04ch,041h,059h,045h,052h,040h	; 4a2b  @PLAYER@

; ----------------------------------------------------------------------
; DATOS texto_power_up: " POWER UP! "
;   0x4a33..0x4a3e  (11 bytes)
DATA_texto_power_up:
	defb 040h,050h,04fh,057h,045h,052h,040h,055h,050h,06eh,040h	; 4a33  @POWER@UPn@

; ----------------------------------------------------------------------
; DATOS texto_empty: " EMPTY ! "
;   0x4a3e..0x4a47  (9 bytes)
DATA_texto_empty:
	defb 040h,045h,04dh,050h,054h,059h,040h,06eh,040h	; 4a3e  @EMPTY@n@

; ======================================================================
; CODIGO 0x4a47..0x4bee  (423 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Las teclas de la muestra  =====
; ----------------------------------------------------------------------
teclas_de_muestra:		; En vez del teclado, una lista de la ROM
	ld hl,0e077h		;4a47   ; la muestra: 7, en marcha; 0, acabada
	bit 7,(hl)		;4a4a   ; hay muestra?
	ret z			;4a4c
	ld a,(0e00eh)		;4a4d   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 1,a		;4a50   ; y escena?
	ret z			;4a52
	ld bc,(0e07ch)		;4a53   ; B, cuadros; C, teclas
	djnz pon_teclas		;4a57   ; siguen las mismas
	ld hl,(0e07ah)		;4a59   ; por donde va
	inc hl			;4a5c   ; el siguiente
	ld bc,0909ah		;4a5d   ; donde acaba la lista
	or a			;4a60
	sbc hl,bc		;4a61   ; ha llegado?
	jr nc,lista_acabada		;4a63
	add hl,bc			;4a65
	ld b,(hl)			;4a66   ; los cuadros
	inc hl			;4a67
	ld c,(hl)			;4a68   ; y las teclas
	ld (0e07ah),hl		;4a69   ; por donde va la lista de teclas
pon_teclas:		; Como si se hubieran pulsado
	ld (0e07ch),bc		;4a6c   ; cuadros que quedan y teclas
	ld a,c			;4a70
	ld (0e008h),a		;4a71   ; lo apretado: 1 arriba, 2 abajo, 4 izquierda, 8 derecha, 10 boton 1, 20 boton 2
	ret			;4a74
lista_acabada:		; Se acabo la muestra
	ld hl,0e077h		;4a75   ; la muestra: 7, en marcha; 0, acabada
	set 0,(hl)		;4a78   ; bit 0
	ret			;4a7a

; ----------------------------------------------------------------------
; =====  Teclado y mandos  =====
; ----------------------------------------------------------------------
lee_mandos:		; En el titulo mira 1 y 2; en la partida, direcciones y botones
	ld a,(0e070h)		;4a7b   ; distinto de cero: en la presentacion
	or a			;4a7e   ; en la presentacion, nada
	ret nz			;4a7f
	ld hl,0e00eh		;4a80   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 7,(hl)		;4a83   ; hay partida?
	jr nz,mandos_de_partida		;4a85
	xor a			;4a87   ; fila 0 del teclado
	call 00141h		;4a88   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 1,a		;4a8b   ; el 1
	jr z,un_jugador		;4a8d
	bit 2,a		;4a8f   ; el 2
	jr nz,botones_en_titulo		;4a91
dos_jugadores:		; Con la tecla 2 o un boton del mando 2
	set 7,(hl)		;4a93   ; hay partida
	set 6,(hl)		;4a95   ; y de dos
	ret			;4a97
un_jugador:		; Con la tecla 1 o un boton del mando 1
	set 7,(hl)		;4a98   ; hay partida
	res 6,(hl)		;4a9a   ; de uno
	ret			;4a9c
botones_en_titulo:		; Los mandos
	ld e,08fh		;4a9d   ; mando 1
	ld a,00fh		;4a9f   ; registro 15 del PSG
	call 00093h		;4aa1   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;4aa4   ; registro 14: el mando
	call 00096h		;4aa6   ; BIOS RDPSG - Reads value from PSG-register
	bit 4,a		;4aa9   ; boton 1
	jr z,un_jugador		;4aab
	bit 5,a		;4aad   ; boton 2
	jr z,un_jugador		;4aaf
	ld e,0cfh		;4ab1   ; mando 2
	ld a,00fh		;4ab3
	call 00093h		;4ab5   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;4ab8
	call 00096h		;4aba   ; BIOS RDPSG - Reads value from PSG-register
	bit 4,a		;4abd   ; boton 1
	jr z,dos_jugadores		;4abf
	bit 5,a		;4ac1   ; boton 2
	jr z,dos_jugadores		;4ac3
	ret			;4ac5
mandos_de_partida:		; B, los bits de lo apretado
	ld b,000h		;4ac6   ; nada apretado
	bit 6,(hl)		;4ac8   ; de dos jugadores?
	jr z,teclas_1		;4aca   ; no: las teclas del 1
	ld a,(0e091h)		;4acc   ; los datos de que jugador
	cp 050h		;4acf   ; juega el segundo?
	jr nz,teclas_1		;4ad1   ; no
	ld a,007h		;4ad3   ; fila 7: TAB
	call 00141h		;4ad5   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 3,a		;4ad8   ; suelta
	jr nz,ctrl_2		;4ada
	set 4,b		;4adc   ; boton 1
ctrl_2:		; CTRL
	ld a,006h		;4ade   ; fila 6
	call 00141h		;4ae0   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 1,a		;4ae3   ; CTRL
	jr nz,s_2		;4ae5
	set 5,b		;4ae7   ; boton 2
s_2:		; S
	ld a,005h		;4ae9   ; fila 5
	call 00141h		;4aeb   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 0,a		;4aee   ; S
	jr nz,x_2		;4af0
	set 2,b		;4af2   ; izquierda
x_2:		; X
	bit 5,a		;4af4   ; X
	jr nz,f_2		;4af6
	set 1,b		;4af8   ; abajo
f_2:		; F
	ld a,003h		;4afa   ; fila 3
	call 00141h		;4afc   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 3,a		;4aff   ; F
	jr nz,e_2		;4b01
	set 3,b		;4b03   ; derecha
e_2:		; E
	bit 2,a		;4b05   ; E
	jr nz,mando_2		;4b07
	set 0,b		;4b09   ; arriba
mando_2:		; El segundo mando
	ld e,0cfh		;4b0b
	jr junta_mando		;4b0d
teclas_1:		; GRAPH, espacio y flechas
	ld a,006h		;4b0f   ; fila 6
	call 00141h		;4b11   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 2,a		;4b14   ; GRAPH
	jr nz,espacio_1		;4b16
	set 4,b		;4b18   ; boton 1
espacio_1:		; La barra
	ld a,008h		;4b1a   ; fila 8
	call 00141h		;4b1c   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	bit 0,a		;4b1f   ; la barra
	jr nz,izquierda_1		;4b21
	set 5,b		;4b23   ; boton 2
izquierda_1:		; Flechas
	bit 4,a		;4b25   ; izquierda
	jr nz,arriba_1		;4b27
	set 2,b		;4b29
arriba_1:		; Arriba
	bit 5,a		;4b2b   ; arriba
	jr nz,abajo_1		;4b2d
	set 0,b		;4b2f
abajo_1:		; Abajo
	bit 6,a		;4b31   ; abajo
	jr nz,derecha_1		;4b33
	set 1,b		;4b35
derecha_1:		; Derecha
	bit 7,a		;4b37   ; derecha
	jr nz,mando_1		;4b39
	set 3,b		;4b3b
mando_1:		; El primer mando
	ld e,08fh		;4b3d
junta_mando:		; Teclado o mando, lo mismo da
	ld a,00fh		;4b3f   ; registro 15 del PSG
	call 00093h		;4b41   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;4b44   ; registro 14
	call 00096h		;4b46   ; BIOS RDPSG - Reads value from PSG-register
	cpl			;4b49   ; en el PSG, lo apretado es 0
	or b			;4b4a   ; mas las teclas
	ld (0e008h),a		;4b4b   ; lo apretado: 1 arriba, 2 abajo, 4 izquierda, 8 derecha, 10 boton 1, 20 boton 2
	ret			;4b4e

; ----------------------------------------------------------------------
; =====  Cosas sueltas  =====
; ----------------------------------------------------------------------
a_puntos:		; De una direccion de la pantalla (HL) a linea (D) y columna (E) en puntos
	ld de,0c800h		;4b4f   ; quita 0x3800
	add hl,de			;4b52
	ld a,l			;4b53
	and 0e0h		;4b54   ; las tres de abajo de la fila
	rr h		;4b56
	rra			;4b58
	rr h		;4b59
	rra			;4b5b
	ld d,a			;4b5c
	ld a,l			;4b5d
	and 01fh		;4b5e   ; la columna
	rlca			;4b60   ; por ocho
	rlca			;4b61
	rlca			;4b62
	ld e,a			;4b63
	ret			;4b64
espera_larga:		; E cuentas de 65.536
	ld bc,00000h		;4b65   ; 65.536
una_cuenta:		; Una
	dec bc			;4b68
	ld a,c			;4b69   ; B y C a cero?
	or b			;4b6a
	jr nz,una_cuenta		;4b6b
	dec e			;4b6d   ; otra cuenta larga
	jr nz,espera_larga		;4b6e
	ret			;4b70
azar:		; A, un numero al azar
	push hl			;4b71   ; se guarda HL
	ld hl,(0e00ah)		;4b72   ; los dieciseis bits de la semilla
	ld a,h			;4b75   ; mezcla unos bits con otros
	rrca			;4b76
	rrca			;4b77
	xor h			;4b78
	rrca			;4b79
	xor l			;4b7a
	rrca			;4b7b
	rrca			;4b7c
	rrca			;4b7d
	rrca			;4b7e
	xor l			;4b7f
	rra			;4b80
	adc hl,hl		;4b81   ; la semilla, a la izquierda, con el bit nuevo
	jr nz,con_refresco		;4b83   ; no puede quedar a cero
	ld hl,0733ch		;4b85   ; si lo esta, se pone esta
con_refresco:		; Y algo que cambia solo
	ld a,r		;4b88   ; el contador de refresco del Z80
	xor l			;4b8a
	ld (0e00ah),hl		;4b8b   ; la semilla del azar
	pop hl			;4b8e
	ret			;4b8f

; ----------------------------------------------------------------------
; =====  El reloj de la escena  =====
; ----------------------------------------------------------------------
reloj_de_escena:		; Cada segundo; pide las oleadas y acaba la escena a los 66
	ld hl,0e01ah		;4b90   ; los cuadros del segundo
	inc (hl)			;4b93
	ld a,03ch		;4b94   ; sesenta cuadros
	cp (hl)			;4b96
	ret nz			;4b97   ; aun no
	ld (hl),000h		;4b98   ; un segundo mas
	inc hl			;4b9a
	inc (hl)			;4b9b
	ld a,(0e01dh)		;4b9c   ; cuando toca la oleada
	ld d,(hl)			;4b9f   ; los segundos
	cp d			;4ba0
	jr nz,mira_fin		;4ba1   ; no es ahora
	ex af,af'			;4ba3
	ld e,003h		;4ba4   ; cada tres segundos
	ld a,(0e017h)		;4ba6   ; la vuelta, desde 0
	cp 004h		;4ba9   ; hasta la cuarta vuelta
	jr c,apunta_oleada		;4bab
	dec e			;4bad   ; desde la quinta, cada dos
apunta_oleada:		; La siguiente
	ex af,af'			;4bae
	add a,e			;4baf   ; en tantos segundos
	ld (0e01dh),a		;4bb0   ; cuando toca la proxima oleada
	ld hl,0e015h		;4bb3   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	set 6,(hl)		;4bb6   ; bit 6: a mandar una oleada
mira_fin:		; Se acaba el tiempo?
	ld a,041h		;4bb8   ; 65 segundos
	cp d			;4bba
	ret nc			;4bbb   ; aun no
	ld a,(0e016h)		;4bbc   ; la escena, de 0 a 3
	cp 003h		;4bbf   ; la nave nodriza no va por tiempo
	ret z			;4bc1
	push af			;4bc2
	call todo_quieto		;4bc3   ; quita enemigos y para el juego
	pop af			;4bc6
	cp 001h		;4bc7   ; la llanura?
	jr z,despega		;4bc9   ; la nave despega
	ld hl,0e00eh		;4bcb   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	set 4,(hl)		;4bce   ; bit 4: fin de escena
	ld a,002h		;4bd0   ; dos tiempos
	ld (0e080h),a		;4bd2   ; los tiempos de espera
reloj_a_cero:		; Cuadros y segundos a cero; la primera oleada, en el 1
	ld hl,04beeh		;4bd5   ; cuatro bytes
	ld de,0e01ah		;4bd8   ; los cuadros del segundo
	ld bc,00004h		;4bdb
	ldir		;4bde
	ret			;4be0
despega:		; La nave pasa a tipo 1C
	ld hl,0e114h		;4be1   ; el tipo de la nave
	ld a,01ch		;4be4   ; ya esta en ello?
	cp (hl)			;4be6
	ret z			;4be7
	ld (hl),a			;4be8
	xor a			;4be9
	ld (0e115h),a		;4bea   ; las marcas de la nave
	ret			;4bed

; ----------------------------------------------------------------------
; DATOS inicio_reloj: Cuadros, segundos, indice de muros y segundo de la
;   primera oleada
;   0x4bee..0x4bf2  (4 bytes)
DATA_inicio_reloj:
	defb 000h,000h,000h,001h	; 4bee

; ----------------------------------------------------------------------
; DATOS resto_multiplica: Codigo que no llama nadie: suma a HL B veces DE (inc
;   b / dec b / ret z / push hl / ld hl,0 / add hl,de / djnz / ex de,hl / pop
;   hl / add hl,de / ret)
;   0x4bf2..0x4c00  (14 bytes)
DATA_resto_multiplica:
	defb 004h,005h,0c8h,0e5h,021h,000h,000h,019h,010h,0fdh,0ebh,0e1h,019h,0c9h	; 4bf2  ....!.........

; ======================================================================
; CODIGO 0x4c00..0x4c5d  (93 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  PAUSE  =====
; ----------------------------------------------------------------------
rotulo_pausa:		; "PAUSE!" parpadea mientras dure
	ld a,(0e00eh)		;4c00   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 1,a		;4c03   ; hay escena?
	ret z			;4c05
	ld ix,0e00ch		;4c06   ; la ficha del rotulo
	ld a,(0e001h)		;4c0a   ; la pausa
	or a			;4c0d   ; en pausa?
	jr nz,en_pausa		;4c0e   ; si
	bit 7,(ix+000h)		;4c10   ; se acaba de quitar?
	ret z			;4c14
	res 7,(ix+000h)		;4c15   ; ya no
	jr quita_pausa		;4c19
en_pausa:		; Sin sonido y parpadeando
	push af			;4c1b
	exx			;4c1c
	call volumenes_a_cero		;4c1d   ; volumenes a cero
	exx			;4c20
	pop af			;4c21
	bit 7,(ix+000h)		;4c22   ; es el principio?
	jr z,empieza_pausa		;4c26
	dec (ix+001h)		;4c28   ; diez cuadros
	ret nz			;4c2b
	ld (ix+001h),00ah		;4c2c   ; la espera
	bit 0,(ix+000h)		;4c30   ; puesto?
	jr z,pon_pausa		;4c34   ; no: a ponerlo
quita_pausa:		; Ocho espacios
	res 0,(ix+000h)		;4c36   ; sus marcas
	ld h,000h		;4c3a   ; caracter 0
	ld bc,00008h		;4c3c   ; ocho
	ld de,03a58h		;4c3f   ; fila 18, columna 24
	jp 0e523h		;4c42   ; rellena (7457)
empieza_pausa:		; La primera vez dura mas
	set 7,(ix+000h)		;4c45   ; sus marcas
	ld (ix+001h),00fh		;4c49   ; quince cuadros
pon_pausa:		; " PAUSE! "
	set 0,(ix+000h)		;4c4d   ; sus marcas
	ld hl,04c5dh		;4c51   ; datos: texto pause
	ld bc,00008h		;4c54   ; ocho
	ld de,03a58h		;4c57   ; fila 18, columna 24
	jp 0e510h		;4c5a   ; texto_a_vram (7444)

; ----------------------------------------------------------------------
; DATOS texto_pause: " PAUSE! "
;   0x4c5d..0x4c65  (8 bytes)
DATA_texto_pause:
	defb 040h,050h,041h,055h,053h,045h,06eh,040h	; 4c5d  @PAUSEn@

; ======================================================================
; CODIGO 0x4c65..0x4da1  (316 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El VDP y las letras  =====
; ----------------------------------------------------------------------
prepara_vdp:		; Registros, VRAM en blanco y nada en pantalla
	call registros_vdp		;4c65
	call vram_a_cero		;4c68
	jp borra_pantalla		;4c6b
letras:		; Las letras, blancas, en los tres tercios
	ld de,00000h		;4c6e   ; primer tercio
	ld hl,0909ah		;4c71   ; 48 letras y cifras
	ld bc,00180h		;4c74
	call 0e589h		;4c77   ; copia_a_vram (74bd)
	ld de,00800h		;4c7a   ; segundo tercio
	ld hl,0909ah		;4c7d   ; datos: letras
	ld bc,00180h		;4c80
	call 0e589h		;4c83   ; copia_a_vram (74bd)
	ld de,01000h		;4c86   ; tercer tercio
	ld hl,0909ah		;4c89   ; datos: letras
	ld bc,00180h		;4c8c
	call 0e589h		;4c8f   ; copia_a_vram (74bd)
	ld de,02000h		;4c92   ; sus colores
	ld h,0f0h		;4c95   ; blanco sobre el fondo
	ld bc,00180h		;4c97
	call 0e523h		;4c9a   ; rellena (7457)
	ld de,02800h		;4c9d   ; colores, tercio 2, caracter 00
	ld h,0f0h		;4ca0
	ld bc,00180h		;4ca2
	call 0e523h		;4ca5   ; rellena (7457)
	ld de,03000h		;4ca8   ; colores, tercio 3, caracter 00
	ld h,0f0h		;4cab
	ld bc,00180h		;4cad
	jp 0e523h		;4cb0   ; rellena (7457)
registros_vdp:		; Los ocho
	ld hl,04058h		;4cb3   ; datos: valores vdp
	ld d,080h		;4cb6   ; registro 0
	ld b,008h		;4cb8   ; ocho
	ld a,(00006h)		;4cba   ; el puerto que dice la BIOS
	inc a			;4cbd   ; el de ordenes
	ld c,a			;4cbe
un_registro:		; El valor y el numero
	ld a,(hl)			;4cbf   ; el valor
	out (c),a		;4cc0
	ld a,d			;4cc2   ; 80 mas el numero de registro
	out (c),a		;4cc3
	inc d			;4cc5
	inc hl			;4cc6
	djnz un_registro		;4cc7
	ret			;4cc9
vram_a_cero:		; 16.384 bytes desde 0x3800: da la vuelta y borra toda la VRAM
	ld de,03800h		;4cca   ; fila 0, columna 0
	ld bc,04000h		;4ccd   ; datos: cabecera
	ld h,000h		;4cd0
	jp 0e523h		;4cd2   ; rellena (7457)
respiro:		; Dos push y pop: tiempo para el VDP
	push af			;4cd5
	pop af			;4cd6
	push af			;4cd7
	pop af			;4cd8
	ret			;4cd9
rellena_bloque:		; B filas de C caracteres con H
	push bc			;4cda   ; se devuelve como estaba
	push de			;4cdb
	push hl			;4cdc
fila_rellena:		; Una fila
	push bc			;4cdd
	ld b,000h		;4cde
	call 0e523h		;4ce0   ; rellena (7457)
	push hl			;4ce3
	ld hl,00020h		;4ce4   ; una fila de pantalla
	add hl,de			;4ce7
	ex de,hl			;4ce8
	pop hl			;4ce9
	pop bc			;4cea
	djnz fila_rellena		;4ceb
	pop hl			;4ced
	pop de			;4cee
	pop bc			;4cef
	ret			;4cf0
borra_pantalla:		; Los 768 nombres a cero
	ld de,03800h		;4cf1   ; la tabla de nombres
	call 0e500h		;4cf4   ; apunta_vram (7434)
	ld h,000h		;4cf7
	ld bc,00300h		;4cf9   ; 768
	jp 0e526h		;4cfc   ; rellena_seguido (745a)
ficha_de_bloque:		; Ficha A de seis bytes: medidas en BC, donde en DE y el dibujo en HL
	add a,a			;4cff   ; por seis
	ld d,a			;4d00
	add a,a			;4d01
	add a,d			;4d02
	ld d,000h		;4d03
	ld e,a			;4d05
	add hl,de			;4d06
lee_bloque:		; La que apunta HL
	ld c,(hl)			;4d07   ; columnas
	inc hl			;4d08
	ld b,(hl)			;4d09   ; filas
	inc hl			;4d0a
	ld e,(hl)			;4d0b   ; donde
	inc hl			;4d0c
	ld d,(hl)			;4d0d
	inc hl			;4d0e
	ld a,(hl)			;4d0f   ; y el dibujo
	inc hl			;4d10
	ld h,(hl)			;4d11
	ld l,a			;4d12
	ret			;4d13

; ----------------------------------------------------------------------
; =====  La partida  =====
; ----------------------------------------------------------------------
partida:		; Un cuadro: esperas, choques, fines de escena y de vuelta, o juego
	ei			;4d14   ; a esperar la interrupcion
	halt			;4d15
	ld hl,0e00eh		;4d16   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 1,(hl)		;4d19   ; la escena esta montada?
	jr z,mira_estado		;4d1b
	ld a,(0e001h)		;4d1d   ; en pausa?
	or a			;4d20
	jr nz,partida		;4d21   ; si: nada
mira_estado:		; Los bits del estado
	bit 1,(hl)		;4d23
	jp z,espera_rotulo		;4d25   ; aun no: a esperar el rotulo
	bit 2,(hl)		;4d28   ; choque o sin combustible
	jp nz,tras_choque		;4d2a
	bit 3,(hl)		;4d2d   ; nave nodriza destruida o escapada
	jp nz,fin_de_vuelta		;4d2f
	bit 4,(hl)		;4d32   ; fin de escena
	jp nz,fin_de_escena		;4d34
	call un_cuadro_de_juego		;4d37   ; lo normal
	jp partida		;4d3a
espera_rotulo:		; Hasta que se quite "START"
	call tiempos		;4d3d
	jp c,partida		;4d40
	di			;4d43   ; sin interrupciones mientras se escribe en la VRAM
	call arranca_escena		;4d44   ; pinta el fondo y arranca
	ld a,0e2h		;4d47
	call 0e509h		;4d49   ; registro_1 (743d) | pantalla encendida
	ei			;4d4c   ; interrupciones otra vez
	jp partida		;4d4d
arranca_escena:		; El fondo, la nave y los datos de la vuelta
	ld ix,0e010h		;4d50   ; los datos del que juega
	call pinta_fondo		;4d54   ; el fondo
	call objetos_en_marcha		;4d57   ; objetos en marcha, enemigos aun no
	ld hl,0e00eh		;4d5a   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	set 1,(hl)		;4d5d   ; escena montada
	call pon_nave		;4d5f   ; la nave
	set 6,(ix+005h)		;4d62   ; la primera oleada, cuanto antes
	ld a,05ah		;4d66   ; 90 cuadros sin enemigos
	ld (0e082h),a		;4d68   ; cuadros sin enemigos al empezar
datos_de_la_vuelta:		; La musica y los seis numeros de dificultad
	bit 2,(ix+005h)		;4d6b   ; ya suena la del principio?
	res 2,(ix+005h)		;4d6f   ; solo vale una vez
	jr nz,dificultad		;4d73
	ld a,(0e016h)		;4d75   ; la escena, de 0 a 3
	cp 003h		;4d78   ; la nave nodriza
	ld a,08ch		;4d7a   ; tiene su musica
	jr nc,pide_musica		;4d7c
	ld a,087h		;4d7e   ; la de las otras tres
pide_musica:		; Al sonido
	ld (0eac0h),a		;4d80   ; el sonido pedido
dificultad:		; Seis bytes, por vuelta
	ld b,000h		;4d83
	ld de,0e083h		;4d85   ; cuantas naves por oleada
	ld a,(0e017h)		;4d88   ; la vuelta
	ld c,a			;4d8b
	ld a,006h		;4d8c   ; la 6 y las siguientes son iguales
	cp c			;4d8e
	jr c,por_seis		;4d8f
	ld a,c			;4d91
por_seis:		; Seis bytes por vuelta
	add a,a			;4d92
	ld c,a			;4d93
	add a,a			;4d94
	add a,c			;4d95
	ld hl,04da6h		;4d96   ; datos: niveles
	ld c,a			;4d99
	add hl,bc			;4d9a
	ld bc,00006h		;4d9b
	ldir		;4d9e
	ret			;4da0

; ----------------------------------------------------------------------
; DATOS restos_de_musica: Cinco bytes que no lee nadie: 90 83 87 87 83; tienen
;   el aire de una lista de musicas por escena
;   0x4da1..0x4da6  (5 bytes)
DATA_restos_de_musica:
	defb 090h,083h,087h,087h,083h	; 4da1

; ----------------------------------------------------------------------
; DATOS niveles: Siete vueltas: enemigos a la vez, aciertos por deposito,
;   cuadros por raya de combustible y cuadros por paso de los tipos 5, 6 y 7
;   0x4da6..0x4dd0  (42 bytes)
DATA_niveles:
	defb 002h,009h,070h,004h,003h,002h	; 4da6
	defb 003h,009h,070h,003h,002h,002h	; 4dac
	defb 003h,00eh,070h,003h,002h,002h	; 4db2
	defb 004h,00eh,070h,003h,002h,002h	; 4db8
	defb 004h,013h,070h,003h,002h,002h	; 4dbe
	defb 004h,013h,070h,003h,001h,001h	; 4dc4
	defb 004h,014h,070h,002h,001h,001h	; 4dca

; ======================================================================
; CODIGO 0x4dd0..0x50cf  (767 bytes)
; ======================================================================


tras_choque:		; Bit 2: se espera y se quita la nave
	call tiempos		;4dd0
	jp c,partida		;4dd3
	call objetos_quietos		;4dd6   ; objetos quietos
	jp nave_perdida		;4dd9
fin_de_escena:		; Bit 4: cuenta el combustible y pasa a la siguiente
	exx			;4ddc
	call objetos_quietos		;4ddd   ; objetos quietos
	call recuento		;4de0   ; un paso del recuento o del cierre
	ld hl,0e0f8h		;4de3   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	bit 0,(hl)		;4de6   ; ya ha acabado?
	jp z,partida		;4de8
	ld (hl),000h		;4deb
	di			;4ded   ; sin interrupciones mientras se escribe en la VRAM
	call reloj_a_cero		;4dee   ; el reloj a cero
	ld hl,0e016h		;4df1   ; la escena
	inc (hl)			;4df4   ; la siguiente
	call cambia_sprites		;4df5   ; sus sprites
	call objetos_en_marcha		;4df8   ; objetos en marcha
	ld a,001h		;4dfb   ; sin esperar
	ld (0e080h),a		;4dfd   ; los tiempos de espera
	ld a,014h		;4e00   ; 20 cuadros sin enemigos
	ld (0e082h),a		;4e02   ; cuadros sin enemigos al empezar
	exx			;4e05
	res 4,(hl)		;4e06   ; bit 4: ya esta
	ld a,0e2h		;4e08   ; pantalla encendida
	call 0e509h		;4e0a   ; registro_1 (743d)
	call datos_de_la_vuelta		;4e0d   ; musica y dificultad
	ei			;4e10   ; interrupciones otra vez
	jp partida		;4e11
fin_de_vuelta:		; Bit 3: el recuento de aciertos y otra vuelta
	exx			;4e14
	call objetos_quietos		;4e15   ; objetos quietos
	call recuento_de_vuelta		;4e18   ; un paso del recuento
	ld hl,0e0f8h		;4e1b   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	bit 0,(hl)		;4e1e   ; ya ha acabado?
	jp z,partida		;4e20
	ld (hl),000h		;4e23
	di			;4e25   ; sin interrupciones mientras se escribe en la VRAM
	xor a			;4e26
	ld hl,0e016h		;4e27   ; la escena
	ld (hl),a			;4e2a   ; otra vez la 0
	inc hl			;4e2b
	inc (hl)			;4e2c   ; una vuelta mas
	ld hl,0e0a5h		;4e2d   ; contadores
	ld de,0e0a6h		;4e30   ; el paso de color del logotipo
	ld bc,001bbh		;4e33   ; y las fichas
	ld (hl),a			;4e36
	ldir		;4e37
	ld hl,0e018h		;4e39   ; aciertos
	ld de,0e019h		;4e3c   ; los aciertos, byte alto
	ld bc,00015h		;4e3f   ; y lo que sigue, hasta los colores
	ld (hl),a			;4e42
	ldir		;4e43
	call reloj_a_cero		;4e45   ; el reloj
	call 0e59eh		;4e48   ; pinta_vuelta (74d2) | el numero de vuelta, en pantalla
	call monta_escena		;4e4b   ; la escena entera
	ld a,003h		;4e4e   ; tres tiempos de espera
	ld (0e080h),a		;4e50   ; los tiempos de espera
	exx			;4e53
	res 3,(hl)		;4e54   ; bit 3: ya esta
	res 1,(hl)		;4e56   ; bit 1: hay que volver a montar
	call rotulo_start		;4e58   ; "START"
	ei			;4e5b   ; interrupciones otra vez
	jp partida		;4e5c
tiempos:		; Un tiempo son 29 cuadros; con acarreo, todavia no
	ld hl,0e07fh		;4e5f   ; los cuadros de un tiempo, 29
	dec (hl)			;4e62
	jp p,aun_no		;4e63   ; no ha pasado
	ld (hl),01ch		;4e66   ; otros 28
	xor a			;4e68   ; quita el acarreo
	inc hl			;4e69
	dec (hl)			;4e6a
	jr nz,aun_no		;4e6b
	ret			;4e6d   ; se acabo
aun_no:		; Con acarreo
	scf			;4e6e
	ret			;4e6f
objetos_en_marcha:		; Se mueven, pero no salen enemigos
	ld a,082h		;4e70   ; bit 7 y bit 1
	ld (0e07eh),a		;4e72   ; los objetos: 1, se mueven; 0, salen enemigos
	ret			;4e75
objetos_quietos:		; Ni unos ni otros
	xor a			;4e76
	ld (0e07eh),a		;4e77   ; los objetos: 1, se mueven; 0, salen enemigos
	ret			;4e7a
un_cuadro_de_juego:		; Enemigos nuevos, movimiento y choques
	call saca_enemigos		;4e7b   ; salen
	call mueve_objetos		;4e7e   ; se mueven
	call mira_choques		;4e81   ; y chocan
	ret			;4e84

; ----------------------------------------------------------------------
; =====  La nave se pierde  =====
; ----------------------------------------------------------------------
nave_perdida:		; Guarda el estado del jugador y decide quien sigue
	call calla_todo		;4e85   ; sin voces
	di			;4e88   ; sin interrupciones mientras se escribe en la VRAM
	ld hl,0e00eh		;4e89   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	res 2,(hl)		;4e8c   ; bit 2: hecho
	res 1,(hl)		;4e8e   ; bit 1: hay que montar la escena
	call sin_objetos		;4e90   ; objetos fuera
	ld hl,0e015h		;4e93   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	res 6,(hl)		;4e96   ; sin oleada pendiente
	ld de,0e021h		;4e98   ; las rayas de combustible gastadas, de 0 a 64
	ld a,(de)			;4e9b
	cp 03fh		;4e9c   ; le queda alguna raya?
	push af			;4e9e
	jr c,guarda_deposito		;4e9f   ; si
	set 7,(hl)		;4ea1   ; bit 7: este ha terminado
	ld a,040h		;4ea3   ; deposito vacio
guarda_deposito:		; 64 rayas gastadas como mucho
	ld (de),a			;4ea5
	ld ix,0e010h		;4ea6   ; los datos del que juega
	set 7,(ix+00fh)		;4eaa   ; bit 7: pintar el deposito
	call pinta_deposito		;4eae   ; lo pinta
	ld hl,(0e091h)		;4eb1   ; el juego de datos de este jugador
	ld de,00005h		;4eb4   ; desde el quinto byte
	add hl,de			;4eb7
	ex de,hl			;4eb8
	ld hl,0e015h		;4eb9   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	ld bc,0001bh		;4ebc   ; 28 bytes
	ldir		;4ebf
	pop af			;4ec1
	jp nc,jugador_terminado		;4ec2   ; terminado
sigue_partida:		; El otro jugador, o el mismo
	call cambia_de_jugador		;4ec5   ; cambia de jugador si toca
	ld hl,(0e091h)		;4ec8   ; los datos del que juega
	ld de,00005h		;4ecb   ; dibujos, tercio 1, caracter 00
	add hl,de			;4ece
	ld de,0e015h		;4ecf   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	ld bc,0001bh		;4ed2   ; 28 bytes
	ldir		;4ed5
	call 0e59eh		;4ed7   ; pinta_vuelta (74d2) | su vuelta
	call monta_escena		;4eda   ; su escena
	call rotulo_start		;4edd   ; "START"
	ei			;4ee0   ; interrupciones otra vez
	jp partida		;4ee1
jugador_terminado:		; GAME OVER, y mira si queda el otro
	ld hl,0e015h		;4ee4   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	set 7,(hl)		;4ee7
	push hl			;4ee9
	call rotulo_fin		;4eea   ; el rotulo
	pop hl			;4eed
	ld a,(0e00eh)		;4eee   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 6,a		;4ef1   ; un jugador?
	jp z,vuelve_al_titulo		;4ef3   ; se acabo
	ld a,(0e035h)		;4ef6   ; las marcas del jugador 1
	and 080h		;4ef9   ; bit 7 del primero
	ld d,a			;4efb
	ld a,(0e055h)		;4efc   ; las marcas del jugador 2
	and 080h		;4eff   ; y del segundo
	cp d			;4f01
	jp z,vuelve_al_titulo		;4f02   ; los dos han terminado
	jr sigue_partida		;4f05   ; sigue el que queda
cambia_de_jugador:		; Solo si el otro no ha terminado
	ld a,(0e00eh)		;4f07   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 6,a		;4f0a   ; uno solo?
	ret z			;4f0c
	ld c,020h		;4f0d   ; 32 bytes entre uno y otro
	ld hl,0e091h		;4f0f   ; los datos de que jugador
	ld a,(hl)			;4f12
	cp 030h		;4f13   ; juega el primero?
	ld b,a			;4f15
	jr nz,pasa_al_primero		;4f16
	ld a,(0e055h)		;4f18   ; las marcas del jugador 2
	bit 7,a		;4f1b   ; ha terminado el segundo?
	ret nz			;4f1d
	ld a,b			;4f1e
	add a,c			;4f1f   ; juega el segundo
	ld (hl),a			;4f20
	ret			;4f21
pasa_al_primero:		; Al reves
	ld a,(0e035h)		;4f22   ; las marcas del jugador 1
	bit 7,a		;4f25   ; ha terminado el primero?
	ret nz			;4f27
	ld a,b			;4f28
	sub c			;4f29   ; juega el primero
	ld (hl),a			;4f2a
	ret			;4f2b
rotulo_fin:		; "GAME OVER" del jugador
	di			;4f2c   ; sin interrupciones mientras se escribe en la VRAM
	call 0e60ah		;4f2d   ; rotulo_game_over (753e) | "GAME OVER" y "PLAYER"
	ld a,00fh		;4f30   ; quince tiempos
	ld (0e080h),a		;4f32   ; los tiempos de espera
espera_fin:		; 29 cuadros cada uno
	ei			;4f35   ; interrupciones otra vez
	halt			;4f36
	di			;4f37   ; sin interrupciones mientras se escribe en la VRAM
	call tiempos		;4f38   ; ha pasado?
	jr c,espera_fin		;4f3b
	jp pinta_fondo		;4f3d   ; repinta el fondo
vuelve_al_titulo:		; Borra las teclas y las marcas
	di			;4f40   ; sin interrupciones mientras se escribe en la VRAM
	ld hl,0e008h		;4f41   ; lo apretado: 1 arriba, 2 abajo, 4 izquierda, 8 derecha, 10 boton 1, 20 boton 2
	ld de,0e009h		;4f44   ; lo del cuadro anterior
	ld bc,00006h		;4f47   ; siete bytes
	ld (hl),000h		;4f4a
	ldir		;4f4c
	call sin_objetos		;4f4e   ; objetos fuera
borra_partida:		; Todo menos el record y los puntos
	xor a			;4f51   ; a cero
	ld hl,0e077h		;4f52   ; la muestra: 7, en marcha; 0, acabada
	ld de,0e078h		;4f55   ; cuadros de espera en el titulo
	ld bc,00338h		;4f58   ; desde 0xE077
	ld (hl),a			;4f5b
	ldir		;4f5c
	ld hl,0e015h		;4f5e   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	ld de,0e016h		;4f61   ; la escena, de 0 a 3
	ld bc,0001bh		;4f64   ; el que juega
	ld (hl),a			;4f67
	ldir		;4f68
	ld hl,0e035h		;4f6a   ; las marcas del jugador 1
	ld de,0e036h		;4f6d   ; la escena del jugador 1
	ld bc,0001bh		;4f70   ; el jugador 1
	ld (hl),a			;4f73
	ldir		;4f74
	ld hl,0e055h		;4f76   ; las marcas del jugador 2
	ld de,0e056h		;4f79   ; la escena del jugador 2
	ld bc,0001bh		;4f7c   ; el jugador 2
	ld (hl),a			;4f7f
	ldir		;4f80
	jp volumenes_a_cero		;4f82   ; sin sonido

; ----------------------------------------------------------------------
; =====  La interrupcion: el fondo, el marcador y el sonido van aqui  =====
; ----------------------------------------------------------------------
interrupcion:		; En cada cuadro
	ld a,(00007h)		;4f85
	inc a			;4f88   ; el puerto de ordenes del VDP
	ld c,a			;4f89
	in a,(c)		;4f8a   ; se lee para quitar el aviso
	ld a,(0effeh)		;4f8c   ; 1 cuando la nave explota
	or 0c2h		;4f8f   ; sin interrupciones; con el bit 0, los sprites al doble de grandes
	call 0e509h		;4f91   ; registro_1 (743d) | al registro 1
	call mira_pausa		;4f94   ; STOP
	ld hl,0e002h		;4f97   ; cuadros desde la ultima pausa, hasta 16
	ld a,(hl)			;4f9a   ; hasta dieciseis
	cp 010h		;4f9b
	jr z,mira_si_pausa		;4f9d
	inc (hl)			;4f9f
	ld a,(0e070h)		;4fa0   ; distinto de cero: en la presentacion
	rrca			;4fa3   ; en la presentacion?
	jp c,acaba_interrupcion		;4fa4   ; si
mira_si_pausa:		; Con el juego parado, casi nada
	ld a,(0e001h)		;4fa7   ; la pausa
	or a			;4faa
	push af			;4fab
	call nz,volumenes_a_cero		;4fac   ; sin sonido
	pop af			;4faf
	jr nz,acaba_interrupcion		;4fb0   ; en pausa: solo su rotulo
	ld hl,0e00eh		;4fb2   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 1,(hl)		;4fb5   ; escena montada?
	jr z,resto_del_cuadro		;4fb7
	bit 0,(hl)		;4fb9   ; el bit 0 no lo pone nadie
	jr nz,resto_del_cuadro		;4fbb
	ld a,(hl)			;4fbd
	and 01dh		;4fbe   ; choque o fin de algo?
	jr nz,fondo		;4fc0
	ld a,(0e114h)		;4fc2   ; el tipo de la nave
	cp 003h		;4fc5   ; nave despegando o explotando?
	jr nc,fondo		;4fc7
	call reloj_de_escena		;4fc9   ; los segundos
	call gasta_combustible		;4fcc   ; el combustible
	call espera_de_tiro		;4fcf   ; la espera entre tiros
fondo:		; Aciertos y animacion del fondo
	call pinta_aciertos		;4fd2
	call anima_fondo		;4fd5   ; el suelo, el cielo, la rejilla o la nave nodriza
resto_del_cuadro:		; Sprites, marcador, sonido y teclas
	call 0e531h		;4fd8   ; sube_sprites_1 (7465) | los sprites
	call pinta_deposito		;4fdb   ; el deposito
	call rotulo_power		;4fde   ; "POWER UP!"
	call pinta_marcador		;4fe1   ; los puntos
	call parpadea_play		;4fe4   ; "PLAY" parpadeando
	call sonido		;4fe7   ; el sonido
	ld a,(0e008h)		;4fea   ; lo apretado: 1 arriba, 2 abajo, 4 izquierda, 8 derecha, 10 boton 1, 20 boton 2
	ld (0e009h),a		;4fed   ; las del cuadro anterior; no las usa nadie
	call lee_mandos		;4ff0   ; teclado y mandos
	call teclas_de_muestra		;4ff3   ; o la muestra
acaba_interrupcion:		; Pausa y presentacion
	call rotulo_pausa		;4ff6
	call logo_sega		;4ff9
	call abre_rotulo		;4ffc
	ld a,(0effeh)		;4fff   ; los sprites grandes, si los hay
	or 0e2h		;5002   ; interrupciones otra vez
	call 0e509h		;5004   ; registro_1 (743d)
	ret			;5007

; ----------------------------------------------------------------------
; =====  El combustible  =====
; ----------------------------------------------------------------------
gasta_combustible:		; Una raya cada tantos cuadros
	ld a,(0e00eh)		;5008   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 1,a		;500b   ; con escena
	ret z			;500d
	ld ix,0e010h		;500e   ; los datos del que juega
	ld a,(0e085h)		;5012   ; cuadros por raya de combustible
	inc (ix+010h)		;5015   ; un cuadro mas
	cp (ix+010h)		;5018   ; cuadros de esta raya
	ret nz			;501b   ; aun no
	ld (ix+010h),000h		;501c   ; cuadros de esta raya
	set 7,(ix+00fh)		;5020   ; bit 7: a pintar el deposito
	ld a,03fh		;5024   ; 63 gastadas
	cp (ix+011h)		;5026   ; las rayas gastadas
	jr nc,una_raya_menos		;5029   ; queda
	ld hl,0e00eh		;502b   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	set 2,(hl)		;502e   ; bit 2: como un choque
	ld a,003h		;5030   ; tres tiempos
	ld (0e080h),a		;5032   ; los tiempos de espera
	call objetos_quietos		;5035   ; todo quieto
	jp rotulo_empty		;5038   ; "EMPTY!"
una_raya_menos:		; Con pitido si quedan pocas
	inc (ix+011h)		;503b   ; las rayas gastadas
	ld a,030h		;503e   ; 48 gastadas: quedan 16
	cp (ix+011h)		;5040   ; las rayas gastadas
	ret nc			;5043   ; aun no
	ld a,089h		;5044   ; pitido
	ld (0eac0h),a		;5046   ; el sonido pedido
	ret			;5049
pinta_deposito:		; Si ha cambiado
	ld ix,0e010h		;504a   ; los datos del que juega
	bit 7,(ix+00fh)		;504e   ; hay que pintarlo?
	ret z			;5052
	res 7,(ix+00fh)		;5053   ; ya no
deposito:		; Ocho caracteres de ocho puntos: 64 rayas
	ld a,030h		;5057   ; mas de 48 gastadas
	cp (ix+011h)		;5059   ; las rayas gastadas
	jr c,deposito_en_rojo		;505c   ; si: en rojo
	ld hl,050cfh		;505e   ; colores normales
	jr colores_del_deposito		;5061
deposito_en_rojo:		; Los de aviso
	ld hl,050d6h		;5063   ; datos: colores deposito rojo
colores_del_deposito:		; Diez caracteres, y los dibujos
	ld de,02180h		;5066   ; el caracter 30
	call sube_lista		;5069
	ld de,00180h		;506c   ; y el 30 de los dibujos
	call 0e500h		;506f   ; apunta_vram (7434)
	ld a,040h		;5072   ; 64
	sub (ix+011h)		;5074   ; menos las gastadas
	call entre_ocho		;5077   ; cuantos enteros y cuantos puntos sueltos
	ld (ix+012h),d		;507a   ; caracteres enteros
	ld (ix+013h),e		;507d   ; puntos sueltos
	ld a,(ix+011h)		;5080   ; las rayas gastadas
	call entre_ocho		;5083   ; las gastadas, lo mismo
	ld a,d			;5086   ; caracteres vacios enteros
	or a			;5087
	jr z,caracter_a_medias		;5088
	ld h,0ffh		;508a   ; 0xFF: vacio
	call ocho_por		;508c
caracter_a_medias:		; El que esta entre lo lleno y lo vacio
	ld a,e			;508f
	or a			;5090
	jr z,llenos		;5091
	ld b,e			;5093
	ld c,000h		;5094   ; tantos unos como puntos
un_punto:		; Un bit mas
	rlc c		;5096
	set 0,c		;5098
	djnz un_punto		;509a
	ld h,c			;509c
	ld bc,00008h		;509d   ; ocho lineas iguales
	call 0e526h		;50a0   ; rellena_seguido (745a)
llenos:		; Los que quedan
	ld a,(ix+012h)		;50a3   ; caracteres enteros
	or a			;50a6   ; ninguno
	ret z			;50a7
	ld h,000h		;50a8   ; 0: lleno
ocho_por:		; A caracteres enteros
	add a,a			;50aa   ; por ocho lineas
	add a,a			;50ab
	add a,a			;50ac
	ld b,000h		;50ad
	ld c,a			;50af
	jp 0e526h		;50b0   ; rellena_seguido (745a)
sube_deposito:		; Los dibujos del marco, y las rayas
	ld ix,0e010h		;50b3   ; los datos del que juega
	ld de,00178h		;50b7   ; desde el caracter 2F
	ld hl,0921ah		;50ba   ; datos: dibujos deposito panel
	ld bc,00050h		;50bd   ; diez
	call 0e589h		;50c0   ; copia_a_vram (74bd)
	ld hl,050cfh		;50c3   ; sus colores
	ld de,02180h		;50c6   ; colores, tercio 1, caracter 30
	call sube_lista		;50c9
	jp deposito		;50cc

; ----------------------------------------------------------------------
; DATOS colores_deposito: Dos caracteres y ocho: normal
;   0x50cf..0x50d6  (7 bytes)
DATA_colores_deposito:
	defb 002h	; 50cf
	defb 08ah,093h,008h	; 50d0
	defb 092h,093h,001h	; 50d3

; ----------------------------------------------------------------------
; DATOS colores_deposito_rojo: Quedan 16 rayas o menos
;   0x50d6..0x50dd  (7 bytes)
DATA_colores_deposito_rojo:
	defb 002h	; 50d6
	defb 09ah,093h,008h	; 50d7
	defb 092h,093h,001h	; 50da

; ======================================================================
; CODIGO 0x50dd..0x50e8  (11 bytes)
; ======================================================================


entre_ocho:		; D, cociente; E, resto
	ld de,00008h		;50dd   ; dibujos, tercio 1, caracter 01
resta_ocho:		; Una vez mas
	inc d			;50e0
	sub e			;50e1
	jr nc,resta_ocho		;50e2
	dec d			;50e4   ; una de menos
	add a,e			;50e5
	ld e,a			;50e6
	ret			;50e7

; ----------------------------------------------------------------------
; DATOS texto_fuel: "FUEL", y los diez caracteres del deposito
;   0x50e8..0x50f7  (15 bytes)
DATA_texto_fuel:
	defb 006h,015h,005h,00ch	; 50e8
	defb 02ah,02fh,037h,036h,035h,034h,033h,032h,031h,030h,038h	; 50ec  */765432108

; ======================================================================
; CODIGO 0x50f7..0x5140  (73 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Los puntos  =====
; ----------------------------------------------------------------------
suma_puntos:		; C, cual de los siete premios
	ld a,(0e00eh)		;50f7   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	rlca			;50fa   ; solo si hay partida: la muestra no puntua
	ret nc			;50fb
	ld hl,(0e091h)		;50fc   ; el jugador
	call suma_a		;50ff   ; suma
	jp mira_record		;5102   ; y mira el record
suma_a:		; A la cuenta HL
	set 7,(hl)		;5105   ; bit 7: a pintar
	inc hl			;5107
	ld de,05140h		;5108   ; la tabla
	ex de,hl			;510b
	ld b,000h		;510c
	ld a,c			;510e   ; por tres
	add a,a			;510f
	add a,c			;5110
	ld c,a			;5111
	add hl,bc			;5112
	ld b,003h		;5113   ; tres bytes en BCD
	push de			;5115
	xor a			;5116
suma_byte:		; El bajo primero
	ld a,(de)			;5117   ; lo que habia
	adc a,(hl)			;5118   ; mas el premio y lo que se lleva
	daa			;5119   ; en decimal
	ld (de),a			;511a
	inc de			;511b
	inc hl			;511c
	djnz suma_byte		;511d
	pop de			;511f
	ret			;5120
mira_record:		; Si es mayor, pasa a ser el record
	ld hl,0e004h		;5121   ; el de siempre
	ld b,003h		;5124   ; tres bytes
	xor a			;5126
compara_byte:		; Resta sin guardar
	ld a,(de)			;5127
	sbc a,(hl)			;5128
	inc de			;5129
	inc hl			;512a
	djnz compara_byte		;512b
	ret c			;512d   ; no llega
	ld de,(0e091h)		;512e   ; los datos de que jugador
	inc de			;5132
	ld hl,0e003h		;5133   ; el record: bit 7, a pintar
	set 7,(hl)		;5136   ; bit 7: a pintar
	inc hl			;5138
	ld bc,00004h		;5139   ; tres bytes y uno mas
	ex de,hl			;513c
	ldir		;513d
	ret			;513f

; ----------------------------------------------------------------------
; DATOS premios: Siete premios en BCD, el byte bajo primero; en pantalla
;   llevan un 0 detras: 100, 200, 500, 1.000, 3.000, 50 y 1.000.000
;   0x5140..0x5155  (21 bytes)
DATA_premios:
	defb 010h,000h,000h	; 5140
	defb 020h,000h,000h	; 5143
	defb 050h,000h,000h	; 5146
	defb 000h,001h,000h	; 5149
	defb 000h,003h,000h	; 514c
	defb 005h,000h,000h	; 514f
	defb 000h,000h,010h	; 5152

; ======================================================================
; CODIGO 0x5155..0x51cb  (118 bytes)
; ======================================================================


pinta_marcador:		; Los que hayan cambiado
	ld hl,0e030h		;5155   ; los datos del jugador 1
	ld de,038f8h		;5158   ; fila 7, columna 24
	ld b,006h		;515b   ; seis cifras
	call pinta_puntos		;515d
	ld a,(0e00eh)		;5160   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 6,a		;5163   ; dos jugadores?
	jr z,L_5172		;5165
	ld hl,0e050h		;5167   ; los datos del jugador 2
	ld de,03978h		;516a   ; fila 11, columna 24
	ld b,006h		;516d
	call pinta_puntos		;516f
L_5172:
	ld hl,0e003h		;5172   ; el record: bit 7, a pintar
	ld de,03878h		;5175   ; fila 3, columna 24
	ld b,006h		;5178
	call pinta_puntos		;517a
	ld hl,0e010h		;517d   ; los puntos del recuento
	ld de,038eah		;5180   ; fila 7, columna 10
	ld b,006h		;5183
pinta_puntos:		; B cifras de la cuenta HL en DE
	bit 7,(hl)		;5185   ; bit 7: ha cambiado?
	ret z			;5187
	res 7,(hl)		;5188
	push de			;518a
	ld de,00003h		;518b   ; desde el byte alto
	add hl,de			;518e
	pop de			;518f
	xor a			;5190   ; sin ceros a la izquierda
	ex af,af'			;5191
	call 0e500h		;5192   ; apunta_vram (7434) | a la VRAM
	srl b		;5195   ; dos cifras por byte
	jr nc,cifra_alta		;5197
	inc b			;5199   ; cifras impares
	jr cifra_baja		;519a
cifra_alta:		; Los cuatro bits de arriba
	ld a,(hl)			;519c
	rrca			;519d   ; baja el nibble alto
	rrca			;519e
	rrca			;519f
	rrca			;51a0
	call una_cifra		;51a1
cifra_baja:		; Los de abajo
	ld a,(hl)			;51a4
	call una_cifra		;51a5
	dec hl			;51a8
	djnz cifra_alta		;51a9
	ex af,af'			;51ab
	call 0e500h		;51ac   ; apunta_vram (7434)
	xor a			;51af   ; y el cero fijo del final
	jr pinta_cifra		;51b0
una_cifra:		; Con hueco si aun no ha salido ninguna
	and 00fh		;51b2   ; cuatro bits
	push bc			;51b4
	ld c,a			;51b5
	ex af,af'			;51b6   ; A', las cifras puestas hasta aqui
	or c			;51b7
	pop bc			;51b8   ; todo ceros?
	jr z,hueco		;51b9
	ex af,af'			;51bb
pinta_cifra:		; La cifra 0 es el caracter 20
	add a,020h		;51bc
	out (098h),a		;51be   ; a la pantalla
	inc de			;51c0
	ret			;51c1
hueco:		; Un blanco
	ex af,af'			;51c2
	push af			;51c3
	ld a,000h		;51c4   ; un blanco
	out (098h),a		;51c6
	inc de			;51c8   ; la columna siguiente
	pop af			;51c9
	ret			;51ca

; ----------------------------------------------------------------------
; DATOS resto_respiro: Codigo que no llama nadie: una espera corta con B a 5
;   0x51cb..0x51d3  (8 bytes)
DATA_resto_respiro:
	defb 0c5h,006h,005h,005h,020h,0fdh,0c1h,0c9h	; 51cb  .... ...

; ======================================================================
; CODIGO 0x51d3..0x53a4  (465 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  EL FONDO QUE SE MUEVE  =====
; ----------------------------------------------------------------------
anima_fondo:		; En cada cuadro, la animacion de la escena
	ld a,(0e016h)		;51d3   ; la escena, de 0 a 3
	or a			;51d6
	jr z,anima_trinchera		;51d7   ; la 0: la trinchera
	dec a			;51d9
	jr z,anima_llanura		;51da   ; la 1: la llanura
	dec a			;51dc
	jr z,anima_espacio		;51dd   ; la 2: la rejilla
	dec a			;51df
	jp z,nave_nodriza		;51e0   ; la 3: la nave nodriza
	ret			;51e3
anima_llanura:		; Escena 1
	call franjas_del_suelo		;51e4   ; el suelo
	call franjas_del_cielo		;51e7   ; el cielo
	jp cierra_pantalla		;51ea   ; y el cierre del final
anima_trinchera:		; Escena 0
	call franjas_del_suelo		;51ed   ; el suelo
	jp postes		;51f0   ; y los postes
anima_espacio:		; Escena 2
	call rejilla		;51f3   ; la rejilla
	jp cierra_pantalla		;51f6   ; y el cierre del final

; ----------------------------------------------------------------------
; =====  El suelo: solo cambian los colores  =====
; ----------------------------------------------------------------------
franjas_del_suelo:		; Cada cuatro cuadros, tres franjas claras y tres oscuras un paso mas abajo
	ld hl,0e0a5h		;51f9   ; la cuenta de las franjas del suelo; en el titulo, las marcas del logotipo
	dec (hl)			;51fc   ; cuatro cuadros
	ret nz			;51fd
	ld (hl),004h		;51fe
	ld b,003h		;5200   ; tres parejas
una_pareja:		; La clara y la oscura
	push bc			;5202
	ld a,(0e02bh)		;5203   ; el color de la vuelta
	call pon_franja		;5206   ; lo pone
	ld a,04dh		;5209   ; azul sobre magenta
	call pon_franja		;520b
	pop bc			;520e
	djnz una_pareja		;520f
	jp muro		;5211   ; y los muros, al mismo paso
pon_franja:		; Una franja de E lineas con el color A, en las diez columnas de caracteres
	inc hl			;5214
	push hl			;5215
	ld d,000h		;5216
	ld e,(hl)			;5218   ; en que paso va
	ld hl,07919h		;5219   ; datos: pasos franja
	add hl,de			;521c   ; desde que linea y cuantas
	ld d,000h		;521d
	ld e,(hl)			;521f
	inc hl			;5220
	ld c,(hl)			;5221
	ld hl,03188h		;5222   ; colores del caracter 31, tercer tercio
	ld b,005h		;5225   ; cinco filas de caracteres
franja_en_fila:		; Solo esas lineas de cada caracter
	push bc			;5227
	add hl,de			;5228
	ex de,hl			;5229
	push af			;522a
	call 0e500h		;522b   ; apunta_vram (7434)
	pop af			;522e
	ld b,c			;522f
linea_de_franja:		; Una linea
	out (098h),a		;5230   ; a la VRAM
	nop			;5232   ; tiempo para el VDP
	nop			;5233
	djnz linea_de_franja		;5234
	pop bc			;5236
	ld hl,00010h		;5237   ; dos caracteres mas alla
	djnz franja_en_fila		;523a
	pop hl			;523c
	inc (hl)			;523d   ; el paso siguiente
	inc (hl)			;523e
	ld a,021h		;523f   ; diecisiete pasos
	cp (hl)			;5241
	ret nc			;5242
	ld (hl),000h		;5243   ; vuelve al horizonte
	ld a,(0e0bch)		;5245   ; hay un muro a medias?
	or a			;5248
	ret nz			;5249
	ld a,(0e0bbh)		;524a   ; no: entra el que se haya pedido
	ld (0e0bch),a		;524d   ; el muro que viene: los mismos bits, y el 1 cuando esta encima
	xor a			;5250   ; ya esta servido
	ld (0e0bbh),a		;5251   ; el muro pedido: 0 si no, 1 derecho, 5 izquierdo, 9 entero
	ret			;5254

; ----------------------------------------------------------------------
; =====  El cielo  =====
; ----------------------------------------------------------------------
franjas_del_cielo:		; Lo mismo hacia arriba, en el primer tercio
	ld hl,0e0ach		;5255   ; la cuenta de las franjas del cielo
	dec (hl)			;5258   ; ocho cuadros
	ret nz			;5259
	ld (hl),008h		;525a
	ld a,(0e0b3h)		;525c   ; aun faltan franjas por salir?
	or a			;525f
	call nz,salen_de_una_en_una		;5260
	ld b,003h		;5263   ; tres parejas
una_pareja_cielo:		; Dos franjas
	push bc			;5265
	ld a,000h		;5266   ; negro
	call pon_franja_cielo		;5268
	ld a,044h		;526b   ; azul oscuro
	call pon_franja_cielo		;526d
	pop bc			;5270
	djnz una_pareja_cielo		;5271
	ret			;5273
pon_franja_cielo:		; Una
	inc hl			;5274
	push hl			;5275
	ld d,000h		;5276
	ld e,(hl)			;5278   ; en que paso va
	ld hl,0793bh		;5279   ; datos: pasos cielo
	add hl,de			;527c   ; desde que linea y cuantas
	ld d,000h		;527d
	ld e,(hl)			;527f
	inc hl			;5280
	ld c,(hl)			;5281
	ld hl,02200h		;5282   ; colores del caracter 40
	add hl,de			;5285
	ex de,hl			;5286
	push af			;5287
	call 0e500h		;5288   ; apunta_vram (7434)
	pop af			;528b
	ld b,c			;528c
linea_de_cielo:		; Una linea
	out (098h),a		;528d
	nop			;528f
	nop			;5290
	djnz linea_de_cielo		;5291
	pop hl			;5293   ; el paso siguiente
	inc (hl)			;5294
	inc (hl)			;5295
	ld a,023h		;5296   ; dieciocho pasos
	cp (hl)			;5298
	ret nc			;5299
	ld (hl),000h		;529a
	ret			;529c
salen_de_una_en_una:		; Las tres franjas del cielo empiezan juntas y se separan al arrancar la escena
	cp 001h		;529d   ; falta la tercera?
	jr z,sale_la_segunda		;529f
	ld a,(0e0adh)		;52a1   ; por donde va la primera
	cp 018h		;52a4   ; en el paso 12
	ret nz			;52a6
	xor a			;52a7   ; la tercera, desde el horizonte
	ld (0e0b1h),a		;52a8   ; el quinto
	ld (0e0b3h),a		;52ab   ; ya estan todas
	ld a,002h		;52ae   ; la oscura, un paso por delante
	ld (0e0b2h),a		;52b0   ; el sexto
	ret			;52b3
sale_la_segunda:		; Seis pasos despues de la primera
	ld a,(0e0adh)		;52b4   ; el primer indice del cielo
	cp 00ch		;52b7   ; en el paso 6
	ret nz			;52b9
	xor a			;52ba   ; la segunda, desde el horizonte
	ld (0e0afh),a		;52bb   ; el tercero
	ld a,002h		;52be   ; la oscura, un paso por delante
	ld (0e0b0h),a		;52c0   ; el cuarto
	ld (0e0b3h),a		;52c3   ; falta la tercera
	ret			;52c6

; ----------------------------------------------------------------------
; =====  Los postes de las paredes, desde el horizonte  =====
; ----------------------------------------------------------------------
postes:		; Tres postes a cada lado: escribe y borra puntos en 36 caracteres
	ld a,(0e0a5h)		;52c7   ; uno de cada dos cuadros
	bit 0,a		;52ca
	ret nz			;52cc
	ld de,012c8h		;52cd   ; tercer tercio, a la derecha
	ld bc,0795fh		;52d0   ; sus trozos
	call seis_trozos		;52d3
	ld de,009d8h		;52d6   ; segundo tercio, a la derecha
	ld bc,079c5h		;52d9   ; datos: poste derecho arriba
	call seis_trozos		;52dc
	ld de,01358h		;52df   ; tercer tercio, a la izquierda
	ld bc,07a2bh		;52e2   ; datos: poste izquierdo abajo
	call seis_trozos		;52e5
	ld de,00a68h		;52e8   ; segundo tercio, a la izquierda
	ld bc,07a91h		;52eb   ; datos: poste izquierdo arriba
	call seis_trozos		;52ee
	ld hl,0e0b5h		;52f1   ; los seis indices
	ld bc,00603h		;52f4   ; seis, de tres en tres
avanza_poste:		; El trozo siguiente
	ld a,(hl)			;52f7
	add a,c			;52f8
	cp 066h		;52f9   ; 34 trozos
	ld (hl),a			;52fb
	jr c,L_5300		;52fc
	ld (hl),000h		;52fe   ; vuelve al horizonte
L_5300:
	inc hl			;5300
	djnz avanza_poste		;5301
	ret			;5303
seis_trozos:		; Tres se borran y tres se pintan
	ld hl,0e0b5h		;5304   ; la primera
	call borra_y_pinta		;5307
	ld hl,0e0b7h		;530a   ; la segunda
	call borra_y_pinta		;530d
	ld hl,0e0b9h		;5310   ; la tercera
borra_y_pinta:		; El indice de detras, a cero; el de delante, con su dibujo
	xor a			;5313   ; primero, borrar
un_trozo_de_linea:		; HL, la pareja de indices
	push af			;5314
	push bc			;5315
	push de			;5316
	push hl			;5317
	or a			;5318
	jr nz,pon_trozo		;5319   ; pintar: el primero
	inc hl			;531b   ; borrar: el segundo
pon_trozo:		; Donde, cuantos bytes y cual
	ld l,(hl)			;531c
	ld h,000h		;531d
	add hl,bc			;531f   ; tres bytes por trozo
	ld b,000h		;5320
	ld c,(hl)			;5322   ; cuanto mas alla
	ex de,hl			;5323
	add hl,bc			;5324
	ex de,hl			;5325
	push af			;5326
	call 0e500h		;5327   ; apunta_vram (7434)
	pop af			;532a
	inc hl			;532b
	ld b,(hl)			;532c   ; cuantas lineas
	or a			;532d   ; borrar?
	jr z,linea_de_trozo		;532e
	inc hl			;5330
	ld a,(hl)			;5331   ; los puntos
linea_de_trozo:		; Una linea del caracter
	out (098h),a		;5332
	nop			;5334
	nop			;5335
	djnz linea_de_trozo		;5336
	pop hl			;5338
	pop de			;5339
	pop bc			;533a
	pop af			;533b
	or a			;533c
	ret nz			;533d   ; ya estaban los dos
	dec a			;533e   ; ahora, pintar
	jr un_trozo_de_linea		;533f

; ----------------------------------------------------------------------
; =====  La rejilla del espacio: un solo caracter  =====
; ----------------------------------------------------------------------
rejilla:		; Girar, y correr hacia donde se vaya
	ld a,(0e0c5h)		;5341   ; arrancando al reves?
	or a			;5344
	jr z,mira_motor		;5345
	ld hl,0e0c4h		;5347   ; la espera del giro
	dec (hl)			;534a   ; un cuadro menos
	ret p			;534b   ; aun no
	ld (hl),a			;534c   ; a empezar
	dec a			;534d   ; cada vez espera menos
mira_motor:		; El boton 1 empuja
	ld hl,0e008h		;534e   ; lo apretado: 1 arriba, 2 abajo, 4 izquierda, 8 derecha, 10 boton 1, 20 boton 2
	bit 4,(hl)		;5351   ; GRAPH o boton 1
	jr z,corre_rejilla		;5353
	ld (0e0c5h),a		;5355   ; cada cuanto gira el movimiento
	or a			;5358   ; a la contraria?
	jr z,gira_movimiento		;5359
	ld a,(0e119h)		;535b   ; el rumbo de la nave
	ld (0e0c3h),a		;535e   ; el del movimiento
	jr corre_rejilla		;5361
gira_movimiento:		; Empujando, el movimiento se tuerce hacia donde apunta la nave
	ld a,(0e116h)		;5363   ; la espera de la nave
	cp 001h		;5366   ; uno de cada cinco cuadros
	jr nz,corre_rejilla		;5368
	ld a,(0e119h)		;536a   ; el rumbo de la nave
	ld hl,0e0c3h		;536d   ; el rumbo del movimiento
	cp (hl)			;5370
	jr z,corre_rejilla		;5371   ; ya coinciden
	ld b,a			;5373
	ld a,(hl)			;5374
	sub b			;5375   ; cuanto falta
	and 00fh		;5376   ; de 16 rumbos
	cp 008h		;5378   ; al contrario?
	jr nz,rumbo_menos		;537a
	ld a,004h		;537c   ; se para, y arranca despacio al reves
	ld (0e0c5h),a		;537e   ; cada cuanto gira el movimiento
	ld (hl),b			;5381
	ret			;5382
rumbo_menos:		; Por el lado corto
	jr nc,rumbo_mas		;5383
	dec (hl)			;5385
	jp p,corre_rejilla		;5386   ; no pasa de 0
	ld (hl),00fh		;5389   ; del 0 al 15
	jr corre_rejilla		;538b
rumbo_mas:		; Por el otro
	inc (hl)			;538d
	ld a,00fh		;538e
	cp (hl)			;5390
	jr nc,corre_rejilla		;5391
	ld (hl),000h		;5393   ; del 15 al 0
corre_rejilla:		; La linea, los puntos y el siguiente paso
	call raya_horizontal		;5395   ; el color: en que linea esta
	call raya_vertical		;5398   ; el dibujo: en que columna
	ld a,(0e0c3h)		;539b   ; el rumbo en que se mueve, 0 a 15
	ld hl,053a4h		;539e   ; una rutina por rumbo
	jp salta_a		;53a1

; ----------------------------------------------------------------------
; DATOS rumbos: Dieciseis rumbos
;   0x53a4..0x53c4  (32 bytes)
DATA_rumbos:
	defw 053c4h,053c7h,053cdh,053d3h	; 53a4  -> rumbo_0 rumbo_1 rumbo_2 rumbo_3
	defw 053d9h,053dch,053e2h,053e8h	; 53ac  -> rumbo_4 rumbo_5 rumbo_6 rumbo_7
	defw 053eeh,053f1h,053f7h,053fdh	; 53b4  -> rumbo_8 rumbo_9 rumbo_10 rumbo_11
	defw 05403h,05406h,0540ch,05412h	; 53bc  -> rumbo_12 rumbo_13 rumbo_14 rumbo_15

; ======================================================================
; CODIGO 0x53c4..0x5437  (115 bytes)
; ======================================================================


rumbo_0:		; Hacia arriba: la rejilla baja un punto cada dos cuadros
	jp baja		;53c4
rumbo_1:		; Bajan y van a la izquierda, a medio paso
	call baja		;53c7
	jp izquierda_a_medias		;53ca
rumbo_2:		; Bajan a medias y van a la izquierda
	call baja		;53cd
	jp a_la_izquierda		;53d0
rumbo_3:		; Bajan a medias y van a la izquierda
	call baja_a_medias		;53d3
	jp a_la_izquierda		;53d6
rumbo_4:		; Hacia la derecha
	jp a_la_izquierda		;53d9
rumbo_5:		; Suben a medias y van a la izquierda
	call sube_a_medias		;53dc
	jp a_la_izquierda		;53df
rumbo_6:		; Suben y van a la izquierda
	call sube		;53e2
	jp a_la_izquierda		;53e5
rumbo_7:		; Suben y van a la izquierda, a medias
	call sube		;53e8
	jp izquierda_a_medias		;53eb
rumbo_8:		; Hacia abajo
	jp sube		;53ee
rumbo_9:		; Suben y van a la derecha, a medias
	call sube		;53f1
	jp derecha_a_medias		;53f4
rumbo_10:		; Suben y van a la derecha
	call sube		;53f7
	jp a_la_derecha		;53fa
rumbo_11:		; Suben a medias y van a la derecha
	call sube_a_medias		;53fd
	jp a_la_derecha		;5400
rumbo_12:		; Hacia la izquierda
	jp a_la_derecha		;5403
rumbo_13:		; Bajan a medias y van a la derecha
	call baja_a_medias		;5406
	jp a_la_derecha		;5409
rumbo_14:		; Bajan y van a la derecha
	call baja		;540c
	jp a_la_derecha		;540f
rumbo_15:		; Bajan y van a la derecha, a medias
	call baja		;5412
	jp derecha_a_medias		;5415
raya_horizontal:		; Ocho colores: una de las ocho lineas, verde entera
	ld a,(0e0c0h)		;5418   ; 0 a 7
	ld e,a			;541b
	ld d,000h		;541c
	ld hl,05437h		;541e   ; quince bytes: 31 y un 33
	add hl,de			;5421
	ld bc,00008h		;5422   ; ocho lineas
	ld de,02600h		;5425   ; caracter C0, primer tercio
	call 0e589h		;5428   ; copia_a_vram (74bd)
	ld de,02e00h		;542b   ; segundo
	call 0e589h		;542e   ; copia_a_vram (74bd)
	ld de,03600h		;5431   ; tercero
	jp 0e589h		;5434   ; copia_a_vram (74bd)

; ----------------------------------------------------------------------
; DATOS colores_rejilla: La ventana de ocho se corre por aqui: 31, verde claro
;   sobre negro; 33, verde sobre verde: esa linea sale entera y es la raya
;   horizontal
;   0x5437..0x5446  (15 bytes)
DATA_colores_rejilla:
	defb 031h,031h,031h,031h,031h,031h,033h,033h,031h,031h,031h,031h,031h,031h,033h	; 5437  111111331111113

; ======================================================================
; CODIGO 0x5446..0x5466  (32 bytes)
; ======================================================================


raya_vertical:		; El dibujo: dos puntos seguidos en las ocho lineas, que son la raya vertical
	ld a,(0e0bfh)		;5446   ; 0 a 7
	ld e,a			;5449
	ld d,000h		;544a
	ld hl,05466h		;544c   ; datos: puntos rejilla
	add hl,de			;544f
	ld h,(hl)			;5450
	ld bc,00008h		;5451   ; ocho lineas
	ld de,00600h		;5454   ; caracter C0, primer tercio
	call 0e523h		;5457   ; rellena (7457)
	ld de,00e00h		;545a   ; segundo
	call 0e523h		;545d   ; rellena (7457)
	ld de,01600h		;5460   ; tercero
	jp 0e523h		;5463   ; rellena (7457)

; ----------------------------------------------------------------------
; DATOS puntos_rejilla: Ocho columnas
;   0x5466..0x546e  (8 bytes)
DATA_puntos_rejilla:
	defb 0c0h,060h,030h,018h,00ch,006h,003h,081h	; 5466  .`0.....

; ======================================================================
; CODIGO 0x546e..0x551d  (175 bytes)
; ======================================================================


sube_a_medias:		; Uno de cada dos cuadros
	ld hl,0e0c2h		;546e   ; la espera de los medios pasos
	dec (hl)			;5471
	ret p			;5472   ; este no
	ld (hl),001h		;5473
sube:		; Un punto hacia arriba, con los objetos
	ld a,0ffh		;5475   ; menos uno
	ld hl,0e160h		;5477   ; las lineas de los objetos
	call arrastra_objetos		;547a
	ld hl,0e0c0h		;547d   ; la linea de la rejilla, 0 a 7
	inc (hl)			;5480
	ld a,008h		;5481   ; de 0 a 7
	cp (hl)			;5483
	ret nz			;5484
	ld (hl),000h		;5485
	ret			;5487
baja_a_medias:		; Uno de cada dos cuadros
	ld hl,0e0c2h		;5488   ; la espera de los medios pasos
	dec (hl)			;548b
	ret p			;548c   ; este no
	ld (hl),001h		;548d
baja:		; Un punto hacia abajo, con los objetos
	ld a,001h		;548f   ; mas uno
	ld hl,0e160h		;5491   ; las lineas de los objetos
	call arrastra_objetos		;5494
	ld hl,0e0c0h		;5497   ; la linea de la rejilla, 0 a 7
	dec (hl)			;549a
	ret p			;549b
	ld (hl),007h		;549c   ; de 7 a 0
	ret			;549e
derecha_a_medias:		; Uno de cada dos cuadros
	ld hl,0e0c2h		;549f   ; la espera de los medios pasos
	dec (hl)			;54a2
	ret p			;54a3   ; este no
	ld (hl),001h		;54a4
a_la_derecha:		; Un punto a la derecha
	ld a,001h		;54a6   ; mas uno
	ld hl,0e161h		;54a8   ; las columnas de los objetos
	call arrastra_objetos		;54ab
	ld hl,0e0bfh		;54ae   ; la columna de la rejilla, 0 a 7
	inc (hl)			;54b1
	ld a,008h		;54b2   ; de 0 a 7
	cp (hl)			;54b4
	ret nz			;54b5
	ld (hl),000h		;54b6
	ret			;54b8
izquierda_a_medias:		; Uno de cada dos cuadros
	ld hl,0e0c2h		;54b9   ; la espera de los medios pasos
	dec (hl)			;54bc
	ret p			;54bd   ; este no
	ld (hl),001h		;54be
a_la_izquierda:		; Un punto a la izquierda
	ld a,0ffh		;54c0   ; menos uno
	ld hl,0e161h		;54c2   ; las columnas de los objetos
	call arrastra_objetos		;54c5
	ld hl,0e0bfh		;54c8   ; la columna de la rejilla, 0 a 7
	dec (hl)			;54cb
	ret p			;54cc
	ld (hl),007h		;54cd   ; de 7 a 0
	ret			;54cf
arrastra_objetos:		; Suma A a la linea o a la columna de doce objetos
	ld b,00ch		;54d0   ; doce fichas
	ld c,a			;54d2
	ld de,0e164h		;54d3   ; el tipo de cada una
arrastra_uno:		; Si la ficha esta libre, nada
	push bc			;54d6
	ld a,(de)			;54d7
	or a			;54d8
	jr z,siguiente_objeto		;54d9
	ld a,c			;54db   ; un punto
	add a,(hl)			;54dc
	ld (hl),a			;54dd
siguiente_objeto:		; Las dos direcciones, 16 mas alla
	ld bc,00010h		;54de   ; a la ficha siguiente
	add hl,bc			;54e1   ; la linea o la columna
	ex de,hl			;54e2
	add hl,bc			;54e3   ; y el tipo
	ex de,hl			;54e4
	pop bc			;54e5
	djnz arrastra_uno		;54e6
	ret			;54e8

; ----------------------------------------------------------------------
; =====  El cierre de la pantalla al acabar  =====
; ----------------------------------------------------------------------
cierra_pantalla:		; Un cuadro relleno cada vez mayor, desde el centro
	ld hl,0e0f8h		;54e9   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	bit 7,(hl)		;54ec   ; hay que cerrar?
	ret z			;54ee
	ld hl,0e0efh		;54ef   ; la espera
	dec (hl)			;54f2
	ret p			;54f3
	ld (hl),003h		;54f4   ; cuatro cuadros
	ld hl,0e0eeh		;54f6   ; por que cuadro va el cierre
	ld a,02fh		;54f9   ; doce pasos
	cp (hl)			;54fb
	jr nc,un_paso_de_cierre		;54fc
	ld hl,0e0f8h		;54fe   ; bit 0: hecho
	set 0,(hl)		;5501
	ret			;5503
un_paso_de_cierre:		; Columnas, filas y donde
	ld e,(hl)			;5504
	ld a,004h		;5505   ; cuatro bytes por paso
	add a,(hl)			;5507
	ld (hl),a			;5508
	ld d,000h		;5509
	ld hl,0551dh		;550b   ; datos: pasos cierre
	add hl,de			;550e
	ld c,(hl)			;550f
	inc hl			;5510
	ld b,(hl)			;5511
	inc hl			;5512
	ld e,(hl)			;5513
	inc hl			;5514
	ld d,(hl)			;5515
	ld a,(0e0f9h)		;5516   ; con que se rellena
	ld h,a			;5519
	jp rellena_bloque		;551a

; ----------------------------------------------------------------------
; DATOS pasos_cierre: Doce cuadros, de 2 x 2 a 24 x 22: columnas, filas y
;   donde
;   0x551d..0x554d  (48 bytes)
DATA_pasos_cierre:
	defb 002h,002h	; 551d
	defw 0396bh	; 551f
	defb 004h,004h	; 5521
	defw 0394ah	; 5523
	defb 006h,006h	; 5525
	defw 03929h	; 5527
	defb 008h,008h	; 5529
	defw 03908h	; 552b
	defb 00ah,00ah	; 552d
	defw 038e7h	; 552f
	defb 00ch,00ch	; 5531
	defw 038c6h	; 5533
	defb 00eh,00eh	; 5535
	defw 038a5h	; 5537
	defb 010h,010h	; 5539
	defw 03884h	; 553b
	defb 012h,012h	; 553d
	defw 03863h	; 553f
	defb 014h,014h	; 5541
	defw 03842h	; 5543
	defb 016h,016h	; 5545
	defw 03841h	; 5547
	defb 018h,016h	; 5549
	defw 03840h	; 554b

; ======================================================================
; CODIGO 0x554d..0x55dc  (143 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  La nave nodriza  =====
; ----------------------------------------------------------------------
nave_nodriza:		; Se acerca, se mueve de lado y se va; es dibujo del fondo
	ld iy,(0e02eh)		;554d   ; donde esta la ficha de la nave nodriza
	bit 3,(iy+005h)		;5551   ; explotando?
	ret nz			;5555
	bit 0,(iy+00dh)		;5556   ; ya ha llegado?
	jp nz,nodriza_encima		;555a   ; si
	dec (iy+00bh)		;555d   ; dieciseis cuadros por tamano
	ret nz			;5560
	ld (iy+00bh),010h		;5561   ; la espera
	ld a,(iy+00ch)		;5565   ; por que tamano va
	cp 019h		;5568   ; los cinco
	jr nc,fin_de_viaje		;556a
	bit 0,(iy+00eh)		;556c   ; se va?
	ld hl,055dch		;5570   ; viene
	jr z,quita_tamano		;5573
	ld hl,05600h		;5575   ; se va
quita_tamano:		; Borra el que habia
	ld e,a			;5578
	ld d,000h		;5579
	add hl,de			;557b
	call lee_bloque		;557c   ; medidas y sitio
	ld h,000h		;557f   ; con el caracter 0
	call rellena_bloque		;5581
	ld a,(iy+00ch)		;5584   ; el siguiente tamano
	add a,006h		;5587   ; seis bytes por tamano
	ld (iy+00ch),a		;5589   ; el tamano por el que va
	ld e,a			;558c
	ld d,000h		;558d
	bit 0,(iy+00eh)		;558f   ; viene o se va?
	ld hl,055dch		;5593   ; datos: tamanos viene
	jr z,pon_tamano		;5596
	ld hl,05600h		;5598   ; datos: tamanos se va
pon_tamano:		; Y pinta el siguiente
	add hl,de			;559b
	call lee_bloque		;559c   ; medidas, sitio y dibujo
	jp pinta_bloque		;559f
fin_de_viaje:		; Ha llegado, o se ha ido
	bit 0,(iy+00eh)		;55a2   ; yendose, y hacia que lado
	jr nz,se_escapa		;55a6   ; se ha ido
	set 0,(iy+00dh)		;55a8   ; bit 0: ha llegado
	ld (iy+004h),00fh		;55ac   ; tipo 0F
	set 7,(iy+005h)		;55b0   ; bit 7: preparada
	ld (iy+002h),0c8h		;55b4   ; el patron que usa para los choques
	ld (iy+00fh),086h		;55b8   ; columna 6 de la pantalla
	ld (iy+000h),06ch		;55bc   ; su linea
	ld (iy+001h),050h		;55c0   ; y su columna
	ld hl,0e1c4h		;55c4   ; cuatro fichas
	ld b,004h		;55c7
	ld a,015h		;55c9   ; los tipos 15 a 18: los cuatro puntos
	ld de,00010h		;55cb   ; dibujos, tercio 1, caracter 02
pon_punto_debil:		; Uno
	ld (hl),a			;55ce
	inc a			;55cf
	add hl,de			;55d0
	djnz pon_punto_debil		;55d1
	ret			;55d3
se_escapa:		; Se fue sin destruirla
	ld hl,0e0f8h		;55d4   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	set 4,(hl)		;55d7   ; bit 4: sin premio
	jp acaba_la_vuelta		;55d9

; ----------------------------------------------------------------------
; DATOS tamanos_viene: Seis pasos: columnas, filas, donde y el dibujo. Cada
;   uno esta mas abajo o mas a la izquierda que el anterior
;   0x55dc..0x5600  (36 bytes)
DATA_tamanos_viene:
	defb 001h,001h	; 55dc
	defw 038e9h,08676h	; 55de  -> 0x38e9 DATA_nodriza_1
	defw 00101h,038a4h	; 55e2
	defw 08676h,00102h	; 55e6  -> DATA_nodriza_1 0x0102
	defw 038c5h,08677h	; 55ea  -> 0x38c5 DATA_nodriza_2
	defw 00204h,038e6h	; 55ee
	defw 08679h,00306h	; 55f2  -> DATA_nodriza_3 0x0306
	defw 03927h,08681h	; 55f6  -> 0x3927 DATA_nodriza_4
	defw 0040ah,03986h	; 55fa
	defw 08693h	; 55fe  -> DATA_nodriza_5

; ----------------------------------------------------------------------
; DATOS tamanos_se_va: Los mismos, al reves
;   0x5600..0x5625  (37 bytes)
DATA_tamanos_se_va:
	defb 00ah,004h	; 5600
	defw 03986h,08693h	; 5602  -> 0x3986 DATA_nodriza_5
	defb 006h,003h	; 5606
	defw 03a07h,08681h	; 5608  -> 0x3a07 DATA_nodriza_4
	defb 004h,002h	; 560c
	defw 03a66h,08679h	; 560e  -> 0x3a66 DATA_nodriza_3
	defb 002h,001h	; 5612
	defw 03aa5h,08677h	; 5614  -> 0x3aa5 DATA_nodriza_2
	defb 001h,001h	; 5618
	defw 03ac4h,08676h	; 561a  -> 0x3ac4 DATA_nodriza_1
	defb 001h,001h	; 561e
	defw 03ac4h,05624h	; 5620
	defb 000h	; 5624

; ======================================================================
; CODIGO 0x5625..0x5700  (219 bytes)
; ======================================================================


nodriza_encima:		; La mueve y pinta los puntos ya tocados
	bit 1,(iy+00dh)		;5625   ; hay que moverla?
	jr z,puntos_tocados		;5629   ; no
	res 1,(iy+00dh)		;562b   ; llegada y puntos tocados
	ld hl,08693h		;562f   ; el dibujo entero, con una columna en blanco a cada lado
	ld d,039h		;5632   ; fila 12
	ld e,(iy+00fh)		;5634   ; la columna en la pantalla
	ld bc,0040ah		;5637   ; cuatro filas de diez
	call pinta_bloque		;563a
	push de			;563d
	ex de,hl			;563e
	call a_puntos		;563f   ; en puntos
	ld a,d			;5642
	add a,00ch		;5643   ; el centro
	ld (iy+000h),a		;5645   ; para los choques
	ld a,e			;5648
	add a,020h		;5649
	ld (iy+001h),a		;564b   ; su columna
	pop de			;564e
	ld a,e			;564f   ; la columna
	and 01fh		;5650
	inc a			;5652
	rlca			;5653   ; en puntos
	rlca			;5654
	rlca			;5655
	ld (0e1c1h),a		;5656   ; los dos puntos de la izquierda
	ld (0e1d1h),a		;5659   ; la columna del punto 22
	add a,030h		;565c   ; 48 a la derecha
	ld (0e1e1h),a		;565e   ; los dos de la derecha
	ld (0e1f1h),a		;5661   ; la columna del punto 24
puntos_tocados:		; De los bits 7 a 4, uno por punto
	ld a,(iy+00dh)		;5664   ; llegada y puntos tocados
	and 0f0h		;5667   ; ninguno
	ret z			;5669
	ld bc,00202h		;566a   ; dos por dos
	rlca			;566d
	ld hl,00046h		;566e   ; abajo a la derecha
	call c,tapa_punto		;5671
	rlca			;5674
	ld hl,00006h		;5675   ; arriba a la derecha
	call c,tapa_punto		;5678
	rlca			;567b
	ld hl,00040h		;567c   ; abajo a la izquierda
	call c,tapa_punto		;567f
	rlca			;5682
	ret nc			;5683
	ld hl,00000h		;5684   ; arriba a la izquierda
tapa_punto:		; Cuatro caracteres encima
	push af			;5687
	ld d,039h		;5688
	ld e,(iy+00fh)		;568a   ; la columna en la pantalla
	inc de			;568d   ; una columna mas
	add hl,de			;568e
	ex de,hl			;568f
	ld hl,086bbh		;5690   ; el dibujo del punto roto
	call pinta_bloque		;5693
	pop af			;5696
	ret			;5697

; ----------------------------------------------------------------------
; =====  Los muros  =====
; ----------------------------------------------------------------------
muro:		; Un paso del muro que viene: 17 tamanos
	ld hl,0e0bch		;5698   ; el muro que viene: los mismos bits, y el 1 cuando esta encima
	bit 0,(hl)		;569b   ; hay muro?
	ret z			;569d
	ld a,(hl)			;569e
	bit 1,a		;569f   ; ya esta encima?
	jp nz,muro_encima		;56a1
	inc hl			;56a4
	ld l,(hl)			;56a5   ; por que tamano va
	ld h,000h		;56a6
	ld de,07af7h		;56a8   ; quince bytes por tamano
	add hl,de			;56ab
	call pinta_muro		;56ac   ; lo de arriba y lo de abajo, a la pantalla
	call colores_de_arriba		;56af   ; los colores de arriba
	call dibujos_de_arriba		;56b2   ; los dibujos de arriba
	call dibujos_de_abajo		;56b5   ; los dibujos de abajo
	call colores_de_abajo		;56b8   ; los colores de abajo
	ld hl,0e0bdh		;56bb   ; su tamano, de quince en quince
	ld a,00fh		;56be   ; el siguiente tamano
	add a,(hl)			;56c0
	cp 0f1h		;56c1   ; el ultimo?
	ld (hl),a			;56c3
	jr c,color_del_muro		;56c4
	ld (hl),000h		;56c6   ; a empezar
	ld hl,0e0bch		;56c8   ; el muro que viene: los mismos bits, y el 1 cuando esta encima
	set 1,(hl)		;56cb   ; bit 1: encima de la nave
	ret			;56cd
color_del_muro:		; Los colores van cambiando mientras se acerca
	ld hl,(0e0fch)		;56ce   ; por donde van los colores del muro
	ld de,00018h		;56d1   ; 24 bytes mas alla
	add hl,de			;56d4
	ld (0e0fch),hl		;56d5   ; por donde van los colores del muro
	or a			;56d8
	ld de,(0e0ffh)		;56d9   ; se han acabado?
	sbc hl,de		;56dd
	jr c,profundidad_del_muro		;56df
	ld hl,(0e02ch)		;56e1   ; vuelve al principio
	ld (0e0fch),hl		;56e4   ; por donde van los colores del muro
profundidad_del_muro:		; De 4, lejos, a 0
	ld hl,(0e0fch)		;56e7   ; por donde van los colores del muro
	ld de,0000ah		;56ea   ; el color de los huecos
	add hl,de			;56ed
	ld a,(hl)			;56ee
	ld (0e0feh),a		;56ef   ; el color de sus huecos
	ld hl,05700h		;56f2   ; los cinco tamanos en que se le puede dar
	ld bc,00005h		;56f5
	cpir		;56f8   ; es uno de ellos?
	ret nz			;56fa
	ld a,c			;56fb   ; la profundidad, para los tiros
	ld (0e0fbh),a		;56fc   ; la profundidad del muro para los tiros
	ret			;56ff

; ----------------------------------------------------------------------
; DATOS donde_se_le_da: Los tamanos en que un tiro choca con el muro
;   0x5700..0x5705  (5 bytes)
DATA_donde_se_le_da:
	defb 0e1h,0b4h,087h,05ah,02dh	; 5700

; ======================================================================
; CODIGO 0x5705..0x5849  (324 bytes)
; ======================================================================


pinta_muro:		; HL, la ficha del tamano; A, el lado
	ld c,(hl)			;5705   ; columnas
	inc hl			;5706
	ld b,(hl)			;5707   ; filas
	inc hl			;5708
	push hl			;5709
	bit 3,a		;570a   ; bit 3: los dos lados
	jr nz,dos_mitades		;570c
	bit 2,a		;570e   ; bit 2: el izquierdo
	jr z,mitad_derecha		;5710
mitad_izquierda:		; El segundo juego de punteros
	ld de,00004h		;5712   ; dibujos, tercio 1, caracter 00
	add hl,de			;5715
mitad_derecha:		; Donde y que dibujo
	call mitad_de_muro		;5716
	pop hl			;5719
	ld de,00008h		;571a   ; deja HL detras de los punteros
	add hl,de			;571d
	ret			;571e
dos_mitades:		; El muro entero
	push hl			;571f
	call mitad_de_muro		;5720
	pop hl			;5723
	jr mitad_izquierda		;5724
mitad_de_muro:		; Una
	ld e,(hl)			;5726   ; donde
	inc hl			;5727
	ld d,(hl)			;5728
	inc hl			;5729
	ld a,(hl)			;572a   ; de que dibujo
	inc hl			;572b
	ld h,(hl)			;572c
	ld l,a			;572d
	jp pinta_bloque		;572e
colores_de_arriba:		; Los tres primeros caracteres de los muros, segundo tercio
	ld de,02b00h		;5731   ; colores del caracter 60
	call 0e500h		;5734   ; apunta_vram (7434)
	ld a,(hl)			;5737   ; cuanto se corre la ventana
	push hl			;5738
	ld d,000h		;5739
	ld e,a			;573b
	ld hl,(0e0fch)		;573c   ; por donde van los colores del muro
	add hl,de			;573f
	ld b,003h		;5740   ; tres caracteres
un_caracter_de_color:		; Ocho lineas
	push hl			;5742
	push bc			;5743
	ld b,008h		;5744
linea_de_color:		; Una
	ld a,(hl)			;5746
	out (098h),a		;5747
	inc hl			;5749
	djnz linea_de_color		;574a
	pop bc			;574c
	pop hl			;574d
	djnz un_caracter_de_color		;574e
	pop hl			;5750
	inc hl			;5751
	push hl			;5752
	ld bc,00018h		;5753   ; y otros tres, lisos
	ld a,(0e0feh)		;5756   ; el color de ahora
	ld h,a			;5759
	call 0e526h		;575a   ; rellena_seguido (745a)
	pop hl			;575d
	ret			;575e
dibujos_de_arriba:		; El borde del muro, a puntos
	ld de,00b08h		;575f   ; caracter 61
	call 0e500h		;5762   ; apunta_vram (7434)
	ld e,(hl)			;5765   ; los dos bordes
	inc hl			;5766
	ld d,(hl)			;5767
	ld b,010h		;5768   ; dos caracteres
linea_de_borde:		; Una
	ld a,(de)			;576a
	out (098h),a		;576b
	inc de			;576d
	djnz linea_de_borde		;576e
	inc hl			;5770   ; y dos lisos
	ld b,008h		;5771
	ld a,(hl)			;5773
liso_1:		; Ocho lineas iguales
	out (098h),a		;5774   ; al VDP
	nop			;5776   ; tiempo para el VDP
	nop			;5777
	djnz liso_1		;5778
	inc hl			;577a
	ld b,008h		;577b
	ld a,(hl)			;577d
liso_2:		; Ocho lineas iguales
	out (098h),a		;577e
	nop			;5780
	nop			;5781
	djnz liso_2		;5782
	ret			;5784
dibujos_de_abajo:		; Lo mismo cabeza abajo, en el tercer tercio
	ld de,013f0h		;5785   ; caracter 7E
	call 0e500h		;5788   ; apunta_vram (7434)
	ld b,008h		;578b
	ld a,(hl)			;578d
liso_3:		; Ocho lineas iguales
	out (098h),a		;578e   ; al VDP
	nop			;5790   ; tiempo para el VDP
	nop			;5791
	djnz liso_3		;5792
	dec hl			;5794
	ld b,008h		;5795
	ld a,(hl)			;5797
liso_4:		; Ocho lineas iguales
	out (098h),a		;5798
	nop			;579a
	nop			;579b
	djnz liso_4		;579c
	dec hl			;579e
	ld d,(hl)			;579f
	dec hl			;57a0
	ld e,(hl)			;57a1
	dec hl			;57a2
	push hl			;57a3
	ld hl,0000fh		;57a4   ; el ultimo byte del borde
	add hl,de			;57a7
	ld b,010h		;57a8   ; al reves
linea_del_reves:		; Una
	ld a,(hl)			;57aa   ; al VDP
	out (098h),a		;57ab
	dec hl			;57ad   ; hacia atras
	djnz linea_del_reves		;57ae
	pop hl			;57b0
	ret			;57b1
colores_de_abajo:		; Tercer tercio, caracteres 7D a 82
	push hl			;57b2
	ld de,033e8h		;57b3   ; colores del 7D
	ld bc,00018h		;57b6
	ld a,(0e0feh)		;57b9   ; el color de sus huecos
	ld h,a			;57bc
	call 0e523h		;57bd   ; rellena (7457)
	pop hl			;57c0
	ld a,008h		;57c1   ; la ventana, al reves
	sub (hl)			;57c3
	add a,008h		;57c4   ; dieciseis menos el corrimiento
	ld e,a			;57c6
	ld d,000h		;57c7
	ld hl,(0e0fch)		;57c9   ; por donde van los colores del muro
	add hl,de			;57cc
	ld b,003h		;57cd   ; tres caracteres
un_caracter_abajo:		; Ocho lineas
	push hl			;57cf
	push bc			;57d0
	ld b,008h		;57d1
linea_abajo:		; Una
	ld a,(hl)			;57d3   ; un color
	out (098h),a		;57d4
	inc hl			;57d6
	djnz linea_abajo		;57d7
	pop bc			;57d9   ; el mismo caracter de color, otra vez
	pop hl			;57da
	djnz un_caracter_abajo		;57db
	ret			;57dd
muro_encima:		; Tres pasos: dos tiras del borde y se quita
	inc hl			;57de   ; el paso
	inc hl			;57df
	ld b,a			;57e0
	ld a,(hl)			;57e1
	inc (hl)			;57e2   ; el siguiente
	or a			;57e3
	ld e,000h		;57e4   ; primera tira
	jr z,tira		;57e6
	dec a			;57e8
	ld e,012h		;57e9   ; segunda
	jr z,tira		;57eb
	xor a			;57ed
	ld (hl),a			;57ee
	ld (0e0bdh),a		;57ef   ; se quita el muro
	ld (0e0bch),a		;57f2   ; el muro que viene: los mismos bits, y el 1 cuando esta encima
	ld (0e0fbh),a		;57f5   ; la profundidad del muro para los tiros
	ld hl,0e0f8h		;57f8   ; bit 0: la escena puede cambiar
	set 0,(hl)		;57fb
	ld e,024h		;57fd   ; tercera
tira:		; La de este paso
	xor a			;57ff
	bit 3,b		;5800   ; el muro entero?
	jr nz,tira_entera		;5802
	ld hl,0e0f8h		;5804   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	res 0,(hl)		;5807   ; no acaba la escena
	ld a,006h		;5809   ; lado izquierdo
	bit 2,b		;580b   ; cual?
	jr nz,pinta_tira		;580d
	ld a,00ch		;580f   ; lado derecho
pinta_tira:		; El trozo de fondo que tapaba
	call ficha_de_tira		;5811
	jp pinta_bloque		;5814
tira_entera:		; El muro del final, por filas
	call ficha_de_tira		;5817
fila_de_tira:		; Un caracter repetido
	push bc			;581a
	push hl			;581b
	ld h,(hl)			;581c
	ld b,001h		;581d
	call rellena_bloque		;581f   ; una fila
	ld hl,00020h		;5822   ; la siguiente
	add hl,de			;5825
	ex de,hl			;5826
	pop hl			;5827
	inc hl			;5828
	pop bc			;5829
	djnz fila_de_tira		;582a
	ld hl,0e0f8h		;582c   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	bit 0,(hl)		;582f   ; ha acabado?
	ret z			;5831
	ld hl,07709h		;5832   ; el cielo de la escena 1
	ld de,03840h		;5835   ; fila 2
	ld bc,00618h		;5838   ; seis filas de 24
	jp pinta_bloque		;583b
ficha_de_tira:		; A, cual
	add a,e			;583e
	ld e,a			;583f
	ld d,000h		;5840
	ld hl,05849h		;5842   ; seis bytes cada una
	add hl,de			;5845
	jp lee_bloque		;5846

; ----------------------------------------------------------------------
; DATOS tiras: Nueve tiras: lado izquierdo, derecho y entero, tres pasos cada
;   uno; columnas, filas, donde y el dibujo del fondo
;   0x5849..0x587f  (54 bytes)
DATA_tiras:
	defb 004h,010h	; 5849
	defw 0390ah,08666h	; 584b  -> 0x390a DATA_tira_8666
	defw 01002h,0390ah	; 584f
	defw 085a6h,01002h	; 5853  -> DATA_tira_85A6 0x1002
	defw 0390ch,084e6h	; 5857  -> 0x390c DATA_tira_84E6
	defw 0100ch,03906h	; 585b
	defw 08666h,01004h	; 585f  -> DATA_tira_8666 0x1004
	defw 03906h,085c6h	; 5863  -> 0x3906 DATA_tira_85C6
	defw 01004h,0390eh	; 5867
	defw 08506h,01018h	; 586b  -> DATA_tira_8506 0x1018
	defw 03900h,08666h	; 586f  -> 0x3900 DATA_tira_8666
	defw 01006h,03900h	; 5873
	defw 08606h,01006h	; 5877  -> DATA_tira_8606 0x1006
	defw 03912h,08546h	; 587b  -> 0x3912 DATA_tira_8546

; ======================================================================
; CODIGO 0x587f..0x589f  (32 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Salen los enemigos  =====
; ----------------------------------------------------------------------
saca_enemigos:		; Por escena
	ld ix,0e010h		;587f   ; los datos del que juega
	ld hl,0e07eh		;5883   ; los objetos: 1, se mueven; 0, salen enemigos
	bit 0,(hl)		;5886   ; pueden salir ya?
	jr nz,enemigos_de_escena		;5888
	bit 1,(hl)		;588a   ; y los objetos, se mueven?
	ret z			;588c
	push hl			;588d
	ld hl,0e082h		;588e   ; la espera del principio
	dec (hl)			;5891
	pop hl			;5892
	ret nz			;5893   ; ahora si
	set 0,(hl)		;5894
enemigos_de_escena:		; La rutina de cada una
	ld a,(ix+006h)		;5896   ; la escena
	ld hl,0589fh		;5899   ; datos: salidas
	jp salta_a		;589c

; ----------------------------------------------------------------------
; DATOS salidas: Una rutina por escena
;   0x589f..0x58a7  (8 bytes)
DATA_salidas:
	defw 058a7h,058c6h,058ceh,058d5h	; 589f  -> salida_trinchera salida_llanura salida_espacio salida_nodriza

; ======================================================================
; CODIGO 0x58a7..0x58c3  (28 bytes)
; ======================================================================


salida_trinchera:		; Escena 0
	call saca_deposito		;58a7   ; deposito, si toca
	ld a,(0e017h)		;58aa   ; la vuelta, desde 0
	cp 001h		;58ad   ; desde la segunda vuelta, muros desde el principio
	jr nc,salida_con_muros		;58af
	ld a,(0e01bh)		;58b1   ; los segundos de la escena
	cp 01eh		;58b4   ; los primeros 30 segundos
	jr nc,salida_con_muros		;58b6
	ld hl,05a1ah		;58b8   ; los tipos 5 y 6, sin muros
	jp oleada		;58bb
salida_con_muros:		; Solo el tipo 6
	ld hl,058c3h		;58be   ; datos: solo tipo 6
	jr $+44		;58c1

; ----------------------------------------------------------------------
; DATOS solo_tipo_6: La mascara y dos veces el 1
;   0x58c3..0x58c6  (3 bytes)
DATA_solo_tipo_6:
	defb 001h,001h,001h	; 58c3

; ======================================================================
; CODIGO 0x58c6..0x594f  (137 bytes)
; ======================================================================


salida_llanura:		; Escena 1
	call saca_deposito		;58c6   ; deposito, u obstaculo
	ld hl,05a2eh		;58c9   ; los tres tipos; el 7, la mitad de las veces
	jr oleada		;58cc
salida_espacio:		; Escena 2
	res 6,(ix+005h)		;58ce   ; sin oleadas
	jp enemigos_del_espacio		;58d2
salida_nodriza:		; Escena 3
	ld hl,(0e02eh)		;58d5   ; donde esta la ficha de la nave nodriza
	ld de,00004h		;58d8   ; dibujos, tercio 1, caracter 00
	add hl,de			;58db
	ld a,(hl)			;58dc   ; su tipo
	or a			;58dd   ; no ha llegado: solo bolas
	jp z,saca_bola		;58de
	call saca_deposito		;58e1   ; deposito, si toca
	ld hl,05a1ah		;58e4   ; tipos 5 y 6
	call oleada		;58e7
	jp saca_bola		;58ea   ; y bolas
oleada:		; Varias naves iguales, una detras de otra
	ld iy,0e180h		;58ed   ; la primera pareja de fichas
	exx			;58f1
	ld hl,0e0f0h		;58f2   ; la oleada: bit 7, en marcha
	bit 7,(hl)		;58f5   ; hay una saliendo?
	jp nz,sigue_oleada		;58f7
	exx			;58fa
	ld a,(ix+006h)		;58fb   ; la escena
	cp 003h		;58fe   ; la escena 3 no espera al reloj
	jr z,elige_oleada		;5900
	bit 6,(ix+005h)		;5902   ; toca?
	ret z			;5906
elige_oleada:		; Que tipo y por que camino
	res 6,(ix+005h)		;5907   ; ya no
	call al_azar_de		;590b   ; el tipo
	ld hl,0594fh		;590e   ; sus caminos
	ld a,c			;5911
	call salta_a		;5912
	call al_azar_de		;5915   ; uno al azar
	ld a,080h		;5918   ; bit 7: oleada en marcha
	ld (0e0f0h),a		;591a   ; la oleada: bit 7, en marcha
	ld (0e0f4h),bc		;591d   ; C, el camino; B, el tipo
	ld a,(ix+006h)		;5921   ; la escena
	cp 003h		;5924
	ld hl,00200h		;5926   ; dos cuadros
	jr z,pausa_entre_naves		;5929   ; en la escena 3
	ld hl,02000h		;592b   ; 32 cuadros
	ld a,(ix+007h)		;592e   ; la vuelta
	cp 006h		;5931   ; hasta la sexta vuelta
	jr c,pausa_entre_naves		;5933
	ld hl,01500h		;5935   ; 21 cuadros
pausa_entre_naves:		; Entre una y otra
	ld (0e0f1h),hl		;5938   ; cuadros hasta la nave siguiente
	ld a,(ix+006h)		;593b   ; la escena
	cp 003h		;593e
	ld a,002h		;5940   ; dos naves
	jr z,cuantas_naves		;5942   ; en la escena 3
	ld a,(0e083h)		;5944   ; las de la vuelta
cuantas_naves:		; En la oleada
	ld (0e0f3h),a		;5947   ; cuantas naves quedan
	ld (0e0f6h),iy		;594a   ; donde empieza
	ret			;594e

; ----------------------------------------------------------------------
; DATOS eleccion_oleada: Tres rutinas: tipo 5, tipo 6 y tipo 7
;   0x594f..0x5955  (6 bytes)
DATA_eleccion_oleada:
	defw 0595bh,05962h,05955h	; 594f  -> oleada_tipo_5 oleada_tipo_6 oleada_tipo_7

; ======================================================================
; CODIGO 0x5955..0x5a15  (192 bytes)
; ======================================================================


oleada_tipo_7:		; Cuatro caminos posibles
	ld b,007h		;5955
	ld hl,05a15h		;5957   ; datos: caminos 7
	ret			;595a
oleada_tipo_5:		; Los caminos generales
	ld de,08715h		;595b   ; no se usa
	ld b,005h		;595e
	jr caminos_generales		;5960
oleada_tipo_6:		; Por el lado que deja libre el muro
	ld b,006h		;5962
	ld de,08735h		;5964   ; no se usa
	ld a,(ix+006h)		;5967   ; la escena
	or a			;596a   ; otra escena?
	jr nz,caminos_generales		;596b
	ld a,(ix+007h)		;596d   ; la vuelta
	cp 001h		;5970   ; desde la segunda vuelta
	jr nc,oleada_con_muro		;5972
	ld a,(ix+00bh)		;5974   ; los segundos
	cp 01eh		;5977   ; o a los 30 segundos
	jr c,caminos_generales		;5979
oleada_con_muro:		; Pide el muro y manda las naves por donde no esta
	set 5,(ix+000h)		;597b   ; una marca que no lee nadie
	exx			;597f
	call elige_muro		;5980   ; que muro
	exx			;5983
	bit 2,a		;5984   ; el izquierdo?
	jr z,por_la_otra		;5986
	ld hl,05a29h		;5988   ; caminos 3, 4, 8 y 9
	ret			;598b
por_la_otra:		; Caminos 0, 1, 5 y 6
	ld hl,05a24h		;598c   ; datos: caminos 6 a
	ret			;598f
caminos_generales:		; Segun la escena
	ld a,(ix+006h)		;5990   ; la escena
	cp 003h		;5993
	jr z,caminos_nodriza		;5995   ; la nave nodriza
	ld hl,05a33h		;5997   ; quince caminos
	ret			;599a
caminos_nodriza:		; Los diez que salen de ella y seis mas
	ld hl,05a44h		;599b   ; datos: caminos 3
	ret			;599e

; ----------------------------------------------------------------------
; =====  Depositos, obstaculos y muros  =====
; ----------------------------------------------------------------------
saca_deposito:		; Si se ha ganado; en la llanura, tambien el obstaculo
	ld a,(0e164h)		;599f   ; sitio libre?
	or a			;59a2
	ret nz			;59a3
	ld a,(ix+017h)		;59a4   ; hay algo ganado?
	or a			;59a7
	ld (ix+017h),000h		;59a8   ; ya esta dado
	jr nz,pon_objeto_suelto		;59ac
	ld hl,0e167h		;59ae   ; si no, cuenta cuadros
	inc (hl)			;59b1
	ld a,0f0h		;59b2   ; 240
	cp (hl)			;59b4
	ret nc			;59b5
	ld (hl),000h		;59b6   ; a cero
	ld a,(ix+006h)		;59b8   ; la escena
	cp 001h		;59bb   ; la llanura
	ret nz			;59bd
	ld a,008h		;59be   ; tipo 8
pon_objeto_suelto:		; En su ficha
	ld (0e164h),a		;59c0   ; su tipo
	ret			;59c3
sigue_oleada:		; Otra nave, si ha pasado la pausa
	res 6,(ix+005h)		;59c4   ; que no se acumulen
	inc hl			;59c8
	dec (hl)			;59c9   ; un cuadro menos
	ret p			;59ca
	ld a,(0e0f2h)		;59cb   ; la pausa entera
	ld (hl),a			;59ce
	inc hl			;59cf
	inc hl			;59d0
	dec (hl)			;59d1   ; no quedan mas
	jp m,oleada_acabada		;59d2
	ld a,(0e0f5h)		;59d5   ; el tipo de la oleada
	ld c,a			;59d8
	ld a,(0e016h)		;59d9   ; cuantas a la vez
	cp 003h		;59dc
	ld b,002h		;59de   ; dos en la escena 3
	jr z,busca_pareja		;59e0
	ld a,(0e083h)		;59e2   ; y las de la vuelta en las otras
	ld b,a			;59e5
busca_pareja:		; Dos fichas por nave
	ld a,(iy+004h)		;59e6   ; el tipo
	or a			;59e9
	jr z,pareja_libre		;59ea
	ld de,00020h		;59ec   ; 32 bytes
	add iy,de		;59ef
	djnz busca_pareja		;59f1
	ret			;59f3
pareja_libre:		; Su tipo
	ld (iy+004h),c		;59f4   ; el tipo
	ret			;59f7
oleada_acabada:		; Siete bytes a cero
	ld hl,0e0f0h		;59f8   ; la oleada: bit 7, en marcha
	ld de,0e0f1h		;59fb   ; cuadros hasta la nave siguiente
	ld bc,00006h		;59fe
	ld (hl),000h		;5a01
	ldir		;5a03
	ret			;5a05
al_azar_de:		; HL: una mascara y sus valores; C, el que toque
	push de			;5a06
	ld a,(hl)			;5a07   ; la mascara
	ld d,a			;5a08
	inc hl			;5a09
	call azar		;5a0a   ; 0 a 255
	and d			;5a0d   ; los que hay
	ld d,000h		;5a0e
	ld e,a			;5a10
	add hl,de			;5a11
	ld c,(hl)			;5a12   ; el elegido
	pop de			;5a13
	ret			;5a14

; ----------------------------------------------------------------------
; DATOS caminos_7: Mascara y caminos del tipo 7
;   0x5a15..0x5a1a  (5 bytes)
DATA_caminos_7:
	defb 003h,00ah,00bh,00ch,00dh	; 5a15

; ----------------------------------------------------------------------
; DATOS tipos_escena_0: Que tipo sale: 0, el 5, y 1, el 6
;   0x5a1a..0x5a1f  (5 bytes)
DATA_tipos_escena_0:
	defb 003h,000h,001h,000h,001h	; 5a1a

; ----------------------------------------------------------------------
; DATOS resto_caminos: 00 01 0A 0B con su mascara: ninguna instruccion lo
;   apunta
;   0x5a1f..0x5a24  (5 bytes)
DATA_resto_caminos:
	defb 003h,000h,001h,00ah,00bh	; 5a1f

; ----------------------------------------------------------------------
; DATOS caminos_6_a: Con el muro a la derecha
;   0x5a24..0x5a29  (5 bytes)
DATA_caminos_6_a:
	defb 003h,000h,001h,005h,006h	; 5a24

; ----------------------------------------------------------------------
; DATOS caminos_6_b: Con el muro a la izquierda
;   0x5a29..0x5a2e  (5 bytes)
DATA_caminos_6_b:
	defb 003h,003h,004h,008h,009h	; 5a29

; ----------------------------------------------------------------------
; DATOS tipos_escena_1: 00 01 02 02
;   0x5a2e..0x5a33  (5 bytes)
DATA_tipos_escena_1:
	defb 003h,000h,001h,002h,002h	; 5a2e

; ----------------------------------------------------------------------
; DATOS caminos_todos: Mascara y dieciseis
;   0x5a33..0x5a44  (17 bytes)
DATA_caminos_todos:
	defb 00fh,000h,001h,002h,003h,004h,005h,006h,007h,008h,009h,000h,001h,002h,003h,006h,007h	; 5a33  .................

; ----------------------------------------------------------------------
; DATOS caminos_3: Los de la escena 3
;   0x5a44..0x5a55  (17 bytes)
DATA_caminos_3:
	defb 00fh,00fh,010h,011h,012h,013h,014h,015h,016h,017h,018h,019h,000h,001h,003h,006h,008h	; 5a44  .................

; ======================================================================
; CODIGO 0x5a55..0x5b0d  (184 bytes)
; ======================================================================


elige_muro:		; La primera vuelta alterna; despues, una lista de cincuenta
	ld a,(ix+007h)		;5a55   ; la vuelta
	or a			;5a58   ; la primera?
	jr nz,muro_de_lista		;5a59
	bit 4,(ix+000h)		;5a5b   ; la marca de alternar
	jr nz,L_5A69		;5a5f
	set 4,(ix+000h)		;5a61   ; marcas de la vuelta
	ld a,001h		;5a65   ; a la derecha
	jr L_5A8A		;5a67
L_5A69:
	res 4,(ix+000h)		;5a69   ; marcas de la vuelta
	ld a,005h		;5a6d   ; a la izquierda
	jr L_5A8A		;5a6f
muro_de_lista:		; La lista de la ROM
	ld hl,08cf0h		;5a71   ; datos: lista muros
	ld e,(ix+00ch)		;5a74   ; por donde va la lista de muros
	ld d,000h		;5a77
	add hl,de			;5a79
	ld b,(hl)			;5a7a
	inc (ix+00ch)		;5a7b   ; el siguiente
	ld a,032h		;5a7e   ; cincuenta
	cp (ix+00ch)		;5a80   ; por donde va la lista de muros
	jr nz,pide_muro		;5a83
	ld (ix+00ch),000h		;5a85   ; vuelta a empezar
pide_muro:		; Entrara con la proxima franja que nazca en el horizonte
	ld a,b			;5a89
L_5A8A:
	ld (0e0bbh),a		;5a8a   ; el muro pedido: 0 si no, 1 derecho, 5 izquierdo, 9 entero
	ret			;5a8d

; ----------------------------------------------------------------------
; =====  El espacio  =====
; ----------------------------------------------------------------------
enemigos_del_espacio:		; Siete fichas; y si estan llenas, un deposito o una P
	ld hl,0e00eh		;5a8e   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	bit 4,(hl)		;5a91   ; acabandose la escena
	ret nz			;5a93
	ld hl,0e1b4h		;5a94   ; el tipo de la ficha 10
	ld b,007h		;5a97   ; siete
busca_hueco:		; Uno por cuadro como mucho
	ld a,(hl)			;5a99
	or a			;5a9a
	jr nz,hueco_siguiente		;5a9b
	jr sorteo_del_espacio		;5a9d
hueco_siguiente:		; La otra
	ld de,00010h		;5a9f
	add hl,de			;5aa2
	djnz busca_hueco		;5aa3
	ld hl,0e164h		;5aa5   ; todas llenas
	ld a,(hl)			;5aa8
	or a			;5aa9   ; y el objeto suelto?
	ret nz			;5aaa
	call azar		;5aab
	bit 0,a		;5aae   ; a suertes
	ld (hl),00dh		;5ab0   ; deposito
	ret nz			;5ab2
	ld (hl),00eh		;5ab3   ; o la potencia
	ret			;5ab5
sorteo_del_espacio:		; 1 de cada 2, el tipo 9; de 4, el A; de 8, el B; y de 8, nada
	call azar		;5ab6
	rrca			;5ab9   ; el bit 0, y el siguiente
	ld (hl),009h		;5aba   ; tipo 9: 1 de cada 2
	ret c			;5abc
	rrca			;5abd
	ld (hl),00ah		;5abe   ; tipo A: 1 de cada 4
	ret c			;5ac0
	rrca			;5ac1
	ld (hl),00bh		;5ac2   ; tipo B: 1 de cada 8
	ret c			;5ac4
	ld (hl),000h		;5ac5   ; nada: 1 de cada 8
	ret			;5ac7
saca_bola:		; Escena 3: seis fichas
	ld hl,0e204h		;5ac8   ; el tipo del primer una bola
	ld de,00010h		;5acb
	ld b,006h		;5ace   ; seis
mira_bola:		; La mitad de las veces se salta
	call azar		;5ad0
	rlca			;5ad3   ; a suertes
	jr c,otra_bola		;5ad4
	ld a,(hl)			;5ad6   ; ocupada?
	or a			;5ad7
	jr nz,otra_bola		;5ad8
	ld (hl),019h		;5ada   ; tipo 19
	ret			;5adc
otra_bola:		; La siguiente ficha
	add hl,de			;5add
	djnz mira_bola		;5ade
	ret			;5ae0

; ----------------------------------------------------------------------
; =====  Los objetos: 25 fichas de 16 bytes en 0xE110  =====
; ----------------------------------------------------------------------
mueve_objetos:		; La rutina del tipo de cada ficha
	ld b,019h		;5ae1   ; veinticinco
	ld iy,0e110h		;5ae3   ; la primera
mueve_uno:		; Los libres, nada
	push bc			;5ae7
	push iy		;5ae8
	ld a,(iy+004h)		;5aea   ; el tipo
	or a			;5aed   ; tipo 0: libre
	call nz,por_tipo		;5aee   ; su rutina
	pop iy		;5af1
	ld de,00010h		;5af3   ; dieciseis bytes
	add iy,de		;5af6
	pop bc			;5af8
	djnz mueve_uno		;5af9
	ret			;5afb
por_tipo:		; El tipo, de 1 a 1C
	ld hl,l5b0bh		;5afc   ; la tabla empieza en 0x5B0D: no hay tipo 0
salta_a:		; HL, una tabla de rutinas; A, cual (de 0 a 31)
	push de			;5aff
	and 01fh		;5b00   ; cinco bits
	add a,a			;5b02   ; dos bytes por rutina
	ld e,a			;5b03
	ld d,000h		;5b04
	add hl,de			;5b06
	ld e,(hl)			;5b07
	inc hl			;5b08
	ld d,(hl)			;5b09
	ex de,hl			;5b0a   ; la rutina
L_5B0B:
	pop de			;5b0b   ; DE como estaba
	jp (hl)			;5b0c   ; a ella

; ----------------------------------------------------------------------
; DATOS tipos: Las rutinas de los 28 tipos de objeto
;   0x5b0d..0x5b45  (56 bytes)
DATA_tipos:
	defw 05b45h,05baah,05bc6h,05beeh	; 5b0d  -> tipo_1 tipo_2 tipo_3 tipo_4
	defw 05c1eh,05c3dh,05c5ah,05c79h	; 5b15  -> tipo_5 tipo_6 tipo_7 tipo_8
	defw 05ce6h,05d06h,05d27h,05d52h	; 5b1d  -> tipo_9 tipo_10 tipo_11 tipo_12
	defw 05d55h,05d83h,05da9h,05e29h	; 5b25  -> tipo_13 tipo_14 tipo_15 tipo_16
	defw 05e9fh,05f04h,05f4bh,05f85h	; 5b2d  -> tipo_17 tipo_18 tipo_19 tipo_20
	defw 05f88h,05f9dh,05fb2h,05fc7h	; 5b35  -> tipo_21 tipo_22 tipo_23 tipo_24
	defw 05fdch,05feah,06049h,06091h	; 5b3d  -> tipo_25 tipo_26 tipo_27 tipo_28

; ======================================================================
; CODIGO 0x5b45..0x5b8e  (73 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  La nave, vista desde atras  =====
; ----------------------------------------------------------------------
tipo_1:		; Tres sprites: motor, ala izquierda y ala derecha
	bit 7,(iy+005h)		;5b45   ; las marcas
	jp nz,mueve_nave		;5b49   ; ya esta puesta: teclas
	set 7,(iy+005h)		;5b4c   ; preparada
	ld (iy+004h),001h		;5b50   ; el tipo
	ld (iy+006h),010h		;5b54   ; dieciseis cuadros quieta
	ld (iy+026h),003h		;5b58   ; el color del motor
	ld a,(0e016h)		;5b5c   ; la escena, de 0 a 3
	cp 002h		;5b5f   ; en el espacio y con la nave nodriza no hay suelo
	jr nc,pon_tres_sprites		;5b61
	ld hl,05b8eh		;5b63   ; las dos mitades de la sombra
	ld de,0e0e2h		;5b66   ; los dos sprites de la sombra
	ld bc,00008h		;5b69   ; dos sprites
	ldir		;5b6c
pon_tres_sprites:		; Sus posiciones, patrones y colores
	ld hl,05b9eh		;5b6e   ; los tres
	ld b,003h		;5b71
	ld de,00010h		;5b73   ; una ficha
pon_uno_de_tres:		; Cuatro bytes en cada ficha
	push de			;5b76
	push bc			;5b77   ; HL pasa al siguiente
	call copia_sprite		;5b78
	pop bc			;5b7b
	pop de			;5b7c   ; la ficha siguiente
	add iy,de		;5b7d
	djnz pon_uno_de_tres		;5b7f
	ret			;5b81
quita_sombra:		; La sombra, fuera de la pantalla
	ld hl,05b96h		;5b82   ; datos: sombra fuera
	ld de,0e0e2h		;5b85   ; los dos sprites de la sombra
	ld bc,00008h		;5b88   ; dos sprites
	ldir		;5b8b
	ret			;5b8d

; ----------------------------------------------------------------------
; DATOS sombra: Dos sprites negros en la linea 176: la sombra de la nave en el
;   suelo
;   0x5b8e..0x5b96  (8 bytes)
DATA_sombra:
	defb 0b0h,050h,0f8h,001h	; 5b8e
	defb 0b0h,060h,0fch,001h	; 5b92

; ----------------------------------------------------------------------
; DATOS sombra_fuera: En la linea 216
;   0x5b96..0x5b9e  (8 bytes)
DATA_sombra_fuera:
	defb 0d8h,000h,000h,000h	; 5b96
	defb 0d8h,000h,000h,000h	; 5b9a

; ----------------------------------------------------------------------
; DATOS nave: Motor, ala izquierda y ala derecha: linea, columna, patron y
;   color
;   0x5b9e..0x5baa  (12 bytes)
DATA_nave:
	defb 0a0h,058h,008h,00ah	; 5b9e
	defb 0a0h,050h,000h,00fh	; 5ba2
	defb 0a0h,060h,004h,00fh	; 5ba6

; ======================================================================
; CODIGO 0x5baa..0x5bc2  (24 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  La nave, en el espacio  =====
; ----------------------------------------------------------------------
tipo_2:		; Un sprite en el centro, con dieciseis rumbos
	call colores_potencia_nave		;5baa   ; los colores de la potencia
	bit 7,(iy+005h)		;5bad   ; las marcas
	jp nz,nave_en_espacio		;5bb1   ; ya esta puesta: teclas
	set 7,(iy+005h)		;5bb4   ; preparada
	ld (iy+006h),002h		;5bb8   ; cuadros hasta el paso
	ld hl,05bc2h		;5bbc   ; datos: nave espacio
	jp copia_sprite		;5bbf

; ----------------------------------------------------------------------
; DATOS nave_espacio: En el centro del cuadro
;   0x5bc2..0x5bc6  (4 bytes)
DATA_nave_espacio:
	defb 058h,058h,000h,00fh	; 5bc2

; ======================================================================
; CODIGO 0x5bc6..0x5c9c  (214 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Los tiros  =====
; ----------------------------------------------------------------------
tipo_3:		; El tiro: va al punto de fuga y se hace pequeno
	bit 7,(iy+005h)		;5bc6   ; las marcas
	jr z,tiro_nuevo		;5bca   ; nuevo
	jp tiro_anda		;5bcc   ; sigue
tiro_nuevo:		; Sale de la nave
	set 7,(iy+005h)		;5bcf   ; las marcas
	ld (iy+002h),024h		;5bd3   ; el dibujo mas grande
	ld (iy+003h),006h		;5bd7   ; rojo
	ld (iy+006h),001h		;5bdb   ; cuadros hasta el paso
	ld a,009h		;5bdf   ; las fracciones empiezan igual
	ld (iy+007h),a		;5be1   ; la fraccion de linea
	ld (iy+008h),a		;5be4   ; la fraccion de columna
	ld (iy+00ah),006h		;5be7   ; no se usa: lo pisa el calculo
	jp apunta_tiro		;5beb
tipo_4:		; El tiro del espacio, hacia el borde
	bit 7,(iy+005h)		;5bee   ; las marcas
	jp nz,tiro_del_espacio		;5bf2   ; sigue
	set 7,(iy+005h)		;5bf5   ; las marcas
	ld a,(0e119h)		;5bf9   ; el rumbo de la nave
	ld h,000h		;5bfc
	ld l,a			;5bfe
	add hl,hl			;5bff   ; dos bytes por rumbo
	ld de,0879dh		;5c00   ; los dieciseis puntos del borde
	add hl,de			;5c03
	ld d,(iy+00eh)		;5c04   ; la ficha del camino
	ld e,(iy+00fh)		;5c07   ; su byte bajo
	push de			;5c0a
	pop ix		;5c0b   ; la ficha del camino
	ld bc,00002h		;5c0d   ; linea y columna a las que va
	ldir		;5c10
	call desde_la_nave		;5c12   ; la cuenta de cuanto avanza por paso
	ld (iy+002h),088h		;5c15   ; su dibujo
	ld (iy+003h),00fh		;5c19   ; blanco
	ret			;5c1d

; ----------------------------------------------------------------------
; =====  Las naves enemigas: siguen caminos de la ROM  =====
; ----------------------------------------------------------------------
tipo_5:		; Color segun la vuelta
	bit 7,(iy+005h)		;5c1e   ; las marcas
	jr z,nueva_5		;5c22   ; nueva
	dec (iy+006h)		;5c24   ; aun no le toca
	ret nz			;5c27
	ld a,(0e086h)		;5c28   ; cuadros por paso, segun la vuelta
	ld (iy+006h),a		;5c2b   ; cuadros hasta el paso
	jp paso_de_enemigo		;5c2e   ; un paso
nueva_5:		; La monta
	ld a,(0e029h)		;5c31   ; su color
	ld (iy+003h),a		;5c34   ; el color
	ld de,08715h		;5c37   ; sus dibujos
	jp monta_enemigo		;5c3a
tipo_6:		; Celeste
	bit 7,(iy+005h)		;5c3d   ; las marcas
	jr z,nueva_6		;5c41   ; nueva
	dec (iy+006h)		;5c43   ; aun no le toca
	ret nz			;5c46
	ld a,(0e087h)		;5c47   ; cuadros por paso, segun la vuelta
	ld (iy+006h),a		;5c4a   ; cuadros hasta el paso
	jp paso_de_enemigo		;5c4d   ; un paso
nueva_6:		; La monta
	ld (iy+003h),007h		;5c50   ; celeste
	ld de,08735h		;5c54   ; sus dibujos
	jp monta_enemigo		;5c57
tipo_7:		; Color segun la vuelta
	bit 7,(iy+005h)		;5c5a   ; las marcas
	jr z,nueva_7		;5c5e   ; nueva
	dec (iy+006h)		;5c60   ; aun no le toca
	ret nz			;5c63
	ld a,(0e088h)		;5c64   ; cuadros por paso, segun la vuelta
	ld (iy+006h),a		;5c67   ; cuadros hasta el paso
	jp paso_de_enemigo		;5c6a   ; un paso
nueva_7:		; La monta
	ld a,(0e02ah)		;5c6d   ; su color
	ld (iy+003h),a		;5c70   ; el color
	ld de,08755h		;5c73   ; sus dibujos
	jp monta_enemigo		;5c76
tipo_8:		; El obstaculo dla llanura: su dibujo se cambia en la VRAM segun crece
	ld de,06988h		;5c79   ; los cinco dibujos
	ld hl,05ca4h		;5c7c   ; cuanto dura cada uno
	ld c,002h		;5c7f   ; cada tres cuadros
	bit 7,(iy+005h)		;5c81   ; ya anda?
	jp nz,objeto_anda		;5c85
	ld bc,0a7dah		;5c88   ; el mas pequeno
	ld de,0e0c8h		;5c8b   ; la ficha de su camino
	ld (iy+002h),068h		;5c8e   ; el patron
	ld (iy+003h),006h		;5c92   ; el color
	call monta_objeto		;5c96   ; lo monta y elige a donde va
	jp tiempo_del_objeto		;5c99   ; cuanto tarda

; ----------------------------------------------------------------------
; DATOS resto_tiempos: Ocho bytes que no apunta nadie
;   0x5c9c..0x5ca4  (8 bytes)
DATA_resto_tiempos:
	defb 002h,000h,002h,000h,004h,004h,006h,006h	; 5c9c  ........

; ----------------------------------------------------------------------
; DATOS tiempos_objeto: Lo que dura cada tamano, del ultimo al primero; los
;   dos del final sobran
;   0x5ca4..0x5caa  (6 bytes)
DATA_tiempos_objeto:
	defb 004h,006h,008h,00ah,00ch,00dh	; 5ca4

; ======================================================================
; CODIGO 0x5caa..0x5d36  (140 bytes)
; ======================================================================


lee_ficha:		; IX, la ficha del camino
	push de			;5caa
	ld d,(iy+00eh)		;5cab   ; la ficha del camino
	ld e,(iy+00fh)		;5cae   ; su byte bajo
	push de			;5cb1
	pop ix		;5cb2
	pop de			;5cb4
	ret			;5cb5
monta_enemigo:		; DE, sus dibujos
	ld (iy+00bh),d		;5cb6   ; donde estan
	ld (iy+00ch),e		;5cb9   ; su byte bajo
	set 7,(iy+005h)		;5cbc   ; preparada
	call pon_tamano_nave		;5cc0   ; el dibujo del tamano 0
	call sitio_de_salida		;5cc3   ; donde aparece
	ld (iy+006h),001h		;5cc6   ; que empiece ya
	ld a,(0e0f4h)		;5cca   ; el camino de su oleada
	ld (iy+015h),a		;5ccd   ; el camino
	ld de,08ca2h		;5cd0   ; veintiseis caminos
	ld c,a			;5cd3
	call por_tres		;5cd4   ; tres bytes cada uno
	ld a,(hl)			;5cd7
	ld (iy+016h),a		;5cd8   ; donde esta
	inc hl			;5cdb
	ld a,(hl)			;5cdc
	ld (iy+017h),a		;5cdd   ; y byte alto
	inc hl			;5ce0
	ld a,(hl)			;5ce1
	ld (iy+018h),a		;5ce2   ; cuantos tramos
	ret			;5ce5

; ----------------------------------------------------------------------
; =====  Los del espacio  =====
; ----------------------------------------------------------------------
tipo_9:		; Gris: busca la linea o la columna de la nave y dispara
	bit 7,(iy+005h)		;5ce6   ; las marcas
	jr z,nuevo_9		;5cea   ; nuevo
	call dispara_9		;5cec   ; dispara, si esta en linea
	jp anda_en_espacio		;5cef   ; anda
nuevo_9:		; Por el borde
	call entra_por_borde		;5cf2   ; por que lado
	ld (iy+003h),00eh		;5cf5   ; gris
	ld hl,06de2h		;5cf9   ; ocho rumbos
	ld (iy+00bh),h		;5cfc   ; donde estan los dibujos
	ld (iy+00ch),l		;5cff   ; su byte bajo
	call dibujo_de		;5d02
	ret			;5d05
tipo_10:		; Azul: el doble de rapido y solo en los cuatro rumbos rectos para girar
	bit 7,(iy+005h)		;5d06   ; las marcas
	jr z,nuevo_10		;5d0a   ; nuevo
	jp anda_en_espacio		;5d0c
nuevo_10:		; Por el borde
	set 7,(iy+008h)		;5d0f   ; bit 7: de dos en dos puntos
	call entra_por_borde		;5d13
	ld (iy+003h),004h		;5d16   ; azul
	ld hl,06deah		;5d1a   ; ocho rumbos
	ld (iy+00bh),h		;5d1d   ; donde estan los dibujos
	ld (iy+00ch),l		;5d20   ; su byte bajo
	call dibujo_de		;5d23
	ret			;5d26
tipo_11:		; Da vueltas y cambia de color
	bit 7,(iy+005h)		;5d27   ; las marcas
	jr z,$+19		;5d2b   ; nuevo
	ld hl,05d36h		;5d2d   ; sus colores
	call rueda_de_color		;5d30
	jp anda_en_espacio		;5d33

; ----------------------------------------------------------------------
; DATOS colores_11: Ultimo indice y siete colores
;   0x5d36..0x5d3e  (8 bytes)
DATA_colores_11:
	defb 006h,00fh,00bh,00bh,00ah,00ah,00bh,00bh	; 5d36  ........

; ======================================================================
; CODIGO 0x5d3e..0x5d6c  (46 bytes)
; ======================================================================


nuevo_11:		; Por el borde
	ld (iy+008h),0c0h		;5d3e   ; bits 7 y 6: rapido y girando siempre
	call entra_por_borde		;5d42
	ld hl,06df2h		;5d45   ; solo dos dibujos
	ld (iy+00bh),h		;5d48   ; donde estan los dibujos
	ld (iy+00ch),l		;5d4b   ; su byte bajo
	call dibujo_de		;5d4e
	ret			;5d51
tipo_12:		; El tiro del tipo 9
	jp tiro_enemigo		;5d52

; ----------------------------------------------------------------------
; =====  Lo que se recoge  =====
; ----------------------------------------------------------------------
tipo_13:		; El deposito de combustible
	ld a,(0e016h)		;5d55   ; la escena, de 0 a 3
	cp 002h		;5d58   ; en el espacio?
	jp nz,deposito_lejos		;5d5a   ; no: viene de lejos
	bit 7,(iy+005h)		;5d5d   ; las marcas
	jr z,$+26		;5d61   ; nuevo
	ld hl,05d92h		;5d63   ; sus colores
	call rueda_de_color		;5d66
	jp vuelve_por_el_otro		;5d69   ; vuelve por el otro lado

; ----------------------------------------------------------------------
; DATOS colores_potencia: Ultimo indice y catorce colores
;   0x5d6c..0x5d7b  (15 bytes)
DATA_colores_potencia:
	defb 00dh,006h,006h,006h,008h,008h,008h,009h,009h,00fh,009h,009h,008h,008h,008h	; 5d6c  ...............

; ======================================================================
; CODIGO 0x5d7b..0x5d92  (23 bytes)
; ======================================================================


deposito_nuevo:		; Por el borde
	call entra_por_borde		;5d7b
	ld (iy+002h),090h		;5d7e   ; su dibujo
	ret			;5d82
tipo_14:		; La potencia, solo en el espacio
	bit 7,(iy+005h)		;5d83   ; las marcas
	jr z,$+26		;5d87   ; nueva
	ld hl,05d6ch		;5d89   ; sus colores
	call rueda_de_color		;5d8c
	jp vuelve_por_el_otro		;5d8f   ; vuelve por el otro lado

; ----------------------------------------------------------------------
; DATOS colores_del_deposito_2: Ultimo indice y catorce colores
;   0x5d92..0x5da1  (15 bytes)
DATA_colores_del_deposito_2:
	defb 00dh,004h,004h,004h,005h,005h,005h,007h,007h,00fh,007h,007h,005h,005h,005h	; 5d92  ...............

; ======================================================================
; CODIGO 0x5da1..0x5e49  (168 bytes)
; ======================================================================


potencia_nueva:		; Por el borde
	call entra_por_borde		;5da1
	ld (iy+002h),094h		;5da4   ; su dibujo
	ret			;5da8

; ----------------------------------------------------------------------
; =====  La nave nodriza: el blanco del centro  =====
; ----------------------------------------------------------------------
tipo_15:		; Movimiento de lado, y su explosion
	bit 3,(iy+00dh)		;5da9   ; llegada y puntos tocados
	jr nz,tras_explosion		;5dad   ; ya ha explotado del todo
	bit 0,(iy+005h)		;5daf   ; la han destruido?
	jp z,mueve_nodriza		;5db3   ; no: que se mueva
	res 7,(iy+005h)		;5db6   ; deja de contar para los choques
	bit 1,(iy+005h)		;5dba   ; las marcas
	jr nz,explosiones		;5dbe   ; ya ha empezado
	set 1,(iy+005h)		;5dc0   ; las marcas
	ld (iy+007h),000h		;5dc4   ; 256 cuadros
	ld a,030h		;5dc8   ; las cuatro explosiones, a destiempo
	ld (0e1c7h),a		;5dca   ; la cuenta del punto 21
	ld a,020h		;5dcd
	ld (0e1d7h),a		;5dcf   ; la cuenta del punto 22
	ld a,018h		;5dd2
	ld (0e1e7h),a		;5dd4   ; la cuenta del punto 23
	ld a,008h		;5dd7
	ld (0e1f7h),a		;5dd9   ; la cuenta del punto 24
explosiones:		; Se repiten por toda la nave
	set 3,(iy+005h)		;5ddc   ; bit 3: el fondo ya no la mueve
	dec (iy+007h)		;5de0   ; la cuenta de la explosion
	jr z,explosion_final		;5de3   ; la ultima
	ld hl,0e1c4h		;5de5   ; el tipo del punto 21
	ld de,00010h		;5de8
	ld a,01bh		;5deb   ; tipo 1B, una explosion
	ld b,004h		;5ded   ; las cuatro fichas de los puntos
una_explosion:		; Otra vez
	ld (hl),a			;5def
	add hl,de			;5df0
	djnz una_explosion		;5df1
	ret			;5df3
explosion_final:		; Cuatro filas de ocho caracteres
	set 3,(iy+00dh)		;5df4   ; bit 3: el final
	ld hl,086bfh		;5df8   ; datos: estallido
	ld d,039h		;5dfb   ; fila 12
	ld e,(iy+00fh)		;5dfd   ; la columna en la pantalla
	inc e			;5e00   ; una columna mas
	ld bc,00408h		;5e01
	di			;5e04   ; sin interrupciones mientras se escribe
	call pinta_bloque		;5e05
	ei			;5e08   ; interrupciones otra vez
	ld a,08dh		;5e09   ; el gran estallido
	ld (0eac0h),a		;5e0b   ; el sonido pedido
	ret			;5e0e
tras_explosion:		; 128 cuadros, y fuera
	dec (iy+007h)		;5e0f   ; la cuenta de la explosion
	ret m			;5e12
	ld h,000h		;5e13   ; con el caracter 0
	ld bc,00408h		;5e15   ; cuatro filas de ocho
	ld d,039h		;5e18
	ld e,(iy+00fh)		;5e1a   ; la columna en la pantalla
	inc e			;5e1d
	di			;5e1e   ; sin interrupciones mientras se escribe en la VRAM
	call rellena_bloque		;5e1f
	ei			;5e22   ; interrupciones otra vez
acaba_la_vuelta:		; Bit 3: fin de la vuelta
	ld hl,0e00eh		;5e23   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	set 3,(hl)		;5e26
	ret			;5e28

; ----------------------------------------------------------------------
; =====  Explosiones  =====
; ----------------------------------------------------------------------
tipo_16:		; La nave: tres sprites al doble de grandes
	bit 0,(iy+005h)		;5e29   ; las marcas
	jr z,$+68		;5e2d   ; empieza
	dec (iy+007h)		;5e2f   ; cuadros hasta el dibujo
	jr z,$+42		;5e32   ; a los dieciseis cuadros, otro dibujo
	ld a,0f0h		;5e34   ; a los treinta y dos
	cp (iy+007h)		;5e36   ; cuadros hasta el dibujo
	jp z,nave_destruida		;5e39   ; se acabo
	ld a,00fh		;5e3c   ; el primer cuadro
	cp (iy+007h)		;5e3e   ; cuadros hasta el dibujo
	jr z,$+13		;5e41
	ld hl,05e49h		;5e43   ; los colores
	jp rueda_de_color		;5e46

; ----------------------------------------------------------------------
; DATOS colores_explosion: Ultimo indice y cuatro colores
;   0x5e49..0x5e4e  (5 bytes)
DATA_colores_explosion:
	defb 003h,006h,008h,00fh,008h	; 5e49

; ======================================================================
; CODIGO 0x5e4e..0x5e62  (20 bytes)
; ======================================================================


abre_explosion:		; Seis dibujos: tres sprites y sus tres parejas
	ld hl,05e62h		;5e4e   ; datos: dibujos explosion 1
	call pon_dibujos		;5e51
	inc iy		;5e54   ; un byte mas alla: cambia el color, no el dibujo
	ld hl,05e67h		;5e56   ; datos: colores explosion 1
	jp pon_dibujos		;5e59
cierra_explosion:		; Los ultimos tres
	ld hl,05e6ch		;5e5c   ; datos: dibujos explosion 2
	jp pon_dibujos		;5e5f

; ----------------------------------------------------------------------
; DATOS dibujos_explosion_1: Tres sprites
;   0x5e62..0x5e67  (5 bytes)
DATA_dibujos_explosion_1:
	defb 003h,040h,038h,03ch,000h	; 5e62

; ----------------------------------------------------------------------
; DATOS colores_explosion_1: Tres colores
;   0x5e67..0x5e6c  (5 bytes)
DATA_colores_explosion_1:
	defb 003h,006h,00fh,00fh,000h	; 5e67

; ----------------------------------------------------------------------
; DATOS dibujos_explosion_2: Tres sprites
;   0x5e6c..0x5e71  (5 bytes)
DATA_dibujos_explosion_2:
	defb 003h,04ch,044h,048h,000h	; 5e6c

; ======================================================================
; CODIGO 0x5e71..0x5e99  (40 bytes)
; ======================================================================


empieza_explosion:		; Quita la sombra y separa las piezas
	call quita_sombra		;5e71
	ld (iy+007h),010h		;5e74   ; dieciseis cuadros
	push iy		;5e78
	pop hl			;5e7a
	ld b,003h		;5e7b   ; tres piezas
	ld de,05e99h		;5e7d   ; cuanto se separan
separa_pieza:		; Una
	push bc			;5e80
	ld b,002h		;5e81   ; linea y columna
suma_uno:		; Una de las dos
	ld a,(de)			;5e83
	add a,(hl)			;5e84
	ld (hl),a			;5e85
	inc de			;5e86
	inc hl			;5e87
	djnz suma_uno		;5e88
	ld bc,0000eh		;5e8a   ; la siguiente ficha
	add hl,bc			;5e8d
	pop bc			;5e8e
	djnz separa_pieza		;5e8f
	ld a,001h		;5e91   ; 1: los sprites al doble de grandes
	ld (0effeh),a		;5e93   ; 1: sprites al doble de grandes
	jp con_sonido		;5e96

; ----------------------------------------------------------------------
; DATOS separaciones: Lineas y columnas de cada pieza
;   0x5e99..0x5e9f  (6 bytes)
DATA_separaciones:
	defb 0f8h,0fah	; 5e99
	defb 0f8h,0f2h	; 5e9b
	defb 0f8h,002h	; 5e9d

; ======================================================================
; CODIGO 0x5e9f..0x5ef6  (87 bytes)
; ======================================================================


tipo_17:		; Un enemigo destruido, con el dibujo de su tamano
	ld h,(iy+00bh)		;5e9f   ; donde estan los dibujos
	ld l,(iy+00ch)		;5ea2   ; su byte bajo
	bit 0,(iy+005h)		;5ea5   ; ya ha empezado
	jp nz,sigue_explosion		;5ea9
	ld (iy+005h),001h		;5eac   ; las marcas
	ld a,08bh		;5eb0   ; la explosion
	ld (0eac0h),a		;5eb2   ; el sonido pedido
	ld a,(iy+009h)		;5eb5   ; lo lejos que estaba
	ld bc,00005h		;5eb8
	ld hl,05efah		;5ebb   ; datos: tamanos busca
	cpir		;5ebe   ; cual de los cinco
	ld hl,05effh		;5ec0   ; datos: tamanos explosion
	add hl,bc			;5ec3   ; su animacion
	ld l,(hl)			;5ec4
	ld h,000h		;5ec5
	ld de,0877fh		;5ec7   ; una de las tres
	add hl,de			;5eca
	ld e,(hl)			;5ecb
	ld (iy+00ch),e		;5ecc   ; su byte bajo
	inc hl			;5ecf
	ld d,(hl)			;5ed0
	ld (iy+00bh),d		;5ed1   ; donde estan los dibujos
	xor a			;5ed4   ; desde el principio
	ld (iy+009h),a		;5ed5   ; el tamano
	ld (iy+007h),a		;5ed8   ; cuadros hasta el dibujo
	ex de,hl			;5edb
	call sigue_explosion		;5edc   ; el primer dibujo
	push iy		;5edf
	pop hl			;5ee1
	ld a,0c1h		;5ee2   ; es de las fichas de la pagina E1?
	cp h			;5ee4
	jr nz,quita_pareja		;5ee5
	ld a,l			;5ee7   ; y desde E150?
	cp 050h		;5ee8
	ret c			;5eea   ; el obstaculo no lleva segunda ficha
quita_pareja:		; El segundo sprite de la nave
	ld de,00010h		;5eeb
	add iy,de		;5eee
	ld hl,05ef6h		;5ef0   ; datos: fuera
	jp copia_sprite		;5ef3

; ----------------------------------------------------------------------
; DATOS fuera: Un sprite que no se ve
;   0x5ef6..0x5efa  (4 bytes)
DATA_fuera:
	defb 0d8h,000h,000h,000h	; 5ef6

; ----------------------------------------------------------------------
; DATOS tamanos_busca: Los cinco tamanos
;   0x5efa..0x5eff  (5 bytes)
DATA_tamanos_busca:
	defb 000h,001h,002h,003h,004h	; 5efa

; ----------------------------------------------------------------------
; DATOS tamanos_explosion: Que animacion toca, del 4 al 0
;   0x5eff..0x5f04  (5 bytes)
DATA_tamanos_explosion:
	defb 000h,000h,002h,004h,004h	; 5eff

; ======================================================================
; CODIGO 0x5f04..0x5f71  (109 bytes)
; ======================================================================


tipo_18:		; La nave, en el espacio
	bit 0,(iy+005h)		;5f04   ; las marcas
	jr z,empieza_18		;5f08   ; empieza
	ld hl,05f76h		;5f0a   ; los dibujos
	ld bc,05f80h		;5f0d   ; los colores
	call anima		;5f10
	ld a,003h		;5f13   ; ha pasado el tercero?
	cp (iy+009h)		;5f15   ; el tamano
	ret nc			;5f18
nave_destruida:		; Bit 2: la partida decide
	ld hl,0e00eh		;5f19   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	set 2,(hl)		;5f1c   ; a la partida
	ld a,002h		;5f1e   ; dos tiempos
	ld (0e080h),a		;5f20   ; los tiempos de espera
	call objetos_quietos		;5f23   ; todo quieto
	ld (iy+014h),014h		;5f26   ; fuera las otras piezas
	ld (iy+024h),014h		;5f2a   ; el tipo del tercero
	xor a			;5f2e
	ld (0effeh),a		;5f2f   ; los sprites, al tamano normal
	jp libera_ficha		;5f32
empieza_18:		; De cero
	ld (iy+007h),000h		;5f35   ; cuadros hasta el dibujo
	ld (iy+009h),000h		;5f39   ; el tamano
	ld (iy+00fh),000h		;5f3d   ; por que color va
con_sonido:		; La explosion de la nave
	set 0,(iy+005h)		;5f41   ; las marcas
	ld a,08ah		;5f45   ; el sonido
	ld (0eac0h),a		;5f47   ; el sonido pedido
	ret			;5f4a
tipo_19:		; Un enemigo del espacio
	call fuera_si_se_sale		;5f4b   ; si se sale, fuera
	bit 0,(iy+005h)		;5f4e   ; las marcas
	ld bc,05f7ch		;5f52   ; los colores
	ld hl,05f71h		;5f55   ; los dibujos
	jp nz,anima		;5f58
	set 0,(iy+005h)		;5f5b   ; las marcas
	ld a,08bh		;5f5f   ; la explosion
	ld (0eac0h),a		;5f61   ; el sonido pedido
	ld (iy+007h),000h		;5f64   ; cuadros hasta el dibujo
	ld (iy+009h),000h		;5f68   ; el tamano
	ld (iy+00fh),000h		;5f6c   ; por que color va
	ret			;5f70

; ----------------------------------------------------------------------
; DATOS dibujos_19: Cuadros por paso, cuantos y sus patrones
;   0x5f71..0x5f76  (5 bytes)
DATA_dibujos_19:
	defb 008h,003h,098h,09ch,0a0h	; 5f71

; ----------------------------------------------------------------------
; DATOS dibujos_18: Lo mismo para la nave
;   0x5f76..0x5f7c  (6 bytes)
DATA_dibujos_18:
	defb 008h,004h,098h,09ch,0a0h,0a0h	; 5f76

; ----------------------------------------------------------------------
; DATOS colores_19: Ultimo indice y tres colores
;   0x5f7c..0x5f80  (4 bytes)
DATA_colores_19:
	defb 002h,00ah,00fh,00eh	; 5f7c

; ----------------------------------------------------------------------
; DATOS colores_18: Ultimo indice y cuatro colores
;   0x5f80..0x5f85  (5 bytes)
DATA_colores_18:
	defb 003h,008h,00eh,00fh,000h	; 5f80

; ======================================================================
; CODIGO 0x5f85..0x5f99  (20 bytes)
; ======================================================================


tipo_20:		; Fuera: deja la ficha libre
	jp libera_ficha		;5f85

; ----------------------------------------------------------------------
; =====  Los cuatro puntos de la nave nodriza  =====
; ----------------------------------------------------------------------
tipo_21:		; Arriba a la izquierda
	bit 7,(iy+005h)		;5f88   ; las marcas
	jp nz,parpadea_punto		;5f8c   ; ya esta: que parpadee
	set 7,(iy+005h)		;5f8f   ; las marcas
	ld hl,05f99h		;5f93   ; datos: punto 21
	jp copia_sprite		;5f96

; ----------------------------------------------------------------------
; DATOS punto_21: Linea, columna, patron y color
;   0x5f99..0x5f9d  (4 bytes)
DATA_punto_21:
	defb 060h,038h,0d0h,00fh	; 5f99

; ======================================================================
; CODIGO 0x5f9d..0x5fae  (17 bytes)
; ======================================================================


tipo_22:		; Abajo a la izquierda
	bit 7,(iy+005h)		;5f9d   ; las marcas
	jp nz,parpadea_punto		;5fa1   ; ya esta: que parpadee
	set 7,(iy+005h)		;5fa4   ; las marcas
	ld hl,05faeh		;5fa8   ; datos: punto 22
	jp copia_sprite		;5fab

; ----------------------------------------------------------------------
; DATOS punto_22: Linea, columna, patron y color
;   0x5fae..0x5fb2  (4 bytes)
DATA_punto_22:
	defb 070h,038h,0d0h,00fh	; 5fae

; ======================================================================
; CODIGO 0x5fb2..0x5fc3  (17 bytes)
; ======================================================================


tipo_23:		; Arriba a la derecha
	bit 7,(iy+005h)		;5fb2   ; las marcas
	jp nz,parpadea_punto		;5fb6   ; ya esta: que parpadee
	set 7,(iy+005h)		;5fb9   ; las marcas
	ld hl,05fc3h		;5fbd   ; datos: punto 23
	jp copia_sprite		;5fc0

; ----------------------------------------------------------------------
; DATOS punto_23: Linea, columna, patron y color
;   0x5fc3..0x5fc7  (4 bytes)
DATA_punto_23:
	defb 060h,068h,0d0h,00fh	; 5fc3

; ======================================================================
; CODIGO 0x5fc7..0x5fd8  (17 bytes)
; ======================================================================


tipo_24:		; Abajo a la derecha
	bit 7,(iy+005h)		;5fc7   ; las marcas
	jp nz,parpadea_punto		;5fcb   ; ya esta: que parpadee
	set 7,(iy+005h)		;5fce   ; las marcas
	ld hl,05fd8h		;5fd2   ; datos: punto 24
	jp copia_sprite		;5fd5

; ----------------------------------------------------------------------
; DATOS punto_24: Linea, columna, patron y color
;   0x5fd8..0x5fdc  (4 bytes)
DATA_punto_24:
	defb 070h,068h,0d0h,00fh	; 5fd8

; ======================================================================
; CODIGO 0x5fdc..0x6011  (53 bytes)
; ======================================================================


tipo_25:		; Una bola roja que sale de detras de la nave nodriza y crece; no choca con nada
	bit 7,(iy+005h)		;5fdc   ; las marcas
	jp nz,bola_anda		;5fe0   ; anda
	set 7,(iy+005h)		;5fe3   ; las marcas
	jp bola_nueva		;5fe7
tipo_26:		; La llama del motor, en el espacio
	ld a,(iy-007h)		;5fea   ; el rumbo de la nave, que es la ficha de antes
	ld (iy+009h),a		;5fed   ; el rumbo
	ld hl,06011h		;5ff0   ; dieciseis dibujos
	call dibujo_de		;5ff3
	ld hl,06021h		;5ff6   ; y colores
	call rueda_de_color		;5ff9
	ld e,(iy+009h)		;5ffc   ; el rumbo
	sla e		;5fff
	ld d,000h		;6001   ; dos bytes por rumbo
	ld hl,06029h		;6003   ; datos: sitios llama
	add hl,de			;6006
	ld a,(hl)			;6007
	ld (iy+000h),a		;6008   ; la linea
	inc hl			;600b
	ld a,(hl)			;600c
	ld (iy+001h),a		;600d   ; la columna
	ret			;6010

; ----------------------------------------------------------------------
; DATOS dibujos_llama: Uno por rumbo
;   0x6011..0x6021  (16 bytes)
DATA_dibujos_llama:
	defb 0a4h,0a8h,0ach,0b0h,0b4h,0b8h,0bch,0c0h,0c4h,0c8h,0cch,0d0h,0d4h,0d8h,0dch,0e0h	; 6011  ................

; ----------------------------------------------------------------------
; DATOS colores_llama: Ultimo indice y siete colores
;   0x6021..0x6029  (8 bytes)
DATA_colores_llama:
	defb 006h,00fh,006h,006h,009h,00ah,00ah,00fh	; 6021  ........

; ----------------------------------------------------------------------
; DATOS sitios_llama: Linea y columna por rumbo
;   0x6029..0x6049  (32 bytes)
DATA_sitios_llama:
	defb 05dh,058h	; 6029
	defb 05bh,057h	; 602b
	defb 05ah,056h	; 602d
	defb 058h,055h	; 602f
	defb 058h,054h	; 6031
	defb 057h,054h	; 6033
	defb 056h,056h	; 6035
	defb 055h,057h	; 6037
	defb 053h,058h	; 6039
	defb 055h,059h	; 603b
	defb 056h,05ah	; 603d
	defb 057h,05ch	; 603f
	defb 058h,05dh	; 6041
	defb 059h,05ch	; 6043
	defb 05ah,05ah	; 6045
	defb 05ch,05ah	; 6047

; ======================================================================
; CODIGO 0x6049..0x6058  (15 bytes)
; ======================================================================


tipo_27:		; Una explosion pequena en la nave nodriza
	bit 0,(iy+005h)		;6049   ; las marcas
	jr z,$+24		;604d   ; empieza
	ld bc,06058h		;604f   ; datos: colores 27
	ld hl,0605eh		;6052   ; datos: dibujos 27
	jp anima		;6055

; ----------------------------------------------------------------------
; DATOS colores_27: Ultimo indice y cinco colores
;   0x6058..0x605e  (6 bytes)
DATA_colores_27:
	defb 004h,00bh,00ah,009h,008h,006h	; 6058

; ----------------------------------------------------------------------
; DATOS dibujos_27: Cuadros, cuantos y cinco patrones
;   0x605e..0x6065  (7 bytes)
DATA_dibujos_27:
	defb 003h,005h,0c0h,0c4h,0c8h,0c4h,0c0h	; 605e

; ======================================================================
; CODIGO 0x6065..0x613d  (216 bytes)
; ======================================================================


empieza_27:		; En un sitio al azar de la nave
	set 0,(iy+005h)		;6065   ; las marcas
	ld a,08bh		;6069
	ld (0eac0h),a		;606b   ; la explosion
	ld (iy+003h),006h		;606e   ; el color
	ld (iy+002h),0c0h		;6072   ; el patron
	ld hl,(0e02eh)		;6076   ; el centro
	call azar		;6079
	and 01fh		;607c   ; 0 a 31
	add a,(hl)			;607e
	sub 010h		;607f   ; mas o menos 16 lineas
	ld (iy+000h),a		;6081   ; la linea
	inc hl			;6084
	call azar		;6085   ; 0 a 31
	and 01fh		;6088
	add a,(hl)			;608a
	sub 008h		;608b   ; mas o menos 8 columnas
	ld (iy+001h),a		;608d   ; la columna
	ret			;6090

; ----------------------------------------------------------------------
; =====  El final de la llanura: la nave despega  =====
; ----------------------------------------------------------------------
tipo_28:		; Sube y se aleja: cinco tamanos
	bit 7,(iy+005h)		;6091   ; las marcas
	jr z,empieza_28		;6095   ; empieza
	dec (iy+016h)		;6097   ; donde esta, byte bajo
	ret p			;609a   ; aun no
	ld (iy+016h),003h		;609b   ; cuatro cuadros
	ld hl,0e0c7h		;609f   ; los pasos del despegue
	inc (hl)			;60a2   ; cuantos pasos lleva
	bit 4,(iy+015h)		;60a3   ; bit 4: ya no se ve
	jp nz,acaba_despegue		;60a7
	bit 6,(iy+015h)		;60aa   ; bit 6: arriba del todo
	call z,sube_nave		;60ae   ; un punto mas arriba
	dec (iy+006h)		;60b1   ; cuadros hasta el paso
	ret p			;60b4   ; aun no
	ld (iy+006h),007h		;60b5   ; ocho pasos por dibujo
	ld a,004h		;60b9   ; cinco
	cp (iy+009h)		;60bb   ; el tamano
	jr c,se_ha_ido		;60be
	ld a,(iy+009h)		;60c0   ; el tamano
	inc (iy+009h)		;60c3   ; el tamano
	add a,a			;60c6   ; dos bytes por dibujo
	ld d,000h		;60c7
	ld e,a			;60c9
	ld hl,0613dh		;60ca   ; los cinco dibujos
	add hl,de			;60cd
	ld e,(hl)			;60ce
	inc hl			;60cf
	ld d,(hl)			;60d0
	ex de,hl			;60d1
	call pon_dibujos		;60d2   ; lo pone
	ld a,c			;60d5   ; un sprite o dos?
	or a			;60d6
	ret z			;60d7   ; dos
	ld (iy+003h),00fh		;60d8   ; el color
	ld a,0e0h		;60dc   ; las otras piezas, fuera
	ld (iy+010h),a		;60de   ; la linea del segundo sprite
	ld (iy+020h),a		;60e1   ; la linea del tercero
	set 5,(iy+015h)		;60e4   ; bit 5: ya es una sola
	ret			;60e8
empieza_28:		; Hasta donde sube
	ld (iy+009h),000h		;60e9   ; el tamano
	set 7,(iy+005h)		;60ed   ; las marcas
	ld a,(0e016h)		;60f1   ; siempre es la 1 cuando se llega aqui
	cp 001h		;60f4
	ld (iy+018h),078h		;60f6   ; los tramos que quedan
	ret z			;60fa
	ld (iy+018h),068h		;60fb   ; en otra escena subiria mas
	jp pon_tres_sprites		;60ff
sube_nave:		; Los tres sprites
	ld a,(iy+018h)		;6102   ; los tramos que quedan
	cp (iy+000h)		;6105   ; ha llegado?
	jr z,arriba_del_todo		;6108
	dec (iy+000h)		;610a   ; la linea
	bit 5,(iy+015h)		;610d   ; es ya una sola pieza?
	ret nz			;6111
	dec (iy+010h)		;6112   ; la linea del segundo sprite
	dec (iy+020h)		;6115   ; la linea del tercero
	ret			;6118
arriba_del_todo:		; Bit 6
	set 6,(iy+015h)		;6119   ; el camino
	ret			;611d
se_ha_ido:		; Fuera de la pantalla
	ld (iy+000h),0e0h		;611e   ; la linea
	set 4,(iy+015h)		;6122   ; bit 4
	jp para_objetos		;6126   ; todo quieto
acaba_despegue:		; A los 72 pasos, fin de la escena
	ld a,(0e0c7h)		;6129   ; los pasos del despegue
	ld c,a			;612c
	ld a,c			;612d   ; cuantos
	cp 048h		;612e
	ret c			;6130
	ld hl,0e00eh		;6131   ; el estado: 7 partida, 6 dos jugadores, 4 fin de escena, 3 fin de vuelta, 2 nave perdida, 1 escena montada
	set 4,(hl)		;6134   ; bit 4: fin de escena
	ld hl,00000h		;6136   ; a cero
	ld (0e0c6h),hl		;6139   ; la cuenta del despegue
	ret			;613c

; ----------------------------------------------------------------------
; DATOS dibujos_despegue: Los cinco dibujos
;   0x613d..0x6147  (10 bytes)
DATA_dibujos_despegue:
	defw 086f4h,086f9h,086fch,086ffh,08702h	; 613d

; ======================================================================
; CODIGO 0x6147..0x6206  (191 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Los caminos  =====
; ----------------------------------------------------------------------
sigue_camino:		; B sprites; cada tramo es un numero de pasos con su avance en linea y columna
	ld a,(iy+01bh)		;6147   ; pasos que le quedan
	or a			;614a
	jp z,otro_tramo		;614b   ; al tramo siguiente
	push bc			;614e
	ld d,(iy+01eh)		;614f   ; avance en columnas
	ld e,(iy+01fh)		;6152   ; su fraccion
	exx			;6155
	ld d,(iy+01ch)		;6156   ; avance en lineas
	ld e,(iy+01dh)		;6159   ; su fraccion
	pop bc			;615c   ; el avance en lineas
	push bc			;615d
	push iy		;615e
	ld h,000h		;6160
	ld l,(iy+019h)		;6162   ; la fraccion de linea
	add hl,de			;6165   ; suma los dieciseis bits
	ld (iy+019h),l		;6166   ; la fraccion de linea
	call con_signo		;6169   ; con signo
	bit 3,(iy+005h)		;616c   ; las marcas
	jr z,suma_lineas		;6170   ; bit 3: al reves; no lo pone nadie
	neg		;6172
suma_lineas:		; C, lo que avanza
	ld c,a			;6174
un_sprite_linea:		; Los dos sprites juntos
	ld a,(iy+000h)		;6175   ; la linea
	add a,c			;6178
	ld (iy+000h),a		;6179   ; la linea
	ld de,00010h		;617c
	add iy,de		;617f
	djnz un_sprite_linea		;6181
	pop iy		;6183
	exx			;6185
	pop bc			;6186
	push iy		;6187   ; y ahora la columna
	ld h,000h		;6189
	ld l,(iy+01ah)		;618b   ; la fraccion de columna
	add hl,de			;618e
	ld (iy+01ah),l		;618f   ; la fraccion de columna
	call con_signo		;6192
	ld c,a			;6195
un_sprite_columna:		; Los dos
	ld a,(iy+001h)		;6196   ; la columna
	add a,c			;6199
	ld (iy+001h),a		;619a   ; la columna
	ld de,00010h		;619d
	add iy,de		;61a0
	djnz un_sprite_columna		;61a2
	pop iy		;61a4
	dec (iy+01bh)		;61a6   ; un paso menos
	ret			;61a9
con_signo:		; El bit 7 es el signo; lo demas, el numero
	ld a,h			;61aa
	bit 7,a		;61ab   ; negativo?
	ret z			;61ad
	and 07fh		;61ae   ; sin el signo
	neg		;61b0
	ret			;61b2
otro_tramo:		; El camino se lee del ultimo tramo al primero
	ld d,(iy+017h)		;61b3   ; y byte alto
	ld e,(iy+016h)		;61b6   ; donde esta, byte bajo
	dec (iy+018h)		;61b9   ; el que toca
	ld a,(iy+018h)		;61bc   ; los tramos que quedan
	jp m,fin_de_camino		;61bf   ; no quedan
	add a,a			;61c2
	ld h,a			;61c3   ; seis bytes por tramo
	add a,a			;61c4
	add a,h			;61c5
	ld h,000h		;61c6
	ld l,a			;61c8
	add hl,de			;61c9
	ld a,(hl)			;61ca
	inc hl			;61cb
	ld (iy+009h),a		;61cc   ; el tamano del dibujo
	push iy		;61cf
	pop de			;61d1
	push hl			;61d2
	ld hl,0001bh		;61d3   ; a su sitio en la ficha
	add hl,de			;61d6
	ex de,hl			;61d7
	pop hl			;61d8
	ld bc,00005h		;61d9   ; pasos, avance en linea y avance en columna
	ldir		;61dc
	xor a			;61de
	ld (iy+019h),a		;61df   ; sin fracciones
	ld (iy+01ah),a		;61e2   ; la fraccion de columna
	ret			;61e5
fin_de_camino:		; Los dos sprites
	push iy		;61e6
	ld b,002h		;61e8
uno_fuera:		; Tipo 14
	ld (iy+004h),014h		;61ea   ; el tipo
	ld de,00010h		;61ee
	add iy,de		;61f1
	djnz uno_fuera		;61f3
	pop iy		;61f5
	ret			;61f7
libera_ficha:		; La linea 216 y ceros
	push iy		;61f8
	pop hl			;61fa
	ld (hl),0d8h		;61fb
	inc hl			;61fd
	ld b,00fh		;61fe   ; los otros quince
a_cero:		; Uno
	ld (hl),000h		;6200
	inc hl			;6202
	djnz a_cero		;6203
	ret			;6205

; ----------------------------------------------------------------------
; DATOS resto_quita_tres: Codigo que no llama nadie: pone el tipo 14 en tres
;   fichas (ld b,3 / push iy / pop hl / inc de / ld de,4 / add hl,de / ld
;   (hl),14 / ld de,10 / add hl,de / djnz)
;   0x6206..0x6218  (18 bytes)
DATA_resto_quita_tres:
	defb 006h,003h,0fdh,0e5h,0e1h,011h,004h,000h,019h,036h,014h,011h,010h,000h,019h,010h,0f8h,0c9h	; 6206  .........6........

; ----------------------------------------------------------------------
; DATOS resto_busca_tramo: Codigo que no llama nadie: busca entre que dos
;   valores de una lista esta A
;   0x6218..0x6229  (17 bytes)
DATA_resto_busca_tramo:
	defb 0c6h,008h,0d5h,00eh,000h,0beh,023h,038h,003h,0beh,038h,004h,00ch,005h,020h,0f5h,0d1h	; 6218  ......#8..8... ..

; ======================================================================
; CODIGO 0x6229..0x623e  (21 bytes)
; ======================================================================


por_tres:		; HL, DE mas tres veces C
	ld b,000h		;6229
	ld a,c			;622b
	add a,a			;622c
	add a,c			;622d   ; C, por tres
	ld c,a			;622e
	ex de,hl			;622f   ; HL, la lista
	add hl,bc			;6230
	ret			;6231
sitio_de_salida:		; Segun la escena
	ld a,(0e016h)		;6232   ; la escena, de 0 a 3
	exx			;6235
	ld hl,0623eh		;6236   ; una rutina por escena
	call salta_a		;6239
	exx			;623c
	ret			;623d

; ----------------------------------------------------------------------
; DATOS salidas_por_escena: Una por escena
;   0x623e..0x6246  (8 bytes)
DATA_salidas_por_escena:
	defw 06246h,0625bh,06246h,0629eh	; 623e  -> cerca_del_centro en_la_llanura cerca_del_centro desde_la_nodriza

; ======================================================================
; CODIGO 0x6246..0x628b  (69 bytes)
; ======================================================================


cerca_del_centro:		; Lineas 115 a 122 y columnas 88 a 91: el punto de fuga
	ld d,007h		;6246   ; 0 a 7
	ld e,073h		;6248   ; mas 115
	call azar_entre		;624a
	ld (iy+000h),a		;624d   ; la linea
	ld d,003h		;6250   ; 0 a 3
	ld e,058h		;6252   ; mas 88
	call azar_entre		;6254
	ld (iy+001h),a		;6257   ; la columna
	ret			;625a
en_la_llanura:		; Linea 120 a 123, y columna cerca de la nave
	ld d,003h		;625b   ; 0 a 3
	ld e,078h		;625d   ; mas 120
	call azar_entre		;625f
	ld (iy+000h),a		;6262   ; la linea
	ld a,(iy+004h)		;6265   ; el tipo
	ld hl,0628bh		;6268   ; obstaculo o deposito?
	ld bc,00002h		;626b
	cpir		;626e
	jr z,una_de_dieciseis		;6270
	ld a,(0e111h)		;6272   ; la columna de la nave
	sub 010h		;6275   ; dieciseis menos
	ld e,a			;6277
	ld d,01fh		;6278   ; 0 a 31
	call azar_entre		;627a
	ld (iy+001h),a		;627d   ; la columna
	ret			;6280
una_de_dieciseis:		; De la 40 a la 160
	ld hl,0628dh		;6281   ; datos: columnas sueltas
	call al_azar_de		;6284
	ld (iy+001h),c		;6287   ; la columna
	ret			;628a

; ----------------------------------------------------------------------
; DATOS tipos_sueltos: Obstaculo y deposito
;   0x628b..0x628d  (2 bytes)
DATA_tipos_sueltos:
	defb 008h,00dh	; 628b

; ----------------------------------------------------------------------
; DATOS columnas_sueltas: Mascara y dieciseis columnas
;   0x628d..0x629e  (17 bytes)
DATA_columnas_sueltas:
	defb 00fh,028h,030h,038h,040h,048h,050h,058h,060h,068h,070h,078h,080h,088h,090h,098h,0a0h	; 628d  .(08@HPX`hpx.....

; ======================================================================
; CODIGO 0x629e..0x647b  (477 bytes)
; ======================================================================


desde_la_nodriza:		; De la nave nodriza, con un poco de azar
	push iy		;629e
	pop de			;62a0
	call azar		;62a1
	ld b,a			;62a4   ; dos numeros de uno
	and 007h		;62a5   ; 0 a 7 columnas
	ld c,a			;62a7
	ld a,b			;62a8
	rrca			;62a9
	rrca			;62aa
	rrca			;62ab
	rrca			;62ac
	and 003h		;62ad   ; 0 a 3 lineas
	ld hl,(0e02eh)		;62af   ; su linea
	add a,(hl)			;62b2
	ld (de),a			;62b3
	inc hl			;62b4
	inc de			;62b5
	ld a,(hl)			;62b6
	add a,c			;62b7
	ld (de),a			;62b8
	ret			;62b9
azar_entre:		; Azar con la mascara D, mas E
	call azar		;62ba
	and d			;62bd
	add a,e			;62be
	ret			;62bf
copia_sprite:		; Cuatro bytes de HL a la ficha
	push bc			;62c0
	push de			;62c1
	push iy		;62c2
	pop de			;62c4
	ld bc,00004h		;62c5   ; linea, columna, patron y color
	ldir		;62c8
	pop de			;62ca
	pop bc			;62cb
	ret			;62cc

; ----------------------------------------------------------------------
; =====  Los dibujos de un objeto  =====
; ----------------------------------------------------------------------
pon_tamano_nave:		; El dibujo del tamano en que va
	ld h,000h		;62cd
	ld l,(iy+009h)		;62cf   ; el tamano
	add hl,de			;62d2
	ld a,(hl)			;62d3   ; lo que dura; en estas naves no lo mira nadie
	ld (iy+007h),a		;62d4   ; cuadros hasta el dibujo
	ld h,(iy+00bh)		;62d7   ; donde estan los dibujos
	ld l,(iy+00ch)		;62da   ; su byte bajo
	call puntero_de		;62dd   ; su lista
pon_dibujos:		; HL: cuantos sprites, sus patrones y si son una nave ancha
	push iy		;62e0
	ld a,(hl)			;62e2
	or a			;62e3   ; ninguno
	jr z,fin_dibujos		;62e4
	ld b,a			;62e6
	inc hl			;62e7
	ld de,00010h		;62e8   ; una ficha
un_dibujo:		; El patron en cada ficha
	ld a,(hl)			;62eb
	ld (iy+002h),a		;62ec   ; el patron
	add iy,de		;62ef
	inc hl			;62f1
	djnz un_dibujo		;62f2
	pop iy		;62f4
	push iy		;62f6
	ld a,(hl)			;62f8   ; 0, estrecha; 1, ancha
	or a			;62f9
	push af			;62fa
	push af			;62fb
	call z,junta_sprites		;62fc   ; junta los dos sprites
	pop af			;62ff
	cp 001h		;6300
	call z,separa_sprites		;6302   ; o los separa
	pop af			;6305
	ld c,a			;6306   ; C, eso mismo
fin_dibujos:		; A, a cero
	pop iy		;6307
	xor a			;6309
	ret			;630a
puntero_de:		; HL, la palabra que toca por el tamano
	ld d,000h		;630b
	ld a,(iy+009h)		;630d   ; el tamano
	add a,a			;6310   ; dos bytes
	ld e,a			;6311
	add hl,de			;6312
	ld e,(hl)			;6313
	inc hl			;6314
	ld d,(hl)			;6315
	ex de,hl			;6316
	ret			;6317
sigue_explosion:		; HL: cuadros por paso, cuantos, y parejas de patron y color
	dec (iy+007h)		;6318   ; cuadros hasta el dibujo
	ret p			;631b   ; aun no
	ld a,(hl)			;631c
	ld (iy+007h),a		;631d   ; cuadros hasta el dibujo
	inc hl			;6320
	ld a,(iy+009h)		;6321   ; el tamano
	cp (hl)			;6324   ; se acabo?
	jr nc,explosion_acabada		;6325
	inc hl			;6327
	ld a,(iy+009h)		;6328   ; el tamano
	add a,a			;632b
	ld e,a			;632c
	call dibujo_numero		;632d   ; el patron
	inc hl			;6330
	ld a,(hl)			;6331
	ld (iy+003h),a		;6332   ; el color
	inc (iy+009h)		;6335   ; el tamano
	ret			;6338
explosion_acabada:		; Los dos sprites, fuera
	ld a,014h		;6339
	ld (iy+004h),a		;633b   ; el tipo
	ld (iy+014h),a		;633e   ; el tipo del segundo
	ret			;6341
dibujo_por_rumbo:		; La lista de la ficha
	ld h,(iy+00bh)		;6342   ; donde estan los dibujos
	ld l,(iy+00ch)		;6345   ; su byte bajo
dibujo_de:		; El que diga el rumbo
	ld e,(iy+009h)		;6348   ; el tamano
dibujo_numero:		; HL mas E
	ld d,000h		;634b
	add hl,de			;634d
	ld a,(hl)			;634e
	ld (iy+002h),a		;634f   ; el patron
	ret			;6352
paso_de_bola:		; La bola crece
	dec (iy+007h)		;6353   ; cuadros hasta el dibujo
	ret nz			;6356
	ld a,(iy+008h)		;6357
	ld (iy+007h),a		;635a   ; la misma espera
dibujo_de_bola:		; Patron, cuadros por paso y color
	ld a,(iy+009h)		;635d   ; el tamano
	add a,a			;6360
	add a,(iy+009h)		;6361   ; tres bytes por tamano
	ld e,a			;6364
	call dibujo_numero		;6365
	inc hl			;6368
	ld c,(hl)			;6369
	ld (iy+006h),c		;636a   ; cuadros hasta el paso
	ld (iy+00bh),c		;636d   ; donde estan los dibujos
	inc hl			;6370
	ld a,(hl)			;6371
	ld (iy+003h),a		;6372   ; el color
	ld a,(iy+009h)		;6375   ; el tamano
	or a			;6378   ; el ultimo ya no cambia
	ret z			;6379
	dec (iy+009h)		;637a   ; el tamano
	ret			;637d
crece_objeto:		; Obstaculo o deposito: otro dibujo de la ROM a la VRAM
	dec (iy+006h)		;637e   ; cuadros hasta el paso
	ret nz			;6381   ; aun no
	di			;6382   ; sin interrupciones mientras se escribe en la VRAM
	dec (iy+00dh)		;6383   ; la profundidad
	jp z,objeto_fuera		;6386   ; era el ultimo
	push de			;6389
	ld d,000h		;638a
	ld e,(iy+00dh)		;638c   ; del 2 al 0: el dibujo 3 se salta siempre
	dec e			;638f
	add hl,de			;6390
	ld a,(hl)			;6391
	ld (iy+006h),a		;6392   ; cuadros hasta el paso
	ex de,hl			;6395
	pop de			;6396
	add hl,hl			;6397   ; dos bytes
	add hl,de			;6398
	ld e,(hl)			;6399
	inc hl			;639a
	ld d,(hl)			;639b
	ex de,hl			;639c
	jr sube_dibujo		;639d
objeto_fuera:		; Ha pasado de largo
	call libera_ficha		;639f
	ei			;63a2   ; interrupciones otra vez
	ret			;63a3
sube_dibujo:		; 32 bytes de HL al patron de la ficha
	push de			;63a4
	push hl			;63a5
	ld h,000h		;63a6
	ld l,(iy+002h)		;63a8   ; el patron
	add hl,hl			;63ab   ; ocho bytes por patron
	add hl,hl			;63ac
	add hl,hl			;63ad
	ld bc,01800h		;63ae   ; los patrones de sprite
	add hl,bc			;63b1
	ex de,hl			;63b2
	pop hl			;63b3
	ld bc,00020h		;63b4   ; un sprite de 16 x 16
	call 0e589h		;63b7   ; copia_a_vram (74bd)
	pop de			;63ba
	ei			;63bb   ; interrupciones otra vez
	ret			;63bc
separa_sprites:		; De un sprite a dos, ocho puntos a cada lado
	bit 6,(iy+005h)		;63bd   ; las marcas
	ret nz			;63c1   ; ya lo estaba
	set 6,(iy+005h)		;63c2   ; las marcas
	push iy		;63c6
	pop hl			;63c8
	ld de,00010h		;63c9
	add hl,de			;63cc
	ld a,(iy+000h)		;63cd   ; la misma linea
	ld (hl),a			;63d0
	ld a,(iy+001h)		;63d1   ; la columna
	sub 008h		;63d4   ; a la izquierda
	ld (iy+001h),a		;63d6   ; la columna
	add a,010h		;63d9   ; y a la derecha
	inc hl			;63db
	ld (hl),a			;63dc
	ld a,(iy+003h)		;63dd   ; el mismo color
	inc hl			;63e0
	inc hl			;63e1
	ld (hl),a			;63e2
	ret			;63e3
junta_sprites:		; De dos a uno
	bit 6,(iy+005h)		;63e4   ; las marcas
	ret z			;63e8   ; ya lo estaba
	res 6,(iy+005h)		;63e9   ; las marcas
	ld a,008h		;63ed   ; al centro
	add a,(iy+001h)		;63ef   ; la columna
	ld (iy+001h),a		;63f2   ; la columna
	ld (iy+010h),0d8h		;63f5   ; el segundo, fuera
	ld (iy+011h),000h		;63f9   ; la columna del segundo
	ret			;63fd

; ----------------------------------------------------------------------
; =====  La nave con las teclas  =====
; ----------------------------------------------------------------------
mueve_nave:		; Direcciones, sombra, tiros y motor
	ld iy,0e110h		;63fe   ; la ficha 0: la nave
	dec (iy+006h)		;6402   ; cuadros
	ret nz			;6405
	ld (iy+006h),001h		;6406   ; cuadros hasta el paso
	ld a,(0e008h)		;640a   ; lo apretado
	ld c,a			;640d
	bit 0,c		;640e   ; arriba
	call nz,arriba		;6410
	bit 1,c		;6413   ; abajo
	call nz,abajo		;6415
	bit 2,c		;6418   ; izquierda
	call nz,a_la_izquierda_nave		;641a
	bit 3,c		;641d   ; derecha
	call nz,a_la_derecha_nave		;641f
	ld hl,0e0e3h		;6422   ; la sombra va debajo
	ld a,(iy+011h)		;6425   ; la columna del segundo
	ld (hl),a			;6428   ; media
	ld de,00004h		;6429   ; la otra media
	add hl,de			;642c
	ld a,(iy+021h)		;642d   ; la columna del tercero
	ld (hl),a			;6430
	push bc			;6431
	call inclina_nave		;6432   ; inclinada, o flotando
	call destinos		;6435   ; a donde ira el tiro
	pop bc			;6438
	ld b,003h		;6439
	ld a,c			;643b
	and 030h		;643c   ; los dos botones
	or a			;643e
	call nz,dispara		;643f   ; dispara
	dec (iy+026h)		;6442   ; el motor cambia de color
	ret p			;6445
	ld (iy+026h),003h		;6446   ; cada tres cuadros
	ld a,001h		;644a   ; un sprite
	ld bc,0647bh		;644c   ; datos: colores motor
colores_de_nave:		; BC, su lista; A, cuantos sprites
	push iy		;644f
	push de			;6451
	push hl			;6452
	push bc			;6453
	pop hl			;6454
	ld b,a			;6455   ; B, los sprites
	call rueda_de_color		;6456   ; A, el color de este cuadro
pon_color_nave:		; Un sprite
	ld de,00010h		;6459
	ld (iy+003h),a		;645c   ; el color
	add iy,de		;645f
	djnz pon_color_nave		;6461
	pop hl			;6463   ; devuelve lo que toca
	pop de			;6464
	pop iy		;6465
	ret			;6467
color_al_azar:		; De la lista BC
	push hl			;6468
	push bc			;6469
	pop hl			;646a
	ld b,(hl)			;646b   ; la mascara
	inc hl			;646c
	call azar		;646d
	and b			;6470   ; de los que hay
	ld b,000h		;6471
	ld c,a			;6473   ; uno
	add hl,bc			;6474
	ld a,(hl)			;6475   ; el color
	ld (iy+003h),a		;6476   ; el color
	pop hl			;6479
	ret			;647a

; ----------------------------------------------------------------------
; DATOS colores_motor: Ultimo indice y tres colores
;   0x647b..0x647f  (4 bytes)
DATA_colores_motor:
	defb 002h,00fh,00ah,009h	; 647b

; ----------------------------------------------------------------------
; DATOS colores_con_potencia: Mientras dura
;   0x647f..0x6483  (4 bytes)
DATA_colores_con_potencia:
	defb 002h,00fh,005h,008h	; 647f

; ----------------------------------------------------------------------
; DATOS colores_se_acaba: Los dos ultimos segundos
;   0x6483..0x6486  (3 bytes)
DATA_colores_se_acaba:
	defb 001h,00fh,007h	; 6483

; ======================================================================
; CODIGO 0x6486..0x67b5  (815 bytes)
; ======================================================================


arriba:		; Hasta la linea 136; 72 con la nave nodriza
	ld a,(iy+000h)		;6486   ; la linea
	cp (iy+00dh)		;6489   ; lo mas alto
	ret c			;648c   ; ya esta
	dec (iy+000h)		;648d   ; la linea
	dec (iy+010h)		;6490   ; la linea del segundo sprite
	dec (iy+020h)		;6493   ; la linea del tercero
	ret			;6496
abajo:		; Hasta la 160
	ld a,(iy+000h)		;6497   ; la linea
	cp 0a0h		;649a   ; lo mas bajo
	ret nc			;649c   ; ya esta
	inc (iy+000h)		;649d   ; la linea
	inc (iy+010h)		;64a0   ; la linea del segundo sprite
	inc (iy+020h)		;64a3   ; la linea del tercero
	ret			;64a6
a_la_derecha_nave:		; Hasta la 144
	ld a,(iy+011h)		;64a7   ; la columna del segundo
	cp 090h		;64aa   ; lo mas a la derecha
	ret nc			;64ac   ; ya esta
	inc (iy+001h)		;64ad   ; la columna
	inc (iy+011h)		;64b0   ; la columna del segundo
	inc (iy+021h)		;64b3   ; la columna del tercero
	ret			;64b6
a_la_izquierda_nave:		; Hasta la 15
	ld a,(iy+011h)		;64b7   ; la columna del segundo
	cp 00fh		;64ba   ; lo mas a la izquierda
	ret c			;64bc   ; ya esta
	dec (iy+001h)		;64bd   ; la columna
	dec (iy+011h)		;64c0   ; la columna del segundo
	dec (iy+021h)		;64c3   ; la columna del tercero
	ret			;64c6
inclina_nave:		; Tres dibujos: recta, a la izquierda y a la derecha
	ld a,c			;64c7
	and 00fh		;64c8   ; las cuatro direcciones
	jr z,flota		;64ca   ; ninguna: flota
	rrca			;64cc
	rrca			;64cd
	rrca			;64ce
	jr c,nave_a_la_derecha		;64cf   ; bit 3: derecha
	rrca			;64d1
	jr c,nave_a_la_izquierda		;64d2   ; bit 2: izquierda
nave_recta:		; Los tres sprites
	ld hl,086e5h		;64d4   ; datos: nave recta
	jp pon_dibujos		;64d7
nave_a_la_izquierda:		; Los tres
	ld hl,086efh		;64da   ; datos: nave izquierda
	jp pon_dibujos		;64dd
nave_a_la_derecha:		; Los tres
	ld hl,086eah		;64e0   ; datos: nave derecha
	jp pon_dibujos		;64e3
flota:		; Sube y baja un punto
	call nave_recta		;64e6
	ld hl,0e110h		;64e9   ; la ficha 0: la nave
	ld b,003h		;64ec   ; tres sprites
	bit 3,(iy+005h)		;64ee   ; las marcas
	jr z,sube_nave_1		;64f2   ; le toca subir
	res 3,(iy+005h)		;64f4   ; baja
baja_uno:		; Un punto
	inc (hl)			;64f8
	ld a,l			;64f9   ; la ficha siguiente
	add a,010h		;64fa
	ld l,a			;64fc
	djnz baja_uno		;64fd
	ret			;64ff
sube_nave_1:		; Le toca subir
	set 3,(iy+005h)		;6500   ; las marcas
sube_uno:		; Un punto
	dec (hl)			;6504
	ld a,l			;6505   ; la ficha siguiente
	add a,010h		;6506
	ld l,a			;6508
	djnz sube_uno		;6509
	ret			;650b

; ----------------------------------------------------------------------
; =====  La potencia y la nave en el espacio  =====
; ----------------------------------------------------------------------
colores_potencia_nave:		; Diez segundos sin que nada la destruya
	bit 1,(iy+005h)		;650c   ; bit 1: con potencia
	ret z			;6510
	ld a,001h		;6511
	bit 2,(iy+005h)		;6513   ; las marcas
	jr nz,se_acaba		;6517   ; bit 2: se acaba
	ld bc,0647fh		;6519   ; mientras dura
	jr pon_colores		;651c
se_acaba:		; Otros colores
	ld bc,06483h		;651e   ; datos: colores se acaba
pon_colores:		; Un sprite
	call colores_de_nave		;6521
	dec (iy+02eh)		;6524   ; los cuadros de la potencia
	ret nz			;6527
	ld (iy+02eh),03ch		;6528   ; sesenta cuadros
	dec (iy+02fh)		;652c   ; los segundos de la potencia
	ld a,(iy+02fh)		;652f   ; los segundos
	jr z,sin_potencia		;6532
	cp 002h		;6534   ; quedan dos?
	ret nz			;6536
	set 2,(iy+005h)		;6537   ; las marcas
	ret			;653b
sin_potencia:		; Vuelve a ser blanca
	res 2,(iy+005h)		;653c   ; las marcas
	res 1,(iy+005h)		;6540   ; las marcas
	ld hl,0e0eah		;6544   ; el rotulo de POWER UP: 7 en marcha, 6 se acaba, 0 puesto
	set 6,(hl)		;6547   ; el rotulo, a quitarse
	ld b,003h		;6549   ; tres fichas
	ld a,00fh		;654b   ; blanco
	push iy		;654d
	push de			;654f
	push hl			;6550
	jp pon_color_nave		;6551
nave_en_espacio:		; Gira, empuja y dispara
	ld a,(0e008h)		;6554   ; lo apretado: 1 arriba, 2 abajo, 4 izquierda, 8 derecha, 10 boton 1, 20 boton 2
	ld c,a			;6557
	dec (iy+006h)		;6558   ; cuadros hasta el paso
	jr nz,dispara_en_espacio		;655b   ; cada cinco cuadros
	ld (iy+006h),005h		;655d   ; cuadros hasta el paso
	bit 2,c		;6561   ; izquierda
	call nz,gira_izquierda		;6563
	bit 3,c		;6566   ; derecha
	call nz,gira_derecha		;6568
dispara_en_espacio:		; Boton 2 o barra; el otro, el motor
	ld b,004h		;656b   ; tipo 4
	bit 5,c		;656d   ; boton 2
	call nz,dispara		;656f
	bit 4,c		;6572   ; boton 1
	ld (iy+014h),014h		;6574   ; sin llama
	ret z			;6578
	ld (iy+014h),01ah		;6579   ; con llama
	ret			;657d
gira_derecha:		; Dieciseis rumbos
	inc (iy+009h)		;657e   ; el rumbo
	ld a,(iy+009h)		;6581   ; el rumbo
	cp 010h		;6584
	jr nz,dibujo_de_nave		;6586
	ld (iy+009h),000h		;6588   ; el rumbo
	jr dibujo_de_nave		;658c
gira_izquierda:		; Al reves
	dec (iy+009h)		;658e   ; el rumbo
	jp p,dibujo_de_nave		;6591
	ld (iy+009h),00fh		;6594   ; el rumbo
dibujo_de_nave:		; Uno por rumbo
	ld hl,08705h		;6598   ; datos: nave 16
	jp dibujo_de		;659b

; ----------------------------------------------------------------------
; =====  Disparar  =====
; ----------------------------------------------------------------------
dispara:		; B, 3 o 4: dos tiros como mucho y dieciseis cuadros entre uno y otro
	ld hl,0e093h		;659e   ; la ficha del camino del primero
	ld ix,0e140h		;65a1   ; la del primero
	ld a,(ix+004h)		;65a5   ; el tipo de IX
	or a			;65a8   ; libre?
	jr z,ficha_libre		;65a9
	ld de,00008h		;65ab   ; la del segundo
	add hl,de			;65ae
	ld de,00010h		;65af
	add ix,de		;65b2
	ld a,(ix+004h)		;65b4   ; el tipo de IX
	or a			;65b7   ; los dos en el aire
	ret nz			;65b8
ficha_libre:		; DE, la del camino
	ex de,hl			;65b9
	ld hl,0e0a3h		;65ba   ; cuadros desde el ultimo
	ld a,(hl)			;65bd
	or a			;65be   ; cero: se puede
	jr nz,casi_libre		;65bf
	ld (hl),010h		;65c1   ; dieciseis
	jr pon_tiro		;65c3
casi_libre:		; Con uno tambien vale
	cp 001h		;65c5
	ret nz			;65c7
pon_tiro:		; El tipo, y su camino
	ld (ix+004h),b		;65c8   ; el tipo de IX
	ld (ix+00eh),d		;65cb   ; la ficha del camino de IX
	ld (ix+00fh),e		;65ce   ; su byte bajo de IX
	ld a,082h		;65d1   ; el sonido del tiro
	ld (0eac0h),a		;65d3   ; el sonido pedido
	ret			;65d6
espera_de_tiro:		; En la interrupcion, un cuadro menos
	ld hl,0e0a3h		;65d7   ; la espera entre tiros
	ld a,(hl)			;65da
	or a			;65db
	ret z			;65dc
	dec (hl)			;65dd
	ret			;65de
apunta_tiro:		; Cuanto avanza y cuanto tarda
	ld h,(iy+00eh)		;65df   ; la ficha del camino
	ld l,(iy+00fh)		;65e2   ; por que color va
	push hl			;65e5
	pop ix		;65e6
	call desde_la_nave		;65e8
	xor a			;65eb
	jp tiempo_del_tiro		;65ec

; ----------------------------------------------------------------------
; =====  Los tiros, andando  =====
; ----------------------------------------------------------------------
tiro_anda:		; Se hace pequeno y avanza
	call lee_ficha		;65ef
	call tiro_se_aleja		;65f2
avanza_si_toca:		; Cada tantos cuadros
	dec (ix+004h)		;65f5   ; cuadros hasta el paso
	ret nz			;65f8   ; aun no
	ld a,(ix+005h)		;65f9   ; cuadros por paso
	ld (ix+004h),a		;65fc   ; cuadros hasta el paso
avanza:		; Linea y columna, con sus fracciones
	ld h,(iy+000h)		;65ff   ; linea
	ld l,(iy+007h)		;6602   ; la fraccion de linea
	ld d,(iy+009h)		;6605   ; lo que avanza
	ld e,(iy+00ah)		;6608   ; su fraccion
	add hl,de			;660b
	ld (iy+000h),h		;660c   ; la linea
	ld (iy+007h),l		;660f   ; la fraccion de linea
	ld h,(iy+001h)		;6612   ; columna
	ld l,(iy+008h)		;6615   ; la fraccion de columna
	ld d,(iy+00bh)		;6618   ; lo que avanza
	ld e,(iy+00ch)		;661b   ; su fraccion
	add hl,de			;661e
	ld (iy+001h),h		;661f   ; la columna
	ld (iy+008h),l		;6622   ; la fraccion de columna
	ret			;6625

; ----------------------------------------------------------------------
; =====  De un punto a otro en linea recta  =====
; ----------------------------------------------------------------------
desde_la_nave:		; Sale de donde este la nave
	ld a,(0e110h)		;6626   ; la ficha 0: la nave
	ld (iy+000h),a		;6629   ; la linea
	ld a,(0e111h)		;662c   ; la columna de la nave
	ld (iy+001h),a		;662f   ; la columna
pendiente:		; La direccion larga avanza de dos en dos puntos; la otra, en proporcion
	ld c,000h		;6632   ; las marcas
	ld a,(ix+000h)		;6634   ; lineas que faltan
	sub (iy+000h)		;6637   ; la linea
	jr nz,signo_de_lineas		;663a   ; ninguna
	inc a			;663c
	set 7,c		;663d   ; bit 7: sin lineas
signo_de_lineas:		; Bit 0: hacia arriba
	jr nc,y_columnas		;663f
	set 0,c		;6641
	neg		;6643
y_columnas:		; Lo mismo
	ld l,a			;6645   ; lineas que faltan
	ld a,(ix+001h)		;6646   ; columnas
	sub (iy+001h)		;6649   ; la columna
	jr nz,signo_de_columnas		;664c   ; ninguna
	inc a			;664e
	set 6,c		;664f   ; bit 6: sin columnas
signo_de_columnas:		; Bit 1: hacia la izquierda
	jr nc,cual_es_larga		;6651
	set 1,c		;6653
	neg		;6655
cual_es_larga:		; H, la corta; L, la larga
	ld h,a			;6657
	ld a,l			;6658   ; cual es mayor?
	cp h			;6659
	jr nc,divide_pendiente		;665a
	set 2,c		;665c   ; bit 2: las columnas
	ld l,h			;665e
	ld h,a			;665f
divide_pendiente:		; 256 por la corta entre la larga
	ld e,l			;6660
	ld l,000h		;6661
	call divide		;6663
	ld h,000h		;6666
	ld a,l			;6668
	or a			;6669   ; cero?
	jr nz,avances		;666a
	set 5,c		;666c   ; bit 5: son iguales
avances:		; HL, el corto; DE, el largo
	add hl,hl			;666e   ; al doble
	ld de,00200h		;666f   ; dos puntos por paso
	res 0,(iy+005h)		;6672   ; las marcas
	bit 5,c		;6676
	jr z,reparte_avances		;6678
	ld a,c			;667a   ; y no hay ninguna a cero?
	and 0c0h		;667b
	or a			;667d
	jr nz,reparte_avances		;667e
	ld hl,00200h		;6680   ; en diagonal, dos y dos
reparte_avances:		; Lineas o columnas
	bit 2,c		;6683
	jr z,signo_corto		;6685
	ex de,hl			;6687   ; al reves
	set 0,(iy+005h)		;6688   ; las marcas
signo_corto:		; Hacia arriba, negativo
	bit 0,c		;668c
	jr z,signo_largo		;668e
	ld a,e			;6690   ; cambia el signo
	cpl			;6691
	ld e,a			;6692
	ld a,d			;6693
	cpl			;6694
	ld d,a			;6695
	inc de			;6696   ; en complemento a dos
signo_largo:		; Hacia la izquierda, negativo
	bit 1,c		;6697
	jr z,sin_lineas		;6699
	ld a,l			;669b   ; cambia el signo
	cpl			;669c
	ld l,a			;669d
	ld a,h			;669e
	cpl			;669f
	ld h,a			;66a0
	inc hl			;66a1
sin_lineas:		; Avance cero
	bit 7,c		;66a2
	jr z,guarda_lineas		;66a4
	ld de,00000h		;66a6
guarda_lineas:		; En la ficha
	ld (iy+009h),d		;66a9   ; avance en lineas
	ld (iy+00ah),e		;66ac   ; su fraccion
	bit 6,c		;66af
	jr z,guarda_columnas		;66b1
	ld hl,00000h		;66b3
guarda_columnas:		; En la ficha
	ld (iy+00bh),h		;66b6   ; avance en columnas
	ld (iy+00ch),l		;66b9   ; su fraccion
	ret			;66bc
divide:		; L = 256 x H / E, redondeando
	ld b,008h		;66bd   ; ocho bits
	xor a			;66bf
bit_de_division:		; Uno
	adc hl,hl		;66c0
	ld a,h			;66c2
	jp c,cabe_en_el_resto		;66c3
	cp e			;66c6
	jp c,al_cociente		;66c7
cabe_en_el_resto:		; Se resta
	sub e			;66ca
	ld h,a			;66cb
	xor a			;66cc
al_cociente:		; El bit
	ccf			;66cd
	djnz bit_de_division		;66ce
	rl l		;66d0
	sla h		;66d2   ; el resto, al doble
	ld a,h			;66d4
	sub e			;66d5
	ret c			;66d6   ; no llega a la mitad
	inc l			;66d7   ; redondea
	ret			;66d8

; ----------------------------------------------------------------------
; =====  Que tarden lo mismo desde cualquier sitio  =====
; ----------------------------------------------------------------------
tiempo_del_tiro:		; Cuantos pasos hay, y con eso cada cuanto anda
	call cuenta_pasos		;66d9
	ld hl,087c3h		;66dc   ; la tabla del tiro
busca_tiempo:		; HL, una tabla de parejas
	ld a,(ix+002h)		;66df   ; cuantos pasos hay
	add a,a			;66e2   ; dos por paso
	ld c,a			;66e3
	ld b,000h		;66e4
	add hl,bc			;66e6
	ld a,(hl)			;66e7   ; cuadros entre paso y paso
	ld (ix+005h),a		;66e8   ; cuadros por paso
	ld (ix+004h),a		;66eb   ; cuadros hasta el paso
	inc hl			;66ee
	ld a,(hl)			;66ef   ; y entre dibujo y dibujo
	ld (ix+006h),a		;66f0   ; cuadros por dibujo
	ld (iy+006h),a		;66f3   ; cuadros hasta el paso
	ret			;66f6
cuenta_pasos:		; Los que hay hasta el destino
	ld (ix+002h),0ffh		;66f7   ; empieza en -1
	bit 0,(iy+005h)		;66fb   ; las marcas
	jr z,por_lineas		;66ff   ; por la direccion larga
	ld h,(iy+001h)		;6701   ; la columna
	ld l,(iy+008h)		;6704   ; la fraccion de columna
	ld d,(iy+00bh)		;6707   ; avance en columnas
	ld e,(iy+00ch)		;670a   ; su fraccion
	ld b,(ix+001h)		;670d   ; columna de destino
	jr un_margen		;6710
por_lineas:		; La larga son las lineas
	ld h,(iy+000h)		;6712   ; la linea
	ld l,(iy+007h)		;6715   ; la fraccion de linea
	ld d,(iy+009h)		;6718   ; avance en lineas
	ld e,(iy+00ah)		;671b   ; su fraccion
	ld b,(ix+000h)		;671e   ; linea de destino
un_margen:		; Dos puntos de margen
	ld c,b			;6721
	dec b			;6722
	inc c			;6723
	dec b			;6724
	inc c			;6725
cuenta_un_paso:		; Hasta llegar
	inc (ix+002h)		;6726   ; cuantos pasos hay
	add hl,de			;6729
	ld a,h			;672a
	cp b			;672b
	jr c,cuenta_un_paso		;672c   ; aun no
	cp c			;672e
	jr nc,cuenta_un_paso		;672f   ; tampoco
	ret			;6731
tiro_se_aleja:		; Cinco dibujos
	bit 6,(iy+005h)		;6732   ; las marcas
	call z,empieza_grande		;6736
	dec (iy+006h)		;6739   ; cuadros hasta el paso
	ret nz			;673c   ; aun no
	ld a,(ix+006h)		;673d   ; cuadros por dibujo
	ld (iy+006h),a		;6740   ; cuadros hasta el paso
	ld a,(iy+00dh)		;6743   ; la profundidad
	ld d,000h		;6746
	ld e,a			;6748
	ld hl,087bdh		;6749   ; del mas pequeno al mas grande
	add hl,de			;674c
	ld a,(hl)			;674d
	ld (iy+002h),a		;674e   ; el patron
	dec (iy+00dh)		;6751   ; la profundidad
	ret p			;6754   ; quedan
	jp libera_ficha		;6755   ; se acabo
empieza_grande:		; La profundidad 4, junto a la nave
	ld (iy+00dh),004h		;6758   ; la profundidad
	set 6,(iy+005h)		;675c   ; las marcas
	ret			;6760

; ----------------------------------------------------------------------
; =====  El tiro del espacio  =====
; ----------------------------------------------------------------------
tiro_del_espacio:		; Cuatro puntos por cuadro, hasta salirse
	call avanza		;6761   ; dos pasos
	call avanza		;6764
	ld a,(iy+000h)		;6767   ; por arriba?
	cp 001h		;676a
	jp c,libera_ficha		;676c
	cp 0c0h		;676f   ; por abajo?
	jp nc,libera_ficha		;6771
	ld a,(iy+001h)		;6774   ; la columna
	cp 0ffh		;6777   ; por la izquierda?
	jp nc,libera_ficha		;6779
	cp 0b8h		;677c   ; por la derecha?
	ret c			;677e
	jp libera_ficha		;677f

; ----------------------------------------------------------------------
; =====  A donde van los tiros  =====
; ----------------------------------------------------------------------
destinos:		; Las fichas de los dos tiros
	ld ix,0e093h		;6782   ; el camino del primer tiro
	call un_destino		;6786
	ld de,00008h		;6789   ; ocho bytes mas alla
	add ix,de		;678c
un_destino:		; Segun la escena
	ld a,(0e016h)		;678e   ; la escena, de 0 a 3
	ld hl,067b5h		;6791   ; datos: destinos por escena
	call salta_a		;6794
	ld (iy+00dh),a		;6797   ; y hasta donde puede subir la nave
	ld (ix+000h),d		;679a   ; linea de destino
	ld (ix+001h),e		;679d   ; columna de destino
	ret			;67a0
destino_centro:		; Escenas 0 y 2: linea 120, columna 88
	ld de,07858h		;67a1   ; linea 120, columna 88
	ld a,088h		;67a4   ; la nave, hasta la linea 136
	ret			;67a6
destino_recto:		; Escena 1: linea 120, en la columna de la nave
	ld d,078h		;67a7   ; linea 120
	ld a,088h		;67a9   ; hasta la 136
	jr columna_de_nave		;67ab
destino_nodriza:		; Escena 3: linea 104, en la columna de la nave
	ld d,068h		;67ad   ; linea 104
	ld a,048h		;67af   ; hasta la 72
columna_de_nave:		; La suya
	ld e,(iy+001h)		;67b1   ; la columna
	ret			;67b4

; ----------------------------------------------------------------------
; DATOS destinos_por_escena: Una rutina por escena
;   0x67b5..0x67bd  (8 bytes)
DATA_destinos_por_escena:
	defw 067a1h,067a7h,067a1h,067adh	; 67b5  -> destino_centro destino_recto destino_centro destino_nodriza

; ======================================================================
; CODIGO 0x67bd..0x67ed  (48 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Una nave enemiga da un paso  =====
; ----------------------------------------------------------------------
paso_de_enemigo:		; Uno o dos sprites, y si se sale, fuera
	ld b,001h		;67bd   ; un sprite
	bit 6,(iy+005h)		;67bf   ; ancha?
	jr z,paso_y_bordes		;67c3
	inc b			;67c5   ; dos
paso_y_bordes:		; Por el camino
	push hl			;67c6
	call sigue_camino		;67c7
	push iy		;67ca
	pop hl			;67cc
	ld a,(hl)			;67cd
	cp 010h		;67ce   ; por arriba
	jr c,enemigo_fuera		;67d0
	inc hl			;67d2
	ld a,(hl)			;67d3
	cp 00ch		;67d4   ; por la izquierda
	jr c,enemigo_fuera		;67d6
	cp 0a8h		;67d8   ; por la derecha
	jr nc,enemigo_fuera		;67da
	pop hl			;67dc
	ld de,067edh		;67dd   ; el dibujo de este tamano
	jp pon_tamano_nave		;67e0
enemigo_fuera:		; Los dos sprites
	pop hl			;67e3
	ld a,014h		;67e4
	ld (iy+004h),a		;67e6   ; el tipo
	ld (iy+014h),a		;67e9   ; el tipo del segundo
	ret			;67ec

; ----------------------------------------------------------------------
; DATOS tiempos_enemigo: Una duracion por tamano que en estas naves no mira
;   nadie
;   0x67ed..0x67f3  (6 bytes)
DATA_tiempos_enemigo:
	defb 00fh,00eh,00ch,008h,006h,004h	; 67ed

; ======================================================================
; CODIGO 0x67f3..0x6918  (293 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Las bolas rojas  =====
; ----------------------------------------------------------------------
bola_anda:		; Uno de dieciseis rumbos
	ld hl,08d8bh		;67f3   ; sus cinco dibujos
	call paso_de_bola		;67f6   ; crece
	dec (iy+006h)		;67f9   ; cuadros
	ret p			;67fc
	ld a,(iy+00bh)		;67fd   ; donde estan los dibujos
	ld (iy+006h),a		;6800   ; cuadros hasta el paso
	ld e,(iy+00ch)		;6803   ; su byte bajo
	ld d,000h		;6806   ; dos bytes por rumbo
	rlc e		;6808
	ld hl,08d63h		;680a   ; cuanto avanza
	add hl,de			;680d
	push hl			;680e
	ld h,(hl)			;680f
	call con_signo		;6810   ; lineas
	add a,(iy+000h)		;6813   ; la linea
	pop hl			;6816
	cp 008h		;6817   ; por arriba?
	jr c,bola_fuera		;6819
	cp 0c8h		;681b   ; por abajo?
	jr nc,bola_fuera		;681d
	ld (iy+000h),a		;681f   ; la linea
	inc hl			;6822
	ld h,(hl)			;6823   ; columnas
	call con_signo		;6824
	add a,(iy+001h)		;6827   ; la columna
	or a			;682a
	jr c,bola_fuera		;682b   ; por la izquierda? (or a quita el acarreo: nunca salta)
	cp 0b8h		;682d   ; por la derecha?
	jr nc,bola_fuera		;682f
	ld (iy+001h),a		;6831   ; la columna
	ret			;6834
bola_fuera:		; Tipo 14
	ld (iy+004h),014h		;6835   ; el tipo
	ret			;6839
bola_nueva:		; Un rumbo al azar
	call azar		;683a
	and 00fh		;683d   ; 0 a 15
	ld (iy+00ch),a		;683f   ; su byte bajo
	call sitio_de_bola		;6842   ; donde sale
	call azar		;6845
	and 007h		;6848   ; 0 a 7
	ld c,a			;684a
	ld b,000h		;684b
	ld hl,08d83h		;684d   ; ocho esperas
L_6850:
	add hl,bc			;6850
	ld a,(hl)			;6851
	ld (iy+007h),a		;6852   ; cuadros hasta el dibujo
	ld (iy+008h),a		;6855
	ld hl,08d8bh		;6858   ; datos: tamanos bola
	jp dibujo_de_bola		;685b
sitio_de_bola:		; Alrededor de la nave nodriza, o del centro si aun no ha llegado
	ex af,af'			;685e
	ld hl,(0e02eh)		;685f   ; donde esta la ficha de la nave nodriza
	ld de,00004h		;6862
	add hl,de			;6865
	ld a,(hl)			;6866   ; esta?
	or a			;6867
	jr nz,bola_de_nodriza		;6868
	ld (iy+009h),004h		;686a   ; tamano 4
	ld hl,08d23h		;686e   ; un cuadrado de 16 x 16
	ld bc,l6850h		;6871   ; linea 104, columna 80
	jr pon_sitio		;6874
bola_de_nodriza:		; Un marco mas grande
	ld hl,08d43h		;6876   ; datos: marco 2
	ld (iy+009h),003h		;6879   ; tamano 3
	ld bc,(0e02eh)		;687d   ; su centro
	ld a,(bc)			;6881
	ld d,a			;6882
	inc bc			;6883
	ld a,(bc)			;6884
	ld c,a			;6885
	ld b,d			;6886
pon_sitio:		; El que toca por el rumbo
	ex af,af'			;6887
	add a,a			;6888   ; dos bytes
	ld d,000h		;6889   ; el rumbo
	ld e,a			;688b
	add hl,de			;688c
	push iy		;688d   ; la ficha, en DE
	pop de			;688f
	ld a,(hl)			;6890   ; mas menos lo que diga el marco
	add a,b			;6891
	ld (de),a			;6892
	inc de			;6893
	inc hl			;6894
	ld a,(hl)			;6895
	add a,c			;6896   ; y la columna
	ld (de),a			;6897
	ret			;6898

; ----------------------------------------------------------------------
; =====  El deposito que viene de lejos, y el obstaculo  =====
; ----------------------------------------------------------------------
deposito_lejos:		; Como el obstaculo, con sus dibujos
	bit 7,(iy+005h)		;6899   ; las marcas
	jr z,deposito_lejos_nuevo		;689d   ; nuevo
	ld hl,05ca4h		;689f   ; lo que dura cada tamano
	ld de,0697eh		;68a2   ; los cinco dibujos
	ld bc,05d92h		;68a5   ; sus colores
	jp color_y_paso		;68a8
deposito_lejos_nuevo:		; El mas pequeno
	ld bc,0aa9ah		;68ab   ; su dibujo
	ld de,0e0d2h		;68ae   ; la ficha de su camino
	ld (iy+002h),06ch		;68b1   ; el patron
	ld (iy+003h),009h		;68b5   ; el color
	call monta_objeto		;68b9
	jp tiempo_del_objeto		;68bc   ; cuanto tarda
color_y_paso:		; Un color al azar
	call color_al_azar		;68bf
	ld c,003h		;68c2   ; cada cuatro cuadros
objeto_anda:		; Crece y avanza
	call lee_ficha		;68c4
	dec (ix+009h)		;68c7   ; la espera del objeto
	ret p			;68ca   ; aun no
	ld (ix+009h),c		;68cb   ; la espera del objeto
	ld a,(iy+002h)		;68ce   ; el patron
	or a			;68d1
	jp z,libera_ficha		;68d2   ; sin dibujo: fuera
	call crece_objeto		;68d5   ; otro tamano, si toca
	jp avanza_si_toca		;68d8   ; y un paso
monta_objeto:		; BC, el dibujo; DE, la ficha del camino
	set 7,(iy+005h)		;68db   ; preparado
	ld (iy+00dh),004h		;68df   ; cuatro tamanos por delante
	push de			;68e3
	pop ix		;68e4
	ld (ix+009h),001h		;68e6   ; que empiece ya
	ld (iy+00eh),d		;68ea   ; la ficha del camino
	ld (iy+00fh),e		;68ed   ; por que color va
	call sitio_de_salida		;68f0   ; donde aparece
	di			;68f3   ; sin interrupciones mientras se escribe en la VRAM
	push bc			;68f4
	pop hl			;68f5
	call sube_dibujo		;68f6   ; el dibujo, a la VRAM
	ei			;68f9   ; interrupciones otra vez
	ld a,(0e016h)		;68fa   ; la escena, de 0 a 3
	ld hl,06918h		;68fd   ; a donde va, segun la escena
	call salta_a		;6900
	call al_azar_de		;6903   ; la linea
	ld (ix+000h),c		;6906   ; linea de destino
	ex de,hl			;6909
	ld a,h			;690a
	or a			;690b   ; sin columna?
	jp z,pendiente		;690c   ; ya la ha puesto la rutina
	call al_azar_de		;690f   ; la columna
	ld (ix+001h),c		;6912   ; columna de destino
	jp pendiente		;6915

; ----------------------------------------------------------------------
; DATOS destinos_objeto: Una rutina por escena
;   0x6918..0x6920  (8 bytes)
DATA_destinos_objeto:
	defw 06920h,06939h,06939h,06946h	; 6918  -> destino_trinchera destino_llanura destino_llanura destino_de_nodriza

; ======================================================================
; CODIGO 0x6920..0x694d  (45 bytes)
; ======================================================================


destino_trinchera:		; Por el lado que deje libre el muro
	ld hl,06956h		;6920   ; las lineas
	ld a,(0e0bch)		;6923   ; el muro que viene: los mismos bits, y el 1 cuando esta encima
	bit 0,a		;6926   ; hay muro?
	jr z,sin_muro		;6928
	bit 2,a		;692a   ; el izquierdo?
	jr nz,por_la_derecha		;692c
	ld de,06964h		;692e   ; a la izquierda
	ret			;6931
por_la_derecha:		; A la derecha
	ld de,06969h		;6932   ; datos: columnas derecha
	ret			;6935
sin_muro:		; Cualquiera
	ld de,0695bh		;6936   ; datos: columnas todas
destino_llanura:		; Recto hacia abajo
	ld hl,06956h		;6939   ; las lineas
	ld de,00000h		;693c   ; sin columna: la suya
	ld c,(iy+001h)		;693f   ; la columna
	ld (ix+001h),c		;6942   ; columna de destino
	ret			;6945
destino_de_nodriza:		; Escena 3
	ld hl,0694dh		;6946   ; las lineas
	ld de,06964h		;6949   ; las columnas
	ret			;694c

; ----------------------------------------------------------------------
; DATOS lineas_escena_3: Mascara y ocho lineas
;   0x694d..0x6956  (9 bytes)
DATA_lineas_escena_3:
	defb 007h,040h,050h,060h,070h,070h,080h,090h,0a0h	; 694d  .@P`pp...

; ----------------------------------------------------------------------
; DATOS lineas_abajo: Mascara y cuatro lineas
;   0x6956..0x695b  (5 bytes)
DATA_lineas_abajo:
	defb 003h,090h,098h,0a0h,0a8h	; 6956

; ----------------------------------------------------------------------
; DATOS columnas_todas: Mascara y ocho columnas
;   0x695b..0x6964  (9 bytes)
DATA_columnas_todas:
	defb 007h,020h,030h,040h,050h,070h,080h,090h,0a0h	; 695b  . 0@Pp...

; ----------------------------------------------------------------------
; DATOS columnas_izquierda: Mascara y cuatro
;   0x6964..0x6969  (5 bytes)
DATA_columnas_izquierda:
	defb 003h,020h,030h,040h,050h	; 6964

; ----------------------------------------------------------------------
; DATOS columnas_derecha: Mascara y cuatro
;   0x6969..0x696e  (5 bytes)
DATA_columnas_derecha:
	defb 003h,070h,080h,090h,0a0h	; 6969

; ======================================================================
; CODIGO 0x696e..0x697e  (16 bytes)
; ======================================================================


tiempo_del_objeto:		; Con otra tabla
	call cuenta_pasos		;696e
	ld hl,08813h		;6971   ; la del deposito y el obstaculo
	call busca_tiempo		;6974
	ld a,(ix+006h)		;6977   ; cuadros por dibujo
	ld (iy+006h),a		;697a   ; cuadros hasta el paso
	ret			;697d

; ----------------------------------------------------------------------
; DATOS dibujos_deposito: Cinco dibujos, del ultimo al primero; el cuarto no
;   se pinta nunca
;   0x697e..0x6988  (10 bytes)
DATA_dibujos_deposito:
	defw 0ab1ah,0aafah,0aadah,0aabah,0aa9ah	; 697e

; ----------------------------------------------------------------------
; DATOS dibujos_obstaculo: Cinco dibujos, del ultimo al primero; el cuarto no
;   se pinta nunca
;   0x6988..0x6992  (10 bytes)
DATA_dibujos_obstaculo:
	defw 0a85ah,0a83ah,0a81ah,0a7fah,0a7dah	; 6988

; ======================================================================
; CODIGO 0x6992..0x69bf  (45 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Los choques  =====
; ----------------------------------------------------------------------
mira_choques:		; La rutina de choque de cada ficha
	ld a,(0e07eh)		;6992   ; los objetos: 1, se mueven; 0, salen enemigos
	bit 1,a		;6995   ; los objetos se mueven?
	ret z			;6997
	ld b,019h		;6998   ; veinticinco
	ld iy,0e110h		;699a   ; la primera
choque_de_uno:		; Solo los que ya estan preparados
	push bc			;699e
	push iy		;699f
	bit 7,(iy+005h)		;69a1   ; preparada?
	jr z,siguiente_choque		;69a5
	ld a,(iy+004h)		;69a7   ; el tipo
	or a			;69aa   ; su rutina
	call nz,choque_por_tipo		;69ab
siguiente_choque:		; Dieciseis bytes mas alla
	pop iy		;69ae
	ld de,00010h		;69b0
	add iy,de		;69b3   ; dieciseis bytes por ficha
	pop bc			;69b5
	djnz choque_de_uno		;69b6
	ret			;69b8
choque_por_tipo:		; La tabla
	ld hl,069bdh		;69b9
	jp salta_a		;69bc

; ----------------------------------------------------------------------
; DATOS choques: La rutina de choque de cada tipo, del 1 al 1C
;   0x69bf..0x69f7  (56 bytes)
DATA_choques:
	defw 069f7h,06a9ch,06ae9h,06b42h	; 69bf  -> choque_nave choque_nave_espacio choque_tiro nada_1
	defw 06b43h,06b43h,06b43h,06b9bh	; 69c7  -> choque_enemigo choque_enemigo choque_enemigo choque_obstaculo
	defw 06bbeh,06bbeh,06bbeh,06bbeh	; 69cf  -> choque_enemigo_espacio choque_enemigo_espacio choque_enemigo_espacio choque_enemigo_espacio
	defw 06bf6h,06bf6h,06c53h,06c99h	; 69d7  -> choque_premio choque_premio choque_nodriza nada_2
	defw 06c99h,06c99h,06c99h,06c99h	; 69df  -> nada_2 nada_2 nada_2 nada_2
	defw 06c9ah,06cb2h,06ccah,06ce2h	; 69e7  -> choque_punto_21 choque_punto_22 choque_punto_23 choque_punto_24
	defw 06d0eh,06d0eh,06d0eh,06d0eh	; 69ef  -> nada_3 nada_3 nada_3 nada_3

; ======================================================================
; CODIGO 0x69f7..0x6b8f  (408 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  La nave contra las naves, los puntos de la nodriza y los muros  =====
; ----------------------------------------------------------------------
choque_nave:		; Tipo 1
	ld a,(iy+004h)		;69f7   ; el tipo
	cp 001h		;69fa
	ret nz			;69fc
	ld ix,0e180h		;69fd   ; la primera pareja
	ld b,004h		;6a01   ; cuatro
choque_con_pareja:		; Solo si esta encima: tamano 4 y en los dos ultimos pasos del tramo
	ld a,(ix+004h)		;6a03   ; el tipo de IX
	cp 01bh		;6a06   ; una explosion no cuenta
	jr z,otra_pareja		;6a08
	cp 011h		;6a0a   ; tampoco
	jr z,otra_pareja		;6a0c
	ld a,(ix+009h)		;6a0e   ; el tamano
	cp 004h		;6a11   ; el mas grande
	jr nz,otra_pareja		;6a13
	ld a,(ix+01bh)		;6a15   ; pasos que le quedan
	cp 002h		;6a18
	jr nc,otra_pareja		;6a1a
	exx			;6a1c
	call se_tocan		;6a1d   ; se tocan?
	jr c,nave_tocada		;6a20
	exx			;6a22
otra_pareja:		; La siguiente
	ld de,00020h		;6a23   ; 32 bytes
	add ix,de		;6a26
	djnz choque_con_pareja		;6a28
	jr choque_muro		;6a2a   ; y el muro
nave_tocada:		; Dieciseis rayas de combustible
	ld b,010h		;6a2c   ; dieciseis
golpe:		; B, lo que cuesta; con la potencia, el que explota es el otro
	bit 1,(iy+005h)		;6a2e   ; con la potencia?
	jr z,nave_explota		;6a32
	ld (ix+004h),011h		;6a34   ; explota el otro
	call puntos_por_tipo		;6a38   ; sus puntos: C es el dibujo de la nave, no el tipo
	jp choque_muro		;6a3b   ; y el muro
nave_explota:		; Y se para todo
	ld (iy+004h),010h		;6a3e   ; la explosion de la nave
	ld (ix+004h),014h		;6a42   ; fuera el otro
	ld (ix+014h),014h		;6a46   ; el tipo del segundo de IX
	exx			;6a4a
	di			;6a4b   ; sin interrupciones mientras se escribe en la VRAM
	call quita_sombra		;6a4c   ; la sombra
	exx			;6a4f
	call gasta_de_golpe		;6a50   ; el combustible
todo_quieto:		; Quita los demas objetos
	di			;6a53   ; sin interrupciones mientras se escribe en la VRAM
	call quita_enemigos		;6a54
	ei			;6a57   ; interrupciones otra vez
para_objetos:		; Ni salen, ni se mueven, ni chocan
	ld hl,0e07eh		;6a58   ; los objetos: 1, se mueven; 0, salen enemigos
	res 7,(hl)		;6a5b
	res 0,(hl)		;6a5d
	res 1,(hl)		;6a5f
	ret			;6a61
gasta_de_golpe:		; B rayas; 64 como mucho
	ld c,040h		;6a62   ; 64
	ld hl,0e021h		;6a64   ; las rayas de combustible gastadas, de 0 a 64
	ld a,(hl)			;6a67   ; las gastadas
	add a,b			;6a68
	cp c			;6a69   ; queda algo?
	jr c,apunta_gasto		;6a6a
	exx			;6a6c
	di			;6a6d   ; sin interrupciones mientras se escribe en la VRAM
	call rotulo_empty		;6a6e   ; "EMPTY!"
	exx			;6a71
	ld a,c			;6a72
apunta_gasto:		; Y a pintar el deposito
	ld (hl),a			;6a73
	ld hl,0e01fh		;6a74   ; bit 7: pintar el deposito
	set 7,(hl)		;6a77
	ei			;6a79   ; interrupciones otra vez
	ret			;6a7a
choque_muro:		; Cuando el muro esta encima
	ld hl,0e0bch		;6a7b   ; el muro que viene: los mismos bits, y el 1 cuando esta encima
	bit 1,(hl)		;6a7e   ; encima?
	ret z			;6a80
	ld b,018h		;6a81   ; veinticuatro rayas
	ld a,(0e0beh)		;6a83   ; solo el primer cuadro
	or a			;6a86
	ret nz			;6a87
	ld a,(iy+001h)		;6a88   ; la columna
	cp 057h		;6a8b   ; a la izquierda de la 87
	jr c,por_la_izquierda		;6a8d
	cp 05ah		;6a8f   ; 87, 88 y 89: pasa por el centro
	ret c			;6a91
	bit 2,(hl)		;6a92   ; el muro esta a la izquierda?
	ret nz			;6a94   ; si: la nave va por el otro lado
	jr nave_explota		;6a95   ; choca
por_la_izquierda:		; El muro de la derecha no la toca
	bit 2,(hl)		;6a97
	ret z			;6a99
	jr nave_explota		;6a9a   ; choca
choque_nave_espacio:		; Tipo 2: contra las diez fichas de enemigos
	ld ix,0e180h		;6a9c   ; la primera
	ld b,00ah		;6aa0   ; diez
choque_en_espacio:		; Solo los preparados
	bit 7,(ix+005h)		;6aa2   ; las marcas de IX
	jr z,otro_del_espacio		;6aa6
	ld c,(ix+004h)		;6aa8   ; el tipo de IX
	ld a,013h		;6aab   ; una explosion no cuenta
	cp c			;6aad
	jr z,otro_del_espacio		;6aae
	ld a,00dh		;6ab0   ; el deposito tampoco
	cp c			;6ab2
	jr z,otro_del_espacio		;6ab3
	inc a			;6ab5
	cp c			;6ab6   ; ni la potencia
	jr z,otro_del_espacio		;6ab7
	exx			;6ab9
	call se_tocan_espacio		;6aba   ; se tocan?
	jr c,nave_espacio_tocada		;6abd
	exx			;6abf
otro_del_espacio:		; La siguiente ficha
	ld de,00010h		;6ac0
	add ix,de		;6ac3
	djnz choque_en_espacio		;6ac5
	ret			;6ac7
nave_espacio_tocada:		; Con la potencia, puntos
	bit 1,(iy+005h)		;6ac8   ; con la potencia?
	jr z,nave_espacio_explota		;6acc
	ld (ix+004h),013h		;6ace   ; explota el otro
	jp puntos_del_espacio		;6ad2   ; FALLO: el tipo esta en el otro juego de registros; aqui C es el rumbo de la nave por dos
nave_espacio_explota:		; Dieciseis rayas
	ld b,010h		;6ad5   ; dieciseis
	call gasta_de_golpe		;6ad7
	ld (iy+004h),012h		;6ada   ; la explosion de la nave
	ld a,014h		;6ade   ; fuera la llama y el otro
	ld (iy+014h),a		;6ae0   ; el tipo del segundo
	ld (ix+004h),a		;6ae3   ; el tipo de IX
	jp todo_quieto		;6ae6

; ----------------------------------------------------------------------
; =====  Los tiros  =====
; ----------------------------------------------------------------------
choque_tiro:		; Tipo 3: contra el obstaculo y el muro
	ld ix,0e160h		;6ae9   ; el objeto suelto
	ld a,(ix+004h)		;6aed   ; el tipo de IX
	cp 008h		;6af0   ; el obstaculo?
	jr nz,tiro_al_muro		;6af2
	call se_tocan		;6af4   ; se tocan?
	jr nc,tiro_al_muro		;6af7
	ld (iy+004h),014h		;6af9   ; el tiro, fuera
	ld a,004h		;6afd   ; de cuatro a cero
	sub (ix+00dh)		;6aff   ; la profundidad es al reves que el tamano
	ld (ix+009h),a		;6b02   ; el tamano de IX
	ld (ix+005h),000h		;6b05   ; a empezar la explosion
	ld (ix+004h),011h		;6b09   ; el tipo de IX
	call cuenta_acierto		;6b0d   ; un acierto
	ld c,002h		;6b10   ; 500 puntos
	jp suma_puntos		;6b12
tiro_al_muro:		; El muro para los tiros
	ld a,(0e0bch)		;6b15   ; el muro que viene: los mismos bits, y el 1 cuando esta encima
	bit 0,a		;6b18   ; hay muro?
	ret z			;6b1a
	ld b,a			;6b1b
	ld a,(0e0fbh)		;6b1c   ; a que profundidad
	cp (iy+00dh)		;6b1f   ; la profundidad
	ld c,a			;6b22
	ret nz			;6b23   ; a otra
	ld a,(iy+001h)		;6b24   ; la columna
	cp 050h		;6b27   ; a la izquierda de la 80
	jr c,tiro_por_la_izquierda		;6b29
	cp 060h		;6b2b   ; por el centro pasa
	ret c			;6b2d
	bit 2,b		;6b2e   ; el muro esta a la izquierda?
	ret nz			;6b30
	jr tiro_se_rompe		;6b31
tiro_por_la_izquierda:		; El muro de la derecha no lo para
	bit 2,b		;6b33
	ret z			;6b35
tiro_se_rompe:		; Explota contra el muro, sin puntos
	ld (iy+009h),c		;6b36   ; el tamano
	ld (iy+004h),011h		;6b39   ; el tipo
	ld (iy+005h),000h		;6b3d   ; las marcas
	ret			;6b41
nada_1:		; Tipo 4: lo miran los enemigos
	ret			;6b42
choque_enemigo:		; Tipos 5, 6 y 7: contra los dos tiros
	ld ix,0e140h		;6b43   ; el primer tiro
	ld b,002h		;6b47   ; dos
con_un_tiro:		; A la misma profundidad
	push bc			;6b49
	ld a,(ix+004h)		;6b4a   ; el tipo de IX
	or a			;6b4d
	jr z,otro_tiro		;6b4e   ; ese no esta
	ld a,(ix+00dh)		;6b50   ; la profundidad del tiro
	cp (iy+009h)		;6b53   ; es la de la nave?
	jr nz,otro_tiro		;6b56
	call se_tocan		;6b58   ; se tocan?
	jr c,enemigo_destruido		;6b5b
otro_tiro:		; El segundo
	ld de,00010h		;6b5d
	add ix,de		;6b60
	pop bc			;6b62
	djnz con_un_tiro		;6b63
	ret			;6b65
enemigo_destruido:		; Explota
	pop bc			;6b66
	ld c,(iy+004h)		;6b67   ; el tipo, antes de cambiarlo
	ld (iy+004h),011h		;6b6a   ; la explosion
	ld (ix+004h),014h		;6b6e   ; el tiro, fuera
	call junta_sprites		;6b72   ; un solo sprite
	ld (iy+005h),000h		;6b75   ; las marcas
puntos_por_tipo:		; Tipos 5, 6, 7 y 8: 100, 200, 500 y 500
	ld hl,06b8fh		;6b79   ; datos: tipos con puntos
busca_puntos:		; HL, cuatro tipos; C, el de la ficha
	ld a,c			;6b7c
	ld c,000h		;6b7d
	ld bc,00004h		;6b7f   ; busca en cuatro
	cpir		;6b82
	ld hl,06b97h		;6b84   ; lo que queda por mirar dice cuantos puntos
	add hl,bc			;6b87
	ld c,(hl)			;6b88
	call suma_puntos		;6b89   ; suma
	jp cuenta_acierto		;6b8c   ; y un acierto

; ----------------------------------------------------------------------
; DATOS tipos_con_puntos: 8, 7, 6 y 5
;   0x6b8f..0x6b93  (4 bytes)
DATA_tipos_con_puntos:
	defb 008h,007h,006h,005h	; 6b8f

; ----------------------------------------------------------------------
; DATOS tipos_del_espacio: 9, A y B
;   0x6b93..0x6b97  (4 bytes)
DATA_tipos_del_espacio:
	defb 009h,00ah,00bh,0ffh	; 6b93

; ----------------------------------------------------------------------
; DATOS cuantos_puntos: Que premio: el primero para el que no esta en la lista
;   0x6b97..0x6b9b  (4 bytes)
DATA_cuantos_puntos:
	defb 000h,001h,002h,002h	; 6b97

; ======================================================================
; CODIGO 0x6b9b..0x6de2  (583 bytes)
; ======================================================================


choque_obstaculo:		; Tipo 8: contra la nave
	ld ix,0e110h		;6b9b   ; la ficha 0: la nave
	ld a,(ix+004h)		;6b9f   ; el tipo de IX
	cp 001h		;6ba2   ; esta la nave?
	ret nz			;6ba4
	ld a,(iy+00dh)		;6ba5   ; en su ultimo tamano
	cp 001h		;6ba8
	ret nz			;6baa
	call se_tocan		;6bab   ; se tocan?
	ret nc			;6bae
	push iy		;6baf   ; cambia IX por IY
	pop hl			;6bb1
	push ix		;6bb2
	pop iy		;6bb4
	push hl			;6bb6
	pop ix		;6bb7
	ld b,018h		;6bb9   ; veinticuatro rayas
	jp golpe		;6bbb
choque_enemigo_espacio:		; Tipos 9 a C: contra los dos tiros
	ld ix,0e140h		;6bbe   ; el primer tiro
	ld b,002h		;6bc2   ; dos
con_tiro_espacio:		; Sin profundidad
	exx			;6bc4
	ld a,(ix+004h)		;6bc5   ; el tipo de IX
	or a			;6bc8   ; ese no esta
	jr z,otro_tiro_espacio		;6bc9
	call se_tocan_espacio		;6bcb   ; se tocan?
	jr c,enemigo_espacio_destruido		;6bce
otro_tiro_espacio:		; El segundo
	exx			;6bd0
	ld de,00010h		;6bd1
	add ix,de		;6bd4
	djnz con_tiro_espacio		;6bd6
	ret			;6bd8
enemigo_espacio_destruido:		; FALLO: el tipo se mira despues de cambiarlo, y todos valen 100
	ld (iy+004h),013h		;6bd9   ; la explosion: aqui se pierde el tipo
	res 7,(iy+005h)		;6bdd   ; las marcas
	res 0,(iy+005h)		;6be1   ; las marcas
	ld c,(iy+004h)		;6be5   ; siempre 13, que no esta en la lista
	ld (iy+005h),080h		;6be8   ; las marcas
	ld (ix+004h),014h		;6bec   ; el tiro, fuera
puntos_del_espacio:		; La lista da 500, 500 y 200, pero C nunca trae el tipo: 100, o 500 si se choca con potencia yendo al rumbo 5
	ld hl,06b93h		;6bf0   ; datos: tipos del espacio
	jp busca_puntos		;6bf3
choque_premio:		; Tipos D y E: los coge la nave
	ld ix,0e110h		;6bf6   ; la ficha 0: la nave
	ld a,(ix+004h)		;6bfa   ; el tipo de IX
	or a			;6bfd   ; la nave esta?
	ret z			;6bfe
	ld a,(0e016h)		;6bff   ; la escena, de 0 a 3
	cp 002h		;6c02   ; en el espacio?
	jr z,premio_en_espacio		;6c04
	ld a,(iy+00dh)		;6c06   ; en su ultimo tamano
	cp 001h		;6c09
	ret nz			;6c0b
	call se_tocan		;6c0c   ; se tocan?
	jr c,premio_cogido		;6c0f
	ret			;6c11
premio_en_espacio:		; Sin tamanos
	call se_tocan_espacio		;6c12
	ret nc			;6c15
premio_cogido:		; Combustible o potencia
	ld a,(iy+004h)		;6c16   ; el tipo
	cp 00eh		;6c19   ; la potencia?
	ld (iy+004h),014h		;6c1b   ; el premio, fuera
	jr z,potencia_cogida		;6c1f
	ld hl,0e01fh		;6c21   ; bit 7: pintar el deposito
	set 7,(hl)		;6c24   ; a pintar el deposito
	ld a,(0e021h)		;6c26   ; las gastadas
	sub 008h		;6c29   ; ocho rayas mas
	jr nc,deposito_cogido		;6c2b
	xor a			;6c2d   ; el deposito, lleno
deposito_cogido:		; Con su sonido
	ld (0e021h),a		;6c2e   ; las rayas de combustible gastadas, de 0 a 64
	ld a,085h		;6c31   ; el del deposito
	jr pide_sonido		;6c33
potencia_cogida:		; Diez segundos
	set 1,(ix+005h)		;6c35   ; bit 1: con potencia
	res 2,(ix+005h)		;6c39   ; bit 2: aun no se acaba
	ld (ix+02eh),03ch		;6c3d   ; sesenta cuadros
	ld (ix+02fh),00ah		;6c41   ; diez segundos
	ld hl,0e0eah		;6c45   ; el rotulo de POWER UP: 7 en marcha, 6 se acaba, 0 puesto
	ld (hl),080h		;6c48   ; bit 7: el rotulo
	inc hl			;6c4a
	ld (hl),000h		;6c4b
	ld a,086h		;6c4d   ; el de la potencia
pide_sonido:		; A
	ld (0eac0h),a		;6c4f   ; el sonido pedido
	ret			;6c52

; ----------------------------------------------------------------------
; =====  La nave nodriza  =====
; ----------------------------------------------------------------------
choque_nodriza:		; Tipo F: tiros a la profundidad 2
	ld ix,0e140h		;6c53   ; el primer tiro
	ld b,002h		;6c57   ; dos
tiro_a_nodriza:		; En su centro
	exx			;6c59
	ld a,(ix+00dh)		;6c5a   ; la profundidad del tiro
	cp 002h		;6c5d   ; la 2
	jr nz,otro_tiro_nodriza		;6c5f
	call se_tocan		;6c61   ; le da?
	call c,nodriza_tocada		;6c64
otro_tiro_nodriza:		; El segundo
	exx			;6c67
	ld de,00010h		;6c68
	add ix,de		;6c6b
	djnz tiro_a_nodriza		;6c6d
	ret			;6c6f
nodriza_tocada:		; A la sexta, destruida
	ld a,090h		;6c70   ; el sonido del golpe
	ld (0eac0h),a		;6c72   ; el sonido pedido
	ld (ix+004h),014h		;6c75   ; el tiro, fuera
	inc (iy+00ah)		;6c79   ; uno mas
	ld a,005h		;6c7c   ; cinco
	cp (iy+00ah)		;6c7e   ; una cuenta
	ret nc			;6c81   ; aun aguanta
	set 0,(iy+005h)		;6c82   ; bit 0: destruida
	ld a,(iy+00dh)		;6c86   ; la profundidad
	and 0f0h		;6c89   ; y los cuatro puntos tambien?
	cp 0f0h		;6c8b   ; 3.000
	ld c,004h		;6c8d
	jr z,premio_nodriza		;6c8f   ; con los cuatro
	ld c,003h		;6c91   ; 1.000, sin ellos
premio_nodriza:		; Y todo quieto
	call suma_puntos		;6c93
	jp todo_quieto		;6c96
nada_2:		; Tipos 10 a 14
	ret			;6c99
choque_punto_21:		; Contra el primer tiro nada mas
	ld ix,0e140h		;6c9a   ; la ficha 3: el primer tiro
	ld a,(ix+00dh)		;6c9e   ; la profundidad del tiro
	cp 002h		;6ca1   ; la 2
	ret nz			;6ca3
	call se_tocan		;6ca4   ; le da?
	ret nc			;6ca7
	ld ix,(0e02eh)		;6ca8   ; donde esta la ficha de la nave nodriza
	set 4,(ix+00dh)		;6cac   ; bit 4: tapa su dibujo
	jr punto_destruido		;6cb0
choque_punto_22:		; Lo mismo
	ld ix,0e140h		;6cb2   ; la ficha 3: el primer tiro
	ld a,(ix+00dh)		;6cb6   ; la profundidad del tiro
	cp 002h		;6cb9
	ret nz			;6cbb
	call se_tocan		;6cbc   ; le da?
	ret nc			;6cbf
	ld ix,(0e02eh)		;6cc0   ; donde esta la ficha de la nave nodriza
	set 5,(ix+00dh)		;6cc4   ; bit 5
	jr punto_destruido		;6cc8
choque_punto_23:		; Lo mismo
	ld ix,0e140h		;6cca   ; la ficha 3: el primer tiro
	ld a,(ix+00dh)		;6cce   ; la profundidad del tiro
	cp 002h		;6cd1
	ret nz			;6cd3
	call se_tocan		;6cd4   ; le da?
	ret nc			;6cd7
	ld ix,(0e02eh)		;6cd8   ; donde esta la ficha de la nave nodriza
	set 6,(ix+00dh)		;6cdc   ; bit 6
	jr punto_destruido		;6ce0
choque_punto_24:		; Lo mismo
	ld ix,0e140h		;6ce2   ; la ficha 3: el primer tiro
	ld a,(ix+00dh)		;6ce6   ; la profundidad del tiro
	cp 002h		;6ce9
	ret nz			;6ceb
	call se_tocan		;6cec   ; le da?
	ret nc			;6cef
	ld ix,(0e02eh)		;6cf0   ; donde esta la ficha de la nave nodriza
	set 7,(ix+00dh)		;6cf4   ; bit 7
punto_destruido:		; Una explosion y 500 puntos; el tiro sigue
	ld a,08bh		;6cf8   ; la explosion
	ld (0eac0h),a		;6cfa   ; el sonido pedido
	ld (iy+004h),01bh		;6cfd   ; tipo 1B
	ld (iy+009h),000h		;6d01   ; desde el primer dibujo
	ld (iy+00fh),000h		;6d05   ; por que color va
	ld c,002h		;6d09   ; 500 puntos
	jp suma_puntos		;6d0b
nada_3:		; Tipos 19 a 1C
	ret			;6d0e

; ----------------------------------------------------------------------
; =====  Se tocan?  =====
; ----------------------------------------------------------------------
se_tocan_espacio:		; Con las cajas del espacio
	ld hl,08d9ah		;6d0f   ; lineas
	ld de,08e1ah		;6d12   ; columnas
	jr compara_cajas		;6d15
se_tocan:		; Con las cajas de las otras escenas
	ld hl,08e9ah		;6d17   ; lineas
	ld de,08f1ah		;6d1a   ; columnas
compara_cajas:		; IX contra IY; con acarreo, se tocan
	ld (0e08bh),hl		;6d1d   ; la tabla de cajas, lineas
	ld (0e08dh),de		;6d20   ; la tabla de cajas, columnas
	ld d,(ix+000h)		;6d24   ; linea
	ld e,(ix+001h)		;6d27   ; columna
	ld b,(ix+002h)		;6d2a   ; dibujo
	call en_lineas		;6d2d   ; en lineas
	ret nc			;6d30   ; no
	jr en_columnas		;6d31   ; y en columnas
en_lineas:		; Una caja por dibujo: donde empieza y donde acaba
	push de			;6d33
	push bc			;6d34
	ld hl,(0e08bh)		;6d35   ; la tabla
	ld a,b			;6d38
	rrca			;6d39   ; dos bytes cada cuatro patrones
	ld c,a			;6d3a
	ld b,000h		;6d3b
	add hl,bc			;6d3d
	ld a,(hl)			;6d3e   ; donde empieza
	inc hl			;6d3f
	ld b,(hl)			;6d40
	add a,d			;6d41
	ld h,a			;6d42
	ld a,b			;6d43   ; donde acaba
	add a,d			;6d44
	ld l,a			;6d45
	push hl			;6d46
	ld d,(iy+000h)		;6d47   ; y lo mismo del otro
	ld a,(iy+002h)		;6d4a   ; el patron
	ld hl,(0e08bh)		;6d4d   ; la tabla de cajas, lineas
	rrca			;6d50
	ld c,a			;6d51
	ld b,000h		;6d52
	add hl,bc			;6d54
	ld b,(hl)			;6d55
	inc hl			;6d56
	ld a,(hl)			;6d57
	add a,d			;6d58
	ld e,a			;6d59
	ld a,b			;6d5a
	add a,d			;6d5b
	ld d,a			;6d5c
	pop hl			;6d5d
	ld a,h			;6d5e
	cp d			;6d5f   ; cual empieza antes?
	jr c,solapan		;6d60
	ex de,hl			;6d62
solapan:		; Empieza antes de que acabe el otro?
	ld a,d			;6d63
	cp l			;6d64
	pop bc			;6d65
	pop de			;6d66
	ret			;6d67
en_columnas:		; Lo mismo con las columnas
	ld hl,(0e08dh)		;6d68   ; la tabla
	ld a,b			;6d6b
	rrca			;6d6c   ; dos bytes cada cuatro patrones
	ld c,a			;6d6d
	ld b,000h		;6d6e
	add hl,bc			;6d70
	ld a,(hl)			;6d71   ; donde empieza
	inc hl			;6d72
	ld b,(hl)			;6d73
	add a,e			;6d74
	ld h,a			;6d75
	ld a,b			;6d76   ; donde acaba
	add a,e			;6d77
	ld l,a			;6d78
	push hl			;6d79
	ld e,(iy+001h)		;6d7a   ; y lo mismo del otro
	ld a,(iy+002h)		;6d7d   ; el patron
	rrca			;6d80
	ld c,a			;6d81
	ld b,000h		;6d82
	ld hl,(0e08dh)		;6d84   ; la tabla de cajas, columnas
	add hl,bc			;6d87
	ld a,(hl)			;6d88
	add a,e			;6d89
	ld d,a			;6d8a
	inc hl			;6d8b
	ld a,(hl)			;6d8c
	add a,e			;6d8d
	ld e,a			;6d8e
	pop hl			;6d8f
	ld a,h			;6d90
	cp d			;6d91   ; cual empieza antes?
	jr c,solapan_columnas		;6d92
	ex de,hl			;6d94
solapan_columnas:		; Empieza antes de que acabe el otro?
	ld a,d			;6d95
	cp l			;6d96
	ret			;6d97

; ----------------------------------------------------------------------
; =====  Los enemigos del espacio  =====
; ----------------------------------------------------------------------
anda_en_espacio:		; Gira hacia la nave cada tantos cuadros, y avanza
	call fuera_si_se_sale		;6d98   ; si se sale, fuera
	ld e,006h		;6d9b   ; la espera para girar
	call campo		;6d9d
	dec (hl)			;6da0
	jp p,avanza_en_espacio		;6da1   ; aun no
	bit 7,(iy+008h)		;6da4   ; los rapidos esperan mas
	ld (hl),00ah		;6da8   ; once cuadros
	jr nz,decide_giro		;6daa
	ld (hl),006h		;6dac   ; siete
decide_giro:		; Hacia donde
	call hacia_donde		;6dae
	ld a,(iy+008h)		;6db1   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	bit 6,a		;6db4   ; el tipo B gira siempre
	jr nz,hacia_que_lado		;6db6
	bit 1,a		;6db8   ; bit 1: recto
	ret nz			;6dba
hacia_que_lado:		; Bit 0
	bit 0,a		;6dbb
	jr nz,lado_del_11		;6dbd
	bit 6,a		;6dbf
	jr nz,gira_mas		;6dc1
gira_menos:		; Al reves que el reloj
	dec (iy+009h)		;6dc3   ; el rumbo
	ld a,0ffh		;6dc6   ; pasado el 0
	ld b,007h		;6dc8   ; el 7
	jr da_la_vuelta		;6dca
lado_del_11:		; El tipo B, al contrario
	bit 6,a		;6dcc
	jr nz,gira_menos		;6dce
gira_mas:		; Como el reloj
	inc (iy+009h)		;6dd0   ; el rumbo
	ld a,008h		;6dd3   ; pasado el 7
	ld b,000h		;6dd5   ; el 0
da_la_vuelta:		; Ocho rumbos
	cp (iy+009h)		;6dd7   ; el rumbo
	jr nz,pon_rumbo		;6dda
	ld (iy+009h),b		;6ddc   ; el rumbo
pon_rumbo:		; Su dibujo
	jp dibujo_por_rumbo		;6ddf

; ----------------------------------------------------------------------
; DATOS dibujos_9: Un patron por rumbo
;   0x6de2..0x6dea  (8 bytes)
DATA_dibujos_9:
	defb 040h,044h,048h,04ch,050h,054h,058h,05ch	; 6de2  @DHLPTX\

; ----------------------------------------------------------------------
; DATOS dibujos_10: Un patron por rumbo
;   0x6dea..0x6df2  (8 bytes)
DATA_dibujos_10:
	defb 060h,064h,068h,06ch,070h,074h,078h,07ch	; 6dea  `dhlptx|

; ----------------------------------------------------------------------
; DATOS dibujos_11: Dos dibujos, alternados
;   0x6df2..0x6dfa  (8 bytes)
DATA_dibujos_11:
	defb 080h,084h,080h,084h,080h,084h,080h,084h	; 6df2  ........

; ======================================================================
; CODIGO 0x6dfa..0x6e30  (54 bytes)
; ======================================================================


avanza_en_espacio:		; Un paso cada 4, 3, 2 o 1 cuadros, segun la vuelta
	dec (iy+007h)		;6dfa   ; cuadros hasta el dibujo
	ret nz			;6dfd   ; aun no
	ld hl,0e017h		;6dfe   ; la vuelta
	ld a,003h		;6e01   ; tres
	sub (hl)			;6e03
	jr nc,pon_espera		;6e04   ; desde la cuarta vuelta
	ld a,000h		;6e06   ; el minimo
pon_espera:		; Uno mas
	inc a			;6e08
	ld (iy+007h),a		;6e09   ; cuadros hasta el dibujo
	ld a,(iy+009h)		;6e0c   ; el rumbo
	bit 7,(iy+008h)		;6e0f   ; de uno en uno, o de dos en dos?
	ld de,06e30h		;6e13   ; de uno en uno
	jr z,paso_por_rumbo		;6e16
	ld de,06e40h		;6e18   ; de dos en dos
paso_por_rumbo:		; DE, los pasos; A, el rumbo
	rlca			;6e1b   ; dos bytes por rumbo
	ld l,a			;6e1c
	ld h,000h		;6e1d
	add hl,de			;6e1f
	ld a,(hl)			;6e20
	add a,(iy+000h)		;6e21   ; la linea
	ld (iy+000h),a		;6e24   ; la linea
	inc hl			;6e27
	ld a,(hl)			;6e28
	add a,(iy+001h)		;6e29   ; la columna
	ld (iy+001h),a		;6e2c   ; la columna
	ret			;6e2f

; ----------------------------------------------------------------------
; DATOS pasos_de_uno: Linea y columna de los ocho rumbos
;   0x6e30..0x6e40  (16 bytes)
DATA_pasos_de_uno:
	defb 0ffh,000h	; 6e30
	defb 0ffh,001h	; 6e32
	defb 000h,001h	; 6e34
	defb 001h,001h	; 6e36
	defb 001h,000h	; 6e38
	defb 001h,0ffh	; 6e3a
	defb 000h,0ffh	; 6e3c
	defb 0ffh,0ffh	; 6e3e

; ----------------------------------------------------------------------
; DATOS pasos_de_dos: Lo mismo, el doble
;   0x6e40..0x6e50  (16 bytes)
DATA_pasos_de_dos:
	defb 0feh,000h	; 6e40
	defb 0feh,002h	; 6e42
	defb 000h,002h	; 6e44
	defb 002h,002h	; 6e46
	defb 002h,000h	; 6e48
	defb 002h,0feh	; 6e4a
	defb 000h,0feh	; 6e4c
	defb 0feh,0feh	; 6e4e

; ======================================================================
; CODIGO 0x6e50..0x6e72  (34 bytes)
; ======================================================================


hacia_donde:		; Primero una lista de giros; despues, apunta al centro
	bit 2,(iy+008h)		;6e50   ; bit 2: ya apunta?
	jp z,giro_de_lista		;6e54
	dec (iy+00ah)		;6e57   ; cuantos giros le quedan apuntando
	jr nz,apunta		;6e5a
	ld (iy+008h),0c4h		;6e5c   ; vuelve a la lista
apunta:		; Segun el rumbo
	ld a,(iy+009h)		;6e60   ; el rumbo
	bit 7,(iy+008h)		;6e63   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	ld hl,06e72h		;6e67   ; datos: apuntar
	jr z,apunta_por_rumbo		;6e6a
	bit 0,a		;6e6c   ; los rapidos, solo en los rumbos pares
	ret nz			;6e6e
apunta_por_rumbo:		; Una rutina por rumbo
	jp salta_a		;6e6f

; ----------------------------------------------------------------------
; DATOS apuntar: Ocho rutinas
;   0x6e72..0x6e82  (16 bytes)
DATA_apuntar:
	defw 06e82h,06eech,06e9eh,06efah	; 6e72  -> rumbo_arriba rumbo_1_diagonal rumbo_derecha rumbo_3_diagonal
	defw 06ebah,06f08h,06ed3h,06f16h	; 6e7a  -> rumbo_abajo rumbo_5_diagonal rumbo_izquierda rumbo_7_diagonal

; ======================================================================
; CODIGO 0x6e82..0x6f52  (208 bytes)
; ======================================================================


rumbo_arriba:		; Rumbo 0
	ld a,058h		;6e82   ; el centro
	cp (iy+000h)		;6e84   ; la linea
	ld b,(iy+001h)		;6e87   ; la columna
	jr nc,mira_lado_1		;6e8a   ; ya lo ha pasado
	sub b			;6e8c
	jr nc,cerca_1		;6e8d
	cpl			;6e8f
cerca_1:		; Menos de ocho puntos: recto
	cp 008h		;6e90
	jp c,sin_giro		;6e92
mira_lado_1:		; Derecha o izquierda
	ld a,058h		;6e95
	cp b			;6e97
	jp nc,gira_adelante		;6e98
	jp gira_atras		;6e9b
rumbo_derecha:		; Rumbo 2
	ld a,058h		;6e9e   ; el centro
	cp (iy+001h)		;6ea0   ; la columna
	ld b,(iy+000h)		;6ea3   ; la linea
	jr c,mira_lado_2		;6ea6   ; ya lo ha pasado
	sub b			;6ea8
	jr nc,cerca_2		;6ea9
	cpl			;6eab
cerca_2:		; Menos de ocho puntos: recto
	cp 008h		;6eac
	jp c,sin_giro		;6eae
mira_lado_2:		; Arriba o abajo
	ld a,058h		;6eb1
	cp b			;6eb3
	jp nc,gira_adelante		;6eb4
	jp gira_atras		;6eb7
rumbo_abajo:		; Rumbo 4
	ld a,058h		;6eba   ; el centro
	cp (iy+000h)		;6ebc   ; la linea
	ld b,(iy+001h)		;6ebf   ; la columna
	jr c,mira_lado_3		;6ec2   ; ya lo ha pasado
	sub b			;6ec4
	jr nc,cerca_3		;6ec5
	cpl			;6ec7
cerca_3:		; Menos de ocho puntos: recto
	cp 008h		;6ec8
	jr c,sin_giro		;6eca
mira_lado_3:		; Derecha o izquierda
	ld a,058h		;6ecc
	cp b			;6ece
	jr c,gira_adelante		;6ecf
	jr gira_atras		;6ed1
rumbo_izquierda:		; Rumbo 6
	ld a,058h		;6ed3   ; el centro
	cp (iy+001h)		;6ed5   ; la columna
	ld b,(iy+000h)		;6ed8   ; la linea
	jr nc,mira_lado_4		;6edb   ; ya lo ha pasado
	sub b			;6edd
	jr nc,cerca_4		;6ede
	cpl			;6ee0
cerca_4:		; Menos de ocho puntos: recto
	cp 008h		;6ee1
	jr c,sin_giro		;6ee3
mira_lado_4:		; Arriba o abajo
	ld a,058h		;6ee5
	cp b			;6ee7
	jr c,gira_adelante		;6ee8
	jr gira_atras		;6eea
rumbo_1_diagonal:		; Rumbo 1
	ld a,058h		;6eec   ; el centro
	cp (iy+000h)		;6eee   ; la linea
	jr nc,gira_adelante		;6ef1
	cp (iy+001h)		;6ef3   ; la columna
	jr nc,sin_giro		;6ef6
	jr gira_atras		;6ef8
rumbo_3_diagonal:		; Rumbo 3
	ld a,058h		;6efa   ; el centro
	cp (iy+000h)		;6efc   ; la linea
	jr c,gira_atras		;6eff
	cp (iy+001h)		;6f01   ; la columna
	jr nc,sin_giro		;6f04
	jr gira_adelante		;6f06
rumbo_5_diagonal:		; Rumbo 5
	ld a,058h		;6f08   ; el centro
	cp (iy+000h)		;6f0a   ; la linea
	jr c,gira_adelante		;6f0d
	cp (iy+001h)		;6f0f   ; la columna
	jr c,sin_giro		;6f12
	jr gira_atras		;6f14
rumbo_7_diagonal:		; Rumbo 7
	ld a,058h		;6f16   ; el centro
	cp (iy+000h)		;6f18   ; la linea
	jr nc,gira_atras		;6f1b
	cp (iy+001h)		;6f1d   ; la columna
	jr c,sin_giro		;6f20
	jr gira_adelante		;6f22
gira_atras:		; Bit 0 a cero
	res 0,(iy+008h)		;6f24   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	jr con_giro		;6f28
gira_adelante:		; Bit 0 a uno
	set 0,(iy+008h)		;6f2a   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	jr con_giro		;6f2e
sin_giro:		; Bit 1: recto
	set 1,(iy+008h)		;6f30   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	ret			;6f34
con_giro:		; Bit 1 a cero
	res 1,(iy+008h)		;6f35   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	ret			;6f39
giro_de_lista:		; 24 giros escritos en la ROM
	inc (iy+00ah)		;6f3a   ; por que giro va
	ld a,(iy+00ah)		;6f3d   ; por que giro va
	cp 018h		;6f40   ; veinticuatro
	jr nc,$+22		;6f42
	call lista_de_giros		;6f44   ; la lista del tipo
	ld e,a			;6f47
	ld d,000h		;6f48
	add hl,de			;6f4a
	ld a,(hl)			;6f4b
	ld hl,06f52h		;6f4c   ; 0, recto; 1 y 2, a un lado y a otro
	jp salta_a		;6f4f

; ----------------------------------------------------------------------
; DATOS giros: Las tres rutinas
;   0x6f52..0x6f58  (6 bytes)
DATA_giros:
	defw 06f30h,06f2ah,06f24h	; 6f52  -> sin_giro gira_adelante gira_atras

; ======================================================================
; CODIGO 0x6f58..0x6fa7  (79 bytes)
; ======================================================================


empieza_a_apuntar:		; 21 giros buscando el centro
	ld (iy+00ah),015h		;6f58   ; veintiuno
	set 2,(iy+008h)		;6f5c   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	ret			;6f60
lista_de_giros:		; Seis listas: por donde ha entrado y que tipo es
	bit 3,(iy+008h)		;6f61   ; bit 3: por el borde de su rumbo
	jr nz,listas_primeras		;6f65
	ld hl,07dc6h		;6f67   ; el tipo 9
	bit 7,(iy+008h)		;6f6a   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	ret z			;6f6e
	ld hl,07de6h		;6f6f   ; el tipo A
	bit 6,(iy+008h)		;6f72   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	ret z			;6f76
	ld hl,07e06h		;6f77   ; el tipo B
	ret			;6f7a
listas_primeras:		; Las otras tres
	ld hl,07d66h		;6f7b   ; el tipo 9
	bit 7,(iy+008h)		;6f7e   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	ret z			;6f82
	ld hl,07d86h		;6f83   ; el tipo A
	bit 6,(iy+008h)		;6f86   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	ret z			;6f8a
	ld hl,07da6h		;6f8b   ; el tipo B
	ret			;6f8e
entra_por_borde:		; Por donde va la nave, casi siempre
	call azar		;6f8f
	srl a		;6f92   ; 0 a 127
	add a,020h		;6f94   ; de 32 a 159
	ld b,a			;6f96
	cp 060h		;6f97   ; mas alla de la 96
	ld c,000h		;6f99
	jr c,elige_borde		;6f9b
	inc c			;6f9d
elige_borde:		; Segun el rumbo en que se mueve
	ld a,(0e0c3h)		;6f9e   ; el rumbo en que se mueve, 0 a 15
	ld hl,06fa7h		;6fa1   ; datos: bordes por rumbo
	jp salta_a		;6fa4

; ----------------------------------------------------------------------
; DATOS bordes_por_rumbo: Dieciseis rumbos
;   0x6fa7..0x6fc7  (32 bytes)
DATA_bordes_por_rumbo:
	defw 06fc7h,06fd7h,06fd7h,06fd7h	; 6fa7  -> hacia_arriba hacia_arriba_derecha hacia_arriba_derecha hacia_arriba_derecha
	defw 06fe1h,06ff1h,06ff1h,06ff1h	; 6faf  -> hacia_derecha hacia_abajo_derecha hacia_abajo_derecha hacia_abajo_derecha
	defw 06ffbh,0700bh,0700bh,0700bh	; 6fb7  -> hacia_abajo hacia_abajo_izquierda hacia_abajo_izquierda hacia_abajo_izquierda
	defw 07015h,07025h,07025h,07025h	; 6fbf  -> hacia_izquierda hacia_arriba_izquierda hacia_arriba_izquierda hacia_arriba_izquierda

; ======================================================================
; CODIGO 0x6fc7..0x7035  (110 bytes)
; ======================================================================


hacia_arriba:		; Rumbo 0
	bit 0,b		;6fc7
	ld a,001h		;6fc9   ; arriba, la mitad de las veces
	jr nz,pon_en_borde		;6fcb
	bit 1,b		;6fcd
	ld a,002h		;6fcf   ; la derecha
	jr nz,pon_en_borde		;6fd1
	ld a,003h		;6fd3   ; la izquierda
	jr pon_en_borde		;6fd5
hacia_arriba_derecha:		; Rumbos 1 a 3
	bit 0,b		;6fd7
	ld a,001h		;6fd9   ; arriba
	jr nz,pon_en_borde		;6fdb
	ld a,002h		;6fdd   ; la derecha
	jr pon_en_borde		;6fdf
hacia_derecha:		; Rumbo 4
	bit 0,b		;6fe1
	ld a,002h		;6fe3   ; la derecha
	jr nz,pon_en_borde		;6fe5
	bit 1,b		;6fe7
	ld a,000h		;6fe9   ; abajo
	jr nz,pon_en_borde		;6feb
	ld a,001h		;6fed   ; arriba
	jr pon_en_borde		;6fef
hacia_abajo_derecha:		; Rumbos 5 a 7
	bit 0,b		;6ff1
	ld a,000h		;6ff3   ; abajo
	jr nz,pon_en_borde		;6ff5
	ld a,002h		;6ff7   ; la derecha
	jr pon_en_borde		;6ff9
hacia_abajo:		; Rumbo 8
	bit 0,b		;6ffb
	ld a,000h		;6ffd   ; abajo
	jr nz,pon_en_borde		;6fff
	bit 1,b		;7001
	ld a,002h		;7003   ; la derecha
	jr nz,pon_en_borde		;7005
	ld a,003h		;7007   ; la izquierda
	jr pon_en_borde		;7009
hacia_abajo_izquierda:		; Rumbos 9 a 11
	bit 0,b		;700b
	ld a,000h		;700d   ; abajo
	jr nz,pon_en_borde		;700f
	ld a,003h		;7011   ; la izquierda
	jr pon_en_borde		;7013
hacia_izquierda:		; Rumbo 12
	bit 0,b		;7015
	ld a,003h		;7017   ; la izquierda
	jr nz,pon_en_borde		;7019
	bit 1,b		;701b
	ld a,000h		;701d   ; abajo
	jr nz,pon_en_borde		;701f
	ld a,001h		;7021   ; arriba
	jr pon_en_borde		;7023
hacia_arriba_izquierda:		; Rumbos 13 a 15
	bit 0,b		;7025
	ld a,001h		;7027   ; arriba
	jr nz,pon_en_borde		;7029
	ld a,003h		;702b   ; la izquierda
	jr pon_en_borde		;702d
pon_en_borde:		; A: 0 abajo, 1 arriba, 2 derecha, 3 izquierda
	ld hl,07035h		;702f   ; datos: bordes
	jp salta_a		;7032

; ----------------------------------------------------------------------
; DATOS bordes: Cuatro rutinas
;   0x7035..0x703d  (8 bytes)
DATA_bordes:
	defw 0703dh,07044h,0704ch,07054h	; 7035  -> por_abajo por_arriba por_la_derecha_borde por_la_izquierda_borde

; ======================================================================
; CODIGO 0x703d..0x70d0  (147 bytes)
; ======================================================================


por_abajo:		; Linea 191, hacia arriba
	ld e,0bfh		;703d   ; linea 191
	ld d,b			;703f
	ld b,000h		;7040   ; rumbo 0
	jr pon_entrada		;7042
por_arriba:		; Linea 13, hacia abajo
	dec c			;7044
	ld e,00dh		;7045   ; linea 13
	ld d,b			;7047
	ld b,004h		;7048   ; rumbo 4
	jr pon_entrada		;704a
por_la_derecha_borde:		; Columna 179, hacia la izquierda
	dec c			;704c
	ld e,b			;704d
	ld d,0b3h		;704e   ; columna 179
	ld b,006h		;7050   ; rumbo 6
	jr pon_entrada		;7052
por_la_izquierda_borde:		; Columna 0, hacia la derecha
	ld e,b			;7054
	ld d,000h		;7055   ; columna 0
	ld b,002h		;7057   ; rumbo 2
	jr pon_entrada		;7059
pon_entrada:		; Linea, columna y rumbo
	ld (iy+000h),e		;705b   ; la linea
	ld (iy+001h),d		;705e   ; la columna
	ld (iy+009h),b		;7061   ; el rumbo
	ld (iy+007h),001h		;7064   ; cuadros hasta el dibujo
	set 7,(iy+005h)		;7068   ; preparada
	inc c			;706c   ; mira si C es cero
	dec c			;706d
	res 3,(iy+008h)		;706e   ; entra por el lado corto
	ret nz			;7072
	set 3,(iy+008h)		;7073   ; o por el largo
	ret			;7077
dispara_9:		; Cuando va recto al centro
	ld a,(iy+008h)		;7078   ; bits: 0 y 1, giro; 2, apuntando; 3, borde; 6, tipo B; 7, rapido
	and 046h		;707b   ; apuntando, recto y sin ser del tipo B
	cp 006h		;707d   ; solo entonces
	ret nz			;707f
	dec (iy+00dh)		;7080   ; la espera del tiro
	ret p			;7083
	ld (iy+00dh),020h		;7084   ; 33 cuadros entre tiro y tiro
	ld hl,0e184h		;7088   ; las fichas de los enemigos
	ld b,003h		;708b   ; tres
	ld de,00010h		;708d
busca_hueco_tiro:		; La primera libre
	ld a,(hl)			;7090   ; el tipo
	or a			;7091
	jr z,pon_tiro_enemigo		;7092
	add hl,de			;7094   ; la siguiente
	djnz busca_hueco_tiro		;7095
	ret			;7097
pon_tiro_enemigo:		; El tipo C sale de su sitio
	ld (hl),00ch		;7098   ; tipo C
	inc hl			;709a
	set 7,(hl)		;709b   ; preparada
	dec hl			;709d
	dec hl			;709e
	ld (hl),00bh		;709f   ; su color
	dec hl			;70a1
	ld (hl),08ch		;70a2   ; su dibujo
	dec hl			;70a4
	ld a,(iy+001h)		;70a5   ; la columna
	ld (hl),a			;70a8
	dec hl			;70a9
	ld a,(iy+000h)		;70aa   ; la linea
	ld (hl),a			;70ad
	ld de,00006h		;70ae
	add hl,de			;70b1
	ld a,(iy+009h)		;70b2   ; su rumbo
	ld (hl),a			;70b5
	inc hl			;70b6
	ld (hl),001h		;70b7   ; que empiece ya
	ld a,081h		;70b9   ; el sonido
	ld (0eac0h),a		;70bb   ; el sonido pedido
	ret			;70be
tiro_enemigo:		; Dos puntos por cuadro
	call fuera_si_se_sale		;70bf   ; si se sale, fuera
	dec (iy+007h)		;70c2   ; cuadros hasta el dibujo
	jr nz,$+15		;70c5   ; aun no cambia de color
	ld (iy+007h),003h		;70c7   ; tres cuadros
	ld hl,070d0h		;70cb   ; sus colores
	jr $+47		;70ce

; ----------------------------------------------------------------------
; DATOS colores_tiro_enemigo: Ultimo indice y tres colores
;   0x70d0..0x70d4  (4 bytes)
DATA_colores_tiro_enemigo:
	defb 002h,00fh,00ah,00dh	; 70d0

; ======================================================================
; CODIGO 0x70d4..0x71f6  (290 bytes)
; ======================================================================


tiro_enemigo_anda:		; El paso de su rumbo
	ld a,(iy+006h)		;70d4   ; cuadros hasta el paso
	ld de,06e40h		;70d7   ; de dos en dos
	jp paso_por_rumbo		;70da

; ----------------------------------------------------------------------
; =====  Animaciones por lista  =====
; ----------------------------------------------------------------------
anima:		; HL: cuadros por paso, cuantos y sus patrones; BC, los colores
	dec (iy+007h)		;70dd   ; cuadros hasta el dibujo
	ret p			;70e0   ; aun no
	ld a,(hl)			;70e1
	ld (iy+007h),a		;70e2   ; cuadros hasta el dibujo
	inc hl			;70e5
	ld e,(iy+009h)		;70e6   ; el que toca
	inc (iy+009h)		;70e9   ; el rumbo
	ld a,(hl)			;70ec
	cp (iy+009h)		;70ed   ; se acabo?
	jp c,libera_ficha		;70f0   ; fuera
	inc hl			;70f3
	ld d,000h		;70f4
	add hl,de			;70f6
	ld a,(hl)			;70f7
	ld (iy+002h),a		;70f8   ; el patron
	push bc			;70fb   ; HL, los colores
	pop hl			;70fc
rueda_de_color:		; HL: el ultimo indice y los colores, uno por cuadro
	ld e,(iy+00fh)		;70fd   ; por que color va
	inc (iy+00fh)		;7100   ; el siguiente
	ld a,(hl)			;7103
	cp (iy+00fh)		;7104   ; se ha pasado?
	jr nc,pon_color		;7107
	ld (iy+00fh),000h		;7109   ; al primero
pon_color:		; El de la ficha
	inc hl			;710d
	ld d,000h		;710e
	add hl,de			;7110
	ld a,(hl)			;7111
	ld (iy+003h),a		;7112   ; el color
	ret			;7115
fuera_si_se_sale:		; De la linea 13 a la 192 y hasta la columna 179
	ld a,00ch		;7116   ; linea 12
	cp (iy+000h)		;7118   ; la linea
	jr nc,fuera_ya		;711b
	ld a,0c0h		;711d   ; linea 192
	cp (iy+000h)		;711f   ; la linea
	jr c,fuera_ya		;7122
	ld a,(iy+001h)		;7124   ; la columna
	cp 0b4h		;7127   ; columna 180
	ret c			;7129
fuera_ya:		; Ficha libre
	jp libera_ficha		;712a
vuelve_por_el_otro:		; Deposito y potencia: salen por un lado y entran por el otro
	ld a,(iy+000h)		;712d   ; la linea
	cp 00ch		;7130   ; por arriba
	jr c,a_la_linea_191		;7132
	cp 0c0h		;7134   ; por abajo
	jr nc,a_la_linea_12		;7136
	ld a,(iy+001h)		;7138   ; la columna
	cp 0b4h		;713b   ; por la izquierda o por la derecha
	ret c			;713d
	cp 0d0h		;713e   ; de 180 a 207, por la derecha
	ld (iy+001h),000h		;7140   ; a la columna 0
	ret c			;7144
	ld (iy+001h),0b3h		;7145   ; a la 179
	ret			;7149
a_la_linea_191:		; Entra por abajo
	ld (iy+000h),0bfh		;714a   ; la linea
	ret			;714e
a_la_linea_12:		; Entra por arriba
	ld (iy+000h),00ch		;714f   ; la linea
	ret			;7153
quita_enemigos:		; Todas las fichas menos la nave
	ld hl,0e140h		;7154   ; desde el primer tiro
	ld b,012h		;7157   ; dieciocho
	call borra_ficha		;7159
	ld a,(0e016h)		;715c   ; la escena, de 0 a 3
	cp 002h		;715f   ; en el espacio?
	jr z,quita_en_espacio		;7161
	ld de,03b08h		;7163   ; desde el sprite 2
	ld b,019h		;7166   ; veinticinco
	jp esconde_desde		;7168
quita_en_espacio:		; La nave ocupa los tres primeros
	ld de,03b0ch		;716b   ; desde el sprite 3
	ld b,01eh		;716e   ; treinta
	jp esconde_desde		;7170

; ----------------------------------------------------------------------
; =====  La nave nodriza se mueve  =====
; ----------------------------------------------------------------------
mueve_nodriza:		; De lado, un caracter cada nueve cuadros, y 256 pasos hasta que se va
	bit 3,(iy+005h)		;7173   ; explotando?
	ret nz			;7177
	bit 0,(iy+00eh)		;7178   ; se esta yendo?
	ret nz			;717c
	bit 0,(iy+00dh)		;717d   ; ha llegado?
	ret z			;7181
	dec (iy+00bh)		;7182   ; nueve cuadros
	ret p			;7185
	ld (iy+00bh),008h		;7186   ; la espera
	set 1,(iy+00dh)		;718a   ; bit 1: a pintarla
	dec (iy+009h)		;718e   ; un paso menos
	jr nz,paso_de_lado		;7191
	ld a,(iy+00dh)		;7193   ; se acabo el tiempo
	and 00fh		;7196   ; se quitan los puntos tocados
	ld (iy+00dh),a		;7198   ; llegada y puntos tocados
	set 1,(iy+00eh)		;719b   ; bit 1: a irse
	ret			;719f
paso_de_lado:		; Con los cuatro puntos rotos se queda quieta
	ld a,(iy+00dh)		;71a0   ; llegada y puntos tocados
	and 0f0h		;71a3   ; los cuatro
	cp 0f0h		;71a5
	ret z			;71a7
	ld e,00fh		;71a8   ; la columna en la pantalla
	call campo		;71aa
	bit 1,(iy+00eh)		;71ad   ; se va?
	jr z,ida_y_vuelta		;71b1   ; desde el centro
	ld a,086h		;71b3
	cp (hl)			;71b5
	jr z,nodriza_se_va		;71b6
ida_y_vuelta:		; De la columna 4 a la 10
	bit 7,(iy+00eh)		;71b8   ; bit 7: hacia la izquierda
	jr nz,a_la_izquierda_nodriza		;71bc
	inc (hl)			;71be
	ld a,08ah		;71bf   ; la 10
	cp (hl)			;71c1
	ret nc			;71c2
	set 7,(iy+00eh)		;71c3   ; yendose, y hacia que lado
	ret			;71c7
a_la_izquierda_nodriza:		; La 4
	dec (hl)			;71c8
	ld a,084h		;71c9   ; la 4
	cp (hl)			;71cb
	ret c			;71cc
	res 7,(iy+00eh)		;71cd   ; yendose, y hacia que lado
	ret			;71d1
nodriza_se_va:		; Ficha a cero, y los tamanos al reves
	call libera_ficha		;71d2
	set 0,(iy+00eh)		;71d5   ; bit 0: yendose
	ld (iy+00bh),001h		;71d9   ; la espera
	jp quita_enemigos		;71dd   ; y fuera lo demas
parpadea_punto:		; Dos dibujos alternados
	ld a,0d0h		;71e0   ; uno
	cp (iy+002h)		;71e2   ; el patron
	jr z,otro_dibujo		;71e5
	ld (iy+002h),a		;71e7   ; el patron
	jr color_punto		;71ea
otro_dibujo:		; Y el otro
	ld (iy+002h),0d4h		;71ec   ; el patron
color_punto:		; Doce pasos
	ld hl,071f6h		;71f0   ; datos: colores punto
	jp rueda_de_color		;71f3

; ----------------------------------------------------------------------
; DATOS colores_punto: Ultimo indice y trece colores
;   0x71f6..0x7204  (14 bytes)
DATA_colores_punto:
	defb 00ch,000h,00fh,007h,007h,005h,005h,004h,004h,005h,005h,007h,007h,00fh	; 71f6  ..............

; ======================================================================
; CODIGO 0x7204..0x7224  (32 bytes)
; ======================================================================


campo:		; HL, el campo E de la ficha
	push iy		;7204
	pop hl			;7206
	ld d,000h		;7207
	add hl,de			;7209
	ret			;720a

; ----------------------------------------------------------------------
; =====  Fin de escena y fin de vuelta  =====
; ----------------------------------------------------------------------
recuento:		; Primero el combustible que queda; luego se cierra la escena
	ld a,(0e016h)		;720b   ; la escena, de 0 a 3
	ld hl,0e0f8h		;720e   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	bit 2,(hl)		;7211   ; vaciado el deposito?
	jp z,vacia_deposito		;7213   ; no: raya a raya
	bit 7,(hl)		;7216   ; ya se esta cerrando?
	ret nz			;7218
	set 7,(hl)		;7219
	ld a,(0e016h)		;721b   ; la escena, de 0 a 3
	ld hl,07224h		;721e   ; datos: cierres
	jp salta_a		;7221

; ----------------------------------------------------------------------
; DATOS cierres: Una rutina por escena
;   0x7224..0x722a  (6 bytes)
DATA_cierres:
	defw 0722ah,07230h,07237h	; 7224  -> cierra_trinchera cierra_llanura cierra_espacio

; ======================================================================
; CODIGO 0x722a..0x73a1  (375 bytes)
; ======================================================================


cierra_trinchera:		; Con un muro entero
	ld hl,0e0bbh		;722a   ; el muro pedido: 0 si no, 1 derecho, 5 izquierdo, 9 entero
	ld (hl),009h		;722d   ; los dos lados
	ret			;722f
cierra_llanura:		; Un cuadro de caracteres C0: el espacio
	ld a,0c0h		;7230
	ld (0e0f9h),a		;7232   ; el caracter del cierre
	jr empieza_cierre		;7235
cierra_espacio:		; Un cuadro negro
	xor a			;7237
	ld (0e0f9h),a		;7238   ; el caracter del cierre
empieza_cierre:		; Quita la nave y la sombra
	xor a			;723b
	ld (0e0eeh),a		;723c   ; por que cuadro va el cierre
	ld (0e0efh),a		;723f   ; la espera del cierre
	call quita_sombra		;7242
	ld hl,0e110h		;7245   ; la ficha 0: la nave
	ld b,003h		;7248   ; las tres piezas
	jp borra_ficha		;724a
recuento_de_vuelta:		; Combustible, aciertos y premio
	ld hl,0e0f8h		;724d   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	bit 7,(hl)		;7250   ; ya acaba?
	jp nz,espera_round_up		;7252
	bit 2,(hl)		;7255   ; vaciado el deposito?
	jp z,vacia_deposito		;7257   ; no: raya a raya
	ld a,(0e010h)		;725a   ; los datos del que juega
	bit 4,(hl)		;725d   ; sin destruir la nave nodriza?
	jp nz,sin_premio		;725f
	bit 5,(hl)		;7262   ; bit 5: ya hay cuenta
	jr z,espera_cuenta		;7264
	bit 3,a		;7266   ; bit 3: con el rotulo puesto?
	jr z,calificacion		;7268
	ld hl,(0e018h)		;726a   ; los aciertos
	ld a,l			;726d
	or h			;726e
	jp z,acaba_cuenta		;726f   ; contados todos
	dec hl			;7272   ; uno menos
	ld (0e018h),hl		;7273   ; los aciertos de la vuelta
	exx			;7276
	ld hl,0e010h		;7277   ; los datos del que juega
	ld c,005h		;727a   ; 50 puntos
	call suma_a		;727c   ; a la cuenta del rotulo
	exx			;727f
	ld a,l			;7280
	call pitido_y_puntos		;7281   ; y al jugador
pide_aciertos:		; HIT ENEMIES baja a la vez
	ld hl,0e015h		;7284   ; sus marcas: 7 terminado, 6 oleada, 2 musica puesta, 1 musica del principio ya tocada, 0 pintar aciertos
	set 0,(hl)		;7287
	ret			;7289
calificacion:		; Segun los aciertos de la vuelta
	di			;728a   ; sin interrupciones mientras se escribe en la VRAM
	ld de,03840h		;728b   ; fila 2
	ld h,000h		;728e   ; en blanco
	ld bc,01618h		;7290   ; 22 filas de 24
	call rellena_bloque		;7293
	ld hl,(0e018h)		;7296   ; los aciertos de la vuelta
	ld b,000h		;7299
	ld c,b			;729b
	ld a,h			;729c   ; mas de 255?
	or a			;729d
	ld a,l			;729e
	ld hl,073c5h		;729f   ; "CRAZY!", la primera
	ld de,0000ah		;72a2   ; diez letras cada una
	jr nz,splendid		;72a5
	cp 03ch		;72a7   ; menos de 60
	jr c,crazy		;72a9
	add hl,de			;72ab
	cp 0b4h		;72ac   ; menos de 180: "FAIR!"
	jr c,pon_calificacion		;72ae
	add hl,de			;72b0
	cp 0c8h		;72b1   ; menos de 200: "GOOD!"
	jr c,pon_calificacion		;72b3
	add hl,de			;72b5
	cp 0e6h		;72b6   ; menos de 230: "VERY GOOD!"
	jr c,pon_calificacion		;72b8
splendid:		; 230 o mas
	ld hl,073edh		;72ba
	jr pon_calificacion		;72bd
crazy:		; Menos de 60: y al final, el premio especial
	ex de,hl			;72bf
	ld hl,0e028h		;72c0   ; bit 0: premio especial
	set 0,(hl)		;72c3   ; bit 0: SPECIAL BONUS
	ex de,hl			;72c5
pon_calificacion:		; Y debajo "BONUS"
	ld de,038a8h		;72c6   ; fila 5, columna 8
	ld bc,0000ah		;72c9   ; diez letras
	call 0e510h		;72cc   ; texto_a_vram (7444)
	ld de,073a1h		;72cf   ; "BONUS       0 PTS."
	ld hl,0e010h		;72d2   ; los datos del que juega
	set 7,(hl)		;72d5
pon_linea_bonus:		; Una sola vez
	set 3,(hl)		;72d7   ; bit 3: puesto
	ex de,hl			;72d9
	ld de,038e4h		;72da   ; fila 7, columna 4
	ld bc,00012h		;72dd   ; dieciocho
	call 0e510h		;72e0   ; texto_a_vram (7444)
	ei			;72e3   ; interrupciones otra vez
	ret			;72e4
espera_cuenta:		; Antes de contar
	ld hl,0e0fah		;72e5   ; la espera del recuento
	dec (hl)			;72e8
	jp m,quita_cuenta		;72e9   ; ya
	ld (hl),000h		;72ec
	ld hl,0e0f8h		;72ee   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	set 5,(hl)		;72f1   ; bit 5: a contar
	ret			;72f3
quita_cuenta:		; Limpia los aciertos
	bit 2,(hl)		;72f4
	jr z,pide_aciertos		;72f6
	ld h,000h		;72f8
	ld de,03831h		;72fa   ; fila 1, columna 17
	ld bc,00004h		;72fd
	di			;7300   ; sin interrupciones mientras se escribe en la VRAM
	call 0e523h		;7301   ; rellena (7457)
	ei			;7304   ; interrupciones otra vez
	ret			;7305
sin_premio:		; "SORRY NO BONUS!"
	di			;7306   ; sin interrupciones mientras se escribe en la VRAM
	ld de,073b3h		;7307   ; datos: texto sin premio
	ld hl,0e010h		;730a   ; los datos del que juega
	bit 3,(hl)		;730d   ; ya esta puesto?
	jr z,pon_linea_bonus		;730f
	ld hl,0e0fah		;7311   ; la espera
	dec (hl)			;7314
	ret m			;7315
	ld (hl),000h		;7316
	jr round_up		;7318
acaba_cuenta:		; Un millon de puntos, si ha salido CRAZY
	ld e,002h		;731a   ; dos esperas largas
	call espera_larga		;731c
	ld hl,0e028h		;731f   ; bit 0: premio especial
	bit 0,(hl)		;7322   ; con CRAZY?
	jr z,round_up		;7324
	res 0,(hl)		;7326
	ld h,000h		;7328   ; quita la linea
	ld de,038e4h		;732a   ; fila 7, columna 4
	ld bc,00012h		;732d
	call 0e523h		;7330   ; rellena (7457)
	ld hl,073f7h		;7333   ; "SPECIAL BONUS!"
	ld de,038e6h		;7336   ; fila 7, columna 6
	ld bc,0000dh		;7339   ; trece
	call 0e510h		;733c   ; texto_a_vram (7444)
	ld hl,07404h		;733f   ; "1000000 PTS"
	ld de,03926h		;7342   ; fila 9, columna 6
	ld bc,0000ch		;7345   ; doce
	call 0e589h		;7348   ; copia_a_vram (74bd)
	ld c,006h		;734b   ; el premio 6: 1.000.000
	call suma_puntos		;734d
round_up:		; "ROUND UP!!"
	call quita_rotulo		;7350
	ld a,009h		;7353   ; nueve tiempos
	ld (0e080h),a		;7355   ; los tiempos de espera
	ld hl,0e0f8h		;7358   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	set 7,(hl)		;735b   ; bit 7: acabando
	ld hl,0e010h		;735d   ; la cuenta del rotulo
	ld de,0e011h		;7360   ; sus puntos del recuento
	ld bc,00005h		;7363
	ld (hl),000h		;7366
	ldir		;7368
	ei			;736a   ; interrupciones otra vez
	ret			;736b
espera_round_up:		; Y otra vuelta
	ld hl,0e0fah		;736c   ; la espera del recuento
	dec (hl)			;736f   ; aun no
	ret m			;7370
	ld hl,0e0f8h		;7371   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	set 0,(hl)		;7374   ; bit 0: hecho
	ret			;7376
vacia_deposito:		; Una raya por cuadro, 50 puntos cada una
	ld hl,0e01fh		;7377   ; bit 7: pintar el deposito
	set 7,(hl)		;737a   ; a pintar el deposito
	ld hl,0e021h		;737c   ; las rayas de combustible gastadas, de 0 a 64
	inc (hl)			;737f
	ld a,040h		;7380   ; 64
	cp (hl)			;7382   ; ya no queda?
	jr c,deposito_vaciado		;7383
	ld a,(hl)			;7385
pitido_y_puntos:		; El pitido, dos si y dos no
	bit 1,a		;7386
	jr z,cincuenta		;7388
	ld a,089h		;738a   ; el pitido
	ld (0eac0h),a		;738c   ; el sonido pedido
cincuenta:		; El premio 5
	ld c,005h		;738f
	jp suma_puntos		;7391
deposito_vaciado:		; Se llena para la escena siguiente
	ld (hl),000h		;7394   ; cero gastadas
	di			;7396   ; sin interrupciones mientras se escribe en la VRAM
	call sube_deposito		;7397
	ld hl,0e0f8h		;739a   ; el final: 7 cerrando, 5 contando, 4 sin premio, 2 deposito vaciado, 0 hecho
	set 2,(hl)		;739d   ; bit 2: hecho
	ei			;739f   ; interrupciones otra vez
	ret			;73a0

; ----------------------------------------------------------------------
; DATOS texto_bonus: "BONUS       0 PTS."
;   0x73a1..0x73b3  (18 bytes)
DATA_texto_bonus:
	defb 042h,04fh,04eh,055h,053h,040h,040h,040h,040h,040h,040h,040h,060h,040h,050h,054h	; 73a1  BONUS@@@@@@@`@PT
	defb 053h,06dh	; 73b1

; ----------------------------------------------------------------------
; DATOS texto_sin_premio: "SORRY NO BONUS!"
;   0x73b3..0x73c5  (18 bytes)
DATA_texto_sin_premio:
	defb 040h,040h,053h,04fh,052h,052h,059h,040h,04eh,04fh,040h,042h,04fh,04eh,055h,053h	; 73b3  @@SORRY@NO@BONUS
	defb 06eh,040h	; 73c3

; ----------------------------------------------------------------------
; DATOS calificaciones: "CRAZY!", "FAIR!", "GOOD!", "VERY GOOD!" y "SPLENDID!"
;   0x73c5..0x73f7  (50 bytes)
DATA_calificaciones:
	defb 040h,040h,043h,052h,041h,05ah,059h,06eh,040h,040h	; 73c5  @@CRAZYn@@
	defb 040h,040h,046h,041h,049h,052h,06eh,040h,040h,040h	; 73cf  @@FAIRn@@@
	defb 040h,040h,047h,04fh,04fh,044h,06eh,040h,040h,040h	; 73d9  @@GOODn@@@
	defb 056h,045h,052h,059h,040h,047h,04fh,04fh,044h,06eh	; 73e3  VERY@GOODn
	defb 040h,053h,050h,04ch,045h,04eh,044h,049h,044h,06eh	; 73ed  @SPLENDIDn

; ----------------------------------------------------------------------
; DATOS texto_especial: "SPECIAL BONUS"
;   0x73f7..0x7404  (13 bytes)
DATA_texto_especial:
	defb 053h,050h,045h,043h,049h,041h,04ch,040h,042h,04fh,04eh,055h,053h	; 73f7  SPECIAL@BONUS

; ----------------------------------------------------------------------
; DATOS texto_un_millon: "1000000 PTS", ya en caracteres
;   0x7404..0x7410  (12 bytes)
DATA_texto_un_millon:
	defb 021h,020h,020h,020h,020h,020h,020h,000h,010h,014h,013h,02dh	; 7404  !      ....-

; ======================================================================
; CODIGO 0x7410..0x756d  (349 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Rutinas de la VRAM, que corren copiadas en 0xE500  =====
; ----------------------------------------------------------------------
copia_a_ram:		; 313 bytes, y les pone el puerto del VDP de este ordenador
	ld hl,apunta_vram		;7410   ; de aqui
	ld de,0e500h		;7413   ; aqui
	ld bc,00139h		;7416
	ldir		;7419
	ld hl,0756dh		;741b   ; los catorce sitios del puerto de datos y del de ordenes
	ld a,(00006h)		;741e   ; el puerto de datos que dice la BIOS
	ld b,00ah		;7421   ; diez
	call corrige_puertos		;7423
	ld hl,07581h		;7426
	inc a			;7429   ; el de ordenes
	ld b,004h		;742a   ; cuatro
corrige_puertos:		; B direcciones de HL
	ld e,(hl)			;742c
	inc hl			;742d
	ld d,(hl)			;742e
	ld (de),a			;742f
	inc hl			;7430   ; el byte de detras del out
	djnz corrige_puertos		;7431
	ret			;7433
apunta_vram:		; En la RAM, 0xE500: DE, para escribir
	ld a,e			;7434
	out (099h),a		;7435   ; el byte bajo
	ld a,d			;7437
	or 040h		;7438   ; bit 6: escribir
	out (099h),a		;743a   ; y el alto
	ret			;743c
registro_1:		; 0xE509: A, al registro 1
	out (099h),a		;743d   ; el valor
	ld a,081h		;743f   ; el registro
	out (099h),a		;7441
	ret			;7443
texto_a_vram:		; 0xE510: BC letras de HL a DE; a cada una le suma 0xC0
	push hl			;7444
	push bc			;7445
	call 0e500h		;7446   ; apunta_vram (7434)
una_letra:		; De ASCII a caracter: la A es el 1
	ld a,(hl)			;7449
	add a,0c0h		;744a   ; la arroba es el 0
	out (098h),a		;744c   ; al VDP
	inc hl			;744e
	dec bc			;744f   ; una menos
	ld a,b			;7450
	or c			;7451
	jr nz,una_letra		;7452
	pop bc			;7454
	pop hl			;7455
	ret			;7456
rellena:		; 0xE523: BC veces H desde DE
	call 0e500h		;7457   ; apunta_vram (7434)
rellena_seguido:		; 0xE526: donde este la VRAM
	push bc			;745a
un_relleno:		; Un byte
	ld a,h			;745b
	out (098h),a		;745c   ; al VDP
	dec bc			;745e
	ld a,c			;745f   ; cuenta BC
	or b			;7460
	jr nz,un_relleno		;7461
	pop bc			;7463
	ret			;7464
sube_sprites_1:		; 0xE531: de las fichas a la tabla de atributos
	ld a,(0e016h)		;7465   ; la escena, de 0 a 3
	cp 002h		;7468   ; en el espacio?
	jr z,sube_nave_delante		;746a
	ld a,(0e114h)		;746c   ; el tipo de la nave
	cp 01ch		;746f   ; despegando?
	jr z,sube_nave_delante		;7471
	ld hl,0e120h		;7473   ; primero los demas, y la nave detras
	ld de,03b00h		;7476
	call 0e500h		;7479   ; apunta_vram (7434)
	ld c,018h		;747c   ; veinticuatro
	call 0e579h		;747e   ; sube_ficha (74ad)
	ld hl,0e110h		;7481   ; la primera pieza de la nave, la ultima
	ld c,001h		;7484
	call 0e579h		;7486   ; sube_ficha (74ad)
	ld hl,0e0e2h		;7489   ; y la sombra
	ld bc,00008h		;748c   ; dos sprites
	call 0e594h		;748f   ; copia_sin_guardar (74c8)
	ld bc,00020h		;7492   ; ocho sprites que no se usan
	jr corta_sprites		;7495
sube_nave_delante:		; La nave, por delante de todo
	ld hl,0e110h		;7497   ; desde la primera
	ld de,03b00h		;749a   ; la tabla de atributos
	call 0e500h		;749d   ; apunta_vram (7434)
	ld c,014h		;74a0   ; veinte
	call 0e579h		;74a2   ; sube_ficha (74ad)
	ld bc,00030h		;74a5   ; doce que no se usan
corta_sprites:		; 208: los de detras no se miran
	ld h,0d0h		;74a8
	jp 0e526h		;74aa   ; rellena_seguido (745a)
sube_ficha:		; C fichas: linea, columna, patron y color
	ld b,004h		;74ad   ; cuatro bytes
sube_byte:		; Uno
	ld a,(hl)			;74af
	out (098h),a		;74b0
	inc hl			;74b2
	djnz sube_byte		;74b3
	ld de,0000ch		;74b5   ; hasta la siguiente
	add hl,de			;74b8
	dec c			;74b9
	jr nz,sube_ficha		;74ba
	ret			;74bc
copia_a_vram:		; 0xE589: BC bytes de HL a DE
	call 0e500h		;74bd   ; apunta_vram (7434)
copia_seguida:		; 0xE58C: donde este la VRAM; HL no cambia
	push hl			;74c0
	push bc			;74c1
	call 0e594h		;74c2   ; copia_sin_guardar (74c8)
	pop bc			;74c5
	pop hl			;74c6
	ret			;74c7
copia_sin_guardar:		; 0xE594: HL queda detras
	ld a,(hl)			;74c8
	out (098h),a		;74c9   ; al VDP
	inc hl			;74cb
	dec bc			;74cc
	ld a,b			;74cd   ; cuenta BC
	or c			;74ce
	jr nz,copia_sin_guardar		;74cf
	ret			;74d1
pinta_vuelta:		; 0xE59E: el numero de vuelta
	ld hl,0e017h		;74d2   ; la vuelta
	ld de,03a1ah		;74d5   ; fila 16, columna 26
	call 0e500h		;74d8   ; apunta_vram (7434)
	ld a,(hl)			;74db   ; se ensena desde la 1
	inc a			;74dc
	ld b,0ffh		;74dd   ; cuenta las decenas
	ld c,00ah		;74df   ; de diez en diez
resta_diez:		; Una decena
	sub c			;74e1
	inc b			;74e2
	jp nc,0e5adh		;74e3   ; resta_diez (74e1)
	add a,c			;74e6
	ld c,a			;74e7
	ld a,b			;74e8
	and a			;74e9   ; hay decenas?
	jr nz,dos_cifras		;74ea
	ld a,0e0h		;74ec   ; sin cero delante
dos_cifras:		; Decenas y unidades
	add a,020h		;74ee   ; la cifra 0 es el caracter 20
	out (098h),a		;74f0
	call respiro		;74f2
	ld a,c			;74f5
	add a,020h		;74f6
	out (098h),a		;74f8
	ret			;74fa
tres_cifras:		; 0xE5C7: HL en decimal, donde este la VRAM
	ld de,00064h		;74fb   ; cien
	ld b,0ffh		;74fe   ; cuenta las centenas
resta_cien:		; Una centena
	sbc hl,de		;7500
	inc b			;7502
	jr nc,resta_cien		;7503
	ld a,b			;7505
	ex af,af'			;7506
	add hl,de			;7507
	ld a,l			;7508   ; cuenta las decenas
	ld b,0ffh		;7509
	ld c,00ah		;750b   ; de diez en diez
resta_decena:		; Una
	sub c			;750d
	inc b			;750e
	jp nc,0e5d9h		;750f   ; resta_decena (750d)
	add a,c			;7512
	ld c,a			;7513
	ex af,af'			;7514
	ld e,a			;7515
	and a			;7516   ; hay centenas?
	jr nz,centena		;7517
	ld a,0e0h		;7519   ; sin cero delante
centena:		; La primera cifra
	add a,020h		;751b
	out (098h),a		;751d
	call respiro		;751f
	ld a,b			;7522
	and a			;7523
	jr nz,decena_y_unidad		;7524   ; hay decenas?
	ld d,a			;7526
	ld a,e			;7527
	and a			;7528
	jr nz,decena_cero		;7529   ; tampoco centenas?
	ld a,d			;752b
	ld a,0e0h		;752c   ; hueco
decena_y_unidad:		; Las otras dos
	add a,020h		;752e   ; la cifra 0 es el caracter 20
	out (098h),a		;7530
	call respiro		;7532   ; tiempo para el VDP
	ld a,c			;7535   ; las unidades
	add a,020h		;7536
	out (098h),a		;7538
	ret			;753a
decena_cero:		; Con centenas, el cero se pinta
	ld a,d			;753b
	jr decena_y_unidad		;753c
rotulo_game_over:		; 0xE60A: "GAME OVER" y su musica
	di			;753e   ; sin interrupciones mientras se escribe en la VRAM
	ld a,08fh		;753f   ; la musica del final
	ld (0eac0h),a		;7541   ; el sonido pedido
	ld de,039a6h		;7544   ; fila 13, columna 6
	ld hl,04a13h		;7547   ; " GAME  OVER "
	ld bc,0000ch		;754a   ; doce
	call 0e510h		;754d   ; texto_a_vram (7444)
	ld de,03967h		;7550   ; fila 11, columna 7
que_jugador:		; 0xE61F: "PLAYER" y su numero
	ld c,021h		;7553   ; la cifra 1
	push bc			;7555
	ld hl,04a2bh		;7556   ; " PLAYER "
	ld bc,00008h		;7559   ; ocho
	call 0e510h		;755c   ; texto_a_vram (7444)
	ld a,(0e091h)		;755f   ; el primero?
	cp 030h		;7562
	pop bc			;7564
	jr z,pon_numero		;7565
	inc c			;7567   ; la cifra 2
pon_numero:		; Donde ha quedado la VRAM
	ld a,c			;7568
	out (098h),a		;7569
	di			;756b   ; sin interrupciones mientras se escribe en la VRAM
	ret			;756c

; ----------------------------------------------------------------------
; DATOS puertos: Donde estan los out: diez del puerto de datos y cuatro del de
;   ordenes
;   0x756d..0x7589  (28 bytes)
DATA_puertos:
	defw 0e519h,0e529h,0e57dh,0e596h,0e5bdh	; 756d
	defw 0e5c5h,0e5eah,0e5fdh,0e605h,0e636h	; 7577
	defw 0e502h,0e507h,0e50ah,0e50eh	; 7581

; ----------------------------------------------------------------------
; DATOS suelo: La trinchera: 16 filas de 24 caracteres, del horizonte (31 a
;   39) a la nave; las diez franjas y los postes
;   0x7589..0x7709  (384 bytes)

; ----------------------------------------------------------------------
; =====  LOS DATOS DEL FONDO  =====
; ----------------------------------------------------------------------
DATA_suelo:
	defb 031h,032h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,033h,034h	; 7589  12....................34
	defb 030h,035h,036h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,037h,038h,030h	; 75a1  056..................780
	defb 030h,030h,030h,031h,032h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,033h,034h,030h,030h,030h	; 75b9  00012..............34000
	defb 030h,030h,030h,030h,035h,036h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,037h,038h,030h,030h,030h,030h	; 75d1  000056............780000
	defb 03bh,03dh,030h,030h,030h,030h,031h,032h,000h,000h,000h,000h,000h,000h,000h,000h,033h,034h,030h,030h,030h,030h,05bh,05dh	; 75e9  ;=000012........340000[]
	defb 03ch,03eh,03fh,041h,043h,030h,030h,035h,036h,000h,000h,000h,000h,000h,000h,037h,038h,030h,030h,055h,057h,059h,05ch,05eh	; 7601  <>?AC0056......7800UWY\^
	defb 03ch,03eh,040h,042h,044h,045h,047h,049h,030h,031h,032h,000h,000h,033h,034h,030h,04fh,051h,053h,056h,058h,05ah,05ch,05eh	; 7619  <>@BDEGI012..340OQSVXZ\^
	defb 03ch,03eh,040h,042h,044h,046h,048h,04ah,04bh,04ch,035h,039h,03ah,038h,04dh,04eh,050h,052h,054h,056h,058h,05ah,05ch,05eh	; 7631  <>@BDFHJKL59:8MNPRTVXZ\^
	defb 059h,05bh,05dh,05fh,061h,063h,065h,067h,069h,06ah,031h,033h,037h,039h,06bh,06ch,06dh,06fh,071h,073h,075h,077h,079h,07bh	; 7649  Y[]_acegij1379klmoqsuwy{
	defb 059h,05bh,05dh,05fh,061h,064h,066h,068h,030h,032h,034h,036h,036h,038h,03ah,030h,06eh,070h,072h,073h,075h,077h,079h,07bh	; 7661  Y[]_adfh024668:0nprsuwy{
	defb 059h,05bh,05eh,060h,062h,030h,030h,03bh,03dh,03fh,03fh,03fh,03fh,03fh,03fh,041h,043h,030h,030h,074h,076h,078h,079h,07bh	; 7679  Y[^`b00;=??????AC00tvxy{
	defb 05ah,05ch,030h,030h,030h,030h,03ch,03eh,040h,040h,040h,040h,040h,040h,040h,040h,042h,044h,030h,030h,030h,030h,07ah,07ch	; 7691  Z\0000<>@@@@@@@@BD0000z|
	defb 030h,030h,030h,030h,045h,047h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,04bh,04dh,030h,030h,030h,030h	; 76a9  0000EGIIIIIIIIIIIIKM0000
	defb 030h,030h,030h,046h,048h,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ch,04eh,030h,030h,030h	; 76c1  000FHJJJJJJJJJJJJJJLN000
	defb 030h,04fh,051h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,055h,057h,030h	; 76d9  0OQSSSSSSSSSSSSSSSSSSUW0
	defb 050h,052h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,056h,058h	; 76f1  PRTTTTTTTTTTTTTTTTTTTTVX

; ----------------------------------------------------------------------
; DATOS llanura: La llanura: seis filas de cielo, ocho vacias y ocho de suelo,
;   24 caracteres cada una
;   0x7709..0x7919  (528 bytes)
DATA_llanura:
	defb 040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h	; 7709  @@@@@@@@@@@@@@@@@@@@@@@@
	defb 041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h,041h	; 7721  AAAAAAAAAAAAAAAAAAAAAAAA
	defb 042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h,042h	; 7739  BBBBBBBBBBBBBBBBBBBBBBBB
	defb 043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h,043h	; 7751  CCCCCCCCCCCCCCCCCCCCCCCC
	defb 044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h,044h	; 7769  DDDDDDDDDDDDDDDDDDDDDDDD
	defb 045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h,045h	; 7781  EEEEEEEEEEEEEEEEEEEEEEEE
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7799  ........................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77b1  ........................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77c9  ........................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77e1  ........................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77f9  ........................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7811  ........................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7829  ........................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7841  ........................
	defb 035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h,035h	; 7859  555555555555555555555555
	defb 036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h,036h	; 7871  666666666666666666666666
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 7889  ????????????????????????
	defb 040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h,040h	; 78a1  @@@@@@@@@@@@@@@@@@@@@@@@
	defb 049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h,049h	; 78b9  IIIIIIIIIIIIIIIIIIIIIIII
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 78d1  JJJJJJJJJJJJJJJJJJJJJJJJ
	defb 053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h,053h	; 78e9  SSSSSSSSSSSSSSSSSSSSSSSS
	defb 054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h,054h	; 7901  TTTTTTTTTTTTTTTTTTTTTTTT

; ----------------------------------------------------------------------
; DATOS pasos_franja: Diecisiete pasos del suelo: en que linea empieza la
;   franja y cuantas mide, de 1 lejos a 9 cerca
;   0x7919..0x793b  (34 bytes)
DATA_pasos_franja:
	defb 005h,001h	; 7919
	defb 006h,001h	; 791b
	defb 007h,001h	; 791d
	defb 008h,002h	; 791f
	defb 00ah,002h	; 7921
	defb 00ch,002h	; 7923
	defb 00eh,002h	; 7925
	defb 050h,003h	; 7927
	defb 053h,003h	; 7929
	defb 056h,003h	; 792b
	defb 059h,003h	; 792d
	defb 05ch,004h	; 792f
	defb 0a0h,005h	; 7931
	defb 0a5h,005h	; 7933
	defb 0aah,006h	; 7935
	defb 0f0h,007h	; 7937
	defb 0f7h,009h	; 7939

; ----------------------------------------------------------------------
; DATOS pasos_cielo: Dieciocho pasos del cielo, de abajo arriba
;   0x793b..0x795f  (36 bytes)
DATA_pasos_cielo:
	defb 02fh,001h	; 793b
	defb 02eh,001h	; 793d
	defb 02dh,001h	; 793f
	defb 02ch,001h	; 7941
	defb 02ah,002h	; 7943
	defb 028h,002h	; 7945
	defb 026h,002h	; 7947
	defb 024h,002h	; 7949
	defb 021h,003h	; 794b
	defb 01eh,003h	; 794d
	defb 01bh,003h	; 794f
	defb 018h,003h	; 7951
	defb 014h,004h	; 7953
	defb 010h,004h	; 7955
	defb 00ch,004h	; 7957
	defb 008h,004h	; 7959
	defb 003h,005h	; 795b
	defb 000h,003h	; 795d

; ----------------------------------------------------------------------
; DATOS poste_derecho_abajo: Treinta y cuatro trozos de tres bytes: donde,
;   cuantas lineas y que puntos
;   0x795f..0x79c5  (102 bytes)
DATA_poste_derecho_abajo:
	defb 088h,003h,001h	; 795f
	defb 088h,003h,001h	; 7962
	defb 088h,003h,001h	; 7965
	defb 088h,004h,002h	; 7968
	defb 088h,004h,002h	; 796b
	defb 088h,004h,004h	; 796e
	defb 088h,004h,008h	; 7971
	defb 088h,005h,010h	; 7974
	defb 088h,005h,020h	; 7977
	defb 088h,005h,040h	; 797a
	defb 088h,006h,080h	; 797d
	defb 080h,006h,003h	; 7980
	defb 080h,007h,00ch	; 7983
	defb 080h,008h,030h	; 7986
	defb 080h,008h,0c0h	; 7989
	defb 070h,009h,003h	; 798c
	defb 070h,009h,00ch	; 798f
	defb 070h,00ah,030h	; 7992
	defb 070h,00bh,0c0h	; 7995
	defb 060h,00ch,003h	; 7998
	defb 060h,00dh,01ch	; 799b
	defb 060h,00eh,0e0h	; 799e
	defb 050h,00fh,00fh	; 79a1
	defb 050h,010h,0f0h	; 79a4
	defb 040h,009h,00fh	; 79a7
	defb 040h,00bh,0f0h	; 79aa
	defb 030h,00ch,00fh	; 79ad
	defb 030h,00eh,0f0h	; 79b0
	defb 020h,00fh,00fh	; 79b3
	defb 020h,010h,0f0h	; 79b6
	defb 010h,009h,00fh	; 79b9
	defb 010h,00bh,0f0h	; 79bc
	defb 000h,00ch,00fh	; 79bf
	defb 000h,00eh,0f0h	; 79c2

; ----------------------------------------------------------------------
; DATOS poste_derecho_arriba: Lo mismo en el segundo tercio
;   0x79c5..0x7a2b  (102 bytes)
DATA_poste_derecho_arriba:
	defb 08dh,003h,001h	; 79c5
	defb 08dh,003h,001h	; 79c8
	defb 08dh,003h,001h	; 79cb
	defb 08ch,004h,002h	; 79ce
	defb 08ch,004h,002h	; 79d1
	defb 08ch,004h,004h	; 79d4
	defb 08ch,004h,008h	; 79d7
	defb 08bh,005h,010h	; 79da
	defb 08bh,005h,020h	; 79dd
	defb 08bh,005h,040h	; 79e0
	defb 08ah,006h,080h	; 79e3
	defb 082h,006h,003h	; 79e6
	defb 081h,007h,00ch	; 79e9
	defb 080h,008h,030h	; 79ec
	defb 080h,008h,0c0h	; 79ef
	defb 077h,009h,003h	; 79f2
	defb 077h,009h,00ch	; 79f5
	defb 076h,00ah,030h	; 79f8
	defb 075h,00bh,0c0h	; 79fb
	defb 064h,00ch,003h	; 79fe
	defb 063h,00dh,01ch	; 7a01
	defb 062h,00eh,0e0h	; 7a04
	defb 051h,00fh,00fh	; 7a07
	defb 050h,010h,0f0h	; 7a0a
	defb 047h,009h,00fh	; 7a0d
	defb 045h,00bh,0f0h	; 7a10
	defb 034h,00ch,00fh	; 7a13
	defb 032h,00eh,0f0h	; 7a16
	defb 021h,00fh,00fh	; 7a19
	defb 020h,010h,0f0h	; 7a1c
	defb 017h,009h,00fh	; 7a1f
	defb 015h,00bh,0f0h	; 7a22
	defb 004h,00ch,00fh	; 7a25
	defb 002h,00eh,0f0h	; 7a28

; ----------------------------------------------------------------------
; DATOS poste_izquierdo_abajo: A la izquierda, tercer tercio
;   0x7a2b..0x7a91  (102 bytes)
DATA_poste_izquierdo_abajo:
	defb 000h,003h,080h	; 7a2b
	defb 000h,003h,080h	; 7a2e
	defb 000h,003h,080h	; 7a31
	defb 000h,004h,040h	; 7a34
	defb 000h,004h,040h	; 7a37
	defb 000h,004h,020h	; 7a3a
	defb 000h,004h,010h	; 7a3d
	defb 000h,005h,008h	; 7a40
	defb 000h,005h,004h	; 7a43
	defb 000h,005h,002h	; 7a46
	defb 000h,006h,001h	; 7a49
	defb 008h,006h,0c0h	; 7a4c
	defb 008h,007h,030h	; 7a4f
	defb 008h,008h,00ch	; 7a52
	defb 008h,008h,003h	; 7a55
	defb 010h,009h,0c0h	; 7a58
	defb 010h,00ah,030h	; 7a5b
	defb 010h,00ah,00ch	; 7a5e
	defb 010h,00bh,003h	; 7a61
	defb 020h,00ch,0c0h	; 7a64
	defb 020h,00dh,038h	; 7a67
	defb 020h,00eh,007h	; 7a6a
	defb 030h,00fh,0f0h	; 7a6d
	defb 030h,010h,00fh	; 7a70
	defb 040h,00ah,0f0h	; 7a73
	defb 040h,00bh,00fh	; 7a76
	defb 050h,00ch,0f0h	; 7a79
	defb 050h,00eh,00fh	; 7a7c
	defb 060h,00fh,0f0h	; 7a7f
	defb 060h,010h,00fh	; 7a82
	defb 070h,00ah,0f0h	; 7a85
	defb 070h,00bh,00fh	; 7a88
	defb 080h,00ch,0f0h	; 7a8b
	defb 080h,00eh,00fh	; 7a8e

; ----------------------------------------------------------------------
; DATOS poste_izquierdo_arriba: A la izquierda, segundo tercio
;   0x7a91..0x7af7  (102 bytes)
DATA_poste_izquierdo_arriba:
	defb 005h,003h,080h	; 7a91
	defb 005h,003h,080h	; 7a94
	defb 005h,003h,080h	; 7a97
	defb 004h,004h,040h	; 7a9a
	defb 004h,004h,040h	; 7a9d
	defb 004h,004h,020h	; 7aa0
	defb 004h,004h,010h	; 7aa3
	defb 003h,005h,008h	; 7aa6
	defb 003h,005h,004h	; 7aa9
	defb 003h,005h,002h	; 7aac
	defb 002h,006h,001h	; 7aaf
	defb 00ah,006h,0c0h	; 7ab2
	defb 009h,007h,030h	; 7ab5
	defb 008h,008h,00ch	; 7ab8
	defb 008h,008h,003h	; 7abb
	defb 017h,009h,0c0h	; 7abe
	defb 016h,00ah,030h	; 7ac1
	defb 016h,00ah,00ch	; 7ac4
	defb 015h,00bh,003h	; 7ac7
	defb 024h,00ch,0c0h	; 7aca
	defb 023h,00dh,038h	; 7acd
	defb 022h,00eh,007h	; 7ad0
	defb 030h,010h,0f0h	; 7ad3
	defb 030h,010h,00fh	; 7ad6
	defb 046h,00ah,0f0h	; 7ad9
	defb 045h,00bh,00fh	; 7adc
	defb 054h,00ch,0f0h	; 7adf
	defb 052h,00eh,00fh	; 7ae2
	defb 061h,00fh,0f0h	; 7ae5
	defb 060h,010h,00fh	; 7ae8
	defb 076h,00ah,0f0h	; 7aeb
	defb 075h,00bh,00fh	; 7aee
	defb 084h,00ch,0f0h	; 7af1
	defb 082h,00eh,00fh	; 7af4

; ----------------------------------------------------------------------
; DATOS tamanos_muro: Diecisiete tamanos de muro: columnas, filas, donde y que
;   dibujo de la mitad derecha, lo mismo de la izquierda, corrimiento del
;   color, dibujo de los bordes y dos rellenos
;   0x7af7..0x7bf6  (255 bytes)
DATA_tamanos_muro:
	defb 001h,002h	; 7af7
	defw 039ech,07e26h,039ebh,08186h	; 7af9  -> 0x39ec DATA_muro_derecho 0x39eb DATA_muro_izquierdo
	defb 006h	; 7b01
	defw 07cb6h	; 7b02  -> DATA_bordes_muro
	defb 000h,000h	; 7b04
	defb 002h,002h	; 7b06
	defw 039ech,07e28h,039eah,08188h	; 7b08
	defb 007h	; 7b10
	defw 07cc6h	; 7b11
	defb 0fch,03fh	; 7b13
	defb 002h,002h	; 7b15
	defw 039ech,07e2ch,039eah,0818ch	; 7b17
	defb 008h	; 7b1f
	defw 07cd6h	; 7b20
	defb 0f0h,00fh	; 7b22
	defb 002h,004h	; 7b24
	defw 039cch,07e30h,039cah,08190h	; 7b26
	defb 002h	; 7b2e
	defw 07ce6h	; 7b2f
	defb 080h,001h	; 7b31
	defb 003h,004h	; 7b33
	defw 039cch,07e38h,039c9h,08198h	; 7b35
	defb 004h	; 7b3d
	defw 07cf6h	; 7b3e
	defb 0fch,03fh	; 7b40
	defb 003h,004h	; 7b42
	defw 039cch,07e44h,039c9h,081a4h	; 7b44
	defb 006h	; 7b4c
	defw 07d06h	; 7b4d
	defb 0e0h,007h	; 7b4f
	defb 003h,004h	; 7b51
	defw 039cch,07e50h,039c9h,081b0h	; 7b53
	defb 008h	; 7b5b
	defw 07cb6h	; 7b5c  -> DATA_bordes_muro
	defb 000h,000h	; 7b5e
	defb 004h,006h	; 7b60
	defw 039ach,07e5ch,039a8h,081bch	; 7b62
	defb 003h	; 7b6a
	defw 07d16h	; 7b6b
	defb 0f0h,00fh	; 7b6d
	defb 005h,006h	; 7b6f
	defw 039ach,07e74h,039a7h,081d4h	; 7b71
	defb 006h	; 7b79
	defw 07d26h	; 7b7a
	defb 0feh,07fh	; 7b7c
	defb 005h,008h	; 7b7e
	defw 0398ch,07e92h,03987h,081f2h	; 7b80
	defb 001h	; 7b88
	defw 07d36h	; 7b89
	defb 0e0h,007h	; 7b8b
	defb 006h,008h	; 7b8d
	defw 0398ch,07ebah,03986h,0821ah	; 7b8f
	defb 004h	; 7b97
	defw 07cf6h	; 7b98
	defb 0fch,03fh	; 7b9a
	defb 006h,008h	; 7b9c
	defw 0398ch,07eeah,03986h,0824ah	; 7b9e
	defb 008h	; 7ba6
	defw 07cb6h	; 7ba7  -> DATA_bordes_muro
	defb 000h,000h	; 7ba9
	defb 007h,00ah	; 7bab
	defw 0396ch,07f1ah,03965h,0827ah	; 7bad
	defb 005h	; 7bb5
	defw 07d46h	; 7bb6
	defb 080h,001h	; 7bb8
	defb 008h,00ch	; 7bba
	defw 0394ch,07f60h,03944h,082c0h	; 7bbc
	defb 002h	; 7bc4
	defw 07d56h	; 7bc5
	defb 080h,001h	; 7bc7
	defb 009h,00ch	; 7bc9
	defw 0394ch,07fc0h,03943h,08320h	; 7bcb
	defb 008h	; 7bd3
	defw 07cb6h	; 7bd4  -> DATA_bordes_muro
	defb 000h,000h	; 7bd6
	defb 00bh,00eh	; 7bd8
	defw 0392ch,0802ch,03921h,0838ch	; 7bda
	defb 007h	; 7be2
	defw 07cc6h	; 7be3
	defb 0fch,03fh	; 7be5
	defb 00ch,010h	; 7be7
	defw 0390ch,080c6h,03900h,08426h	; 7be9
	defb 008h	; 7bf1
	defw 07cb6h	; 7bf2  -> DATA_bordes_muro
	defb 000h,000h	; 7bf4

; ----------------------------------------------------------------------
; DATOS colores_muro_2: Desde la segunda vuelta: cuatro juegos de 24 colores
;   0x7bf6..0x7c56  (96 bytes)
DATA_colores_muro_2:
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7bf6  @@@@@@@@
	defb 043h,043h,043h,043h,043h,043h,043h,043h	; 7bfe  CCCCCCCC
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 7c06  JJJJJJJJ
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7c0e  @@@@@@@@
	defb 042h,042h,042h,042h,042h,042h,042h,042h	; 7c16  BBBBBBBB
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 7c1e  JJJJJJJJ
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7c26  @@@@@@@@
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 7c2e  LLLLLLLL
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 7c36  JJJJJJJJ
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7c3e  @@@@@@@@
	defb 042h,042h,042h,042h,042h,042h,042h,042h	; 7c46  BBBBBBBB
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 7c4e  JJJJJJJJ

; ----------------------------------------------------------------------
; DATOS colores_muro_1: La primera vuelta: cuatro juegos de 24
;   0x7c56..0x7cb6  (96 bytes)
DATA_colores_muro_1:
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7c56  @@@@@@@@
	defb 043h,043h,043h,043h,043h,043h,043h,043h	; 7c5e  CCCCCCCC
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 7c66  LLLLLLLL
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7c6e  @@@@@@@@
	defb 042h,042h,042h,042h,042h,042h,042h,042h	; 7c76  BBBBBBBB
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 7c7e  LLLLLLLL
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7c86  @@@@@@@@
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 7c8e  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 7c96  LLLLLLLL
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 7c9e  @@@@@@@@
	defb 042h,042h,042h,042h,042h,042h,042h,042h	; 7ca6  BBBBBBBB
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 7cae  LLLLLLLL

; ----------------------------------------------------------------------
; DATOS bordes_muro: Once parejas de caracteres: el borde de arriba del muro
;   0x7cb6..0x7d66  (176 bytes)
DATA_bordes_muro:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 7cb6  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 7cbe  ........
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 7cc6  ........
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 7cce  ????????
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 7cd6  ........
	defb 00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 7cde  ........
	defb 000h,000h,000h,000h,000h,080h,080h,080h	; 7ce6  ........
	defb 000h,000h,000h,000h,000h,001h,001h,001h	; 7cee  ........
	defb 0c0h,0f0h,0f8h,0fch,0fch,0fch,0fch,0fch	; 7cf6  ........
	defb 003h,00fh,01fh,03fh,03fh,03fh,03fh,03fh	; 7cfe  ...?????
	defb 0c0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 7d06  ........
	defb 003h,007h,007h,007h,007h,007h,007h,007h	; 7d0e  ........
	defb 000h,000h,080h,0e0h,0f0h,0f0h,0f0h,0f0h	; 7d16  ........
	defb 000h,000h,001h,007h,00fh,00fh,00fh,00fh	; 7d1e  ........
	defb 0fch,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 7d26  ........
	defb 03fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh	; 7d2e  ?.......
	defb 000h,000h,000h,000h,000h,0c0h,0e0h,0e0h	; 7d36  ........
	defb 000h,000h,000h,000h,000h,003h,007h,007h	; 7d3e  ........
	defb 000h,000h,080h,080h,080h,080h,080h,080h	; 7d46  ........
	defb 000h,000h,001h,001h,001h,001h,001h,001h	; 7d4e  ........
	defb 000h,000h,000h,000h,000h,080h,080h,080h	; 7d56  ........
	defb 000h,000h,000h,000h,000h,001h,001h,001h	; 7d5e  ........

; ----------------------------------------------------------------------
; DATOS giros_largos: Tres listas de 32 giros (se usan 24), entrando por el
;   borde al que se va: tipos 9, A y B
;   0x7d66..0x7dc6  (96 bytes)
DATA_giros_largos:
	defb 000h,000h,001h,000h,000h,000h,002h,000h,000h,001h,000h,001h,000h,000h,002h,000h	; 7d66  ................
	defb 002h,000h,002h,000h,002h,000h,001h,000h,000h,001h,000h,000h,001h,000h,000h,001h	; 7d76  ................
	defb 000h,000h,000h,000h,001h,001h,001h,001h,000h,000h,001h,000h,000h,000h,002h,000h	; 7d86  ................
	defb 002h,000h,002h,002h,002h,002h,002h,000h,000h,001h,001h,001h,001h,000h,000h,002h	; 7d96  ................
	defb 000h,000h,000h,002h,000h,000h,002h,000h,000h,002h,000h,000h,002h,000h,000h,001h	; 7da6  ................
	defb 000h,000h,001h,000h,000h,001h,000h,000h,000h,000h,002h,000h,001h,000h,000h,001h	; 7db6  ................

; ----------------------------------------------------------------------
; DATOS giros_cortos: Otras tres, entrando por los otros bordes
;   0x7dc6..0x7e26  (96 bytes)
DATA_giros_cortos:
	defb 000h,000h,002h,000h,000h,000h,001h,000h,000h,002h,000h,002h,000h,000h,001h,000h	; 7dc6  ................
	defb 001h,000h,001h,000h,001h,000h,002h,000h,000h,002h,000h,000h,002h,000h,000h,002h	; 7dd6  ................
	defb 000h,000h,000h,000h,002h,002h,002h,002h,000h,000h,002h,000h,000h,000h,001h,000h	; 7de6  ................
	defb 001h,000h,001h,001h,001h,001h,001h,000h,000h,002h,002h,002h,002h,000h,000h,001h	; 7df6  ................
	defb 000h,000h,000h,001h,000h,000h,001h,000h,000h,001h,000h,000h,001h,000h,000h,002h	; 7e06  ................
	defb 000h,000h,002h,000h,000h,002h,000h,000h,000h,000h,001h,000h,002h,000h,000h,002h	; 7e16  ................

; ----------------------------------------------------------------------
; DATOS muro_derecho: La mitad derecha de los diecisiete tamanos, fila a fila
;   0x7e26..0x8186  (864 bytes)
DATA_muro_derecho:
	defb 060h,082h,060h,062h,082h,080h,060h,062h,082h,080h,060h,062h,065h,064h,07dh,07eh	; 7e26  `.`b..`b..`bed}~
	defb 082h,080h,060h,060h,062h,065h,065h,064h,07dh,07dh,07eh,082h,082h,080h,060h,060h	; 7e36  ..``beed}}~...``
	defb 062h,065h,065h,064h,07dh,07dh,07eh,082h,082h,080h,060h,060h,062h,065h,065h,064h	; 7e46  beed}}~...``beed
	defb 07dh,07dh,07eh,082h,082h,080h,060h,060h,060h,062h,065h,065h,065h,064h,065h,065h	; 7e56  }}~...```beeedee
	defb 065h,064h,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07eh,082h,082h,082h,080h,060h,060h	; 7e66  ed}}}~}}}~....``
	defb 060h,060h,062h,065h,065h,065h,065h,064h,065h,065h,065h,065h,064h,07dh,07dh,07dh	; 7e76  ``beeeedeeeed}}}
	defb 07dh,07eh,07dh,07dh,07dh,07dh,07eh,082h,082h,082h,082h,080h,060h,060h,060h,060h	; 7e86  }~}}}}~.....````
	defb 062h,065h,065h,065h,065h,064h,065h,065h,065h,065h,064h,065h,065h,065h,065h,064h	; 7e96  beeeedeeeedeeeed
	defb 07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07eh,082h	; 7ea6  }}}}~}}}}~}}}}~.
	defb 082h,082h,082h,080h,060h,060h,060h,060h,060h,062h,065h,065h,065h,065h,065h,064h	; 7eb6  ....`````beeeeed
	defb 065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,064h,07dh,07dh,07dh,07dh	; 7ec6  eeeeedeeeeed}}}}
	defb 07dh,07eh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07eh,082h,082h	; 7ed6  }~}}}}}~}}}}}~..
	defb 082h,082h,082h,080h,060h,060h,060h,060h,060h,062h,065h,065h,065h,065h,065h,064h	; 7ee6  ....`````beeeeed
	defb 065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,064h,07dh,07dh,07dh,07dh	; 7ef6  eeeeedeeeeed}}}}
	defb 07dh,07eh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07eh,082h,082h	; 7f06  }~}}}}}~}}}}}~..
	defb 082h,082h,082h,080h,060h,060h,060h,060h,060h,060h,062h,065h,065h,065h,065h,065h	; 7f16  ....``````beeeee
	defb 065h,064h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,064h	; 7f26  edeeeeeedeeeeeed
	defb 065h,065h,065h,065h,065h,065h,064h,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh	; 7f36  eeeeeed}}}}}}~}}
	defb 07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh	; 7f46  }}}}~}}}}}}~}}}}
	defb 07dh,07dh,07eh,082h,082h,082h,082h,082h,082h,080h,060h,060h,060h,060h,060h,060h	; 7f56  }}~.......``````
	defb 060h,062h,065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h	; 7f66  `beeeeeeedeeeeee
	defb 065h,064h,065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h	; 7f76  edeeeeeeedeeeeee
	defb 065h,064h,065h,065h,065h,065h,065h,065h,065h,064h,07dh,07dh,07dh,07dh,07dh,07dh	; 7f86  edeeeeeeed}}}}}}
	defb 07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh	; 7f96  }~}}}}}}}~}}}}}}
	defb 07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh	; 7fa6  }~}}}}}}}~}}}}}}
	defb 07dh,07eh,082h,082h,082h,082h,082h,082h,082h,080h,060h,060h,060h,060h,060h,060h	; 7fb6  }~........``````
	defb 060h,060h,062h,065h,065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h	; 7fc6  ``beeeeeeeedeeee
	defb 065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,065h,065h,064h,065h,065h	; 7fd6  eeeedeeeeeeeedee
	defb 065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,065h,065h,064h	; 7fe6  eeeeeedeeeeeeeed
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh	; 7ff6  }}}}}}}}~}}}}}}}
	defb 07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh	; 8006  }~}}}}}}}}~}}}}}
	defb 07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,082h,082h,082h	; 8016  }}}~}}}}}}}}~...
	defb 082h,082h,082h,082h,082h,080h,060h,060h,060h,060h,060h,060h,060h,060h,060h,060h	; 8026  ......``````````
	defb 062h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h	; 8036  beeeeeeeeeedeeee
	defb 065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,065h,065h,065h	; 8046  eeeeeedeeeeeeeee
	defb 065h,064h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h	; 8056  edeeeeeeeeeedeee
	defb 065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,065h,065h	; 8066  eeeeeeedeeeeeeee
	defb 065h,065h,064h,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh	; 8076  eed}}}}}}}}}}~}}
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh	; 8086  }}}}}}}}~}}}}}}}
	defb 07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh	; 8096  }}}~}}}}}}}}}}~}
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh	; 80a6  }}}}}}}}}~}}}}}}
	defb 07dh,07dh,07dh,07dh,07eh,082h,082h,082h,082h,082h,082h,082h,082h,082h,082h,080h	; 80b6  }}}}~...........
	defb 060h,060h,060h,060h,060h,060h,060h,060h,060h,060h,060h,062h,065h,065h,065h,065h	; 80c6  ```````````beeee
	defb 065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,065h,065h	; 80d6  eeeeeeedeeeeeeee
	defb 065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,064h	; 80e6  eeedeeeeeeeeeeed
	defb 065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h	; 80f6  eeeeeeeeeeedeeee
	defb 065h,065h,065h,065h,065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,065h,065h	; 8106  eeeeeeedeeeeeeee
	defb 065h,065h,065h,064h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,064h	; 8116  eeedeeeeeeeeeeed
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh	; 8126  }}}}}}}}}}}~}}}}
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh	; 8136  }}}}}}}~}}}}}}}}
	defb 07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh	; 8146  }}}~}}}}}}}}}}}~
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh	; 8156  }}}}}}}}}}}~}}}}
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07eh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh	; 8166  }}}}}}}~}}}}}}}}
	defb 07dh,07dh,07dh,07eh,082h,082h,082h,082h,082h,082h,082h,082h,082h,082h,082h,080h	; 8176  }}}~............

; ----------------------------------------------------------------------
; DATOS muro_izquierdo: La izquierda
;   0x8186..0x84e6  (864 bytes)
DATA_muro_izquierdo:
	defb 060h,082h,061h,060h,081h,082h,061h,060h,081h,082h,061h,060h,063h,065h,07fh,07dh	; 8186  `.a`..a`..a`ce.}
	defb 081h,082h,061h,060h,060h,063h,065h,065h,07fh,07dh,07dh,081h,082h,082h,061h,060h	; 8196  ..a``cee.}}...a`
	defb 060h,063h,065h,065h,07fh,07dh,07dh,081h,082h,082h,061h,060h,060h,063h,065h,065h	; 81a6  `cee.}}...a``cee
	defb 07fh,07dh,07dh,081h,082h,082h,061h,060h,060h,060h,063h,065h,065h,065h,063h,065h	; 81b6  .}}...a```ceeece
	defb 065h,065h,07fh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,081h,082h,082h,082h,061h,060h	; 81c6  ee.}}}.}}}....a`
	defb 060h,060h,060h,063h,065h,065h,065h,065h,063h,065h,065h,065h,065h,07fh,07dh,07dh	; 81d6  ```ceeeeceeee.}}
	defb 07dh,07dh,07fh,07dh,07dh,07dh,07dh,081h,082h,082h,082h,082h,061h,060h,060h,060h	; 81e6  }}.}}}}.....a```
	defb 060h,063h,065h,065h,065h,065h,063h,065h,065h,065h,065h,063h,065h,065h,065h,065h	; 81f6  `ceeeeceeeeceeee
	defb 07fh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,081h	; 8206  .}}}}.}}}}.}}}}.
	defb 082h,082h,082h,082h,061h,060h,060h,060h,060h,060h,063h,065h,065h,065h,065h,065h	; 8216  ....a`````ceeeee
	defb 063h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,07fh,07dh,07dh,07dh	; 8226  ceeeeeceeeee.}}}
	defb 07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,081h,082h	; 8236  }}.}}}}}.}}}}}..
	defb 082h,082h,082h,082h,061h,060h,060h,060h,060h,060h,063h,065h,065h,065h,065h,065h	; 8246  ....a`````ceeeee
	defb 063h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,07fh,07dh,07dh,07dh	; 8256  ceeeeeceeeee.}}}
	defb 07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,081h,082h	; 8266  }}.}}}}}.}}}}}..
	defb 082h,082h,082h,082h,061h,060h,060h,060h,060h,060h,060h,063h,065h,065h,065h,065h	; 8276  ....a``````ceeee
	defb 065h,065h,063h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h	; 8286  eeceeeeeeceeeeee
	defb 063h,065h,065h,065h,065h,065h,065h,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh	; 8296  ceeeeee.}}}}}}.}
	defb 07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh	; 82a6  }}}}}.}}}}}}.}}}
	defb 07dh,07dh,07dh,081h,082h,082h,082h,082h,082h,082h,061h,060h,060h,060h,060h,060h	; 82b6  }}}.......a`````
	defb 060h,060h,063h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h	; 82c6  ``ceeeeeeeceeeee
	defb 065h,065h,063h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h	; 82d6  eeceeeeeeeceeeee
	defb 065h,065h,063h,065h,065h,065h,065h,065h,065h,065h,07fh,07dh,07dh,07dh,07dh,07dh	; 82e6  eeceeeeeee.}}}}}
	defb 07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh	; 82f6  }}.}}}}}}}.}}}}}
	defb 07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh	; 8306  }}.}}}}}}}.}}}}}
	defb 07dh,07dh,081h,082h,082h,082h,082h,082h,082h,082h,061h,060h,060h,060h,060h,060h	; 8316  }}........a`````
	defb 060h,060h,060h,063h,065h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h	; 8326  ```ceeeeeeeeceee
	defb 065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h,065h,065h,063h,065h	; 8336  eeeeeceeeeeeeece
	defb 065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h,065h,065h	; 8346  eeeeeeeceeeeeeee
	defb 07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh	; 8356  .}}}}}}}}.}}}}}}
	defb 07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh	; 8366  }}.}}}}}}}}.}}}}
	defb 07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,081h,082h,082h	; 8376  }}}}.}}}}}}}}...
	defb 082h,082h,082h,082h,082h,082h,061h,060h,060h,060h,060h,060h,060h,060h,060h,060h	; 8386  ......a`````````
	defb 060h,063h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h	; 8396  `ceeeeeeeeeeceee
	defb 065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h,065h,065h	; 83a6  eeeeeeeceeeeeeee
	defb 065h,065h,063h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h	; 83b6  eeceeeeeeeeeecee
	defb 065h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h,065h	; 83c6  eeeeeeeeceeeeeee
	defb 065h,065h,065h,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh	; 83d6  eee.}}}}}}}}}}.}
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh	; 83e6  }}}}}}}}}.}}}}}}
	defb 07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh	; 83f6  }}}}.}}}}}}}}}}.
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh	; 8406  }}}}}}}}}}.}}}}}
	defb 07dh,07dh,07dh,07dh,07dh,081h,082h,082h,082h,082h,082h,082h,082h,082h,082h,082h	; 8416  }}}}}...........
	defb 061h,060h,060h,060h,060h,060h,060h,060h,060h,060h,060h,060h,063h,065h,065h,065h	; 8426  a```````````ceee
	defb 065h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h,065h	; 8436  eeeeeeeeceeeeeee
	defb 065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h	; 8446  eeeeceeeeeeeeeee
	defb 063h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h	; 8456  ceeeeeeeeeeeceee
	defb 065h,065h,065h,065h,065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h,065h	; 8466  eeeeeeeeceeeeeee
	defb 065h,065h,065h,065h,063h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h,065h	; 8476  eeeeceeeeeeeeeee
	defb 07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh	; 8486  .}}}}}}}}}}}.}}}
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh	; 8496  }}}}}}}}.}}}}}}}
	defb 07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh	; 84a6  }}}}.}}}}}}}}}}}
	defb 07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh	; 84b6  .}}}}}}}}}}}.}}}
	defb 07dh,07dh,07dh,07dh,07dh,07dh,07dh,07dh,07fh,07dh,07dh,07dh,07dh,07dh,07dh,07dh	; 84c6  }}}}}}}}.}}}}}}}
	defb 07dh,07dh,07dh,07dh,081h,082h,082h,082h,082h,082h,082h,082h,082h,082h,082h,082h	; 84d6  }}}}............

; ----------------------------------------------------------------------
; DATOS tira_84E6: 2 columnas, 16 filas
;   0x84e6..0x8506  (32 bytes)

; ----------------------------------------------------------------------
; =====  El fondo que tapaba el muro, por tiras  =====
; ----------------------------------------------------------------------
DATA_tira_84E6:
	defb 000h,000h	; 84e6
	defb 000h,000h	; 84e8
	defb 000h,000h	; 84ea
	defb 000h,000h	; 84ec
	defb 000h,000h	; 84ee
	defb 000h,000h	; 84f0
	defb 000h,033h	; 84f2
	defb 03ah,038h	; 84f4
	defb 037h,039h	; 84f6
	defb 036h,038h	; 84f8
	defb 03fh,03fh	; 84fa
	defb 040h,040h	; 84fc
	defb 049h,049h	; 84fe
	defb 04ah,04ah	; 8500
	defb 053h,053h	; 8502
	defb 054h,054h	; 8504

; ----------------------------------------------------------------------
; DATOS tira_8506: 4 columnas
;   0x8506..0x8546  (64 bytes)
DATA_tira_8506:
	defb 000h,000h,000h,000h	; 8506
	defb 000h,000h,000h,000h	; 850a
	defb 000h,000h,000h,000h	; 850e
	defb 000h,000h,000h,000h	; 8512
	defb 000h,000h,033h,034h	; 8516
	defb 000h,037h,038h,030h	; 851a
	defb 034h,030h,04fh,051h	; 851e
	defb 04dh,04eh,050h,052h	; 8522
	defb 06bh,06ch,06dh,06fh	; 8526
	defb 03ah,030h,06eh,070h	; 852a
	defb 03fh,041h,043h,030h	; 852e
	defb 040h,040h,042h,044h	; 8532
	defb 049h,049h,049h,049h	; 8536
	defb 04ah,04ah,04ah,04ah	; 853a
	defb 053h,053h,053h,053h	; 853e
	defb 054h,054h,054h,054h	; 8542

; ----------------------------------------------------------------------
; DATOS tira_8546: 6 columnas
;   0x8546..0x85a6  (96 bytes)
DATA_tira_8546:
	defb 000h,000h,000h,000h,033h,034h	; 8546
	defb 000h,000h,000h,037h,038h,030h	; 854c
	defb 000h,033h,034h,030h,030h,030h	; 8552
	defb 037h,038h,030h,030h,030h,030h	; 8558
	defb 030h,030h,030h,030h,05bh,05dh	; 855e
	defb 030h,055h,057h,059h,05ch,05eh	; 8564
	defb 053h,056h,058h,05ah,05ch,05eh	; 856a
	defb 054h,056h,058h,05ah,05ch,05eh	; 8570
	defb 071h,073h,075h,077h,079h,07bh	; 8576
	defb 072h,073h,075h,077h,079h,07bh	; 857c
	defb 030h,074h,076h,078h,079h,07bh	; 8582
	defb 030h,030h,030h,030h,07ah,07ch	; 8588
	defb 04bh,04dh,030h,030h,030h,030h	; 858e
	defb 04ah,04ch,04eh,030h,030h,030h	; 8594
	defb 053h,053h,053h,055h,057h,030h	; 859a
	defb 054h,054h,054h,054h,056h,058h	; 85a0

; ----------------------------------------------------------------------
; DATOS tira_85A6: 2 columnas
;   0x85a6..0x85c6  (32 bytes)
DATA_tira_85A6:
	defb 000h,000h	; 85a6
	defb 000h,000h	; 85a8
	defb 000h,000h	; 85aa
	defb 000h,000h	; 85ac
	defb 000h,000h	; 85ae
	defb 000h,000h	; 85b0
	defb 032h,000h	; 85b2
	defb 035h,039h	; 85b4
	defb 031h,033h	; 85b6
	defb 034h,036h	; 85b8
	defb 03fh,03fh	; 85ba
	defb 040h,040h	; 85bc
	defb 049h,049h	; 85be
	defb 04ah,04ah	; 85c0
	defb 053h,053h	; 85c2
	defb 054h,054h	; 85c4

; ----------------------------------------------------------------------
; DATOS tira_85C6: 4 columnas
;   0x85c6..0x8606  (64 bytes)
DATA_tira_85C6:
	defb 000h,000h,000h,000h	; 85c6
	defb 000h,000h,000h,000h	; 85ca
	defb 000h,000h,000h,000h	; 85ce
	defb 000h,000h,000h,000h	; 85d2
	defb 031h,032h,000h,000h	; 85d6
	defb 030h,035h,036h,000h	; 85da
	defb 047h,049h,030h,031h	; 85de
	defb 048h,04ah,04bh,04ch	; 85e2
	defb 065h,067h,069h,06ah	; 85e6
	defb 066h,068h,030h,032h	; 85ea
	defb 030h,03bh,03dh,03fh	; 85ee
	defb 03ch,03eh,040h,040h	; 85f2
	defb 049h,049h,049h,049h	; 85f6
	defb 04ah,04ah,04ah,04ah	; 85fa
	defb 053h,053h,053h,053h	; 85fe
	defb 054h,054h,054h,054h	; 8602

; ----------------------------------------------------------------------
; DATOS tira_8606: 6 columnas
;   0x8606..0x8666  (96 bytes)
DATA_tira_8606:
	defb 031h,032h,000h,000h,000h,000h	; 8606
	defb 030h,035h,036h,000h,000h,000h	; 860c
	defb 030h,030h,030h,031h,032h,000h	; 8612
	defb 030h,030h,030h,030h,035h,036h	; 8618
	defb 03bh,03dh,030h,030h,030h,030h	; 861e
	defb 03ch,03eh,03fh,041h,043h,030h	; 8624
	defb 03ch,03eh,040h,042h,044h,045h	; 862a
	defb 03ch,03eh,040h,042h,044h,046h	; 8630
	defb 059h,05bh,05dh,05fh,061h,063h	; 8636
	defb 059h,05bh,05dh,05fh,061h,064h	; 863c
	defb 059h,05bh,05eh,060h,062h,030h	; 8642
	defb 05ah,05ch,030h,030h,030h,030h	; 8648
	defb 030h,030h,030h,030h,045h,047h	; 864e
	defb 030h,030h,030h,046h,048h,04ah	; 8654
	defb 030h,04fh,051h,053h,053h,053h	; 865a
	defb 050h,052h,054h,054h,054h,054h	; 8660

; ----------------------------------------------------------------------
; DATOS tira_8666: Un caracter por fila, para el muro entero
;   0x8666..0x8676  (16 bytes)
DATA_tira_8666:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,035h,036h,03fh,040h,049h,04ah,053h,054h	; 8666  ........56?@IJST

; ----------------------------------------------------------------------
; DATOS nodriza_1: 1 x 1
;   0x8676..0x8677  (1 bytes)

; ----------------------------------------------------------------------
; =====  La nave nodriza  =====
; ----------------------------------------------------------------------
DATA_nodriza_1:
	defb 0c3h	; 8676

; ----------------------------------------------------------------------
; DATOS nodriza_2: 2 x 1
;   0x8677..0x8679  (2 bytes)
DATA_nodriza_2:
	defb 0c4h,0c5h	; 8677

; ----------------------------------------------------------------------
; DATOS nodriza_3: 4 x 2
;   0x8679..0x8681  (8 bytes)
DATA_nodriza_3:
	defb 0c6h,0c7h,0c8h,0c9h	; 8679
	defb 0cah,0cbh,0cch,0cdh	; 867d

; ----------------------------------------------------------------------
; DATOS nodriza_4: 6 x 3
;   0x8681..0x8693  (18 bytes)
DATA_nodriza_4:
	defb 0ceh,0cfh,0d0h,0d1h,0d2h,0d3h	; 8681
	defb 0d4h,0d5h,0d6h,0d7h,0d8h,0d9h	; 8687
	defb 0dah,0dbh,0dch,0ddh,0deh,0dfh	; 868d

; ----------------------------------------------------------------------
; DATOS nodriza_5: 10 x 4, con una columna en blanco a cada lado
;   0x8693..0x86bb  (40 bytes)
DATA_nodriza_5:
	defb 000h,0e0h,0e1h,0e2h,0e3h,0e4h,0e5h,0e6h,0e7h,000h	; 8693  ..........
	defb 000h,0e8h,0e9h,0eah,0ebh,0ech,0edh,0eeh,0efh,000h	; 869d  ..........
	defb 000h,0f0h,0f1h,0f2h,0f3h,0f4h,0f5h,0f6h,0f7h,000h	; 86a7  ..........
	defb 000h,0f8h,0f9h,0fah,0fbh,0fch,0fdh,0feh,0ffh,000h	; 86b1  ..........

; ----------------------------------------------------------------------
; DATOS punto_roto: 2 x 2: lo que tapa cada punto destruido
;   0x86bb..0x86bf  (4 bytes)
DATA_punto_roto:
	defb 09ch,09dh	; 86bb
	defb 09eh,09fh	; 86bd

; ----------------------------------------------------------------------
; DATOS estallido: 8 x 4: la explosion final
;   0x86bf..0x86df  (32 bytes)
DATA_estallido:
	defb 0a0h,0a1h,0a2h,0a3h,0a4h,0a5h,0a6h,0a7h	; 86bf  ........
	defb 0a8h,0a9h,0aah,0abh,0ach,0adh,0aeh,0afh	; 86c7  ........
	defb 0b0h,0b1h,0b2h,0b3h,0b4h,0b5h,0b6h,0b7h	; 86cf  ........
	defb 0b8h,0b9h,0bah,0bbh,0bch,0bdh,0beh,0bfh	; 86d7  ........

; ----------------------------------------------------------------------
; DATOS resto_nave: Tres punteros a los dibujos de la nave; no los lee nadie:
;   el codigo usa las direcciones
;   0x86df..0x86e5  (6 bytes)

; ----------------------------------------------------------------------
; =====  Los dibujos de cada objeto  =====
; ----------------------------------------------------------------------
DATA_resto_nave:
	defw 086e5h,086eah,086efh	; 86df  -> DATA_nave_recta DATA_nave_derecha DATA_nave_izquierda

; ----------------------------------------------------------------------
; DATOS nave_recta: Tres sprites
;   0x86e5..0x86ea  (5 bytes)
DATA_nave_recta:
	defb 003h,008h,000h,004h,000h	; 86e5

; ----------------------------------------------------------------------
; DATOS nave_derecha: Tres sprites
;   0x86ea..0x86ef  (5 bytes)
DATA_nave_derecha:
	defb 003h,014h,00ch,010h,000h	; 86ea

; ----------------------------------------------------------------------
; DATOS nave_izquierda: Tres sprites
;   0x86ef..0x86f4  (5 bytes)
DATA_nave_izquierda:
	defb 003h,020h,018h,01ch,000h	; 86ef

; ----------------------------------------------------------------------
; DATOS despegue: Cinco dibujos, de tres sprites a uno
;   0x86f4..0x8705  (17 bytes)
DATA_despegue:
	defb 003h,0c8h,0c0h,0c4h,000h	; 86f4
	defb 001h,0cch,002h	; 86f9
	defb 001h,0d0h,000h	; 86fc
	defb 001h,0d4h,000h	; 86ff
	defb 001h,0d8h,000h	; 8702

; ----------------------------------------------------------------------
; DATOS nave_16: La nave del espacio, un patron por rumbo
;   0x8705..0x8715  (16 bytes)
DATA_nave_16:
	defb 000h,004h,008h,00ch,010h,014h,018h,01ch,020h,024h,028h,02ch,030h,034h,038h,03ch	; 8705  ........ $(,048<

; ----------------------------------------------------------------------
; DATOS dibujos_5: Tipo 5: seis punteros y sus listas (cuantos, patrones y si
;   es ancha)
;   0x8715..0x8735  (32 bytes)
DATA_dibujos_5:
	defw 08721h,08724h,08727h,0872ah,0872eh,08732h	; 8715
	defb 001h,074h,000h	; 8721
	defb 001h,078h,000h	; 8724
	defb 001h,07ch,000h	; 8727
	defb 002h,080h,084h,001h	; 872a
	defb 002h,088h,08ch,001h	; 872e
	defb 000h,000h,000h	; 8732

; ----------------------------------------------------------------------
; DATOS dibujos_6: Tipo 6
;   0x8735..0x8755  (32 bytes)
DATA_dibujos_6:
	defw 08741h,08744h,08747h,0874ah,0874eh,08752h	; 8735
	defb 001h,090h,000h	; 8741
	defb 001h,094h,000h	; 8744
	defb 001h,098h,000h	; 8747
	defb 002h,09ch,0a0h,001h	; 874a
	defb 002h,0a4h,0a8h,001h	; 874e
	defb 000h,000h,000h	; 8752

; ----------------------------------------------------------------------
; DATOS dibujos_7: Tipo 7
;   0x8755..0x8775  (32 bytes)
DATA_dibujos_7:
	defw 08761h,08764h,08767h,0876ah,0876eh,08772h	; 8755
	defb 001h,0dch,000h	; 8761
	defb 001h,0e0h,000h	; 8764
	defb 001h,0e4h,000h	; 8767
	defb 002h,0e8h,0ech,001h	; 876a
	defb 002h,0f0h,0f4h,001h	; 876e
	defb 000h,000h,000h	; 8772

; ----------------------------------------------------------------------
; DATOS resto_patrones: Cinco parejas de patron y color, B4 B0 A8 B0 B4:
;   ninguna instruccion las apunta
;   0x8775..0x877f  (10 bytes)
DATA_resto_patrones:
	defb 0b4h,009h	; 8775
	defb 0b0h,00bh	; 8777
	defb 0a8h,00fh	; 8779
	defb 0b0h,00bh	; 877b
	defb 0b4h,009h	; 877d

; ----------------------------------------------------------------------
; DATOS explosiones: Tres punteros, y tres animaciones: cuadros, cuantos y
;   tres parejas de patron y color
;   0x877f..0x879d  (30 bytes)
DATA_explosiones:
	defw 08785h,0878dh,08795h	; 877f
	defb 005h,003h,050h,00bh,054h,009h,050h,00fh	; 8785  ..P.T.P.
	defb 005h,003h,058h,00bh,05ch,009h,058h,00fh	; 878d  ..X.\.X.
	defb 005h,003h,060h,00bh,064h,006h,060h,00fh	; 8795  ..`.d.`.

; ----------------------------------------------------------------------
; DATOS bordes_16: A donde va el tiro del espacio por cada rumbo: linea y
;   columna. La ultima es 08 38; lo regular seria 08 30
;   0x879d..0x87bd  (32 bytes)
DATA_bordes_16:
	defb 008h,058h	; 879d
	defb 008h,080h	; 879f
	defb 008h,0a8h	; 87a1
	defb 030h,0a8h	; 87a3
	defb 058h,0a8h	; 87a5
	defb 080h,0a8h	; 87a7
	defb 0a8h,0a8h	; 87a9
	defb 0a8h,080h	; 87ab
	defb 0a8h,058h	; 87ad
	defb 0a8h,030h	; 87af
	defb 0a8h,008h	; 87b1
	defb 080h,008h	; 87b3
	defb 058h,008h	; 87b5
	defb 030h,008h	; 87b7
	defb 008h,008h	; 87b9
	defb 008h,038h	; 87bb

; ----------------------------------------------------------------------
; DATOS dibujos_tiro: Del mas lejano al mas cercano
;   0x87bd..0x87c3  (6 bytes)
DATA_dibujos_tiro:
	defb 034h,034h,030h,02ch,028h,024h	; 87bd

; ----------------------------------------------------------------------
; DATOS tiempos_tiro: Por los pasos que hay hasta el destino: cuadros por paso
;   y cuadros por dibujo
;   0x87c3..0x8813  (80 bytes)
DATA_tiempos_tiro:
	defb 00ah,008h	; 87c3
	defb 00ah,008h	; 87c5
	defb 00ah,008h	; 87c7
	defb 00ah,008h	; 87c9
	defb 00ah,007h	; 87cb
	defb 00ah,007h	; 87cd
	defb 004h,007h	; 87cf
	defb 004h,007h	; 87d1
	defb 004h,007h	; 87d3
	defb 004h,007h	; 87d5
	defb 003h,007h	; 87d7
	defb 003h,006h	; 87d9
	defb 003h,006h	; 87db
	defb 002h,006h	; 87dd
	defb 002h,006h	; 87df
	defb 002h,006h	; 87e1
	defb 002h,006h	; 87e3
	defb 002h,007h	; 87e5
	defb 002h,007h	; 87e7
	defb 002h,007h	; 87e9
	defb 002h,007h	; 87eb
	defb 002h,007h	; 87ed
	defb 002h,007h	; 87ef
	defb 001h,005h	; 87f1
	defb 001h,005h	; 87f3
	defb 001h,005h	; 87f5
	defb 001h,005h	; 87f7
	defb 001h,005h	; 87f9
	defb 001h,006h	; 87fb
	defb 001h,006h	; 87fd
	defb 001h,006h	; 87ff
	defb 001h,006h	; 8801
	defb 001h,006h	; 8803
	defb 001h,006h	; 8805
	defb 001h,006h	; 8807
	defb 001h,006h	; 8809
	defb 001h,006h	; 880b
	defb 001h,006h	; 880d
	defb 001h,006h	; 880f
	defb 001h,006h	; 8811

; ----------------------------------------------------------------------
; DATOS tiempos_suelto: Lo mismo para el obstaculo y el deposito; son los
;   mismos numeros
;   0x8813..0x8863  (80 bytes)
DATA_tiempos_suelto:
	defb 00ah,008h	; 8813
	defb 00ah,008h	; 8815
	defb 00ah,008h	; 8817
	defb 00ah,008h	; 8819
	defb 00ah,007h	; 881b
	defb 00ah,007h	; 881d
	defb 004h,007h	; 881f
	defb 004h,007h	; 8821
	defb 004h,007h	; 8823
	defb 004h,007h	; 8825
	defb 003h,007h	; 8827
	defb 003h,006h	; 8829
	defb 003h,006h	; 882b
	defb 002h,006h	; 882d
	defb 002h,006h	; 882f
	defb 002h,006h	; 8831
	defb 002h,006h	; 8833
	defb 002h,007h	; 8835
	defb 002h,007h	; 8837
	defb 002h,007h	; 8839
	defb 002h,007h	; 883b
	defb 002h,007h	; 883d
	defb 002h,007h	; 883f
	defb 001h,005h	; 8841
	defb 001h,005h	; 8843
	defb 001h,005h	; 8845
	defb 001h,005h	; 8847
	defb 001h,005h	; 8849
	defb 001h,006h	; 884b
	defb 001h,006h	; 884d
	defb 001h,006h	; 884f
	defb 001h,006h	; 8851
	defb 001h,006h	; 8853
	defb 001h,006h	; 8855
	defb 001h,006h	; 8857
	defb 001h,006h	; 8859
	defb 001h,006h	; 885b
	defb 001h,006h	; 885d
	defb 001h,006h	; 885f
	defb 001h,006h	; 8861

; ----------------------------------------------------------------------
; DATOS camino_0: Camino 0, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8863..0x8887  (36 bytes)

; ----------------------------------------------------------------------
; =====  Los caminos de las naves  =====
; ----------------------------------------------------------------------
DATA_camino_0:
	defb 004h,010h,090h,000h,090h,000h	; 8863
	defb 004h,002h,005h,000h,085h,080h	; 8869
	defb 003h,003h,003h,000h,083h,080h	; 886f
	defb 002h,004h,002h,000h,082h,000h	; 8875
	defb 001h,006h,001h,000h,081h,000h	; 887b
	defb 000h,006h,000h,080h,080h,080h	; 8881

; ----------------------------------------------------------------------
; DATOS camino_1: Camino 1, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8887..0x88ab  (36 bytes)
DATA_camino_1:
	defb 004h,010h,090h,000h,088h,000h	; 8887
	defb 004h,002h,005h,000h,082h,080h	; 888d
	defb 003h,003h,003h,000h,081h,080h	; 8893
	defb 002h,004h,002h,000h,081h,000h	; 8899
	defb 001h,006h,001h,000h,080h,080h	; 889f
	defb 000h,006h,000h,080h,080h,040h	; 88a5

; ----------------------------------------------------------------------
; DATOS camino_2: Camino 2, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x88ab..0x88cf  (36 bytes)
DATA_camino_2:
	defb 004h,010h,090h,000h,000h,000h	; 88ab
	defb 004h,002h,005h,000h,000h,000h	; 88b1
	defb 003h,003h,003h,000h,000h,000h	; 88b7
	defb 002h,008h,002h,000h,000h,000h	; 88bd
	defb 001h,006h,001h,000h,000h,000h	; 88c3
	defb 000h,006h,000h,080h,000h,000h	; 88c9

; ----------------------------------------------------------------------
; DATOS camino_3: Camino 3, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x88cf..0x88f3  (36 bytes)
DATA_camino_3:
	defb 004h,010h,090h,000h,008h,000h	; 88cf
	defb 004h,002h,005h,000h,002h,080h	; 88d5
	defb 003h,003h,003h,000h,001h,080h	; 88db
	defb 002h,004h,002h,000h,001h,000h	; 88e1
	defb 001h,006h,000h,080h,000h,040h	; 88e7
	defb 000h,006h,000h,080h,000h,040h	; 88ed

; ----------------------------------------------------------------------
; DATOS camino_4: Camino 4, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x88f3..0x8917  (36 bytes)
DATA_camino_4:
	defb 004h,010h,090h,000h,010h,000h	; 88f3
	defb 004h,002h,005h,000h,005h,080h	; 88f9
	defb 003h,003h,003h,000h,003h,080h	; 88ff
	defb 002h,004h,002h,000h,002h,000h	; 8905
	defb 001h,006h,000h,080h,000h,080h	; 890b
	defb 000h,006h,000h,080h,000h,080h	; 8911

; ----------------------------------------------------------------------
; DATOS camino_5: Camino 5, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8917..0x893b  (36 bytes)
DATA_camino_5:
	defb 004h,010h,090h,000h,090h,000h	; 8917
	defb 004h,004h,006h,000h,082h,000h	; 891d
	defb 003h,004h,004h,000h,082h,000h	; 8923
	defb 002h,008h,001h,000h,082h,000h	; 8929
	defb 001h,008h,000h,000h,081h,000h	; 892f
	defb 000h,008h,082h,000h,081h,000h	; 8935

; ----------------------------------------------------------------------
; DATOS camino_6: Camino 6, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x893b..0x895f  (36 bytes)
DATA_camino_6:
	defb 004h,010h,090h,000h,090h,000h	; 893b
	defb 004h,004h,004h,000h,084h,000h	; 8941
	defb 003h,008h,002h,000h,081h,000h	; 8947
	defb 002h,008h,001h,000h,081h,000h	; 894d
	defb 001h,008h,000h,000h,081h,000h	; 8953
	defb 000h,008h,082h,000h,080h,080h	; 8959

; ----------------------------------------------------------------------
; DATOS camino_7: Camino 7, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x895f..0x8983  (36 bytes)
DATA_camino_7:
	defb 004h,010h,090h,000h,000h,000h	; 895f
	defb 004h,00ah,004h,000h,000h,000h	; 8965
	defb 003h,008h,002h,000h,000h,000h	; 896b
	defb 002h,008h,001h,000h,000h,000h	; 8971
	defb 001h,008h,081h,000h,000h,000h	; 8977
	defb 000h,010h,080h,080h,000h,000h	; 897d

; ----------------------------------------------------------------------
; DATOS camino_8: Camino 8, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8983..0x89a7  (36 bytes)
DATA_camino_8:
	defb 004h,010h,090h,000h,010h,000h	; 8983
	defb 004h,004h,004h,000h,004h,000h	; 8989
	defb 003h,008h,002h,000h,001h,000h	; 898f
	defb 002h,008h,001h,000h,001h,000h	; 8995
	defb 001h,008h,000h,000h,001h,000h	; 899b
	defb 000h,008h,082h,000h,000h,080h	; 89a1

; ----------------------------------------------------------------------
; DATOS camino_9: Camino 9, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x89a7..0x89cb  (36 bytes)
DATA_camino_9:
	defb 004h,010h,090h,000h,010h,000h	; 89a7
	defb 004h,004h,006h,000h,002h,000h	; 89ad
	defb 003h,004h,004h,000h,002h,000h	; 89b3
	defb 002h,008h,001h,000h,002h,000h	; 89b9
	defb 001h,008h,000h,000h,000h,080h	; 89bf
	defb 000h,008h,081h,000h,000h,080h	; 89c5

; ----------------------------------------------------------------------
; DATOS camino_10: Camino 10, 12 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x89cb..0x8a13  (72 bytes)
DATA_camino_10:
	defb 000h,010h,080h,013h,000h,080h	; 89cb
	defb 001h,010h,080h,043h,001h,000h	; 89d1
	defb 002h,008h,081h,000h,002h,000h	; 89d7
	defb 003h,002h,082h,000h,002h,000h	; 89dd
	defb 003h,002h,082h,000h,082h,000h	; 89e3
	defb 004h,008h,080h,080h,085h,000h	; 89e9
	defb 004h,008h,000h,080h,085h,000h	; 89ef
	defb 003h,002h,002h,000h,082h,000h	; 89f5
	defb 003h,002h,002h,000h,002h,000h	; 89fb
	defb 002h,008h,001h,000h,002h,000h	; 8a01
	defb 001h,010h,000h,043h,001h,000h	; 8a07
	defb 000h,010h,000h,013h,000h,080h	; 8a0d

; ----------------------------------------------------------------------
; DATOS camino_11: Camino 11, 12 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8a13..0x8a5b  (72 bytes)
DATA_camino_11:
	defb 000h,010h,080h,013h,080h,080h	; 8a13
	defb 001h,010h,080h,043h,081h,000h	; 8a19
	defb 002h,008h,081h,000h,082h,000h	; 8a1f
	defb 003h,002h,082h,000h,082h,000h	; 8a25
	defb 003h,002h,082h,000h,002h,000h	; 8a2b
	defb 004h,008h,080h,080h,005h,000h	; 8a31
	defb 004h,008h,000h,080h,005h,000h	; 8a37
	defb 003h,002h,002h,000h,002h,000h	; 8a3d
	defb 003h,002h,002h,000h,082h,000h	; 8a43
	defb 002h,008h,001h,000h,082h,000h	; 8a49
	defb 001h,010h,000h,043h,081h,000h	; 8a4f
	defb 000h,010h,000h,013h,080h,080h	; 8a55

; ----------------------------------------------------------------------
; DATOS camino_12: Camino 12, 12 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8a5b..0x8aa3  (72 bytes)
DATA_camino_12:
	defb 000h,010h,080h,026h,000h,080h	; 8a5b
	defb 001h,010h,080h,085h,001h,000h	; 8a61
	defb 002h,008h,082h,000h,002h,000h	; 8a67
	defb 003h,002h,084h,000h,002h,000h	; 8a6d
	defb 003h,002h,084h,000h,082h,000h	; 8a73
	defb 004h,008h,081h,000h,085h,000h	; 8a79
	defb 004h,008h,001h,000h,085h,000h	; 8a7f
	defb 003h,002h,004h,000h,082h,000h	; 8a85
	defb 003h,002h,004h,000h,002h,000h	; 8a8b
	defb 002h,008h,002h,000h,002h,000h	; 8a91
	defb 001h,010h,000h,085h,001h,000h	; 8a97
	defb 000h,010h,000h,026h,000h,080h	; 8a9d

; ----------------------------------------------------------------------
; DATOS camino_13: Camino 13, 12 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8aa3..0x8aeb  (72 bytes)
DATA_camino_13:
	defb 000h,010h,080h,026h,080h,080h	; 8aa3
	defb 001h,010h,080h,085h,081h,000h	; 8aa9
	defb 002h,008h,082h,000h,082h,000h	; 8aaf
	defb 003h,002h,084h,000h,082h,000h	; 8ab5
	defb 003h,002h,084h,000h,002h,000h	; 8abb
	defb 004h,008h,081h,000h,005h,000h	; 8ac1
	defb 004h,008h,001h,000h,005h,000h	; 8ac7
	defb 003h,002h,004h,000h,002h,000h	; 8acd
	defb 003h,002h,004h,000h,082h,000h	; 8ad3
	defb 002h,008h,002h,000h,082h,000h	; 8ad9
	defb 001h,010h,000h,085h,081h,000h	; 8adf
	defb 000h,010h,000h,026h,080h,080h	; 8ae5

; ----------------------------------------------------------------------
; DATOS camino_14: Camino 14, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero. No lo pide
;   ninguna lista de oleadas
;   0x8aeb..0x8b0f  (36 bytes)
DATA_camino_14:
	defb 004h,010h,090h,000h,088h,080h	; 8aeb
	defb 004h,002h,081h,0e0h,080h,0f0h	; 8af1
	defb 003h,004h,081h,080h,080h,0c0h	; 8af7
	defb 002h,008h,081h,020h,080h,090h	; 8afd
	defb 001h,010h,080h,0c0h,080h,060h	; 8b03
	defb 000h,018h,080h,060h,080h,030h	; 8b09

; ----------------------------------------------------------------------
; DATOS camino_15: Camino 15, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8b0f..0x8b33  (36 bytes)
DATA_camino_15:
	defb 004h,010h,088h,000h,090h,000h	; 8b0f
	defb 004h,004h,081h,040h,082h,080h	; 8b15
	defb 003h,003h,081h,000h,082h,000h	; 8b1b
	defb 002h,004h,080h,0c0h,081h,080h	; 8b21
	defb 001h,008h,080h,080h,081h,000h	; 8b27
	defb 000h,008h,080h,040h,080h,080h	; 8b2d

; ----------------------------------------------------------------------
; DATOS camino_16: Camino 16, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8b33..0x8b57  (36 bytes)
DATA_camino_16:
	defb 004h,010h,000h,000h,0a8h,000h	; 8b33
	defb 004h,004h,000h,000h,087h,080h	; 8b39
	defb 003h,005h,000h,000h,083h,0c0h	; 8b3f
	defb 002h,006h,000h,000h,082h,080h	; 8b45
	defb 001h,007h,000h,000h,081h,040h	; 8b4b
	defb 000h,008h,000h,000h,080h,0a0h	; 8b51

; ----------------------------------------------------------------------
; DATOS camino_17: Camino 17, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8b57..0x8b7b  (36 bytes)
DATA_camino_17:
	defb 004h,010h,088h,000h,0a8h,000h	; 8b57
	defb 004h,004h,001h,080h,087h,080h	; 8b5d
	defb 003h,005h,000h,0c0h,083h,0c0h	; 8b63
	defb 002h,006h,000h,080h,082h,080h	; 8b69
	defb 001h,007h,000h,040h,081h,040h	; 8b6f
	defb 000h,008h,000h,020h,080h,0a0h	; 8b75

; ----------------------------------------------------------------------
; DATOS camino_18: Camino 18, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8b7b..0x8b9f  (36 bytes)
DATA_camino_18:
	defb 004h,010h,090h,000h,000h,000h	; 8b7b
	defb 004h,002h,081h,0e0h,000h,000h	; 8b81
	defb 003h,004h,081h,080h,000h,000h	; 8b87
	defb 002h,008h,081h,020h,000h,000h	; 8b8d
	defb 001h,010h,080h,0c0h,000h,000h	; 8b93
	defb 000h,018h,080h,060h,000h,000h	; 8b99

; ----------------------------------------------------------------------
; DATOS camino_19: Camino 19, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8b9f..0x8bc3  (36 bytes)
DATA_camino_19:
	defb 004h,010h,088h,000h,000h,000h	; 8b9f
	defb 004h,004h,081h,040h,000h,000h	; 8ba5
	defb 003h,003h,081h,000h,000h,000h	; 8bab
	defb 002h,004h,080h,0c0h,000h,000h	; 8bb1
	defb 001h,008h,080h,080h,000h,000h	; 8bb7
	defb 000h,008h,080h,040h,000h,000h	; 8bbd

; ----------------------------------------------------------------------
; DATOS camino_20: Camino 20, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8bc3..0x8be7  (36 bytes)
DATA_camino_20:
	defb 004h,010h,088h,000h,000h,000h	; 8bc3
	defb 004h,004h,000h,000h,000h,000h	; 8bc9
	defb 003h,005h,000h,000h,000h,000h	; 8bcf
	defb 002h,006h,000h,000h,000h,000h	; 8bd5
	defb 001h,007h,000h,000h,000h,000h	; 8bdb
	defb 000h,008h,000h,000h,000h,000h	; 8be1

; ----------------------------------------------------------------------
; DATOS camino_21: Camino 21, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8be7..0x8c0b  (36 bytes)
DATA_camino_21:
	defb 004h,010h,088h,000h,000h,000h	; 8be7
	defb 004h,004h,001h,080h,000h,000h	; 8bed
	defb 003h,005h,000h,0c0h,000h,000h	; 8bf3
	defb 002h,006h,000h,080h,000h,000h	; 8bf9
	defb 001h,007h,000h,040h,000h,000h	; 8bff
	defb 000h,008h,000h,020h,000h,000h	; 8c05

; ----------------------------------------------------------------------
; DATOS camino_22: Camino 22, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8c0b..0x8c2f  (36 bytes)
DATA_camino_22:
	defb 004h,010h,090h,000h,008h,080h	; 8c0b
	defb 004h,002h,081h,0e0h,000h,0f0h	; 8c11
	defb 003h,004h,081h,080h,000h,0c0h	; 8c17
	defb 002h,008h,081h,020h,000h,090h	; 8c1d
	defb 001h,010h,080h,0c0h,000h,060h	; 8c23
	defb 000h,018h,080h,060h,000h,030h	; 8c29

; ----------------------------------------------------------------------
; DATOS camino_23: Camino 23, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8c2f..0x8c53  (36 bytes)
DATA_camino_23:
	defb 004h,010h,088h,000h,010h,000h	; 8c2f
	defb 004h,004h,081h,040h,002h,080h	; 8c35
	defb 003h,003h,081h,000h,002h,000h	; 8c3b
	defb 002h,004h,080h,0c0h,001h,080h	; 8c41
	defb 001h,008h,080h,080h,001h,000h	; 8c47
	defb 000h,008h,080h,040h,000h,080h	; 8c4d

; ----------------------------------------------------------------------
; DATOS camino_24: Camino 24, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8c53..0x8c77  (36 bytes)
DATA_camino_24:
	defb 004h,010h,000h,000h,028h,000h	; 8c53
	defb 004h,004h,000h,000h,007h,080h	; 8c59
	defb 003h,005h,000h,000h,003h,0c0h	; 8c5f
	defb 002h,006h,000h,000h,002h,080h	; 8c65
	defb 001h,007h,000h,000h,001h,040h	; 8c6b
	defb 000h,008h,000h,000h,000h,0a0h	; 8c71

; ----------------------------------------------------------------------
; DATOS camino_25: Camino 25, 6 tramos: tamano, pasos y avance en lineas y
;   columnas (1/256, bit 15 signo); se lee del ultimo al primero
;   0x8c77..0x8c9b  (36 bytes)
DATA_camino_25:
	defb 004h,010h,088h,000h,028h,000h	; 8c77
	defb 004h,004h,001h,080h,007h,080h	; 8c7d
	defb 003h,005h,000h,0c0h,003h,0c0h	; 8c83
	defb 002h,006h,000h,080h,002h,080h	; 8c89
	defb 001h,007h,000h,040h,001h,040h	; 8c8f
	defb 000h,008h,000h,020h,000h,0a0h	; 8c95

; ----------------------------------------------------------------------
; DATOS resto_umbrales: Siete valores, de 10 a D0 de 20 en 20: ninguna
;   instruccion los apunta
;   0x8c9b..0x8ca2  (7 bytes)
DATA_resto_umbrales:
	defb 010h,030h,050h,070h,090h,0b0h,0d0h	; 8c9b

; ----------------------------------------------------------------------
; DATOS caminos: Veintiseis caminos: donde esta cada uno y cuantos tramos
;   tiene
;   0x8ca2..0x8cf0  (78 bytes)
DATA_caminos:
	defw 08863h	; 8ca2  -> DATA_camino_0
	defb 006h	; 8ca4
	defb 087h	; 8ca5
	defb 088h	; 8ca6
	defb 006h	; 8ca7
	defb 0abh	; 8ca8
	defb 088h	; 8ca9
	defb 006h	; 8caa
	defb 0cfh	; 8cab
	defb 088h	; 8cac
	defb 006h	; 8cad
	defb 0f3h	; 8cae
	defb 088h	; 8caf
	defb 006h	; 8cb0
	defb 017h	; 8cb1
	defb 089h	; 8cb2
	defb 006h	; 8cb3
	defb 03bh	; 8cb4
	defb 089h	; 8cb5
	defb 006h	; 8cb6
	defb 05fh	; 8cb7
	defb 089h	; 8cb8
	defb 006h	; 8cb9
	defb 083h	; 8cba
	defb 089h	; 8cbb
	defb 006h	; 8cbc
	defb 0a7h	; 8cbd
	defb 089h	; 8cbe
	defb 006h	; 8cbf
	defb 0cbh	; 8cc0
	defb 089h	; 8cc1
	defb 00ch	; 8cc2
	defb 013h	; 8cc3
	defb 08ah	; 8cc4
	defb 00ch	; 8cc5
	defb 05bh	; 8cc6
	defb 08ah	; 8cc7
	defb 00ch	; 8cc8
	defb 0a3h	; 8cc9
	defb 08ah	; 8cca
	defb 00ch	; 8ccb
	defb 0ebh	; 8ccc
	defb 08ah	; 8ccd
	defb 006h	; 8cce
	defb 00fh	; 8ccf
	defb 08bh	; 8cd0
	defb 006h	; 8cd1
	defb 033h	; 8cd2
	defb 08bh	; 8cd3
	defb 006h	; 8cd4
	defb 057h	; 8cd5
	defb 08bh	; 8cd6
	defb 006h	; 8cd7
	defb 07bh	; 8cd8
	defb 08bh	; 8cd9
	defb 006h	; 8cda
	defb 09fh	; 8cdb
	defb 08bh	; 8cdc
	defb 006h	; 8cdd
	defb 0c3h	; 8cde
	defb 08bh	; 8cdf
	defb 006h	; 8ce0
	defb 0e7h	; 8ce1
	defb 08bh	; 8ce2
	defb 006h	; 8ce3
	defb 00bh	; 8ce4
	defb 08ch	; 8ce5
	defb 006h	; 8ce6
	defb 02fh	; 8ce7
	defb 08ch	; 8ce8
	defb 006h	; 8ce9
	defb 053h	; 8cea
	defb 08ch	; 8ceb
	defb 006h	; 8cec
	defb 077h	; 8ced
	defb 08ch	; 8cee
	defb 006h	; 8cef

; ----------------------------------------------------------------------
; DATOS lista_muros: Cincuenta muros, 01 a la derecha y 05 a la izquierda,
;   desde la segunda vuelta; caben 22 por escena, 33 desde la quinta vuelta;
;   el byte 51, a cero, no se lee
;   0x8cf0..0x8d23  (51 bytes)
DATA_lista_muros:
	defb 005h,000h,001h,001h,005h,005h,001h,001h,005h,005h	; 8cf0  ..........
	defb 001h,005h,001h,005h,005h,001h,005h,001h,005h,001h	; 8cfa  ..........
	defb 001h,005h,001h,005h,001h,001h,001h,005h,005h,005h	; 8d04  ..........
	defb 005h,001h,005h,001h,005h,001h,005h,001h,001h,005h	; 8d0e  ..........
	defb 001h,001h,005h,005h,001h,005h,001h,005h,001h,005h	; 8d18  ..........
	defb 000h	; 8d22

; ----------------------------------------------------------------------
; DATOS marco_1: De donde salen las bolas antes de que llegue la nave nodriza
;   0x8d23..0x8d43  (32 bytes)
DATA_marco_1:
	defb 000h,008h	; 8d23
	defb 000h,00ch	; 8d25
	defb 000h,010h	; 8d27
	defb 004h,010h	; 8d29
	defb 008h,010h	; 8d2b
	defb 00ch,010h	; 8d2d
	defb 010h,010h	; 8d2f
	defb 010h,00ch	; 8d31
	defb 010h,008h	; 8d33
	defb 010h,004h	; 8d35
	defb 010h,000h	; 8d37
	defb 00ch,000h	; 8d39
	defb 008h,000h	; 8d3b
	defb 004h,000h	; 8d3d
	defb 000h,000h	; 8d3f
	defb 000h,004h	; 8d41

; ----------------------------------------------------------------------
; DATOS marco_2: Y alrededor de ella
;   0x8d43..0x8d63  (32 bytes)
DATA_marco_2:
	defb 0f4h,008h	; 8d43
	defb 0f4h,018h	; 8d45
	defb 0f4h,028h	; 8d47
	defb 0fch,028h	; 8d49
	defb 004h,028h	; 8d4b
	defb 00ch,028h	; 8d4d
	defb 014h,028h	; 8d4f
	defb 014h,018h	; 8d51
	defb 014h,008h	; 8d53
	defb 014h,0f8h	; 8d55
	defb 014h,0f4h	; 8d57
	defb 00ch,0f4h	; 8d59
	defb 004h,0f4h	; 8d5b
	defb 0fch,0f4h	; 8d5d
	defb 0f4h,0f4h	; 8d5f
	defb 0f4h,0fch	; 8d61

; ----------------------------------------------------------------------
; DATOS pasos_bola: Lo que avanzan por paso, con signo en el bit 7
;   0x8d63..0x8d83  (32 bytes)
DATA_pasos_bola:
	defb 086h,000h	; 8d63
	defb 086h,003h	; 8d65
	defb 086h,006h	; 8d67
	defb 083h,006h	; 8d69
	defb 000h,003h	; 8d6b
	defb 003h,006h	; 8d6d
	defb 006h,006h	; 8d6f
	defb 006h,003h	; 8d71
	defb 006h,000h	; 8d73
	defb 006h,083h	; 8d75
	defb 006h,086h	; 8d77
	defb 003h,086h	; 8d79
	defb 000h,086h	; 8d7b
	defb 083h,086h	; 8d7d
	defb 086h,086h	; 8d7f
	defb 086h,083h	; 8d81

; ----------------------------------------------------------------------
; DATOS esperas_bola: Ocho velocidades
;   0x8d83..0x8d8b  (8 bytes)
DATA_esperas_bola:
	defb 004h,005h,006h,007h,008h,009h,010h,011h	; 8d83  ........

; ----------------------------------------------------------------------
; DATOS tamanos_bola: Del mas grande al mas pequeno: patron, cuadros por paso
;   y color
;   0x8d8b..0x8d9a  (15 bytes)
DATA_tamanos_bola:
	defb 0bch,001h,009h	; 8d8b
	defb 0b8h,002h,008h	; 8d8e
	defb 0b4h,003h,008h	; 8d91
	defb 0b0h,004h,006h	; 8d94
	defb 0ach,005h,006h	; 8d97

; ----------------------------------------------------------------------
; DATOS cajas_espacio_y: Lineas, escena 2
;   0x8d9a..0x8e1a  (128 bytes)

; ----------------------------------------------------------------------
; =====  Las cajas de los choques: donde empieza y donde acaba, dos bytes por dibujo de sprite  =====
; ----------------------------------------------------------------------
DATA_cajas_espacio_y:
	defb 002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh	; 8d9a  ................
	defb 002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh	; 8daa  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8dba  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8dca  ................
	defb 001h,00fh,001h,00fh,006h,00ah,006h,00ah,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8dda  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8dea  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8dfa  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8e0a  ................

; ----------------------------------------------------------------------
; DATOS cajas_espacio_x: Columnas, escena 2
;   0x8e1a..0x8e9a  (128 bytes)
DATA_cajas_espacio_x:
	defb 002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh	; 8e1a  ................
	defb 002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh,002h,00eh	; 8e2a  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8e3a  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8e4a  ................
	defb 001h,00fh,001h,00fh,006h,00ah,006h,00ah,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8e5a  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8e6a  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8e7a  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8e8a  ................

; ----------------------------------------------------------------------
; DATOS cajas_y: Lineas, las otras escenas
;   0x8e9a..0x8f1a  (128 bytes)
DATA_cajas_y:
	defb 004h,00bh,004h,00bh,004h,00bh,004h,00bh,004h,00bh,004h,00bh,004h,00bh,004h,00bh	; 8e9a  ................
	defb 004h,00bh,000h,00fh,001h,00eh,002h,00dh,003h,00ch,004h,00bh,001h,00fh,001h,00fh	; 8eaa  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8eba  ................
	defb 001h,00fh,001h,00fh,001h,00fh,0f0h,020h,0f0h,020h,007h,008h,006h,009h,005h,00ah	; 8eca  ....... . ......
	defb 004h,00bh,004h,00bh,003h,00ch,003h,00ch,007h,008h,006h,009h,005h,00ah,004h,00bh	; 8eda  ................
	defb 004h,00bh,003h,00ch,003h,00ch,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8eea  ................
	defb 001h,00fh,001h,00fh,006h,009h,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8efa  ................
	defb 005h,00bh,007h,008h,006h,009h,005h,00ah,004h,00bh,004h,00bh,003h,00ch,003h,00ch	; 8f0a  ................

; ----------------------------------------------------------------------
; DATOS cajas_x: Columnas, las otras escenas
;   0x8f1a..0x8f9a  (128 bytes)
DATA_cajas_x:
	defb 004h,01bh,004h,01bh,004h,01bh,004h,01bh,004h,01bh,004h,01bh,004h,01bh,004h,01bh	; 8f1a  ................
	defb 004h,01bh,003h,00ch,004h,00bh,005h,00ah,006h,009h,007h,008h,001h,00fh,001h,00fh	; 8f2a  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8f3a  ................
	defb 001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,005h,009h,004h,00bh,001h,00eh	; 8f4a  ................
	defb 001h,016h,001h,016h,001h,01eh,001h,01eh,005h,009h,004h,00bh,001h,00eh,001h,016h	; 8f5a  ................
	defb 001h,016h,001h,01eh,001h,01eh,001h,00fh,001h,00fh,001h,00fh,001h,00fh,001h,00fh	; 8f6a  ................
	defb 001h,00fh,001h,00fh,005h,00ah,002h,00dh,002h,00dh,002h,00dh,002h,00dh,002h,00dh	; 8f7a  ................
	defb 002h,00dh,005h,009h,004h,00bh,001h,00eh,001h,016h,001h,016h,001h,01eh,001h,01eh	; 8f8a  ................

; ----------------------------------------------------------------------
; DATOS teclas_muestra: La muestra: cuantos cuadros y que se aprieta (1
;   arriba, 2 abajo, 4 izquierda, 8 derecha, 10 boton 1, 20 boton 2)
;   0x8f9a..0x909a  (256 bytes)
DATA_teclas_muestra:
	defb 040h,000h	; 8f9a
	defb 02bh,020h	; 8f9c
	defb 00ch,028h	; 8f9e
	defb 010h,020h	; 8fa0
	defb 031h,028h	; 8fa2
	defb 00bh,020h	; 8fa4
	defb 006h,024h	; 8fa6
	defb 00dh,025h	; 8fa8
	defb 00fh,024h	; 8faa
	defb 00fh,025h	; 8fac
	defb 02bh,029h	; 8fae
	defb 001h,021h	; 8fb0
	defb 02ah,020h	; 8fb2
	defb 02ah,024h	; 8fb4
	defb 038h,020h	; 8fb6
	defb 00eh,024h	; 8fb8
	defb 02ah,020h	; 8fba
	defb 018h,028h	; 8fbc
	defb 025h,020h	; 8fbe
	defb 019h,024h	; 8fc0
	defb 02bh,026h	; 8fc2
	defb 001h,024h	; 8fc4
	defb 017h,025h	; 8fc6
	defb 005h,021h	; 8fc8
	defb 018h,029h	; 8fca
	defb 004h,028h	; 8fcc
	defb 018h,029h	; 8fce
	defb 002h,028h	; 8fd0
	defb 024h,02ah	; 8fd2
	defb 001h,022h	; 8fd4
	defb 01fh,026h	; 8fd6
	defb 001h,024h	; 8fd8
	defb 005h,025h	; 8fda
	defb 00ah,021h	; 8fdc
	defb 019h,029h	; 8fde
	defb 003h,021h	; 8fe0
	defb 056h,020h	; 8fe2
	defb 01fh,026h	; 8fe4
	defb 001h,024h	; 8fe6
	defb 010h,020h	; 8fe8
	defb 029h,021h	; 8fea
	defb 057h,020h	; 8fec
	defb 038h,028h	; 8fee
	defb 047h,020h	; 8ff0
	defb 021h,024h	; 8ff2
	defb 047h,020h	; 8ff4
	defb 001h,024h	; 8ff6
	defb 002h,025h	; 8ff8
	defb 00eh,020h	; 8ffa
	defb 01fh,028h	; 8ffc
	defb 03bh,020h	; 8ffe
	defb 008h,024h	; 9000
	defb 005h,020h	; 9002
	defb 018h,024h	; 9004
	defb 006h,020h	; 9006
	defb 003h,028h	; 9008
	defb 026h,029h	; 900a
	defb 001h,021h	; 900c
	defb 02eh,025h	; 900e
	defb 001h,021h	; 9010
	defb 01ch,020h	; 9012
	defb 002h,028h	; 9014
	defb 00eh,029h	; 9016
	defb 00ah,021h	; 9018
	defb 002h,020h	; 901a
	defb 002h,021h	; 901c
	defb 007h,025h	; 901e
	defb 001h,024h	; 9020
	defb 006h,026h	; 9022
	defb 002h,022h	; 9024
	defb 016h,026h	; 9026
	defb 005h,024h	; 9028
	defb 009h,026h	; 902a
	defb 018h,025h	; 902c
	defb 004h,021h	; 902e
	defb 006h,029h	; 9030
	defb 003h,028h	; 9032
	defb 037h,02ah	; 9034
	defb 002h,028h	; 9036
	defb 01dh,029h	; 9038
	defb 002h,021h	; 903a
	defb 00ah,025h	; 903c
	defb 001h,024h	; 903e
	defb 024h,026h	; 9040
	defb 002h,024h	; 9042
	defb 00ah,025h	; 9044
	defb 022h,021h	; 9046
	defb 022h,020h	; 9048
	defb 02ch,028h	; 904a
	defb 004h,029h	; 904c
	defb 004h,021h	; 904e
	defb 042h,020h	; 9050
	defb 008h,024h	; 9052
	defb 010h,025h	; 9054
	defb 01bh,020h	; 9056
	defb 001h,028h	; 9058
	defb 00fh,029h	; 905a
	defb 006h,021h	; 905c
	defb 023h,020h	; 905e
	defb 00eh,024h	; 9060
	defb 01fh,020h	; 9062
	defb 001h,024h	; 9064
	defb 006h,025h	; 9066
	defb 001h,024h	; 9068
	defb 02bh,020h	; 906a
	defb 008h,025h	; 906c
	defb 007h,020h	; 906e
	defb 032h,028h	; 9070
	defb 025h,02ah	; 9072
	defb 001h,028h	; 9074
	defb 005h,020h	; 9076
	defb 020h,025h	; 9078
	defb 004h,021h	; 907a
	defb 013h,025h	; 907c
	defb 006h,024h	; 907e
	defb 011h,026h	; 9080
	defb 002h,022h	; 9082
	defb 01ah,020h	; 9084
	defb 029h,021h	; 9086
	defb 015h,020h	; 9088
	defb 005h,028h	; 908a
	defb 001h,02ah	; 908c
	defb 018h,028h	; 908e
	defb 001h,02ah	; 9090
	defb 002h,028h	; 9092
	defb 001h,029h	; 9094
	defb 002h,021h	; 9096
	defb 022h,025h	; 9098

; ----------------------------------------------------------------------
; DATOS letras: 48 caracteres: @, A a Z y signos, y desde el 20 las cifras y
;   PTS
;   0x909a..0x921a  (384 bytes)

; ----------------------------------------------------------------------
; =====  LOS CARACTERES  =====
; ----------------------------------------------------------------------
DATA_letras:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 909a  ........
	defb 000h,038h,07ch,0c6h,0c6h,0feh,0c6h,0c6h	; 90a2  .8|.....
	defb 000h,0fch,0c6h,0c6h,0fch,0c6h,0c6h,0fch	; 90aa  ........
	defb 000h,07ch,0e6h,0e0h,0e0h,0e6h,0e6h,07ch	; 90b2  .|.....|
	defb 000h,0fch,0c6h,0c6h,0c6h,0c6h,0c6h,0fch	; 90ba  ........
	defb 000h,07eh,070h,070h,07ch,070h,070h,07eh	; 90c2  .~pp|pp~
	defb 000h,07eh,070h,070h,07ch,070h,070h,070h	; 90ca  .~pp|ppp
	defb 000h,07ch,0c6h,0c0h,0deh,0c6h,0c6h,07ch	; 90d2  .|.....|
	defb 000h,0c6h,0c6h,0c6h,0feh,0c6h,0c6h,0c6h	; 90da  ........
	defb 000h,038h,038h,038h,038h,038h,038h,038h	; 90e2  .8888888
	defb 000h,03eh,01ch,01ch,01ch,0dch,0dch,078h	; 90ea  .>.....x
	defb 000h,0e4h,0e8h,0f0h,0f0h,0f8h,0ech,0e6h	; 90f2  ........
	defb 000h,070h,070h,070h,070h,070h,070h,07eh	; 90fa  .pppppp~
	defb 000h,0c6h,0eeh,0feh,0d6h,0c6h,0c6h,0c6h	; 9102  ........
	defb 000h,0c6h,0e6h,0f6h,0deh,0ceh,0c6h,0c6h	; 910a  ........
	defb 000h,07ch,0c6h,0c6h,0c6h,0c6h,0c6h,07ch	; 9112  .|.....|
	defb 000h,0fch,0c6h,0c6h,0c6h,0fch,0c0h,0c0h	; 911a  ........
	defb 000h,028h,028h,028h,000h,000h,000h,000h	; 9122  .(((....
	defb 000h,0fch,0c6h,0c6h,0c6h,0fch,0cch,0c6h	; 912a  ........
	defb 000h,07ch,0e6h,0e0h,07ch,00eh,0ceh,07ch	; 9132  .|..|..|
	defb 000h,0feh,038h,038h,038h,038h,038h,038h	; 913a  ..888888
	defb 000h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,07ch	; 9142  .......|
	defb 000h,0c6h,0c6h,0c6h,0eeh,07ch,038h,010h	; 914a  .....|8.
	defb 000h,0c6h,0c6h,0d6h,0d6h,0d6h,07ch,028h	; 9152  ......|(
	defb 000h,0c6h,0eeh,07ch,038h,07ch,0eeh,0c6h	; 915a  ...|8|..
	defb 000h,082h,0c6h,0eeh,07ch,038h,038h,038h	; 9162  ....|888
	defb 000h,0feh,00eh,01ch,038h,070h,0e0h,0feh	; 916a  ....8p..
	defb 03ch,042h,09dh,0b1h,0b1h,09dh,042h,03ch	; 9172  <B....B<
	defb 07eh,0feh,0e0h,0fch,07eh,006h,0feh,0fch	; 917a  ~...~...
	defb 07eh,0feh,0c0h,0fch,0fch,0c0h,0feh,07eh	; 9182  ~......~
	defb 07eh,0feh,0c0h,0deh,0deh,0c6h,0feh,07eh	; 918a  ~......~
	defb 018h,018h,03ch,03ch,06eh,066h,0dfh,0dfh	; 9192  ..<<nf..
	defb 000h,07ch,0c6h,0ceh,0d6h,0e6h,0c6h,07ch	; 919a  .|.....|
	defb 000h,01ch,03ch,01ch,01ch,01ch,01ch,03eh	; 91a2  ..<....>
	defb 000h,07ch,0c6h,0c6h,00eh,03ch,070h,0feh	; 91aa  .|...<p.
	defb 000h,07ch,0c6h,006h,01ch,0c6h,0c6h,07ch	; 91b2  .|.....|
	defb 000h,01ch,03ch,05ch,09ch,09ch,0feh,01ch	; 91ba  ..<\....
	defb 000h,0feh,0e0h,0e0h,0fch,006h,0c6h,07ch	; 91c2  .......|
	defb 000h,07ch,0e6h,0e0h,0fch,0e6h,0e6h,07ch	; 91ca  .|.....|
	defb 000h,0feh,006h,00ch,018h,038h,038h,038h	; 91d2  .....888
	defb 000h,07ch,0c6h,0c6h,07ch,0c6h,0c6h,07ch	; 91da  .|..|..|
	defb 000h,07ch,0c6h,0c6h,07eh,006h,0e6h,07ch	; 91e2  .|..~..|
	defb 000h,018h,018h,000h,000h,000h,018h,018h	; 91ea  ........
	defb 000h,060h,060h,020h,040h,000h,000h,000h	; 91f2  .`` @...
	defb 000h,008h,00ch,07ah,001h,07ah,00ch,008h	; 91fa  ...z.z..
	defb 000h,000h,000h,000h,000h,000h,018h,018h	; 9202  ........
	defb 000h,038h,038h,070h,060h,000h,0c0h,0c0h	; 920a  .88p`...
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9212  ........

; ----------------------------------------------------------------------
; DATOS dibujos_deposito_panel: El marco y las piezas del deposito
;   0x921a..0x926a  (80 bytes)
DATA_dibujos_deposito_panel:
	defb 001h,001h,001h,001h,001h,001h,001h,001h	; 921a  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9222  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 922a  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9232  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 923a  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9242  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 924a  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9252  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 925a  ........
	defb 080h,080h,080h,080h,080h,080h,080h,080h	; 9262  ........

; ----------------------------------------------------------------------
; DATOS horizonte: Once caracteres, 30 a 3A del segundo tercio
;   0x926a..0x92c2  (88 bytes)
DATA_horizonte:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 926a  ........
	defb 080h,0e0h,0f0h,0fch,0feh,0ffh,0ffh,0ffh	; 9272  ........
	defb 000h,000h,000h,000h,000h,080h,0c0h,0f0h	; 927a  ........
	defb 000h,000h,000h,000h,000h,001h,003h,00fh	; 9282  ........
	defb 001h,007h,00fh,03fh,07fh,0ffh,0ffh,0ffh	; 928a  ...?....
	defb 0f8h,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9292  ........
	defb 000h,000h,000h,0c0h,0e0h,0f8h,0fch,0ffh	; 929a  ........
	defb 000h,000h,000h,003h,007h,01fh,03fh,0ffh	; 92a2  ......?.
	defb 01fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 92aa  ........
	defb 000h,000h,000h,080h,0c0h,0e0h,0e0h,0f0h	; 92b2  ........
	defb 000h,000h,000h,001h,003h,007h,007h,00fh	; 92ba  ........

; ----------------------------------------------------------------------
; DATOS macizo: El caracter 30 del tercer tercio
;   0x92c2..0x92ca  (8 bytes)
DATA_macizo:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 92c2  ........

; ----------------------------------------------------------------------
; DATOS franjas: Diez caracteres que se repiten cuatro veces: la fila del
;   suelo y sus bordes redondeados
;   0x92ca..0x931a  (80 bytes)
DATA_franjas:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0f8h	; 92ca  ........
	defb 0ffh,0ffh,0ffh,0feh,0fch,0f0h,0e0h,080h	; 92d2  ........
	defb 0ffh,0fch,0f8h,0e0h,0c0h,000h,000h,000h	; 92da  ........
	defb 0f0h,0c0h,080h,000h,000h,000h,000h,000h	; 92e2  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 92ea  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 92f2  ........
	defb 0ffh,07fh,01fh,00fh,003h,001h,000h,000h	; 92fa  ........
	defb 00fh,007h,001h,000h,000h,000h,000h,000h	; 9302  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,03fh	; 930a  .......?
	defb 0ffh,0ffh,0ffh,0ffh,03fh,01fh,007h,003h	; 9312  ....?...

; ----------------------------------------------------------------------
; DATOS borde_33: El caracter 33 del tercer tercio
;   0x931a..0x9322  (8 bytes)
DATA_borde_33:
	defb 0f0h,0f8h,0f8h,0f8h,0c0h,000h,000h,000h	; 931a  ........

; ----------------------------------------------------------------------
; DATOS borde_37: Y el 37
;   0x9322..0x932a  (8 bytes)
DATA_borde_37:
	defb 00fh,01fh,01fh,01fh,003h,001h,000h,000h	; 9322  ........

; ----------------------------------------------------------------------
; DATOS resto_franjas: Doce caracteres con otros bordes redondeados: ninguna
;   instruccion los apunta
;   0x932a..0x938a  (96 bytes)
DATA_resto_franjas:
	defb 0e0h,0fch,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 932a  ........
	defb 000h,000h,080h,0f0h,0feh,0ffh,0ffh,0ffh	; 9332  ........
	defb 000h,000h,000h,000h,000h,0c0h,0f8h,0ffh	; 933a  ........
	defb 000h,000h,000h,000h,000h,003h,01fh,0ffh	; 9342  ........
	defb 000h,000h,001h,00fh,07fh,0ffh,0ffh,0ffh	; 934a  ........
	defb 007h,03fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9352  .?......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0fch,0e0h	; 935a  ........
	defb 0ffh,0ffh,0ffh,0feh,0f0h,080h,000h,000h	; 9362  ........
	defb 0ffh,0f8h,0c0h,000h,000h,000h,000h,000h	; 936a  ........
	defb 0ffh,01fh,003h,000h,000h,000h,000h,000h	; 9372  ........
	defb 0ffh,0ffh,0ffh,07fh,00fh,001h,000h,000h	; 937a  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,03fh,007h	; 9382  ......?.

; ----------------------------------------------------------------------
; DATOS colores_panel_1: El deposito, normal: ocho lineas de las rayas y el
;   remate
;   0x938a..0x939a  (16 bytes)
DATA_colores_panel_1:
	defb 0ffh,005h,005h,005h,005h,005h,005h,0ffh	; 938a  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 9392  ........

; ----------------------------------------------------------------------
; DATOS colores_panel_2: El deposito, en rojo
;   0x939a..0x93a2  (8 bytes)
DATA_colores_panel_2:
	defb 0ffh,008h,008h,008h,008h,008h,008h,0ffh	; 939a  ........

; ----------------------------------------------------------------------
; DATOS colores_horizonte: Once caracteres del segundo tercio
;   0x93a2..0x93fa  (88 bytes)
DATA_colores_horizonte:
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; 93a2  DDDDDDDD
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93aa  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93b2  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93ba  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93c2  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93ca  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93d2  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93da  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93e2  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93ea  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 93f2  @@@@@@@@

; ----------------------------------------------------------------------
; DATOS colores_suelo_1: Tercer tercio, primera vuelta: once caracteres, y
;   diez que se ponen tres veces
;   0x93fa..0x94a2  (168 bytes)
DATA_colores_suelo_1:
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; 93fa  DDDDDDDD
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 9402  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 940a  LLLLLLLL
	defb 040h,040h,040h,040h,04ch,04ch,04ch,04ch	; 9412  @@@@LLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 941a  LLLLLLLL
	defb 000h,000h,000h,000h,00ch,00ch,00ch,00ch	; 9422  ........
	defb 00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch	; 942a  ........
	defb 040h,040h,040h,040h,04ch,04ch,04ch,04ch	; 9432  @@@@LLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 943a  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 9442  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 944a  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 9452  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 945a  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 9462  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 946a  LLLLLLLL
	defb 00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch	; 9472  ........
	defb 00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch	; 947a  ........
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 9482  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 948a  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 9492  LLLLLLLL
	defb 04ch,04ch,04ch,04ch,04ch,04ch,04ch,04ch	; 949a  LLLLLLLL

; ----------------------------------------------------------------------
; DATOS colores_suelo_2: Lo mismo desde la segunda vuelta
;   0x94a2..0x954a  (168 bytes)
DATA_colores_suelo_2:
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; 94a2  DDDDDDDD
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 94aa  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 94b2  JJJJJJJJ
	defb 040h,040h,040h,040h,04ah,04ah,04ah,04ah	; 94ba  @@@@JJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 94c2  JJJJJJJJ
	defb 000h,000h,000h,000h,00ah,00ah,00ah,00ah	; 94ca  ........
	defb 00ah,00ah,00ah,00ah,00ah,00ah,00ah,00ah	; 94d2  ........
	defb 040h,040h,040h,040h,04ah,04ah,04ah,04ah	; 94da  @@@@JJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 94e2  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 94ea  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 94f2  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 94fa  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 9502  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 950a  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 9512  JJJJJJJJ
	defb 00ah,00ah,00ah,00ah,00ah,00ah,00ah,00ah	; 951a  ........
	defb 00ah,00ah,00ah,00ah,00ah,00ah,00ah,00ah	; 9522  ........
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 952a  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 9532  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 953a  JJJJJJJJ
	defb 04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 9542  JJJJJJJJ

; ----------------------------------------------------------------------
; DATOS dibujos_rotulo: Los 85 caracteres del rotulo ZOOM 909
;   0x954a..0x97f2  (680 bytes)
DATA_dibujos_rotulo:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 954a  ........
	defb 0f8h,0f3h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9552  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0e7h	; 955a  ........
	defb 000h,0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh	; 9562  ........
	defb 000h,003h,00fh,01fh,03fh,03fh,07fh,07fh	; 956a  ....??..
	defb 000h,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9572  ........
	defb 000h,000h,000h,081h,0c3h,0e7h,0ffh,0ffh	; 957a  ........
	defb 000h,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9582  ........
	defb 003h,00fh,03fh,03fh,07fh,07fh,0ffh,0ffh	; 958a  ..??....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0cfh,003h	; 9592  ........
	defb 080h,0e0h,0f8h,0f8h,0fch,0fch,0feh,0feh	; 959a  ........
	defb 001h,007h,01fh,03fh,07fh,07fh,0ffh,0ffh	; 95a2  ...?....
	defb 0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0cfh	; 95aa  ........
	defb 000h,080h,0e0h,0f0h,0f8h,0f8h,0fch,0fdh	; 95b2  ........
	defb 007h,01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh	; 95ba  ..?.....
	defb 0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0ffh	; 95c2  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 95ca  ........
	defb 0f8h,0f3h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 95d2  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0e7h	; 95da  ........
	defb 0ffh,0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh	; 95e2  ........
	defb 0ffh,003h,00fh,01fh,03fh,03fh,07fh,07fh	; 95ea  ....??..
	defb 0ffh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 95f2  ........
	defb 0ffh,0ffh,0ffh,081h,0c3h,0e7h,0ffh,0ffh	; 95fa  ........
	defb 0ffh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9602  ........
	defb 003h,00fh,03fh,03fh,07fh,07fh,0ffh,0ffh	; 960a  ..??....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0cfh,003h	; 9612  ........
	defb 080h,0e0h,0f8h,0f8h,0fch,0fch,0feh,0feh	; 961a  ........
	defb 001h,007h,01fh,03fh,07fh,07fh,0ffh,0ffh	; 9622  ...?....
	defb 0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0cfh	; 962a  ........
	defb 0ffh,080h,0e0h,0f0h,0f8h,0f8h,0fch,0fdh	; 9632  ........
	defb 007h,01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh	; 963a  ..?.....
	defb 0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0ffh	; 9642  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 964a  ........
	defb 0f8h,0f3h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9652  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0e7h	; 965a  ........
	defb 0ffh,0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh	; 9662  ........
	defb 0ffh,003h,00fh,01fh,03fh,03fh,07fh,07fh	; 966a  ....??..
	defb 0ffh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9672  ........
	defb 0ffh,0ffh,0ffh,081h,0c3h,0e7h,0ffh,0ffh	; 967a  ........
	defb 0ffh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9682  ........
	defb 003h,00fh,03fh,03fh,07fh,07fh,0ffh,0ffh	; 968a  ..??....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0cfh,003h	; 9692  ........
	defb 080h,0e0h,0f8h,0f8h,0fch,0fch,0feh,0feh	; 969a  ........
	defb 001h,007h,01fh,03fh,07fh,07fh,0ffh,0ffh	; 96a2  ...?....
	defb 0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0cfh	; 96aa  ........
	defb 0ffh,080h,0e0h,0f0h,0f8h,0f8h,0fch,0fdh	; 96b2  ........
	defb 007h,01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh	; 96ba  ..?.....
	defb 0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0ffh	; 96c2  ........
	defb 0ffh,0e0h,0c1h,0c3h,087h,007h,00fh,01fh	; 96ca  ........
	defb 0ffh,001h,003h,007h,007h,00fh,01fh,01fh	; 96d2  ........
	defb 0ffh,0ffh,0ffh,0feh,0fch,0fch,0f8h,0f0h	; 96da  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 96e2  ........
	defb 081h,081h,0ffh,0ffh,0ffh,0ffh,081h,081h	; 96ea  ........
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0feh,0feh,0feh	; 96f2  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07eh,03ch,018h	; 96fa  .....~<.
	defb 0ffh,0ffh,0ffh,0ffh,07fh,07fh,07fh,07fh	; 9702  ........
	defb 0ffh,0feh,0feh,0feh,0ffh,0ffh,07fh,07fh	; 970a  ........
	defb 003h,001h,001h,001h,003h,003h,0cfh,0ffh	; 9712  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0fdh,0f9h	; 971a  ........
	defb 0ffh,0ffh,0feh,0feh,0feh,0feh,0ffh,0ffh	; 9722  ........
	defb 003h,003h,001h,001h,001h,001h,003h,003h	; 972a  ........
	defb 0ffh,0ffh,0ffh,0feh,0feh,0feh,0feh,0feh	; 9732  ........
	defb 0c7h,001h,001h,0ffh,0ffh,0ffh,0ffh,0ffh	; 973a  ........
	defb 01fh,03fh,07fh,07fh,001h,001h,003h,007h	; 9742  .?......
	defb 03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,0feh	; 974a  ?.......
	defb 0f0h,0e0h,0c0h,0c0h,080h,0ffh,0ffh,0ffh	; 9752  ........
	defb 07fh,07fh,03fh,03fh,01fh,00fh,003h,0ffh	; 975a  ..??....
	defb 0e7h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9762  ........
	defb 0feh,0feh,0fch,0fch,0f8h,0f0h,0c0h,000h	; 976a  ........
	defb 07fh,07fh,03fh,03fh,01fh,00fh,003h,000h	; 9772  ..??....
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,000h	; 977a  ........
	defb 07fh,07fh,07fh,07fh,07fh,07fh,07fh,000h	; 9782  ........
	defb 03fh,03fh,00fh,000h,001h,003h,007h,00fh	; 978a  ??......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0fch	; 9792  ........
	defb 0f8h,0f0h,0e0h,0c0h,080h,000h,000h,000h	; 979a  ........
	defb 0ffh,0ffh,07fh,07fh,03fh,01fh,007h,001h	; 97a2  ....?...
	defb 0cfh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 97aa  ........
	defb 0fdh,0fdh,0f9h,0f8h,0f0h,0e0h,080h,000h	; 97b2  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07fh,07fh,03fh	; 97ba  .......?
	defb 001h,001h,0c7h,0ffh,0ffh,0ffh,0ffh,0ffh	; 97c2  ........
	defb 0ffh,0ffh,0ffh,0feh,0feh,0fch,0fch,0f8h	; 97ca  ........
	defb 007h,00fh,01fh,01fh,03fh,07fh,07fh,0ffh	; 97d2  ....?...
	defb 01fh,007h,000h,001h,003h,007h,00fh,01fh	; 97da  ........
	defb 000h,000h,000h,0fah,023h,022h,022h,022h	; 97e2  ....#"""
	defb 000h,000h,000h,020h,060h,0a0h,020h,020h	; 97ea  ... `.  

; ----------------------------------------------------------------------
; DATOS colores_rotulo: Y sus colores
;   0x97f2..0x9a9a  (680 bytes)
DATA_colores_rotulo:
	defb 044h,044h,044h,044h,044h,044h,044h,044h	; 97f2  DDDDDDDD
	defb 040h,040h,044h,044h,044h,044h,044h,044h	; 97fa  @@DDDDDD
	defb 044h,044h,044h,044h,044h,044h,044h,040h	; 9802  DDDDDDD@
	defb 000h,040h,040h,040h,040h,040h,040h,040h	; 980a  .@@@@@@@
	defb 000h,040h,040h,040h,040h,040h,040h,040h	; 9812  .@@@@@@@
	defb 000h,040h,044h,044h,044h,044h,044h,044h	; 981a  .@DDDDDD
	defb 000h,000h,000h,040h,040h,040h,044h,044h	; 9822  ...@@@DD
	defb 000h,040h,044h,044h,044h,044h,044h,044h	; 982a  .@DDDDDD
	defb 040h,040h,040h,040h,040h,040h,044h,044h	; 9832  @@@@@@DD
	defb 044h,044h,044h,044h,044h,044h,040h,040h	; 983a  DDDDDD@@
	defb 040h,040h,040h,040h,040h,040h,040h,040h	; 9842  @@@@@@@@
	defb 040h,040h,040h,040h,040h,040h,044h,044h	; 984a  @@@@@@DD
	defb 040h,044h,044h,044h,044h,044h,044h,040h	; 9852  @DDDDDD@
	defb 000h,040h,040h,040h,040h,040h,040h,040h	; 985a  .@@@@@@@
	defb 040h,040h,040h,040h,040h,044h,044h,044h	; 9862  @@@@@DDD
	defb 040h,040h,040h,040h,040h,040h,040h,044h	; 986a  @@@@@@@D
	defb 055h,055h,055h,055h,055h,055h,055h,055h	; 9872  UUUUUUUU
	defb 054h,054h,055h,055h,055h,055h,055h,055h	; 987a  TTUUUUUU
	defb 055h,055h,055h,055h,055h,055h,055h,050h	; 9882  UUUUUUUP
	defb 044h,054h,054h,054h,054h,054h,054h,054h	; 988a  DTTTTTTT
	defb 044h,054h,054h,054h,054h,054h,054h,054h	; 9892  DTTTTTTT
	defb 044h,054h,055h,055h,055h,055h,055h,055h	; 989a  DTUUUUUU
	defb 044h,044h,044h,054h,054h,054h,055h,055h	; 98a2  DDDTTTUU
	defb 044h,054h,055h,055h,055h,055h,055h,055h	; 98aa  DTUUUUUU
	defb 054h,054h,054h,054h,054h,054h,055h,055h	; 98b2  TTTTTTUU
	defb 055h,055h,055h,055h,055h,055h,050h,054h	; 98ba  UUUUUUPT
	defb 054h,054h,054h,054h,054h,054h,054h,054h	; 98c2  TTTTTTTT
	defb 054h,054h,054h,054h,054h,054h,055h,055h	; 98ca  TTTTTTUU
	defb 054h,055h,055h,055h,055h,055h,055h,050h	; 98d2  TUUUUUUP
	defb 044h,054h,054h,054h,054h,054h,054h,054h	; 98da  DTTTTTTT
	defb 054h,054h,054h,054h,054h,055h,055h,055h	; 98e2  TTTTTUUU
	defb 054h,054h,054h,054h,054h,054h,054h,055h	; 98ea  TTTTTTTU
	defb 088h,088h,088h,088h,088h,088h,088h,088h	; 98f2  ........
	defb 085h,085h,088h,088h,088h,088h,088h,088h	; 98fa  ........
	defb 088h,088h,088h,088h,088h,088h,088h,084h	; 9902  ........
	defb 055h,085h,085h,085h,085h,085h,085h,085h	; 990a  U.......
	defb 055h,085h,085h,085h,085h,085h,085h,085h	; 9912  U.......
	defb 055h,085h,088h,088h,088h,088h,088h,088h	; 991a  U.......
	defb 055h,055h,055h,085h,085h,085h,088h,088h	; 9922  UUU.....
	defb 055h,085h,088h,088h,088h,088h,088h,088h	; 992a  U.......
	defb 085h,085h,085h,085h,085h,085h,088h,088h	; 9932  ........
	defb 088h,088h,088h,088h,088h,088h,084h,085h	; 993a  ........
	defb 085h,085h,085h,085h,085h,085h,085h,085h	; 9942  ........
	defb 085h,085h,085h,085h,085h,085h,088h,088h	; 994a  ........
	defb 085h,088h,088h,088h,088h,088h,088h,084h	; 9952  ........
	defb 055h,085h,085h,085h,085h,085h,085h,085h	; 995a  U.......
	defb 085h,085h,085h,085h,085h,088h,088h,088h	; 9962  ........
	defb 085h,085h,085h,085h,085h,085h,085h,088h	; 996a  ........
	defb 088h,054h,054h,054h,054h,054h,050h,050h	; 9972  .TTTTTPP
	defb 088h,085h,085h,085h,085h,085h,085h,085h	; 997a  ........
	defb 088h,088h,088h,084h,084h,084h,084h,084h	; 9982  ........
	defb 088h,088h,088h,088h,088h,088h,088h,088h	; 998a  ........
	defb 085h,085h,055h,055h,055h,055h,085h,085h	; 9992  ..UUUU..
	defb 088h,088h,088h,088h,080h,080h,080h,080h	; 999a  ........
	defb 088h,088h,088h,088h,088h,080h,080h,080h	; 99a2  ........
	defb 088h,088h,088h,088h,080h,080h,080h,080h	; 99aa  ........
	defb 088h,085h,085h,085h,088h,088h,080h,080h	; 99b2  ........
	defb 085h,085h,085h,085h,085h,085h,085h,088h	; 99ba  ........
	defb 088h,088h,088h,088h,088h,088h,080h,080h	; 99c2  ........
	defb 088h,088h,085h,085h,085h,085h,088h,088h	; 99ca  ........
	defb 085h,085h,085h,085h,085h,085h,085h,085h	; 99d2  ........
	defb 088h,088h,088h,085h,085h,085h,085h,085h	; 99da  ........
	defb 084h,084h,085h,055h,055h,055h,055h,055h	; 99e2  ...UUUUU
	defb 050h,050h,050h,050h,085h,080h,080h,080h	; 99ea  PPPP....
	defb 085h,085h,085h,088h,088h,088h,088h,085h	; 99f2  ........
	defb 085h,085h,085h,085h,085h,000h,000h,000h	; 99fa  ........
	defb 085h,085h,085h,085h,085h,080h,080h,000h	; 9a02  ........
	defb 085h,088h,088h,088h,088h,088h,088h,088h	; 9a0a  ........
	defb 080h,080h,080h,080h,080h,080h,080h,000h	; 9a12  ........
	defb 080h,080h,080h,080h,080h,080h,080h,000h	; 9a1a  ........
	defb 080h,080h,080h,080h,080h,080h,080h,000h	; 9a22  ........
	defb 080h,080h,080h,080h,080h,080h,080h,000h	; 9a2a  ........
	defb 080h,080h,080h,000h,080h,080h,080h,080h	; 9a32  ........
	defb 088h,088h,088h,088h,088h,088h,080h,080h	; 9a3a  ........
	defb 080h,080h,080h,080h,080h,000h,000h,000h	; 9a42  ........
	defb 088h,088h,080h,080h,080h,080h,080h,080h	; 9a4a  ........
	defb 085h,088h,088h,088h,088h,088h,088h,080h	; 9a52  ........
	defb 080h,080h,080h,080h,080h,080h,080h,000h	; 9a5a  ........
	defb 088h,088h,088h,088h,088h,080h,080h,080h	; 9a62  ........
	defb 085h,085h,085h,088h,088h,088h,088h,088h	; 9a6a  ........
	defb 088h,088h,088h,080h,080h,080h,080h,080h	; 9a72  ........
	defb 080h,080h,080h,080h,080h,080h,080h,088h	; 9a7a  ........
	defb 080h,080h,000h,080h,080h,080h,080h,080h	; 9a82  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 9a8a  ........
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 9a92  ........

; ----------------------------------------------------------------------
; DATOS dibujos_sega: El logotipo de SEGA, 24 caracteres
;   0x9a9a..0x9b5a  (192 bytes)
DATA_dibujos_sega:
	defb 000h,00fh,03fh,07fh,078h,0f7h,0efh,0efh	; 9a9a  ..?.x...
	defb 000h,0feh,0feh,0feh,000h,0feh,0feh,0feh	; 9aa2  ........
	defb 000h,00fh,03fh,07fh,078h,0f7h,0efh,0efh	; 9aaa  ..?.x...
	defb 000h,0f8h,0f8h,0f9h,001h,0fbh,0fbh,0fbh	; 9ab2  ........
	defb 000h,03fh,0ffh,0ffh,0e0h,0dfh,0bfh,0bfh	; 9aba  .?......
	defb 000h,0f8h,0f8h,0f8h,000h,0f8h,0f8h,0f8h	; 9ac2  ........
	defb 000h,006h,00fh,01fh,01fh,039h,036h,036h	; 9aca  .....966
	defb 01ch,022h,05dh,0d5h,0d9h,0d5h,0e2h,0fch	; 9ad2  ."].....
	defb 0eeh,0efh,0efh,0f7h,078h,07fh,03fh,00fh	; 9ada  ....x.?.
	defb 000h,0e0h,0f8h,0fch,03ch,0deh,0eeh,0eeh	; 9ae2  ....<...
	defb 0eeh,0efh,0efh,0efh,0e0h,0efh,0efh,0efh	; 9aea  ........
	defb 003h,0f3h,0f3h,0f3h,003h,0f3h,0f3h,0f3h	; 9af2  ........
	defb 0b8h,0b7h,0b7h,0b7h,0b0h,0b7h,0b7h,0b7h	; 9afa  ........
	defb 000h,0f8h,0f8h,0f8h,018h,0d8h,0d9h,0d9h	; 9b02  ........
	defb 076h,06fh,06fh,0efh,0d9h,0d9h,0d9h,0b0h	; 9b0a  voo.....
	defb 0e0h,060h,060h,070h,0b0h,0b0h,0b8h,0d8h	; 9b12  .``p....
	defb 000h,0ffh,0ffh,0ffh,000h,0ffh,0ffh,0ffh	; 9b1a  ........
	defb 0eeh,0eeh,0eeh,0deh,03ch,0fch,0f8h,0e0h	; 9b22  ....<...
	defb 0eeh,0efh,0efh,0f7h,078h,07fh,03fh,00fh	; 9b2a  ....x.?.
	defb 003h,0fbh,0fbh,0fbh,001h,0f9h,0f8h,0f8h	; 9b32  ........
	defb 0b8h,0bfh,0bfh,0dfh,0e0h,0ffh,0ffh,03fh	; 9b3a  .......?
	defb 0d9h,0dbh,0dbh,0dbh,01fh,0feh,0feh,0feh	; 9b42  ........
	defb 0b0h,0bfh,06fh,06fh,060h,0cfh,0cfh,0cfh	; 9b4a  ..oo`...
	defb 0d8h,0dch,0ech,0ech,00eh,0feh,0feh,0feh	; 9b52  ........

; ----------------------------------------------------------------------
; DATOS sprites_9B5A: Seis sprites de la nave nodriza: explosiones pequenas y
;   los puntos que parpadean
;   0x9b5a..0x9c1a  (192 bytes)
DATA_sprites_9B5A:
	defb 000h,000h,000h,000h,000h,000h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h	; 9b5a  ................
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h	; 9b6a  ................
	defb 000h,000h,000h,000h,000h,000h,001h,003h,003h,003h,001h,000h,000h,000h,000h,000h	; 9b7a  ................
	defb 000h,000h,000h,000h,000h,000h,0c0h,0e0h,0e0h,0e0h,0c0h,000h,000h,000h,000h,000h	; 9b8a  ................
	defb 000h,000h,000h,000h,003h,007h,00fh,00fh,00fh,00fh,007h,003h,000h,000h,000h,000h	; 9b9a  ................
	defb 000h,000h,000h,000h,0c0h,0e0h,0f0h,0f0h,0f0h,0f0h,0e0h,0c0h,000h,000h,000h,000h	; 9baa  ................
	defb 000h,000h,000h,000h,006h,00fh,00fh,006h,00fh,00fh,006h,000h,000h,000h,000h,000h	; 9bba  ................
	defb 000h,000h,000h,000h,0c0h,0e0h,0e0h,0c0h,0e0h,0e0h,0c0h,000h,000h,000h,000h,000h	; 9bca  ................
	defb 000h,000h,000h,000h,004h,00eh,004h,000h,000h,004h,00eh,004h,000h,000h,000h,000h	; 9bda  ................
	defb 000h,000h,000h,000h,020h,070h,020h,000h,000h,020h,070h,020h,000h,000h,000h,000h	; 9bea  .... p .. p ....
	defb 000h,000h,000h,00eh,01fh,01fh,01fh,00eh,00eh,01fh,01fh,01fh,00eh,000h,000h,000h	; 9bfa  ................
	defb 000h,000h,000h,070h,0f8h,0f8h,0f8h,070h,070h,0f8h,0f8h,0f8h,070h,000h,000h,000h	; 9c0a  ...p...pp...p...

; ----------------------------------------------------------------------
; DATOS dibujos_nodriza: Cien caracteres, 9C a FF: el punto roto, el estallido
;   y la nave nodriza
;   0x9c1a..0x9f3a  (800 bytes)
DATA_dibujos_nodriza:
	defb 000h,000h,034h,062h,0cdh,059h,04ch,09fh	; 9c1a  ..4b.YL.
	defb 000h,000h,07ch,086h,0f2h,099h,099h,0eah	; 9c22  ..|.....
	defb 0b7h,05eh,0b3h,060h,03fh,03fh,000h,000h	; 9c2a  .^.`??..
	defb 03ah,065h,069h,00ah,0d6h,0fch,000h,000h	; 9c32  :ei.....
	defb 000h,000h,000h,040h,000h,010h,01ch,00fh	; 9c3a  ...@....
	defb 000h,000h,000h,000h,080h,020h,030h,09dh	; 9c42  ..... 0.
	defb 000h,010h,010h,038h,03eh,03fh,07fh,010h	; 9c4a  ...8>?..
	defb 000h,000h,000h,004h,004h,08eh,0ffh,0ffh	; 9c52  ........
	defb 000h,000h,000h,000h,001h,007h,0bfh,007h	; 9c5a  ........
	defb 040h,000h,040h,0e0h,0e0h,0f1h,080h,080h	; 9c62  @.@.....
	defb 000h,000h,000h,000h,040h,080h,081h,0cfh	; 9c6a  ....@...
	defb 000h,000h,000h,000h,008h,030h,0e0h,0e0h	; 9c72  .....0..
	defb 007h,007h,003h,003h,003h,007h,07fh,01fh	; 9c7a  ........
	defb 0ffh,080h,020h,01ch,01fh,00fh,00fh,03fh	; 9c82  .. ....?
	defb 018h,03eh,07fh,002h,001h,001h,007h,0bfh	; 9c8a  .>......
	defb 0ffh,003h,001h,013h,08fh,0fdh,0f1h,0a0h	; 9c92  ........
	defb 03fh,001h,0ffh,006h,09ch,0fch,0afh,07fh	; 9c9a  ?.......
	defb 0c0h,0f0h,0fch,0fbh,010h,0ffh,0ffh,0e8h	; 9ca2  ........
	defb 001h,006h,03eh,0fch,0f8h,0f0h,0f8h,0fch	; 9caa  ..>.....
	defb 0c0h,0c0h,080h,080h,080h,000h,000h,080h	; 9cb2  ........
	defb 007h,003h,001h,001h,001h,001h,003h,003h	; 9cba  ........
	defb 0ffh,03fh,01fh,00fh,01fh,01fh,03fh,030h	; 9cc2  .?....?0
	defb 003h,003h,00fh,035h,0ffh,001h,002h,0ffh	; 9cca  ...5....
	defb 0f3h,0fch,0eah,0ffh,0e7h,084h,008h,020h	; 9cd2  ....... 
	defb 03fh,0fch,0f8h,0fch,06bh,0ffh,008h,0ffh	; 9cda  ?...k...
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,040h,0fch,08eh	; 9ce2  .....@..
	defb 0fbh,0fch,0f8h,0f0h,0f8h,0fch,01ch,006h	; 9cea  ........
	defb 080h,0c0h,0e0h,0f8h,082h,000h,000h,000h	; 9cf2  ........
	defb 007h,007h,00fh,00eh,018h,020h,000h,000h	; 9cfa  ..... ..
	defb 0c0h,0ffh,087h,001h,000h,000h,000h,000h	; 9d02  ........
	defb 03fh,038h,010h,0feh,07ch,038h,010h,010h	; 9d0a  ?8..|8..
	defb 03eh,008h,0fch,030h,020h,000h,040h,000h	; 9d12  >..0 .@.
	defb 00eh,004h,0fch,070h,020h,020h,000h,000h	; 9d1a  ...p  ..
	defb 0ffh,0feh,03ch,00ch,004h,002h,000h,000h	; 9d22  ..<.....
	defb 081h,01fh,001h,000h,000h,000h,000h,000h	; 9d2a  ........
	defb 080h,0c0h,0c0h,060h,010h,000h,004h,000h	; 9d32  ...`....
	defb 018h,018h,018h,018h,018h,018h,018h,018h	; 9d3a  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9d42  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9d4a  ........
	defb 000h,0c3h,0bdh,05ah,0e7h,0bdh,0c3h,000h	; 9d52  ...Z....
	defb 071h,09bh,09dh,065h,03eh,09eh,09fh,075h	; 9d5a  q..e>..u
	defb 08eh,0d9h,0b9h,0a6h,07ch,079h,0f9h,0aeh	; 9d62  ....|y..
	defb 000h,07ch,086h,0beh,0bfh,0bfh,087h,07dh	; 9d6a  .|.....}
	defb 000h,003h,005h,01fh,02ch,086h,0feh,0f2h	; 9d72  ....,...
	defb 000h,0c0h,0a0h,0f8h,034h,061h,07fh,04fh	; 9d7a  ....4a.O
	defb 000h,03eh,061h,07dh,0fdh,0fdh,0e1h,0beh	; 9d82  .>a}....
	defb 006h,07dh,086h,0bfh,0bfh,0bfh,086h,07ch	; 9d8a  .}.....|
	defb 03fh,0fch,00bh,0f8h,09ch,075h,003h,000h	; 9d92  ?....u..
	defb 0fch,03fh,0d0h,01fh,039h,0aeh,0c0h,000h	; 9d9a  .?..9...
	defb 060h,0beh,061h,0fdh,0fdh,0fdh,061h,03eh	; 9da2  `.a...a>
	defb 000h,03fh,061h,04fh,05fh,05fh,05fh,04fh	; 9daa  .?aO___O
	defb 000h,0c0h,0e0h,0e0h,0f1h,0f1h,0f7h,0ffh	; 9db2  ........
	defb 002h,00fh,016h,07fh,018h,0fdh,0fch,0feh	; 9dba  ........
	defb 040h,0f0h,068h,0feh,018h,0bfh,03fh,07fh	; 9dc2  @.h...?.
	defb 000h,003h,007h,007h,08fh,08fh,08fh,0ffh	; 9dca  ........
	defb 000h,0fch,086h,0f2h,0fah,0fah,0fah,0f2h	; 9dd2  ........
	defb 061h,03fh,01fh,000h,000h,01fh,03fh,061h	; 9dda  a?....?a
	defb 0ffh,0e9h,0dfh,07fh,0e5h,0bfh,02fh,008h	; 9de2  ....../.
	defb 08dh,0c5h,0ffh,0f0h,0efh,0d8h,010h,0d7h	; 9dea  ........
	defb 0b1h,0a3h,0ffh,00fh,0f7h,01bh,008h,0ebh	; 9df2  ........
	defb 0ffh,097h,0fbh,0feh,0a7h,0fdh,0f4h,010h	; 9dfa  ........
	defb 086h,0fch,0f8h,000h,000h,0f8h,0fch,086h	; 9e02  ........
	defb 04fh,05fh,05fh,05fh,04fh,061h,03fh,000h	; 9e0a  O___Oa?.
	defb 0efh,0e8h,0efh,0f7h,0f0h,0e0h,0c0h,000h	; 9e12  ........
	defb 0d8h,0efh,0f0h,0b7h,017h,00fh,000h,000h	; 9e1a  ........
	defb 01bh,0f7h,00fh,0edh,0e8h,0f0h,000h,000h	; 9e22  ........
	defb 0f7h,017h,0f7h,0efh,00fh,007h,003h,000h	; 9e2a  ........
	defb 0f2h,0fah,0fah,0fah,0f2h,086h,0fch,000h	; 9e32  ........
	defb 000h,01fh,03fh,060h,04bh,041h,04bh,04fh	; 9e3a  ..?`KAKO
	defb 000h,0f8h,0fch,00eh,0d6h,087h,0d7h,0f7h	; 9e42  ........
	defb 000h,000h,000h,003h,007h,005h,00fh,00fh	; 9e4a  ........
	defb 005h,01fh,036h,0ffh,0ffh,030h,0ffh,0fbh	; 9e52  ..6..0..
	defb 0a0h,0f8h,06ch,0ffh,0ffh,00ch,0ffh,0dfh	; 9e5a  ..l.....
	defb 000h,000h,000h,0c0h,0e0h,0a0h,0f0h,0f0h	; 9e62  ........
	defb 000h,01fh,03fh,070h,06bh,0e1h,0ebh,0efh	; 9e6a  ..?pk...
	defb 000h,0f8h,0fch,006h,0d2h,082h,0d2h,0f2h	; 9e72  ........
	defb 04fh,04bh,041h,04bh,060h,03fh,01fh,000h	; 9e7a  OKAK`?..
	defb 0f7h,0d7h,087h,0d7h,00fh,0feh,0f9h,007h	; 9e82  ........
	defb 00fh,07fh,00fh,007h,0c1h,007h,007h,021h	; 9e8a  .......!
	defb 0fah,0feh,019h,06bh,08bh,0ffh,0ffh,0e0h	; 9e92  ...k....
	defb 05fh,07fh,098h,0d6h,0d1h,0ffh,0ffh,007h	; 9e9a  _.......
	defb 0f0h,0feh,0f0h,0e0h,083h,0e0h,0e0h,084h	; 9ea2  ........
	defb 0efh,0ebh,0e1h,0ebh,0f0h,07fh,09fh,0e0h	; 9eaa  ........
	defb 0f2h,0d2h,082h,0d2h,006h,0fch,0f8h,000h	; 9eb2  ........
	defb 000h,01fh,03fh,060h,04bh,041h,04bh,04fh	; 9eba  ..?`KAKO
	defb 007h,0f9h,0feh,00fh,0d7h,087h,0d7h,0f7h	; 9ec2  ........
	defb 021h,00fh,0ffh,01fh,0dfh,03eh,07fh,043h	; 9eca  !....>.C
	defb 0dfh,0b0h,0a8h,0a7h,0a7h,0a8h,0b0h,0dfh	; 9ed2  ........
	defb 0fbh,00dh,015h,0e5h,0e5h,015h,00dh,0fbh	; 9eda  ........
	defb 084h,0f0h,0ffh,0f8h,0fbh,07ch,0feh,0c2h	; 9ee2  .....|..
	defb 0e0h,09fh,07fh,0f0h,0ebh,0e1h,0ebh,0efh	; 9eea  ........
	defb 000h,0f8h,0fch,006h,0d2h,082h,0d2h,0f2h	; 9ef2  ........
	defb 04fh,04bh,041h,04bh,060h,03fh,01fh,000h	; 9efa  OKAK`?..
	defb 0f7h,0d7h,087h,0d6h,00eh,0fch,0f8h,000h	; 9f02  ........
	defb 043h,07fh,03eh,01fh,000h,000h,000h,000h	; 9f0a  C.>.....
	defb 0a0h,0bfh,0efh,0afh,01fh,00fh,000h,000h	; 9f12  ........
	defb 005h,0fdh,0f7h,0f5h,0f8h,0f0h,000h,000h	; 9f1a  ........
	defb 0c2h,0feh,07ch,0f8h,000h,000h,000h,000h	; 9f22  ..|.....
	defb 0efh,0ebh,0e1h,06bh,070h,03fh,01fh,000h	; 9f2a  ...kp?..
	defb 0f2h,0d2h,082h,0d2h,006h,0fch,0f8h,000h	; 9f32  ........

; ----------------------------------------------------------------------
; DATOS colores_nodriza: Y sus colores
;   0x9f3a..0xa25a  (800 bytes)
DATA_colores_nodriza:
	defb 000h,000h,0e0h,0e9h,0e0h,0e6h,060h,0e6h	; 9f3a  ......`.
	defb 000h,000h,0e0h,010h,0e0h,0e6h,0e9h,0e6h	; 9f42  ........
	defb 010h,091h,0e6h,061h,097h,070h,000h,000h	; 9f4a  ...a.p..
	defb 010h,061h,091h,061h,0e0h,070h,000h,000h	; 9f52  .a.a.p..
	defb 000h,000h,000h,080h,000h,080h,080h,080h	; 9f5a  ........
	defb 000h,000h,000h,000h,080h,080h,080h,080h	; 9f62  ........
	defb 000h,080h,080h,080h,080h,080h,080h,098h	; 9f6a  ........
	defb 000h,000h,000h,080h,080h,080h,088h,088h	; 9f72  ........
	defb 000h,000h,000h,000h,080h,080h,080h,098h	; 9f7a  ........
	defb 080h,000h,080h,080h,080h,080h,098h,098h	; 9f82  ........
	defb 000h,000h,000h,000h,080h,080h,080h,080h	; 9f8a  ........
	defb 000h,000h,000h,000h,080h,080h,080h,080h	; 9f92  ........
	defb 080h,080h,080h,080h,080h,080h,080h,080h	; 9f9a  ........
	defb 088h,098h,098h,098h,098h,098h,098h,098h	; 9fa2  ........
	defb 098h,098h,098h,0b9h,0b9h,0b9h,0b9h,0b9h	; 9faa  ........
	defb 088h,098h,0b9h,0b9h,0b9h,0b1h,0b1h,0b1h	; 9fb2  ........
	defb 098h,0b9h,099h,0b9h,0b9h,0b9h,0b1h,0b1h	; 9fba  ........
	defb 098h,098h,098h,098h,0b9h,099h,099h,0b9h	; 9fc2  ........
	defb 098h,098h,098h,098h,098h,098h,098h,098h	; 9fca  ........
	defb 080h,080h,080h,080h,080h,000h,000h,080h	; 9fd2  ........
	defb 080h,080h,080h,080h,080h,080h,080h,080h	; 9fda  ........
	defb 099h,098h,098h,098h,098h,098h,098h,098h	; 9fe2  ........
	defb 0b9h,0b9h,0b9h,0b9h,099h,0b9h,0b9h,099h	; 9fea  ........
	defb 0b1h,0b1h,0b1h,0bbh,0b9h,0b9h,0b9h,0b9h	; 9ff2  ........
	defb 0b1h,0b9h,0b9h,0b9h,0b9h,099h,0b9h,099h	; 9ffa  ........
	defb 099h,099h,099h,099h,099h,0b9h,098h,098h	; a002  ........
	defb 098h,098h,098h,098h,098h,098h,098h,098h	; a00a  ........
	defb 080h,080h,080h,080h,080h,000h,000h,000h	; a012  ........
	defb 080h,080h,080h,080h,080h,080h,000h,000h	; a01a  ........
	defb 098h,088h,080h,080h,000h,000h,000h,000h	; a022  ........
	defb 098h,098h,098h,080h,080h,080h,080h,080h	; a02a  ........
	defb 098h,098h,080h,080h,080h,000h,080h,000h	; a032  ........
	defb 098h,098h,080h,080h,080h,080h,000h,000h	; a03a  ........
	defb 088h,080h,080h,080h,080h,080h,000h,000h	; a042  ........
	defb 098h,080h,080h,000h,000h,000h,000h,000h	; a04a  ........
	defb 080h,080h,080h,080h,080h,000h,080h,000h	; a052  ........
	defb 031h,031h,031h,033h,033h,031h,031h,031h	; a05a  11133111
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; a062  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; a06a  ........
	defb 000h,0e0h,060h,0e3h,0e9h,060h,060h,000h	; a072  ..`..``.
	defb 0e0h,0e0h,060h,0e6h,0e6h,0e9h,060h,060h	; a07a  ..`...``
	defb 0e0h,0e0h,060h,0e6h,0e6h,0e9h,060h,060h	; a082  ..`...``
	defb 000h,0e0h,0e0h,0e0h,0e0h,060h,0e0h,060h	; a08a  .....`.`
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e6h,0e3h,0ech	; a092  ........
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e6h,0e3h,0ech	; a09a  ........
	defb 000h,0e0h,0e0h,0e0h,0e0h,060h,0e0h,060h	; a0a2  .....`.`
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,060h,0e0h,060h	; a0aa  .....`.`
	defb 0e2h,0e9h,0edh,0edh,0e9h,0e0h,0e0h,000h	; a0b2  ........
	defb 0e2h,0e9h,0edh,0edh,0e9h,0e0h,0e0h,000h	; a0ba  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,060h,0e0h,060h	; a0c2  .....`.`
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,060h	; a0ca  .......`
	defb 000h,0e0h,060h,060h,060h,060h,060h,066h	; a0d2  ..`````f
	defb 0e0h,0e0h,0e0h,0e6h,0e6h,0e9h,0e3h,0ech	; a0da  ........
	defb 0e0h,0e0h,0e0h,0e6h,0e6h,0e9h,0e3h,0ech	; a0e2  ........
	defb 000h,0e0h,060h,060h,060h,060h,060h,066h	; a0ea  ..`````f
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,060h	; a0f2  .......`
	defb 0e0h,0e0h,060h,000h,000h,0e0h,0e0h,0e0h	; a0fa  ..`.....
	defb 066h,060h,0e0h,0e0h,061h,0e0h,0d6h,0d6h	; a102  f`..a...
	defb 0ech,0ech,0eeh,0e9h,0e9h,0edh,0edh,0edh	; a10a  ........
	defb 0ech,0ech,0eeh,0e9h,0e9h,0edh,0edh,0edh	; a112  ........
	defb 066h,060h,0e0h,0e0h,061h,0e0h,0d6h,0d6h	; a11a  f`..a...
	defb 0e0h,0e0h,060h,000h,000h,0e0h,0e0h,0e0h	; a122  ..`.....
	defb 0e0h,0e0h,0e0h,0e0h,060h,0e0h,060h,000h	; a12a  ....`.`.
	defb 0edh,0edh,0edh,060h,060h,060h,060h,000h	; a132  ...````.
	defb 0edh,0e9h,0e9h,0e0h,0e0h,0e0h,000h,000h	; a13a  ........
	defb 0edh,0e9h,0e9h,0e0h,0e0h,0e0h,000h,000h	; a142  ........
	defb 0edh,0edh,0edh,060h,060h,060h,060h,000h	; a14a  ...````.
	defb 0e0h,0e0h,0e0h,0e0h,060h,0e0h,060h,000h	; a152  ....`.`.
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a15a  ........
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a162  ........
	defb 000h,000h,000h,060h,060h,060h,060h,060h	; a16a  ...`````
	defb 0e0h,0e0h,0e0h,0eeh,0eeh,0e6h,0eeh,0e9h	; a172  ........
	defb 0e0h,0e0h,0e0h,0eeh,0eeh,0e6h,0eeh,0e9h	; a17a  ........
	defb 000h,000h,000h,060h,060h,060h,060h,060h	; a182  ...`````
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a18a  ........
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a192  ........
	defb 0e0h,0e0h,0e0h,060h,0e0h,0e0h,060h,000h	; a19a  ...`..`.
	defb 0e0h,0e0h,0e0h,060h,0e0h,0e0h,060h,060h	; a1a2  ...`..``
	defb 060h,060h,0e6h,0e6h,060h,0e6h,0e6h,061h	; a1aa  ``..`..a
	defb 0e3h,0ech,0ech,0ech,0ech,0eeh,0eeh,0e9h	; a1b2  ........
	defb 0e3h,0ech,0ech,0ech,0ech,0eeh,0eeh,0e9h	; a1ba  ........
	defb 060h,060h,0e6h,0e6h,060h,0e6h,0e6h,061h	; a1c2  ``..`..a
	defb 0e0h,0e0h,0e0h,060h,0e0h,0e0h,060h,060h	; a1ca  ...`..``
	defb 0e0h,0e0h,0e0h,060h,0e0h,0e0h,060h,000h	; a1d2  ...`..`.
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a1da  ........
	defb 060h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a1e2  `.......
	defb 061h,0e6h,0ddh,0d6h,060h,060h,0e0h,0e0h	; a1ea  a...``..
	defb 0e9h,0edh,0edh,0edh,0edh,0edh,0edh,0e9h	; a1f2  ........
	defb 0e9h,0edh,0edh,0edh,0edh,0edh,0edh,0e9h	; a1fa  ........
	defb 061h,0e6h,0ddh,0d6h,060h,060h,0e0h,0e0h	; a202  a...``..
	defb 060h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a20a  `.......
	defb 000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a212  ........
	defb 0e0h,0e0h,0e0h,060h,0e0h,0e0h,060h,000h	; a21a  ...`..`.
	defb 0e0h,0e0h,0e0h,060h,0e0h,0e0h,060h,000h	; a222  ...`..`.
	defb 0e0h,0e0h,0d0h,0d0h,000h,000h,000h,000h	; a22a  ........
	defb 0e9h,0e2h,0e2h,0e0h,0e0h,0e0h,000h,000h	; a232  ........
	defb 0e9h,0e2h,0e2h,0e0h,0e0h,0e0h,000h,000h	; a23a  ........
	defb 0e0h,0e0h,0d0h,0d0h,000h,000h,000h,000h	; a242  ........
	defb 0e0h,0e0h,0e0h,060h,0e0h,0e0h,060h,000h	; a24a  ...`..`.
	defb 0e0h,0e0h,0e0h,060h,0e0h,0e0h,060h,000h	; a252  ...`..`.

; ----------------------------------------------------------------------
; DATOS sprites_A25A: La nave: alas, motor e inclinaciones
;   0xa25a..0xa37a  (288 bytes)

; ----------------------------------------------------------------------
; =====  LOS SPRITES, de 16 x 16  =====
; ----------------------------------------------------------------------
DATA_sprites_A25A:
	defb 000h,000h,000h,00eh,007h,003h,001h,003h,006h,01dh,0f5h,035h,00eh,003h,000h,000h	; a25a  ...........5....
	defb 001h,00fh,001h,007h,09fh,0fdh,0ffh,007h,088h,027h,055h,024h,08bh,004h,0fbh,01fh	; a26a  .........'U$....
	defb 080h,0f0h,080h,0a0h,0b9h,09fh,03fh,0e0h,011h,0e4h,0aah,024h,0d1h,020h,0dfh,0f8h	; a27a  ......?....$. ..
	defb 000h,000h,000h,070h,0e0h,0c0h,080h,0c0h,060h,0b8h,0afh,0ach,070h,0c0h,000h,000h	; a28a  ...p....`...p...
	defb 000h,000h,000h,000h,000h,000h,000h,000h,070h,0d8h,0a8h,0d8h,070h,000h,000h,000h	; a29a  ........p...p...
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00eh,01bh,015h,01bh,00eh,000h,000h,000h	; a2aa  ................
	defb 000h,000h,000h,000h,00eh,007h,003h,001h,003h,007h,00eh,03ah,0fah,00fh,001h,000h	; a2ba  ...........:....
	defb 003h,003h,00fh,003h,00fh,0bdh,0feh,0ffh,0c3h,004h,083h,082h,082h,047h,0c2h,03fh	; a2ca  .............G.?
	defb 000h,0c0h,000h,0a1h,0bbh,09fh,061h,0d0h,020h,0e0h,0a0h,0b1h,061h,09fh,07ch,0f0h	; a2da  ......a. ...a.|.
	defb 000h,000h,070h,0e0h,0c0h,080h,0e0h,0f8h,06fh,0ach,0b0h,060h,0c0h,000h,000h,000h	; a2ea  ..p.....o..`....
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,038h,07ch,07ch,07ch,038h,000h,000h	; a2fa  .........8|||8..
	defb 000h,000h,000h,000h,000h,000h,000h,00eh,01fh,01fh,01fh,00eh,000h,000h,000h,000h	; a30a  ................
	defb 000h,000h,00eh,007h,003h,001h,007h,01fh,0f6h,035h,00dh,006h,003h,000h,000h,000h	; a31a  .........5......
	defb 000h,003h,000h,087h,0dfh,0feh,087h,00bh,004h,007h,005h,08dh,086h,0f9h,03eh,00fh	; a32a  ..............>.
	defb 0c0h,0c0h,0f0h,0c0h,0f0h,0ddh,03fh,0ffh,0c3h,020h,0c1h,041h,041h,0e2h,043h,0fch	; a33a  ......?.. .AA.C.
	defb 000h,000h,000h,000h,070h,0e0h,0c0h,080h,0c0h,0e0h,070h,05ch,05fh,0f0h,080h,000h	; a34a  ....p.....p\_...
	defb 000h,000h,000h,000h,000h,000h,000h,070h,0f8h,0f8h,0f8h,070h,000h,000h,000h,000h	; a35a  .......p...p....
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,01ch,03eh,03eh,03eh,01ch,000h,000h	; a36a  ..........>>>...

; ----------------------------------------------------------------------
; DATOS sprites_A37A: El despegue: cinco tamanos
;   0xa37a..0xa45a  (224 bytes)
DATA_sprites_A37A:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,003h,00fh,001h,000h,000h,000h,000h	; a37a  ................
	defb 000h,000h,001h,007h,001h,0c7h,07eh,033h,0e0h,081h,081h,0e2h,07bh,00fh,000h,000h	; a38a  ......~3....{...
	defb 000h,000h,080h,0e0h,080h,0a3h,07eh,0cch,007h,081h,081h,047h,0deh,0f0h,000h,000h	; a39a  ......~....G....
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,0c0h,0f0h,080h,000h,000h,000h,000h	; a3aa  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,01ch,03eh,03eh,01ch,000h,000h,000h,000h	; a3ba  .........>>.....
	defb 000h,000h,000h,000h,000h,000h,000h,000h,038h,07ch,07ch,038h,000h,000h,000h,000h	; a3ca  ........8||8....
	defb 000h,000h,000h,000h,001h,007h,019h,00fh,03ah,0f5h,01ah,007h,000h,000h,000h,000h	; a3da  ........:.......
	defb 000h,000h,000h,000h,080h,0e0h,098h,0f0h,05ch,0afh,05ch,0e0h,000h,000h,000h,000h	; a3ea  ........\.\.....
	defb 000h,000h,000h,000h,000h,001h,000h,01bh,00fh,03dh,00fh,001h,000h,000h,000h,000h	; a3fa  .........=......
	defb 000h,000h,000h,000h,000h,0c0h,080h,0ech,0f8h,0deh,0f8h,0c0h,000h,000h,000h,000h	; a40a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,00eh,003h,000h,000h,000h,000h,000h	; a41a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,080h,0c0h,0b8h,0e0h,000h,000h,000h,000h,000h	; a42a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,000h,000h,000h,000h,000h	; a43a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,0c0h,000h,000h,000h,000h,000h,000h	; a44a  ................

; ----------------------------------------------------------------------
; DATOS sprites_A45A: El tiro, cinco tamanos
;   0xa45a..0xa4fa  (160 bytes)
DATA_sprites_A45A:
	defb 000h,000h,000h,000h,001h,007h,00fh,00ch,019h,01bh,019h,00ch,007h,001h,000h,000h	; a45a  ................
	defb 000h,000h,000h,000h,080h,0e0h,0f0h,030h,098h,0d8h,098h,030h,0e0h,080h,000h,000h	; a46a  .......0...0....
	defb 000h,000h,000h,000h,000h,001h,003h,007h,006h,00dh,00dh,006h,001h,000h,000h,000h	; a47a  ................
	defb 000h,000h,000h,000h,000h,080h,0c0h,0e0h,060h,0b0h,0b0h,060h,080h,000h,000h,000h	; a48a  ........`..`....
	defb 000h,000h,000h,000h,000h,000h,001h,003h,006h,002h,001h,000h,000h,000h,000h,000h	; a49a  ................
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h,060h,040h,080h,000h,000h,000h,000h,000h	; a4aa  ........`@......
	defb 000h,000h,000h,000h,000h,000h,000h,001h,003h,001h,000h,000h,000h,000h,000h,000h	; a4ba  ................
	defb 000h,000h,000h,000h,000h,000h,000h,080h,0c0h,080h,000h,000h,000h,000h,000h,000h	; a4ca  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,000h,000h,000h,000h,000h,000h,000h	; a4da  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,000h,000h,000h,000h,000h,000h,000h	; a4ea  ................

; ----------------------------------------------------------------------
; DATOS sprites_A4FA: La sombra, dos mitades
;   0xa4fa..0xa53a  (64 bytes)
DATA_sprites_A4FA:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,007h,01fh,07fh,0ffh,0ffh,007h,001h,000h	; a4fa  ................
	defb 001h,003h,007h,00fh,01fh,03fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0fch,0f8h	; a50a  .....?..........
	defb 080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,03fh,01fh	; a51a  ..............?.
	defb 000h,000h,000h,000h,000h,000h,000h,080h,0e0h,0f8h,0feh,0ffh,0ffh,0e0h,080h,000h	; a52a  ................

; ----------------------------------------------------------------------
; DATOS sprites_A53A: Naves del tipo 5
;   0xa53a..0xa61a  (224 bytes)
DATA_sprites_A53A:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,003h,001h,000h,000h,000h,000h,000h,000h	; a53a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,000h,000h,000h,000h,000h,000h,000h	; a54a  ................
	defb 000h,000h,000h,000h,000h,005h,007h,01bh,00eh,005h,001h,000h,000h,000h,000h,000h	; a55a  ................
	defb 000h,000h,000h,000h,000h,040h,0c0h,0b0h,0e0h,040h,000h,000h,000h,000h,000h,000h	; a56a  .....@...@......
	defb 000h,000h,008h,009h,00bh,017h,07eh,0ddh,07fh,03dh,016h,013h,001h,000h,000h,000h	; a57a  ......~..=......
	defb 000h,000h,020h,020h,0e0h,0d0h,0fch,076h,0fch,068h,0d0h,090h,000h,000h,000h,000h	; a58a  ..  ...v.h......
	defb 000h,000h,000h,000h,000h,000h,003h,00fh,003h,001h,000h,000h,000h,000h,000h,000h	; a59a  ................
	defb 000h,018h,019h,01bh,01bh,07bh,0a6h,07dh,0bfh,0fdh,0fah,06dh,046h,003h,001h,001h	; a5aa  .....{.}...mF...
	defb 000h,018h,098h,0d8h,0f8h,0fah,065h,0beh,0fdh,0bfh,05dh,0b6h,062h,0c0h,080h,080h	; a5ba  ......e...].b...
	defb 000h,000h,000h,000h,000h,000h,0c0h,0f0h,0c0h,080h,000h,000h,000h,000h,000h,000h	; a5ca  ................
	defb 000h,000h,000h,000h,001h,00fh,03dh,0fbh,03dh,00eh,007h,003h,001h,001h,000h,000h	; a5da  ......=.=.......
	defb 030h,031h,033h,037h,0f7h,0f6h,0cdh,0ffh,0fdh,0fah,0fbh,0cdh,086h,003h,001h,001h	; a5ea  0137............
	defb 00ch,08ch,0cch,0fch,0fdh,07dh,0b3h,0ffh,0bfh,05fh,0dfh,0b3h,061h,0c0h,080h,080h	; a5fa  .....}..._..a...
	defb 000h,000h,000h,000h,080h,0f0h,0bch,0dfh,0bch,070h,0e0h,040h,080h,080h,000h,000h	; a60a  .........p.@....

; ----------------------------------------------------------------------
; DATOS sprites_A61A: Naves del tipo 6
;   0xa61a..0xa6fa  (224 bytes)
DATA_sprites_A61A:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,003h,001h,000h,000h,000h,000h,000h,000h	; a61a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,000h,000h,000h,000h,000h,000h,000h	; a62a  ................
	defb 000h,000h,000h,000h,000h,001h,001h,01ah,00fh,006h,001h,000h,000h,000h,000h,000h	; a63a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,0b0h,0e0h,0c0h,000h,000h,000h,000h,000h,000h	; a64a  ................
	defb 000h,000h,000h,001h,001h,001h,0e3h,07eh,03dh,01fh,015h,00eh,001h,000h,000h,000h	; a65a  .......~=.......
	defb 000h,000h,000h,000h,000h,000h,08eh,0fch,078h,0f0h,050h,0e0h,000h,000h,000h,000h	; a66a  ........x.P.....
	defb 000h,000h,000h,000h,000h,00eh,007h,003h,000h,000h,000h,000h,000h,000h,000h,000h	; a67a  ................
	defb 000h,000h,001h,001h,001h,003h,0e3h,0feh,0f9h,0ffh,04fh,034h,002h,001h,000h,000h	; a68a  ..........O4....
	defb 000h,000h,000h,000h,000h,080h,08fh,0ffh,03eh,0feh,0e4h,058h,080h,000h,000h,000h	; a69a  ........>..X....
	defb 000h,000h,000h,000h,000h,0e0h,0c0h,080h,000h,000h,000h,000h,000h,000h,000h,000h	; a6aa  ................
	defb 000h,000h,000h,000h,000h,0f8h,07fh,01fh,007h,002h,003h,001h,000h,000h,000h,000h	; a6ba  ................
	defb 000h,001h,001h,001h,003h,003h,0c7h,0feh,0f1h,0ffh,03fh,094h,0e6h,003h,001h,000h	; a6ca  ..........?.....
	defb 000h,000h,000h,000h,080h,080h,0c7h,0ffh,01fh,0feh,0f9h,053h,0ceh,080h,000h,000h	; a6da  ...........S....
	defb 000h,000h,000h,000h,000h,03eh,0fch,0f0h,0c0h,080h,080h,000h,000h,000h,000h,000h	; a6ea  .....>..........

; ----------------------------------------------------------------------
; DATOS sprites_A6FA: Naves del tipo 7
;   0xa6fa..0xa7da  (224 bytes)
DATA_sprites_A6FA:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,003h,000h,000h,000h,000h,000h,000h,000h	; a6fa  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,000h,000h,000h,000h,000h,000h,000h	; a70a  ................
	defb 000h,000h,000h,000h,000h,000h,001h,007h,01eh,005h,000h,000h,000h,000h,000h,000h	; a71a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,0c0h,0f0h,040h,000h,000h,000h,000h,000h,000h	; a72a  .........@......
	defb 000h,000h,000h,000h,000h,003h,01ch,07fh,0f7h,06ch,01bh,003h,000h,000h,000h,000h	; a73a  .........l......
	defb 000h,000h,000h,000h,000h,080h,070h,0fch,0deh,06ch,0b0h,080h,000h,000h,000h,000h	; a74a  ......p..l......
	defb 000h,000h,000h,000h,000h,000h,000h,003h,00fh,00fh,003h,000h,000h,000h,000h,000h	; a75a  ................
	defb 000h,000h,000h,000h,007h,00ch,07fh,0feh,0f7h,0ech,0fbh,077h,00bh,000h,000h,000h	; a76a  ...........w....
	defb 000h,000h,000h,000h,0e0h,030h,0feh,07fh,0efh,037h,0dfh,0eeh,0d0h,000h,000h,000h	; a77a  .....0...7......
	defb 000h,000h,000h,000h,000h,000h,000h,0c0h,0f0h,0f0h,0c0h,000h,000h,000h,000h,000h	; a78a  ................
	defb 000h,000h,000h,000h,000h,000h,007h,03fh,0ffh,0ffh,03fh,007h,000h,000h,000h,000h	; a79a  .......?..?.....
	defb 000h,000h,000h,007h,018h,07fh,0ffh,0fch,0cfh,0b8h,0e7h,05fh,0afh,007h,000h,000h	; a7aa  ..........._....
	defb 000h,000h,000h,0e0h,018h,0feh,0ffh,03fh,0f3h,01dh,0e7h,0fah,0f5h,0e0h,000h,000h	; a7ba  .......?........
	defb 000h,000h,000h,000h,000h,000h,0e0h,0fch,0ffh,0ffh,0fch,0e0h,000h,000h,000h,000h	; a7ca  ................

; ----------------------------------------------------------------------
; DATOS sprites_A7DA: El obstaculo, cinco tamanos
;   0xa7da..0xa87a  (160 bytes)
DATA_sprites_A7DA:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,003h,001h,000h,000h,000h,000h,000h,000h	; a7da  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,000h,000h,000h,000h,000h,000h,000h	; a7ea  ................
	defb 000h,000h,000h,000h,000h,000h,001h,003h,006h,003h,001h,000h,000h,000h,000h,000h	; a7fa  ................
	defb 000h,000h,000h,000h,000h,000h,000h,080h,0c0h,080h,000h,000h,000h,000h,000h,000h	; a80a  ................
	defb 000h,000h,000h,000h,001h,00dh,00ah,007h,007h,007h,002h,001h,000h,000h,000h,000h	; a81a  ................
	defb 000h,000h,000h,000h,080h,0b0h,050h,0e0h,0e0h,0e0h,040h,080h,000h,000h,000h,000h	; a82a  ......P...@.....
	defb 000h,000h,000h,001h,001h,01ah,017h,00ch,00bh,00fh,00fh,006h,002h,001h,000h,000h	; a83a  ................
	defb 000h,000h,000h,080h,080h,058h,0e8h,030h,0d0h,0f0h,0f0h,060h,040h,080h,000h,000h	; a84a  .....X.0...`@...
	defb 001h,001h,001h,006h,0efh,0dfh,05ch,033h,02fh,02fh,03fh,01fh,01eh,00ch,006h,003h	; a85a  ......\3//?.....
	defb 080h,080h,080h,060h,0f7h,0fbh,03ah,0cch,0f4h,0f4h,0fch,0f8h,078h,030h,060h,0c0h	; a86a  ...`..:.....x0`.

; ----------------------------------------------------------------------
; DATOS sprites_A87A: Explosiones de las naves enemigas
;   0xa87a..0xa93a  (192 bytes)
DATA_sprites_A87A:
	defb 000h,000h,004h,011h,00dh,00fh,005h,03ah,01ch,006h,02fh,00dh,011h,001h,000h,000h	; a87a  .......:../.....
	defb 000h,000h,080h,088h,0b0h,0f0h,064h,038h,05ch,0b0h,0f8h,098h,0a4h,000h,000h,000h	; a88a  ......d8\.......
	defb 000h,001h,025h,01fh,01fh,01fh,03fh,0ffh,07fh,01fh,03fh,01fh,01fh,023h,001h,001h	; a89a  ..%...?...?..#..
	defb 080h,080h,0c4h,0f8h,0f0h,0fch,0fch,0feh,0ffh,0fch,0f8h,0f8h,0f8h,0a4h,080h,000h	; a8aa  ................
	defb 000h,000h,000h,000h,005h,00bh,006h,014h,00ah,004h,00bh,004h,001h,000h,000h,000h	; a8ba  ................
	defb 000h,000h,000h,080h,020h,0d0h,0a8h,060h,038h,0e0h,050h,0a0h,000h,000h,000h,000h	; a8ca  .... ..`8.P.....
	defb 000h,000h,000h,00dh,00bh,02fh,00fh,03fh,01fh,00fh,017h,01fh,002h,009h,000h,000h	; a8da  ...../.?........
	defb 000h,000h,090h,040h,0f8h,0e8h,0f0h,0e8h,0fch,0f0h,0f4h,0d0h,0b0h,000h,000h,000h	; a8ea  ...@............
	defb 000h,000h,000h,000h,000h,000h,003h,006h,003h,005h,001h,000h,000h,000h,000h,000h	; a8fa  ................
	defb 000h,000h,000h,000h,000h,0a0h,040h,0c0h,060h,0c0h,000h,000h,000h,000h,000h,000h	; a90a  ......@.`.......
	defb 000h,000h,000h,000h,000h,005h,002h,00fh,007h,00ah,005h,001h,000h,000h,000h,000h	; a91a  ................
	defb 000h,000h,000h,000h,080h,0a0h,0d0h,0e0h,0b0h,0c0h,0a0h,000h,000h,000h,000h,000h	; a92a  ................

; ----------------------------------------------------------------------
; DATOS sprites_A93A: Explosion de la nave
;   0xa93a..0xa9fa  (192 bytes)
DATA_sprites_A93A:
	defb 000h,000h,001h,001h,000h,00fh,07fh,0ffh,0ffh,0ffh,07fh,00fh,000h,001h,001h,000h	; a93a  ................
	defb 071h,0fbh,0ffh,0ffh,0efh,0f2h,0f0h,0e0h,080h,0e8h,0f0h,0f2h,0efh,0ffh,0fbh,0f1h	; a94a  q...............
	defb 0c7h,0efh,0ffh,07fh,07bh,027h,007h,001h,000h,00bh,007h,027h,07bh,07fh,0f7h,0e3h	; a95a  ....{'.....'{...
	defb 000h,080h,0c0h,0c0h,080h,0f0h,0feh,0ffh,07fh,0ffh,0feh,0f0h,000h,080h,080h,000h	; a96a  ................
	defb 000h,000h,000h,001h,021h,01bh,01fh,03fh,0ffh,02fh,01fh,01bh,021h,001h,000h,000h	; a97a  ....!..?./..!...
	defb 000h,000h,000h,000h,008h,0b0h,0f0h,0fch,0ffh,0e8h,0f0h,0b0h,008h,000h,000h,000h	; a98a  ................
	defb 000h,007h,01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,07fh,07fh,03fh,01fh,007h,000h	; a99a  ...?........?...
	defb 0ffh,0ffh,0ffh,0dfh,0e6h,0e0h,0f0h,0e0h,000h,0c0h,0f0h,0e0h,0e6h,0dfh,0ffh,0ffh	; a9aa  ................
	defb 0ffh,07fh,07fh,07dh,033h,003h,007h,003h,000h,003h,007h,003h,033h,07dh,07fh,0ffh	; a9ba  ...}3.......3}..
	defb 000h,0e0h,0f8h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0feh,0feh,0fch,0f8h,0e0h,000h	; a9ca  ................
	defb 000h,000h,000h,020h,019h,01fh,00fh,01fh,0ffh,03fh,00fh,01fh,019h,020h,000h,000h	; a9da  ... .....?... ..
	defb 000h,080h,080h,082h,0cch,0fch,0f8h,0fch,0ffh,0fch,0f8h,0fch,0cch,082h,080h,000h	; a9ea  ................

; ----------------------------------------------------------------------
; DATOS sprites_A9FA: Las bolas rojas, cinco tamanos
;   0xa9fa..0xaa9a  (160 bytes)
DATA_sprites_A9FA:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; a9fa  ................
	defb 000h,000h,000h,000h,000h,000h,000h,080h,080h,000h,000h,000h,000h,000h,000h,000h	; aa0a  ................
	defb 000h,000h,000h,000h,000h,000h,001h,003h,002h,001h,000h,000h,000h,000h,000h,000h	; aa1a  ................
	defb 000h,000h,000h,000h,000h,000h,080h,040h,0c0h,080h,000h,000h,000h,000h,000h,000h	; aa2a  .......@........
	defb 000h,000h,000h,000h,003h,004h,00bh,00fh,00bh,009h,007h,003h,000h,000h,000h,000h	; aa3a  ................
	defb 000h,000h,000h,000h,0c0h,0e0h,090h,030h,0f0h,0d0h,020h,0c0h,000h,000h,000h,000h	; aa4a  .......0.. .....
	defb 000h,000h,000h,003h,00fh,00fh,01bh,017h,017h,01eh,01bh,00dh,00fh,003h,000h,000h	; aa5a  ................
	defb 000h,000h,000h,0c0h,0f0h,030h,0d8h,0f8h,038h,068h,0d8h,090h,030h,0c0h,000h,000h	; aa6a  .....0..8h..0...
	defb 007h,01fh,03fh,07fh,07fh,0dfh,0bfh,09eh,09ch,0dch,0eeh,07fh,07fh,03ah,01ch,007h	; aa7a  ..?..........:..
	defb 0e0h,0b8h,01ch,00eh,0c6h,0e7h,0ffh,07fh,03bh,03bh,073h,0f6h,0feh,07ch,038h,0e0h	; aa8a  ........;;s..|8.

; ----------------------------------------------------------------------
; DATOS sprites_AA9A: El deposito, cinco tamanos
;   0xaa9a..0xab3a  (160 bytes)
DATA_sprites_AA9A:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; aa9a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,080h,080h,000h,000h,000h,000h,000h,000h,000h	; aaaa  ................
	defb 000h,000h,000h,000h,000h,001h,003h,007h,007h,003h,001h,000h,000h,000h,000h,000h	; aaba  ................
	defb 000h,000h,000h,000h,000h,080h,0c0h,0e0h,0e0h,0c0h,080h,000h,000h,000h,000h,000h	; aaca  ................
	defb 000h,000h,000h,001h,007h,00fh,01ch,01dh,01ch,01dh,00dh,007h,001h,000h,000h,000h	; aada  ................
	defb 000h,000h,000h,080h,0e0h,0f0h,038h,0f8h,078h,0f8h,0f0h,0e0h,080h,000h,000h,000h	; aaea  ......8.x.......
	defb 000h,000h,001h,007h,01fh,038h,039h,039h,038h,039h,039h,01fh,007h,001h,000h,000h	; aafa  .....899899.....
	defb 000h,000h,080h,0e0h,0f8h,01ch,0fch,0fch,03ch,0fch,0fch,0f8h,0e0h,080h,000h,000h	; ab0a  ........<.......
	defb 001h,007h,01fh,07fh,0f0h,0f0h,0f3h,0f3h,0f0h,0f0h,0f3h,0f3h,073h,01fh,007h,001h	; ab1a  ............s...
	defb 080h,0e0h,0f8h,0feh,007h,007h,0ffh,0ffh,01fh,01fh,0ffh,0ffh,0feh,0f8h,0e0h,080h	; ab2a  ................

; ----------------------------------------------------------------------
; DATOS sprites_AB3A: La nave en el espacio, dieciseis rumbos
;   0xab3a..0xad3a  (512 bytes)
DATA_sprites_AB3A:
	defb 001h,003h,003h,007h,007h,004h,08fh,097h,0a7h,0dfh,0ffh,0ffh,0ffh,02fh,017h,01dh	; ab3a  ............./..
	defb 080h,0c0h,0c0h,0e0h,0e0h,020h,0f1h,0e9h,0e5h,0fbh,0ffh,0ffh,0ffh,0f4h,0e8h,0b8h	; ab4a  ..... ..........
	defb 000h,010h,022h,02dh,061h,07bh,0ffh,03fh,07fh,06fh,02fh,037h,00fh,004h,003h,001h	; ab5a  .."-a{.?.o/7....
	defb 018h,07ch,0fch,09ch,0e8h,0f8h,0f8h,0f4h,0f4h,0e5h,0f2h,0f2h,0fch,07ch,098h,008h	; ab6a  .|...........|..
	defb 008h,010h,02fh,060h,0f9h,07fh,03fh,05fh,0dfh,06fh,01fh,00fh,005h,002h,003h,001h	; ab7a  ../`..?_.o......
	defb 000h,01eh,07eh,0deh,0eeh,0f4h,0fch,0f8h,0f4h,0e4h,0e4h,0f5h,0f2h,07ch,0b8h,010h	; ab8a  ..~..........|..
	defb 00ch,038h,0e4h,0f3h,079h,03fh,07fh,0bfh,05fh,05fh,03fh,01fh,013h,00fh,005h,000h	; ab9a  .8..y?..__?.....
	defb 000h,000h,01eh,0ffh,0deh,0deh,0ech,0f8h,0f0h,0f0h,0d0h,0d0h,0d0h,0ech,0f0h,0c0h	; abaa  ................
	defb 01fh,01eh,03dh,0deh,0beh,0ffh,07fh,0ffh,0ffh,07fh,0ffh,0beh,0deh,03dh,01eh,01fh	; abba  ..=..........=..
	defb 0c0h,000h,000h,080h,040h,0f8h,0deh,0dfh,0dfh,0deh,0f8h,040h,080h,000h,000h,0c0h	; abca  ....@......@....
	defb 000h,005h,00fh,013h,01fh,03fh,05fh,05fh,0bfh,07fh,03fh,079h,0f3h,0e4h,038h,00ch	; abda  .....?__..?y..8.
	defb 0c0h,0f0h,0ech,0d0h,0d0h,0d0h,0f0h,0f0h,0f8h,0ech,0deh,0deh,0ffh,01eh,000h,000h	; abea  ................
	defb 001h,003h,002h,005h,00fh,01fh,06fh,0dfh,05fh,03fh,07fh,0f9h,060h,02fh,010h,008h	; abfa  ......o._?..`/..
	defb 010h,0b8h,07ch,0f2h,0f5h,0e4h,0e4h,0f4h,0f8h,0fch,0f4h,0eeh,0deh,07eh,01eh,000h	; ac0a  ..|..........~..
	defb 001h,003h,004h,00fh,037h,02fh,06fh,07fh,03fh,0ffh,07bh,061h,02dh,022h,010h,000h	; ac1a  ....7/o.?.{a-"..
	defb 008h,098h,07ch,0fch,0f2h,0f2h,0e5h,0f4h,0f4h,0f8h,0f8h,0e8h,09ch,0fch,07ch,018h	; ac2a  ..|...........|.
	defb 01dh,017h,02fh,0ffh,0ffh,0ffh,0dfh,0a7h,097h,08fh,004h,007h,007h,003h,003h,001h	; ac3a  ../.............
	defb 0b8h,0e8h,0f4h,0ffh,0ffh,0ffh,0fbh,0e5h,0e9h,0f1h,020h,0e0h,0e0h,0c0h,0c0h,080h	; ac4a  .......... .....
	defb 010h,019h,03eh,03fh,04fh,04fh,0a7h,02fh,02fh,01fh,01fh,017h,039h,03fh,03eh,018h	; ac5a  ..>?OO.//...9?>.
	defb 080h,0c0h,020h,0f0h,0ech,0f4h,0f6h,0feh,0fch,0ffh,0deh,086h,0b4h,044h,008h,000h	; ac6a  .. ..........D..
	defb 008h,01dh,03eh,04fh,0afh,027h,027h,02fh,01fh,03fh,02fh,077h,07bh,07eh,078h,000h	; ac7a  ..>O.''/.?/w{~x.
	defb 080h,0c0h,040h,0a0h,0f0h,0f8h,0f6h,0fbh,0fah,0fch,0feh,09fh,006h,0f4h,008h,010h	; ac8a  ..@.............
	defb 003h,00fh,037h,00bh,00bh,00bh,00fh,00fh,01fh,037h,07bh,07bh,0ffh,078h,000h,000h	; ac9a  ..7......7{{.x..
	defb 000h,0a0h,0f0h,0c8h,0f8h,0fch,0fah,0fah,0fdh,0feh,0fch,09eh,0cfh,027h,01ch,030h	; acaa  .............'.0
	defb 003h,000h,000h,001h,002h,01fh,07bh,0fbh,0fbh,07bh,01fh,002h,001h,000h,000h,003h	; acba  ......{..{......
	defb 0f8h,078h,0bch,07bh,07dh,0ffh,0feh,0ffh,0ffh,0feh,0ffh,07dh,07bh,0bch,078h,0f8h	; acca  .x.{}......}{.x.
	defb 000h,000h,078h,0ffh,07bh,07bh,037h,01fh,00fh,00fh,00bh,00bh,00bh,037h,00fh,003h	; acda  ..x.{{7......7..
	defb 030h,01ch,027h,0cfh,09eh,0fch,0feh,0fdh,0fah,0fah,0fch,0f8h,0c8h,0f0h,0a0h,000h	; acea  0.'.............
	defb 000h,078h,07eh,07bh,077h,02fh,03fh,01fh,02fh,027h,027h,0afh,04fh,03eh,01dh,008h	; acfa  .x~{w/?./''.O>..
	defb 010h,008h,0f4h,006h,09fh,0feh,0fch,0fah,0fbh,0f6h,0f8h,0f0h,0a0h,040h,0c0h,080h	; ad0a  .............@..
	defb 018h,03eh,03fh,039h,017h,01fh,01fh,02fh,02fh,0a7h,04fh,04fh,03fh,03eh,019h,010h	; ad1a  .>?9...//.OO?>..
	defb 000h,008h,044h,0b4h,086h,0deh,0ffh,0fch,0feh,0f6h,0f4h,0ech,0f0h,020h,0c0h,080h	; ad2a  ..D.......... ..

; ----------------------------------------------------------------------
; DATOS sprites_AD3A: El tiro y el tiro enemigo del espacio
;   0xad3a..0xad7a  (64 bytes)
DATA_sprites_AD3A:
	defb 000h,000h,000h,000h,000h,003h,007h,007h,007h,003h,000h,000h,000h,000h,000h,000h	; ad3a  ................
	defb 000h,000h,000h,000h,000h,080h,0c0h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h	; ad4a  ................
	defb 000h,000h,000h,000h,000h,000h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h	; ad5a  ................
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h	; ad6a  ................

; ----------------------------------------------------------------------
; DATOS sprites_AD7A: El tipo 9, ocho rumbos
;   0xad7a..0xae7a  (256 bytes)
DATA_sprites_AD7A:
	defb 001h,003h,022h,024h,055h,077h,03fh,05fh,05fh,06eh,07bh,03fh,03bh,01bh,01bh,00dh	; ad7a  .."$Uw?__n{?;...
	defb 080h,0c0h,044h,024h,0aah,0eeh,0fch,0fah,0fah,076h,0deh,0fch,0dch,0d8h,0d8h,0b0h	; ad8a  ..D$.....v......
	defb 000h,00ah,03ch,036h,03dh,06fh,06fh,077h,0fdh,0eeh,05fh,05fh,03dh,013h,00fh,003h	; ad9a  ..<6=oow..__=...
	defb 000h,000h,03ch,0cch,0a4h,0f4h,0e8h,0f8h,0f0h,0eah,0fch,076h,09ch,0f8h,0e0h,000h	; adaa  ..<........v....
	defb 000h,007h,01eh,07dh,0ffh,08bh,07fh,0fdh,0fdh,07fh,08bh,0ffh,07dh,01eh,007h,000h	; adba  ...}........}...
	defb 000h,0b0h,06ch,0f0h,0c0h,0f8h,0e6h,0f3h,0f3h,0e6h,0f8h,0c0h,0f0h,06ch,0b0h,000h	; adca  ..l..........l..
	defb 003h,00fh,013h,03dh,05fh,05fh,0eeh,0fdh,077h,06fh,06fh,03dh,036h,01ch,00ah,000h	; adda  ...=__..woo=6...
	defb 000h,0e0h,0fch,09ch,076h,0fch,0eah,0f0h,0f8h,0e8h,0f4h,0a4h,0cch,03ch,000h,000h	; adea  ....v........<..
	defb 00dh,01bh,01bh,03bh,03fh,07bh,06eh,05fh,05fh,03fh,077h,055h,024h,022h,003h,001h	; adfa  ...;?{n__?wU$"..
	defb 0b0h,0d8h,0d8h,0dch,0fch,0deh,076h,0fah,0fah,0fch,0eeh,0aah,024h,044h,0c0h,080h	; ae0a  ......v.....$D..
	defb 000h,007h,01fh,039h,06eh,03fh,057h,00fh,01fh,017h,02fh,025h,033h,03ch,000h,000h	; ae1a  ...9n?W.../%3<..
	defb 0c0h,0f0h,0c8h,0bch,0fah,0fah,077h,0bfh,0eeh,0f6h,0f6h,0bch,06ch,03ch,050h,000h	; ae2a  ......w.....l<P.
	defb 000h,00dh,036h,00fh,003h,01fh,067h,0cfh,0cfh,067h,01fh,003h,00fh,036h,00dh,000h	; ae3a  ..6...g..g...6..
	defb 000h,0e0h,078h,0beh,0ffh,0d1h,0feh,0bfh,0bfh,0feh,0d1h,0ffh,0beh,078h,0e0h,000h	; ae4a  ..x..........x..
	defb 000h,000h,03ch,033h,025h,02fh,017h,01fh,00fh,057h,03fh,06eh,039h,01fh,007h,000h	; ae5a  ..<3%/...W?n9...
	defb 000h,050h,03ch,06ch,0bch,0f6h,0f6h,0eeh,0bfh,077h,0fah,0fah,0bch,0c8h,0f0h,0c0h	; ae6a  .P<l.....w......

; ----------------------------------------------------------------------
; DATOS sprites_AE7A: El tipo A, ocho rumbos
;   0xae7a..0xaf7a  (256 bytes)
DATA_sprites_AE7A:
	defb 001h,003h,002h,006h,01fh,03dh,03bh,07bh,0fah,0fdh,01dh,005h,003h,001h,001h,001h	; ae7a  .....=;{........
	defb 080h,0c0h,040h,060h,0f8h,0bch,0dch,0deh,05fh,0bfh,0b8h,0a0h,0c0h,080h,080h,080h	; ae8a  ..@`...._.......
	defb 000h,03bh,07fh,03fh,01fh,01eh,01dh,00ch,00bh,007h,00eh,01dh,038h,010h,000h,000h	; ae9a  .;.?........8...
	defb 000h,00ch,0beh,0e6h,024h,0fch,0e8h,0ech,05eh,03eh,0fch,0feh,07eh,00eh,004h,000h	; aeaa  ....$...^>..~...
	defb 003h,003h,003h,007h,007h,00eh,011h,0feh,0feh,011h,00eh,007h,007h,003h,003h,003h	; aeba  ................
	defb 000h,080h,0e0h,0f0h,0f0h,038h,0deh,0f3h,0f3h,0deh,038h,0f0h,0f0h,0e0h,080h,000h	; aeca  .....8....8.....
	defb 000h,000h,010h,038h,01dh,00eh,007h,00bh,00ch,01dh,01eh,01fh,03fh,07fh,03bh,000h	; aeda  ...8........?.;.
	defb 000h,004h,00eh,07eh,0feh,0fch,03eh,05eh,0ech,0e8h,0fch,024h,0e6h,0beh,00ch,000h	; aeea  ...~..>^...$....
	defb 001h,001h,001h,003h,005h,01dh,0fdh,0fah,07bh,03bh,03dh,01fh,006h,002h,003h,001h	; aefa  ........{;=.....
	defb 080h,080h,080h,0c0h,0a0h,0b8h,0bfh,05fh,0deh,0dch,0bch,0f8h,060h,040h,0c0h,080h	; af0a  ......._....`@..
	defb 000h,020h,070h,07eh,07fh,03fh,07ch,07ah,037h,017h,03fh,024h,067h,07dh,030h,000h	; af1a  . p~.?|z7.?$g}0.
	defb 000h,000h,008h,01ch,0b8h,070h,0e0h,0d0h,030h,0b8h,078h,0f8h,0fch,0feh,0dch,000h	; af2a  .....p..0.x.....
	defb 000h,001h,007h,00fh,00fh,01ch,07bh,0cfh,0cfh,07bh,01ch,00fh,00fh,007h,001h,000h	; af3a  ......{..{......
	defb 0c0h,0c0h,0c0h,0e0h,0e0h,070h,088h,07fh,07fh,088h,070h,0e0h,0e0h,0c0h,0c0h,0c0h	; af4a  .....p....p.....
	defb 000h,030h,07dh,067h,024h,03fh,017h,037h,07ah,07ch,03fh,07fh,07eh,070h,020h,000h	; af5a  .0}g$?.7z|?.~p .
	defb 000h,0dch,0feh,0fch,0f8h,078h,0b8h,030h,0d0h,0e0h,070h,0b8h,01ch,008h,000h,000h	; af6a  .....x.0..p.....

; ----------------------------------------------------------------------
; DATOS sprites_AF7A: El tipo B, dos dibujos
;   0xaf7a..0xafba  (64 bytes)
DATA_sprites_AF7A:
	defb 007h,01fh,03fh,07eh,07bh,0f6h,0fdh,0ebh,0ebh,0fdh,0f6h,07bh,07eh,03fh,01fh,007h	; af7a  ..?~{......{~?..
	defb 0e0h,0f8h,0fch,07eh,0deh,06fh,0bfh,0d7h,0d7h,0bfh,06fh,0deh,07eh,0fch,0f8h,0e0h	; af8a  ...~.o....o.~...
	defb 007h,01fh,03fh,07ch,07bh,0feh,0edh,0fbh,0ebh,0edh,0f6h,07fh,07dh,03fh,01fh,007h	; af9a  ..?|{.......}?..
	defb 0e0h,0f8h,0fch,0beh,0feh,06fh,0b7h,0d7h,0dfh,0b7h,07fh,0deh,03eh,0fch,0f8h,0e0h	; afaa  .....o......>...

; ----------------------------------------------------------------------
; DATOS sprites_AFBA: La llama del motor, dieciseis rumbos
;   0xafba..0xb1ba  (512 bytes)
DATA_sprites_AFBA:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,008h,014h,01ch,01ch,008h	; afba  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,010h,028h,038h,038h,010h	; afca  ............(88.
	defb 000h,000h,000h,000h,000h,000h,000h,060h,0a0h,0e0h,0c0h,000h,003h,005h,007h,006h	; afda  .......`........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; afea  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,070h,0d0h,0e0h,000h,003h,005h,007h,006h	; affa  ........p.......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b00a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,070h,0d0h,0e0h,000h,000h,007h,00dh,00eh	; b01a  ........p.......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b02a  ................
	defb 000h,000h,000h,070h,0e8h,070h,000h,000h,000h,000h,070h,0e8h,070h,000h,000h,000h	; b03a  ...p.p....p.p...
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b04a  ................
	defb 00eh,00dh,007h,000h,000h,0e0h,0d0h,070h,000h,000h,000h,000h,000h,000h,000h,000h	; b05a  .......p........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b06a  ................
	defb 006h,007h,005h,003h,000h,0e0h,0d0h,070h,000h,000h,000h,000h,000h,000h,000h,000h	; b07a  .......p........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b08a  ................
	defb 006h,007h,005h,003h,000h,0c0h,0e0h,0a0h,060h,000h,000h,000h,000h,000h,000h,000h	; b09a  ........`.......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b0aa  ................
	defb 008h,01ch,01ch,014h,008h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b0ba  ................
	defb 010h,038h,038h,028h,010h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b0ca  .88(............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b0da  ................
	defb 060h,0e0h,0a0h,0c0h,000h,003h,007h,005h,006h,000h,000h,000h,000h,000h,000h,000h	; b0ea  `...............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b0fa  ................
	defb 060h,0e0h,0a0h,0c0h,000h,007h,00bh,00eh,000h,000h,000h,000h,000h,000h,000h,000h	; b10a  `...............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b11a  ................
	defb 070h,0b0h,0e0h,000h,000h,007h,00bh,00eh,000h,000h,000h,000h,000h,000h,000h,000h	; b12a  p...............
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b13a  ................
	defb 000h,000h,000h,00eh,017h,00eh,000h,000h,000h,000h,00eh,017h,00eh,000h,000h,000h	; b14a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b15a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00eh,00bh,007h,000h,000h,0e0h,0b0h,070h	; b16a  ...............p
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b17a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00eh,00bh,007h,000h,0c0h,0a0h,0e0h,060h	; b18a  ...............`
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b19a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,006h,005h,007h,003h,000h,0c0h,0a0h,0e0h,060h	; b1aa  ...............`

; ----------------------------------------------------------------------
; DATOS sprites_B1BA: El deposito y la potencia del espacio
;   0xb1ba..0xb1fa  (64 bytes)
DATA_sprites_B1BA:
	defb 01fh,030h,06fh,0dfh,0b0h,0b0h,0b1h,0b0h,0b0h,0b1h,0b1h,0b1h,0dfh,06fh,030h,01fh	; b1ba  .0o..........o0.
	defb 0f0h,018h,0ech,0f6h,01ah,01ah,0fah,03ah,03ah,0fah,0fah,0fah,0f6h,0ech,018h,0f0h	; b1ca  .......::.......
	defb 000h,000h,0feh,0e7h,0e3h,0e3h,0e3h,0e7h,0feh,0e0h,0e6h,0ebh,0ebh,0e6h,000h,000h	; b1da  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,046h,056h,056h,02ch,000h,000h	; b1ea  ..........FVV,..

; ----------------------------------------------------------------------
; DATOS sprites_B1FA: La explosion del espacio, tres dibujos
;   0xb1fa..0xb25a  (96 bytes)
DATA_sprites_B1FA:
	defb 000h,000h,000h,000h,001h,010h,00dh,001h,016h,003h,004h,00dh,001h,000h,000h,000h	; b1fa  ................
	defb 000h,000h,000h,000h,000h,020h,040h,080h,0d0h,000h,050h,000h,000h,000h,000h,000h	; b20a  ..... @...P.....
	defb 003h,00bh,03dh,07fh,075h,0fah,075h,0a0h,0f4h,0a8h,075h,0e8h,075h,03fh,0bdh,00bh	; b21a  ..=.u.u...u.u?..
	defb 000h,084h,060h,0b8h,07ch,02eh,05ch,02ah,05eh,02bh,05fh,0aeh,058h,0fch,068h,080h	; b22a  ..`.|.\*^+_.X.h.
	defb 000h,000h,000h,00dh,01fh,032h,020h,060h,038h,01ch,03ch,030h,01eh,01fh,003h,000h	; b23a  .....2 `8.<0....
	defb 000h,000h,0d8h,0dch,0fch,07ch,01eh,00eh,014h,03ch,018h,03ch,0bch,0e8h,0c0h,000h	; b24a  .....|...<.<....

; ----------------------------------------------------------------------
; DATOS resto_sprites: Cuatro bytes 7F que no son de ningun sprite
;   0xb25a..0xb25e  (4 bytes)
DATA_resto_sprites:
	defb 07fh,07fh,07fh,07fh	; b25a

; ======================================================================
; CODIGO 0xb25e..0xb2c7  (105 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  EL SONIDO  =====
; ----------------------------------------------------------------------
sonido:		; En cada cuadro: atiende el pedido y hace andar las seis voces
	call atiende_pedido		;b25e
	call tapa_musica		;b261
	ld ix,0eac4h		;b264   ; la primera voz
	ld b,006h		;b268   ; seis: tres de musica y tres de efectos
una_voz:		; Si suena
	push bc			;b26a
	bit 7,(ix+000h)		;b26b   ; bit 7: en marcha
	call nz,anda_voz		;b26f
	ld de,00020h		;b272   ; 32 bytes por voz
	add ix,de		;b275
	pop bc			;b277
	djnz una_voz		;b278
	ret			;b27a
tapa_musica:		; Las tres de efectos callan a las tres de musica del mismo canal
	ld c,000h		;b27b
	ld b,003h		;b27d   ; tres
	ld hl,0eb04h		;b27f   ; antes de la primera de efectos
	ld de,00020h		;b282
mira_efecto:		; Uno
	add hl,de			;b285
	bit 7,(hl)		;b286   ; suena?
	jp nz,calla_musica		;b288
	push hl			;b28b
	push de			;b28c
	ld de,00060h		;b28d   ; tres voces atras
	or a			;b290
	sbc hl,de		;b291
	res 2,(hl)		;b293   ; bit 2: la musica, libre
	jp siguiente_efecto		;b295
calla_musica:		; La misma voz de la musica
	push hl			;b298
	push de			;b299
	ld de,00060h		;b29a
	or a			;b29d
	sbc hl,de		;b29e   ; bit 2: tapada
	set 2,(hl)		;b2a0
siguiente_efecto:		; El otro
	pop de			;b2a2
	pop hl			;b2a3
	djnz mira_efecto		;b2a4
	ret			;b2a6
atiende_pedido:		; El numero pedido, de 81 a 91
	ld a,(0eac0h)		;b2a7   ; el sonido pedido
	bit 7,a		;b2aa   ; nada valido?
	jp z,calla_todo		;b2ac   ; sin voces
	cp 0ffh		;b2af   ; FF tampoco
	jp z,calla_todo		;b2b1
	ld hl,0b2d5h		;b2b4   ; desde el ultimo de la lista
	ld bc,0000fh		;b2b7   ; quince
	cpdr		;b2ba   ; cual es
	ret nz			;b2bc   ; no esta: 83 y 84 no existen
	ld hl,0b2d6h		;b2bd   ; su rutina
	add hl,bc			;b2c0
	add hl,bc			;b2c1
	ld a,(hl)			;b2c2
	inc hl			;b2c3
	ld h,(hl)			;b2c4
	ld l,a			;b2c5
	jp (hl)			;b2c6

; ----------------------------------------------------------------------
; DATOS numeros: Los quince sonidos que hay; faltan el 83 y el 84
;   0xb2c7..0xb2d6  (15 bytes)
DATA_numeros:
	defb 081h,082h,085h,086h,08ch,088h,089h,08ah,08bh,087h,08dh,08eh,08fh,090h,091h	; b2c7  ...............

; ----------------------------------------------------------------------
; DATOS rutinas_sonido: Una rutina por sonido
;   0xb2d6..0xb2f4  (30 bytes)
DATA_rutinas_sonido:
	defw 0b2f4h,0b30dh,0b326h,0b33fh,0b358h	; b2d6
	defw 0b369h,0b380h,0b38eh,0b3aah,0b3c7h	; b2e0
	defw 0b3d8h,0b3eeh,0b3ffh,0b410h,0b42dh	; b2ea

; ======================================================================
; CODIGO 0xb2f4..0xb538  (580 bytes)
; ======================================================================


sonido_81:		; El tiro del enemigo del espacio
	ld hl,0eac1h		;b2f4   ; que efectos suenan
	ld a,(hl)			;b2f7
	and 0fch		;b2f8   ; con otro efecto en marcha?
	set 1,(hl)		;b2fa   ; lo apunta aunque no vaya a sonar
	jp nz,pedido_atendido		;b2fc   ; no suena
	ld c,0b8h		;b2ff   ; el mezclador, solo tonos
	call mezclador		;b301
	ld hl,0b85ch		;b304   ; datos: ficha 81 tiro enemigo
	ld de,0eb64h		;b307
	jp pon_sonido		;b30a
sonido_82:		; El tiro
	ld hl,0eac1h		;b30d   ; que efectos suenan
	ld a,(hl)			;b310
	and 0feh		;b311   ; con cualquier efecto que no sea el mismo
	jp nz,pedido_atendido		;b313
	set 0,(hl)		;b316
	ld c,0b8h		;b318   ; el mezclador, solo tonos
	call mezclador		;b31a
	ld hl,0b875h		;b31d   ; datos: ficha 82 tiro
	ld de,0eb64h		;b320
	jp pon_sonido		;b323
sonido_85:		; El deposito
	ld hl,0eac1h		;b326   ; que efectos suenan
	ld a,(hl)			;b329
	and 0f0h		;b32a   ; con el de la potencia o la explosion, no
	jp nz,pedido_atendido		;b32c
	set 3,(hl)		;b32f
	ld c,0b8h		;b331   ; el mezclador, solo tonos
	call mezclador		;b333
	ld hl,0b8aah		;b336   ; datos: ficha 85 deposito
	ld de,0eb44h		;b339
	jp pon_sonido		;b33c
sonido_86:		; La potencia
	ld hl,0eac1h		;b33f   ; que efectos suenan
	ld a,(hl)			;b342
	and 0e0h		;b343   ; con la explosion, no
	jp nz,pedido_atendido		;b345
	set 4,(hl)		;b348
	ld c,0b8h		;b34a   ; el mezclador, solo tonos
	call mezclador		;b34c
	ld hl,0b8d1h		;b34f   ; datos: ficha 86 potencia
	ld de,0eb44h		;b352
	jp pon_sonido		;b355
musica_8C:		; La de la nave nodriza
	call calla_todo		;b358   ; calla todo
	ld c,0b8h		;b35b   ; el mezclador, solo tonos
	call mezclador		;b35d
	ld hl,0b8feh		;b360   ; datos: ficha 8C musica nodriza
	ld de,0eac4h		;b363   ; la primera voz
	jp pon_sonido		;b366
sonido_88:		; No lo pide nadie
	ld hl,0eac1h		;b369   ; que efectos suenan
	ld a,(hl)			;b36c
	and 0dfh		;b36d   ; casi siempre puede
	jp nz,pedido_atendido		;b36f
	ld c,0b8h		;b372   ; el mezclador, solo tonos
	call mezclador		;b374
	ld hl,0ba21h		;b377   ; datos: ficha 88 sin uso
	ld de,0eb44h		;b37a
	jp pon_sonido		;b37d
sonido_89:		; El pitido
	ld c,0b8h		;b380   ; el mezclador, solo tonos
	call mezclador		;b382
	ld hl,0ba47h		;b385   ; datos: ficha 89 pitido
	ld de,0eb44h		;b388
	jp pon_sonido		;b38b
sonido_8A:		; La explosion de la nave
	ld hl,0eac1h		;b38e   ; que efectos suenan
	ld a,(hl)			;b391
	and 080h		;b392   ; con algo en el bit 7, no
	jp nz,pedido_atendido		;b394
	set 6,(hl)		;b397
	call calla_todo		;b399   ; calla todo
	ld c,09ch		;b39c   ; el mezclador, con ruido
	call mezclador		;b39e
	ld hl,0ba5ah		;b3a1   ; datos: ficha 8A explosion nave
	ld de,0eac4h		;b3a4   ; la primera voz
	jp pon_sonido		;b3a7
sonido_8B:		; La explosion de un enemigo
	ld hl,0eac1h		;b3aa   ; que efectos suenan
	ld a,(hl)			;b3ad
	and 0fah		;b3ae   ; con otros, no
	jp nz,pedido_atendido		;b3b0
	set 2,(hl)		;b3b3
	xor a			;b3b5
	ld (0eb44h),a		;b3b6   ; calla el efecto del segundo canal
	ld c,09ch		;b3b9   ; el mezclador, con ruido
	call mezclador		;b3bb
	ld hl,0baaah		;b3be   ; datos: ficha 8B explosion
	ld de,0eb64h		;b3c1
	jp pon_sonido		;b3c4
musica_87:		; La de las escenas
	call calla_todo		;b3c7   ; calla todo
	ld c,0b8h		;b3ca   ; el mezclador, solo tonos
	call mezclador		;b3cc
	ld hl,0bacah		;b3cf   ; datos: ficha 87 musica escenas
	ld de,0eac4h		;b3d2   ; la primera voz
	jp pon_sonido		;b3d5
sonido_8D:		; El estallido de la nave nodriza
	call calla_todo		;b3d8   ; calla todo
	ld hl,0eac1h		;b3db   ; que efectos suenan
	set 7,(hl)		;b3de
	ld c,09ch		;b3e0   ; el mezclador, con ruido
	call mezclador		;b3e2
	ld hl,0bca9h		;b3e5   ; datos: ficha 8D estallido
	ld de,0eac4h		;b3e8   ; la primera voz
	jp pon_sonido		;b3eb
musica_8E:		; La del principio
	call calla_todo		;b3ee   ; calla todo
	ld c,0b8h		;b3f1   ; el mezclador, solo tonos
	call mezclador		;b3f3
	ld hl,0bcf8h		;b3f6   ; datos: ficha 8E musica principio
	ld de,0eac4h		;b3f9   ; la primera voz
	jp pon_sonido		;b3fc
musica_8F:		; La del final
	call calla_todo		;b3ff   ; calla todo
	ld c,0b8h		;b402   ; el mezclador, solo tonos
	call mezclador		;b404
	ld hl,0bd98h		;b407   ; datos: ficha 8F musica final
	ld de,0eac4h		;b40a   ; la primera voz
	jp pon_sonido		;b40d
sonido_90:		; El golpe en la nave nodriza
	ld hl,0eac1h		;b410   ; que efectos suenan
	ld a,(hl)			;b413
	and 0fah		;b414   ; con otros, no
	jp nz,pedido_atendido		;b416
	set 2,(hl)		;b419
	xor a			;b41b
	ld (0eb44h),a		;b41c   ; calla el efecto del segundo canal
	ld c,09ch		;b41f   ; el mezclador, con ruido
	call mezclador		;b421
	ld hl,0be2fh		;b424   ; datos: ficha 90 golpe
	ld de,0eb64h		;b427
	jp pon_sonido		;b42a
sonido_91:		; Silencio; no lo pide nadie
	call calla_todo		;b42d   ; calla todo
	jp pedido_atendido		;b430
pon_sonido:		; HL: cuantas voces y nueve bytes por voz; DE, la primera
	ld b,(hl)			;b433   ; cuantas
	inc hl			;b434
pon_voz:		; Nueve bytes de la ROM y 23 de cuentas
	push bc			;b435
	ld bc,00009h		;b436   ; los nueve
	ldir		;b439
	ld a,020h		;b43b   ; la pila de las llamadas, al final
	ld (de),a			;b43d
	inc de			;b43e   ; la nota acaba en el primer cuadro
	ld a,001h		;b43f
	ld (de),a			;b441
	inc de			;b442   ; lo demas, a cero
	xor a			;b443
	ld b,015h		;b444
cero_en_voz:		; Uno
	ld (de),a			;b446
	inc de			;b447
	djnz cero_en_voz		;b448
	pop bc			;b44a
	djnz pon_voz		;b44b
pedido_atendido:		; 80: nada pendiente
	ld a,080h		;b44d
	ld (0eac0h),a		;b44f   ; el sonido pedido
	ret			;b452

; ----------------------------------------------------------------------
; =====  Una voz, un cuadro  =====
; ----------------------------------------------------------------------
anda_voz:		; Cuenta la nota, pone el tono y pone el volumen
	ld e,(ix+00ch)		;b453   ; los cuadros que lleva
	ld d,(ix+00dh)		;b456   ; su byte alto
	inc de			;b459   ; un cuadro mas
	ld (ix+00ch),e		;b45a   ; los cuadros que lleva
	ld (ix+00dh),d		;b45d   ; su byte alto
	ld l,(ix+00ah)		;b460   ; lo que dura la nota
	ld h,(ix+00bh)		;b463   ; su byte alto
	or a			;b466
	sbc hl,de		;b467   ; ha llegado?
	call z,lee_partitura		;b469   ; si: lo siguiente de la partitura
	ld e,(ix+010h)		;b46c   ; el periodo de la nota
	ld d,(ix+011h)		;b46f   ; su byte alto
	ld a,e			;b472   ; periodo 0: silencio
	or d			;b473
	jr nz,pon_periodo		;b474
	ld (ix+016h),000h		;b476   ; volumen 0
	jp pon_volumen		;b47a
pon_periodo:		; Seguido, deslizando o con vibrato
	bit 5,(ix+000h)		;b47d   ; bit 5: deslizando
	jr nz,desliza		;b481
	ld a,(ix+006h)		;b483   ; la lista de vibrato
	or a			;b486   ; sin vibrato
	jr nz,con_vibrato		;b487
	ld (ix+012h),e		;b489   ; el periodo de este cuadro
	ld (ix+013h),d		;b48c   ; su byte alto
	jp volumen		;b48f
puntero_uno:		; HL, la palabra A de la tabla, contando desde 1
	dec a			;b492   ; la lista 1 es la primera
	ld c,a			;b493
	ld b,000h		;b494
	add hl,bc			;b496   ; dos bytes por puntero
	add hl,bc			;b497
	ld a,(hl)			;b498
	inc hl			;b499
	ld h,(hl)			;b49a   ; HL, la lista
	ld l,a			;b49b
	ret			;b49c
con_vibrato:		; Una lista de correcciones
	ld hl,0be76h		;b49d   ; las dos listas
	call puntero_uno		;b4a0
	call lee_vibrato		;b4a3
	jr volumen		;b4a6
desliza:		; Del periodo al siguiente, en proporcion al tiempo
	push de			;b4a8
	ld l,(ix+014h)		;b4a9   ; el periodo al que va
	ld h,(ix+015h)		;b4ac   ; su byte alto
	or a			;b4af
	sbc hl,de		;b4b0
	push af			;b4b2   ; el signo
	ld a,l			;b4b3
	jp p,proporcion		;b4b4
	neg		;b4b7   ; en positivo
proporcion:		; Lo que lleva por lo que falta, entre lo que dura
	ld h,a			;b4b9   ; cuanto hay de uno a otro
	ld e,(ix+00ch)		;b4ba   ; los cuadros que lleva
	call multiplica		;b4bd   ; por los cuadros que lleva
	ld e,(ix+00ah)		;b4c0   ; lo que dura la nota
	call divide_8		;b4c3   ; entre lo que dura
	ld e,a			;b4c6
	ld d,000h		;b4c7
	pop af			;b4c9
	ld a,e			;b4ca
	jp p,suma_proporcion		;b4cb
	neg		;b4ce   ; con su signo
	jr z,suma_proporcion		;b4d0
	dec d			;b4d2
	ld e,a			;b4d3
suma_proporcion:		; El periodo de este cuadro
	pop hl			;b4d4
	add hl,de			;b4d5
	ex de,hl			;b4d6
	ld (ix+012h),e		;b4d7   ; el periodo de este cuadro
	ld (ix+013h),d		;b4da   ; su byte alto
	ld a,(ix+006h)		;b4dd   ; la lista de vibrato
	or a			;b4e0
	jp nz,con_vibrato		;b4e1
volumen:		; Fijo o por lista
	ld a,(ix+007h)		;b4e4   ; la lista de volumen
	or a			;b4e7
	jr nz,volumen_por_lista		;b4e8   ; por lista
	ld a,(ix+008h)		;b4ea   ; el volumen
	and 00fh		;b4ed   ; cuatro bits
	ld (ix+016h),a		;b4ef   ; el volumen de este cuadro
	jr al_psg		;b4f2
volumen_por_lista:		; Las quince listas
	res 7,a		;b4f4
	ld hl,0be58h		;b4f6   ; la tabla
	call puntero_uno		;b4f9
	call lee_volumen		;b4fc
al_psg:		; Tapada no escribe
	bit 6,(ix+000h)		;b4ff   ; bit 6: solo volumen
	jr nz,pon_volumen		;b503
	ld hl,0b538h		;b505   ; el registro del tono, byte bajo
	call registro_de		;b508
	ld a,(ix+012h)		;b50b   ; el periodo de este cuadro
	ld e,a			;b50e
	ld a,c			;b50f
	call escribe_psg		;b510
	ld hl,0b53ch		;b513   ; y el alto
	call registro_de		;b516
	ld a,c			;b519
	cp 006h		;b51a   ; el ruido no tiene byte alto
	jr z,pon_volumen		;b51c
	ld a,(ix+013h)		;b51e   ; su byte alto
	and 00fh		;b521
	ld e,a			;b523
	ld a,c			;b524
	call escribe_psg		;b525
pon_volumen:		; El registro del volumen
	ld hl,0b540h		;b528   ; datos: registros volumen
	call registro_de		;b52b
	ld a,(ix+016h)		;b52e   ; el volumen de este cuadro
	and 01fh		;b531
	ld e,a			;b533
	ld a,c			;b534
	jp escribe_psg		;b535

; ----------------------------------------------------------------------
; DATOS registros_bajo: Registro del PSG por canal: tono, byte bajo; el cuarto
;   es el ruido
;   0xb538..0xb53c  (4 bytes)
DATA_registros_bajo:
	defb 000h,002h,004h,006h	; b538

; ----------------------------------------------------------------------
; DATOS registros_alto: Tono, byte alto
;   0xb53c..0xb540  (4 bytes)
DATA_registros_alto:
	defb 001h,003h,005h,006h	; b53c

; ----------------------------------------------------------------------
; DATOS registros_volumen: Volumen: el ruido usa el del canal C
;   0xb540..0xb544  (4 bytes)
DATA_registros_volumen:
	defb 008h,009h,00ah,00ah	; b540

; ======================================================================
; CODIGO 0xb544..0xb59f  (91 bytes)
; ======================================================================


lista_desde:		; Vuelve al principio de la lista
	ld (ix+00eh),a		;b544   ; por donde va la lista de volumen
lee_volumen:		; Dos valores por byte
	push hl			;b547
	ld a,(ix+00eh)		;b548   ; por donde va la lista de volumen
	srl a		;b54b   ; dos por byte
	push af			;b54d
	ld c,a			;b54e
	ld b,000h		;b54f
	add hl,bc			;b551
	pop af			;b552
	ld a,(hl)			;b553
	pop hl			;b554
	jr c,suma_volumen		;b555   ; el segundo
	rrca			;b557   ; el primero, abajo
	rrca			;b558
	rrca			;b559
	rrca			;b55a
	or a			;b55b
	jr z,lista_desde		;b55c   ; 0: a empezar otra vez
	cp 010h		;b55e   ; 1: se queda donde esta
	jr nz,mira_corte		;b560
	dec (ix+00eh)		;b562   ; por donde va la lista de volumen
	jr lee_volumen		;b565
mira_corte:		; 2: silencio
	cp 020h		;b567
	jr z,mudo		;b569
suma_volumen:		; Del 3 al F, contra el de la voz
	inc (ix+00eh)		;b56b   ; por donde va la lista de volumen
	or 0f0h		;b56e
	add a,(ix+008h)		;b570   ; el volumen
	inc a			;b573   ; menos quince
	jr c,apunta_volumen		;b574   ; si no pasa de cero, silencio
mudo:		; Volumen 0
	xor a			;b576
apunta_volumen:		; El de este cuadro
	ld (ix+016h),a		;b577   ; el volumen de este cuadro
	ret			;b57a
vibrato_desde:		; Vuelve al principio de la lista
	ld (ix+00fh),a		;b57b   ; por donde va la de vibrato
lee_vibrato:		; Dos valores por byte
	push hl			;b57e
	ld a,(ix+00fh)		;b57f   ; por donde va la de vibrato
	srl a		;b582   ; dos por byte
	push af			;b584
	ld c,a			;b585
	ld b,000h		;b586
	add hl,bc			;b588
	pop af			;b589
	ld a,(hl)			;b58a
	pop hl			;b58b
	jr c,$+22		;b58c   ; el segundo
	rrca			;b58e
	rrca			;b58f
	rrca			;b590
	rrca			;b591
	or a			;b592
	jp z,vibrato_desde		;b593   ; 0: a empezar otra vez
	cp 010h		;b596
	jr nz,$+10		;b598   ; 1: se queda donde esta
	dec (ix+00fh)		;b59a   ; por donde va la de vibrato
	jr lee_vibrato		;b59d

; ----------------------------------------------------------------------
; DATOS resto_corte: Codigo que no se ejecuta (cp 20 / ret z): el salto de
;   B598 pasa por encima
;   0xb59f..0xb5a2  (3 bytes)
DATA_resto_corte:
	defb 0feh,020h,0c8h	; b59f

; ======================================================================
; CODIGO 0xb5a2..0xb65f  (189 bytes)
; ======================================================================


suma_vibrato:		; Lo que falta hasta 15, sumado al periodo
	inc (ix+00fh)		;b5a2   ; por donde va la de vibrato
	cpl			;b5a5   ; cambia el sentido
	and 00fh		;b5a6
	ld l,a			;b5a8
	ld h,000h		;b5a9
	ex de,hl			;b5ab
	add hl,de			;b5ac
	ld (ix+012h),l		;b5ad   ; el periodo de este cuadro
	ld (ix+013h),h		;b5b0   ; su byte alto
	ret			;b5b3
lee_partitura:		; La voz ha acabado la nota
	ld e,(ix+003h)		;b5b4   ; por donde lee
	ld d,(ix+004h)		;b5b7   ; su byte alto
sigue_leyendo:		; Otro byte
	ld a,(de)			;b5ba
	inc de			;b5bb   ; el siguiente
	cp 0e0h		;b5bc   ; E0 o mas: una orden
	jp nc,orden		;b5be
	bit 3,(ix+000h)		;b5c1   ; bit 3: periodos sueltos
	jr nz,periodo_suelto		;b5c5
	or a			;b5c7
	jp p,pon_duracion		;b5c8   ; menos de 80: la misma nota con otra duracion
	sub 080h		;b5cb   ; 80: silencio
	jr z,busca_periodo		;b5cd
	add a,(ix+005h)		;b5cf   ; con el transporte
busca_periodo:		; Dos bytes por nota
	ld hl,0b78eh		;b5d2   ; la tabla
	ld c,a			;b5d5
	ld b,000h		;b5d6
	add hl,bc			;b5d8
	add hl,bc			;b5d9
	ld a,(hl)			;b5da
	ld (ix+010h),a		;b5db   ; el periodo de la nota
	inc hl			;b5de
	ld a,(hl)			;b5df
	ld (ix+011h),a		;b5e0   ; su byte alto
	bit 5,(ix+000h)		;b5e3   ; deslizando?
	jr z,misma_duracion		;b5e7
	ld a,(de)			;b5e9
	inc de			;b5ea
	sub 080h		;b5eb   ; la nota a la que va
	add a,(ix+005h)		;b5ed   ; el transporte
	ld hl,0b78eh		;b5f0   ; la tabla
	ld c,a			;b5f3
	ld b,000h		;b5f4
	add hl,bc			;b5f6
	add hl,bc			;b5f7
	ld a,(hl)			;b5f8
	ld (ix+014h),a		;b5f9   ; el periodo al que va
	inc hl			;b5fc
	ld a,(hl)			;b5fd
	ld (ix+015h),a		;b5fe   ; su byte alto
lee_duracion:		; Detras de la nota
	ld a,(de)			;b601
tras_duracion:		; DE, lo siguiente
	inc de			;b602
pon_duracion:		; Por el compas
	push de			;b603
	ld h,a			;b604
	ld e,(ix+002h)		;b605   ; el compas
	call multiplica		;b608
	pop de			;b60b
	ld (ix+00ah),l		;b60c   ; lo que dura la nota
	ld (ix+00bh),h		;b60f   ; su byte alto
nota_nueva:		; Las cuentas a cero
	xor a			;b612
	ld (ix+00eh),a		;b613   ; por donde va la lista de volumen
	ld (ix+00fh),a		;b616   ; por donde va la de vibrato
	ld (ix+003h),e		;b619   ; por donde lee
	ld (ix+004h),d		;b61c   ; su byte alto
	xor a			;b61f
	ld (ix+00ch),a		;b620   ; los cuadros que lleva
	ld (ix+00dh),a		;b623   ; su byte alto
	ret			;b626
periodo_suelto:		; Dos bytes, el alto primero
	ld (ix+011h),a		;b627   ; su byte alto
	ld a,(de)			;b62a
	inc de			;b62b
	ld (ix+010h),a		;b62c   ; el periodo de la nota
	bit 5,(ix+000h)		;b62f   ; deslizando?
	jr z,lee_duracion		;b633
	ld a,(de)			;b635
	inc de			;b636
	ld (ix+015h),a		;b637   ; su byte alto
	ld a,(de)			;b63a
	inc de			;b63b
	ld (ix+014h),a		;b63c   ; el periodo al que va
	jr lee_duracion		;b63f
misma_duracion:		; Si lo que sigue es otra nota, dura lo mismo
	ld a,(de)			;b641
	or a			;b642
	jp p,tras_duracion		;b643
	jr nota_nueva		;b646
orden:		; E0 a EF
	ld hl,tras_orden		;b648   ; donde vuelve
	push hl			;b64b
	and 01fh		;b64c   ; 0 a 15
	ld hl,0b65fh		;b64e   ; la tabla
	ld c,a			;b651
	ld b,000h		;b652
	add hl,bc			;b654
	add hl,bc			;b655
	ld a,(hl)			;b656
	inc hl			;b657
	ld h,(hl)			;b658
	ld l,a			;b659
	jp (hl)			;b65a
tras_orden:		; Lo siguiente
	inc de			;b65b
	jp sigue_leyendo		;b65c

; ----------------------------------------------------------------------
; DATOS ordenes: Dieciseis rutinas
;   0xb65f..0xb67f  (32 bytes)
DATA_ordenes:
	defw 0b67fh,0b68ch,0b6bbh,0b691h	; b65f  -> orden_E0 orden_E1 orden_E2 orden_E3
	defw 0b698h,0b69dh,0b6a3h,0b6a9h	; b667  -> orden_E4 orden_E5 orden_E6 orden_E7
	defw 0b6afh,0b6b5h,0b6eeh,0b709h	; b66f  -> orden_E8 orden_E9 orden_EA orden_EB
	defw 0b71ch,0b6c8h,0b684h,0b6dah	; b677  -> orden_EC orden_ED orden_EE orden_EF

; ======================================================================
; CODIGO 0xb67f..0xb77b  (252 bytes)
; ======================================================================


orden_E0:		; El compas
	ld a,(de)			;b67f
	ld (ix+002h),a		;b680   ; el compas
	ret			;b683
orden_EE:		; Suma al transporte
	ld a,(de)			;b684
	add a,(ix+005h)		;b685   ; el transporte
	ld (ix+005h),a		;b688   ; el transporte
	ret			;b68b
orden_E1:		; El volumen
	ld a,(de)			;b68c
	ld (ix+008h),a		;b68d   ; el volumen
	ret			;b690
orden_E3:		; El mezclador, con ruido
	ld c,09ch		;b691
	call mezclador		;b693
	dec de			;b696   ; sin parametros
	ret			;b697
orden_E4:		; La lista de volumen
	ld a,(de)			;b698
	ld (ix+007h),a		;b699   ; la lista de volumen
	ret			;b69c
orden_E5:		; Salta
	ex de,hl			;b69d   ; la palabra que sigue es a donde
	ld e,(hl)			;b69e
	inc hl			;b69f
	ld d,(hl)			;b6a0
	dec de			;b6a1   ; tras_orden suma uno
	ret			;b6a2
orden_E6:		; Desde aqui, deslizando
	set 5,(ix+000h)		;b6a3   ; las marcas de la voz
	dec de			;b6a7
	ret			;b6a8
orden_E7:		; Deja de deslizar
	res 5,(ix+000h)		;b6a9   ; las marcas de la voz
	dec de			;b6ad
	ret			;b6ae
orden_E8:		; Periodos sueltos
	set 3,(ix+000h)		;b6af   ; las marcas de la voz
	dec de			;b6b3
	ret			;b6b4
orden_E9:		; Otra vez notas
	res 3,(ix+000h)		;b6b5   ; las marcas de la voz
	dec de			;b6b9
	ret			;b6ba
orden_E2:		; Fin de la voz
	call calla_canal		;b6bb
	xor a			;b6be
	ld (0eac1h),a		;b6bf   ; que efectos suenan
	ld (ix+000h),a		;b6c2   ; las marcas de la voz
	pop hl			;b6c5   ; no vuelve a la partitura
	pop hl			;b6c6
	ret			;b6c7
orden_ED:		; Fin, y el mezclador sin ruido
	call calla_canal		;b6c8
	xor a			;b6cb
	ld (0eac1h),a		;b6cc   ; que efectos suenan
	ld (ix+000h),a		;b6cf   ; las marcas de la voz
	ld c,0b8h		;b6d2   ; solo tonos
	call mezclador		;b6d4
	pop hl			;b6d7
	pop hl			;b6d8
	ret			;b6d9
orden_EF:		; Fin, y calla todo
	call calla_canal		;b6da
	xor a			;b6dd
	ld (0eac1h),a		;b6de   ; que efectos suenan
	ld (ix+000h),a		;b6e1   ; las marcas de la voz
	ld c,0b8h		;b6e4   ; solo tonos
	call mezclador		;b6e6
	pop hl			;b6e9
	pop hl			;b6ea
	jp sonido_91		;b6eb
orden_EA:		; Llama
	ld a,(de)			;b6ee
	ld c,a			;b6ef
	inc de			;b6f0
	ld a,(de)			;b6f1
	ld b,a			;b6f2
	push bc			;b6f3
	push ix		;b6f4
	pop hl			;b6f6   ; la pila de la voz crece hacia abajo
	dec (ix+009h)		;b6f7   ; la pila de la voz
	ld c,(ix+009h)		;b6fa   ; la pila de la voz
	dec (ix+009h)		;b6fd   ; la pila de la voz
	ld b,000h		;b700
	add hl,bc			;b702
	ld (hl),d			;b703
	dec hl			;b704
	ld (hl),e			;b705
	pop de			;b706
	dec de			;b707
	ret			;b708
orden_EB:		; Vuelve
	push ix		;b709
	pop hl			;b70b
	ld c,(ix+009h)		;b70c   ; la pila de la voz
	ld b,000h		;b70f
	add hl,bc			;b711
	ld e,(hl)			;b712
	inc hl			;b713
	ld d,(hl)			;b714
	inc (ix+009h)		;b715   ; la pila de la voz
	inc (ix+009h)		;b718   ; la pila de la voz
	ret			;b71b
orden_EC:		; Repite: cual cuenta, cuantas veces y desde donde
	ld a,(de)			;b71c
	inc de			;b71d
	add a,017h		;b71e   ; las cuentas, desde el byte 17
	ld c,a			;b720
	ld b,000h		;b721
	push ix		;b723
	pop hl			;b725
	add hl,bc			;b726
	ld a,(hl)			;b727
	or a			;b728
	jr nz,una_menos		;b729   ; es la primera?
	ld a,(de)			;b72b
	ld (hl),a			;b72c
una_menos:		; Hasta cero
	inc de			;b72d
	dec (hl)			;b72e
	jp nz,orden_E5		;b72f   ; salta
	inc de			;b732
	ret			;b733
mezclador:		; C, al registro 7
	push de			;b734
	ld a,007h		;b735   ; el registro 7
	ld e,c			;b737   ; lo que se oye
	call escribe_psg		;b738
	pop de			;b73b
	ret			;b73c
registro_de:		; El de este canal
	ld a,(ix+001h)		;b73d   ; el canal
	and 00fh		;b740
	ld c,a			;b742
	ld b,000h		;b743
	add hl,bc			;b745
	ld c,(hl)			;b746
	ret			;b747
calla_canal:		; Volumen 0
	ld hl,0b540h		;b748   ; datos: registros volumen
	call registro_de		;b74b
	ld a,c			;b74e
	ld e,000h		;b74f
escribe_psg:		; Si no la tapa un efecto
	bit 2,(ix+000h)		;b751   ; bit 2: tapada
	ret nz			;b755
	call 00093h		;b756   ; BIOS WRTPSG - Writes data to PSG-register
	di			;b759   ; sin interrupciones mientras se escribe en la VRAM
	ret			;b75a
calla_todo:		; Las seis voces y los tres volumenes
	ld hl,0eac4h		;b75b   ; la primera voz
	ld de,0eac5h		;b75e   ; la segunda casilla
	ld bc,000bfh		;b761   ; 192 bytes
	ld (hl),000h		;b764
	ldir		;b766
	xor a			;b768
	ld (0eac1h),a		;b769   ; que efectos suenan
volumenes_a_cero:		; Los tres
	ld b,003h		;b76c   ; tres
	ld a,008h		;b76e   ; desde el registro 8
un_volumen:		; Uno
	ld e,000h		;b770
	push af			;b772
	call 00093h		;b773   ; BIOS WRTPSG - Writes data to PSG-register
	pop af			;b776
	inc a			;b777
	djnz un_volumen		;b778
	ret			;b77a

; ----------------------------------------------------------------------
; DATOS resto_calla: Codigo repetido que no llama nadie: otra vez
;   volumenes_a_cero
;   0xb77b..0xb78a  (15 bytes)
DATA_resto_calla:
	defb 006h,003h,03eh,008h,01eh,000h,0f5h,0cdh,093h,000h,0f1h,03ch,010h,0f6h,0c9h	; b77b  ..>........<...

; ----------------------------------------------------------------------
; DATOS resto_sn76489: 9F BF DF FF: las cuatro ordenes que callan el chip de
;   sonido SN76489, que el MSX no lleva. No las lee nadie
;   0xb78a..0xb78e  (4 bytes)
DATA_resto_sn76489:
	defb 09fh,0bfh,0dfh,0ffh	; b78a

; ----------------------------------------------------------------------
; DATOS periodos: Silencio y 72 notas: 1023 a 17
;   0xb78e..0xb820  (146 bytes)
DATA_periodos:
	defw 00000h,003ffh,003c7h,00390h,0035dh,0032dh,002ffh,002d4h	; b78e
	defw 002abh,00285h,00261h,0023fh,0021eh,00200h,001e3h,001c8h	; b79e
	defw 001afh,00196h,00180h,0016ah,00156h,00143h,00130h,0011fh	; b7ae
	defw 0010fh,00100h,000f2h,000e4h,000d7h,000cbh,000c0h,000b5h	; b7be
	defw 000abh,000a1h,00098h,00090h,00088h,00080h,00079h,00072h	; b7ce
	defw 0006ch,00066h,00060h,0005bh,00055h,00051h,0004ch,00048h	; b7de
	defw 00044h,00040h,0003ch,00039h,00036h,00033h,00030h,0002dh	; b7ee
	defw 0002bh,00028h,00026h,00024h,00022h,00020h,0001eh,0001ch	; b7fe
	defw 0001bh,00019h,00018h,00017h,00015h,00014h,00013h,00012h	; b80e
	defw 00011h	; b81e

; ======================================================================
; CODIGO 0xb820..0xb83f  (31 bytes)
; ======================================================================


multiplica:		; HL = H x E
	ld d,000h		;b820
	ld l,d			;b822
	ld b,008h		;b823
bit_multiplica:		; Uno
	add hl,hl			;b825
	jr nc,sin_sumar		;b826
	add hl,de			;b828
sin_sumar:		; El siguiente
	djnz bit_multiplica		;b829
	ret			;b82b
divide_8:		; A = HL / E
	ld b,008h		;b82c
bit_divide:		; Uno
	adc hl,hl		;b82e
	ld a,h			;b830
	jr c,cabe		;b831
	cp e			;b833
	jr c,no_cabe		;b834
cabe:		; Se resta
	sub e			;b836
	ld h,a			;b837
	or a			;b838
no_cabe:		; El siguiente
	djnz bit_divide		;b839
	ld a,l			;b83b
	rla			;b83c
	cpl			;b83d   ; sale al reves
	ret			;b83e

; ----------------------------------------------------------------------
; DATOS resto_catorce: Un 14 y las cabeceras de los catorce sonidos: no lo lee
;   nadie
;   0xb83f..0xb85c  (29 bytes)
DATA_resto_catorce:
	defb 00eh	; b83f
	defw 0b85ch,0b875h,0b8aah,0b8d1h,0b8feh,0ba21h,0ba47h	; b840
	defw 0ba5ah,0baaah,0bacah,0bca9h,0bcf8h,0bd98h,0be2fh	; b84e

; ----------------------------------------------------------------------
; DATOS ficha_81_tiro_enemigo: Sonido 81, 1 voz: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xb85c..0xb866  (10 bytes)
DATA_ficha_81_tiro_enemigo:
	defb 001h	; b85c
	defb 080h,022h,003h,066h,0b8h,000h,000h,001h,00ah	; b85d  .".f.....

; ----------------------------------------------------------------------
; DATOS partitura_81: La partitura del sonido 81
;   0xb866..0xb86b  (5 bytes)
DATA_partitura_81:
	defb 0e6h	; b866
	defb 0a9h,09dh,005h	; b867
	defb 0e2h	; b86a

; ----------------------------------------------------------------------
; DATOS volumen_1: Lista de volumen 1, dos valores por byte
;   0xb86b..0xb875  (10 bytes)
DATA_volumen_1:
	defb 0ceh,0ffh,0ffh,0ffh,0edh,0cbh,0a9h,087h,065h,002h	; b86b  ........e.

; ----------------------------------------------------------------------
; DATOS ficha_82_tiro: Sonido 82, 1 voz: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen
;   0xb875..0xb87f  (10 bytes)
DATA_ficha_82_tiro:
	defb 001h	; b875
	defb 080h,022h,001h,07fh,0b8h,000h,000h,000h,00ch	; b876  .".......

; ----------------------------------------------------------------------
; DATOS partitura_82: La partitura del sonido 82
;   0xb87f..0xb8a5  (38 bytes)
DATA_partitura_82:
	defb 0e6h	; b87f
	defb 0a9h,0ach,002h	; b880
	defb 0a8h,0adh,002h	; b883
	defb 0e1h,00bh	; b886
	defb 0a7h,0aeh,002h	; b888
	defb 0e1h,009h	; b88b
	defb 0a6h,0afh,002h	; b88d
	defb 0e1h,007h	; b890
	defb 0a5h,0b0h,002h	; b892
	defb 0e1h,006h	; b895
	defb 0a4h,0afh,002h	; b897
	defb 0e1h,004h	; b89a
	defb 0a3h,0aeh,002h	; b89c
	defb 0e7h	; b89f
	defb 0e4h,002h	; b8a0
	defb 0a0h,006h	; b8a2
	defb 0e2h	; b8a4

; ----------------------------------------------------------------------
; DATOS volumen_2: Lista de volumen 2, dos valores por byte
;   0xb8a5..0xb8aa  (5 bytes)
DATA_volumen_2:
	defb 0ffh,0ech,0a8h,064h,001h	; b8a5

; ----------------------------------------------------------------------
; DATOS ficha_85_deposito: Sonido 85, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xb8aa..0xb8bd  (19 bytes)
DATA_ficha_85_deposito:
	defb 002h	; b8aa
	defb 080h,021h,003h,0bdh,0b8h,000h,000h,003h,00bh	; b8ab  .!.......
	defb 080h,022h,003h,0c4h,0b8h,000h,000h,003h,00bh	; b8b4  .".......

; ----------------------------------------------------------------------
; DATOS partitura_85: La partitura del sonido 85
;   0xb8bd..0xb8cb  (14 bytes)
DATA_partitura_85:
	defb 099h,002h	; b8bd
	defb 0a5h,004h	; b8bf
	defb 080h,001h	; b8c1
	defb 0e2h	; b8c3
	defb 080h,001h	; b8c4
	defb 0a5h,002h	; b8c6
	defb 0b1h,004h	; b8c8
	defb 0e2h	; b8ca

; ----------------------------------------------------------------------
; DATOS volumen_3: Lista de volumen 3, dos valores por byte
;   0xb8cb..0xb8d1  (6 bytes)
DATA_volumen_3:
	defb 0efh,0ffh,0deh,0cah,098h,001h	; b8cb

; ----------------------------------------------------------------------
; DATOS ficha_86_potencia: Sonido 86, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xb8d1..0xb8e4  (19 bytes)
DATA_ficha_86_potencia:
	defb 002h	; b8d1
	defb 080h,021h,003h,0e4h,0b8h,000h,000h,004h,00bh	; b8d2  .!.......
	defb 080h,022h,003h,0edh,0b8h,000h,000h,004h,00bh	; b8db  .".......

; ----------------------------------------------------------------------
; DATOS partitura_86: La partitura del sonido 86
;   0xb8e4..0xb8f8  (20 bytes)
DATA_partitura_86:
	defb 0a5h,002h	; b8e4
	defb 0a7h	; b8e6
	defb 0a9h	; b8e7
	defb 0a5h	; b8e8
	defb 0a7h	; b8e9
	defb 0a9h,004h	; b8ea
	defb 0e2h	; b8ec
	defb 080h,001h	; b8ed
	defb 0b1h,002h	; b8ef
	defb 0b3h	; b8f1
	defb 0b5h	; b8f2
	defb 0b1h	; b8f3
	defb 0b3h	; b8f4
	defb 0b5h,004h	; b8f5
	defb 0e2h	; b8f7

; ----------------------------------------------------------------------
; DATOS volumen_4: Lista de volumen 4, dos valores por byte
;   0xb8f8..0xb8fe  (6 bytes)
DATA_volumen_4:
	defb 0dfh,0ffh,0fdh,0cah,099h,002h	; b8f8

; ----------------------------------------------------------------------
; DATOS ficha_8C_musica_nodriza: Sonido 8C, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xb8fe..0xb91a  (28 bytes)
DATA_ficha_8C_musica_nodriza:
	defb 003h	; b8fe
	defb 080h,020h,002h,01ah,0b9h,0f4h,000h,005h,00ch	; b8ff  . .......
	defb 080h,021h,002h,0ebh,0b9h,0f4h,000h,006h,007h	; b908  .!.......
	defb 080h,022h,002h,06ch,0b9h,000h,000h,005h,00ah	; b911  .".l.....

; ----------------------------------------------------------------------
; DATOS partitura_8C: La partitura del sonido 8C
;   0xb91a..0xb9eb  (209 bytes)
DATA_partitura_8C:
	defb 0a2h,018h	; b91a
	defb 0a7h,00ch	; b91c
	defb 0aeh	; b91e
	defb 0ach	; b91f
	defb 0abh	; b920
	defb 0a9h	; b921
	defb 0a7h	; b922
	defb 0abh,018h	; b923
	defb 0a7h,00ch	; b925
	defb 0a2h	; b927
	defb 0a5h	; b928
	defb 0a4h	; b929
	defb 0a2h	; b92a
	defb 0a0h,009h	; b92b
	defb 0a0h,003h	; b92d
	defb 0a2h,018h	; b92f
	defb 0ach,006h	; b931
	defb 0ach,003h	; b933
	defb 0aah,006h	; b935
	defb 0aah	; b937
	defb 0aah,003h	; b938
	defb 0a9h,00ch	; b93a
	defb 0a7h	; b93c
	defb 0a5h,006h	; b93d
	defb 0a5h,003h	; b93f
	defb 0a4h,006h	; b941
	defb 0a4h	; b943
	defb 0a0h,003h	; b944
	defb 0a2h,01eh	; b946
	defb 0a2h,006h	; b948
	defb 0a4h,004h	; b94a
	defb 0a5h,008h	; b94c
	defb 0e4h,006h	; b94e
	defb 0a0h,030h	; b950
	defb 0e4h,005h	; b952
	defb 09fh,018h	; b954
	defb 0a3h,008h	; b956
	defb 0a6h	; b958
	defb 0a9h	; b959
	defb 0a8h,00ch	; b95a
	defb 0a6h	; b95c
	defb 0a5h	; b95d
	defb 0a1h	; b95e
	defb 0a3h,018h	; b95f
	defb 0a6h,00ch	; b961
	defb 0aah	; b963
	defb 0a8h,018h	; b964
	defb 0a5h,00ch	; b966
	defb 0a1h	; b968
	defb 0e5h,01ah,0b9h	; b969
	defb 0eah,072h,0b9h	; b96c
	defb 0e5h,06ch,0b9h	; b96f
	defb 0eah,097h,0b9h	; b972
	defb 0eah,0a5h,0b9h	; b975
	defb 0eah,097h,0b9h	; b978
	defb 0eah,0a5h,0b9h	; b97b
	defb 0eah,0b3h,0b9h	; b97e
	defb 0eah,0c1h,0b9h	; b981
	defb 0eah,0b3h,0b9h	; b984
	defb 0eah,0c1h,0b9h	; b987
	defb 0eah,0cfh,0b9h	; b98a
	defb 0eah,0ddh,0b9h	; b98d
	defb 0eah,0cfh,0b9h	; b990
	defb 0eah,0ddh,0b9h	; b993
	defb 0ebh	; b996
	defb 09ah,003h	; b997
	defb 09bh,003h	; b999
	defb 09fh,003h	; b99b
	defb 0a2h,003h	; b99d
	defb 0ech,000h,004h,097h,0b9h	; b99f
	defb 0ebh	; b9a4
	defb 099h,003h	; b9a5
	defb 09dh,003h	; b9a7
	defb 0a0h,003h	; b9a9
	defb 0a2h,003h	; b9ab
	defb 0ech,000h,004h,0a5h,0b9h	; b9ad
	defb 0ebh	; b9b2
	defb 0a2h,003h	; b9b3
	defb 09eh,003h	; b9b5
	defb 09dh,003h	; b9b7
	defb 099h,003h	; b9b9
	defb 0ech,000h,004h,0b3h,0b9h	; b9bb
	defb 0ebh	; b9c0
	defb 098h,003h	; b9c1
	defb 09bh,003h	; b9c3
	defb 09dh,003h	; b9c5
	defb 0a0h,003h	; b9c7
	defb 0ech,000h,004h,0c1h,0b9h	; b9c9
	defb 0ebh	; b9ce
	defb 09ah,003h	; b9cf
	defb 09ch,003h	; b9d1
	defb 0a3h,003h	; b9d3
	defb 09fh,003h	; b9d5
	defb 0ech,000h,004h,0cfh,0b9h	; b9d7
	defb 0ebh	; b9dc
	defb 09ch,003h	; b9dd
	defb 09fh,003h	; b9df
	defb 0a1h,003h	; b9e1
	defb 0a5h,003h	; b9e3
	defb 0ech,000h,004h,0ddh,0b9h	; b9e5
	defb 0ebh	; b9ea

; ----------------------------------------------------------------------
; DATOS partitura_8C_muda: La segunda voz del sonido 8C. FALLO: empieza por
;   00, una nota de duracion cero, que el motor alarga 65.536 cuadros (18
;   minutos); el resto no se oye nunca
;   0xb9eb..0xb9f2  (7 bytes)
DATA_partitura_8C_muda:
	defb 000h	; b9eb
	defb 0eah,072h,0b9h	; b9ec
	defb 0e5h,0ech,0b9h	; b9ef

; ----------------------------------------------------------------------
; DATOS volumen_5: Lista de volumen 5, dos valores por byte
;   0xb9f2..0xba01  (15 bytes)
DATA_volumen_5:
	defb 0ffh,0eeh,0ddh,0cch,0bbh,0aah,099h,088h,077h,066h,066h,054h,032h,021h,002h	; b9f2  ........wffT2!.

; ----------------------------------------------------------------------
; DATOS volumen_6: Lista de volumen 6, dos valores por byte
;   0xba01..0xba21  (32 bytes)
DATA_volumen_6:
	defb 0ffh,0ffh,0ffh,0eeh,0eeh,0ddh,0ddh,0cch,0cch,0bbh,0bbh,0aah,0aah,099h,099h,088h	; ba01  ................
	defb 088h,077h,077h,077h,066h,066h,066h,055h,055h,055h,044h,043h,033h,032h,022h,002h	; ba11  .wwwfffUUUDC32".

; ----------------------------------------------------------------------
; DATOS ficha_88_sin_uso: Sonido 88, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xba21..0xba34  (19 bytes)
DATA_ficha_88_sin_uso:
	defb 002h	; ba21
	defb 080h,021h,003h,034h,0bah,000h,000h,007h,00ch	; ba22  .!.4.....
	defb 080h,022h,003h,034h,0bah,006h,000h,007h,00ch	; ba2b  .".4.....

; ----------------------------------------------------------------------
; DATOS partitura_88: La partitura del sonido 88
;   0xba34..0xba3a  (6 bytes)
DATA_partitura_88:
	defb 0e6h	; ba34
	defb 0a5h,0b1h,007h	; ba35
	defb 0e7h	; ba38
	defb 0e2h	; ba39

; ----------------------------------------------------------------------
; DATOS volumen_7: Lista de volumen 7, dos valores por byte
;   0xba3a..0xba47  (13 bytes)
DATA_volumen_7:
	defb 034h,045h,056h,067h,078h,09ah,0abh,0bch,0cdh,0deh,0efh,0ffh,001h	; ba3a  4EVgx........

; ----------------------------------------------------------------------
; DATOS ficha_89_pitido: Sonido 89, 1 voz: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen
;   0xba47..0xba51  (10 bytes)
DATA_ficha_89_pitido:
	defb 001h	; ba47
	defb 080h,021h,001h,051h,0bah,000h,000h,008h,00ch	; ba48  .!.Q.....

; ----------------------------------------------------------------------
; DATOS partitura_89: La partitura del sonido 89
;   0xba51..0xba54  (3 bytes)
DATA_partitura_89:
	defb 0b1h,004h	; ba51
	defb 0e2h	; ba53

; ----------------------------------------------------------------------
; DATOS volumen_8: Lista de volumen 8, dos valores por byte
;   0xba54..0xba5a  (6 bytes)
DATA_volumen_8:
	defb 0dfh,0ffh,0ffh,0ffh,0ffh,002h	; ba54

; ----------------------------------------------------------------------
; DATOS ficha_8A_explosion_nave: Sonido 8A, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xba5a..0xba76  (28 bytes)
DATA_ficha_8A_explosion_nave:
	defb 003h	; ba5a
	defb 080h,020h,001h,076h,0bah,000h,000h,009h,00bh	; ba5b  . .v.....
	defb 000h,021h,001h,076h,0bah,000h,000h,000h,000h	; ba64  .!.v.....
	defb 080h,023h,001h,07ah,0bah,000h,000h,009h,00dh	; ba6d  .#.z.....

; ----------------------------------------------------------------------
; DATOS partitura_8A: La partitura del sonido 8A
;   0xba76..0xba91  (27 bytes)
DATA_partitura_8A:
	defb 081h,036h	; ba76
	defb 0e7h	; ba78
	defb 0edh	; ba79
	defb 0e3h	; ba7a
	defb 0e8h	; ba7b
	defb 0e6h	; ba7c
	defb 000h,004h,000h,008h,002h	; ba7d
	defb 000h,00dh,000h,00fh,002h	; ba82
	defb 000h,00fh,000h,018h,002h	; ba87
	defb 0e7h	; ba8c
	defb 000h,01fh,030h	; ba8d
	defb 0efh	; ba90

; ----------------------------------------------------------------------
; DATOS volumen_9: Lista de volumen 9, dos valores por byte
;   0xba91..0xbaaa  (25 bytes)
DATA_volumen_9:
	defb 0ffh,0ffh,0ffh,0ffh,0eeh,0eeh,0ddh,0dch,0cch,0cbh,0bbh,0aah,099h,088h,077h,077h	; ba91  ..............ww
	defb 066h,066h,055h,055h,044h,044h,043h,032h,001h	; baa1  ffUUDDC2.

; ----------------------------------------------------------------------
; DATOS ficha_8B_explosion: Sonido 8B, 1 voz: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xbaaa..0xbab4  (10 bytes)
DATA_ficha_8B_explosion:
	defb 001h	; baaa
	defb 080h,023h,001h,0b4h,0bah,0f4h,000h,00ah,00dh	; baab  .#.......

; ----------------------------------------------------------------------
; DATOS partitura_8B: La partitura del sonido 8B
;   0xbab4..0xbabd  (9 bytes)
DATA_partitura_8B:
	defb 0e3h	; bab4
	defb 0e8h	; bab5
	defb 000h,001h,002h	; bab6
	defb 000h,018h,010h	; bab9
	defb 0edh	; babc

; ----------------------------------------------------------------------
; DATOS volumen_10: Lista de volumen 10, dos valores por byte
;   0xbabd..0xbaca  (13 bytes)
DATA_volumen_10:
	defb 0ffh,0ffh,0eeh,0ddh,0cch,0bah,0aah,098h,076h,054h,032h,021h,002h	; babd  ........vT2!.

; ----------------------------------------------------------------------
; DATOS ficha_87_musica_escenas: Sonido 87, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xbaca..0xbae6  (28 bytes)
DATA_ficha_87_musica_escenas:
	defb 003h	; baca
	defb 080h,020h,002h,0e6h,0bah,000h,000h,005h,00ah	; bacb  . .......
	defb 080h,021h,002h,007h,0bch,000h,000h,005h,00ch	; bad4  .!.......
	defb 080h,022h,002h,06dh,0bbh,0f4h,000h,005h,00bh	; badd  .".m.....

; ----------------------------------------------------------------------
; DATOS partitura_87: La partitura del sonido 87
;   0xbae6..0xbca9  (451 bytes)
DATA_partitura_87:
	defb 096h,002h	; bae6
	defb 099h	; bae8
	defb 09bh	; bae9
	defb 09dh	; baea
	defb 09bh	; baeb
	defb 099h	; baec
	defb 0ech,000h,010h,0e6h,0bah	; baed
	defb 0e1h,00ch	; baf2
	defb 0eah,04eh,0bbh	; baf4
	defb 0eah,05dh,0bbh	; baf7
	defb 0eah,04eh,0bbh	; bafa
	defb 0a2h,00ah	; bafd
	defb 0a2h,00ah	; baff
	defb 0a2h,004h	; bb01
	defb 0a1h,00ah	; bb03
	defb 0a1h	; bb05
	defb 0e4h,000h	; bb06
	defb 0a1h,012h	; bb08
	defb 0e4h,006h	; bb0a
	defb 0a1h,013h	; bb0c
	defb 0e4h,005h	; bb0e
	defb 09eh,003h	; bb10
	defb 0a0h,006h	; bb12
	defb 09eh	; bb14
	defb 09dh,00ch	; bb15
	defb 09eh,009h	; bb17
	defb 09dh,006h	; bb19
	defb 080h	; bb1b
	defb 09eh,003h	; bb1c
	defb 0a0h,006h	; bb1e
	defb 09eh	; bb20
	defb 09dh,00ch	; bb21
	defb 09eh,009h	; bb23
	defb 09dh,006h	; bb25
	defb 09bh	; bb27
	defb 09dh,003h	; bb28
	defb 09eh,006h	; bb2a
	defb 09dh	; bb2c
	defb 09bh,00ch	; bb2d
	defb 09dh	; bb2f
	defb 099h	; bb30
	defb 098h,003h	; bb31
	defb 099h,006h	; bb33
	defb 09bh,003h	; bb35
	defb 0e4h,006h	; bb37
	defb 09dh,018h	; bb39
	defb 0e4h,005h	; bb3b
	defb 09dh,003h	; bb3d
	defb 09eh	; bb3f
	defb 080h	; bb40
	defb 0a0h	; bb41
	defb 080h	; bb42
	defb 09eh	; bb43
	defb 080h	; bb44
	defb 09dh	; bb45
	defb 0ech,000h,002h,015h,0bbh	; bb46
	defb 0e5h,0f4h,0bah	; bb4b
	defb 0a2h,006h	; bb4e
	defb 0a2h	; bb50
	defb 0a2h,003h	; bb51
	defb 0a2h,006h	; bb53
	defb 0a2h	; bb55
	defb 0a2h	; bb56
	defb 0a2h,003h	; bb57
	defb 0a2h,006h	; bb59
	defb 0a2h	; bb5b
	defb 0ebh	; bb5c
	defb 0a2h,006h	; bb5d
	defb 0a2h,003h	; bb5f
	defb 0a2h	; bb61
	defb 0a2h	; bb62
	defb 0a2h,006h	; bb63
	defb 0a2h	; bb65
	defb 0a2h	; bb66
	defb 0a2h,003h	; bb67
	defb 0a2h,006h	; bb69
	defb 0a2h	; bb6b
	defb 0ebh	; bb6c
	defb 0a2h,006h	; bb6d
	defb 0a4h,003h	; bb6f
	defb 0a5h,006h	; bb71
	defb 0a7h	; bb73
	defb 0a9h,003h	; bb74
	defb 0a0h	; bb76
	defb 0ach	; bb77
	defb 0aah	; bb78
	defb 0a9h	; bb79
	defb 0a7h,006h	; bb7a
	defb 0a9h,003h	; bb7c
	defb 0aah	; bb7e
	defb 09eh,006h	; bb7f
	defb 0a2h,003h	; bb81
	defb 0a4h,006h	; bb83
	defb 0a5h	; bb85
	defb 0a7h,003h	; bb86
	defb 0a0h	; bb88
	defb 0a9h	; bb89
	defb 0ach	; bb8a
	defb 0b0h	; bb8b
	defb 0aeh	; bb8c
	defb 0ach	; bb8d
	defb 0a9h	; bb8e
	defb 0ach	; bb8f
	defb 0ech,000h,002h,06dh,0bbh	; bb90
	defb 0eeh,0fbh	; bb95
	defb 0eah,04eh,0bbh	; bb97
	defb 0eah,05dh,0bbh	; bb9a
	defb 0eah,04eh,0bbh	; bb9d
	defb 0eeh,005h	; bba0
	defb 09dh,00ah	; bba2
	defb 09dh	; bba4
	defb 09dh,004h	; bba5
	defb 09dh,00ah	; bba7
	defb 09dh	; bba9
	defb 0e4h,000h	; bbaa
	defb 09dh,012h	; bbac
	defb 0e4h,006h	; bbae
	defb 09dh,013h	; bbb0
	defb 0e4h,005h	; bbb2
	defb 09eh,003h	; bbb4
	defb 0a0h,006h	; bbb6
	defb 09eh	; bbb8
	defb 096h,006h	; bbb9
	defb 096h,003h	; bbbb
	defb 096h	; bbbd
	defb 096h	; bbbe
	defb 096h,006h	; bbbf
	defb 096h,003h	; bbc1
	defb 096h,006h	; bbc3
	defb 096h,003h	; bbc5
	defb 096h	; bbc7
	defb 096h	; bbc8
	defb 096h,006h	; bbc9
	defb 096h,003h	; bbcb
	defb 094h	; bbcd
	defb 094h,006h	; bbce
	defb 094h,003h	; bbd0
	defb 094h,006h	; bbd2
	defb 094h	; bbd4
	defb 094h,003h	; bbd5
	defb 094h,006h	; bbd7
	defb 094h,003h	; bbd9
	defb 094h,006h	; bbdb
	defb 094h	; bbdd
	defb 092h	; bbde
	defb 092h,003h	; bbdf
	defb 092h	; bbe1
	defb 092h	; bbe2
	defb 092h,006h	; bbe3
	defb 092h,003h	; bbe5
	defb 092h,006h	; bbe7
	defb 092h,003h	; bbe9
	defb 092h	; bbeb
	defb 092h	; bbec
	defb 092h,006h	; bbed
	defb 092h,003h	; bbef
	defb 091h,006h	; bbf1
	defb 091h	; bbf3
	defb 091h,003h	; bbf4
	defb 091h,009h	; bbf6
	defb 091h,006h	; bbf8
	defb 091h	; bbfa
	defb 091h,003h	; bbfb
	defb 091h,009h	; bbfd
	defb 0ech,000h,002h,0b9h,0bbh	; bbff
	defb 0e5h,095h,0bbh	; bc04
	defb 0eah,03dh,0bch	; bc07
	defb 08ah,006h	; bc0a
	defb 08ah	; bc0c
	defb 08ah,003h	; bc0d
	defb 08ch,009h	; bc0f
	defb 0ech,000h,002h,007h,0bch	; bc11
	defb 0eah,03dh,0bch	; bc16
	defb 088h,006h	; bc19
	defb 088h	; bc1b
	defb 088h,003h	; bc1c
	defb 088h,009h	; bc1e
	defb 0eah,03dh,0bch	; bc20
	defb 089h,006h	; bc23
	defb 089h,003h	; bc25
	defb 089h,006h	; bc27
	defb 089h,003h	; bc29
	defb 089h	; bc2b
	defb 089h	; bc2c
	defb 0ech,000h,003h,023h,0bch	; bc2d
	defb 0eah,05ah,0bch	; bc32
	defb 0ech,000h,002h,032h,0bch	; bc35
	defb 0e5h,016h,0bch	; bc3a
	defb 08ah,006h	; bc3d
	defb 08ah,003h	; bc3f
	defb 08ah	; bc41
	defb 08ah	; bc42
	defb 08ah,006h	; bc43
	defb 08ah,003h	; bc45
	defb 088h	; bc47
	defb 088h,006h	; bc48
	defb 088h,003h	; bc4a
	defb 088h,006h	; bc4c
	defb 088h	; bc4e
	defb 086h,006h	; bc4f
	defb 086h,003h	; bc51
	defb 086h	; bc53
	defb 086h	; bc54
	defb 086h,006h	; bc55
	defb 086h,003h	; bc57
	defb 0ebh	; bc59
	defb 08dh,006h	; bc5a
	defb 08dh,003h	; bc5c
	defb 08dh	; bc5e
	defb 08dh	; bc5f
	defb 08dh,006h	; bc60
	defb 08dh,003h	; bc62
	defb 08dh,006h	; bc64
	defb 08dh,003h	; bc66
	defb 08dh	; bc68
	defb 08dh	; bc69
	defb 08dh,006h	; bc6a
	defb 08dh,003h	; bc6c
	defb 08ch,003h	; bc6e
	defb 08ch,006h	; bc70
	defb 08ch,003h	; bc72
	defb 08ch,006h	; bc74
	defb 08ch	; bc76
	defb 08ch,003h	; bc77
	defb 08ch,006h	; bc79
	defb 08ch,003h	; bc7b
	defb 08ch,006h	; bc7d
	defb 08ch	; bc7f
	defb 08ah,006h	; bc80
	defb 08ah,003h	; bc82
	defb 08ah	; bc84
	defb 08ah	; bc85
	defb 08ah,006h	; bc86
	defb 08ah,003h	; bc88
	defb 08ah,006h	; bc8a
	defb 08ah,003h	; bc8c
	defb 08ah	; bc8e
	defb 08ah	; bc8f
	defb 08ah,006h	; bc90
	defb 08ah,003h	; bc92
	defb 089h,006h	; bc94
	defb 089h,003h	; bc96
	defb 089h	; bc98
	defb 089h	; bc99
	defb 089h,006h	; bc9a
	defb 089h,003h	; bc9c
	defb 089h,006h	; bc9e
	defb 089h,003h	; bca0
	defb 089h	; bca2
	defb 089h	; bca3
	defb 089h,006h	; bca4
	defb 089h,003h	; bca6
	defb 0ebh	; bca8

; ----------------------------------------------------------------------
; DATOS ficha_8D_estallido: Sonido 8D, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xbca9..0xbcc5  (28 bytes)
DATA_ficha_8D_estallido:
	defb 003h	; bca9
	defb 080h,020h,001h,0c5h,0bch,000h,000h,00bh,00dh	; bcaa  . .......
	defb 000h,021h,003h,0c5h,0bch,000h,000h,000h,000h	; bcb3  .!.......
	defb 080h,023h,001h,0cah,0bch,000h,000h,00bh,00eh	; bcbc  .#.......

; ----------------------------------------------------------------------
; DATOS partitura_8D: La partitura del sonido 8D
;   0xbcc5..0xbcdf  (26 bytes)
DATA_partitura_8D:
	defb 081h,012h	; bcc5
	defb 080h,022h	; bcc7
	defb 0e2h	; bcc9
	defb 0e3h	; bcca
	defb 0e8h	; bccb
	defb 0e6h	; bccc
	defb 000h,01bh,000h,014h,002h	; bccd
	defb 000h,01dh,000h,01fh,002h	; bcd2
	defb 000h,018h,000h,01ch,030h	; bcd7
	defb 0e9h	; bcdc
	defb 0e7h	; bcdd
	defb 0edh	; bcde

; ----------------------------------------------------------------------
; DATOS volumen_11: Lista de volumen 11, dos valores por byte
;   0xbcdf..0xbcf8  (25 bytes)
DATA_volumen_11:
	defb 0ffh,0ffh,0ffh,0ffh,0eeh,0ddh,0cch,0cch,0bbh,0bbh,0aah,0aah,099h,088h,077h,077h	; bcdf  ..............ww
	defb 066h,066h,055h,055h,044h,044h,043h,032h,001h	; bcef  ffUUDDC2.

; ----------------------------------------------------------------------
; DATOS ficha_8E_musica_principio: Sonido 8E, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xbcf8..0xbd14  (28 bytes)
DATA_ficha_8E_musica_principio:
	defb 003h	; bcf8
	defb 080h,020h,006h,014h,0bdh,000h,000h,005h,00ah	; bcf9  . .......
	defb 080h,021h,002h,04bh,0bdh,0f4h,000h,000h,00ch	; bd02  .!.K.....
	defb 080h,022h,006h,07fh,0bdh,000h,000h,000h,008h	; bd0b  .".......

; ----------------------------------------------------------------------
; DATOS partitura_8E: La partitura del sonido 8E
;   0xbd14..0xbd98  (132 bytes)
DATA_partitura_8E:
	defb 0e6h	; bd14
	defb 0b1h,08dh,014h	; bd15
	defb 0e7h	; bd18
	defb 080h,002h	; bd19
	defb 0eah,02bh,0bdh	; bd1b
	defb 099h,001h	; bd1e
	defb 0a7h,001h	; bd20
	defb 0e0h,002h	; bd22
	defb 0e4h,005h	; bd24
	defb 0e1h,008h	; bd26
	defb 0e5h,0e6h,0bah	; bd28
	defb 08dh,001h	; bd2b
	defb 0ach	; bd2d
	defb 09bh	; bd2e
	defb 08fh	; bd2f
	defb 0a9h	; bd30
	defb 099h	; bd31
	defb 0a2h	; bd32
	defb 094h	; bd33
	defb 09bh	; bd34
	defb 0a9h	; bd35
	defb 092h	; bd36
	defb 098h	; bd37
	defb 092h	; bd38
	defb 09eh	; bd39
	defb 0aah	; bd3a
	defb 08dh	; bd3b
	defb 098h	; bd3c
	defb 09dh	; bd3d
	defb 08fh	; bd3e
	defb 0aah	; bd3f
	defb 094h	; bd40
	defb 092h	; bd41
	defb 091h	; bd42
	defb 09dh	; bd43
	defb 09bh	; bd44
	defb 0a9h	; bd45
	defb 09eh	; bd46
	defb 0ach	; bd47
	defb 0a2h	; bd48
	defb 0b0h	; bd49
	defb 0ebh	; bd4a
	defb 080h,003h	; bd4b
	defb 0e6h	; bd4d
	defb 0bdh,08dh,03ch	; bd4e
	defb 0e7h	; bd51
	defb 080h,003h	; bd52
	defb 0e4h,001h	; bd54
	defb 096h,006h	; bd56
	defb 096h,003h	; bd58
	defb 096h	; bd5a
	defb 096h	; bd5b
	defb 096h,006h	; bd5c
	defb 096h,003h	; bd5e
	defb 094h	; bd60
	defb 094h,006h	; bd61
	defb 094h,003h	; bd63
	defb 094h,006h	; bd65
	defb 094h	; bd67
	defb 092h	; bd68
	defb 092h,003h	; bd69
	defb 092h	; bd6b
	defb 092h	; bd6c
	defb 092h,006h	; bd6d
	defb 092h,003h	; bd6f
	defb 096h,006h	; bd71
	defb 096h	; bd73
	defb 096h,003h	; bd74
	defb 098h,009h	; bd76
	defb 0e1h,00ah	; bd78
	defb 0eeh,00ch	; bd7a
	defb 0e5h,007h,0bch	; bd7c
	defb 080h,002h	; bd7f
	defb 0e6h	; bd81
	defb 0b1h,08dh,014h	; bd82
	defb 0e7h	; bd85
	defb 080h,002h	; bd86
	defb 0e4h,001h	; bd88
	defb 0eah,02bh,0bdh	; bd8a
	defb 0e0h,002h	; bd8d
	defb 0e4h,005h	; bd8f
	defb 0eeh,0f4h	; bd91
	defb 0e1h,009h	; bd93
	defb 0e5h,06dh,0bbh	; bd95

; ----------------------------------------------------------------------
; DATOS ficha_8F_musica_final: Sonido 8F, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0xbd98..0xbdb4  (28 bytes)
DATA_ficha_8F_musica_final:
	defb 003h	; bd98
	defb 080h,020h,004h,0b4h,0bdh,003h,000h,000h,00bh	; bd99  . .......
	defb 080h,021h,004h,0d4h,0bdh,003h,000h,000h,00ah	; bda2  .!.......
	defb 080h,022h,004h,0eeh,0bdh,0f7h,000h,000h,00ah	; bdab  .".......

; ----------------------------------------------------------------------
; DATOS partitura_8F: La partitura del sonido 8F
;   0xbdb4..0xbdf6  (66 bytes)
DATA_partitura_8F:
	defb 0e4h,00dh	; bdb4
	defb 0eah,0bah,0bdh	; bdb6
	defb 0e2h	; bdb9
	defb 09fh,002h	; bdba
	defb 080h	; bdbc
	defb 09fh	; bdbd
	defb 09bh,004h	; bdbe
	defb 096h,002h	; bdc0
	defb 09bh	; bdc2
	defb 09fh	; bdc3
	defb 0a1h	; bdc4
	defb 080h	; bdc5
	defb 0a1h	; bdc6
	defb 09dh,004h	; bdc7
	defb 098h,002h	; bdc9
	defb 09dh	; bdcb
	defb 0a1h	; bdcc
	defb 0a4h,004h	; bdcd
	defb 0a3h	; bdcf
	defb 0a4h	; bdd0
	defb 0a3h,00ch	; bdd1
	defb 0ebh	; bdd3
	defb 0e4h,00ch	; bdd4
	defb 0a4h,002h	; bdd6
	defb 09bh	; bdd8
	defb 0a2h	; bdd9
	defb 0a4h	; bdda
	defb 0a4h	; bddb
	defb 09bh	; bddc
	defb 0a2h	; bddd
	defb 0a4h	; bdde
	defb 0a6h	; bddf
	defb 09dh	; bde0
	defb 09fh	; bde1
	defb 0a2h	; bde2
	defb 0a6h	; bde3
	defb 09dh	; bde4
	defb 09fh	; bde5
	defb 0a2h	; bde6
	defb 0a1h,004h	; bde7
	defb 09ah	; bde9
	defb 0a1h	; bdea
	defb 09fh,00ch	; bdeb
	defb 0e2h	; bded
	defb 0e4h,00ch	; bdee
	defb 080h,001h	; bdf0
	defb 0eah,0bah,0bdh	; bdf2
	defb 0e2h	; bdf5

; ----------------------------------------------------------------------
; DATOS volumen_12: Lista de volumen 12, dos valores por byte
;   0xbdf6..0xbe16  (32 bytes)
DATA_volumen_12:
	defb 0ffh,0ffh,0ffh,0eeh,0eeh,0ddh,0ddh,0cch,0cch,0bbh,0bbh,0aah,0aah,099h,099h,088h	; bdf6  ................
	defb 088h,077h,077h,077h,066h,066h,066h,055h,055h,055h,044h,043h,033h,032h,022h,002h	; be06  .wwwfffUUUDC32".

; ----------------------------------------------------------------------
; DATOS volumen_13: Lista de volumen 13, dos valores por byte
;   0xbe16..0xbe2f  (25 bytes)
DATA_volumen_13:
	defb 0ffh,0eeh,0ddh,0cch,0bbh,0aah,099h,0ddh,0cch,0bbh,0aah,099h,088h,077h,0bbh,0aah	; be16  .............w..
	defb 099h,088h,077h,066h,055h,044h,032h,010h,002h	; be26  ..wfUD2..

; ----------------------------------------------------------------------
; DATOS ficha_90_golpe: Sonido 90, 1 voz: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen
;   0xbe2f..0xbe39  (10 bytes)
DATA_ficha_90_golpe:
	defb 001h	; be2f
	defb 088h,023h,001h,039h,0beh,0f4h,000h,00eh,00eh	; be30  .#.9.....

; ----------------------------------------------------------------------
; DATOS partitura_90: La partitura del sonido 90
;   0xbe39..0xbe49  (16 bytes)
DATA_partitura_90:
	defb 0e3h	; be39
	defb 000h,010h,001h	; be3a
	defb 000h,006h,003h	; be3d
	defb 000h,01dh,003h	; be40
	defb 0e4h,00fh	; be43
	defb 000h,01fh,018h	; be45
	defb 0edh	; be48

; ----------------------------------------------------------------------
; DATOS volumen_14: Lista de volumen 14, dos valores por byte
;   0xbe49..0xbe4b  (2 bytes)
DATA_volumen_14:
	defb 0f7h,002h	; be49

; ----------------------------------------------------------------------
; DATOS volumen_15: Lista de volumen 15, dos valores por byte
;   0xbe4b..0xbe58  (13 bytes)
DATA_volumen_15:
	defb 0ffh,0eeh,0ddh,0cch,0bah,098h,077h,066h,055h,044h,033h,022h,002h	; be4b  ......wfUD3".

; ----------------------------------------------------------------------
; DATOS donde_volumenes: Las quince listas de volumen
;   0xbe58..0xbe76  (30 bytes)
DATA_donde_volumenes:
	defw 0b86bh,0b8a5h,0b8cbh,0b8f8h,0b9f2h	; be58
	defw 0ba01h,0ba3ah,0ba54h,0ba91h,0babdh	; be62
	defw 0bcdfh,0bdf6h,0be16h,0be49h,0be4bh	; be6c

; ----------------------------------------------------------------------
; DATOS donde_vibratos: Dos listas
;   0xbe76..0xbe7a  (4 bytes)
DATA_donde_vibratos:
	defb 07ah,0beh,07eh,0beh	; be76

; ----------------------------------------------------------------------
; DATOS vibratos: Correcciones del periodo, dos por byte
;   0xbe7a..0xbe84  (10 bytes)
DATA_vibratos:
	defb 0eeh,0eeh,0eeh,000h	; be7a
	defb 0feh,0dch,0bah,0bch,0deh,000h	; be7e

; ----------------------------------------------------------------------
; DATOS libre: 380 bytes a FF: lo que sobra
;   0xbe84..0xc000  (380 bytes)
DATA_libre:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be84  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; be94  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bea4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; beb4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bec4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bed4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bee4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bef4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf04  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf14  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf24  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf34  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf44  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf54  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf64  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf74  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf84  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bf94  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfa4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfb4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfc4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfd4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfe4  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bff4  ............
