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
    assert call index_of("banana", "xyz") is -1
    assert call index_of("banana", "") is 0
    assert call last_index_of("banana", "na") is 4
    assert call last_index_of("banana", "xyz") is -1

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
    assert call count_utf8_chars([bad_trunc]) is -1
