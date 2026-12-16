# Pick a fetcher from the URL -------------------------------------------------
# To add a platform: write fetch_jobs_<name>() in fetchers.R and add a row here.

PLATFORMS <- tibble::tribble(
  ~platform,      ~pattern,
  "ashby",        "jobs\\.ashbyhq\\.com/",
  "lever",        "jobs\\.lever\\.co/",
  "bamboohr",     "bamboohr\\.com/careers",
  "workday",      "myworkdayjobs\\.com/",
  "paylocity",    "(?i)recruiting\\.paylocity\\.com/recruiting/jobs/all/",
  "breezy",       "breezy\\.hr",
  "workable",     "apply\\.workable\\.com/",
  "gusto",        "jobs\\.gusto\\.com/boards/",
  "greenhouse",   "(?i)(job-boards(\\.eu)?|boards)\\.greenhouse\\.io",
  "applicantpro", "applicantpro\\.com/jobs",
  "ultipro",      "recruiting\\.ultipro\\.com/"
)

detect_platform <- function(url) {
  hit <- PLATFORMS$platform[stringr::str_detect(url, PLATFORMS$pattern)]
  if (length(hit) == 0) "generic" else hit[[1]]
}

fetch_jobs <- function(url, css = "main") {
  platform <- detect_platform(url)
  if (platform == "generic") return(fetch_jobs_generic(url, css))
  get(paste0("fetch_jobs_", platform), mode = "function")(url)
}
