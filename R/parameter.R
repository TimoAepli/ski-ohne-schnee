# parameter.R
# Zweck:   Alle einstellbaren Werte der Auswertung an einem Ort.
#          Im übrigen Code stehen keine festen Zahlen, sondern z. B.
#          parameter$schwellenwert_cm.
# Eingabe: keine
# Ausgabe: benannte Liste `parameter`

parameter <- list(
  # Ab dieser Schneehöhe (cm) zählt ein Tag als Schneetag
  schwellenwert_cm = 30,

  # Saisonfenster: 1. Dezember bis 15. April
  saison_beginn_monat = 12,
  saison_beginn_tag   = 1,
  saison_ende_monat   = 4,
  saison_ende_tag     = 15,

  # Erster ausgewerteter Winter. Ein Winter trägt das Jahr seines Januars:
  # Winter 1970/71 = 1971
  start_winter = 1971,

  # Sensitivität (T5, FA-19): weitere Startwinter und Mindestvollständigkeiten,
  # je einzeln gegenüber der Hauptvariante verändert. Das Saisonende bleibt
  # bei 15. April (Entscheid des Teams vom 08.12.2026, keine Variante).
  sens_start_winter     = c(1972, 1976),
  sens_vollstaendigkeit = c(0.80, 0.95),

  # 100-Tage-Regel: mindestens 100 Schneetage in 7 von 10 Wintern
  min_schneetage  = 100,
  regel_winter    = 7,
  regel_fenster   = 10,

  # Ein Winter gilt als auswertbar, wenn mindestens dieser Anteil der Tage
  # im Saisonfenster einen Messwert hat
  min_vollstaendigkeit = 0.90,

  # Signifikanzniveau für die Trendtests
  signifikanzniveau = 0.05,

  # Höhenklassen: Grenzen in m ü. M. und zugehörige Bezeichnungen
  # (unter 1500 m, 1500 bis 2000 m, über 2000 m)
  hoehenklassen_grenzen = c(1500, 2000),
  hoehenklassen_namen   = c("unter 1500 m", "1500 bis 2000 m", "über 2000 m"),

  # Saisonränder K6 (Teilfrage 3): Dezember = 1. bis 31. Dezember
  rand_dez_monat      = 12,
  rand_dez_beginn_tag = 1,
  rand_dez_ende_tag   = 31,
  # Vergleichsfenster: 1. bis 15. April (Entscheid E11: April).
  # Die Winterkennzahlen führen es in der Spalte schneetage_apr.
  rand_vergleich_name       = "April",
  rand_vergleich_monat      = 4,
  rand_vergleich_beginn_tag = 1,
  rand_vergleich_ende_tag   = 15,
  # Weihnachtstage (Entscheid E6): Weihnachtsferien in der Ostschweiz und in
  # Graubünden, als festes Fenster 20. Dezember bis 6. Januar (18 Tage).
  # Spalte schneetage_weihnacht in den Winterkennzahlen.
  weihnacht_name         = "Weihnachten",
  weihnacht_beginn_monat = 12,
  weihnacht_beginn_tag   = 20,
  weihnacht_ende_monat   = 1,
  weihnacht_ende_tag     = 6,

  # --- Einlesen MeteoSchweiz ---
  # Spalte der täglichen Gesamtschneehöhe gemäss Parameterliste
  # (ogd-nime_meta_parameters.csv: "Schneehöhe; Morgenmessung von 6 UTC", cm)
  ms_spalte_schneehoehe = "hto000d0",
  # Dateiname pro Station: erstes %s = Kürzel klein, zweites %s = Teil
  ms_dateimuster = "ogd-nime_%s_d_%s.csv",
  ms_teile       = c("historical", "recent"),

  # --- Einlesen Temperatur (Entscheid E8, Messnetz SwissMetNet) ---
  # Spalte gemäss ogd-smn_meta_parameters.csv:
  # "Lufttemperatur 2 m über Boden; Tagesmittel", °C
  ms_spalte_temperatur = "tre200d0",
  # Dateiname pro Station: erstes %s = Kürzel klein, zweites %s = Teil
  ms_temperatur_dateimuster = "ogd-smn_%s_d_%s.csv",

  # --- Einlesen SLF ---
  # Unterordner von daten/roh/ pro Quelle (Feld quelle in stationen.csv)
  ordner_quelle = c(MeteoSchweiz = "meteoschweiz", SLF = "slf"),
  # Spalten gemäss Spaltenbeschreibung des SLF ("Measurands"):
  # HS = "height of snowpack, total thickness of snowpack", cm
  slf_spalte_station     = "station_code",
  slf_spalte_datum       = "measure_date",
  slf_spalte_schneehoehe = "HS",
  # Dateiname pro Station: Kürzel, Name und Jahr des Messbeginns,
  # z. B. 5AR0_Arosa_1953.csv; %s = Kürzel
  slf_dateimuster = "^%s_.*\\.csv$",

  # --- Plausibilitätsprüfung (unsere Startwerte, nicht aus der Literatur) ---
  # Werte über dieser Schneehöhe (cm) werden gemeldet
  pruef_obergrenze_cm = 500,
  # Änderungen von einem Tag zum nächsten über diesem Betrag (cm) werden gemeldet
  pruef_sprung_cm = 100,
  # Tagesmittel der Temperatur unter bzw. über diesen Grenzen (°C) und
  # Änderungen zum Vortag über diesem Betrag (°C) werden gemeldet
  pruef_temp_min_c    = -40,
  pruef_temp_max_c    = 35,
  pruef_temp_sprung_c = 15,

  # --- Datenübersicht ---
  # Monate, für die Tage mit und ohne Messwert gezählt werden
  # (1. Dezember bis 30. April)
  uebersicht_monate = c(12, 1, 2, 3, 4)
)
