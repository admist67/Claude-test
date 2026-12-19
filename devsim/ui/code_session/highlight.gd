extends RefCounted
## A tiny JavaScript highlighter for the IDE: plain snippet text -> BBCode in the editor palette.

const C_COMMENT := "5f6d8f"
const C_KEYWORD := "ff6b9a"
const C_STRING := "ffd166"
const C_NUMBER := "c39bff"
const C_CALL := "5ee0ff"
const C_PUNCT := "aab0d0"
const C_IDENT := "dfe3f2"
const C_PROP := "9fd0ff"
const KEYWORDS := [
	"const",
	"let",
	"var",
	"function",
	"return",
	"if",
	"else",
	"for",
	"of",
	"in",
	"await",
	"async",
	"import",
	"from",
	"export",
	"new",
	"true",
	"false",
	"debugger",
	"eval",
]


static func bb(text: String) -> String:
	var out := ""
	var i := 0
	var n := text.length()
	while i < n:
		var ch := text[i]
		if text.substr(i, 2) == "//":
			out += _wrap(text.substr(i), C_COMMENT)
			break
		if ch == '"' or ch == "'" or ch == "`":
			var j := i + 1
			while j < n and text[j] != ch:
				j += 2 if text[j] == "\\" else 1
			out += _wrap(text.substr(i, j - i + 1), C_STRING)
			i = j + 1
		elif ch >= "0" and ch <= "9":
			var j := i
			while j < n and (text[j] >= "0" and text[j] <= "9" or text[j] == "."):
				j += 1
			out += _wrap(text.substr(i, j - i), C_NUMBER)
			i = j
		elif _word(ch):
			var j := i
			while j < n and (_word(text[j]) or text[j] >= "0" and text[j] <= "9"):
				j += 1
			var w := text.substr(i, j - i)
			var k := j
			while k < n and text[k] == " ":
				k += 1
			var col := C_IDENT
			if KEYWORDS.has(w):
				col = C_KEYWORD
			elif k < n and text[k] == "(":
				col = C_CALL
			elif i > 0 and text[i - 1] == ".":
				col = C_PROP
			out += _wrap(w, col)
			i = j
		elif ch == " ":
			out += " "
			i += 1
		else:
			out += _wrap(ch, C_PUNCT)
			i += 1
	return out


static func _word(ch: String) -> bool:
	return ch == "_" or ch == "$" or (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z")


static func _wrap(s: String, col: String) -> String:
	return "[color=#%s]%s[/color]" % [col, s.replace("[", "[lb]").replace("]", "[rb]")]
