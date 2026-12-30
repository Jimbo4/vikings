# M2, gruppo T: respiro, potenziamenti, Ansuz

**Esito:** con i valori proposti qui sotto i tre livelli rispettano i traguardi di G-20, tranne tre punti che chiedono una decisione di GM. Serve una piccola regola nuova: **una fusione raddoppia il danno della torre**.

Misurato su 1ce8e07 (regole di D-052 comprese), albero vuoto, bot corretto. Con 40 partite l'errore è di circa 15 punti, con 80 di circa 11.

## Proposta unica

| Che cosa | Oggi | Proposta |
|---|---|---|
| Danno di una torre, per ogni fusione che porta | invariato | **+100%** (due fusioni: +200%). Dato nuovo in `rules.json`, si applica in `ShotProfile` subito dopo `bindrunes_of` |
| Costo di ogni torre | 5-9 | **1 moneta in meno** (Lanciere e Arciere 4, Quercia e Braciere 5, Idolo 6, Aquile 8, le altre 7) |
| Prezzo dei potenziamenti, portate, Ansuz | | invariati |
| Oro iniziale, livelli 1 / 2 / 3 | 5 / 5 / 5 | **8 / 8 / 10** |
| `hp_factor` facile, livelli 1 / 2 / 3 | 0.45 / 0.45 / 0.45 | **0.7 / 0.7 / 0.7** |
| `hp_factor` medio | 0.75 / 0.82 / 0.82 | **1.1 / 1.2 / 1.25** |
| `hp_factor` difficile | 1.7 / 1.7 / 1.7 | **2.6 / 2.5 / 2.6** |
| Arciere, danno per grado | 7 / 13 / 23 / 38 | **6 / 12 / 21 / 35** |
| Quercia sacra, danno | 6 / 11 / 18 / 28 | **7 / 13 / 21 / 33** |
| Picco delle Aquile, danno | 11 / 19 / 32 / 51 | **12 / 21 / 35 / 56** |
| Lastre | 4 ondate intere, 1 sciolta, 1 moneta a casella | invariate |

I valori vanno presi insieme: cambiarne uno solo sposta gli altri.

## Risultati

| Traguardo | Livello 1 | Livello 2 | Livello 3 |
|---|---|---|---|
| Facile, inesperto almeno 95% (20 partite) | 100% | 100% | 100% |
| ... con almeno 6 vichinghi | 8,3 | 9,3 | 9,1 |
| Medio, inesperto 75-90% (80 partite) | 77% | 75% | 76% |
| ... con 2-4 vichinghi | **6,8** | **7,4** | **7,4** |
| Difficile, esperto 40-60% | 42% (80) | 44% (120) | 55% (40) |
| Difficile, senza fusioni meno del 10% | 2% (40) | 6% (80) | 8% (40) |
| Difficile, inesperto quasi mai, 5% (30 partite) | 7% | **13%** | 0% |
| Minuti di una vittoria: facile / medio / difficile | 9 / 11 / 13 | 10 / 12 / 14 | 12 / 13 / 14 |

Le serie da 80 e 120 uniscono gruppi di semi diversi; nel primo le Aquile avevano 1-4 punti di danno in più. Nel livello 3 l'esperto e chi gioca senza fusioni sono misurati a 2.6 con quelle Aquile; a 2.7 l'esperto scende al 38%, per questo propongo 2.6. L'inesperto a difficile, nel livello 3, è misurato a 2.7.

Con Yggdrasil completo le soglie vecchie reggono (livello 1, 30 partite): esperto a difficile 97%, senza rune 0%, acquisti casuali 7% a medio e 0% a difficile.

## Perché

- **Le fusioni non contavano.** Con i valori di oggi a difficile, livello 1, l'esperto vince il 62% e senza fusioni il 42%. Con nemici più forti cadono insieme (10% e 0% a 2.1). Con +50% il livello 1 va a posto, il 2 e il 3 no; con +100% tutti e tre. La regola della somma (G-05) resta verde.
- **Le prime ondate decidevano tutto.** Nel livello 3 a difficile 19 partite su 40 finivano all'ondata 3 o 4, con una torre sola. Con più oro si comincia con due torri e la partita si decide più avanti.
- **Costruire e potenziare.** Con i prezzi di oggi chi si ferma a cinque torri vince quasi come chi ne costruisce dodici (63% contro 77%). Potenziamenti più cari del 30% peggiorano le cose (40% contro 30%). Torri più economiche aiutano: 33% contro 60%; sui valori finali 35% contro 50%, un divario da riconfermare con più partite. Chi non potenzia mai resta indietro a difficile (13%, anche con nemici più deboli) ma vince a medio.
- **Lastre (D-052).** Durate provate: 3+1, 4+1, 5+1, 6+1 e 4+2 danno risultati uguali entro l'errore. Tengo 4+1. Posarle rende poco: 45% contro 39% di chi non le posa mai (80 e 70 partite). Non sono una tassa, ma nemmeno una scelta forte; lontane dai 20 punti che il piano chiede alle zattere (G-29).
- **Navi scudate.** Robuste, non un muro: ne passano 0,4-0,9 a partita all'esperto, 1,0-1,4 a chi non fonde.
- **Kraken.** Non passa mai, né con l'esperto né con l'inesperto (80 partite).

## Estrazione

Scarto dalla media secondo la coppia estratta all'inizio, livelli 1-3 a difficile, 216 partite, con le Aquile 1-4 punti più forti della proposta: Arciere +7, Aquile +6, Quercia -15; Corno +9, Catapulta +6, Totem -1, Arpione -6. La Quercia nella serie prima, con gli stessi valori, era a +6: in media -6. Le coppie singole hanno troppo poche partite per giudicarle una per una; la più debole è Quercia e Totem (-27 su 18).

- **Arpione:** i -18 del gruppo C erano in gran parte un errore del bot, che contava il trascinamento su tutti i nemici e trascurava la contraerea. Corretto: -8, senza toccare i suoi valori.
- **Braciere:** regge anche senza sciogliere il ghiaccio (-2 quando esce nella mano, 45 partite). L'esperto però lo costruisce poco, 0,2 a partita.
- **Thurisaz sul Braciere:** il dubbio di DEV è fondato. Aggiunge 0% su un nemico solo, 6% su un gruppo, 16% sulla fila; su Lanciere, Arciere e Idolo 53-55%. Non è una runa sprecata, ma è la più debole su quella torre insieme a Laguz. Non blocca.

## Da decidere (GM)

1. **Vichinghi a medio.** 2-4 in media non si ottiene con questi valori: chi perde vichinghi presto perde la partita, chi vince ne salva 7. Indurire i nemici abbassa le vittorie, non i superstiti. Partire con meno vichinghi li abbasserebbe (con 7, circa 5) ma tradisce "dieci vichinghi". Consiglio di cambiare il traguardo in **5-8**.
2. **Solo Aquile.** A medio, chi le ha nella prima mano e costruisce solo quelle vince il 69%, il limite è 30%. Succede anche con i valori di oggi, quindi non dipende dalla proposta: colpiscono sia chi vola sia chi naviga. A difficile, nelle stesse condizioni, 26-43%. Consiglio di dimezzare il loro danno sulle navi: serve un dato nuovo e una breve rimisura. Le altre torri da sole stanno sotto il limite (0-20%).
3. **Inesperto a difficile, livello 2:** 4 vittorie su 30. Lo lascerei così e lo ricontrollerei nelle 400 partite finali.

Non provato qui: lancio vero e browser (DEV e GM), `real_launch.gd` con la scheda nuova.

## Tinta delle élite (D-050)

Approvata sulla tavola di ART, con il contorno d'inchiostro non velato (b14e3d1). Ansuz e Hagalaz si distinguono. Deboli, ma la runa sopra la testa basta: Isa sul mare d'inverno, Laguz su primavera e vulcano.

## Simboli (D-006)

Provati dritti, specchiati, ruotati, in grigio e a misura reale; il segno dell'élite anche sopra una barca piccola e una grande.

| Simbolo | Esito | Nota |
|---|---|---|
| Ansuz, tre misure | Approvata | Sempre dritta, come le altre rune |
| Élite di Ansuz, arco con i due corvi | Approvata | Sul mare si distingue da Uruz, Isa, Thurisaz e Laguz, anche in grigio |
| Lancia di Odino | Approvata | Resta inclinata, come ha scelto ART |
| Clan numeroso | Approvato | |
| Cielo aperto | Approvato in 740c3cf | La prima versione, un fulmine in diagonale in una cornice tonda, ricordava "flash and circle", l'emblema dei fascisti britannici. Ora è una nube con un fulmine corto di lato. Regola: il fulmine non attraversa mai il cerchio, e mai due fulmini uguali affiancati (SS) |
| Tessere delle rune ricolorate (D-050) | Approvate | Segni identici, leggibili anche in grigio nelle due misure di gioco |

Gli archi delle élite, compreso quello di Ansuz, sono stati poi tolti da D-050.
