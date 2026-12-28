# Pandemonio 5.0 contro ROUNDS: critica completa

Basata sul tuo video di 3 minuti: Pandemonio da 0:00 a 1:47, ROUNDS da 1:48 alla fine. L'ho analizzato 4 fotogrammi al secondo nei combattimenti, con confronti fianco a fianco (vedi `critica_confronto.jpg`), e ho controllato nel codice le cause.

Cosa vale e cosa no:
- Quello che dico sul video l'ho visto. Le cause nel codice le ho verificate dove scrivo "nel codice".
- L'audio non l'ho valutato. Non posso ascoltarlo come lo senti tu, quindi non lo giudico.
- Nel video le CPU erano a **Facile** (si vede nel menu a 0:06). Una parte dei momenti morti viene da lì, ma non tutta.

---

## Il verdetto in una frase

ROUNDS non è migliore perché ha più cose. È migliore perché **in ogni istante si capisce tutto con un'occhiata**: dove sono io, dove è lui, dove va il colpo, chi ha preso danno, chi ha vinto. Pandemonio oggi ha più contenuti (60 carte, 60 arene, 5 mondi) ma si legge male. Un gioco che si legge male sembra lento, confuso e "meno bello" anche quando è ricco.

Quasi tutto quello che segue discende da questo.

---

## 1. Leggibilità della scena: il problema numero uno

**ROUNDS** (2:15 – 3:00)
- Lo sfondo è quasi un colore solo: blu-grigio scuro con una texture appena visibile.
- Le piattaforme sono forme piene, sature e chiare, senza dettagli interni.
- I personaggi sono macchie di colore pieno (arancio, blu) che spiccano su tutto.
- La profondità viene da **ombre lunghe proiettate** da una luce dietro la scena. Danno volume senza aggiungere rumore.
- Risultato: tre livelli che non si confondono mai (sfondo, terreno, giocatori).

**Pandemonio** (0:30 – 1:30)
- Lo sfondo dipinto ha lo stesso dettaglio, la stessa luminosità e gli stessi colori delle piattaforme. Nella Fonderia è arancio su arancio: le cascate di lava, i bordi incandescenti delle piattaforme e le fiamme dello sfondo sono la stessa cosa per l'occhio.
- Catene, cascate, ingranaggi e stendardi nello sfondo sembrano oggetti su cui salire. Non lo sono, e l'occhio perde tempo a capirlo.
- Nella Stazione (1:09 – 1:30) le passerelle sono grigie su un pianeta azzurro molto dettagliato. Si leggono meglio, ma la stazione spaziale a sinistra è grande quanto un'arena ed è solo decorazione.
- I personaggi sono piccoli, dipinti, con colori tenui. **Nel tuo video P1 è la patata e la CPU è il raviolo: sono tutti e due beige-giallo.** Si distinguono solo dal contorno sottile azzurro o verde. Da lontano, in movimento, sono quasi uguali.

**Cosa fare** (priorità massima)
- Durante il combattimento lo sfondo dipinto va **spinto molto indietro**: più scuro (circa 35–45% della luminosità), meno saturo, leggermente sfocato, con colori che fanno contrasto con quelli del terreno. Il dipinto resta (sono i tuoi mondi), ma diventa scenografia, non rumore.
- Il terreno di gioco deve avere una **sagoma netta**: bordo superiore chiaro e continuo, corpo pieno, meno dettagli interni. Un colore per mondo che contrasta con il suo sfondo.
- Togliere dal piano intermedio gli oggetti che sembrano piattaforme (catene verticali, cascate davanti, stendardi), oppure scurirli come lo sfondo.
- Ombre proiettate dalle piattaforme verso il fondo, come tecnica: danno profondità senza disegni in più. L'effetto lo faremmo nostro (direzione, colore e forma per mondo), senza copiare l'aspetto di ROUNDS.
- **Personaggi:** il colore del giocatore deve diventare dominante.
  - Contorno spesso 3–4 px nel colore del giocatore, sempre visibile.
  - Una leggera tinta del corpo verso quel colore.
  - In lobby, se due giocatori scelgono cibi di colore simile, si cambia automaticamente la tinta.
- I personaggi andrebbero ingranditi del 15–20%, insieme alla capsula di collisione, per non barare sui colpi.

---

## 2. I colpi: si vedono a malapena

**ROUNDS:** ogni colpo è una cometa luminosa con una scia lunga e affusolata, di 60–80 px a 1280 di larghezza. Si vede da qualsiasi punto dello schermo, si capisce da dove arriva e dove va, e il colore dice che effetti ha (a 2:21 e 2:39 i colpi verdi del veleno).

**Pandemonio:** nel video i colpi sono puntini bianchi o azzurri di 3–4 px, senza scia percepibile. Ci sono fotogrammi (0:55 – 0:57) in cui uno spara e io, guardando fermo immagine per fermo immagine, non trovo il colpo.

**Nel codice** (`scripts/bullets.gd`): la scia ha opacità 0,16 ed è commentata "appena accennata: corta, sottile e trasparente". Era stata alleggerita nella versione 2.2, quando la scia era troppo invadente. Si è esagerato nell'altro senso.

**Cosa fare**
- Proiettile più grande e luminoso, con il nucleo bianco e l'alone nel colore del giocatore.
- Scia a cometa lunga e affusolata, opaca vicino al colpo e che svanisce dietro. Lunghezza proporzionale alla velocità, così i colpi veloci sembrano veloci.
- Il colore della scia segue l'effetto (veleno verde, gelo azzurro, esplosivo arancio). C'è già nel codice, ma oggi non si vede perché la scia è quasi trasparente.
- Lampo alla bocca dell'arma a ogni colpo, con un piccolo rinculo visibile del braccio.

---

## 3. Colpire e morire: poco impatto

**ROUNDS:**
- **Colpo a segno:** schizzi di particelle del colore del colpo, il personaggio lampeggia e la sua barra vita (minuscola, sopra la testa) cala di botto.
- **Colpo forte:** lo schermo ha un breve sdoppiamento dei colori (a 2:38 le piattaforme hanno i bordi rossi e blu separati) e trema un attimo.
- **Uccisione** (2:40 – 2:42):
  - il personaggio esplode in pezzi;
  - lo schermo si oscura;
  - compare al centro il cerchio del punteggio che si riempie;
  - la scritta grande dice chi vince il punto.

  Dura poco più di un secondo ed è chiarissima.

**Pandemonio:**
- I colpi a segno si vedono poco (vedi punto 2).
- Alla morte compare una scritta "CPU 2 VINCE IL DUELLO" sopra il gioco. La scena però continua uguale sotto e la morte in sé non ha un momento suo.
- A 0:57 c'è un'esplosione con anello bianco grande e leggibile: è il nostro momento migliore del video. Ma è un caso isolato.

**Cosa fare**
- Colpo a segno: schizzo di particelle nel colore del colpo, lampo bianco del personaggio per 2 fotogrammi, numerino del danno facoltativo (c'è già nelle opzioni).
- Colpo mortale:
  - mezzo secondo di rallentatore;
  - piccolo avvicinamento della telecamera su chi muore;
  - il personaggio si rompe in pezzi del suo colore;
  - poi la schermata del punto.
- Scossa dello schermo graduata sul danno, ma leggera: con 4 giocatori non deve diventare un terremoto continuo.

---

## 4. Punteggio e passaggio da un round all'altro

**ROUNDS:**
- Il punteggio è fatto di cerchi: mezzo cerchio pieno per un duello vinto, cerchio intero per un round vinto. Si capisce in un istante senza leggere numeri.
- Tra un duello e l'altro **la mappa si smonta e la nuova si monta**: i blocchi entrano volando (all'inizio di 2:15 si vede l'arena che si compone). Il passaggio fa parte dello spettacolo e dà mezzo secondo per riposizionarsi con lo sguardo.

**Pandemonio:**
- In alto ci sono numeri e rombi piccoli ("ROUND 1, duello 2, A 5").
- Tra un'arena e l'altra c'è uno stacco netto o una dissolvenza, senza tempo per orientarsi.

**Cosa fare**
- Schermata del punto al centro con forme grandi e semplici (rombi o cerchi nel colore del giocatore che si riempiono), una riga di testo e niente altro.
- Entrata animata dell'arena: i blocchi arrivano da fuori schermo e si incastrano in mezzo secondo, mentre i giocatori compaiono sui loro punti. Uscita al contrario.

---

## 5. Interfaccia in partita: troppa e doppia

**ROUNDS:** durante il combattimento non c'è quasi nulla.
- La barra vita è minuscola sopra la testa.
- In alto a sinistra ci sono 5 puntini per i round.
- In alto a destra ci sono quadratini con le iniziali delle carte prese.

**Pandemonio:**
- In alto ci sono due grandi pannelli con ritratto, barra vita, rombi del punteggio e icone delle carte, più un riquadro centrale col round.
- Sopra ogni personaggio ci sono un'altra barra vita, lo scudo della parata e i colpi.
- **La vita è mostrata due volte.** Con 4 giocatori i pannelli in alto occupano una striscia di schermo dove si combatte.

**Cosa fare**
- In partita, i pannelli in alto vanno rimpiccioliti a una riga sottile per giocatore (colore, punti, carte come piccole icone) e spostati negli angoli.
- La vita resta solo sopra il personaggio.
- I dettagli completi (carte con nome) si vedono in pausa e nella scelta delle carte.
- **Il cursore del mouse si vede in partita** (a 0:40 e 1:15 è sopra il pannello di P1). Nel codice non viene mai nascosto. Va nascosto quando si gioca col joystick e mostrato solo se si muove il mouse.

---

## 6. Mira

**ROUNDS:** nel video si gioca col mouse e c'è un mirino. Il braccio del personaggio ruota verso la mira e l'arma è ben visibile: si sa sempre dove punta ognuno, anche l'avversario.

**Pandemonio:** l'arma è piccola, quasi dello stesso colore del personaggio. Col joystick non c'è nessun segno di dove si sta mirando. L'avversario non può leggere la mia mira, e quindi non può anticiparla e schivare: si perde metà del gioco mentale dei duelli.

**Cosa fare**
- Arma più grande e contrastata, braccio visibile che ruota.
- Col joystick, un piccolo mirino nel colore del giocatore a distanza fissa davanti all'arma, quando la levetta di mira è inclinata. Col mouse, il mirino dove sta il mouse.

---

## 7. Ritmo e distanza dei combattimenti

**ROUNDS:** i due giocatori stanno quasi sempre a pochi passi, saltano sulle punte delle forme e si sparano a distanza media o corta (2:36 – 2:42). Si salta tanto, ci si arrampica sui muri e il round si chiude in pochi secondi di azione continua.

**Pandemonio** (0:30 – 0:57, 1:09 – 1:30):
- Lunghi tratti in cui i personaggi sono lontani, su piani diversi, e sparano poco. Nella Stazione la CPU resta ferma sulla piattaforma in alto a sinistra per più di 4 secondi (1:15 – 1:20).
- Parte è la difficoltà Facile. Parte sono le arene: tante piattaforme sottili e distanti, molti posti dove aspettare al sicuro.

**Cosa fare**
- Arene più compatte, con meno nascondigli e più forme "da contendere" al centro.
- Superfici inclinate, non solo rettangoli. In ROUNDS molte forme sono a rombo o a freccia: ci si scivola sopra, i colpi rimbalzano in modi interessanti e ci si appoggia sulle punte.
- CPU anche a Facile più attive nel muoversi e avvicinarsi. Facile deve voler dire che mirano peggio, non che stanno ferme.
- Misurerò con le prove automatiche il tempo medio in cui i giocatori stanno fermi e la distanza media tra loro, mappa per mappa, e correggerò quelle sopra soglia.

---

## 8. Le arene

**ROUNDS:** ogni arena ha una sagoma unica e riconoscibile (rombi, barche, labirinto), poche forme grandi, spesso simmetrica, piena e "pesante" alla vista.

**Pandemonio:** le arene 5.0 sono corrette come percorsi (lo strumento lo verifica), ma **a colpo d'occhio si somigliano**: passerelle orizzontali sottili a più piani. Viste in miniatura (le foto che ti ho mandato) è difficile dire quale sia quale.

**Cosa fare**
- Ogni arena deve avere un'idea di forma visibile da lontano: un grande blocco centrale, una V, una scala, due torri, un anello.
- Meno passerelle sottili, più masse piene.
- Pezzi inclinati.
- Blocchi che reagiscono ai colpi, cioè si spostano e si rompono di più.

---

## 9. La scelta delle carte

**ROUNDS** (2:00 – 2:12, 2:45):
- Dietro le carte c'è il personaggio di chi sceglie, enorme, con la sua faccia buffa: sai subito di chi è il turno.
- Le carte sono a ventaglio, coperte, e si girano quando le punti.
- Si sceglie mirando, con lo stesso gesto del gioco.
- Per ogni carta: nome grande, disegno, effetti in due righe colorati (verde se migliora, rosso se peggiora).

**Pandemonio** (0:09 – 0:18, 1:00 – 1:06):
- Fila piatta di 5 carte su sfondo scuro, con un riquadro che si illumina. È ordinato e leggibile, ma statico.
- Di chi è il turno lo dice solo la scritta piccola "TOCCA A P1".
- Le carte a tema cibo (polpette, spaghetto) sono la cosa che non ti piaceva: la domanda che ti avevo fatto è ancora aperta.

**Cosa fare**
- Personaggio grande di chi sceglie, sullo sfondo nel suo colore.
- Carte a ventaglio con animazione di entrata, carta puntata che si alza e si ingrandisce, carta presa che vola verso il personaggio.
- Testi degli effetti più corti: due righe al massimo, numeri grandi.

---

## 10. Menu e varie

- I menu di Pandemonio sono più ricchi di quelli di ROUNDS e funzionano.
- Il menu di pausa ha 12 voci in un elenco lungo: le opzioni andrebbero raggruppate in una sottopagina.
- Il ritratto dei personaggi nel menu principale (il wurstel e l'oliva) è carino: è il tipo di "personalità" che ROUNDS mette nella scelta carte, e noi potremmo metterla lì.

---

## 11. Già fatto: barra di avanzamento dell'aggiornamento

Mentre scarica, in basso compare una barra verde con percentuale, MB scaricati sul totale e il tempo che manca (per esempio "24% · 7,0 / 28,6 MB · mancano circa 7 s"). Provata nel gioco con un server di prova lento. Arriverà con il prossimo aggiornamento.

---

## 12. Telefono come controller (secondo piano, idea)

Con due pollici non si possono fare quattro cose (muovere, saltare, mirare, sparare, più la parata). La soluzione usata nei giochi da telefono è **unire mira e sparo**:

- **Pollice sinistro:**
  - levetta di movimento;
  - spinta verso l'alto = salto; seconda spinta in aria = doppio salto.
- **Pollice destro:**
  - trascinare = mirare e sparare insieme (si spara finché si tiene premuto, nella direzione del trascinamento);
  - tocco rapido senza trascinare = parata;
  - un pulsante grande a parte per la ricarica non serve, è automatica.
- Mira un po' aiutata: il colpo si piega leggermente verso l'avversario più vicino alla direzione del trascinamento, solo per il telefono.

Da progettare e provare dopo il lavoro sul gioco.

---

## Piano proposto, in ordine di impatto

1. **Leggibilità:**
   - sfondo spinto indietro;
   - terreno con sagome nette;
   - personaggi più grandi, con il colore del giocatore dominante;
   - cursore nascosto;
   - interfaccia ridotta.
2. **Colpi e impatti:**
   - colpi a cometa;
   - lampo alla bocca;
   - schizzi;
   - morte con rallentatore ed esplosione in pezzi;
   - schermata del punto con forme grandi.
3. **Mira visibile:** braccio e arma, mirino col joystick.
4. **Arene:**
   - sagome uniche;
   - pezzi inclinati (richiede di aggiungere le collisioni inclinate, che oggi non ci sono);
   - arene più compatte;
   - controllo automatico di distanza e tempi morti.
5. **Entrata e uscita animata delle arene.**
6. **Scelta carte** con personaggio grande e ventaglio.
7. **CPU:** a Facile più movimento.
8. Telefono come controller.

Ogni punto con prove nel motore, foto prima e dopo, video, come sempre.
