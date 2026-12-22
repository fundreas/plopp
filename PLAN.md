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
| Eingabe | Touch und Maus gleichwertig ("Emulate Touch From Mouse" aktivieren) |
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

### Phase 3 – Politur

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
- **Immer nur ein Pickel gleichzeitig** in Bearbeitung (erster Touch gewinnt), Multi-Touch erst bei Bedarf.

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
8. Erst danach und nur auf ausdrücklichen Wunsch: Phase 2, dann Phase 3.

Nach jedem Schritt prüfen, dass das Projekt fehlerfrei lädt (`godot --headless --import` bzw. Start der Hauptszene). Am Ende von Phase 1 kurz zusammenfassen, was umgesetzt wurde, welche Balancing-Werte gewählt wurden und was ich zum Austauschen des Gesichts tun muss.
