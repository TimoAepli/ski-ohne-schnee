# grafiken.R
# Grundgerüst der Grafiken. Bisher Kontrollgrafiken der Rohreihe;
# die Grafiken G1 bis G10 folgen später.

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
