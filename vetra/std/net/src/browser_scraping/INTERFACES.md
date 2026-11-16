# browser_scraping module: interfaces and conventions

Facade `../browser_scraping.vtra`, parts `common`, `selector`, `extract`, `robots`, `crawl`. Import `$import: $sn::browser_scraping;` (compile with `--root sn=<vetra>/std/net/src --root sf=<vetra>/std/file/src --root sc=<vetra>/std/core/src --root cr=<vetra>/std/crypto/src`). Language level 1. Names are `bs_*`, `css_*`, `ERR_BROWSER_*`, `BS_*`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, BrowserCrawlError]` (7260 .. 7268) | status `int64`; `ERR_BROWSER_SELECTOR_INVALID` 7269 added in the free part of the band | payload enums; registry row for 7269 |
| Playwright `Locator`, Selenium `By`, Scrapy `Selector`, Crawlee request queue | `CssSel` over an `xml_html` tree (`XDoc`), `bs_by_to_css`, `bs_extract_field`, `BsFrontier` | classes |
| `Page`, `Browser`, `WebDriver` | `bs_page_*`, `bs_browser_launch`, `bs_webdriver_new_session` stubs returning `ERR_BROWSER_NAVIGATION_FAILED` | a browser process |

Documents are parsed by `std/file` `xml_html` (`$sf::xml_html`), not by a second parser. The selector tables, the extraction buffers and the frontier tables are passed in by the caller.

Part `browser` (language level 9): generics, traits, closures, async and float64 models over in-memory transports; see GAPS.md.
