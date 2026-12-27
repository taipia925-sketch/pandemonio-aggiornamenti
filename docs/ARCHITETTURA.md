# Architettura – telefoni come joystick e versione Android (1.9)

## Principio: il gioco non sa che esistono i telefoni

Un telefono collegato diventa un **joystick virtuale** dentro `Pads`, lo stesso livello dove vivono i joystick veri.
Gameplay, menu, lobby e carte leggono i comandi esattamente come per un joystick fisico, con la mappatura standard di Godot:
- **tasti:** A=0, B=1, X=2, Y=3, SELECT=4, START=6, croce 11–14;
- **assi:** levette 0–3, L=4 (parata), R=5 (sparo).

Nessuna regola di gioco è stata cambiata o duplicata.

```
 telefono (browser)          Galaxy / PC (Godot)
 ┌───────────────┐  HTTP   ┌──────────────────────────────┐
 │ controller.html│◄───────│ Phones (autoload)            │
 │  tocchi → stato│  WS     │  server HTTP :8080           │
 │  tasti+assi    │───────► │  server WebSocket :8081      │
 └───────────────┘  JSON   │  sessioni, codice, timeout   │
                           │        │ virt_set / virt_lost │
                           │        ▼                      │
                           │ Pads  (dev 0..n  = fisici,   │
                           │        dev 100..103 = telefoni)│
                           │        ▼                      │
                           │ main.gd / player.gd (immutati │
                           │  nella logica di gioco)       │
                           └──────────────────────────────┘
```

## File

| File | Ruolo |
|---|---|
| `scripts/phones.gd` | Autoload `Phones`: server HTTP + WebSocket, sessioni, codice, riconnessione, timeout, stato inviato ai telefoni. |
| `scripts/pads.gd` | Aggiunti i dispositivi virtuali (`virt_add`, `virt_set`, `virt_release`, `virt_lost`, `virt_remove`). I joystick fisici sono invariati. |
| `scripts/qr.gd` | Generatore di QR code (nessuna libreria esterna). |
| `scripts/hud.gd` | Riquadro "GIOCA COL TELEFONO" (QR, indirizzo, codice), nomi dei telefoni nella lobby, schermata "telefono scollegato". |
| `scripts/main.gd` | Nomi dei giocatori, ingresso automatico in lobby, PRONTO, opzioni Telefoni / nuovo codice, tasto Indietro di Android. |
| `web/controller.html` | L'intero controller web (HTML+CSS+JS in un solo file, nessuna dipendenza). |
| `web/manifest.webmanifest`, `web/icon192.bin`, `web/nosleep.bin` | Icona "aggiungi a schermata Home" e video muto che impedisce lo spegnimento dello schermo. |
| `android/` | Icone dell'app e chiave di firma. **La chiave e `firma.env` non vanno mai pubblicate.** |
| `export_presets.cfg` | Preset Windows, Linux e Android (`include_filter="web/*"` in tutti). |
| `tools/phones_test.py`, `tools/browser_test.js`, `tools/demo_video.js` | Prove automatiche (non incluse nel gioco esportato). |

## Rete

- **HTTP**
  - Porta 8080 (se è occupata: 8082, 8084… fino a 8098).
  - Serve solo `/`, `/manifest.webmanifest`, `/icon.png`, `/nosleep.mp4`, `/ping`. Tutto il resto risponde 404.
- **WebSocket**
  - Porta HTTP + 1.
  - Messaggi JSON piccoli, nessun servizio esterno, nessun account, nessuna connessione a Internet.
- **Indirizzo mostrato**
  - L'IPv4 privato della scheda Wi-Fi (`wlan`, `swlan` = hotspot Samsung, `ap`, `eth`, `en`).
  - Le interfacce mobili e VPN (`rmnet`, `tun`, `docker`, `veth`) sono escluse.
- **Su PC** il server è spento finché non lo si accende dalle Opzioni. **Su Android** è acceso di default.

### Protocollo (versione 1)

| Direzione | Messaggio | Significato |
|---|---|---|
| telefono → gioco | `hello {v, code, name, id}` | ingresso; `id` resta salvato nel telefono e serve a ritrovare il proprio posto |
| | `in {b, a[6], s}` | stato completo: bitmask tasti, 6 assi, numero di sequenza. Inviato a ogni cambiamento + ogni 100 ms mentre qualcosa è premuto + ogni 1 s a riposo |
| | `ready {v}`, `name`, `ping`, `bye` | |
| gioco → telefono | `welcome {slot,…}` | |
| | `err {why}` | `code` (codice sbagliato), `full` (4 telefoni), `version`, `wait` (troppi tentativi), `replaced` (lo stesso telefono si è ricollegato da un'altra scheda) |
| | `st {…}` ogni 0,5 s | schermata attuale, posto, colore, pronto, telefoni collegati |
| | `pong`, `rumble` | |

Si manda sempre lo **stato completo**, mai "premuto/rilasciato". Un messaggio perso non può quindi lasciare un tasto bloccato: il successivo corregge tutto.

## Affidabilità

| Situazione | Comportamento |
|---|---|
| Tasti premuti e nessun messaggio per 0,6 s | il gioco rilascia tutto (niente personaggi che corrono da soli) |
| Il telefono chiude la pagina / va in background / blocca lo schermo | la pagina rilascia tutto prima di sparire |
| Interruzione breve (< 1,5 s) | la partita non si ferma |
| Interruzione lunga | il gioco va in pausa "TELEFONO DI X SCOLLEGATO", e riprende appena il telefono torna, nello stesso posto |
| Nessun messaggio per 6 s | la connessione è considerata morta e chiusa; il telefono si ricollega da solo con attesa crescente |
| Stesso telefono aperto due volte | vince l'ultimo; il vecchio riceve "replaced" e smette di comandare |
| 5° telefono | rifiutato con messaggio chiaro; se un posto è di un telefono scollegato da tempo, viene riusato |
| Codice sbagliato | dopo 5 tentativi si aspettano 15 s |
| Server fermato e riavviato / app Android ripresa dal background | i telefoni si ricollegano da soli agli stessi posti |
| Sessione scollegata da 15 minuti | dimenticata |
| Timer | usano l'orologio reale (`Time.get_ticks_msec`), non il tempo di gioco: la pausa o il rallentatore non causano falsi scollegamenti |

## Android

- **Export**
  - Godot 4.5.1, renderer Compatibility (OpenGL ES 3), solo arm64-v8a.
  - minSdk 24, targetSdk 35.
  - Firma v2+v3 con chiave propria (`it.pandemonio.gioco`).
- **Permessi:** solo `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE` (rete locale), `VIBRATE` e `WAKE_LOCK`. Nessun permesso di posizione, file o fotocamera.
- **Schermo**
  - Orizzontale, immersivo (barre di sistema nascoste).
  - Disegno a 1080p ingrandito sullo schermo, così su TV 4K resta fluido.
  - In DeX la finestra si può ridimensionare e il gioco si adatta.
- **Comandi**
  - Il tasto/gesto Indietro fa da Esc: pausa o menu precedente, invece di chiudere il gioco.
  - Joystick Bluetooth/USB: stessa gestione della versione PC, con configurazione guidata dalla pausa per i modelli sconosciuti.
- **Separazione dalla versione PC**
  - Codice specifico per Android solo dietro `OS.has_feature("android")`: schermo intero, scala, Indietro, server acceso di default.
  - L'aggiornamento automatico resta solo per Windows. Su Android non fa nulla: gli APK nuovi si installano sopra.
