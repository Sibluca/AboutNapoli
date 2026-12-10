# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

Chi visita Napoli e chi ci vive, allo stesso modo: turisti di pochi giorni che cercano posti fuori dalle guide, e napoletani o residenti che vogliono riscoprire la città nel tempo libero. I testi restano neutri e adatti a entrambi (niente "benvenuto in città", niente gergo da residente). Chiunque deve poterla scaricare dall'App Store e usarla senza account.

## Product Purpose

About Napoli fa scoprire luoghi (e appuntamenti con data certa) di Napoli, dei Campi Flegrei e dell'area vesuviana e delle isole (Procida, Ischia, Capri) poco conosciuti, li fa salvare con un gesto, li organizza in itinerari di posti vicini (con filtri: a piedi o con i mezzi, distanza tra le tappe, tempo) e in calendario, e tiene traccia di dove si è stati davvero (visite rilevate con la posizione, zone che si colorano sulla mappa dei Traguardi, collezioni, foto ricordo). Successo: la persona torna ogni giorno per i suoi posti del giorno, esce davvero a visitarli e conserva il ricordo nell'app.

## Positioning

Una guida con un personaggio: Pulcì, un Pulcinella stilizzato, propone ogni giorno pochi posti scelti sui gusti della persona, chiede il "batti il 5" per aprire Scopri, prepara un itinerario dal posto che scegli e festeggia i progressi. Scoperta a gesti (scorri per salvare o scartare), non un elenco da consultare.

## Operating Context

Uso in mobilità, spesso per strada, con una mano e luce variabile; momenti brevi (i 3 posti del giorno) e momenti di pianificazione (calendario, itinerari). Le indicazioni partono sempre da Apple Mappe.

## Capabilities and Constraints

- App iOS nativa in SwiftUI, SwiftData, MapKit, CoreLocation; deployment target iOS 17.
- 243 luoghi reali (obiettivo 500, scelti uno per uno: solo posti con qualcosa di vero da vedere o da fare) in `AboutNapoli/Resources/places.json` (titolo, categoria, zona, durata, riassunto, storia, coordinate, gemma nascosta, informazioni utili con fonte e data del controllo).
- Funzioni da non togliere né cambiare: 3 posti al giorno e serie di giorni (finiti i 3 si continua con altri posti, senza schermata di fine né messaggi di limite); "Mi piace"/"Passo" anche trascinando, con "Annulla"; suggerimenti sui gusti; scheda del posto con mappa, auto / "Portami lì" a piedi / mezzi, informazioni utili, storia, Salva; salvati in lista e su mappa; ricerca e "Vicino a me"; itinerari di Pulcì con "Sto girando" e cartolina; "Quando ci vai?" con promemoria il giorno prima; visite rilevate entro 150 m solo con la posizione; mappa delle zone e collezioni nei Traguardi.
- Tolti su richiesta del team (8 dicembre 2026): "Guardati intorno" (Look Around nella scheda), "Sei qui?"/"Sono qui!" (le visite si segnano solo con la posizione; più avanti un breve video introduttivo lo spiegherà), ogni scritta "Fatto per oggi".
- Navigazione decisa: tab bar sempre visibile con 4 schede (Discover, Elenco, Mappa, Ricordi; il calendario è dentro l'Elenco); niente schermata di benvenuto all'apertura.
- Eventi: per ora scelti dal team, solo con date certe (feste e ricorrenze), in `events.json`, da aggiornare ogni anno. Il modello dati prevede eventi e luoghi con giorno e ora fissi, che entrano da soli nel calendario del telefono quando cambia il calendario dell'app.
- Foto ricordo: solo sul telefono, nella memoria dell'app, collegate al posto (o all'itinerario) e alla data. Nessun server, nessun account. Si perdono se si cancella l'app, a meno di salvarne una copia in File dal menu ••• dei Ricordi (e riprenderla dopo).
- Nessun backend: tutto resta sul dispositivo. Le uniche richieste in rete sono le mappe e le schede di Apple e il meteo del centro di Napoli (Open-Meteo, senza la posizione della persona).

## Brand Commitments

- Nome: About Napoli. Lingua: italiano.
- Mascotte: Pulcì, Pulcinella stilizzato (cappello bianco a cono, maschera nera, camiciotto bianco con bottoni neri). Parla a schermo, in prima persona, con frasi brevi e calde ("Dammi il 5 e scopriamo posti nuovi!").
- Colore di marca: pervinca `#5650D9`, tra l'azzurro e il viola (prima arancio mattone `#C4552B`, poi terracotta `#B34A22`), dentro la palette 70/20/10 presa dalla scena di Discover: cielo lavanda / blu notte, lavanda e azzurro del mare, pervinca.

## Evidence on Hand

- Illustrazioni di Pulcì fornite dal team, una per posa: Home (in tre strati, batte il 5), telefono, lente, pergamena, sveglia, festa, golfo. Il primo disegno (Pulcì in volo, asset `pulci`) è stato tolto perché di stile diverso dagli altri.
- Foto dei luoghi vere, da Wikimedia Commons con licenza libera e autore citato, colori adattati ai toni dell'app (`Tools/photo-grade.swift`). Mai foto inventate o generate. Dove manca una foto libera e bella l'immagine viene da Look Around di Apple Mappe (con il suo credito) o dalla grafica di categoria. Niente foto di murales o opere recenti (in Italia non c'è libertà di panorama).

## Product Principles

1. Poco ma scelto bene: pochi posti al giorno, mai un catalogo.
2. Dalla scoperta all'uscita vera: ogni posto porta a Mappe, al calendario o a un itinerario.
3. Pulcì accompagna, non interrompe: compare nei momenti chiave e non copre i contenuti.
4. Tutto sul telefono: niente account, niente server, dati e foto della persona restano suoi.
5. Nativo Apple: componenti e gesti di sistema, come previsto dalle Human Interface Guidelines.

## Accessibility & Inclusion

Dynamic Type, VoiceOver con azioni alternative ai gesti di trascinamento, Riduci movimento rispettato (carosello e animazioni), contrasto adeguato all'uso all'aperto.
