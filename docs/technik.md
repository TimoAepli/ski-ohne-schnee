# Technische Dokumentation

Auswertungsprogramm «Ski ohne Schnee?»
Stand: 15.12.2026 · Gilt für den Stand von `master`

Diese Dokumentation beschreibt, wie das Programm aufgebaut ist und
funktioniert. *Was* es berechnen muss (Kennzahlen, Rechenregeln,
Testfälle), steht in der Anforderungsanalyse
[anforderungen.md](anforderungen.md). Bei Widersprüchen gilt die
Anforderungsanalyse.

## Inhalt

1. [Überblick](#1-überblick)
2. [Randbedingungen](#2-randbedingungen)
3. [Aufbau und Datenfluss](#3-aufbau-und-datenfluss)
4. [Module und Funktionen](#4-module-und-funktionen)
5. [Datenmodell](#5-datenmodell)
6. [Parameter](#6-parameter)
7. [Datenqualität](#7-datenqualität)
8. [Ausgaben](#8-ausgaben)
9. [Webseite](#9-webseite)
10. [Tests](#10-tests)
11. [Architekturentscheide](#11-architekturentscheide)
12. [Betrieb und Wartung](#12-betrieb-und-wartung)
13. [Offene Punkte](#13-offene-punkte)

## 1 Überblick

Das Programm ist eine Skript-Pipeline in R. Es liest tägliche Schneehöhen,
prüft sie, berechnet Kennzahlen pro Station und Winter und schreibt Tabellen
und Grafiken. Zwei Oberflächen zeigen die Resultate an, ohne selbst zu
rechnen:

- eine **statische Webseite** (Quarto), öffentlich auf GitHub Pages
- eine **lokale Shiny-App** (`app.R`) zum Ausprobieren

Ziele und Fragestellung: siehe [README](../README.md#ziele).

## 2 Randbedingungen

| Bereich | Vorgabe |
|---|---|
| Sprache | R; Funktionsnamen, Kommentare und Beschriftungen auf Deutsch (Schweizer Rechtschreibung) |
| Pakete | readr, dplyr, tidyr, lubridate, ggplot2, zoo, trend, testthat, shiny, knitr, rmarkdown; weitere nur nach Absprache |
| Rohdaten | `daten/roh/` wird nie verändert |
| Fehlende Werte | immer `NA`, nie 0 |
| Feste Werte | keine im Code; alles in `R/parameter.R` |
| Auffällige Daten | werden gemeldet, nicht korrigiert |
| Fehler | fehlende Datei, unbekannte Station, falsches Format führen zu einer klaren Fehlermeldung |
| JavaScript | nur Observable JS in `webseite/interaktiv.qmd`, nur zum Filtern und Zeichnen |
| Rollen | Methode und Rechenregeln legt das Team fest; K1 bis K4 auf Wunsch des Teams von Claude Code programmiert (siehe [CLAUDE.md](../CLAUDE.md), AE-08) |

## 3 Aufbau und Datenfluss

```mermaid
flowchart LR
  roh["daten/roh/meteoschweiz/<br>*_historical.csv, *_recent.csv"]
  slf["daten/roh/slf/<br>&lt;kürzel&gt;_&lt;name&gt;_&lt;jahr&gt;.csv"]
  st["daten/manuell/<br>stationen.csv"]
  par["R/parameter.R"]

  subgraph R["R-Funktionen (R/)"]
    ein["einlesen.R<br>Tagesformat"]
    pru["pruefen.R<br>Plausibilität, Übersicht"]
    ken["kennzahlen.R<br>K1–K6"]
    sta["statistik.R<br>Trend K7"]
    ausw["auswertung.R<br>alle Resultate"]
    gra["grafiken.R<br>ggplot2"]
  end

  roh --> ein
  slf --> ein
  st --> ein
  par --> ein & pru & ken & gra
  ein --> pru --> gra
  ein --> ken --> ausw
  sta --> ausw --> gra

  ein --> run["run_all.R"]
  ausw --> run & app
  run --> aus["daten/aufbereitet/<br>ausgabe/"]
  ein --> web["webseite/ (Quarto)"]
  ein --> app["app.R (Shiny, lokal)"]
  web --> gh["GitHub Pages"]
```

Alle drei Wege (`run_all.R`, Webseite, App) verwenden **dieselben
Funktionen** aus `R/`. Damit stimmen die Resultate überall überein.

**Ablauf beim Einlesen einer Station** (`lies_station_meteoschweiz`):

1. Dateien «historical» und «recent» lesen, Spalten prüfen, Schneehöhe aus
   der Spalte `hto000d0` übernehmen
2. Tage, die in beiden Dateien vorkommen, nur einmal behalten
   (`entferne_doppelte_tage`)
3. Tage vor dem ersten Schneehöhen-Wert weglassen (`ab_messbeginn`)
4. Kalendertage, die ganz fehlen, als `NA` ergänzen
   (`ergaenze_fehlende_tage`)

**SLF-Station** (`lies_station_slf`): die eine Datei `<kürzel>_*.csv` in
`daten/roh/slf/` lesen, Schneehöhe aus der Spalte `HS` übernehmen, dann
Schritte 2 bis 4 wie oben. Welche Funktion eine Station liest, bestimmt das
Feld `quelle` in `stationen.csv` (`lies_alle_stationen`).

## 4 Module und Funktionen

Jede Funktion hat im Code einen Kommentarkopf mit Zweck, Eingabe und
Ausgabe. Diese Tabelle gibt den Überblick.

### R/einlesen.R

| Funktion | Zweck |
|---|---|
| `pruefe_spalten(tabelle, spalten, herkunft)` | bricht mit klarer Meldung ab, wenn eine Spalte fehlt (TC-14) |
| `lies_stationen(pfad)` | liest `stationen.csv` und prüft die Felder |
| `lies_meteoschweiz_datei(pfad, spalte, wert, bezeichnung)` | liest eine Rohdatei; Spalte `spalte` der Datei wird zur Spalte `wert` (Standard `hs_cm`, für die Temperatur `t_mittel_c`) |
| `entferne_doppelte_tage(tage, wert)` | behält doppelte Tage einmal; warnt bei verschiedenen Werten |
| `ab_messbeginn(tage, wert, bezeichnung)` | lässt Tage vor dem ersten Messwert weg und meldet ihre Zahl |
| `ergaenze_fehlende_tage(tage, wert)` | ergänzt ganz fehlende Kalendertage als `NA` |
| `lies_station_meteoschweiz(station_id, ordner, parameter)` | liest und vereinheitlicht alle Dateien einer Station |
| `lies_slf_datei(pfad, parameter)` | liest eine SLF-Tagesdatei ins Tagesformat |
| `lies_station_slf(station_id, ordner, parameter)` | sucht die Datei einer SLF-Station, liest und vereinheitlicht sie |
| `lies_alle_stationen(stationen, ordner_roh, parameter)` | liest alle Stationen der Stationsliste; wählt pro Station nach `quelle` die Einlesefunktion, Unterordner aus `parameter$ordner_quelle` |
| `lies_temperatur_station(kuerzel, ordner, parameter)` | Lufttemperatur (Tagesmittel `tre200d0`) einer MeteoSchweiz-Station aus beiden Dateien, lückenlos ab dem ersten Messwert (E8) |
| `lies_alle_temperaturen(stationen, ordner_roh, parameter)` | liest jede Station aus der Spalte `temperatur_station` einmal; meldet Schneestationen ohne Temperaturstation |

### R/pruefen.R

| Funktion | Zweck |
|---|---|
| `pruefe_tageswerte(tage, obergrenze_cm, sprung_cm)` | meldet negative Werte, Werte über der Obergrenze, Tagessprünge und doppelte Tage |
| `datenuebersicht(tage, monate)` | zählt pro Station und Kalenderjahr Tage mit und ohne Messwert (Dezember bis April) |
| `pruefe_temperatur(temperatur, min_c, max_c, sprung_c)` | meldet Tagesmittel unter der Unter- oder über der Obergrenze, Tagessprünge und doppelte Tage (E8) |
| `temperatur_uebersicht(temperatur, monate)` | zählt pro Temperaturstation und Kalenderjahr Tage mit und ohne Temperatur |

### R/grafiken.R

| Funktion | Zweck |
|---|---|
| `stationstitel(station_name, station_id, hoehe_m)` | Bezeichnung «Name (Kürzel, Höhe m ü. M.)»; fehlt die Höhe: «Höhe unbekannt» |
| `quellenangabe(quelle)` | Text «Quelle: …» aus der Spalte `quelle` der Daten |
| `zeichne_schneehoehenreihe(tage_station, titel, achsenabstand)` | ganze Schneehöhenreihe einer Station, Lücken als orange Striche, Quelle aus den Daten |
| `zeichne_datenluecken(uebersicht, titel, quelle)` | Balken der Tage ohne Messwert pro Jahr |
| `grafikstil()`, `grafikfarben`, `prozent(x)`, `zahl_text(x, stellen)` | einheitliches Aussehen, 12 Farben ohne Rot-Grün-Gegensatz (Okabe-Ito und Paul Tol), Beschriftungen «70 %» und «-3,3» |
| `farbskala(werte, name)` | Farbskala mit einer Farbe pro Station (G3, G4, G5); Fehler bei mehr als 12 Gruppen |
| `speichere_grafik(grafik, name, ordner, breite_cm, hoehe_cm)` | speichert eine Grafik als PNG und PDF (FA-27) |
| `mit_stationsangaben(tabelle, stationen)` | hängt Name, Höhe, Quelle und Beschriftung an; Stationen nach Höhe sortiert; Fehler bei unbekannter Station |
| `ohne_hoehe_weglassen(tabelle, grafik)` | lässt Stationen ohne Höhe mit Warnung weg (Grafiken mit Höhenachse) |
| `zeichne_schneetage_verlauf(winter_station, trend, titel, quelle, parameter)` | G1: Schneetage pro Winter, Linie bei 100, Sen-Gerade, ungültige Winter leer |
| `zeichne_schneetage_heatmap(winterwerte, stationen)` | G2: Heatmap Station × Winter, nach Höhe sortiert, ungültige Winter grau |
| `zeichne_regel_fenster(fenster, stationen, parameter)` | G3: Anteil schneesicherer Winter im gleitenden Fenster (Spalte `anteil_schneesicher` aus K4), Linie bei 70 % |
| `zeichne_schneesicherheit_hoehe(anteile, stationen, parameter, k5)` | G4: Anteil gegen Stationshöhe pro Periode; mit K5-Resultat zusätzlich Gerade und Grenzhöhe |
| `zeichne_saisonraender(anteile, stationen, trends)` | G5: Dezember und Vergleichsfenster nebeneinander, eine Zeile pro Höhenklasse; optional Sen-Geraden |
| `zeichne_trend_hoehe(trends, stationen)` | G6: Sen-Steigung pro Jahrzehnt gegen Höhe; gefüllt signifikant, leer nicht signifikant, Kreuz kein Trend berechenbar |

Die Grafikfunktionen rechnen keine Kennzahlen; sie zeichnen fertige Tabellen
(siehe AE-07).

### R/kennzahlen.R

Kennzahlen K1 bis K4 nach den Kommentarköpfen des Teams (AE-08), dazu K5,
K6 und Höhenklassen.

| Funktion | Zweck |
|---|---|
| `saisonfenster(datum, parameter)` | ordnet jedem Tag den Winter (Jahr des Januars) zu und sagt, ob er im Saisonfenster liegt; Fehler, wenn das Fenster nicht über den Jahreswechsel geht |
| `tage_im_fenster(tage, parameter)` | prüft die Tageswerte (Spalten, hs_cm als Zahl, datum als Date) und behält nur Tage im Saisonfenster, mit `winter` und `tage_erwartet` |
| `zaehle_schneetage(tage, parameter)` | K1: Schneetage (≥ Schwellenwert) pro Station und Winter, Untergrenze `schneetage` und Obergrenze `schneetage_obergrenze` (fehlende Tage, auch ganz fehlende Zeilen, zählen als Schneetag) |
| `berechne_vollstaendigkeit(tage, parameter)` | K2: `tage_erwartet` (136/137), `tage_gemessen`, `vollstaendigkeit`, `gueltig` |
| `ist_schneesicher(schneetage, parameter)` | K3: TRUE ab `min_schneetage`; NA bleibt NA |
| `hundert_tage_regel(winterwerte, parameter)` | K4: gleitendes Fenster aus `regel_fenster` Wintern (`zoo::rollsumr`), Ausgabe `winter` (letzter Winter), `winter_gueltig`, `winter_schneesicher`, `anteil_schneesicher`, `schneesicher`. Schneesicher bei mindestens `regel_winter` schneesicheren Wintern im Fenster; `anteil_schneesicher` = Anzahl / `regel_fenster`. Ungültige Winter (E5): mit mindestens `min_schneetage` gezählten Schneetagen schneesicher, sonst weggelassen; ganz fehlende Winter nie schneesicher; massgebend ist die Untergrenze |
| `hoehenklasse(hoehe_m, grenzen, namen)` | teilt Stationshöhen in Höhenklassen ein (FA-14); genau 1500 m und genau 2000 m gehören zu «1500 bis 2000 m» |
| `grenze_einer_periode(hoehe, anteil, grenze_anteil)` | Hilfsfunktion zu K5 für eine Periode: Gerade A = a + b·h mit `lm`, Grenzhöhe h\* = (0,7 − a)/b, Spanne und Hinweise |
| `schneesicherheitsgrenze(anteile, stationen, parameter)` | K5: pro Periode Spanne zwischen höchster nicht schneesicherer und tiefster schneesicherer Station (Hauptresultat) sowie Gerade und Grenzhöhe (nur Illustration); Eingabe `station_id`, `periode`, `anteil_schneesicher` aus K4; Ausgabe passt direkt in G4. Randfälle (alle oder keine Station schneesicher, nur eine Höhe, waagrechte oder fallende Gerade, Grenze ausserhalb der Stationshöhen, Spanne verkehrt) stehen in `hinweis` statt Abbruch; ohne Höhe oder Anteil mit Warnung weggelassen |
| `teilfenster_liste(parameter)` | die drei Teilfenster aus FA-13 (Dezember, Weihnachten, Vergleichsfenster) mit Spaltenname, Anzeigename, Beginn und Ende |
| `teilfenster_daten(winter, beginn_monat, beginn_tag, ende_monat, ende_tag, parameter)` | Beginn und Ende eines Teilfensters im Winter als Datum; Monate ab Dezember im Vorjahr, so geht 20.12. bis 6.1. über den Jahreswechsel |
| `teilfenster_laenge(liste, parameter)` | Länge der Teilfenster in Tagen (31, 18, 15) |
| `zaehle_teilfenster(tage, beginn_monat, beginn_tag, ende_monat, ende_tag, parameter)` | Schneetage in einem Teilfenster (FA-13), auch über den Jahreswechsel; fehlende Tage zählen nicht; Fehler bei ungültigem Datum oder Beginn nach Ende |
| `winterkennzahlen(tage, parameter)` | Tabelle 3 (T2): K1, K2, K3 und `schneetage_dez`, `schneetage_weihnacht`, `schneetage_apr` pro Station und Winter ab `start_winter`; laufender Winter (Saisonende nach dem letzten Messwert) wird weggelassen und gemeldet |
| `anteile_perioden(fenster, parameter)` | wählt aus K4 die ersten und die letzten zehn Winter (FA-11, T4); Spalte `periode` z. B. «1971–1980»; Eingabe für K5 und G4 |
| `saisonrand_anteile(winterwerte, stationen, parameter)` | K6: Schneetage im Dezember, an Weihnachten und im Vergleichsfenster als Anteil der Fensterlänge, mit Höhenklasse; Fehler bei mehr Schneetagen als Tagen im Fenster |

### R/statistik.R

| Funktion | Zweck |
|---|---|
| `trendtest(werte, parameter)` | Mann-Kendall-Test mit Bindungskorrektur und Sen-Steigung mit dem Paket `trend` (K7, FA-16); Ausgabe n, S, Var(S), Z, p-Wert, Steigung pro Winter und pro Jahrzehnt, signifikant, Hinweis. Reihe ohne Veränderung: «kein Trend berechenbar» (TC-12). Reihe mit `NA`, unter 3 Werten oder Text: Fehler |
| `sen_achsenabschnitt(winter, werte, steigung)` | Achsenabschnitt der Sen-Geraden nach Conover: Median von (Wert − Steigung × Winter); für G1 |
| `trends_pro_gruppe(tabelle, spalte, gruppen, parameter)` | `trendtest` für jede Gruppe (z. B. Station oder Station und Teilfenster), mit Achsenabschnitt; ungültige Winter gehen mit dem gezählten Wert ein (E5); fehlender Winter oder NA: kein Test, Hinweis statt Abbruch |

### R/auswertung.R

Verbindet die Funktionen zu den Resultaten, die `run_all.R` speichert und
`app.R` und die Webseite anzeigen; rechnet nichts Eigenes.

| Funktion | Zweck |
|---|---|
| `berechne_resultate(tage, stationen, parameter)` | Liste mit `winter`, `fenster`, `perioden`, `grenze` (K5), `trends`, `raender` (K6), `trends_rand` |
| `zeichne_g1_station(resultate, stationen, id, parameter)` | G1 für eine Station, Trendgerade nur, wenn ein Trend berechnet wurde |
| `zeichne_uebersichten(resultate, stationen, parameter)` | Liste mit G2 bis G6; Reihen ohne Trend in G5 und G6 weggelassen |
| `ja_nein(x)` | TRUE/FALSE/NA als «ja», «nein», «–» |
| `tabelle_grenze(grenze)` | K5-Tabelle mit deutschen Spaltennamen zum Anzeigen |
| `tabelle_perioden(perioden, stationen)` | T4-Tabelle: Anteil in Prozent, Regel erfüllt ja/nein |
| `tabelle_trends(trends, stationen)` | Trendtabelle (T3 oder Saisonränder); p-Wert als Text, «< 0,001» bei sehr kleinen Werten |
| `sensitivitaets_varianten(parameter)` | T5: Hauptvariante und je eine Variante pro Wert aus `sens_start_winter` und `sens_vollstaendigkeit` |
| `kernresultate(resultate)` | pro Station: Anzahl Winter, gültige Winter, mittlere Schneetage, Trend (Sen pro Jahrzehnt, p, signifikant), 100-Tage-Regel in erster und letzter Periode |
| `sensitivitaet(tage, stationen, parameter)` | rechnet `berechne_resultate()` für jede Variante; Liste mit `stationen` (Kernresultate) und `grenze` (K5 pro Variante) |
| `tabelle_sensitivitaet(sens, stationen)` | T5 zum Anzeigen, Hauptvariante zuerst |

### R/parameter.R

Benannte Liste `parameter` mit allen Einstellungen (siehe Kapitel 6).

### Startskripte

| Datei | Zweck |
|---|---|
| `run_all.R` | ganze Auswertung: einlesen, prüfen, Übersicht und Kontrollgrafiken, Kennzahlen, Trends, Tabellen und Grafiken G1 bis G6 schreiben, Sensitivität T5, Temperatur einlesen und prüfen |
| `app.R` | lokale Shiny-App: Station und Zeitraum wählen, Grafik, Lücken, Auffälligkeiten; Registerkarten «Schneetage» (G1, G2), «100-Tage-Regel» (G3, G4, K5, T4) und «Trends und Saisonränder» (G6, T3, G5); rechnet beim Start mit `berechne_resultate()` |

## 5 Datenmodell

### Einheitliches Tagesformat

Ergebnis des Einlesens, Eingabe für alle weiteren Schritte. Ein Tag pro
Station und Zeile, lückenlos ab Messbeginn.

| Spalte | Typ | Bedeutung |
|---|---|---|
| `station_id` | Text | Schlüssel zu `stationen.csv` |
| `datum` | Date | Kalendertag |
| `hs_cm` | Zahl | Schneehöhe in cm; fehlend = `NA` |
| `quelle` | Text | `"MeteoSchweiz"` oder `"SLF"` |

### Temperaturformat (Entscheid E8)

Ergebnis von `lies_alle_temperaturen()`, gespeichert in
`daten/aufbereitet/temperatur.csv`. Ein Tag pro Temperaturstation und
Zeile, lückenlos ab dem ersten Messwert. Eine eigene Tabelle, weil eine
Temperaturstation für mehrere Schneestationen gilt.

| Spalte | Typ | Bedeutung |
|---|---|---|
| `temperatur_station` | Text | MeteoSchweiz-Kürzel (z. B. `ELM`); Verbindung über die Spalte `temperatur_station` in `stationen.csv` |
| `datum` | Date | Kalendertag |
| `t_mittel_c` | Zahl | Tagesmittel der Lufttemperatur 2 m über Boden in °C; fehlend = `NA` |
| `quelle` | Text | `"MeteoSchweiz"` |

### Stationsliste `daten/manuell/stationen.csv`

Trennzeichen Strichpunkt, UTF-8. Felder gemäss
[anforderungen.md](anforderungen.md), Tabelle 1: `gebiet`, `bergbahn`,
`region`, `station_id`, `station_name`, `quelle`, `hoehe_station_m`,
`hoehe_tal_m`, `hoehe_berg_m`, `distanz_km`, `temperatur_station`,
`bemerkung`. Nicht belegte Felder bleiben leer.

`temperatur_station` (seit 13.12.2026, E8) ist das Kürzel der
MeteoSchweiz-Station, deren Lufttemperatur für die Schneestation gilt:
Elm (ELM, 958 m) für Braunwald und Flumserberg, Arosa (ARO, 1878 m)
für Arosa, Disentis (DIS, 1197 m) für Sedrun, Segl-Maria (SIA, 1804 m) für
Bernina Diavolezza. Für Davos Flüelastrasse und Weissfluhjoch ist das Feld
noch leer (Meldung beim Einlesen). Die Temperaturstationen liegen teils deutlich tiefer
als die Messfelder (Elm 958 m für Braunwald und Flumserberg auf 1310 m);
vergleichbar ist deshalb vor allem der Verlauf, nicht der Absolutwert.

Herkunft der Höhen:
- `hoehe_station_m`: bei MeteoSchweiz Spalte `station_height_masl` in
  `daten/roh/meteoschweiz/meta/ogd-nime_meta_stations.csv`
  bei SLF Feld `elevation` der SLF-Stationsliste der Messfelder
  (https://measurement-api.slf.ch/public/api/study-plot/stations,
  abgerufen 30.11.2026)
- `hoehe_tal_m`, `hoehe_berg_m`: tiefster und höchster Punkt des ganzen
  Skigebiets laut skiresort.de (abgerufen 30.11.2026), z. B.
  https://www.skiresort.de/skigebiet/elm-im-sernftal/. Bei Arosa gilt der
  Wert für das ganze verbundene Gebiet Arosa Lenzerheide. Für Flumserberg,
  Sedrun und Bernina Diavolezza ist das Skigebiet noch nicht festgelegt.

### Rohdaten MeteoSchweiz

- Dateiname: `ogd-nime_<kürzel>_d_<teil>.csv` mit `<teil>` = `historical`
  (Messbeginn bis 31.12. des Vorjahrs) oder `recent` (ab 1.1.)
- Trennzeichen Strichpunkt; Datum in `reference_timestamp`
- Schneehöhe: Parameter `hto000d0` («Schneehöhe; Morgenmessung von 6 UTC»,
  cm) gemäss `daten/roh/meteoschweiz/meta/ogd-nime_meta_parameters.csv`
- Herkunft und Bezugsdatum: [daten/roh/QUELLEN.md](../daten/roh/QUELLEN.md)

### Rohdaten Temperatur (MeteoSchweiz, SwissMetNet)

- Dateiname: `ogd-smn_<kürzel>_d_<teil>.csv`, Teile wie oben, im selben
  Ordner `daten/roh/meteoschweiz/`
- Gleiches Format wie die Schneehöhen-Dateien (Strichpunkt,
  `station_abbr`, `reference_timestamp`); 41 Spalten, eingelesen wird nur
  `tre200d0` («Lufttemperatur 2 m über Boden; Tagesmittel», °C) gemäss
  `daten/roh/meteoschweiz/meta/ogd-smn_meta_parameters.csv`
- Stationen ELM, ARO, DIS, SIA; Messbeginn laut Dateninventar 1878, 1931,
  1959 und 1863; seit 1970 keine Lücke (Lauf vom 13.12.2026)

### Rohdaten SLF

- Eine Datei pro Station: `<kürzel>_<name>_<jahr des messbeginns>.csv`,
  z. B. `5AR0_Arosa_1953.csv`, in `daten/roh/slf/`
- Trennzeichen Komma; Spalten `station_code`, `measure_date`, `hyear`, `HS`,
  `HN_1D` und (nicht bei allen Stationen) `HNW_1D`
- Datum in `measure_date` als `yyyy-mm-dd 06:00:00+00:00` (UTC); übernommen
  wird nur der Tag
- Schneehöhe: Spalte `HS` («height of snowpack, total thickness of
  snowpack», cm) gemäss Spaltenbeschreibung des SLF («Measurands»)
- Gemessen wird nur im Winterhalbjahr (meist Oktober/November bis Mai);
  Sommertage fehlen in der Datei und werden beim Einlesen `NA`

## 6 Parameter

Alle Werte in [R/parameter.R](../R/parameter.R). Im Code steht
`parameter$<name>`, nie die Zahl selbst.

| Name | Wert | Bedeutung |
|---|---|---|
| `schwellenwert_cm` | 30 | ab dieser Schneehöhe ist ein Tag ein Schneetag |
| `saison_beginn_monat`, `saison_beginn_tag` | 12, 1 | Saisonbeginn 1. Dezember |
| `saison_ende_monat`, `saison_ende_tag` | 4, 15 | Saisonende 15. April |
| `start_winter` | 1971 | erster Winter (Winter = Jahr des Januars) |
| `sens_start_winter` | 1972, 1976 | Sensitivität T5: weitere Startwinter |
| `sens_vollstaendigkeit` | 0,80, 0,95 | Sensitivität T5: weitere Mindestvollständigkeiten; Saisonende ohne Variante (Entscheid 08.12.2026) |
| `min_schneetage` | 100 | schneesicherer Winter |
| `regel_winter`, `regel_fenster` | 7, 10 | 100-Tage-Regel: 7 von 10 Wintern |
| `min_vollstaendigkeit` | 0.90 | Mindestanteil Tage mit Messwert für einen gültigen Winter |
| `signifikanzniveau` | 0.05 | für Trendtests |
| `hoehenklassen_grenzen`, `hoehenklassen_namen` | 1500, 2000 | unter 1500 m, 1500 bis 2000 m, über 2000 m |
| `rand_dez_monat`, `rand_dez_beginn_tag`, `rand_dez_ende_tag` | 12, 1, 31 | Saisonrand Dezember (K6) |
| `rand_vergleich_name`, `rand_vergleich_monat`, `rand_vergleich_beginn_tag`, `rand_vergleich_ende_tag` | "April", 4, 1, 15 | Vergleichsfenster (K6, Entscheid E11: April) |
| `weihnacht_name`, `weihnacht_beginn_monat`, `weihnacht_beginn_tag`, `weihnacht_ende_monat`, `weihnacht_ende_tag` | "Weihnachten", 12, 20, 1, 6 | Weihnachtstage = Weihnachtsferien Ostschweiz und Graubünden, festes Fenster 20.12. bis 6.1. (E6) |
| `ms_spalte_schneehoehe` | `hto000d0` | Spalte der Schneehöhe in den MeteoSchweiz-Dateien |
| `ms_dateimuster`, `ms_teile` | | Dateinamen der Rohdaten MeteoSchweiz |
| `ms_spalte_temperatur` | `tre200d0` | Spalte des Tagesmittels der Lufttemperatur (E8) |
| `ms_temperatur_dateimuster` | `ogd-smn_%s_d_%s.csv` | Dateinamen der Temperaturdateien (Messnetz SwissMetNet) |
| `ordner_quelle` | `MeteoSchweiz = "meteoschweiz"`, `SLF = "slf"` | Unterordner von `daten/roh/` pro Quelle |
| `slf_spalte_station`, `slf_spalte_datum`, `slf_spalte_schneehoehe` | `station_code`, `measure_date`, `HS` | Spalten der SLF-Dateien |
| `slf_dateimuster` | `^%s_.*\\.csv$` | Dateiname einer SLF-Station (`%s` = Kürzel) |
| `pruef_obergrenze_cm` | 500 | höhere Werte werden gemeldet |
| `pruef_sprung_cm` | 100 | grössere Tagessprünge werden gemeldet |
| `pruef_temp_min_c`, `pruef_temp_max_c` | −40, 35 | Tagesmittel der Temperatur ausserhalb werden gemeldet (unsere Startwerte) |
| `pruef_temp_sprung_c` | 15 | grössere Temperatursprünge zum Vortag werden gemeldet |
| `uebersicht_monate` | 12, 1–4 | Monate der Datenübersicht |

## 7 Datenqualität

| Fall | Behandlung | Wo |
|---|---|---|
| Leerer Messwert | `NA` | `lies_meteoschweiz_datei` |
| Text statt Zahl | Fehler | `lies_meteoschweiz_datei` |
| Fehlende Spalte oder Datei | Fehler mit Datei- und Spaltenname | `pruefe_spalten`, `lies_meteoschweiz_datei` |
| Tag in «historical» und «recent» | einmal behalten; Warnung bei verschiedenen Werten | `entferne_doppelte_tage` |
| Tage vor dem Messbeginn | weggelassen und gemeldet; die Dateien beginnen 1878 (Elm) bzw. 1890 (Arosa), die Schneehöhe erst 1949 | `ab_messbeginn` |
| Station ohne Schneehöhe | Fehler | `ab_messbeginn` |
| Ganz fehlender Kalendertag | als `NA` ergänzt | `ergaenze_fehlende_tage` |
| Laufender Winter (Saisonfenster endet nach dem letzten Messwert, z. B. Elm bis 06.12.2026) | weggelassen und gemeldet; ein Winter lässt sich erst nach dem Saisonende auswerten | `winterkennzahlen` |
| Station mit spätem Messbeginn (nach dem Startwinter) | Winter vor dem Messbeginn fehlen; die Station fehlt in der ersten Vergleichsperiode (T4, K5) und ihr Trend beginnt später. Seit 15.12.2026 sind nur Stationen mit Reihen ab 1970/71 in `stationen.csv` (AE-11) | `anteile_perioden`, `trends_pro_gruppe` |
| SLF: Sommer ohne Zeilen | als `NA` ergänzt (nie 0); betrifft das Saisonfenster nicht. Im Winter 2019/20 fehlen bei 7DI0 die Tage 1. bis 15. April 2020 (15 Saisontage, Winter ungültig) | `ergaenze_fehlende_tage` |
| SLF: keine oder mehrere Dateien pro Station, fremdes Kürzel, Datum nicht lesbar | Fehler | `lies_station_slf`, `lies_slf_datei` |
| Ungültiger Winter (unter `min_vollstaendigkeit` Messwerte) | K4: schneesicher, wenn die gezählten Schneetage `min_schneetage` erreichen, sonst weggelassen; Trend: geht mit den gezählten Schneetagen ein (E5, Entscheid 08.12.2026) | `hundert_tage_regel`, `trends_pro_gruppe` |
| Ganz fehlender Winter | K4: nie schneesicher; Trend: kein Trend, Hinweis | `hundert_tage_regel`, `trends_pro_gruppe` |
| Negativ, zu hoch, grosser Sprung, doppelter Tag | gemeldet in `auffaelligkeiten.csv`, nicht korrigiert | `pruefe_tageswerte` |
| Temperatur: leerer Wert, Text statt Zahl, fehlende Spalte oder Datei, fremde Station | wie bei der Schneehöhe: `NA` bzw. Fehler | `lies_temperatur_station` |
| Temperatur: Tage vor dem Messbeginn (Arosa: Datei ab 1900, Temperatur ab 1931) | weggelassen und gemeldet | `ab_messbeginn` |
| Temperatur: unter −40 °C, über 35 °C, Sprung über 15 °C, doppelter Tag | gemeldet in `auffaelligkeiten_temperatur.csv`, nicht korrigiert. Lauf vom 13.12.2026: 9 Tagessprünge, davon 8 vor 1970 und einer bei Arosa am 27.08.2011 (18,5 → 3,1 °C) | `pruefe_temperatur` |
| Schneestation ohne `temperatur_station` | gemeldet, keine Temperatur | `lies_alle_temperaturen` |

Bekannte Besonderheiten der Daten stehen im Feld `bemerkung` der
Stationsliste (z. B. Wechsel des Dateneigners bei Arosa ab 16.12.2015).

## 8 Ausgaben

`run_all.R` schreibt (Ordner sind nicht im Repo, sie lassen sich jederzeit
neu erzeugen):

| Datei | Inhalt |
|---|---|
| `daten/aufbereitet/tageswerte.csv` | Tageswerte aller Stationen im Tagesformat |
| `ausgabe/tabellen/auffaelligkeiten.csv` | Meldungen der Plausibilitätsprüfung |
| `ausgabe/tabellen/datenuebersicht.csv` | Tage mit und ohne Messwert pro Station und Jahr |
| `ausgabe/grafiken/schneehoehe_<id>.png` | Kontrollgrafik der ganzen Reihe pro Station |
| `daten/aufbereitet/winterkennzahlen.csv` | T2: Winterkennzahlen pro Station und Winter, mit `schneetage_dez`, `schneetage_weihnacht`, `schneetage_apr` |
| `ausgabe/tabellen/regel_fenster.csv` | K4: gleitendes Zehnjahresfenster |
| `ausgabe/tabellen/hundert_tage_regel.csv` | T4: erste und letzte zehn Winter pro Station |
| `ausgabe/tabellen/schneesicherheitsgrenze.csv` | K5 pro Periode |
| `ausgabe/tabellen/trends_schneetage.csv` | T3: Trend der Schneetage pro Station |
| `ausgabe/tabellen/trends_saisonraender.csv` | Trend der Anteile Dezember, Weihnachten und Vergleichsfenster |
| `ausgabe/tabellen/sensitivitaet.csv` | T5: Kernresultate pro Variante und Station |
| `ausgabe/tabellen/sensitivitaet_grenze.csv` | T5: Schneesicherheitsgrenze K5 pro Variante und Periode |
| `ausgabe/grafiken/g1_schneetage_<id>.png/.pdf`, `g2` bis `g6` | Grafiken G1 bis G6 (PNG und PDF) |
| `daten/aufbereitet/temperatur.csv` | Tagesmittel der Temperatur pro Temperaturstation (E8) |
| `ausgabe/tabellen/auffaelligkeiten_temperatur.csv` | Meldungen der Temperaturprüfung |
| `ausgabe/tabellen/datenuebersicht_temperatur.csv` | Tage mit und ohne Temperatur pro Station und Jahr (Dezember bis April) |

Die Grafiken G1 bis G6 schreibt `speichere_grafik()` als PNG und PDF.

## 9 Webseite

### Aufbau

Statische Webseite mit [Quarto](https://quarto.org/). R rechnet beim
**Bauen**; im Browser läuft kein R. Die Seite lädt deshalb schnell.

| Datei | Inhalt |
|---|---|
| `webseite/_quarto.yml` | Menü, Aussehen, SVG als Grafikformat, Fusszeile mit Quellenangabe |
| `webseite/_laden.R` | gemeinsamer Start aller Seiten: Funktionen aus `R/` laden, Daten einlesen, `berechne_resultate()` und `zeichne_uebersichten()` aufrufen |
| `webseite/index.qmd` | Startseite: Zweck, Stationsliste, Stand |
| `webseite/stationen.qmd` | pro Station Registerkarten: Schneehöhe, Datenlücken, Auffälligkeiten (ggplot2 als SVG) |
| `webseite/kennzahlen.qmd` | Kennzahlen: G1 pro Station in Registerkarten, G2; 100-Tage-Regel mit G3, G4, Tabelle K5 und T4; Trends mit G6, T3, G5 und Trends der Saisonränder; Sensitivität T5 mit K5 pro Variante. Werte aus `parameter` im Text, Hinweis zur Regel für ungültige Winter (E5) |
| `webseite/interaktiv.qmd` | interaktive Grafik: Station, Zeitraum, Tooltip (Observable JS) |
| `webseite/_site/` | gebaute Seite, nicht im Repo |

Neue Stationen erscheinen automatisch, weil die Seiten über
`stationen.csv` laufen.

### Interaktive Grafik

`interaktiv.qmd` übergibt die Tageswerte mit `ojs_define()` von R an
Observable JS. Der JavaScript-Teil filtert nach Station und Zeitraum und
zeichnet mit Observable Plot. Die Bibliotheken Plot, Inputs und d3 lädt der
Browser beim ersten Aufruf von cdn.jsdelivr.net.

### Bauen und Veröffentlichen

```mermaid
flowchart LR
  push["Push auf master<br>(webseite/, R/, daten/)"] --> bauen
  subgraph bauen["Job bauen"]
    r["R + Pakete installieren"] --> q["Quarto installieren"] --> render["quarto render webseite"] --> up["webseite/_site hochladen"]
  end
  bauen --> pub["Job veroeffentlichen<br>deploy-pages"] --> pages["GitHub Pages"]
```

- Workflow: [.github/workflows/pages.yml](../.github/workflows/pages.yml)
- Zwei Jobs, weil das Veröffentlichen im selben Job das hochgeladene Paket
  zeitweise nicht fand
- Installierte R-Pakete: readr, dplyr, tidyr, lubridate, ggplot2, zoo,
  trend, knitr, rmarkdown (lubridate, zoo und trend für die Kennzahlen)
- R-Pakete werden zwischengespeichert; ein Lauf dauert rund zweieinhalb
  Minuten
- Voraussetzung im Repo: Settings → Pages → Source «GitHub Actions»

## 10 Tests

Tests mit testthat in `tests/`. `helper-laden.R` lädt die Funktionen und
erzeugt kleine künstliche Testdaten.

| Datei | Inhalt | Stand |
|---|---|---|
| `test-einlesen.R` | TC-14 (fehlende Spalte, Datei, Quelle), `NA` statt 0, Überschneidung, doppelte Tage, Ergänzen fehlender Tage, Messbeginn, Text statt Zahl; SLF: Tagesformat, Sommer als `NA`, TC-14 (Spalte, Datei, fremde Station, Datum); Temperatur: `NA` statt 0, TC-14 (Spalte `tre200d0`, Datei, Text statt Zahl, Spalte `temperatur_station`), Temperaturstation nur einmal gelesen | 19 von 19 bestehen (13.12.2026) |
| `test-pruefen.R` | Meldungen der Plausibilitätsprüfung, Datenübersicht; Temperatur: Grenzen, Sprünge, Lücke, Übersicht | 9 von 9 bestehen (13.12.2026) |
| `test-kennzahlen.R` | TC-01 bis TC-10 für K1 bis K4; K4 mit ungültigen und fehlenden Wintern (E5); Fehleingaben K1 bis K4; Höhenklassen (FA-14); TC-13 und Randfälle für K5 | alle 21 Tests bestehen (64 Prüfungen) |
| `test-statistik.R` | TC-11, TC-12 (Trendtest), Fehlerfälle | alle bestehen (mit Paket `trend`, 30.11.2026); ohne `trend` werden TC-11 und TC-12 übersprungen |
| `test-auswertung.R` | Teilfenster (Dezember, Weihnachten über den Jahreswechsel, April), Winterkennzahlen, Vergleichsperioden, Trends pro Gruppe (ungültiger Winter zählt, fehlender gibt Hinweis), `berechne_resultate` und alle Grafiken mit Testdaten, Anzeigetabellen, Sensitivität (Varianten, verschobene erste Periode), laufender Winter weggelassen | 8 von 8 bestehen (58 Prüfungen) |
| `test-grafiken.R` | Export PNG/PDF, Stationsangaben, Sen-Achsenabschnitt, K6-Anteile, G1 bis G6 mit erfundenen Daten: Grafik lässt sich zeichnen, Fehler bei fehlender Spalte, Warnung bei Station ohne Höhe, Farbskala höchstens 12 Gruppen | 14 von 14 bestehen |

Ausführen: `Rscript -e "testthat::test_dir('tests')"`

## 11 Architekturentscheide

Kurzform nach dem Muster «Kontext – Entscheid – Folgen».

**AE-01 Skript-Pipeline statt Anwendung.** Das Programm ist ein Werkzeug
der Methode. *Entscheid:* R-Skripte mit einem Startbefehl (`run_all.R`),
keine Datenbank. *Folgen:* einfach nachvollziehbar und erklärbar.

**AE-02 Webseite statisch mit Quarto statt shinylive.** Die erste
Webseite lief mit shinylive (R im Browser) und brauchte 15 bis 20 Sekunden
zum Laden, weil der Browser R und alle Pakete herunterladen und starten
musste. *Entscheid:* statische Quarto-Seite, R rechnet beim Bauen.
*Folgen:* Ladezeit unter 2 Sekunden; freie Parameterwahl nur noch in der
lokalen App.

**AE-03 GitHub Pages statt Vercel.** Vercel kann kein R ausführen und
hätte die fertige Seite im Repo gebraucht. *Entscheid:* GitHub Pages mit
Bauen in GitHub Actions. *Folgen:* nichts Erzeugtes im Repo, Seite immer
aktuell.

**AE-04 Messbeginn beim Einlesen.** Die Rohdateien beginnen Jahrzehnte vor
der Schneemessung. *Entscheid:* `ab_messbeginn()` beim Einlesen, mit
Meldung. *Folgen:* Lückenstatistik und später K2 zählen nur echte Lücken;
gilt für alle Ausgaben gleich.

**AE-05 JavaScript nur zum Anzeigen.** Für Zoom und Filter braucht es
Interaktivität im Browser. *Entscheid:* Observable JS nur in
`interaktiv.qmd`, nur filtern und zeichnen. *Folgen:* Rechnungen bleiben in
R und testbar; die interaktive Grafik sieht etwas anders aus als die
ggplot2-Grafiken.

**AE-07 Grafiken zeichnen nur, sie rechnen nicht.** Die Grafiken G1 bis
G6 brauchen Kennzahlen, die das Team selbst schreibt (K1 bis K5).
*Entscheid:* Jede Grafikfunktion bekommt fertige Tabellen (Winterkennzahlen,
Trend- und K5-Resultate) und zeichnet sie. Die Sen-Gerade in G1 braucht einen
Achsenabschnitt, den das Paket `trend` nicht liefert; wir nehmen den Median
von (Wert − Steigung × Winter) nach Conover (`sen_achsenabschnitt`). In G4
wird die K5-Gerade nur gezeichnet, wenn ein K5-Resultat übergeben wird.
*Folgen:* Grafiken lassen sich mit erfundenen Daten testen, bevor K1 bis K4
fertig sind; die Spaltennamen der Kennzahlentabellen sind damit verbindlich.

**AE-06 SLF-Stationen als eigene Stationen.** Für Arosa gibt es eine
MeteoSchweiz-Reihe (ARO) und eine SLF-Reihe (5AR0). *Entscheid:* jede
SLF-Datei ist eine eigene Station in `stationen.csv`; Reihen werden nicht
zusammengeführt (FA-08 verlangt dafür zuerst eine geprüfte Überlappung).
*Folgen:* keine stillschweigende Vermischung; ARO und 5AR0 erscheinen
getrennt. Erster Vergleich: an 18 376 gemeinsamen Tagen 90 % gleiche Werte,
mittlere Abweichung −0,2 cm, Korrelation 0,997; ab 16.12.2015 98,5 % gleich.

**AE-08 K1 bis K4 von Claude Code programmiert.** Ursprünglich wollte das
Team K1 bis K4 selbst schreiben. *Entscheid (30.11.2026, auf ausdrücklichen
Wunsch des Teams):* Claude Code programmiert die vier Funktionen nach den
Kommentarköpfen und Testfällen TC-01 bis TC-10 des Teams. Rechenregeln
bleiben Sache des Teams; die offene Behandlung ungültiger Winter (E5) ist
mit dem Vorschlag aus Kap. 4 der Anforderungsanalyse vorläufig umgesetzt
(`regel_min_gueltig = 8`); am 08.12.2026 durch die Regel des Teams ersetzt
(AE-09). *Folgen:* Im KI-Verzeichnis der Arbeit ausweisen; das Team muss den
Code im Coachgespräch erklären können.

**AE-09 Entscheide des Teams vom 08.12.2026.** *Kontext:* Die offenen
Entscheide E3 bis E11 der Anforderungsanalyse. *Entscheid:*
- Schneehöhen nur noch vom SLF; die MeteoSchweiz-Stationen Elm (ELM) und
  Arosa (ARO) sind aus `stationen.csv` entfernt (FA-08 und AE-06 damit
  erledigt). Die Einlesefunktionen für MeteoSchweiz bleiben im Code.
- E3/E4: Hauptvariante Saisonende 15. April, Startwinter 1970/71; die
  übrigen Varianten für die Sensitivität (T5).
- E5: Ein ungültiger Winter mit mindestens 100 gezählten Schneetagen zählt
  als schneesicher, sonst wird er weggelassen; eine Station ist schneesicher
  mit mindestens 7 schneesicheren Wintern im Fenster. Im Trend gehen
  ungültige Winter mit den gezählten Schneetagen ein.
- E6: Weihnachtstage = Weihnachtsferien Ostschweiz und Graubünden, festes
  Fenster 20.12. bis 6.1.
- E7: Fixkosten aus den Geschäftsberichten.
- E8: Temperatur als zusätzliche Eingabe (MeteoSchweiz, da die SLF-Dateien
  keine Temperatur enthalten); umgesetzt in einem eigenen Arbeitspaket.
- E11: Vergleichsfenster April.
- Lizenz des Codes: MIT (`LICENSE`).

*Folgen:* Die tiefste Station ist nun 1310 m (Braunwald, Flumserberg; Elm
kam am 08.12.2026 als SLF-Messfeld 3EL0 auf 1690 m dazu, ab 1989/90);
K5 1971–1980 liegt mit der Gerade bei 1243 m unter allen Stationen
(Hinweis in der Tabelle). Bernina Diavolezza hat jetzt einen Trend.

**AE-10 Temperatur in eigener Tabelle, Einlesen gemeinsam.** *Kontext:*
E8 verlangt die Lufttemperatur; die SLF-Dateien enthalten keine. Eine
MeteoSchweiz-Station gilt teils für mehrere Schneestationen. *Entscheid
(13.12.2026):* Tagesmittel `tre200d0` aus dem Messnetz SwissMetNet; Zuordnung
über die neue Spalte `temperatur_station` in `stationen.csv`; eigene Tabelle
`temperatur.csv` statt einer zusätzlichen Spalte im Tagesformat. Die
Hilfsfunktionen des Einlesens (`lies_meteoschweiz_datei`,
`entferne_doppelte_tage`, `ab_messbeginn`, `ergaenze_fehlende_tage`) haben
dafür ein Argument `wert` (Standard `hs_cm`) und gelten für beide Grössen.
*Folgen:* gleiche Regeln für Lücken und Fehler wie bei der Schneehöhe;
Elm wird nur einmal gelesen. Wintermittel und Trend folgen, wenn das Team
die Regeln dafür festgelegt hat.

**AE-11 Nur Stationen mit Reihen ab 1970/71.** *Kontext:* Elm (ab 1989/90), Motta Naluns (1982/83), Corvatsch (1993/94) und Plaun Laax (1999/2000) fehlten in der ersten Vergleichsperiode, ihre Trends waren kürzer und nicht mit den übrigen vergleichbar. *Entscheid (15.12.2026, Team):* Ausgewertet werden nur Stationen mit Schneehöhen ab dem Startwinter 1970/71; die vier Stationen sind aus `stationen.csv` entfernt, ihre Rohdateien bleiben unverändert liegen. Eine Auswertung der SLF-Gesamtdatei (Stand 09.12.2026) zeigte weitere Stationen mit Skigebiet und vollständigen Reihen (z. B. Unterwasser Iltios, Klosters, St. Moritz, Ftan, Berninapass). *Folgen:* sieben Stationen, alle mit 56 Wintern; keine Stationen mehr über 2600 m und keine in Laax, Corvatsch und Scuol.

## 12 Betrieb und Wartung

| Aufgabe | Vorgehen |
|---|---|
| Station hinzufügen | Zeile in `stationen.csv` (Feld `quelle`: MeteoSchweiz oder SLF), Rohdateien nach `daten/roh/meteoschweiz/` bzw. `daten/roh/slf/`, Quelle in `QUELLEN.md`; pushen |
| Daten aktualisieren | neue «recent»-Datei herunterladen, Bezugsdatum in `QUELLEN.md` nachführen; pushen |
| Parameter ändern | Wert in `R/parameter.R`; Tests laufen lassen |
| Neue Webseiten-Seite | `webseite/<name>.qmd` mit `source("_laden.R")` anlegen und in `_quarto.yml` unter `navbar` eintragen |
| Webseite lokal prüfen | `quarto preview webseite` |
| Fehlgeschlagener Pages-Lauf | unter «Actions» den Lauf öffnen; bei «No artifacts named github-pages» erneut starten |

**Dokumentation nachführen:** Jede Änderung an Funktionen, Parametern,
Ausgaben, Webseite oder Workflow wird im selben Arbeitsschritt in dieser
Datei und, falls betroffen, im [README](../README.md) nachgeführt.

## 13 Offene Punkte

| Punkt | Bezug |
|---|---|
| SLF-Daten: Lizenz, verlangte Quellenangabe, Bezugsadresse und Stationsmetadaten (Koordinaten) nachtragen; Einlesefunktion erledigt | E2, FA-02 |
| K5 1971–1980: «Spanne nicht eindeutig» (Sedrun 1413 m nicht schneesicher, Flumserberg 1310 m schneesicher), Gerade bei 1243 m unter allen Stationen; Darstellung im Bericht klären | FA-12 |
| Skigebiet für 3FB0, 5SE0, 7DI0 festlegen und Höhen nachtragen; `bergbahn` und `distanz_km` in `stationen.csv` füllen (Schlüssel zu `wirtschaft.csv`, Messpunkt für die Distanz festlegen) | T1, FA-23 |
| Temperatur (E8): Einlesen und Prüfen erledigt (13.12.2026). Offen: Wintermittel, Trend und Grafik. Vorher entscheidet das Team: Zeitraum des Wintermittels (Saisonfenster 1.12. bis 15.4. oder meteorologischer Winter Dezember bis Februar) und Mindestvollständigkeit eines Winters | E8, H2 |
| Temperatur: Die Stationen liegen teils tiefer als die Messfelder (Elm 958 m für Braunwald und Flumserberg auf 1310 m); in der Methodenkritik offenlegen | E8 |
| Trend genau 0 bei Weissfluhjoch: dort liegt fast jeden Winter an allen 136 Tagen Schnee (viele gleiche Werte, Median der Steigungen 0). Kein Rechenfehler | K7 |
| 1. bis 15. April 2020 fehlt bei Bernina Diavolezza (wohl Messunterbruch im Frühling 2020); beim SLF nachfragen | K2 |
| G3 mit 7 Linien schwer lesbar, in G4 überlappen einzelne Beschriftungen; allenfalls G3 als kleine Einzelgrafiken pro Station | G3, G4 |
| Tal- und Berghöhe für Davos Klosters nachtragen; Temperaturstation für Davos Flüelastrasse und Weissfluhjoch festlegen (Spalte `temperatur_station` leer) | T1, E8 |
| Sensitivität: Die Varianten der Vollständigkeit (80 %, 95 %) ändern die Kernresultate nicht, weil ungültige Winter seit E5 mit den gezählten Schneetagen zählen; nur die Zahl gültiger Winter ändert. Der Startwinter verändert dagegen Trends (z. B. Braunwald signifikant ab 1972) und die erste Periode. Im Bericht einordnen | T5, FA-19 |
| K5 bei Startwinter 1972 und 1976: Gerade ergibt eine negative Grenzhöhe (fast alle Stationen schneesicher, flache Gerade); bei 1972 keine Spanne (alle schneesicher). Nur Hinweis, nicht korrigiert | T5, FA-12 |
| Saisonränder April und Weihnachten: Sen-Steigung bei fast allen Stationen genau 0, obwohl der Mann-Kendall-Test signifikant ist. Ursache: viele gleiche Werte (Anteil oft 0 oder 1), der Median der Steigungen ist dann 0. Kein Rechenfehler; Darstellung in G5 und im Bericht klären | K6, K7 |
