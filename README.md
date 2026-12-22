# Pickel-Plopp

Ein kleines Browser-Minispiel (vor allem fürs Handy): Pickel mit beiden Daumen ausdrücken, Schritt
für Schritt, wie eine Leiste es ansagt.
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

Das Spiel startet mit F5 (Hauptszene `scenes/main_menu.tscn`). Die Basisauflösung ist 720 × 1280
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
reif!“, ohne Strafe); reif = größer, kräftige Farbe, Pfeile und Schritt-Punkte, ploppt beim
Reifwerden kurz auf; überreif = gelblich, zittert, ein oranger Ring läuft ab, dann platzt er.

Am Handy: **beide Daumen** links und rechts neben einen reifen Pickel legen. Er bekommt einen
hellen Ring. Die **Daumen-Leiste** steht fest oben unter der Anzeige; ohne Griff sagt sie gedämpft
„Zwei Daumen an einen reifen Pickel“. Mit Griff: in der Mitte der Pickel, an den Enden die
Daumen „L“ und „R“, groß in der Mitte das Wort „Links!“, „Rechts!“, „Beide!“ oder „Zurück!“.

- Der Daumen, der dran ist, leuchtet und wippt; seine Hälfte hat einen großen, laufenden Pfeil,
  ein **grünes** Feld (pulsiert, bis die Marke drin ist, und füllt sich, solange sie dort bleibt)
  und dahinter **Rot** (zu fest). Kurz (0,12 s) im Grün halten: „Knack!“, die Leiste blitzt grün.
- Der andere Daumen ist grau mit Schloss, seine Hälfte sagt „still“. Bewegt er sich 45 Pixel
  (etwa 4,5 mm), ist das der falsche Daumen.
- Danach „Zurück!“ (blau): beide Daumen zurück an den Ausgangspunkt (unter 20 Pixel).
- Der letzte Schritt ist immer „Beide!“, dann ploppt er. Punkte unten in der Leiste zählen die
  Schritte, Pflaster die Fehler (beim dritten ist er zerquetscht); ein Fehler lässt die Leiste rot
  blitzen und wackeln. Texte wie „Knack!“ oder „Zu fest!“ erscheinen am Pickel.

**Quetsch-Pickel** (rund, weißer Kopf, gelbe Pfeile nach innen): Daumen zur Mitte schieben; dafür
die Daumen mindestens 240 Pixel (etwa 2,4 cm) auseinander ansetzen. Zu eng oder nur ein Daumen:
zwei blasse Kreise zeigen, wo die Daumen hingehören. **Zieh-Pickel** (flach, breit, lila, blaue
Pfeile nach außen): Daumen nach außen ziehen. Grün ist 35 bis 90 Pixel Weg (Boss 45 bis 85). Im
Gesicht braucht ein Pickel 2 Schritte, auf Rücken und Brust 3.

Fehler (zu fest, falscher Daumen) tun weh, brechen die Combo und machen den Pickel röter; der
Schritt wird nach dem Zurückgehen wiederholt, geschaffte Schritte bleiben. Beim dritten Fehler
ist er **zerquetscht** (−50) und hinterlässt eine **wunde Stelle** (roter Fleck mit Ring), die
15 Sekunden bleibt: Wer dort einen Finger aufsetzt, bringt die Figur zum Schreien (−100, viel
Aua). Ein Pickel, der von selbst platzt, hinterlässt auch eine. Wer die Daumen abhebt, verliert
nichts.

Punkte: Plopp ohne Fehler 100 × Combo (Combo +0,5 je fehlerfreiem Plopp, bis ×4), mit Fehlern
die Hälfte ohne Combo. Wird das Aua-Meter voll, flüchtet die Figur, und die Runde gibt keine
Sterne.

Pickeltypen:

- **Mitesser** (kleiner dunkler Punkt): mit einem Finger **wischen**: antippen und mindestens
  90 Pixel wegziehen, ab der ersten Bewegung innerhalb von 0,6 s. 75 Punkte, die Combo bleibt.
  Landet ein Daumen beim Greifen auf einem Mitesser und der zweite bildet einen Griff um den
  Nachbarpickel, gilt der Griff, ohne Strafe.
- **Tiefer Brocken** (größer, dunkler): 2 Quetsch-Schritte, dann 2 Zieh-Schritte; 200 Punkte.
  Beim ersten Auftauchen: „Erst quetschen, dann ziehen!“.
- **Boss** (riesig, böse Augenbrauen): einer pro Level, kommt als letzter. 3 Quetsch-, dann
  3 Zieh-Schritte mit engerem grünen Feld; wird nie zerquetscht; 500 Punkte.

Mit der Maus: ein Klick auf einen Pickel zeigt „Zwei Daumen am Handy!“ (ohne Strafe), Mitesser
lassen sich wegwischen. Im Tutorial zeigt jeder Schritt „Weiter“.

Regionen: Am **Rücken** zuckt die Figur alle 8 bis 12 Sekunden kurz zur Seite, die Pickel
wandern mit. Auf der **Brust** reifen die Pickel schneller.

- **Taste `D`:** zeigt die Spawn-Zonen über der Figur (zum Anpassen nach einem Bildtausch).
- Bilder, Zonen, Sounds austauschen und neue Level anlegen: siehe
  [`assets/README.md`](assets/README.md).
- Alle Spielwerte (Griff, Daumen-Abstände und grüne Zonen, Schrittfolgen von tiefem Brocken und
  Boss, Reifezeiten, Aua, Punkte, Fehler, wunde Stellen, Mitesser, Flecken) stehen in
  `data/balancing.tres`, die Level-Werte (Pickel je Typ, Schritte je Pickel, Reifefaktor,
  Zuckeln, Zonen, höchstens gleichzeitig, Nachschub-Pause, Zeit, Sterne-Schwellen) in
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
laufen ohne Test-Framework headless: `tests/test_pimples.gd` (Schrittfolgen, Verweilzeit,
grüne und rote Zone, Zurückgehen, Fehler, Zerquetschen, Reifen, Pickeltypen, wunde Stellen,
Flecken), `tests/test_game.gd` (Punkte, Combo, Aua, Fehler, wunde Stellen, Spawnen, Abstände,
Levelende, Level und Regionen), `tests/test_thumbs.gd` (Griff mit zwei Daumen, Daumenweg,
Leiste, Zielkreise, Mitesser unter dem Daumen, Wischen, Maus), `tests/test_flow.gd`
(Speichern, Freischalten, echte Touch- und Maus-Ereignisse, Ablauf Menü → Tutorial/Levelauswahl →
Spiel → Ergebnis → Weiter/Menü) und `tests/test_tutorial.gd` (Tutorial-Schritte, Überspringen,
Maus-„Weiter“, ganzes Tutorial mit echten Touch-Ereignissen). Die Tests schreiben nie in den
echten Spielstand, sondern in `user://test_save.json` und löschen ihn danach.

Screenshots der wichtigsten Zustände (braucht ein echtes Fenster, z. B. Wayland/X11):

```sh
godot --path . --resolution 720x1280 --script tools/screenshots.gd -- reports/shot
```

Spielstand zurücksetzen: `save.json` im Godot-Nutzerordner löschen (Linux:
`~/.local/share/godot/app_userdata/Pickel-Plopp/`), im Browser die Website-Daten löschen.

## Deployment auf GitHub Pages

Kommt noch (PLAN.md, Abschnitt 7 und Phase 5). Bis dahin genügt der lokale Test oben.
