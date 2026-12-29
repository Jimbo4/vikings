# Registro delle decisioni

Una voce per decisione, con motivo e conseguenze. Per cambiarne una se ne aggiunge un'altra che la sostituisce. DEV, ART e QA propongono; GM registra.

## D-001: Godot 4.8 con GDScript
**Motivo:** gratuito e open source, adatto al 2D, esporta su iOS e Android. Scene e script sono file di testo e il gioco si può eseguire senza finestra, quindi il team può provarlo da riga di comando.
**Conseguenze:** pubblicità e acquisti passano da plugin. Candidati visti il 29/12/2026, da provare in M2 e scegliere prima di M4: `poingstudios/godot-admob-plugin` (MIT), `godot-sdk-integrations/godot-google-play-billing` (MIT) e `godot-sdk-integrations/godot-storekit2` (MIT, ancora alla versione 0.2: è il rischio maggiore).

## D-002: simulazione separata dalla grafica
**Motivo:** le combinazioni di rune sono troppe per provarle a mano. Una simulazione ripetibile permette a QA di giocare centinaia di partite in automatico.
**Conseguenze:** la logica non dipende da nodi, animazioni o fotogrammi. La grafica legge lo stato e gli eventi.

## D-003: rune sul tipo di torre, non sulla singola torre
**Motivo:** build che cresce per tutta la saga, effetto molto visibile, pochi tocchi su schermo piccolo.
**Conseguenze:** la varietà tra torri dello stesso tipo viene dalla posizione: Menhir, caselle speciali, zattere, grado.
**Da verificare in M1:** se incidere la singola torre risulta più divertente, si cambia.

## D-004: verticale, 216x468, caselle da 24 px, griglia 9x12
**Motivo:** si gioca con una mano. Nove colonne danno caselle di circa 43 pt su un telefono largo 390 pt, vicine ai 44 pt consigliati. A 1080 px di larghezza la scala è esattamente 5x.
**Conseguenze:** l'area toccabile è un po' più grande della casella. Il campo occupa 216x288 px e lascia 96 px all'interfaccia sugli schermi 16:9. Le scale non intere vanno gestite senza sfocare i pixel.

## D-005: grafica e audio generati da strumenti nostri
**Motivo:** l'utente non vuole usare Aseprite e chiede strumenti riutilizzabili. I sorgenti testuali si confrontano e si rigenerano.
**Conseguenze:** ART costruisce prima lo strumento e poi gli asset. Le dipendenze Python stanno in un ambiente locale con versioni bloccate.

## D-006: rune escluse
Othala, Sowilo, Tiwaz, Algiz ed Eihwaz non si usano per l'associazione con simboli neonazisti. Vedi `research.md`.

## D-007: nome provvisorio "Runefjord"
Il 29/12/2026 una ricerca su App Store (USA) e web non ha trovato giochi con questo nome. Prima di M4 servono un controllo su Google Play e nei registri dei marchi.

## D-008: codice riservato fino a nuova decisione
Nessuna licenza open source per ora: senza licenza restano validi tutti i diritti d'autore. La scelta spetta all'utente, se il repository diventerà pubblico.
