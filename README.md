# chs-str

Zero-copy string slice and UTF-8 utility library for `chant-lang`.

All functions in `lib/str.chs` are annotated `# @pure` with zero I/O or global mutable state. Operations accept `SLICE` views to avoid unnecessary copying on search, prefix/suffix, and length checks.

## Module Layout

| File | Description |
| :--- | :--- |
| `lib/str.chs` | Pure string search, slicing, trimming, splitting, parsing, and UTF-8 helpers. |
| `tests/str_test.chs` | Unit tests covering ASCII, UTF-8 multibyte, CRLF, and integer overflow. |

## API Summary

- **Predicates & Search:** `is_empty`, `len_bytes`, `starts_with`, `ends_with`, `contains`, `index_of`, `last_index_of`
- **Slicing & Trimming:** `trim`, `trim_start`, `trim_end`, `trim_chars`, `slice`, `strip_prefix`, `strip_suffix`
- **Splitting & Joining:** `split_once`, `split_lines`, `split_char`, `join`
- **Transforms & Parsing:** `to_ascii_lower`, `to_ascii_upper`, `replace`, `parse_int`, `parse_float`, `parse_status`
- **UTF-8:** `is_valid_utf8`, `count_utf8_chars`

## Verification

```sh
chant check --strict lib/str.chs tests/str_test.chs
chant check --audit lib/str.chs tests/str_test.chs
chant test --sanitize tests/str_test.chs
```
