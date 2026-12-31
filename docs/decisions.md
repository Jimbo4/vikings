# Registro delle decisioni

Una voce per decisione, con motivo e conseguenze. Per cambiarne una se ne aggiunge un'altra che la sostituisce. DEV, ART e QA propongono; GM registra.

## D-001: Godot 4.8 con GDScript
**Motivo:** gratuito e open source, adatto al 2D, esporta su iOS e Android. Scene e script sono file di testo e il gioco si può eseguire senza finestra, quindi il team può provarlo da riga di comando.
**Conseguenze:** pubblicità e acquisti passano da plugin. Candidati visti il 29/12/2026, da provare in M2 e scegliere prima di M3: `poingstudios/godot-admob-plugin` (MIT), `godot-sdk-integrations/godot-google-play-billing` (MIT) e `godot-sdk-integrations/godot-storekit2` (MIT, ancora alla versione 0.2: è il rischio maggiore).

## D-002: simulazione separata dalla grafica
**Motivo:** le combinazioni di rune sono troppe per provarle a mano. Una simulazione ripetibile permette a QA di giocare centinaia di partite in automatico.
**Conseguenze:** la logica non dipende da nodi, animazioni o fotogrammi. La grafica legge lo stato e gli eventi.

## D-003: rune sul tipo di torre, non sulla singola torre
**Motivo:** build che cresce per tutta la saga, effetto molto visibile, pochi tocchi su schermo piccolo.
**Conseguenze:** la varietà tra torri dello stesso tipo viene dalla posizione: Menhir, caselle speciali, zattere, grado.
**Da verificare in M1:** se incidere la singola torre risulta più divertente, si cambia.

## D-004: verticale, 216x468, caselle da 24 px, griglia 9x12
**Motivo:** si gioca con una mano. Nove colonne danno caselle di circa 43 pt su un telefono largo 390 pt, vicine ai 44 pt consigliati. A 1080 px di larghezza la scala è esattamente 5x.
**Conseguenze:** le caselle restano sotto i 44 pt sui telefoni stretti, quindi il tocco si aggancia alla casella valida più vicina (U-02). Il campo occupa 216x288 px e lascia 96 px all'interfaccia sugli schermi 16:9. Le scale non intere vanno gestite senza sfocare i pixel.

## D-005: grafica e audio generati da strumenti nostri
**Motivo:** l'utente non vuole usare Aseprite e chiede strumenti riutilizzabili. I sorgenti testuali si confrontano e si rigenerano.
**Conseguenze:** ART costruisce prima lo strumento e poi gli asset. Le dipendenze Python stanno in un ambiente locale con versioni bloccate.

## D-006: rune e simboli esclusi
Othala, Sowilo, Tiwaz, Algiz ed Eihwaz non si usano per l'associazione con simboli neonazisti. Vedi `research.md`. Le bindrune sono **disegni fissi approvati uno per uno**, mai segni sovrapposti in automatico: Kenaz + Isa può ricreare Algiz, Laguz doppia Tiwaz. Di Hagalaz si usa solo la forma `ᚺ`. Mai due saette parallele. QA controlla la tavola dei simboli dritti, specchiati e ruotati prima della produzione.

## D-007: il gioco si chiama "Next Stop Valhalla", il progetto "vikings"
**Nome commerciale:** `Next Stop Valhalla`, scelto dall'utente il 29/12/2026. Si scrive così, senza due punti né virgola, in tutte le lingue. Riserve: "Valhalla Later" e "Kraken Season".
**Nome del progetto:** cartella e repository restano `vikings`, come chiesto dall'utente.
**Conseguenze:** nel codice il nome compare solo nella chiave `app.title`. Le ricerche del 29/12/2026 su App Store, Google Play, Steam, itch.io e web non hanno trovato giochi omonimi; esiste un episodio della serie TV "Oz" intitolato "Next Stop, Valhalla". Prima di M3 serve una ricerca nei registri dei marchi (EUIPO, USPTO, UIBM), che non è stata fatta.

## D-008: codice riservato fino a nuova decisione
Nessuna licenza open source per ora: senza licenza restano validi tutti i diritti d'autore. Il repository è pubblico (D-009), quindi chiunque può leggere il codice ma non riutilizzarlo. L'utente può cambiare questa scelta quando vuole.

## D-009: repository pubblico `Jimbo4/vikings`
**Motivo:** richiesta dell'utente del 29/12/2026. Ognuno fa push dei propri commit.
**Conseguenze:** tutto ciò che si committa è pubblico da subito. Resta valido D-008: pubblico non significa open source.

## D-010: checkpoint frequenti
**Motivo:** le sessioni possono interrompersi per esaurimento dei token.
**Conseguenze:** ogni ruolo tiene `docs/progress/<ruolo>.md` e pubblica a ogni passo concluso. Regole in `AGENTS.md`.

## D-011: esito della revisione M1-Q1
Accolti i punti 1-8 e 10 di `qa/reports/m1-design-review.md`, comprese le soglie segnate con (*) in `qa/plan.md`. Regole in `vision.md` e `requirements.md`. Precisazioni:
- **Punto 1:** superato da D-015: ogni livello offre 4 rune, in M1 come nel gioco finale.
- **Punto 2:** ogni copia di una torre costa il 25% in più della precedente (composto); la Nave scudata ha armatura fissa di 3 per colpo. Sono valori nei dati, da correggere con il bot.
- **Punto 5:** il limite di un colpo per generazione vale per catena, altrimenti Berkano non potrebbe colpire tre volte lo stesso nemico.
- **Punto 9:** accolto tranne i 6 minuti minimi tra due annunci, perché l'utente ha chiesto l'annuncio a fine livello.
- **Punto 10:** D-003 si prova in M1 con un'opzione nei dati, "runa sul tipo" oppure "runa sulla torre".

## D-012: Berkano anticipata a M1
**Motivo:** triplicare i colpi è l'esempio più chiaro della regola della somma, richiesta dall'utente.

## D-013: dipendenze dello strumento grafico
Pillow 12.0.0 (licenza MIT-CMU) per leggere e scrivere immagini, hatchling 1.28.0 solo per installare lo strumento. Versioni bloccate in `art/uv.lock`; nessuna delle due finisce nel gioco.

## D-014: stile grafico approvato
La schermata `art/scenes/battle.toml` e `art/STYLE.md` sono il riferimento per la produzione. Condizioni:
- serve una disposizione compatta per schermi 16:9 (216x384): quella attuale occupa 468 px in altezza;
- i simboli entrano nel gioco dopo il controllo di QA (D-006).

## D-015: tre livelli, tre difficoltà, rubini e Yggdrasil
**Motivo:** richiesta dell'utente del 29/12/2026.
**Conseguenze:**
- La saga a livelli concatenati e i doni degli dei escono dalla prima versione; restano come idee per il dopo.
- Le rune valgono per un livello: la varietà roguelike sta dentro il livello, la crescita permanente nell'albero.
- La progressione ora dà anche potenza, non solo varietà. Per questo il bilanciamento si misura con albero vuoto, a metà e completo (G-20).
- Le milestone sono state rinumerate: M2 contenuti completi, M3 pubblicità e store, M4 pubblicazione.
- Il nome si scrive **Yggdrasil**, forma corrente in italiano e inglese (in norreno Yggdrasill).

## D-016: stile più essenziale e scala coerente
**Motivo:** l'utente vuole una pixel art più semplice e dimensioni coerenti. Sostituisce l'approvazione di D-014 finché GM non approva la nuova schermata.
**Conseguenze:** A-07 e A-08. Gli asset già esportati si rifanno. Il cartello della fermata è eliminato; il suo spirito passa ai gridi dei vichinghi.

## D-017: scelte di DEV in M1-D1
Confermate: i colpi di Berkano si dividono l'armatura, perché una fusione non deve mai essere peggiore; il ghiaccio appena formato non si frantuma nello stesso istante; con la runa sulla singola torre, venderla restituisce le rune; la vita dei nemici cresce con le ondate, purché ogni livello introduca difficoltà anche con nemici e combinazioni diverse.

## D-018: stile semplificato approvato
La schermata in `art/scenes/battle.toml` del commit 2ee1412 e le classi in `art/sizes.toml` sono il riferimento e sostituiscono D-014. Correzioni da fare durante la produzione, senza una nuova approvazione:
- **Scogliere:** ora sembrano pannelli grigi. Servono una sagoma da montagna e una sola macchia di neve piatta, senza trama.
- **Colori riservati:** gli occhi verdi luminosi restano solo dei nemici. Helga Maldimare tiene la faccia verde, perché è la sua battuta, ma in un verde spento diverso da quello di Hel.
- **Volti:** occhi ben visibili anche durante il salto, tranne Astrid Mezzelmo, che ha l'elmo sugli occhi per scelta.
- **Fuoco sull'acqua:** una chiazza unita, non tre fiammelle separate.
- **Interfaccia:** torna il simbolo accanto al numero dell'ondata.

## D-019: secondo feedback dell'utente sul prototipo
**Data:** 29/12/2026.
- **Percorso nascosto:** nessuna indicazione della rotta, nemmeno posando una zattera (G-22). Sostituisce l'anteprima prevista da G-03.
- **Zattere a pagamento:** 3 forme in mano, si compra, sparisce, se ne pesca un'altra. Valori iniziali: 20, 35, 50 e 65 oro per 1, 2, 3 e 4 quadretti, +10% a ogni acquisto. La pesca usa il seme della partita e non mette in mano più di due forme uguali. Limita anche i labirinti gratuiti segnalati in M1-Q1.
- **Classi di nemici:** cinque, tutte in M1 (G-23), compresi un nemico a pezzi e un volante grande.
- **Torri:** da 6 a 10 nella prima versione, partendo da quelle di Viking Defense. Il Picco dell'aquila entra già in M1 ed è la seconda risposta ai volanti, la causa del dominio della Vedetta secondo QA. L'Albero dei corvi esce: troppo simile all'aquila e alla Quercia.
- **Interfaccia:** rifatta in chiave minimale (U-11).

## D-020: esito del primo bilanciamento (M1-Q2)
Rapporto in `qa/reports/m1-balance.md`.
- **Catene:** il limite di un colpo vale per generazione e per tipo di effetto, altrimenti Thurisaz e Hagalaz si ostacolano contro la regola della somma.
- **C1 sospesa:** si riparte dai valori attuali e si rimisura con Picco dell'aquila, zattere a pagamento e nemici nuovi. Un'armatura di 10 è l'ultima risorsa: annullerebbe quasi del tutto la Vedetta.
- **Il bot conosce il percorso, il giocatore no** (G-22): le vittorie del bot sono un limite superiore. La difficoltà media si conferma solo con la prova dell'utente.

## D-021: interfaccia minimale approvata
Riferimento: scene `battle`, `battle_compact`, `battle_rune` e `battle_tower` in `art/scenes/` (f1a247f). Due caratteri: `saga` per titoli e numeri, `skald` per le frasi. Correzioni da fare senza una nuova approvazione:
1. **Barra in alto:** numeri e pulsanti bianchi spariscono sulla neve. Serve una fascia scura dello stesso piano del pannello in basso, senza bordi.
2. **Scelta della runa:** le rune offerte sono 2; 3 solo con il nodo Occhio di Odino. La disposizione deve reggere entrambi i casi.
3. **Fusioni:** il nome compare solo se già scoperta, altrimenti "???" (U-03).
4. **Rune sulle torri:** ora stanno a metà tra due torri e non si capisce di chi sono. Vanno sotto la torre, accanto al prezzo.
5. **Vendi:** moneta e "+55" non bastano a capire che si vende. Qui serve la parola.
6. **Torre troppo cara:** si attenua tutta la torre, non solo il prezzo.
7. **Picco dell'aquila:** deve distinguersi dalle montagne dello sfondo, con nido più grande e un elemento in legno, il colore delle nostre costruzioni.
8. **Ventaglio di Berkano:** i tre colpi si aprono subito, così si contano.

**Verifica su 3072c7c:** punti 1-6 a posto; approvati anche Drago e Serpente. Restano:
- **Punto 7:** il Picco dell'aquila ora sembra un portale di legno. Deve tornare una **montagna**: sagoma a punta e neve, con un grande nido e un trespolo di legno in cima. Il legno la distingue dallo sfondo, non la sostituisce.
- **Punto 8:** il ventaglio dev'essere simmetrico, un colpo al centro e due ai lati con lo stesso angolo. Ora due frecce sono parallele e una devia.
- **Cerchio della portata:** passa sotto la barra in alto, non sopra.

## D-022: le zattere devono convenire
Prova di GM su c88ae49: bot di esempio, 24 partite per caso, stesse torri, al massimo una zattera comprata dopo 2 torri. Campione piccolo: contano solo le differenze grandi.

| Torri (rune sulla prima) | Senza | Zattera pagata | Zattera gratis |
|---|---|---|---|
| Picco, Vedetta, Catapulta | 21 | 3 | 19 |
| Picco, Braciere, Catapulta | 17 | 9 | 13 |
| Braciere, Vedetta, Picco | 11 | 0 | 3 |
| Catapulta, Vedetta, Picco, Braciere | 4 | 0 | 0 |

- **L'oro speso presto pesa**, ma anche gratis la zattera non aiuta mai. Il bot cerca la rotta più lunga, non quella più coperta: in una partita osservata le navi sono finite lontano dalle torri già costruite.
- **Obiettivo:** a parità di torri, chi usa le zattere con criterio vince almeno quanto chi non le usa, e almeno 10 punti in più in una build. Prima si corregge il criterio del bot, poi si toccano i prezzi.
- **Volanti:** con rune su Braciere o Catapulta quasi tutti i vichinghi persi sono colpa dei Corvi, anche con il Picco dell'aquila. Le zattere non li deviano.

## D-023: si approva solo ciò che è stato avviato davvero
Fino a e6125af, avviando il gioco normalmente i tocchi sul campo non arrivavano: non si potevano posare torri né zattere. Test e schermate di GM non lo vedevano, perché aprivano la battaglia senza passare dalla scena principale.
- Ogni consegna giocabile si prova **dall'avvio normale**, con tocchi o clic che passano dal sistema di input, prima di dire che si può giocare.
- La stessa prova si ripete sulla versione web e poi su un telefono vero.

## D-024: suoni anticipati (M1-A4)
ART ha finito A3 e i suoni non dipendono dal feedback sul gioco: si anticipano da M2. La musica resta in M2 (A-05).

## D-025: nuovo logo con le ali
Richiesta dell'utente: al posto delle corna, la V porta **due ali da elmo vichingo**; il titolo dev'essere più d'impatto e stiloso.
- Le ali partono dai due bracci della V, si aprono verso l'alto e all'indietro, con 3-4 penne grandi e leggibili. La V resta la prima cosa che si legge.
- "Valhalla" domina: lettere più grandi, massicce e spigolose, come intagliate, con spessore e luce. "Next Stop" è più piccolo ma ben agganciato, parte dello stesso blocco.
- Deve reggere da solo su qualsiasi sfondo, e la sola V alata deve funzionare come icona dell'app.
- Le ali non devono ricordare aquile araldiche o emblemi militari: niente ali tese in orizzontale né simboli al centro. Controllo di QA come per i simboli (D-006).

**Proposte di ART e controllo di QA** (`qa/reports/m1-symbols.md`): A (oro) e C (rosso) approvate; B (ghiaccio) solo con V più larga, punta piatta, colore pieno e fondo blu. GM e ART consigliano la A. **L'utente ha scelto la A.**
Per qualsiasi versione: mai la V bianca senza ali, mai strisce arancioni e nere, niente al centro della V.

## D-026: terzo feedback, dopo la prima partita dell'utente
**Data:** 29/12/2026. Dettagli in `vision.md`, valori di partenza in `m1.md`.
- **Oro diviso per 10**, solo interi (G-26).
- **Vichinghi che parlano** se toccati: 200 battute in `game/locale/vikings.csv`, scritte da GM (G-21).
- **Mappa 11x15** invece di 9x12, con circa 8 caselle di roccia. Base dello schermo 270 px invece di 216: gli sprite restano da 24 px e appaiono più piccoli del 20%. Sul formato 1080 ogni pixel vale esattamente 4.
- **Zattere a una moneta per quadretto**, senza rincari: annulla i prezzi di D-019 e la proposta C2 di QA.
- **10 ondate con pochi nemici** (G-27). Rune dopo le ondate dispari, torri dopo le pari: ogni ondata porta una novità.
- **Trascinamento** per comprare e posare (U-09), al posto di tocco e conferma.
- **Torri bloccate e Guardiani** (G-28). Scelta di GM: se il Guardiano arriva a riva la torre si sblocca lo stesso, al prezzo di tre vichinghi, per evitare sconfitte a catena.
- **Schermate a 270 px approvate** (regole in `art/STYLE.md`), con tre ritocchi: testo e simboli scuri sul pulsante oro, come già nel gioco; la croce rossa solo sulle caselle che impediscono la posa (su tutte se la zattera chiude il passaggio); montagne ai bordi e in acqua con sagome e altezze diverse, senza file di punte uguali.
- **Da rivedere in M2:** nodi di Yggdrasil legati all'oro e alle zattere (Tesoretto, Barba di Njörðr, Fondamenta), perché con numeri così piccoli una percentuale non si vede.

## D-027: meno prove, raggruppate
**Data:** 29/12/2026. Richiesta dell'utente: le prove consumano molti token. Precisa D-023, che resta valida **una volta per gruppo di funzioni**.
- Durante lo sviluppo: solo i test automatici che riguardano la modifica. La serie completa una volta, alla consegna del gruppo.
- Partite di prova, schermate, prova nel browser e misure del bot: una volta per gruppo, non a ogni passo.
- Chi consegna prova; gli altri non ripetono la stessa prova. QA fa un giro per gruppo, GM una prova breve prima di passare la versione all'utente.
- Misure del bot: campione piccolo (circa 40 partite per caso) per decidere, grande solo prima di chiudere la milestone.
- Messaggi: uno alla consegna del gruppo, o se si è bloccati. Checkpoint, commit e push restano frequenti.

## D-028: versione di prova su GitHub Pages
**Data:** 29/12/2026. Autorizzata dall'utente per far provare il gioco agli amici: `https://jimbo4.github.io/vikings/`.
- Si pubblica **solo a mano** (`workflow_dispatch`) e solo una versione provata e approvata da GM. Mai a ogni push.
- La costruisce un workflow di GitHub Actions dal codice di `main`: nessun file generato entra nel repository, nessun `--force`.
- Azioni esterne bloccate all'hash del commit, permessi minimi, Godot e template verificati con la loro impronta.
- Numero di versione visibile nella schermata iniziale, così chi scrive un parere dice quale ha provato. Pagina con `noindex`. Nessuna raccolta di dati, nessuna pubblicità.

## D-029: valori più morbidi per la prova degli amici
Misura di GM, bot di esempio, 40 partite per caso, su 07d68fe. Il bot conosce la rotta, una persona no: per gli amici il livello dev'essere più clemente.

| | Vittorie | Sconfitte all'ondata 4 |
|---|---|---|
| Prima | 16 | 16 |
| Ora | 22 | 2 |

- Oro iniziale 15 invece di 12; Ammiraglia 200 di vita e armatura 1; vita dei nemici x1,0 all'ondata 4 e x2,2, x2,4, x2,6 alle ultime tre. Modifica ai dati fatta da GM per risparmiare token, da ricontrollare nel giro unico di QA.
- **Pulsanti da 31 px:** accettati in M1 anche se sono 41 pt sui telefoni larghi 360 pt. Da portare a 44 pt in M2 (U-02).
- **Confermate le scelte di DEV** del terzo giro, compresa la runa su una torre ancora bloccata.

## D-030: esito del giro unico di QA, da applicare dopo i pareri degli amici
Rapporto in `qa/reports/m1-balance.md` (350bcb4). I valori online (D-029) non cambiano durante la prova.
- **Massimo 4 torri per tipo.** Oggi la sola Vedetta vince il 100% delle partite del bot, e ritoccare i numeri non basta. Un limite si capisce subito (contatore 2/4), vale per tutte le torri e dà valore ai Guardiani. Da misurare: nessuno l'ha ancora provato.
- **5 rocce invece di 8**, come propone QA: con le zattere 40 vittorie su 40, senza 30 su 40. Va misurato insieme al limite, perché da solo porta il bot di esempio da 22 a 12 su 40.
- **G-23 ridefinito:** una difesa con un solo tipo di torre vince meno del 30%, e per ogni classe di nemici almeno una torre rende chiaramente più della Vedetta a parità di oro.
- Un parere concorde degli amici pesa più del bot.

## D-031: si parte con M2, per gruppi
**Data:** 29/12/2026. L'utente ha chiesto di far riprendere il lavoro agli agenti. Pareri degli amici non ancora arrivati: si comincia da ciò che non ne dipende. Piano in `docs/m2.md`.
- **D-030 si applica subito**, senza aspettare i pareri: con la difficoltà facile chi inizia ha un livello più clemente, quindi il medio può diventare più esigente.
- La versione online resta e4bed65 finché GM non approva l'intero gruppo A.
- A facile le zattere costano come a medio: sotto una moneta a quadretto non si può scendere.

## D-032: il pezzo trascinato segue sempre il dito
**Data:** 29/12/2026. Parere dell'utente sulla versione e4bed65: torri e zattere devono seguire il dito per tutto il tempo ed essere lasciate dove vanno. Oggi il pezzo appare solo agganciato a una casella valida e altrove sparisce.
- **Segue il dito:** dal primo movimento al rilascio il pezzo intero è disegnato nella posizione del dito, in modo continuo, senza scatti, sopra ogni altra cosa: anche sul pannello, sulla roccia e fuori dal fiordo. Non sparisce mai.
- **Poco sopra il dito:** la base del pezzo tocca la punta del dito, circa una casella più in alto e non due. Con il mouse sta sotto il puntatore.
- **La casella d'arrivo si illumina** sotto il pezzo, con il raggio della torre: verde se va bene, rossa se no. L'aggancio decide solo dove cadrà, non sposta il pezzo. Distanza massima di aggancio: una casella.
- **Al rilascio** il pezzo cade nella casella illuminata con un movimento breve. Se non va bene torna in volo alla sua carta, senza spesa.
- La carta da cui è partito resta vuota finché il pezzo è in mano.

## D-033: sulle lastre di ghiaccio non si costruisce
Come disegnate da ART: sono ostacoli che deviano le barche e cambiano la rotta quando si sciolgono. Così il livello 2 resta leggibile e lo spazio si compra con le zattere.

## D-034: prima il salto, poi l'esplosione; al massimo due vichinghi
**Data:** 29/12/2026. Parere dell'utente sulla versione e4bed65: il nemico sparisce appena tocca la riva e i vichinghi saltano nel vuoto. Ordine corretto:
1. Il nemico arriva e **resta visibile**, fermo sul punto d'arrivo (continua a galleggiare o a battere le ali).
2. I vichinghi saltano gridando; se sono due, uno subito dopo l'altro.
3. Quando atterra l'ultimo, **impatto**: esplosione, scossa e suono insieme, e in quel momento il nemico sparisce. Per il Serpente esplodono tutti i pezzi rimasti.
4. Solo dopo il raggio del Valhalla porta via i vichinghi. Annuncio della torre sbloccata e schermata finale aspettano l'impatto.

È solo una questione di vista: la simulazione toglie il nemico e i vichinghi come adesso, quindi le partite restano ripetibili. I tempi seguono la velocità x1 o x2 e la pausa.

**Vite:** i nemici grandi ne tolgono 2, non più 3. Vale per tutto ciò che ne toglieva 3: Guardiani, Drago di Hel e Serpente intero (da 1 a 2 secondo la lunghezza). Il Kraken, unico boss, si decide nel gruppo C.

## D-035: massimo 3 torri per tipo, Nave scudata corazzata davvero
Rapporto di QA in `qa/reports/m2-balance.md` (9e19c62). Il limite di 4 (D-030) non bastava: la sola Vedetta vinceva ancora 40 partite su 40.
- `tower_type_max` **3**, `shield_ship.armor` **12**. Contro lo scudo servono colpi pesanti: ogni classe chiede una risposta propria (G-23).
- **Si deve capire guardando:** un colpo ridotto almeno della metà dall'armatura rimbalza con una scintilla grigia e un suono metallico; un colpo pesante mostra l'impatto normale. Senza questo segno la regola sembra un difetto.
- **Accettato per ora** il 68% della sola Vedetta: il bot conosce la rotta. Si riguarda con le torri del gruppo C.
- **Le 5 rocce restano**, anche se la misura che le proponeva era in parte falsata: con i nuovi valori le zattere valgono 82% contro 50%.

## D-036: gruppo A approvato
Rapporto di QA in `qa/reports/m2-group-a.md` (9e396e3), prova di GM dall'avvio vero con tocchi simulati su 39cf8cb: trascinamento, posa rifiutata, salto e impatto come in D-032 e D-034.
- **Facile:** vita dei nemici x0,6. Il bot di esempio passa dal 45% a 73 vittorie su 80. Medio e difficile restano come sono.
- **Pubblicazione** appena DEV corregge i due difetti lievi di QA (errore nel registro con un salvataggio alterato, scintilla dell'armatura poco leggibile).
- **Per il gruppo B:** il Braciere non è la torre migliore contro nessuna classe. Il ghiaccio del livello 2 può dargli un ruolo proprio: sciogliere le lastre.

## D-037: prove in pausa
**Data:** 30/12/2026. Richiesta dell'utente. Fino a un suo nuovo via:
- Ferme le misure del bot, le partite di prova, le schermate di verifica, le prove nel browser e il giro di QA sul gruppo B, anche se DEV consegna.
- DEV continua a sviluppare. Restano solo i test automatici brevi della parte modificata, per non salvare codice che non parte.
- Nessuna nuova pubblicazione: online resta e65d6c1, perché si pubblica solo ciò che è stato provato (D-028).

## D-038: ripensato il cuore del gioco, sulle schermate di Viking Defense
**Data:** 30/12/2026. Parere dell'utente, con cinque schermate in `../references/gameplay/` (fuori dal repository). Regole in `vision.md`, piano in `docs/m2.md`, gruppo R.

**Cosa mostrano le schermate:** griglia di circa 15x15 con metà terra e coste irregolari; torri sparse in punti scelti, non ammassate; quota di ogni nemico scritta in modo evidente (volante, galleggiante, sommerso) e torri che ne coprono una o due; rune comprate e inserite **in una torre sola**, con la lettera visibile sulla torre; una sola piattaforma, usata per un punto preciso; due ondate future annunciate con grandezza, numero e quota.

**Cosa cambia:**
- Lanciere (solo acqua) e Arciere (solo aria) al posto della Vedetta. Via il Menhir; entrano Idolo di pietra (rallenta) e Totem della tempesta (scossa a catena).
- Molta più terra. **Sostituisce** la richiesta di D-026 di avere poche caselle libere e le 5 rocce di D-030 e D-035: vale il parere più recente.
- Decade il limite di 3 torri per tipo: ora sono le quote a chiedere varietà.
- Rune sulla singola torre, lasciate da un nemico d'élite per ondata. Spariscono le offerte dopo le ondate dispari.
- Raidho (insegue) e Uruz (più danno, non più trapassa) sono disponibili da subito.
- Alcuni nemici si immergono, già dal livello 1.
- Menù con Livelli, Yggdrasil, Enciclopedia. Prospettiva unica per tutti gli asset.

**Prove riprese:** termina la pausa di D-037, restano le regole di D-027. **Il gruppo B non esce da solo:** esce insieme al gruppo R, per non provare due volte regole che cambiano.

## D-039: prima il gioco, poi la grafica definitiva
**Data:** 30/12/2026. I passi 1-5 del gruppo R sono su main (6b5c9ce); il ridisegno completo aspetta il parere dell'utente sulla prospettiva.
- Appena QA finisce il giro unico e i valori sono corretti, il gruppo R può uscire **con la grafica provvisoria**, se regge alla prova di GM: le regole nuove sono la parte più rischiosa e conviene che l'utente le provi prima di rifare tutti gli asset.
- **Confermate le scelte di DEV:** Runa errante una volta per pausa, tramite la sacca; mano scelta nel livello 2 anche senza nodi; una fusione già scoperta non riapre la finestra; l'élite è l'ultimo nemico del primo gruppo adatto, mai un serpente.
- Nell'Enciclopedia la descrizione non ripete le righe + e -: dove succede si accorcia la descrizione.

## D-040: valori del gruppo R e un pregio per le zattere
Rapporto di QA in `qa/reports/m2-group-r.md` (b249186). **Proposta accettata per intero.** In più:
- **Zattere:** la torre che sta su una zattera ha **+25% di portata** (valore nei dati, `raft_reach`). Si vede: il raggio cresce mentre la torre passa sopra la zattera, e la scheda della torre lo dice. La terra è comoda e gratuita, l'acqua costa ma arriva più lontano.
- **Raidho:** portata +30% e +50% (era +15% e +30%), così serve anche alle torri che inseguono già.
- **Uruz:** danno x1,45 e x1,9 (era x1,6 e x2,2): resta la runa più semplice, non la migliore per tutti.
- **Thurisaz sul Totem** aumenta anche la forza dei salti (`jump_factor`): la somma si deve notare a ogni grado (G-05).
- Livello 2 a difficile: stesso `hp_factor` 2,5 del livello 1, **non misurato**.
- **Accettato per ora:** Lanciere più Idolo vince sempre a medio con il bot esperto, come le difese miste; Isa con Laguz e una terza runa perde un po' di controllo. Si riguardano con i pareri di chi gioca.

## D-041: zattere, si aspetta il parere di chi gioca
QA (b9dec70) ha misurato che +25% di portata non basta al bot per vincere di più, e che servirebbe +85%. Non lo applichiamo: quasi il doppio della portata renderebbe la zattera obbligatoria e porterebbe il difficile al 77% per l'esperto. Resta +25% nella versione online (bf7aeb3), **G-29 resta aperto**, e si decide dopo che l'utente ha provato la mappa nuova. Raidho da sola non fa vincere: accettato, serve a combinarsi con le altre rune.

## D-042: un tentativo sempre diverso, tutto in basso, più calma
**Data:** 30/12/2026. Parere dell'utente dopo aver provato bf7aeb3. Regole in `vision.md`, piano in `docs/m2.md`, gruppo S.

**Chiesto dall'utente:** rotte casuali; oro iniziale per una sola scelta; solo il Lanciere all'inizio e torri estratte a caso (ondate 4, 8, 12, 16; la prima contro i volanti, la seconda contro i sommersi, e i nemici corrispondenti solo da lì); 20 ondate; élite casuali con garanzia alla terza ondata; gioco più lento; meno terra in alto; ondate solo a comando; spiegazione al tocco; pannello unico in basso; livelli come rettangoli da scorrere; Yggdrasil che si scopre da un punto solo, senza riassegnazione; libro antico al posto dell'Enciclopedia, con i numeri e senza battute; storia a inizio livello; ciurma sparsa e con i nomi.

**Scelte di GM per realizzarlo:**
- **I Guardiani restano** e chiudono l'ondata prima di ogni sblocco (3, 7, 11, 15): la torre estratta è a bordo.
- **Totem:** colpisce galleggianti e sommersi, non più i volanti, che la scossa raggiunge saltando. Senza, contro i sommersi ci sarebbe solo la Catapulta e la terza torre sarebbe sempre la stessa. L'Idolo non conta come risposta ai volanti: fa troppo poco danno.
- **Il Braciere** entra nel sorteggio di ogni livello. Spariscono la scelta della mano e la sua schermata.
- **Le zattere si comprano dopo la prima torre**, altrimenti chi spende tutto in una zattera ha perso prima di cominciare.
- **Rotte casuali e zattere (chiude D-041):** ora chiudere un passaggio concentra i nemici, quindi la zattera ha un compito che prima non aveva. `raft_reach` resta 0,25 e si rimisura.
- **Rubini:** un numero solo per difficoltà (4, 7, 11). Il premio per l'impresa sparisce e il totale resta 66.
- **"Uno quattro di lato"** in Yggdrasil è letto come quattro rami: due a sinistra e due a destra.
- **Nome:** L'Edda perduta. L'Edda è la vera raccolta di miti norreni, e le pagine mancanti sono le cose non ancora viste.
- L'icona incomprensibile accanto al muto era quella delle scosse dello schermo: ora ha una parola accanto.
- **Prospettiva ancora aperta:** ART prepara la versione vista dall'alto, da confrontare con quella a tre quarti. Nessun ridisegno prima della scelta dell'utente.

## D-043: prospettiva a tre quarti per tutto
**Data:** 30/12/2026. L'utente ha confrontato le due versioni (`compare_views`) e ha scelto **A, tre quarti**. Il riferimento è la metà A di quell'immagine, con la regola "Prospettiva" di `art/STYLE.md`. La vista dall'alto si abbandona e le sue bozze si tolgono.
- Unica differenza dall'esempio: il cappuccio dell'Arciere cambia colore, perché il verde si perde sull'erba.
- Il gruppo S esce prima, con la grafica attuale. Gli asset nuovi entrano nel gioco **tutti insieme**, per non mescolare due prospettive (A-09).

## D-044: valori del gruppo S
Rapporto di QA in `qa/reports/m2-group-s.md` (416da8f). **Proposta accettata per intero**, compresi Arciere più forte e Picco dell'aquila meno: con un sorteggio, nessuna torre deve decidere da sola la partita.
- **G-29 è soddisfatto:** con le rotte casuali le zattere valgono 24 punti a difficile, senza toccare `raft_reach`.
- Difficile al 62% resta così; se all'utente sembra facile si alza il solo `hp_factor` di difficile.
- **Non misurati:** Yggdrasil con Quercia sacra e Corno di guerra nel sorteggio, un'élite o una runa da sola. Si provano nel prossimo giro unico, insieme al gruppo G.

## D-045: una ondata alla volta, e le zattere spiegate
**Data:** 30/12/2026. Chiesto dall'utente.
- **Niente ondate anticipate:** il pulsante d'oro torna disponibile solo quando l'ultimo nemico, Guardiano compreso, è fuori gioco. Sparisce la moneta di premio, e con lei la regola delle due ondate insieme.
- **Storia del livello 1:** terza frase sulle zattere, che reggono le torri e bloccano i passaggi, tranne l'ultimo. La regola dell'ultimo passaggio esisteva già (G-03), ma nessuno la diceva.
- Esce insieme al gruppo G.

## D-046: ciò che aspetta un parere va nel gioco online
**Data:** 30/12/2026. L'utente è lontano dal computer per qualche giorno e non può aprire file locali. Prova tutto dalla GitHub Page e poi dà il parere.
- **Direttamente nel gioco, senza pagine speciali:** grafica, suoni e regole nuove si pubblicano dentro il gioco quando GM li ha provati. Niente tavole o file da aprire.
- Dove ci sono alternative sceglie GM, si pubblica la scelta e si corregge con il parere.
- Pubblica solo GM (D-028).

## D-047: valori dopo il gruppo G, e via al terzo livello
Rapporto di QA in `qa/reports/m2-group-g.md`. **Proposta accettata per intero:** Quercia sacra 6/11/18 con portata 3,4/3,8/4,2; `hp_factor` di medio nel livello 2 a 0,82. La soglia "senza rune sotto il 50%" si misura a difficile.
- **Accettato:** con l'albero completo l'esperto vince sempre a difficile. L'albero intero costa quasi tutti i rubini del gioco: a quel punto è un premio. Una persona vince meno del bot.
- Si prosegue con il gruppo C mentre l'utente è via; i suoi pareri hanno comunque la precedenza.

## D-048: respiro, potenziamenti, un mondo per livello
**Data:** 30/12/2026. Pareri dell'utente dopo aver provato e926c66. Regole in `vision.md`, piano in `docs/m2.md`, gruppo T.

**Chiesto dall'utente:** selezione del livello chiara, con titolo, difficoltà visibili e frecce; livelli veri più dettagliati della loro illustrazione; tre incavi per torre con i vuoti visibili; torri e nemici più piccoli nelle caselle; facile più facile, medio quasi sempre vinto ma per poco, difficile senza errori; via il premio di portata delle zattere; portata un po' più ampia per le torri costose; runa che raddoppia la portata; descrizioni più semplici in battaglia; un'identità grafica per livello; cosa fanno le rune sulla torre toccata; fulmine a catena vero; prezzi fissi e oro da spendere nei potenziamenti; in Yggdrasil prima si guarda, poi si compra.

**Scelte di GM:**
- **Più piccoli senza ridisegnarli:** le caselle passano da 24 a 32 px e il campo si mostra a 3/4 di scala. Gli stessi disegni occupano un quarto in meno, il terreno ha quasi il doppio dei pixel per i dettagli. Ciurma e interfaccia restano grandi come ora, perché facce e testi si devono leggere.
- **Potenziamenti:** esistevano, ma nessuno li trovava. Diventano tre oltre alla base ("salire di tre livelli"), con un pulsante d'oro nella scheda della torre e una freccia sulle torri che ti puoi permettere di potenziare.
- **Il fulmine ad area** veniva dalla reazione "fulmine sull'acqua", che si elimina per ogni fonte.
- **Ansuz** è la runa di Odino, che dal suo trono vede tutti i mondi. Raidho perde la portata, per non somigliarle, e guadagna cadenza.
- **Totem:** ora colpisce anche i volanti, perché l'utente parla di catene "acqua, mare, cielo"; nel sorteggio resta tra le risposte ai sommersi.
- **Clan numeroso** non aveva più senso con i prezzi fissi: ora sconta i potenziamenti.
- **Il vulcano** va al terzo livello, i ciliegi al primo.
- Decadono la mappa vera come sfondo della scelta e il tocco per far apparire le difficoltà (D-042), `raft_reach` (D-040), l'aumento dei prezzi.
- Il livello 3 non è uscito da solo: i suoi valori dipendono da questi cambi.

## D-049: niente più armature
**Data:** 30/12/2026. Per l'utente i nemici con gli scudi sono frustranti: sembrano invulnerabili. È vero, l'armatura 12 toglieva 12 danni a ogni colpo e una lancia ne fa 6.
- **L'armatura sparisce da tutto il gioco**, non solo dalle navi: Drago, Drago anziano ed élite di Uruz avevano lo stesso difetto in piccolo. Ogni colpo toglie sempre il danno che dichiara: una regola in meno da spiegare.
- Al suo posto **più vita**. Partenza: Nave scudata 165 → 260, Ammiraglia 135 → 320, élite di Uruz da x3 a x3,5; i draghi restano come sono. Corregge QA.
- Uruz fa solo più danno. La Catapulta resta la risposta ai gruppi e ai congelati, non alle armature.
- Sostituisce l'armatura della Nave scudata decisa in D-035 e D-040.

## D-050: chi porta una runa ne prende il colore
**Data:** 30/12/2026. Per l'utente l'arco sotto le élite non si capisce.
- Via gli otto archi. Il nemico è **tinto del colore della sua runa** (circa 40%, il disegno deve restare riconoscibile) e ha intorno una **piccola aura dello stesso colore**, che respira piano: contorno di 1-2 px più un alone tenue. Mai lampeggiante (U-06).
- Resta la runa piccola sopra la testa: il colore da solo non basta a chi non lo distingue (U-04).
- Vale per ogni parte del nemico e in ogni stato: fuoco e gelo restano visibili sopra la tinta. Da immerso, l'aura colora la sagoma.
- Il colore di ogni runa è un dato unico, usato da tessera, tinta, aura, colonna di luce della runa che cade ed Edda.

## D-051: nel mare di ghiaccio le lastre le posa il giocatore
**Data:** 30/12/2026. Richiesta dell'utente: niente ghiaccio già nella mappa, al suo posto zattere di ghiaccio che spariscono.
- Il livello 2 non ha zattere di legno. Le lastre hanno le stesse forme e lo stesso prezzo di partenza, ma **si sciolgono dopo 4 ondate**, con un'ondata di preavviso (incrinate).
- **Scelte di GM:** la torre sopra non si perde mai, si riprendono oro e rune per intero: perdere un investimento per il tempo che passa sarebbe frustrante. Le lastre non si riformano da sole: rimetterle, altrove o nello stesso posto, è la decisione del livello. Isa tiene il ghiaccio, perché è la runa del ghiaccio.
- **Il Braciere non scioglie più il ghiaccio:** ora punirebbe chi lo usa. Se QA lo trova senza un ruolo, si corregge nei valori.
- Sostituisce D-033 e la parte di D-036 sul Braciere e le lastre.

## D-052: la torre sulla lastra sciolta va sott'acqua e poi torna
**Data:** 30/12/2026. L'utente semplifica D-051: quando la lastra si scioglie la torre resta sott'acqua, spenta, e torna com'era quando la lastra si riforma.
- Decadono il rimborso e il dover riposare le lastre. Le lastre si riformano da sole nello stesso posto.
- **Scelte di GM:** 4 ondate intera, 1 sciolta, valori che QA misura. Ogni lastra ha il suo conto: posarle in momenti diversi evita che le torri si spengano tutte insieme, ed è la decisione del livello. Restano la regola di Isa e il Braciere che non scioglie.

## D-053: valori del gruppo T
**Data:** 30/12/2026. Proposta di QA in `qa/reports/m2-group-t.md` (cb226b5). **Approvata**, con queste differenze:
- **Fusioni:** ogni fusione attiva aggiunge +100% al danno della torre. Approvata perché l'utente vuole che a difficile le combo contino. Si deve leggere: nella scheda della torre e nell'Edda, accanto alla fusione, "Danno +100%" / "Damage +100%".
- **Facile:** `hp_factor` 0,5 invece di 0,7. L'utente, che è una persona e non un bot, lo trovava difficile: qui si sbaglia per eccesso di generosità.
- **Picco dell'aquila:** resta il danno di oggi (11 / 19 / 32 / 51) e **niente metà danno sulle navi**. Sarebbe un'altra penalità nascosta, come l'armatura tolta con D-049. Se vince ancora troppo da solo si agisce su prezzo o cadenza.
- **Vichinghi a medio:** il traguardo di 2-4 **resta**, lo ha chiesto l'utente. Con questi valori sono circa 7: T1 esce così, dichiarandolo, e QA cerca la soluzione nella forma della partita, non nella vita dei nemici: prime ondate più facili, ultime più dure, con perdite distribuite invece che fatali. Il Kraken, che non passa mai, deve diventare una vera minaccia.
- **Inesperto a difficile nel livello 2** (4 su 30): si ricontrolla nelle partite di fine milestone.
- **Lastre e zattere** rendono poco (45% contro 39%, G-29 chiede 20 punti): aperto, si riguarda nello stesso giro.

## D-054: boss con la vita a tacche
**Data:** 30/12/2026. Risposta a `qa/reports/m2-medium-shape.md` (ce86eca). L'utente vuole che medio si vinca quasi sempre ma con poche vite.
- **Approvata la forma di QA:** a medio ondate centrali più dolci e tre duelli alle ondate 16, 18 e 20. Nuovo dato `hp_factor` del guardiano.
- **Regola nuova, di GM:** i boss hanno la vita divisa in **tacche, una per ogni vichingo che porterebbero via** (2, il Kraken 5). Ogni tacca spezzata salva un vichingo, anche se il boss arriva a riva. Senza questa regola un principiante perderebbe quasi sempre 2 vichinghi qualunque cosa faccia: sarebbe un'altra invulnerabilità, come quella tolta con D-049. Così ogni colpo serve e si vede.
- Il massimo di 2 vichinghi per i nemici grandi, chiesto dall'utente, resta.
- **Il Kraken deve essere un vero finale a ogni difficoltà:** a facile si batte quasi sempre ma la lotta si vede, a difficile può passare.
- **Aquile:** non si toccano. La soglia "una torre sola" (30%) passa da medio a difficile e diventa "mai meglio dell'esperto con tutte le torri".
- **Zattere e lastre:** nei livelli 1 e 2 non fanno vincere di più perché le mappe non hanno stretti da chiudere (ipotesi di QA, che questo gruppo verifica). Si rivedono le due mappe; G-29 resta valido per tutti i livelli.
- **Difficile:** 2,5 / 2,4 / 2,5 e ondata 11 più dolce, come proposto; si ricontrolla nello stesso giro.

## D-055: tre classi di nemici, e una lista unica delle attività
**Data:** 30/12/2026. Richieste dell'utente.
- **1, 2 o 3 cuori:** piccoli 1 (Barchino, Corvo di Hel, Anguilla), medi 2 (Barca dello sciamano, Nave incendiaria), grandi 3 (Nave scudata, Drago di Hel). Serpente del fiordo da 1 a 3, secondo i pezzi rimasti. Sostituisce il massimo di 2 chiesto in precedenza.
- **Scelta di GM:** i Guardiani con la torre restano a 2, perché arrivano comunque e sono un premio; i boss tolgono un cuore per tacca intera. La grandezza si deve capire dal disegno, e la scheda del nemico mostra i cuori.
- **Il Draugr nuotatore diventa un'anguilla:** stesse regole.
- **`docs/backlog.md`** è l'unico elenco di ciò che resta da fare.

## D-056: boss finali e nemici del gruppo V
**Data:** 30/12/2026. Idee di ART (oggi scene `beasts_*`) sulle richieste dell'utente V1-V4, approvate da GM.
- **Livello 1, Re Castoro:** mangia le zattere vuote sulla sua strada, ma mentre rosicchia sta fermo: una zattera è un'esca. **Livello 2, Gran Tricheco:** prende la mira, scivola dritto a tutta velocità e resta stordito contro la prima sponda o lastra: le curve lo fermano. **Livello 3, Kraken**, com'è.
- Il criterio per ogni boss: la sua trovata usa **ciò che il giocatore posa in quel livello**, e si vince capendola, non solo con più danno.
- **Lupo mannaro:** la posa annuncia l'onda; gelo e stordimento la annullano. **Balena:** lo spruzzo avvisa prima che riemerga. **Fenice:** premio raro, mai un danno.
- **Misure:** lupo e balena al massimo 44 px di larghezza, eccezione ad A-08 per i nemici da 3 cuori: devono sembrare grandi, ma l'utente ha chiesto respiro. I boss restano liberi.
- **Il Tricheco rompe la lastra al primo urto** (30/12/2026): con due urti, su 74 misurati da DEV, non se ne rompeva nessuna. Una lastra vale quindi uno stordimento, come una zattera vuota vale una sosta del Castoro. Isa la salva. QA controlla che convenga ancora posarle.

## D-057: valori del gruppo U
**Data:** 30/12/2026. Proposta di QA in `qa/reports/m2-group-u.md` (4380381), **approvata per intero**.
- **I duelli di medio sono con navi**, alle ondate 12, 14 e 17, non più con volanti alle 16 e 18: i volanti li feriva solo chi aveva estratto l'Arciere. Criterio per ogni boss, anche del gruppo V: **colpibile da tutte le torri iniziali e quasi tutte le altre**.
- Una nave con la vita da boss **deve sembrare un boss**: stendardo di Hel, nome proprio, barra e annuncio. Una Nave scudata identica alle altre ma quasi indistruttibile tornerebbe a essere il difetto di D-049.
- **Lastre nel livello 2:** oggi non fanno vincere di più. Si riguardano con il Gran Tricheco, che dà loro uno scopo; se non basta si rivede la mappa.
- **"Senza fusioni" a difficile** al 14-17% nei livelli 2 e 3: accettato fino alle 400 partite finali, dove il traguardo resta 10%.
- **Livello 3 a 15 minuti:** accettato. La Balena sostituirà uno dei due duelli con la Nave scudata.

## D-058: Yggdrasil a forma d'albero, Ragnarok e il piccolo kraken
**Data:** 30/12/2026. Richieste dell'utente W1-W3, tavola di ART `sheet_w` (b16a6f0) approvata da GM con correzioni.
- **Albero:** Tesoretto al centro, tronco in su e in giù, tre rami e tre radici. La distribuzione dei 23 nodi proposta da ART va bene. L'utente dice che gli altri nodi sono "oscurati": quindi **si intravedono**, dischi scurissimi senza icona né prezzo, e l'albero si riconosce fin dall'inizio.
- **Nomi delle parti:** Monete, Rune, **Potenza** (non "Torri", che si confonde con "Torri nuove", in basso).
- **Rubini:** l'albero passa da 60 a 76. Prime vittorie 4 / 8 / 14 (erano 4 / 7 / 11), in tutto 78: si completa ancora senza ripetere livelli. Chi ha già vinto riceve la differenza.
- **Ragnarok** è il nome della torre nera. **Il bianco è pieno**, come chiede l'utente, in una sola dissolvenza lenta; la versione attenuata sta nelle opzioni. Mai due bianchi a meno di 10 secondi: se più torri scaricano insieme, dopo la prima si vede solo l'anello (U-06).
- **Piccolo kraken:** si posa sull'acqua come una zattera da una casella, con le stesse regole sul passaggio, solo tra un'ondata e l'altra. I tentacoli del Kraken non lo afferrano: è suo cugino.
- **D-006:** rami e radici a tre punte possono ricordare la runa Algiz, usata dai nazisti dritta e rovesciata. Si esporta solo dopo il controllo di QA.
- **La Balena boss** (livello 3 a medio, ondata 17; 30/12/2026): nome "Mamma Balena" / "Mama Whale", stendardo di Hel piantato sul dorso come un arpione dimenticato. Vale la regola di D-057: chi ha la vita da boss deve sembrarlo. Se è semplice, da immersa la punta dello stendardo resta fuori dall'acqua, come il cappello del Kraken.

## D-059: versioni con il nome di un animale, pubblicate presto
**Data:** 31/12/2026. Parole dell'utente: "ricordati quando hai delle versioni sufficientemente stabili di pubblicarle, in modo che io le possa testare. Dai un nome più semplice per un essere umano alle versioni, ad esempio mettici sempre un nome di animale diverso dopo".
- La versione è data più animale, per esempio "26.12.31 Castoro". Niente codice del commit nel titolo: sta nel registro `docs/versions.md`.
- Si pubblica appena `main` è stabile e provato da GM, senza aspettare i valori definitivi di QA. Completa D-028: approva sempre GM.

## D-060: valori del gruppo V
**Data:** 31/12/2026. Proposta di QA (`qa/reports/m2-group-v.md`) approvata per intero: medio inesperto 80 / 85 / 92% con 4,2-4,8 vichinghi, difficile esperto 43 / 45 / 49%.
- Nel livello 1 a difficile le zattere valgono solo +9 punti: accettato, si rivede con le 400 partite di fine milestone (D6), guardando le ondate 14-15.
- A medio i livelli 2 e 3 durano 15,5 e 16 minuti, sopra l'obiettivo: accettato in attesa del parere dell'utente.
- **Ragnarok:** il bianco copre tutto lo schermo, pannello compreso, perché l'utente ha chiesto "lo schermo tutto bianco". Almeno 12 secondi veri tra due bianchi. Chi spegne le scosse dello schermo attenua anche il bianco.

## D-061: più ingressi e nemici che stordiscono, contro le torri ammassate all'inizio
**Data:** 31/12/2026. Feedback dell'utente (testo in `backlog.md`, gruppo X). Precede il gruppo W. Oggi i tre livelli hanno un solo ingresso, in alto al centro, e l'unico nemico che spegne le torri è il lupo, nei livelli 2 e 3 dall'ondata 13: conviene mettere tutto lì.
- **Più ingressi:** due nei livelli 1 e 2, tre nel livello 3, così lontani che un solo gruppo di torri non ne copra due. Il primo è aperto da subito, gli altri si aprono durante la partita con un annuncio. Prima di ogni ondata si vede **da quali ingressi** arriverà; il percorso resta nascosto.
- **Stordimento presto e in ogni livello:** un nemico piccolo dalle prime ondate, il **Lupetto**, che spegne poche torri per poco tempo; il lupo mannaro anche nel livello 1 e prima negli altri. Colpiscono di più chi ammassa.
- Non si vieta la tattica e non si toglie forza alle torri: deve restare possibile, ma non la migliore. Obiettivo: "tutto all'ingresso" vince meno delle torri distribuite, a medio e a difficile.
- Lo stordimento si annuncia sempre e si può prevenire (gelo, stordimento, abbatterlo prima): mai tutte le torri spente insieme senza rimedio.

## D-062: il Lupetto ulula quando viene sconfitto
**Data:** 31/12/2026. Misura di QA (`qa/reports/m2-entrance.md`): nel livello 1 a difficile la tattica "tutto all'ingresso" vince il 60% contro il 44% dello stile migliore (probabile, non certo); a medio due nemici su tre muoiono nel primo terzo. I lupi in più non la riducono: dove ci sono molte torri muoiono prima di agire, e se sono forti danneggiano tutti gli stili allo stesso modo.
- **Rimedio principale:** ingressi lontani, già su main (b09305c), con due approdi ai lati della riva: nessun punto obbligato comune.
- **Ultimo ululato:** il Lupetto non ulula più nuotando, ma quando viene sconfitto: spegne per 3 secondi le torri entro 2 caselle da dove cade. Più torri sono ammassate, più se ne spengono; chi le distribuisce ne perde una o due. Si evita sconfiggendolo da lontano o mentre è congelato o stordito.
- **Limite di equità:** una torre che si riaccende non può essere spenta di nuovo per 3 secondi, da nessuno.
- **Lupo mannaro:** prima posa dopo 3 secondi, poi ogni 8, ed entra in coda al suo gruppo.
- **Soglie nuove per sempre:** a difficile "ingresso", "prime 5 all'ingresso" e "confluenza" non vincono più dello stile migliore, oltre il caso; a medio non più del 50% dei nemici muore nel primo terzo del percorso.

## D-063: il bazar
**Data:** 31/12/2026. Feedback dell'utente (testo in `backlog.md`, gruppo Y). Sostituisce in parte D-048: i prezzi non sono più fissi e la zattera comprata non si rimpiazza subito.
- **Prezzi delle zattere:** 2, 3 e 4 monete per 1, 2 e 3 quadretti, come chiesto; 5 per quattro, con la stessa regola. Uguali a ogni difficoltà: il rincaro di difficile sparisce. Vale anche per le lastre di ghiaccio.
- **Frequenza di partenza:** 1 quadretto 40%, 2 quadretti 25%, 3 quadretti 20%, 4 quadretti 15%.
- **A ogni round** i tre posti cambiano tutti, comprato o no. Un posto comprato resta vuoto fino al round dopo.
- **Torri:** il prezzo di un tipo cresce di 1 per ogni torre di quel tipo **in campo**, quindi vendendone una scende di 1: chi vuole spostarsi non è punito. Il rimborso si calcola su quanto è stata pagata quella torre. I potenziamenti non cambiano prezzo.
- **Pozioni:** al massimo una per round, dall'ondata 3, in circa metà dei round: almeno due posti restano per le zattere. Si trascinano su una torre, anche durante l'ondata, e valgono fino alla fine di quell'ondata o della prossima. Una per torre.
- **Aggiunta a D-062 (31/12/2026):** nelle mappe nuove le rive edificabili stavano attaccate agli ingressi e ci si ammassava senza comprare zattere (88% dei nemici morti nel primo terzo nel livello 2, a medio). Nel livello 2 le prime 7 righe e nel livello 1 il primo terzo non sono edificabili: all'ingresso si costruisce solo sulle zattere. L'ultimo ululato resta: spegne 2,1 torri a chi sta tutto all'ingresso, 1,2 agli altri.

## D-064: valori del gruppo X
**Data:** 31/12/2026. Proposta di QA approvata per intero, 40 partite per caso: facile 98-100%, medio inesperto circa 82-85% con circa 5 vichinghi, difficile esperto 52 / 52 / 42%.
- A difficile iniziare con cinque torri all'ingresso vince il 52 / 50 / 32%: mai meglio dello stile migliore. Ammassarsi alla confluenza vince il 5-10%. A medio nel primo terzo muore il 47 / 20 / 32% dei nemici, sotto il limite del 50%.
- A medio Castoro e Tricheco hanno circa il 30% di vita in meno: con più ingressi le torri si dividono.
- Livello 3, ondata 9: arriva un Lupetto e non il lupo, perché si apre il terzo ingresso.
- **Boss:** la vita di un boss non scende mai salendo di difficoltà, regola fissa con un test di DEV. Per questo Castoro a facile passa da 15 a 11: a medio, con i valori nuovi, ne avrebbe avuta di meno. A difficile Castoro e Tricheco finali hanno il 23% e il 13% di vita in meno rispetto a V, perché la loro vita si moltiplica per `hp_factor`.

## D-065: il difficile si misura con l'albero che il giocatore avrà davvero
**Data:** 31/12/2026. Misura di QA sui gruppi W e Y: ad albero pieno l'esperto vince il 100% a difficile, con circa 25 rubini spesi il 95-100%. Contro la regola di `vision.md`: "l'albero intero non deve rendere banale il difficile".
- **Traguardi a difficile, esperto:** albero vuoto 20-30%, circa 25 rubini 45-55%, albero pieno 65-75%. Prima si misurava solo ad albero vuoto (40-50%), ma chi arriva a difficile ha già speso rubini.
- **Come:** prima si indeboliscono i nodi di forza grezza (danno, portata, sconti ripetuti), poi si alza la vita dei nemici. I nodi che aggiungono scelte (torri, rune, offerte) restano forti.
- **Pozioni, approvate:** Idromele 2, Occhio 2, Tappi 1, Runa 2 monete; durano **due ondate**, quella in arrivo o in corso e la successiva (cambia D-063). A difficile 47% di vittorie contro 42% senza; comprate a caso non aiutano.
- **Piccolo kraken:** danni 18 / 34 / 64 / 114. **Ragnarok** e prezzi di torri e zattere invariati. Con il bazar iniziare con cinque torri all'ingresso vince il 25 / 29 / 38% contro il 42 / 46 / 54% dello stile migliore.
- **Limiti per i nodi (31/12/2026):** Mira e Colpi duri valgono per tutte le torri, perché l'utente ha chiesto potenziamenti generici, "più range, più danno": si riducono, non si legano a zattere o boss. Le monete iniziali restano 8 nei livelli 1 e 2. Eredità dà la runa dopo qualche ondata, Clan numeroso sconta solo l'ultimo potenziamento, Preda ricca scende a 1 moneta.
- **Priorità dei traguardi a difficile:** 45-55% con circa 25 rubini; albero pieno sotto l'80%; albero vuoto anche solo 10-20%.
- **Nodi approvati:** Mira un grado, +5% portata, 3 rubini; Colpi duri +6%; Fondamenta sconto 1; Preda ricca 1 moneta; Clan numeroso 3 monete in meno sull'ultimo potenziamento; Eredità alla fine dell'ondata 5. Albero 75 rubini. Chi aveva due gradi di Mira riceve la differenza.
- **Vita a difficile:** `hp_factor` 2.9 / 2.95 / 2.45. Con circa 25 rubini l'esperto vince il 50 / 52 / 52% (40 partite per caso), con 4-5 vichinghi. Il grosso lo fa la vita: la forza generica pesa anche in piccola dose.

## D-066: la prima mossa è libera; le spinte non si perdono
**Data:** 31/12/2026.
- **Prima mossa:** feedback dell'utente, "togli il fatto che devo per forza comprare una torre come prima cosa". Zattere e lastre si comprano anche senza torri: sostituisce la regola di prima. Chi resta senza monete per una torre può annullare la posa, e l'ondata si può sempre avviare.
- **Spinte:** oggi un colpo che arriva nella pausa di 1 secondo tra due spinte non spinge, quindi una torre più veloce può spingere meno (contro G-05). La spinta arrivata durante la pausa ora aspetta e parte appena finisce, al massimo una al secondo. QA rimisura Laguz.

## D-067: boss più morbidi, battaglia libera, rubini a riepilogo
**Data:** 31/12/2026. Feedback dell'utente su Procione (testo in `backlog.md`).
- **Boss:** a ogni difficoltà la vita scende al 75% di quella **di Procione**, la versione giocata dall'utente (a difficile Scoiattolo l'aveva alzata), e la velocità cala del 20%. Vale per tutti i boss con la barra, Kraken compreso. Resta la regola: mai meno vita a una difficoltà più alta. Se si vince troppo, si irrobustiscono i **nemici comuni** delle ultime ondate, non i boss.
- **Battaglia libera:** durante l'ondata si compra e si fa tutto. Le zattere si posano anche con i nemici in campo, ma non su una casella occupata da un nemico e mai in modo da lasciare un nemico o un ingresso senza strada; le barche cambiano rotta. Sostituisce G-19. "Annulla" resta solo prima dell'ondata; niente ondate anticipate, come chiesto dall'utente.
- **Rubini a fine livello,** anche dopo una sconfitta: 1 ogni 5 vichinghi rimasti, 1 ogni 5 ondate completate, 1 ogni 10 monete risparmiate, più il bonus del primo completamento (4 / 8 / 14). Sostituiscono i premi per le vittorie ripetute e per la sconfitta. Si arrotonda per difetto, voce per voce.
- **Yggdrasil:** una partita vinta dà circa 5-7 rubini oltre al bonus, quindi i prezzi dei nodi si alzano: punto di partenza il doppio, circa 150 in tutto. Chi arriva a difficile deve avere circa metà albero, come oggi. I nodi già comprati e i rubini restano.
- **Schermata dell'albero:** si trascina in ogni direzione, si ingrandisce con due dita, con la rotella o con due pulsanti.

## D-068: il difficile si tara su una persona, non sul bot esperto
**Data:** 31/12/2026. Feedback dell'utente su Lontra: a difficile la vita dei nemici è troppo alta, "quasi impossibile da finire".
- Vita a difficile da 2.9 / 2.95 / 2.45 a **2.4 / 2.4 / 2.1**; i boss scendono insieme, ma mai sotto quelli del medio.
- I traguardi di D-065 erano per il bot esperto, che posa e fonde meglio di una persona. Nuovo riferimento con circa 25 rubini: bot esperto 80-95%, e il **bot inesperto** deve poter vincere, circa 20-35%. Il parere dell'utente vale più di entrambi.
- **Novità nel gioco:** un tocco sul nome della versione apre un riquadro con le novità. I testi stanno in `game/changelog.json`, li scrive GM, solo in italiano perché servono al team. La pubblicazione si ferma se l'animale non è il primo dell'elenco.

## D-069: a medio si irrobustiscono i nemici comuni di fine partita
**Data:** 31/12/2026. QA su Bradipo: a medio l'inesperto vince 100 / 100 / 90% con 11 rubini, e i nemici comuni delle ultime ondate cadono appena entrano, come diceva l'utente.
- Vita dei nemici comuni nelle ondate 15-20 moltiplicata per 2 / 2,4 / 2,8 / 3,2 / 3,6 / 4 nei livelli 1 e 2, per 1,2 / 1,4 / 1,6 / 1,8 / 2 / 1 nel livello 3. La vita dei boss non cambia. Esito misurato: 95 / 95 / 85%, e 80 / 75 / 75% senza albero.
- **Limite:** in ogni ondata i nemici comuni del medio hanno meno vita di quelli del difficile. Se il difficile scende, scende anche il medio.

## D-070: valori del difficile per Volpe
**Data:** 31/12/2026. Sostituisce i valori di D-068, che non bastavano (inesperto 15 / 10 / 0%).
- Vita a difficile **2.2 / 2.0 / 1.5**. Ondata 14 più leggera nei livelli 1 e 2; nel livello 3 più leggere la 11 e quelle dalla 14 alla 17, con un drago di Hel in meno alla 17: era lì che si perdeva di colpo.
- Misurato con circa 25 rubini: inesperto 30 / 25 / 25% (40 partite per caso, errore di circa 14 punti), esperto 95 / 95 / 100%. L'esperto supera di poco il traguardo di D-068: si accetta, perché conta il parere dell'utente.
- Misure fatte prima della battaglia libera, che renderà il gioco un po' più facile.

## D-071: le monete delle vendite non sono risparmiate
**Data:** 31/12/2026. Proposta di DEV, precisa D-067. Nel riepilogo di fine livello non contano le monete ricavate vendendo torri e zattere, altrimenti converrebbe vendere tutto un attimo prima della fine. Quelle monete si spendono per prime: chi vende e ricostruisce non perde nulla.

## D-072: ritocco del difficile nel livello 2
**Data:** 31/12/2026. Il 25% di D-070 era fortunato: su 120 partite l'inesperto con 25 rubini vince il 17%. Solo nel livello 2 a difficile: vita da 2.0 a **1.9**, più leggere le ondate 11 e 17. Esito: 30% su 80 partite. I livelli 1 e 3 restano come sono (27% e 30% su 60 partite). Esce con Gufo.

## D-073: tetto ai rubini delle monete, prezzi dell'albero
**Data:** 31/12/2026. Giro di QA su carriere intere da zero, sconfitte comprese.
- **Tetto:** le monete risparmiate valgono 1 rubino ogni 10, come chiesto dall'utente, ma **al massimo 3 a partita**. Senza tetto, a facile bastano 7-9 torri e poi non spendere più: 160-200 monete, cioè 16-20 rubini in più, e giocare male conviene. Chi gioca normalmente ne lascia 11-17 e non perde nulla. Il limite si legge nel riepilogo.
- **Prezzi:** 150 rubini in tutto, confermati. Si arriva a medio con circa 31 rubini e a difficile con circa 74, metà albero. Una vittoria rende circa 10 / 14 / 19-20 rubini, bonus compreso; una sconfitta circa 2.
- **Difficile al primo arrivo:** l'inesperto vince il 25 / 33 / 25% al primo tentativo. Si perde soprattutto all'ondata 11, che si alleggerisce.

## D-074: ondata 11 più leggera a difficile
**Data:** 31/12/2026. Era il punto in cui si perdeva di più (circa 4 sconfitte su 10). Vita dell'ondata 11 a difficile: livello 1 da 1.0 a **0.7**, livello 3 da 0.7 a **0.5**, livello 2 resta 0.7. Con i circa 74 rubini del primo arrivo l'inesperto vince il 38 / 33 / 31% (80 partite nei livelli 1 e 3, solo 12 nel 2); con soli 24 rubini il 25% nel livello 1.

## D-075: versioni con animale e colore
**Data:** 31/12/2026. Parole dell'utente: "Le prossima versioni chiamale animale + colore, come ad esempio "Elefante Rosa"".
- Dalla versione dopo Talpa il nome è data, animale e colore. Precisa D-059: l'animale resta sempre nuovo, il colore si può ripetere. La prossima è **Elefante Rosa**.
