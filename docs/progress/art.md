# Avanzamento: ART

**Fatto:** A1, A2; nello stile D-018 caselle, torri, nemici, vichinghi, colpi, effetti, rune e bindrune (approvate da QA, `hold` vuoto).

**In corso:** secondo giro di feedback (D-019), in quest'ordine:
- [x] 1. interfaccia minimale: quattro schermate finte, **in attesa dell'approvazione di GM**
- [x] 2. zattere con un quadretto per casella, sull'acqua e nell'interfaccia
- [x] 3. `towers/eagle_peak` e `projectiles/eagle` (`circle`, `dive`)
- [ ] 4. `effects/status_bleeding` (loop)
- [ ] 5. `enemies/hel_drake` (`side`, `down`, `up`)
- [ ] 6. `enemies/sea_serpent_head`, `_body`, `_tail` (`side`, `down`, `up`, curve; pivot al centro, circa un pezzo per casella); nuove classi in `art/sizes.toml` e `STYLE.md`
- [ ] 7. dopo l'approvazione: esportare `ui`, `runes_large` e i font; fumetto, logo
- [ ] 8. riordino finale: README, STYLE, CREDITS

**Prossimo passo:** il primo punto non spuntato. Esportare con `uv run pix build <categoria>`; `ui` e `runes_large` solo dopo l'approvazione.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene battle` (216x468), `battle_compact` (216x384), `battle_rune`, `battle_tower`. I file `_*.toml` sono le parti condivise; la mappa viene da `game/data/levels/fjord_01.json`.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- I simboli nuovi vanno in `hold` dentro `art/export.toml` finché QA non li approva. Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
