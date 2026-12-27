# Pandemonio 2.2 — novità

## Colpi senza scia
- La scia dietro ai proiettili è ora cortissima, sottile e quasi trasparente.
- Tolto anche l'alone luminoso grande attorno a ogni colpo: si vede il proiettile, non una striscia.

## Mappe con ostacoli
Tutte le 40 mappe hanno ora ostacoli in più, sempre in stile piatto a tinta unita:
- **blocchi che si rompono** (colore chiaro, diverso per ogni mondo: formaggio nel Forno, ghiaccio nel Frigo, carota nell'Orto, panna sulla Tavola, spugna nel Lavello). Si rovinano a colpi e poi si sbriciolano: ripari che durano poco;
- **ripiani sottili** che si attraversano saltando da sotto, per salire e cambiare piano;
- **casse** da spingere e colpire, su quasi tutte le mappe.

Prove fatte:
- 3 duelli CPU contro CPU su ognuna delle 40 mappe (120 duelli): durata media 8,4 s. Un solo duello bloccato, su Margherita, causato da un ripiano sotto la pizza: tolto. Dopo la correzione, 8 duelli di fila su Margherita si chiudono tutti (tra 1,9 e 13,6 s).
- Prova di resistenza su tutte le 40 mappe: 0 incastri, tutte le 69 carte e le 12 combo usate.

## Movimento più pulito
Le CPU non vanno più avanti e indietro di continuo:
- tengono una distanza e restano ferme finché l'avversario non si allontana davvero;
- non cambiano lato a ogni salto quando l'avversario sparisce un attimo dalla vista;
- tornando sul terreno da un salto non correggono più a destra e sinistra.

Misurato su 20 duelli: i cambi di direzione sono scesi da **2,1 a 0,9 al secondo** e i salti da 1,13 a 0,78 al secondo.

## Sul telefono giocano solo i joystick veri
Quando il gioco è avviato su Android:
- il tocco dello schermo (che per il telefono è un "mouse") e la tastiera **non entrano più come giocatori**. Il tocco serve solo per i menu;
- i pezzi interni del telefono che Android presenta come "joystick" (tasti del volume, accensione, sensore d'impronta, schermo...) vengono scartati;
- giocano solo i joystick esterni e i telefoni collegati col codice.

Nella scelta dei personaggi il riquadro libero lo dice: "con un joystick o un telefono col codice".

Prove fatte (in simulazione, non su un telefono vero): nomi di dispositivi interni scartati e di joystick veri accettati; il tocco non entra in partita e non prende il posto di chi ha staccato il joystick; un joystick esterno entra normalmente.
