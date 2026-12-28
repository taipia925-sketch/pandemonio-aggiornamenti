# Pandemonio 6.2 — nuovo controller da telefono

Il telefono ora è diviso in due metà, come nel disegno:

| Metà sinistra | Metà destra |
|---|---|
| In basso la levetta **MOVIMENTO** (anello azzurro) | In basso la levetta **MIRA** (cerchio bianco e anello arancione) |
| Tutto il resto è la zona **PARATA** (scudo viola): tocca dove vuoi | Tutto il resto è la zona **SALTA** (frecce verdi): tocca dove vuoi |

- **Mirare e sparare con un pollice solo:** dentro il cerchio bianco della levetta MIRA miri senza sparare. Se la spingi fino all'anello arancione (SPARO) spari, nella direzione in cui stai mirando.
- Puoi tenere insieme le due levette e intanto toccare SALTA o PARATA con un altro dito.
- **Scatto:** un colpo di dito veloce nella zona PARATA fa lo scatto. Serve solo se hai la carta dello scatto: senza carta para.
- **Nei menu:** SALTA conferma e PARATA torna indietro. In lobby compaiono i tasti PERSONAGGIO e COLORE e il tasto PRONTO.
- Toccando una zona, questa si illumina. Quando la levetta MIRA arriva all'anello arancione, l'anello si illumina.
- La prima volta che apri la pagina con questa versione, la disposizione passa da sola a quella nuova.
- Nelle impostazioni (⚙) puoi scegliere "Zone mancini", con le levette invertite, o "Classica", la vecchia con i tasti.
- Le due levette si possono spostare e ingrandire da "Sposta e ridimensiona i pulsanti".

## Prove eseguite
- Pagina nel browser (Chromium che fa da Pixel 7 in orizzontale, tocchi a più dita): 10 controlli su 10.
- Pagina collegata al gioco vero, tutto dal telefono:
  - entrare in lobby (SALTA due volte);
  - il personaggio si muove (120 pixel in 1 secondo);
  - la levetta MIRA all'anello arancione spara;
  - SALTA fa saltare (velocità verso l'alto 703);
  - PARATA arriva al gioco come L2;
  - togliendo le dita non resta niente premuto.
- Non provato su un telefono vero: le prove le ha fatte un browser che fa da telefono.
