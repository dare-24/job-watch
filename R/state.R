# Track what has been seen across runs ----------------------------------------
# For each target, three small .rds files live under `state_dir`, keyed by a
# hash of the URL:
#   jobs/<hash>.rds        the last successful snapshot
#   first_seen/<hash>.rds  every href ever seen, with the date it first appeared
#   hash/<hash>.rds        page-text hash (generic HTML pages only)
#
# A job is "new" only if its href has NEVER been seen before. A page that fails
# to load or comes back partial can't make old jobs reappear as new.

state_path <- function(state_dir, kind, url) {
  dir <- file.path(state_dir, kind)
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  file.path(dir, paste0(digest::digest(url), ".rds"))
}

read_state <- function(path, default) if (file.exists(path)) readRDS(path) else default

empty_registry <- function() tibble::tibble(href = character(), date_first_seen = as.Date(character()))

# Re-key and de-duplicate a registry (keeps the earliest date per href).
collapse_first_seen <- function(df) {
  if (nrow(df) == 0) return(empty_registry())
  df |>
    dplyr::mutate(href = normalize_href(href), date_first_seen = as.Date(date_first_seen)) |>
    dplyr::filter(!is.na(href), nzchar(href)) |>
    dplyr::summarise(
      date_first_seen = if (all(is.na(date_first_seen))) as.Date(NA) else min(date_first_seen, na.rm = TRUE),
      .by = href
    )
}

# Did the visible text of a page change since last run? (generic pages only)
page_changed <- function(url, css, state_dir) {
  path <- state_path(state_dir, "hash", url)
  prev <- read_state(path, NULL)

  txt <- tryCatch({
    html <- job_request(url) |> httr2::req_perform() |> httr2::resp_body_html()
    nodes <- rvest::html_elements(html, css)
    stringr::str_squish(rvest::html_text2(if (length(nodes) > 0) nodes else html))
  }, error = function(e) NA_character_)

  if (is.na(txt)) return(NA)
  h <- digest::digest(paste(txt, collapse = " "), algo = "sha256")
  saveRDS(list(hash = h, checked_at = Sys.time()), path)
  !is.null(prev) && !identical(prev$hash, h)
}

check_target <- function(name, url, css = NA, state_dir = "state", today = Sys.Date()) {
  css <- if (is.na(css) || !nzchar(css)) "main" else css
  platform <- detect_platform(url)

  # ---- fetch ----
  err <- NULL
  current <- tryCatch(fetch_jobs(url, css), error = function(e) {
    err <<- conditionMessage(e)
    NULL
  })
  if (!is.null(err)) message("ERROR for ", name, " -> ", err)

  ok <- !is.null(current) && nrow(current) > 0
  current <- if (ok) {
    current |> dplyr::mutate(href = normalize_href(href)) |> dplyr::distinct(href, .keep_all = TRUE)
  } else {
    empty_jobs()
  }

  # ---- compare to history ----
  jobs_file  <- state_path(state_dir, "jobs", url)
  first_file <- state_path(state_dir, "first_seen", url)

  previous <- read_state(jobs_file, empty_jobs())
  registry <- collapse_first_seen(read_state(first_file, empty_registry()))

  if (ok) {
    new     <- dplyr::anti_join(current, registry, by = "href") |> dplyr::select(title, href)
    removed <- previous |>
      dplyr::mutate(href = normalize_href(href)) |>
      dplyr::anti_join(current, by = "href") |>
      dplyr::select(dplyr::any_of(c("title", "href")))

    registry <- dplyr::bind_rows(
      registry,
      tibble::tibble(href = new$href, date_first_seen = today)
    ) |> collapse_first_seen()
    saveRDS(registry, first_file)

    current <- dplyr::left_join(current, registry, by = "href")
    saveRDS(current, jobs_file)  # only overwrite the snapshot on success
  } else {
    new <- removed <- empty_jobs()
  }

  summary <- tibble::tibble(
    checked_at    = Sys.time(),
    company       = name,
    platform      = platform,
    url           = url,
    page_changed  = if (platform == "generic") page_changed(url, css, state_dir) else NA,
    n_current     = if (ok) nrow(current) else NA_integer_,
    n_previous    = nrow(previous),
    n_new         = nrow(new),
    n_removed     = nrow(removed),
    fetch_errored = !is.null(err),
    empty_result  = !ok && is.null(err)
  )

  list(summary = summary, current = current, new = new, removed = removed)
}

# Run every target. `targets` needs columns name, url, and optionally css/category.
run_all <- function(targets, state_dir = "state") {
  if (!"css" %in% names(targets)) targets$css <- NA_character_
  if (!"category" %in% names(targets)) targets$category <- NA_character_

  results <- purrr::pmap(
    list(targets$name, targets$url, targets$css),
    \(name, url, css) check_target(name, url, css, state_dir = state_dir)
  )

  tag <- function(part) {
    purrr::map2(results, seq_along(results), \(r, i) {
      r[[part]] |> dplyr::mutate(company = targets$name[[i]], category = targets$category[[i]])
    }) |> dplyr::bind_rows()
  }

  list(
    summaries = dplyr::bind_rows(purrr::map(results, "summary")),
    current   = tag("current"),
    new       = tag("new"),
    removed   = tag("removed")
  )
}
