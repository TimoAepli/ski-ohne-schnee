# Ski ohne Schnee?

[![GitHub Pages](https://github.com/TimoAepli/ski-ohne-schnee/actions/workflows/pages.yml/badge.svg)](https://github.com/TimoAepli/ski-ohne-schnee/actions/workflows/pages.yml)

Auswertungsprogramm zur Schneesicherheit in Skigebieten der Ostschweiz und
Graubündens. Es berechnet aus täglichen Schneehöhen der MeteoSchweiz und des SLF
Kennzahlen pro Station und Winter und erzeugt die Tabellen und Grafiken für
unsere Interdisziplinäre Projektarbeit (IDPA, BM 1, GBS St. Gallen).

**Webseite mit den aktuellen Resultaten:**
<https://timoaepli.github.io/ski-ohne-schnee/>

## Inhalt

- [Ziele](#ziele)
- [Stand](#stand)
- [Schnellstart](#schnellstart)
- [Verwendung](#verwendung)
- [Projektstruktur](#projektstruktur)
- [Daten und Quellen](#daten-und-quellen)
- [Dokumentation](#dokumentation)
- [Arbeitsweise und KI-Einsatz](#arbeitsweise-und-ki-einsatz)
- [Team](#team)
- [Lizenz](#lizenz)

## Ziele

Das Programm liefert die Grundlagen für die Fragestellung «Ski ohne Schnee?»
mit vier Teilfragen und drei Hypothesen (Details in
[docs/anforderungen.md](docs/anforderungen.md), Kapitel 9):

| | Frage |
|---|---|
| TF1 | Wo ist die 100-Tage-Regel heute erfüllt, und wo war sie es in den ersten zehn Wintern ab 1970/71? |
| TF2 | Auf welcher Höhe liegt die Schneesicherheitsgrenze heute? |
| TF3 | Ist der Dezember stärker vom Schneemangel betroffen als der Saisonrand im Frühling? |
| TF4 | Wie wirkt sich die Schneesicherheit auf Betriebstage, Umsatz und Beschneiungsinvestitionen aus? |
| H1 | Unter 1500 m nehmen die Schneetage signifikant ab, über 2000 m nicht oder schwächer. |
| H2 | Weniger Schneesicherheit führt zu weniger Betriebstagen. |
| H3 | Je tiefer ein Gebiet liegt, desto mehr wird beschneit und desto stärker steigen die Fixkosten. |

Das Programm ist ein Werkzeug der Methode: Es rechnet nachvollziehbar und
wiederholbar, die Deutung der Resultate gehört in die schriftliche Arbeit.
Nicht im Umfang sind Zukunftsprojektionen, die Modellierung der Beschneiung
und kausale Aussagen.

**Kernbegriffe:** Ein *Schneetag* hat mindestens 30 cm Schneehöhe. Ein
Winter ist *schneesicher* mit mindestens 100 Schneetagen zwischen
1. Dezember und 15. April. Eine Station erfüllt die *100-Tage-Regel*, wenn
mindestens 7 von 10 aufeinanderfolgenden Wintern schneesicher sind.

## Stand

| Arbeitspaket | Inhalt | Stand |
|---|---|---|
| AP1–AP3 | Stationen, Projektgerüst, Einlesen und Prüfen der MeteoSchweiz- und SLF-Daten | erledigt (SLF: Lizenz offen) |
| AP4 | Kennzahlen K1 bis K4, Höhenklassen | K1 bis K4 und Höhenklassen (FA-14) erledigt, TC-01 bis TC-10 bestehen; ungültige Winter nach Entscheid E5 des Teams; Weihnachtsfenster 20.12. bis 6.1. (E6) |
| AP5 | Trendtest (FA-16), Grafiken G1 bis G6 | Trendtest mit TC-11, TC-12 erledigt; Schneesicherheitsgrenze K5 mit TC-13 erledigt; Grundgerüst G1 bis G6 mit Export erledigt, in `run_all.R`, Shiny-App und Webseite eingebunden |
| AP6 | Sensitivität T5 (FA-19) | erledigt: Startwinter 1972 und 1976, Vollständigkeit 80 % und 95 %; Saisonende immer 15. April |
| AP7–AP8 | Temperatur (E8), Wirtschaftsdaten, Grafiken G7 bis G10 | Temperatur: Einlesen und Prüfen erledigt (Elm, Arosa, Disentis, Segl-Maria), Wintermittel und Trend offen; Wirtschaftsdaten und G7 bis G10 offen |
| Webseite | Statische Quarto-Seite mit Stationen, Kennzahlen (G1 bis G6, K5, Trends) und interaktiver Grafik | online |

Ausgewertete Stationen (nur SLF, Entscheid vom 08.12.2026), elf Messfelder:
Braunwald (1310 m), Flumserberg (1310 m), Sedrun (1413 m), Davos
Flüelastrasse (1560 m), Plaun Laax (1630 m), Elm (1690 m), Arosa (1845 m),
Bernina Diavolezza (2090 m), Motta Naluns (2150 m), Weissfluhjoch (2536 m)
und Corvatsch (2690 m). Reihen ab 1970/71 bei sieben Stationen; später
beginnen Motta Naluns (1982/83), Elm (1989/90), Corvatsch (1993/94) und
Plaun Laax (1999/2000). Hauptvariante: Winter ab
1970/71, Saisonfenster 1. Dezember bis 15. April.

## Schnellstart

**Voraussetzungen**

- [R](https://cran.r-project.org/) (entwickelt und getestet mit 4.6.2)
- [Quarto](https://quarto.org/), nur für die Webseite (entwickelt mit 1.11)
- R-Pakete:

```r
install.packages(c("readr", "dplyr", "tidyr", "lubridate", "ggplot2",
                   "zoo", "trend", "testthat", "shiny", "knitr",
                   "rmarkdown"))
```

**Ganze Auswertung starten** (im Projektordner):

```powershell
Rscript run_all.R
```

## Verwendung

| Aufgabe | Befehl (im Projektordner) | Ergebnis |
|---|---|---|
| Auswertung | `Rscript run_all.R` | `daten/aufbereitet/`, `ausgabe/tabellen/`, `ausgabe/grafiken/` |
| Tests | `Rscript -e "testthat::test_dir('tests')"` | Testbericht in der Konsole |
| Lokale App | `Rscript -e "shiny::runApp()"` | Shiny-Oberfläche im Browser: Schneehöhe, Lücken, Auffälligkeiten, Schneetage (G1, G2), 100-Tage-Regel (G3, G4, K5), Trends und Saisonränder (G5, G6) |
| Webseite ansehen | `quarto preview webseite` | Vorschau im Browser, lädt bei Änderungen neu; Seiten Start, Stationen, Kennzahlen, Schneehöhe interaktiv |
| Webseite bauen | `quarto render webseite` | `webseite/_site/` |

Die öffentliche Webseite baut GitHub bei jedem Push auf `master`
automatisch neu, sobald sich `webseite/`, `R/` oder `daten/` ändern.

**Station hinzufügen:** Zeile in `daten/manuell/stationen.csv` ergänzen (Feld
`quelle`: MeteoSchweiz oder SLF) und die Rohdateien nach
`daten/roh/meteoschweiz/` bzw. `daten/roh/slf/` legen (Quelle in
`daten/roh/QUELLEN.md` festhalten). Code muss nicht geändert werden.

**Einstellungen ändern:** Alle Schwellenwerte, Stichtage und Grenzen stehen
in [R/parameter.R](R/parameter.R).

## Projektstruktur

```text
ski-ohne-schnee/
├── R/                   Funktionen: parameter, einlesen, pruefen,
│                        kennzahlen, statistik, grafiken, auswertung
├── daten/
│   ├── roh/             Originaldateien, werden nie verändert
│   ├── manuell/         stationen.csv (von uns gepflegt)
│   └── aufbereitet/     Tageswerte, Winterkennzahlen, Temperatur (erzeugt,
│                        nicht im Repo)
├── tests/               testthat-Tests (TC-01 bis TC-15)
├── ausgabe/             Grafiken und Tabellen (erzeugt, nicht im Repo)
├── webseite/            Quarto-Webseite (Quellen; gebaut nach _site/)
├── docs/                Anforderungen, technische Doku, KI-Protokoll
├── .github/workflows/   Bauen und Veröffentlichen der Webseite
├── run_all.R            startet die ganze Auswertung
└── app.R                lokale Shiny-Oberfläche
```

## Daten und Quellen

- **Schneehöhen SLF:** WSL-Institut für Schnee- und Lawinenforschung SLF,
  Tageswerte von elf Messfeldern (eine CSV-Datei pro Station, Spalte `HS`).
  Lizenz und verlangte Quellenangabe noch offen; vorläufig «Quelle: SLF».
  Dateien und Bezugsdaten: [daten/roh/QUELLEN.md](daten/roh/QUELLEN.md).
- **MeteoSchweiz:** Die Schneehöhen der MeteoSchweiz (ogd-nime) liegen noch
  in `daten/roh/meteoschweiz/`, werden aber nicht mehr ausgewertet.
- **Lufttemperatur MeteoSchweiz (E8):** Tagesmittel `tre200d0` aus dem
  Messnetz SwissMetNet der Stationen Elm, Arosa, Disentis und Segl-Maria
  (Dateien `ogd-smn_*`); welche Station zu welchem Messfeld gehört, steht
  in der Spalte `temperatur_station` von `stationen.csv`. Lizenz
  [CC BY 4.0](https://opendatadocs.meteoswiss.ch/general/terms-of-use),
  «Quelle: MeteoSchweiz».
- **Stationsliste:** von uns gepflegt, mit Begründung der Wahl pro Station.
- Geplant: Kennzahlen aus Geschäftsberichten der Bergbahnen.

## Dokumentation

| Dokument | Inhalt |
|---|---|
| [docs/anforderungen.md](docs/anforderungen.md) | Anforderungsanalyse: massgebend für Kennzahlen, Rechenregeln und Tests |
| [docs/technik.md](docs/technik.md) | Technische Dokumentation: Aufbau, Datenfluss, Funktionen, Webseite, Entscheide |
| [docs/ki-protokoll.md](docs/ki-protokoll.md) | Verzeichnis aller KI-Einsätze |
| [daten/roh/QUELLEN.md](daten/roh/QUELLEN.md) | Herkunft und Lizenz der Rohdaten |

## Arbeitsweise und KI-Einsatz

- Die Methode (Kennzahlen und Rechenregeln) legen wir in der
  Anforderungsanalyse fest. Die Kennzahlen K1 bis K4 hat Claude Code auf
  unseren ausdrücklichen Wunsch nach unseren Kommentarköpfen und Testfällen
  programmiert (30.11.2026). KI-Werkzeuge unterstützen ausserdem beim
  Einlesen, Prüfen, Testen, bei der Webseite und beim Review.
- Jeder KI-Einsatz ist mit Datum, Zweck, Umfang und zentralem Prompt in
  [docs/ki-protokoll.md](docs/ki-protokoll.md) festgehalten (Grundlage für das
  KI-Verzeichnis der Arbeit).
- Regeln für Code und Zusammenarbeit: [CLAUDE.md](CLAUDE.md).

## Team

Timo Aepli, Matteo Bucher, Silvan Walser – BM 1, GBS St. Gallen.

## Lizenz

Eigener Code: [MIT-Lizenz](LICENSE).
Daten des SLF: Lizenz noch zu klären.
Daten der MeteoSchweiz: CC BY 4.0, «Quelle: MeteoSchweiz».
