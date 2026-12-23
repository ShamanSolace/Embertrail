extends RefCounted

const _OPEN := {
	"name": "[font=res://assets/fonts/Alkhemikal.ttf][color=#8a3a1a]",
	"place": "[color=#27415d]",
	"item": "[bg color=#c49a5a][color=#0b0f1a]",
	"think": "[i][color=#352418]",
	"sky": "[color=#0b0f1a]",
	"em": "[color=#0b0f1a]",
	"lang": "[color=#0b0f1a]",
}
const _CLOSE := {
	"name": "[/color][/font]",
	"place": "[/color]",
	"item": "[/color][/bg]",
	"think": "[/color][/i]",
	"sky": "[/color]",
	"em": "[/color]",
	"lang": "[/color]",
}


static func unknown_brackets(text: String) -> bool:
	var i := 0
	while true:
		var at := text.find("[", i)
		if at < 0:
			return false
		var end := text.find("]", at + 1)
		if end < 0:
			return true
		var tag := text.substr(at + 1, end - at - 1)
		if not _known(tag):
			return true
		i = end + 1
	return false


static func to_bbcode(text: String) -> String:
	if text.find("[") < 0:
		return text
	var out := ""
	var i := 0
	while i < text.length():
		if text[i] != "[":
			out += text[i]
			i += 1
			continue
		var end := text.find("]", i + 1)
		if end < 0:
			out += "[lb]"
			i += 1
			continue
		var tag := text.substr(i + 1, end - i - 1)
		if _OPEN.has(tag):
			out += str(_OPEN[tag])
		elif tag.begins_with("/") and _CLOSE.has(tag.substr(1)):
			out += str(_CLOSE[tag.substr(1)])
		else:
			out += "[lb]" + tag + "]"
		i = end + 1
	return out


static func _known(tag: String) -> bool:
	if _OPEN.has(tag):
		return true
	if tag.begins_with("/") and _OPEN.has(tag.substr(1)):
		return true
	return false
