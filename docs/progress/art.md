# Avanzamento: ART

**Fatto:** A1 e A2 (approvati, D-014).

**In corso:** A3 nel nuovo stile (D-018, approvato). Un gruppo completo alla volta: `uv run pix build <categoria>`, import di Godot, commit, avviso a DEV.
- [x] a) caselle
- [x] b) torri: gradi 1-3, attesa e attacco
- [x] c) nemici: `side`, `down`, `up`
- [x] d) vichinghi: volti di Eskil e Gunnar nel salto, verde spento per Helga
- [ ] e) colpi ed effetti: fuoco sull'acqua come chiazza unita
- [x] f) rune e bindrune (bindrune in `hold`: aspettano QA)
- [ ] g) schermata finta 216x384 sulla mappa vera
- [ ] h) interfaccia, fumetto, font, logo
- [ ] i) riordino finale (`legacy` e `old_style` già tolti)

**Prossimo passo:** il primo punto non spuntato. Esportare solo le categorie finite, mai `pix build` senza argomenti prima del punto i).

**Da sapere:**
- I gruppi non ancora spuntati in `game/assets/` sono nel vecchio stile. Nomi, animazioni e formato non cambiano.
- I disegni dei vichinghi seguono i nomi in `game/locale/strings.csv`.
- Regole per DEV in `art/STYLE.md`: griglia doppia del terreno, strati dei colpi, disposizione dello schermo.
- I simboli nuovi restano in `hold` dentro `art/export.toml` finché QA non li approva.
