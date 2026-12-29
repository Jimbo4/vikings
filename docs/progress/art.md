# Avanzamento: ART

**Fatto:** A1 e A2 (approvati, D-014).

**In corso:** nuovo stile essenziale chiesto dall'utente. A3 è in pausa.
- [x] tavolozza ridotta, `art/STYLE.md`, regole nuove in `pix check`
- [x] sola schermata finta rifatta, con confronto prima/dopo
- [ ] dopo l'approvazione di GM: rifare tutti gli asset e riesportarli

**Prossimo passo:** aspettare GM sulla schermata (`cd art && uv run pix compare battle`, poi `art/build/compare_battle.png`). Dopo il via libera, partire dall'elenco `old_style` in `art/export.toml`.

**Da sapere:**
- In `game/assets/` ci sono ancora gli asset del vecchio stile: funzionano, ma verranno sostituiti. **Non lanciare `pix build` prima dell'approvazione:** i sorgenti sono già nuovi, `--verify` segnala differenze ed è normale.
- Da completare dopo l'approvazione: torri (gradi 2 e 3, attacco), nemici (viste su e lato; il barchino ha solo il lato, corvo e nave scudata solo `down`). Il terreno `scree` non esiste più: `cliff` usa la griglia doppia.
- I disegni dei vichinghi seguono i nomi in `game/locale/strings.csv`.
- Regole per DEV in `art/STYLE.md`: griglia doppia del terreno, strati dei colpi, disposizione dello schermo.
- I simboli nuovi restano in `hold` dentro `art/export.toml` finché QA non li approva.
