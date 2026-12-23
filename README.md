# Plopp

Ein kleines Browser-Minispiel (vor allem fürs Handy): Pickel mit beiden Daumen ausdrücken, ruhig
und gleichmäßig von beiden Seiten. Was zu tun ist, zeigt der Pickel selbst.
Gebaut mit Godot 4 und GDScript, exportiert für das Web. Der vollständige Plan steht in
[`PLAN.md`](PLAN.md).

## Voraussetzungen

- **Godot 4.7.2-stable** (Standard-Version, nicht .NET). Die genaue Version steht in
  [`.godot-version`](.godot-version).
- **Web-Exportvorlagen** für genau diese Version. Im Editor: *Editor → Export-Vorlagen verwalten →
  Herunterladen und installieren*. Ohne Editor: aus `Godot_v4.7.2-stable_export_templates.tpz`
  (GitHub-Release [godotengine/godot-builds 4.7.2-stable](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable))
  die Dateien `templates/web_*.zip` und `templates/version.txt` nach
  `~/.local/share/godot/export_templates/4.7.2.stable/` entpacken (Linux; unter Windows
  `%APPDATA%\Godot\export_templates\4.7.2.stable\`, unter macOS
  `~/Library/Application Support/Godot/export_templates/4.7.2.stable/`).
- Für die Prüfungen zusätzlich: `gdtoolkit` (`pip install "gdtoolkit==4.*"`, liefert `gdlint` und
  `gdformat`) und `python3`.

## Projekt in Godot öffnen

1. Godot 4.7.2 starten.
2. Im Projektmanager *Importieren* wählen und die Datei `project.godot` in diesem Ordner auswählen.
3. *Importieren & Bearbeiten*. Beim ersten Öffnen legt Godot den Ordner `.godot/` an (Cache, nicht
   eingecheckt).

Alternativ direkt von der Kommandozeile:

```sh
godot --editor --path .
```

Das Spiel startet mit F5 (Hauptszene `scenes/splash.tscn`: der Titel, ein Tipp darauf führt beim allerersten Mal ins Intro, sonst ins Menü). Im Web-Build zeigt davor die Seite `web/shell.html` den Ladebildschirm "Fundreas presents". Die Basisauflösung ist 720 × 1280
(Hochformat); am Desktop öffnet sich das Fenster verkleinert mit 450 × 800. Das Spiel ist ein
Handy-Spiel: Mit der Maus lassen sich nur Menüs bedienen und Mitesser wegwischen. Touch und Maus
werden getrennt behandelt („Emulate Touch From Mouse“ ist aus).

## Spielen

„Spielen“ zeigt beim ersten Mal das **Tutorial** (auf dem Gesicht, ohne Zeit, Punkte und
Aua-Meter, „Überspringen“ geht immer), danach die Levelauswahl: **Gesicht → Rücken → Brust**.
„So geht's“ im Hauptmenü zeigt das Tutorial jederzeit wieder. Gesicht ist von Anfang an offen,
jedes weitere Level öffnet sich, sobald das Level davor mindestens einen Stern hat. Bestwerte,
Sterne und „Tutorial gesehen“ werden gespeichert (`user://save.json`, im Browser in IndexedDB).

Eine Runde beginnt mit **einem** Pickel. Neue kommen erst, wenn Platz ist (Gesicht höchstens 2
gleichzeitig, Rücken und Brust 3, Mitesser und Boss zählen mit), und frühestens 3,5 s (Gesicht),
3 s (Rücken) bzw. 2 s (Brust) nachdem zuletzt einer kam oder verschwand. Zeitlimit 120 s.

**Reife:** unreif = klein, blass, flach, ohne Pfeile (lässt sich nicht greifen: „Noch nicht
reif!“, ohne Strafe); reif = größer, kräftige Farbe, Pfeile, ploppt beim Reifwerden kurz auf;
überreif = gelblich, zittert, ein oranger Ring läuft ab, dann platzt er.

Am Handy: **beide Daumen** links und rechts neben einen reifen Pickel legen. Er wächst auf etwa
die doppelte Größe (Lupe), damit man ihn zwischen den Daumen gut sieht. Es gibt keine Leiste:
**der Pickel ist die Anzeige.**

- **Jeder Daumen drückt seine Seite.** So weit der Daumen geht, so weit ist die Seite gequetscht
  (Quetsch-Pickel: nach innen, 60 Pixel ≈ 6 mm sind voll) oder gezogen (Zieh-Pickel: nach außen,
  90 Pixel). Daumen zurück heißt Druck zurück. Die beiden Hälften des Pickels folgen ihrem Daumen:
  gequetscht wird eine Hälfte schmaler und höher, gezogen flacher und breiter.
- **Der Kopf kommt langsam.** Der weiße Kopf wächst (bzw. die Pore öffnet sich und der Kern kommt
  hoch), aber nur bis zur schwächeren Seite, nur solange beide Seiten gleich weit sind, und nicht
  schneller als in 2 s von 0 bis voll. Kurz vor dem Plopp zittert er, ein Tröpfchen zeigt sich.
  Der Fortschritt geht nie zurück, auch nicht beim Loslassen.
- **Schief** (Seiten mehr als 0,3 auseinander; Boss 0,2): der Pickel wird eiförmig, die stärkere
  Seite läuft von außen rot an, der Kopf kommt nicht weiter, und er wird gereizt. Der Pfeil der
  Seite, die nachziehen muss, wird groß und pulsiert; die Seite, die zu weit ist, hat einen
  kleinen Pfeil zurück. Im Gleichgewicht sind beide Pfeile gleich und ruhig.
- **Zu fest** (eine Seite mehr als 0,4 weiter als der Kopf): rot von beiden Seiten, gereizt.
  Also drücken, warten, bis er nachgibt, weiterdrücken.
- **Reizung** (0 bis 1) steigt, solange schief oder zu fest gearbeitet wird (Überschreitung × 1,5
  pro Sekunde), und sinkt langsam (0,1 pro Sekunde) bei guter Arbeit und ohne Griff. Sie zeigt
  sich als entzündeter Hof, ab einem Drittel mit pulsierendem Ring, später mit einem Wut-Zeichen.
  Das Aua-Meter steigt mit (volle Reizung = 30 Aua), die Figur kneift die Augen zusammen. Bei
  voller Reizung ist der Pickel **zerquetscht** (−50, weitere 15 Aua, wunde Stelle). Der Boss wird
  nie zerquetscht, er tut nur weiter weh.
- **Sauber oder nicht:** blieb die Reizung die ganze Zeit unter einem Drittel, spritzt der Inhalt
  in einem Bogen heraus, der Pickel fällt in sich zusammen, ein kleiner Krater bleibt kurz, und
  die Figur atmet auf („Aaah…“): volle Punkte × Combo, Combo +1. Sonst ein kleiner, schmieriger
  roter Fleck, halbe Punkte ohne Combo; die Combo ist schon weg, sobald die Reizung ein Drittel
  erreicht.
- **Loslassen** kostet nichts: der Fortschritt bleibt, die Hälften federn zurück, die Reizung
  klingt ab. Neu greifen und weitermachen.
- Nur die ersten zwei Male pro Runde steht ein kurzer Hinweis am Pickel: „Schief!“, „Nicht so
  fest!“.

**Schief gewachsene Pickel:** Eine Seite ist von Anfang an dicker (eiförmig, Vorsprung 0,35 bis
0,45 auf dem Gesicht, bei etwa jedem dritten Pickel; 0,45 bis 0,6 auf Rücken und Brust, bei mehr
als der Hälfte). Erst den anderen Daumen nachziehen, bis er rund ist, dann beide gleichmäßig.
Wer beide Daumen gleich bewegt, arbeitet schief.

**Quetsch-Pickel** (rund, rosa, weißer Kopf, gelbe Pfeile nach innen): die Daumen mindestens 240
Pixel (etwa 2,4 cm) auseinander ansetzen; zu eng oder nur ein Daumen: zwei blasse Kreise zeigen,
wo die Daumen hingehören. **Zieh-Pickel** (flach, breit, lila, blaue Pfeile nach außen): Daumen
nach außen ziehen.

**Wunde Stellen:** Ein zerquetschter oder von selbst geplatzter Pickel hinterlässt eine wunde
Stelle (roter Fleck mit Ring), die 15 Sekunden bleibt: Wer dort einen Finger aufsetzt, bringt
die Figur zum Schreien (−100, viel Aua).

Punkte: sauberer Plopp 100 × Combo (Combo +0,5 je sauberem Plopp, bis ×4), gereizter Plopp die
Hälfte ohne Combo. Wird das Aua-Meter voll, flüchtet die Figur, und die Runde gibt keine Sterne.

Pickeltypen:

- **Mitesser** (kleiner dunkler Punkt): mit einem Finger **wischen**: antippen und mindestens
  90 Pixel wegziehen, ab der ersten Bewegung innerhalb von 0,6 s. 75 Punkte, die Combo bleibt.
  Landet ein Daumen beim Greifen auf einem Mitesser und der zweite bildet einen Griff um den
  Nachbarpickel, gilt der Griff, ohne Strafe.
- **Tiefer Brocken** (größer, dunkler, immer schief gewachsen): erst quetschen, bis der Kopf
  draußen ist (mindestens 2,5 s), dann am selben Pickel ziehen, bis er ploppt. Unterwegs verrutscht
  der Inhalt einmal: die dicke Seite wandert in 3 s sichtbar auf die andere Seite, man muss
  nachregeln. 200 Punkte. Beim ersten Auftauchen: „Erst quetschen, dann ziehen!“.
- **Boss** (riesig, böse Augenbrauen): einer pro Level, kommt als letzter. Wie der Brocken, gibt
  aber langsamer nach (3 s je Abschnitt), verträgt weniger Schieflage (0,2) und verrutscht zweimal;
  wird nie zerquetscht; 500 Punkte.

Mit der Maus: ein Klick auf einen Pickel zeigt „Zwei Daumen am Handy!“ (ohne Strafe), Mitesser
lassen sich wegwischen. Im Tutorial zeigt jeder Schritt „Weiter“.

Regionen: Am **Rücken** zuckt die Figur alle 8 bis 12 Sekunden kurz zur Seite, die Pickel
wandern mit. Auf der **Brust** reifen die Pickel schneller.

- **Taste `D`:** zeigt die Spawn-Zonen über der Figur (zum Anpassen nach einem Bildtausch).
- Bilder, Zonen, Sounds austauschen und neue Level anlegen: siehe
  [`assets/README.md`](assets/README.md).
- Alle Spielwerte (Griff, voller Daumenweg, Gleichgewicht, zu fest, Nachgeben, Abschnitte und
  Verrutschen von tiefem Brocken und Boss, Reizung, Reifezeiten, Aua, Punkte, wunde Stellen,
  Mitesser, Flecken, Hinweise, Aufatmen) stehen in `data/balancing.tres`, die Level-Werte (Pickel
  je Typ, Anteil und Vorsprung schief gewachsener Pickel, Reifefaktor, Zuckeln, Zonen, höchstens
  gleichzeitig, Nachschub-Pause, Zeit, Sterne-Schwellen) in
  `data/levels/face.tres`, `back.tres`, `chest.tres`. Die Reihenfolge der Level steht in
  `data/levels/levels.tres`.

## Web-Export per Kommandozeile

```sh
mkdir -p build/web
godot --headless --export-release "Web" build/web/index.html
```

Das Ergebnis liegt in `build/web/` (`index.html`, `index.js`, `index.wasm`, `index.pck` und
Icons). Der Ordner `build/` ist nicht eingecheckt, bis auf `build/.gdignore`: Die Datei sorgt
dafür, dass Godot die exportierten Dateien nicht als Projekt-Ressourcen importiert.

Das Export-Preset heißt „Web“ und ist ohne Thread-Support eingestellt, deshalb braucht der Server
keine besonderen COOP/COEP-Header.

## Lokal testen

```sh
cd build/web
python3 -m http.server 8000
```

Dann im Browser <http://localhost:8000> öffnen. Die Datei `index.html` direkt per Doppelklick
(`file://`) zu öffnen funktioniert nicht, es braucht einen Server.

Zum Testen am Handy im selben WLAN:

```sh
tools/serve_phone.sh        # Port 8000, oder: tools/serve_phone.sh 8080
```

Das Skript exportiert neu, passt **nur** `build/web/index.html` für reines http an (ohne https
ist der Browser kein „Secure Context“: der Eintrag wird aus der Liste fehlender Funktionen
genommen, und die Engine startet mit `--audio-driver Dummy`, also ohne Ton), zeigt die
LAN-Adresse (`http://<IP>:8000`) und startet den Server. Findet es die Stellen in der Datei nicht,
bricht es mit einer Meldung ab. Export-Preset und GitHub-Pages-Build bleiben unverändert.

## Prüfungen

```sh
tools/checks.sh          # Import, Hauptszene, Logik-/Ablauftests, gdlint, gdformat, Web-Export
tools/checks.sh --clean  # dasselbe, aber vorher .godot/ löschen (wie frischer Checkout)
```

Einzelne Testdateien: `godot --headless --path . --script res://tests/run_tests.gd -- test_thumbs.gd`.

Das Skript bricht mit einem Fehlercode ab, sobald eine Prüfung fehlschlägt. Jede `ERROR`- oder
`WARNING`-Zeile von Godot zählt als Fehler. Die Logik- und Ablauftests (`tests/run_tests.gd`)
laufen ohne Test-Framework headless: `tests/test_pimples.gd` (Seitendruck, Fortschritt,
Gleichgewicht, zu fest, Reizung, Zerquetschen, sauber oder gereizt, schief gewachsene Pickel,
Abschnitte und Verrutschen von Brocken und Boss, Loslassen, gleiches Ergebnis bei 30 und 120
Schritten pro Sekunde, Reifen, Mitesser, wunde Stellen, Flecken, Aussehen), `tests/test_game.gd`
(Punkte, Combo, Aua aus der Reizung, Hinweise, Augen zukneifen und Aufatmen, wunde Stellen,
Spawnen, Abstände, Levelende, Level und Regionen), `tests/test_thumbs.gd` (Griff mit zwei
Daumen, Daumenweg, Wechsel von Quetschen zu Ziehen, keine Leiste, Lupe, Zielkreise, Mitesser
unter dem Daumen, Wischen, Maus), `tests/test_flow.gd` (Speichern samt Tutorial-Version,
Freischalten, echte Touch- und Maus-Ereignisse mit einem sauberen Quetsch- und einem schief
gewachsenen Zieh-Pickel, Ablauf Menü → Tutorial/Levelauswahl → Spiel → Ergebnis → Weiter/Menü)
und `tests/test_tutorial.gd` (Tutorial-Schritte, absichtlich schief und zu fest, Überspringen,
Maus-„Weiter“, ganzes Tutorial mit echten Touch-Ereignissen). Die Tests schreiben nie in den
echten Spielstand, sondern in `user://test_save.json` und löschen ihn danach.

Screenshots der wichtigsten Zustände (braucht ein echtes Fenster, z. B. Wayland/X11):

```sh
godot --path . --resolution 720x1280 --script tools/screenshots.gd -- reports/shot
```

Die Daumen sind in den Bildern als Kreise eingezeichnet (Radius 50 Pixel, etwa ein Daumen).

Spielstand zurücksetzen: `save.json` im Godot-Nutzerordner löschen (Linux:
`~/.local/share/godot/app_userdata/Plopp/`), im Browser die Website-Daten löschen.

## Deployment auf GitHub Pages

Kommt noch (PLAN.md, Abschnitt 7 und Phase 5). Bis dahin genügt der lokale Test oben.
