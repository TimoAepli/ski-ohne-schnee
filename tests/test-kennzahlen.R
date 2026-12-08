# Tests TC-01 bis TC-10 aus Kapitel 8 der Anforderungsanalyse.
# Winter 1971 = Winter 1970/71. mache_winter() steht in helper-laden.R.

# Setzt die Schneehöhe an einzelnen Tagen
setze_tage <- function(tage, daten, hs_cm) {
  tage$hs_cm[tage$datum %in% as.Date(daten)] <- hs_cm
  tage
}

# Zehn Winter 1971 bis 1980 mit vorgegebenen Schneetagen, alle gültig
zehn_winter <- function(schneetage) {
  tibble(station_id = "TST", winter = 1971:1980, schneetage = schneetage,
         gueltig = TRUE)
}

test_that("TC-01: jeden Tag 30 cm ergibt 136 Schneetage", {
  ergebnis <- zaehle_schneetage(mache_winter(1971, 30), parameter)
  expect_equal(ergebnis$schneetage[ergebnis$winter == 1971], 136)
})

test_that("TC-02: jeden Tag 29 cm ergibt 0 Schneetage", {
  ergebnis <- zaehle_schneetage(mache_winter(1971, 29), parameter)
  expect_equal(ergebnis$schneetage[ergebnis$winter == 1971], 0)
})

test_that("TC-03: Schaltjahr 1971/72, jeden Tag 50 cm ergibt 137 Schneetage", {
  ergebnis <- zaehle_schneetage(mache_winter(1972, 50), parameter)
  expect_equal(ergebnis$schneetage[ergebnis$winter == 1972], 137)
})

test_that("TC-04: 100 cm nur am 30. November und 16. April ergibt 0", {
  tage <- setze_tage(mache_winter(1971, 0), c("1970-11-30", "1971-04-16"), 100)
  ergebnis <- zaehle_schneetage(tage, parameter)
  expect_equal(ergebnis$schneetage[ergebnis$winter == 1971], 0)
})

test_that("TC-05: 100 cm nur am 1. Dezember und 15. April ergibt 2", {
  tage <- setze_tage(mache_winter(1971, 0), c("1970-12-01", "1971-04-15"), 100)
  ergebnis <- zaehle_schneetage(tage, parameter)
  expect_equal(ergebnis$schneetage[ergebnis$winter == 1971], 2)
})

test_that("TC-06: wie TC-01 mit Saisonende 30. April ergibt 151", {
  parameter_30 <- parameter
  parameter_30$saison_ende_tag <- 30
  ergebnis <- zaehle_schneetage(mache_winter(1971, 30), parameter_30)
  expect_equal(ergebnis$schneetage[ergebnis$winter == 1971], 151)
})

test_that("TC-07: 10 Tage ohne Messwert: 92,6 %, gültig, Grenzen 126 und 136", {
  luecke <- seq(as.Date("1971-01-10"), by = "day", length.out = 10)
  tage <- setze_tage(mache_winter(1971, 30), luecke, NA)

  voll <- berechne_vollstaendigkeit(tage, parameter)
  voll <- voll[voll$winter == 1971, ]
  expect_equal(voll$tage_erwartet, 136)
  expect_equal(voll$tage_gemessen, 126)
  expect_equal(voll$vollstaendigkeit, 126 / 136)
  expect_true(voll$gueltig)

  schnee <- zaehle_schneetage(tage, parameter)
  schnee <- schnee[schnee$winter == 1971, ]
  expect_equal(schnee$schneetage, 126)
  expect_equal(schnee$schneetage_obergrenze, 136)
})

test_that("TC-08: 20 Tage ohne Messwert: 85,3 %, ungültig", {
  luecke <- seq(as.Date("1971-01-10"), by = "day", length.out = 20)
  tage <- setze_tage(mache_winter(1971, 30), luecke, NA)
  voll <- berechne_vollstaendigkeit(tage, parameter)
  voll <- voll[voll$winter == 1971, ]
  expect_equal(voll$vollstaendigkeit, 116 / 136)
  expect_false(voll$gueltig)
})

test_that("TC-09: 7 Winter mit 100 und 3 mit 99 Schneetagen: schneesicher", {
  expect_equal(ist_schneesicher(c(100, 99), parameter), c(TRUE, FALSE))
  ergebnis <- hundert_tage_regel(zehn_winter(c(rep(100, 7), rep(99, 3))),
                                 parameter)
  fenster <- ergebnis[ergebnis$winter == 1980, ]
  expect_equal(fenster$anteil_schneesicher, 0.7)
  expect_true(fenster$schneesicher)
})

test_that("TC-10: 6 Winter mit 100 und 4 mit 99 Schneetagen: nicht schneesicher", {
  ergebnis <- hundert_tage_regel(zehn_winter(c(rep(100, 6), rep(99, 4))),
                                 parameter)
  fenster <- ergebnis[ergebnis$winter == 1980, ]
  expect_equal(fenster$anteil_schneesicher, 0.6)
  expect_false(fenster$schneesicher)
})

test_that("K4 (E5): ungültiger Winter mit genug Schneetagen zählt", {
  # 6 gültige Winter mit 100, 1 ungültiger mit 100 gezählten, 3 mit 99
  werte <- zehn_winter(c(rep(100, 7), rep(99, 3)))
  werte$gueltig[7] <- FALSE
  fenster <- hundert_tage_regel(werte, parameter)
  expect_equal(fenster$winter_gueltig, 9)
  expect_equal(fenster$winter_schneesicher, 7)
  expect_true(fenster$schneesicher)
})

test_that("K4 (E5): ungültiger Winter unter 100 wird weggelassen", {
  # 7 der übrigen 9 Winter schneesicher: schneesicher
  werte <- zehn_winter(c(rep(100, 7), 50, 99, 99))
  werte$gueltig[8] <- FALSE
  expect_true(hundert_tage_regel(werte, parameter)$schneesicher)
  # nur 6 der übrigen 9: nicht schneesicher
  werte <- zehn_winter(c(rep(100, 6), 50, 99, 99, 99))
  werte$gueltig[7] <- FALSE
  fenster <- hundert_tage_regel(werte, parameter)
  expect_equal(fenster$anteil_schneesicher, 0.6)
  expect_false(fenster$schneesicher)
})

test_that("K4 (E5): ganz fehlende Winter zählen nicht als schneesicher", {
  # Winter 1973 bis 1975 fehlen, die übrigen 7 haben 120: schneesicher
  luecke <- zehn_winter(rep(120, 10))[-(3:5), ]
  fenster <- hundert_tage_regel(luecke, parameter)
  expect_equal(fenster$winter, 1980)
  expect_equal(fenster$winter_gueltig, 7)
  expect_true(fenster$schneesicher)
  # vier fehlende Winter: höchstens 6, nicht schneesicher
  fenster <- hundert_tage_regel(zehn_winter(rep(120, 10))[-(3:6), ], parameter)
  expect_false(fenster$schneesicher)
})

test_that("K1 bis K4: falsche Eingabe führt zu Fehlermeldung", {
  tage <- mache_winter(1971, 30)
  expect_error(zaehle_schneetage(select(tage, -hs_cm), parameter), "hs_cm")
  expect_error(zaehle_schneetage(mutate(tage, hs_cm = "30"), parameter),
               "Zahlen")
  expect_error(berechne_vollstaendigkeit(mutate(tage, datum = "1971-01-01"),
                                         parameter), "Datum")
  expect_error(ist_schneesicher("100", parameter), "Zahlen")
  expect_error(hundert_tage_regel(bind_rows(zehn_winter(rep(100, 10)),
                                            zehn_winter(rep(100, 10))),
                                  parameter), "mehrfach")
})

# --- FA-14 Höhenklassen ------------------------------------------------------

test_that("FA-14: Höhenklassen mit Grenzen 1500 und 2000 m", {
  klasse <- hoehenklasse(c(958, 1499, 1500, 1878, 2000, 2001, NA),
                         parameter$hoehenklassen_grenzen,
                         parameter$hoehenklassen_namen)
  expect_equal(as.character(klasse),
               c("unter 1500 m", "unter 1500 m", "1500 bis 2000 m",
                 "1500 bis 2000 m", "1500 bis 2000 m", "über 2000 m", NA))
  expect_equal(levels(klasse), parameter$hoehenklassen_namen)
})

test_that("FA-14: falsche Eingabe führt zu Fehlermeldung", {
  expect_error(hoehenklasse("958", c(1500, 2000), c("a", "b", "c")), "Zahl")
  expect_error(hoehenklasse(958, c(1500, 2000), c("a", "b")), "Höhenklassen")
  expect_error(hoehenklasse(958, c(2000, 1500), c("a", "b", "c")), "Höhenklassen")
})


# --- K5 Schneesicherheitsgrenze ----------------------------------------------

# Stationsliste für die K5-Tests
k5_stationen <- function() {
  tibble(station_id = c("TIEF", "MITTE", "HOCH", "OHNE"),
         hoehe_station_m = c(1000, 1500, 2000, NA))
}

test_that("TC-13: 1000 m mit 0,2 und 2000 m mit 1,0 ergibt Grenze 1625 m", {
  anteile <- tibble(station_id = c("TIEF", "HOCH"), periode = "P1",
                    anteil_schneesicher = c(0.2, 1.0))
  k5 <- schneesicherheitsgrenze(anteile, k5_stationen(), parameter)
  expect_equal(nrow(k5), 1)
  expect_equal(k5$steigung, 0.0008)
  expect_equal(k5$achsenabschnitt, -0.6)
  expect_equal(k5$grenze_m, 1625)
  expect_equal(k5$spanne_unten_m, 1000)
  expect_equal(k5$spanne_oben_m, 2000)
  expect_true(is.na(k5$hinweis))
})

test_that("K5: eine Zeile pro Periode, Spanne aus den Stationen", {
  anteile <- tibble(station_id = rep(c("TIEF", "MITTE", "HOCH"), 2),
                    periode = rep(c("früh", "spät"), each = 3),
                    anteil_schneesicher = c(0.5, 0.8, 1.0, 0.1, 0.4, 0.9))
  k5 <- schneesicherheitsgrenze(anteile, k5_stationen(), parameter)
  expect_equal(k5$periode, c("früh", "spät"))
  expect_equal(k5$spanne_unten_m, c(1000, 1500))
  expect_equal(k5$spanne_oben_m, c(1500, 2000))
  expect_equal(k5$n_stationen, c(3, 3))
})

test_that("K5: Randfälle geben Hinweise statt Abbruch", {
  alle <- tibble(station_id = c("TIEF", "HOCH"), periode = "P",
                 anteil_schneesicher = c(1, 1))
  k5 <- schneesicherheitsgrenze(alle, k5_stationen(), parameter)
  expect_true(is.na(k5$grenze_m))
  expect_true(is.na(k5$spanne_unten_m))
  expect_match(k5$hinweis, "alle Stationen schneesicher")
  expect_match(k5$hinweis, "waagrecht")

  eine <- tibble(station_id = "TIEF", periode = "P", anteil_schneesicher = 0.3)
  k5 <- schneesicherheitsgrenze(eine, k5_stationen(), parameter)
  expect_true(is.na(k5$steigung))
  expect_match(k5$hinweis, "keine Gerade")

  verkehrt <- tibble(station_id = c("TIEF", "MITTE", "HOCH"), periode = "P",
                     anteil_schneesicher = c(0.8, 0.2, 0.9))
  k5 <- schneesicherheitsgrenze(verkehrt, k5_stationen(), parameter)
  expect_match(k5$hinweis, "nicht eindeutig")
})

test_that("K5: Station ohne Höhe wird mit Warnung weggelassen", {
  anteile <- tibble(station_id = c("TIEF", "HOCH", "OHNE"), periode = "P",
                    anteil_schneesicher = c(0.2, 1.0, 0.5))
  expect_warning(k5 <- schneesicherheitsgrenze(anteile, k5_stationen(),
                                               parameter), "OHNE")
  expect_equal(k5$grenze_m, 1625)
})

test_that("K5: falsche Eingabe führt zu Fehlermeldung", {
  gut <- tibble(station_id = c("TIEF", "HOCH"), periode = "P",
                anteil_schneesicher = c(0.2, 1.0))
  expect_error(schneesicherheitsgrenze(gut[0, ], k5_stationen(), parameter),
               "leer")
  expect_error(schneesicherheitsgrenze(mutate(gut, station_id = "XYZ"),
                                       k5_stationen(), parameter),
               "Stationsliste")
  expect_error(schneesicherheitsgrenze(mutate(gut, anteil_schneesicher = 70),
                                       k5_stationen(), parameter),
               "zwischen 0 und 1")
  expect_error(schneesicherheitsgrenze(bind_rows(gut, gut), k5_stationen(),
                                       parameter), "mehrfach")
  expect_error(schneesicherheitsgrenze(select(gut, -periode), k5_stationen(),
                                       parameter), "periode")
})
