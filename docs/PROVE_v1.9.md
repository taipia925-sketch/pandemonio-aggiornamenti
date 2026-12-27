# Pandemonio 1.9 – cosa è stato provato e cosa va verificato

Tutte le prove sono state eseguite in un ambiente Linux senza telefoni veri, senza TV e senza emulatore Android (la macchina non permette la virtualizzazione).
Ecco cosa è stato davvero provato e cosa invece può essere confermato solo con i dispositivi reali.

## ✅ Provato davvero

### Versione PC (che non doveva cambiare)

| Prova | Esito |
|---|---|
| Controllo di tutti gli script | nessun errore |
| Meccaniche (movimento, salti, parata, colpi) – `--mech` | OK |
| Joystick di ogni tipo, configurazione guidata – `--pads` | OK |
| Raggi e proiettili speciali – `--beam` | OK |
| Partita completa automatica fino alla vittoria e rivincita | OK, 0 errori |
| Server telefoni spento di default su PC | sì |
| Esportazione Windows e Linux | OK; il gioco esportato serve la pagina del controller (provato con l'eseguibile Linux) |

### Telefoni ↔ gioco (protocollo reale, client WebSocket) – 41/41

- pagina, icona e manifest serviti correttamente; indirizzi sconosciuti rifiutati
- codice sbagliato rifiutato; versione diversa rifiutata; connessione muta chiusa
- dal titolo alla lobby usando solo il telefono
- 4 telefoni entrano in ordine, ognuno col suo nome nei posti P1–P4
- il 5° telefono riceve "partita piena"
- stesso telefono collegato due volte: il vecchio viene sostituito
- 4 telefoni premono insieme: ogni comando arriva al personaggio giusto
- un tocco = un salto solo (niente doppi comandi)
- ritardo misurato sulla macchina di prova: circa 30 ms
- tasto "bloccato" (telefono che smette di mandare dati) rilasciato dopo 0,6 s
- un telefono esce dalla lobby e rientra nello stesso posto
- tutti PRONTO → si passa alle impostazioni; START → la partita parte; scelta delle carte
- interruzione di mezzo secondo: la partita non si ferma
- interruzione lunga in partita: pausa "telefono scollegato", poi riprende quando torna
- movimento in partita
- server fermato e riavviato: tutti e 4 i telefoni si ricollegano negli stessi posti
- uscita pulita

### Joystick fisico + telefoni insieme – 5/5

- il telefono porta in lobby, il joystick fisico entra con A, un altro telefono prende il posto successivo
- joystick e due telefoni muovono ognuno il proprio personaggio nello stesso momento, senza conflitti
- START sul joystick fisico funziona come prima

### Pagina del controller in un browser vero (Chromium), con emulazione di Galaxy S24, iPhone 15 Pro e Pixel 7 – 23/23

- il QR apre la pagina col codice già scritto
- due dita contemporanee (levetta + A); dita sollevate = tutto rilasciato subito
- dito che scivola da A a B; R tiene premuto lo sparo
- disposizione Semplice; pulsanti spostati e ingranditi, salvati dopo il ricaricamento
- telefono in verticale → "gira il telefono"; in orizzontale → controller
- server spento → "Ricollegamento…"; server riacceso → ricollegamento automatico
- codice sbagliato → messaggio chiaro
- nessun errore JavaScript su nessuno dei 4 modelli

### Altro

- **QR sullo schermo del gioco:** decodificato con OpenCV dallo screenshot → `http://192.168.1.42:8080/?c=4821`, corretto.
- **Video dimostrativo:** due telefoni emulati giocano una partita vera dalla lobby alle carte e ai round.
- **APK**
  - firma valida (v2 + v3);
  - pacchetto `it.pandemonio.gioco` 1.9.0;
  - arm64-v8a, minSdk 24 / target 35;
  - permessi solo di rete locale, vibrazione e schermo acceso;
  - orizzontale;
  - pagina del controller inclusa.

## ⚠️ Da verificare con i dispositivi veri

L'APK è stato costruito e controllato, ma **non è stato avviato su un telefono vero**.

| Cosa | Perché non si poteva provare qui | Come verificarlo (2 minuti) |
|---|---|---|
| Avvio dell'APK sul Galaxy S26 Ultra, fluidità | nessun dispositivo/emulatore ARM | installa e apri: deve comparire il titolo con il QR |
| Samsung DeX su TV/monitor (finestra, tutto schermo, 16:9) | serve DeX reale | avvia in DeX, massimizza la finestra |
| Android che accetta connessioni in arrivo mentre è in DeX | serve la rete reale | apri l'indirizzo del QR da un altro telefono |
| Hotspot Samsung (`swlan0`) come rete | serve il telefono | accendi l'hotspot: l'indirizzo sul TV deve cambiare in 192.168.x.x |
| Safari su iPhone vero (WebKit reale, non emulato) | Chromium emula lo schermo, non il motore di Safari | apri la pagina dall'iPhone e gioca un round |
| Router con "isolamento client" / reti ospiti | dipende dal router | se la pagina non si apre, usa l'hotspot |
| Joystick Bluetooth sul Galaxy | serve l'hardware | collega il joystick, premi A in lobby; se i tasti sono strani usa "Configura joystick" dalla pausa |
| Firewall di Windows con i telefoni attivi su PC | serve Windows | la prima volta consenti "reti private" |

Se qualcosa di questo elenco non va, dimmi cosa vedi (meglio con una foto dello schermo) e lo sistemo.
