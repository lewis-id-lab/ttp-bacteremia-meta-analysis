## Forest plots that pair a table with posterior densities, in the style of JAMA Network Open.
## Each row shows the number of studies and effect sizes, the pooled OR with its 95% credible
## interval, the posterior probability of harm, and the full posterior density of the pooled OR.
##
## Source after loading ggplot2, patchwork and dplyr:  source("R/forest_density.R")
##
##   rows <- bind_rows(
##     fd_header("Pathogen class"),
##     fd_row("Overall", fit = fits$fit_base, bold = TRUE),
##     fd_row("Gram-negative", fit = fits$fit_gram_neg))
##   forest_density(list(rows))                      # one panel
##   forest_density(list(rows_a, rows_b))            # panels A and B, aligned

if (!exists("jama_pal")) source("R/theme_jama.R")

#' One data row. Pass a brmsfit (pooled model with an intercept) or the log-OR draws directly.
fd_row <- function(label, fit = NULL, logOR = NULL, k = NA, n = NA, indent = 1, bold = FALSE) {
  if (!is.null(fit)) {
    logOR <- posterior::as_draws_df(fit)$b_Intercept
    k <- dplyr::n_distinct(fit$data$study_id)
    n <- nrow(fit$data)
  }
  tibble::tibble(label = label, header = FALSE, indent = indent, bold = bold, k = k, n = n,
                 draws = list(as.numeric(logOR)))
}

#' A bold heading row without a density.
fd_header <- function(label) {
  tibble::tibble(label = label, header = TRUE, indent = 0, bold = TRUE, k = NA_real_, n = NA_real_,
                 draws = list(NULL))
}

.fd_pct <- function(p) ifelse(p > 0.999, ">99.9", ifelse(p < 0.001, "<0.1", sprintf("%.1f", 100 * p)))

.fd_prepare <- function(rows, xlim, ref) {
  rows <- dplyr::mutate(rows, y = rev(seq_len(dplyr::n())))
  is_data <- !rows$header
  rows$or_txt <- NA_character_; rows$p_txt <- NA_character_
  for (i in which(is_data)) {
    d <- rows$draws[[i]]
    q <- stats::quantile(exp(d), c(0.025, 0.5, 0.975))
    rows$or_txt[i] <- sprintf("%.2f (%.2f-%.2f)", q[2], q[1], q[3])
    rows$p_txt[i]  <- .fd_pct(mean(d > 0))
  }
  # Posterior densities on the log scale, drawn on a log axis. All rows share one scale, so a wider
  # (less certain) posterior is lower, as in the JAMA figures.
  grid <- seq(log(xlim[1]), log(xlim[2]), length.out = 400)
  dens <- lapply(which(is_data), function(i) {
    d <- stats::density(rows$draws[[i]], from = grid[1], to = grid[length(grid)], n = length(grid))
    tibble::tibble(i = i, y0 = rows$y[i], x = exp(d$x), dens = d$y, bold = rows$bold[i])
  }) |> dplyr::bind_rows()
  dens$h <- 0.85 * dens$dens / max(dens$dens)
  ints <- dplyr::bind_rows(lapply(which(is_data), function(i) {
    q <- stats::quantile(exp(rows$draws[[i]]), c(0.025, 0.5, 0.975))
    tibble::tibble(y = rows$y[i], lo = max(q[1], xlim[1]), med = q[2], hi = min(q[3], xlim[2]),
                   bold = rows$bold[i])
  }))
  refq <- if (!is.null(ref) && ref <= nrow(rows) && !rows$header[ref])
    stats::quantile(exp(rows$draws[[ref]]), c(0.025, 0.975)) else NULL
  list(rows = rows, dens = dens, ints = ints, refq = refq)
}

.fd_table <- function(p, tag) {
  rows <- p$rows; top <- nrow(rows) + 1.1
  col_x <- c(k = 0.51, n = 0.61, p = 0.74, or = 0.995)
  heads <- tibble::tibble(
    x = unname(col_x), hjust = c(0.5, 0.5, 0.5, 1),
    lab = c("Studies,\nNo.", "Effect\nsizes, No.", "Probability\nof harm\n(OR >1), %", "OR (95% CrI)"))
  d <- dplyr::filter(rows, !header)
  ggplot2::ggplot() +
    ggplot2::geom_text(data = rows, ggplot2::aes(x = 0.01 + 0.035 * indent, y = y, label = label,
                       fontface = ifelse(bold, "bold", "plain")), hjust = 0, size = 3.1,
                       colour = jama_pal[["ink"]]) +
    ggplot2::geom_text(data = d, ggplot2::aes(x = col_x[["k"]], y = y, label = k), size = 3.1,
                       colour = jama_pal[["ink"]]) +
    ggplot2::geom_text(data = d, ggplot2::aes(x = col_x[["n"]], y = y, label = n), size = 3.1,
                       colour = jama_pal[["ink"]]) +
    ggplot2::geom_text(data = d, ggplot2::aes(x = col_x[["p"]], y = y, label = p_txt), size = 3.1,
                       colour = jama_pal[["ink"]]) +
    ggplot2::geom_text(data = d, ggplot2::aes(x = col_x[["or"]], y = y, label = or_txt), size = 3.1,
                       hjust = 1, colour = jama_pal[["ink"]]) +
    ggplot2::geom_text(data = heads, ggplot2::aes(x = x, y = top, label = lab, hjust = hjust),
                       size = 3, fontface = "bold", vjust = 0, lineheight = 0.9,
                       colour = jama_pal[["ink"]]) +
    ggplot2::geom_hline(yintercept = top - 0.1, linewidth = 0.3, colour = jama_pal[["ink"]]) +
    ggplot2::scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    ggplot2::scale_y_continuous(limits = c(0.3, top + 1.6), expand = c(0, 0)) +
    ggplot2::labs(tag = tag, x = NULL, y = NULL) +
    ggplot2::theme_void(base_family = "Helvetica") +
    ggplot2::theme(plot.tag = ggplot2::element_text(face = "bold", size = 10),
                   plot.tag.position = c(0.005, 0.99), plot.margin = ggplot2::margin(2, 2, 2, 6))
}

.fd_density <- function(p, xlim, breaks, last) {
  rows <- p$rows; top <- nrow(rows) + 1.1
  g <- ggplot2::ggplot()
  if (!is.null(p$refq))
    g <- g + ggplot2::geom_vline(xintercept = unname(p$refq), linetype = "dashed", linewidth = 0.3,
                                 colour = jama_pal[["grey"]])
  g <- g +
    ggplot2::geom_vline(xintercept = 1, linewidth = 0.3, colour = jama_pal[["ink"]]) +
    ggplot2::geom_polygon(data = p$dens,
                          ggplot2::aes(x = x, y = y0 + h, group = i, fill = bold),
                          alpha = 0.8, colour = NA) +
    ggplot2::geom_polygon(data = dplyr::mutate(p$dens, h = 0), ggplot2::aes(x = x, y = y0, group = i),
                          fill = NA) +
    ggplot2::geom_segment(data = p$ints, ggplot2::aes(x = lo, xend = hi, y = y, yend = y), linewidth = 0.8,
                          colour = jama_pal[["ink"]]) +
    ggplot2::geom_point(data = p$ints, ggplot2::aes(x = med, y = y), size = 1.6,
                        colour = jama_pal[["ink"]]) +
    ggplot2::scale_fill_manual(values = c(`FALSE` = jama_pal[["mist"]], `TRUE` = jama_pal[["slate"]]),
                               guide = "none") +
    ggplot2::scale_x_log10(breaks = breaks, labels = breaks, expand = c(0, 0)) +
    ggplot2::scale_y_continuous(limits = c(0.3, top + 1.6), expand = c(0, 0)) +
    ggplot2::coord_cartesian(xlim = xlim) +
    ggplot2::labs(x = if (last) "OR (95% CrI), short vs long TTP" else NULL, y = NULL) +
    ggplot2::theme_minimal(base_size = 9, base_family = "Helvetica") +
    ggplot2::theme(panel.grid = ggplot2::element_blank(), axis.text.y = ggplot2::element_blank(),
                   axis.title.y = ggplot2::element_blank(), axis.line.x = ggplot2::element_line(linewidth = 0.3),
                   axis.ticks.x = ggplot2::element_line(linewidth = 0.3),
                   axis.title.x = ggplot2::element_text(face = "bold", size = 8.5),
                   plot.margin = ggplot2::margin(2, 6, 2, 2))
  if (!last) g <- g + ggplot2::theme(axis.title.x = ggplot2::element_blank())
  g
}

#' Draw one or more aligned panels. `panels` is a list of row tibbles (from fd_row/fd_header).
#' `ref` is the index of the row whose 95% CrI is drawn as dashed vertical lines (default: first data row).
forest_density <- function(panels, xlim = c(0.5, 8), breaks = c(0.5, 1, 2, 4, 8), tags = NULL,
                           widths = c(2.3, 1)) {
  if (inherits(panels, "data.frame")) panels <- list(panels)
  if (is.null(tags)) tags <- if (length(panels) > 1) LETTERS[seq_along(panels)] else rep(NA_character_, 1)
  plots <- list(); heights <- numeric()
  for (j in seq_along(panels)) {
    ref <- which(!panels[[j]]$header)[1]
    p <- .fd_prepare(panels[[j]], xlim, ref)
    last <- j == length(panels)
    plots <- c(plots, list(.fd_table(p, if (is.na(tags[j])) NULL else tags[j]),
                           .fd_density(p, xlim, breaks, last)))
    heights <- c(heights, nrow(panels[[j]]) + 2.9)
  }
  patchwork::wrap_plots(plots, ncol = 2, widths = widths, heights = heights)
}

#' Height in inches for a figure with these panels (about 0.2 in per row plus headings and axis).
forest_density_height <- function(panels) {
  if (inherits(panels, "data.frame")) panels <- list(panels)
  0.4 + sum(vapply(panels, function(r) 0.6 + 0.2 * nrow(r), 0))
}
