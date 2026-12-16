# Sort job titles into tiers with ordered regex rules -------------------------
# `rules` is a named list of regexes. The FIRST matching rule wins, so put the
# specific rules before the broad ones. Titles that match `exclude_re` become
# "Ignore"; titles that match nothing become "For Review".

classify_titles <- function(titles, rules, exclude_re = NULL,
                            default = "For Review", ignore = "Ignore") {
  titles <- dplyr::coalesce(as.character(titles), "")
  tier <- rep(NA_character_, length(titles))

  if (!is.null(exclude_re)) tier[stringr::str_detect(titles, exclude_re)] <- ignore

  for (nm in names(rules)) {
    hit <- is.na(tier) & stringr::str_detect(titles, rules[[nm]])
    tier[hit] <- nm
  }

  tier[is.na(tier)] <- default
  factor(tier, levels = c(names(rules), default, ignore))
}

add_tier <- function(df, rules = TIER_RULES, exclude_re = EXCLUDE_RE) {
  df |> dplyr::mutate(tier = classify_titles(title, rules, exclude_re))
}

# Helper for building one big case-insensitive alternation from pieces.
regex_any <- function(..., word_boundary = FALSE) {
  body <- paste(c(...), collapse = "|")
  if (word_boundary) body <- paste0("\\b(?:", body, ")\\b")
  paste0("(?i)(?:", body, ")")
}
