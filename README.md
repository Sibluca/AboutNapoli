# About Napoli — SwiftUI

App iOS 17+ in SwiftUI + SwiftData + MapKit + CoreLocation, con 236 posti reali di Napoli, dei Campi Flegrei, dell'area vesuviana e delle isole (Procida, Ischia, Capri) (l'obiettivo è 500, si aggiungono zona per zona: vedi REDESIGN-PLAN.md).

## Come aprirla

1. Estrai lo zip e fai doppio clic su **`AboutNapoli.xcodeproj`** (non aprire la cartella da sola).
2. In alto scegli lo schema **AboutNapoli** e un simulatore iPhone, poi ⌘R.
3. Anteprime: apri un file di una view e premi ⌥⌘↩. Ogni view ha il suo `#Preview` con dati finti
   (`Utilities/PreviewData.swift`, modificatore `.previewEnvironment()`).
4. Se avevi già installato la versione precedente e l'app si chiude all'avvio, cancellala dal simulatore:
   il database è cambiato.

## Cosa fa

- **Lingua**: l'app è in italiano e in inglese. Segue la lingua dell'iPhone; si può scegliere solo per l'app in
  Impostazioni > App > About Napoli > Lingua (la voce compare se sull'iPhone ci sono almeno due lingue). In fondo
  all'Elenco, "Lingua dell'app" apre quella pagina. Testi dell'interfaccia in `Localizable.xcstrings`, permessi in
  `InfoPlist.xcstrings`, frasi di Siri in `AppShortcuts.xcstrings`; i contenuti inglesi di posti ed eventi sono in
  `Resources/places_en.json` ed `events_en.json` (stesso `id`; quello che manca resta in italiano). Le date e gli orari
  di apertura seguono la lingua (`AppLanguage`). Per aggiungere un testo nel codice usare `String(localized:)` o un
  `Text("...")` e aggiungerne la traduzione nel catalogo.
- **Apertura**: niente schermata di benvenuto, si apre direttamente Discover. In basso la **tab bar** sempre visibile con
  quattro schede: Discover, Elenco, Mappa, Ricordi (Liquid Glass su iOS 26 e successivi). Il calendario è dentro l'Elenco.
- **Discover** (la prima scheda, prima si chiamava Home) a tutto schermo: Napoli disegnata con Pulcì davanti al golfo, di
  giorno (cielo azzurro) o di notte (stelle e luna) secondo l'aspetto chiaro o scuro dell'iPhone; in alto saluto, data e la
  serie di giorni su un cerchio bianco (tocca per i Traguardi). Pulcì saluta (fermo, si muove solo la mano) con il fumetto
  "Dammi il 5 e scopriamo posti nuovi!". **Batti il 5 toccando la sua mano** (è lei il pulsante): spinta, raggi, vibrazione
  e, con uno zoom che parte dalla mano, si apre **Scopri**.
- **Scopri** (dal 5 a Pulcì): una card alla volta con foto grande, nome e breve descrizione.
  Trascina a destra o tocca ♥ per salvare, a sinistra o ✕ per passare. In alto la barra dei 3 posti e il trofeo dei **Traguardi**.
  Dopo ogni scelta un messaggio in basso offre **Annulla** (come in Mail e Foto): la card torna indietro e il conto dei posti
  di oggi, il salvataggio e i gusti tornano com'erano.
  Tocca la card per la **scheda del posto**: foto, descrizione, "Dove si trova" (mappa da ingrandire con le dita,
  e sotto "Apri in Mappe" con il percorso pronto), i tre pulsanti per arrivarci (auto, **Portami lì** a piedi, mezzi),
  le **informazioni utili**, la storia e il cuore per salvare.
- **Mappa**: tutti i posti salvati (pallino pervinca con cuore) e visitati (pallino verde con spunta) sulla mappa di Apple.
  Tocca un pallino: la mappa si centra e dal pallino esce la foto; tocca la foto per la scheda del posto.
  In alto **Cerca un posto** (tra tutti i posti dell'app, anche non salvati) e **Vicino a me** (i posti entro 1,2 km, in un
  foglio con la distanza e sulla mappa); a sinistra le icone Salvati e Visitati con il numero, che fanno da legenda e da filtro.
- **Calendario, dentro l'Elenco** (la scheda Calendario non c'è più, 10 dicembre): nell'Elenco, dopo i giri di Pulcì e i Salvati, **In programma**
  (`AgendaSection`) mette le uscite da oggi in poi giorno per giorno ("Oggi · giovedì 10 dicembre", "Mercoledì 16 dicembre"):
  l'ora a sinistra (pervinca i posti, azzurro gli eventi), la **piccola foto del posto**, il nome e, per gli eventi,
  "Fino alle 13:00 · luogo". Si vedono i primi 3 giorni, poi "Mostra tutte le N uscite"; le **uscite passate** restano in
  fondo, chiuse. Ogni uscita si apre sulla scheda del posto e ha il menu ••• (tenendo premuto, lo stesso): **Sposta**,
  **Portami lì a piedi**, **Togli dal calendario**; per gli eventi "Informazioni e biglietti". **Aggiungi** sceglie un
  posto salvato e poi "Quando ci vai?" (giorno e fascia oraria). Gli **eventi a orario fisso** (visite guidate, concerti…)
  si aggiungono con un tocco da "Eventi in arrivo", più in basso nell'Elenco (solo quelli non ancora in programma), o
  dalla scheda del posto. Al posto della griglia del mese c'è questo programma: i giorni si scelgono in "Quando ci vai?".
- **Calendario dell'iPhone**: alla prima uscita aggiunta iOS chiede l'accesso ai calendari. Da lì ogni uscita compare anche nel calendario
  **«About Napoli»** dell'iPhone (con luogo e link ad Apple Mappe), si sposta se la sposti e sparisce se la togli. Si spegne con l'interruttore
  in fondo all'Elenco. Le uscite programmate prima del permesso vengono recuperate da sole.
- **Ricordi**: le foto delle tue uscite, **solo su questo iPhone**. Tocca "+" e scegli le foto (il selettore di sistema non chiede
  il permesso alla libreria): l'app propone già il posto (dalla posizione dello scatto, dalle visite o dal calendario di quel giorno)
  e il giorno dello scatto. Le foto si vedono **per data** (un posto in un giorno: "Cimitero delle Fontanelle · sabato 5 dicembre")
  o **per posto**; un ricordo può essere anche un **itinerario** ("Itinerario alla Sanità") o "In giro per Napoli".
  In cima, "Da ricordare": i posti visitati di recente che non hanno ancora foto. Toccando una foto si apre a tutto schermo:
  scorri, ingrandisci, trascina giù per chiudere, condividi, cambia posto e giorno, elimina (l'originale in Foto resta).
  Le foto si aggiungono anche dalla scheda del posto ("I tuoi ricordi") e dagli itinerari ("Aggiungi foto del giro").
  Sono copiate in Application Support/Ricordi (HEIC, lato lungo 2800 px, più una miniatura): si cancellano se si cancella l'app,
  ma sono nei backup dell'iPhone. Dal menu **•••** della scheda: **Salva una copia in File** (una cartella normale, anche su
  iCloud Drive, con le foto chiamate con giorno e posto e `ricordi.json` con posto, giro e data) e **Riprendi da una copia**,
  che rimette le foto che mancano (`MemoryBackup`). iCloud automatico richiede un account sviluppatore: per ora c'è la copia.
- **Scopri**: ogni giorno Pulcì prepara **3 posti** (la barra a 3 segmenti in cima mostra a che punto sei).
  Prima i posti mai visti, poi quelli passati. L'ordine si adatta ai tuoi gusti: ogni "Mi piace" (+2),
  "Passo" (−1) e visita (+3) pesa sulla categoria. Quando una categoria ti piace molto, la card mostra
  "Ti piacciono i misteri". Il numero di posti al giorno è `DailyPlanner.cardsPerDay`.
- **Finiti i 3 posti**: nessuna schermata di fine e nessun messaggio di limite ("Fatto per oggi" è stato tolto ovunque):
  la serie avanza e Scopri continua da sola con altri posti, senza fine. Il giorno dopo arrivano 3 posti nuovi.
- **Scheda del posto** (tocca la card): foto con un solo credito, "Gemma nascosta" (toccala per sapere cosa vuol dire),
  "Dove si trova" con la mappa, tre pulsanti tondi: **auto**, **Portami lì** a piedi (il più grande), **mezzi** (aprono
  Apple Mappe), le **informazioni utili** (oggi aperto o chiuso, orari, giorni di chiusura, biglietto o ingresso libero,
  prenotazione, accessibilità, sito e telefono, con la fonte e il mese del controllo; quello che manca si rimanda alla
  scheda di Apple Mappe), la storia, "Prossimi appuntamenti", "I tuoi ricordi" e il cuore per salvare. Scorrendo, il nome
  del posto passa nella barra. Togliere il cuore mostra "Tolto dai salvati · **Annulla**", che rimette anche l'uscita
  in calendario. "Guardati intorno" e "Sei qui?" sono stati tolti: le visite si segnano solo con la posizione.
  La scheda cerca il posto in Apple Mappe vicino alle coordinate e la usa solo se è davvero lui (`MapsLauncher.isSamePlace`).
- **Mappa**: la scheda è solo la mappa (ricerca, Vicino a me, Salvati e Visitati).
- **Elenco** (seconda scheda, `ListTab`): dall'alto **Pulcì ti prepara un giro** (una delle funzioni principali, per
  questo è la prima cosa che si vede), poi i Salvati, In programma (vedi sopra), Eventi in arrivo e Calendario dell'iPhone.
  **Pulcì ti prepara un giro**, il generatore di itinerari (`TourGeneratorSection`,
  `PulciItineraries`): scegli **A sorpresa** (posti pescati a caso, più spesso tra le categorie che ti piacciono, uno per
  zona) o **Vicino a me** (i posti più vicini a dove sei; senza permesso della posizione lo chiede, lontano da Napoli dice
  a quanti km sei), e i **Filtri** accanto al titolo. Il carosello mostra sei posti di partenza, scelti di nuovo a ogni
  visita, che scorrono da soli (entrano da destra, restano 3 secondi, escono a sinistra; si fermano con VoiceOver, con
  Riduci movimento o se li scorri a mano). **Tocca un posto e parte un giro da lì**; **Un altro giro** (sotto il carosello
  e in alto nel foglio del giro) ne prepara uno nuovo, che non riparte dagli ultimi posti usati. Le tappe sono vicine ma
  ogni volta diverse: la successiva si pesca tra le tre più vicine (`ItineraryPlanner.variedItinerary`). Poi i
  **salvati, raggruppati**: "Per zona | Per tipo" (come "Per data | Per posto" in Ricordi); ogni gruppo è un riquadro con
  le foto di tre posti, il nome e quanti sono, che si apre con un tocco (il primo è già aperto). Un gruppo aperto mostra i
  primi 4 posti e "Mostra tutti i N"; dentro un gruppo per zona la riga dice il tipo di posto invece di ripetere la zona.
  Ogni posto ha il pulsante **calendario** (apre "Quando ci vai?") e il menu **•••**
  (*La storia del posto*, *Mappa e indicazioni*, *Scegli quando andarci*, *Portami lì a piedi*, *Rimuovi*), uscite in calendario.
  Dopo "Rimuovi" compare "Tolto dai salvati · **Annulla**" per qualche secondo (di più con VoiceOver).
- **Itinerari di Pulcì**: giri con posti **vicini** della stessa zona. Un giro parte da un posto e aggiunge ogni volta la
  tappa più vicina all'ultima che rispetta i filtri, finché c'è tempo: una zona con tanti salvati diventa più giri corti
  ("Un giro breve…", "Mezza giornata…", "Una giornata…"). Bastano 2 tappe. Ogni giro ha tappe in ordine, percorso sulla mappa,
  minuti stimati, **Inizia il giro** e "Aggiungi foto del giro".
- **Sto girando** (da "Inizia il giro"): le tappe da spuntare (restano segnate per la giornata), la prossima con quanto
  manca dal telefono ("a 4 minuti a piedi · 300 m", o "Sei qui"), **Portami lì**, **Fatto, avanti** e **Scatta al volo**:
  un tocco fotografa il posto e subito dopo te con la fotocamera davanti, unite come in BeReal, e la foto va nei Ricordi
  (`QuickShotCamera`; nel Simulatore non c'è fotocamera e il pulsante non compare). Alla fine, o dall'icona in alto, la
  **cartolina del giro**: "Saluti da Napoli", la mappa vera di Apple Mappe con il percorso e le tappe
  numerate, le tue foto delle tappe come polaroid sul bordo basso della mappa (mai quelle con licenza), le tappe e la data,
  1080 × 1350, da condividere (`PostcardView`; senza rete il percorso resta disegnato su carta).
- **Filtri degli itinerari** (in alto nel foglio dell'itinerario):
  *Come ti muovi?* A piedi / Mezzi o auto; *Tra le tappe* fino a 5, 10 o 20 minuti a piedi; *Tempo* un paio d'ore,
  mezza giornata o una giornata. Di base: a piedi, 10 minuti, mezza giornata. Restano sull'iPhone (`ItineraryPreferences`)
  e il giro aperto si rifà subito; se con quei filtri non c'è un giro, Pulcì lo dice e propone di cambiarli.
  Con "Mezzi o auto" le tappe oltre la distanza a piedi si raggiungono con un tratto di al massimo mezz'ora:
  "circa 25 min con i mezzi o in auto · 7 km", tratteggiato sulla mappa, che apre il percorso in Apple Mappe.
  Le soglie sono in `ItineraryPlanner` (`rideMetersPerMinute`, `rideOverheadMinutes`) e `ItineraryPreferences.maxRideMinutes`.
- **Mappe**: quella dell'itinerario si sposta e si ingrandisce con le dita e si apre **a tutto schermo** (pulsante in alto a destra).
  Senza Internet Apple Mappe non scarica la mappa e mostra una griglia: l'app lo dice ("Sei offline…") e quando la
  connessione torna ricarica la mappa da sola (`NetworkMonitor`). Per essere più leggere le mappe sono piatte e dei punti
  di Apple Mappe mostrano solo le fermate dei mezzi; i pallini dei posti non hanno ombra.
- **Visite**: con il permesso della posizione (solo mentre l'app è aperta), quando sei entro 150 m da un posto
  lo segna come visitato (pallino verde sulla Mappa). Le visite si segnano solo così.
- **Traguardi** (dalla serie in Discover o dal trofeo in Scopri): la serie sugli ultimi 7 giorni, numeri (Salvati, Visitati,
  zone Esplorate), gusti; **La tua Napoli**, la mappa delle 16 zone che si colorano di verde man mano che visiti i loro
  posti (piene con 3 posti: "Esploratore"), con i posti visitati sopra, "Napoli" e "Golfo" per l'inquadratura e le
  etichette delle zone sotto (toccane una, o tocca la zona sulla mappa, per vedere a che punto sei); le **Collezioni**
  in elenco, sempre con il conto "4/10" (Prima scoperta, 10 panorami, Tutti i misteri, 5 posti per le altre categorie,
  Napoletano onorario con 25 posti); i posti scoperti in elenco.
- **Siri e Comandi rapidi**: "Dammi un giro vicino a me con About Napoli" (o "About Napoli, dammi un giro vicino a me",
  "Pulcì, dammi un giro con About Napoli"…) apre Discover con il giro a piedi che comincia più vicino a te; senza posizione,
  il solito giro di Pulcì (`AppShortcuts.swift`). Le frasi devono contenere il nome dell'app: lo chiede Siri.
- **Meteo**: se a Napoli piove o sta per piovere, l'Elenco lo dice sopra il generatore di giri e i giri sono fatti solo di posti al
  chiuso (`info.indoor`): musei, chiese, catacombe, sotterranei. Dati di Open-Meteo (CC BY 4.0, citato sotto l'avviso), chiesti sempre per il centro
  di Napoli: la posizione della persona non esce dal telefono (`NaplesWeather`). Il piano gratuito di Open-Meteo è per usi
  non commerciali: se l'app diventa commerciale serve il piano a pagamento, o WeatherKit con l'account sviluppatore.
  Nel Simulatore si prova la pioggia avviando l'app con `-forceRain YES` (solo nelle build di debug).
- **Promemoria**: una notifica il giorno prima di ogni uscita (se le notifiche sono consentite).

## Aspetto, icona e App Store

- L'app segue l'aspetto del telefono, **chiaro o scuro**. I colori stanno tutti in `Theme/Theme.swift`.
- **Icona**: Pulcinella con il Vesuvio e il golfo, immagine fornita dal team, in `Assets.xcassets/AppIcon.appiconset` (1024 × 1024, senza trasparenze; la stessa anche in modalità scura).
- **App Store**: testi, privacy e cose da fare in [APP-STORE.md](APP-STORE.md).
- **Coordinate dei posti**: controllate con Apple Mappe, quelle corrette e quelle da verificare in [COORDINATE.md](COORDINATE.md);
  per ripetere il controllo `swift Tools/coords.swift AboutNapoli/Resources/places.json risultato.tsv`.

## Immagini

Per ogni luogo l'app usa, in ordine: la foto `photo_<id>` negli asset, la foto `Resources/Photos/photo_<id>.heic`
(da Wikimedia Commons, con il credito), una vista **Look Around** di Apple Mappe vicino alle coordinate (salvata nella cache
del telefono, con la scritta "Look Around · Mappe"), la grafica della categoria.

### Foto dei posti (Wikimedia Commons)

La foto di un posto compare in grande (card, carosello, scheda) e in piccolo ovunque il posto sia in un elenco
(`PlaceThumbnail`): salvati, calendario, eventi, itinerari, traguardi, ricordi. Senza foto vera si usa Look Around come nella
scheda; l'icona della categoria resta solo se manca anche quello.

- Solo licenze libere che permettono l'uso anche commerciale e le modifiche: pubblico dominio, CC0, CC BY, CC BY-SA, FAL.
  Mai NC o ND. Niente foto di autori che aggiungono condizioni proprie alla licenza (avvisarli, mandare una copia,
  divieti sui social): `Tools/commons-search.py` li scarta da solo. Niente foto il cui soggetto principale è un murale o un'opera d'arte recente: in Italia non c'è libertà di
  panorama e il diritto dell'artista resta anche se la foto è libera.
- Ogni foto ha il suo credito in `Resources/photo-credits.json` (autore, licenza, link alla pagina su Commons; per i quadri
  di pubblico dominio `"kind": "dipinto"`, così l'app scrive «Dipinto di…» invece di «Foto di…»). L'app lo
  mostra sull'immagine ("Foto: autore") e per intero nella scheda del posto, con il link alla pagina originale. Le licenze
  CC chiedono di citare l'autore e di dire se l'immagine è stata modificata: per questo il credito dice "colori adattati".
- I colori sono adattati ai toni dell'app con `Tools/photo-grade.swift` (bilanciamento un po' più caldo, saturazione e
  contrasto appena morbidi), lato lungo 1200 px, HEIC: circa 150–250 KB a foto.
- Se Commons non indica l'autore, il credito cita chi ha caricato il file (lo fa da sé `Tools/commons-search.py`).
- Per cercare una foto: `python3 Tools/commons-search.py cerca "nome del posto Napoli" cartella` scarica anteprime numerate
  solo con licenze libere; `categoria "Piscina Mirabilis (Bacoli)" cartella` sfoglia una categoria di Commons, spesso più
  completa della ricerca; `python3 Tools/commons-search.py info "Nome_file.jpg"` dà autore, licenza e link per il credito.
  Wikimedia blocca chi scarica troppo in fretta o a misure non standard: le anteprime si chiedono a 500 o 1280 px, con
  qualche secondo di pausa.
- `Tools/wiki-fetch.py` raccoglie da Wikipedia l'inizio della voce, le coordinate e la foto principale di un elenco di posti:
  serve solo come appunto, i testi dell'app sono scritti con parole nostre.

### Asset grafici

Puoi aggiungere in `Assets.xcassets`:

| Nome asset | Dove |
|---|---|
| `home_scena`, `home_mano`, `home_trattini` | Discover, di giorno e di notte (varianti chiaro/scuro), 880 × 1786: la scena dai mockup del team (Napoli con Pulcì, senza testi, fumetto, trofeo, barre e trattini), la mano e i trattini gialli negli stessi riquadri. Si rifanno con `Tools/pulci-cutout.swift` e `Tools/home-scene.py`; se cambia il disegno, aggiorna `PulciHighFive.Geometry` (polso, palmo, fumetto) |
| `pulci_search` | Pulcì con la lente (fornito dal team): in cima all'itinerario che si apre dopo il 5 |
| `pulci_celebrate` | Pulcì che esulta a pugni alzati (fornito dal team): alla fine di "Sto girando" e sulla cartolina |
| `pulci_story` | Pulcì con la pergamena (fornito dal team): nel riquadro in fondo a "La storia del posto" |
| `pulci_reminder` | Pulcì con la sveglia (fornito dal team): grande in "Quando ci vai?", con il fumetto "Tu aggiungilo, poi te lo ricordo io!" |
| `pulci_napoli` | Pulcì col golfo alle spalle (fornito dal team): nei Ricordi ancora vuoti. Il disegno aveva la scacchiera stampata dentro: tolta con `Tools/pulci-dechecker.swift` |
| `pulci_tip` | Pulcì con il telefono, nei suggerimenti. Se una posa di `PulciMascot` non ha il suo disegno compare un segnaposto di sistema: il vecchio disegno base `pulci` (Pulcì in volo) è stato tolto il 9 dicembre 2026 |
| `photo_<id del posto>` | Foto vera del luogo (es. `photo_cimitero-fontanelle`): ha la precedenza su Look Around |
| `icon_panorami`, `icon_misteri`, `icon_mare`, `icon_storia`, `icon_arte`, `icon_sapori`, `icon_verde` | Icona di categoria (usata dalla maggior parte dei posti) |
| `icon_candle` | Cimitero delle Fontanelle |
| `icon_palace` | Palazzo dello Spagnolo |
| `icon_amphora` | Ipogeo dei Cristallini |
| `icon_tiles` | Chiostro maiolicato di Santa Chiara |
| `icon_metro` | Stazione Toledo |
| `icon_frame` | Gallerie d'Italia, il Caravaggio di via Toledo |
| `icon_basket` | La Pignasecca |
| `icon_tunnel` | Galleria Borbonica |
| `icon_stairs` | Rampe del Petraio |
| `icon_sunset` | Parco Virgiliano |
| `icon_snorkel` | Parco Sommerso di Gaiola |
| `icon_boat` | Borgo di Marechiaro |
| `icon_ladder` | Pedamentina di San Martino |
| `icon_teacup` | Villa Floridiana |
| `icon_plant` | Orto Botanico |
| `icon_fish` | Mercato di Porta Nolana |
| `icon_pier` | Pontile Nord di Bagnoli |

## Dati

`Resources/places.json`: per ogni posto `id`, `title`, `category`, `zone`, `minutes`, `summary`, `history`,
`latitude`, `longitude`, `icon`, `symbol`, `hiddenGem`. Le coordinate sono approssimate al punto d'ingresso:
la scheda le corregge cercando il posto in Apple Mappe. Il punto deve stare entro 150 m dall'ingresso, altrimenti la visita non viene rilevata (vedi `COORDINATE.md`). Prima di pubblicare, ricontrolla testi, orari e accessi.

Zone (`Models/Zone.swift`): i quartieri di Napoli, `flegrei` e, fuori città, `ercolano` (Ercolano e Miglio d'Oro), `vesuvio`,
`pompei` (Pompei, Oplonti, Boscoreale, Stabia), `procida`, `ischia`, `capri`. Le zone fuori città sono piccole apposta:
gli itinerari di Pulcì mettono insieme posti vicini di una stessa zona e stimano i tempi tra le tappe (a piedi, o con i
mezzi o in auto se nei filtri hai scelto "Mezzi o auto").

`Resources/events.json`: eventi con giorno e ora fissi, solo con date certe. Oltre ai nuovi (vedi sotto), ci sono 12 appuntamenti fino a ottobre
2027 (Immacolata alla guglia, San Gennaro a dicembre, maggio e settembre, Misteri di Procida, Supplica di Pompei, San
Costanzo a Capri, Carmine, Sant'Anna a Ischia, Piedigrotta, San Michele a Procida): gli orari sono quelli soliti e il
testo lo dice. Vanno aggiornati ogni anno. Dal 10 dicembre 2026 ci sono anche gli eventi a Napoli (solo nel comune) di
[Plastic Free](https://www.plasticfreeonlus.it/eventi) (filtro Comune: Napoli; la raccolta dei mozziconi al San Carlo del
12 dicembre) e di [Open House Napoli](https://www.openhousenapoli.org) (le visite "Il Teatro tra le Mura" al Teatro romano
di Neapolis, 6 date fino al 10 gennaio 2027), con il link alla loro pagina: in tutto 19. Un evento si vede in "Eventi in
arrivo" e nella scheda del posto solo finché non è finito (`EventStore.upcoming`, che guarda la fine), poi l'app non lo
propone più; resta solo nelle "Uscite passate" di chi l'aveva aggiunto. Per aggiungerne di nuovi basta un nuovo elemento
nel file, con `placeID` se il luogo è uno dei nostri posti. Ogni evento:

```json
{
  "id": "visita-fontanelle-2026-12-12",
  "title": "Visita guidata alle Fontanelle",
  "summary": "Un'ora tra le capuzzelle con una guida del quartiere.",
  "start": "2026-12-12T10:00:00+01:00",
  "end": "2026-12-12T11:30:00+01:00",
  "placeID": "cimitero-fontanelle",
  "url": "https://esempio.it/biglietti"
}
```

`start` ed `end` in ISO 8601 (`end` facoltativo: senza, l'evento dura 2 ore). Se l'evento è in un posto dell'app basta `placeID`;
altrimenti `address`, `latitude` e `longitude`. `url` (facoltativo) apre informazioni e biglietti.
Gli eventi passati non compaiono; quelli in un posto compaiono anche nella sua scheda, in "Prossimi appuntamenti".

## Struttura

```
AboutNapoli/
├── AboutNapoliApp.swift · RootView.swift (tab bar)
├── Models/        Place, PlaceInfo (informazioni utili), PlaceCategory, Zone, ZoneShape (forme delle zone, da zones.json), SavedPlace, VisitedPlace, SwipeRecord, DailyDeck, Badge (collezioni e ZoneProgress), Itinerary, ItineraryPreferences (filtri dei giri), TimeSlot, CityEvent (eventi a orario fisso e ScheduledEvent), PhotoMemory (foto ricordo)
├── Services/      PlaceStore, Recommender, DailyPlanner, Streak, ItineraryPlanner, PlaceImageLoader (Look Around), LocationService, VisitTracker, MapsLauncher, ReminderScheduler, EventStore, PhoneCalendar (calendario dell'iPhone), CalendarActions, MemoryFiles (foto sul telefono), MemoryActions (ricordi e suggerimenti), NetworkMonitor (connessione, per le mappe), OpeningHours (orari e "aperto ora"), MemoryBackup (copia dei Ricordi in File), QuickShotCamera (scatto al volo con le due fotocamere), NaplesWeather (pioggia, da Open-Meteo), AppShortcuts (Siri e Comandi rapidi), PlacePhotos e ImageDecoding (foto dei posti: le HEIC si decodificano su una coda propria, al massimo 3 per volta, mai sul pool di Swift Concurrency, dove tante decodifiche insieme si bloccano)
├── Utilities/     DateFormatting, PreviewData
├── Components/    toast (ToastView e ToastPresenter), Pulcì, miniature, StatPill, NumberPin, DailyProgressBar, StreakCard, PlaceArtwork, PlatformStyles (Liquid Glass, zoom), Controls (titolo di sezione, ×, "Mostra tutti", •••)…
├── Views/
│   ├── Home/         Discover: Pulcì che chiede il 5 e apre Scopri; carosello dei posti di oggi (usato nell'Elenco)
│   ├── Map/          Mappa a pallini, ricerca, Vicino a me, filtri; scheda Elenco (ListTab) con generatore di giri e salvati
│   ├── Calendar/     Parti dell'Elenco: In programma (AgendaSection), Eventi in arrivo e Calendario dell'iPhone (CityEventsSection), "Aggiungi" (AddToCalendarSheet), EventRow
│   ├── Memories/     Ricordi: per data e per posto, ricordo, foto a tutto schermo, "Nuovo ricordo"
│   ├── Discover/     Scopri (card da scorrere, 3 posti al giorno, poi altri posti; "Annulla" dopo ogni scelta)
│   ├── Achievements/ Traguardi: serie, La tua Napoli (mappa delle zone), collezioni, posti scoperti
│   ├── PlaceDetail/  Scheda: mappa, auto/Portami lì/mezzi, informazioni utili, storia
│   ├── Profile/      Componenti condivisi (righe, menu •••, badge, posizione)
│   ├── Itinerary/    Itinerari di Pulcì, filtri, Sto girando, scatto al volo, cartolina
│   └── Schedule/     "Quando ci vai?"
├── Resources/places.json · events.json · zones.json · photo-credits.json · Photos/
└── PrivacyInfo.xcprivacy
Tools/            pulci-layers.swift (strati del vecchio Pulcì della Home), home-scene.py (scena di Discover dai mockup), pulci-dechecker.swift (toglie la scacchiera stampata nei disegni), coords.swift (controllo coordinate), zone-shapes.py (forme delle zone dai posti e dalla costa di OpenStreetMap): non entrano nell'app
```
