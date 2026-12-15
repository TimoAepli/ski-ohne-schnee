# Datenherkunft

Alle Dateien in `daten/roh/` sind unveränderte Originale.

**Seit 08.12.2026** wertet das Programm nur noch die SLF-Dateien aus
(Entscheid des Teams). Die MeteoSchweiz-Dateien unten bleiben als Original
liegen, gehören aber nicht mehr zu einer Station in `stationen.csv`.
Ausnahme seit 13.12.2026: die Lufttemperatur aus dem Messnetz SwissMetNet
(Abschnitt «Lufttemperatur» unten), zugeordnet über die Spalte
`temperatur_station` in `stationen.csv`.

**Lizenz:** Creative Commons CC BY 4.0
(Nutzungsbedingungen: https://opendatadocs.meteoswiss.ch/general/terms-of-use)

**Verlangte Quellenangabe:** «Quelle: MeteoSchweiz»
(in der Dokumentation englisch: "Source: MeteoSwiss")

**Dokumentation:**
https://opendatadocs.meteoswiss.ch/a-data-groundbased/a5-manual-precipitation-stations

Hinweis: Bei Arosa (ARO) führt das Dateninventar für die Schneehöhe ab dem
16.12.2015 das WSL-Institut für Schnee- und Lawinenforschung SLF als
Dateneigner. Ob für diesen Teil eine zusätzliche Quellenangabe nötig ist,
ist noch nicht geklärt.

## Tageswerte (Messnetz ogd-nime, manuelle Niederschlagsstationen)

| Datei | Adresse | Bezugsdatum |
|-------|---------|-------------|
| meteoschweiz/ogd-nime_elm_d_historical.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/elm/ogd-nime_elm_d_historical.csv | 11.11.2026 |
| meteoschweiz/ogd-nime_elm_d_recent.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/elm/ogd-nime_elm_d_recent.csv | 11.11.2026 |
| meteoschweiz/ogd-nime_wha_d_historical.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/wha/ogd-nime_wha_d_historical.csv | 11.11.2026 |
| meteoschweiz/ogd-nime_wha_d_recent.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/wha/ogd-nime_wha_d_recent.csv | 11.11.2026 |
| meteoschweiz/ogd-nime_aro_d_historical.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/aro/ogd-nime_aro_d_historical.csv | 11.11.2026 |
| meteoschweiz/ogd-nime_aro_d_recent.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/aro/ogd-nime_aro_d_recent.csv | 11.11.2026 |

Die Dateien von Wildhaus (WHA) werden nicht mehr ausgewertet (Station nicht
in `stationen.csv`), bleiben aber als Beleg für die Datenlücke 1981 bis 1997.

«historical» reicht vom Messbeginn bis zum 31. Dezember des Vorjahrs,
«recent» vom 1. Januar des laufenden Jahres bis zum Vortag des Bezugs.

## Lufttemperatur (Messnetz ogd-smn, SwissMetNet)

Für Entscheid E8 (Temperatur als zusätzliche Eingabe). Lizenz und
Quellenangabe wie oben (CC BY 4.0, «Quelle: MeteoSchweiz»).
Dokumentation:
https://opendatadocs.meteoswiss.ch/a-data-groundbased/a1-automatic-weather-stations

Verwendet wird nur die Spalte `tre200d0`: «Lufttemperatur 2 m über Boden;
Tagesmittel», Einheit °C (laut `meta/ogd-smn_meta_parameters.csv`). Die
Dateien enthalten weitere Grössen (41 Spalten), die nicht eingelesen werden.
Kodierung ASCII, sonst gleiches Format wie die Schneehöhen-Dateien.

| Datei | Adresse | Bezugsdatum |
|-------|---------|-------------|
| meteoschweiz/ogd-smn_elm_d_historical.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/elm/ogd-smn_elm_d_historical.csv | 13.12.2026 |
| meteoschweiz/ogd-smn_elm_d_recent.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/elm/ogd-smn_elm_d_recent.csv | 13.12.2026 |
| meteoschweiz/ogd-smn_aro_d_historical.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/aro/ogd-smn_aro_d_historical.csv | 13.12.2026 |
| meteoschweiz/ogd-smn_aro_d_recent.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/aro/ogd-smn_aro_d_recent.csv | 13.12.2026 |
| meteoschweiz/ogd-smn_dis_d_historical.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/dis/ogd-smn_dis_d_historical.csv | 13.12.2026 |
| meteoschweiz/ogd-smn_dis_d_recent.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/dis/ogd-smn_dis_d_recent.csv | 13.12.2026 |
| meteoschweiz/ogd-smn_sia_d_historical.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/sia/ogd-smn_sia_d_historical.csv | 13.12.2026 |
| meteoschweiz/ogd-smn_sia_d_recent.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/sia/ogd-smn_sia_d_recent.csv | 13.12.2026 |

Messbeginn `tre200d0` laut `meta/ogd-smn_meta_datainventory.csv`: Elm
01.02.1878, Arosa 01.01.1931, Disentis 01.01.1959, Segl-Maria 01.12.1863.
Die Stationen und Höhen stehen in `meta/ogd-smn_meta_stations.csv` (Elm
958 m, Disentis 1197 m, Segl-Maria 1804 m, Arosa 1878 m).

## Metadaten

| Datei | Adresse | Bezugsdatum |
|-------|---------|-------------|
| meteoschweiz/meta/ogd-nime_meta_stations.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/ogd-nime_meta_stations.csv | 11.11.2026 |
| meteoschweiz/meta/ogd-nime_meta_parameters.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/ogd-nime_meta_parameters.csv | 11.11.2026 |
| meteoschweiz/meta/ogd-nime_meta_datainventory.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-nime/ogd-nime_meta_datainventory.csv | 11.11.2026 |
| meteoschweiz/meta/ogd-smn_meta_stations.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/ogd-smn_meta_stations.csv | 11.11.2026 |
| meteoschweiz/meta/ogd-smn_meta_parameters.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/ogd-smn_meta_parameters.csv | 11.11.2026 |
| meteoschweiz/meta/ogd-smn_meta_datainventory.csv | https://data.geo.admin.ch/ch.meteoschweiz.ogd-smn/ogd-smn_meta_datainventory.csv | 11.11.2026 |

## Format der Dateien (gemäss Dokumentation)

- Trennzeichen Strichpunkt, Dezimalpunkt, Kodierung Windows-1252
- Zeitstempel `dd.mm.yyyy HH:MM` in UTC
- Fehlende Werte sind leere Felder
- Schneehöhe: Spalte `hto000d0` («Schneehöhe; Morgenmessung von 6 UTC»),
  Einheit cm

## SLF (WSL-Institut für Schnee- und Lawinenforschung)

Tägliche Schneehöhen von SLF-Messfeldern, eine Datei pro Station. Die
Dateien hat uns das Team am 29.11.2026 übergeben; sie sind unverändert
(nur das Präfix des Uploads im Dateinamen entfernt, Inhalt Byte für Byte
gleich).

**Offen:** Bezugsadresse, Bezugsdatum beim SLF, Lizenz und verlangte
Quellenangabe. Bis zur Klärung steht in den Grafiken «Quelle: SLF».

| Datei | Station | Erster Tag | Letzter Tag |
|-------|---------|------------|-------------|
| slf/3BR0_Braunwald_1953.csv | Braunwald | 30.10.1953 | 22.11.2026 |
| slf/3FB0_Flumserberg_1952.csv | Flumserberg | 01.11.1952 | 21.11.2026 |
| slf/5AR0_Arosa_1953.csv | Arosa | 01.10.1953 | 22.11.2026 |
| slf/5SE0_Sedrun_1967.csv | Sedrun | 29.10.1967 | 22.11.2026 |
| slf/7DI0_Bernina_Diavolezza_1945.csv | Bernina Diavolezza | 01.11.1945 | 22.11.2026 |
| slf/3EL0_Elm_1989.csv | Elm | 01.10.1989 | 06.12.2026 |
| slf/5DF0_Davos_Flueelastrasse_1945.csv | Davos Flüelastrasse | 01.11.1945 | 06.12.2026 |
| slf/5WJ0_Weissfluhjoch_1936.csv | Weissfluhjoch | 26.09.1936 | 06.12.2026 |
| slf/5PL0_Plaun_Laax_1999.csv | Plaun Laax | 01.10.1999 | 06.12.2026 |
| slf/7CO0_Corvatsch_1993.csv | Corvatsch | 01.10.1993 | 06.12.2026 |
| slf/7MT0_Motta_Naluns_1982.csv | Motta Naluns | 01.11.1982 | 06.12.2026 |

Die Datei von Elm hat uns das Team am 08.12.2026 übergeben (Originalname
`3EL0.csv`, nur umbenannt, Inhalt Byte für Byte gleich). Höhe 1690 m laut
Stationsliste unten. Die Dateien 5DF0, 5WJ0, 5PL0, 7CO0 und 7MT0 hat uns
das Team am 09.12.2026 übergeben (Originalname `<Kürzel>.csv`, nur
umbenannt, Inhalt Byte für Byte gleich).

Seit 15.12.2026 werden nur noch Stationen mit Reihen ab dem Winter 1970/71
ausgewertet (Entscheid des Teams). Die Dateien von Elm, Plaun Laax,
Corvatsch und Motta Naluns bleiben unverändert hier liegen, stehen aber
nicht mehr in `daten/manuell/stationen.csv` und werden nicht gelesen.

### Stationsliste (Höhen)

Die Höhen der SLF-Stationen in `daten/manuell/stationen.csv` stammen aus
dem Feld `elevation` der öffentlichen Stationsliste der SLF-Messfelder:
https://measurement-api.slf.ch/public/api/study-plot/stations
(abgerufen 30.11.2026). Seit 09.12.2026 liegt die Stationsliste als
`slf/meta/stations.csv` ab (vom Team heruntergeladen, unverändert; Spalten
network, station_code, label, active, lon, lat, elevation, station_type).

### Format (gemäss Spaltenbeschreibung «Measurands» des SLF)

| Spalte | Beschreibung | Einheit |
|--------|--------------|---------|
| station_code | Code used for measurement station | |
| measure_date | timestamp of measurement in UTC | |
| hyear | hydrological year [as string/symbol] | |
| HS | height of snowpack, total thickness of snowpack, instantaneous | cm |
| HN_1D | height of new snow during the last 24 hours | cm |
| HNW_1D | water equivalent of new snow during the last 24h hours | mm |

- Trennzeichen Komma, Dezimalpunkt; Zeitstempel `yyyy-mm-dd 06:00:00+00:00`
- Fehlende Werte sind leere Felder; Sommertage fehlen meist ganz
- `HNW_1D` fehlt in der Datei von Bernina Diavolezza
