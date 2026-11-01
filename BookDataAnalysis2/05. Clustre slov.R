# =============================================================================
# KLASTRE KLUCOVYCH SLOV - FAKTOROVA MAPA
# =============================================================================

local({
  options(stringsAsFactors = FALSE, scipen = 999)

  # ______________________________
  # NASTAVENIA
  # ______________________________

  KEYWORD_SOURCE <- "DE+ID"   # DE, ID alebo DE+ID
  MAX_KEYWORDS <- 100L
  MAX_LABELS <- 80L
  MIN_DOC_FREQUENCY <- 2L
  N_CLUSTERS <- 2L
  ELLIPSE_LEVEL <- 0.90
  RANDOM_SEED <- 20261011L

  FIG_WIDTH <- 3840L
  FIG_HEIGHT <- 2160L
  FIG_DPI <- 300L
  FONT <- "Times New Roman"
  FONT_SIZE <- 11

  BLUE <- "#1659AA"
  RED <- "#BA233E"
  INK <- "#1D2D46"
  GRID <- "#E5E9F1"

  # ______________________________
  # BALIKY
  # ______________________________

  required <- c("bibliometrix", "ggplot2", "openxlsx")
  missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]

  if (length(missing)) {
    stop(
      "Chybaju R baliky: ", paste(missing, collapse = ", "),
      ". Nainstalujte ich cez install.packages().",
      call. = FALSE
    )
  }

  # ______________________________
  # VSTUPNY SUBOR A CESTA
  # ______________________________

  input_file <- getOption("bibliometria.wos_file", "")

  if (!is.character(input_file) || length(input_file) != 1L ||
      !nzchar(input_file) || !file.exists(input_file)) {
    message("Vyberte Web of Science BibTeX subor (.bib).")
    input_file <- normalizePath(file.choose(), winslash = "/", mustWork = TRUE)
  }

  if (!grepl("\\.bib$", input_file, ignore.case = TRUE)) {
    stop("Vybrany subor nema priponu .bib.", call. = FALSE)
  }

  input_file <- normalizePath(input_file, winslash = "/", mustWork = TRUE)
  WOS_DIR <- dirname(input_file)
  options(bibliometria.wos_file = input_file, bibliometria.wos_dir = WOS_DIR)

  png_file_sk <- file.path(WOS_DIR, "05_Klastre_slov_SK_4K.png")
  png_file_en <- file.path(WOS_DIR, "05_Keyword_clusters_EN_4K.png")
  xlsx_file <- file.path(WOS_DIR, "05_Klastre_slov.xlsx")

  # ______________________________
  # POMOCNE FUNKCIE
  # ______________________________

  find_field <- function(df, candidates) {
    i <- match(tolower(candidates), tolower(names(df)))
    i <- i[!is.na(i)]
    if (length(i)) names(df)[i[1L]] else NA_character_
  }

  clean_terms <- function(v) {
    x <- tolower(trimws(enc2utf8(as.character(v))))
    x[is.na(x)] <- ""
    x <- gsub("&amp;", "&", x, fixed = TRUE)
    x <- gsub("[–—]", "-", x)
    x <- gsub("[[:space:]]+", " ", x)
    x <- sub("^[[:punct:][:space:]]+", "", x)
    x <- sub("[[:punct:][:space:]]+$", "", x)
    invalid <- c("", "na", "n/a", "n.a", "n.a.", "unknown", "null",
                 "none", "not available", "not reported", "undefined")
    unique(x[!x %in% invalid & nzchar(x)])
  }

  terms_in_record <- function(x) {
    if (is.na(x) || !nzchar(trimws(as.character(x)))) return(character(0))
    clean_terms(strsplit(as.character(x), ";", fixed = TRUE)[[1L]])
  }

  make_ellipse <- function(df, confidence = 0.90) {
    if (nrow(df) < 3L) return(NULL)
    xy <- as.matrix(df[, c("Dim1", "Dim2"), drop = FALSE])
    cm <- colMeans(xy)
    covmat <- stats::cov(xy)
    if (any(!is.finite(covmat))) return(NULL)
    eps <- max(1e-10, sum(diag(covmat)) * 0.0001)
    covmat <- covmat + diag(eps, 2L)
    eg <- eigen(covmat, symmetric = TRUE)
    unit_angle <- seq(0, 2 * pi, length.out = 180L)
    radius <- sqrt(stats::qchisq(confidence, df = 2L))
    transform <- eg$vectors %*% diag(sqrt(pmax(eg$values, 0)), nrow = 2L)
    ellipse_xy <- t(transform %*% (radius * rbind(cos(unit_angle), sin(unit_angle))))
    data.frame(
      Dim1 = cm[1] + ellipse_xy[, 1],
      Dim2 = cm[2] + ellipse_xy[, 2],
      Klaster_ID = df$Klaster_ID[1],
      stringsAsFactors = FALSE
    )
  }

  # ______________________________
  # IMPORT A DEDUPLIKACIA
  # ______________________________

  args <- list(file = input_file, dbsource = "wos", format = "bibtex")
  if ("remove.duplicates" %in% names(formals(bibliometrix::convert2df))) {
    args$remove.duplicates <- FALSE
  }
  M <- do.call(bibliometrix::convert2df, args)

  if (!is.data.frame(M) || nrow(M) == 0L) {
    stop("WoS BibTeX neobsahuje pouzitelne zaznamy.", call. = FALSE)
  }

  n_import <- nrow(M)
  n_duplicates <- 0L
  ut <- find_field(M, c("UT"))

  if (!is.na(ut)) {
    ids <- trimws(as.character(M[[ut]]))
    valid <- !is.na(ids) & nzchar(ids)
    remove_dup <- rep(FALSE, length(ids))
    remove_dup[valid] <- duplicated(ids[valid])
    n_duplicates <- sum(remove_dup)
    M <- M[!remove_dup, , drop = FALSE]
  }

  py <- find_field(M, c("PY", "Year", "YEAR"))
  all_years <- if (!is.na(py)) {
    suppressWarnings(as.integer(gsub("[{}]", "", as.character(M[[py]]))))
  } else {
    rep(NA_integer_, nrow(M))
  }

  valid_years <- all_years[!is.na(all_years)]
  period_text <- if (length(valid_years)) {
    paste0(min(valid_years), "-", max(valid_years))
  } else {
    "nezistene"
  }

  # ______________________________
  # KLUCOVE SLOVA
  # ______________________________

  de <- find_field(M, c("DE", "Author.Keywords", "Author Keywords"))
  id <- find_field(M, c("ID", "Keywords.Plus", "Keywords Plus"))
  mode <- toupper(KEYWORD_SOURCE)

  if (!mode %in% c("DE", "ID", "DE+ID")) stop("KEYWORD_SOURCE musi byt DE, ID alebo DE+ID.")
  if (mode == "DE" && is.na(de)) stop("Vo WoS datach chyba pole DE.")
  if (mode == "ID" && is.na(id)) stop("Vo WoS datach chyba pole ID.")
  if (mode == "DE+ID" && is.na(de) && is.na(id)) {
    stop("Vo WoS datach chybaju klucove slova DE aj ID.", call. = FALSE)
  }

  doc_terms <- lapply(seq_len(nrow(M)), function(i) {
    vals <- character(0)
    if (mode != "ID" && !is.na(de)) vals <- c(vals, terms_in_record(M[[de]][i]))
    if (mode != "DE" && !is.na(id)) vals <- c(vals, terms_in_record(M[[id]][i]))
    unique(vals)
  })

  n_docs_with_terms <- sum(lengths(doc_terms) > 0L)
  if (n_docs_with_terms < 4L) {
    stop("Malo dokumentov s klucovymi slovami na vytvorenie 2D klastrov.", call. = FALSE)
  }

  freq_all <- sort(table(unlist(doc_terms, use.names = FALSE)), decreasing = TRUE)
  all_freq_df <- data.frame(
    Termin = names(freq_all),
    Pocet_publikacii = as.integer(freq_all),
    stringsAsFactors = FALSE
  )
  all_freq_df <- all_freq_df[order(-all_freq_df$Pocet_publikacii, all_freq_df$Termin), , drop = FALSE]
  rownames(all_freq_df) <- NULL

  actual_min_freq <- MIN_DOC_FREQUENCY
  sel <- all_freq_df$Termin[all_freq_df$Pocet_publikacii >= actual_min_freq]

  if (length(sel) < 12L) {
    actual_min_freq <- 1L
    sel <- all_freq_df$Termin
    message("Malo opakovanych slov: minimalna frekvencia bola znizena na 1.")
  }

  sel <- head(sel, MAX_KEYWORDS)
  if (length(sel) < 5L) stop("Menej ako 5 roznych klucovych slov.", call. = FALSE)

  # ______________________________
  # MATICA DOKUMENT X SLOVO
  # ______________________________

  X <- matrix(0L, nrow = length(doc_terms), ncol = length(sel), dimnames = list(NULL, sel))

  for (i in seq_along(doc_terms)) {
    j <- match(intersect(doc_terms[[i]], sel), sel)
    if (length(j)) X[i, j] <- 1L
  }

  count <- colSums(X)
  cooc <- crossprod(X)
  dimnames(cooc) <- list(sel, sel)

  # ______________________________
  # PCoA A KLASTRE
  # ______________________________

  denom <- outer(sqrt(count), sqrt(count), "*")
  similarity <- as.matrix(cooc / denom)
  similarity[!is.finite(similarity)] <- 0
  similarity[similarity < 0] <- 0
  similarity[similarity > 1] <- 1
  diag(similarity) <- 1

  distance_squared <- 2 - 2 * similarity
  distance_squared[distance_squared < 0] <- 0
  distance_matrix <- sqrt(distance_squared)
  diag(distance_matrix) <- 0
  rownames(distance_matrix) <- colnames(distance_matrix) <- sel

  pcoa <- stats::cmdscale(stats::as.dist(distance_matrix), k = 2L, eig = TRUE, add = TRUE)
  if (is.null(pcoa$points)) stop("PCoA nevytvorila suradnice.", call. = FALSE)

  XY <- as.matrix(pcoa$points)
  if (is.null(dim(XY))) XY <- matrix(XY, ncol = 1L)
  if (ncol(XY) < 2L) XY <- cbind(XY, rep(0, nrow(XY)))
  colnames(XY)[1:2] <- c("Dim1", "Dim2")

  eig_positive <- pmax(0, as.numeric(pcoa$eig))
  eig_sum <- sum(eig_positive)
  var1 <- if (eig_sum > 0) 100 * eig_positive[1] / eig_sum else 0
  var2 <- if (eig_sum > 0 && length(eig_positive) >= 2L) 100 * eig_positive[2] / eig_sum else 0

  n_distinct_xy <- nrow(unique(as.data.frame(XY[, 1:2, drop = FALSE])))
  k <- min(N_CLUSTERS, n_distinct_xy)
  if (k < 2L) stop("Klastrovanie nie je mozne - slova maju totozne pozicie.")

  set.seed(RANDOM_SEED)
  kfit <- stats::kmeans(XY[, 1:2, drop = FALSE], centers = k, nstart = 60L, iter.max = 100L)

  node_df <- data.frame(
    Termin = sel,
    Pocet_publikacii = as.integer(count),
    Podiel_percent = round(100 * count / nrow(M), 2),
    Dim1 = as.numeric(XY[, 1]),
    Dim2 = as.numeric(XY[, 2]),
    Klaster_ID = as.integer(kfit$cluster),
    stringsAsFactors = FALSE
  )

  node_df$Pocet_spoluvyskytov <- as.integer(rowSums(cooc) - diag(cooc))
  node_df$Pocet_partnerov <- as.integer(rowSums(cooc > 0L) - 1L)
  node_df$Poradie_frekvencia <- seq_len(nrow(node_df))
  label_n <- min(MAX_LABELS, nrow(node_df))
  node_df$Popis_graf <- ifelse(node_df$Poradie_frekvencia <= label_n, node_df$Termin, "")

  if (k == 2L) {
    base_colors <- c(BLUE, RED)
  } else {
    base_colors <- grDevices::colorRampPalette(c(BLUE, "#7856C9", RED))(k)
  }

  ellipse_list <- lapply(split(node_df, node_df$Klaster_ID), make_ellipse,
                         confidence = ELLIPSE_LEVEL)
  ellipse_list <- Filter(Negate(is.null), ellipse_list)
  ellipse_df <- if (length(ellipse_list)) do.call(rbind, ellipse_list) else NULL

  # ______________________________
  # EXCEL
  # ______________________________

  pair_idx <- which(upper.tri(cooc) & cooc > 0, arr.ind = TRUE)
  if (nrow(pair_idx)) {
    edges <- data.frame(
      Slovo_1 = rownames(cooc)[pair_idx[, 1]],
      Slovo_2 = colnames(cooc)[pair_idx[, 2]],
      Spolocne_publikacie = as.integer(cooc[pair_idx]),
      stringsAsFactors = FALSE
    )
    edges <- edges[order(-edges$Spolocne_publikacie, edges$Slovo_1, edges$Slovo_2), , drop = FALSE]
  } else {
    edges <- data.frame(Slovo_1 = character(), Slovo_2 = character(),
                        Spolocne_publikacie = integer())
  }

  cluster_summary <- do.call(rbind, lapply(split(node_df, node_df$Klaster_ID), function(g) {
    ix <- order(-g$Pocet_publikacii, g$Termin)
    data.frame(
      Klaster_ID = g$Klaster_ID[1],
      Pocet_slov = nrow(g),
      Sucet_frekvencii = sum(g$Pocet_publikacii),
      Najcastejsie_slova = paste(head(g$Termin[ix], 12L), collapse = "; "),
      Farba_HEX = base_colors[g$Klaster_ID[1]],
      stringsAsFactors = FALSE
    )
  }))
  rownames(cluster_summary) <- NULL

  method_table <- data.frame(
    Ukazovatel = c(
      "Databaza / Database", "Vstupny subor / Input file", "Obdobie / Period",
      "Importovane zaznamy / Imported records", "Odstranene duplicity UT / Removed UT duplicates",
      "Dokumenty s klucovymi slovami / Documents with keywords", "Zdroj slov / Keyword source",
      "Minimalna frekvencia / Minimum frequency", "Pocet slov / Number of terms",
      "Pocet popiskov / Number of labels", "Pocet klastrov / Number of clusters",
      "Projekcia / Projection", "Podobnost / Similarity", "Klastrovanie / Clustering",
      "Dimenzia 1 (%)", "Dimenzia 2 (%)", "Elipsy / Ellipses",
      "Terminologia / Terminology", "Datum / Date"
    ),
    Hodnota = c(
      "Web of Science", basename(input_file), period_text,
      n_import, n_duplicates, n_docs_with_terms, mode, actual_min_freq, nrow(node_df),
      sum(nzchar(node_df$Popis_graf)), k,
      "PCoA (principal coordinates analysis)",
      "Cosine similarity; distance = sqrt(2-2*cos)",
      "K-means, nstart=60, first two PCoA dimensions",
      round(var1, 2), round(var2, 2),
      paste0(round(100 * ELLIPSE_LEVEL), "% descriptive normal ellipses"),
      "Original Web of Science keywords; no thematic translation or filtering",
      as.character(Sys.Date())
    ),
    stringsAsFactors = FALSE
  )

  cooc_export <- data.frame(Termin = rownames(cooc), as.data.frame(cooc, check.names = FALSE),
                            check.names = FALSE)

  wb <- openxlsx::createWorkbook(creator = "Bibliometria WoS")
  sheets <- list(
    "Metodika" = method_table,
    "Klastre" = cluster_summary,
    "Slova_a_suradnice" = node_df,
    "Spoluvyskyt_dvojic" = edges,
    "Matica_spoluvyskytu" = cooc_export,
    "Vsetky_slovne_frekvencie" = all_freq_df
  )

  hstyle <- openxlsx::createStyle(
    fontName = FONT, fontSize = 11, fontColour = "#FFFFFF",
    textDecoration = "bold", fgFill = "#163D72", wrapText = TRUE,
    valign = "center"
  )

  for (sh in names(sheets)) {
    d <- sheets[[sh]]
    openxlsx::addWorksheet(wb, sh, gridLines = FALSE)
    openxlsx::writeData(wb, sh, d, keepNA = FALSE)
    openxlsx::addStyle(wb, sh, hstyle, rows = 1L,
                       cols = seq_len(ncol(d)), gridExpand = TRUE)
    openxlsx::setRowHeights(wb, sh, rows = 1L, heights = 32)
    openxlsx::setColWidths(wb, sh, cols = seq_len(ncol(d)), widths = 20)
    openxlsx::freezePane(wb, sh, firstRow = TRUE)
    if (nrow(d) && sh != "Matica_spoluvyskytu") {
      openxlsx::addFilter(wb, sh, rows = 1L, cols = seq_len(ncol(d)))
    }
  }

  openxlsx::setColWidths(wb, "Metodika", cols = 1:2, widths = c(52, 90))
  openxlsx::setColWidths(wb, "Klastre", cols = 4, widths = 100)
  openxlsx::setColWidths(wb, "Slova_a_suradnice", cols = 1, widths = 48)
  openxlsx::setColWidths(wb, "Spoluvyskyt_dvojic", cols = 1:2, widths = c(42, 42))
  openxlsx::setColWidths(wb, "Vsetky_slovne_frekvencie", cols = 1, widths = 48)
  openxlsx::saveWorkbook(wb, xlsx_file, overwrite = TRUE)

  # ______________________________
  # GRAF - ROVNAKY DIZAJN PRE SK A EN
  # ______________________________

  make_plot <- function(language = c("SK", "EN")) {
    language <- match.arg(language)
    plot_nodes <- node_df
    plot_nodes$Klaster <- factor(
      if (language == "SK") paste("Klaster", plot_nodes$Klaster_ID) else paste("Cluster", plot_nodes$Klaster_ID),
      levels = if (language == "SK") paste("Klaster", seq_len(k)) else paste("Cluster", seq_len(k))
    )

    plot_ellipse <- ellipse_df
    if (!is.null(plot_ellipse)) {
      plot_ellipse$Klaster <- factor(
        if (language == "SK") paste("Klaster", plot_ellipse$Klaster_ID) else paste("Cluster", plot_ellipse$Klaster_ID),
        levels = levels(plot_nodes$Klaster)
      )
    }

    colors <- setNames(base_colors, levels(plot_nodes$Klaster))

    if (language == "SK") {
      title_text <- "Tematické klastre kľúčových slov"
      subtitle_text <- paste0("Web of Science | ", period_text, " | ", nrow(node_df),
                              " kľúčových slov | ", k, " klastre")
      x_text <- sprintf("Dimenzia 1 (%.1f %%)", var1)
      y_text <- sprintf("Dimenzia 2 (%.1f %%)", var2)
      caption_text <- paste0(
        "Zdroj: WoS (", mode, "). PCoA na zaklade kosinovej podobnosti slov; ",
        "k-means v 2D; elipsy: ", round(100 * ELLIPSE_LEVEL),
        " %; veľkosť bodu = počet publikácií."
      )
    } else {
      title_text <- "Thematic clusters of keywords"
      subtitle_text <- paste0("Web of Science | ", period_text, " | ", nrow(node_df),
                              " keywords | ", k, " clusters")
      x_text <- sprintf("Dimension 1 (%.1f %%)", var1)
      y_text <- sprintf("Dimension 2 (%.1f %%)", var2)
      caption_text <- paste0(
        "Source: WoS (", mode, "). PCoA based on cosine similarity of terms; ",
        "k-means in 2D; ellipses: ", round(100 * ELLIPSE_LEVEL),
        "%; point size = number of publications."
      )
    }

    gg <- ggplot2::ggplot()

    if (!is.null(plot_ellipse)) {
      gg <- gg + ggplot2::geom_polygon(
        data = plot_ellipse,
        ggplot2::aes(x = Dim1, y = Dim2, group = Klaster,
                     colour = Klaster, fill = Klaster),
        linewidth = 0.8, alpha = 0.10, show.legend = FALSE
      )
    }

    gg <- gg +
      ggplot2::geom_hline(yintercept = 0, linetype = "dashed",
                          colour = "#66717E", linewidth = 0.35) +
      ggplot2::geom_vline(xintercept = 0, linetype = "dashed",
                          colour = "#66717E", linewidth = 0.35) +
      ggplot2::geom_point(
        data = plot_nodes,
        ggplot2::aes(x = Dim1, y = Dim2, fill = Klaster,
                     shape = Klaster, size = Pocet_publikacii),
        colour = "white", stroke = 0.55, alpha = 0.96
      ) +
      ggplot2::scale_colour_manual(values = colors, drop = FALSE) +
      ggplot2::scale_fill_manual(values = colors, drop = FALSE) +
      ggplot2::scale_shape_manual(values = rep(c(21, 24, 22, 23, 25), length.out = k), drop = FALSE) +
      ggplot2::scale_size_continuous(range = c(2.4, 5.6), guide = "none") +
      ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = 0.14)) +
      ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = 0.13)) +
      ggplot2::labs(
        title = title_text, subtitle = subtitle_text,
        x = x_text, y = y_text,
        fill = if (language == "SK") "Tematické klastre" else "Thematic clusters",
        shape = if (language == "SK") "Tematické klastre" else "Thematic clusters",
        caption = caption_text
      ) +
      ggplot2::theme_bw(base_family = FONT, base_size = FONT_SIZE) +
      ggplot2::theme(
        plot.background = ggplot2::element_rect(fill = "white", colour = NA),
        panel.background = ggplot2::element_rect(fill = "white", colour = NA),
        panel.grid.major = ggplot2::element_line(colour = GRID, linewidth = 0.22),
        panel.grid.minor = ggplot2::element_blank(),
        panel.border = ggplot2::element_rect(colour = "#B7C2D0", fill = NA, linewidth = 0.42),
        plot.title = ggplot2::element_text(face = "bold", hjust = 0.5,
                                           colour = INK, size = 13),
        plot.subtitle = ggplot2::element_text(hjust = 0.5,
                                              colour = "#526277", size = 10.5),
        axis.title = ggplot2::element_text(face = "bold", colour = INK),
        axis.text = ggplot2::element_text(colour = "#36445A"),
        legend.position = "top", legend.title = ggplot2::element_blank(),
        legend.direction = "horizontal",
        plot.caption = ggplot2::element_text(hjust = 0, size = 8.8, colour = "#526277"),
        plot.margin = ggplot2::margin(18, 30, 18, 24)
      )

    labels <- plot_nodes[nzchar(plot_nodes$Popis_graf), , drop = FALSE]

    if (requireNamespace("ggrepel", quietly = TRUE)) {
      gg <- gg + ggrepel::geom_text_repel(
        data = labels,
        ggplot2::aes(x = Dim1, y = Dim2, label = Popis_graf, colour = Klaster),
        family = FONT, size = 3.05, fontface = "plain",
        box.padding = 0.20, point.padding = 0.11,
        min.segment.length = 0, segment.colour = "#A0ADBC",
        max.overlaps = Inf, seed = RANDOM_SEED, max.time = 8,
        show.legend = FALSE
      )
    } else {
      gg <- gg + ggplot2::geom_text(
        data = labels,
        ggplot2::aes(x = Dim1, y = Dim2, label = Popis_graf, colour = Klaster),
        family = FONT, size = 2.85, vjust = -0.75,
        check_overlap = TRUE, show.legend = FALSE
      )
    }

    gg
  }

  # ______________________________
  # EXPORT 4K PNG
  # ______________________________

  save_png <- function(plot, filename) {
    params <- list(
      filename = filename, width = FIG_WIDTH, height = FIG_HEIGHT,
      units = "px", res = FIG_DPI, bg = "white"
    )
    if (isTRUE(capabilities("cairo"))) params$type <- "cairo"

    opened <- try(do.call(grDevices::png, params), silent = TRUE)
    if (inherits(opened, "try-error")) {
      params$type <- NULL
      do.call(grDevices::png, params)
    }

    on.exit(grDevices::dev.off(), add = TRUE)
    print(plot)
  }

  save_png(make_plot("SK"), png_file_sk)
  save_png(make_plot("EN"), png_file_en)

  message("==============================================================")
  message("HOTOVO - FAKTOROVA MAPA KLASTROV KLUCOVYCH SLOV")
  message("SK graf: ", png_file_sk)
  message("EN graf: ", png_file_en)
  message("Excel: ", xlsx_file)
  message("Slov v grafe: ", nrow(node_df), "; popiskov: ", sum(nzchar(node_df$Popis_graf)))
  message("Dim1=", round(var1, 1), " %; Dim2=", round(var2, 1), " %")
  message("==============================================================")
})
