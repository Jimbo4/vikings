# Interfaccia minimale: prova di 53b8a62

**Esito: si gioca, con un difetto alto da correggere sugli schermi bassi.** 29/12/2026, copia esatta del commit.

| Prova (D-023) | Esito |
|---|---|
| Avvio normale e tocchi veri, 9:19,5 (432x936) | Partita intera, 16 controlli su 16 |
| Lo stesso in 16:9 (450x800) e su tablet (768x1024) | 16 su 16 in entrambi |
| Versione web in Chrome, schermo da telefono, tocchi emulati | Costruzione, ondata, velocità, pannello, pausa: funzionano. 61 fotogrammi al secondo, nessun errore del gioco in console |
| Telefono vero | **Non provato** |

Provati: torre prima e cella dopo, e viceversa; zattera trascinata, girata e pagata; ondata, x2, pausa; due miglioramenti; 4 offerte di rune; sostituzione con incavi pieni; bindrune scoperta; fine e nuova partita. Nessun pulsante fuori schermo o sotto 44 pt.

## Problemi

| # | Gravità | Problema | Proposta |
|---|---|---|---|
| 1 | **Alta** | In 16:9 e su tablet la linguetta con i nemici in arrivo copre 15 dei 24 px della riga 1 del campo e quasi tutta la riga 0, proprio tra le ondate, quando si costruisce. Nasconde le torri e la zattera che si sta posando; con 5 nemici è larga quanto il campo | Nasconderla mentre si posa una torre o una zattera; a riposo, sugli schermi bassi, renderla più stretta o farla sparire al primo tocco sul campo |
| 2 | Media | Con gli incavi pieni, toccare la torre prende subito la runa: da "Quale togli?" la X non riporta più alle due rune offerte | Prendere la runa solo quando si sceglie quale togliere |
| 3 | Media | Si può sostituire Isa con Isa: la runa si perde e non cambia nulla | Spegnere la stessa runa in "Quale togli?" |
| 4 | Media | Una torre che ha già due copie della runa è solo più scura: toccandola non succede nulla. Il testo che lo spiega esiste (`error.rune_at_max`) ma non appare mai | Lasciarla toccabile e mostrare quel testo |
| 5 | Bassa | "Ora scegli una torre" resta 2,5 s anche dopo aver costruito, e compare sopra altri pannelli. Sul verde si legge male | Toglierlo quando si sceglie la torre; fascia scura sotto il testo |
| 6 | Bassa | "Vendi+154" e un oro da 4 cifre toccano l'elemento accanto | Un po' di spazio, o testo più corto |

Simboli bianchi su oro poco contrastati: nella cartella di lavoro di DEV sono già scuri, non li conto.

**Fuori dall'interfaccia, bassa:** `play.gd` è andato in crash una volta su alcune centinaia di avvii, in un thread di lavoro (puntatore nullo nel motore). Non riprodotto in altre 450 partite. Riguarda solo le partite automatiche in parallelo.

## Per ripetere

```sh
godot --path game --resolution 450x800 --script res://tests/qa/real_launch.gd -- /percorso/prefisso
game/tools/web.sh build && qa/web_touch.py /percorso/cartella
```
