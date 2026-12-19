import "../lib/str.chs"

test "predicates and byte search":
    assert call is_empty("")
    assert not call is_empty("a")
    assert call len_bytes("") is 0
    assert call len_bytes("chant") is 5
    assert call starts_with("chant-lang", "chant")
    assert not call starts_with("chant-lang", "lang")
    assert call ends_with("chant-lang", "lang")
    assert not call ends_with("chant-lang", "chant")
    assert call contains("hello world", "lo wo")
    assert call contains("hello", "")
    assert not call contains("hello", "xyz")
    assert call index_of("banana", "na") is 2
    i_miss: NUMBER = call index_of("banana", "xyz")
    assert [i_miss] < 0
    assert call index_of("banana", "") is 0
    assert call last_index_of("banana", "na") is 4
    l_miss: NUMBER = call last_index_of("banana", "xyz")
    assert [l_miss] < 0

test "slicing, trimming, and prefix/suffix stripping":
    assert call trim("  \t hello \r\n ") == "hello"
    assert call trim_start("  \t hello  ") == "hello  "
    assert call trim_end("  hello \r\n ") == "  hello"
    assert call trim_chars("///path/to/file///", "/") == "path/to/file"
    assert call trim_chars("xxx", "x") == ""
    assert call slice("abcdef", 1, 4) == "bcd"
    assert call slice("abcdef", -5, 2) == "ab"
    assert call slice("abcdef", 4, 100) == "ef"
    assert call slice("abcdef", 4, 2) == ""
    assert call strip_prefix("https://example.com", "https://") == "example.com"
    assert call strip_prefix("http://example.com", "https://") == "http://example.com"
    assert call strip_suffix("main.chs", ".chs") == "main"
    assert call strip_suffix("main.c", ".chs") == "main.c"

test "splitting, joining, case, and replace":
    sp1: MAP<TEXT, TEXT> = call split_once("key=val=extra", "=")
    get [sp1]["found"] or "0" -> [f1]
    get [sp1]["left"] or "" -> [l1]
    get [sp1]["right"] or "" -> [r1]
    assert [f1] == "1"
    assert [l1] == "key"
    assert [r1] == "val=extra"
    sp2: MAP<TEXT, TEXT> = call split_once("nodelim", "=")
    get [sp2]["found"] or "0" -> [f2]
    get [sp2]["left"] or "" -> [l2]
    assert [f2] == "0"
    assert [l2] == "nodelim"
    lines: LIST<TEXT> = call split_lines("a\r\nb\nc")
    assert count of [lines] is 3
    get [lines][0] -> [ln0] or stop "missing line 0"
    get [lines][1] -> [ln1] or stop "missing line 1"
    get [lines][2] -> [ln2] or stop "missing line 2"
    assert [ln0] == "a"
    assert [ln1] == "b"
    assert [ln2] == "c"
    empty_lines: LIST<TEXT> = call split_lines("")
    assert count of [empty_lines] is 0
    parts: LIST<TEXT> = call split_char("a,b,c", ",")
    assert call join([parts], "-") == "a-b-c"
    assert call to_ascii_lower("ChAnT") == "chant"
    assert call to_ascii_upper("ChAnT") == "CHANT"
    assert call replace("foo bar foo", "foo", "baz") == "baz bar baz"

test "parse_int and parse_float":
    p1: MAP<TEXT, TEXT> = call parse_int("  -42  ")
    assert call parse_status([p1]) is ParseStatus.OK
    get [p1]["value"] or "" -> [v1]
    assert [v1] == "-42"
    p2: MAP<TEXT, TEXT> = call parse_int("")
    assert call parse_status([p2]) is ParseStatus.EMPTY
    p3: MAP<TEXT, TEXT> = call parse_int("12abc")
    assert call parse_status([p3]) is ParseStatus.INVALID_SYNTAX
    p4: MAP<TEXT, TEXT> = call parse_int("99999999999999999999")
    assert call parse_status([p4]) is ParseStatus.OVERFLOW
    f1: MAP<TEXT, TEXT> = call parse_float("  3.14159  ")
    assert call parse_status([f1]) is ParseStatus.OK
    f2: MAP<TEXT, TEXT> = call parse_float("abc")
    assert call parse_status([f2]) is ParseStatus.INVALID_SYNTAX

test "utf8 validation and code point counting":
    assert call is_valid_utf8("")
    assert call is_valid_utf8("hello")
    assert call is_valid_utf8("café 🚀 日本語")
    assert call count_utf8_chars("hello") is 5
    assert call count_utf8_chars("café") is 4
    assert call count_utf8_chars("🚀") is 1
    assert call len_bytes("🚀") is 4
    bad_trunc: TEXT = call slice("é", 0, 1)
    bad_cont: TEXT = call slice("é", 1, 2)
    bad_4: TEXT = call slice("🚀", 0, 2)
    assert not call is_valid_utf8([bad_trunc])
    assert not call is_valid_utf8([bad_cont])
    assert not call is_valid_utf8([bad_4])
    bad_cnt: NUMBER = call count_utf8_chars([bad_trunc])
    assert [bad_cnt] < 0

test "blank, occurrences, case-insensitive, and rsplit_once":
    assert call is_blank("")
    assert call is_blank("  \t\r\n ")
    assert not call is_blank("  a ")
    assert call count_occurrences("banana", "na") is 2
    assert call count_occurrences("aaaa", "aa") is 2
    assert call count_occurrences("abc", "") is 0
    assert call equals_ignore_ascii_case("ChAnT-LaNg", "chant-lang")
    assert not call equals_ignore_ascii_case("chant", "rust")
    rs: MAP<TEXT, TEXT> = call rsplit_once("a/b/c", "/")
    get [rs]["found"] or "0" -> [rf]
    get [rs]["left"] or "" -> [rl]
    get [rs]["right"] or "" -> [rr]
    assert [rf] == "1"
    assert [rl] == "a/b"
    assert [rr] == "c"
    ws: LIST<TEXT> = call split_whitespace("  satu\t dua \r\n tiga  ")
    assert count of [ws] is 3
    get [ws][1] or "" -> [ws1]
    assert [ws1] == "dua"
    sp_multi: LIST<TEXT> = call split_str("a::b::c", "::")
    assert count of [sp_multi] is 3

test "replace_n, repeat_str, padding, truncate_bytes, and formatting":
    assert call replace_n("x-x-x-x", "x", "y", 2) == "y-y-x-x"
    assert call replace_n("x-x", "x", "y", 0) == "x-x"
    assert call repeat_str("ab", 3) == "ababab"
    assert call repeat_str("ab", 0) == ""
    assert call pad_left("42", 5, "0") == "00042"
    assert call pad_right("hi", 5, ".") == "hi..."
    # "café" is 5 bytes (c a f C3 A9); truncating to 4 bytes must drop partial 'é' -> "caf" (3 bytes)
    t4: TEXT = call truncate_bytes("café", 4)
    assert [t4] == "caf"
    assert call is_valid_utf8([t4])
    # "🚀" is 4 bytes; truncating to 3 bytes yields ""
    assert call truncate_bytes("🚀", 3) == ""
    assert call truncate_bytes("🚀a", 4) == "🚀"
    assert call escape_ascii("a\nb\t\"c\"\\d") == "a\\nb\\t\\\"c\\\"\\\\d"
    assert call int_to_str(-42) == "-42"
    assert call float_to_str(3.14159, 2) == "3.14"
    assert call float_to_str(-2.5, 3) == "-2.500"

test "parse_int_radix, parse_float scientific, parse_bool, and ascii predicates":
    b2: MAP<TEXT, TEXT> = call parse_int_radix("10110", 2)
    assert call parse_status([b2]) is ParseStatus.OK
    get [b2]["value"] or "" -> [b2v]
    assert [b2v] == "22"
    b16: MAP<TEXT, TEXT> = call parse_int_radix("  -ff ", 16)
    assert call parse_status([b16]) is ParseStatus.OK
    get [b16]["value"] or "" -> [b16v]
    assert [b16v] == "-255"
    b16_ov: MAP<TEXT, TEXT> = call parse_int_radix("ffffffffffffffff", 16)
    assert call parse_status([b16_ov]) is ParseStatus.OVERFLOW
    f_sci: MAP<TEXT, TEXT> = call parse_float("1.5e2")
    assert call parse_status([f_sci]) is ParseStatus.OK
    get [f_sci]["value"] or "" -> [fsv]
    assert [fsv] == "150"
    pb1: MAP<TEXT, TEXT> = call parse_bool(" TRUE ")
    assert call parse_status([pb1]) is ParseStatus.OK
    get [pb1]["value"] or "" -> [pb1v]
    assert [pb1v] == "true"
    pb0: MAP<TEXT, TEXT> = call parse_bool("0")
    get [pb0]["value"] or "" -> [pb0v]
    assert [pb0v] == "false"
    pbad: MAP<TEXT, TEXT> = call parse_bool("yes")
    assert call parse_status([pbad]) is ParseStatus.INVALID_SYNTAX
    assert call is_ascii("abc123")
    assert not call is_ascii("café")
    assert call is_ascii_digit("7")
    assert call is_ascii_alpha("Z")
    assert call is_ascii_alnum("9")
    assert call is_ascii_whitespace("\t")
    assert call is_ascii_hex_digit("F")
    assert not call is_ascii_hex_digit("G")
