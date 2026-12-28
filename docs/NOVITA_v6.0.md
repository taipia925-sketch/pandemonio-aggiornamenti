# Pandemonio 6.0 — novità

Versione costruita sulla critica `CRITICA_v5_vs_ROUNDS.md` (il confronto fra il tuo video di Pandemonio e quello di ROUNDS).
Obiettivo: le stesse sensazioni di ROUNDS, ma con un'identità propria.

## Si legge meglio cosa succede
- **Sfondo dipinto messo indietro.** Durante la partita ogni mondo usa una versione sfocata, più scura e meno satura del suo sfondo; nel menu resta quello originale. Il terreno e i personaggi ora si staccano bene dal fondale.
- **Ombre portate.** Ogni mondo ha una sua luce. Blocchi, piattaforme, piattaforme mobili e piattaforme che si sbriciolano proiettano un'ombra lunga e morbida che dà profondità.
- **Personaggi più grandi del 9%**, con un contorno colorato più spesso. La zona in cui vengono colpiti è rimasta uguale.
- **Interfaccia ridotta.** I riquadri grandi in alto sono diventati targhette compatte negli angoli: ritratto, nome, punti a rombo, duelli e carte. Al centro c'è una scritta piccola, "ROUND n · duello d". Il conto alla rovescia della fine del mondo compare solo negli ultimi 10 secondi.
- **Il puntatore del mouse si nasconde** quando giochi col joystick e torna quando muovi il mouse (non su Android).

## Colpi e impatti
- **Nuova scia dei colpi**, rifatta seguendo la tua indicazione. Prima era luminosa e invadente. Ora è una cometa corta e sottile, nel colore del giocatore o dell'effetto: si assottiglia e sfuma verso la coda. Non ha bagliore e non somma luce, quindi si vede senza coprire niente.
- **Testa del colpo più leggibile**, con un bordo scuro sottile, il corpo colorato e il centro bianco.
- **Schizzi all'impatto.** Quando un colpo prende un personaggio partono gocce piene nel colore del colpo, a ventaglio, e cadono. Più danno fa il colpo, più sono le gocce.
- **Eliminazione:** un grande schizzo nel colore del personaggio tutt'intorno, più un anello che si allarga. Il rallentatore sull'ultima eliminazione del round c'era già.
- **Nuova schermata del punto.** Lo schermo si scurisce e una fascia inclinata nel colore di chi vince entra da sinistra. Compaiono il nome di chi vince e "VINCE IL DUELLO" oppure "VINCE IL ROUND". Sotto ci sono i rombi di tutti i giocatori: quello appena vinto arriva grande, si incastra e manda un lampo.

## Mira, carte, arene, CPU
- **Mirino per i giocatori umani:** un piccolo rombo nel loro colore, a distanza fissa nella direzione in cui puntano. Serve soprattutto col joystick. Le CPU non lo hanno.
- **Scelta delle carte a ventaglio.** Le carte ai lati sono ruotate e un po' più in basso; quella evidenziata si raddrizza. Dietro le carte c'è, gigante, il personaggio che sta scegliendo.
- **Entrata animata delle arene.** A ogni round il terreno arriva in volo da sotto e le piattaforme da sopra, a scatti sfalsati. Si fermano con un piccolo rimbalzo durante il conto alla rovescia. È solo un effetto visivo: le collisioni non cambiano.
- **CPU più mobili.** Si riposizionano più spesso e, quando arrivano nel punto scelto, poco dopo ne scelgono un altro. La Facile si muove di più ma continua a mirare male.

## Barra dell'aggiornamento
- In basso compare una barra con la percentuale, i MB scaricati sul totale e il tempo che manca, per esempio "24% · 7.0 / 28.6 MB · mancano circa 7 s". Quando la dimensione del file non è nota, la barra scorre senza percentuale.

## Prove eseguite nel motore (Godot 4.5.1)
- 60 arene caricate su 60, 0 errori.
- Prove meccaniche: 0 errori.
- Prove joystick: 0 errori.
- Prove fisica (portali compresi): 0 errori.
- Indicatori di ricarica: tutte le verifiche OK.
- Partite automatiche fra CPU, una per ognuna delle 60 arene:

  | Giocatori | Livello CPU | Round chiusi | Carte viste | Combo viste |
  |---|---|---|---|---|
  | 2 | Difficile | 60/60 | 60/60 | 12/12 |
  | 3 | Difficile | 60/60 | 60/60 | 12/12 |
  | 4 | Difficile | 60/60 | 60/60 | 12/12 |
  | 4 | Facile | 60/60 | 60/60 | 12/12 |

- Movimento della CPU Facile con 4 giocatori: prima 308 px/s e ferma il 21,4% del tempo, ora circa 322–336 px/s e ferma il 17–20%. Il dato cambia un po' da una partita all'altra.

## Non ancora fatto (rimandato)
- Pezzi d'arena inclinati e arene con sagome più particolari. Richiedono nuove collisioni e nuovi controlli sulle 60 arene; non li ho voluti fare di fretta.
- Il nuovo modo di usare il telefono come controller (pollice sinistro per muoversi e saltare, pollice destro che trascina per mirare e spara, tocco veloce per parare). È il prossimo lavoro.
