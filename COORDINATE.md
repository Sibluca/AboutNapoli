# Coordinate dei posti

Controllo fatto il 5 dicembre 2026 confrontando `Resources/places.json` con Apple Mappe (`Tools/coords.swift`).
Conta perché l'app segna un posto come visitato entro **150 m**: con il punto a 400 m la visita non viene mai rilevata.

## Corrette (31)

Solo quando Apple Mappe trova **lo stesso posto** (non la via con lo stesso nome) e il punto era lontano più di 120 m.
Sono cambiati solo `latitude` e `longitude`.

| Posto | Era lontano | Trovato da Apple Mappe | Nuove coordinate |
|---|---|---|---|
| Museo Ferroviario di Pietrarsa | 2816 m | Museo Nazionale Ferroviario di Pietrarsa | 40.8219, 14.3209 |
| Villa Rosebery | 1889 m | Villa Rosebery | 40.7998, 14.2039 |
| Pausilypon e Grotta di Seiano | 803 m | Parco Archeologico del Pausilypon | 40.7999, 14.1761 |
| Piscina Mirabilis | 615 m | Piscina Mirabilis | 40.7957, 14.0807 |
| Parco Virgiliano | 573 m | Parco Virgiliano | 40.7987, 14.1796 |
| Belvedere di Sant'Antonio a Posillipo | 526 m | Belvedere Sant'Antonio a Posillipo | 40.8281, 14.2182 |
| Cimitero delle 366 Fosse | 524 m | Cimitero Delle 366 Fosse | 40.8670, 14.2767 |
| Ipogeo dei Cristallini | 516 m | Ipogeo dei Cristallini | 40.8577, 14.2540 |
| Casa natale di Totò | 505 m | Via Santa Maria Antesaecula 109 | 40.8585, 14.2522 |
| Palazzo Sanfelice | 412 m | Palazzo Sanfelice | 40.8576, 14.2512 |
| Stazione Zoologica e Acquario | 409 m | Stazione Zoologica Anton Dohrn | 40.8329, 14.2334 |
| Cimitero delle Fontanelle | 405 m | Cimitero delle Fontanelle | 40.8582, 14.2386 |
| Palazzo Donn'Anna | 404 m | Palazzo Donn'Anna | 40.8200, 14.2145 |
| Palazzo dello Spagnolo | 382 m | Palazzo Dello Spagnolo | 40.8568, 14.2545 |
| Casina Vanvitelliana | 355 m | Casina Vanvitelliana | 40.8197, 14.0584 |
| Parco del Poggio | 320 m | Parco del Poggio | 40.8668, 14.2399 |
| Real Albergo dei Poveri | 313 m | Real Albergo Dei Poveri | 40.8632, 14.2665 |
| Palazzo Doria d'Angri | 270 m | Palazzo Doria D'Angri | 40.8466, 14.2497 |
| Piazza Bellini e le mura greche | 263 m | Piazza Vincenzo Bellini | 40.8501, 14.2523 |
| Museo Gaetano Filangieri | 195 m | Museo Civico Gaetano Filangieri | 40.8490, 14.2608 |
| Santa Maria La Nova | 193 m | Chiesa di Santa Maria La Nova | 40.8438, 14.2527 |
| Parco Vergiliano a Piedigrotta | 191 m | Parco Vergiliano a Piedigrotta | 40.8300, 14.2177 |
| Basilica del Buon Consiglio | 186 m | Basilica Santuario Incoronata Madre del Buon Consiglio | 40.8646, 14.2474 |
| Catacombe di San Gaudioso | 184 m | Catacombe di San Gaudioso | 40.8595, 14.2487 |
| Catacombe di San Gennaro | 169 m | Catacombe di San Gennaro | 40.8650, 14.2475 |
| Ospedale delle Bambole | 166 m | Ospedale delle Bambole | 40.8496, 14.2587 |
| Santa Maria di Piedigrotta | 153 m | Chiesa di Santa Maria di Piedigrotta | 40.8306, 14.2190 |
| Fontana del Gigante | 141 m | Fontana del Gigante | 40.8297, 14.2501 |
| Villa Floridiana | 138 m | Villa Floridiana | 40.8395, 14.2300 |
| Palazzo Mannajuolo | 137 m | Palazzo Mannajuolo | 40.8365, 14.2407 |
| Conservatorio di San Pietro a Majella | 126 m | Conservatorio San Pietro a Majella | 40.8495, 14.2525 |

## Giuste anche se la prima ricerca diceva di no

Rione Terra (149 m dal punto di Apple Mappe), Tempio di Serapide (17 m dal Macellum), Scavi di San Lorenzo Maggiore (67 m),
Chiostro maiolicato di Santa Chiara (54 m), Gallerie d'Italia (22 m da Via Toledo 177): la prima ricerca aveva trovato altro.

## Da controllare a mano

Il modo più rapido: aprire il posto in Apple Mappe, tenere premuto sull'ingresso, copiare le coordinate in `places.json` (4 decimali).

| Posto | Cosa succede |
|---|---|
| Cuma e l'Antro della Sibilla | Apple Mappe trova solo «Via Sibilla» (2 km): controllare l'ingresso del Parco archeologico di Cuma. |
| Capo Miseno | Trova «Via Miseno» (1,8 km): scegliere il punto (faro o belvedere). |
| Teatro romano di Neapolis | Nessun risultato utile: l'ingresso è da Vico Cinquesanti / bottega del Teatro. |
| San Gennaro di Jorit a Forcella | Nessun risultato utile: il murale è in Via Vicaria Vecchia. |
| Vigna di San Martino | Nessun risultato utile: ingresso da Corso Vittorio Emanuele, sotto la Certosa. |
| Borgo di Marechiaro | Trova «Via Marechiaro» (886 m): mettere il punto sul borgo, alla Finestrella. |
| Rampe del Petraio | Scalinata lunga: il punto giusto è uno dei due capi, in alto al Vomero o in basso verso Corso Vittorio Emanuele. |
| Chiostro del Platano | Nessun risultato utile: è nel complesso dei Santi Severino e Sossio, oggi Archivio di Stato. |
| Ponte della Sanità | Trova «Piazza della Sanità» (336 m). |
| Mercato di Antignano | Trova «Largo Antignano» (271 m). |
| Santa Caterina a Formiello e il Lanificio | Risultati discordi (vicolo omonimo): mettere il punto su Piazza Enrico De Nicola. |
| Cassa Armonica della Villa Comunale | Ricerca non riuscita: controllare a mano. |
| Lago d'Averno | Trova un accesso per auto (368 m): per un lago va scelto un punto sulla riva. |
| Mercato dei Vergini, La Pignasecca, Mercato di Porta Nolana | Mercati di strada: Apple Mappe trova la via; scegliere l'inizio del mercato. |
| Port'Alba, Via dei Tribunali, Pallonetto di Santa Lucia, Sant'Anna dei Lombardi | Trova la via omonima a 120–200 m: verificare se il punto attuale è l'ingresso giusto. |
| Spaccanapoli, Quartieri Spagnoli, Lungomare Caracciolo, Mergellina | Strade e quartieri lunghi: un solo punto non basta, va scelto l'ingresso più naturale. |
| Real Bosco di Capodimonte, Pontile Nord di Bagnoli, Cratere degli Astroni | Aree grandi: mettere il punto sull'ingresso principale. |
| Parco sommerso di Baia, Parco sommerso di Gaiola | Parchi in mare: mettere il punto sul centro visite o sull'imbarco. |

## Posti aggiunti il 6 dicembre 2026 (lotto 1)

Le coordinate dei 52 posti nuovi vengono da Wikipedia e sono state confrontate con Apple Mappe: 43 coincidono entro 100 m
(quasi tutti entro 25 m); Fontana del Nettuno (123 m) e stazione Garibaldi (208 m, Mappe indica il centro della piazza) vanno bene così; per Cappella Pappacoda, Cappella Pontano, Palazzo Penne, Fontana della Spinacorona, Guglia di San Domenico,
Sala del Lazzaretto e Teatro San Ferdinando Mappe trova solo vie omonime altrove, ma il punto è coerente con i posti accanto.

## Posti aggiunti il 6 dicembre 2026 (lotto 2)

Gli 11 posti nuovi coincidono con Apple Mappe entro 100 m, tranne: Suor Orsola Benincasa e Funicolare Centrale, spostati sul
punto di Apple Mappe (ingresso di via Suor Orsola e stazione di piazza Fuga); San Severo, ponte romano e Cimitero degli Inglesi,
che Mappe non trova per nome, restano sul punto di Wikipedia, coerente con le vie intorno.

## Posti aggiunti il 7 dicembre 2026 (lotto 3)

I 12 posti nuovi coincidono con Apple Mappe entro 100 m, tranne Gran Caffè Gambrinus e Villa Volpicelli, spostati sul punto
di Apple Mappe. Chiesa anglicana, Castello Aselmeyer, Santa Maria della Catena e Santa Lucia a Mare: Mappe trova solo la via,
il punto di Wikipedia è coerente.

## Posti aggiunti il 7 dicembre 2026 (lotto 4)

Gli 8 posti nuovi coincidono con Apple Mappe entro 130 m; Monte Nuovo (ingresso dell'oasi), Città della Scienza, Mostra
d'Oltremare e Miliscola (centro della spiaggia) sono spostati sul punto di Mappe. Arco Felice e Sacello degli Augustali:
Mappe trova solo vie omonime, resta il punto di Wikipedia.

## Posti aggiunti il 7 dicembre 2026 (lotto 5, area vesuviana)

Confrontati con Apple Mappe: quasi tutti entro 100 m. Scavi di Ercolano, scavi di Pompei (ingresso di Porta Marina) e Reggia
di Quisisana sono spostati sul punto di Mappe. Il cratere del Vesuvio è sul bordo del cratere (il sentiero parte dal piazzale
a quota mille); Santuario di Pompei, ville di Stabia, Villa Favorita e Villa delle Ginestre: Mappe trova solo vie omonime,
resta il punto di Wikipedia.

## Posti aggiunti l'8 dicembre 2026 (lotto 6, isole)

Confrontati con Apple Mappe: per Terra Murata, Palazzo d'Avalos e Baia di Sorgeto le coordinate di Wikipedia erano sbagliate di
circa un chilometro e sono state sostituite con il punto di Mappe; spostati su Mappe anche Corricella, Maronti, belvedere di
Tragara (Faraglioni), Grotta Azzurra, Villa San Michele, Arco Naturale, Scala Fenicia e La Mortella. Da controllare a mano:
Marina di Chiaiolella e Sant'Angelo (Mappe non li trova, punti messi a mano), Chiesa del Soccorso (Mappe trova solo la via).

Per ripetere il controllo: `swift Tools/coords.swift AboutNapoli/Resources/places.json risultato.tsv` (circa 3 minuti, serve la rete).
