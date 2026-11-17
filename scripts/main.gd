extends Control
# Screen manager: swaps full-screen game screens with a quick fade.

const SCREENS := {
    "splash": "res://scripts/screens/splash.gd",
    "home": "res://scripts/screens/home.gd",
    "bou": "res://scripts/screens/bou_edition.gd",
    "jamai": "res://scripts/screens/jamai_edition.gd",
    "escape": "res://scripts/screens/escape.gd",
    "excuse": "res://scripts/screens/excuse.gd",
    "coop": "res://scripts/screens/coop.gd",
    "arcade": "res://scripts/screens/arcade.gd",
    "kombat": "res://scripts/screens/kombat.gd",
    "apartment": "res://scripts/screens/apartment.gd",
    "profile": "res://scripts/screens/profile.gd",
    "settings": "res://scripts/screens/settings.gd",
}

var current = null
var current_name := ""
var fade: ColorRect
var busy := false


func _ready() -> void:
    Game.main_node = self
    var layer := CanvasLayer.new()
    layer.layer = 10
    add_child(layer)
    fade = ColorRect.new()
    fade.color = Color(0.05, 0.0, 0.08, 0.0)
    fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fade.set_anchors_preset(Control.PRESET_FULL_RECT)
    layer.add_child(fade)
    if OS.get_cmdline_user_args().has("--ci-tour"):
        _ci_tour()
    else:
        _swap("splash")


func goto(screen: String) -> void:
    if busy or not SCREENS.has(screen):
        return
    busy = true
    var tw := create_tween()
    tw.tween_property(fade, "color:a", 1.0, 0.16)
    tw.tween_callback(_swap.bind(screen))
    tw.tween_property(fade, "color:a", 0.0, 0.22)
    tw.tween_callback(_unbusy)


func _unbusy() -> void:
    busy = false


func _swap(screen: String) -> void:
    if current and is_instance_valid(current):
        remove_child(current)
        current.queue_free()
    var scr = load(SCREENS[screen])
    var node = scr.new()
    node.name = screen.capitalize().replace(" ", "")
    current = node
    current_name = screen
    add_child(node)
    move_child(node, 0)


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        if current and current.has_method("on_back") and current.on_back():
            return
        if current_name == "home" or current_name == "splash":
            get_tree().quit()
        else:
            goto("home")


# ---- automated smoke test used by the GitHub build (opens every screen)
func _ci_tour() -> void:
    print("CI_TOUR_START")
    var tw := create_tween()
    for n in SCREENS.keys():
        tw.tween_callback(_ci_open.bind(n))
        tw.tween_interval(1.2)
        tw.tween_callback(_ci_poke)
        tw.tween_interval(2.5)
    tw.tween_callback(_ci_done)


func _ci_open(n: String) -> void:
    print("CI_OPEN ", n)
    _swap(n)


func _ci_poke() -> void:
    if current and current.has_method("ci_poke"):
        current.ci_poke()


func _ci_done() -> void:
    print("CI_TOUR_DONE")
    get_tree().quit()
