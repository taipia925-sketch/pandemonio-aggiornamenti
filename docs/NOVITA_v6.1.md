# Pandemonio 6.1 — comandi come nel genere

## Più tasti per la stessa azione
Prima ogni azione aveva un tasto solo: se configuravi Quadrato per sparare, R2 non sparava più. Ora ogni azione può avere più tasti, come in ROUNDS.

**Tasti predefiniti** (joystick riconosciuti: Xbox, PlayStation, Switch Pro, 8BitDo...):

| Azione | Tasti |
|---|---|
| Sparare | R2 / RT, oppure R1 / RB, oppure Quadrato / X |
| Parare | L2 / LT, oppure Cerchio / B (con una carta di scatto, Cerchio / B scatta) |
| Saltare | Croce / A, oppure L1 / LB |
| Pausa | Start / Options |

Nei menu Quadrato cambia ancora il personaggio e Triangolo il colore.

## Niente più ricarica a mano
L'arma si ricarica da sola appena smetti di sparare, anche dopo un colpo solo: una pausa di 0,25 s, poi la ricarica, e il caricatore torna pieno.
- Se ricominci a sparare mentre ricarica, spari i colpi che hai ancora; la ricarica riparte quando ti fermi.
- Solo a caricatore vuoto devi aspettare la fine della ricarica.
- Durante la ricarica, sopra il personaggio, i colpi che hai restano pieni e si riempiono in arancione quelli mancanti.
- Le carte "Quando ricarichi" scattano a ricarica completa.
- Sul telefono il tasto X, che prima ricaricava, ora spara.

## Configurazione guidata rifatta
- Per ogni azione premi il primo tasto, poi puoi aggiungerne altri (fino a 4).
- Per passare all'azione successiva ripremi un tasto già scelto, oppure aspetta 2,5 secondi: una barra mostra il tempo che resta.
- Un tasto già usato per un'altra azione viene rifiutato, con l'avviso "Questo tasto è già usato per: ...".
- Alla fine c'è il riepilogo di tutti i tasti: SALTO salva, SCATTO o PARATA fa ricominciare da capo, Esc annulla.

## Prove eseguite nel motore
- Joystick, 0 errori. Fra le verifiche:
  - R1 e Quadrato sparano, Cerchio para;
  - dopo un colpo solo il caricatore torna pieno da solo;
  - mentre ricarica si può ancora sparare;
  - Triangolo in partita non fa nulla;
  - la configurazione guidata salva due tasti per sparare e sparano tutti e due;
  - un tasto già usato viene rifiutato;
  - il riepilogo compare.
- Meccaniche, fisica e indicatori: 0 errori. Arene: 60 su 60.
- Partite automatiche con 4 CPU: 60 round chiusi su 60.
