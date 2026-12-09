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

# Zweck:   Künstliche Winterkennzahlen: 10 Winter pro Station, Schneetage
#          nehmen pro Winter um 2 ab, der dritte Winter ist ungültig.
# Eingabe: stationen (Kürzel)
# Ausgabe: Tabelle wie Tabelle 3 der Anforderungsanalyse
beispiel_winter <- function(stationen = c("TIEF", "HOCH")) {
  tidyr::expand_grid(station_id = stationen, winter = 1971:1980) |>
    mutate(schneetage = 120 - 2 * (winter - 1971),
           schneetage_dez = 20, schneetage_weihnacht = 9,
           schneetage_apr = 5,
           gueltig = winter != 1973)
}

test_that("sen_achsenabschnitt: Gerade 2·Winter − 3900 wird genau getroffen", {
  winter <- 1971:1980
  expect_equal(sen_achsenabschnitt(winter, 2 * winter - 3900, 2), -3900)
  expect_error(sen_achsenabschnitt(winter, 1:3, 2), "gleich lang")
  expect_error(sen_achsenabschnitt(winter, c(NA, 2:10), 2), "NA")
})

test_that("G1 zeichnet mit und ohne Trend, bricht bei falscher Eingabe ab", {
  daten <- beispiel_winter("TIEF")
  trend <- tibble(sen_steigung = -2, sen_steigung_jahrzehnt = -20,
                  p_wert = 0.001, hinweis = NA_character_)
  expect_true(laesst_sich_zeichnen(
    zeichne_schneetage_verlauf(daten, trend, "Test", "SLF", parameter)))
  expect_true(laesst_sich_zeichnen(
    zeichne_schneetage_verlauf(daten, NULL, "Test", "SLF", parameter)))
  ohne_trend <- mutate(trend, p_wert = NA, hinweis = "kein Trend berechenbar")
  grafik <- zeichne_schneetage_verlauf(daten, ohne_trend, "Test", "SLF",
                                       parameter)
  expect_match(grafik$labels$subtitle, "kein Trend berechenbar")
  expect_error(zeichne_schneetage_verlauf(select(daten, -gueltig), NULL,
                                          "Test", "SLF", parameter), "gueltig")
  expect_error(zeichne_schneetage_verlauf(beispiel_winter(), NULL, "Test",
                                          "SLF", parameter), "eine Station")
})

test_that("G2 zeichnet, ungültige Winter ohne Farbwert", {
  grafik <- zeichne_schneetage_heatmap(beispiel_winter(), beispiel_stationen())
  expect_true(laesst_sich_zeichnen(grafik))
  expect_true(all(is.na(grafik$data$farbe[grafik$data$winter == 1973])))
  expect_error(zeichne_schneetage_heatmap(select(beispiel_winter(), -winter),
                                          beispiel_stationen()), "winter")
})

test_that("G3 zeichnet Fensteranteile, auch mit Lücken", {
  fenster <- tibble(station_id = rep(c("TIEF", "HOCH"), each = 3),
                    winter = rep(1980:1982, 2),
                    anteil_schneesicher = c(0.5, NA, 0.4, 1, 1, 0.9))
  expect_true(laesst_sich_zeichnen(
    zeichne_regel_fenster(fenster, beispiel_stationen(), parameter)))
  expect_error(zeichne_regel_fenster(rename(fenster, anteil = anteil_schneesicher),
                                     beispiel_stationen(), parameter),
               "anteil_schneesicher")
})

test_that("G4 zeichnet mit und ohne K5, Station ohne Höhe mit Warnung", {
  anteile <- tibble(station_id = rep(c("TIEF", "HOCH", "MITTE"), 2),
                    periode = rep(c("1971–1980", "2016–2025"), each = 3),
                    anteil_schneesicher = c(0.6, 1, 0.8, 0.2, 1, 0.5))
  expect_warning(grafik <- zeichne_schneesicherheit_hoehe(
    anteile, beispiel_stationen(), parameter), "MITTE")
  expect_true(laesst_sich_zeichnen(grafik))
  k5 <- tibble(periode = c("1971–1980", "2016–2025"),
               achsenabschnitt = c(0.236, -0.6), steigung = c(0.00036, 0.0008),
               grenze_m = c(1289, 1625))
  expect_warning(grafik <- zeichne_schneesicherheit_hoehe(
    anteile, beispiel_stationen(), parameter, k5))
  expect_true(laesst_sich_zeichnen(grafik))
  expect_error(suppressWarnings(zeichne_schneesicherheit_hoehe(
    anteile, beispiel_stationen(), parameter, select(k5, -grenze_m))),
    "grenze_m")
})

test_that("saisonrand_anteile rechnet Anteile und Höhenklassen", {
  ergebnis <- saisonrand_anteile(beispiel_winter(), beispiel_stationen(),
                                 parameter)
  expect_equal(nrow(ergebnis), 3 * 2 * 10)
  dez <- filter(ergebnis, fenster == "Dezember")
  apr <- filter(ergebnis, fenster == parameter$rand_vergleich_name)
  expect_equal(unique(dez$anteil), 20 / 31)
  expect_equal(unique(apr$anteil), 5 / 15)
  weih <- filter(ergebnis, fenster == parameter$weihnacht_name)
  expect_equal(unique(weih$anteil), 9 / 18)
  expect_equal(as.character(unique(ergebnis$hoehenklasse[
    ergebnis$station_id == "HOCH"])), "über 2000 m")
  falsch <- mutate(beispiel_winter(), schneetage_apr = 16)
  expect_error(saisonrand_anteile(falsch, beispiel_stationen(), parameter),
               "Mehr Schneetage")
  expect_error(saisonrand_anteile(beispiel_winter("XYZ"),
                                  beispiel_stationen(), parameter), "XYZ")
})

test_that("G5 zeichnet mit und ohne Trends", {
  anteile <- saisonrand_anteile(beispiel_winter(), beispiel_stationen(),
                                parameter)
  expect_true(laesst_sich_zeichnen(
    zeichne_saisonraender(anteile, beispiel_stationen())))
  trends <- tibble(station_id = "TIEF", fenster = "Dezember",
                   achsenabschnitt = 0.65, steigung = 0)
  expect_true(laesst_sich_zeichnen(
    zeichne_saisonraender(anteile, beispiel_stationen(), trends)))
  leer <- mutate(anteile, anteil = NA_real_)
  expect_error(zeichne_saisonraender(leer, beispiel_stationen()),
               "keine Winter mit Werten")
})

test_that("G6 unterscheidet signifikant, nicht signifikant, nicht berechenbar", {
  trends <- tibble(station_id = c("TIEF", "HOCH", "MITTE"),
                   sen_steigung_jahrzehnt = c(-8, 0, -3),
                   signifikant = c(TRUE, NA, FALSE))
  expect_warning(grafik <- zeichne_trend_hoehe(trends, beispiel_stationen()),
                 "MITTE")
  expect_true(laesst_sich_zeichnen(grafik))
  expect_equal(as.character(grafik$data$status),
               c("signifikant", "kein Trend berechenbar"))
  doppelt <- bind_rows(trends, trends[1, ])
  expect_error(zeichne_trend_hoehe(doppelt, beispiel_stationen()), "doppelt")
})

test_that("Farbskala: höchstens so viele Gruppen wie Farben", {
  expect_s3_class(farbskala(letters[1:12]), "ScaleDiscrete")
  expect_error(farbskala(letters[1:13]), "Zu viele Stationen")
})
