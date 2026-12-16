# --------------- ATS SCRAPING ---------------------------------
# One fetcher per applicant tracking system (ATS) -----------------------------
# Every fetcher takes a careers-page URL and returns a tibble with at least
# `title` and `href`. 
# NOTE: Scraping HTML is iffy; these work best when scraping an ATS' public JSON feed.

# ---------------- Generic HTML (fallback for custom careers pages) ----------------------------

fetch_jobs_generic <- function(url, css = "main",
                               href_keep = "job|jobs|opening|position|gig|/careers/.+") {
  html <- job_request(url) |> httr2::req_perform() |> httr2::resp_body_html()

  junk_titles <- paste0(
    "^(skip to content|skip to main content|greenhouse|hirebridge|sign up for job alerts|",
    "full[- ]?time|part[- ]?time|remote|hybrid|onsite|on[- ]?site)$"
  )

  links_from_html(html, url, css) |>
    dplyr::filter(!is.na(title), title != "") |>
    dplyr::mutate(
      # "Read more" links: use the URL slug as the title instead
      title = dplyr::if_else(
        stringr::str_detect(stringr::str_to_lower(title), "^read more\\b"),
        stringr::str_match(href, "/([^/?#]+)/?$")[, 2] |>
          dplyr::coalesce("Read More") |>
          stringr::str_replace_all("[-_]+", " ") |>
          stringr::str_to_title(),
        title
      )
    ) |>
    dplyr::filter(
      stringr::str_detect(href, stringr::regex(href_keep, ignore_case = TRUE)),
      !stringr::str_detect(href, "/jobs\\?"),
      !stringr::str_detect(stringr::str_to_lower(title), junk_titles),
      !stringr::str_detect(title, "^[A-Za-z .'-]+,\\s?[A-Z]{2}$"),  # bare "City, ST"
      nchar(title) >= 8
    ) |>
    finalize_jobs()
}

# ---------------- Ashby: public posting API ----------------------------------------------------
fetch_jobs_ashby <- function(url, listed_only = TRUE) {
  slug <- sub("^https?://jobs\\.ashbyhq\\.com/([^/?#]+)/?.*$", "\\1", url)
  js <- job_request(paste0("https://api.ashbyhq.com/posting-api/job-board/", slug)) |>
    httr2::req_perform() |> httr2::resp_body_string() |> jsonlite::fromJSON()

  if (NROW(js$jobs) == 0) return(empty_jobs())
  out <- tibble::tibble(title = js$jobs$title, href = js$jobs$jobUrl,
                        is_listed = js$jobs$isListed %||% TRUE)
  if (listed_only) out <- dplyr::filter(out, is_listed %in% TRUE)
  out |> dplyr::select(title, href) |> finalize_jobs()
}

# ---------------- Greenhouse: public boards API ------------------------------------------------
greenhouse_board <- function(url) {
  u <- tolower(url)
  m1 <- stringr::str_match(u, "embed/job_board\\?for=([^&#]+)")[1, 2]
  if (!is.na(m1)) return(m1)
  m2 <- stringr::str_match(u, "(?:job-)?boards(?:\\.eu)?\\.greenhouse\\.io/([^/?#]+)")[1, 2]
  if (!is.na(m2)) return(m2)
  stop("Greenhouse board slug not found in url: ", url)
}

fetch_jobs_greenhouse <- function(url) {
  api <- sprintf("https://boards-api.greenhouse.io/v1/boards/%s/jobs", greenhouse_board(url))
  jobs <- job_request(api, ua = BROWSER_UA) |>
    httr2::req_perform() |> httr2::resp_body_json() |> purrr::pluck("jobs", .default = list())

  tibble::tibble(
    title      = purrr::map_chr(jobs, ~ .x$title %||% NA_character_),
    href       = purrr::map_chr(jobs, ~ .x$absolute_url %||% NA_character_),
    location   = purrr::map_chr(jobs, ~ .x$location$name %||% NA_character_),
    updated_at = purrr::map_chr(jobs, ~ .x$updated_at %||% NA_character_)
  ) |>
    finalize_jobs()
}

# ---------------- Lever (HTML board) -----------------------------------------------------------
fetch_jobs_lever <- function(url) {
  html <- job_request(url) |> httr2::req_perform() |> httr2::resp_body_html()
  links_from_html(html, url) |>
    dplyr::filter(
      stringr::str_detect(href, "^https?://jobs\\.lever\\.co/[^/]+/[^/?#]+"),
      !stringr::str_detect(stringr::str_to_lower(title),
                           "^(apply|learn more|view details|read more)$")
    ) |>
    finalize_jobs()
}

# ---------------- BambooHR: JSON list endpoint -------------------------------------------------
fetch_jobs_bamboohr <- function(url) {
  base <- sub("/careers.*$", "", url)
  js <- job_request(paste0(base, "/careers/list")) |>
    httr2::req_perform() |> httr2::resp_body_string() |> jsonlite::fromJSON()

  if (NROW(js$result) == 0) return(empty_jobs())
  tibble::tibble(
    title = js$result$jobOpeningName,
    href  = paste0(base, "/careers/", js$result$id)
  ) |>
    finalize_jobs()
}

# ---------------- Breezy: public JSON at https://<sub>.breezy.hr/json --------------------------
fetch_jobs_breezy <- function(url) {
  sub_dom <- sub("^https?://([^.]+)\\.breezy\\.hr.*$", "\\1", url)
  js <- job_request(paste0("https://", sub_dom, ".breezy.hr/json")) |>
    httr2::req_perform() |> httr2::resp_body_string() |> jsonlite::fromJSON(flatten = TRUE)

  if (NROW(js) == 0) return(empty_jobs())
  tibble::tibble(title = js$name, href = js$url) |> finalize_jobs()
}

# ---------------- Workable: account JSON (returns US + CA duplicates; distinct() collapses) ----
fetch_jobs_workable <- function(url) {
  slug <- sub("^https?://apply\\.workable\\.com/([^/?#]+).*$", "\\1", url)
  js <- job_request(paste0("https://www.workable.com/api/accounts/", slug)) |>
    httr2::req_perform() |> httr2::resp_body_string() |> jsonlite::fromJSON(flatten = TRUE)

  if (NROW(js$jobs) == 0) return(empty_jobs())
  tibble::tibble(title = js$jobs$title, href = js$jobs$url) |> finalize_jobs()
}

# ---------------- Gusto: server-rendered board; needs browser-like headers ---------------------
fetch_jobs_gusto <- function(url) {
  html <- job_request(url, ua = BROWSER_UA) |>
    httr2::req_headers(
      "Accept" = "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
      "Accept-Language" = "en-US,en;q=0.9",
      "Referer" = "https://jobs.gusto.com/"
    ) |>
    httr2::req_perform() |> httr2::resp_body_html()

  links_from_html(html, url) |>
    dplyr::filter(stringr::str_detect(href, "^https?://jobs\\.gusto\\.com/postings/")) |>
    finalize_jobs()
}

# ---------------- Workday: the CXS JSON endpoint behind myworkdayjobs.com, paginated -----------
fetch_jobs_workday <- function(url, limit = 20, max_pages = 40) {
  u      <- httr2::url_parse(url)
  tenant <- sub("\\..*$", "", u$hostname)
  path   <- sub("^en-[A-Za-z]+/", "", sub("^/+", "", u$path))
  site   <- strsplit(path, "/")[[1]][1]
  if (is.na(site) || !nzchar(site)) stop("Could not parse Workday site from URL: ", url)

  base    <- paste0(u$scheme, "://", u$hostname)
  api_url <- paste0(base, "/wday/cxs/", tenant, "/", site, "/jobs")

  fetch_page <- function(offset) {
    body <- list(appliedFacets = setNames(list(), character()),  # serializes as {}
                 limit = limit, offset = offset, searchText = "")
    job_request(api_url) |>
      httr2::req_headers("Accept" = "application/json", "Origin" = base, "Referer" = url,
                         "X-Requested-With" = "XMLHttpRequest") |>
      httr2::req_body_json(body, auto_unbox = TRUE) |>
      httr2::req_perform() |> httr2::resp_body_string() |> jsonlite::fromJSON(flatten = TRUE)
  }

  out <- list()
  offset <- 0
  for (i in seq_len(max_pages)) {
    js <- fetch_page(offset)
    postings <- js$jobPostings %||% js$postings
    if (NROW(postings) == 0) break

    path_col <- postings$externalPath %||% postings$externalUrl %||% postings$jobUrl
    out[[i]] <- tibble::tibble(
      title = as.character(postings$title %||% postings$jobTitle),
      href  = rvest::url_absolute(as.character(path_col), base)
    )

    total  <- js$total %||% NA
    offset <- offset + limit
    if (!is.na(total) && offset >= total) break
  }
  dplyr::bind_rows(out) |> finalize_jobs()
}

# ---------------- Paylocity: JSON feed, then window.pageData, then HTML ------------------------
fetch_jobs_paylocity <- function(url) {
  guid <- stringr::str_match(url, "(?i)/All/([0-9a-f-]{36})")[, 2]
  if (is.na(guid)) stop("Could not parse Paylocity guid from: ", url)

  # 1) JSON feed
  js <- tryCatch(
    job_request(paste0("https://recruiting.paylocity.com/recruiting/v2/api/feed/jobs/", guid)) |>
      httr2::req_headers("Accept" = "application/json") |>
      httr2::req_perform() |> httr2::resp_body_string() |> jsonlite::fromJSON(flatten = TRUE),
    error = function(e) NULL
  )
  jobs_df <- js$jobs %||% js$result
  if (NROW(jobs_df) > 0) {
    out <- tibble::tibble(
      title = jobs_df$title %||% jobs_df$jobTitle,
      href  = jobs_df$applyUrl %||% jobs_df$displayUrl %||% jobs_df$url
    ) |> finalize_jobs()
    if (nrow(out) > 0) return(out)
  }

  # 2) window.pageData embedded in the jobs page
  page_txt <- job_request(url) |> httr2::req_perform() |> httr2::resp_body_string()
  m <- stringr::str_match(
    page_txt,
    stringr::regex("window\\.pageData\\s*=\\s*(\\{.*?\\})\\s*;\\s*</script>", dotall = TRUE)
  )[1, 2]
  if (!is.na(m)) {
    pd <- jsonlite::fromJSON(m)
    if (NROW(pd$Jobs) > 0) {
      return(tibble::tibble(
        title = pd$Jobs$JobTitle,
        href  = paste0("https://recruiting.paylocity.com/Recruiting/Jobs/Details/", pd$Jobs$JobId)
      ) |> finalize_jobs())
    }
  }

  # 3) Plain HTML links
  links_from_html(xml2::read_html(page_txt), url) |>
    dplyr::filter(
      stringr::str_detect(href, "(?i)/recruiting/jobs/Details/"),
      !stringr::str_detect(stringr::str_to_lower(title), "share your information|not finding|search")
    ) |>
    finalize_jobs()
}

# ---------------- UltiPro / UKG: search endpoint behind the job board --------------------------
fetch_jobs_ultipro <- function(url) {
  m <- stringr::str_match(url, "ultipro\\.com/([^/]+)/JobBoard/([0-9a-fA-F-]{36})")
  tenant <- m[, 2]; board <- m[, 3]
  if (is.na(tenant)) stop("Could not parse UltiPro tenant/board from: ", url)

  api <- sprintf("https://recruiting.ultipro.com/%s/JobBoard/%s/JobBoardView/LoadSearchResults",
                 tenant, board)
  body <- list(opportunitySearch = list(
    Top = 100L, Skip = 0L, QueryString = "",
    OrderBy = list(list(Value = "postedDateDesc", PropertyName = "PostedDate", Ascending = FALSE)),
    Filters = list()
  ))

  opps <- job_request(api) |>
    httr2::req_headers("Accept" = "application/json") |>
    httr2::req_body_json(body, auto_unbox = TRUE) |>
    httr2::req_perform() |> httr2::resp_body_json() |>
    purrr::pluck("opportunities", .default = list())
  if (length(opps) == 0) return(empty_jobs())

  tibble::tibble(
    title  = purrr::map_chr(opps, \(o) o$Title %||% NA_character_),
    job_id = purrr::map_chr(opps, \(o) o$Id %||% NA_character_),
    posted = purrr::map_chr(opps, \(o) o$PostedDate %||% NA_character_)
  ) |>
    dplyr::mutate(
      href = sprintf("https://recruiting.ultipro.com/%s/JobBoard/%s/OpportunityDetail?opportunityId=%s",
                     tenant, board, job_id),
      posted = as.Date(substr(posted, 1, 10))
    ) |>
    dplyr::select(title, href, posted) |>
    finalize_jobs()
}

# ---------------- ApplicantPro: sitemap.xml, then each job page's og:title ---------------------
fetch_jobs_applicantpro <- function(url) {
  root <- sub("/jobs/?$", "", url)
  sm <- job_request(paste0(root, "/sitemap.xml")) |>
    httr2::req_perform() |> httr2::resp_body_xml()
  xml2::xml_ns_strip(sm)
  nodes <- xml2::xml_find_all(sm, "//url")

  d <- tibble::tibble(
    href    = xml2::xml_text(xml2::xml_find_first(nodes, "./loc")),
    lastmod = xml2::xml_text(xml2::xml_find_first(nodes, "./lastmod"))
  ) |>
    dplyr::filter(stringr::str_detect(href, "/jobs/\\d+\\.html$"))
  if (nrow(d) == 0) return(empty_jobs())

  og_title <- function(u) {
    page <- job_request(u) |> httr2::req_perform() |> httr2::resp_body_html()
    rvest::html_attr(rvest::html_element(page, "meta[property='og:title']"), "content") %||% NA_character_
  }

  d |>
    dplyr::mutate(posted = as.Date(lastmod), title = purrr::map_chr(href, og_title)) |>
    dplyr::select(title, href, posted) |>
    finalize_jobs()
}
