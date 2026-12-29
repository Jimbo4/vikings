# M1: controllo dei simboli e della leggibilità

**Esito attuale: tutto approvato, anche nello stile semplificato e nelle rune grandi e piccole (commit 3072c7c). `runes_small` può uscire da `hold`.**

## Logo con le ali (D-025), 29/12/2026

Tavola `art/build/logo_proposals.png`. Provate le tre icone in piccolo (54 px), in grigio e capovolte.

| Proposta | Esito | Perché |
|---|---|---|
| **A**, V d'oro e ali bianche | **Approvata** | Ali verticali e tondeggianti, da elmo: nessuna aquila araldica. La V si legge anche a 54 px |
| **B**, V d'argento e ali d'oro su rosso scuro | **Da correggere** | È la più marziale: V stretta e appuntita, sembra una lama. Lama più ali ricorda il pugnale alato dei reparti speciali, e il fondo cremisi con oro e argento una decorazione. È anche la più vicina a una V bianca da sola, usata dal 2022 come segno militare russo. A 54 px è la meno leggibile |
| **C**, V rossa e ali bianche | **Approvata** | La più lontana da un distintivo: V larga, ali corte. Il titolo su due righe si legge meno sul campo di gioco |

- **Se si sceglie B:** V più larga con la punta piatta, colore pieno invece di argento, fondo blu.
- **Per tutte:** mai una V bianca senza ali, mai strisce arancioni e nere, niente dentro o sotto la V. Le ali restano verticali anche nelle animazioni.
- **Non verificato:** somiglianza con marchi registrati. Va aggiunta alla ricerca prevista da D-007 prima di M3.

## Stile semplificato (D-016), 29/12/2026

| Disegno | Esito | Cosa ho visto |
|---|---|---|
| `aurora`, `loyly`, `muspell_fan`, `skadi_hail`, `surtr_rain` | **Approvati** | Dritti, specchiati, ruotati, a 2x e in grigio: nessuna forma esclusa. `loyly` è un tetto di vapore con fiamma e ghiaccio sotto |
| `layer_thurisaz` | **Approvato** | Provato anche senza il corpo del colpo, in 4 direzioni, e affiancato con lo stesso fotogramma: sembra un rametto. I due rami opposti non ricordano il Wolfsangel perché non stanno alle estremità e non fanno gancio. Se si ridisegna, mantenere questa irregolarità |
| Thurisaz + Berkano, due torri vicine | **Approvato** | Nessuna saetta doppia |
| `effects/discharge` | **Approvato** | Sette bracci di lunghezza diversa, senza cerchio intorno e piegati in versi diversi. Regola per il futuro: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso, che ricorderebbero una ruota solare |
| Segni delle rune singole | **Confermati** | Invariati; Hagalaz resta sempre dritta |

**Corretto in f1a247f e ricontrollato: Kenaz + Isa.** Ora il fuoco è al centro e il ghiaccio ai lati, visibili su tutti e tre i colpi. Prima `layer_isa` stava sopra `layer_kenaz` nello stesso punto e del fuoco restava solo un bordo rosso.

**Rune grandi per la scelta (`art/sprites/runes_large`, f1a247f): approvate.** Stessi cinque segni, provati dritti, specchiati e ruotati. Hagalaz resta sempre dritta, come nella versione piccola. Il foro di Thurisaz, prima quasi chiuso, è stato aperto in 3072c7c.

**Rune piccole accanto al prezzo (`art/sprites/runes_small`, 9 px, 3072c7c): approvate.** Provate dritte, specchiate, ruotate e in grigio nella scena `battle_compact`: si distinguono tutte dal segno, senza bisogno del colore. Devono restare sempre dritte e sul fondo scuro del pannello. Da guardare in Q3 sul telefono: Thurisaz a 9 px somiglia al triangolo del pulsante dell'ondata.

**Chiusi nella schermata finta:** la carta scelta ora si distingue bene in grigio, il masso ha l'ombra staccata. Da rivedere nel gioco vero in Q3.

## Primo ricontrollo (stile precedente, commit 91a8e20)

| Punto | Esito | Cosa ho visto |
|---|---|---|
| `loyly` | **Risolto** | Una sola nuvola tonda: a 2x, a colori e in grigio, non ricorda più lettere o simboli |
| Saette parallele | **Risolto** | 5 fotogrammi ramificati, dietro al corpo. Provati affiancati in verticale e in orizzontale, anche con lo **stesso** fotogramma: nessuno somiglia a una S o a una saetta doppia |
| Kenaz + Thurisaz | **Risolto** | Freccia, fuoco e scarica si vedono insieme |
| Kenaz, Berkano, Hagalaz | **Risolto** | Segni più netti; Hagalaz non si legge più come una N. Resta il divieto di ruotarla |
| `shots` con le 10 coppie | **Fatto** | Comprende ventagli in verticale e due torri in parallelo |
| Carta selezionata, ombra del masso, barra della vita | Aperti | ART li consegna con effetti e interfaccia; la carta resta di gravità alta |
| Fotogramma iniziale scelto dall'identificativo del colpo (DEV) | Aperto, non più bloccante | Evita colpi identici affiancati. Si verifica in Q3 |

Da qui in giù c'è il **primo controllo**, sul commit 2eef236, conservato per capire le correzioni.

Comandi: da `art/`, `uv run pix symbols`, `uv run pix scene shots`, `uv run pix scene battle`, le ultime due anche con `--grey`. `shots` mostra 5 coppie di rune su 10 e non contiene Thurisaz + Berkano: ho composto le altre fuori dal repository, con gli sprite veri e le regole di `STYLE.md`.

## Simboli (D-006)

| Simbolo | Esito | Nota |
|---|---|---|
| `loyly` | **Respinto** | I due fili di vapore bianchi, affiancati e a zigzag, a dimensione reale si leggono "SS" |
| `hagalaz` | Approvato, solo dritto | Ruotato di 90 gradi è una Z, senza il tratto centrale del Wolfsangel. La Z da sola può però ricordare il simbolo militare russo: confermo che non si ruota **mai**, nemmeno in animazioni e annunci |
| `kenaz`, `isa`, `thurisaz`, `berkano` | Approvati | Nessuna forma esclusa, nemmeno specchiati o ruotati |
| `aurora`, `muspell_fan`, `skadi_hail`, `surtr_rain` | Approvati | `skadi_hail` ha raggi staccati e disuguali: non è una stella a sei punte né un sole nero. Mantenerlo così |

## Da correggere prima di A3

**1. Critico: `loyly` (ART).** Sostituire i due fili con **una sola nuvola** tonda, oppure con un filo unico che si allarga. Non bastano tre fili o due specchiati: a 21 px restano segni a S affiancati. Rimandare a QA la tavola aggiornata.

**2. Critico: saette parallele (ART e DEV).**
- **Thurisaz + Berkano è accettabile:** i tre colpi sono aperti a ventaglio, con angoli diversi, in tutte le 5 direzioni provate.
- **Il problema è un altro caso:** due Vedette vicine con Thurisaz che tirano nella stessa direzione. Se i colpi hanno lo stesso fotogramma escono due saette identiche e parallele, proprio ciò che D-006 vieta. `STYLE.md` regola solo Berkano.
- `layer_thurisaz` ha 2 fotogrammi, quindi anche nel ventaglio due colpi su tre coincidono sempre.
- **Proposta:** ART disegna una scarica irregolare che non sembri una S in verticale (rami corti, spessore variabile) in almeno 4 fotogrammi. DEV sceglie il fotogramma iniziale dall'identificativo del colpo e non dal tempo, così due colpi vicini non sono mai uguali.
- **Per riprodurlo:** in una scena, due elementi con `layers = ["arrow", "layer_thurisaz"]`, `angle = 90`, stesso `frame`, a 18 px di distanza.

## Leggibilità (A-03)

**Superato:** a 2x e in scala di grigi si distinguono le 4 torri, i 3 nemici, le 5 rune e le 4 bindrune approvate. Il volante si riconosce dall'ombra staccata, le caselle libere dagli angoli chiari. I dieci vichinghi hanno sagome diverse.

Da migliorare, in ordine:

| Gravità | Chi | Problema | Proposta |
|---|---|---|---|
| Alta | ART | La carta selezionata sparisce in grigio: fondo blu e fondo normale hanno contrasto 1,03:1, i bordi 1,42:1 | Alzare la carta di 2-3 px o aggiungere una freccia |
| Media | ART | La saetta copre la freccia e gran parte del fuoco: in Kenaz + Thurisaz si fatica a vedere entrambi gli effetti, contro la regola della somma | Saetta in parte dietro il corpo, o più corta davanti |
| Media | ART, DEV | Il masso in volo sopra una zattera sembra appoggiato | Ombra staccata sotto i colpi ad arco, come per i volanti |
| Media | ART | Barra della vita: rosso scuro su fondo, 2,39:1 | Usare `red_3` (4,03:1) |
| Bassa | ART | Segni di Kenaz (2,42:1) e Berkano (2,78:1) deboli sulla pietra | Fondo dietro al segno `red_2` (5,28:1) e `green_2` (5,19:1) |
| Bassa | ART | Hagalaz si legge come una N | Traversa più corta e meno inclinata |
| Bassa | ART | `pyproject.toml` usa ancora il nome "runefjord" | Rinominare |

## Richiesta per i prossimi controlli

ART completa `shots` con tutte le 10 coppie, il ventaglio in verticale e due torri vicine che tirano in parallelo. Così il controllo si ripete con un comando.

## Non provato

- Animazioni in movimento e lampi: si vedono solo nel gioco (Q3).
- Lettura su un telefono vero e simulazione di daltonismo (U-04, M2).
- Nemici nelle altre direzioni, torri di grado 2 e 3, stati ed effetti di impatto: non ancora disegnati.
- Il giudizio sui simboli è di un revisore del team, non un parere legale.
