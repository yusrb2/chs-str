# str.chs - Zero-Copy String & UTF-8 Utilities for Chant
#
# All functions in this module are strictly pure (`# @pure`) and operate
# on `SLICE` views where possible to avoid unnecessary string copies.

import "std/io"
import "std/utf8"

# Parse status codes for integer and floating-point string conversions.
#[derive(Debug, Eq, Clone)]
enum ParseStatus:
    OK
    EMPTY
    INVALID_SYNTAX
    OVERFLOW

# Check whether a string slice is empty.
# @pure
# @param  s  SLICE  Input string view.
# @return FLAG `true` when byte length is 0.
task is_empty(s: SLICE) -> FLAG:
    return [s] is empty

# Return the byte length of a string slice in O(1).
# @pure
# @param  s  SLICE  Input string view.
# @return NUMBER Byte count of `s`.
task len_bytes(s: SLICE) -> NUMBER:
    return count of [s]

# Check whether `s` starts with `prefix` without copying.
# @pure
# @param  s       SLICE  Input string view.
# @param  prefix  SLICE  Prefix to test.
# @return FLAG `true` if `s` begins with `prefix`.
task starts_with(s: SLICE, prefix: SLICE) -> FLAG:
    return [s] starts with [prefix]

# Check whether `s` ends with `suffix` without copying.
# @pure
# @param  s       SLICE  Input string view.
# @param  suffix  SLICE  Suffix to test.
# @return FLAG `true` if `s` ends with `suffix`.
task ends_with(s: SLICE, suffix: SLICE) -> FLAG:
    return [s] ends with [suffix]

# Check whether `s` contains `needle` without copying.
# @pure
# @param  s       SLICE  Haystack string view.
# @param  needle  SLICE  Substring to search for.
# @return FLAG `true` if `needle` occurs in `s`.
task contains(s: SLICE, needle: SLICE) -> FLAG:
    if [needle] is empty:
        return true
    return [s] contains [needle]

# Find the first byte index of `needle` in `s`, or -1 if not found.
# @pure
# @param  s       SLICE  Haystack string view.
# @param  needle  SLICE  Substring to locate.
# @return NUMBER Zero-based byte offset, or -1 when absent.
task index_of(s: SLICE, needle: SLICE) -> NUMBER:
    if [needle] is empty:
        return 0
    if not ([s] contains [needle]):
        return -1
    s_txt: TEXT = "[s]"
    n_txt: TEXT = "[needle]"
    parts: LIST<TEXT> = split [s_txt] by [n_txt]
    get [parts][0] -> [first] or:
        return -1
    first_sv: SLICE = [first]
    return count of [first_sv]

# Find the last byte index of `needle` in `s`, or -1 if not found.
# @pure
# @param  s       SLICE  Haystack string view.
# @param  needle  SLICE  Substring to locate.
# @return NUMBER Zero-based byte offset of last occurrence, or -1 when absent.
task last_index_of(s: SLICE, needle: SLICE) -> NUMBER:
    s_len: NUMBER = count of [s]
    n_len: NUMBER = count of [needle]
    if [n_len] is 0:
        return [s_len]
    if not ([s] contains [needle]):
        return -1
    s_txt: TEXT = "[s]"
    n_txt: TEXT = "[needle]"
    parts: LIST<TEXT> = split [s_txt] by [n_txt]
    last_idx: NUMBER = count of [parts] - 1
    get [parts][last_idx] -> [tail] or:
        return -1
    tail_sv: SLICE = [tail]
    tail_len: NUMBER = count of [tail_sv]
    return [s_len] - [tail_len] - [n_len]

# Trim leading and trailing ASCII whitespace from `s`.
# @pure
# @param  s  SLICE  Input string view.
# @return TEXT Trimmed string.
task trim(s: SLICE) -> TEXT:
    s_txt: TEXT = "[s]"
    return trim [s_txt]

# Check whether a single-byte string is ASCII whitespace.
# @pure
# @param  ch  TEXT  Single-byte character.
# @return FLAG `true` if space, tab, newline, or carriage return.
task is_ascii_ws(ch: TEXT) -> FLAG:
    return [ch] == " " or [ch] == "\t" or [ch] == "\n" or [ch] == "\r"

# Trim leading ASCII whitespace from `s`.
# @pure
# @param  s  SLICE  Input string view.
# @return TEXT String without leading ASCII whitespace.
task trim_start(s: SLICE) -> TEXT:
    if [s] is empty:
        return ""
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    total: NUMBER = count of [bytes]
    mut start: NUMBER = 0
    repeat [total] times:
        if [start] >= [total]:
            break
        get [bytes][start] or "" -> [ch]
        if not (call is_ascii_ws([ch])):
            break
        start += 1
    return call slice([s], [start], [total])

# Trim trailing ASCII whitespace from `s`.
# @pure
# @param  s  SLICE  Input string view.
# @return TEXT String without trailing ASCII whitespace.
task trim_end(s: SLICE) -> TEXT:
    if [s] is empty:
        return ""
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    total: NUMBER = count of [bytes]
    mut end_idx: NUMBER = [total]
    repeat [total] times:
        if [end_idx] <= 0:
            break
        get [bytes][[end_idx] - 1] or "" -> [ch]
        if not (call is_ascii_ws([ch])):
            break
        end_idx = [end_idx] - 1
    return call slice([s], 0, [end_idx])

# Trim leading and trailing characters present in `chars` from `s`.
# @pure
# @param  s      SLICE  Input string view.
# @param  chars  SLICE  Set of characters to strip from both ends.
# @return TEXT Trimmed string.
task trim_chars(s: SLICE, chars: SLICE) -> TEXT:
    if [s] is empty or [chars] is empty:
        return "[s]"
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    total: NUMBER = count of [bytes]
    mut start: NUMBER = 0
    repeat [total] times:
        if [start] >= [total]:
            break
        get [bytes][start] or "" -> [ch]
        if not ([chars] contains [ch]):
            break
        start += 1
    mut end_idx: NUMBER = [total]
    repeat [total] times:
        if [end_idx] <= [start]:
            break
        get [bytes][[end_idx] - 1] or "" -> [ch]
        if not ([chars] contains [ch]):
            break
        end_idx = [end_idx] - 1
    return call slice([s], [start], [end_idx])

# Extract a byte-range substring `[start, end)` with explicit bounds clamping.
# @pure
# @param  s      SLICE   Input string view.
# @param  start  NUMBER  Inclusive start byte index.
# @param  end    NUMBER  Exclusive end byte index.
# @return TEXT Extracted substring, or `""` when range is empty or invalid.
#[allow(W014)]
task slice(s: SLICE, start: NUMBER, end: NUMBER) -> TEXT:
    total: NUMBER = count of [s]
    mut lo: NUMBER = [start]
    mut hi: NUMBER = [end]
    if [lo] < 0:
        lo = 0
    if [hi] > [total]:
        hi = [total]
    if [lo] >= [hi]:
        return ""
    if [lo] is 0 and [hi] is [total]:
        return "[s]"
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    mut out: LIST<TEXT> = []
    mut i: NUMBER = [lo]
    span_len: NUMBER = [hi] - [lo]
    repeat [span_len] times:
        get [bytes][i] or "" -> [b]
        add [b] to [out]
        i += 1
    return join [out] with ""

# Remove `prefix` from the start of `s` if present.
# @pure
# @param  s       SLICE  Input string view.
# @param  prefix  SLICE  Prefix to strip.
# @return TEXT String with `prefix` removed, or `s` unchanged.
task strip_prefix(s: SLICE, prefix: SLICE) -> TEXT:
    if not ([s] starts with [prefix]):
        return "[s]"
    p_len: NUMBER = count of [prefix]
    s_len: NUMBER = count of [s]
    return call slice([s], [p_len], [s_len])

# Remove `suffix` from the end of `s` if present.
# @pure
# @param  s       SLICE  Input string view.
# @param  suffix  SLICE  Suffix to strip.
# @return TEXT String with `suffix` removed, or `s` unchanged.
task strip_suffix(s: SLICE, suffix: SLICE) -> TEXT:
    if not ([s] ends with [suffix]):
        return "[s]"
    s_len: NUMBER = count of [s]
    x_len: NUMBER = count of [suffix]
    return call slice([s], 0, [s_len] - [x_len])

# Split `s` on the first occurrence of `sep`, returning a result map (`found`, `left`, `right`).
# @pure
# @param  s    SLICE  Input string view.
# @param  sep  SLICE  Delimiter to search for.
# @return MAP<TEXT, TEXT> Map with keys `found` ("1"/"0"), `left`, and `right`.
task split_once(s: SLICE, sep: SLICE) -> MAP<TEXT, TEXT>:
    mut res: map of TEXT
    idx: NUMBER = call index_of([s], [sep])
    if [idx] < 0:
        set res["found"] = "0"
        set res["left"] = "[s]"
        set res["right"] = ""
        return [res]
    s_len: NUMBER = count of [s]
    sep_len: NUMBER = count of [sep]
    set res["found"] = "1"
    set res["left"] = call slice([s], 0, [idx])
    set res["right"] = call slice([s], [idx] + [sep_len], [s_len])
    return [res]

# Split `s` into lines, normalizing both `\r\n` and `\n`.
# @pure
# @param  s  SLICE  Input string view.
# @return LIST<TEXT> List of lines without trailing line endings.
task split_lines(s: SLICE) -> LIST<TEXT>:
    if [s] is empty:
        empty_list: LIST<TEXT> = []
        return [empty_list]
    s_txt: TEXT = "[s]"
    normalized: TEXT = replace "\r\n" with "\n" in [s_txt]
    return split [normalized] by "\n"

# Split `s` by delimiter `sep`.
# @pure
# @param  s    SLICE  Input string view.
# @param  sep  SLICE  Delimiter string view.
# @return LIST<TEXT> List of split segments.
task split_char(s: SLICE, sep: SLICE) -> LIST<TEXT>:
    s_txt: TEXT = "[s]"
    sep_txt: TEXT = "[sep]"
    return split [s_txt] by [sep_txt]

# Join a list of strings with separator `sep`.
# @pure
# @param  parts  LIST<TEXT>  Segments to join.
# @param  sep    SLICE       Separator between segments.
# @return TEXT Joined string.
task join(parts: LIST<TEXT>, sep: SLICE) -> TEXT:
    sep_txt: TEXT = "[sep]"
    return join [parts] with [sep_txt]

# Convert ASCII uppercase characters in `s` to lowercase.
# @pure
# @param  s  SLICE  Input string view.
# @return TEXT Lowercased string.
task to_ascii_lower(s: SLICE) -> TEXT:
    s_txt: TEXT = "[s]"
    return lower [s_txt]

# Convert ASCII lowercase characters in `s` to uppercase.
# @pure
# @param  s  SLICE  Input string view.
# @return TEXT Uppercased string.
task to_ascii_upper(s: SLICE) -> TEXT:
    s_txt: TEXT = "[s]"
    return upper [s_txt]

# Replace all occurrences of `old_sub` in `s` with `new_sub`.
# @pure
# @param  s        SLICE  Input string view.
# @param  old_sub  SLICE  Substring to replace.
# @param  new_sub  SLICE  Replacement string.
# @return TEXT String with replacements applied.
task replace(s: SLICE, old_sub: SLICE, new_sub: SLICE) -> TEXT:
    if [old_sub] is empty:
        return "[s]"
    s_txt: TEXT = "[s]"
    from_txt: TEXT = "[old_sub]"
    to_txt: TEXT = "[new_sub]"
    return replace [from_txt] with [to_txt] in [s_txt]

# Build a structured parse result map for `parse_int` and `parse_float`.
# @pure
# @param  ok      TEXT  "1" on success, "0" on failure.
# @param  status  TEXT  Status label ("OK", "EMPTY", "INVALID_SYNTAX", "OVERFLOW").
# @param  value   TEXT  Parsed canonical numeric text, or "".
# @param  error   TEXT  Diagnostic error message, or "".
# @return MAP<TEXT, TEXT> Result map.
task make_parse_result(ok: TEXT, status: TEXT, value: TEXT, error: TEXT) -> MAP<TEXT, TEXT>:
    mut res: map of TEXT
    set res["ok"] = [ok]
    set res["status"] = [status]
    set res["value"] = [value]
    set res["error"] = [error]
    return [res]

# Parse a base-10 integer string with explicit overflow and syntax diagnostics.
# @pure
# @param  s  SLICE  Input string view.
# @return MAP<TEXT, TEXT> Result map with `ok`, `status`, `value`, and `error`.
task parse_int(s: SLICE) -> MAP<TEXT, TEXT>:
    s_txt: TEXT = "[s]"
    clean: TEXT = trim [s_txt]
    if [clean] is empty:
        return call make_parse_result("0", "EMPTY", "", "Empty input cannot be parsed as integer")
    if not ([clean] matches "^[+-]?[0-9]+$"):
        return call make_parse_result("0", "INVALID_SYNTAX", "", "Invalid integer syntax: `[clean]`")
    digits: TEXT = call strip_prefix([clean], "+")
    neg: FLAG = [digits] starts with "-"
    mag: TEXT = call strip_prefix([digits], "-")
    mag_sv: SLICE = [mag]
    if count of [mag_sv] > 19:
        return call make_parse_result("0", "OVERFLOW", "", "Integer overflow: `[clean]` exceeds 64-bit signed range")
    to number [clean] -> [num] or:
        return call make_parse_result("0", "OVERFLOW", "", "Failed to convert integer: `[clean]`")
    if [num] > 9007199254740991 or [num] < -9007199254740991:
        if [neg] and [clean] == "-9223372036854775808":
            return call make_parse_result("1", "OK", "[clean]", "")
        return call make_parse_result("0", "OVERFLOW", "", "Integer `[clean]` exceeds exact 53-bit NUMBER precision")
    return call make_parse_result("1", "OK", "[num]", "")

# Parse a floating-point number string with explicit syntax and range diagnostics.
# @pure
# @param  s  SLICE  Input string view.
# @return MAP<TEXT, TEXT> Result map with `ok`, `status`, `value`, and `error`.
task parse_float(s: SLICE) -> MAP<TEXT, TEXT>:
    s_txt: TEXT = "[s]"
    clean: TEXT = trim [s_txt]
    if [clean] is empty:
        return call make_parse_result("0", "EMPTY", "", "Empty input cannot be parsed as float")
    if not ([clean] matches "^[+-]?([0-9]+(\\.[0-9]+)?|\\.[0-9]+)([eE][+-]?[0-9]+)?$"):
        return call make_parse_result("0", "INVALID_SYNTAX", "", "Invalid float syntax: `[clean]`")
    to number [clean] -> [num] or:
        return call make_parse_result("0", "OVERFLOW", "", "Float overflow or out of range: `[clean]`")
    return call make_parse_result("1", "OK", "[num]", "")

# Map a parse result map's `status` field to `ParseStatus`.
# @pure
# @param  res  MAP<TEXT, TEXT>  Result map returned by `parse_int` or `parse_float`.
# @return ParseStatus Typed parse status enum.
task parse_status(res: MAP<TEXT, TEXT>) -> ParseStatus:
    get [res]["status"] or "INVALID_SYNTAX" -> [st]
    if [st] == "OK":
        return ParseStatus.OK
    if [st] == "EMPTY":
        return ParseStatus.EMPTY
    if [st] == "OVERFLOW":
        return ParseStatus.OVERFLOW
    return ParseStatus.INVALID_SYNTAX

# Check whether a 1-byte string is a UTF-8 continuation byte (0x80..0xBF).
# @pure
# @param  b  TEXT  Single-byte string.
# @return FLAG `true` when `b` is in 0x80..0xBF.
task is_utf8_cont(b: TEXT) -> FLAG:
    if [b] is empty:
        return false
    d0: TEXT = call slice("Ѐ", 0, 1)
    if [b] == [d0]:
        return false
    cont_chars: TEXT = "ЀЁЂЃЄЅІЇЈЉЊЋЌЍЎЏАБВГДЕЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдежзийклмноп"
    return [cont_chars] contains [b]

# Return expected UTF-8 sequence length (1..4) for a leading byte, or 0 if invalid.
# @pure
# @param  b  TEXT  Single-byte string.
# @return NUMBER Sequence length (1, 2, 3, 4), or 0 for invalid leading bytes.
task utf8_seq_len(b: TEXT) -> NUMBER:
    if [b] is empty or [b] == "\t" or [b] == "\n" or [b] == "\r":
        return 1
    ascii_print: TEXT = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
    if [ascii_print] contains [b]:
        return 1
    if call is_utf8_cont([b]):
        return 0
    c2: TEXT = call slice("¡", 0, 1)
    if [b] == [c2]:
        return 2
    lead2_a: TEXT = "ÀĀĈČĐĔĘĜĞĠĢĤĦĨĪĬĮİĲĴĶĸĹĻĽĿŁŃŅŇŉŊŌŎŐŒŔŖŘŚŜŞŠŢŤŦŨŪŬŮŰŲŴŶŸŹŻŽſƀƁƂƃƄƅƆƇƈƉƊƋƌƍƎƏƐƑƒƓƔƕƖƗƘƙƚƛƜƝƞƟƠơƢƣƤƥƦƧƨƩƪƫƬƭƮƯưƱƲƳƴƵƶƷƸƹƺƻƼƽƾƿǀ"
    lead2_b: TEXT = "Ȁʀ̀ЀԀԱא؀݀߀"
    if [lead2_a] contains [b] or [lead2_b] contains [b]:
        return 2
    lead3_chars: TEXT = "ࠀက᠀ 　䀀倀怀瀀耀退ꀀ뀀쀀퀀"
    if [lead3_chars] contains [b]:
        return 3
    lead4_chars: TEXT = "𐀀񀀀򀀀󀀀􀀀"
    if [lead4_chars] contains [b]:
        return 4
    return 0

# Validate a 3-byte UTF-8 sequence for overlong encodings and UTF-16 surrogates.
# @pure
# @param  b0  TEXT  First byte.
# @param  b1  TEXT  Second byte.
# @param  b2  TEXT  Third byte.
# @return FLAG `true` when valid 3-byte UTF-8.
task valid_utf8_3(b0: TEXT, b1: TEXT, b2: TEXT) -> FLAG:
    if not (call is_utf8_cont([b1])) or not (call is_utf8_cont([b2])):
        return false
    e0: TEXT = call slice("ࠀ", 0, 1)
    if [b0] == [e0]:
        hi_range: TEXT = "РСТУФХЦЧШЩЪЫЬЭЮЯабвгдежзийклмноп"
        return [hi_range] contains [b1]
    ed: TEXT = call slice("퀀", 0, 1)
    if [b0] == [ed]:
        lo_range: TEXT = "ЀЁЂЃЄЅІЇЈЉЊЋЌЍЎЏАБВГДЕЖЗИЙКЛМНОП"
        return [lo_range] contains [b1]
    return true

# Validate a 4-byte UTF-8 sequence for overlong encodings and > U+10FFFF.
# @pure
# @param  b0  TEXT  First byte.
# @param  b1  TEXT  Second byte.
# @param  b2  TEXT  Third byte.
# @param  b3  TEXT  Fourth byte.
# @return FLAG `true` when valid 4-byte UTF-8.
task valid_utf8_4(b0: TEXT, b1: TEXT, b2: TEXT, b3: TEXT) -> FLAG:
    if not (call is_utf8_cont([b1])) or not (call is_utf8_cont([b2])) or not (call is_utf8_cont([b3])):
        return false
    f0: TEXT = call slice("𐀀", 0, 1)
    if [b0] == [f0]:
        hi_range: TEXT = "АБВГДЕЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдежзийклмноп"
        return [hi_range] contains [b1]
    f4: TEXT = call slice("􀀀", 0, 1)
    if [b0] == [f4]:
        lo_range: TEXT = "ЀЁЂЃЄЅІЇЈЉЊЋЌЍЎЏ"
        return [lo_range] contains [b1]
    return true

# Validate one multi-byte UTF-8 sequence at index `i` in `bytes`.
# @pure
# @param  bytes  LIST<TEXT>  Single-byte list.
# @param  i      NUMBER      Current byte offset.
# @param  seq    NUMBER      Expected sequence length (1..4).
# @param  b0     TEXT        Leading byte at `i`.
# @return FLAG `true` when the UTF-8 sequence at `i` is valid.
task check_utf8_at(bytes: LIST<TEXT>, i: NUMBER, seq: NUMBER, b0: TEXT) -> FLAG:
    if [seq] is 1:
        return true
    if [seq] is 2:
        get [bytes][[i] + 1] or "" -> [b1]
        return call is_utf8_cont([b1])
    if [seq] is 3:
        get [bytes][[i] + 1] or "" -> [b1]
        get [bytes][[i] + 2] or "" -> [b2]
        return call valid_utf8_3([b0], [b1], [b2])
    if [seq] is 4:
        get [bytes][[i] + 1] or "" -> [b1]
        get [bytes][[i] + 2] or "" -> [b2]
        get [bytes][[i] + 3] or "" -> [b3]
        return call valid_utf8_4([b0], [b1], [b2], [b3])
    return false

# Validate whether `s` contains well-formed UTF-8 byte sequences.
# @pure
# @param  s  SLICE  Input byte slice.
# @return FLAG `true` when `s` is valid UTF-8.
task is_valid_utf8(s: SLICE) -> FLAG:
    if [s] is empty:
        return true
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    total: NUMBER = count of [bytes]
    mut i: NUMBER = 0
    repeat [total] times:
        if [i] >= [total]:
            break
        get [bytes][i] or "" -> [b0]
        seq: NUMBER = call utf8_seq_len([b0])
        if [seq] is 0 or [i] + [seq] > [total]:
            return false
        if not (call check_utf8_at([bytes], [i], [seq], [b0])):
            return false
        i += [seq]
    return true

# Count the number of UTF-8 Unicode code points in `s`, or return -1 if invalid UTF-8.
# @pure
# @param  s  SLICE  Input byte slice.
# @return NUMBER Number of UTF-8 code points, or -1 if `s` is invalid UTF-8.
task count_utf8_chars(s: SLICE) -> NUMBER:
    if not (call is_valid_utf8([s])):
        return -1
    if [s] is empty:
        return 0
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    mut count: NUMBER = 0
    each b in [bytes]:
        if not (call is_utf8_cont([b])):
            count += 1
    return [count]

# Check whether `s` is empty or contains only ASCII whitespace.
# @pure
# @param  s  SLICE  Input string view.
# @return FLAG `true` when `s` is empty or whitespace-only.
task is_blank(s: SLICE) -> FLAG:
    if [s] is empty:
        return true
    s_txt: TEXT = "[s]"
    trimmed: TEXT = trim [s_txt]
    return [trimmed] is empty

# Count non-overlapping occurrences of `needle` in `s`.
# @pure
# @param  s       SLICE  Haystack string view.
# @param  needle  SLICE  Substring to count.
# @return NUMBER Number of occurrences (0 if `needle` is empty or absent).
task count_occurrences(s: SLICE, needle: SLICE) -> NUMBER:
    if [needle] is empty or [s] is empty:
        return 0
    if not ([s] contains [needle]):
        return 0
    s_txt: TEXT = "[s]"
    n_txt: TEXT = "[needle]"
    parts: LIST<TEXT> = split [s_txt] by [n_txt]
    return (count of [parts]) - 1

# Compare two string slices ignoring ASCII case.
# @pure
# @param  a  SLICE  First string view.
# @param  b  SLICE  Second string view.
# @return FLAG `true` when ASCII-lowercased slices are equal.
task equals_ignore_ascii_case(a: SLICE, b: SLICE) -> FLAG:
    a_lo: TEXT = call to_ascii_lower([a])
    b_lo: TEXT = call to_ascii_lower([b])
    return [a_lo] == [b_lo]

# Split `s` on the last occurrence of `sep`, returning a result map (`found`, `left`, `right`).
# @pure
# @param  s    SLICE  Input string view.
# @param  sep  SLICE  Delimiter to search for from the right.
# @return MAP<TEXT, TEXT> Map with keys `found` ("1"/"0"), `left`, and `right`.
task rsplit_once(s: SLICE, sep: SLICE) -> MAP<TEXT, TEXT>:
    mut res: map of TEXT
    idx: NUMBER = call last_index_of([s], [sep])
    if [idx] < 0:
        set res["found"] = "0"
        set res["left"] = "[s]"
        set res["right"] = ""
        return [res]
    s_len: NUMBER = count of [s]
    sep_len: NUMBER = count of [sep]
    set res["found"] = "1"
    set res["left"] = call slice([s], 0, [idx])
    set res["right"] = call slice([s], [idx] + [sep_len], [s_len])
    return [res]

# Split `s` by a multi-character delimiter string `sep`.
# @pure
# @param  s    SLICE  Input string view.
# @param  sep  SLICE  Delimiter substring.
# @return LIST<TEXT> List of split segments.
task split_str(s: SLICE, sep: SLICE) -> LIST<TEXT>:
    return call split_char([s], [sep])

# Split `s` by runs of ASCII whitespace, omitting empty segments.
# @pure
# @param  s  SLICE  Input string view.
# @return LIST<TEXT> List of non-empty whitespace-delimited tokens.
task split_whitespace(s: SLICE) -> LIST<TEXT>:
    mut out: LIST<TEXT> = []
    if [s] is empty:
        return [out]
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    total: NUMBER = count of [bytes]
    mut cur: LIST<TEXT> = []
    mut i: NUMBER = 0
    repeat [total] times:
        get [bytes][i] or "" -> [ch]
        i += 1
        if not (call is_ascii_ws([ch])):
            add [ch] to [cur]
            skip
        if count of [cur] > 0:
            add join [cur] with "" to [out]
            empty_cur: LIST<TEXT> = []
            cur = [empty_cur]
    if count of [cur] > 0:
        add join [cur] with "" to [out]
    return [out]

# Replace at most `max_count` occurrences of `old_sub` in `s` with `new_sub`.
# @pure
# @param  s          SLICE   Input string view.
# @param  old_sub    SLICE   Substring to replace.
# @param  new_sub    SLICE   Replacement string.
# @param  max_count  NUMBER  Maximum number of replacements (>= 0).
# @return TEXT String with up to `max_count` replacements applied.
task replace_n(s: SLICE, old_sub: SLICE, new_sub: SLICE, max_count: NUMBER) -> TEXT:
    if [max_count] <= 0 or [old_sub] is empty or not ([s] contains [old_sub]):
        return "[s]"
    s_txt: TEXT = "[s]"
    old_txt: TEXT = "[old_sub]"
    new_txt: TEXT = "[new_sub]"
    parts: LIST<TEXT> = split [s_txt] by [old_txt]
    n: NUMBER = count of [parts]
    if [n] <= 1:
        return "[s]"
    mut out: LIST<TEXT> = []
    get [parts][0] or "" -> [p0]
    add [p0] to [out]
    mut i: NUMBER = 1
    mut replaced: NUMBER = 0
    rem: NUMBER = [n] - 1
    repeat [rem] times:
        get [parts][i] or "" -> [seg]
        if [replaced] < [max_count]:
            add [new_txt] to [out]
            replaced += 1
        else:
            add [old_txt] to [out]
        add [seg] to [out]
        i += 1
    return join [out] with ""

# Repeat `s` `n` times.
# @pure
# @param  s  SLICE   String view to repeat.
# @param  n  NUMBER  Repetition count (<= 0 returns `""`).
# @return TEXT Repeated string.
task repeat_str(s: SLICE, n: NUMBER) -> TEXT:
    if [n] <= 0 or [s] is empty:
        return ""
    s_txt: TEXT = "[s]"
    mut out: LIST<TEXT> = []
    repeat [n] times:
        add [s_txt] to [out]
    return join [out] with ""

# Pad `s` on the left with `ch` until byte length reaches at least `width`.
# @pure
# @param  s      SLICE   Input string view.
# @param  width  NUMBER  Target minimum byte width.
# @param  ch     SLICE   Padding unit (defaults to `" "` if empty).
# @return TEXT Left-padded string.
task pad_left(s: SLICE, width: NUMBER, ch: SLICE) -> TEXT:
    s_len: NUMBER = count of [s]
    if [s_len] >= [width]:
        return "[s]"
    mut pad_unit: TEXT = "[ch]"
    if [pad_unit] is empty:
        pad_unit = " "
    pad: TEXT = call repeat_str([pad_unit], [width] - [s_len])
    return "[pad][s]"

# Pad `s` on the right with `ch` until byte length reaches at least `width`.
# @pure
# @param  s      SLICE   Input string view.
# @param  width  NUMBER  Target minimum byte width.
# @param  ch     SLICE   Padding unit (defaults to `" "` if empty).
# @return TEXT Right-padded string.
task pad_right(s: SLICE, width: NUMBER, ch: SLICE) -> TEXT:
    s_len: NUMBER = count of [s]
    if [s_len] >= [width]:
        return "[s]"
    mut pad_unit: TEXT = "[ch]"
    if [pad_unit] is empty:
        pad_unit = " "
    pad: TEXT = call repeat_str([pad_unit], [width] - [s_len])
    return "[s][pad]"

# Truncate `s` to at most `max_bytes` bytes without splitting a UTF-8 character.
# @pure
# @param  s          SLICE   Input UTF-8 string view.
# @param  max_bytes  NUMBER  Maximum byte length (>= 0).
# @return TEXT Valid UTF-8 prefix fitting within `max_bytes` bytes.
task truncate_bytes(s: SLICE, max_bytes: NUMBER) -> TEXT:
    if [max_bytes] <= 0 or [s] is empty:
        return ""
    total: NUMBER = count of [s]
    if [total] <= [max_bytes]:
        return "[s]"
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    mut end_idx: NUMBER = [max_bytes]
    repeat 4 times:
        if [end_idx] <= 0:
            break
        get [bytes][end_idx] or "" -> [b]
        if not (call is_utf8_cont([b])):
            break
        end_idx = [end_idx] - 1
    return call slice([s], 0, [end_idx])

# Escape `\`, `"`, `\n`, `\r`, and `\t` into printable ASCII escape sequences.
# @pure
# @param  s  SLICE  Input string view.
# @return TEXT Escaped string suitable for logs or diagnostics.
task escape_ascii(s: SLICE) -> TEXT:
    s_txt: TEXT = "[s]"
    s1: TEXT = replace "\\" with "\\\\" in [s_txt]
    s2: TEXT = replace "\"" with "\\\"" in [s1]
    s3: TEXT = replace "\n" with "\\n" in [s2]
    s4: TEXT = replace "\r" with "\\r" in [s3]
    return replace "\t" with "\\t" in [s4]

# Format an integer `n` as a base-10 string.
# @pure
# @param  n  NUMBER  Numeric value (truncated toward zero).
# @return TEXT Base-10 integer text.
task int_to_str(n: NUMBER) -> TEXT:
    parts: LIST<TEXT> = split "[n]" by "."
    get [parts][0] or "0" -> [head]
    return [head]

# Format a floating-point number `x` with `precision` decimal digits (0..12).
# @pure
# @param  x          NUMBER  Numeric value.
# @param  precision  NUMBER  Number of digits after the decimal point (0..12).
# @return TEXT Formatted decimal string.
task float_to_str(x: NUMBER, precision: NUMBER) -> TEXT:
    mut p: NUMBER = [precision]
    if [p] < 0:
        p = 0
    if [p] > 12:
        p = 12
    mut scale: NUMBER = 1
    repeat [p] times:
        scale = [scale] * 10
    mut sign_prefix: TEXT = ""
    mut ax: NUMBER = [x]
    if [ax] < 0:
        sign_prefix = "-"
        ax = 0 - [ax]
    scaled_raw: NUMBER = ([ax] * [scale]) + 0.5
    scaled_txt: TEXT = call int_to_str([scaled_raw])
    to number [scaled_txt] -> [scaled] or:
        return "[x]"
    frac: NUMBER = [scaled] % [scale]
    whole: NUMBER = ([scaled] - [frac]) / [scale]
    if [p] is 0:
        return "[sign_prefix][whole]"
    frac_padded: TEXT = call pad_left("[frac]", [p], "0")
    return "[sign_prefix][whole].[frac_padded]"

# Decode a single digit character in base `2..36`, returning -1 if invalid.
# @pure
# @param  ch    TEXT    Single ASCII character.
# @param  base  NUMBER  Radix (2..36).
# @return NUMBER Digit value (0..base-1), or -1 if out of range.
task radix_digit_val(ch: TEXT, base: NUMBER) -> NUMBER:
    digits: TEXT = "0123456789abcdefghijklmnopqrstuvwxyz"
    lc: TEXT = lower [ch]
    if [lc] is empty or not ([digits] contains [lc]):
        return -1
    parts: LIST<TEXT> = split [digits] by [lc]
    get [parts][0] or "" -> [head]
    head_sv: SLICE = [head]
    val: NUMBER = count of [head_sv]
    if [val] >= [base]:
        return -1
    return [val]

# Parse an integer string in base `2..36` with explicit syntax and overflow checks.
# @pure
# @param  s     SLICE   Input string view.
# @param  base  NUMBER  Radix between 2 and 36.
# @return MAP<TEXT, TEXT> Result map with `ok`, `status`, `value`, and `error`.
task parse_int_radix(s: SLICE, base: NUMBER) -> MAP<TEXT, TEXT>:
    if [base] < 2 or [base] > 36:
        return call make_parse_result("0", "INVALID_SYNTAX", "", "Invalid radix `[base]` (must be 2..36)")
    s_txt: TEXT = "[s]"
    clean: TEXT = trim [s_txt]
    if [clean] is empty:
        return call make_parse_result("0", "EMPTY", "", "Empty input cannot be parsed as integer")
    if [base] is 10:
        return call parse_int([clean])
    mut neg: FLAG = false
    mut body: TEXT = [clean]
    if [body] starts with "-":
        neg = true
        body = call strip_prefix([body], "-")
    else:
        body = call strip_prefix([body], "+")
    if [body] is empty:
        return call make_parse_result("0", "INVALID_SYNTAX", "", "Missing digits after sign")
    bytes: LIST<TEXT> = split [body] by ""
    total: NUMBER = count of [bytes]
    mut acc: NUMBER = 0
    mut i: NUMBER = 0
    repeat [total] times:
        get [bytes][i] or "" -> [ch]
        d: NUMBER = call radix_digit_val([ch], [base])
        if [d] < 0:
            return call make_parse_result("0", "INVALID_SYNTAX", "", "Invalid base-[base] digit `[ch]`")
        if [acc] > (9007199254740991 - [d]) / [base]:
            return call make_parse_result("0", "OVERFLOW", "", "Integer overflow for base-[base] input `[clean]`")
        acc = ([acc] * [base]) + [d]
        i += 1
    if [neg]:
        acc = 0 - [acc]
    return call make_parse_result("1", "OK", "[acc]", "")

# Parse a boolean string (`true`/`false`/`1`/`0`, case-insensitive ASCII).
# @pure
# @param  s  SLICE  Input string view.
# @return MAP<TEXT, TEXT> Result map with `ok`, `status`, `value` ("true"/"false"), and `error`.
task parse_bool(s: SLICE) -> MAP<TEXT, TEXT>:
    s_txt: TEXT = "[s]"
    clean: TEXT = trim [s_txt] |> lower
    if [clean] is empty:
        return call make_parse_result("0", "EMPTY", "", "Empty input cannot be parsed as boolean")
    if [clean] == "true" or [clean] == "1":
        return call make_parse_result("1", "OK", "true", "")
    if [clean] == "false" or [clean] == "0":
        return call make_parse_result("1", "OK", "false", "")
    return call make_parse_result("0", "INVALID_SYNTAX", "", "Invalid boolean literal `[clean]`")

# Check whether all bytes in `s` are 7-bit ASCII (0x00..0x7F).
# @pure
# @param  s  SLICE  Input string view.
# @return FLAG `true` when `s` contains only ASCII bytes.
task is_ascii(s: SLICE) -> FLAG:
    if [s] is empty:
        return true
    s_txt: TEXT = "[s]"
    bytes: LIST<TEXT> = split [s_txt] by ""
    each b in [bytes]:
        if call utf8_seq_len([b]) != 1:
            return false
    return true

# Check whether `ch` is a single ASCII decimal digit (`0`-`9`).
# @pure
# @param  ch  SLICE  Single-character string view.
# @return FLAG `true` if `ch` is `0`..`9`.
task is_ascii_digit(ch: SLICE) -> FLAG:
    if count of [ch] != 1:
        return false
    return "0123456789" contains [ch]

# Check whether `ch` is a single ASCII letter (`A`-`Z`, `a`-`z`).
# @pure
# @param  ch  SLICE  Single-character string view.
# @return FLAG `true` if `ch` is an ASCII letter.
task is_ascii_alpha(ch: SLICE) -> FLAG:
    if count of [ch] != 1:
        return false
    return "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz" contains [ch]

# Check whether `ch` is a single ASCII alphanumeric character.
# @pure
# @param  ch  SLICE  Single-character string view.
# @return FLAG `true` if `ch` is `0`-`9`, `A`-`Z`, or `a`-`z`.
task is_ascii_alnum(ch: SLICE) -> FLAG:
    return call is_ascii_digit([ch]) or call is_ascii_alpha([ch])

# Check whether `ch` is a single ASCII whitespace character.
# @pure
# @param  ch  SLICE  Single-character string view.
# @return FLAG `true` if `ch` is space, tab, newline, or carriage return.
task is_ascii_whitespace(ch: SLICE) -> FLAG:
    if count of [ch] != 1:
        return false
    ch_txt: TEXT = "[ch]"
    return call is_ascii_ws([ch_txt])

# Check whether `ch` is a single ASCII hexadecimal digit (`0`-`9`, `a`-`f`, `A`-`F`).
# @pure
# @param  ch  SLICE  Single-character string view.
# @return FLAG `true` if `ch` is a valid hex digit.
task is_ascii_hex_digit(ch: SLICE) -> FLAG:
    if count of [ch] != 1:
        return false
    return "0123456789abcdefABCDEF" contains [ch]

# -----------------------------------------------------------------------------
# Modern Chant Idioms: StrErr, Zero-Copy Views, std/utf8, & BufWriter Streaming
# -----------------------------------------------------------------------------

# Explicit string/UTF-8 error domain for Result<T, StrErr> propagation.
#[derive(Debug, Eq, Clone)]
enum StrErr:
    BufferTooSmall
    InvalidUtf8
    InvalidCharBoundary
    OutOfBounds
    ParseIntError

# Static contract for zero-vtable streaming string writers.
contract StrWriter:
    task write_slice(s: SLICE) -> Result<(), StrErr>

# Validate UTF-8 and slice `s[start..end]` without splitting multi-byte codepoints.
# @pure
# @param  s      SLICE   Input UTF-8 slice.
# @param  start  NUMBER  Start byte offset.
# @param  end    NUMBER  End byte offset.
# @return Result<SLICE, StrErr> Checked zero-copy slice or StrErr.InvalidCharBoundary.
task slice_utf8(s: SLICE, start: NUMBER, end: NUMBER) -> Result<SLICE, StrErr>:
    sub: SLICE = call utf8_slice_checked([s], [start], [end]).map_err(StrErr.InvalidCharBoundary)?
    return Ok([sub])

# Return a zero-copy trimmed `SLICE` view of `s` (ASCII whitespace) with 0 allocations.
# @pure
# @param  s  SLICE  Input string view.
# @return SLICE Trimmed slice view pointing directly into `s`.
#[inline]
#[allow(W014)]
task trim_view(s: SLICE) -> SLICE:
    n: count of [s]
    mut lo: 0
    repeat [n] times:
        b: [s][lo..lo + 1]
        if [b] != " " and [b] != "\t" and [b] != "\n" and [b] != "\r":
            break
        lo += 1
    mut hi: [n]
    rem: [hi] - [lo]
    repeat [rem] times:
        b: [s][hi - 1..hi]
        if [b] != " " and [b] != "\t" and [b] != "\n" and [b] != "\r":
            break
        hi = [hi] - 1
    return [s][lo..hi]

# Fast-path 4-byte chunked single-byte search over a zero-copy `SLICE`.
# Returns byte offset >= 0, or -1 if not found (0 allocations).
# @pure
# @param  s        SLICE  Haystack slice view.
# @param  byte_ch  SLICE  1-byte needle slice.
# @return NUMBER Byte offset of first match, or -1.
#[inline]
#[allow(W014)]
task find_byte_fast(s: SLICE, byte_ch: SLICE) -> NUMBER:
    if count of [byte_ch] != 1:
        return -1
    n: count of [s]
    mut p: 0
    tail_rem: [n] % 4
    chunks: ([n] - [tail_rem]) / 4
    repeat [chunks] times:
        if [s][p..p + 1] == [byte_ch]:
            return [p]
        if [s][p + 1..p + 2] == [byte_ch]:
            return [p] + 1
        if [s][p + 2..p + 3] == [byte_ch]:
            return [p] + 2
        if [s][p + 3..p + 4] == [byte_ch]:
            return [p] + 3
        p += 4
    repeat [tail_rem] times:
        if [s][p..p + 1] == [byte_ch]:
            return [p]
        p += 1
    return -1

# Append replaced text to `prefix` without `stdio`.
# @pure
# @param  src     SLICE  Input slice.
# @param  from_s  SLICE  Substring to replace.
# @param  to_s    SLICE  Replacement substring.
# @param  prefix  TEXT   Existing prefix buffer.
# @return Result<TEXT, StrErr> Combined string or StrErr.OutOfBounds.
task replace_into(src: SLICE, from_s: SLICE, to_s: SLICE, prefix: TEXT) -> Result<TEXT, StrErr>:
    if [from_s] is empty:
        return Err(StrErr.OutOfBounds)
    res: TEXT = call replace([src], [from_s], [to_s])
    return Ok("[prefix][res]")

# Join `parts` with `sep` and append to `prefix` without `stdio`.
# @pure
# @param  parts   LIST<TEXT>  Input parts.
# @param  sep     SLICE       Separator slice.
# @param  prefix  TEXT        Existing prefix buffer.
# @return Result<TEXT, StrErr> Combined joined string.
task join_into(parts: LIST<TEXT>, sep: SLICE, prefix: TEXT) -> Result<TEXT, StrErr>:
    res: TEXT = call join([parts], [sep])
    return Ok("[prefix][res]")

# Convert `src` to ASCII lowercase and append to `prefix` without `stdio`.
# @pure
# @param  src     SLICE  Input slice.
# @param  prefix  TEXT   Existing prefix buffer.
# @return Result<TEXT, StrErr> Combined lowercase string.
task to_lower_ascii_into(src: SLICE, prefix: TEXT) -> Result<TEXT, StrErr>:
    res: TEXT = call to_ascii_lower([src])
    return Ok("[prefix][res]")

# Escape HTML special characters (`&`, `<`, `>`, `"`, `'`) and append to `prefix`.
# @pure
# @param  src     SLICE  Untrusted input slice.
# @param  prefix  TEXT   Existing prefix buffer.
# @return Result<TEXT, StrErr> HTML-escaped string.
task escape_html_into(src: SLICE, prefix: TEXT) -> Result<TEXT, StrErr>:
    s1: TEXT = call replace([src], "&", "&amp;")
    s2: TEXT = call replace([s1], "<", "&lt;")
    s3: TEXT = call replace([s2], ">", "&gt;")
    s4: TEXT = call replace([s3], "\"", "&quot;")
    s5: TEXT = call replace([s4], "'", "&#39;")
    return Ok("[prefix][s5]")

# Stream replaced output directly into an open `BufWriter` (`std/io`) without flushing.
# @param  w       NUMBER  Open BufWriter handle.
# @param  src     SLICE   Input slice.
# @param  from_s  SLICE   Substring to replace.
# @param  to_s    SLICE   Replacement substring.
# @return Result<(), StrErr> Ok(()) or StrErr.BufferTooSmall / StrErr.OutOfBounds.
task write_replaced(w: NUMBER, src: SLICE, from_s: SLICE, to_s: SLICE) -> Result<(), StrErr>:
    if [from_s] is empty:
        return Err(StrErr.OutOfBounds)
    out: TEXT = call replace([src], [from_s], [to_s])
    _w1: UNIT = call io_write_str([w], [out]).map_err(StrErr.BufferTooSmall)?
    return Ok(())

# -----------------------------------------------------------------------------
# Inline Unit Tests & Zero-Copy Micro-Benchmarks
# -----------------------------------------------------------------------------

test "derive Eq/Clone on ParseStatus and StrErr":
    p1: ParseStatus = ParseStatus.OK
    p2: ParseStatus = p1.clone()
    assert [p1] == [p2]
    e1: StrErr = StrErr.InvalidCharBoundary
    e2: StrErr = e1.clone()
    assert [e1] == [e2]

test "zero-copy trim_view and find_byte_fast including non-4-byte tails":
    assert call trim_view("") == ""
    assert call trim_view("   ") == ""
    assert call trim_view("  \tabc\n ") == "abc"
    assert call find_byte_fast("", "x") < 0
    assert call find_byte_fast("a", "a") is 0
    assert call find_byte_fast("abcde", "e") is 4
    assert call find_byte_fast("abcdefghij", "x") < 0

test "std/utf8 slice_utf8 multi-byte boundaries":
    r_ok: call slice_utf8("Aé🚀", 0, 3)
    assert r_ok.is_ok()
    r_bad: call slice_utf8("🚀", 0, 2)
    assert not r_bad.is_ok()

test "into helpers: replace_into, join_into, to_lower_ascii_into, escape_html_into":
    r1: call replace_into("a-b-c", "-", "_", "pre:")
    assert r1.is_ok()
    r_empty: call replace_into("abc", "", "x", "")
    assert not r_empty.is_ok()
    parts: LIST<TEXT> = ["x", "y"]
    r2: call join_into([parts], ",", "")
    assert r2.is_ok()
    r3: call to_lower_ascii_into("HeLLo", "")
    assert r3.is_ok()
    r4: call escape_html_into("<a href=\"/\">&</a>", "")
    assert r4.is_ok()

bench "zero-copy find_byte_fast (chunks_exact style)":
    s: SLICE = black_box("0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcd!f")
    idx: call find_byte_fast([s], "!")
    _sink: black_box([idx])

bench "zero-copy trim_view":
    s: SLICE = black_box("   \t\n  chant_zero_copy_slice_view  \r\n   ")
    v: call trim_view([s])
    n: count of [v]
    _sink: black_box([n])

bench "zero-copy slice_utf8":
    s: SLICE = black_box("Halo Chant 🚀!")
    r: call slice_utf8([s], 0, 10)
    _sink: black_box([r])
