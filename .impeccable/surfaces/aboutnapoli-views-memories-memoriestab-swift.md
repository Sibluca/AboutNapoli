---
version: 1
slug: "aboutnapoli-views-memories-memoriestab-swift"
primary_target: "AboutNapoli/Views/Memories/MemoriesTab.swift"
related_targets: ["AboutNapoli/Views/Memories/MemoryAlbumView.swift","AboutNapoli/Views/Memories/MemoryViewer.swift","AboutNapoli/Views/Memories/NewMemorySheet.swift","AboutNapoli/Views/PlaceDetail/PlaceMemoriesSection.swift"]
---

# Scheda Ricordi (fase 5)

Scope: scheda Ricordi (ricordi per data e per posto, "Da ricordare"), pagina di un ricordo con la griglia, foto a tutto schermo, fogli "Nuovo ricordo" / "Modifica" / "Dove", sezione "I tuoi ricordi" nella scheda del posto, "Aggiungi foto del giro" negli itinerari. Mode: Experience dentro un'app Operate: le foto della persona guidano, l'interfaccia resta di sistema. Mondo visivo: DESIGN.md.
Task: aggiungere le foto di un'uscita in pochi tocchi, ritrovarle per posto, itinerario o giorno, rivederle a tutto schermo, spostarle o eliminarle.
Constraints: foto solo sul telefono (Application Support/Ricordi), nessun permesso alla libreria (selettore di sistema), nessun server; posizione dello scatto usata solo per suggerire il posto e mai salvata; nessuna funzione tolta.

## Direction contract

THESIS: Le tue uscite in foto, messe in ordine da sole: scegli le foto e Pulcì sa già dove e quando le hai scattate. Rifiuta la galleria-cartella da riempire a mano e il doppione dell'app Foto.

OWN-WORLD: DESIGN.md. Fondo di sistema; ricordi come riquadri bianchi con copertina a mosaico (una grande e due piccole) e sotto nome e giorno; griglia a 3 colonne da bordo a bordo con 2 pt di spazio come Foto; foto a tutto schermo su nero con comandi in vetro scuro; fogli in elenco raggruppato.

STORY: Apri Ricordi: in cima i posti visitati senza foto ("Da ricordare"), sotto i ricordi del mese. Tocchi "+", scegli le foto: il foglio propone già il posto (dalla posizione dello scatto, dalle visite o dal calendario) e il giorno. "Aggiungi" e si apre il ricordo. Tocchi una foto: si apre a tutto schermo, scorri, pizzichi, trascini giù per chiudere.

FIRST VIEWPORT: Titolo grande "Ricordi" con "+" in alto a destra; vuoto: Pulcì, "Le tue uscite in foto", pulsante "Aggiungi foto" e "Restano solo su questo iPhone"; pieno: "Da ricordare" (se ci sono visite senza foto), selettore "Per data | Per posto", mese e card dei ricordi; tab bar in vetro.

FORM: Native HIG (Foto, Ricordi di Foto). seed: none (pinned) "foto che l'utente carica divise per luogo/itinerario/data", "Solo sul telefono", "le foto vengono salvate solo nella memoria del telefono". Interazione firma: il posto già indovinato nel foglio, con il perché scritto sotto ("Le foto sono state scattate qui vicino").

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
