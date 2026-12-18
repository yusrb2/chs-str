# chs-str

Zero-copy string slice, formatting, and UTF-8 utility library for `chant-lang`.

All functions in `lib/str.chs` are annotated `# @pure` with zero I/O or global mutable state.

## Module Layout

| File | Description |
| :--- | :--- |
| `lib/str.chs` | Pure string search, slicing, trimming, splitting, formatting, parsing, ASCII predicates, and UTF-8 helpers. |
| `tests/str_test.chs` | Unit tests covering ASCII, UTF-8 multibyte, CRLF, `truncate_bytes`, `parse_int_radix`, and `parse_float`. |

## API Summary

- **Predicates, Size & Search:** `is_empty`, `is_blank`, `len_bytes`, `count_utf8_chars`, `starts_with`, `ends_with`, `contains`, `index_of`, `last_index_of`, `count_occurrences`, `equals_ignore_ascii_case`
- **Slicing & Trimming:** `slice`, `trim`, `trim_start`, `trim_end`, `trim_chars`, `strip_prefix`, `strip_suffix`
- **Splitting & Joining:** `split_once`, `rsplit_once`, `split_char`, `split_str`, `split_whitespace`, `split_lines`, `join`
- **Transforms, Padding & Formatting:** `to_ascii_lower`, `to_ascii_upper`, `replace`, `replace_n`, `repeat_str`, `pad_left`, `pad_right`, `truncate_bytes`, `escape_ascii`, `int_to_str`, `float_to_str`
- **Parsing & UTF-8:** `parse_int`, `parse_int_radix`, `parse_float`, `parse_bool`, `parse_status`, `is_valid_utf8`
- **ASCII Predicates:** `is_ascii`, `is_ascii_digit`, `is_ascii_alpha`, `is_ascii_alnum`, `is_ascii_whitespace`, `is_ascii_hex_digit`
