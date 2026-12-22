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

Pickel antippen und **gedrückt halten**: Der Druckring füllt sich. Im **grünen** Bereich loslassen
gibt einen perfekten Plopp (100 Punkte × Combo), zu früh ist zu schwach, im roten Bereich zu fest.
Unreife Pickel (klein, rot) tun nur weh; überreife (groß, gelb) platzen bald von selbst. Wird das
Aua-Meter voll, flüchtet die Figur.

- **Taste `D`:** zeigt die Spawn-Zonen über dem Gesicht (zum Anpassen nach einem Bildtausch).
- Gesicht, Zonen und Sounds austauschen: siehe [`assets/README.md`](assets/README.md).
- Alle Spielwerte (Druck, Reifezeiten, Aua, Punkte) stehen in `data/balancing.tres`, die
  Level-Werte (Zonen, Anzahl Pickel, Zeit, Sterne-Schwellen) in `data/levels/face.tres`.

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
laufen ohne Test-Framework headless und prüfen Druck-Ergebnisse, Combo, Aua, Levelende und den
Ablauf Menü → Spiel → Ergebnis → Menü.

Screenshots der wichtigsten Zustände (braucht ein echtes Fenster, z. B. Wayland/X11):

```sh
godot --path . --resolution 720x1280 --script tools/screenshots.gd -- reports/shot
```

## Deployment auf GitHub Pages

Kommt noch (PLAN.md, Abschnitt 7 und Phase 3). Bis dahin genügt der lokale Test oben.
