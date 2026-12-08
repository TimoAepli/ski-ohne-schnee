# auswertung.R
# Verbindet Kennzahlen, Statistik und Grafiken zu den Resultaten, die
# run_all.R speichert und app.R anzeigt. Hier wird nichts Neues gerechnet,
# nur die Funktionen aus kennzahlen.R und statistik.R der Reihe nach
# aufgerufen. Geschrieben mit KI-Unterstützung (KI-Protokoll).

# Zweck:   Rechnet alle Resultate aus den Tageswerten.
# Eingabe: tage      Tageswerte aller Stationen (Tagesformat)
#          stationen Stationsliste (aus lies_stationen)
#          parameter Liste aus parameter.R
# Ausgabe: Liste mit den Tabellen
#          winter       Winterkennzahlen (T2), eine Zeile pro Station und Winter
#          fenster      K4: gleitendes Zehnjahresfenster
#          perioden     erste und letzte zehn Winter pro Station (T4, Eingabe K5)
#          grenze       K5: Schneesicherheitsgrenze pro Periode
#          trends       K7: Trend der Schneetage pro Station (T3)
#          raender      K6: Anteile Dezember und Vergleichsfenster
#          trends_rand  K7: Trend der Anteile pro Station und Teilfenster
berechne_resultate <- function(tage, stationen, parameter) {
  winter <- winterkennzahlen(tage, parameter)
  fenster <- hundert_tage_regel(winter, parameter)
  perioden <- anteile_perioden(fenster, parameter)
  grenze <- schneesicherheitsgrenze(perioden, stationen, parameter)
  trends <- trends_pro_gruppe(winter, "schneetage", "station_id", parameter)
  raender <- saisonrand_anteile(winter, stationen, parameter)
  trends_rand <- trends_pro_gruppe(raender, "anteil",
                                   c("station_id", "fenster"), parameter)
  list(winter = winter, fenster = fenster, perioden = perioden,
       grenze = grenze, trends = trends, raender = raender,
       trends_rand = trends_rand)
}

# Zweck:   G1 für eine Station aus den Resultaten zeichnen; die Trendgerade
#          erscheint nur, wenn für die Station ein Trend berechnet wurde.
# Eingabe: resultate Ausgabe von berechne_resultate()
#          stationen Stationsliste, id (station_id), parameter
# Ausgabe: ggplot-Objekt
zeichne_g1_station <- function(resultate, stationen, id, parameter) {
  zeile <- stationen[stationen$station_id == id, ]
  if (nrow(zeile) != 1) {
    stop("Unbekannte Station: ", id, call. = FALSE)
  }
  trend <- filter(resultate$trends, station_id == id)
  if (nrow(trend) == 0 || is.na(trend$sen_steigung)) trend <- NULL
  zeichne_schneetage_verlauf(
    filter(resultate$winter, station_id == id), trend,
    paste("Schneetage pro Winter,", stationstitel(zeile$station_name, id,
                                                 zeile$hoehe_station_m)),
    zeile$quelle, parameter)
}

# Zweck:   Zeichnet G2 bis G6 aus den Resultaten. Trends ohne Steigung
#          (Reihe mit ungültigen Wintern) werden in G5 und G6 weggelassen.
# Eingabe: resultate Ausgabe von berechne_resultate()
#          stationen Stationsliste, parameter
# Ausgabe: benannte Liste mit ggplot-Objekten g2 bis g6
zeichne_uebersichten <- function(resultate, stationen, parameter) {
  trends_rand <- resultate$trends_rand |>
    filter(!is.na(sen_steigung)) |>
    mutate(steigung = sen_steigung)
  list(
    g2 = zeichne_schneetage_heatmap(resultate$winter, stationen),
    g3 = zeichne_regel_fenster(resultate$fenster, stationen, parameter),
    g4 = zeichne_schneesicherheit_hoehe(resultate$perioden, stationen,
                                        parameter, resultate$grenze),
    g5 = zeichne_saisonraender(resultate$raender, stationen, trends_rand),
    g6 = zeichne_trend_hoehe(filter(resultate$trends,
                                    !is.na(sen_steigung_jahrzehnt)),
                             stationen)
  )
}

# --- Tabellen zum Anzeigen (Shiny-App und Webseite) --------------------------
# Diese Funktionen rechnen nichts, sie wählen nur Spalten aus, geben ihnen
# lesbare Namen und schreiben TRUE/FALSE als «ja»/«nein».

# Zweck:   TRUE/FALSE/NA als Text «ja», «nein» oder «–».
# Eingabe: x logischer Vektor
# Ausgabe: Textvektor gleicher Länge
ja_nein <- function(x) {
  ifelse(is.na(x), "–", ifelse(x, "ja", "nein"))
}

# Zweck:   K5-Tabelle (Schneesicherheitsgrenze pro Periode) zum Anzeigen.
# Eingabe: grenze Ausgabe von schneesicherheitsgrenze()
# Ausgabe: Tabelle mit deutschen Spaltennamen
tabelle_grenze <- function(grenze) {
  grenze |>
    select(Periode = periode, Stationen = n_stationen,
           `Höchste nicht schneesichere (m)` = spanne_unten_m,
           `Tiefste schneesichere (m)` = spanne_oben_m,
           `Grenzhöhe Gerade (m)` = grenze_m, Hinweis = hinweis)
}

# Zweck:   T4-Tabelle (erste und letzte zehn Winter) zum Anzeigen.
# Eingabe: perioden Ausgabe von anteile_perioden(), stationen Stationsliste
# Ausgabe: Tabelle mit deutschen Spaltennamen, Anteil in Prozent als Text
tabelle_perioden <- function(perioden, stationen) {
  perioden |>
    left_join(select(stationen, station_id, station_name, hoehe_station_m),
              by = "station_id") |>
    mutate(anteil = ifelse(is.na(anteil_schneesicher), "–",
                           paste0(round(anteil_schneesicher * 100), " %")),
           schneesicher = ja_nein(schneesicher)) |>
    select(Periode = periode, Station = station_name, Kürzel = station_id,
           `Höhe (m)` = hoehe_station_m, `Anteil schneesicher` = anteil,
           `Regel erfüllt` = schneesicher)
}

# Zweck:   Trendtabelle (T3 oder Saisonränder) zum Anzeigen.
# Eingabe: trends Ausgabe von trends_pro_gruppe(), stationen Stationsliste
# Ausgabe: Tabelle mit deutschen Spaltennamen; Spalte Fenster nur, wenn
#          die Trends pro Teilfenster gerechnet wurden
tabelle_trends <- function(trends, stationen) {
  trends |>
    left_join(select(stationen, station_id, station_name), by = "station_id") |>
    mutate(signifikant = ja_nein(signifikant),
           p_wert = ifelse(is.na(p_wert), "–",
                           ifelse(p_wert < 0.001, "< 0,001",
                                  format(round(p_wert, 3),
                                         decimal.mark = ",")))) |>
    select(Station = station_name, Kürzel = station_id, any_of("fenster"),
           Winter = n, `Sen-Steigung pro Jahrzehnt` = sen_steigung_jahrzehnt,
           `p-Wert` = p_wert, Signifikant = signifikant, Hinweis = hinweis) |>
    rename(any_of(c(Fenster = "fenster")))
}


# --- Sensitivität (T5, FA-19) ------------------------------------------------
# Wiederholt die ganze Auswertung mit veränderten Parametern. Es kommt keine
# neue Rechenregel dazu; nur berechne_resultate() läuft mehrmals.

# Zweck:   Liste der Varianten: die Hauptvariante und je eine Variante pro
#          Wert aus parameter$sens_start_winter und sens_vollstaendigkeit.
# Eingabe: parameter Liste aus parameter.R
# Ausgabe: Tabelle variante (Text), start_winter, min_vollstaendigkeit,
#          hauptvariante (TRUE/FALSE); eine Zeile pro Variante
sensitivitaets_varianten <- function(parameter) {
  prozent_text <- function(x) paste0(round(x * 100), " %")
  haupt <- tibble(variante = "Hauptvariante",
                  start_winter = parameter$start_winter,
                  min_vollstaendigkeit = parameter$min_vollstaendigkeit,
                  hauptvariante = TRUE)
  start <- tibble(variante = paste("Startwinter", parameter$sens_start_winter),
                  start_winter = parameter$sens_start_winter,
                  min_vollstaendigkeit = parameter$min_vollstaendigkeit,
                  hauptvariante = FALSE)
  voll <- tibble(variante = paste("Vollständigkeit",
                                  prozent_text(parameter$sens_vollstaendigkeit)),
                 start_winter = parameter$start_winter,
                 min_vollstaendigkeit = parameter$sens_vollstaendigkeit,
                 hauptvariante = FALSE)
  bind_rows(haupt, start, voll)
}

# Zweck:   Kernresultate eines Laufs pro Station: mittlere Schneetage, Trend
#          und 100-Tage-Regel in der ersten und letzten Periode (T4).
# Eingabe: resultate Ausgabe von berechne_resultate()
# Ausgabe: Tabelle station_id, winter_anzahl, winter_gueltig,
#          mittel_schneetage, sen_steigung_jahrzehnt, p_wert, signifikant,
#          regel_erste, regel_letzte (TRUE/FALSE/NA)
kernresultate <- function(resultate) {
  perioden <- resultate$perioden
  namen <- levels(perioden$periode)
  regel <- function(nr) {
    perioden |>
      filter(periode == namen[nr]) |>
      select(station_id, schneesicher)
  }
  resultate$winter |>
    group_by(station_id) |>
    summarise(winter_anzahl = n(), winter_gueltig = sum(gueltig),
              mittel_schneetage = mean(schneetage), .groups = "drop") |>
    left_join(select(resultate$trends, station_id, sen_steigung_jahrzehnt,
                     p_wert, signifikant), by = "station_id") |>
    left_join(rename(regel(1), regel_erste = schneesicher),
              by = "station_id") |>
    left_join(rename(regel(length(namen)), regel_letzte = schneesicher),
              by = "station_id") |>
    mutate(periode_erste = namen[1], periode_letzte = namen[length(namen)])
}

# Zweck:   Rechnet alle Varianten aus sensitivitaets_varianten() und stellt
#          die Kernresultate und die Schneesicherheitsgrenze (K5) zusammen.
# Eingabe: tage, stationen, parameter (wie berechne_resultate)
# Ausgabe: Liste mit
#          stationen  Kernresultate pro Variante und Station (T5)
#          grenze     K5 pro Variante und Periode
sensitivitaet <- function(tage, stationen, parameter) {
  varianten <- sensitivitaets_varianten(parameter)
  kern <- list()
  grenze <- list()
  for (i in seq_len(nrow(varianten))) {
    p <- parameter
    p$start_winter <- varianten$start_winter[i]
    p$min_vollstaendigkeit <- varianten$min_vollstaendigkeit[i]
    resultate <- berechne_resultate(tage, stationen, p)
    kopf <- varianten[i, ]
    kern[[i]] <- bind_cols(kopf, kernresultate(resultate))
    grenze[[i]] <- bind_cols(kopf, mutate(resultate$grenze,
                                          periode = as.character(periode)))
  }
  list(stationen = bind_rows(kern), grenze = bind_rows(grenze))
}

# Zweck:   T5 zum Anzeigen: eine Zeile pro Station und Variante, deutsche
#          Spaltennamen, ja/nein.
# Eingabe: sens Ausgabe von sensitivitaet(), stationen Stationsliste
# Ausgabe: Tabelle
tabelle_sensitivitaet <- function(sens, stationen) {
  sens$stationen |>
    left_join(select(stationen, station_id, station_name), by = "station_id") |>
    mutate(regel_erste = paste0(ja_nein(regel_erste), " (", periode_erste, ")"),
           regel_letzte = paste0(ja_nein(regel_letzte), " (", periode_letzte,
                                 ")"),
           signifikant = ja_nein(signifikant)) |>
    arrange(station_name, desc(hauptvariante)) |>
    select(Station = station_name, Variante = variante,
           `Gültige Winter` = winter_gueltig,
           `Mittlere Schneetage` = mittel_schneetage,
           `Trend pro Jahrzehnt` = sen_steigung_jahrzehnt,
           Signifikant = signifikant,
           `Regel erste zehn Winter` = regel_erste,
           `Regel letzte zehn Winter` = regel_letzte)
}
