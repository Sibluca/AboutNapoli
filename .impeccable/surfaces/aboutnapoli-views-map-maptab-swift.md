---
version: 1
slug: "aboutnapoli-views-map-maptab-swift"
primary_target: "AboutNapoli/Views/Map/MapTab.swift"
related_targets: ["AboutNapoli/Views/Map/PlacePinMap.swift","AboutNapoli/Views/Map/SavedListView.swift"]
---

# Scheda Mappa (fase 3)

Scope: scheda Mappa (mappa a pallini, filtri, elenco dei salvati). Mode: Operate. Mondo visivo: DESIGN.md.
Task: vedere dove sono i propri posti salvati e visitati, aprirne uno, organizzare i salvati (calendario, storia, rimuovi), scegliere un itinerario.
Constraints: nessuna funzione tolta (itinerari di Pulcì, Quando ci vai?, menu •••, In calendario, rimuovi, togli dal calendario).

## Direction contract

THESIS: La mappa è la scheda: i propri posti come pallini sulla città, non una lista con una mappina in mezzo. Rifiuta la mappa piccola dentro un elenco e i segnaposto-miniatura che coprono la città.

OWN-WORLD: DESIGN.md. Mappa di Apple a tutto schermo sotto le barre di vetro; pallini 24 pt bianco-bordati (arancio con cuore, verde con spunta); riquadro foto bianco-bordato con punta; capsule di vetro per legenda e filtri; elenco su fondo di sistema con riquadri bianchi.

STORY: Apri Mappa e vedi i tuoi posti. Tocchi un pallino: la mappa si centra e ne esce la foto. Tocchi la foto: la scheda del posto. Passi a Elenco per itinerari, salvati e calendario.

FIRST VIEWPORT: Barra in alto con il selettore "Mappa | Elenco"; sotto, a sinistra, le capsule "Salvati 30" e "Visitati 0"; a destra il pulsante posizione di sistema; la mappa inquadra tutti i pallini; tab bar in vetro sopra la mappa.

FORM: Native HIG (Apple Mappe, Dov'è). seed: none (pinned) "la seconda è la mappa di Apple Maps con tutti i luoghi salvati e visitati", "un pallino di un colore per quelli salvati e di un altro quelli visitati", "se clicchi il pallino visualizzi un piccolo quadrato apparire dal pallino che ti fa vedere la foto", "se clicchi di nuovo su quella foto, ti riporta alla pagina dei dettagli". Interazione firma: il riquadro che sboccia dal pallino con la mappa che si centra.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
