# Vetra Compiler: Identifier, File & Directory Naming & Encoding Specification

> **Scope:**
>
> * **Identifiers (Sections 1–7):** Applies to **variables**, **containers**, and **objects** defined in Vetra—with the exception of the **compiler's special kernels and objects**.
>
> * **Files, Packages & Directories (Section 8):** Applies to all source files, package folders, and directory names processed by the Vetra toolchain (**VDK**, **VRE**, **VVM**, etc.).

## Part I: Variable, Container & Object Naming

### 1. Allowed Character Set & 6-Bit Encoding

Identifier names (variables, containers, and objects) may only use characters from the following 64-character set, encoded in Vetra's 6-bit format (`0x00` to `0x3F`):

```text
$_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789
```

* **`0x00`**: `$`
* **`0x01`**: `_`
* **`0x02` – `0x1B`**: `a` – `z`
* **`0x1C` – `0x35`**: `A` – `Z`
* **`0x36` – `0x3F`**: `0` – `9`

### 2. Special Prefix/Suffix Character (`$`)

* The `$` character is reserved exclusively for special compiler-recognized names and variables.
* **Placement:** `$` may appear at most **once** at the beginning, **once** at the end, or **once at both ends**.
  * **Valid patterns:** `$name`, `name$`, `$name$`
  * **Invalid patterns:** `$$name`, `name$$`, `$$$name`, `na$me` (consecutive `$` characters or `$` in the middle of a name are strictly forbidden).
* **Validation:** If a name using `$` is not registered/recognized by the compiler, the compiler will throw an error.

### 3. Underscore Rules (`_`)

* **Special Kernel Objects:** Identifiers with **exactly two** consecutive underscores at the beginning, at the end, or at both ends are reserved exclusively for special kernel objects.
  * **Reserved patterns:** `__name`, `name__`, `__name__`
  * **Validation:** If a reserved kernel object name is not recognized by the compiler, the compiler will throw an error.
* **Regular Identifiers:** All other underscore placements are permitted for standard variable, container, and object names, including:
  * Single leading/trailing underscores: `_name`, `name_`, `_name_`
  * Three or more leading/trailing underscores: `___name`, `name___`, `___name___`
  * Any number of underscores (consecutive or non-consecutive) in the middle of a name: `foo_bar`, `foo__bar`, `foo___bar`

### 4. Numeric Characters (`0`–`9`)

* **Standard Names:** Regular variable, container, and object names **must not** start with a digit. Digits are allowed in the middle or at the end of a name (e.g., `var1`, `v2ar`).
* **Prefixed Names:** Names starting with `_` followed by a digit (e.g., `_1`) are valid standard identifiers.
* **Special Registered Names:** Names such as `$1`, `__1`, `1__`, and `__1__` are permitted **only** if those specific special variables or kernel objects are registered with the compiler.

### 5. Forbidden Characters

* Any character outside the 64-character set defined in **Rule 1** is strictly forbidden in identifier names. Encountering any external character will cause the compiler to throw an error.

### 6. 8-Bit Byte Encoding Format

Each character is represented in an **8-bit byte**, where the **2 most significant bits (MSB, bits 7–6)** define the character class and the **6 least significant bits (LSB, bits 5–0)** hold the character value.

| MSB (Bits 7–6) | Hex Range | Description |
| :--- | :--- | :--- |
| `0b00` | `0x00` – `0x3F` | `NULL` and remaining ASCII characters not included in `0b01` |
| `0b01` | `0x40` – `0x7F` | Vetra identifier characters (`0x40` = `$`, `0x41` = `_`, ..., `0x7F` = `9`) |
| `0b10` | `0x80` – `0xBF` | Vetra file, package, & directory name characters (`0x80` = `a`, ..., `0xBF` = `-`) |
| `0b11` | `0xC0` – `0xFF` | Reserved / unassigned for future use |

#### 6.1 `0b00` Sector (`0x00` – `0x3F`)

The `0b00` sector contains `NULL` (`0x00`) along with the remaining ASCII characters that are not included in the `0b01` identifier charset (none of which are permitted inside identifier names):

* **`NULL`** (`\0`, `0x00`)
* **Remaining Printable ASCII Characters (31 characters):**

```text
 !"#$%&'()*+,-./:;<=>?@[\]^`{|}~
```
*(excluding `$` and `_`, which are already in `0b01`)*

```text
 !"#%&'()*+,-./:;<=>?@[\]^`{|}~
```

### 7. Name Length & VBF Identifier Table Storage

* **Length Limit:** Identifier names have **no hard maximum length**, as they are indexed when the source code is lowered to **Vetra Bytecode Format (VBF)**.
* **Best Practice:** It is recommended to keep names to **64 characters or fewer** for readability and maintainability.
* **VBF Table Packing:** Because all characters in an identifier name belong to the Vetra identifier class (`0b01`), the 2 MSB bits are stripped for all characters after the first to save space:
  * **First character:** Stored as **8 bits** (retaining the 2-bit MSB prefix + 6-bit character value).
  * **All subsequent characters:** Stored as **6 bits** each (MSB prefix stripped).

## Part II: File, Package & Directory Naming

### 8. Files, Package Folders & Directory Names

All Vetra source files, package folders, and directory names must strictly adhere to the following rules.

#### 8.1 Toolchain Enforcement (VDK / VRE / VVM)

* The **Vetra Development Kit (VDK)**, **Vetra Runtime Environment (VRE)**, **Vetra Virtual Machine (VVM)**, and all associated tools (compiler, interpreter, debugger, bundler, etc.) **strictly reject** any operation—compiling, executing, interpreting, or debugging—if any file, package folder, or directory name violates these rules.

#### 8.2 Allowed Character Set & 6-Bit Encoding (`0b10` Sector)

* File, package, and directory names may **only** contain characters from the following 64-character set:

```text
abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-
```

* **MSB Prefix:** Characters in file, package, and directory names use **`0b10`** in the **2 most significant bits (bits 7–6)**, mapping to byte values **`0x80` – `0xBF`** (filling all 64 slots).

| 6-Bit Index | 8-Bit Byte (`0b10xxxxxx`) | Characters |
| :--- | :--- | :--- |
| `0x00` – `0x19` | `0x80` – `0x99` | `a` – `z` |
| `0x1A` – `0x33` | `0x9A` – `0xB3` | `A` – `Z` |
| `0x34` – `0x3D` | `0xB4` – `0xBD` | `0` – `9` |
| `0x3E` | `0xBE` | `_` |
| `0x3F` | `0xBF` | `-` |

#### 8.3 Rule Applicability (`$` Dropped, `_` and Digits Kept)

* **No `$` Rule (Rule 2 Omitted):** The `$` character is not part of the file/directory charset and is completely disallowed. Rule 2 does not apply.
* **Underscore Rules (Consistent with Rule 3):**
  * **Reserved Patterns:** Names with **exactly two** consecutive underscores at the start, end, or both (`__name`, `name__`, `__name__`) are reserved for special kernel/system files or packages and rejected if not recognized by the toolchain.
  * **Standard Names:** Single underscores (`_name`, `name_`, `_name_`), three or more consecutive underscores (`___name`, `name___`, `___name___`), and any underscores in the middle (`my_pkg`, `my__dir`) are permitted.
* **Numeric Rules (Consistent with Rule 4):**
  * **Standard Names:** File, package, and directory names **must not** start with a digit (`0`–`9`), though digits are allowed in the middle or at the end (e.g., `pkg1`, `mod2_core`).
  * **Prefixed Names:** Names starting with `_` or `-` followed by a digit (e.g., `_1`, `-1`) are valid standard names.
  * **Special Registered Names:** Names such as `__1`, `1__`, and `__1__` are permitted **only** if registered as special system/kernel files or packages.