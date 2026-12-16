# job-watch

A small R tool that checks a list of company careers pages, tells you which
postings are **new since your last run**, and sorts job titles into tiers
(Analytics, Strategy, SEO, and so on) with regex rules you control.

I built it for my own job search: checking 80+ careers pages by hand every day
was a lot of tabs. It works best if you have a short list of companies you
actually want to work for, which job boards and aggregators tend to miss.

## What it supports

Most companies host their careers page on an applicant tracking system (ATS).
job-watch works out the ATS from the URL you give it, then uses that
platform's public job feed where there is one. That's much more reliable than
scraping the page, so **the URL you put in `companies.csv` matters**. See
[Finding the right URL](#finding-the-right-url) below.

Supported platforms: Greenhouse, Lever, Ashby, BambooHR, Workday, Workable,
Breezy, Paylocity, UltiPro/UKG, Gusto and ApplicantPro. Anything else falls
back to a generic scrape of the links on the page.

## Finding the right URL

A company's own careers page (`example.com/careers`) often just embeds a job
board hosted somewhere else. To get a feed instead of a scrape, point
job-watch at the **board itself**, not the company page.

**How to find it:** go to the company's careers page and click into any job.
Look at the address bar, or hover over the "Apply" button. If the domain
changes to one of the platforms below, that's your board. Trim the URL back to
the job *list* (not a single job) so it matches the format in the table.

| Platform | Use this URL format | Example | Watch out for |
|---|---|---|---|
| Greenhouse | `https://job-boards.greenhouse.io/<board>` | `https://job-boards.greenhouse.io/acme` | Older `boards.greenhouse.io/<board>` and embed URLs (`boards.greenhouse.io/embed/job_board?for=<board>`) work too, as do EU boards (`job-boards.eu.greenhouse.io/<board>`). Filters in the URL are ignored, so you get every job. |
| Lever | `https://jobs.lever.co/<company>` | `https://jobs.lever.co/acme` | |
| Ashby | `https://jobs.ashbyhq.com/<company>` | `https://jobs.ashbyhq.com/acme` | |
| BambooHR | `https://<company>.bamboohr.com/careers` | `https://acme.bamboohr.com/careers` | Must include `/careers`. |
| Workday | `https://<tenant>.<wdN>.myworkdayjobs.com/<site>` | `https://acme.wd1.myworkdayjobs.com/en-US/Careers` | Must include the site name after the domain (`Careers` above). The `wd1`/`wd5`/`wd103` part varies, so copy it exactly. A leading `en-US/` is fine. |
| Workable | `https://apply.workable.com/<company>/` | `https://apply.workable.com/acme/` | |
| Breezy | `https://<company>.breezy.hr/` | `https://acme.breezy.hr/` | |
| Paylocity | `https://recruiting.paylocity.com/recruiting/jobs/All/<guid>/<Company-Name>` | `https://recruiting.paylocity.com/recruiting/jobs/All/1a2b3c4d-.../Acme-LLC` | Needs the long ID (GUID) after `/All/`. Copy the "All jobs" page URL, not a single job's Details page. |
| UltiPro / UKG | `https://recruiting.ultipro.com/<TENANT>/JobBoard/<guid>/` | `https://recruiting.ultipro.com/ACM1001ACME/JobBoard/1a2b3c4d-.../` | Needs both the tenant code and the board GUID. Anything after them (`?q=...`) is ignored. |
| Gusto | `https://jobs.gusto.com/boards/<board-id>` | `https://jobs.gusto.com/boards/acme-llc-1a2b3c4d-...` | |
| ApplicantPro | `https://<company>.applicantpro.com/jobs/` | `https://acme.applicantpro.com/jobs/` | Reads the site's sitemap, then opens each job, so it's slower than the others. |
| Anything else | The careers page itself | `https://www.acme.com/careers` | Uses the generic scraper (see below). |

### When it's a custom careers page

If the jobs really do live on the company's own site, job-watch collects
links from the page that look like job postings. Use the `css` column to tell
it where the job list is:

- Leave it blank to use `main` (the default), which works for most sites.
- Use `body` if `main` turns up nothing.
- Use a more specific selector (`#careers`, `.job-list`) if you're getting
  menu and footer links mixed in. Right-click the job list in your browser and
  choose **Inspect** to find one.

For custom pages, job-watch also notes whether the page text changed since
the last run (`page_changed`), which can catch postings the link scrape misses.

Some boards don't fit any of the above: pages built with JavaScript, or
platforms like JazzHR (`applytojob.com`), Rippling, Hirebridge and Teamtailor
without their own fetcher yet. They go through the generic scraper and may
come back empty. Check the "Did every site load?" table after your first run.

### Checking a URL before you add it

```r
source("R/utils.R"); source("R/fetchers.R"); source("R/router.R")
detect_platform("https://jobs.lever.co/acme")   # which fetcher it will use
fetch_jobs("https://jobs.lever.co/acme")        # what it actually finds
```

## Setup

1. Install the packages:

   ```r
   install.packages(c("dplyr", "stringr", "purrr", "tibble", "readr",
                      "httr2", "rvest", "xml2", "jsonlite", "digest", "knitr", "rmarkdown"))
   ```

2. Copy `config/companies_example.csv` to `config/companies.csv` and fill in
   your own companies. Columns:
   - `name`: company name
   - `category`: any grouping you like (used to group the "new jobs" report)
   - `url`: the job board URL (see [Finding the right URL](#finding-the-right-url))
   - `css` *(optional)*: for custom sites only, the CSS selector that contains
     the job links (`main`, `body`, `#careers`...). Leave it blank for ATS URLs.

3. *(Optional)* Copy `config/tiers_example.R` to `config/tiers.R` and edit the
   regex rules for the roles you care about. The first matching rule wins, and
   anything that matches `EXCLUDE_RE` is tiered `Ignore`.

Both `config/companies.csv` and `config/tiers.R` are in `.gitignore`, so your
list stays private if you fork this repo.

## Run it

Knit `job_watch.Rmd`, or run its chunks in RStudio. You get:

- **Did every site load?** Any company with `fetch_errored` or `empty_result`
  needs a look (the URL moved, or the site needs its own fetcher).
- **New since last run**: postings whose link has never been seen before,
  grouped by category and company.
- **Everything currently posted**, with how many days each has been visible.
- **For Review**: titles none of your rules caught, which are good candidates
  for new rules.

History is kept in `state/`. Delete that folder to start fresh.

## Adding a platform

1. Write `fetch_jobs_<platform>(url)` in `R/fetchers.R`. It should return a
   tibble with `title` and `href` (end it with `finalize_jobs()`).
2. Add a row to `PLATFORMS` in `R/router.R` with a regex that matches its URLs.

Pull requests for new platforms are welcome.

## Be a good guest

- This is for checking a modest list of companies for your own search, not for
  bulk harvesting. Requests are throttled to about one per second.
- Check each site's terms of use. You're responsible for how you use this.
- Set a user agent that identifies you:
  `options(jobwatch.user_agent = "job-watch (you@example.com)")`

## License

MIT
