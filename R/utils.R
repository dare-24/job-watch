# Shared helpers --------------------------------------------------------------

`%||%` <- function(x, y) if (is.null(x) || length(x) == 0) y else x

# Identify yourself honestly. Override in your own script if you like:
#   options(jobwatch.user_agent = "job-watch/1.0 (you@example.com)")
jobwatch_ua <- function() {
  getOption("jobwatch.user_agent", "job-watch/1.0 (personal job monitor)")
}

# One place for request defaults: user agent, timeout, polite throttle, retry.
job_request <- function(url, ua = jobwatch_ua()) {
  httr2::request(url) |>
    httr2::req_user_agent(ua) |>
    httr2::req_timeout(30) |>
    httr2::req_throttle(rate = getOption("jobwatch.requests_per_sec", 1)) |>
    httr2::req_retry(max_tries = 2)
}

# Some boards reject non-browser user agents.
BROWSER_UA <- paste(
  "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36",
  "(KHTML, like Gecko) Chrome/121.0.0.0 Safari/537.36"
)

empty_jobs <- function() tibble::tibble(title = character(), href = character())

# Standard tidy-up every fetcher ends with.
finalize_jobs <- function(df) {
  if (is.null(df) || nrow(df) == 0) return(empty_jobs())
  df |>
    dplyr::mutate(
      title = stringr::str_squish(as.character(title)),
      href  = as.character(href)
    ) |>
    dplyr::filter(!is.na(title), title != "", !is.na(href), href != "") |>
    dplyr::distinct(href, .keep_all = TRUE)
}

# Turn every <a> inside an HTML document into a title/href table.
links_from_html <- function(html, base_url, css = NULL) {
  scope <- html
  if (!is.null(css) && !is.na(css) && nzchar(css)) {
    nodes <- rvest::html_elements(html, css)
    if (length(nodes) > 0) scope <- nodes
  }
  a <- rvest::html_elements(scope, "a")
  tibble::tibble(
    title = stringr::str_squish(rvest::html_text2(a)),
    href  = rvest::html_attr(a, "href")
  ) |>
    dplyr::filter(!is.na(href), href != "") |>
    dplyr::filter(!stringr::str_detect(stringr::str_to_lower(href),
                                       "^(javascript:|mailto:|tel:|#)")) |>
    dplyr::mutate(href = rvest::url_absolute(href, base_url))
}

# Strip tracking query strings/fragments so the same job always has the same key.
# Hirebridge keeps its cid/jid params because they ARE the job id.
normalize_href <- function(x) {
  x <- stringr::str_squish(x)
  x <- sub("#.*$", "", x)

  is_hb <- stringr::str_detect(x, "(?i)recruit\\.hirebridge\\.com/.*/JobDetails\\.aspx")
  cid <- stringr::str_match(x, "(?i)[?&]cid=([^&]+)")[, 2]
  jid <- stringr::str_match(x, "(?i)[?&]jid=([^&]+)")[, 2]

  # UltiPro also uses a query param as the job id
  is_ulti <- stringr::str_detect(x, "(?i)ultipro\\.com/.*/OpportunityDetail")
  opp <- stringr::str_match(x, "(?i)[?&]opportunityId=([^&]+)")[, 2]

  x <- dplyr::case_when(
    is_hb & !is.na(jid) ~ paste0(
      "https://recruit.hirebridge.com/v3/Jobs/JobDetails.aspx?cid=", cid, "&jid=", jid
    ),
    is_ulti & !is.na(opp) ~ paste0(sub("\\?.*$", "", x), "?opportunityId=", opp),
    TRUE ~ sub("\\?.*$", "", x)
  )

  sub("/+$", "", x)
}
