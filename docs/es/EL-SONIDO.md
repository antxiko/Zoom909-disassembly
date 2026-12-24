# El sonido

Los MP3 salen de ejecutar el motor del cartucho y sintetizar lo que escribe en el chip de sonido: no están grabados de un MSX.

## La música

| | |
|---|---|
| Al empezar | <audio controls src="../audio/musica_principio.mp3"></audio> |
| La trinchera, la llanura y el espacio | <audio controls src="../audio/musica_escenas.mp3"></audio> |
| La nave nodriza | <audio controls src="../audio/musica_nodriza.mp3"></audio> |
| Fin de la partida | <audio controls src="../audio/musica_game_over.mp3"></audio> |

## La voz que no se oye

La música de la nave nodriza está escrita a tres voces, pero **una no suena nunca**. Su primera nota dura cero, y el programa, al descontar, da la vuelta: espera 18 minutos antes de la segunda (`DATA_partitura_8C_muda`, 0xB9EB). La nave nodriza se va antes de uno.

Así sonaría con ella. *Está retocado por nosotros:*

| | |
|---|---|
| Con la voz que falta | <audio controls src="../audio/musica_nodriza_con_la_voz_muda.mp3"></audio> |

## Los efectos

| | |
|---|---|
| Disparas | <audio controls src="../audio/fx_tiro.mp3"></audio> |
| Te disparan | <audio controls src="../audio/fx_tiro_enemigo.mp3"></audio> |
| Un enemigo explota | <audio controls src="../audio/fx_explosion_enemigo.mp3"></audio> |
| Explotas tú | <audio controls src="../audio/fx_explosion_nave.mp3"></audio> |
| Le das a la nave nodriza | <audio controls src="../audio/fx_golpe_nodriza.mp3"></audio> |
| La nave nodriza explota | <audio controls src="../audio/fx_estallido_nodriza.mp3"></audio> |
| Coges una F | <audio controls src="../audio/fx_deposito.mp3"></audio> |
| Coges la Pow | <audio controls src="../audio/fx_potencia.mp3"></audio> |
| Poco combustible, y el recuento | <audio controls src="../audio/fx_pitido.mp3"></audio> |
| **Uno que nadie pide** | <audio controls src="../audio/fx_88_sin_uso.mp3"></audio> |
