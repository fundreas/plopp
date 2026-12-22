# Assets austauschen

Alle Bilder und Sounds in diesem Ordner lassen sich ersetzen, ohne Code zu ändern: Datei mit
**demselben Namen** überschreiben, Godot importiert sie beim nächsten Öffnen (oder bei
`godot --headless --import`) neu.

## Gesicht (`character/`)

| Datei | Wann sichtbar |
|---|---|
| `face_neutral.svg` | Aua-Meter unter 35 |
| `face_twitch.svg` | Aua-Meter ab 35 (zusammengekniffene Augen) |
| `face_cry.svg` | Aua-Meter ab 70 (jammert, offener Mund) |

- **Format:** SVG oder PNG. Für PNG die Datei z. B. `face_neutral.png` nennen und in
  `data/levels/face.tres` den Pfad anpassen (im Godot-Inspektor: Datei anklicken, bei
  *Face Neutral* usw. das neue Bild hineinziehen). Bei SVG genügt das Überschreiben.
- **Seitenverhältnis:** 3:4 Hochformat (z. B. 600 × 800 oder 1200 × 1600 Pixel). Alle drei
  Bilder müssen exakt dasselbe Seitenverhältnis haben, sonst verrutschen die Pickel beim
  Ausdruckswechsel.
- **Größe:** Das Bild wird im Spiel auf 696 × 928 Pixel (Basisauflösung) eingepasst. Mehr als
  ca. 1200 × 1600 Pixel bringt nichts und macht den Web-Build nur langsamer.
- **Hintergrund:** transparent. Das Gesicht sollte das Bild gut ausfüllen.
- Die Bilder werden verlustfrei importiert (keine VRAM-Kompression). Bitte so lassen.

## Spawn-Zonen anpassen

Pickel erscheinen nur in den Spawn-Zonen. Die Zonen stehen in `data/levels/face.tres` unter
`spawn_zones` als Rechtecke in **normalisierten Koordinaten**: `Rect2(x, y, breite, höhe)`, alle
Werte zwischen 0 und 1, relativ zum Bild. `Rect2(0.33, 0.29, 0.34, 0.055)` heißt: beginnt bei
33 % der Bildbreite und 29 % der Bildhöhe, ist 34 % der Breite breit und 5,5 % der Höhe hoch.

So geht es nach einem Bildtausch:

1. Spiel starten (F5) und **Taste `D`** drücken: Die Zonen erscheinen halbtransparent mit Namen
   über dem Gesicht, dazu ein weißer Rahmen um die Bildfläche.
2. Liegt eine Zone daneben (z. B. auf den Haaren statt auf der Stirn), in `face.tres` die Werte
   dieser Zone ändern. Im Godot-Inspektor: `face.tres` öffnen, *Spawn Zones* aufklappen.
3. Spiel neu starten, mit `D` prüfen.

Zonen dürfen umbenannt, gelöscht oder ergänzt werden; die Namen sind nur für das Overlay. Große
Zonen bekommen anteilig mehr Pickel. `min_pimple_distance` (Anteil der Bildbreite) ist der
Mindestabstand zwischen zwei Pickeln.

Wer das Overlay dauerhaft sehen will: in `data/balancing.tres` `debug_overlay = true` setzen.

## Pickel (`pimples/`) und UI (`ui/`)

Pickel, Druckring und Partikel werden per Code gezeichnet, `pimples/` ist deshalb leer.
`ui/theme.tres` ist das Theme für Schriftgröße, Textfarbe und Buttons.

## Sounds (`sounds/`)

Der `SoundManager` spielt diese Namen ab:

| Name | Wann |
|---|---|
| `pop` | ein Pickel ploppt oder platzt |
| `ouch_small` | zu schwach, unreif gedrückt, Pickel selbst geplatzt |
| `ouch_big` | zu fest gedrückt |
| `fail` | Level ohne Stern beendet oder Figur geflüchtet |
| `win` | Level mit mindestens einem Stern geschafft |

Datei als `sounds/<name>.ogg`, `.wav` oder `.mp3` ablegen, z. B. `sounds/pop.ogg`. Fehlt eine
Datei, bleibt es an der Stelle einfach still. Kurze Dateien (unter 1 Sekunde) und OGG halten den
Web-Build klein.
