# Pickel-Plopp

Ein kleines Browser-Minispiel (vor allem fürs Handy): Pickel im richtigen Moment ausdrücken.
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
(Hochformat); am Desktop öffnet sich das Fenster verkleinert mit 450 × 800. Mausklicks werden als
Touch behandelt.

## Spielen

„Spielen“ öffnet die Levelauswahl: **Gesicht → Rücken → Brust**. Gesicht ist von Anfang an
offen, jedes weitere Level öffnet sich, sobald das Level davor mindestens einen Stern hat.
Bestwerte und Sterne werden gespeichert (`user://save.json`, im Browser in IndexedDB).

Pickel antippen und **gedrückt halten**: Der Druckring füllt sich. Im **grünen** Bereich (er
steht immer oben) loslassen gibt einen perfekten Plopp (100 Punkte × Combo), zu früh ist zu
schwach, im roten Bereich zu fest. Unreife Pickel (klein, rot) tun nur weh; überreife (groß,
gelb) platzen bald von selbst. Wird das Aua-Meter voll, flüchtet die Figur.

Pickeltypen:

- **Mitesser** (kleiner dunkler Punkt): nicht drücken, sondern **wischen**: antippen und
  innerhalb von 0,6 s mindestens 90 Pixel wegziehen. 75 Punkte, die Combo bleibt, wie sie ist.
- **Tiefer Brocken** (größer, dunkler): braucht **zwei** perfekte Drücker hintereinander. Die
  Punkte darunter zeigen, wie viele schon geschafft sind.
- **Boss** (riesig, böse Augenbrauen): einer pro Level, kommt als letzter. **Drei** perfekte
  Drücker, der grüne Bereich wird jedes Mal schmaler.

Regionen: Am **Rücken** zuckt die Figur alle 8 bis 12 Sekunden kurz zur Seite, die Pickel
wandern mit. Auf der **Brust** reifen die Pickel schneller.

- **Taste `D`:** zeigt die Spawn-Zonen über der Figur (zum Anpassen nach einem Bildtausch).
- Bilder, Zonen, Sounds austauschen und neue Level anlegen: siehe
  [`assets/README.md`](assets/README.md).
- Alle Spielwerte (Druck, Reifezeiten, Aua, Punkte, Mitesser, tiefer Brocken, Boss-Zonen) stehen
  in `data/balancing.tres`, die Level-Werte (Pickel je Typ, Reifefaktor, Zuckeln, Zonen, Zeit,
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

Das Skript bricht mit einem Fehlercode ab, sobald eine Prüfung fehlschlägt. Jede `ERROR`- oder
`WARNING`-Zeile von Godot zählt als Fehler. Die Logik- und Ablauftests (`tests/run_tests.gd`)
laufen ohne Test-Framework headless: `tests/test_pimples.gd` (Druck-Ergebnisse, Reifen,
Pickeltypen, Druckring), `tests/test_game.gd` (Punkte, Combo, Aua, Spawnen, Abstände, Levelende,
Level und Regionen) und `tests/test_flow.gd` (Speichern, Freischalten, echte Touch-Ereignisse,
Ablauf Menü → Levelauswahl → Spiel → Ergebnis → Weiter/Menü). Die Tests schreiben nie in den
echten Spielstand, sondern in `user://test_save.json` und löschen ihn danach.

Screenshots der wichtigsten Zustände (braucht ein echtes Fenster, z. B. Wayland/X11):

```sh
godot --path . --resolution 720x1280 --script tools/screenshots.gd -- reports/shot
```

Spielstand zurücksetzen: `save.json` im Godot-Nutzerordner löschen (Linux:
`~/.local/share/godot/app_userdata/Pickel-Plopp/`), im Browser die Website-Daten löschen.

## Deployment auf GitHub Pages

Kommt noch (PLAN.md, Abschnitt 7 und Phase 3). Bis dahin genügt der lokale Test oben.
