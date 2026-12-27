# Pandemonio 3.0 — fisica pulita, arene nuove, carte più semplici

## 1. Fisica, collisioni, fluidità (la priorità)
- **Colpi che passavano i muri:** quando si sparava attaccati a un muro, la bocca dell'arma finiva dentro il muro e il colpo partiva già dall'altra parte (3 colpi su 8 passavano). Ora il colpo viene controllato dal centro del personaggio fino alla bocca: 0 su 8, anche con muri sottili.
- **Colpi controllati come un pallino vero**, non come una linea sottile: niente più colpi che "sfiorano" gli spigoli e passano.
- **Ripiani sottili:** prima i personaggi ci stavano sopra ma i colpi li attraversavano (sembrava casuale). Ora sono pieni per tutti: quello che si vede pieno, è pieno.
- **Scatti e rallentamenti:** a ogni colpo il gioco si fermava per qualche centesimo di secondo (e i tasti premuti in quel momento andavano persi); anche ogni parata e ogni morte rallentavano tutto. Tolti: il gioco non si blocca più. Resta solo un breve rallentatore sull'ultima uccisione del round.
- **Ritardo dei comandi:** i tasti vengono letti nello stesso passo in cui il personaggio si muove, senza attese.
- Misurato con 4 CPU che combattono: ogni passo di gioco costa in media 1,1 ms, il più lento 3,4 ms (il limite per non scattare è 16,7 ms).

## 2. Arene nuove: 10, progettate da zero (2 per mondo)
Ogni arena è simmetrica, ha 4 punti di partenza e un'idea di gioco precisa:
- **Forno** — *Pizza al Taglio* (aperta, barile esplosivo sul tavolo centrale) · *Batticarne* (corridoio stretto con due presse che battono a tempo)
- **Frigo** — *Ripiani* (verticale, ponti di ghiaccio che crollano se ci si ferma) · *Freezer* (pavimento che crolla sul vuoto, stalattiti, trampolini)
- **Orto** — *Orto Pensile* (isole sospese, piattaforme che si muovono, trampolini verso la cima) · *Fagiolo Magico* (gambo centrale e foglie a scala)
- **Tavola** — *Tavola Imbandita* (sopra e sotto il tavolo, portali, barile) · *Torta Nuziale* (piani a scala, candeline che sputano fiamme a tempo)
- **Lavello** — *Lavandino* (vasca, colonna di bolle che solleva) · *Scolapiatti* (piatti in piedi come ripari, lo scarico è un portale che riporta in alto)

Elementi, ognuno con una funzione chiara e un avviso prima di scattare: barili esplosivi (ricompaiono dopo 9 s), presse, fiamme, stalattiti, piattaforme mobili, ponti che crollano, trampolini, bolle, portali.

**Portali sicuri:** ogni bocca ha una direzione d'uscita (indicata da una freccia), si esce sempre fuori dalla bocca e mai dentro un altro portale; lo scarico dello Scolapiatti è a senso unico. Se qualcuno passa 3 volte in 2,5 secondi, i portali lo ignorano per 2 secondi: nessun giro infinito.

Stile sempre piatto: colori pieni, forme piene.

## 3. Carte: 60 invece di 69
Tolte le doppie e le macchinose (Grana Stagionato, Risotto Risorto, Tostapane Torretta, Pioggia di Polpette, Cavolo Puzzolente, Brodino, Polpetta Furba, Rimbalzo Pazzo, Forchettine). Restano carte semplici come nel genere: cambiano numeri chiari (danno, cadenza, vita, salto) o aggiungono un effetto che si capisce in una riga. Le combinazioni segrete restano tutte e 12.

## Prove fatte
- Fisica: muro spesso 0/8 colpi passati, muro sottile 0/8, colpo velocissimo fermato, ripiano sottile ferma i colpi, 6/6 cadute velocissime atterrano.
- Portali: 24 ingressi da 4 direzioni su tutte le bocche, nessun giro; i colpi escono dalla bocca giusta nella direzione giusta.
- Duelli fra CPU su tutte le 10 arene (30 + 8 sul Fagiolo): nessuno stallo, durata mediana 6 s (Fagiolo Magico, la più verticale, circa 20 s).
- Prove meccaniche (carte e combinazioni) e prova lunga con 4 CPU su tutte le arene.

Non provato su telefono vero né con joystick fisici: le prove sono fatte sul computer con controlli simulati.
