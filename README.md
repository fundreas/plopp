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

„Spielen“ öffnet die Levelauswahl: **Gesicht → Rücken → Brust**. Gesicht ist von Anfang an
offen, jedes weitere Level öffnet sich, sobald das Level davor mindestens einen Stern hat.
Bestwerte und Sterne werden gespeichert (`user://save.json`, im Browser in IndexedDB).

Am Handy: **beide Daumen** links und rechts neben einen Pickel legen. Über dem Pickel erscheint
die **Daumen-Leiste**: In der Mitte der Pickel, links die Hälfte für den linken Daumen, rechts die
für den rechten. Jeder Schritt sagt an, welcher Daumen dran ist:

- Die **leuchtende Hälfte** ist dran. Ihren Daumen bewegen, bis die Marke im **grünen** Feld steht,
  und kurz (0,12 s) dort halten: „Knack!“, der Pickel schwillt an. Weiter bis ins **rote** Feld
  ist zu fest.
- Die **graue Hälfte** mit „STILL“ muss stillhalten. Bewegt sich dieser Daumen deutlich (30 Pixel,
  etwa 3 mm), ist das der falsche Daumen.
- Danach wird die Leiste **blau** und sagt „Zurück!“: Beide Daumen zurück an den Ausgangspunkt
  (unter 15 Pixel), erst dann kommt der nächste Schritt.
- Der letzte Schritt ist immer **„Beide!“**, dann ploppt er. Die Punkte unter der Leiste zeigen,
  wie viele Schritte geschafft sind; die Kreuze daneben die Fehler (beim dritten ist er
  zerquetscht).
- Die ersten drei Pickel einer Runde sagen den Schritt zusätzlich als Wort an („Links!“,
  „Rechts!“, „Beide!“).

**Quetsch-Pickel** (rund, weißer Kopf, gelbe Pfeile nach innen): Daumen zur Mitte schieben; dafür
die Daumen mindestens 280 Pixel (etwa 3 cm) auseinander ansetzen, sonst kommt „Weiter außen
ansetzen!“. **Zieh-Pickel** (flach, breit, lila, blaue Pfeile nach außen): Daumen nach außen
ziehen. Im Gesicht braucht ein Pickel 2 Schritte, auf Rücken und Brust 3.

Fehler (zu fest, falscher Daumen) tun weh, brechen die Combo und machen den Pickel röter; der
Schritt wird nach dem Zurückgehen wiederholt, geschaffte Schritte bleiben. Beim dritten Fehler
ist er **zerquetscht** (−50) und hinterlässt eine **wunde Stelle** (roter Fleck mit Ring), die
15 Sekunden bleibt: Wer dort einen Finger aufsetzt, bringt die Figur zum Schreien (−100, viel
Aua). Ein Pickel, der von selbst platzt, hinterlässt auch eine. Wer die Daumen abhebt, verliert
nichts. Unreife Pickel (klein, rot) tun bei jedem Schritt nur weh; überreife (groß, gelb) platzen
bald von selbst.

Punkte: Plopp ohne Fehler 100 × Combo (Combo +0,5 je fehlerfreiem Plopp, bis ×4), mit Fehlern
die Hälfte ohne Combo. Wird das Aua-Meter voll, flüchtet die Figur, und die Runde gibt keine
Sterne.

Pickeltypen:

- **Mitesser** (kleiner dunkler Punkt): mit einem Finger **wischen**: antippen und mindestens
  90 Pixel wegziehen, ab der ersten Bewegung innerhalb von 0,6 s. 75 Punkte, die Combo bleibt.
  Landet ein Daumen beim Greifen auf einem Mitesser und der zweite bildet einen Griff um den
  Nachbarpickel, gilt der Griff, ohne Strafe.
- **Tiefer Brocken** (größer, dunkler): 2 Quetsch-Schritte, dann 2 Zieh-Schritte; 200 Punkte.
- **Boss** (riesig, böse Augenbrauen): einer pro Level, kommt als letzter. 3 Quetsch-, dann
  3 Zieh-Schritte mit engerem grünen Feld; wird nie zerquetscht; 500 Punkte.

Mit der Maus: ein Klick auf einen Pickel zeigt „Zwei Daumen am Handy!“ (ohne Strafe), Mitesser
lassen sich wegwischen.

Regionen: Am **Rücken** zuckt die Figur alle 8 bis 12 Sekunden kurz zur Seite, die Pickel
wandern mit. Auf der **Brust** reifen die Pickel schneller.

- **Taste `D`:** zeigt die Spawn-Zonen über der Figur (zum Anpassen nach einem Bildtausch).
- Bilder, Zonen, Sounds austauschen und neue Level anlegen: siehe
  [`assets/README.md`](assets/README.md).
- Alle Spielwerte (Griff, Daumen-Abstände und grüne Zonen, Schrittfolgen von tiefem Brocken und
  Boss, Reifezeiten, Aua, Punkte, Fehler, wunde Stellen, Mitesser, Flecken) stehen in
  `data/balancing.tres`, die Level-Werte (Pickel je Typ, Schritte je Pickel, Reifefaktor, Zuckeln, Zonen, Zeit,
  Sterne-Schwellen) in `data/levels/face.tres`, `back.tres`, `chest.tres`. Die Reihenfolge der
  Level steht in `data/levels/levels.tres`.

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

Zum Testen am Handy im selben WLAN: `python3 -m http.server 8000 --bind 0.0.0.0` und am Handy
`http://<IP-des-Rechners>:8000` aufrufen.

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
Leiste, Mitesser unter dem Daumen, Wischen, Maus) und `tests/test_flow.gd`
(Speichern, Freischalten, echte Touch- und Maus-Ereignisse, Ablauf Menü → Levelauswahl → Spiel →
Ergebnis → Weiter/Menü). Die Tests schreiben nie in den
echten Spielstand, sondern in `user://test_save.json` und löschen ihn danach.

Screenshots der wichtigsten Zustände (braucht ein echtes Fenster, z. B. Wayland/X11):

```sh
godot --path . --resolution 720x1280 --script tools/screenshots.gd -- reports/shot
```

Spielstand zurücksetzen: `save.json` im Godot-Nutzerordner löschen (Linux:
`~/.local/share/godot/app_userdata/Pickel-Plopp/`), im Browser die Website-Daten löschen.

## Deployment auf GitHub Pages

Kommt noch (PLAN.md, Abschnitt 7 und Phase 5). Bis dahin genügt der lokale Test oben.
