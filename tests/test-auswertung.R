# Tests für die Pipeline-Funktionen: Teilfenster, Winterkennzahlen,
# Vergleichsperioden, Trends pro Gruppe und berechne_resultate()

# Zwölf Winter 1971 bis 1982 für zwei Stationen, jeden Tag dieselbe Schneehöhe
zwoelf_winter <- function() {
  tief <- bind_rows(lapply(1971:1982, mache_winter, hs_cm = 10)) |>
    mutate(station_id = "TIEF")
  hoch <- bind_rows(lapply(1971:1982, mache_winter, hs_cm = 80)) |>
    mutate(station_id = "HOCH")
  # mache_winter überlappt nicht (1.11. bis 31.5.); doppelte Tage gibt es nicht
  bind_rows(tief, hoch)
}

test_stationen <- function() {
  tibble(station_id = c("TIEF", "HOCH"), station_name = c("Tief", "Hoch"),
         hoehe_station_m = c(1000, 2000), quelle = "MeteoSchweiz")
}

test_that("Teilfenster Dezember 31 und April 1. bis 15. ergibt 15 Tage", {
  tage <- mache_winter(1971, 50)
  dez <- zaehle_teilfenster(tage, 12, 1, 31, parameter)
  apr <- zaehle_teilfenster(tage, 4, 1, 15, parameter)
  expect_equal(dez$winter, 1971)
  expect_equal(dez$schneetage, 31)
  expect_equal(apr$schneetage, 15)
  expect_error(zaehle_teilfenster(tage, 4, 15, 1, parameter), "Beginntag")
})

test_that("Winterkennzahlen: eine Zeile pro Station und Winter ab Startwinter", {
  winter <- winterkennzahlen(zwoelf_winter(), parameter)
  expect_equal(nrow(winter), 24)
  expect_equal(min(winter$winter), parameter$start_winter)
  hoch <- filter(winter, station_id == "HOCH", winter == 1972)
  expect_equal(hoch$schneetage, 137)
  expect_true(hoch$schneesicher)
  expect_equal(hoch$schneetage_dez, 31)
  expect_equal(hoch$schneetage_apr, 15)
  expect_false(any(filter(winter, station_id == "TIEF")$schneesicher))

  spaet <- parameter
  spaet$start_winter <- 2000
  expect_error(winterkennzahlen(zwoelf_winter(), spaet), "Startwinter")
})

test_that("Perioden: erste und letzte zehn Winter", {
  winter <- winterkennzahlen(zwoelf_winter(), parameter)
  perioden <- anteile_perioden(hundert_tage_regel(winter, parameter),
                               parameter)
  expect_equal(levels(perioden$periode), c("1971–1980", "1973–1982"))
  expect_equal(nrow(perioden), 4)
  expect_equal(perioden$anteil_schneesicher[perioden$station_id == "HOCH"],
               c(1, 1))
})

test_that("Trends pro Gruppe: Lücke ergibt Hinweis statt Abbruch", {
  reihe <- tibble(station_id = rep(c("A", "B"), each = 10),
                  winter = rep(1971:1980, 2),
                  wert = c(1:10, 1:10), gueltig = TRUE)
  reihe$gueltig[15] <- FALSE
  trends <- trends_pro_gruppe(reihe, "wert", "station_id", parameter)
  a <- filter(trends, station_id == "A")
  expect_equal(a$s, 45)
  expect_equal(a$sen_steigung, 1)
  expect_equal(a$achsenabschnitt, 1 - 1971)
  b <- filter(trends, station_id == "B")
  expect_true(is.na(b$sen_steigung))
  expect_match(b$hinweis, "kein Trend")
})

test_that("berechne_resultate und alle Grafiken laufen mit Testdaten", {
  resultate <- berechne_resultate(zwoelf_winter(), test_stationen(), parameter)
  expect_named(resultate, c("winter", "fenster", "perioden", "grenze",
                            "trends", "raender", "trends_rand"))
  expect_equal(nrow(resultate$grenze), 2)
  grafiken <- zeichne_uebersichten(resultate, test_stationen(), parameter)
  expect_named(grafiken, c("g2", "g3", "g4", "g5", "g6"))
  for (g in grafiken) expect_no_error(ggplot_build(g))
  expect_no_error(ggplot_build(zeichne_g1_station(resultate, test_stationen(),
                                                  "HOCH", parameter)))
  expect_error(zeichne_g1_station(resultate, test_stationen(), "XYZ",
                                  parameter), "Unbekannte Station")
})

test_that("Anzeigetabellen: deutsche Spalten, ja/nein und p < 0,001", {
  expect_equal(ja_nein(c(TRUE, FALSE, NA)), c("ja", "nein", "–"))
  resultate <- berechne_resultate(zwoelf_winter(), test_stationen(), parameter)
  k5 <- tabelle_grenze(resultate$grenze)
  expect_equal(names(k5)[c(1, 5)], c("Periode", "Grenzhöhe Gerade (m)"))
  t4 <- tabelle_perioden(resultate$perioden, test_stationen())
  expect_true(all(t4$`Regel erfüllt` %in% c("ja", "nein", "–")))
  expect_match(t4$`Anteil schneesicher`[!is.na(resultate$perioden$anteil_schneesicher)][1], " %$")
  trends <- tibble(station_id = c("HOCH", "TIEF"), n = c(30L, 30L),
                   sen_steigung_jahrzehnt = c(-5, NA),
                   p_wert = c(0.0001, NA), signifikant = c(TRUE, NA),
                   hinweis = c(NA, "kein Trend"))
  t3 <- tabelle_trends(trends, test_stationen())
  expect_equal(t3$`p-Wert`, c("< 0,001", "–"))
  expect_equal(t3$Signifikant, c("ja", "–"))
  expect_false("Fenster" %in% names(t3))
  rand <- tabelle_trends(mutate(trends, fenster = "Dezember"),
                         test_stationen())
  expect_true("Fenster" %in% names(rand))
})
