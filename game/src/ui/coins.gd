class_name Coins
extends VBoxContainer
## Coins, and the one way to get them: an ad, for whoever wants to. All the prices are here.

## What a new player has, and what a hint costs after the first one in a room.
const FIRST := 5
const HINT := 1
## What an ad gives that was watched to the end.
const AD := 3

const _ENDED := {
	Ads.CLOSED: "The ad was closed before its end, so there are no coins this time.",
	Ads.NONE: "There is no ad to show right now. Check the internet, or try again later.",
}

var _had: Callable
var _watch: Button
var _count: Label
var _note: Label


## `had` is called once there are coins from an ad.
func _init(had: Callable) -> void:
	_had = had
	add_theme_constant_override("separation", 8)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.add_child(Ui.mark("coin", 26))
	_count = Ui.label("", 20)
	line.add_child(_count)
	add_child(line)
	add_child(Ui.label(
		"The first hint in every room is free. Every other one costs %s." % Ui.plural(HINT, "coin"),
		16, Color(Ui.CHALK, 0.88), true
	))
	add_child(Ui.space(4))
	_watch = Ui.main_button("Watch an ad for %s" % Ui.plural(AD, "coin"), _ask)
	add_child(_watch)
	_note = Ui.label("", 15, Color(Ui.CHALK, 0.75), true)
	# The words come and go, and nothing under them should jump.
	_note.custom_minimum_size.y = 44
	add_child(_note)
	_tell()
	Ads.prepare()


func _ready() -> void:
	if not Settings.touch:
		_watch.grab_focus.call_deferred()


func _exit_tree() -> void:
	Ads.stop()


func _tell() -> void:
	_count.text = Ui.plural(Game.coins, "coin")


func _ask() -> void:
	Sound.play("tap")
	_watch.disabled = true
	_watch.modulate.a = 0.5
	_note.text = "Getting an ad…"
	Ads.watch(_ended)


func _ended(what: int) -> void:
	_watch.disabled = false
	_watch.modulate.a = 1
	_tell()
	_note.text = _ENDED.get(what, "")
	if what == Ads.EARNED:
		_note.text = "%s more. Thank you for watching." % Ui.plural(AD, "coin")
		Sound.play("star")
		_had.call()
