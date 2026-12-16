# Example tier rules -----------------------------------------------------------
# These are tuned for marketing / analytics / research roles. Copy this file to
# config/tiers.R (git-ignored) and edit it for your own search; job_watch.Rmd
# uses config/tiers.R when it exists and falls back to this example otherwise.

# ---- Exclusions: anything matching EXCLUDE_RE is tiered "Ignore" -------------

# engineering

specialties <- c(
  "back[-\\s]*end",
  "front[-\\s]*end",
  "full[-\\s]*stack",
  "platform",
  "infrastructure",
  "cloud",
  "security",
  "detection",
  "database\\s+reliability",
  "machine\\s+learning",
  "computer\\s+vision",
  "civil",
  "mechanical",
  "java",
  "quality",
  "quality\\s+assurance",
  "qa",
  "support",
  "AWS"
)

standalone <- c(
  # infra keywords that stand alone
  "devops",
  "sre",
  "site\\s+reliability",
  "product\\s+security",

  # software titles
  "software\\s+(?:engineering|engineer|developer)",

  # individual contributor engineering
  "principal[^a-z0-9]*(?:eng|engineer|engineering)",
  "senior[^a-z0-9]*(?:eng|engineer|engineering)",
  "ai[^a-z0-9]*(?:eng|engineer|engineering)",
  "design[^a-z0-9]*(?:eng|engineer|engineering)",
  "process[^a-z0-9]*(?:eng|engineer|engineering)",

  # engineering leadership (either order, punctuation-tolerant)
  "engineering[^a-z0-9]*(?:manager|director|head|vp|lead)",
  "(?:manager|director|head|vp|lead)(?:\\s+(?:of|for))?[^a-z0-9]*engineering",
  "engineering[^a-z0-9]*team[^a-z0-9]*lead"
)

ENGINEERING_EXCLUDE <- paste0(
  "(?i)\\b(?:",
  paste(standalone, collapse = "|"),
  "|(?:", paste(specialties, collapse = "|"),
  ")\\b(?:\\s*\\([^)]*\\))*[^a-z0-9]*\\b(?:eng|engineer|engineering)\\b",
  "|react\\s+native",
  "|engineering\\s+services",
  ")\\b"
)

EXCLUDE_TERMS <- c(

  # accounting / finance / tax
  "accountant|accounting|accounts payable|account payable|accounts receivable|account receivable|billing manager|payroll|treasury analyst|cash analyst|financial reporting|financial operations|financial analyst|fp&a|finance|\\bmergers\\s*(?:&|and)\\s*acquisitions\\b|\\bcontroller\\b|\\btax\\b|\\bfp\\&a\\b|\\bfinancial\\s+planning\\s+\\&\\s+analysis\\b|investor\\s+relations|\\bir\\b",

paste0(
  "\\b(?:hr\\b|human\\s+resources|people\\s+ops|talent\\s+acquisit(?:ion|on)|talent\\s+development|",
  "learning\\s+and\\s+development|\\bl\\&d\\b|recruiting\\s+operations|hiring\\s+coordinator)\\b",
  "|\\bbenefits\\b",
  "|\\brecruit(?:ing)?\\b[^a-z0-9]*(?:programs?|operations|ops)\\b",
  "|\\bpeople\\b\\s+(?:business\\s+partner|compliance|technology)\\b",
  "|\\bcompensation\\b|\\btotal\\s+rewards\\b",
  "|\\bhris\\b",
  "|\\bworkday\\b\\s+architect\\b",
  "|technical\\s+recruiter"
),

  # legal
  "paralegal|counsel|contracts administrat\\w*|\\blegal\\s+operations\\b|trade\\s+compliance",

  # procurement, office
  "procurement|inventory control|office coordinator|area manager|territory director|facilities tech|maintenance tech|technician|workplace operations|executive assistant|\\bworkplace\\s+coordinator\\b",

  # random
  "events|curriculum|oracle|drupal|time tracking|healthcare tech",

  # tech roles
  paste0(
    "\\bsoftware\\s+develop\\w*\\b|\\bsystem\\s+administrat\\w*\\b|\\bit\\s+service\\b|\\bmulesoft\\s+develop\\w*\\b|\\bocaml\\s+develop\\w*\\b",
    "|quality\\s+systems|quality\\s+control|\\bqa\\b\\s+investigations?\\b|\\bnetwork\\s+architect\\b",
    "|\\bdata\\s*/?\\s*ml\\s+engineer\\b|\\bml\\s+engineer\\b|\\bprincipal\\s+consultant\\b",
    "|\\bconsultant\\b.*\\b(ai|snowflake|cloud|infrastructure)\\b",
    "|enterprise\\s+architecture|business\\s+systems|technology\\s+optimization|business\\s+technology|solution\\s+owner",
    "|information\\s+security|security\\s+operations|wordpress\\s+developer",
    "|\\b(eng|engineer|engineering)\\b[^a-z0-9]{0,10}\\b(?:back[-\\s]*end|front[-\\s]*end|full[-\\s]*stack|react|python)\\b",
    "|maintenance\\s+\\&\\s+systems\\s+engineer|maintenance\\s+engineer"
  ),

  # on campus type stuff
  "residence life|residential living|graduate admissions?",

  # customer support
  "\\b(?:customer\\s+service|customer\\s+support|support\\s+rep|customer\\s+care|call\\s+center|help\\s*desk|service\\s+desk|csr\\b)\\b",

  # operations
  "operations\\s+manager|support\\s+operations\\s+manager|business\\s+architect|\\btechnical\\s+onboarding\\b",

  # logistics / warehouse
  "\\bfulfillment\\b|\\blogistics\\b|\\bwarehouse\\b|\\binventory\\s+operations\\b|outbound\\s+transportation",

  # pharma
  "regulatory affairs?|fraud|pharma\\w*|medical lab\\w*|microbiology|lab manager|sterile|environmental monitoring|compounding|clinical treatments?|\\br&d\\b|formulations?",

  # junior
  "\\bintern\\w*\\b|\\bstudent\\b|\\bjunior\\b|\\bentry[- ]?level\\b|\\bjr\\.?\\b",

  # work pattern
  "overnight|night shift|weekend shift|nights|\\bpart[- ]?time\\b",

  # geo, language (tightened)
  "german|spanish speaking|mandarin|spanish|philippines|indonesia|singapore|bulgaria|korea|australia|mexico|switzerland|japan|brazil|\\bu\\.?k\\.?\\b|united\\s+kingdom|ireland|\\beor\\s*india\\b|\\beorindia\\b|\\bnew\\s+delhi\\b|\\bmanila\\b|\\baus\\b\\s*(?:/|\\-|,)?\\s*(?:remote|sydney|melbourne|brisbane)|rheine",

  # engineering bundle
  ENGINEERING_EXCLUDE
)

EXCLUDE_RE <- paste0("(?i)(?:", paste(EXCLUDE_TERMS, collapse = "|"), ")")

# ---- Tier patterns ------------------------------------------------------------

SALES_RE <- "(?i)\\b(?:sales\\b|sales\\s+ops|sales\\s+operations|sales\\s+associate|sales\\s+specialist|sales\\s+compliance|sales\\s+enablement|sales\\s+coordinator|sales\\s+representative|account\\s+executive|ae\\b|sdr\\b|bdr\\b|sales\\s+development|deal\\s+desk|business\\s+development\\s+(?:rep\\w*|representative|manager)|new\\s+business|head\\s+of\\s+new\\s+business|lead\\s+qualification|revenue\\s+(?:enablement|operations))\\b"


ACCOUNT_TERMS <- c(
  "account\\s+(?:manager|management|director|supervisor)",
  "strategic\\s+accounts?",
  "client\\s+account\\s+lead",
  "client\\s+(?:director|associate\\s+director|development\\s+specialist|experience|success|engagements?)",
  "engagement\\s+manager",
  "alliance\\s+manager",
  "alliances?",
  "public\\s+sector\\s+alliance",
  "partner(?:ship)?\\s+(?:manager|director|marketing\\s+manager|coordinator)",
  "director\\s+of\\s+partnerships",
  "direct\\s+partnerships?",
  "digital\\s+partnerships?",
  "affiliates?",
  "enrollment\\s+(?:advisor|coach)",
  "customer\\s+success",
  "client\\s+success\\s+(?:manager|specialist|lead|director)",
  "\\bcsm\\b",
  "partner\\s+development",
  "partnership\\s+development"
)

ACCOUNT_RE <- paste0("(?i)\\b(?:", paste(ACCOUNT_TERMS, collapse = "|"), ")\\b")


CHANNEL_OPS_RE <- "(?i)(\\b(head\\s+of\\s+programmatic|ad\\s+ops|paid\\s+search|paid\\s+social|ppc|search\\s+ads|programmatic|paid\\s+media\\s+associate|retail\\s+media|paid\\s+media|ai\\s+search)\\b|\\bsearch\\b[^a-z0-9]*\\b(specialist|manager|strategist|analyst|lead)\\b|\\b(specialist|manager|strategist|analyst|lead)\\b[^a-z0-9]*\\bsearch\\b|\\bmedia\\b[^a-z0-9]*\\b(manager|director|specialist|strategist|planner|buyer|associate)\\b|\\bdigital\\s+marketing\\b[^a-z0-9]*\\b(specialist|manager|coordinator|lead)\\b)|digital\\s+media\\s+coordinator|amazon\\s+(?:advertising|ads)|marketplace\\s+channel\\s+manager"


CRM_RE <- "(?i)\\b(salesforce|hubspot|crm)\\b"


DESIGN_RE <- "(?i)\\b(?:founding\\s+designer|art\\s+director|graphic\\s+designer|senior\\s+designer|creative\\s+director|creative\\s+strateg\\w*|vp\\s+of\\s+creative|brand\\s+design|web\\s*&\\s*brand)\\b|video\\s+and\\s+motion\\s+designer|motion\\s+designer"


INSIGHTS_RE <- "(?i)\\b(insights?)\\b"


STRATEGY_RE <- "(?i)\\b(strategy|strategist)\\b"


ANALYTICS_RE <- "(?i)\\b(analytics?|analyst)\\b"


RESEARCH_RE <- "(?i)\\b(research|researcher)\\b"


DATA_SCIENCE_RE <- "(?i)\\bdata\\s+(scientists?|science|engineers?|engineering)\\b"


PRODUCT_RE <- "(?i)\\b(product)\\b"


PROJECT_MANAGER_RE <- "(?i)\\bproject\\s+(manager|management)\\b"


GROWTH_RE <- "(?i)\\b(growth)\\b|e[-\\s]?commerce"


SOLUTIONS_RE <- "(?i)\\bsolutions?\\s+(architect|engineer|consultant)\\b"


SEO_RE <- "(?i)\\b(?:seo|search\\s+engine\\s+optimiz\\w*|organic\\s+search)\\b"


WRITER_RE <- "(?i)\\b(?:copywrit\\w*|content\\s+(?:strateg\\w*|manager|marketing|writer|creator)|technical\\s+writer|editorial|editor)\\b|content\\s+architect|documentation\\s+specialist|documentation\\s+writer|technical\\s+documentation|instructional\\s+specialist|content\\s+and\\s+instructional\\s+specialist"


COMMS_RE <- "(?i)\\b(?:communications?|comms|public\\s+relations|pr|social\\s+media|community\\s+(?:manager|strateg\\w*))\\b"


MARKETING_RE <- "(?i)\\b(?:marketing)\\b"


DATA_RE <- "(?i)\\b(?:data)\\b"

# ---- Tier order: first match wins --------------------------------------------

TIER_RULES <- list(
  Sales           = SALES_RE,
  Account         = ACCOUNT_RE,
  Channel_Ops     = CHANNEL_OPS_RE,
  Data_Science    = DATA_SCIENCE_RE,
  Analytics       = ANALYTICS_RE,
  Data            = DATA_RE,
  Insights        = INSIGHTS_RE,
  Research        = RESEARCH_RE,
  Strategy        = STRATEGY_RE,
  SEO             = SEO_RE,
  Content_Writing = WRITER_RE,
  Communications  = COMMS_RE,
  Design_Creative = DESIGN_RE,
  Product         = PRODUCT_RE,
  Project_Manager = PROJECT_MANAGER_RE,
  Growth          = GROWTH_RE,
  CRM             = CRM_RE,
  Solutions       = SOLUTIONS_RE,
  Marketing       = MARKETING_RE
)
