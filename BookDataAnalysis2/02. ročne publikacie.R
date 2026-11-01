# =============================================================================
# ROCNY POCET PUBLIKACII A MEDZIROCNA ZMENA
# =============================================================================

options(stringsAsFactors = FALSE, scipen = 999)

# ______________________________
# BALIKY
# ______________________________

required_packages <- c("bibliometrix", "ggplot2", "openxlsx")
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages)) {
  stop(
    "Chybaju R baliky: ", paste(missing_packages, collapse = ", "),
    ". Nainstalujte ich cez install.packages().",
    call. = FALSE
  )
}

# ______________________________
# VSTUPNY SUBOR A CESTA
# ______________________________

WOS_FILE <- getOption("bibliometria.wos_file", "")

if (!is.character(WOS_FILE) || length(WOS_FILE) != 1L ||
    !nzchar(WOS_FILE) || !file.exists(WOS_FILE)) {
  message("Vyberte Web of Science BibTeX subor (.bib).")
  WOS_FILE <- normalizePath(file.choose(), winslash = "/", mustWork = TRUE)
}

if (!grepl("\\.bib$", WOS_FILE, ignore.case = TRUE)) {
  stop("Vybrany subor nema priponu .bib.", call. = FALSE)
}

WOS_FILE <- normalizePath(WOS_FILE, winslash = "/", mustWork = TRUE)
WOS_DIR <- dirname(WOS_FILE)
options(bibliometria.wos_file = WOS_FILE, bibliometria.wos_dir = WOS_DIR)

OUTPUT_SK <- file.path(WOS_DIR, "02_Rocne_publikacie_SK_4K.png")
OUTPUT_EN <- file.path(WOS_DIR, "02_Yearly_publications_EN_4K.png")
OUTPUT_XLSX <- file.path(WOS_DIR, "02_Rocne_publikacie.xlsx")

# ______________________________
# IMPORT A KONTROLA DUPLICIT
# ______________________________

args <- list(file = WOS_FILE, dbsource = "wos", format = "bibtex")
if ("remove.duplicates" %in% names(formals(bibliometrix::convert2df))) {
  args$remove.duplicates <- FALSE
}
M <- do.call(bibliometrix::convert2df, args)

if (!is.data.frame(M) || !nrow(M)) {
  stop("WoS import neobsahuje ziadne publikacie.", call. = FALSE)
}

count_imported <- nrow(M)
duplicate_ut <- rep(FALSE, nrow(M))
missing_ut <- nrow(M)

if ("UT" %in% names(M)) {
  ut <- trimws(as.character(M$UT))
  valid_ut <- !is.na(ut) & nzchar(ut)
  missing_ut <- sum(!valid_ut)
  duplicate_ut[valid_ut] <- duplicated(ut[valid_ut])
  M <- M[!duplicate_ut, , drop = FALSE]
}

count_duplicates <- sum(duplicate_ut)

# ______________________________
# ROCNE UDAJE A INTERVAL ROKOV
# ______________________________

year_field <- c("PY", "Year", "YEAR")
year_field <- year_field[year_field %in% names(M)]

if (!length(year_field)) {
  stop("Vo WoS datach chyba rok publikovania PY / Year / YEAR.", call. = FALSE)
}

raw_year <- gsub("[{}]", "", trimws(as.character(M[[year_field[1L]]])))
publication_year <- suppressWarnings(as.integer(raw_year))
valid_year <- !is.na(publication_year)

if (!any(valid_year)) {
  stop("Vo WoS datach sa nenasiel platny rok publikovania.", call. = FALSE)
}

# ______________________________
# PEVNY INTERVAL 1990 - 2026
# ______________________________

START_YEAR <- 1990L
END_YEAR <- 2026L

YEARS <- seq.int(START_YEAR, END_YEAR, by = 1L)
keep_year <- valid_year & publication_year >= START_YEAR & publication_year <= END_YEAR

if (!any(keep_year)) {
  stop(
    paste0("Vo WoS datach nie su publikacie v intervale ", START_YEAR, "-", END_YEAR, "."),
    call. = FALSE
  )
}

counts <- as.integer(table(factor(publication_year[keep_year], levels = YEARS)))
df <- data.frame(
  Rok = YEARS,
  Pocet = counts,
  stringsAsFactors = FALSE
)
df$Prirastok <- c(NA_integer_, diff(df$Pocet))

# ______________________________
# EXCEL
# ______________________________

font_name <- "Times New Roman"
navy <- "#102B64"
blue <- "#215BA6"
red <- "#B2182B"

wb <- openxlsx::createWorkbook(creator = "Bibliometria WoS")
openxlsx::addWorksheet(wb, "Rocne_udaje", gridLines = FALSE)
openxlsx::addWorksheet(wb, "Metodika", gridLines = FALSE)

style_title <- openxlsx::createStyle(
  fontName = font_name, fontSize = 15, fontColour = "#FFFFFF",
  fgFill = navy, textDecoration = "bold", valign = "center"
)
style_subtitle <- openxlsx::createStyle(
  fontName = font_name, fontSize = 11, fontColour = navy
)
style_header <- openxlsx::createStyle(
  fontName = font_name, fontSize = 11, fontColour = "#FFFFFF",
  fgFill = blue, textDecoration = "bold", valign = "center",
  halign = "center", wrapText = TRUE
)
style_year <- openxlsx::createStyle(
  fontName = font_name, fontSize = 11, fontColour = "#6E7788",
  halign = "center", numFmt = "0"
)
style_number <- openxlsx::createStyle(
  fontName = font_name, fontSize = 11, fontColour = "#00804B",
  halign = "right", numFmt = "#,##0"
)
style_change <- openxlsx::createStyle(
  fontName = font_name, fontSize = 11, fontColour = "#15191F",
  halign = "right", numFmt = "#,##0;[Red]-#,##0;0"
)

openxlsx::writeData(
  wb, "Rocne_udaje",
  paste0("Web of Science | Ročný počet publikácií (", START_YEAR, "-", END_YEAR, ")"),
  startRow = 1, startCol = 1
)
openxlsx::mergeCells(wb, "Rocne_udaje", cols = 1:3, rows = 1)
openxlsx::addStyle(wb, "Rocne_udaje", style_title, rows = 1, cols = 1:3, gridExpand = TRUE)
openxlsx::setRowHeights(wb, "Rocne_udaje", rows = 1, heights = 29)

openxlsx::writeData(
  wb, "Rocne_udaje",
  "Údaje použité v slovenskom aj anglickom grafe.",
  startRow = 2, startCol = 1
)
openxlsx::mergeCells(wb, "Rocne_udaje", cols = 1:3, rows = 2)
openxlsx::addStyle(wb, "Rocne_udaje", style_subtitle, rows = 2, cols = 1:3, gridExpand = TRUE)

export_data <- data.frame(
  "Rok / Year" = df$Rok,
  "Pocet publikacii / Publications" = df$Pocet,
  "Medzirocna zmena / YoY change" = df$Prirastok,
  check.names = FALSE
)

openxlsx::writeData(wb, "Rocne_udaje", export_data, startRow = 4, startCol = 1)
openxlsx::addStyle(wb, "Rocne_udaje", style_header, rows = 4, cols = 1:3, gridExpand = TRUE)
openxlsx::addStyle(wb, "Rocne_udaje", style_year,
                   rows = 5:(4 + nrow(df)), cols = 1, gridExpand = TRUE)
openxlsx::addStyle(wb, "Rocne_udaje", style_number,
                   rows = 5:(4 + nrow(df)), cols = 2, gridExpand = TRUE)
openxlsx::addStyle(wb, "Rocne_udaje", style_change,
                   rows = 5:(4 + nrow(df)), cols = 3, gridExpand = TRUE)
openxlsx::setColWidths(wb, "Rocne_udaje", cols = 1:3, widths = c(14, 31, 31))
openxlsx::freezePane(wb, "Rocne_udaje", firstActiveRow = 5)
openxlsx::addFilter(wb, "Rocne_udaje", rows = 4, cols = 1:3)

metadata <- data.frame(
  Parameter = c(
    "Zdroj / Source", "Vstupny subor / Input file", "Obdobie / Period",
    "Importovane zaznamy / Imported records", "Odstranene duplicity UT / Removed UT duplicates",
    "Zaznamy bez UT / Records without UT", "Zaznamy bez roka / Records without year",
    "Zaznamy mimo zvoleneho intervalu / Records outside selected period",
    "Zaznamy v grafe / Records in chart", "Datum spracovania / Processing date"
  ),
  Hodnota = c(
    "Web of Science - BibTeX", basename(WOS_FILE), paste0(START_YEAR, "-", END_YEAR),
    count_imported, count_duplicates, missing_ut, sum(!valid_year),
    sum(valid_year & !keep_year), sum(df$Pocet), as.character(Sys.Date())
  ),
  stringsAsFactors = FALSE
)

openxlsx::writeData(wb, "Metodika", "Metodika / Methodology", startRow = 1, startCol = 1)
openxlsx::mergeCells(wb, "Metodika", cols = 1:2, rows = 1)
openxlsx::addStyle(wb, "Metodika", style_title, rows = 1, cols = 1:2, gridExpand = TRUE)
openxlsx::writeData(wb, "Metodika", metadata, startRow = 3, startCol = 1)
openxlsx::addStyle(wb, "Metodika", style_header, rows = 3, cols = 1:2, gridExpand = TRUE)
openxlsx::setColWidths(wb, "Metodika", cols = 1:2, widths = c(48, 75))
openxlsx::saveWorkbook(wb, OUTPUT_XLSX, overwrite = TRUE)

# ______________________________
# GRAF - ROVNAKY DIZAJN PRE SK A EN
# ______________________________

max_count <- max(df$Pocet)
y_max <- max(5, max_count * 1.19)
max_abs_change <- max(1, abs(df$Prirastok), na.rm = TRUE)
change_zero_on_left <- 0.50 * y_max
change_scale <- (0.36 * y_max) / max_abs_change
df$Change_scaled <- change_zero_on_left + df$Prirastok * change_scale

left_breaks <- pretty(c(0, y_max), n = 8)
left_breaks <- left_breaks[left_breaks >= 0 & left_breaks <= y_max]
right_breaks <- pretty(c(-max_abs_change, max_abs_change), n = 6)

# Osa X zobrazuje kazdy rok po jednom roku.
x_breaks <- seq.int(START_YEAR, END_YEAR, by = 1L)

make_chart <- function(language = c("SK", "EN")) {
  language <- match.arg(language)

  if (language == "SK") {
    title_text <- paste0("Ročný počet publikácií a medziročná zmena (", START_YEAR, "-", END_YEAR, ")")
    subtitle_text <- "Web of Science - bibliometrická analýza"
    x_text <- "Rok publikovania"
    y_left <- "Ročný počet publikácií (stĺpce)"
    y_right <- "Medziročná zmena publikácií (červená čiara)"
    caption_text <- "Zdroj: Web of Science; vlastné spracovanie."
  } else {
    title_text <- paste0("Annual number of publications and year-on-year change (", START_YEAR, "-", END_YEAR, ")")
    subtitle_text <- "Web of Science - bibliometric analysis"
    x_text <- "Publication year"
    y_left <- "Annual number of publications (bars)"
    y_right <- "Year-on-year change in publications (red line)"
    caption_text <- "Source: Web of Science; own processing."
  }

  ggplot2::ggplot(df, ggplot2::aes(x = Rok)) +
    ggplot2::geom_col(
      ggplot2::aes(y = Pocet, fill = Pocet),
      width = 0.76, colour = "#FFFFFF", linewidth = 0.20
    ) +
    ggplot2::geom_line(
      ggplot2::aes(y = Change_scaled, group = 1),
      colour = red, linewidth = 1.05, na.rm = TRUE
    ) +
    ggplot2::geom_point(
      ggplot2::aes(y = Change_scaled), shape = 21,
      size = 2.4, stroke = 0.85,
      colour = red, fill = "#FFFFFF", na.rm = TRUE
    ) +
    ggplot2::scale_fill_gradientn(
      colours = c("#081D58", "#1C5BA3", "#71A8D2", "#E7E5E6",
                  "#EFA69E", "#C44A56", "#851B3D"),
      limits = c(0, max(1, max_count)), guide = "none"
    ) +
    ggplot2::scale_x_continuous(
      breaks = x_breaks, limits = c(START_YEAR - 0.6, END_YEAR + 0.6),
      expand = ggplot2::expansion(mult = 0)
    ) +
    ggplot2::scale_y_continuous(
      name = y_left,
      limits = c(0, y_max), breaks = left_breaks,
      expand = ggplot2::expansion(mult = c(0, 0)),
      sec.axis = ggplot2::sec_axis(
        ~ (. - change_zero_on_left) / change_scale,
        name = y_right,
        breaks = right_breaks
      )
    ) +
    ggplot2::labs(
      title = title_text,
      subtitle = subtitle_text,
      x = x_text,
      caption = caption_text
    ) +
    ggplot2::theme_bw(base_family = font_name, base_size = 11) +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = "#FFFFFF", colour = NA),
      panel.background = ggplot2::element_rect(fill = "#FFFFFF", colour = NA),
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_line(colour = "#DEE4EB", linewidth = 0.25),
      panel.border = ggplot2::element_rect(colour = "#2C3548", fill = NA, linewidth = 0.35),
      plot.title = ggplot2::element_text(face = "bold", size = 14, hjust = 0.5,
                                         colour = navy, margin = ggplot2::margin(b = 8)),
      plot.subtitle = ggplot2::element_text(size = 11, hjust = 0.5,
                                            colour = "#43506B", margin = ggplot2::margin(b = 14)),
      plot.caption = ggplot2::element_text(size = 9, hjust = 0, colour = "#687589",
                                           margin = ggplot2::margin(t = 10)),
      axis.title.x = ggplot2::element_text(face = "bold", margin = ggplot2::margin(t = 10)),
      axis.title.y.left = ggplot2::element_text(face = "bold", colour = navy,
                                                 margin = ggplot2::margin(r = 10)),
      axis.title.y.right = ggplot2::element_text(face = "bold", colour = red,
                                                  margin = ggplot2::margin(l = 10)),
      axis.text.x = ggplot2::element_text(angle = 90, hjust = 1, vjust = 0.5,
                                          size = 10, colour = "#1B2942"),
      axis.text.y.left = ggplot2::element_text(colour = navy),
      axis.text.y.right = ggplot2::element_text(colour = red),
      plot.margin = ggplot2::margin(18, 23, 15, 18)
    )
}

# ______________________________
# EXPORT 4K PNG
# ______________________________

save_png_without_ragg <- function(plot, filename) {
  params <- list(
    filename = filename,
    width = 3840L,
    height = 2160L,
    units = "px",
    res = 300L,
    bg = "white"
  )

  if (isTRUE(capabilities("cairo"))) params$type <- "cairo"

  opened <- try(do.call(grDevices::png, params), silent = TRUE)
  if (inherits(opened, "try-error")) {
    params$type <- NULL
    do.call(grDevices::png, params)
  }

  on.exit(grDevices::dev.off(), add = TRUE)
  print(plot)
  invisible(filename)
}

save_png_without_ragg(make_chart("SK"), OUTPUT_SK)
save_png_without_ragg(make_chart("EN"), OUTPUT_EN)

cat("\nHOTOVO\n")
cat("SK graf:", OUTPUT_SK, "\n")
cat("EN graf:", OUTPUT_EN, "\n")
cat("Excel:", OUTPUT_XLSX, "\n")
