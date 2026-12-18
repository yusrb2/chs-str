# str.chs - Zero-Copy String & UTF-8 Utilities for Chant
#
# All functions in this module are strictly pure (`# @pure`) and operate
# on `SLICE` views where possible to avoid unnecessary string copies.

# Parse status codes for integer and floating-point string conversions.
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
