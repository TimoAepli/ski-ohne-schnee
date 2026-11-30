# kennzahlen.R
# Kennzahlen K1 bis K4 gemäss Kapitel 4 der Anforderungsanalyse.
# Diese Funktionen schreiben wir (Timo, Matteo, Silvan) selbst.
# Unten stehen nur die Kommentarköpfe. Die Funktionsnamen und Spalten sind
# ein Vorschlag, auf den sich die Tests in tests/test-kennzahlen.R stützen;
# wer sie ändert, passt die Tests an.
#
# Alle Schwellen und Stichtage kommen aus `parameter` (R/parameter.R).
# Winter w = 1. Dezember des Vorjahrs bis Saisonende im Jahr w.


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


# --- K3 Schneesicherer Winter ------------------------------------------------
# Funktion: ist_schneesicher(schneetage, parameter)
# Zweck:    Entscheidet, ob ein Winter schneesicher ist: mindestens
#           parameter$min_schneetage Schneetage.
# Eingabe:  schneetage Zahl oder Vektor mit Schneetagen
#           parameter  Liste aus parameter.R (min_schneetage)
# Ausgabe:  TRUE/FALSE, gleich lang wie die Eingabe


# --- K4 100-Tage-Regel im gleitenden Zehnjahresfenster -----------------------
# Funktion: hundert_tage_regel(winterwerte, parameter)
# Zweck:    Zählt für jedes Fenster aus parameter$regel_fenster
#           aufeinanderfolgenden Wintern die schneesicheren Winter. Die
#           Station gilt im Fenster als schneesicher, wenn es mindestens
#           parameter$regel_winter sind.
#           Offen (Entscheid E5): Behandlung ungültiger Winter im Fenster.
# Eingabe:  winterwerte Tabelle mit station_id, winter, schneetage, gueltig
#           parameter   Liste aus parameter.R (min_schneetage, regel_winter,
#                       regel_fenster)
# Ausgabe:  Tabelle, eine Zeile pro Station und Fenster:
#           station_id, winter (letzter Winter des Fensters),
#           anteil_schneesicher (0 bis 1), schneesicher (TRUE/FALSE)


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
# Zweck:   Rechnet die Schneetage im Dezember und im Vergleichsfenster in
#          Anteile der Fensterlänge um, weil die Fenster ungleich lang sind
#          (31 und 15 Tage), und hängt die Höhenklasse der Station an.
# Eingabe: winterwerte Winterkennzahlen (station_id, winter, schneetage_dez,
#                      schneetage_apr, gueltig)
#          stationen   Stationsliste (station_id, hoehe_station_m)
#          parameter   Liste aus parameter.R (rand_*, hoehenklassen_*)
# Ausgabe: Tabelle mit zwei Zeilen pro Station und Winter: station_id,
#          winter, gueltig, hoehenklasse, fenster (Faktor: "Dezember" und
#          parameter$rand_vergleich_name), schneetage, fensterlaenge, anteil
saisonrand_anteile <- function(winterwerte, stationen, parameter) {
  pruefe_spalten(winterwerte, c("station_id", "winter", "schneetage_dez",
                                "schneetage_apr", "gueltig"),
                 "Winterkennzahlen (K6)")
  pruefe_spalten(stationen, c("station_id", "hoehe_station_m"),
                 "Stationsliste")
  unbekannt <- setdiff(unique(winterwerte$station_id), stationen$station_id)
  if (length(unbekannt) > 0) {
    stop("Station nicht in der Stationsliste: ",
         paste(unbekannt, collapse = ", "), call. = FALSE)
  }
  laenge_dez <- parameter$rand_dez_ende_tag - parameter$rand_dez_beginn_tag + 1
  laenge_vgl <- parameter$rand_vergleich_ende_tag -
    parameter$rand_vergleich_beginn_tag + 1
  namen <- c("Dezember", parameter$rand_vergleich_name)

  ergebnis <- winterwerte |>
    select(station_id, winter, gueltig, schneetage_dez, schneetage_apr) |>
    pivot_longer(c(schneetage_dez, schneetage_apr), names_to = "spalte",
                 values_to = "schneetage") |>
    mutate(fenster = factor(ifelse(spalte == "schneetage_dez", namen[1],
                                   namen[2]), levels = namen),
           fensterlaenge = ifelse(spalte == "schneetage_dez", laenge_dez,
                                  laenge_vgl),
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
