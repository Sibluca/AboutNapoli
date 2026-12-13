# Ridisegno About Napoli: piano a fasi

Per riprendere il lavoro (anche in una conversazione nuova) leggi, in quest'ordine:
`PRODUCT.md` (decisioni di prodotto), `DESIGN.md` (sistema visivo costruito), questo file.
Regola fissa: **non togliere né cambiare funzioni**, solo il design e le funzioni nuove richieste.
Guida: Human Interface Guidelines di Apple. Lo schizzo su carta del team definisce Home, Scopri e scheda del posto.

## Fase 1: Fondamenta e Home (fatta, 5 dicembre 2026)

- Tolta la schermata di benvenuto: l'app apre la Home.
- Tab bar sempre visibile con 4 schede: Home, Mappa, Ricordi, Calendario (`RootView`).
- Home (`Views/Home`): saluto, data, serie (apre i Traguardi), Pulcì con fumetto e "Batti il 5"
  (itinerario dai salvati o giro pronto sui gusti), carosello dei posti di oggi con zoom verso Scopri.
- Immagini dei luoghi: `photo_<id>` negli asset, poi Look Around di Apple Mappe in cache, poi grafica di categoria (`PlaceArtwork`).
- Pulcì: illustrazione in alta risoluzione fornita dal team; in Home la versione a mezzo busto (5 dicembre), ferma tranne la mano, che è il pulsante del batti il 5.
- Mappa e Calendario ospitano per ora le funzioni di prima; Ricordi mostra lo stato vuoto.

## Fase 2: Scopri, scheda del posto, Traguardi (fatta, 5 dicembre 2026)

Fatto: navigazione condivisa (`Services/AppNavigation.swift`: schede, pagine e zoom); Scopri con card, ✕/♥ e trascinamento;
scheda del posto come pagina (zoom dalla card) e come foglio (`PlaceDetailSheet`) dove serve; Traguardi (`Views/Achievements`)
al posto del vecchio profilo; i salvati restano nella scheda Mappa (toast "Vedi" e Traguardi portano lì).
Piano originale:

- **Scopri** in stile Tinder ma con il nostro design: immagine grande al centro, sotto nome e breve descrizione,
  pulsanti ✕ e ❤ e trascinamento (destra salva, sinistra scarta). In alto a destra il cerchio dei Traguardi.
  Restano: barra a 3 segmenti, "Altri posti per oggi", suggerimenti sui gusti (la schermata "Fatto per oggi" è stata poi tolta, vedi sotto). Togliere le etichette sopra i titoli.
- **Scheda del posto** aperta toccando l'immagine (zoom): in alto la foto in piccolo, nome, breve descrizione con posizione,
  "Dove si trova" (mappa che apre Apple Mappe), "Portami lì" (a piedi, con i mezzi), la storia secondo le HIG.
  Restano: Look Around, "Sono qui!", Salva.
- **Traguardi**: badge raggiunti e da fare, serie, posti scoperti (sostituisce il profilo a schermo intero).

## Fase 3: Mappa (fatta, 5 dicembre 2026)

Fatto: `Views/Map` con `PlacePinMap` (pallini salvati e visitati, riquadro foto, centratura), filtri in vetro, selettore Mappa | Elenco;
`SavedListView` al posto della vecchia scheda Salvati (itinerari su fila orizzontale, salvati, in calendario, menu •••, calendario);
la stessa mappa nei Traguardi. Da correggere nei dati: il Museo di Pietrarsa in `places.json` ha coordinate nel porto (40.8263, 14.288).
Piano originale:

Apple Mappe con salvati e visitati: pallini di due colori. Tocco sul pallino: compare un riquadro con la foto;
tocco sulla foto: scheda del posto. Lista dei salvati e itinerari di Pulcì restano raggiungibili.

## Fase 4: Calendario (fatta, 5 dicembre 2026)

Fatto: `Views/Calendar` con `MonthGrid` (mese pulito, pallini per giorno), agenda del giorno scelto (scorri per Togli o Sposta),
"Eventi in arrivo", foglio "+" (`AddToCalendarSheet`) e "Quando ci vai?" riutilizzabile (`ScheduleForm`).
Modello `CityEvent` (giorno e ora fissi, da `Resources/events.json`, oggi vuoto finché non si decide la fonte) e `ScheduledEvent`.
Calendario dell'iPhone (`PhoneCalendar`, accesso completo, scelto dal team): le uscite finiscono nel calendario «About Napoli»,
si aggiornano se le sposti e spariscono se le togli; all'avvio e quando arriva il permesso si recuperano quelle rimaste solo nell'app.
Tutte le schermate passano da `CalendarActions` (calendario dell'app, promemoria, iPhone). Negli eventi della scheda del posto: "Prossimi appuntamenti".
Da decidere: da dove arrivano gli eventi (Comune, siti dei musei, inserimento del team).

## Fase 5: Ricordi (fatta, 5 dicembre 2026)

Fatto: modello `PhotoMemory` (file, posto o itinerario, giorno) e `MemoryFiles` (copie HEIC da 2800 px e miniature da 600 px
in Application Support/Ricordi, solo sul telefono). Selettore delle foto di sistema senza permesso alla libreria.
"Nuovo ricordo" propone posto e giorno da soli (`MemorySuggester`: posizione dello scatto entro 350 m, visite e calendario di quel giorno);
la posizione serve solo al suggerimento e non viene salvata. Scheda Ricordi per data e per posto, "Da ricordare" (visite senza foto),
pagina del ricordo a griglia, foto a tutto schermo (scorri, pizzica, trascina giù, condividi, modifica, elimina),
"I tuoi ricordi" nella scheda del posto, "Aggiungi foto del giro" negli itinerari. All'avvio `MemoryActions.tidyUp` toglie
ricordi senza file e file senza ricordo. Le foto restano nei backup dell'iPhone (iCloud o computer) come gli altri dati dell'app.

## Fase 6: Pulcì e rifiniture (fatta, 5 dicembre 2026)

Fatto: **modalità scura** (tolto il chiaro forzato; `Theme` con colori che si adattano, arancio e verde più chiari al buio per il contrasto);
**ultime schermate portate sul sistema** (itinerario senza etichetta sopra il titolo, storia del posto, chiusure e pulsanti di sistema;
tolti i pulsanti a pillola, la ✕ da 28 pt e le etichette del vecchio mockup); **accessibilità** (testo a dimensione fissa → stili di sistema,
bersagli da 44 pt per ••• e calendario, oggi sempre bianco nel cerchio arancio); **icona** (poi sostituita dal logo fornito dal team: Pulcinella con il Vesuvio);
**App Store** (categoria Viaggi, crittografia dichiarata, testi e privacy in `APP-STORE.md`); **coordinate** (31 posti corretti con
Apple Mappe, Pietrarsa compresa; gli altri da controllare in `COORDINATE.md`).
Pose di Pulcì: dal team sono arrivati Pulcì con la lente (`pulci_search`), in cima all'itinerario dopo il 5, e Pulcì che esulta
(`pulci_celebrate`), nelle card degli itinerari in Mappa → Elenco; poi Pulcì con la pergamena (`pulci_story`, storia del posto),
con la sveglia (`pulci_reminder`, grande con il fumetto in "Quando ci vai?", che ora si apre sempre a tutta altezza) e col golfo
(`pulci_napoli`, Ricordi vuoti; scacchiera stampata tolta con `Tools/pulci-dechecker.swift`). Per il resto si usa ancora `pulci`
(`pulci_tip` resta facoltativa).
Tolta su richiesta la schermata "Fatto per oggi" (`DoneForTodayView`): finiti i 3 posti Scopri continua con altri posti
(l'8 dicembre sono stati tolti anche il messaggio e la capsula "Fatto per oggi", vedi Fase 7). Le miniature dei posti ora mostrano la foto vera
ovunque (`PlaceThumbnail`): calendario ed eventi, itinerari (card e foglio), salvati, traguardi, "Quando ci vai?", ricordi.
Itinerari vicini e filtri: i giri non prendono più tutti i salvati di una zona (prima anche 18 tappe e tratti in auto
di mezz'ora) ma partono da un posto e aggiungono la tappa più vicina che rispetta i filtri (`ItineraryPreferences`: a piedi
o mezzi/auto, 5/10/20 min tra le tappe, un paio d'ore/mezza giornata/giornata; di base a piedi, 10 min, mezza giornata).
Pulsante "Filtri" in "Pulcì ti propone" e nel foglio dell'itinerario, che si rifà subito. Mappe: la griglia al posto della
mappa veniva dalla connessione assente (errori -1009 nei log): ora c'è l'avviso offline e la mappa si ricarica quando la
rete torna; mappe piatte con solo le fermate dei mezzi, pallini senza ombra, mappa dell'itinerario a tutto schermo e
"Dove si trova" da spostare e ingrandire con le dita.
Corretto uno stallo: con tante foto insieme (itinerario da 18 tappe) le decodifiche HEIC occupavano tutto il pool di Swift
Concurrency e restavano ferme (icone al posto delle foto, mappa a quadretti). Ora passano da `ImageDecoding`, una coda propria.

## Fase 7: dopo la revisione (fatta, 8 dicembre 2026)

Richieste del team dopo il resoconto su problemi e idee, una alla volta e provate nel Simulatore.
- **Scheda del posto**: tolti "Guardati intorno" (Look Around) e "Sei qui?": le visite si segnano solo con la posizione
  (più avanti un breve video introduttivo all'installazione lo spiegherà). Tre pulsanti tondi: auto, "Portami lì" a piedi
  al centro (più piccolo di prima), mezzi. "Gemma nascosta" si tocca e spiega cosa vuol dire. **Informazioni utili** per
  ogni posto (`PlaceInfo` in `places.json`): orari in sintassi OpenStreetMap con "aperto ora" (`OpeningHours`), chiusure,
  biglietto o ingresso libero, prenotazione, accessibilità, sito e telefono, con fonte (sito ufficiale, OpenStreetMap o la
  natura del posto) e mese del controllo; quello che manca rimanda alla scheda di Apple Mappe, usata solo se è davvero il
  posto (`MapsLauncher.isSamePlace`). In alto: sfumatura sotto la barra, nome nella barra scorrendo, un solo credito della foto.
- **Mappa**: ricerca su tutti i posti e "Vicino a me" (foglio con i posti entro 1,2 km e pallini sulla mappa); i filtri
  Salvati e Visitati sono diventati icone con il numero a sinistra.
- **Annulla** (come Mail e Foto) dopo uno scarto o un "Mi piace" in Scopri, "Rimuovi dai salvati" e il cuore tolto nella
  scheda: tornano scelta, salvataggio, posti di oggi e uscita in calendario con promemoria (`CalendarActions.restore`).
- **Niente limiti**: tolta ovunque la scritta "Fatto per oggi" (messaggio in Scopri, Home, capsula sul carosello) e il
  titolo "Posti in più"; dalla Home si apre Scopri anche dopo i 3 posti.
- **Traguardi**: serie sugli ultimi 7 giorni (prima la settimana da lunedì: "5 giorni di fila" con una sola spunta);
  "La tua Napoli", la mappa delle 16 zone che si colorano con le visite al posto della griglia dei badge (forme calcolate da
  `Tools/zone-shapes.py` con la costa di OpenStreetMap, in `zones.json`); le collezioni in elenco con il conto sempre visibile.
- **Mappe piccole**: le tappe sono inquadrate con più spazio in basso, così il logo di Mappe non copre i loro nomi.
- **Dati**: 7 posti nuovi per riequilibrare (sapori da 7 a 10: Antica Pizzeria da Michele, Pizzeria Brandi e la Margherita,
  Gragnano città della pasta; verde da 8 a 13: Villa Comunale, Giardini del Molosiglio, Monte Faito, Giardini Ravino, più il
  Parco del Poggio passato da panorami a verde); 243 posti. Foto nuova per il Mercato di Antignano. Eventi: 12 con data certa
  fino a ottobre 2027 in `events.json` ("Prossimi appuntamenti" ora compare).
- **Ricordi**: "Salva una copia in File" e "Riprendi da una copia" (`MemoryBackup`): iCloud richiede l'account sviluppatore.
- **Novità**: "Sto girando" negli itinerari (tappe da spuntare, quanto manca alla prossima, scatto al volo con le due
  fotocamere, `QuickShotCamera`); Siri e Comandi rapidi "Dammi un giro vicino a me con About Napoli" (`AppShortcuts`);
  con la pioggia Pulcì propone solo posti al chiuso (`NaplesWeather`, Open-Meteo); la cartolina del giro con le tue foto,
  da condividere (`PostcardView`).
- **Da fare ancora**: foto per Mercato dei Vergini, Casa di Totò, Cimitero delle 366 Fosse (su Commons non c'è nulla di
  libero) e per i murales (diritto d'autore: si possono solo fotografare con il permesso dell'artista); altri posti di sapori e
  verde in attesa di foto: Antica Pizzeria Port'Alba (solo una foto minuscola), Scaturchio, Borgo Sant'Antonio Abate (foto
  troppo ritoccata), Sentiero dei Fortini a Capri, Parco Viviani. Lo scatto al volo va provato su un iPhone vero (il Simulatore
  non ha fotocamere) e il comando di Siri dalla voce.

- **Correzioni del 9 dicembre**: Pulcì con il telefono (`pulci_tip`) in tutti i suggerimenti (Scopri, Elenco, mappa vuota);
  il disegno di Napoli dietro Pulcì nella Home; le miniature senza foto vera usano Look Around (prima restava l'icona) e Largo
  Maradona ha la foto della targa; la Mappa si apre sul centro di Napoli e non su tutta la Campania (si allarga solo se ci
  sono soltanto posti fuori città); la cartolina ha la mappa vera di Apple Mappe con il percorso, e le foto sono polaroid
  appoggiate sul bordo della mappa invece di quattro foto giganti.
- **Funzioni invertite (9 dicembre)**: la Home è a tutto schermo con solo il saluto e Pulcì davanti al golfo; il 5 apre
  Scopri (zoom dalla mano). "I posti di oggi" passa in cima a Mappa → Elenco al posto di "Pulcì ti propone": toccando un
  posto Pulcì propone un giro che parte da lì (`PulciItineraries`, oggi `ItineraryPlanner.variedItinerary(startingAt:)`); i filtri
  restano nel foglio del giro, l'avviso di pioggia va sopra i posti di oggi. "Vai a Scopri" dagli stati vuoti apre
  direttamente Scopri (`AppNavigation.openDiscover`).
- **Generatore di giri (9 dicembre)**: "I posti di oggi" nell'Elenco proponeva sempre lo stesso giro (restava un solo
  posto e le tappe erano sempre le più vicine) e il carosello era fermo. Ora è "Pulcì ti prepara un giro": A sorpresa o
  Vicino a me, Filtri, sei posti di partenza che cambiano a ogni visita, tappe pescate tra le tre più vicine, "Un altro
  giro" anche nel foglio. Il testo del permesso della posizione dice anche dei giri vicino a te. I posti del giorno
  restano in Scopri.
- **Pervinca al posto dell'arancio (10 dicembre)**: la tinta interattiva diventa pervinca #5650D9 (di sera #7D7BF5),
  tra l'azzurro e il viola; il 20% passa a lavanda + azzurro del mare #1667B8 (eventi, giorni del programma, pallini
  "Vicino a me"). L'arancio resta solo nella fiamma della serie di giorni.
- **Colori dalla scena di Discover, regola 70/20/10 (10 dicembre)**: 70% cielo (fondo lavanda #ECEBFA e riquadri
  bianchi di giorno, blu notte #0B1030 e #171D45 di sera), 20% Vesuvio (lavanda #E0DEF6 per chip e consigli, pervinca
  #4F55C4 per eventi e giorni del programma), 10% terracotta #B34A22 (tinta interattiva). Liste e fogli di sistema
  ricolorati con `themedList()`. Contrasti del testo ≥ 4,5:1.
- **Calendario nell'Elenco, quattro schede (10 dicembre)**: la scheda Calendario è stata tolta e le sue funzioni sono
  nell'Elenco: "In programma" (uscite giorno per giorno, Sposta/Togli/A piedi, Aggiungi, uscite passate), "Eventi in
  arrivo" e l'interruttore "Calendario dell'iPhone". Tolta la griglia del mese (`MonthGrid`, `CalendarTab`). Ordine della
  tab bar: Discover, Elenco, Mappa, Ricordi. Ordine dell'Elenco: Pulcì ti prepara un giro, Salvati, In programma,
  Eventi in arrivo, Calendario dell'iPhone.
- **Discover e cinque schede (10 dicembre)**: la Home si chiama Discover e diventa il disegno dei mockup del team (giorno e
  notte secondo l'aspetto dell'iPhone), con la mano di Pulcì che si muove come prima; la scena è ricavata dai mockup
  (`Tools/home-scene.py`). Mappa ed Elenco sono due schede (5 in tutto): Discover, Mappa, Elenco, Ricordi, Calendario.
  I vecchi strati `pulci_home_*` e `home_sfondo` sono stati tolti.
- **Salvati raggruppati (9 dicembre)**: l'elenco piatto di 116 posti diventa "Per zona | Per tipo", con un riquadro per
  gruppo (tre foto, nome, quanti sono) che si apre con un tocco; i gruppi più pieni in cima, il primo già aperto, 4 posti
  e "Mostra tutti". Le righe e le loro azioni (calendario, •••) sono le stesse di prima.
- **Pulcì in volo tolto (9 dicembre)**: il disegno base `pulci`, di stile diverso dagli altri, non è più nel progetto né
  nella presentazione; `PulciMascot` non ha più la posa `.highFive` (mai usata) e senza disegno mostra un segnaposto.

## Aperti

- Posa di Pulcì per la festa se il team la disegna (il suggerimento ora c'è: Pulcì con il telefono).
- Coordinate da controllare a mano: elenco in `COORDINATE.md`.
- App Store: firma, URL di privacy e supporto, screenshot da 6,9" (elenco in `APP-STORE.md`).

## 500 posti (in corso, dal 6 dicembre 2026)

Obiettivo del team: 500 tra posti ed eventi, scelti con criterio (una storia, qualcosa di vero da vedere o da fare), ognuno con una
foto bella e coerente con i toni dell'app. Si procede a lotti di zona, con una pausa dopo ciascuno.

- **Lotto 1, centro storico, Toledo e porto (fatto)**: 52 posti nuovi (da 112 a 164) e foto per 101 posti, compresi 49 che c'erano già.
  Scartati con motivo: doppioni (Porta Nolana è già nel Mercato di Porta Nolana; Ospedale degli Incurabili nella farmacia; Santi
  Severino e Sossio nel Chiostro del Platano), chiese chiuse o senza nulla da vedere (Sant'Agostino alla Zecca, Gesù Vecchio, Santa Marta…),
  posti senza una foto libera all'altezza (Teatro Nuovo, stazione Salvator Rosa), chiese "qualunque" per chi visita (Spirito Santo,
  San Domenico Soriano), piazze già coperte da altri posti (Municipio). Murales di Jorit e Largo Maradona: niente foto per il diritto d'autore, restano con Look Around.
- **Lotto 2, Sanità, Capodimonte e Vomero (fatto)**: 11 posti nuovi (da 164 a 175) e foto per 21 posti che c'erano già
  (132 foto in tutto). Nuovi: Basilica della Sanità, San Severo alla Sanità (con il «Figlio velato» di Jago), Battistero di San
  Giovanni in Fonte, Museo dei Pellegrini, Villa La Santarella, Funicolare Centrale, San Gennaro ad Antignano, ponte romano di
  Salvator Rosa, Cimitero degli Inglesi, Eremo dei Camaldoli, Suor Orsola Benincasa. Le zone sono già coperte bene dai posti
  esistenti: il resto delle voci trovate (decine di palazzi e chiese) non ha nulla da vedere per chi visita.
- **In attesa di una foto**: posti scelti ma senza una foto libera all'altezza. Se il team li fotografa (foto vostre, nessun
  credito da citare) si aggiungono subito: Il Cartastorie (archivio del Banco di Napoli), Museo di Anatomia Umana, Borgo
  Sant'Antonio Abate, Ponti Rossi, Teatro Nuovo, stazione Salvator Rosa. Senza foto restano anche, tra quelli che c'erano già,
  Mercato dei Vergini, Casa di Totò e Cimitero delle 366 Fosse (mostrano Look Around). Il Mercato di Antignano ha la sua foto
  dall'8 dicembre 2026.
- **Lotto 3, Chiaia, Posillipo e Pizzofalcone (fatto)**: 12 posti nuovi (da 175 a 187) e foto per tutti i 24 posti che
  c'erano già (168 foto in tutto). Nuovi: Teatro Sannazaro, Gran Caffè Gambrinus, Piazza dei Martiri, Castello Aselmeyer e
  Villa Ebe di Lamont Young, chiesa anglicana di via San Pasquale, il diavolo di Mergellina (Santa Maria del Parto), Villa
  Volpicelli (Palazzo Palladini di «Un posto al sole»), Museo artistico industriale, Santa Maria della Catena (tomba
  dell'ammiraglio Caracciolo), Fontana della Sirena, Santa Lucia a Mare. Per il Monte Echia la foto è il dipinto di Oswald
  Achenbach (1875), perché il belvedere oggi è coperto dai cantieri: da sostituire con una foto quando riapre.
- **Lotto 4, Campi Flegrei con Fuorigrotta e Bagnoli (fatto)**: 8 posti nuovi (da 187 a 195) e foto per tutti i 13 posti
  flegrei che c'erano già (189 foto in tutto). Nuovi: Monte Nuovo, Duomo di Pozzuoli e il tempio di Augusto, Sacello degli
  Augustali, spiaggia di Miliscola, Città della Scienza, Mostra d'Oltremare, Arco Felice, stadio Maradona. Per la Piscina
  Mirabilis la foto è un'albumina del 1890 (pubblico dominio, ritagliata dalla scansione): l'unica foto moderna libera è di
  un autore che aggiunge condizioni alla licenza, come quella della Vigna di San Martino, sostituita anche lei.
  Scartati: Solfatara (chiusa dal 2017), porto di Pozzuoli, lago Lucrino, Monte di Procida (poco di specifico da vedere).
- **In attesa di una foto (lotto 4)**: Stadio di Antonino Pio, Grotta della Dragonara, Villa Avellino, Cento Camerelle,
  Montagna Spaccata: su Commons ci sono solo busti, piante del Settecento o vecchie foto in bianco e nero.
- **Area allargata (7 dicembre 2026, deciso dal team)**: Vesuvio e isole, Caserta esclusa. Nuove zone in `Zone.swift`:
  `ercolano`, `vesuvio`, `pompei`, `procida`, `ischia`, `capri` (piccole, perché gli itinerari sono a piedi).
- **Lotto 5, area vesuviana (fatto)**: 14 posti nuovi (da 195 a 209), tutti con foto. Ercolano e Miglio d'Oro: scavi di
  Ercolano, Villa Campolieto, Villa Favorita, Reggia di Portici. Vesuvio: il cratere (sentiero del Gran Cono), Osservatorio
  Vesuviano, Villa delle Ginestre. Pompei e dintorni: scavi, Villa dei Misteri, Santuario, Villa di Poppea a Oplontis, Villa
  Regina e Antiquarium di Boscoreale, ville di Stabia, Reggia di Quisisana. In attesa di foto: MAV di Ercolano (solo foto
  dell'esterno), Museo del corallo Ascione in Galleria Umberto (foto solo con licenza GFDL).
- **Lotto 6, le isole (fatto, 8 dicembre 2026)**: 27 posti nuovi (da 209 a 236), tutti con foto (230 foto, 33 MB).
  Procida: Marina Corricella, Terra Murata e l'abbazia di San Michele, Palazzo d'Avalos (l'ex carcere), Vivara, Chiaiolella.
  Ischia: Castello Aragonese, Giardini La Mortella, Villa Arbusto e la Coppa di Nestore, Chiesa del Soccorso, Sant'Angelo,
  Baia di Sorgeto, Monte Epomeo, Maronti. Capri: Piazzetta, Giardini di Augusto e Via Krupp, Faraglioni, Grotta Azzurra,
  Villa Jovis, Villa San Michele, Monte Solaro, Arco Naturale, Certosa, Faro di Punta Carena, San Michele e il pavimento di
  maiolica, Scala Fenicia, Villa Lysis, Casa Rossa. Esclusa Casa Malaparte (architettura del 1938, ancora protetta).
- **Eventi con data certa (fatto, 8 dicembre 2026)**: 12 appuntamenti fino a ottobre 2027 in `events.json`.
- **Itinerari realistici fuori città (fatto, 7 dicembre 2026)**: un tratto tra tappe a più di 2 km in linea d'aria diventa
  "con i mezzi o in auto" (circa 25 km/h più 10 minuti), tratteggiato sulla mappa e collegato al percorso in Apple Mappe;
  gli itinerari in città restano come prima.
- Strumenti: `Tools/wiki-fetch.py` (appunti da Wikipedia), `Tools/commons-search.py` (foto libere), `Tools/photo-grade.swift`
  (colori), `Tools/coords.swift` (coordinate con Apple Mappe). I testi sono scritti con parole nostre.
