# Avanzamento: ART

**Fatto:** A1 e A2 (approvati, D-014).

**In corso:** nuovo stile essenziale chiesto dall'utente. A3 è in pausa.
- [ ] tavolozza ridotta, `art/STYLE.md`, regole nuove in `pix check`
- [ ] sola schermata finta rifatta, con confronto prima/dopo
- [ ] dopo l'approvazione di GM: rifare tutti gli asset e riesportarli

**Prossimo passo:** `cd art && uv run pix compare battle`, poi guardare `art/build/compare_battle.png`.

**Da sapere:**
- In `game/assets/` ci sono ancora gli asset del vecchio stile: funzionano, ma verranno sostituiti.
- I disegni dei vichinghi seguono i nomi in `game/locale/strings.csv`.
- Regole per DEV in `art/STYLE.md`: griglia doppia del terreno, strati dei colpi, disposizione dello schermo.
- I simboli nuovi restano in `hold` dentro `art/export.toml` finché QA non li approva.
