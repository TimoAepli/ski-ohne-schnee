# app.R
# Lokale Oberfläche zum Ansehen der Resultate (FA-31).
# Start in RStudio: diese Datei öffnen, oben auf «Run App» klicken.
# Start ohne RStudio, im Projektordner: Rscript -e "shiny::runApp()"
# Die öffentliche Webseite ist eine eigene, statische Quarto-Seite
# (Ordner webseite/); diese App läuft nur lokal.
#
# Die Oberfläche rechnet nichts Eigenes: Sie ruft dieselben Funktionen auf
# wie run_all.R und zeigt deren Ergebnis an.

library(shiny)

source("R/parameter.R", encoding = "UTF-8")
source("R/einlesen.R", encoding = "UTF-8")
source("R/pruefen.R", encoding = "UTF-8")
source("R/kennzahlen.R", encoding = "UTF-8")
source("R/statistik.R", encoding = "UTF-8")
source("R/grafiken.R", encoding = "UTF-8")
source("R/auswertung.R", encoding = "UTF-8")


# --- Daten einmal beim Start laden -------------------------------------------
# Geht dabei etwas schief (fehlende Datei, falsches Format), merken wir uns
# die Fehlermeldung und zeigen sie in jeder Registerkarte an.
ladefehler <- NULL
stationen <- NULL
tage <- NULL
tryCatch({
  stationen <- lies_stationen("daten/manuell/stationen.csv")
  tage <- lies_alle_stationen(stationen, "daten/roh", parameter)
}, error = function(e) {
  ladefehler <<- conditionMessage(e)
})

# Kennzahlen, Trends und Grafiken G2 bis G6 einmal beim Start rechnen,
# mit denselben Funktionen wie run_all.R. Ein Fehler hier betrifft nur die
# Registerkarten mit Kennzahlen.
kennzahlfehler <- NULL
resultate <- NULL
uebersichten <- NULL
if (is.null(ladefehler)) {
  tryCatch({
    resultate <- berechne_resultate(tage, stationen, parameter)
    uebersichten <- zeichne_uebersichten(resultate, stationen, parameter)
  }, error = function(e) {
    kennzahlfehler <<- conditionMessage(e)
  })
} else {
  kennzahlfehler <- ladefehler
}

# Zweck:   Macht aus einer Trendtabelle eine lesbare Tabelle für die Anzeige.
# Eingabe: trends Ausgabe von trends_pro_gruppe(), stationen Stationsliste
# Ausgabe: Tabelle mit deutschen Spaltennamen
trends_anzeigen <- function(trends, stationen) {
  trends |>
    left_join(select(stationen, station_id, station_name), by = "station_id") |>
    mutate(signifikant = ifelse(is.na(signifikant), "–",
                                ifelse(signifikant, "ja", "nein")),
           p_wert = ifelse(is.na(p_wert), "–", format(round(p_wert, 3),
                                                      decimal.mark = ","))) |>
    select(Station = station_name, Kürzel = station_id, any_of("fenster"),
           Winter = n, `Sen-Steigung pro Jahrzehnt` = sen_steigung_jahrzehnt,
           `p-Wert` = p_wert, Signifikant = signifikant, Hinweis = hinweis) |>
    rename(any_of(c(Fenster = "fenster")))
}

# Auswahlliste der Stationen: angezeigt wird «Name (Kürzel, Höhe)»,
# weitergegeben wird nur das Kürzel
if (is.null(ladefehler)) {
  stationsauswahl <- setNames(
    stationen$station_id,
    stationstitel(stationen$station_name, stationen$station_id,
                  stationen$hoehe_station_m))
  # Zeitraum für den Schieberegler: vom ersten Jahr mit Messwert bis heute
  jahre_mit_wert <- as.integer(format(tage$datum[!is.na(tage$hs_cm)], "%Y"))
  erstes_jahr <- min(jahre_mit_wert)
  letztes_jahr <- max(jahre_mit_wert)
} else {
  stationsauswahl <- character(0)
  erstes_jahr <- parameter$start_winter - 1
  letztes_jahr <- as.integer(format(Sys.Date(), "%Y"))
}


# --- Aufbau der Seite ---------------------------------------------------------
ui <- fluidPage(
  titlePanel("Ski ohne Schnee? – Schneehöhen"),
  sidebarLayout(
    sidebarPanel(
      selectInput("station", "Station", choices = stationsauswahl),
      sliderInput("jahre", "Zeitraum (Kalenderjahre)",
                  min = erstes_jahr, max = letztes_jahr,
                  value = c(max(erstes_jahr, parameter$start_winter - 1),
                            letztes_jahr),
                  step = 1, sep = ""),
      numericInput("schwelle", "Hilfslinie Schneehöhe (cm)",
                   value = parameter$schwellenwert_cm, min = 0, step = 5),
      helpText("Die Hilfslinie dient nur zum Anschauen. Massgebend für die",
               "Kennzahlen ist der Schwellenwert in R/parameter.R."),
      width = 3
    ),
    mainPanel(
      tabsetPanel(
        tabPanel("Schneehöhe",
                 plotOutput("grafik_schneehoehe", height = "450px")),
        tabPanel("Datenlücken",
                 p("Tage mit und ohne Messwert von Dezember bis April,",
                   "pro Kalenderjahr."),
                 plotOutput("grafik_luecken", height = "300px"),
                 tableOutput("tabelle_luecken")),
        tabPanel("Auffälligkeiten",
                 p("Meldungen der Plausibilitätsprüfung. Obergrenze ",
                   parameter$pruef_obergrenze_cm, " cm, Tagessprung über ",
                   parameter$pruef_sprung_cm, " cm (aus R/parameter.R)."),
                 tableOutput("tabelle_auffaellig")),
        tabPanel("Schneetage",
                 p("Schneetage pro Winter (mindestens ",
                   parameter$schwellenwert_cm, " cm, ",
                   parameter$saison_beginn_tag, ".", parameter$saison_beginn_monat,
                   ". bis ", parameter$saison_ende_tag, ".",
                   parameter$saison_ende_monat, ".) ab Winter ",
                   parameter$start_winter, ". Der Zeitraum-Regler gilt hier",
                   " nicht."),
                 plotOutput("grafik_g1", height = "420px"),
                 plotOutput("grafik_g2", height = "380px")),
        tabPanel("100-Tage-Regel",
                 plotOutput("grafik_g3", height = "420px"),
                 plotOutput("grafik_g4", height = "450px"),
                 h4("Schneesicherheitsgrenze (K5)"),
                 p("Hauptresultat ist die Spanne zwischen der höchsten nicht",
                   "schneesicheren und der tiefsten schneesicheren Station;",
                   "die Grenzhöhe aus der Geraden dient nur der",
                   "Veranschaulichung."),
                 tableOutput("tabelle_k5"),
                 h4("Vergleich der Perioden (T4)"),
                 tableOutput("tabelle_t4")),
        tabPanel("Trends und Saisonränder",
                 plotOutput("grafik_g6", height = "420px"),
                 h4("Trend der Schneetage (T3)"),
                 tableOutput("tabelle_trends"),
                 plotOutput("grafik_g5", height = "600px"),
                 h4("Trend der Saisonränder"),
                 tableOutput("tabelle_trends_rand"))
      ),
      width = 9
    )
  )
)


# --- Verhalten der Seite -------------------------------------------------------
server <- function(input, output, session) {

  # Tageswerte der gewählten Station im gewählten Zeitraum.
  # reactive() rechnet neu, sobald Station oder Zeitraum ändern.
  auswahl <- reactive({
    validate(need(is.null(ladefehler), paste("Fehler beim Laden:", ladefehler)))
    req(input$station)
    jahr <- as.integer(format(tage$datum, "%Y"))
    filter(tage, station_id == input$station,
           jahr >= input$jahre[1], jahr <= input$jahre[2])
  })

  # Name der gewählten Station für die Überschriften
  stationsname <- reactive({
    zeile <- stationen[stationen$station_id == input$station, ]
    stationstitel(zeile$station_name, zeile$station_id, zeile$hoehe_station_m)
  })

  output$grafik_schneehoehe <- renderPlot({
    reihe <- auswahl()
    validate(need(any(!is.na(reihe$hs_cm)),
                  "Keine Messwerte im gewählten Zeitraum."))
    # Kurze Zeiträume brauchen eine feinere Jahresbeschriftung
    spanne <- input$jahre[2] - input$jahre[1]
    abstand <- if (spanne <= 10) "1 year" else if (spanne <= 30) "5 years" else "10 years"
    zeichne_schneehoehenreihe(reihe, paste("Schneehöhe", stationsname()),
                              achsenabstand = abstand) +
      geom_hline(yintercept = input$schwelle, linetype = "dashed",
                 colour = "grey30") +
      labs(subtitle = paste0("Orange Striche unten: Tage ohne Messwert. ",
                             "Gestrichelt: ", input$schwelle, " cm"))
  })

  # Übersicht der Lücken, einmal berechnet und von Grafik und Tabelle genutzt
  luecken <- reactive({
    datenuebersicht(auswahl(), parameter$uebersicht_monate)
  })

  output$grafik_luecken <- renderPlot({
    daten <- luecken()
    validate(need(nrow(daten) > 0, "Keine Tage im gewählten Zeitraum."))
    # Ohne Lücken wäre die Grafik leer; dann lieber eine klare Meldung
    validate(need(any(daten$tage_ohne_messwert > 0),
                  "Keine fehlenden Tage im gewählten Zeitraum."))
    zeichne_datenluecken(daten, paste("Tage ohne Messwert,", stationsname()),
                         stationen$quelle[stationen$station_id == input$station])
  })

  output$tabelle_luecken <- renderTable({
    rename(luecken(), Jahr = jahr, `Tage mit Messwert` = tage_mit_messwert,
           `Tage ohne Messwert` = tage_ohne_messwert) |>
      select(-station_id)
  }, digits = 0)

  output$tabelle_auffaellig <- renderTable({
    meldungen <- pruefe_tageswerte(auswahl(), parameter$pruef_obergrenze_cm,
                                   parameter$pruef_sprung_cm)
    validate(need(nrow(meldungen) > 0,
                  "Keine Auffälligkeiten im gewählten Zeitraum."))
    # Datum als Text, sonst zeigt die Tabelle Tageszahlen statt Daten
    meldungen |>
      mutate(datum = format(datum, "%d.%m.%Y")) |>
      select(Datum = datum, `Schneehöhe (cm)` = hs_cm, Prüfung = pruefung,
             Detail = detail)
  }, digits = 0)

  # --- Kennzahlen und Grafiken G1 bis G6 ---
  # Alle Tabellen und Grafiken G2 bis G6 sind beim Start gerechnet; hier wird
  # nur angezeigt. G1 hängt von der gewählten Station ab.
  kennzahlen_da <- function() {
    validate(need(is.null(kennzahlfehler),
                  paste("Kennzahlen nicht verfügbar:", kennzahlfehler)))
  }

  output$grafik_g1 <- renderPlot({
    kennzahlen_da()
    req(input$station)
    zeichne_g1_station(resultate, stationen, input$station, parameter)
  })
  output$grafik_g2 <- renderPlot({ kennzahlen_da(); uebersichten$g2 })
  output$grafik_g3 <- renderPlot({ kennzahlen_da(); uebersichten$g3 })
  output$grafik_g4 <- renderPlot({ kennzahlen_da(); uebersichten$g4 })
  output$grafik_g5 <- renderPlot({ kennzahlen_da(); uebersichten$g5 })
  output$grafik_g6 <- renderPlot({ kennzahlen_da(); uebersichten$g6 })

  output$tabelle_k5 <- renderTable({
    kennzahlen_da()
    resultate$grenze |>
      select(Periode = periode, Stationen = n_stationen,
             `Höchste nicht schneesichere (m)` = spanne_unten_m,
             `Tiefste schneesichere (m)` = spanne_oben_m,
             `Grenzhöhe Gerade (m)` = grenze_m, Hinweis = hinweis)
  }, digits = 0, na = "–")

  output$tabelle_t4 <- renderTable({
    kennzahlen_da()
    resultate$perioden |>
      left_join(select(stationen, station_id, station_name,
                       hoehe_station_m), by = "station_id") |>
      mutate(anteil = paste0(round(anteil_schneesicher * 100), " %"),
             schneesicher = ifelse(is.na(schneesicher), "–",
                                   ifelse(schneesicher, "ja", "nein"))) |>
      select(Periode = periode, Station = station_name, Kürzel = station_id,
             `Höhe (m)` = hoehe_station_m, `Anteil schneesicher` = anteil,
             `Regel erfüllt` = schneesicher)
  }, digits = 0, na = "–")

  output$tabelle_trends <- renderTable({
    kennzahlen_da()
    trends_anzeigen(resultate$trends, stationen)
  }, digits = 1, na = "–")

  output$tabelle_trends_rand <- renderTable({
    kennzahlen_da()
    trends_anzeigen(resultate$trends_rand, stationen)
  }, digits = 3, na = "–")
}

shinyApp(ui, server)
