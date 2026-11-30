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

# Farben ohne Rot-Grün-Gegensatz (Palette nach Okabe und Ito)
grafikfarben <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00",
                  "#56B4E9", "#F0E442", "#000000")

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
#          Schneetage und Sen-Trendgerade über die gültigen Winter. Ungültige
#          Winter erscheinen als leere Kreise.
# Eingabe: winter_station Winterkennzahlen einer Station
#                         (station_id, winter, schneetage, gueltig)
#          trend     NULL oder eine Zeile aus trendtest(), gerechnet über die
#                    gültigen Winter in zeitlicher Reihenfolge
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
  if (!is.null(trend) && nrow(gueltige) > 0) {
    steigung <- trend$sen_steigung
    a <- sen_achsenabschnitt(gueltige$winter, gueltige$schneetage, steigung)
    gerade <- tibble(winter = range(gueltige$winter)) |>
      mutate(schneetage = a + steigung * winter)
    grafik <- grafik + geom_line(data = gerade, colour = "black",
                                 linewidth = 0.8)
    trend_text <- if (is.na(trend$p_wert)) {
      trend$hinweis
    } else {
      paste0(zahl_text(trend$sen_steigung_jahrzehnt),
             " Schneetage pro Jahrzehnt, p = ", zahl_text(trend$p_wert, 3))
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
