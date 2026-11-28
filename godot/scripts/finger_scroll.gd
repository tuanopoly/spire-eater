## Drags a card's ScrollContainer 1:1 with the finger. In the web build the engine's own
## touch drag moved Looks, Settings, Credits, Privacy, Licences and the Story list about
## twice as far as the finger (QA re-check 2026-10-29, bug 1), as it did the climb map
## (climb_map.gd). This takes the drag before the engine sees it and moves the list by the
## finger's place on the screen, so the point pressed stays under the finger.
##
## A press on a button inside still presses it. Once the finger moves DEADZONE points up or
## down it is a drag: the button lets go without firing, and the list follows from where the
## finger first pressed. A press on a slider waits: if the first DEADZONE points go sideways, or
## the finger lets go, the slider takes it. If they go up or down the list moves and the slider
## stays where it was (polish QA 2026-10-30, minor 7). A press on the scroll bar is left to it.
## The mouse wheel stays with the ScrollContainer. `_keep_fitted` in main.gd gives every card one.
class_name FingerScroll
extends Node

const DEADZONE := 10.0

var scroll: ScrollContainer
## [finger y on the screen, scroll then] from the press, while the press is in this card
var from = null
var dragging := false
## The finger's last places, [msec, y], for the glide after it lets go
var track := []
## The slider under a press that has not yet said which way it goes, or that it now moves
var slider: Slider = null
var slider_moves := false
var start_x := 0.0
## Points a second, after a flick
var glide := 0.0
var glide_y := 0.0


static func attach(to: ScrollContainer) -> FingerScroll:
	var helper := FingerScroll.new()
	helper.scroll = to
	# Internal, so the card's code still finds its contents at get_child(0)
	to.add_child(helper, false, Node.INTERNAL_MODE_BACK)
	return helper


func _input(event: InputEvent) -> void:
	if not scroll.is_visible_in_tree():
		from = null
		dragging = false
		slider = null
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			glide = 0.0
			var hovered := get_viewport().gui_get_hovered_control()
			slider = hovered if hovered is Slider and scroll.is_ancestor_of(hovered) else null
			slider_moves = false
			start_x = event.position.x
			from = [event.position.y, scroll.scroll_vertical] if slider != null or _owns(hovered) else null
			dragging = false
			track = [[Time.get_ticks_msec(), event.position.y]]
			if slider != null:
				get_viewport().set_input_as_handled()
		elif slider != null:
			_slide_to(event.position.x)
			slider.drag_ended.emit(true)
			slider = null
			from = null
			get_viewport().set_input_as_handled()
		elif from != null:
			# The release goes on to the engine, which lets the button go
			if dragging:
				_let_go()
			from = null
			dragging = false
	elif event is InputEventMouseMotion and from != null:
		var dy: float = event.position.y - from[0]
		if slider != null:
			var dx: float = event.position.x - start_x
			if not slider_moves and absf(dx) >= DEADZONE and absf(dx) > absf(dy):
				slider_moves = true
			elif not slider_moves and absf(dy) >= DEADZONE:
				slider = null
			if slider_moves:
				_slide_to(event.position.x)
				get_viewport().set_input_as_handled()
				return
		if not dragging and absf(dy) >= DEADZONE:
			dragging = true
			# A button held under the finger lets go without firing
			scroll.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
		if dragging:
			scroll.scroll_vertical = roundi(from[1] - dy)
		var now := Time.get_ticks_msec()
		track.append([now, event.position.y])
		track = track.filter(func(p): return now - p[0] <= 100)
		# Neither the ScrollContainer nor the button sees the move
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and from != null and event.index == 0:
		get_viewport().set_input_as_handled()


## Sets the slider from the finger's place, as the engine's own drag does
func _slide_to(x: float) -> void:
	var knob: float = slider.get_theme_icon("grabber").get_width()
	var along := (x - slider.get_global_rect().position.x - knob / 2.0) / maxf(slider.size.x - knob, 1.0)
	slider.value = slider.min_value + clampf(along, 0.0, 1.0) * (slider.max_value - slider.min_value)


## A press is this card's when it lands on the list or something in it that is not a slider
## or the scroll bar. The engine has already found the control on top under the finger, so
## a card opened over this one keeps its own presses.
func _owns(hovered: Control) -> bool:
	if hovered == null or not (hovered == scroll or scroll.is_ancestor_of(hovered)):
		return false
	var bar := scroll.get_v_scroll_bar()
	return not (hovered is Slider or hovered == bar or bar.is_ancestor_of(hovered))


## A drag let go while moving glides on and slows, as the ScrollContainer's did
func _let_go() -> void:
	glide = 0.0
	if track.size() < 2 or Time.get_ticks_msec() - track[-1][0] > 80:
		return
	var span: float = (track[-1][0] - track[0][0]) / 1000.0
	if span > 0.0:
		glide = -(track[-1][1] - track[0][1]) / span
		glide_y = scroll.scroll_vertical


func _process(delta: float) -> void:
	if glide == 0.0 or from != null:
		return
	if not scroll.is_visible_in_tree():
		glide = 0.0
		return
	glide_y += glide * delta
	scroll.scroll_vertical = roundi(glide_y)
	glide *= exp(-delta * 4.0)
	# Stops when slow, or at the top or bottom of the list
	if absf(glide) < 30.0 or scroll.scroll_vertical != roundi(glide_y):
		glide = 0.0
