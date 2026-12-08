# statistik.R
# Trendtest K7 (Mann-Kendall und Sen-Steigung) gemäss Kapitel 4 der
# Anforderungsanalyse, FA-16. Gerechnet wird mit dem R-Paket `trend`,
# keine eigene Implementierung.

# Zweck:   Testet eine Zeitreihe (ein Wert pro Winter) auf einen monotonen
#          Trend: Mann-Kendall-Test mit Bindungskorrektur und Sen-Steigung.
#          Sonderfall Reihe ohne jede Veränderung (alle Werte gleich): Die
#          Varianz ist 0, Z nicht definiert. Dann S = 0, Steigung = 0, kein
#          p-Wert und Hinweis «kein Trend berechenbar», ohne Abbruch (TC-12).
# Eingabe: werte     Zahlen, ein Wert pro Winter, lückenlos und zeitlich
#                    sortiert, ohne NA (z. B. Schneetage der gültigen Winter)
#          parameter Liste aus parameter.R (signifikanzniveau)
# Ausgabe: Tabelle mit einer Zeile: n, s, var_s, z, p_wert,
#          sen_steigung (Einheit pro Winter), sen_steigung_jahrzehnt
#          (mal 10 Winter), signifikant (TRUE/FALSE/NA), hinweis
trendtest <- function(werte, parameter) {
  if (!is.numeric(werte)) {
    stop("Trendtest braucht Zahlen, erhalten: ", class(werte)[1], call. = FALSE)
  }
  if (anyNA(werte)) {
    stop("Trendtest: Reihe enthält NA. Fehlende Winter vorher klären ",
         "(offener Punkt: Umgang mit Lücken in der Reihe).", call. = FALSE)
  }
  if (length(werte) < 3) {
    stop("Trendtest braucht mindestens 3 Werte, erhalten: ", length(werte),
         call. = FALSE)
  }
  if (!requireNamespace("trend", quietly = TRUE)) {
    stop("R-Paket 'trend' fehlt: install.packages(\"trend\")", call. = FALSE)
  }

  n <- length(werte)
  if (length(unique(werte)) == 1) {
    return(tibble(n = n, s = 0, var_s = 0, z = NA_real_, p_wert = NA_real_,
                  sen_steigung = 0, sen_steigung_jahrzehnt = 0,
                  signifikant = NA, hinweis = "kein Trend berechenbar"))
  }

  mk  <- trend::mk.test(werte)       # Mann-Kendall mit Bindungskorrektur
  sen <- trend::sens.slope(werte)    # Median der paarweisen Steigungen
  steigung <- unname(sen$estimates)
  tibble(n = n,
         s = unname(mk$estimates["S"]),
         var_s = unname(mk$estimates["varS"]),
         z = unname(mk$statistic),
         p_wert = mk$p.value,
         sen_steigung = steigung,
         sen_steigung_jahrzehnt = steigung * 10,  # 10 Winter = 1 Jahrzehnt
         signifikant = mk$p.value < parameter$signifikanzniveau,
         hinweis = NA_character_)
}

# Zweck:   Achsenabschnitt der Sen-Geraden nach Conover: Median von
#          (Wert − Steigung × Winter). Das Paket `trend` liefert nur die
#          Steigung; für die Trendgerade in G1 braucht es auch diesen Wert.
# Eingabe: winter    Jahre der Winter (Zahlen)
#          werte     ein Wert pro Winter, gleich lang, ohne NA
#          steigung  Sen-Steigung pro Winter (eine Zahl, aus trendtest())
# Ausgabe: eine Zahl a; die Gerade lautet werte ≈ a + steigung · winter
sen_achsenabschnitt <- function(winter, werte, steigung) {
  if (!is.numeric(winter) || !is.numeric(werte) || !is.numeric(steigung)) {
    stop("sen_achsenabschnitt braucht Zahlen.", call. = FALSE)
  }
  if (length(winter) != length(werte) || length(werte) == 0) {
    stop("sen_achsenabschnitt: winter und werte müssen gleich lang und ",
         "nicht leer sein.", call. = FALSE)
  }
  if (length(steigung) != 1 || anyNA(c(winter, werte, steigung))) {
    stop("sen_achsenabschnitt: genau eine Steigung und keine NA erlaubt.",
         call. = FALSE)
  }
  median(werte - steigung * winter)
}

# Zweck:   Trendtest (K7) für mehrere Reihen auf einmal, z. B. pro Station
#          oder pro Station und Teilfenster, mit Achsenabschnitt für die
#          Trendgerade. Ungültige Winter gehen mit ihrem gezählten Wert ein
#          (Entscheid E5 des Teams: Untergrenze der Schneetage). Fehlt ein
#          Winter ganz oder ist der Wert NA, wird die Reihe nicht getestet,
#          sondern bekommt einen Hinweis; so bricht der Lauf nicht ab.
# Eingabe: tabelle  Tabelle mit winter, der Wertespalte und den
#                   Gruppenspalten
#          spalte   Name der Wertespalte, z. B. "schneetage" oder "anteil"
#          gruppen  Namen der Gruppenspalten, z. B. "station_id"
#          parameter Liste aus parameter.R (signifikanzniveau)
# Ausgabe: Tabelle, eine Zeile pro Gruppe: Gruppenspalten, von, bis, n, s, z,
#          p_wert, sen_steigung, sen_steigung_jahrzehnt, signifikant,
#          achsenabschnitt, hinweis
trends_pro_gruppe <- function(tabelle, spalte, gruppen, parameter) {
  pruefe_spalten(tabelle, c("winter", spalte, gruppen),
                 "Trendtabelle")
  eine_reihe <- function(daten, schluessel) {
    daten <- arrange(daten, winter)
    werte <- daten[[spalte]]
    # Lücke: Wert fehlt oder ein Winter fehlt in der Reihe ganz
    luecke <- anyNA(werte) || any(diff(daten$winter) != 1)
    leer <- tibble(von = min(daten$winter), bis = max(daten$winter),
                   n = nrow(daten), s = NA_real_, z = NA_real_,
                   p_wert = NA_real_, sen_steigung = NA_real_,
                   sen_steigung_jahrzehnt = NA_real_, signifikant = NA,
                   achsenabschnitt = NA_real_, hinweis = NA_character_)
    if (luecke) {
      leer$hinweis <- "fehlende Winter: kein Trend"
      return(leer)
    }
    if (length(werte) < 3) {
      leer$hinweis <- "weniger als 3 Winter: kein Trend"
      return(leer)
    }
    test <- trendtest(werte, parameter)
    tibble(von = min(daten$winter), bis = max(daten$winter), n = test$n,
           s = test$s, z = test$z, p_wert = test$p_wert,
           sen_steigung = test$sen_steigung,
           sen_steigung_jahrzehnt = test$sen_steigung_jahrzehnt,
           signifikant = test$signifikant,
           achsenabschnitt = sen_achsenabschnitt(daten$winter, werte,
                                                 test$sen_steigung),
           hinweis = test$hinweis)
  }
  tabelle |>
    group_by(across(all_of(gruppen))) |>
    group_modify(eine_reihe) |>
    ungroup()
}
