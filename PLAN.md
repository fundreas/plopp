# Pickel-Plopp – Umsetzungsplan

Ein kleines, witziges Minispiel als Geschenk für meine Freundin: Sie drückt Pickel auf einer Comic-Version von mir aus. Läuft im Browser (vor allem am Handy), gebaut mit Godot 4 und Web-Export.

Dieses Dokument ist der vollständige Plan für die Implementierung. Arbeite die Phasen der Reihe nach ab; **Phase 1 (MVP) muss komplett spielbar sein, bevor irgendetwas aus späteren Phasen begonnen wird.**

---

## 1. Ziel und Rahmen

- **Zielgruppe:** genau eine Person, spielt am Handy im Browser (Android Chrome, evtl. iOS Safari), gelegentlich am Desktop.
- **Ton:** liebevoll-albern, nicht eklig. Comic-Look, übertriebene "Plopp"-Effekte, die Figur jammert und schneidet Grimassen.
- **Spieldauer:** ein Level dauert 60–90 Sekunden.
- **Kernidee:** kein reines Antippen, sondern Timing: Druck aufbauen und im richtigen Moment loslassen.

### Nicht-Ziele (bewusst weggelassen)

- Kein Backend, kein Login, keine Online-Bestenliste.
- Keine weiteren Personen als spielbare Figuren (höchstens später ein Geheimlevel).
- Keine realistischen oder ekligen Darstellungen.

---

## 2. Technik

| Thema | Entscheidung |
|---|---|
| Engine | Godot 4 (aktuelle stabile 4.x-Version), GDScript |
| Renderer | Compatibility (Pflicht für Web/Handy) |
| Ausrichtung | Hochformat, Basisauflösung 720 × 1280 |
| Stretch | Mode `canvas_items`, Aspect `expand` |
| Eingabe | Touch und Maus (bis Phase 2 gleichwertig, ab Phase 3 siehe dort: Zwei-Finger-Gesten am Touchscreen, Halten mit der Maus) |
| Web-Export | Thread-Support **aus** (damit keine COOP/COEP-Header nötig sind) |
| Hosting | statisch, z. B. GitHub Pages |
| Speicherstand | `user://save.json` (landet im Browser in IndexedDB), nur Bestwerte und Sterne |

Hinweise:

- UI-Elemente müssen mit dem Daumen gut treffbar sein (Mindestgröße ca. 96 px in Basisauflösung).
- Im Browser darf Audio erst nach der ersten Nutzer-Interaktion starten. Der "Spielen"-Button im Menü ist diese Interaktion.
- Texturen klein halten, damit der Web-Build schnell lädt.

---

## 3. Spielmechanik

### 3.1 Pickel-Lebenszyklus

Jeder Pickel durchläuft automatisch drei Reifestufen:

1. **Unreif** (kleine rote Beule): Ausdrücken bringt nichts, tut aber weh.
2. **Reif** (weißer Kopf, pulsiert leicht): idealer Zeitpunkt.
3. **Überreif** (groß, dunkelgelb, wackelt): platzt nach kurzer Zeit von selbst, das gibt Punktabzug und einen roten Fleck.

Die Reifezeiten sind pro Pickel leicht zufällig, damit nie alle gleichzeitig reif sind.

### 3.2 Drücken (Kernmechanik)

> Überholt: Phase 3 hat das Halten am Touchscreen durch Zwei-Finger-Gesten ersetzt, Phase 4 ersetzt Druck, Druckring und Druckzonen ganz durch die Daumen-Leiste (siehe Abschnitt 4). Dieser Abschnitt beschreibt nur noch den Stand von Phase 1 und 2.

- Finger auf einen Pickel legen und **halten**: Ein Druckring um den Pickel füllt sich (Druck 0 → 1).
- **Loslassen** löst den Versuch aus. Ergebnis hängt vom Druck beim Loslassen ab:

| Druck beim Loslassen | Ergebnis | Wirkung |
|---|---|---|
| unter 0,60 | zu schwach | nichts passiert, kleiner Aua-Zuwachs, Combo bricht ab |
| 0,60 – 0,85 | **perfekt** | Plopp, volle Punkte, Combo +1 |
| über 0,85 | zu fest | Plopp mit rotem Fleck, halbe Punkte, großer Aua-Zuwachs, Combo bricht ab |

- Erreicht der Druck 1,0, wird automatisch "zu fest" ausgelöst.
- Die perfekte Zone ist im Druckring farblich markiert (grün), der Rest neutral bzw. rot.
- Bei unreifen Pickeln gibt es nie einen Plopp, egal bei welchem Druck: nur Aua.

### 3.3 Aua-Meter

- Balken oben am Bildschirm, 0 bis 100.
- Steigt bei Fehlern (siehe Tabelle), sinkt langsam von selbst.
- Die Figur reagiert in Stufen: neutral → zuckt → jammert.
- Bei 100 ist das Level vorbei ("Er ist geflüchtet!").

### 3.4 Punkte, Combo, Sterne

- Perfekter Plopp: 100 Punkte × Combo-Multiplikator.
- Zu fester Plopp: 50 Punkte, kein Multiplikator.
- Selbst geplatzter Pickel: −50 Punkte.
- Combo-Multiplikator: steigt pro perfektem Plopp in Folge um 0,5, Maximum ×4.
- Levelende: alle Pickel erledigt, Zeit abgelaufen oder Aua-Meter voll.
- 1 bis 3 Sterne nach Punkteschwellen, die pro Level in den Leveldaten stehen.

### 3.5 Balancing-Werte

Alle Zahlen (Druckgeschwindigkeit, Zonen, Reifezeiten, Aua-Werte, Punkte) liegen zentral in **einer** Konfigurationsdatei (`data/balancing.tres` oder ein Autoload mit Konstanten), nicht verstreut im Code.

---

## 4. Phasen

### Phase 1 – MVP (zuerst komplett fertigstellen)

Umfang:

- **Hauptmenü:** Titel "Pickel-Plopp", ein großer "Spielen"-Button, sonst nichts.
- **Ein Level:** Gesicht mit ca. 10 Pickeln eines einzigen Typs.
- **Kernmechanik** aus Abschnitt 3.1 bis 3.4 vollständig.
- **HUD:** Punkte, Combo, Aua-Meter, Restzeit.
- **Ergebnis-Screen:** Punkte, Sterne, Buttons "Nochmal" und "Menü".
- **Platzhalter-Gesicht** (siehe Abschnitt 5) mit drei Ausdrücken.
- **Effekte:** einfacher Partikel-Plopp, kurzes Wackeln der Figur bei Aua, Punktezahl fliegt hoch.
- **Web-Export** funktioniert und ist am Handy spielbar.

Abnahmekriterien:

- Das Projekt öffnet in Godot ohne Fehler oder Warnungen zu fehlenden Ressourcen.
- Menü → Spiel → Ergebnis → Menü funktioniert ohne Neuladen.
- Alle drei Druck-Ergebnisse und alle drei Reifestufen sind sichtbar unterscheidbar.
- Touch und Maus funktionieren gleich.
- Web-Export läuft lokal über einen einfachen statischen Server.

### Phase 2 – Mehr Tiefe

- **Pickeltypen:**
  - *Mitesser:* nicht drücken, sondern mit einer Wischbewegung herausstreifen.
  - *Tiefer Brocken:* braucht zwei perfekte Drück-Durchgänge hintereinander.
  - *Boss-Pickel:* einer pro Level, drei Phasen mit enger werdender perfekter Zone.
- **Körperregionen als Level:** Gesicht → Rücken → Brust, steigende Schwierigkeit.
  - Rücken: Figur zuckt gelegentlich weg, Pickel verschieben sich kurz.
  - Brust: Pickel reifen schneller.
- **Levelauswahl** im Menü mit Sternen pro Level, Freischaltung der Reihe nach.
- **Speichern** von Bestwerten und Sternen.

### Phase 3 – Quetschen und Ziehen

> Gebaut und getestet. Die Zwei-Finger-Erkennung bleibt, die Druck-Mechanik dieser Phase wird in Phase 4 ersetzt.

Rückmeldung nach dem ersten Test am Handy: Halten und im richtigen Moment loslassen ist auf Dauer langweilig. Der Spaß liegt im Quetschen und Aufziehen. Das Wischen beim Mitesser bleibt, wie es ist. **Diese Phase ersetzt am Touchscreen die Kernmechanik aus Abschnitt 3.2:** Der Druck entsteht nicht mehr durch Zeit, sondern durch die Bewegung von zwei Fingern.

**Zwei Gesten**

- *Quetschen:* zwei Finger (am Handy die beiden Daumen) links und rechts neben den Pickel legen und zusammenschieben.
- *Ziehen:* zwei Finger neben den Pickel legen und auseinanderziehen, bis er aufploppt.

**Griff**

- Ein Griff beginnt, wenn zwei Finger auf dem Bildschirm liegen und der Pickel zwischen ihnen liegt: Der Mittelpunkt der beiden Finger liegt höchstens 90 px vom Pickel entfernt (Boss 120 px), und die Finger sind mindestens 100 px auseinander.
- Die Richtung entscheidet sich, sobald sich der Fingerabstand um 20 px geändert hat: kleiner heißt Quetschen, größer heißt Ziehen.
- Druck beim Quetschen: Verkleinerung des Abstands geteilt durch 45 % des Startabstands. Druck beim Ziehen: Vergrößerung des Abstands geteilt durch 160 px.
- Der Druck geht nur nach oben. Wer die Finger wieder zurückbewegt, nimmt keinen Druck weg.
- Loslassen (einer der beiden Finger hebt ab) wertet den Versuch aus, mit denselben Zonen und Folgen wie in Abschnitt 3.2. Bei Druck 1,0 wird wie bisher automatisch "zu fest" ausgelöst.
- Wer unter Druck 0,1 loslässt, hat nur abgesetzt: nichts passiert, keine Strafe.
- Ein einzelner Finger auf einem Pickel löst nichts aus. Bleibt er 0,5 Sekunden allein, erscheint der Hinweis "Zwei Finger!", ohne Strafe.
- Weiterhin ist immer nur ein Pickel in Bearbeitung.

**Welcher Pickel braucht was**

| Typ | Geste |
|---|---|
| Normaler Pickel | Quetschen oder Ziehen, freie Wahl |
| Mitesser | Wischen mit einem Finger, unverändert |
| Tiefer Brocken | erst perfekt quetschen (lockern), dann perfekt ziehen (heraus) |
| Boss | quetschen, ziehen, quetschen, mit enger werdender perfekter Zone |

- Verlangt ein Pickel eine bestimmte Geste, zeigt er sie mit Pfeilen an (zueinander oder auseinander).
- Die falsche Geste bricht den Griff ab und zeigt "Quetschen!" bzw. "Ziehen!", ohne Strafe.
- Punkte, Combo, Aua, Reifestufen und Sterne bleiben, wie sie sind.

**Rückmeldung am Bildschirm**

- Der Druckring bleibt und zeigt den Druck aus der Geste.
- Der Pickel verformt sich mit: beim Quetschen wird er zwischen den Fingern schmal und hoch, beim Ziehen breit und flach.
- Hinweise beim ersten Auftreten: "Quetschen oder ziehen!", "Erst quetschen, dann ziehen!", "Boss! Quetschen, ziehen, quetschen!".

**Maus (Desktop)**

- Mit der Maus gibt es keine zwei Finger. Dort bleibt die alte Mechanik: gedrückt halten füllt den Druck über die Zeit, loslassen wertet aus, egal welche Geste der Pickel verlangt.
- Touch und Maus sind damit nicht mehr gleichwertig (anders als in Abschnitt 2 ursprünglich vorgesehen). Am Touchscreen gibt es das Halten nicht mehr.

**Kleinigkeiten aus dem Test von Phase 2**

- Eine Runde, in der die Figur flüchtet, gibt 0 Sterne.
- Rote Flecken verblassen nach einigen Sekunden, damit das Bild nicht zukleistert.

Alle neuen Zahlen liegen wie bisher in `data/balancing.tres`. Sie sind Startwerte und werden nach dem Test am Handy angepasst.

### Phase 4 – Daumenarbeit

> Gebaut und getestet. Phase 5 ändert Tempo, Platz und Aussehen der Leiste, die Regel für unreife Pickel und einige Startwerte. Phase 6 ersetzt Schritte, Leiste und Fehlerzähler.

Rückmeldung nach dem Test von Phase 3: Zwei Finger sind richtig, aber "im richtigen Moment loslassen" bleibt langweilig, und die freie Wahl zwischen Quetschen und Ziehen ist unklar. Die Schwierigkeit soll darin liegen, **den linken und den rechten Daumen richtig zu bewegen**. Diese Phase ersetzt die Druck-Mechanik aus Abschnitt 3.2 und Phase 3 vollständig: Es gibt keinen Druckring, keine Druckzonen und kein Halten mehr, auch nicht mit der Maus.

**Die Idee in einem Satz:** Beide Daumen neben den Pickel legen, dann sagt eine Leiste Schritt für Schritt an, welcher Daumen drücken (oder ziehen) soll: links, rechts oder beide. Mit jedem richtigen Schritt schwillt der Pickel an, beim letzten ploppt er.

**Pickeltypen**

| Typ | Aussehen | Was zu tun ist |
|---|---|---|
| Quetsch-Pickel | rund, weißer Kopf, Pfeile nach innen | Daumen nach innen schieben |
| Zieh-Pickel | flach und breit, sitzt unter der Haut, Pfeile nach außen | Daumen nach außen ziehen |
| Tiefer Brocken | größer und dunkler | erst Quetsch-Schritte, dann Zieh-Schritte |
| Boss | sehr groß, einer pro Level, kommt zuletzt | lange Folge aus Quetschen und Ziehen, engere Zone |
| Mitesser | kleiner dunkler Punkt | mit einem Finger wegwischen, unverändert |

Jeder Pickel ist entweder zum Quetschen oder zum Ziehen, nie zur freien Wahl. Die beiden Arten müssen sich auf einen Blick unterscheiden.

**Die Daumen-Leiste**

- Sobald zwei Daumen einen Pickel greifen, erscheint über dem Pickel eine waagerechte Leiste, so platziert, dass die Daumen sie nicht verdecken. In der Mitte sitzt der Pickel, die linke Hälfte gehört dem linken Daumen, die rechte dem rechten.
- Auf jeder Hälfte läuft eine Marke mit, die zeigt, wie weit dieser Daumen sich seit dem Aufsetzen bewegt hat: beim Quetschen zur Mitte hin, beim Ziehen von der Mitte weg.
- Die Leiste zeigt für den aktuellen Schritt, welche Seite dran ist: Die aktive Hälfte leuchtet, hat eine grüne Zielzone und dahinter eine rote Zone. Die andere Hälfte ist ausgegraut: Dieser Daumen muss stillhalten.
- Unter der Leiste zeigen Punkte, wie viele Schritte geschafft sind und wie viele noch fehlen.
- Die ersten Male steht zusätzlich ein Wort dabei: "Links!", "Rechts!", "Beide!".

**Ein Schritt (Pumpen)**

1. Der angesagte Daumen (oder beide) bewegt sich, bis seine Marke in der grünen Zone ist. Bleibt sie dort einen kurzen Moment (0,12 s), ist der Schritt geschafft: "Knack!", der Pickel schwillt an.
2. Danach gehen die Daumen zurück in die Ausgangslage. Erst dann beginnt der nächste Schritt.
3. Der letzte Schritt ist immer "Beide!" und lässt den Pickel ploppen.

Die Schrittfolge wird pro Pickel ausgewürfelt (z. B. links, rechts, beide oder rechts, rechts, beide).

**Fehler**

- *Zu fest:* Die Marke rutscht in die rote Zone.
- *Falscher Daumen:* Der Daumen, der stillhalten soll, bewegt sich deutlich.
- Folge jedes Fehlers: Aua, Combo weg, der Pickel wird sichtbar röter und entzündeter, und der Schritt muss nach dem Zurückgehen wiederholt werden. Geschaffte Schritte bleiben erhalten.
- Beim dritten Fehler am selben Pickel ist er **zerquetscht**: Punktabzug, großes Aua, und er hinterlässt eine wunde Stelle. Der Boss wird nie zerquetscht, bei ihm gibt es nur Aua.
- Wer die Daumen abhebt, verliert nichts: Die geschafften Schritte bleiben, der Pickel reift weiter.
- Unreife Pickel: Schon der erste Schritt gibt nur Aua.

**Der Pickel zeigt, wie es steht**

- Während eines Schritts verformt er sich mit den Daumen: beim Quetschen wird er schmal und hoch, beim Ziehen breit und flach, einseitig, wenn nur ein Daumen arbeitet.
- Mit jedem geschafften Schritt wird er größer, der Kopf wölbt sich weiter heraus und er wackelt stärker. Vor dem letzten Schritt zittert er sichtbar: gleich ist es so weit.
- Jeder Fehler macht ihn röter, mit einem entzündeten Hof.
- Der Plopp nach einer fehlerfreien Folge ist deutlich größer und schöner als einer mit Fehlern.

**Wunde Stellen**

- Ein Pickel, der von selbst platzt oder zerquetscht wird, hinterlässt eine wunde Stelle. Sie bleibt 15 Sekunden und heilt dann ab.
- Wer eine wunde Stelle berührt (Finger setzt darauf auf): Die Figur schreit und weint ("AUAAA!", Wein-Gesicht für kurze Zeit unabhängig vom Aua-Meter, kräftiges Wackeln), dazu Punktabzug, großes Aua und Combo weg.
- Wunde Stellen sind damit Hindernisse beim Aufsetzen der Daumen. Neue Pickel halten Abstand zu ihnen.
- Der Fleck nach einem Plopp mit Fehlern ist harmlos und verblasst wie bisher.

**Punkte**

| Ereignis | Punkte | Aua |
|---|---|---|
| Plopp ohne Fehler | 100 × Combo, Combo +1 (Tiefer Brocken 200, Boss 500) | 0 |
| Plopp mit Fehlern | die Hälfte, ohne Combo | 0 |
| Fehler: zu fest | 0 | +12 |
| Fehler: falscher Daumen | 0 | +6 |
| Zerquetscht (dritter Fehler) | −50 | +15 |
| Von selbst geplatzt | −50 | +8 |
| Wunde Stelle berührt | −100 | +20 |
| Mitesser weggewischt | 75, Combo unberührt | 0 |

**Startwerte** (alle in `data/balancing.tres`, Abstände in Pixeln der Basisauflösung, 10 px sind am Handy etwa 1 mm)

- Griff wie in Phase 3: Der Pickel liegt zwischen den beiden Fingern. Für Quetsch-Schritte müssen die Daumen mindestens 280 px auseinander aufsetzen, sonst fehlt der Weg; liegen sie enger, erscheint "Weiter außen ansetzen!".
- Linker Daumen ist der Finger weiter links auf dem Bildschirm.
- Ausgangslage: Bewegung unter 15 px. Grüne Zone: 45 bis 85 px. Rot: ab 85 px. Stillhalten: unter 30 px.
- Boss: grüne Zone 55 bis 80 px.
- Schritte: Quetsch- und Zieh-Pickel 2 im Gesicht, 3 auf Rücken und Brust. Tiefer Brocken 2 + 2. Boss 3 + 3.
- Level sollen weiter 60 bis 90 Sekunden dauern; da ein Pickel jetzt länger dauert, werden Anzahl und Abstände neu eingestellt.

**Maus (Desktop)**

Mit der Maus lassen sich Menüs bedienen und Mitesser wegwischen. Pickel brauchen zwei Daumen; ein Klick darauf zeigt "Zwei Daumen am Handy!". Das Spiel ist ein Handy-Spiel.

**Aus dem Test von Phase 3**

- Setzt ein Daumen beim Greifen auf einem benachbarten Mitesser auf, darf das kein Wischen auslösen: Kommt der zweite Finger dazu und entsteht ein Griff, gilt der Griff, ohne Strafe.

### Phase 5 – Ruhiger, klarer, hübscher

> Gebaut und getestet. Tempo, Reife-Regel und Tutorial-Rahmen bleiben; Phase 6 ersetzt Schritte und Daumen-Leiste.

Rückmeldung vom Handy-Test der Phase 4: Die Grundidee macht Spaß, aber das Spiel ist viel zu schwer und zu stressig. Es kommen zu viele Pickel auf einmal, die Leiste springt mit dem Pickel herum, sie sieht nach Baustelle aus, und niemand erklärt, wie das Spiel geht und wann ein Pickel reif ist. Diese Phase ändert die Regeln der Daumenarbeit nicht, sondern Tempo, Platz der Leiste, Aussehen und Erklärung.

**Ziel:** Man arbeitet in Ruhe an einem Pickel nach dem anderen. Schwer ist die Daumenarbeit, nicht die Menge.

**Weniger auf einmal**

- Auf dem Gesicht sind höchstens 2 Pickel gleichzeitig da, auf Rücken und Brust höchstens 3. Mitesser und Boss zählen mit.
- Nachschub statt Takt: Ein neuer Pickel erscheint erst, wenn Platz ist, und dann frühestens 2 s nach dem letzten Verschwinden. Die Runde beginnt mit einem einzigen Pickel.
- Pickel lassen sich mehr Zeit: unreif 2 bis 3 s (kein langes Warten), reif 12 bis 16 s, überreif 5 s. Die Brust bleibt schneller als die anderen (Faktor wie bisher).
- Weniger Pickel pro Runde, Startwerte: Gesicht 4 Quetsch, 4 Zieh, 2 Mitesser, Boss. Rücken 5, 5, 2, 1 Tiefer, Boss. Brust 5, 5, 3, 2 Tiefe, Boss.
- Eine Runde dauert für jemanden, der ohne Eile spielt, 60 bis 90 s. Das Zeitlimit steigt auf 120 s, damit es nur noch Trödeln beendet.
- Sterne-Schwellen wieder bei etwa 25, 50 und 75 % des Maximums.

**Unreif heißt: geht noch nicht**

- Ein unreifer Pickel lässt sich nicht greifen. Wer es versucht, sieht "Noch nicht reif!" und sonst nichts: kein Aua, kein Combo-Verlust. Die Strafe aus Phase 4 entfällt.
- Reife muss man auf einen Blick sehen, ohne Text:
  - unreif: klein, blass, flach, ohne Pfeile und ohne Schritt-Punkte
  - reif: deutlich größer, kräftige Farbe, weißer Kopf (Quetsch) bzw. dunkler Kern (Zieh), die Pfeile erscheinen, einmal kurzes Aufploppen beim Reifwerden
  - überreif: gelblich, zittert, ein Ring läuft ab und zeigt, wie lange er noch hält
- Der gegriffene Pickel bekommt einen hellen Ring, damit klar ist, zu welchem Pickel die Leiste gehört.

**Die Leiste steht oben**

- Die Daumen-Leiste hat einen festen Platz oben auf dem Bildschirm, direkt unter Aua-Meter, Punkten und Zeit. Sie wandert nicht mehr und ist immer zu sehen.
- Ohne Griff zeigt sie gedämpft, was zu tun ist ("Zwei Daumen an einen reifen Pickel"). Mit Griff zeigt sie den Schritt wie bisher.
- Die Figur rückt so weit nach unten bzw. wird so skaliert, dass keine Spawn-Zone unter Anzeige und Leiste liegt. Das gilt auch auf kurzen Bildschirmen (Basisgröße 720 × 1280).
- Texte zum gegriffenen Pickel ("Knack!", "Zu fest!") erscheinen am Pickel, nicht an der Leiste. Der Anzeigebereich oben bleibt frei von schwebenden Texten.

**Die Leiste wird hübsch und lesbar**

- Abgerundete Tafel im Stil der Knöpfe, keine harten Rechtecke und keine Schraffur.
- An den Enden je ein Daumen-Symbol mit "L" und "R". Der Daumen, der dran ist, leuchtet und wippt; der andere ist ausgegraut mit einem kleinen Schloss oder "still".
- Ein großer, bewegter Pfeil zeigt die Richtung (nach innen oder außen). Die grüne Zone pulsiert leicht, solange der Daumen noch nicht drin ist, und füllt sich, während er darin verweilt.
- Marker gleiten weich; bei "Knack!" blitzt die Leiste kurz grün, bei einem Fehler rot und wackelt.
- Die Wörter "Links!", "Rechts!", "Beide!", "Zurück!" stehen groß in der Mitte der Leiste, immer, nicht nur bei den ersten Pickeln.
- Schritte als Reihe von Punkten, Fehler als bis zu drei kleine Pflaster oder Kreuze, beides in der Leiste und nicht darunter.
- Pickel, Hinweise und Anzeige bekommen denselben Stil (runde Formen, weiche Schatten, dieselben Farben). Nichts davon braucht neue Bilddateien.

**Etwas nachsichtiger**

Startwerte, nach dem nächsten Test anpassen: Ruhe unter 20 px, grün 35 bis 90 px, rot ab 90 px, stillhalten unter 45 px, Boss grün 45 bis 85 px, Mindestabstand der Daumen für Quetsch-Schritte 240 px.

Wer bei einem reifen Quetsch-Pickel zu eng ansetzt oder nur einen Daumen auflegt, sieht zwei blasse Kreise links und rechts vom Pickel, die zeigen, wo die Daumen hingehören.

**Tutorial**

- Startet beim ersten Spielstart von selbst vor der Levelauswahl. Danach über einen Knopf "So geht's" im Hauptmenü. Dass es gesehen wurde, steht im Spielstand.
- Es läuft auf dem Gesicht, ohne Zeit, ohne Punkte, ohne Aua-Meter. Man kann nichts verlieren. "Überspringen" ist immer erreichbar.
- Jeder Schritt hat ein bis zwei kurze Sätze in großer Schrift und, wo etwas zu tun ist, zwei Geister-Daumen, die die Bewegung vormachen. Es geht weiter, sobald man es selbst geschafft hat.
- Ablauf:
  1. Reif oder nicht: Drei Pickel nebeneinander, beschriftet mit "Noch nicht reif", "Reif!", "Platzt gleich!". Dann wächst ein unreifer Pickel vor den Augen heran. "Nur reife Pickel gehen auf."
  2. Greifen: "Leg beide Daumen links und rechts neben den Pickel." Zielkreise zeigen, wo.
  3. Quetsch-Pickel: Die Leiste wird erklärt, während man sie benutzt: "Die Leiste sagt, welcher Daumen dran ist", dann ein Schritt mit einem Daumen, "Zurück!", und zum Schluss "Beide!" bis zum Plopp.
  4. Zieh-Pickel: dasselbe nach außen. "Flache lila Pickel ziehst du auseinander."
  5. Fehler: "Nicht ins Rote!" und "Der andere Daumen hält still." Man probiert es an einem Pickel aus, Fehler kosten hier nichts. "Drei Fehler, und er ist zerquetscht."
  6. Mitesser: "Mit einem Finger wegwischen."
  7. Wunde Stelle: "Nicht anfassen, das tut weh!" Eine ist zu sehen; wer sie antippt, hört ihn schreien, ohne Folgen.
  8. "Später kommen dicke Brocken: erst quetschen, dann ziehen. Los geht's!" Danach die Levelauswahl.
- Mit der Maus lassen sich die Daumen-Schritte nicht ausführen. Dort zeigt jeder Schritt zusätzlich "Weiter".
- Die Hinweise beim ersten Auftauchen von Quetsch-Pickel, Zieh-Pickel und Mitesser entfallen im Spiel, das Tutorial deckt sie ab. Die für Tiefen Brocken und Boss bleiben, höchstens einer gleichzeitig.

### Phase 6 – Fingerspitzengefühl

Rückmeldung vom Handy-Test der Phase 5: Man legt die Daumen an und schaut dann nur noch auf die Leiste oben und befolgt Anweisungen. Den Pickel sieht man dabei gar nicht an. Das ist nicht lustig. Was zu tun ist, soll man **am Pickel selbst** sehen, und es soll sich wie eine kleine Operation anfühlen: ruhig, genau, mit einem Pickel, der sichtbar lebt.

Diese Phase ersetzt Schritte, Daumen-Leiste und Fehlerzähler aus Phase 4 und 5 vollständig. Es bleiben: der Zwei-Daumen-Griff, Quetsch- und Zieh-Pickel, Tiefer Brocken, Boss, Mitesser, Reife, wunde Stellen, das ruhige Tempo aus Phase 5 und die Trennung von Touch und Maus.

**Grundidee: gleichmäßig auf beiden Seiten**

Ein Pickel hat eine linke und eine rechte Seite. Jeder Daumen bearbeitet seine Seite, stufenlos: So weit der Daumen geht, so weit ist die Seite gequetscht (oder gezogen). Der Pickel geht nur auf, wenn **beide Seiten gleich weit** sind und man ihm Zeit lässt.

- **Seitendruck.** Jede Seite hat einen Wert von 0 bis 1, der direkt dem Weg des Daumens folgt (nach innen beim Quetschen, nach außen beim Ziehen). Daumen zurück heißt Druck zurück. Es gibt keine Schritte und kein "Zurück!" mehr.
- **Der Kopf kommt langsam.** Der Pickel hat einen Fortschritt von 0 bis 1 (beim Quetsch-Pickel der weiße Kopf, der herauskommt; beim Zieh-Pickel die Pore, die aufgeht, und der Kern, der hochkommt). Er steigt mit begrenztem Tempo bis zum Druck der schwächeren Seite, und nur solange beide Seiten im Gleichgewicht sind. Bei 1 ploppt er. Der Fortschritt sinkt nicht, auch nicht beim Loslassen.
- **Schief.** Sind die Seiten zu unterschiedlich, wird der Pickel eiförmig zur stärkeren Seite hin, diese Seite läuft rot an (Farbverlauf von dort), der Kopf kommt nicht weiter und der Pickel wird gereizt.
- **Zu fest.** Drückt man deutlich weiter, als der Kopf schon ist, wird der Pickel ebenfalls gereizt. Man drückt also, wartet, bis er nachgibt, und drückt weiter.
- **Reizung** ersetzt den Fehlerzähler. Ein Wert von 0 bis 1, sichtbar als Röte und entzündeter Hof. Er steigt, solange man schief oder zu fest arbeitet, umso schneller, je schlimmer; er sinkt langsam, wenn man es richtig macht. Das Aua-Meter steigt mit. Bei 1 ist der Pickel zerquetscht (Punktabzug, wunde Stelle). Der Boss wird nie zerquetscht, er tut nur immer weiter weh.
- **Sauber oder nicht.** Blieb die Reizung die ganze Zeit unter einem Drittel, ist es ein sauberer Plopp (volle Punkte mal Combo, Combo +1). Sonst halbe Punkte ohne Combo, und die Combo ist weg, sobald die Schwelle überschritten wird.

**Ungleich gewachsene Pickel**

Manche Pickel sind schief gewachsen: Eine Seite ist von Anfang an dicker (eiförmig), sie hat einen Vorsprung beim Seitendruck. Dann muss erst der andere Daumen nachziehen, bis der Pickel rund und symmetrisch aussieht, und danach arbeiten beide gleichmäßig weiter bis zum Plopp. Wer bei so einem Pickel einfach beide Daumen gleich bewegt, arbeitet schief.

- Gesicht: etwa jeder dritte Pickel ist schief, und nur leicht. Rücken und Brust: mehr als die Hälfte, und stärker.
- **Tiefer Brocken:** erst quetschen, bis der Kopf draußen ist, dann am selben Pickel ziehen, bis er ploppt. Unterwegs verrutscht der Inhalt einmal: Die dicke Seite wandert sichtbar auf die andere Seite, man muss nachregeln.
- **Boss:** wie der Tiefe Brocken, gibt langsamer nach, verträgt weniger Schieflage und verrutscht mehrmals.

**Der Pickel ist die Anzeige**

Es gibt keine Leiste, keine Zonen, keine Marker und keine Schritt-Punkte. Alles, was man wissen muss, zeigt der Pickel, mit weichen Übergängen:

- **Form.** Beide Hälften werden einzeln gezeichnet und folgen ihrem Seitendruck. Gequetscht wird eine Hälfte schmaler und wölbt sich hoch, gezogen wird sie flach und breit. Ungleich ergibt ein Ei. Symmetrisch heißt: richtig.
- **Kopf und Kern.** Der weiße Kopf (bzw. Pore und Kern) wächst mit dem Fortschritt. Die Haut spannt und glänzt immer mehr. Kurz vor dem Plopp zittert der Pickel, und ein erstes Tröpfchen zeigt sich.
- **Farbe.** Gesund rosarot bei guter Arbeit. Rot mit Verlauf von der überlasteten Seite bei Schieflage, rot von beiden Seiten bei zu viel Druck. Der entzündete Hof zeigt die gesamte Reizung. Wo die Daumen drücken, wird die Haut blass, wie echte Druckstellen.
- **Pfeile am Pickel.** Die Pfeile links und rechts bleiben (nach innen bzw. außen). Die Seite, die nachziehen muss, bekommt einen großen, pulsierenden Pfeil; die Seite, die zu weit ist, einen kleinen, der zurück zeigt. Im Gleichgewicht sind beide gleich und ruhig.
- **Lupe.** Beim Greifen wächst der Pickel weich auf etwa die doppelte Größe, damit man ihn zwischen den Daumen gut sieht. Beim Loslassen schrumpft er zurück.
- **Bewegung.** Alles federt leicht nach (wabbelig, nicht steif). Beim Verrutschen wabert der Pickel sichtbar von einer Seite zur anderen.
- **Plopp.** Sauber: Der Inhalt spritzt in einem Bogen heraus, der Pickel fällt in sich zusammen, kleiner Krater, der verblasst. Unsauber: kleiner, schmierig, roter Fleck. Zerquetscht: wie bisher, wunde Stelle.
- **Die Figur spielt mit.** Sie kneift die Augen zusammen, solange die Reizung steigt, und atmet nach einem sauberen Plopp erleichtert auf (kurzes "Aaah" als Text, Soundname `relief`).
- **Wenig Text.** Keine Wörter für jeden Handgriff. Nur bei den ersten Malen pro Runde ein kurzer Hinweis am Pickel: "Schief!", "Nicht so fest!".

Die Anzeige oben ist wieder nur Aua-Meter, Punkte, Combo und Zeit. Die Figur rückt zurück nach oben und nutzt den frei gewordenen Platz.

**Loslassen**

Daumen abheben kostet nichts. Der Fortschritt bleibt, der Seitendruck ist weg (die Hälften federn zurück), die Reizung klingt langsam ab. Man kann neu greifen und weitermachen.

**Startwerte**

Alle Werte in die Balancing- bzw. Leveldaten, nach dem Handy-Test anpassen:

- Voller Seitendruck: 60 px Daumenweg beim Quetschen, 90 px beim Ziehen.
- Gleichgewicht: Unterschied der Seiten höchstens 0,3. Boss 0,2.
- Zu fest: Seitendruck mehr als 0,4 über dem Fortschritt.
- Nachgeben: von 0 bis 1 in mindestens 2 s. Tiefer Brocken 2,5 s je Abschnitt, Boss 3 s je Abschnitt.
- Reizung: steigt mit (Überschreitung × 1,5) pro Sekunde, sinkt mit 0,1 pro Sekunde bei guter Arbeit und ohne Griff. Eine volle Reizung entspricht 30 Aua.
- Schief gewachsen: Vorsprung 0,2 bis 0,35 auf dem Gesicht, 0,25 bis 0,45 auf Rücken und Brust.
- Mindestabstand der Daumen für Quetsch-Pickel und die Zielkreise bleiben wie in Phase 5.
- Punkte wie bisher: sauber 100 / 200 / 500 mal Combo, unsauber die Hälfte, zerquetscht −50, wunde Stelle berührt −100.
- Anzahl und Nachschub je Level so, dass eine ruhige Runde wieder 60 bis 90 s dauert.

**Tutorial**

Das Tutorial wird für die neue Spielweise neu geschrieben, gleicher Rahmen wie in Phase 5 (Gesicht, nichts zu verlieren, Geister-Daumen, "Überspringen"):

1. Reif oder nicht (wie bisher).
2. Greifen: beide Daumen neben den Pickel. "Schau auf den Pickel."
3. Gleichmäßig quetschen: "Drück mit beiden Daumen langsam und gleich fest. Warte, bis der Kopf kommt."
4. Schief gewachsen: ein eiförmiger Pickel. "Der ist schief. Zieh erst mit dem anderen Daumen nach, bis er rund ist."
5. Was schiefgeht: Man soll einmal absichtlich schief und einmal zu fest drücken und sieht die Röte. "Rot heißt: Es tut weh."
6. Zieh-Pickel: dasselbe nach außen.
7. Mitesser, wunde Stelle, Ausblick auf die dicken Brocken (wie bisher).

Wer das Tutorial der Phase 5 schon gesehen hat, bekommt das neue einmal.

### Phase 7 – Politur

- Echte Sounds (eigene Jammer-Aufnahmen, Plopp-Geräusche), Lautstärke-/Stumm-Schalter.
- Vibration am Handy bei Plopp (falls vom Browser unterstützt).
- Schönere Übergänge, Konfetti bei drei Sternen.
- Optional: Geheimlevel, das nach drei Sternen in allen Leveln erscheint.
- Optional: automatisches Deployment per GitHub Action auf GitHub Pages.

---

## 5. Assets und Austauschbarkeit

**Wichtigste Anforderung:** Das Comic-Gesicht ist anfangs ein Platzhalter und wird später durch ein echtes Comic-Bild von mir ersetzt. Der Austausch darf **keine Code-Änderung** erfordern.

### 5.1 Platzhalter

- Erzeuge ein simples Comic-Gesicht als SVG (Kopf, Augen, Mund, Haare, Ohren), in drei Ausdrücken:
  - `face_neutral.svg`
  - `face_twitch.svg` (zusammengekniffene Augen)
  - `face_cry.svg` (jammernd, offener Mund)
- Pickel, Druckring und Partikel werden ebenfalls als einfache SVGs oder direkt per `_draw()` gezeichnet.
- Für Phase 2 analog einfache Platzhalter für Rücken und Brust.

### 5.2 Austausch-Regeln

- Alle austauschbaren Bilder liegen in `assets/character/` mit festen Dateinamen. Wer ein Bild ersetzt, überschreibt einfach die Datei (SVG oder PNG).
- Alle Ausdrucksbilder einer Region haben dasselbe Seitenverhältnis (Vorgabe: 3:4 Hochformat), damit Positionen gültig bleiben.
- Pickel-Positionen werden **nicht** in Pixeln hart codiert, sondern über **Spawn-Zonen in normalisierten Koordinaten** (0–1 relativ zum Bild) in den Leveldaten definiert, z. B. Stirn, linke Wange, rechte Wange, Nase, Kinn.
- Innerhalb der Zonen werden Pickel zufällig mit Mindestabstand verteilt.
- **Debug-Overlay** (per Taste `D` oder Flag in der Konfiguration): zeigt die Spawn-Zonen halbtransparent über dem Bild, damit ich sie nach dem Bildtausch leicht anpassen kann.

### 5.3 Sounds

- Ein `SoundManager` (Autoload) spielt Sounds über Namen ab (`pop`, `ouch_small`, `ouch_big`, `fail`, `win`).
- Fehlt die zugehörige Datei in `assets/sounds/`, wird still übersprungen, ohne Fehler. So kann ich Aufnahmen später einfach hineinlegen.

### 5.4 README für den Austausch

Lege eine `assets/README.md` an, die kurz erklärt: welche Dateien es gibt, welches Format und Seitenverhältnis sie brauchen, wie man Spawn-Zonen anpasst und welche Sound-Dateinamen erwartet werden.

---

## 6. Projektstruktur

```
project.godot
export_presets.cfg
PLAN.md
README.md
assets/
  README.md
  character/        # austauschbare Figurenbilder
  pimples/
  ui/
  sounds/
data/
  balancing.tres    # alle Balancing-Werte
  levels/
    face.tres       # Leveldaten: Bilder, Spawn-Zonen, Anzahl, Zeit, Sterne-Schwellen
scenes/
  main_menu.tscn
  game.tscn
  result.tscn
  pimple.tscn
  hud.tscn
scripts/
  autoload/
    game_state.gd   # aktuelles Level, Punkte, Szenenwechsel
    sound_manager.gd
    save_manager.gd # ab Phase 2
  resources/
    level_data.gd   # Custom Resource
    balancing.gd    # Custom Resource
  game.gd
  pimple.gd
  character.gd      # Ausdrücke, Wackeln
  hud.gd
  main_menu.gd
  result.gd
```

### Architektur-Hinweise

- **Datengetrieben:** Ein Level ist eine `LevelData`-Resource. Ein neues Level (Rücken, Brust) entsteht durch eine neue `.tres`-Datei, nicht durch neuen Code.
- **Pickel als eigene Szene** mit Zustandsautomat (`UNRIPE`, `RIPE`, `OVERRIPE`, `PRESSING`, `POPPED`, `BURST`) und Signalen (`popped(quality)`, `failed(reason)`, `burst`). `game.gd` reagiert auf die Signale und kümmert sich um Punkte, Combo und Aua.
- **Pickeltypen** (Phase 2) als Varianten derselben Basis, damit die Kernlogik nicht dupliziert wird.
- **Immer nur ein Pickel gleichzeitig** in Bearbeitung. Ab Phase 3 mit zwei Fingern an diesem einen Pickel.

---

## 7. Web-Export und Deployment

- Export-Preset "Web" in `export_presets.cfg` anlegen, Thread-Support deaktiviert, Ausgabe nach `build/web/index.html`.
- `build/` in `.gitignore`.
- In der `README.md` dokumentieren:
  - wie man das Projekt in Godot öffnet,
  - wie man den Web-Export per Kommandozeile baut (`godot --headless --export-release "Web" build/web/index.html`),
  - wie man lokal testet (z. B. `python3 -m http.server` im Ordner `build/web`),
  - wie man auf GitHub Pages deployt.

---

## 8. Arbeitsweise für die Implementierung

1. Projektgerüst, Einstellungen (Abschnitt 2) und Ordnerstruktur anlegen.
2. Platzhalter-Assets erzeugen.
3. Pickel-Szene mit Zustandsautomat und Druckring bauen und isoliert testbar machen.
4. Spielszene mit Figur, Spawn-Zonen, HUD, Punkte- und Aua-Logik.
5. Menü und Ergebnis-Screen, Szenenwechsel.
6. Effekte und Feinschliff für Phase 1.
7. Web-Export einrichten und prüfen.
8. Erst danach und nur auf ausdrücklichen Wunsch: Phase 2, dann Phase 3, dann Phase 4, dann Phase 5, dann Phase 6, dann Phase 7.

Nach jedem Schritt prüfen, dass das Projekt fehlerfrei lädt (`godot --headless --import` bzw. Start der Hauptszene). Am Ende von Phase 1 kurz zusammenfassen, was umgesetzt wurde, welche Balancing-Werte gewählt wurden und was ich zum Austauschen des Gesichts tun muss.
