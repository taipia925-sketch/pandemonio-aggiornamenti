# Pandemonio 6.3 — tasti fissi, configurazione che riconosce i tasti

## I tasti (uguali per tutti i joystick)
| Tasto | Azione |
|---|---|
| Levetta sinistra e frecce | Muoversi |
| Levetta destra | Mirare |
| Quadrato, R2 | Sparare |
| Cerchio, L2 | Parare |
| Croce, R1, L1 | Saltare |
| Start | Pausa |

Nei menu Croce conferma e Cerchio torna indietro. In lobby Quadrato cambia il personaggio e Triangolo il colore.

**Scatto:** le carte dello scatto prima usavano Cerchio, che ora para. Lo scatto è passato a L3: premi la levetta sinistra. Sul telefono resta il colpo di dito veloce nella zona PARATA. Il testo delle carte è aggiornato.

## Configurazione guidata
Per i joystick che il gioco non riconosce da solo. Non chiede più che cosa vuoi fare con ogni tasto: le azioni sono quelle della tabella. Chiede solo di premere un tasto alla volta, per capire quale tasto fisico è quale.
- **Ordine dei passi:**
  - la levetta sinistra e la levetta destra;
  - le quattro frecce;
  - Croce, Quadrato, R2, Cerchio, L2, R1, L1, Triangolo, L3 e Start.
- Ogni tasto si preme una volta e si passa subito al passo dopo.
- Se premi un tasto già indicato, viene rifiutato con l'avviso "Questo tasto l'hai già indicato come: ...".
- Se un tasto manca, muovi la levetta sinistra per saltare quel passo.
- Alla fine compare l'elenco dei tasti riconosciuti, ciascuno con la sua azione: Croce salva, Cerchio ricomincia da capo.

## Prove eseguite nel motore
- Joystick: 0 errori.
  - Tasti predefiniti:
    - Quadrato spara, R1 no;
    - Croce, R1 e L1 saltano;
    - Cerchio e L2 parano, anche con una carta dello scatto;
    - L3 scatta.
  - Joystick sconosciuto:
    - 14 tasti riconosciuti, uno per passo;
    - il tasto ripetuto viene rifiutato;
    - il riepilogo compare;
    - con i tasti salvati L2 para, L1 salta e la freccia sinistra muove.
- Meccaniche, fisica e indicatori: 0 errori.
- Partite automatiche con 4 CPU: 60 round chiusi su 60.
- Pagina del telefono: 10 controlli su 10 (il colpo di dito nella zona PARATA ora manda L3).
