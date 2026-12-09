---
version: 1
slug: "aboutnapoli-views-home-homeview-swift"
primary_target: "AboutNapoli/Views/Home/HomeView.swift"
related_targets: ["AboutNapoli/RootView.swift"]
---

# Home (scheda 1) e navigazione a schede

Scope: Home, tab bar a 4 schede, passaggio a Scopri. Mode: Operate (app UI), con la Home come unico momento espressivo affidato a Pulcì e alle immagini dei luoghi.
Audience/task: turisti e residenti; aprire l'app e in un tocco o (a) battere il 5 a Pulcì per avere un itinerario, o (b) entrare nei posti del giorno.
Constraints: HIG (tab bar sempre visibile, system navigation, Dynamic Type, Reduce Motion, 44 pt); nessuna funzione tolta; iOS 17 minimo con zoom e Liquid Glass dove disponibili.

## Direction contract

THESIS: La Home è il saluto di Pulcì, non una bacheca. Un personaggio chiede il 5 e una sola finestra in movimento mostra i posti di oggi. Rifiuta il default di categoria: feed di card, griglia di categorie, barra di ricerca in testa.

OWN-WORLD: Mondo nativo iOS. Sfondo di sistema raggruppato, SF Pro sugli stili di testo, SF Rounded solo per la voce di Pulcì, arancio mattone #C4552B come unica tinta interattiva, Liquid Glass solo su controlli flottanti sopra immagini. Il colore forte vive dentro le immagini dei luoghi (Look Around o grafica di categoria), mai come decorazione. Pulcì è l'unica illustrazione, ritagliata dal disegno reale.

STORY: Apri l'app, Pulcì ti saluta e alza la mano. Batti il 5 e arriva un itinerario. Oppure tocchi la finestra dei posti e con uno zoom entri in Scopri, dove scorri per salvare o scartare e tocchi l'immagine per la scheda.

FIRST VIEWPORT: In alto il saluto come titolo grande ("Buonasera") con la data sotto e, a destra, il pulsante in vetro della serie che apre i Traguardi. Sotto, Pulcì grande (260 pt) a sinistra che fluttua, con la mano alzata in alto a destra: la mano è il pulsante invisibile del batti il 5, segnalata da trattini che brillano. Il fumetto "Dammi il 5 se vuoi un itinerario!" sta nello spazio vuoto in basso a destra del disegno, punta verso la mano. Poi "I posti di oggi" con lo stato e la finestra-carosello (300 pt) a tutta larghezza; in fondo la tab bar. Aggiornato su richiesta del cliente: nessun pulsante "Batti il 5" visibile, la mano è il pulsante.

FORM: Native HIG più lo schizzo su carta del team. seed: none (pinned) "Pulcinella stilizzato che sarà la nostra mascotte che chiederà il batti 5", "voglio che il pulsante sia la sua stessa mano, è come se fosse un pulsante invisibile", "vorrei che venisse animato, per dare la sensazione di fluttuare", "carosello di immagini dei vari posti o eventi che scorrono singolarmente", "transazione alla prossima pagina che è uno zoom in", "segui anche la human interface guideline". Interazione firma: il batti il 5 (molla, aptica, raggi dalla mano). Grammatica del movimento: entra da destra, pausa, esce a sinistra; dissolvenza con Riduci movimento.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
