# Pandemonio

Duello 2D per PC, 1 contro 1, a round, con carte potere. Gioco originale fatto con Godot 4.5.1 (renderer Compatibility).

**Versione attuale: 0.1.0 · Fase 1 "Sensazione"** — stanza grigia: movimento, sparo, parata, scatto, impatto.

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
- `assets/fonts/` — Chakra Petch e Bungee (licenza SIL OFL, testi inclusi)
- `tools/release.sh <versione>` — imposta la versione, esporta Windows e Linux, crea gli zip
- Prova automatica con joystick simulati e registrazione video:
  `godot --path . --rendering-driver opengl3 --write-movie out.avi --fixed-fps 60 -- --autotest=<cartella>`
