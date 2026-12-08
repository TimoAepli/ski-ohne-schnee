# kennzahlen.R
# Kennzahlen K1 bis K4 gemäss Kapitel 4 der Anforderungsanalyse sowie K5,
# K6 und Höhenklassen (FA-14).
# K1 bis K4 hat Claude Code auf ausdrücklichen Wunsch des Teams geschrieben
# (KI-Protokoll, 30.11.2026); die Kommentarköpfe und Tests stammen aus der
# Vorbereitung des Teams. Funktionsnamen und Spalten sind die, auf die sich
# die Tests in tests/test-kennzahlen.R stützen; wer sie ändert, passt die
# Tests an.
#
# Alle Schwellen und Stichtage kommen aus `parameter` (R/parameter.R).
# Winter w = 1. Dezember des Vorjahrs bis Saisonende im Jahr w.

library(dplyr)
library(tidyr)
suppressPackageStartupMessages({
  library(lubridate)
  library(zoo)
})


# --- Hilfsfunktion Saisonfenster ---------------------------------------------
# Zweck:   Ordnet jedem Tag den Winter zu und sagt, ob er im Saisonfenster
#          liegt. Ein Tag ab dem Beginnmonat (Dezember) gehört zum Winter
#          des folgenden Jahres, sonst zum Winter des eigenen Jahres.
# Eingabe: datum     Vektor mit Kalendertagen (Date)
#          parameter Liste aus parameter.R (saison_beginn_*, saison_ende_*)
# Ausgabe: Tabelle mit winter (Jahr des Januars), fenster_beginn,
#          fenster_ende (Date) und im_fenster (TRUE/FALSE), eine Zeile pro Tag
saisonfenster <- function(datum, parameter) {
  if (!inherits(datum, "Date")) {
    stop("Spalte datum muss ein Datum (Date) sein.", call. = FALSE)
  }
  if (parameter$saison_beginn_monat <= parameter$saison_ende_monat) {
    stop("Saisonfenster in parameter.R muss über den Jahreswechsel gehen ",
         "(Beginnmonat nach Endmonat).", call. = FALSE)
  }
  winter <- year(datum) + (month(datum) >= parameter$saison_beginn_monat)
  beginn <- make_date(winter - 1, parameter$saison_beginn_monat,
                      parameter$saison_beginn_tag)
  ende <- make_date(winter, parameter$saison_ende_monat,
                    parameter$saison_ende_tag)
  tibble(winter = winter, fenster_beginn = beginn, fenster_ende = ende,
         im_fenster = datum >= beginn & datum <= ende)
}

# Zweck:   Prüft die Tageswerte und behält nur die Tage im Saisonfenster.
# Eingabe: tage      Tageswerte (station_id, datum, hs_cm, quelle)
#          parameter Liste aus parameter.R
# Ausgabe: Tageswerte im Saisonfenster mit zusätzlichen Spalten winter und
#          tage_erwartet (Länge des Fensters in Tagen)
tage_im_fenster <- function(tage, parameter) {
  pruefe_spalten(tage, c("station_id", "datum", "hs_cm"), "Tageswerte")
  if (!is.numeric(tage$hs_cm)) {
    stop("Spalte hs_cm muss Zahlen enthalten.", call. = FALSE)
  }
  fenster <- saisonfenster(tage$datum, parameter)
  bind_cols(tage, fenster) |>
    filter(im_fenster) |>
    # Fensterlänge: 136 Tage, im Schaltjahr 137 (+1, weil beide Ränder zählen)
    mutate(tage_erwartet = as.integer(fenster_ende - fenster_beginn) + 1L) |>
    select(-fenster_beginn, -fenster_ende, -im_fenster)
}


# --- K1 Schneetage pro Winter ------------------------------------------------
# Funktion: zaehle_schneetage(tage, parameter)
# Zweck:    Zählt pro Station und Winter die Tage im Saisonfenster mit
#           mindestens parameter$schwellenwert_cm Schneehöhe.
# Eingabe:  tage      Tageswerte (station_id, datum, hs_cm, quelle)
#           parameter Liste aus parameter.R (Schwellenwert, Saisonfenster)
# Ausgabe:  Tabelle, eine Zeile pro Station und Winter:
#           station_id, winter (Jahr des Januars),
#           schneetage            Untergrenze: fehlende Tage zählen nicht
#           schneetage_obergrenze Obergrenze: fehlende Tage zählen als Schneetag
zaehle_schneetage <- function(tage, parameter) {
  tage_im_fenster(tage, parameter) |>
    group_by(station_id, winter) |>
    summarise(
      # na.rm = TRUE: Tage ohne Messwert zählen nicht als Schneetag
      schneetage = sum(hs_cm >= parameter$schwellenwert_cm, na.rm = TRUE),
      # Fehlende Tage = erwartete Tage minus Tage mit Messwert. So zählen
      # auch Tage mit, die in der Tabelle ganz fehlen.
      schneetage_obergrenze = schneetage + first(tage_erwartet) -
        sum(!is.na(hs_cm)),
      .groups = "drop")
}


# --- K2 Vollständigkeit ------------------------------------------------------
# Funktion: berechne_vollstaendigkeit(tage, parameter)
# Zweck:    Berechnet pro Station und Winter den Anteil der Tage mit Messwert
#           an den erwarteten Tagen des Saisonfensters und kennzeichnet den
#           Winter als gültig oder ungültig.
# Eingabe:  tage      Tageswerte (station_id, datum, hs_cm, quelle)
#           parameter Liste aus parameter.R (Saisonfenster,
#                     min_vollstaendigkeit)
# Ausgabe:  Tabelle, eine Zeile pro Station und Winter:
#           station_id, winter, tage_erwartet (136, im Schaltjahr 137),
#           tage_gemessen, vollstaendigkeit (0 bis 1),
#           gueltig (TRUE, wenn vollstaendigkeit >= min_vollstaendigkeit)
berechne_vollstaendigkeit <- function(tage, parameter) {
  tage_im_fenster(tage, parameter) |>
    group_by(station_id, winter) |>
    summarise(tage_erwartet = first(tage_erwartet),
              tage_gemessen = sum(!is.na(hs_cm)),
              .groups = "drop") |>
    mutate(vollstaendigkeit = tage_gemessen / tage_erwartet,
           gueltig = vollstaendigkeit >= parameter$min_vollstaendigkeit)
}


# --- K3 Schneesicherer Winter ------------------------------------------------
# Funktion: ist_schneesicher(schneetage, parameter)
# Zweck:    Entscheidet, ob ein Winter schneesicher ist: mindestens
#           parameter$min_schneetage Schneetage.
# Eingabe:  schneetage Zahl oder Vektor mit Schneetagen
#           parameter  Liste aus parameter.R (min_schneetage)
# Ausgabe:  TRUE/FALSE, gleich lang wie die Eingabe (NA bleibt NA)
ist_schneesicher <- function(schneetage, parameter) {
  if (!is.numeric(schneetage)) {
    stop("Schneetage müssen Zahlen sein, erhalten: ", class(schneetage)[1],
         call. = FALSE)
  }
  schneetage >= parameter$min_schneetage
}


# --- K4 100-Tage-Regel im gleitenden Zehnjahresfenster -----------------------
# Funktion: hundert_tage_regel(winterwerte, parameter)
# Zweck:    Zählt für jedes Fenster aus parameter$regel_fenster
#           aufeinanderfolgenden Wintern die schneesicheren Winter. Die
#           Station gilt im Fenster als schneesicher, wenn mindestens
#           parameter$regel_winter (7) Winter schneesicher sind.
#           Ungültige Winter (Entscheid E5 des Teams, 08.12.2026): Ein Winter
#           mit fehlenden Tagen, der trotzdem mindestens min_schneetage
#           gezählte Schneetage hat, zählt als schneesicher. Liegt er darunter,
#           wird er weggelassen; dann müssen die übrigen Winter die 7 erreichen.
#           Ein ganz fehlender Winter zählt nie als schneesicher.
#           Massgebend ist die Untergrenze `schneetage`.
# Eingabe:  winterwerte Tabelle mit station_id, winter, schneetage, gueltig
#           parameter   Liste aus parameter.R (min_schneetage, regel_winter,
#                       regel_fenster)
# Ausgabe:  Tabelle, eine Zeile pro Station und Fenster:
#           station_id, winter (letzter Winter des Fensters),
#           winter_gueltig (Anzahl gültige Winter, nur zur Information),
#           winter_schneesicher (Anzahl schneesichere Winter),
#           anteil_schneesicher (winter_schneesicher / regel_fenster),
#           schneesicher (TRUE/FALSE)
hundert_tage_regel <- function(winterwerte, parameter) {
  pruefe_spalten(winterwerte, c("station_id", "winter", "schneetage",
                                "gueltig"), "Winterkennzahlen (K4)")
  doppelt <- count(winterwerte, station_id, winter) |> filter(n > 1)
  if (nrow(doppelt) > 0) {
    stop("Winter mehrfach vorhanden: ",
         paste(doppelt$station_id, doppelt$winter, collapse = ", "),
         call. = FALSE)
  }
  breite <- parameter$regel_fenster

  winterwerte |>
    # Fehlende Winter als Zeile ergänzen, damit jedes Fenster wirklich
    # aufeinanderfolgende Winter umfasst (schneetage bleibt dort NA)
    group_by(station_id) |>
    complete(winter = seq(min(winter), max(winter)),
             fill = list(gueltig = FALSE)) |>
    arrange(winter, .by_group = TRUE) |>
    mutate(
      # schneesicher, wenn die gezählten Schneetage reichen, auch bei einem
      # ungültigen Winter (E5); fehlender Winter (NA) zählt nicht
      sicher = !is.na(schneetage) & ist_schneesicher(schneetage, parameter),
      # rollsumr: Summe über die letzten `breite` Winter (inkl. dem aktuellen);
      # die ersten breite - 1 Winter haben noch kein volles Fenster (NA)
      winter_gueltig      = rollsumr(gueltig, breite, fill = NA),
      winter_schneesicher = rollsumr(sicher, breite, fill = NA)) |>
    ungroup() |>
    filter(!is.na(winter_schneesicher)) |>
    mutate(anteil_schneesicher = winter_schneesicher / breite,
           schneesicher = winter_schneesicher >= parameter$regel_winter) |>
    select(station_id, winter, winter_gueltig, winter_schneesicher,
           anteil_schneesicher, schneesicher)
}


# --- FA-14 Höhenklassen ------------------------------------------------------
# Nicht Teil von K1 bis K4; geschrieben mit KI-Unterstützung (KI-Protokoll).
#
# Zweck:   Teilt Stationen anhand ihrer Höhe in Höhenklassen ein.
#          Mit den Standardgrenzen 1500 und 2000 m: unter 1500 m,
#          1500 bis 2000 m (beide Grenzen eingeschlossen), über 2000 m.
# Eingabe: hoehe_m Zahl oder Vektor mit Stationshöhen in m ü. M.
#          grenzen aufsteigende Klassengrenzen (parameter$hoehenklassen_grenzen)
#          namen   Klassennamen, eines mehr als Grenzen
#                  (parameter$hoehenklassen_namen)
# Ausgabe: Faktor mit dem Klassennamen pro Höhe, Stufen in der Reihenfolge
#          von `namen`; fehlende Höhe ergibt NA
hoehenklasse <- function(hoehe_m, grenzen, namen) {
  if (!is.numeric(hoehe_m)) {
    stop("Stationshöhe muss eine Zahl sein, erhalten: ", class(hoehe_m)[1],
         call. = FALSE)
  }
  if (length(namen) != length(grenzen) + 1 || is.unsorted(grenzen)) {
    stop("Höhenklassen in parameter.R: Grenzen müssen aufsteigend sein und ",
         "es braucht genau einen Namen mehr als Grenzen.", call. = FALSE)
  }
  # findInterval zählt, wie viele Grenzen unter der Höhe liegen (0, 1, 2).
  # rightmost.closed = TRUE: genau 2000 m gehört noch zu "1500 bis 2000 m"
  nummer <- findInterval(hoehe_m, grenzen, rightmost.closed = TRUE) + 1
  factor(namen[nummer], levels = namen)
}


# --- K5 Schneesicherheitsgrenze (Teilfrage 2) -------------------------------
# Nicht Teil von K1 bis K4; geschrieben mit KI-Unterstützung (KI-Protokoll).
# Den Anteil schneesicherer Winter pro Station und Periode liefert K4; K5
# rechnet nur damit weiter.

# Zweck:   Rechnet für eine Periode die Gerade A = a + b·h, die Grenzhöhe h*
#          und die Spanne zwischen der höchsten nicht schneesicheren und der
#          tiefsten schneesicheren Station.
# Eingabe: hoehe         Stationshöhen in m ü. M. (ohne NA)
#          anteil        Anteil schneesicherer Winter pro Station (ohne NA)
#          grenze_anteil Anteil, ab dem eine Station schneesicher ist (0,7)
# Ausgabe: Tabelle mit einer Zeile: n_stationen, achsenabschnitt, steigung
#          (pro Meter), grenze_m, spanne_unten_m, spanne_oben_m, hinweis
grenze_einer_periode <- function(hoehe, anteil, grenze_anteil) {
  sicher <- anteil >= grenze_anteil
  # Hauptresultat: Spanne. Fehlt eine Seite, bleibt sie NA.
  spanne_unten <- if (any(!sicher)) max(hoehe[!sicher]) else NA_real_
  spanne_oben  <- if (any(sicher)) min(hoehe[sicher]) else NA_real_
  hinweise <- character(0)
  if (!any(sicher)) hinweise <- c(hinweise, "keine Station schneesicher")
  if (all(sicher))  hinweise <- c(hinweise, "alle Stationen schneesicher")
  if (!is.na(spanne_unten) && !is.na(spanne_oben) &&
      spanne_unten > spanne_oben) {
    hinweise <- c(hinweise, paste("Spanne nicht eindeutig: eine nicht",
                                  "schneesichere Station liegt höher als",
                                  "eine schneesichere"))
  }

  # Nur zur Illustration: Gerade durch die Punkte (lineare Regression)
  a <- NA_real_
  b <- NA_real_
  h <- NA_real_
  if (length(unique(hoehe)) < 2) {
    hinweise <- c(hinweise, "weniger als zwei Stationshöhen, keine Gerade")
  } else if (length(unique(anteil)) == 1) {
    a <- anteil[1]
    b <- 0
    hinweise <- c(hinweise, "Gerade waagrecht, keine Grenzhöhe")
  } else {
    koeffizienten <- coef(lm(anteil ~ hoehe))
    a <- unname(koeffizienten[1])
    b <- unname(koeffizienten[2])
    # h* = (0,7 - a) / b: Höhe, bei der die Gerade 0,7 erreicht
    h <- (grenze_anteil - a) / b
    if (b < 0) hinweise <- c(hinweise, "Anteil nimmt mit der Höhe ab")
    if (h < min(hoehe) || h > max(hoehe)) {
      hinweise <- c(hinweise, "Grenzhöhe ausserhalb der Stationshöhen")
    }
  }
  tibble(n_stationen = length(hoehe), achsenabschnitt = a, steigung = b,
         grenze_m = h, spanne_unten_m = spanne_unten,
         spanne_oben_m = spanne_oben,
         hinweis = if (length(hinweise) == 0) NA_character_ else
           paste(hinweise, collapse = "; "))
}

# Zweck:   K5 – Schneesicherheitsgrenze pro Periode. Hauptresultat ist die
#          Spanne, die Grenzhöhe aus der Geraden dient nur der Illustration.
# Eingabe: anteile   Tabelle mit station_id, periode, anteil_schneesicher
#                    (0 bis 1, eine Zeile pro Station und Periode)
#          stationen Stationsliste (station_id, hoehe_station_m)
#          parameter Liste aus parameter.R (regel_winter, regel_fenster)
# Ausgabe: Tabelle, eine Zeile pro Periode: periode, n_stationen,
#          achsenabschnitt, steigung (pro Meter), grenze_m, spanne_unten_m,
#          spanne_oben_m, hinweis. Stationen ohne Höhe oder ohne Anteil
#          werden mit Warnung weggelassen.
schneesicherheitsgrenze <- function(anteile, stationen, parameter) {
  pruefe_spalten(anteile, c("station_id", "periode", "anteil_schneesicher"),
                 "Anteile pro Periode (K5)")
  pruefe_spalten(stationen, c("station_id", "hoehe_station_m"),
                 "Stationsliste")
  if (nrow(anteile) == 0) {
    stop("Anteile pro Periode (K5) sind leer.", call. = FALSE)
  }
  unbekannt <- setdiff(unique(anteile$station_id), stationen$station_id)
  if (length(unbekannt) > 0) {
    stop("Station nicht in der Stationsliste: ",
         paste(unbekannt, collapse = ", "), call. = FALSE)
  }
  doppelt <- anteile |> count(station_id, periode) |> filter(n > 1)
  if (nrow(doppelt) > 0) {
    stop("Station mehrfach in derselben Periode: ",
         paste(doppelt$station_id, doppelt$periode, collapse = ", "),
         call. = FALSE)
  }
  ausserhalb <- filter(anteile, anteil_schneesicher < 0 |
                         anteil_schneesicher > 1)
  if (nrow(ausserhalb) > 0) {
    stop("Anteil schneesicherer Winter muss zwischen 0 und 1 liegen bei: ",
         paste(ausserhalb$station_id, collapse = ", "), call. = FALSE)
  }

  daten <- anteile |>
    left_join(select(stationen, station_id, hoehe_station_m),
              by = "station_id")
  ohne <- filter(daten, is.na(hoehe_station_m) | is.na(anteil_schneesicher))
  if (nrow(ohne) > 0) {
    warning("K5: ohne Höhe oder ohne Anteil weggelassen: ",
            paste(unique(ohne$station_id), collapse = ", "), call. = FALSE)
  }
  daten <- filter(daten, !is.na(hoehe_station_m), !is.na(anteil_schneesicher))
  if (nrow(daten) == 0) {
    stop("K5: keine Station mit Höhe und Anteil übrig.", call. = FALSE)
  }

  grenze_anteil <- parameter$regel_winter / parameter$regel_fenster
  daten |>
    group_by(periode) |>
    summarise(grenze_einer_periode(hoehe_station_m, anteil_schneesicher,
                                   grenze_anteil),
              .groups = "drop")
}


# --- K6 Saisonränder (Teilfrage 3) ------------------------------------------
# Nicht Teil von K1 bis K4; geschrieben mit KI-Unterstützung (KI-Protokoll).
#
# Zweck:   Rechnet die Schneetage der Teilfenster (Dezember, Weihnachten,
#          Vergleichsfenster) in Anteile der Fensterlänge um, weil die Fenster
#          ungleich lang sind (31, 18 und 15 Tage), und hängt die Höhenklasse
#          der Station an (FA-13).
# Eingabe: winterwerte Winterkennzahlen (station_id, winter, gueltig und die
#                      Spalten aus teilfenster_liste(), z. B. schneetage_dez)
#          stationen   Stationsliste (station_id, hoehe_station_m)
#          parameter   Liste aus parameter.R (rand_*, weihnacht_*,
#                      hoehenklassen_*)
# Ausgabe: Tabelle mit drei Zeilen pro Station und Winter: station_id,
#          winter, gueltig, hoehenklasse, fenster (Faktor in der Reihenfolge
#          von teilfenster_liste()), schneetage, fensterlaenge, anteil
saisonrand_anteile <- function(winterwerte, stationen, parameter) {
  liste <- teilfenster_liste(parameter)
  pruefe_spalten(winterwerte, c("station_id", "winter", "gueltig",
                                liste$spalte), "Winterkennzahlen (K6)")
  pruefe_spalten(stationen, c("station_id", "hoehe_station_m"),
                 "Stationsliste")
  unbekannt <- setdiff(unique(winterwerte$station_id), stationen$station_id)
  if (length(unbekannt) > 0) {
    stop("Station nicht in der Stationsliste: ",
         paste(unbekannt, collapse = ", "), call. = FALSE)
  }
  liste$fensterlaenge <- teilfenster_laenge(liste, parameter)

  ergebnis <- winterwerte |>
    select(station_id, winter, gueltig, all_of(liste$spalte)) |>
    pivot_longer(all_of(liste$spalte), names_to = "spalte",
                 values_to = "schneetage") |>
    left_join(select(liste, spalte, fenster, fensterlaenge), by = "spalte") |>
    mutate(fenster = factor(fenster, levels = liste$fenster),
           anteil = schneetage / fensterlaenge) |>
    select(-spalte)

  zu_viel <- filter(ergebnis, schneetage > fensterlaenge | schneetage < 0)
  if (nrow(zu_viel) > 0) {
    stop("Mehr Schneetage als Tage im Fenster (oder negativ) bei: ",
         paste(unique(paste(zu_viel$station_id, zu_viel$winter)),
               collapse = ", "), call. = FALSE)
  }
  hoehen <- select(stationen, station_id, hoehe_station_m)
  ergebnis |>
    left_join(hoehen, by = "station_id") |>
    mutate(hoehenklasse = hoehenklasse(hoehe_station_m,
                                       parameter$hoehenklassen_grenzen,
                                       parameter$hoehenklassen_namen)) |>
    select(station_id, winter, gueltig, hoehenklasse, fenster, schneetage,
           fensterlaenge, anteil)
}


# --- Winterkennzahlen für die Pipeline ---------------------------------------
# Geschrieben mit KI-Unterstützung (KI-Protokoll); verbindet K1 bis K3 und die
# Teilfenster zu einer Tabelle (Tabelle 3 der Anforderungsanalyse).

# Zweck:   Die drei Teilfenster aus FA-13 an einem Ort: Spaltenname in den
#          Winterkennzahlen, Anzeigename und Beginn/Ende aus parameter.
# Eingabe: parameter Liste aus parameter.R (rand_*, weihnacht_*)
# Ausgabe: Tabelle mit spalte, fenster, beginn_monat, beginn_tag,
#          ende_monat, ende_tag; eine Zeile pro Teilfenster
teilfenster_liste <- function(parameter) {
  p <- parameter
  tibble(
    spalte       = c("schneetage_dez", "schneetage_weihnacht",
                     "schneetage_apr"),
    fenster      = c("Dezember", p$weihnacht_name, p$rand_vergleich_name),
    beginn_monat = c(p$rand_dez_monat, p$weihnacht_beginn_monat,
                     p$rand_vergleich_monat),
    beginn_tag   = c(p$rand_dez_beginn_tag, p$weihnacht_beginn_tag,
                     p$rand_vergleich_beginn_tag),
    ende_monat   = c(p$rand_dez_monat, p$weihnacht_ende_monat,
                     p$rand_vergleich_monat),
    ende_tag     = c(p$rand_dez_ende_tag, p$weihnacht_ende_tag,
                     p$rand_vergleich_ende_tag))
}

# Zweck:   Beginn und Ende eines Teilfensters im Winter `winter` als Datum.
#          Monate ab dem Beginnmonat der Saison (Dezember) liegen im Vorjahr,
#          so geht ein Fenster wie 20.12. bis 6.1. über den Jahreswechsel.
# Eingabe: winter (Vektor), beginn_monat, beginn_tag, ende_monat, ende_tag,
#          parameter (saison_beginn_monat)
# Ausgabe: Liste mit beginn und ende (Date, gleich lang wie winter)
teilfenster_daten <- function(winter, beginn_monat, beginn_tag, ende_monat,
                              ende_tag, parameter) {
  jahr <- function(monat) winter - (monat >= parameter$saison_beginn_monat)
  list(beginn = make_date(jahr(beginn_monat), beginn_monat, beginn_tag),
       ende   = make_date(jahr(ende_monat), ende_monat, ende_tag))
}

# Zweck:   Länge der Teilfenster in Tagen (beide Ränder zählen). Gerechnet
#          in einem Winter ohne 29. Februar (2001); die Teilfenster aus
#          parameter enthalten keinen Februar.
# Eingabe: liste Ausgabe von teilfenster_liste(), parameter
# Ausgabe: ganze Zahlen, eine pro Zeile von liste
teilfenster_laenge <- function(liste, parameter) {
  d <- teilfenster_daten(2001, liste$beginn_monat, liste$beginn_tag,
                         liste$ende_monat, liste$ende_tag, parameter)
  as.integer(d$ende - d$beginn) + 1L
}

# Zweck:   Zählt pro Station und Winter die Schneetage in einem Teilfenster
#          (FA-13), z. B. 1. bis 31. Dezember, 20. Dezember bis 6. Januar
#          oder 1. bis 15. April. Wie bei K1 zählen fehlende Tage nicht.
# Eingabe: tage      Tageswerte (station_id, datum, hs_cm)
#          beginn_monat, beginn_tag, ende_monat, ende_tag  Teilfenster
#          parameter Liste aus parameter.R (schwellenwert_cm, Saisonfenster)
# Ausgabe: Tabelle station_id, winter, schneetage (eine Zeile pro Station und
#          Winter mit mindestens einem Tag im Teilfenster)
zaehle_teilfenster <- function(tage, beginn_monat, beginn_tag, ende_monat,
                               ende_tag, parameter) {
  pruefe_spalten(tage, c("station_id", "datum", "hs_cm"), "Teilfenster")
  probe <- teilfenster_daten(2001, beginn_monat, beginn_tag, ende_monat,
                             ende_tag, parameter)
  if (is.na(probe$beginn) || is.na(probe$ende)) {
    stop("Teilfenster: ungültiges Datum (", beginn_tag, ".", beginn_monat,
         ". bis ", ende_tag, ".", ende_monat, ".).", call. = FALSE)
  }
  if (probe$beginn > probe$ende) {
    stop("Teilfenster: Beginn nach Ende (", beginn_tag, ".", beginn_monat,
         ". bis ", ende_tag, ".", ende_monat, ".).", call. = FALSE)
  }
  winter <- saisonfenster(tage$datum, parameter)$winter
  fenster <- teilfenster_daten(winter, beginn_monat, beginn_tag, ende_monat,
                               ende_tag, parameter)
  tage |>
    mutate(winter = winter) |>
    filter(datum >= fenster$beginn, datum <= fenster$ende) |>
    group_by(station_id, winter) |>
    summarise(schneetage = sum(hs_cm >= parameter$schwellenwert_cm,
                               na.rm = TRUE), .groups = "drop")
}

# Zweck:   Winterkennzahlen aller Stationen ab dem Startwinter: K1, K2, K3
#          und die Teilfenster Dezember, Weihnachten und Vergleichsfenster
#          (K6-Eingabe).
# Eingabe: tage      Tageswerte aller Stationen
#          parameter Liste aus parameter.R
# Ausgabe: Tabelle, eine Zeile pro Station und Winter: station_id, winter,
#          schneetage, schneetage_obergrenze, tage_erwartet, tage_gemessen,
#          vollstaendigkeit, gueltig, schneesicher, schneetage_dez,
#          schneetage_weihnacht, schneetage_apr.
#          Ein Winter, dessen Saisonfenster nach dem letzten Messwert endet
#          (laufender Winter), wird weggelassen und gemeldet.
winterkennzahlen <- function(tage, parameter) {
  ergebnis <- zaehle_schneetage(tage, parameter) |>
    inner_join(berechne_vollstaendigkeit(tage, parameter),
               by = c("station_id", "winter")) |>
    mutate(schneesicher = ist_schneesicher(schneetage, parameter))
  liste <- teilfenster_liste(parameter)
  for (i in seq_len(nrow(liste))) {
    teil <- zaehle_teilfenster(tage, liste$beginn_monat[i],
                               liste$beginn_tag[i], liste$ende_monat[i],
                               liste$ende_tag[i], parameter)
    names(teil)[names(teil) == "schneetage"] <- liste$spalte[i]
    ergebnis <- left_join(ergebnis, teil, by = c("station_id", "winter"))
  }
  # Datenstand: letzter Tag mit Messwert über alle Stationen
  stand <- max(tage$datum[!is.na(tage$hs_cm)])
  saisonende <- make_date(ergebnis$winter, parameter$saison_ende_monat,
                          parameter$saison_ende_tag)
  laufend <- unique(ergebnis$winter[saisonende > stand])
  if (length(laufend) > 0) {
    message("Laufender Winter weggelassen (Saison endet nach dem Datenstand ",
            format(stand, "%d.%m.%Y"), "): ", paste(laufend, collapse = ", "))
  }
  ergebnis <- ergebnis |>
    filter(winter >= parameter$start_winter, saisonende <= stand) |>
    arrange(station_id, winter)
  if (nrow(ergebnis) == 0) {
    stop("Keine Winter ab dem Startwinter ", parameter$start_winter,
         " in den Tageswerten.", call. = FALSE)
  }
  ergebnis
}

# Zweck:   Wählt aus der K4-Fenstertabelle die zwei Vergleichsperioden
#          (FA-11, T4): die ersten zehn Winter ab dem Startwinter und die
#          letzten zehn Winter. Verschiebt sich mit parameter$start_winter.
# Eingabe: fenster   Ausgabe von hundert_tage_regel()
#          parameter Liste aus parameter.R (start_winter, regel_fenster)
# Ausgabe: Tabelle station_id, periode (Faktor, z. B. "1971–1980"),
#          anteil_schneesicher, schneesicher; Stationen ohne das jeweilige
#          Fenster fehlen in dieser Periode
anteile_perioden <- function(fenster, parameter) {
  pruefe_spalten(fenster, c("station_id", "winter", "anteil_schneesicher",
                            "schneesicher"), "Fenstertabelle K4")
  if (nrow(fenster) == 0) {
    stop("Fenstertabelle K4 ist leer: zu wenige Winter für ein Fenster.",
         call. = FALSE)
  }
  ende_erste <- parameter$start_winter + parameter$regel_fenster - 1
  ende_letzte <- max(fenster$winter)
  name <- function(ende) paste0(ende - parameter$regel_fenster + 1, "–", ende)
  namen <- unique(c(name(ende_erste), name(ende_letzte)))
  fenster |>
    filter(winter %in% c(ende_erste, ende_letzte)) |>
    mutate(periode = factor(name(winter), levels = namen)) |>
    select(station_id, periode, anteil_schneesicher, schneesicher) |>
    arrange(periode, station_id)
}
