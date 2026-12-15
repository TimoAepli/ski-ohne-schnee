# run_all.R
# Startet die ganze Kette. Aufruf aus dem Projektordner: Rscript run_all.R
# Stationen laden, Tageswerte einlesen, prüfen, Übersicht und
# Kontrollgrafiken schreiben, dann Kennzahlen K1 bis K7 rechnen und die
# Tabellen T2 bis T4 sowie die Grafiken G1 bis G6 speichern. Zum Schluss
# die Lufttemperatur (E8) einlesen und prüfen.

if (!file.exists("R/parameter.R")) {
  stop("run_all.R muss aus dem Projektordner gestartet werden.", call. = FALSE)
}

source("R/parameter.R", encoding = "UTF-8")
source("R/einlesen.R", encoding = "UTF-8")
source("R/pruefen.R", encoding = "UTF-8")
source("R/kennzahlen.R", encoding = "UTF-8")
source("R/statistik.R", encoding = "UTF-8")
source("R/grafiken.R", encoding = "UTF-8")
source("R/auswertung.R", encoding = "UTF-8")

# Ausgabeordner anlegen (daten/roh/ wird nie beschrieben)
for (ordner in c("daten/aufbereitet", "ausgabe/tabellen", "ausgabe/grafiken")) {
  dir.create(ordner, recursive = TRUE, showWarnings = FALSE)
}

# 1. Stationsliste und Tageswerte einlesen
stationen <- lies_stationen("daten/manuell/stationen.csv")
tage <- lies_alle_stationen(stationen, "daten/roh", parameter)
write_csv(tage, "daten/aufbereitet/tageswerte.csv", na = "")
message("Tageswerte geschrieben: ", nrow(tage), " Zeilen")

# 2. Plausibilität prüfen; Auffälligkeiten werden gemeldet, nicht korrigiert
auffaellig <- pruefe_tageswerte(tage, parameter$pruef_obergrenze_cm,
                                parameter$pruef_sprung_cm)
write_csv(auffaellig, "ausgabe/tabellen/auffaelligkeiten.csv", na = "")
message("Auffälligkeiten: ", nrow(auffaellig))
if (nrow(auffaellig) > 0) {
  print(count(auffaellig, station_id, pruefung))
}

# 3. Übersicht: Tage mit und ohne Messwert pro Kalenderjahr
uebersicht <- datenuebersicht(tage, parameter$uebersicht_monate)
write_csv(uebersicht, "ausgabe/tabellen/datenuebersicht.csv", na = "")

# 4. Kontrollgrafik pro Station
for (i in seq_len(nrow(stationen))) {
  id <- stationen$station_id[i]
  titel <- paste("Schneehöhe", stationstitel(stationen$station_name[i], id,
                                             stationen$hoehe_station_m[i]))
  grafik <- zeichne_schneehoehenreihe(filter(tage, station_id == id), titel)
  ggsave(file.path("ausgabe/grafiken", paste0("schneehoehe_", id, ".png")),
         grafik, width = 25, height = 12, units = "cm", dpi = 300)
}

# 5. Kennzahlen und Trends (K1 bis K7), Funktionen aus R/auswertung.R
resultate <- berechne_resultate(tage, stationen, parameter)
write_csv(resultate$winter, "daten/aufbereitet/winterkennzahlen.csv", na = "")
write_csv(resultate$fenster, "ausgabe/tabellen/regel_fenster.csv", na = "")
write_csv(resultate$perioden, "ausgabe/tabellen/hundert_tage_regel.csv",
          na = "")
write_csv(resultate$grenze, "ausgabe/tabellen/schneesicherheitsgrenze.csv",
          na = "")
write_csv(resultate$trends, "ausgabe/tabellen/trends_schneetage.csv", na = "")
write_csv(resultate$trends_rand, "ausgabe/tabellen/trends_saisonraender.csv",
          na = "")
message("Winterkennzahlen: ", nrow(resultate$winter), " Winter, davon ",
        sum(resultate$winter$gueltig), " gültig")
ohne_trend <- filter(resultate$trends, is.na(sen_steigung))
if (nrow(ohne_trend) > 0) {
  message("Kein Trend (fehlende Winter in der Reihe): ",
          paste(ohne_trend$station_id, collapse = ", "))
}

# 6. Grafiken G1 (pro Station) und G2 bis G6, je als PNG und PDF
for (id in stationen$station_id) {
  speichere_grafik(zeichne_g1_station(resultate, stationen, id, parameter),
                   paste0("g1_schneetage_", id))
}
uebersichten <- zeichne_uebersichten(resultate, stationen, parameter)
for (name in names(uebersichten)) {
  speichere_grafik(uebersichten[[name]], name)
}

# 7. Sensitivität (T5): ganze Auswertung mit anderen Startwintern und
#    Mindestvollständigkeiten (Varianten in R/parameter.R)
sens <- sensitivitaet(tage, stationen, parameter)
write_csv(sens$stationen, "ausgabe/tabellen/sensitivitaet.csv", na = "")
write_csv(sens$grenze, "ausgabe/tabellen/sensitivitaet_grenze.csv", na = "")
message("Sensitivität: ", length(unique(sens$stationen$variante)),
        " Varianten gerechnet")

# 8. Lufttemperatur (Entscheid E8): Tagesmittel der MeteoSchweiz-Stationen
#    aus der Spalte temperatur_station einlesen, prüfen und Lücken zählen.
#    Auffälligkeiten werden gemeldet, nicht korrigiert.
temperatur <- lies_alle_temperaturen(stationen, "daten/roh", parameter)
write_csv(temperatur, "daten/aufbereitet/temperatur.csv", na = "")
message("Temperatur geschrieben: ", nrow(temperatur), " Zeilen")
auffaellig_temp <- pruefe_temperatur(temperatur, parameter$pruef_temp_min_c,
                                     parameter$pruef_temp_max_c,
                                     parameter$pruef_temp_sprung_c)
write_csv(auffaellig_temp, "ausgabe/tabellen/auffaelligkeiten_temperatur.csv",
          na = "")
message("Auffälligkeiten Temperatur: ", nrow(auffaellig_temp))
uebersicht_temp <- temperatur_uebersicht(temperatur,
                                         parameter$uebersicht_monate)
write_csv(uebersicht_temp, "ausgabe/tabellen/datenuebersicht_temperatur.csv",
          na = "")
message("Fertig.")
