# Tests für R/pruefen.R

# Kleine Reihe mit je einer Auffälligkeit
testreihe <- function(hs_cm, start = "1970-12-01") {
  tibble(station_id = "TST",
         datum = as.Date(start) + seq_along(hs_cm) - 1,
         hs_cm = hs_cm, quelle = "MeteoSchweiz")
}

test_that("unauffällige Reihe ergibt keine Meldung", {
  meldungen <- pruefe_tageswerte(testreihe(c(10, 20, NA, 25)), 500, 100)
  expect_equal(nrow(meldungen), 0)
})

test_that("negative Werte, zu hohe Werte und Sprünge werden gemeldet", {
  tage <- testreihe(c(10, -5, 10, 600, 600, 450))
  meldungen <- pruefe_tageswerte(tage, obergrenze_cm = 500, sprung_cm = 100)
  expect_equal(sum(meldungen$pruefung == "negativer Wert"), 1)
  expect_equal(sum(meldungen$pruefung == "über Obergrenze"), 2)
  # Sprünge: 10 -> 600 und 600 -> 450
  expect_equal(sum(meldungen$pruefung == "Tagessprung"), 2)
})

test_that("Sprung über eine Lücke hinweg wird nicht gemeldet", {
  meldungen <- pruefe_tageswerte(testreihe(c(10, NA, 300)), 500, 100)
  expect_equal(nrow(meldungen), 0)
})

test_that("doppelte Tage werden gemeldet", {
  tage <- bind_rows(testreihe(c(10, 20)), testreihe(20, start = "1970-12-02"))
  meldungen <- pruefe_tageswerte(tage, 500, 100)
  expect_equal(sum(meldungen$pruefung == "doppelter Tag"), 2)
})

test_that("Prüfung verändert die Tageswerte nicht", {
  tage <- testreihe(c(10, -5, 600))
  kopie <- tage
  pruefe_tageswerte(tage, 500, 100)
  expect_identical(tage, kopie)
})

test_that("Datenübersicht zählt Tage mit und ohne Messwert", {
  tage <- testreihe(c(10, NA, 30), start = "1970-12-30")  # 30.12. bis 1.1.
  uebersicht <- datenuebersicht(tage, parameter$uebersicht_monate)
  expect_equal(uebersicht$jahr, c(1970L, 1971L))
  expect_equal(uebersicht$tage_mit_messwert, c(1L, 1L))
  expect_equal(uebersicht$tage_ohne_messwert, c(1L, 0L))
})

# --- Temperatur (Entscheid E8) ---

# Kleine Temperaturreihe für eine Station
temperaturreihe <- function(t_mittel_c, start = "1970-12-01") {
  tibble(temperatur_station = "TST",
         datum = as.Date(start) + seq_along(t_mittel_c) - 1,
         t_mittel_c = t_mittel_c, quelle = "MeteoSchweiz")
}

test_that("Temperatur: unauffällige Reihe mit Lücke ergibt keine Meldung", {
  meldungen <- pruefe_temperatur(temperaturreihe(c(-5, -3, NA, 10)),
                                 -40, 35, 15)
  expect_equal(nrow(meldungen), 0)
})

test_that("Temperatur: Grenzen und Sprünge werden gemeldet, nicht korrigiert", {
  temp <- temperaturreihe(c(-45, -42, 0, 36, 20))
  meldungen <- pruefe_temperatur(temp, min_c = -40, max_c = 35, sprung_c = 15)
  expect_equal(sum(meldungen$pruefung == "unter Untergrenze"), 2)
  expect_equal(sum(meldungen$pruefung == "über Obergrenze"), 1)
  # Sprünge: -42 -> 0, 0 -> 36, 36 -> 20 (16 °C)
  expect_equal(sum(meldungen$pruefung == "Tagessprung"), 3)
  expect_equal(temp$t_mittel_c, c(-45, -42, 0, 36, 20))
})

test_that("Temperatur: Übersicht zählt Tage mit und ohne Messwert", {
  temp <- temperaturreihe(c(1, NA, NA, 4), start = "1970-12-30")
  uebersicht <- temperatur_uebersicht(temp, parameter$uebersicht_monate)
  expect_equal(uebersicht$jahr, c(1970L, 1971L))
  expect_equal(uebersicht$tage_mit_messwert, c(1L, 1L))
  expect_equal(uebersicht$tage_ohne_messwert, c(1L, 1L))
})
