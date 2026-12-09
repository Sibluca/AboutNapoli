---
name: About Napoli
description: Guida di Napoli con un personaggio, Pulcì; app iOS nativa che segue le Human Interface Guidelines.
colors:
  accent: "#C4552B"
  accent-dark: "#D9663A"
  accent-soft: "#FBEAE2"
  flame: "#F08A24"
  visited: "#1F8A5B"
  visited-dark: "#34B27A"
  ground: "#F2F2F7"
  raised: "#FFFFFF"
  label: "#1C1C1E"
  secondary-label: "#8A8A8E"
  separator: "#E5E5EA"
  scrim: "#000000"
typography:
  large-title:
    fontFamily: "SF Pro Display"
    fontSize: "34px"
    fontWeight: 700
    lineHeight: 1.2
  title2:
    fontFamily: "SF Pro Display"
    fontSize: "22px"
    fontWeight: 700
    lineHeight: 1.27
  pulci-voice:
    fontFamily: "SF Pro Rounded"
    fontSize: "20px"
    fontWeight: 600
    lineHeight: 1.25
  headline:
    fontFamily: "SF Pro Text"
    fontSize: "17px"
    fontWeight: 600
    lineHeight: 1.29
  subheadline:
    fontFamily: "SF Pro Text"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.33
  caption2:
    fontFamily: "SF Pro Text"
    fontSize: "11px"
    fontWeight: 500
    lineHeight: 1.18
rounded:
  window: "30px"
  card: "22px"
  bubble: "22px"
  control: "14px"
  pill: "999px"
spacing:
  screen: "16px"
  group: "14px"
  block: "20px"
  section: "32px"
components:
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.raised}"
    typography: "{typography.headline}"
    rounded: "{rounded.pill}"
    height: "50px"
  speech-bubble:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.label}"
    typography: "{typography.pulci-voice}"
    rounded: "{rounded.bubble}"
    padding: "14px 16px"
  carousel-window:
    rounded: "{rounded.window}"
    height: "360px"
  glass-chip:
    textColor: "{colors.raised}"
    rounded: "{rounded.pill}"
    height: "32px"
    padding: "0 12px"
  streak-button:
    textColor: "{colors.label}"
    rounded: "{rounded.pill}"
    height: "44px"
    padding: "0 14px"
---

# Design System: About Napoli

## Overview

Mondo nativo iOS. Struttura, navigazione e interazioni seguono le Human Interface Guidelines: tab bar sempre visibile con quattro schede (Home, Mappa, Ricordi, Calendario), pila di navigazione per la gerarchia, fogli per i compiti brevi, Liquid Glass su iOS 26 e successivi con ripiego sui materiali di sistema. Il marchio vive negli strati che la piattaforma lascia liberi: la tinta arancio mattone, la voce arrotondata di Pulcì, il movimento e soprattutto il contenuto, cioè le immagini dei luoghi.

La Home è il saluto di Pulcì, non una bacheca: a tutto schermo, un personaggio davanti al golfo chiede il 5 e apre Scopri. La finestra in movimento sta nell'Elenco della Mappa: è il generatore di giri, a sorpresa o vicino a te.

Chiaro e scuro sono entrambi di prima classe: l'app segue l'aspetto del telefono. Tutti i colori passano da `Theme` e si adattano da soli; nessuna schermata usa più colori fissi o testo a dimensione fissa.

## Colors

Strategia contenuta: neutri di sistema più una tinta. Il colore forte sta dentro le immagini dei luoghi, mai come decorazione.

### Primary

- **Arancio mattone** (`accent`, #C4552B; al buio #D9663A, perché il testo arancio sui riquadri scuri resti leggibile, 4,8:1): unica tinta interattiva. Pulsante principale, scheda attiva della tab bar, icone di azione. È la tinta dell'app (`.tint`).

### Secondary

- **Fiamma** (`flame`, #F08A24): solo per la serie di giorni (icona della fiamma, giorni fatti, raggi del batti il 5).
- **Visitato** (`visited`, #1F8A5B; al buio #34B27A): solo per i posti visitati sulle mappe e nelle righe ("Visitato il…"), sempre insieme alla spunta. I salvati usano l'arancio mattone con il cuore.

### Neutral

- **Fondo** (`ground`): `systemGroupedBackground`. **Superficie** (`raised`): `secondarySystemGroupedBackground`, per fumetti e righe. Testi con `label` / `secondaryLabel` di sistema. Nel codice si usano i colori semantici, così la modalità scura è pronta.
- **Velatura** (`scrim`): nero dal 38% in alto al 72% in basso sulle immagini, per rendere leggibili titoli ed etichette su qualsiasi foto.

### Named Rules

- **Una sola tinta.** L'arancio mattone indica cosa si può toccare; non colora sfondi o decorazioni.
- **Sulle foto, vetro scuro.** Etichette e pulsanti sopra le immagini usano il vetro in variante scura con testo bianco.

## Typography

San Francisco per tutta l'interfaccia, sempre sugli stili di testo di sistema (Dynamic Type). SF Rounded è riservato alla voce di Pulcì nei fumetti.

### Hierarchy

- **Large Title, bold**: titolo della schermata (il saluto in Home).
- **Title 2, bold**: nome del luogo sulle immagini.
- **Title 3 Rounded, semibold**: quello che dice Pulcì.
- **Headline**: pulsanti principali, numeri della serie (cifre monospaziate).
- **Subheadline**: date, stati, dettagli di luogo.
- **Caption 2**: attribuzione "Look Around · Mappe" (crescita limitata a Large).

## Layout

Margine laterale di 16 pt come le liste di sistema. Ritmo verticale: 20 pt tra intestazione e Pulcì, 32 pt prima di una nuova sezione, 14 pt dentro un gruppo. Le schermate scorrono (ScrollView) così il testo grande non viene mai tagliato; la tab bar resta sempre visibile, anche scorrendo. Bersagli tattili di almeno 44 × 44 pt.

## Elevation & Depth

Profondità morbida e con direzione: ombre sempre spostate verso il basso e sfumate. La finestra-carosello ha nero al 12% con raggio 18 e spostamento 10; il fumetto nero al 7% con raggio 14 e spostamento 6. Niente ombre dure, niente aloni colorati.

## Shapes

Angoli continui (squircle) ovunque. Finestre con immagini 30 pt, card 22 pt, controlli 14 pt, pulsanti e chip a capsula. Il fumetto di Pulcì ha una punta morbida verso di lui.

## Components

### Buttons

- **Principale**: capsula arancio mattone, testo bianco Headline, dimensione Large (`glassProminent` su iOS 26, `borderedProminent` prima).
- **Pulsanti sopra le immagini**: cerchio o capsula in vetro scuro, icona bianca.

### Chips

"Gemma nascosta": capsula alta 32 pt in vetro scuro, icona SF Symbol più testo Footnote semibold, in alto a sinistra sull'immagine; toccandola un fumetto spiega cosa vuol dire. Nessuna etichetta di limite ("Fatto per oggi" è stata tolta).

### Messaggi con Annulla

Dopo un gesto che toglie qualcosa (scarto o "Mi piace" in Scopri, "Rimuovi dai salvati", il cuore tolto nella scheda) la pillola scura in basso dice cosa è successo e offre **Annulla** in arancio (5 secondi, 10 con VoiceOver), come Mail e Foto. I pulsanti della pillola sono alti 44 pt anche se la scritta è piccola, e non vanno mai a capo.

### Miniature dei posti

Ovunque compaia un posto in piccolo (Salvati, In calendario, agenda ed eventi del Calendario, tappe e card degli itinerari, Traguardi, "Quando ci vai?", Ricordi, storia del posto) c'è la sua foto vera in un quadrato arrotondato (raggio 22% del lato, da 26 a 56 pt). Finché carica, o se il posto non ha ancora una foto, resta l'icona della categoria su fondo colorato; la foto entra in dissolvenza.

### Navigation

Tab bar di sistema con SF Symbols (house, map, photo.stack, calendar) e tinta arancio. Nelle pagine aperte dalla Home: pulsante indietro di sistema e, in alto a destra, il trofeo dei Traguardi.

### Finestra-carosello (signature)

Pagine orizzontali di sistema dentro una finestra arrotondata di 360 pt: ogni posto entra da destra, resta 3,2 secondi ed esce a sinistra, in ciclo. Sta in cima all'Elenco della Mappa, nella sezione "Pulcì ti prepara un giro" (Title 3 bold, come le altre sezioni, con "Filtri" arancio a destra): sotto il titolo il controllo segmentato di sistema "A sorpresa | Vicino a me", poi la finestra con sei posti di partenza (scelti di nuovo a ogni visita), poi il pulsante a capsula "Un altro giro" (icona shuffle, bordato arancio). Si ferma se la persona la scorre a mano, con VoiceOver o con Riduci movimento, e quando l'Elenco non è visibile. Nell'angolo il cerchio di vetro con il percorso: toccare un'immagine apre il foglio dell'itinerario che parte da quel posto. In "Vicino a me" senza permesso, al posto della finestra un riquadro bianco con l'icona della posizione, una riga che spiega a cosa serve e "Attiva la posizione". Con la pioggia, sopra la finestra, la riga secondaria con la nuvola e il credito "Meteo di Open-Meteo.com". Nel foglio del giro, in alto a destra accanto a "Filtri", l'icona shuffle "Un altro giro".

### Card di Scopri (signature)

Card bianca arrotondata 30 pt con ombra morbida: foto a tutto campo in alto (circa 60% dell'altezza), sotto nome (Title 2 bold), breve descrizione (Callout, secondario, 3 righe) e riga di dettagli (Footnote: categoria · zona · durata · distanza). Etichette in vetro scuro sulla foto; se non ci stanno entrambe, "Gemma nascosta" diventa solo icona. Trascinando, la foto si tinge di arancio con il cuore (destra) o di nero con la ✕ (sinistra). Sotto, pulsanti rotondi: ✕ bianco 64 pt, ♥ arancio 76 pt, che crescono verso dove trascini.

### Scheda del posto

Pagina su fondo di sistema: foto 200 pt arrotondata 22, titolo Title bold, descrizione Body secondaria, posizione e categoria. Scorrendo, i contenuti sfumano sotto la barra e il nome del posto compare nella barra quando il titolo grande esce. Sezioni con titolo Title 3 bold: "Dove si trova" (riquadro bianco con mappa da ingrandire con le dita e sotto l'indirizzo con "Apri in Mappe", che apre il percorso pronto), tre pulsanti in fila: cerchio piccolo dell'auto a sinistra, "Portami lì" a piedi al centro (il principale, più stretto di prima), cerchio piccolo dei mezzi a destra; "Informazioni utili" (righe con icona: aperto ora o chiuso oggi in verde o grigio, orari della settimana, chiusure, biglietto, prenotazione, accessibilità, sito e telefono; in fondo la fonte e il mese del controllo, e la scheda di Apple Mappe per il resto); "La storia" (6 righe e "Continua a leggere"). Niente più Look Around né "Sei qui?". Un solo credito della foto, sotto l'immagine. Salva con il cuore nella barra in alto. Nei fogli, "Chiudi" in alto a sinistra in colore neutro. Il foglio "La storia del posto" chiude con il riquadro grigio di Pulcì con la pergamena (`pulci_story`, 48 pt) e la frase breve del posto.

### Mappa a pallini (signature)

Mappa di Apple a tutto schermo sotto le barre di vetro. Un pallino di 24 pt per posto, bordo bianco e ombra: arancio mattone con cuore (salvato), verde con spunta (visitato; vince sul salvato). Zona di tocco 44 pt. Toccando un pallino la mappa si centra (e si avvicina se è oltre 9 km) e dal pallino esce, con una molla, un riquadro foto di 132 pt arrotondato 20 con bordo bianco, nome sul fondo e punta verso il pallino; toccandolo si apre la scheda del posto. Sotto la barra di ricerca in vetro ("Cerca un posto" con "Annulla" in capsula, e il pulsante "Vicino a me"), a sinistra due icone in vetro con il numero, Salvati e Visitati: sono la legenda e il filtro. I risultati della ricerca stanno in un riquadro alto quanto serve; "Vicino a me" apre un foglio con i posti entro 1,2 km e li mostra sulla mappa con un pallino color fiamma.

### Elenco della scheda Mappa

Selettore "Mappa | Elenco" nella barra in alto. L'elenco ha "Pulcì ti prepara un giro" con la finestra-carosello, poi "Salvati" con il controllo segmentato "Per zona | Per tipo" (lo stesso di Ricordi) e un riquadro bianco per gruppo, 10 pt tra l'uno e l'altro: in testa tre miniature sovrapposte da 38 pt con bordo del colore del riquadro (spazio fisso, così i nomi restano allineati), nome del gruppo (Headline; per tipo con l'icona in una colonna da 24 pt) e "N posti" (Subheadline secondario), chevron che ruota quando il gruppo è aperto. Aperto, il riquadro mostra le righe di sempre (miniatura, nome, dettagli, pulsante calendario arancio chiaro, menu ••• grigio), al massimo 4, poi "Mostra tutti i N" / "Mostra meno" arancio centrato. "In calendario" resta un riquadro unico, in ordine di data.

### Itinerario di Pulcì

Foglio con Pulcì con la lente (`pulci_search`, 64 pt: ha cercato i posti per te) e il titolo ("Mezza giornata alla Sanità"), una riga secondaria con tappe, durata e tempi tra le tappe, la
mappa con i pallini numerati e il percorso arancio. Le tappe sono righe con numero, foto del posto da 40 pt, nome e "Visita: 30 min"; tra
una tappa e l'altra il tratto: "6 min a piedi" in grigio con l'omino, oppure, se le tappe distano più di 2 km, "circa 27 min
con i mezzi o in auto · 7,0 km" in arancio con l'auto e la freccia, alto 44 pt, che apre il percorso in Apple Mappe. Sulla
mappa i tratti a piedi sono linee piene, quelli con i mezzi a puntini; la mappa si sposta e si ingrandisce con le dita e il
cerchio in vetro in alto a destra la apre a tutto schermo (titolo del giro, "Chiudi", bussola, scala e posizione). In fondo
"Inizia: portami alla prima tappa" (a piedi in città, nel modo preferito fuori città) e "Aggiungi foto del giro".
Nella barra: "Chiudi" a sinistra e "Filtri" a destra. Se con i filtri non c'è un giro: Pulcì con la lente, "Nessun giro con
questi filtri", una frase che spiega e il pulsante principale "Cambia i filtri".

### Filtri degli itinerari

Foglio a metà schermo con Form di sistema: "Come ti muovi?" con il selettore A piedi | Mezzi o auto e una nota sotto;
poi due righe con menu a tendina, "Tra le tappe" (fino a 5, 10, 20 min a piedi) e "Tempo" (un paio d'ore, mezza giornata,
una giornata), e la nota "I tempi tengono conto delle visite e degli spostamenti". "Fine" in alto a destra. Dietro si vede
il giro che cambia.

### Mappe

Piatte, senza edifici in 3D; dei punti di Apple Mappe solo le fermate dei mezzi. Pallini dei posti senza ombra (un filo
scuro di 0,5 pt). Senza connessione, capsula in vetro "Sei offline: la mappa torna quando c'è Internet" con l'icona
wifi.slash (in basso, sotto i filtri nella scheda Mappa); quando la rete torna la mappa si ricarica.

### Traguardi

La serie sugli ultimi 7 giorni (lettera del giorno della settimana, oggi a destra), tre numeri (Salvati, Visitati, zone Esplorate), gusti. Poi **La tua Napoli** (signature): mappa di Apple attenuata, alta 340 pt, con le 16 zone come un mosaico di tessere grigie divise da un filo bianco; una zona diventa verde (il verde delle visite) dalla prima visita e si riempie fino a "Esploratore" (3 posti); sopra, i pallini verdi dei posti visitati. In alto a destra due capsule in vetro "Napoli" e "Golfo" per l'inquadratura; la mappa si ingrandisce con due dita. Sotto, il riquadro della zona scelta (cerchio che si riempie, "2 posti visitati su 11", "Ancora 1 visita per diventare Esploratore della Sanità") o, senza scelta, la spiegazione con la legenda; poi le etichette delle zone in fila orizzontale (nome e "2/11", tinte come la mappa); in fondo "Zone disegnate intorno ai posti dell'app · coste © OpenStreetMap". Le forme non sono confini ufficiali: le calcola `Tools/zone-shapes.py`. Poi **Collezioni** in elenco dentro un riquadro bianco (cerchio con simbolo che si riempie, titolo, descrizione, sempre "4/10"), i posti scoperti in elenco e il collegamento ai salvati.

### Sto girando e cartolina

"Inizia il giro" apre a tutto schermo il giro passo passo: titolo, barra a segmenti delle tappe (verdi quelle fatte), la mappa del giro con la spunta sulle tappe fatte, il riquadro della tappa di adesso (miniatura, "Prossima tappa" o "Sei qui", "a 4 minuti a piedi · 300 m"), "Portami lì" o, quando sei arrivato, "Scatta al volo", e "Fatto, avanti" in verde; sotto l'elenco delle tappe da spuntare. Lo scatto al volo è nero a tutto schermo: anteprima arrotondata, otturatore bianco, "Ora sorridi!" quando tocca alla fotocamera davanti, poi la foto unita con il viso in un riquadro bianco in alto a sinistra, "Rifai" e "Salva nei Ricordi". La cartolina è 4:5 su carta color crema con una cornice tratteggiata: "Saluti da Napoli" in corsivo serif arancio, titolo del giro e data, la mappa di Apple Mappe (chiara, smorzata, senza punti d'interesse) con il percorso bianco e arancio e i cerchi numerati, bordo bianco di 3 pt; le foto della persona (1–4) diventano polaroid leggermente ruotate e di misure diverse che si appoggiano sul bordo basso della mappa, con il credito "Mappe" spostato in alto a destra; in fondo le tappe, Pulcì che esulta e "About Napoli". Senza rete il percorso è disegnato sulla carta.

### Calendario

Elenco raggruppato di sistema. In cima il mese in un riquadro bianco: titolo "Dicembre 2026" (Title 3 bold) con le frecce arancio, lettere dei giorni L M M G V S D, settimana che parte dal lunedì. Oggi in arancio (cerchio arancio quando è scelto), il giorno scelto in un cerchio nero, i giorni passati in grigio. Sotto i giorni con uscite, fino a tre pallini di 5 pt: arancio mattone per i posti, fiamma per gli eventi. Si cambia mese con le frecce o scorrendo di lato. Il mese segue Dynamic Type fino a XXXL, come il Calendario di iOS; l'agenda continua a crescere.

Sotto, l'agenda del giorno scelto con il giorno per intestazione: l'ora in una colonna a sinistra (arancio per i posti, fiamma per gli eventi), miniatura da 40 pt con la foto vera del posto (l'icona della categoria se la foto manca), nome e dettagli. Scorrendo una riga: "Togli" e "Sposta"; tenendo premuto: anche "Portami lì a piedi". Poi "Eventi in arrivo" (solo se ce ne sono) con riquadro data color fiamma, la piccola foto del posto (44 pt, se l'evento ha un posto), titolo, giorno e ora, luogo e "Aggiungi" a capsula (o la spunta verde se è già in calendario). In fondo l'interruttore "Calendario dell'iPhone" con una nota che spiega cosa succede. Nella barra: "+" (aggiunge un posto al giorno scelto) e "Oggi" quando sei su un altro giorno.

### Quando ci vai?

Foglio con il posto in cima, "Giorno" con le capsule Oggi, Domani, i due giorni dopo e "Altro giorno" (apre il calendario grafico di sistema), "Orario" con tre righe Mattina 10:00, Pomeriggio 15:00, Sera 18:00 (bordo arancio sulla scelta, le fasce passate spente), Pulcì con la sveglia grande (150 pt, come nella Home) e accanto il fumetto "Tu aggiungilo, poi te lo ricordo io!" (lo stesso della Home, con la punta a sinistra verso di lui e il fondo grigio chiaro perché il foglio è bianco), sotto il fumetto una nota secondaria su promemoria e iPhone, e il pulsante principale "Aggiungi al calendario" fisso in basso. Con i caratteri per l'accessibilità: giorni in colonna, ora sotto il nome della fascia, pulsante a rettangolo arrotondato che scorre con il contenuto, Pulcì sopra il fumetto. Si apre sempre a tutta altezza, così Pulcì non resta sotto il pulsante.

### Ricordi

Fondo di sistema e titolo grande. In cima "Da ricordare": i posti visitati negli ultimi 30 giorni che non hanno ancora foto (al massimo tre), in un riquadro bianco con miniatura, nome, "Visitato oggi" in verde con la spunta e "Aggiungi" a capsula. Poi il selettore di sistema "Per data | Per posto". Per data: il mese come titolo (Title 2 bold) e i ricordi (un posto in un giorno) come riquadri bianchi arrotondati 22 con la copertina a mosaico alta 210 pt (una foto, due affiancate, o una grande e due piccole, 2 pt di spazio) e sotto nome (Headline) e "Sabato 5 dicembre · 4 foto". Per posto: griglia a due colonne di quadrati arrotondati 22 con l'ultima foto, nome e numero di foto (una colonna con i caratteri per l'accessibilità). Vuoto: Pulcì col golfo alle spalle (`pulci_napoli`, 220 pt), "Le tue uscite in foto", pulsante principale "Aggiungi foto" e il lucchetto "Restano solo su questo iPhone". Nella barra, accanto a "+", il menu ••• con la nota "Le foto sono solo su questo iPhone…", "Salva una copia in File" e "Riprendi da una copia".

### Pagina di un ricordo e foto a tutto schermo (signature)

Barra vuota come nella scheda del posto; nella pagina il nome intero (Title bold), giorno e numero di foto, e per i posti la riga "Scheda del posto". Griglia a 3 colonne da bordo a bordo con 2 pt di spazio, come Foto; tenendo premuto: Condividi, Modifica posto e giorno, Elimina. Toccando una foto si apre a tutto schermo con uno zoom (iOS 18): fondo nero, comandi in cerchi di vetro scuro (chiudi in alto, condividi, modifica ed elimina in basso) su una sfumatura nera, nome e "Sabato 5 dicembre · 2 di 4" al centro. Si scorre di lato, si ingrandisce con due dita o un doppio tocco, si chiude trascinando in basso; un tocco nasconde i comandi.

### Nuovo ricordo (signature)

Foglio in elenco raggruppato: striscia delle foto (76 pt, angoli 12) che si riempie mentre vengono copiate, "Dove" e "Quando". Il posto è già scelto e il perché è scritto sotto il nome: "Le foto sono state scattate qui vicino", "Ci sei stato quel giorno", "Era in calendario quel giorno". Il giorno è quello dello scatto; se le foto sono di giorni diversi compare "Usa la data di ogni foto". "Dove" apre l'elenco con ricerca: Suggeriti, I tuoi itinerari, In giro per Napoli, Tutti i posti. In fondo sempre la nota: le foto restano solo su questo iPhone, gli originali in Foto.

### Icona

Pulcinella sorridente che ti accoglie con la mano tesa, davanti al Vesuvio e al golfo al tramonto, su fondo bianco: immagine fornita dal team. Una sola versione, anche in modalità scura.

### Pulcì che chiede il 5 (signature)

A tutto schermo, senza scorrere: in alto saluto, data e serie; dietro tutta la pagina un cielo (azzurro chiaro che sfuma nel fondo, blu notte in modalità scura); in basso il disegno di Napoli (`home_sfondo`: nuvole, cupola, Vesuvio, Castel dell'Ovo) da bordo a bordo, appoggiato sulla tab bar. Pulcì a mezzo busto, grande quanto lo spazio libero (fino al 94% della larghezza), con il busto che sfuma sopra la cupola e il Vesuvio (al 62% dell'altezza del disegno). Il fumetto "Dammi il 5 e scopriamo posti nuovi!" in basso a destra, con la punta verso la mano; dopo il primo 5 "Ancora un 5? Ti faccio vedere altri posti." Nessun pulsante visibile: **la mano è il pulsante** (cerchio invisibile di circa 115 pt sul palmo, etichetta VoiceOver "Batti il 5 a Pulcì"). **Il corpo resta fermo, si muove solo la mano**: ogni due secondi e mezzo si spinge due volte verso di te (cresce dal polso del 6% e del 4%), come per invitarti, e i trattini gialli del disegno si accendono e si allontanano un poco. Al tocco la spinta è più forte (16%), partono i raggi, vibrazione forte, poi Scopri si apre con uno zoom che parte dalla mano. La mano cresce sempre dal polso, così copre il disegno sotto e non si vedono bordi doppi. Con Riduci movimento: fermo, resta solo la vibrazione.

## Do's and Don'ts

### Do:

- Do usare componenti e gesti di sistema prima di qualsiasi controllo su misura.
- Do dire sempre dove finiscono le foto della persona ("Restano solo su questo iPhone") e che gli originali restano in Foto.
- Do provare ogni schermata in chiaro e in scuro: i colori nuovi vanno in `Theme` con le due varianti (`Color(light:dark:)`).
- Do usare gli stili di testo di sistema e verificare ogni schermata con il testo più grande: dove le colonne non bastano, le righe passano in colonna (ora sopra, testo intero sotto) invece di troncare.
- Do mettere velatura e vetro scuro sotto ogni testo che sta sopra una foto.
- Do mostrare "Look Around · Mappe" quando l'immagine arriva da Apple Mappe.
- Do offrire "Annulla" dopo ogni gesto che toglie qualcosa, invece di chiedere conferma prima.
- Do far parlare Pulcì in prima persona, con frasi brevi.

### Don't:

- Don't mettere etichette sopra i titoli: il titolo parla da solo, i dettagli vanno sotto.
- Don't usare il vetro come decorazione su superfici piatte senza una funzione di controllo.
- Don't usare emoji al posto delle icone: solo SF Symbols.
- Don't nascondere la tab bar scorrendo.
- Don't inventare foto dei luoghi: foto vere con licenza, poi Look Around, poi grafica di categoria.
