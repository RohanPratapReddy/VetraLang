# STANDARD BROWSER AUTOMATION & HIGH-VOLUME WEB CRAWLING LIBRARY ($std::browser, $std::playwright, $std::selenium, $std::scrapy, $std::crawlee)

- **NOTE**: This specification defines **`$std::browser`**, **`$std::playwright`** (Chromium/Firefox/WebKit async & sync automation), **`$std::selenium`** (`WebDriver`, `WebElement`, `ActionChains`, `WebDriverWait`), **`$std::scrapy`** (asynchronous `Spider`/`CrawlSpider`/middlewares/pipelines/feeds), and **`$std::crawlee`** (`BeautifulSoupCrawler`, `ParselCrawler`, `PlaywrightCrawler`, `HttpCrawler`, `AdaptivePlaywrightCrawler`, `RequestQueue`, `Dataset`, `KeyValueStore`), registered natively in **`$default`** (spec `#111`).
- **NOTE**: Composes directly with HTTP transport in [`std-http-client-library.md`](std-http-client-library.md), HTML/XPath/CSS/article extractors in [`std-file-xml-html-library.md`](../file/std-file-xml-html-library.md), and the `CuckooUrlFilter` + `FlatDomNodeArena` primitives in [`network-engine.md`](../../engines/network-engine.md) without duplication.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$async`, `$self_ref`). Traditional dunder syntax is strictly forbidden.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

## Table of contents

1. Sub-Module Architecture
2. Playwright Parity (`$std::playwright`)
3. Selenium WebDriver Parity (`$std::selenium`)
4. High-Volume Crawling: Scrapy & Crawlee (`$std::scrapy`, `$std::crawlee`)
5. Crawler & Browser Scheduler State Machine (`$stmac`) & Complete `$export`
6. End-to-End Worked Example
7. Supplemental Reference: Error Taxonomy (7.1), Ownership (7.2), Edge Cases (7.3), Cross-Language Map (7.4), Platform Notes & Tests (7.5)

---

# 1. SUB-MODULE ARCHITECTURE

| Sub-Namespace | Python Equivalent | Primary Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::playwright`** | `playwright.sync_api` / `async_api` | `BrowserType` (`chromium`/`firefox`/`webkit`), `Browser`, `BrowserContext`, `Page`, `Frame`, `Locator`, `FrameLocator`, `Route`, `Tracing`, `CDPSession`, `APIRequestContext`, `Expect` | `$vmem.$tier2_dram` / IPC |
| **`$std::selenium`** | `selenium.webdriver` | `WebDriver` (`Chrome`/`Firefox`/`Edge`/`Safari`/`Remote`), `Options`, `WebElement`, `By`, `Keys`, `ActionChains`, `SelectElement`, `WebDriverWait`, `ExpectedConditions`, `Alert` | `$vmem.$tier2_dram` / WebDriver |
| **`$std::scrapy`** | `scrapy` | `Spider`, `CrawlSpider`, `Rule`, `LinkExtractor`, `ScrapyRequest`, `FormRequest`, `HtmlResponse`, `JsonResponse`, `Selector`, `Item`, `ItemLoader`, `ItemPipeline`, middlewares, `CrawlerProcess` | `$vmem.$tier2_dram` / `$routine` |
| **`$std::crawlee`** | `crawlee` for Python | `HttpCrawler`, `BeautifulSoupCrawler`, `ParselCrawler`, `PlaywrightCrawler`, `AdaptivePlaywrightCrawler`, `RequestQueue`, `CrawleeDataset`, `KeyValueStore`, `SessionPool`, `AutoscaledPool` | `$vmem.$tier2_dram` / `$tier5_storage` |

---

# 2. PLAYWRIGHT PARITY (`$std::playwright`)

```vetra
$enum: LoadState { load, domcontentloaded, networkidle }
$enum: WaitUntilState { commit, domcontentloaded, load, networkidle }

$cls: "Keyboard" {
    $async $mtd:"down"(&mut self, str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"up"(&mut self, str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"press"(&mut self, str key, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"type"(&mut self, str text, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"insert_text"(&mut self, str text) -> Result[void, BrowserCrawlError];
}

$cls: "Mouse" {
    $async $mtd:"move"(&mut self, f64 x, f64 y, u32 steps <- 1u32) -> Result[void, BrowserCrawlError];
    $async $mtd:"click"(&mut self, f64 x, f64 y, str button <- "left", u32 click_count <- 1u32, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"dblclick"(&mut self, f64 x, f64 y, str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"down"(&mut self, str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"up"(&mut self, str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"wheel"(&mut self, f64 delta_x, f64 delta_y) -> Result[void, BrowserCrawlError];
}

$cls: "Touchscreen" {
    $async $mtd:"tap"(&mut self, f64 x, f64 y) -> Result[void, BrowserCrawlError];
}

$cls: "PlaywrightRequest" {
    $field: str url;
    $field: str method;
    $field: str resource_type;
    $field: $dict[str, str] headers;
    $mtd:"post_data_json"($self_ref) -> Option[Any];
    $async $mtd:"response"($self_ref) -> Option[PlaywrightResponse];
}

$cls: "PlaywrightResponse" {
    $field: u16 status;
    $field: str status_text;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: bool ok;
    $async $mtd:"body"($self_ref) -> $buf[u8];
    $async $mtd:"text"($self_ref) -> str;
    $async $mtd:"json"($self_ref) -> Any;
}

$cls: "PlaywrightRoute" {
    $field: PlaywrightRequest request;
    $async $mtd:"continue_req"(&mut self, Option[str] url <- None, Option[str] method <- None, Option[$dict[str, str]] headers <- None) -> Result[void, BrowserCrawlError];
    $async $mtd:"fulfill"(&mut self, u16 status <- 200u16, Option[$dict[str, str]] headers <- None, Option[$buf[u8]] body <- None, Option[str] content_type <- None) -> Result[void, BrowserCrawlError];
    $async $mtd:"abort"(&mut self, str error_code <- "failed") -> Result[void, BrowserCrawlError];
    $async $mtd:"fetch"(&mut self) -> Result[APIResponse, BrowserCrawlError];
}

$cls: "Download"        { $field: str url; $field: str suggested_filename; $async $mtd:"save_as"($self_ref, str path) -> Result[void, BrowserCrawlError]; $async $mtd:"path"($self_ref) -> Result[str, BrowserCrawlError]; }
$cls: "Dialog"          { $field: str message; $field: str default_value; $async $mtd:"accept"(&mut self, str prompt_text <- "") -> void; $async $mtd:"dismiss"(&mut self) -> void; }
$cls: "ConsoleMessage"  { $field: str kind; $field: str text; }
$cls: "FileChooser"     { $async $mtd:"set_files"(&mut self, &$list[str] files) -> Result[void, BrowserCrawlError]; }
$cls: "PlaywrightWebSocket" { $field: str url; $mtd:"is_closed"($self_ref) -> bool; }
$cls: "Video"           { $async $mtd:"path"($self_ref) -> Result[str, BrowserCrawlError]; $async $mtd:"save_as"($self_ref, str path) -> Result[void, BrowserCrawlError]; }

$cls: "CDPSession" {
    $async $mtd:"send"(&mut self, str method, Option[$dict[str, Any]] params <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"detach"(&mut self) -> void;
}

$cls: "Tracing" {
    $async $mtd:"start"(&mut self, bool screenshots <- false, bool snapshots <- false, bool sources <- false) -> Result[void, BrowserCrawlError];
    $async $mtd:"stop"(&mut self, Option[str] path <- None) -> Result[void, BrowserCrawlError];
}

$cls: "APIResponse" {
    $field: u16 status;
    $field: str url;
    $field: bool ok;
    $field: $dict[str, str] headers;
    $async $mtd:"body"($self_ref) -> $buf[u8];
    $async $mtd:"text"($self_ref) -> str;
    $async $mtd:"json"($self_ref) -> Any;
}

$cls: "APIRequestContext" {
    $async $mtd:"get"(&mut self, str url, Option[$dict[str, str]] headers <- None) -> Result[APIResponse, BrowserCrawlError];
    $async $mtd:"post"(&mut self, str url, Option[Any] data <- None, Option[$dict[str, str]] headers <- None) -> Result[APIResponse, BrowserCrawlError];
    $async $mtd:"storage_state"($self_ref, Option[str] path <- None) -> Any;
    $async $mtd:"dispose"(&mut self) -> void;
}

$cls: "Locator" {
    $mtd:"locator"($self_ref, str selector) -> Locator;
    $mtd:"first"($self_ref) -> Locator;
    $mtd:"last"($self_ref) -> Locator;
    $mtd:"nth"($self_ref, usize index) -> Locator;
    $mtd:"filter"($self_ref, Option[str] has_text <- None, Option[&Locator] has <- None) -> Locator;
    $async $mtd:"click"(&mut self, str button <- "left", u32 click_count <- 1u32, bool force <- false, f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"fill"(&mut self, str value, bool force <- false) -> Result[void, BrowserCrawlError];
    $async $mtd:"type"(&mut self, str text, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"press"(&mut self, str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"check"(&mut self) -> Result[void, BrowserCrawlError];
    $async $mtd:"uncheck"(&mut self) -> Result[void, BrowserCrawlError];
    $async $mtd:"select_option"(&mut self, &$list[str] values) -> Result[$list[str], BrowserCrawlError];
    $async $mtd:"hover"(&mut self) -> Result[void, BrowserCrawlError];
    $async $mtd:"wait_for"($self_ref, str state <- "visible", f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"inner_text"($self_ref) -> Result[str, BrowserCrawlError];
    $async $mtd:"text_content"($self_ref) -> Result[Option[str], BrowserCrawlError];
    $async $mtd:"inner_html"($self_ref) -> Result[str, BrowserCrawlError];
    $async $mtd:"get_attribute"($self_ref, str name) -> Result[Option[str], BrowserCrawlError];
    $async $mtd:"is_visible"($self_ref) -> bool;
    $async $mtd:"is_enabled"($self_ref) -> bool;
    $async $mtd:"count"($self_ref) -> usize;
    $async $mtd:"all"($self_ref) -> $list[Locator];
    $async $mtd:"screenshot"($self_ref, Option[str] path <- None) -> Result[$buf[u8], BrowserCrawlError];
}

$cls: "FrameLocator" {
    $mtd:"locator"($self_ref, str selector) -> Locator;
    $mtd:"frame_locator"($self_ref, str selector) -> FrameLocator;
}

$cls: "Frame" {
    $field: str url;
    $field: str name;
    $async $mtd:"goto"(&mut self, str url, WaitUntilState wait_until <- WaitUntilState::load) -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $mtd:"locator"($self_ref, str selector) -> Locator;
    $async $mtd:"content"($self_ref) -> Result[str, BrowserCrawlError];
    $async $mtd:"evaluate"(&mut self, str expression, Option[Any] arg <- None) -> Result[Any, BrowserCrawlError];
}

$cls: "Page" {
    $field: str url;
    $field: Keyboard keyboard;
    $field: Mouse mouse;
    $field: Touchscreen touchscreen;

    $async $mtd:"goto"(&mut self, str url, WaitUntilState wait_until <- WaitUntilState::load, f64 timeout_ms <- 30000.0) -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"reload"(&mut self) -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"go_back"(&mut self) -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"wait_for_selector"(&mut self, str selector, str state <- "visible", f64 timeout_ms <- 30000.0) -> Result[Option[Locator], BrowserCrawlError];
    $async $mtd:"wait_for_load_state"(&mut self, LoadState state <- LoadState::load) -> Result[void, BrowserCrawlError];
    $async $mtd:"wait_for_url"(&mut self, str url_pattern, f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $mtd:"locator"($self_ref, str selector) -> Locator;
    $mtd:"frame_locator"($self_ref, str selector) -> FrameLocator;
    $mtd:"get_by_role"($self_ref, str role, Option[str] name <- None) -> Locator;
    $mtd:"get_by_text"($self_ref, str text, bool exact <- false) -> Locator;
    $mtd:"get_by_label"($self_ref, str text, bool exact <- false) -> Locator;
    $mtd:"get_by_test_id"($self_ref, str test_id) -> Locator;
    $mtd:"main_frame"($self_ref) -> Frame;
    $mtd:"frames"($self_ref) -> $list[Frame];
    $async $mtd:"evaluate"(&mut self, str expression, Option[Any] arg <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"add_init_script"(&mut self, str script) -> Result[void, BrowserCrawlError];
    $async $mtd:"route"(&mut self, str url_pattern, fn(&mut PlaywrightRoute) -> void handler) -> Result[void, BrowserCrawlError];
    $async $mtd:"content"($self_ref) -> Result[str, BrowserCrawlError];
    $async $mtd:"title"($self_ref) -> Result[str, BrowserCrawlError];
    $async $mtd:"screenshot"($self_ref, Option[str] path <- None, bool full_page <- false) -> Result[$buf[u8], BrowserCrawlError];
    $async $mtd:"pdf"($self_ref, Option[str] path <- None, str format <- "Letter") -> Result[$buf[u8], BrowserCrawlError];
    $mtd:"context"($self_ref) -> &BrowserContext;
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "BrowserContext" {
    $field: Tracing tracing;
    $field: APIRequestContext request;
    $async $mtd:"new_page"(&mut self) -> Result[Page, BrowserCrawlError];
    $mtd:"pages"($self_ref) -> $list[Page];
    $async $mtd:"add_cookies"(&mut self, &$list[$dict[str, Any]] cookies) -> Result[void, BrowserCrawlError];
    $async $mtd:"cookies"($self_ref, Option[$list[str]] urls <- None) -> $list[$dict[str, Any]];
    $async $mtd:"storage_state"($self_ref, Option[str] path <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"route"(&mut self, str url_pattern, fn(&mut PlaywrightRoute) -> void handler) -> Result[void, BrowserCrawlError];
    $async $mtd:"new_cdp_session"(&mut self, &Page page) -> Result[CDPSession, BrowserCrawlError];
    $async $mtd:"set_extra_http_headers"(&mut self, &$dict[str, str] headers) -> void;
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "Browser" {
    $mtd:"version"($self_ref) -> str;
    $mtd:"is_connected"($self_ref) -> bool;
    $async $mtd:"new_context"(&mut self, Option[str] user_agent <- None, Option[(u32, u32)] viewport <- None, Option[str] storage_state <- None, Option[$dict[str, str]] proxy <- None) -> Result[BrowserContext, BrowserCrawlError];
    $async $mtd:"new_page"(&mut self) -> Result[Page, BrowserCrawlError];
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "BrowserType" {
    $field: str name;
    $async $mtd:"launch"(&mut self, bool headless <- true, &$list[str] args <- [], Option[str] executable_path <- None, Option[$dict[str, str]] proxy <- None, f64 slow_mo <- 0.0) -> Result[Browser, BrowserCrawlError];
    $async $mtd:"launch_persistent_context"(&mut self, str user_data_dir, bool headless <- true) -> Result[BrowserContext, BrowserCrawlError];
    $async $mtd:"connect"(&mut self, str ws_endpoint) -> Result[Browser, BrowserCrawlError];
    $async $mtd:"connect_over_cdp"(&mut self, str endpoint_url) -> Result[Browser, BrowserCrawlError];
}

$cls: "PlaywrightExpect" {
    $async $mtd:"to_be_visible"(&Locator loc, f64 timeout_ms <- 5000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"to_have_text"(&Locator loc, str expected) -> Result[void, BrowserCrawlError];
    $async $mtd:"to_have_url"(&Page page, str url_or_regex) -> Result[void, BrowserCrawlError];
}

$cls: "SyncPlaywright"  { $field: BrowserType chromium; $field: BrowserType firefox; $field: BrowserType webkit; $mtd:"stop"(&mut self) -> void; }
$cls: "AsyncPlaywright" { $field: BrowserType chromium; $field: BrowserType firefox; $field: BrowserType webkit; $async $mtd:"stop"(&mut self) -> void; }

$fn:"sync_playwright"() -> Result[SyncPlaywright, BrowserCrawlError];
$async $fn:"async_playwright"() -> Result[AsyncPlaywright, BrowserCrawlError];
$fn:"expect_locator"(&Locator locator) -> PlaywrightExpect;
$fn:"expect_page"(&Page page) -> PlaywrightExpect;
```

---

# 3. SELENIUM WEBDRIVER PARITY (`$std::selenium`)

```vetra
$enum: By { ID, NAME, XPATH, LINK_TEXT, PARTIAL_LINK_TEXT, TAG_NAME, CLASS_NAME, CSS_SELECTOR }

$cls: "Keys" {
    $static $field: str ENTER;
    $static $field: str RETURN;
    $static $field: str TAB;
    $static $field: str ESCAPE;
    $static $field: str BACKSPACE;
    $static $field: str CONTROL;
    $static $field: str SHIFT;
    $static $field: str ALT;
    $static $field: str PAGE_DOWN;
    $static $field: str PAGE_UP;
}

$cls: "ChromeOptions" {
    $static $method: "new"() -> ChromeOptions;
    $mtd:"add_argument"(&mut self, str argument) -> void;
    $mtd:"add_experimental_option"(&mut self, str name, Any value) -> void;
    $mtd:"set_capability"(&mut self, str name, Any value) -> void;
    $field: str binary_location;
}
$cls: "FirefoxOptions" { $static $method: "new"() -> FirefoxOptions; $mtd:"add_argument"(&mut self, str argument) -> void; $mtd:"set_preference"(&mut self, str name, Any value) -> void; }
$cls: "EdgeOptions"    { $static $method: "new"() -> EdgeOptions;    $mtd:"add_argument"(&mut self, str argument) -> void; }
$cls: "WebDriverService" { $static $method: "new"(Option[str] executable_path <- None, u16 port <- 0u16) -> WebDriverService; }
$cls: "SeleniumProxy"    { $static $method: "new"(Option[str] http_proxy <- None, Option[str] ssl_proxy <- None, Option[str] socks_proxy <- None) -> SeleniumProxy; }

$cls: "WebElement" {
    $field: str tag_name;
    $field: str text;
    $mtd:"click"(&mut self) -> Result[void, WebDriverException];
    $mtd:"send_keys"(&mut self, &$list[str] value) -> Result[void, WebDriverException];
    $mtd:"clear"(&mut self) -> Result[void, WebDriverException];
    $mtd:"submit"(&mut self) -> Result[void, WebDriverException];
    $mtd:"get_attribute"($self_ref, str name) -> Option[str];
    $mtd:"get_dom_attribute"($self_ref, str name) -> Option[str];
    $mtd:"value_of_css_property"($self_ref, str property_name) -> str;
    $mtd:"is_displayed"($self_ref) -> bool;
    $mtd:"is_enabled"($self_ref) -> bool;
    $mtd:"is_selected"($self_ref) -> bool;
    $mtd:"find_element"($self_ref, By by, str value) -> Result[WebElement, NoSuchElementException];
    $mtd:"find_elements"($self_ref, By by, str value) -> $list[WebElement];
    $mtd:"screenshot_as_png"($self_ref) -> Result[$buf[u8], WebDriverException];
}

$cls: "SelectElement" {
    $static $method: "new"(WebElement webelement) -> Result[SelectElement, WebDriverException];
    $mtd:"select_by_index"(&mut self, usize index) -> Result[void, NoSuchElementException];
    $mtd:"select_by_value"(&mut self, str value) -> Result[void, NoSuchElementException];
    $mtd:"select_by_visible_text"(&mut self, str text) -> Result[void, NoSuchElementException];
    $mtd:"deselect_all"(&mut self) -> void;
    $mtd:"all_selected_options"($self_ref) -> $list[WebElement];
}

$cls: "ActionChains" {
    $static $method: "new"(&WebDriver driver) -> ActionChains;
    $mtd:"move_to_element"(&mut self, &WebElement to_element) -> Self;
    $mtd:"click"(&mut self, Option[&WebElement] on_element <- None) -> Self;
    $mtd:"double_click"(&mut self, Option[&WebElement] on_element <- None) -> Self;
    $mtd:"context_click"(&mut self, Option[&WebElement] on_element <- None) -> Self;
    $mtd:"drag_and_drop"(&mut self, &WebElement source, &WebElement target) -> Self;
    $mtd:"key_down"(&mut self, str value, Option[&WebElement] element <- None) -> Self;
    $mtd:"key_up"(&mut self, str value, Option[&WebElement] element <- None) -> Self;
    $mtd:"send_keys"(&mut self, &$list[str] keys) -> Self;
    $mtd:"pause"(&mut self, f64 seconds) -> Self;
    $mtd:"perform"(&mut self) -> Result[void, WebDriverException];
}

$cls: "Alert" {
    $field: str text;
    $mtd:"accept"(&mut self) -> void;
    $mtd:"dismiss"(&mut self) -> void;
    $mtd:"send_keys"(&mut self, str keys_to_send) -> void;
}

$cls: "TargetLocator" {
    $mtd:"frame"(&mut self, Any frame_reference) -> Result[void, WebDriverException];
    $mtd:"default_content"(&mut self) -> void;
    $mtd:"parent_frame"(&mut self) -> void;
    $mtd:"window"(&mut self, str window_name) -> Result[void, WebDriverException];
    $mtd:"alert"($self_ref) -> Alert;
}

$cls: "WebDriver" {
    $field: str current_url;
    $field: str title;
    $field: str page_source;
    $field: str current_window_handle;
    $field: $list[str] window_handles;

    $static $method: "chrome"(Option[ChromeOptions] options <- None, Option[WebDriverService] service <- None) -> Result[WebDriver, WebDriverException];
    $static $method: "firefox"(Option[FirefoxOptions] options <- None, Option[WebDriverService] service <- None) -> Result[WebDriver, WebDriverException];
    $static $method: "edge"(Option[EdgeOptions] options <- None, Option[WebDriverService] service <- None) -> Result[WebDriver, WebDriverException];
    $static $method: "remote"(str command_executor, Any options) -> Result[WebDriver, WebDriverException];
    $mtd:"get"(&mut self, str url) -> Result[void, WebDriverException];
    $mtd:"find_element"($self_ref, By by, str value) -> Result[WebElement, NoSuchElementException];
    $mtd:"find_elements"($self_ref, By by, str value) -> $list[WebElement];
    $mtd:"execute_script"(&mut self, str script, &$list[Any] args <- []) -> Result[Any, WebDriverException];
    $mtd:"execute_async_script"(&mut self, str script, &$list[Any] args <- []) -> Result[Any, WebDriverException];
    $mtd:"implicitly_wait"(&mut self, f64 time_to_wait) -> void;
    $mtd:"set_page_load_timeout"(&mut self, f64 time_to_wait) -> void;
    $mtd:"add_cookie"(&mut self, &$dict[str, Any] cookie_dict) -> void;
    $mtd:"get_cookies"($self_ref) -> $list[$dict[str, Any]];
    $mtd:"switch_to"(&mut self) -> TargetLocator;
    $mtd:"get_screenshot_as_png"($self_ref) -> $buf[u8];
    $mtd:"close"(&mut self) -> void;
    $mtd:"quit"(&mut self) -> void;
}

$cls: "ExpectedConditions" {
    $static $method: "presence_of_element_located"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "visibility_of_element_located"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "element_to_be_clickable"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "text_to_be_present_in_element"(By by, str value, str text) -> fn(&WebDriver) -> bool;
}

$cls: "WebDriverWait" {
    $static $method: "new"(&WebDriver driver, f64 timeout_secs, f64 poll_frequency <- 0.5) -> WebDriverWait;
    $mtd:"until"[T](&mut self, fn(&WebDriver) -> Option[T] method, str message <- "") -> Result[T, TimeoutException];
    $mtd:"until_not"[T](&mut self, fn(&WebDriver) -> Option[T] method, str message <- "") -> Result[void, TimeoutException];
}
```

---

# 4. HIGH-VOLUME CRAWLING: SCRAPY & CRAWLEE (`$std::scrapy`, `$std::crawlee`)

```vetra
# ==========================================
# A. Scrapy Asynchronous Crawling Framework
# ==========================================
$cls: "ScrapySelector" {
    $static $method: "new"(Option[str] text <- None, Option[&HtmlResponse] response <- None) -> ScrapySelector;
    $mtd:"css"($self_ref, str query) -> $list[ScrapySelector];
    $mtd:"xpath"($self_ref, str query) -> $list[ScrapySelector];
    $mtd:"get"($self_ref, Option[str] default_val <- None) -> Option[str];
    $mtd:"getall"($self_ref) -> $list[str];
    $mtd:"re"($self_ref, str pattern) -> $list[str];
}

$cls: "ScrapyRequest" {
    $field: str url;
    $field: str method;
    $field: $dict[str, str] headers;
    $field: $dict[str, Any] meta;
    $field: i32 priority;
    $field: bool dont_filter;
    $static $method: "new"(str url, Option[str] callback_name <- None, bool dont_filter <- false, i32 priority <- 0) -> ScrapyRequest;
}

$cls: "FormRequest" {
    $static $method: "from_response"(&HtmlResponse response, Option[$dict[str, str]] formdata <- None, Option[str] formcss <- None) -> ScrapyRequest;
}

$cls: "HtmlResponse" {
    $field: str url;
    $field: u16 status;
    $field: $dict[str, str] headers;
    $field: $buf[u8] body;
    $field: str text;
    $field: $dict[str, Any] meta;
    $mtd:"css"($self_ref, str query) -> $list[ScrapySelector];
    $mtd:"xpath"($self_ref, str query) -> $list[ScrapySelector];
    $mtd:"urljoin"($self_ref, str url) -> str;
    $mtd:"follow"($self_ref, str url, Option[str] callback_name <- None) -> ScrapyRequest;
}

$cls: "JsonResponse" { $field: str url; $field: u16 status; $mtd:"data"($self_ref) -> Any; }

$cls: "ItemLoader" {
    $static $method: "new"(str item_name, &HtmlResponse response) -> ItemLoader;
    $mtd:"add_css"(&mut self, str field_name, str css) -> void;
    $mtd:"add_xpath"(&mut self, str field_name, str xpath) -> void;
    $mtd:"add_value"(&mut self, str field_name, str value) -> void;
    $mtd:"load_item"($self_ref) -> $dict[str, Any];
}

$cls: "LinkExtractor" {
    $static $method: "new"(&$list[str] allow <- [], &$list[str] deny <- [], &$list[str] allow_domains <- []) -> LinkExtractor;
    $mtd:"extract_links"($self_ref, &HtmlResponse response) -> $list[str];
}

$struct: CrawlRule {
    LinkExtractor link_extractor;
    Option[str] callback;
    bool follow;
}

$trait: Spider {
    $fn:"name"(&self) -> str;
    $fn:"start_requests"(&self) -> $list[ScrapyRequest];
    $fn:"parse"(&mut self, &HtmlResponse response) -> Result[$list[Any], BrowserCrawlError];
}

$trait: ItemPipeline {
    $fn:"open_spider"(&mut self, &dyn Spider spider) -> void;
    $fn:"process_item"(&mut self, $dict[str, Any] item, &dyn Spider spider) -> Result[$dict[str, Any], DropItem];
    $fn:"close_spider"(&mut self, &dyn Spider spider) -> void;
}

$trait: DownloaderMiddleware {
    $fn:"process_request"(&mut self, &mut ScrapyRequest request, &dyn Spider spider) -> Result[Option[HtmlResponse], IgnoreRequest];
    $fn:"process_response"(&mut self, &ScrapyRequest request, HtmlResponse response, &dyn Spider spider) -> Result[HtmlResponse, IgnoreRequest];
}

$cls: "RFPDupeFilter"  { $static $method: "new"() -> RFPDupeFilter; $mtd:"request_seen"(&mut self, &ScrapyRequest request) -> bool; }
$cls: "FeedExporter"   { $static $method: "to_uri"(str uri, str fmt <- "jsonlines") -> FeedExporter; }
$cls: "CrawlerProcess" {
    $static $method: "new"(Option[$dict[str, Any]] settings <- None) -> CrawlerProcess;
    $mtd:"crawl"(&mut self, Box[dyn Spider] spider) -> void;
    $mtd:"start"(&mut self) -> Result[void, BrowserCrawlError];
}

# ==========================================
# B. Crawlee for Python Parity ($std::crawlee)
# ==========================================
$struct: ConcurrencySettings { u32 min_concurrency; u32 max_concurrency; u32 desired_concurrency; }
$struct: CrawleeConfiguration { str storage_dir; bool purge_on_start; f64 default_request_timeout_secs; }
$enum: RequestState { UNHANDLED, IN_PROGRESS, HANDLED, ERROR }

$cls: "CrawleeRequest" {
    $field: str url;
    $field: str unique_key;
    $field: str method;
    $field: Option[str] label;
    $field: u32 retry_count;
    $field: RequestState state;
    $field: $dict[str, Any] user_data;
    $static $method: "from_url"(str url, Option[str] label <- None, Option[$dict[str, Any]] user_data <- None) -> CrawleeRequest;
}

$cls: "RequestQueue" {
    $async $static $method: "open"(Option[str] name <- None) -> RequestQueue;
    $async $mtd:"add_request"(&mut self, CrawleeRequest request, bool forefront <- false) -> bool;
    $async $mtd:"fetch_next_request"(&mut self) -> Option[CrawleeRequest];
    $async $mtd:"mark_request_as_handled"(&mut self, &CrawleeRequest request) -> void;
    $async $mtd:"is_empty"($self_ref) -> bool;
}

$cls: "CrawleeDataset" {
    $async $static $method: "open"(Option[str] name <- None) -> CrawleeDataset;
    $async $mtd:"push_data"(&mut self, &$dict[str, Any] item) -> void;
    $async $mtd:"get_data"($self_ref, Option[usize] limit <- None, usize offset <- 0usize) -> $list[$dict[str, Any]];
    $async $mtd:"export_to_json"($self_ref, str path) -> Result[void, BrowserCrawlError];
}

$cls: "KeyValueStore" {
    $async $static $method: "open"(Option[str] name <- None) -> KeyValueStore;
    $async $mtd:"set_value"(&mut self, str key, Any value, Option[str] content_type <- None) -> void;
    $async $mtd:"get_value"($self_ref, str key) -> Option[Any];
}

$cls: "ProxyConfiguration" {
    $static $method: "new"(&$list[str] proxy_urls) -> ProxyConfiguration;
    $async $mtd:"new_proxy_info"($self_ref) -> Option[str];
}

$cls: "SessionPool" {
    $static $method: "new"(u32 max_pool_size <- 1000u32) -> SessionPool;
    $async $mtd:"get_session"(&mut self) -> str;
    $async $mtd:"retire_session"(&mut self, str session_id) -> void;
}

$cls: "AutoscaledPool" {
    $static $method: "new"(ConcurrencySettings concurrency) -> AutoscaledPool;
    $async $mtd:"run"(&mut self) -> Result[void, BrowserCrawlError];
}

$cls: "BeautifulSoupCrawlingContext" {
    $field: CrawleeRequest request;
    $field: Any soup;
    $async $mtd:"push_data"(&mut self, &$dict[str, Any] data) -> void;
    $async $mtd:"enqueue_links"(&mut self, str selector <- "a[href]", Option[str] label <- None) -> void;
}

$cls: "PlaywrightCrawlingContext" {
    $field: CrawleeRequest request;
    $field: Page page;
    $async $mtd:"push_data"(&mut self, &$dict[str, Any] data) -> void;
    $async $mtd:"enqueue_links"(&mut self, str selector <- "a[href]", Option[str] label <- None) -> void;
}

$cls: "HttpCrawler"               { $static $method: "new"(fn(Any) -> void handler) -> HttpCrawler; $async $mtd:"run"(&mut self, &$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "BeautifulSoupCrawler"      { $static $method: "new"(fn(&mut BeautifulSoupCrawlingContext) -> void handler, Option[ProxyConfiguration] proxy_configuration <- None) -> BeautifulSoupCrawler; $async $mtd:"run"(&mut self, &$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "ParselCrawler"             { $static $method: "new"(fn(Any) -> void handler) -> ParselCrawler; $async $mtd:"run"(&mut self, &$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "PlaywrightCrawler"         { $static $method: "new"(fn(&mut PlaywrightCrawlingContext) -> void handler, bool headless <- true, Option[ProxyConfiguration] proxy_configuration <- None) -> PlaywrightCrawler; $async $mtd:"run"(&mut self, &$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "AdaptivePlaywrightCrawler" { $static $method: "new"(fn(Any) -> void handler) -> AdaptivePlaywrightCrawler; $async $mtd:"run"(&mut self, &$list[str] requests) -> Result[void, BrowserCrawlError]; }
```

---

# 5. CRAWLER & BROWSER SCHEDULER STATE MACHINE (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_crawl_queued     { $id: 0; u64 queue_depth; }
$struct: $state_crawl_fetching   { $id: 1; str active_proxy; str browser_engine; }
$struct: $state_crawl_rendering  { $id: 2; bool js_settled; }
$struct: $state_crawl_extracted  { $id: 3; u64 items_pushed; }
$struct: $state_crawl_retired    { $id: 4; str session_id; }

$stmac: ($name <- "crawler_browser_scheduler_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_crawl_queued;
    $transition: ($from <- &$state_crawl_queued, $to <- &$state_crawl_fetching, $guard <- (autoscaler_slot_granted == true)) { $current_state <- &$state_crawl_fetching; }
    $transition: ($from <- &$state_crawl_fetching, $to <- &$state_crawl_rendering, $guard <- (dynamic_dom_required == true)) { $current_state <- &$state_crawl_rendering; }
    $transition: ($from <- &$state_crawl_rendering, $to <- &$state_crawl_extracted, $guard <- (selector_matched == true)) { $current_state <- &$state_crawl_extracted; }
    $transition: ($from <- &$state_crawl_fetching, $to <- &$state_crawl_retired, $guard <- (bot_block_403_429 == true)) { $current_state <- &$state_crawl_retired; }
    $transition: ($from <- &$state_crawl_extracted, $to <- &$state_crawl_queued, $guard <- (next_links_enqueued == true)) { $current_state <- &$state_crawl_queued; }
}

$export: {
    LoadState, WaitUntilState, Keyboard, Mouse, Touchscreen,
    PlaywrightRequest, PlaywrightResponse, PlaywrightRoute, Download, Dialog, ConsoleMessage, FileChooser,
    PlaywrightWebSocket, Video, CDPSession, Tracing, APIResponse, APIRequestContext,
    Locator, FrameLocator, Frame, Page, BrowserContext, Browser, BrowserType, PlaywrightExpect, expect_locator, expect_page,
    SyncPlaywright, AsyncPlaywright, sync_playwright, async_playwright,
    By, Keys, ChromeOptions, FirefoxOptions, EdgeOptions, WebDriverService, SeleniumProxy,
    WebElement, SelectElement, ActionChains, Alert, TargetLocator, WebDriver, ExpectedConditions, WebDriverWait,
    ScrapySelector, ScrapyRequest, FormRequest, HtmlResponse, JsonResponse, ItemLoader, LinkExtractor,
    CrawlRule, Spider, ItemPipeline, DownloaderMiddleware, RFPDupeFilter, FeedExporter, CrawlerProcess,
    ConcurrencySettings, CrawleeConfiguration, RequestState, CrawleeRequest, RequestQueue,
    CrawleeDataset, KeyValueStore, ProxyConfiguration, SessionPool, AutoscaledPool,
    BeautifulSoupCrawlingContext, PlaywrightCrawlingContext,
    HttpCrawler, BeautifulSoupCrawler, ParselCrawler, PlaywrightCrawler, AdaptivePlaywrightCrawler,
    $state_crawl_queued, $state_crawl_fetching, $state_crawl_rendering, $state_crawl_extracted, $state_crawl_retired,
    crawler_browser_scheduler_fsm
};
```

---

# 6. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.crawlee" get { "PlaywrightCrawler", "PlaywrightCrawlingContext" }

$async $fn:"crawl_spa_catalog"(str seed_url) -> Result[void, BrowserCrawlError] {
    $var: PlaywrightCrawler crawler <- PlaywrightCrawler.new(
        fn(&mut PlaywrightCrawlingContext ctx) -> void {
            ctx.page.wait_for_selector("article.product", "visible", 10000.0);
            ctx.push_data({ "url": ctx.request.url });
            ctx.enqueue_links("a.next-page", Some("LIST"));
        }, true, None);
    $ret crawler.run([seed_url]);
}
```

---

# 7. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::playwright`, `selenium`, `scrapy`, `crawlee`)

## 7.1 Error Taxonomy (`BrowserCrawlError`)

All fallible APIs of `$std::playwright`, `$std::selenium`, `$std::scrapy` and `$std::crawlee` in Sections 2-6 return `Result[T, BrowserCrawlError]`; the Playwright-style `PlaywrightError` / `PlaywrightTimeoutError`, Selenium-style `TimeoutException` / `StaleElementReferenceException` / `WebDriverException` and Scrapy `DropItem` / `IgnoreRequest` / Crawlee `CrawleeError` spellings are source-compatible *name aliases* of the variants below (mapping in 7.1.1). The registry row is `BrowserCrawlError | E7260..E7279 | absolute | 9 used (E7260..E7268)` in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.12.

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `BrowserCrawlError` -> `@error_band("E7260..E7279")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7260..E7279")
$enum: BrowserCrawlError : u16 {
    ERR_BROWSER_TIMEOUT         = 7260,   # wait_for_selector / goto / WebDriverWait exceeded timeout_ms
    ERR_BROWSER_STRICT_MODE_VIOLATION  = 7261,   # Locator matched > 1 elements where single element required
    ERR_BROWSER_ELEMENT_DETACHED      = 7262,   # StaleElementReferenceException: DOM node removed before action
    ERR_BROWSER_NAVIGATION_FAILED     = 7263,   # DNS/TLS/HTTP error or aborted navigation
    ERR_BROWSER_CRASHED       = 7264,   # Renderer or WebDriver process exited unexpectedly
    ERR_BROWSER_ROBOTS_DISALLOWED     = 7265,   # Blocked by robots.txt policy when ROBOTSTXT_OBEY = true
    ERR_BROWSER_DROP_ITEM             = 7266,   # Scrapy ItemPipeline intentionally dropped item
    ERR_BROWSER_IGNORE_REQUEST        = 7267,   # DownloaderMiddleware skipped request
    ERR_BROWSER_STORAGE_IO       = 7268    # RequestQueue / CrawleeDataset disk persistence failure
}
```

### 7.1.1 Name-alias map (foreign exception to Vetra variant)

| Foreign name | Origin | Vetra variant |
| :--- | :--- | :--- |
| `playwright.TimeoutError`, `selenium.TimeoutException` | Playwright / Selenium | `ERR_BROWSER_TIMEOUT` |
| `playwright.Error` ("strict mode violation") | Playwright | `ERR_BROWSER_STRICT_MODE_VIOLATION` |
| `StaleElementReferenceException` | Selenium | `ERR_BROWSER_ELEMENT_DETACHED` |
| `net::ERR_*` navigation failures, `WebDriverException` (navigation) | Chromium / Selenium | `ERR_BROWSER_NAVIGATION_FAILED` |
| "Target closed" / `SessionNotCreatedException` | Playwright / Selenium | `ERR_BROWSER_CRASHED` |
| robots.txt denial (`ROBOTSTXT_OBEY`) | Scrapy | `ERR_BROWSER_ROBOTS_DISALLOWED` |
| `scrapy.exceptions.DropItem` | Scrapy | `ERR_BROWSER_DROP_ITEM` |
| `scrapy.exceptions.IgnoreRequest` | Scrapy | `ERR_BROWSER_IGNORE_REQUEST` |
| `OSError` on queue / dataset persistence | Crawlee | `ERR_BROWSER_STORAGE_IO` |

## 7.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Process Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `Browser` / `WebDriver` | Owns browser/driver child process; sends graceful close + SIGKILL fallback on `$drop` | Async-safe via single CDP/BiDi multiplexed pipe | Launch ~200–600 ms; reuse one `Browser` with many `BrowserContext`s |
| `BrowserContext` | Isolated incognito profile (cookies, localStorage, proxy) | Context-affine; pages within context share cookies | ~5–15 ms to create |
| `Page` / `Locator` | `Locator` is a lazy selector recipe (zero DOM handle leak) | Not thread-safe; bind 1 `Page` per `$routine` | Auto-waits for visibility, stability, and enabled state |
| `RequestQueue` / `CrawleeDataset` | Disk-backed WAL + in-memory index under `storage_dir` | Concurrent `$routine` safe (internal async lock) | `add_request` O(1) hash dedup by `unique_key` |
| `AutoscaledPool` | Dynamically scales `$routine` concurrency based on CPU/RAM pressure | Internal work-stealing scheduler | Bounded by `[min_concurrency, max_concurrency]` |

## 7.3 Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `Locator` matching multiple elements | Action methods (`click`, `fill`, `inner_text`) fail with `BrowserCrawlError::ERR_BROWSER_STRICT_MODE_VIOLATION` unless `.first()` / `.nth(i)` is selected |
| DOM re-render during interaction | `Locator` re-evaluates selector automatically; `WebElement` fails with `BrowserCrawlError::ERR_BROWSER_ELEMENT_DETACHED` |
| `RequestQueue::add_request` with duplicate `unique_key` | Returns `false` (`was_already_present`) and does not re-enqueue |
| HTTP `403` / `429` in `Crawlee` | `SessionPool::retire_session` marks session bad and rotates proxy/cookies on retry |
| `PlaywrightCrawler` with `headless = false` without `$DISPLAY` | Fails fast with `BrowserCrawlError::ERR_BROWSER_CRASHED` (Linux requires X11/Wayland or Xvfb) |

## 7.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::playwright`, `selenium`, `scrapy`, `crawlee`) | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Browser automation | `Playwright`, `Page`, `Locator` | Chrome DevTools Protocol over `libwebsockets` / `Boost.Beast` (no first-party C++ Playwright) | `playwright.sync_api` / `async_api` | `chromiumoxide` / `playwright-rs` | `com.microsoft.playwright` |
| WebDriver | `WebDriver`, `WebElement` | `webdriverxx` (W3C WebDriver REST client) | `selenium.webdriver` | `thirtyfour` / `fantoccini` | `org.openqa.selenium` |
| Spider / Crawler | `Spider`, `CrawlerProcess` | `libcurl` multi-handle + `gumbo-parser` (hand-rolled scheduler) | `scrapy.Spider` | `spider` | `webmagic` / `crawler4j` |
| Autoscaled queue | `AutoscaledPool`, `RequestQueue` | custom thread pool + `RocksDB` / `LMDB` queue | `crawlee` | custom `tokio` + `sled` | N/A |

## 7.5 Platform Notes & Test / Benchmark Guidance

- **Linux Containers**: Set `--disable-dev-shm-usage` or mount `/dev/shm >= 1 GiB` for Chromium tabs; `Browser` cleans up zombie processes on `$drop`.

```vetra
$test: "scrapy_selector_and_rfp_dupefilter" {
    $var: HtmlResponse resp <- HtmlResponse::from_html("https://vetra.local", "<html><body><a href='/p/1'>One</a></body></html>");
    $var: $list[str] links <- resp.css("a::attr(href)").getall();
    assert_eq(links.len(), 1usize);
    $var: RFPDupeFilter df <- RFPDupeFilter::new();
    $var: ScrapyRequest req <- ScrapyRequest::new("https://vetra.local/p/1");
    assert_false(df.request_seen(&req));
    assert_true(df.request_seen(&req));
}

$bench: "parsel_css_extract_100_nodes" {
    $var: str html <- "<ul>" + "<li>x</li>".repeat(100usize) + "</ul>";   # 100 <li> nodes
    $var: HtmlResponse resp <- HtmlResponse::from_html("https://vetra.local", html);
    $var: $list[str] out <- resp.css("li::text").getall();
    assert_eq(out.len(), 100usize);
}
```
