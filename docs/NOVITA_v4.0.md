# Pandemonio 4.0 — arene nuove, carte che cambiano il modo di giocare

## 1. Le 10 arene, rifatte da zero
Ogni arena ha un'idea di gioco, ripari, fianchi, zone di rischio e punti di partenza bilanciati. Alcune sono volutamente asimmetriche: in quelle, nel duello 1 contro 1 si parte sempre da lati opposti.

| Mondo | Arena | Idea |
|---|---|---|
| Forno | **Bocca del Forno** (asimmetrica) | a sinistra il pavimento lungo, a destra il focolare con 2 bocchette di fuoco a tempo; pala sospesa, pala che crolla sulle braci, cappa, biscotto che si rompe, barile |
| Forno | **Pressa della Pasta** | due presse che battono a tempo, ponti, trampolini negli angoli |
| Frigo | **Ripiani** (asimmetrica) | buco con ponte che crolla, cartone del latte come riparo, ripiani a più altezze, stalattite, griglie della porta |
| Frigo | **Freezer** | cubo di ghiaccio al centro, ponti che crollano, stalattiti, trampolini |
| Orto | **Orto Pensile** (asimmetrica) | isole sospese, una piattaforma che va avanti e indietro e una che sale e scende |
| Orto | **Fagiolo Magico** (asimmetrica) | gambo con foglie alternate, due trampolini |
| Tavola | **Tavola Imbandita** | sopra e sotto il tavolo, lampadario appeso, portali dagli angoli bassi a quelli alti |
| Tavola | **Torta Nuziale** | piani a scala, grissini che crollano, candeline che sputano fiamme, statuina in cima che si rompe |
| Lavello | **Lavandino** (asimmetrica) | vasca, rubinetto alto con beccuccio, colonna di bolle che solleva, piatti che galleggiano |
| Lavello | **Scolapiatti** (asimmetrica) | piatti in piedi come ripari sottili, tazza gigante, lo scarico è un portale a senso unico che riporta in alto |

**Grafica:** sfondi dipinti per ogni mondo con particelle (braci, neve, polline, coriandoli, bolle). Il terreno ha il materiale del suo mondo (mattoni, ghiaccio con neve, terra con erba, legno con tovaglia a quadri, piastrelle) e un contorno scuro: si distingue a colpo d'occhio dallo sfondo. Le piattaforme appese hanno catene, liane o cordoni dorati. Biscotti che si rompono con crepe che crescono, ponti che crollano a pezzi, rotaie visibili per le piattaforme mobili, barili dipinti.

## 2. Carte: critica completa delle 60 (vedi CARTE_v4.md)
46 mantenute, 3 bilanciate, 8 riprogettate, 3 eliminate e sostituite. Le carte restano 60. Le nuove fanno cose, non solo numeri:
- **Doppia Fetta**: un colpo anche all'indietro · **Chiodi di Garofano**: dove il colpo tocca il terreno resta un chiodo · **Gnocchi Volanti**: i colpi salgono · **Pasta Lievitata**: il colpo cresce volando · **Oliva in Fronte**: in testa danno doppio · **Spaghetto Mosso**: colpi a zig-zag
- **Molle di Gelatina**: atterrare in testa a un nemico fa male · **Espresso Ricarica**: lo scatto ricarica l'arma · **Crosta di Pane**: il primo colpo di ogni duello non fa niente · **Camomilla**: fermo mezzo secondo, il colpo dopo è più forte · **Padella Volante**: parando balzi dove miri

**4 combo nuove:** Palla di Neve, Salto del Fagiolo Matto, Oliva allo Spiedo; Castello di Panettone rifatta.
**Scoperta delle combo:** la prima volta che ne trovi una, «NUOVA RICETTA SEGRETA!» con raggi dorati e stelline; il gioco tiene il conto (x/12).
**Offerte:** sempre almeno 3 famiglie diverse; chi è indietro di 2 round trova una carta che gli completa una combo (nessun regalo di vita o danni).
**Limiti:** tetti a cadenza, velocità, furto di vita, esplosioni (max 12 nello stesso istante), niente catene infinite di frammenti, niente danni doppi per esplosioni sovrapposte.

## 3. Leggibilità e sensazione di gioco
- Personaggi con un contorno scuro da cartone animato: si vedono sempre sopra lo sfondo.
- Esplosioni più brevi e pulite: niente più schegge nere (sembravano colpi), anello del colore di chi l'ha causata.
- Colpo subito: lampo più piccolo, pezzetti del colore del cibo colpito. Parata perfetta: anelli più contenuti.
- Fiamme a terra rotonde (prima sembravano spuntoni).
- Interfaccia: icone delle carte più grandi nel riquadro di ogni giocatore.

## 4. CPU
Usano trampolini, bolle e portali per raggiungere chi sta più in alto; schiacciano dall'alto; mirano ai barili vicini al nemico; evitano presse, fiamme e stalattiti; se non riescono a vedere il nemico per più di un secondo vanno a cercarlo; non si rifugiano negli angoli; se restano fermi senza progressi cambiano strada. Usano le carte nuove (Camomilla: si fermano prima di sparare; Espresso: scattano per ricaricare).

## 5. Equità
- Prima i comandi di tutti venivano letti uno dopo l'altro e chi era primo nell'elenco aveva un piccolo vantaggio. Ora tutti leggono i comandi nello stesso momento e l'ordine di movimento si alterna a ogni passo.
- La bocca dell'arma è nello stesso punto per tutti i personaggi (prima dipendeva dalla forma).
