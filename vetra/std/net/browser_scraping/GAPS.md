# browser_scraping: status of the document sections

Rigorous tests still to write: selector conformance corpus (web-platform-tests selectors subset, comparison with an HTML5 engine on generated documents), robots.txt corpus of RFC 9309 and the Google parser tests, canonical URL comparison with `w3lib` on generated URLs, frontier ordering and duplicate filtering under load, Scrapy `request_fingerprint` known answers.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 Playwright | subset | `browser`: page over fetcher trait, strict locators, click, fill; screenshots, tracing, network blocked |
| 3 Selenium | subset | `By` to CSS mapping and element reads; link text and XPath blocked; sessions blocked |
| 4A Scrapy | subset | `::text` and `::attr()` field extraction, link extraction against a base, canonical URL, fingerprint, frontier with priority, depth and duplicate filter, robots.txt; spiders, pipelines, middlewares, feeds, XPath blocked |
| 4B Crawlee | subset | request queue behaviour of the frontier; sessions, proxies, autoscaling blocked |
| 5 scheduler state machine | done | `bs_sched_next`, `bs_crawl_run` with pipeline closure |
| 7.1 error taxonomy | subset | 9 codes plus 7269 for an invalid selector |
| CSS features | subset | type, universal, id, class, attribute operators, first-child, last-child, only-child, empty, nth-child with a number, odd or even; `:not`, `:has`, `:is`, `an+b`, pseudo elements, escapes, namespaces not built |
