# Avanzamento: ART

**Fatto:** A1, A2; nello stile D-018 caselle, torri, nemici, vichinghi, colpi, effetti, rune e bindrune (approvate da QA, `hold` vuoto).

**In corso:** secondo giro di feedback (D-019, D-021), in quest'ordine:
- [x] 1. interfaccia minimale approvata, correzioni D-021, `ui`, `runes_large` e `fonts` esportati
- [x] 2. zattere con un quadretto per casella
- [x] 3. `towers/eagle_peak` (montagna con nido e trespolo) e `projectiles/eagle`
- [x] 4. `effects/status_bleeding`, `enemies/hel_drake`, `enemies/sea_serpent_head`, `_body`, `_tail`
- [x] 5. `runes_small` (approvate da QA) e verifica di GM su 3072c7c: Picco a montagna, ventaglio simmetrico, cerchio sotto la barra
- [x] 6. logo: `ui/logo`, scena `title`
- [x] 7. riordino finale: README, STYLE, CREDITS

**Prossimo passo:** A3 finita. Aspettare il prossimo compito da GM. Esportare con `uv run pix build <categoria>`; `fonts` è una categoria.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene battle` (216x468), `battle_compact` (216x384), `battle_rune`, `battle_rune_odin`, `battle_tower`; `beasts` per drago e serpente. I file `_*.toml` sono le parti condivise; la mappa viene da `game/data/levels/fjord_01.json`.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- I simboli nuovi vanno in `hold` dentro `art/export.toml` finché QA non li approva. Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- I pezzi del serpente sono gobbe tonde: a 0,8 caselle si toccano a qualsiasi angolo, quindi le curve non hanno disegni propri.
