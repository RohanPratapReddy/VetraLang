# STANDARD BROWSER AUTOMATION & HIGH-VOLUME WEB CRAWLING LIBRARY ($std::browser, $std::playwright, $std::selenium, $std::scrapy, $std::crawlee)

- **NOTE**: This specification defines **`$std::browser`**, **`$std::playwright`** (Chromium/Firefox/WebKit async & sync automation), **`$std::selenium`** (`WebDriver`, `WebElement`, `ActionChains`, `WebDriverWait`), **`$std::scrapy`** (asynchronous `Spider`/`CrawlSpider`/middlewares/pipelines/feeds), and **`$std::crawlee`** (`BeautifulSoupCrawler`, `ParselCrawler`, `PlaywrightCrawler`, `HttpCrawler`, `AdaptivePlaywrightCrawler`, `RequestQueue`, `Dataset`, `KeyValueStore`), registered natively in **`$default`** (spec `#111`).
- **NOTE**: Composes directly with HTTP transport in [`std-http-client-library.md`](std-http-client-library.md), HTML/XPath/CSS/article extractors in [`std-file-xml-html-library.md`](../file/std-file-xml-html-library.md), and the `CuckooUrlFilter` + `FlatDomNodeArena` primitives in [`network-engine.md`](../../engines/network-engine.md) without duplication.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$async`). Traditional dunder syntax is strictly forbidden.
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
    $async $mtd:"down"(str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"up"(str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"press"(str key, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"type"(str text, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"insert_text"(str text) -> Result[void, BrowserCrawlError];
}

$cls: "Mouse" {
    $async $mtd:"move"(f64 x, f64 y, u32 steps <- 1u32) -> Result[void, BrowserCrawlError];
    $async $mtd:"click"(f64 x, f64 y, str button <- "left", u32 click_count <- 1u32, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"dblclick"(f64 x, f64 y, str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"down"(str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"up"(str button <- "left") -> Result[void, BrowserCrawlError];
    $async $mtd:"wheel"(f64 delta_x, f64 delta_y) -> Result[void, BrowserCrawlError];
}

$cls: "Touchscreen" {
    $async $mtd:"tap"(f64 x, f64 y) -> Result[void, BrowserCrawlError];
}

$cls: "PlaywrightRequest" {
    $field: str url;
    $field: str method;
    $field: str resource_type;
    $field: $dict[str, str] headers;
    $mtd:"post_data_json"() -> Option[Any];
    $async $mtd:"response"() -> Option[PlaywrightResponse];
}

$cls: "PlaywrightResponse" {
    $field: u16 status;
    $field: str status_text;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: bool ok;
    $async $mtd:"body"() -> $buf[u8];
    $async $mtd:"text"() -> str;
    $async $mtd:"json"() -> Any;
}

$cls: "PlaywrightRoute" {
    $field: PlaywrightRequest request;
    $async $mtd:"continue_req"(Option[str] url <- None, Option[str] method <- None, Option[$dict[str, str]] headers <- None) -> Result[void, BrowserCrawlError];
    $async $mtd:"fulfill"(u16 status <- 200u16, Option[$dict[str, str]] headers <- None, Option[$buf[u8]] body <- None, Option[str] content_type <- None) -> Result[void, BrowserCrawlError];
    $async $mtd:"abort"(str error_code <- "failed") -> Result[void, BrowserCrawlError];
    $async $mtd:"fetch"() -> Result[APIResponse, BrowserCrawlError];
}

$cls: "Download"        { $field: str url; $field: str suggested_filename; $async $mtd:"save_as"(str path) -> Result[void, BrowserCrawlError]; $async $mtd:"path"() -> Result[str, BrowserCrawlError]; }
$cls: "Dialog"          { $field: str message; $field: str default_value; $async $mtd:"accept"(str prompt_text <- "") -> void; $async $mtd:"dismiss"() -> void; }
$cls: "ConsoleMessage"  { $field: str kind; $field: str text; }
$cls: "FileChooser"     { $async $mtd:"set_files"(&$list[str] files) -> Result[void, BrowserCrawlError]; }
$cls: "PlaywrightWebSocket" { $field: str url; $mtd:"is_closed"() -> bool; }
$cls: "Video"           { $async $mtd:"path"() -> Result[str, BrowserCrawlError]; $async $mtd:"save_as"(str path) -> Result[void, BrowserCrawlError]; }

$cls: "CDPSession" {
    $async $mtd:"send"(str method, Option[$dict[str, Any]] params <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"detach"() -> void;
}

$cls: "Tracing" {
    $async $mtd:"start"(bool screenshots <- false, bool snapshots <- false, bool sources <- false) -> Result[void, BrowserCrawlError];
    $async $mtd:"stop"(Option[str] path <- None) -> Result[void, BrowserCrawlError];
}

$cls: "APIResponse" {
    $field: u16 status;
    $field: str url;
    $field: bool ok;
    $field: $dict[str, str] headers;
    $async $mtd:"body"() -> $buf[u8];
    $async $mtd:"text"() -> str;
    $async $mtd:"json"() -> Any;
}

$cls: "APIRequestContext" {
    $async $mtd:"get"(str url, Option[$dict[str, str]] headers <- None) -> Result[APIResponse, BrowserCrawlError];
    $async $mtd:"post"(str url, Option[Any] data <- None, Option[$dict[str, str]] headers <- None) -> Result[APIResponse, BrowserCrawlError];
    $async $mtd:"storage_state"(Option[str] path <- None) -> Any;
    $async $mtd:"dispose"() -> void;
}

$cls: "Locator" {
    $mtd:"locator"(str selector) -> Locator;
    $mtd:"first"() -> Locator;
    $mtd:"last"() -> Locator;
    $mtd:"nth"(usize index) -> Locator;
    $mtd:"filter"(Option[str] has_text <- None, Option[&Locator] has <- None) -> Locator;
    $async $mtd:"click"(str button <- "left", u32 click_count <- 1u32, bool force <- false, f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"fill"(str value, bool force <- false) -> Result[void, BrowserCrawlError];
    $async $mtd:"type"(str text, f64 delay_ms <- 0.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"press"(str key) -> Result[void, BrowserCrawlError];
    $async $mtd:"check"() -> Result[void, BrowserCrawlError];
    $async $mtd:"uncheck"() -> Result[void, BrowserCrawlError];
    $async $mtd:"select_option"(&$list[str] values) -> Result[$list[str], BrowserCrawlError];
    $async $mtd:"hover"() -> Result[void, BrowserCrawlError];
    $async $mtd:"wait_for"(str state <- "visible", f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"inner_text"() -> Result[str, BrowserCrawlError];
    $async $mtd:"text_content"() -> Result[Option[str], BrowserCrawlError];
    $async $mtd:"inner_html"() -> Result[str, BrowserCrawlError];
    $async $mtd:"get_attribute"(str name) -> Result[Option[str], BrowserCrawlError];
    $async $mtd:"is_visible"() -> bool;
    $async $mtd:"is_enabled"() -> bool;
    $async $mtd:"count"() -> usize;
    $async $mtd:"all"() -> $list[Locator];
    $async $mtd:"screenshot"(Option[str] path <- None) -> Result[$buf[u8], BrowserCrawlError];
}

$cls: "FrameLocator" {
    $mtd:"locator"(str selector) -> Locator;
    $mtd:"frame_locator"(str selector) -> FrameLocator;
}

$cls: "Frame" {
    $field: str url;
    $field: str name;
    $async $mtd:"goto"(str url, WaitUntilState wait_until <- WaitUntilState::load) -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $mtd:"locator"(str selector) -> Locator;
    $async $mtd:"content"() -> Result[str, BrowserCrawlError];
    $async $mtd:"evaluate"(str expression, Option[Any] arg <- None) -> Result[Any, BrowserCrawlError];
}

$cls: "Page" {
    $field: str url;
    $field: Keyboard keyboard;
    $field: Mouse mouse;
    $field: Touchscreen touchscreen;

    $async $mtd:"goto"(str url, WaitUntilState wait_until <- WaitUntilState::load, f64 timeout_ms <- 30000.0) -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"reload"() -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"go_back"() -> Result[Option[PlaywrightResponse], BrowserCrawlError];
    $async $mtd:"wait_for_selector"(str selector, str state <- "visible", f64 timeout_ms <- 30000.0) -> Result[Option[Locator], BrowserCrawlError];
    $async $mtd:"wait_for_load_state"(LoadState state <- LoadState::load) -> Result[void, BrowserCrawlError];
    $async $mtd:"wait_for_url"(str url_pattern, f64 timeout_ms <- 30000.0) -> Result[void, BrowserCrawlError];
    $mtd:"locator"(str selector) -> Locator;
    $mtd:"frame_locator"(str selector) -> FrameLocator;
    $mtd:"get_by_role"(str role, Option[str] name <- None) -> Locator;
    $mtd:"get_by_text"(str text, bool exact <- false) -> Locator;
    $mtd:"get_by_label"(str text, bool exact <- false) -> Locator;
    $mtd:"get_by_test_id"(str test_id) -> Locator;
    $mtd:"main_frame"() -> Frame;
    $mtd:"frames"() -> $list[Frame];
    $async $mtd:"evaluate"(str expression, Option[Any] arg <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"add_init_script"(str script) -> Result[void, BrowserCrawlError];
    $async $mtd:"route"(str url_pattern, fn(&mut PlaywrightRoute) -> void handler) -> Result[void, BrowserCrawlError];
    $async $mtd:"content"() -> Result[str, BrowserCrawlError];
    $async $mtd:"title"() -> Result[str, BrowserCrawlError];
    $async $mtd:"screenshot"(Option[str] path <- None, bool full_page <- false) -> Result[$buf[u8], BrowserCrawlError];
    $async $mtd:"pdf"(Option[str] path <- None, str format <- "Letter") -> Result[$buf[u8], BrowserCrawlError];
    $mtd:"context"() -> &BrowserContext;
    $async $mtd:"close"() -> void;
}

$cls: "BrowserContext" {
    $field: Tracing tracing;
    $field: APIRequestContext request;
    $async $mtd:"new_page"() -> Result[Page, BrowserCrawlError];
    $mtd:"pages"() -> $list[Page];
    $async $mtd:"add_cookies"(&$list[$dict[str, Any]] cookies) -> Result[void, BrowserCrawlError];
    $async $mtd:"cookies"(Option[$list[str]] urls <- None) -> $list[$dict[str, Any]];
    $async $mtd:"storage_state"(Option[str] path <- None) -> Result[Any, BrowserCrawlError];
    $async $mtd:"route"(str url_pattern, fn(&mut PlaywrightRoute) -> void handler) -> Result[void, BrowserCrawlError];
    $async $mtd:"new_cdp_session"(&Page page) -> Result[CDPSession, BrowserCrawlError];
    $async $mtd:"set_extra_http_headers"(&$dict[str, str] headers) -> void;
    $async $mtd:"close"() -> void;
}

$cls: "Browser" {
    $mtd:"version"() -> str;
    $mtd:"is_connected"() -> bool;
    $async $mtd:"new_context"(Option[str] user_agent <- None, Option[(u32, u32)] viewport <- None, Option[str] storage_state <- None, Option[$dict[str, str]] proxy <- None) -> Result[BrowserContext, BrowserCrawlError];
    $async $mtd:"new_page"() -> Result[Page, BrowserCrawlError];
    $async $mtd:"close"() -> void;
}

$cls: "BrowserType" {
    $field: str name;
    $async $mtd:"launch"(bool headless <- true, &$list[str] args <- [], Option[str] executable_path <- None, Option[$dict[str, str]] proxy <- None, f64 slow_mo <- 0.0) -> Result[Browser, BrowserCrawlError];
    $async $mtd:"launch_persistent_context"(str user_data_dir, bool headless <- true) -> Result[BrowserContext, BrowserCrawlError];
    $async $mtd:"connect"(str ws_endpoint) -> Result[Browser, BrowserCrawlError];
    $async $mtd:"connect_over_cdp"(str endpoint_url) -> Result[Browser, BrowserCrawlError];
}

$cls: "PlaywrightExpect" {
    $async $mtd:"to_be_visible"(&Locator loc, f64 timeout_ms <- 5000.0) -> Result[void, BrowserCrawlError];
    $async $mtd:"to_have_text"(&Locator loc, str expected) -> Result[void, BrowserCrawlError];
    $async $mtd:"to_have_url"(&Page page, str url_or_regex) -> Result[void, BrowserCrawlError];
}

$cls: "SyncPlaywright"  { $field: BrowserType chromium; $field: BrowserType firefox; $field: BrowserType webkit; $mtd:"stop"() -> void; }
$cls: "AsyncPlaywright" { $field: BrowserType chromium; $field: BrowserType firefox; $field: BrowserType webkit; $async $mtd:"stop"() -> void; }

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
    $mtd:"add_argument"(str argument) -> void;
    $mtd:"add_experimental_option"(str name, Any value) -> void;
    $mtd:"set_capability"(str name, Any value) -> void;
    $field: str binary_location;
}
$cls: "FirefoxOptions" { $static $method: "new"() -> FirefoxOptions; $mtd:"add_argument"(str argument) -> void; $mtd:"set_preference"(str name, Any value) -> void; }
$cls: "EdgeOptions"    { $static $method: "new"() -> EdgeOptions;    $mtd:"add_argument"(str argument) -> void; }
$cls: "WebDriverService" { $static $method: "new"(Option[str] executable_path <- None, u16 port <- 0u16) -> WebDriverService; }
$cls: "SeleniumProxy"    { $static $method: "new"(Option[str] http_proxy <- None, Option[str] ssl_proxy <- None, Option[str] socks_proxy <- None) -> SeleniumProxy; }

$cls: "WebElement" {
    $field: str tag_name;
    $field: str text;
    $mtd:"click"() -> Result[void, WebDriverException];
    $mtd:"send_keys"(&$list[str] value) -> Result[void, WebDriverException];
    $mtd:"clear"() -> Result[void, WebDriverException];
    $mtd:"submit"() -> Result[void, WebDriverException];
    $mtd:"get_attribute"(str name) -> Option[str];
    $mtd:"get_dom_attribute"(str name) -> Option[str];
    $mtd:"value_of_css_property"(str property_name) -> str;
    $mtd:"is_displayed"() -> bool;
    $mtd:"is_enabled"() -> bool;
    $mtd:"is_selected"() -> bool;
    $mtd:"find_element"(By by, str value) -> Result[WebElement, NoSuchElementException];
    $mtd:"find_elements"(By by, str value) -> $list[WebElement];
    $mtd:"screenshot_as_png"() -> Result[$buf[u8], WebDriverException];
}

$cls: "SelectElement" {
    $static $method: "new"(WebElement webelement) -> Result[SelectElement, WebDriverException];
    $mtd:"select_by_index"(usize index) -> Result[void, NoSuchElementException];
    $mtd:"select_by_value"(str value) -> Result[void, NoSuchElementException];
    $mtd:"select_by_visible_text"(str text) -> Result[void, NoSuchElementException];
    $mtd:"deselect_all"() -> void;
    $mtd:"all_selected_options"() -> $list[WebElement];
}

$cls: "ActionChains" {
    $static $method: "new"(&WebDriver driver) -> ActionChains;
    $mtd:"move_to_element"(&WebElement to_element) -> Self;
    $mtd:"click"(Option[&WebElement] on_element <- None) -> Self;
    $mtd:"double_click"(Option[&WebElement] on_element <- None) -> Self;
    $mtd:"context_click"(Option[&WebElement] on_element <- None) -> Self;
    $mtd:"drag_and_drop"(&WebElement source, &WebElement target) -> Self;
    $mtd:"key_down"(str value, Option[&WebElement] element <- None) -> Self;
    $mtd:"key_up"(str value, Option[&WebElement] element <- None) -> Self;
    $mtd:"send_keys"(&$list[str] keys) -> Self;
    $mtd:"pause"(f64 seconds) -> Self;
    $mtd:"perform"() -> Result[void, WebDriverException];
}

$cls: "Alert" {
    $field: str text;
    $mtd:"accept"() -> void;
    $mtd:"dismiss"() -> void;
    $mtd:"send_keys"(str keys_to_send) -> void;
}

$cls: "TargetLocator" {
    $mtd:"frame"(Any frame_reference) -> Result[void, WebDriverException];
    $mtd:"default_content"() -> void;
    $mtd:"parent_frame"() -> void;
    $mtd:"window"(str window_name) -> Result[void, WebDriverException];
    $mtd:"alert"() -> Alert;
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
    $mtd:"get"(str url) -> Result[void, WebDriverException];
    $mtd:"find_element"(By by, str value) -> Result[WebElement, NoSuchElementException];
    $mtd:"find_elements"(By by, str value) -> $list[WebElement];
    $mtd:"execute_script"(str script, &$list[Any] args <- []) -> Result[Any, WebDriverException];
    $mtd:"execute_async_script"(str script, &$list[Any] args <- []) -> Result[Any, WebDriverException];
    $mtd:"implicitly_wait"(f64 time_to_wait) -> void;
    $mtd:"set_page_load_timeout"(f64 time_to_wait) -> void;
    $mtd:"add_cookie"(&$dict[str, Any] cookie_dict) -> void;
    $mtd:"get_cookies"() -> $list[$dict[str, Any]];
    $mtd:"switch_to"() -> TargetLocator;
    $mtd:"get_screenshot_as_png"() -> $buf[u8];
    $mtd:"close"() -> void;
    $mtd:"quit"() -> void;
}

$cls: "ExpectedConditions" {
    $static $method: "presence_of_element_located"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "visibility_of_element_located"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "element_to_be_clickable"(By by, str value) -> fn(&WebDriver) -> Option[WebElement];
    $static $method: "text_to_be_present_in_element"(By by, str value, str text) -> fn(&WebDriver) -> bool;
}

$cls: "WebDriverWait" {
    $static $method: "new"(&WebDriver driver, f64 timeout_secs, f64 poll_frequency <- 0.5) -> WebDriverWait;
    $mtd:"until"[T](fn(&WebDriver) -> Option[T] method, str message <- "") -> Result[T, TimeoutException];
    $mtd:"until_not"[T](fn(&WebDriver) -> Option[T] method, str message <- "") -> Result[void, TimeoutException];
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
    $mtd:"css"(str query) -> $list[ScrapySelector];
    $mtd:"xpath"(str query) -> $list[ScrapySelector];
    $mtd:"get"(Option[str] default_val <- None) -> Option[str];
    $mtd:"getall"() -> $list[str];
    $mtd:"re"(str pattern) -> $list[str];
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
    $mtd:"css"(str query) -> $list[ScrapySelector];
    $mtd:"xpath"(str query) -> $list[ScrapySelector];
    $mtd:"urljoin"(str url) -> str;
    $mtd:"follow"(str url, Option[str] callback_name <- None) -> ScrapyRequest;
}

$cls: "JsonResponse" { $field: str url; $field: u16 status; $mtd:"data"() -> Any; }

$cls: "ItemLoader" {
    $static $method: "new"(str item_name, &HtmlResponse response) -> ItemLoader;
    $mtd:"add_css"(str field_name, str css) -> void;
    $mtd:"add_xpath"(str field_name, str xpath) -> void;
    $mtd:"add_value"(str field_name, str value) -> void;
    $mtd:"load_item"() -> $dict[str, Any];
}

$cls: "LinkExtractor" {
    $static $method: "new"(&$list[str] allow <- [], &$list[str] deny <- [], &$list[str] allow_domains <- []) -> LinkExtractor;
    $mtd:"extract_links"(&HtmlResponse response) -> $list[str];
}

$struct: CrawlRule {
    LinkExtractor link_extractor;
    Option[str] callback;
    bool follow;
}

$trait: Spider {
    $fn:"name"() -> str;
    $fn:"start_requests"() -> $list[ScrapyRequest];
    $fn:"parse"(&HtmlResponse response) -> Result[$list[Any], BrowserCrawlError];
}

$trait: ItemPipeline {
    $fn:"open_spider"(&dyn Spider spider) -> void;
    $fn:"process_item"($dict[str, Any] item, &dyn Spider spider) -> Result[$dict[str, Any], DropItem];
    $fn:"close_spider"(&dyn Spider spider) -> void;
}

$trait: DownloaderMiddleware {
    $fn:"process_request"(&mut ScrapyRequest request, &dyn Spider spider) -> Result[Option[HtmlResponse], IgnoreRequest];
    $fn:"process_response"(&ScrapyRequest request, HtmlResponse response, &dyn Spider spider) -> Result[HtmlResponse, IgnoreRequest];
}

$cls: "RFPDupeFilter"  { $static $method: "new"() -> RFPDupeFilter; $mtd:"request_seen"(&ScrapyRequest request) -> bool; }
$cls: "FeedExporter"   { $static $method: "to_uri"(str uri, str fmt <- "jsonlines") -> FeedExporter; }
$cls: "CrawlerProcess" {
    $static $method: "new"(Option[$dict[str, Any]] settings <- None) -> CrawlerProcess;
    $mtd:"crawl"(Box[dyn Spider] spider) -> void;
    $mtd:"start"() -> Result[void, BrowserCrawlError];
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
    $async $mtd:"add_request"(CrawleeRequest request, bool forefront <- false) -> bool;
    $async $mtd:"fetch_next_request"() -> Option[CrawleeRequest];
    $async $mtd:"mark_request_as_handled"(&CrawleeRequest request) -> void;
    $async $mtd:"is_empty"() -> bool;
}

$cls: "CrawleeDataset" {
    $async $static $method: "open"(Option[str] name <- None) -> CrawleeDataset;
    $async $mtd:"push_data"(&$dict[str, Any] item) -> void;
    $async $mtd:"get_data"(Option[usize] limit <- None, usize offset <- 0usize) -> $list[$dict[str, Any]];
    $async $mtd:"export_to_json"(str path) -> Result[void, BrowserCrawlError];
}

$cls: "KeyValueStore" {
    $async $static $method: "open"(Option[str] name <- None) -> KeyValueStore;
    $async $mtd:"set_value"(str key, Any value, Option[str] content_type <- None) -> void;
    $async $mtd:"get_value"(str key) -> Option[Any];
}

$cls: "ProxyConfiguration" {
    $static $method: "new"(&$list[str] proxy_urls) -> ProxyConfiguration;
    $async $mtd:"new_proxy_info"() -> Option[str];
}

$cls: "SessionPool" {
    $static $method: "new"(u32 max_pool_size <- 1000u32) -> SessionPool;
    $async $mtd:"get_session"() -> str;
    $async $mtd:"retire_session"(str session_id) -> void;
}

$cls: "AutoscaledPool" {
    $static $method: "new"(ConcurrencySettings concurrency) -> AutoscaledPool;
    $async $mtd:"run"() -> Result[void, BrowserCrawlError];
}

$cls: "BeautifulSoupCrawlingContext" {
    $field: CrawleeRequest request;
    $field: Any soup;
    $async $mtd:"push_data"(&$dict[str, Any] data) -> void;
    $async $mtd:"enqueue_links"(str selector <- "a[href]", Option[str] label <- None) -> void;
}

$cls: "PlaywrightCrawlingContext" {
    $field: CrawleeRequest request;
    $field: Page page;
    $async $mtd:"push_data"(&$dict[str, Any] data) -> void;
    $async $mtd:"enqueue_links"(str selector <- "a[href]", Option[str] label <- None) -> void;
}

$cls: "HttpCrawler"               { $static $method: "new"(fn(Any) -> void handler) -> HttpCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "BeautifulSoupCrawler"      { $static $method: "new"(fn(&mut BeautifulSoupCrawlingContext) -> void handler, Option[ProxyConfiguration] proxy_configuration <- None) -> BeautifulSoupCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "ParselCrawler"             { $static $method: "new"(fn(Any) -> void handler) -> ParselCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "PlaywrightCrawler"         { $static $method: "new"(fn(&mut PlaywrightCrawlingContext) -> void handler, bool headless <- true, Option[ProxyConfiguration] proxy_configuration <- None) -> PlaywrightCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
$cls: "AdaptivePlaywrightCrawler" { $static $method: "new"(fn(Any) -> void handler) -> AdaptivePlaywrightCrawler; $async $mtd:"run"(&$list[str] requests) -> Result[void, BrowserCrawlError]; }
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
    $var: HtmlResponse resp <- HtmlResponse::from_html("https://vetra.local", "<html><body><a href='/p/1'>One[/a]</body></html>");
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


## Additional source libraries: browser automation (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `pyautogui` | screen, mouse and keyboard automation | desktop input injection is a platform bridge, not built; page level automation is the browser module |
| `puppeteer` | drives a browser over its debugging protocol | browser automation sessions of the scraping module (page, element, navigation, evaluate) |
