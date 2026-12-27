# Pandemonio 2.0 – rifatto da capo, più vicino al genere

Ho riguardato tutto il video di gameplay che mi hai mandato. Questi erano i problemi principali:
- i personaggi erano minuscoli, circa il 4% dell'altezza dello schermo;
- l'arena era enorme, con sporgenze sottili e lontane tra loro;
- gli sfondi dipinti coprivano l'azione;
- l'arena era chiusa da muri e soffitto;
- c'erano pericoli dappertutto;
- c'era uno scatto che nel genere non esiste.

Ho cambiato tutto il resto per risolvere questi punti.

## Cosa è cambiato

| | Prima (1.10) | Ora (2.0) |
|---|---|---|
| Arena | 1600 × 900, chiusa da muri e soffitto | **1120 × 600**, compatta. **Sotto e ai lati c'è il vuoto** |
| Grandezza dei personaggi a schermo | piccola (camera a 1,06) | **circa 1,5 volte più grandi** (camera a 1,59): l'arena intera riempie lo schermo |
| Mappe | casuali, con sporgenze sottili e sparse | **21 schemi disegnati a blocchi grossi e simmetrici**: Due Rocce, Ponte, Torri, Scalini, Conca, Arco, Pilastro, Gradoni, Sospesi, Fossa, Muro, Gabbia, Collina, Scogli, Doppio Piano, Cubi, Ponte Rotto, Imbuto, Torre, Gradini, Lastrone. Girano attraverso i 5 mondi |
| Terreno | dipinto e pieno di dettagli | **piatto e pulito**: colore pieno, bordo scuro, filo luminoso sopra. Si vede subito dove si può stare |
| Sfondo | dipinto in primo piano | lo stesso dipinto, ma **velato e più scuro**: resta l'atmosfera e l'azione si legge |
| Cadere fuori | morte o muri | **rimbalzi dentro e perdi 25 di vita**, con un lampo rosso sul bordo. Sopra la testa nessun danno, si viene solo spinti giù |
| Pericoli delle mappe (presse, laser, getti, barili, buchi) | in quasi ogni mappa | **tolti**. Anche la "fine del mondo" è tolta. L'arena è pulita e si vince con le carte |
| **Casse fisiche** | – | in 9 schemi ci sono casse che **i colpi e le esplosioni spingono**. Fanno da riparo, si spingono camminandoci contro e cadono nel vuoto |
| Scatto | sempre disponibile (B) | **non c'è più di base, come nel genere**. Il tasto B ora fa la **parata**. Lo scatto si sblocca con le carte Scatto Lampo, Fantasma, Scatto Lama e Teletrasporto |
| Movimento | corsa 290, salto 800, doppio salto 720 | corsa 300, salto 770, doppio salto 680, proporzionati all'arena più piccola |
| Proiettili | velocità 900 | **850**: nell'arena piccola si vedono arrivare e si possono parare |
| Tempi tra i duelli | lunghi | **più svelti**: conto alla rovescia di 2 s al primo duello, poi 1,3 s |
| CPU | si incastravano nell'arena vecchia | **saltano i vuoti** se c'è dove atterrare, si fermano sul bordo se non c'è, e in aria tornano verso la terra più vicina |

## Equilibrio delle carte rifatto per l'arena nuova (600 duelli simulati)

| Carta | Era | Cosa ho cambiato |
|---|---|---|
| Fenice | vinceva l'84% | rinasci col **40%** (era 60%) |
| Cecchino | 71% | danno ×1,8 (era ×2) |
| Mitragliatrice | 23% | danno per colpo più alto, meno dispersione, ricarica più corta |
| Proiettile Turbo | 33% | danno ×1,35 (era ×1,2) |

Le percentuali sono quelle misurate prima delle correzioni. Dopo le correzioni non ho rifatto la misura, che richiede circa un'ora e mezza.

## Misure (duelli 1 contro 1 tra CPU difficili, senza carte)

| | 1.10 | 2.0 |
|---|---|---|
| Durata di un duello (mediana) | 12 s | **5,4 s** |
| Colpi a segno | 10% | **18%** |
| Scatti al minuto | molti | **0**, perché senza carta lo scatto non c'è |
| Parate al minuto | – | 9 |
| Uscite dai bordi in 9 duelli | – | 6 |

Il risultato sono duelli brevi e decisi in un'arena piccola, con personaggi grandi e leggibili.

## Prove superate

- **Meccaniche**: danno, colpo in testa, parata, parata perfetta, carte che si concatenano, doppio salto, muri. Tutto **OK**.
- **Joystick**: Xbox, DualSense, joystick sconosciuto con configurazione guidata. Tutto **OK**.
- **Prova di stress**: 70 mappe con 4 CPU, nessun incastro, tutte le 69 carte e le 12 combo usate.
- **Partita completa**: menu, configurazione di un joystick nuovo, partita a 4, pausa, rivincita. Nessun errore.
- **Foto dei 21 schemi**: tutti leggibili, e i personaggi nascono a terra.

## Cosa resta da provare a mano

- Non ho potuto guardare ROUNDS. Ho usato come riferimento le sue caratteristiche note.
- La sensazione con il joystick in mano va confermata giocando.
