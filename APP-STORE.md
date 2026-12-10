# About Napoli · scheda per l'App Store

Bozza da rivedere con il team prima dell'invio. Tutto quello che c'è scritto qui descrive l'app com'è oggi:
se cambiate una funzione, aggiornate anche questi testi.

## Pronto nel progetto

- **Icona**: il logo del team, Pulcinella con il Vesuvio e il golfo (`Assets.xcassets/AppIcon.appiconset`, 1024 × 1024, senza trasparenze).
- **Privacy**: `PrivacyInfo.xcprivacy` dichiara nessun tracciamento, nessun dato raccolto e l'unica API con motivo obbligatorio
  usata dall'app (`UserDefaults`, motivo CA92.1).
- **Permessi**, ciascuno chiesto solo quando serve e con il suo perché:
  - posizione mentre l'app è aperta (segnare i posti visitati);
  - accesso completo ai calendari (il calendario «About Napoli» sull'iPhone);
  - notifiche (promemoria il giorno prima);
  - fotocamera, solo se tocchi "Scatta al volo" durante un giro (la foto resta nei Ricordi).
  Le foto si scelgono con il selettore di sistema: nessun permesso alla libreria. La copia dei Ricordi in File usa il
  selettore di sistema: nessun permesso.
- **Crittografia**: `ITSAppUsesNonExemptEncryption = NO` (l'app non usa crittografia propria): App Store Connect non chiede più
  la conformità all'esportazione a ogni caricamento.
- **Categoria**: Viaggi (`public.app-category.travel`). Solo iPhone, solo verticale, iOS 17 o successivo.
- **Versione**: 1.0 (build 1).
- **Foto dei luoghi**: da Wikimedia Commons, solo con licenze libere che permettono l'uso commerciale (pubblico dominio, CC0,
  CC BY, CC BY-SA, FAL). Autore, licenza e link sono in ogni scheda; l'elenco completo è `Resources/photo-credits.json`.
  Circa 140 KB a foto: con 500 posti il pacchetto cresce di circa 70 MB.

## Da fare in App Store Connect

- [ ] Team di sviluppo e firma nel progetto (Signing & Capabilities).
- [ ] **URL dell'informativa sulla privacy** (obbligatorio): pubblicate il testo qui sotto su una pagina vostra.
- [ ] **URL di supporto** (obbligatorio): anche una semplice pagina con un indirizzo email.
- [ ] **Screenshot** per iPhone da 6,9" (1320 × 2868): Discover con Pulcì, Scopri, scheda del posto, Elenco (In programma), Mappa, Ricordi.
      Si fanno dal simulatore "iPhone 18 Pro Max" con `xcrun simctl io <UDID> screenshot nome.png`.
- [ ] Domande sulla privacy ("App Privacy"): rispondete **Dati non raccolti** (vedi sotto il perché).
- [ ] Classificazione per età: nessun contenuto sensibile, risulta **4+**.
- [ ] Note per la revisione (testo sotto).

## Testi

**Nome** (max 30): About Napoli

**Sottotitolo** (max 30): Posti nascosti con Pulcì

**Testo promozionale** (max 170, si cambia senza nuova versione):
Ogni giorno Pulcì ti propone 3 posti di Napoli, dei Campi Flegrei, del Vesuvio e delle isole fuori dalle solite guide. Salvali con un gesto e partiamo.

**Descrizione**:

About Napoli ti fa scoprire la Napoli che non trovi nelle solite guide, con Pulcì, un Pulcinella che ti accompagna.

OGNI GIORNO 3 POSTI
Pulcì sceglie per te tre posti tra 236 luoghi di Napoli, dei Campi Flegrei, di Ercolano, Pompei e del Vesuvio, di Procida, Ischia e Capri: gemme nascoste, panorami, misteri, sapori, mare. Scorri a destra per salvarli, a sinistra per passare. Più li usi, più i suggerimenti seguono i tuoi gusti.

BATTI IL 5, ECCO L'ITINERARIO
Tocca la mano di Pulcì: ti prepara un giro a piedi con i posti che hai salvato o con tappe vicine scelte per te, con i tempi a piedi tra una tappa e l'altra.

LA SCHEDA DI OGNI POSTO
Foto vere dei luoghi, storia, dove si trova, Look Around e "Portami lì": Apple Mappe si apre con il percorso pronto, a piedi o con i mezzi.

LA TUA MAPPA
Tutti i posti salvati e visitati su Apple Mappe. Quando sei davvero in un posto, l'app lo segna come visitato e sblocchi i badge.

CALENDARIO
Scegli quando andarci: le uscite finiscono anche nel calendario dell'iPhone e ti ricordiamo tutto il giorno prima.

RICORDI
Aggiungi le foto delle tue uscite: Pulcì le mette in ordine per posto e per giorno. Restano solo sul tuo iPhone.

Niente account, niente pubblicità, nessun dato che lascia il telefono.

**Parole chiave** (max 100, separate da virgole): napoli,guida,itinerari,campi flegrei,posti nascosti,mappa,ricordi,pompei,vesuvio,pulcinella

## Privacy: perché "Dati non raccolti"

L'app non ha un server e non usa servizi di analisi o pubblicità. Tutto resta sul telefono:

- **posizione**: usata solo mentre l'app è aperta, per capire se sei vicino a un posto; non viene salvata né inviata;
- **posti salvati, visite, gusti, uscite**: nel database dell'app sul telefono;
- **foto**: copiate nella memoria dell'app; la posizione dello scatto serve solo a suggerire il posto e non viene salvata;
- **calendario**: l'app scrive solo nel suo calendario «About Napoli»;
- **fotocamera**: lo scatto al volo finisce solo nei Ricordi sul telefono;
- **meteo**: l'app chiede a Open-Meteo il meteo del centro di Napoli (coordinate fisse): nessun dato della persona,
  nemmeno la posizione. Il piano gratuito di Open-Meteo è per usi non commerciali: se l'app diventa a pagamento o con
  ricavi, serve il loro piano commerciale (o WeatherKit con l'account sviluppatore).

Ricerche su Apple Mappe e Look Around passano dai servizi di Apple, come in ogni app che usa MapKit.

## Bozza di informativa sulla privacy

About Napoli non raccoglie dati personali. L'app non richiede un account, non contiene pubblicità e non usa strumenti di analisi.
Tutte le informazioni che inserisci (posti salvati, visite, uscite in calendario, foto ricordo) restano sul tuo dispositivo e si
cancellano se elimini l'app; sono incluse nei backup del dispositivo secondo le tue impostazioni.
Se lo consenti, l'app usa la tua posizione solo mentre è aperta, per segnare come visitati i posti in cui ti trovi: la posizione non
viene salvata né inviata a noi. Se lo consenti, l'app aggiunge le tue uscite a un calendario chiamato «About Napoli» sul dispositivo.
Le mappe, le indicazioni e le immagini Look Around sono fornite da Apple tramite MapKit. Il meteo di Napoli arriva da
Open-Meteo, senza inviare dati tuoi. Se usi lo scatto al volo, la foto resta solo nei Ricordi sul dispositivo.
Per domande: [indirizzo email del team].

## Note per la revisione

Nessun account necessario. Le visite si segnano solo con la posizione: per vederle senza essere a Napoli serve una posizione
simulata vicino a un posto; il resto dell'app (Scopri, Elenco con il programma, Mappa, Ricordi, itinerari) funziona anche senza posizione.
Lo scatto al volo usa la fotocamera e va provato su un dispositivo.
