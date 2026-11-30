# Tests für die Grafiken in R/grafiken.R (Grundgerüst G1 bis G6, FA-27).
# Geprüft wird, dass jede Funktion eine zeichenbare Grafik liefert und bei
# falscher Eingabe mit einer klaren Meldung abbricht. Ob die Grafik gut
# aussieht, prüfen wir von Auge.

# Zweck:   Künstliche Stationsliste mit drei Stationen, eine ohne Höhe.
# Eingabe: keine
# Ausgabe: Tabelle wie aus lies_stationen()
beispiel_stationen <- function() {
  tibble(station_id = c("TIEF", "HOCH", "MITTE"),
         station_name = c("Tiefdorf", "Hochalp", "Mittelberg"),
         hoehe_station_m = c(1000, 2100, NA),
         quelle = c("MeteoSchweiz", "SLF", "SLF"))
}

# Zweck:   Baut eine Grafik vollständig auf; Fehler in den Ebenen zeigen
#          sich erst dabei, nicht schon beim Aufruf der Funktion.
# Eingabe: grafik (ggplot)
# Ausgabe: TRUE, wenn das Aufbauen ohne Fehler klappt
laesst_sich_zeichnen <- function(grafik) {
  inherits(grafik, "ggplot") && !is.null(ggplot_build(grafik))
}

test_that("speichere_grafik schreibt PNG und PDF", {
  ordner <- tempfile("grafiken")
  grafik <- ggplot(tibble(x = 1:3, y = 1:3), aes(x, y)) + geom_point() +
    labs(title = "Prüfung – Umlaute äöü")
  pfade <- speichere_grafik(grafik, "test_grafik", ordner)
  expect_true(all(file.exists(pfade)))
  expect_equal(basename(pfade), c("test_grafik.png", "test_grafik.pdf"))
})

test_that("speichere_grafik lehnt falsche Eingaben ab", {
  ordner <- tempfile("grafiken")
  expect_error(speichere_grafik("keine Grafik", "x", ordner), "ggplot")
  expect_error(speichere_grafik(ggplot(), "../weg", ordner), "Dateiname")
})

test_that("mit_stationsangaben sortiert nach Höhe und meldet Unbekannte", {
  tabelle <- tibble(station_id = c("HOCH", "TIEF", "MITTE"))
  ergebnis <- mit_stationsangaben(tabelle, beispiel_stationen())
  expect_equal(levels(ergebnis$station),
               c("Mittelberg (MITTE, Höhe unbekannt)",
                 "Tiefdorf (TIEF, 1000 m ü. M.)",
                 "Hochalp (HOCH, 2100 m ü. M.)"))
  expect_error(mit_stationsangaben(tibble(station_id = "XYZ"),
                                   beispiel_stationen()), "XYZ")
  expect_error(mit_stationsangaben(tibble(station_id = character()),
                                   beispiel_stationen()), "Keine Daten")
})

test_that("ohne_hoehe_weglassen warnt und lässt Station ohne Höhe weg", {
  tabelle <- mit_stationsangaben(tibble(station_id = c("TIEF", "MITTE")),
                                 beispiel_stationen())
  expect_warning(ergebnis <- ohne_hoehe_weglassen(tabelle, "G9"), "MITTE")
  expect_equal(ergebnis$station_id, "TIEF")
})
