## Study-level forest plots for the supplement, in the style of the JAMA Network Open eFigures:
## one row per effect size (events/total in each TTP group, OR with 95% CI), grouped by a
## subgroup, with a Bayesian pooled row (diamond) per subgroup and an overall row.
##
## Source after loading tidyverse, brms and patchwork:  source("R/forest_study.R")
##
##   forest_study(es_mort, group = "pathogen_class",
##                labels = c(gram_negative = "Gram-negative", gram_positive = "Gram-positive"),
##                group_fits = list(gram_negative = fit_neg, gram_positive = fit_pos),
##                overall_fit = fits$fit_base)

if (!exists("jama_pal")) source("R/theme_jama.R")

#' "Peralta2006" -> "Peralta 2006"; several effect sizes from one study get a, b, c.
fs_study_label <- function(es) {
  base <- sub("^([A-Za-z\u00c0-\u017f'\\-]+?)(\\d{4}.*)$", "\\1 \\2", es$study_id, perl = TRUE)
  n <- ave(seq_along(base), es$study_id, FUN = length)
  idx <- ave(seq_along(base), es$study_id, FUN = seq_along)
  ifelse(n > 1, paste0(base, letters[idx]), base)
}

fs_counts <- function(e, n) ifelse(is.na(e) | is.na(n), "\u2013", sprintf("%d/%d", as.integer(e), as.integer(n)))

#' Draw the forest. `group_fits` is a named list of brmsfit (names match values of `group`);
#' a subgroup without a fit gets no pooled row. `overall_fit` gives the bottom row.
forest_study <- function(es, group, labels, group_fits = list(), overall_fit = NULL,
                         xlim = c(0.1, 20), breaks = c(0.1, 0.25, 0.5, 1, 2, 4, 10)) {
  es <- es |> dplyr::mutate(.lab = fs_study_label(es)) |>
    dplyr::mutate(or = exp(yi), lo = exp(yi - 1.96 * sei), hi = exp(yi + 1.96 * sei), w = 1 / sei^2)
  rows <- list()
  for (g in names(labels)) {
    d <- dplyr::filter(es, .data[[group]] %in% g)
    if (!nrow(d)) next
    rows[[length(rows) + 1]] <- tibble::tibble(type = "header", label = labels[[g]], a = NA_character_,
                                               b = NA_character_, or = NA_real_, lo = NA_real_, hi = NA_real_,
                                               w = NA_real_, bold = TRUE)
    rows[[length(rows) + 1]] <- d |> dplyr::arrange(.lab) |>
      dplyr::transmute(type = "study", label = .lab, a = fs_counts(events_short_ttp, n_short_ttp),
                       b = fs_counts(events_long_ttp, n_long_ttp), or, lo, hi, w, bold = FALSE)
    if (!is.null(group_fits[[g]])) {
      f <- group_fits[[g]]; q <- stats::quantile(exp(posterior::as_draws_df(f)$b_Intercept), c(0.025, 0.5, 0.975))
      rows[[length(rows) + 1]] <- tibble::tibble(type = "pooled", label = "Pooled (Bayesian)", a = NA_character_,
                                                 b = NA_character_, or = q[[2]], lo = q[[1]], hi = q[[3]],
                                                 w = NA_real_, bold = TRUE)
    }
  }
  if (!is.null(overall_fit)) {
    q <- stats::quantile(exp(posterior::as_draws_df(overall_fit)$b_Intercept), c(0.025, 0.5, 0.975))
    rows[[length(rows) + 1]] <- tibble::tibble(type = "pooled", label = "Overall (Bayesian)", a = NA_character_,
                                               b = NA_character_, or = q[[2]], lo = q[[1]], hi = q[[3]],
                                               w = NA_real_, bold = TRUE)
  }
  r <- dplyr::bind_rows(rows) |> dplyr::mutate(y = rev(seq_len(dplyr::n())),
    ci = ifelse(type == "header", "", sprintf("%.2f [%.2f; %.2f]", or, lo, hi)))
  top <- nrow(r) + 1.2
  txt <- 2.7
  heads <- tibble::tibble(x = c(0.40, 0.58, 0.99), hjust = c(0.5, 0.5, 1),
                          lab = c("Short TTP\nevents/total", "Long TTP\nevents/total", "OR [95% CI]"))
  tbl <- ggplot2::ggplot(r) +
    ggplot2::geom_text(ggplot2::aes(x = 0.01 + ifelse(type == "study", 0.025, 0), y = y, label = label,
                                    fontface = ifelse(bold, "bold", "plain")), hjust = 0, size = txt,
                       colour = jama_pal[["ink"]]) +
    ggplot2::geom_text(ggplot2::aes(x = 0.40, y = y, label = a), size = txt, colour = jama_pal[["ink"]], na.rm = TRUE) +
    ggplot2::geom_text(ggplot2::aes(x = 0.58, y = y, label = b), size = txt, colour = jama_pal[["ink"]], na.rm = TRUE) +
    ggplot2::geom_text(ggplot2::aes(x = 0.99, y = y, label = ci, fontface = ifelse(bold, "bold", "plain")),
                       hjust = 1, size = txt, colour = jama_pal[["ink"]]) +
    ggplot2::geom_text(data = heads, ggplot2::aes(x = x, y = top, label = lab, hjust = hjust), size = 2.8,
                       fontface = "bold", vjust = 0, lineheight = 0.9, colour = jama_pal[["ink"]]) +
    ggplot2::geom_hline(yintercept = top - 0.1, linewidth = 0.3) +
    ggplot2::scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    ggplot2::scale_y_continuous(limits = c(0.3, top + 1.5), expand = c(0, 0)) +
    ggplot2::theme_void(base_family = "Helvetica") + ggplot2::theme(plot.margin = ggplot2::margin(2, 2, 2, 4))
  st <- dplyr::filter(r, type == "study"); pl <- dplyr::filter(r, type == "pooled")
  diam <- dplyr::bind_rows(lapply(seq_len(nrow(pl)), function(i)
    tibble::tibble(i = i, x = c(pl$lo[i], pl$or[i], pl$hi[i], pl$or[i]),
                   y = pl$y[i] + c(0, 0.32, 0, -0.32))))
  plt <- ggplot2::ggplot() +
    ggplot2::geom_vline(xintercept = 1, linewidth = 0.3, colour = jama_pal[["ink"]]) +
    ggplot2::geom_segment(data = st, ggplot2::aes(x = pmax(lo, xlim[1]), xend = pmin(hi, xlim[2]), y = y, yend = y),
                          linewidth = 0.3, colour = jama_pal[["ink"]]) +
    ggplot2::geom_point(data = st, ggplot2::aes(x = pmin(pmax(or, xlim[1]), xlim[2]), y = y, size = w),
                        shape = 15, colour = jama_pal[["steel"]]) +
    ggplot2::geom_polygon(data = diam, ggplot2::aes(x = x, y = y, group = i), fill = jama_pal[["navy"]]) +
    ggplot2::scale_size_continuous(range = c(0.8, 3.2), guide = "none") +
    ggplot2::scale_x_log10(breaks = breaks, labels = breaks, expand = c(0, 0)) +
    ggplot2::scale_y_continuous(limits = c(0.3, top + 1.5), expand = c(0, 0)) +
    ggplot2::coord_cartesian(xlim = xlim) +
    ggplot2::labs(x = "OR (95% CI), short vs long TTP\n(<1, lower mortality with short TTP; >1, higher)", y = NULL) +
    ggplot2::theme_minimal(base_size = 8.5, base_family = "Helvetica") +
    ggplot2::theme(panel.grid = ggplot2::element_blank(), axis.text.y = ggplot2::element_blank(),
                   axis.line.x = ggplot2::element_line(linewidth = 0.3), axis.ticks.x = ggplot2::element_line(linewidth = 0.3),
                   axis.title.x = ggplot2::element_text(size = 7.5), plot.margin = ggplot2::margin(2, 8, 2, 2))
  structure(patchwork::wrap_plots(tbl, plt, widths = c(1.5, 1)), n_rows = nrow(r))
}

#' Figure height in inches for a study-level forest.
forest_study_height <- function(p) 0.9 + 0.155 * attr(p, "n_rows")
