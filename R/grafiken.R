# grafiken.R
# Grafiken. Kontrollgrafiken der Rohreihe und die Grafiken G1 bis G6 aus
# Kapitel 7 der Anforderungsanalyse. Die Funktionen rechnen keine
# Kennzahlen, sie zeichnen fertige Tabellen. G7 bis G10 folgen später.

library(dplyr)
library(ggplot2)

# Zweck:   Bezeichnung einer Station für Titel und Auswahllisten, z. B.
#          "Arosa (ARO, 1878 m ü. M.)". Fehlt die Höhe in stationen.csv,
#          steht "Höhe unbekannt" statt "NA".
# Eingabe: station_name, station_id, hoehe_m (je Wert oder Vektor)
# Ausgabe: Text, gleich lang wie die Eingabe
stationstitel <- function(station_name, station_id, hoehe_m) {
  hoehe <- ifelse(is.na(hoehe_m), "Höhe unbekannt",
                  paste0(hoehe_m, " m ü. M."))
  paste0(station_name, " (", station_id, ", ", hoehe, ")")
}

# Zweck:   Quellenangabe für die Grafik aus der Spalte quelle der Daten,
#          z. B. "Quelle: SLF". Mehrere Quellen werden aufgezählt.
# Eingabe: quelle (Text oder Vektor, z. B. tage$quelle)
# Ausgabe: ein Text
quellenangabe <- function(quelle) {
  paste0("Quelle: ", paste(sort(unique(quelle)), collapse = ", "))
}

# Zweck:   Zeichnet die ganze Schneehöhenreihe einer Station. Wo Messwerte
#          fehlen, ist die Linie unterbrochen und am unteren Rand steht ein
#          oranger Strich pro fehlendem Tag.
# Eingabe: tage_station (Tagesformat, eine Station, lückenlos), titel,
#          achsenabstand (Abstand der Jahresbeschriftung, z. B. "10 years";
#          für kurze Zeiträume in der Oberfläche kleiner)
# Ausgabe: ggplot-Objekt
zeichne_schneehoehenreihe <- function(tage_station, titel,
                                      achsenabstand = "10 years") {
  if (all(is.na(tage_station$hs_cm))) {
    stop("Keine Messwerte zum Zeichnen: ", titel, call. = FALSE)
  }
  # Erst ab dem ersten Messwert zeichnen
  erster_tag <- min(tage_station$datum[!is.na(tage_station$hs_cm)])
  reihe <- filter(tage_station, datum >= erster_tag)
  fehlend <- filter(reihe, is.na(hs_cm))

  ggplot(reihe, aes(x = datum, y = hs_cm)) +
    geom_line(colour = "#0072B2", linewidth = 0.3, na.rm = TRUE) +
    geom_rug(data = fehlend, aes(x = datum), inherit.aes = FALSE,
             sides = "b", colour = "#D55E00") +
    scale_x_date(date_breaks = achsenabstand, date_labels = "%Y") +
    labs(title = titel,
         subtitle = "Orange Striche unten: Tage ohne Messwert",
         x = "Jahr", y = "Schneehöhe (cm)",
         caption = quellenangabe(reihe$quelle)) +
    theme_minimal(base_size = 11)
}

# Zweck:   Zeichnet pro Jahr die Tage ohne Messwert als Balken.
# Eingabe: uebersicht (Ausgabe von datenuebersicht(), eine Station), titel,
#          quelle (Datenquelle der Station, z. B. "SLF")
# Ausgabe: ggplot-Objekt
zeichne_datenluecken <- function(uebersicht, titel, quelle) {
  ggplot(uebersicht, aes(x = jahr, y = tage_ohne_messwert)) +
    geom_col(fill = "#D55E00") +
    labs(title = titel, x = "Jahr",
         y = "Tage ohne Messwert (Dez. bis Apr.)",
         caption = quellenangabe(quelle)) +
    theme_minimal(base_size = 11)
}


# --- Gemeinsamer Stil und Export (FA-27) ------------------------------------

# Farben ohne Rot-Grün-Gegensatz: Palette nach Okabe und Ito, ergänzt um vier
# Farben aus der Palette «muted» von Paul Tol (12 Farben, eine pro Station)
grafikfarben <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00",
                  "#56B4E9", "#F0E442", "#000000", "#882255", "#44AA99",
                  "#999933", "#AA4499")

# Zweck:   Farbskala für eine Grafik mit einer Farbe pro Station oder Gruppe;
#          klare Fehlermeldung, wenn es mehr Gruppen als Farben gibt.
# Eingabe: werte (Spalte, nach der eingefärbt wird), name (Legendentitel)
# Ausgabe: ggplot-Farbskala
farbskala <- function(werte, name = NULL) {
  anzahl <- length(unique(werte))
  if (anzahl > length(grafikfarben)) {
    stop("Zu viele Stationen für eine Grafik: ", anzahl, " (höchstens ",
         length(grafikfarben), " Farben in grafikfarben).", call. = FALSE)
  }
  scale_colour_manual(values = grafikfarben, name = name)
}

# Zweck:   Einheitliches Aussehen der Grafiken G1 bis G6.
# Eingabe: keine
# Ausgabe: ggplot-Thema, wird mit + an eine Grafik gehängt
grafikstil <- function() {
  theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold"),
          legend.position = "bottom",
          panel.grid.minor = element_blank())
}

# Zweck:   Beschriftet Anteile als Prozent, z. B. 0.7 wird "70 %".
# Eingabe: x Zahlen zwischen 0 und 1
# Ausgabe: Text, gleich lang wie die Eingabe
prozent <- function(x) {
  paste0(round(x * 100), " %")
}

# Zweck:   Speichert eine Grafik als PNG und als PDF (FA-27).
# Eingabe: grafik (ggplot), name (Dateiname ohne Endung, nur Buchstaben,
#          Ziffern, _ und -), ordner (wird angelegt), breite_cm, hoehe_cm
# Ausgabe: die beiden Dateipfade (unsichtbar)
speichere_grafik <- function(grafik, name, ordner = "ausgabe/grafiken",
                             breite_cm = 25, hoehe_cm = 12) {
  if (!inherits(grafik, "ggplot")) {
    stop("speichere_grafik braucht eine ggplot-Grafik.", call. = FALSE)
  }
  if (!grepl("^[A-Za-z0-9_-]+$", name)) {
    stop("Ungültiger Dateiname: '", name,
         "' (erlaubt: Buchstaben, Ziffern, _ und -)", call. = FALSE)
  }
  dir.create(ordner, recursive = TRUE, showWarnings = FALSE)
  pfade <- file.path(ordner, paste0(name, c(".png", ".pdf")))
  ggsave(pfade[1], grafik, width = breite_cm, height = hoehe_cm,
         units = "cm", dpi = 300)
  # cairo_pdf schreibt auch Zeichen wie «–» korrekt ins PDF
  pdf_geraet <- if (capabilities("cairo")) cairo_pdf else "pdf"
  ggsave(pfade[2], grafik, width = breite_cm, height = hoehe_cm,
         units = "cm", device = pdf_geraet)
  invisible(pfade)
}

# Zweck:   Hängt Stationsname, Höhe, Quelle und die Beschriftung «Name
#          (Kürzel, Höhe)» an eine Tabelle mit station_id. Die Beschriftung
#          ist ein Faktor, nach Höhe aufsteigend sortiert (ohne Höhe zuerst).
# Eingabe: tabelle (mit station_id), stationen (aus lies_stationen)
# Ausgabe: tabelle mit den Spalten station_name, hoehe_station_m, quelle,
#          station; Fehler bei leerer Tabelle oder unbekannter Station
mit_stationsangaben <- function(tabelle, stationen) {
  pruefe_spalten(stationen, c("station_id", "station_name",
                              "hoehe_station_m", "quelle"), "Stationsliste")
  if (nrow(tabelle) == 0) {
    stop("Keine Daten zum Zeichnen.", call. = FALSE)
  }
  unbekannt <- setdiff(unique(tabelle$station_id), stationen$station_id)
  if (length(unbekannt) > 0) {
    stop("Station nicht in der Stationsliste: ",
         paste(unbekannt, collapse = ", "), call. = FALSE)
  }
  angaben <- stationen |>
    select(station_id, station_name, hoehe_station_m, quelle) |>
    mutate(station = stationstitel(station_name, station_id, hoehe_station_m))
  reihenfolge <- angaben$station[order(angaben$hoehe_station_m,
                                       na.last = FALSE)]
  tabelle |>
    select(-any_of(c("station_name", "hoehe_station_m", "quelle",
                     "station"))) |>
    left_join(angaben, by = "station_id") |>
    mutate(station = factor(station, levels = reihenfolge))
}

# Zweck:   Lässt Stationen ohne Höhe weg (Grafiken mit Höhe als Achse) und
#          meldet sie mit einer Warnung, statt sie still zu verlieren.
# Eingabe: tabelle (aus mit_stationsangaben), grafik (Name für die Meldung)
# Ausgabe: tabelle ohne Zeilen mit fehlender Höhe
ohne_hoehe_weglassen <- function(tabelle, grafik) {
  fehlt <- unique(tabelle$station_id[is.na(tabelle$hoehe_station_m)])
  if (length(fehlt) > 0) {
    warning(grafik, ": Station ohne Höhe weggelassen: ",
            paste(fehlt, collapse = ", "), call. = FALSE)
  }
  filter(tabelle, !is.na(hoehe_station_m))
}


# --- G1 und G2 ---------------------------------------------------------------

# Zweck:   Zahl mit Dezimalkomma für Beschriftungen, z. B. -3.25 -> "-3,3".
# Eingabe: x Zahl, stellen Nachkommastellen
# Ausgabe: Text
zahl_text <- function(x, stellen = 1) {
  formatC(x, format = "f", digits = stellen, decimal.mark = ",")
}

# Zweck:   G1 – Schneetage pro Winter einer Station, Linie bei der Mindestzahl
#          Schneetage und Sen-Trendgerade. Ungültige Winter erscheinen als
#          leere Kreise; sie gehen mit den gezählten Schneetagen in den Trend
#          ein (E5).
# Eingabe: winter_station Winterkennzahlen einer Station
#                         (station_id, winter, schneetage, gueltig)
#          trend     NULL oder eine Zeile aus trendtest(), gerechnet über
#                    alle Winter in zeitlicher Reihenfolge
#          titel, quelle (z. B. "SLF"), parameter (min_schneetage)
# Ausgabe: ggplot-Objekt
zeichne_schneetage_verlauf <- function(winter_station, trend, titel, quelle,
                                       parameter) {
  pruefe_spalten(winter_station, c("station_id", "winter", "schneetage",
                                   "gueltig"), "Winterkennzahlen (G1)")
  if (length(unique(winter_station$station_id)) != 1) {
    stop("G1 zeichnet genau eine Station.", call. = FALSE)
  }
  daten <- mutate(winter_station,
                  status = ifelse(gueltig %in% TRUE, "gültig", "ungültig"))
  gueltige <- filter(daten, status == "gültig", !is.na(schneetage))
  mit_wert <- filter(daten, !is.na(schneetage))

  grafik <- ggplot(daten, aes(x = winter, y = schneetage)) +
    geom_hline(yintercept = parameter$min_schneetage, linetype = "dashed",
               colour = grafikfarben[2]) +
    geom_line(data = gueltige, colour = "grey60") +
    geom_point(aes(shape = status), colour = grafikfarben[1], size = 2,
               na.rm = TRUE) +
    scale_shape_manual(values = c("gültig" = 16, "ungültig" = 1),
                       name = NULL, drop = FALSE)

  untertitel <- paste0("Gestrichelt: ", parameter$min_schneetage,
                       " Schneetage")
  if (!is.null(trend) && nrow(mit_wert) > 0) {
    steigung <- trend$sen_steigung
    a <- sen_achsenabschnitt(mit_wert$winter, mit_wert$schneetage, steigung)
    gerade <- tibble(winter = range(mit_wert$winter)) |>
      mutate(schneetage = a + steigung * winter)
    grafik <- grafik + geom_line(data = gerade, colour = "black",
                                 linewidth = 0.8)
    trend_text <- if (is.na(trend$p_wert)) {
      trend$hinweis
    } else {
      # sehr kleine p-Werte als "p < 0,001" statt "p = 0,000"
      p_text <- if (trend$p_wert < 0.001) "p < 0,001" else
        paste("p =", zahl_text(trend$p_wert, 3))
      paste0(zahl_text(trend$sen_steigung_jahrzehnt),
             " Schneetage pro Jahrzehnt, ", p_text)
    }
    untertitel <- paste0(untertitel, "; Sen-Trend: ", trend_text)
  }
  grafik +
    labs(title = titel, subtitle = untertitel, x = "Winter (Jahr des Januars)",
         y = "Schneetage", caption = quellenangabe(quelle)) +
    grafikstil()
}

# Zweck:   G2 – Heatmap Station × Winter, Farbe = Schneetage. Stationen nach
#          Höhe sortiert (oben die höchste), ungültige Winter grau.
# Eingabe: winterwerte Winterkennzahlen aller Stationen
#                      (station_id, winter, schneetage, gueltig)
#          stationen   Stationsliste (aus lies_stationen)
# Ausgabe: ggplot-Objekt
zeichne_schneetage_heatmap <- function(winterwerte, stationen) {
  pruefe_spalten(winterwerte, c("station_id", "winter", "schneetage",
                                "gueltig"), "Winterkennzahlen (G2)")
  daten <- mit_stationsangaben(winterwerte, stationen) |>
    mutate(farbe = ifelse(gueltig %in% TRUE, schneetage, NA))

  ggplot(daten, aes(x = winter, y = station, fill = farbe)) +
    geom_tile() +
    scale_fill_gradient(low = "#DEEBF7", high = "#08306B",
                        na.value = "grey80", name = "Schneetage") +
    labs(title = "Schneetage pro Winter und Station",
         subtitle = "Stationen nach Höhe sortiert; grau: ungültiger Winter",
         x = "Winter (Jahr des Januars)", y = NULL,
         caption = quellenangabe(daten$quelle)) +
    grafikstil() +
    theme(panel.grid = element_blank())
}


# --- G3 und G4 ---------------------------------------------------------------

# Zweck:   G3 – Anteil schneesicherer Winter im gleitenden Fenster pro
#          Station mit Linie bei der Regel (7 von 10 = 70 %). Fenster ohne
#          Wert (NA) unterbrechen die Linie.
# Eingabe: fenster   Ausgabe von hundert_tage_regel() (K4): station_id,
#                    winter (letzter Winter des Fensters), anteil_schneesicher
#          stationen Stationsliste, parameter (regel_winter, regel_fenster)
# Ausgabe: ggplot-Objekt
zeichne_regel_fenster <- function(fenster, stationen, parameter) {
  pruefe_spalten(fenster, c("station_id", "winter", "anteil_schneesicher"),
                 "Fenstertabelle K4 (G3)")
  daten <- mit_stationsangaben(fenster, stationen)
  grenze <- parameter$regel_winter / parameter$regel_fenster

  ggplot(daten, aes(x = winter, y = anteil_schneesicher, colour = station)) +
    geom_hline(yintercept = grenze, linetype = "dashed") +
    geom_line(na.rm = TRUE) +
    scale_y_continuous(labels = prozent, limits = c(0, 1)) +
    farbskala(daten$station) +
    labs(title = paste0("Anteil schneesicherer Winter im gleitenden Fenster ",
                        "aus ", parameter$regel_fenster, " Wintern"),
         subtitle = paste0("Gestrichelt: Regel ", parameter$regel_winter,
                           " von ", parameter$regel_fenster, " Wintern"),
         x = "Letzter Winter des Fensters", y = "Anteil schneesicherer Winter",
         caption = quellenangabe(daten$quelle)) +
    grafikstil() +
    guides(colour = guide_legend(ncol = 3))
}

# Zweck:   G4 – Anteil schneesicherer Winter gegen Stationshöhe, eine Farbe
#          pro Periode. Ist ein K5-Resultat übergeben, zeichnet die Grafik
#          dessen Gerade und die Grenzhöhe; gerechnet wird K5 nicht hier.
# Eingabe: anteile   station_id, periode (Text, z. B. "1971–1980"),
#                    anteil_schneesicher
#          stationen Stationsliste, parameter (regel_winter, regel_fenster)
#          k5        NULL oder Tabelle mit periode, achsenabschnitt, steigung
#                    (pro Meter), grenze_m
# Ausgabe: ggplot-Objekt; Stationen ohne Höhe werden mit Warnung weggelassen
zeichne_schneesicherheit_hoehe <- function(anteile, stationen, parameter,
                                           k5 = NULL) {
  pruefe_spalten(anteile, c("station_id", "periode", "anteil_schneesicher"),
                 "Anteile pro Periode (G4)")
  daten <- mit_stationsangaben(anteile, stationen) |>
    ohne_hoehe_weglassen("G4")
  grenze <- parameter$regel_winter / parameter$regel_fenster

  grafik <- ggplot(daten, aes(x = hoehe_station_m, y = anteil_schneesicher,
                              colour = periode)) +
    geom_hline(yintercept = grenze, linetype = "dashed") +
    geom_point(size = 2.5) +
    geom_text(aes(label = station_name), vjust = -1, size = 3,
              show.legend = FALSE)
  untertitel <- paste0("Gestrichelt: ", prozent(grenze))
  if (!is.null(k5)) {
    pruefe_spalten(k5, c("periode", "achsenabschnitt", "steigung",
                         "grenze_m"), "K5-Resultat (G4)")
    grafik <- grafik +
      geom_abline(data = k5, aes(intercept = achsenabschnitt,
                                 slope = steigung, colour = periode)) +
      geom_vline(data = k5, aes(xintercept = grenze_m, colour = periode),
                 linetype = "dotted")
    untertitel <- paste0(untertitel, "; Gerade und Grenzhöhe (gepunktet) ",
                         "nur zur Veranschaulichung (K5)")
  }
  grafik +
    scale_y_continuous(labels = prozent, limits = c(0, 1.08)) +
    farbskala(daten$periode, "Periode") +
    # Platz links und rechts, damit Stationsnamen nicht abgeschnitten werden
    scale_x_continuous(expand = expansion(mult = 0.12)) +
    labs(title = "Anteil schneesicherer Winter nach Stationshöhe",
         subtitle = untertitel, x = "Stationshöhe (m ü. M.)",
         y = "Anteil schneesicherer Winter",
         caption = quellenangabe(daten$quelle)) +
    grafikstil()
}


# --- G5 und G6 ---------------------------------------------------------------

# Zweck:   G5 – Teilfenster (Dezember, Weihnachten, Vergleichsfenster)
#          nebeneinander: Anteil Schneetage pro Winter, eine Zeile pro
#          Höhenklasse. Ungültige Winter mit den gezählten Schneetagen (E5),
#          wie im Trend. Mit Trendtabelle zusätzlich die Sen-Gerade pro Station.
# Eingabe: anteile   Ausgabe von saisonrand_anteile()
#          stationen Stationsliste
#          trends    NULL oder Tabelle mit station_id, fenster,
#                    achsenabschnitt, steigung (Anteil pro Winter)
# Ausgabe: ggplot-Objekt; Stationen ohne Höhe werden mit Warnung weggelassen
zeichne_saisonraender <- function(anteile, stationen, trends = NULL) {
  pruefe_spalten(anteile, c("station_id", "winter", "hoehenklasse",
                            "fenster", "anteil"), "Saisonrand-Anteile (G5)")
  daten <- mit_stationsangaben(anteile, stationen) |>
    ohne_hoehe_weglassen("G5") |>
    filter(!is.na(anteil))
  if (nrow(daten) == 0) {
    stop("G5: keine Winter mit Werten zum Zeichnen.", call. = FALSE)
  }

  grafik <- ggplot(daten, aes(x = winter, y = anteil, colour = station)) +
    geom_line(alpha = 0.5) +
    geom_point(size = 1)
  if (!is.null(trends)) {
    pruefe_spalten(trends, c("station_id", "fenster", "achsenabschnitt",
                             "steigung"), "Trends Saisonränder (G5)")
    zuordnung <- distinct(daten, station_id, station, hoehenklasse)
    linien <- trends |>
      mutate(fenster = factor(fenster, levels = levels(daten$fenster))) |>
      inner_join(zuordnung, by = "station_id")
    grafik <- grafik +
      geom_abline(data = linien, aes(intercept = achsenabschnitt,
                                     slope = steigung, colour = station),
                  linewidth = 0.8)
  }
  grafik +
    facet_grid(hoehenklasse ~ fenster) +
    scale_y_continuous(labels = prozent, limits = c(0, 1)) +
    farbskala(daten$station) +
    labs(title = "Saisonränder: Anteil Schneetage pro Winter",
         subtitle = "Anteil = Schneetage / Tage im Fenster",
         x = "Winter (Jahr des Januars)", y = "Anteil Schneetage",
         caption = quellenangabe(daten$quelle)) +
    grafikstil() +
    # Höhenklassen waagrecht, damit sie nicht abgeschnitten werden
    theme(strip.text.y = element_text(angle = 0)) +
    # Legende in drei Spalten, sonst ist sie bei vielen Stationen zu breit
    guides(colour = guide_legend(ncol = 3))
}

# Zweck:   G6 – Sen-Steigung pro Station gegen Stationshöhe; gefüllt =
#          signifikant, leer = nicht signifikant, Kreuz = kein Trend
#          berechenbar (Reihe ohne Veränderung, TC-12).
# Eingabe: trends    eine Zeile pro Station: station_id,
#                    sen_steigung_jahrzehnt, signifikant (aus trendtest())
#          stationen Stationsliste
# Ausgabe: ggplot-Objekt; Stationen ohne Höhe werden mit Warnung weggelassen
zeichne_trend_hoehe <- function(trends, stationen) {
  pruefe_spalten(trends, c("station_id", "sen_steigung_jahrzehnt",
                           "signifikant"), "Trendresultate (G6)")
  doppelt <- unique(trends$station_id[duplicated(trends$station_id)])
  if (length(doppelt) > 0) {
    stop("G6 braucht eine Zeile pro Station, doppelt: ",
         paste(doppelt, collapse = ", "), call. = FALSE)
  }
  stufen <- c("signifikant", "nicht signifikant", "kein Trend berechenbar")
  daten <- mit_stationsangaben(trends, stationen) |>
    ohne_hoehe_weglassen("G6") |>
    mutate(status = factor(case_when(is.na(signifikant) ~ stufen[3],
                                     signifikant ~ stufen[1],
                                     TRUE ~ stufen[2]), levels = stufen))

  ggplot(daten, aes(x = hoehe_station_m, y = sen_steigung_jahrzehnt)) +
    geom_hline(yintercept = 0, colour = "grey50") +
    geom_point(aes(shape = status), colour = grafikfarben[1], size = 3,
               stroke = 1) +
    geom_text(aes(label = station_name), vjust = -1.2, size = 3) +
    scale_shape_manual(values = setNames(c(16, 1, 4), stufen), name = NULL,
                       drop = FALSE) +
    # Platz an allen Rändern, damit Stationsnamen nicht abgeschnitten werden
    scale_x_continuous(expand = expansion(mult = 0.12)) +
    scale_y_continuous(expand = expansion(mult = 0.15)) +
    labs(title = "Trend der Schneetage nach Stationshöhe",
         subtitle = "Sen-Steigung; gefüllt: signifikant (Mann-Kendall)",
         x = "Stationshöhe (m ü. M.)",
         y = "Sen-Steigung (Schneetage pro Jahrzehnt)",
         caption = quellenangabe(daten$quelle)) +
    grafikstil()
}
