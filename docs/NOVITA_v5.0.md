# Pandemonio 5.0 — 60 arene per 4 giocatori e indicatori di combattimento

## 60 nuove arene

Le 10 arene di prima sono state sostituite da **60 arene nuove**, 12 per ognuno dei cinque mondi.

Lo stile è quello dei platform fighter essenziali:

- blocchi rettangolari, passerelle sottili, dislivelli, muri e ripari;
- spazi aperti alternati a zone coperte;
- alcune arene simmetriche, altre volutamente asimmetriche con vantaggi bilanciati.

Fondali e materiali restano quelli dipinti dei mondi. Il cibo resta solo nei personaggi.

**Pensate per 4 giocatori**

- 4 punti di partenza in ogni arena, a almeno 4 caselle l'uno dall'altro e su piani diversi.
- 1 e 2 sono sempre su lati opposti, per l'uno contro uno.
- L'arena ha la stessa misura di prima (28 × 15 caselle) e la fisica non è cambiata.

**Come sono state progettate e controllate**

- Ogni arena è disegnata a griglia in `tools/mappe.py` e tradotta nel formato del gioco da `tools/griglia.py`.
- Lo strumento simula i salti veri del gioco: corsa 300, salto 770, doppio salto 680, gravità 2000. Simula anche le cadute, le sterzate a metà salto, le piattaforme mobili, le colonne di bolle e i portali.
- Una superficie è valida solo se da ogni punto di partenza si può arrivare a ogni superficie e tornare indietro.
- Controlla anche lo spazio sopra ogni ripiano: almeno 2,6 caselle, così non si resta schiacciati sotto un soffitto.
- Le 60 arene superano tutti i controlli: 0 problemi.

**Portali**

Ce ne sono in 6 arene, e solo dove servono.

- Sono tutti a senso unico. L'entrata risucchia (vortice e frecce verso il centro), l'uscita spinge fuori (anelli e freccia grande nella direzione d'uscita).
- Ogni coppia ha un colore suo.
- Controlli fatti su ogni portale:
  - le bocche sono libere dal terreno e distanti almeno 3 caselle;
  - non ci sono uscite verso il basso;
  - lo spazio davanti all'uscita è libero;
  - a 380, 520 e 650 px/s chi esce atterra su una superficie, non rientra in un altro portale e non cade nel vuoto.
- Nel gioco vero, per ogni bocca e 4 direzioni di ingresso, il giocatore passa una sola volta, atterra e non cade fuori.

**Scelta dell'arena**

Nel menu "La partita" si sceglie il mondo, poi l'arena: una delle 12, oppure tutte a rotazione. La descrizione dell'arena scelta compare sotto il riquadro.

## Indicatori di parata, colpi e ricarica

Sono disegnati sopra ogni personaggio, nel colore del giocatore. Leggono lo stato vero del gioco e non cambiano nessun tempo.

**Colpi**

- Un proiettile per ogni colpo reale del caricatore, su una fila (due file oltre gli 8 colpi).
- Pieno è chiaro con la punta del colore del giocatore. Sparato è una sagoma scura.
- Il colpo appena sparato fa un lampo bianco.
- A caricatore vuoto i proiettili lampeggiano di rosso finché non parte la ricarica.

**Ricarica**

- I proiettili si riempiono in arancio uno dopo l'altro, al ritmo del tempo vero della ricarica. Questo vale anche per le carte che la allungano o la accorciano.
- A ricarica finita c'è un lampo bianco attorno alla fila.
- Anche le ricariche istantanee, come lo scatto con l'Espresso, fanno il lampo.

**Parata**

- Accanto alla barra della vita c'è uno scudo: bianco con il cuore del colore del giocatore quando la parata è pronta, scuro mentre ricarica, e si riempie in senso orario come un orologio.
- Attorno al personaggio c'è un anello tratteggiato bianco finché la parata è pronta.
- Quando la parata viene usata l'anello si spezza (e compare lo scudo di parata di sempre).
- Quando torna pronta lo scudo fa un salto e parte un'onda attorno al personaggio.

La barra della vita è un po' più spessa e i colpi sono più grandi di prima, per leggerli anche con 4 giocatori in mezzo alle esplosioni.

## Le 60 arene

### La Fonderia

1. **Crogiolo** — il classico: pavimento largo, un blocco al centro come riparo, passerelle ai lati e una in alto *(simmetrica)*
2. **Le Presse** — corridoio lungo: due presse battono dove ci si incrocia, sporgenze laterali e un muro che si rompe al centro *(simmetrica)*
3. **Ponte Mobile** — asimmetrica: banchina bassa a sinistra, altopiano a destra; in mezzo la lava e una piattaforma che fa la spola
4. **La Cappa** — sotto la cappa: un tetto basso con un'apertura al centro, due colonne come ripari, chi sale sul tetto domina *(simmetrica)*
5. **Gradinata** — asimmetrica: si sale a gradoni verso il balcone di destra, che ha una grotta sotto; a sinistra le passerelle compensano
6. **Torri** — due torri sospese con il cappello: sotto si passa, sopra si spara; al centro la lava con un'isoletta *(simmetrica)*
7. **Colata** — niente pavimento: tre isole di ferro sulla lava, i getti di fiamma sulle isole basse, il ponte alto in mezzo *(simmetrica)*
8. **Bunker** — pavimento piatto con muretti bassi e un muro centrale: si avanza di riparo in riparo *(simmetrica)*
9. **Catene** — asimmetrica e sparsa: tante passerelle piccole a quote diverse sopra la lava, un carrello corre in basso
10. **Altoforno** — una fornace al centro con la stanza dentro: si entra dal basso, si combatte anche sul tetto *(simmetrica)*
11. **Binari** — due piani lunghi uno sopra l'altro, collegati solo al centro; ripari che si rompono su entrambi *(simmetrica)*
12. **Crollo** — asimmetrica: un ponte lungo che crolla sotto i piedi tra la scarpata alta e la banchina bassa

### Il Ghiacciaio

1. **Crepaccio** — due banchi di ghiaccio divisi da un crepaccio con un ponte che crolla; stalattiti sotto le sporgenze alte *(simmetrica)*
2. **Iceberg** — una piramide di ghiaccio al centro da conquistare; trampolini ai piedi e mensole ai lati *(simmetrica)*
3. **Grotta** — dentro la grotta: soffitto chiuso con un'apertura al centro, stalattiti che cadono sulle mensole *(simmetrica)*
4. **Lastre** — asimmetrica: lastre di ghiaccio sospese in diagonale tra due banchi, un ponte fragile in basso
5. **Seracchi** — un campo di pilastri di ghiaccio di altezze diverse: ripari stretti, salti corti, una lastra in cima *(simmetrica)*
6. **Valanga** — asimmetrica: un pendio a gradoni dall'alto a sinistra al basso a destra; i trampolini riportano su
7. **Ponte di Neve** — un ponte lunghissimo in alto con un riparo al centro, sotto il pavimento con i trampolini *(simmetrica)*
8. **Anfiteatro** — una conca a gradoni: chi sta in basso è al centro di tutto, chi sta sui bordi è scoperto dall'alto *(simmetrica)*
9. **Spaccatura** — un muro di ghiaccio divide l'arena: si passa solo dalla finestra in mezzo o scavalcandolo in cima *(simmetrica)*
10. **Terrazze** — terrazze sospese che scendono verso il centro, quella di mezzo è fragile; un pilastro al centro *(simmetrica)*
11. **Igloo** — asimmetrica: due rifugi di ghiaccio sul pavimento, ci si spara dentro, fuori e dal tetto
12. **Stalattiti** — asimmetrica: isole di ghiaccio sparse sotto due lastroni pieni di stalattiti

### La Giungla al Neon

1. **Rovine** — asimmetrica: muri spezzati, un arco di pietra al centro, un trampolino che porta in alto
2. **Tempio** — una piramide a gradoni con la stanza segreta dentro; trampolini ai lati *(simmetrica)*
3. **Isole** — asimmetrica: isole sospese a quote diverse, un ascensore di liane sale e scende in mezzo
4. **Cascata** — due pozzi nel pavimento: chi ci cade riappare sulla sporgenza alta dall'altra parte *(simmetrica)*
5. **Liane** — verticale: passerelle alternate a scala dal basso fino in cima *(simmetrica)*
6. **Radici** — due altopiani di radici ai lati, la piazza in basso con il trampolino al centro che lancia in alto *(simmetrica)*
7. **Canopia** — le chiome alte coprono il pavimento: trampolini per salire, gradini a metà *(simmetrica)*
8. **Altare** — l'altare al centro, alto e isolato da due fossi: va preso e tenuto *(simmetrica)*
9. **Pozzo** — un pozzo al centro: chi ci cade esce sulla piattaforma più alta; muretti e passerelle ai lati *(simmetrica)*
10. **Dente di Sega** — asimmetrica: il terreno sale e scende a denti di sega, due passerelle sopra le conche
11. **Ponte di Pietra** — due scogliere e un ponte di pietra al centro; sotto, due isolette vicino al vuoto *(simmetrica)*
12. **Labirinto** — asimmetrica: tre piani sfalsati con muri che si rompono; si gira attorno per sorprendere

### La Stazione Orbitale

1. **Hangar** — molto aperta: pavimento lungo con pochi container come riparo, una passerella alta e un barile al centro *(simmetrica)*
2. **Anello** — un anello di metallo sospeso al centro: dentro si è coperti, sopra scoperti; banchine ai lati *(simmetrica)*
3. **Moduli** — una griglia di moduli quadrati sospesi: salti corti, angoli ciechi, nessun posto sicuro *(simmetrica)*
4. **Ponte di Comando** — due piani: i portali agli angoli del pavimento portano sul ponte, dalla parte opposta *(simmetrica)*
5. **Attracco** — asimmetrica: il molo lungo a sinistra, la banchina bassa a destra, un montacarichi e un portale di ritorno
6. **Reattore** — il nucleo del reattore sospeso al centro, due montacarichi salgono dalle banchine *(simmetrica)*
7. **Corridoi** — asimmetrica: tre piani sfalsati, un portale porta dal piano terra all'ultimo piano
8. **Antenna** — l'antenna al centro divide l'arena: si spara da sopra la gabbia o si gira dalle passerelle *(simmetrica)*
9. **Pannelli** — asimmetrica: lunghi pannelli sottili sfalsati sopra il vuoto, tra due banchine
10. **Camera Stagna** — una camera chiusa con due porte basse: dentro si combatte stretti, fuori c'è un po' di respiro *(simmetrica)*
11. **Satellite** — una croce di metallo sospesa al centro, pannelli e isolette agli angoli *(simmetrica)*
12. **Cantiere** — asimmetrica: un'impalcatura a due piani a sinistra, la gru a destra con il montacarichi sotto il braccio

### La Città Sommersa

1. **Colonnato** — un lungo architrave sopra le colonne basse; le bolle ai lati riportano in alto *(simmetrica)*
2. **Piscina** — una vasca profonda tra due bordi alti: la colonna di bolle al centro spara in alto *(simmetrica)*
3. **Acquedotto** — l'acquedotto attraversa l'arena: sopra lo scoperto, sotto gli archi; bolle ai bordi *(simmetrica)*
4. **Statua** — la statua del tridente al centro con le braccia tese; mensole e bolle ai lati *(simmetrica)*
5. **Agorà** — asimmetrica: la piazza aperta, il porticato a sinistra, la gradinata a destra e la fontana di bolle
6. **Relitto** — asimmetrica: il relitto di una nave sul fondale, con la stiva da attraversare e l'albero da scalare
7. **Templi Gemelli** — due templi con il tetto e la stanza dentro; tra i due una piattaforma sale e scende *(simmetrica)*
8. **Cupola** — una cupola a gradini sospesi sopra la piazza: dentro si è coperti, sui gradini si sale *(simmetrica)*
9. **Scogliera** — asimmetrica: la scogliera alta a sinistra, la spiaggia in basso con uno scoglio, la scogliera media a destra
10. **Faro** — asimmetrica: il faro a destra con il balcone, scogli e passerelle a sinistra, bolle accanto al faro
11. **Canali** — il pavimento è tagliato da canali: chi ci cade viene sparato su dalle bolle *(simmetrica)*
12. **Abisso** — asimmetrica: isole sopra l'abisso; le bolle e un portale ripescano chi cade