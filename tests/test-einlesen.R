# Tests für R/einlesen.R mit kleinen künstlichen Dateien

# Legt einen leeren Ordner für die Testdateien an
neuer_testordner <- function() {
  ordner <- tempfile("skitest")
  dir.create(ordner)
  ordner
}

test_that("TC-14: fehlende Spalte führt zu klarer Fehlermeldung", {
  ordner <- neuer_testordner()
  schreibe_testdatei(ordner, "TST", "historical", "TST;01.12.1970 00:00;0;0",
                     kopf = "station_abbr;reference_timestamp;rre150d0;hns000d0")
  schreibe_testdatei(ordner, "TST", "recent", "TST;01.01.1971 00:00;0;0;40")
  expect_error(lies_station_meteoschweiz("TST", ordner, parameter),
               "Spalte fehlt.*hto000d0")
})

test_that("TC-14: fehlende Datei führt zu klarer Fehlermeldung", {
  ordner <- neuer_testordner()
  expect_error(lies_station_meteoschweiz("XXX", ordner, parameter),
               "Datei nicht gefunden")
})

test_that("TC-14: unbekannte Quelle in der Stationsliste führt zu Fehler", {
  stationen <- tibble(station_id = "TST", quelle = "Unbekannt")
  expect_error(lies_alle_stationen(stationen, tempdir(), parameter),
               "keine Einlesefunktion")
})

test_that("leere Messwerte werden NA und nicht 0", {
  ordner <- neuer_testordner()
  schreibe_testdatei(ordner, "TST", "historical",
                     c("TST;01.12.1970 00:00;0;0;35",
                       "TST;02.12.1970 00:00;0;0;",
                       "TST;03.12.1970 00:00;0;0;0"))
  schreibe_testdatei(ordner, "TST", "recent", "TST;04.12.1970 00:00;0;0;12")
  tage <- lies_station_meteoschweiz("TST", ordner, parameter)
  expect_equal(tage$hs_cm, c(35, NA, 0, 12))
  expect_equal(names(tage), c("station_id", "datum", "hs_cm", "quelle"))
  expect_s3_class(tage$datum, "Date")
  expect_equal(tage$datum[1], as.Date("1970-12-01"))
})

test_that("Überschneidung von historical und recent ergibt keine doppelten Tage", {
  ordner <- neuer_testordner()
  schreibe_testdatei(ordner, "TST", "historical",
                     c("TST;30.12.1970 00:00;0;0;50",
                       "TST;31.12.1970 00:00;0;0;55"))
  schreibe_testdatei(ordner, "TST", "recent",
                     c("TST;31.12.1970 00:00;0;0;55",
                       "TST;01.01.1971 00:00;0;0;60"))
  tage <- suppressMessages(lies_station_meteoschweiz("TST", ordner, parameter))
  expect_equal(nrow(tage), 3)
  expect_false(any(duplicated(tage$datum)))
  expect_equal(tage$hs_cm, c(50, 55, 60))
})

test_that("doppelter Tag mit verschiedenen Werten wird gemeldet", {
  ordner <- neuer_testordner()
  schreibe_testdatei(ordner, "TST", "historical", "TST;31.12.1970 00:00;0;0;55")
  schreibe_testdatei(ordner, "TST", "recent", "TST;31.12.1970 00:00;0;0;70")
  expect_warning(
    tage <- suppressMessages(lies_station_meteoschweiz("TST", ordner, parameter)),
    "verschiedenen Werten")
  expect_equal(tage$hs_cm, 55)
})

test_that("ganz fehlende Kalendertage werden als NA ergänzt", {
  ordner <- neuer_testordner()
  schreibe_testdatei(ordner, "TST", "historical", "TST;01.12.1970 00:00;0;0;40")
  schreibe_testdatei(ordner, "TST", "recent", "TST;04.12.1970 00:00;0;0;44")
  tage <- suppressMessages(lies_station_meteoschweiz("TST", ordner, parameter))
  expect_equal(nrow(tage), 4)
  expect_equal(tage$hs_cm, c(40, NA, NA, 44))
})

test_that("Tage vor dem ersten Schneehöhen-Wert werden weggelassen", {
  ordner <- neuer_testordner()
  schreibe_testdatei(ordner, "TST", "historical",
                     c("TST;01.12.1970 00:00;0;0;",
                       "TST;02.12.1970 00:00;0;0;",
                       "TST;03.12.1970 00:00;0;0;20",
                       "TST;04.12.1970 00:00;0;0;"))
  schreibe_testdatei(ordner, "TST", "recent", "TST;05.12.1970 00:00;0;0;25")
  expect_message(
    tage <- lies_station_meteoschweiz("TST", ordner, parameter),
    "Messbeginn Schneehöhe 03.12.1970: 2 Tag")
  expect_equal(tage$datum[1], as.Date("1970-12-03"))
  # Lücke nach dem Messbeginn bleibt NA
  expect_equal(tage$hs_cm, c(20, NA, 25))
})

test_that("Station ganz ohne Schneehöhe führt zu Fehler", {
  ordner <- neuer_testordner()
  schreibe_testdatei(ordner, "TST", "historical", "TST;01.12.1970 00:00;0;0;")
  schreibe_testdatei(ordner, "TST", "recent", "TST;02.12.1970 00:00;0;0;")
  expect_error(lies_station_meteoschweiz("TST", ordner, parameter),
               "Keine Schneehöhe")
})

test_that("Text statt Zahl in der Schneehöhe führt zu Fehler", {
  ordner <- neuer_testordner()
  schreibe_testdatei(ordner, "TST", "historical", "TST;01.12.1970 00:00;0;0;abc")
  schreibe_testdatei(ordner, "TST", "recent", "TST;02.12.1970 00:00;0;0;1")
  expect_error(lies_station_meteoschweiz("TST", ordner, parameter),
               "keine Zahl")
})

# --- SLF ---------------------------------------------------------------------

# Schreibt eine kleine künstliche SLF-Datei im Format der Originale
schreibe_slf_testdatei <- function(ordner, station, zeilen,
                                   kopf = "station_code,measure_date,hyear,HS,HN_1D,HNW_1D") {
  pfad <- file.path(ordner, paste0(station, "_Test_1970.csv"))
  writeLines(c(kopf, zeilen), pfad)
  pfad
}

test_that("SLF-Datei: Tagesformat, Quelle SLF, leere Schneehöhe wird NA", {
  ordner <- neuer_testordner()
  schreibe_slf_testdatei(ordner, "9TS0", c(
    "9TS0,1970-12-01 06:00:00+00:00,1971,30.0,0.0,",
    "9TS0,1970-12-02 06:00:00+00:00,1971,,0.0,",
    "9TS0,1970-12-03 06:00:00+00:00,1971,0.0,0.0,"))
  tage <- lies_station_slf("9TS0", ordner, parameter)
  expect_equal(names(tage), c("station_id", "datum", "hs_cm", "quelle"))
  expect_equal(tage$datum, as.Date(c("1970-12-01", "1970-12-02", "1970-12-03")))
  expect_equal(tage$hs_cm, c(30, NA, 0))
  expect_true(all(tage$quelle == "SLF"))
})

test_that("SLF-Datei: Tage ohne Zeile (z. B. Sommer) werden NA", {
  ordner <- neuer_testordner()
  schreibe_slf_testdatei(ordner, "9TS0", c(
    "9TS0,1970-12-01 06:00:00+00:00,1971,30.0,0.0,",
    "9TS0,1970-12-04 06:00:00+00:00,1971,40.0,0.0,"))
  tage <- suppressMessages(lies_station_slf("9TS0", ordner, parameter))
  expect_equal(nrow(tage), 4)
  expect_equal(tage$hs_cm, c(30, NA, NA, 40))
})

test_that("TC-14 SLF: fehlende Spalte HS führt zu Fehlermeldung", {
  ordner <- neuer_testordner()
  schreibe_slf_testdatei(ordner, "9TS0",
                         "9TS0,1970-12-01 06:00:00+00:00,1971,0.0",
                         kopf = "station_code,measure_date,hyear,HN_1D")
  expect_error(lies_station_slf("9TS0", ordner, parameter), "Spalte fehlt.*HS")
})

test_that("TC-14 SLF: fehlende Datei, fremde Station, falsches Datum", {
  ordner <- neuer_testordner()
  expect_error(lies_station_slf("9XX0", ordner, parameter), "genau eine Datei")
  schreibe_slf_testdatei(ordner, "9TS0",
                         "9ZZ0,1970-12-01 06:00:00+00:00,1971,0.0,0.0,")
  expect_error(lies_station_slf("9TS0", ordner, parameter), "andere Station")
  schreibe_slf_testdatei(ordner, "9TS0",
                         "9TS0,01.12.1970 06:00,1971,0.0,0.0,")
  expect_error(lies_station_slf("9TS0", ordner, parameter), "Datum nicht lesbar")
})

# --- Temperatur (Entscheid E8) ---

# Zweck:   Schreibt eine kleine künstliche Temperaturdatei (Messnetz ogd-smn).
# Eingabe: ordner, station, teil, zeilen (ohne Kopfzeile), kopf
# Ausgabe: Pfad der geschriebenen Datei
schreibe_temperatur_testdatei <- function(ordner, station, teil, zeilen,
                                          kopf = "station_abbr;reference_timestamp;tre200d0;tre200dx") {
  pfad <- file.path(ordner, sprintf(parameter$ms_temperatur_dateimuster,
                                    tolower(station), teil))
  writeLines(c(kopf, zeilen), pfad)
  pfad
}

test_that("Temperatur: leere Werte werden NA, 0 °C bleibt 0", {
  ordner <- neuer_testordner()
  schreibe_temperatur_testdatei(ordner, "TST", "historical",
                                c("TST;01.12.1970 00:00;-3.5;1.0",
                                  "TST;02.12.1970 00:00;;1.0",
                                  "TST;03.12.1970 00:00;0;1.0"))
  schreibe_temperatur_testdatei(ordner, "TST", "recent",
                                c("TST;03.12.1970 00:00;0;1.0",
                                  "TST;05.12.1970 00:00;2.4;3.0"))
  temp <- suppressMessages(lies_temperatur_station("TST", ordner, parameter))
  expect_equal(names(temp),
               c("temperatur_station", "datum", "t_mittel_c", "quelle"))
  # 04.12. fehlt in der Datei und wird als NA ergänzt, 03.12. nur einmal
  expect_equal(temp$t_mittel_c, c(-3.5, NA, 0, NA, 2.4))
  expect_equal(temp$datum[1], as.Date("1970-12-01"))
})

test_that("TC-14: Temperatur ohne Spalte tre200d0 führt zu Fehler", {
  ordner <- neuer_testordner()
  schreibe_temperatur_testdatei(ordner, "TST", "historical",
                                "TST;01.12.1970 00:00;1.0",
                                kopf = "station_abbr;reference_timestamp;tre200dx")
  schreibe_temperatur_testdatei(ordner, "TST", "recent",
                                "TST;01.01.1971 00:00;1.0;2.0")
  expect_error(lies_temperatur_station("TST", ordner, parameter),
               "Spalte fehlt.*tre200d0")
})

test_that("TC-14: fehlende Temperaturdatei und Text statt Zahl führen zu Fehler", {
  ordner <- neuer_testordner()
  expect_error(lies_temperatur_station("XXX", ordner, parameter),
               "Datei nicht gefunden")
  schreibe_temperatur_testdatei(ordner, "TST", "historical",
                                "TST;01.12.1970 00:00;kalt;1.0")
  schreibe_temperatur_testdatei(ordner, "TST", "recent",
                                "TST;01.01.1971 00:00;1.0;2.0")
  expect_error(lies_temperatur_station("TST", ordner, parameter),
               "Temperatur ist keine Zahl")
})

test_that("Temperaturstation für mehrere Schneestationen wird einmal gelesen", {
  ordner_roh <- neuer_testordner()
  ordner <- file.path(ordner_roh, parameter$ordner_quelle[["MeteoSchweiz"]])
  dir.create(ordner)
  schreibe_temperatur_testdatei(ordner, "TST", "historical",
                                "TST;01.12.1970 00:00;-1.0;1.0")
  schreibe_temperatur_testdatei(ordner, "TST", "recent",
                                "TST;02.12.1970 00:00;-2.0;1.0")
  stationen <- tibble(station_id = c("1AA0", "2BB0", "3CC0"),
                      temperatur_station = c("TST", "TST", NA))
  temp <- suppressMessages(lies_alle_temperaturen(stationen, ordner_roh,
                                                  parameter))
  expect_equal(nrow(temp), 2)
  expect_equal(unique(temp$temperatur_station), "TST")
  expect_message(lies_alle_temperaturen(stationen, ordner_roh, parameter),
                 "Keine Temperaturstation für: 3CC0")
})

test_that("TC-14: Stationsliste ohne Spalte temperatur_station führt zu Fehler", {
  stationen <- tibble(station_id = "1AA0", quelle = "SLF")
  expect_error(lies_alle_temperaturen(stationen, tempdir(), parameter),
               "Spalte fehlt.*temperatur_station")
})
