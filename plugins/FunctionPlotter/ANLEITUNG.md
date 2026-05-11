# FunctionPlotter – Bedienungsanleitung

Aufruf über **Plugin → Plot function...**

Das Plugin zeichnet parametrische Funktionen (x(t), y(t)) auf die aktuelle
Xournal++-Seite. Alle Optionen bleiben zwischen Aufrufen erhalten.

---

## Tab „Function"

### Bereich „Function" – Was wird gezeichnet?

| Feld | Bedeutung |
|------|-----------|
| **x(t)** | x-Koordinate als Funktion des Parameters t. Für normale Funktionen: `t` (Standardwert) |
| **y(t)** | y-Koordinate als Funktion des Parameters t. Beispiel: `t^2` für eine Parabel |
| **tmin / tmax** | Parameterbereich. Bei `x(t)=t` entspricht das dem x-Achsenbereich |
| **samples** | Anzahl der berechneten Punkte. Höherer Wert = glattere Kurve, aber langsamer. Standard: 100 |

**Hinweis zu Formeln:** Erlaubte Operatoren: `+`, `-`, `*`, `/`, `^` (Potenz).
Funktionen: `sin(x)`, `cos(x)`, `tan(x)`, `sqrt(x)`, `abs(x)`, `exp(x)`, `log(x)`.
Konstanten: `pi`, `e`.

**Variable:** In y(t) kann sowohl `x` als auch `t` verwendet werden — beides bezeichnet
denselben Parameter. Für normale Funktionen (kein Parametric) gilt `x(t) = t`.

**Implizite Multiplikation** wird automatisch ergänzt:
`2x` → `2*x`, `2sin(x)` → `2*sin(x)`, `(x+1)(x-1)` → `(x+1)*(x-1)`

**Beispiele:**

| x(t) | y(t) | Ergebnis |
|------|------|---------|
| `t` | `x^2` | Parabel y = x² |
| `t` | `(x^2)-2x` | y = x²-2x |
| `t` | `sin(x)` | Sinuskurve |
| `t` | `2sin(x)` | y = 2·sin(x) |
| `cos(t)` | `sin(t)` | Einheitskreis |
| `t` | `x^3 - x` | Kubische Funktion |

---

### Bereich „Coordinate window" – Welcher Ausschnitt?

| Feld | Bedeutung |
|------|-----------|
| **auto-fit** | Passt xmin/xmax/ymin/ymax automatisch an die berechneten Funktionswerte an. Die manuellen Felder werden ignoriert. |
| **xmin / xmax** | Sichtbarer Bereich der x-Achse (nur aktiv wenn auto-fit aus) |
| **ymin / ymax** | Sichtbarer Bereich der y-Achse (nur aktiv wenn auto-fit aus) |

---

### Bereich „Dimensions in Xournal++" – Wie groß wird die Zeichnung?

| Feld | Bedeutung |
|------|-----------|
| **width / height** | Manuelle Größe der Zeichnung in der gewählten Einheit. Wird ignoriert, wenn X/Y-Kästchen-Skalierung > 0. |
| **unit** | Einheit für width/height: `pt` (Punkt), `cm`, `inch`, `Kästchen` (5 mm) |
| **X: 1 LE = N Kästchen** | X-Achsen-Maßstab: wie viele Kästchen entsprechen 1 Längeneinheit. **Standard: 2** (= 1 cm auf Karopapier). Bei 0: width-Wert gilt. |
| **Y: 1 LE = N Kästchen** | Y-Achsen-Maßstab, analog zur X-Achse. Kann vom X-Maßstab abweichen (verzerrter Maßstab). Bei 0: height-Wert gilt. |
| **Nullpunkt X (Kästchen)** | Horizontale Position des Ursprungs (0, 0) auf dem Karopapier, gemessen in Kästchen vom linken Seitenrand. **Standard: 6** |
| **Nullpunkt Y (Kästchen)** | Vertikale Position des Ursprungs (0, 0) auf dem Karopapier, gemessen in Kästchen vom oberen Seitenrand. **Standard: 10** |
| **Seitenmitte** | Setzt Nullpunkt X/Y automatisch auf die Mitte der aktuellen Seite. |
| **Bildschirmmitte** | Setzt Nullpunkt X/Y näherungsweise auf die aktuell sichtbare Bildschirmmitte (±1–3 Kästchen Ungenauigkeit möglich). Tipp: Zuerst zur gewünschten Stelle scrollen, dann klicken. |

**Maßstab-Beispiele:**

| Kästchen/LE | Bedeutung | 1 LE entspricht |
|-------------|-----------|-----------------|
| 1 | 1 Kästchen = 1 LE | 5 mm |
| **2** | **2 Kästchen = 1 LE** | **1 cm** ← Standard |
| 4 | 4 Kästchen = 1 LE | 2 cm |
| 10 | 10 Kästchen = 1 LE | 5 cm |

Der Nullpunkt wird exakt auf dem angegebenen Kästchen-Schnittpunkt platziert,
sodass Achsenbeschriftungen präzise mit dem Karopapier-Raster übereinstimmen.

---

## Tab „Appearance"

### Option „Nur Kurve"

| Feld | Bedeutung |
|------|-----------|
| **Nur Kurve (kein Koordinatensystem)** | Zeichnet ausschließlich die Kurve – ohne Achsen, Pfeile, Ticks, Zahlen und Raster. |

**Verwendungszweck:** Zeichne zuerst eine Funktion *mit* Koordinatensystem (Nullpunkt und Maßstab festlegen). Zeichne danach weitere Funktionen *ohne* Koordinatensystem (gleicher Nullpunkt, gleicher Maßstab, „Nur Kurve" aktiviert) in dasselbe Koordinatensystem ein.

**Wichtig:** Nullpunkt (X/Y in Kästchen) und Maßstab (Kästchen/LE) müssen bei allen Funktionen identisch sein, damit die Kurven korrekt übereinander liegen.

---

### Bereich „Axis lines" – Koordinatenachsen

| Feld | Bedeutung |
|------|-----------|
| **Draw** | Zeichnet x- und y-Achse mit Pfeilspitzen |
| **Display axis labels** | Zeigt die Label-Texte (x-label / y-label) an den Achsenenden |
| **Line color** | Farbe der Achsen und Beschriftungen |
| **Line style** | `plain` = durchgehend, `dash` = gestrichelt, `dot` = gepunktet, `dashdot` = Strich-Punkt |
| **Line width** | Strichstärke der Achsen in pt |
| **x-label / y-label** | Beschriftungstext am Ende der Achsen (Standard: „x" und „y") |

---

### Bereich „Ticks" – Teilstriche und Zahlen

| Feld | Bedeutung |
|------|-----------|
| **Draw** | Zeichnet Teilstriche auf den Achsen |
| **Display numbers** | Zeigt Zahlenwerte an den Teilstrichen |
| **x unit / y unit** | Abstand zwischen den Teilstrichen in Längeneinheiten. Standard: 1 (= jede Längeneinheit ein Strich) |
| **tick height** | Höhe der Teilstriche in pt |

**Tipp:** Bei Maßstab 1 LE = 2 Kästchen und x unit = 1 fällt jeder Teilstrich auf
einen geraden Kästchen-Schnittpunkt.

---

### Bereich „Grid" – Hilfslinien-Raster

| Feld | Bedeutung |
|------|-----------|
| **Draw** | Zeichnet ein Gitternetz (Hilfslinien) |
| **Line color** | Farbe der Gitterlinien (Standard: Grau) |
| **Line style** | Linienstil der Gitterlinien |
| **Line width** | Strichstärke der Gitterlinien |

Das Raster folgt dem x unit / y unit-Abstand aus dem Ticks-Bereich.

---

### Bereich „Font" – Schrift für Beschriftungen

Schriftart und -größe für alle Textbeschriftungen (Achsen-Labels, Zahlen an Teilstrichen).

---

## Typisches Beispiel: Parabel auf Karopapier

Einstellungen für y = x², Maßstab 1 LE = 2 Kästchen (1 cm):

| Feld | Wert |
|------|------|
| x(t) | `t` |
| y(t) | `t^2` |
| tmin | `-3` |
| tmax | `3` |
| xmin | `-3` |
| xmax | `3` |
| ymin | `0` |
| ymax | `9` |
| X: 1 LE = N Kästchen | `2` |
| Y: 1 LE = N Kästchen | `2` |
| Axis lines Draw | ✓ |
| Ticks Draw | ✓ |
| Display numbers | ✓ |
| x unit / y unit | `1` |
