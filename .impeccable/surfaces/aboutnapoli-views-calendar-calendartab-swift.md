---
version: 1
slug: "aboutnapoli-views-calendar-calendartab-swift"
primary_target: "AboutNapoli/Views/Calendar/CalendarTab.swift"
related_targets: ["AboutNapoli/Views/Calendar/MonthGrid.swift","AboutNapoli/Views/Calendar/AddToCalendarSheet.swift","AboutNapoli/Views/Calendar/EventRow.swift","AboutNapoli/Views/Schedule/ScheduleSheetView.swift"]
---

# Scheda Calendario (fase 4)

Scope: scheda Calendario (mese, agenda del giorno, eventi in arrivo, sincronia con il calendario dell'iPhone), foglio "+" per aggiungere un posto a un giorno, foglio "Quando ci vai?". Mode: Operate. Mondo visivo: DESIGN.md.
Task: vedere a colpo d'occhio quando si esce, aggiungere un posto salvato a un giorno e a una fascia oraria, aggiungere un evento a orario fisso con un tocco, spostare o togliere un'uscita, ritrovare tutto nel calendario «About Napoli» dell'iPhone.
Constraints: nessuna funzione tolta (promemoria del giorno prima, "Quando ci vai?" dai salvati e dalla Mappa, togli dal calendario). Eventi con giorno e ora fissi da `events.json` (fonte da decidere: oggi vuoto). Accesso completo ai calendari chiesto alla prima uscita aggiunta, mai all'avvio.

## Direction contract

THESIS: Un mese pulito che dice "quando esci", con l'agenda del giorno subito sotto. Rifiuta il calendario-cruscotto con griglie orarie, colori a caso e un secondo calendario da tenere allineato a mano.

OWN-WORLD: DESIGN.md. Elenco raggruppato di sistema su fondo di sistema; mese in un riquadro bianco con titolo Title 3, frecce arancio, cerchio arancio per oggi e nero per il giorno scelto; pallini sotto i giorni (arancio per i posti, fiamma per gli eventi); righe con l'ora in colonna a sinistra; interruttore di sistema per l'iPhone.

STORY: Apri Calendario e vedi il mese con i pallini sui giorni in cui esci. Tocchi un giorno: sotto compare la sua agenda. "+" ti fa scegliere un posto salvato e poi la fascia oraria. Scorri una riga per spostarla o toglierla. Tutto compare anche nel calendario dell'iPhone.

FIRST VIEWPORT: Titolo grande "Calendario" con "+" in alto a destra (e "Oggi" a sinistra quando sei su un altro giorno); riquadro del mese; sotto, il giorno scelto come intestazione e le sue uscite; in fondo l'interruttore "Calendario dell'iPhone" con la spiegazione.

FORM: Native HIG (Calendario e Promemoria di iOS). seed: none (pinned) "un calendario pulito con tutti i giorni del mese", "puoi inserire eventi o posti", "gli eventi e i luoghi che hanno un giorno e un orario fisso saranno inseriti automaticamente nel calendario del telefono", "quelli inseriti manualmente andranno anche nel calendario del telefono". Interazione firma: il pallino sotto il giorno che compare mentre il foglio si chiude e il mese salta al giorno scelto.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
