# SAMPLE LIBRARY ($std::sample)

## Table of contents
- 1. Overview

# 1. OVERVIEW AND ARCHITECTURE

## 1.1 Allocation tiers

### 1.1.1 Details

## Notes

# 2. ERRORS AND CODES

## 2.1 Error table (E1001)

| Code | Name |
| :--- | :--- |
| `E1001` | `ERR_SAMPLE_BAD` |
| `E10020` | `ERR_SAMPLE_WORSE` |
| (legacy) | `ERR_SAMPLE_001` |
| band | `E1100..E1199` |

```vetra
$enum: SampleError : u16 {
    ERR_SAMPLE_ENUM = 1005,
    ERR_SAMPLE_OTHER = 1006
}
| `E9999` | `ERR_SAMPLE_INSIDE_FENCE` |
```

# 3. EXPORT DECLARATIONS ($export)

#### level four heading is not a section

```vetra
# comment line that must not become a heading
## neither must this one
$export: {
    $obj: { Alpha, Beta };
    $fn: {
        run_it,   # trailing comment
        stop_it
    };
    $enum: { SampleError }
}
```

## Notes

## Notes

# 4. WORKED EXAMPLES

## 4.1 Async pipeline ($stmac)

```vetra
$fn:"main"() -> int32 {
    $var: int32 x <- 1;
    <- x;
}
```

```vetra
$test:"adds" {
    assert_true(1 + 1 == 2);
}
```

```vetra
$import: ../core/src/mem;
$fn:"helper"() -> int32 {
    <- 7;
}
```

```vetra
$var: int32 y <- 2;
```

```vetra
$struct: Point {
    int32 x;
    int32 y;
}
```

```vetra
$stmac: machine {
    $struct: $state_idle {}
}
```

```vetra
$fn:"wide"(f64 a) -> f64 {
    $match a { }
}
```

```vetra
$fn:"later"() -> int32 {
    ...
}
```

```vetra
# this comment mentions $match and f64 but is only a comment
$var: int32 z <- 3;
```

```vetra
$var: str s <- "a # $stmac";
```

````text
```vetra
$fn:"main"() -> int32 { <- 0; }
```
````

- a list item with an indented fence:

  ```vetra
  $var: int32 q <- 4;
  ```

```text
not a vetra block
```

## 5C.2 Worked numbered forms

## 2C-2E. Range heading

# Appendix
