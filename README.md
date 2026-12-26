# Pandemonio

Duello 2D per PC, da 2 a 4 giocatori sullo stesso schermo, a round, con carte potere. Gioco originale fatto con Godot 4.5.1 (renderer Compatibility).

**Versione attuale: 1.0.0** — gioco completo:
- 66 carte (26 comuni, 22 rare, 13 epiche, 5 leggendarie) e 12 combo segrete
- 70 mappe interattive in 5 mondi (Fonderia, Ghiacciaio, Giungla, Stazione, Città sommersa), ognuno con la sua fine del mondo dopo 35 secondi
- Duello locale fino a 4, contro la CPU (Facile, Normale, Difficile), allenamento con bersagli e tutte le carte da provare
- Titolo, menu, scelta personaggi, impostazioni della partita, scelta delle carte, riepilogo con statistiche e rivincita
- Musica a strati per ogni mondo, volumi separati per musica ed effetti

## Giocare
Scarica lo zip più recente dalla cartella [`versioni/`](versioni), estrai e avvia `Pandemonio.exe`.
Il gioco si aggiorna da solo: all'avvio legge [`aggiornamento.json`](aggiornamento.json), scarica lo zip della versione
nuova e la installa quando sei nella scelta giocatori. Funziona solo se il repository è **pubblico**
(il gioco installato non ha password per leggere un repository privato).

Per pubblicare una versione: `tools/release.sh <versione>`, copia lo zip Windows in `versioni/`,
aggiorna `aggiornamento.json` e fai il push su `main`.

## Comandi
| Azione | Joystick | Tastiera e mouse |
|---|---|---|
| Muovi | levetta sinistra | A / D |
| Mira 360° | levetta destra | mouse |
| Salto / doppio salto | A o LB | Spazio |
| Spara | RT | clic sinistro |
| Parata | LT | clic destro |
| Scatto | B | Shift |
| Ricarica | X | R |
| Pausa | Start | Esc |

Qualsiasi joystick: quelli riconosciuti da SDL funzionano subito, gli altri si configurano con una procedura guidata
(che si può rifare dalla pausa per qualunque joystick). F11 = schermo intero.

## Sviluppo
- `scripts/` — codice (main, player, bullets, fx, pads, hud, updater…)
- `assets/sfx/` — suoni originali generati da `tools/make_sfx.py`
- `assets/music/` — musica originale generata da `tools/make_music.py` (3 strati per brano)
- `assets/fonts/` — Chakra Petch e Bungee (licenza SIL OFL, testi inclusi)
- `tools/release.sh <versione>` — imposta la versione, esporta Windows e Linux, crea gli zip
- Prova automatica con joystick simulati e registrazione video:
  `godot --path . --rendering-driver opengl3 --write-movie out.avi --fixed-fps 30 -- --video=<cartella>`
- Percorso completo senza video: `godot --headless --fixed-fps 60 -- --autotest=<cartella>`
- Tutte le 70 mappe con 4 CPU e carte a caso: `godot --headless --fixed-fps 60 -- --torture=<cartella>`
