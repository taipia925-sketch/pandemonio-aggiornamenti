# Pandemonio 7.0 — le 50 carte nuove

## 7.3.0 — musica completamente nuova
Prima: ogni brano era un giro di 8 battute (circa 16 s) ripetuto, con melodia estratta a caso, onde semplici in mono e tempi rigidi; tre strati che entravano a seconda dell'intensità.
Ora: 6 brani elettronici completi (tools/musica/), composti nota per nota e prodotti a codice, senza campioni esterni.

| Brano | Genere | Tempo | Durata | Tonalità |
|---|---|---|---|---|
| Menu | future house | 124 bpm | 1:48 | fa minore |
| Fonderia | dubstep (drop a metà tempo, basso "wobble", colpi d'incudine) | 140 bpm | 1:36 | re minore |
| Ghiacciaio | trance (accordi tagliati a sedicesimi, campanelle) | 138 bpm | 1:37 | la minore |
| Giungla al Neon | drum & bass (basso "reese", bonghi, marimba) | 174 bpm | 1:39 | sol minore |
| Stazione Orbitale | electro con melodia a 8 bit | 150 bpm | 1:30 | mi minore |
| Città Sommersa | nu-disco funky (accordi in levare, basso slap) | 124 bpm | 1:48 | si♭ minore |

- **Struttura di ogni brano:** intro (8 battute) → drop (16) → pausa (8) → salita con rullante che accelera e rumore che sale (8) → secondo drop con contromelodia e arpeggio (16, 32 nella giungla). L'intro suona una volta, poi il giro riparte dal primo drop senza stacchi.
- **Suono:** sintetizzatori senza aliasing, supersaw a 7 voci in stereo, filtri che si aprono e chiudono, effetto "pompa" sulla cassa, riverbero a convoluzione, eco ping-pong, piccole variazioni di tempo e di forza sui piatti, limitatore finale.
- **Volume:** tutti tra -12,0 e -12,7 LUFS, picco massimo 0,94, nessuna saturazione.
- **Peso:** musica da 2,8 a 9,5 MB.

## 7.2.0 — aggiornamento automatico su Android rifatto
- **Scaricamento a pezzi da 4 MB che riprende:** prima, se il gioco veniva chiuso o messo in secondo piano durante lo scaricamento dell'APK (63 MB), il file parziale veniva cancellato all'avvio successivo e si ricominciava da zero. Ora si riprende dal punto in cui si era arrivati (provato: chiuso dopo 4 MB, alla riapertura è ripartito da 4 194 304 byte).
- **Pezzo interrotto:** prima lo scaricamento si fermava senza dire nulla fino al riavvio; ora riprova dopo 3 s (fino a 5 volte), poi ogni 60 s, e lo scrive nell'avviso.
- **Controllo del file:** il manifesto ora contiene dimensione e impronta sha256 dell'APK; il file scaricato viene confrontato prima di aprire l'installazione. Se arriva rovinato si riscarica (al massimo 3 volte).
- **Controllo ogni 10 minuti** se il gioco resta aperto (prima solo all'avvio).
- **Permesso "Installa app sconosciute":** se Android non lo ha ancora dato a Pandemonio, si apre direttamente la pagina giusta delle impostazioni; quando si torna nel gioco l'installazione parte da sola.
- **Esito visibile:** nel menu, in basso a sinistra, una riga piccola dice l'ultimo esito ("nessun aggiornamento", "scarico da byte…", "controllo non riuscito"…). Registro completo in `user://update/registro.txt`.

## 7.1.5 — illustrazioni: ultime correzioni
- **Déjà Vu:** il colpo del personaggio in salto era tagliato sul bordo destro; personaggio spostato di 60 px a sinistra.
- **Faro e Con gli Interessi:** il nemico era tagliato sul bordo destro; ingrandimento 1,10/1,15 → 1,04.
- **Ce l'Hai!:** aggiunte righe di corsa dietro il nemico con la bomba (corre verso di te per passartela).

## 7.1.4 — illustrazioni: pistola e Doppietta
- **Pistola in mano ai personaggi:** dimensione 0,9 → 1,05 (+17%) e corpo più scuro (grigio al 40% invece del 55%), così si distingue dal contorno di luce.
- **Doppietta:** prima i due proiettili erano sovrapposti; ora partono dalle due canne e si aprono di ±0,15 radianti.

## 7.1.3 — illustrazioni: sfondi e due carte rifatte
- **Sfondo:** aggiunte nuvole di luce leggere (variazione di luminosità ±10% circa); prima era un gradiente uniforme.
- **Con gli Interessi:** prima il colpo in arrivo era coperto dai tre in uscita; ora il nemico spara da una sporgenza, il colpo rosso arriva lungo un tratteggio e tornano indietro 3 colpi gialli.
- **Faro:** prima i due raggi sembravano una sola linea ferma; ora ogni raggio lascia una scia a ventaglio del giro e taglia un nemico in salto.
- **Inquadrature corrette:** Usa e Getta (personaggio tagliato a sinistra), Filotto (gradi tagliati a destra), Idrante.

## 7.1.2 — terza passata sulle illustrazioni
- **Motivo di famiglia sullo sfondo**, leggero: griglia (Numeri), righe oblique (Proiettili), mirini (Colpo a segno), esagoni dello scudo (Quando pari), crepe (Colpo subito), frecce (Altri momenti).
- **Personaggi:** ombra sotto i piedi, busto con un poco di luce dall'alto, pistola in mano con canna e impugnatura (prima un rettangolo).
- **Rifatte:** Filotto (colpi in fila sempre più grossi + gradi sopra il nemico; prima tre bersagli), Calamita (percorsi più puliti), Sesto Senso (i percorsi dei proiettili in arrivo si vedono già), Guardia del Corpo (torretta con canna lunga e 3 munizioni visibili).
- **Prova automatica di Calcio di Mulo:** la distanza misurata cambia da una prova all'altra senza modifiche al gioco (118, 122, 131 e 151 in quattro prove); soglia portata da "almeno 135" ad "almeno 100" (circa 2 personaggi). Il lancio misurato è sempre -777.

## 7.1.1 — seconda passata sulle illustrazioni
- **Personaggio:** aggiunti braccio, spallaccio, cintura e stivali; inquadratura più stretta su 37 carte (personaggi più grandi nella carta).
- **Pistola disegnata di nuovo** (mirini, cane, impugnatura zigrinata, bocca della canna) per Mani Svelte, Grilletto Facile, Doppietta, Usa e Getta.
- **Rifatte:** Mani Svelte (caricatore che entra + cronometro), Idrante (getto fitto), Toccata e Fuga, Déjà Vu, Ammutinamento, Supersonico; Flipper ora mostra 4 rimbalzi (prima 3).
- **Luce a terra** sotto esplosioni, fuoco, laser e raffiche (15 carte).
- **Nella barra in alto durante la partita** (riquadri di 18 px) restano i simboli: l'illustrazione a quella misura non si leggeva.

## 7.1.0 — illustrazioni delle carte
- **Ogni carta ha la sua illustrazione** (50 su 50) che mostra l'abilità in azione: chi ha la carta è la sagoma con la luce del colore della famiglia, il nemico ha occhi e bordo rossi.
- **Le immagini vecchie** (84 disegni stile libro per bambini) sono state tolte dal gioco.
- **Come sono fatte:** disegnate a codice (`tools/arte_carte/`, Python + cairo), nessun servizio a pagamento. Si rigenerano con `python3 tools/arte_carte/carte.py`.
- **Nella carta:** l'illustrazione occupa l'82% della larghezza (prima il simbolo il 50%).
- **Peso nel gioco:** 40 KB per immagine, 2 MB in tutto (le vecchie: circa 12 MB).

## 7.0.2
- **Rubacuori tolta.** Al suo posto **Zavorra** (Colpo a segno): per 2 s il nemico colpito non può saltare e cade più veloce (gravità ×1,6); con due copie 3 s. Vantaggio: velocità del proiettile +40%. Svantaggio: tempo di ricarica +0,25 s. Si vede un peso appeso ai piedi del nemico.
- **Trofeo tolta.** Al suo posto **Ultimo Regalo** (Altri momenti): quando vieni eliminato esplodi, 80 danni (120 con due copie) a chi è entro 3 personaggi. Vantaggio: vita +30%. Se l'esplosione elimina anche l'altro, il duello è pari.
- **Riflesso Condizionato:** prima parava da sola un proiettile ogni 4 s, in più alla tua parata normale. Ora usa la tua parata: para da sola solo se la parata è pronta, e poi la parata va in attesa come se l'avessi premuta. Svantaggio nuovo: attesa della parata +1 s (da 4 a 5 s).
- **Prove nel gioco:** 90 controlli, 0 errori. Zavorra: con il peso il salto non parte (0 di altezza), dopo 2 s si salta di nuovo (103). Ultimo Regalo: 80 danni a chi è vicino, 0 a chi è oltre 3 personaggi. Riflesso: il primo colpo torna indietro; con la parata in attesa il colpo arriva.

## 7.0.1
- **Rarità tolte:** ogni carta esce con la stessa probabilità. Su 5000 pescate ogni carta è uscita da 439 a 537 volte (atteso 500). Sulla carta non c'è più l'etichetta della rarità.
- **Doppietta:** prima "+1 proiettile per sparo, munizioni −1"; ora "+1 proiettile per sparo, tempo di ricarica +0,5 s". Le munizioni restano 3.
- **Riflesso Condizionato:** prima il colpo lo prendevi e poi partiva una parata; ora ogni 4 s il primo proiettile che ti arriva addosso lo pari da solo, senza danno. Provato nel gioco: il primo colpo torna indietro a chi ha sparato (vita 100 su 100), il secondo entro 4 s ti colpisce.

Tutte le carte vecchie (60 carte e 12 combo) sono state tolte. Al loro posto ci sono le 50 carte del documento «Pandemonio: set finale di 50 carte», con i nomi, i testi e i numeri del documento.

## Le famiglie
| Famiglia | Carte |
|---|---|
| Numeri (15) | Supersonico, Tutto o Niente, Armadio, Mani Svelte, Grilletto Facile, Idrante, Ventaglio, Doppietta, Colpo Secco, Palla di Cannone, Argento Vivo, Sesto Senso, Muro di Gomma, Flipper, Toccata e Fuga |
| Proiettili (9) | Boomerang, Dritto al Punto, Gemelli, Agguato, Campo Minato, Cometa, Gran Finale, Giro del Mondo, Déjà Vu |
| Colpo a segno (6) | Calamita, Arpione, Consegna a Domicilio, Manolesta, Zavorra, Filotto |
| Quando pari (9) | Faro, Ariete, Rovente, Guardia del Corpo, Scambio di Persona, Ammutinamento, Fermi Tutti!, Ce l'Hai!, Con gli Interessi |
| Colpo subito (4) | Riccio, Occhio per Occhio, Riflesso Condizionato, Ultima Spiaggia |
| Altri momenti (7) | Pestone, Attenti Sotto!, Usa e Getta, Calcio di Mulo, Girotondo, Ultimo Regalo, Tascabile |

## Come si vede una carta
- In alto c'è il colore della famiglia, poi il simbolo e il nome.
- Sotto c'è l'effetto in una riga, poi i vantaggi in verde e gli svantaggi in rosso.
- Nessuna carta dice con quali altre si combina.

## Regole del documento messe nel gioco
- **Pescata:** 5 carte diverse, tutte con la stessa probabilità (niente rarità). Le carte che hai già possono uscire di nuovo e si sommano.
- **Conti delle statistiche:** prima i secondi, poi le percentuali. Esempio: Supersonico + Mani Svelte = ricarica 0,82 s.
- **Limiti:**
  - vita massima 500;
  - ricarica almeno 0,5 s;
  - al massimo 18 colpi al secondo;
  - attesa della parata almeno 2 s, durata al massimo 1,1 s;
  - velocità di movimento al massimo il doppio;
  - velocità del proiettile da ×0,35 a ×6;
  - grandezza almeno il 40%;
  - al massimo 12 proiettili per sparo e 12 rimbalzi;
  - munizioni da 1 a 30;
  - al massimo 60 proiettili in volo per giocatore.
- **Grandezza:** più vita hai, più sei grosso; Tascabile ti rimpicciolisce.
- **Colpi che contano:** «Colpo a segno» e «Colpo subito» scattano solo con i proiettili sparati, mai con spine, bombe, torrette o raggi.
- **Parata:** rimanda sempre il proiettile. La parata perfetta lo manda dritto sul nemico più vicino, più veloce e con danno ×1,5.

## Cose cambiate nei comandi
- Lo scatto con L3 non esiste più: nessuna carta nuova lo usa. Cerchio e L2 parano, come prima.

## Prove eseguite nel motore
- **Prova delle 50 carte** (nuova, `--carte`): 86 controlli, 0 errori. Per ogni carta si controllano i numeri e l'effetto nel gioco vero. Alcuni esempi:
  - il frigorifero toglie 80;
  - la torretta spara 3 colpi da 30;
  - Ce l'Hai! esplode dopo 3 s e si passa toccandosi;
  - Riccio contro Riccio non fa spine infinite;
  - Con gli Interessi triplica una volta sola.
- **CPU su tutte le 60 arene, con carte a caso:** nessun errore di codice. Personaggi incastrati sistemati in automatico: 3 su 31 192 fotogrammi.
- **Fisica:** 0 errori. **Joystick:** 0 errori. **Meccaniche di base:** 0 errori.

## Errori trovati e corretti durante le prove
- **Tascabile:** il controllo dei personaggi incastrati usava la grandezza normale, così il personaggio piccolo veniva spostato di continuo. Incastri nella prova con le CPU: prima 9760, dopo 3.
- **Guardia del Corpo:** la torretta sparava 4 colpi invece di 3.
- **Esplosioni delle carte nuove:** perdevano danno con la distanza. Ora fanno il numero scritto sulla carta: Ce l'Hai! prima 49, ora 60.
- **Rubacuori:** chi veniva colpito raccoglieva subito il cuore. Ora il cuore si può prendere dopo 0,3 s.
- **Pezzetti degli effetti:** se partivano dentro un muro davano errore. Errori nella prova con le CPU: prima 498, ora 0.

## Equilibrio misurato (CPU contro CPU)
- **Come è stato misurato:** 600 duelli, 2 CPU con 3 carte a caso ciascuna. Ogni carta è uscita in 54–88 partite, quindi ogni percentuale può sbagliare di circa ±6 punti.
- **Risultato:** nessuna carta vince sempre o perde sempre. La migliore vince il 66%, la peggiore il 35%.
  - **Le più forti:** Supersonico 66%, Muro di Gomma 65%, Armadio 64%, Guardia del Corpo 62%, Riccio 61%, Usa e Getta 61%, Rubacuori 61%.
  - **Le più deboli:** Riflesso Condizionato 35%, Doppietta 36%, Mani Svelte 36%, Fermi Tutti! 38%, Rovente 38%, Attenti Sotto! 40%.
- **Personaggi:** dal 46% (oliva) al 55% (raviolo).
- **Attenzione:** le CPU non sfruttano le carte come una persona. Per esempio non cercano la vicinanza per Rovente e non scelgono quando fare il salto in aria per Attenti Sotto!. Per questo i numeri qui sopra non sostituiscono le partite vere.
- **Numeri del documento:** il documento dice «1.000 round simulati» e dà percentuali per alcune coppie (per esempio Boomerang + Armadio 56%). Quei numeri non li ho potuti verificare e non li ho usati.
- **Numeri delle carte:** nessuno è stato cambiato in base a questa misura. Sono tutti quelli del documento.
