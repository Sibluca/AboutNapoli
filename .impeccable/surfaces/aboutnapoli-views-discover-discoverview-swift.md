---
version: 1
slug: "aboutnapoli-views-discover-discoverview-swift"
primary_target: "AboutNapoli/Views/Discover/DiscoverView.swift"
related_targets: ["AboutNapoli/Views/PlaceDetail/PlaceDetailView.swift","AboutNapoli/Views/Achievements/AchievementsView.swift"]
---

# Scopri, scheda del posto, Traguardi (fase 2)

Scope: pagina Scopri (card da scorrere), scheda del posto, Traguardi. Mode: Operate. Mondo visivo: quello di DESIGN.md (nativo iOS, una tinta, Pulcì unica illustrazione).
Task: decidere in un gesto se un posto interessa; aprire la scheda per capire dove si trova e andarci; vedere i propri progressi.
Constraints: nessuna funzione tolta (3 posti al giorno, Fatto per oggi, posti in più, suggerimenti, Look Around, Portami lì a piedi e con i mezzi, storia, Sono qui, Salva, badge, posti scoperti).

## Direction contract

THESIS: Una card alla volta, foto prima di tutto. La scheda del posto è una pagina che porta fuori casa, non un foglio informativo. Rifiuta l'elenco con filtri e la scheda-enciclopedia.

OWN-WORLD: Come DESIGN.md. Card bianca con foto a tutto campo nella parte alta, nome e breve descrizione sotto; pulsanti rotondi ✕ (bianco) e ♥ (arancio mattone); etichette in vetro scuro sulle foto; sezioni della scheda con titoli Title 3 su fondo di sistema; riquadri bianchi arrotondati 22 pt.

STORY: In Scopri trascini o tocchi ✕/♥; la barra a 3 segmenti mostra a che punto sei. Tocchi la card e con uno zoom arrivi alla scheda: foto piccola, nome, descrizione, posizione, "Dove si trova" che apre Apple Mappe con il percorso pronto, "Portami lì". Dal trofeo vai ai Traguardi.

FIRST VIEWPORT: Scopri: barra di navigazione con indietro, titolo "Scopri" e trofeo in cerchio a destra; barra a 3 segmenti; card che occupa circa il 60% dell'altezza (foto) più nome, descrizione e riga di dettagli; sotto, ✕ 64 pt e ♥ 76 pt centrati; tab bar. Scheda: foto 200 pt, titolo Title, descrizione, posizione e categoria, poi "Dove si trova".

FORM: Native HIG più lo schizzo del team (seconda pagina e pagina dettaglio). seed: none (pinned) "pagina fatta Tinder like", "l'immagine centrale occupa una posizione importante della pagina, sotto il nome e una breve descrizione", "in alto visualizzi la foto, ma in piccolo, nome, breve descrizione con posizione", "Un dove si trova com un widget di apple maps", "un pulsante sotto Portami lì". Interazione firma: il trascinamento con la foto che si tinge e il cuore o la ✕ che crescono; i pulsanti si ingrandiscono verso cui trascini.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
