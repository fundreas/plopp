# Assets austauschen

Alle Bilder und Sounds in diesem Ordner lassen sich ersetzen, ohne Code zu ändern: Datei mit
**demselben Namen** überschreiben, Godot importiert sie beim nächsten Öffnen (oder bei
`godot --headless --import`) neu.

## Figur (`character/`)

Jede Körperregion (jedes Level) hat drei Bilder nach demselben Schema `<region>_neutral`,
`<region>_twitch`, `<region>_cry`:

| Region (Level) | Leveldatei | Bilder |
|---|---|---|
| Gesicht | `data/levels/face.tres` | `face_neutral.svg`, `face_twitch.svg`, `face_cry.svg` |
| Rücken | `data/levels/back.tres` | `back_neutral.svg`, `back_twitch.svg`, `back_cry.svg` |
| Brust | `data/levels/chest.tres` | `chest_neutral.svg`, `chest_twitch.svg`, `chest_cry.svg` |

| Bild | Wann sichtbar |
|---|---|
| `*_neutral` | Aua-Meter unter 35, und kurz nach einem sauberen Plopp (er atmet auf) |
| `*_twitch` | Aua-Meter ab 35 (Gesicht: zusammengekniffene Augen; Rücken: rote Ohren, Schweiß), und solange die Reizung eines Pickels steigt (er kneift die Augen zusammen) |
| `*_cry` | Aua-Meter ab 70 (jammert; Rücken: Tränen fliegen, Zittern), und 1,5 s lang nach dem Berühren einer wunden Stelle, egal wie voll das Aua-Meter ist |

- **Format:** SVG oder PNG. Für PNG die Datei z. B. `face_neutral.png` nennen und in der
  Leveldatei den Pfad anpassen (im Godot-Inspektor: Leveldatei anklicken, bei
  *Image Neutral*, *Image Twitch*, *Image Cry* das neue Bild hineinziehen). Bei SVG genügt das
  Überschreiben.
- **Seitenverhältnis:** 3:4 Hochformat (z. B. 600 × 800 oder 1200 × 1600 Pixel). Alle drei
  Bilder einer Region müssen exakt dasselbe Seitenverhältnis und dieselbe Lage der Figur haben,
  sonst verrutschen die Pickel beim Ausdruckswechsel.
- **Größe:** Das Bild wird im Spiel auf 720 × 960 Pixel (Basisauflösung, volle Breite) eingepasst. Mehr als
  ca. 1200 × 1600 Pixel bringt nichts und macht den Web-Build nur langsamer.
- **Hintergrund:** transparent. Die Figur sollte das Bild gut ausfüllen.
- Die Bilder werden verlustfrei importiert (keine VRAM-Kompression). Bitte so lassen.

## Spawn-Zonen anpassen

Pickel erscheinen nur in den Spawn-Zonen. Jede Region hat eigene Zonen, sie stehen in der
Leveldatei (`data/levels/face.tres`, `back.tres`, `chest.tres`) unter `spawn_zones` als Rechtecke in **normalisierten Koordinaten**: `Rect2(x, y, breite, höhe)`, alle
Werte zwischen 0 und 1, relativ zum Bild. `Rect2(0.33, 0.29, 0.34, 0.055)` heißt: beginnt bei
33 % der Bildbreite und 29 % der Bildhöhe, ist 34 % der Breite breit und 5,5 % der Höhe hoch.

So geht es nach einem Bildtausch:

1. Spiel starten (F5) und **Taste `D`** drücken: Die Zonen erscheinen halbtransparent mit Namen
   über dem Gesicht, dazu ein weißer Rahmen um die Bildfläche.
2. Liegt eine Zone daneben (z. B. auf den Haaren statt auf der Stirn), in der Leveldatei die
   Werte dieser Zone ändern. Im Godot-Inspektor: Leveldatei öffnen, *Spawn Zones* aufklappen.
3. Spiel neu starten, mit `D` prüfen.

Zonen dürfen umbenannt, gelöscht oder ergänzt werden; die Namen sind nur für das Overlay. Große
Zonen bekommen anteilig mehr Pickel. `min_pimple_distance` (Anteil der Bildbreite) ist der
Mindestabstand zwischen zwei Pickeln; 0,19 entspricht 132 Pixeln, damit sich die Tippflächen
(Radius 64 Pixel) nicht überlappen. Der Boss hält mehr Abstand (Tippfläche Radius 100 Pixel).
Werden Zonen nach einem Bildtausch sehr klein, prüft `tools/checks.sh` das (Test „touch areas
never overlap“); dann die Zonen größer machen, nicht den Abstand verringern.

Wer das Overlay dauerhaft sehen will: in `data/balancing.tres` `debug_overlay = true` setzen.

## Pickel (`pimples/`) und UI (`ui/`)

Pickel (Quetsch- und Zieh-Pickel, Mitesser, tiefer Brocken und Boss, alle drei Reifestufen,
die zwei Hälften mit Farbverlauf, Kopf, Pore und Kern, Tröpfchen, entzündeter Hof, blasse
Druckstellen, Wut-Zeichen, Spritzer, Krater), Pfeile, Zielkreise, Geister-Daumen im Tutorial,
Flecken, wunde Stellen und Partikel werden per Code gezeichnet, `pimples/` ist deshalb leer. Die
Pickel zeichnet `scripts/pimple_look.gd` (Farben und Maße als Konstanten oben in der Datei),
gemeinsame Farben und Formen stehen in `scripts/style.gd`. `ui/theme.tres` ist das Theme für
Schriftgröße, Textfarbe und Buttons.

Spawn-Zonen dürfen nicht unter der Anzeige oben liegen. Die Anzeige endet bei y = 154, die
Figur (720 × 960 Pixel) beginnt bei y = 236: Mit 64 Pixeln Tippradius liegt damit jede Zone im
Bild frei (`tools/checks.sh` prüft es, Test „zones below the HUD“). Eine Zone ganz oben am
Bildrand wäre trotzdem knapp unter der Anzeige; Stirn und Schultern sind gute Obergrenzen.

## Neues Level

1. Drei Bilder `<region>_neutral`, `_twitch`, `_cry` (3:4) nach `character/` legen.
2. In Godot eine Leveldatei kopieren (z. B. `data/levels/chest.tres` → `data/levels/arm.tres`),
   darin `id` (eindeutig, für den Spielstand), `title`, die drei Bilder, Anzahl je Pickeltyp
   (Quetsch- und Zieh-Pickel etwa gleich viele), Anteil schief gewachsener Pickel und ihren
   Vorsprung (`uneven_share`, `uneven_lead_min`/`_max`; der Vorsprung sollte über dem
   Gleichgewicht `balance_limit` = 0,3 liegen, sonst merkt man ihn nicht), Reifefaktor, Zuckeln,
   Zonen, Zeit und Sterne-Schwellen anpassen.
3. In `data/levels/levels.tres` die neue Datei hinten an die Liste *Levels* hängen.

Kein Code nötig. Das neue Level erscheint in der Levelauswahl und wird freigeschaltet, sobald
das Level davor mindestens einen Stern hat.

## Sounds (`sounds/`)

Der `SoundManager` spielt diese Namen ab:

| Name | Wann |
|---|---|
| `pop` | ein Pickel ploppt oder platzt, ein Mitesser ist raus |
| `ouch_small` | die Reizung eines Pickels überschreitet ein Drittel (die Combo ist weg), Mitesser nicht gewischt, Pickel selbst geplatzt (nicht bei nur aufgelegten oder abgehobenen Daumen: das kostet nichts) |
| `ouch_big` | Pickel zerquetscht |
| `relief` | kurz nach einem sauberen Plopp: die Figur atmet erleichtert auf („Aaah…“) |
| `scream` | ein Finger auf einer wunden Stelle: die Figur schreit „AUAAA!“ (eine längere, laute Aufnahme passt hier) |
| `fail` | Level ohne Stern beendet oder Figur geflüchtet |
| `win` | Level mit mindestens einem Stern geschafft |
| `music` | Hintergrundmusik: startet mit „Spielen“, läuft leise in Schleife über alle Bildschirme |
| `grip` | Schleife, solange zwei Daumen einen Pickel halten: je fester gedrückt (und je weiter der Pickel ist), desto höher und lauter; stoppt beim Loslassen, Plopp, Zerquetschen, Pause und Levelende |

Datei als `sounds/<name>.ogg`, `.wav` oder `.mp3` ablegen, z. B. `sounds/pop.ogg`. Fehlt eine
Datei, bleibt es an der Stelle einfach still. Kurze Dateien (unter 1 Sekunde) und OGG halten den
Web-Build klein.

### Woher die Sounds stammen

Alle Dateien außer `grip.ogg` sind von OpenGameArt und stehen unter CC0 (gemeinfrei, keine Namensnennung nötig).
Sie wurden nur zugeschnitten, in der Lautstärke angeglichen und nach OGG umgewandelt.

| Datei | Quelle |
|---|---|
| `pop.ogg` | „Pop sounds“ (`pop1.ogg`), https://opengameart.org/content/pop-sounds |
| `ouch_small.ogg`, `ouch_big.ogg`, `scream.ogg` | „Male Grunt/Yelling sounds“ (`3grunt3.wav`, `1yell4.wav`, `3yell1.wav`), https://opengameart.org/content/male-gruntyelling-sounds |
| `win.ogg` | „Win sound effect“, https://opengameart.org/content/win-sound-effect |
| `fail.ogg` | „Game Over Trumpet SFX“, https://opengameart.org/content/game-over-trumpet-sfx |
| `music.ogg` | „Cozy Puzzle In-Game 2“, https://opengameart.org/node/185146 |
| `grip.ogg` | selbst erzeugt mit `python3 tools/make_grip_sound.py` (gummiartiges Knarzen, genau 1 s, nahtlos) |

`relief` fehlt noch (kein passendes freies „Aaah“ gefunden): eine eigene Aufnahme als
`sounds/relief.ogg` ablegen.

### Die Griff-Schleife (`grip`)

`grip` wird beim Spielen schneller und langsamer abgespielt (die Tonhöhe ändert das Tempo mit).
Ein Ersatz muss deshalb ein gleichmäßiges Geräusch ohne Rhythmus sein (kein Quietschen in
Stößen), etwa 1 s lang und **nahtlos** schleifbar: Ende und Anfang müssen ohne Knacken
aneinanderpassen. Tonhöhe und Lautstärke stehen in `data/balancing.tres` (Gruppe
*Grip sound*). Die mitgelieferte Datei erzeugt `tools/make_grip_sound.py` (Klangparameter oben
im Skript); es braucht nur Python und libsndfile.
