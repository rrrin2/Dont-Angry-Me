extends Control
# COUPLE KOMBAT (landscape).
# Modes: VS CPU (choose Bou or Jamai) | 2 players on one phone | 2 phones: CREATE ROOM -> code -> JOIN ROOM.
# In a room both players pick Bou or Jamai + their outfit, press READY, host starts. Best of 3.

const POWERS := {
    "juta": {"side": "bou", "name": "Juta Express", "icon": "pw_juta", "cd": 1.5, "dmg": 9.0, "type": "proj"},
    "jharu": {"side": "bou", "name": "Jharu Tornado", "icon": "pw_jharu", "cd": 4.5, "dmg": 16.0, "type": "tornado"},
    "bshield": {"side": "bou", "name": "Balish Shield", "icon": "pw_bshield", "cd": 6.0, "dmg": 0.0, "type": "shield", "dur": 2.5},
    "bat": {"side": "bou", "name": "Mosquito Bat", "icon": "pw_bat", "cd": 5.0, "dmg": 11.0, "type": "zap", "stun": 1.2},
    "flower": {"side": "jamai", "name": "Flower Distraction", "icon": "pw_flower", "cd": 4.0, "dmg": 8.0, "type": "proj", "stun": 1.6},
    "jshield": {"side": "jamai", "name": "Balish Shield", "icon": "pw_jshield", "cd": 6.0, "dmg": 0.0, "type": "shield", "dur": 2.5},
    "cha": {"side": "jamai", "name": "Tea Break", "icon": "pw_cha", "cd": 7.0, "dmg": 0.0, "type": "heal", "heal": 18.0},
    "sorry": {"side": "jamai", "name": "Ultimate Sorry", "icon": "pw_sorry", "cd": 1.0, "dmg": 30.0, "type": "ult", "heal": 12.0},
}
const BOU_POWERS := ["juta", "jharu", "bshield", "bat"]
const JAMAI_POWERS := ["flower", "jshield", "cha", "sorry"]
const QUOTES := {
    "juta": ["Juta chinish?!", "Catch, Mr. Late!", "Slipper delivery!"],
    "jharu": ["Jharu tornado!", "Sweeping your excuses away!", "Ghor porishkar!"],
    "bshield": ["Balish diye block!", "Try again, jaan!", "Pillow fort!"],
    "bat": ["Mosha marar bat!", "Bzzzt! Zap!", "You're the mosquito now!"],
    "flower": ["Flowers for you, jaan!", "Rose diye dilam!", "Look! Flowers! Hehe"],
    "jshield": ["Balish shield!", "Can't touch this!", "Pillow fort activated!"],
    "cha": ["Cha break... ahh.", "One cup of peace", "Doodh cha, extra sugar"],
    "sorry": ["ULTIMATE SORRY!!", "Sorry x1000!", "Maaf kore dao, jaan!"],
}
const ROUND_TIME := 60.0
const PORT := 27891
const DISC_PORT := 27890

var S := Vector2.ZERO
var state := "menu"
var mode := ""
var my_side := "bou"
var is_host := false
var hp := {"bou": 100.0, "jamai": 100.0}
var meter := 0.0
var cds := {}
var stun := {"bou": 0.0, "jamai": 0.0}
var shield_t := {"bou": 0.0, "jamai": 0.0}
var wins := {"bou": 0, "jamai": 0}
var stats := {}
var outfits := {"bou": 0, "jamai": 0}
var round_no := 0
var round_time := ROUND_TIME
var cpu_t := 1.0
var quotes_used := []
var layer: Control
var fighters := {}
var hp_bars := {}
var meter_bar: ProgressBar
var win_labels := {}
var timer_label: Label
var power_btns := {}
var shield_fx := {}
# networking
var peer: ENetMultiplayerPeer
var udp: PacketPeerUDP
var room_code := ""
var disc_t := 0.0
var searching := false
var search_t := 0.0
var lobby := {"picks": {}, "outfits": {}, "ready": {}}
var lobby_status: Label
var code_edit: LineEdit
var ip_edit: LineEdit
var lobby_cards := {}


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("kombat")
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    multiplayer.connected_to_server.connect(_on_connected_to_server)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)
    _menu()


func _exit_tree() -> void:
    _close_net()


func _other(side: String) -> String:
    return "jamai" if side == "bou" else "bou"


func _new_layer() -> void:
    for c in get_children():
        c.queue_free()
    layer = Control.new()
    layer.size = S
    layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(layer)
    fighters.clear()
    hp_bars.clear()
    win_labels.clear()
    power_btns.clear()
    shield_fx.clear()
    lobby_cards.clear()
    meter_bar = null


# ================================================================ MENU
func _menu() -> void:
    _close_net()
    state = "menu"
    mode = ""
    _new_layer()
    Game.add_bg(layer, "landscape_rooftop", S, 0.35)
    var b := Game.make_char("bou", "attack", 360)
    b.position = Vector2(S.x * 0.15, S.y - 40)
    layer.add_child(b)
    var j := Game.make_char("jamai", "block", 340)
    j.position = Vector2(S.x * 0.42, S.y - 40)
    Game.set_flip(j, true)
    layer.add_child(j)
    var vs := Game.clabel(layer, "VS", Rect2(S.x * 0.2, S.y * 0.36, S.x * 0.18, 90), 80, Game.C_GOLD, 16)
    vs.pivot_offset = vs.size * 0.5
    var tw := vs.create_tween().set_loops()
    tw.tween_property(vs, "scale", Vector2(1.15, 1.15), 0.5)
    tw.tween_property(vs, "scale", Vector2.ONE, 0.5)
    Game.clabel(layer, "COUPLE KOMBAT", Rect2(0, 76, S.x * 0.56, 70), 52, Game.C_PINK, 14)
    var x := S.x * 0.58
    var w := S.x - x - 30
    var items := [
        ["VS CPU", "Choose Bou or Jamai and fight the computer", "#c23866", _cpu_choose],
        ["2 PLAYERS - ONE PHONE", "Bou on the left, Jamai on the right", "#6c3fa0", _start_local],
        ["CREATE ROOM", "Get a room code for your partner", "#25a065", _host_lobby],
        ["JOIN ROOM", "Enter your partner's room code", "#2878b8", _join_screen],
    ]
    for i in range(items.size()):
        var it: Array = items[i]
        var bt := Game.button("", Color(str(it[2])), Vector2(w, 118), 24)
        bt.position = Vector2(x, 90 + i * 132)
        Game.llabel(bt, str(it[0]), Rect2(24, 10, w - 40, 50), 30, Color.WHITE, 8)
        Game.llabel(bt, str(it[1]), Rect2(24, 60, w - 40, 44), 18, Color(1, 0.94, 0.85), 4)
        bt.pressed.connect(it[3])
        layer.add_child(bt)
    Game.top_bar(layer, "COUPLE KOMBAT", S)


func _cpu_choose() -> void:
    var dim := Game.modal(layer, S, 470, "CHOOSE YOUR FIGHTER", 900.0)
    var p: Panel = dim.get_node("Panel")
    var w := (p.size.x - 60) / 2.0
    for i in range(2):
        var side: String = ["bou", "jamai"][i]
        var bt := Game.button("", Color("#c23866") if side == "bou" else Color("#2878b8"), Vector2(w, 370), 24)
        bt.position = Vector2(20 + i * (w + 20), 76)
        var c := Game.make_char(side, "win", 270)
        c.position = Vector2(w * 0.5, 300)
        bt.add_child(c)
        Game.clabel(bt, side.to_upper(), Rect2(0, 306, w, 56), 36, Color.WHITE, 8)
        bt.pressed.connect(_start_cpu.bind(side))
        p.add_child(bt)


func _start_cpu(side: String) -> void:
    mode = "cpu"
    my_side = side
    outfits = {"bou": Game.outfit_index("bou"), "jamai": Game.outfit_index("jamai")}
    _begin_match()


func _start_local() -> void:
    mode = "local"
    my_side = "bou"
    outfits = {"bou": Game.outfit_index("bou"), "jamai": Game.outfit_index("jamai")}
    _begin_match()


# ================================================================ ROOMS (same Wi-Fi)
func _local_ips() -> Array:
    var out := []
    for a in IP.get_local_addresses():
        var s := str(a)
        if s.count(".") == 3 and not s.begins_with("127.") and not s.begins_with("169.254"):
            out.append(s)
    return out


func _host_lobby() -> void:
    _close_net()
    mode = "online"
    is_host = true
    peer = ENetMultiplayerPeer.new()
    var err := peer.create_server(PORT, 1)
    if err != OK:
        Game.toast("Could not create a room on this network (error %d)" % err, Color("#ff6b6b"))
        peer = null
        return
    multiplayer.multiplayer_peer = peer
    room_code = str(randi_range(1000, 9999))
    udp = PacketPeerUDP.new()
    udp.set_broadcast_enabled(true)
    udp.set_dest_address("255.255.255.255", DISC_PORT)
    lobby = {"picks": {1: "bou"}, "outfits": {1: Game.outfit_index("bou")}, "ready": {1: false}}
    _lobby_screen()


func _join_screen() -> void:
    _close_net()
    state = "join"
    mode = "online"
    is_host = false
    _new_layer()
    Game.add_bg(layer, "landscape_rooftop", S, 0.6)
    Game.top_bar(layer, "JOIN ROOM", S)
    var p := Game.panel(Rect2(S.x * 0.5 - 420, 90, 840, S.y - 110))
    layer.add_child(p)
    Game.clabel(p, "Enter the 4-digit room code from your partner's phone", Rect2(20, 14, 800, 44), 24)
    code_edit = LineEdit.new()
    code_edit.placeholder_text = "0000"
    code_edit.max_length = 4
    code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
    code_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
    code_edit.position = Vector2(270, 66)
    code_edit.size = Vector2(300, 100)
    code_edit.add_theme_font_size_override("font_size", 64)
    p.add_child(code_edit)
    var fb := Game.button("FIND ROOM", Color("#25a065"), Vector2(360, 80), 28)
    fb.position = Vector2(240, 180)
    fb.pressed.connect(_search_room)
    p.add_child(fb)
    Game.clabel(p, "Not found? Type the IP shown on your partner's room screen:", Rect2(20, 276, 800, 36), 19, Color(0.85, 0.9, 1))
    ip_edit = LineEdit.new()
    ip_edit.placeholder_text = "192.168.1.25"
    ip_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
    ip_edit.position = Vector2(120, 318)
    ip_edit.size = Vector2(400, 70)
    ip_edit.add_theme_font_size_override("font_size", 32)
    p.add_child(ip_edit)
    var cb := Game.button("CONNECT", Color("#2878b8"), Vector2(180, 70), 24)
    cb.position = Vector2(540, 318)
    cb.pressed.connect(_connect_ip_from_edit)
    p.add_child(cb)
    lobby_status = Game.clabel(p, "Both phones must be on the same Wi-Fi.", Rect2(20, 400, 800, 60), 22, Color("#7dff8a"))


func _search_room() -> void:
    if code_edit.text.strip_edges().length() != 4:
        lobby_status.text = "Enter the 4-digit code first."
        return
    if udp:
        udp.close()
    udp = PacketPeerUDP.new()
    var err := udp.bind(DISC_PORT)
    if err != OK:
        lobby_status.text = "Search failed (error %d). Use CONNECT with the IP." % err
        udp = null
        return
    searching = true
    search_t = 10.0
    lobby_status.text = "Searching for room " + code_edit.text + " ..."


func _connect_ip_from_edit() -> void:
    _connect_ip(ip_edit.text.strip_edges())


func _connect_ip(ip: String) -> void:
    if ip.count(".") != 3:
        lobby_status.text = "That IP doesn't look right."
        return
    searching = false
    if peer:
        peer.close()
    peer = ENetMultiplayerPeer.new()
    var err := peer.create_client(ip, PORT)
    if err != OK:
        lobby_status.text = "Could not connect (error %d)." % err
        return
    multiplayer.multiplayer_peer = peer
    lobby_status.text = "Connecting to " + ip + " ..."


func _poll_net(delta: float) -> void:
    if udp == null:
        return
    if is_host and state == "lobby":
        disc_t -= delta
        if disc_t <= 0.0:
            disc_t = 1.0
            udp.put_packet(("DAM|" + room_code).to_utf8_buffer())
    elif searching:
        search_t -= delta
        while udp.get_available_packet_count() > 0:
            var pkt := udp.get_packet()
            var ip := udp.get_packet_ip()
            if pkt.get_string_from_utf8() == "DAM|" + code_edit.text.strip_edges():
                searching = false
                udp.close()
                udp = null
                _connect_ip(ip)
                return
        if search_t <= 0.0:
            searching = false
            lobby_status.text = "Room not found. Same Wi-Fi? Or type the IP and press CONNECT."


func _on_peer_connected(id: int) -> void:
    if is_host and state == "lobby":
        lobby["picks"][id] = "jamai" if _side_taken("bou", id) else "bou"
        lobby["outfits"][id] = 0
        lobby["ready"][id] = false
        Game.sfx("win")
        _push_lobby()


func _on_peer_disconnected(_id: int) -> void:
    if mode == "online":
        Game.toast("Your partner left the room", Color("#ff6b6b"))
        _menu()


func _on_connected_to_server() -> void:
    state = "lobby"
    Game.sfx("win")
    _lobby_screen()
    var side := "jamai"
    req_pick.rpc_id(1, side, Game.outfit_index(side))


func _on_connection_failed() -> void:
    if lobby_status:
        lobby_status.text = "Connection failed. Same Wi-Fi? Try again."


func _on_server_disconnected() -> void:
    if mode == "online":
        Game.toast("The host closed the room", Color("#ff6b6b"))
        _menu()


func _close_net() -> void:
    searching = false
    if udp:
        udp.close()
        udp = null
    if peer:
        peer.close()
        peer = null
    if is_inside_tree() and multiplayer.multiplayer_peer != null:
        multiplayer.multiplayer_peer = null


func _my_id() -> int:
    if multiplayer.multiplayer_peer == null:
        return 1
    return multiplayer.get_unique_id()


func _side_taken(side: String, except_id: int) -> bool:
    for id in lobby["picks"].keys():
        if int(id) != except_id and str(lobby["picks"][id]) == side:
            return true
    return false


# ---- lobby UI
func _lobby_screen() -> void:
    state = "lobby"
    _new_layer()
    Game.add_bg(layer, "landscape_rooftop", S, 0.55)
    Game.top_bar(layer, "ROOM", S)
    if is_host:
        Game.clabel(layer, "ROOM CODE", Rect2(S.x * 0.5 - 200, 72, 400, 34), 22, Game.C_GOLD)
        Game.clabel(layer, room_code, Rect2(S.x * 0.5 - 200, 98, 400, 84), 76, Color.WHITE, 14)
        var ips := _local_ips()
        Game.clabel(layer, "IP: " + (", ".join(PackedStringArray(ips)) if not ips.is_empty() else "connect to Wi-Fi"), Rect2(S.x * 0.5 - 300, 180, 600, 30), 18, Color(0.85, 0.9, 1))
    else:
        Game.clabel(layer, "CONNECTED TO ROOM", Rect2(S.x * 0.5 - 300, 90, 600, 60), 34, Game.C_GOLD)
    var cw := S.x * 0.3
    for i in range(2):
        var side: String = ["bou", "jamai"][i]
        var x: float = S.x * 0.5 - cw - 30.0 if i == 0 else S.x * 0.5 + 30.0
        var card := Game.panel(Rect2(x, 216, cw, S.y - 330), Color(0.1, 0.04, 0.14, 0.88), 24)
        layer.add_child(card)
        var claim := Game.button("PLAY AS " + side.to_upper(), Color("#c23866") if side == "bou" else Color("#2878b8"), Vector2(cw - 40, 60), 22)
        claim.position = Vector2(20, 14)
        claim.pressed.connect(_lobby_pick.bind(side))
        card.add_child(claim)
        var who := Game.clabel(card, "", Rect2(10, 80, cw - 20, 32), 22, Game.C_GOLD, 6)
        var ch := Game.make_char(side, "win", card.size.y - 210)
        ch.position = Vector2(cw * 0.5, card.size.y - 70)
        card.add_child(ch)
        var lt := Game.button("<", Color("#5b3590"), Vector2(56, 52), 26)
        lt.position = Vector2(12, card.size.y - 62)
        lt.pressed.connect(_lobby_outfit.bind(side, -1))
        card.add_child(lt)
        var rt := Game.button(">", Color("#5b3590"), Vector2(56, 52), 26)
        rt.position = Vector2(cw - 68, card.size.y - 62)
        rt.pressed.connect(_lobby_outfit.bind(side, 1))
        card.add_child(rt)
        var on := Game.clabel(card, "", Rect2(70, card.size.y - 62, cw - 140, 52), 17, Color.WHITE, 5)
        lobby_cards[side] = {"who": who, "char": ch, "left": lt, "right": rt, "oname": on}
    var rb := Game.button("READY", Color("#25a065"), Vector2(260, 80), 30)
    rb.name = "ReadyBtn"
    rb.position = Vector2(S.x * 0.5 - 130, S.y - 98)
    rb.pressed.connect(_lobby_ready)
    layer.add_child(rb)
    lobby_status = Game.clabel(layer, "", Rect2(20, S.y - 98, S.x * 0.5 - 170, 80), 20, Color("#7dff8a"), 5)
    _refresh_lobby()


func _lobby_pick(side: String) -> void:
    var o := Game.outfit_index(side)
    if is_host:
        req_pick(side, o)
    else:
        req_pick.rpc_id(1, side, o)


func _lobby_outfit(side: String, dir: int) -> void:
    if str(lobby["picks"].get(_my_id(), "")) != side:
        return
    var owned: Array = Game.data["owned_" + side]
    owned.sort()
    var cur := int(lobby["outfits"].get(_my_id(), 0))
    var idx := owned.find(cur)
    if idx < 0:
        idx = 0
    var nxt := int(owned[(idx + dir + owned.size()) % owned.size()])
    if is_host:
        req_pick(side, nxt)
    else:
        req_pick.rpc_id(1, side, nxt)


func _lobby_ready() -> void:
    var cur := bool(lobby["ready"].get(_my_id(), false))
    if is_host:
        if not cur and _lobby_can_start():
            _net_begin()
            return
        req_ready(not cur)
    else:
        req_ready.rpc_id(1, not cur)


func _lobby_can_start() -> bool:
    if lobby["picks"].size() < 2:
        return false
    var sides := []
    for id in lobby["picks"].keys():
        sides.append(str(lobby["picks"][id]))
        if int(id) != 1 and not bool(lobby["ready"].get(id, false)):
            return false
    return sides.has("bou") and sides.has("jamai")


@rpc("any_peer", "call_remote", "reliable")
func req_pick(side: String, outfit: int) -> void:
    if not is_host:
        return
    var id := multiplayer.get_remote_sender_id()
    if id == 0:
        id = 1
    if _side_taken(side, id):
        for other in lobby["picks"].keys():
            if int(other) != id:
                lobby["picks"][other] = _other(side)
                lobby["outfits"][other] = 0
                lobby["ready"][other] = false
    lobby["picks"][id] = side
    lobby["outfits"][id] = outfit
    lobby["ready"][id] = false
    _push_lobby()


@rpc("any_peer", "call_remote", "reliable")
func req_ready(flag: bool) -> void:
    if not is_host:
        return
    var id := multiplayer.get_remote_sender_id()
    if id == 0:
        id = 1
    lobby["ready"][id] = flag
    _push_lobby()


func _push_lobby() -> void:
    if multiplayer.multiplayer_peer != null and multiplayer.get_peers().size() > 0:
        lobby_sync.rpc(lobby)
    else:
        lobby_sync(lobby)


@rpc("authority", "call_local", "reliable")
func lobby_sync(l: Dictionary) -> void:
    lobby = l
    _refresh_lobby()


func _refresh_lobby() -> void:
    if state != "lobby" or lobby_cards.is_empty():
        return
    var me := _my_id()
    for side in ["bou", "jamai"]:
        var c: Dictionary = lobby_cards[side]
        var owner := -1
        for id in lobby["picks"].keys():
            if str(lobby["picks"][id]) == side:
                owner = int(id)
        var who: Label = c["who"]
        var mine := owner == me
        if owner == -1:
            who.text = "OPEN"
        else:
            var rd := bool(lobby["ready"].get(owner, false))
            who.text = ("YOU" if mine else "PARTNER") + ("  - READY" if rd else "")
        var o := int(lobby["outfits"].get(owner, 0)) if owner != -1 else 0
        Game.set_outfit(c["char"], o)
        var on: Label = c["oname"]
        on.text = Game.outfit_name(side, o)
        c["left"].visible = mine
        c["right"].visible = mine
    var rb = layer.get_node_or_null("ReadyBtn")
    var cur := bool(lobby["ready"].get(me, false))
    if rb:
        if is_host:
            rb.text = "START FIGHT"
            rb.disabled = not _lobby_can_start()
        else:
            rb.text = "NOT READY" if cur else "READY"
    if lobby_status:
        if lobby["picks"].size() < 2:
            lobby_status.text = "Waiting for your partner to join..." if is_host else "Waiting for the host..."
        elif is_host:
            lobby_status.text = "Press START when your partner is READY" if _lobby_can_start() else "Waiting for your partner to press READY"
        else:
            lobby_status.text = "Pick Bou or Jamai, choose an outfit, press READY"


func _net_begin() -> void:
    if not is_host:
        return
    var bou_id := 1
    var jam_id := 1
    for id in lobby["picks"].keys():
        if str(lobby["picks"][id]) == "bou":
            bou_id = int(id)
        else:
            jam_id = int(id)
    net_start.rpc(bou_id, jam_id, int(lobby["outfits"].get(bou_id, 0)), int(lobby["outfits"].get(jam_id, 0)))


@rpc("authority", "call_local", "reliable")
func net_start(bou_id: int, jam_id: int, bou_o: int, jam_o: int) -> void:
    mode = "online"
    my_side = "bou" if _my_id() == bou_id else "jamai"
    outfits = {"bou": bou_o, "jamai": jam_o}
    _begin_match()


@rpc("any_peer", "call_remote", "reliable")
func net_request(pid: String) -> void:
    if not is_host or state != "fight":
        return
    _do(_other(my_side), pid)


@rpc("any_peer", "call_remote", "reliable")
func net_rematch(swap: bool) -> void:
    if is_host:
        _rematch_host(swap)


@rpc("authority", "call_local", "reliable")
func net_show(res: Dictionary) -> void:
    _show(res)


@rpc("authority", "call_local", "reliable")
func net_round_start(n: int) -> void:
    _apply_round_start(n)


@rpc("authority", "call_local", "reliable")
func net_round_end(winner: String, wb: int, wj: int) -> void:
    _apply_round_end(winner, wb, wj)


# ================================================================ MATCH
func _begin_match() -> void:
    wins = {"bou": 0, "jamai": 0}
    stats = {"bou": {"dmg": 0.0, "used": 0}, "jamai": {"dmg": 0.0, "used": 0}}
    quotes_used.clear()
    round_no = 0
    meter = 0.0
    _build_arena()
    if mode != "online" or is_host:
        var tw := create_tween()
        tw.tween_interval(0.5)
        tw.tween_callback(_start_round)


func _home_x(side: String) -> float:
    return S.x * (0.395 if side == "bou" else 0.605)


func _build_arena() -> void:
    state = "between"
    _new_layer()
    Game.add_bg(layer, "landscape_rooftop", S, 0.0, Vector2(0.5, 0.7))
    var feet := S.y - 56.0
    for side in ["bou", "jamai"]:
        var f := Game.make_char(side, "idle", 380, int(outfits[side]))
        f.position = Vector2(_home_x(side), feet)
        if side == "jamai":
            Game.set_flip(f, true)
        layer.add_child(f)
        fighters[side] = f
    Game.top_bar(layer, "", S)
    var bw := S.x * 0.36
    for side in ["bou", "jamai"]:
        var x := 20.0 if side == "bou" else S.x - 20.0 - bw
        var nm: String = str(side).to_upper()
        if mode == "cpu":
            nm += "  (YOU)" if side == my_side else "  (CPU)"
        elif mode == "online" and side == my_side:
            nm += "  (YOU)"
        var l := Game.llabel(layer, nm, Rect2(x, 72, bw, 30), 22, Game.C_GOLD, 6)
        if side == "jamai":
            l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        hp_bars[side] = Game.bar(layer, Rect2(x, 104, bw, 30), Color("#e74c3c") if side == "bou" else Color("#3498db"), 100)
        var wl := Game.llabel(layer, "", Rect2(x, 136, bw, 26), 18, Color.WHITE, 5)
        if side == "jamai":
            wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        win_labels[side] = wl
    Game.llabel(layer, "SORRY METER", Rect2(S.x - 20 - bw, 164, 160, 22), 15, Color("#ff9ecb"), 4)
    meter_bar = Game.bar(layer, Rect2(S.x - 20 - bw * 0.6, 166, bw * 0.6, 16), Color("#ff5c8a"), 0)
    timer_label = Game.clabel(layer, "60", Rect2(S.x * 0.5 - 60, 92, 120, 70), 50, Color.WHITE, 12)
    if mode == "local":
        _power_grid("bou", Vector2(12, S.y - 196))
        _power_grid("jamai", Vector2(S.x - 12 - 432, S.y - 118))
    else:
        var gx := 12.0 if my_side == "bou" else S.x - 12 - 432
        _power_grid(my_side, Vector2(gx, S.y - 118))
    _basic_controls()
    _update_bars(true)


func _power_grid(side: String, pos: Vector2) -> void:
    var list: Array = BOU_POWERS if side == "bou" else JAMAI_POWERS
    for i in range(list.size()):
        var pid: String = list[i]
        var pw: Dictionary = POWERS[pid]
        var col := Color("#b8304f") if side == "bou" else Color("#2471a3")
        if pw["type"] == "ult":
            col = Color("#c99a0e")
        var b := Game.button("", col, Vector2(96, 96), 16)
        b.position = pos + Vector2(i * 108, 0)
        b.add_child(Game.icon_rect(str(pw["icon"]), Rect2(8, 8, 80, 80)))
        var l := Game.llabel(b, "", Rect2(0, 0, 1, 1), 10, Color.WHITE, 0)
        l.name = "L"
        b.set_meta("title", str(pw["name"]))
        b.pressed.connect(_on_power.bind(side, pid))
        layer.add_child(b)
        power_btns[side + ":" + pid] = b


func _start_round() -> void:
    if mode == "online":
        if is_host:
            net_round_start.rpc(round_no + 1)
    else:
        _apply_round_start(round_no + 1)


func _apply_round_start(n: int) -> void:
    round_no = n
    hp = {"bou": 100.0, "jamai": 100.0}
    meter = meter * 0.5
    cds.clear()
    stun = {"bou": 0.0, "jamai": 0.0}
    shield_t = {"bou": 0.0, "jamai": 0.0}
    round_time = ROUND_TIME
    cpu_t = 1.2
    for side in fighters.keys():
        var f: Node2D = fighters[side]
        Game.set_pose(f, "idle")
        f.rotation = 0.0
        f.position.x = _home_x(side)
        _remove_shield(side)
    _update_bars(true)
    state = "between"
    Game.float_text(layer, "ROUND %d" % n, Vector2(S.x * 0.5, S.y * 0.36), Game.C_GOLD, 72)
    Game.sfx("power")
    var tw := create_tween()
    tw.tween_interval(1.1)
    tw.tween_callback(_fight_now)


func _fight_now() -> void:
    state = "fight"
    Game.float_text(layer, "FIGHT!", Vector2(S.x * 0.5, S.y * 0.4), Color("#ff3b3b"), 92)
    Game.sfx("bonk", 0.7)
    Game.shake(layer, 10, 0.25)


# ================================================================ POWERS
func _on_power(side: String, pid: String) -> void:
    if state != "fight":
        return
    if mode == "online":
        if side != my_side:
            return
        if is_host:
            _do(side, pid)
        elif _can_use(side, pid):
            cds[side + ":" + pid] = float(POWERS[pid]["cd"])
            net_request.rpc_id(1, pid)
        return
    if mode == "cpu" and side != my_side:
        return
    _do(side, pid)


func _can_use(side: String, pid: String) -> bool:
    var pw: Dictionary = POWERS[pid]
    if float(cds.get(side + ":" + pid, 0.0)) > 0.0:
        return false
    if float(stun[side]) > 0.0:
        return false
    if pw["type"] == "ult" and meter < 100.0:
        return false
    return true


func _do(side: String, pid: String) -> void:
    var res := _resolve(side, pid)
    if res.is_empty():
        return
    if mode == "online":
        net_show.rpc(res)
    else:
        _show(res)
    _check_ko()


func _resolve(side: String, pid: String) -> Dictionary:
    if state != "fight" or not POWERS.has(pid):
        return {}
    var pw: Dictionary = POWERS[pid]
    if str(pw["side"]) != side or not _can_use(side, pid):
        return {}
    var kind: String = pw["type"]
    var foe := _other(side)
    if kind == "ult":
        meter = 0.0
    cds[side + ":" + pid] = float(pw["cd"])
    var q_list: Array = QUOTES[pid]
    var res := {"side": side, "pid": pid, "dmg": 0, "heal": 0, "outcome": "hit", "q": randi() % q_list.size(), "stun": 0.0, "dur": 0.0}
    var dmg: float = float(pw.get("dmg", 0.0))
    if dmg > 0.0:
        if float(shield_t[foe]) > 0.0 and kind != "ult":
            if kind == "tornado":
                shield_t[foe] = 0.0
                dmg *= 0.5
                res["outcome"] = "shield_break"
            else:
                dmg = 0.0
                res["outcome"] = "blocked"
                if foe == "jamai":
                    meter = minf(100.0, meter + 22.0)
        if dmg > 0.0:
            dmg *= randf_range(0.9, 1.15)
            hp[foe] = maxf(0.0, float(hp[foe]) - dmg)
            if pw.has("stun"):
                stun[foe] = float(pw["stun"])
                res["stun"] = float(pw["stun"])
            if side == "jamai":
                meter = minf(100.0, meter + dmg * 1.8 + 6.0)
            else:
                meter = minf(100.0, meter + dmg * 1.4)
            stats[side]["dmg"] = float(stats[side]["dmg"]) + dmg
    else:
        res["outcome"] = "self"
    if kind == "shield":
        shield_t[side] = float(pw["dur"])
        res["dur"] = float(pw["dur"])
    if pw.has("heal"):
        var h := float(pw["heal"])
        hp[side] = minf(100.0, float(hp[side]) + h)
        res["heal"] = int(h)
    stats[side]["used"] = int(stats[side]["used"]) + 1
    res["dmg"] = int(round(dmg))
    res["hp_b"] = hp["bou"]
    res["hp_j"] = hp["jamai"]
    res["m"] = meter
    return res


func _check_ko() -> void:
    if state != "fight":
        return
    if float(hp["bou"]) <= 0.0 or float(hp["jamai"]) <= 0.0:
        state = "ko"
        var winner := "bou" if float(hp["jamai"]) <= 0.0 else "jamai"
        var tw := create_tween()
        tw.tween_interval(1.0)
        tw.tween_callback(_round_over.bind(winner))


func _round_over(winner: String) -> void:
    if winner != "":
        wins[winner] = int(wins[winner]) + 1
    if mode == "online":
        net_round_end.rpc(winner, int(wins["bou"]), int(wins["jamai"]))
    else:
        _apply_round_end(winner, int(wins["bou"]), int(wins["jamai"]))


func _apply_round_end(winner: String, wb: int, wj: int) -> void:
    state = "between"
    wins = {"bou": wb, "jamai": wj}
    _update_bars(false)
    var msg := "DRAW!"
    if winner != "":
        msg = winner.to_upper() + " WINS THE ROUND!"
        Game.set_pose(fighters[_other(winner)], "hit")
        Game.set_pose(fighters[winner], "win")
        Game.burst(layer, Game.char_center(fighters[winner]), Color(1, 0.9, 0.4), 18)
    Game.float_text(layer, msg, Vector2(S.x * 0.5, S.y * 0.36), Game.C_GOLD, 46)
    Game.sfx("win")
    var over := wb >= 2 or wj >= 2 or round_no >= 5
    var tw := create_tween()
    tw.tween_interval(2.2)
    if over:
        tw.tween_callback(_summary)
    elif mode != "online" or is_host:
        tw.tween_callback(_start_round)


# ================================================================ VISUALS
func _show(res: Dictionary) -> void:
    var side: String = res["side"]
    var pid: String = res["pid"]
    var foe := _other(side)
    var pw: Dictionary = POWERS[pid]
    var kind: String = pw["type"]
    hp["bou"] = float(res["hp_b"])
    hp["jamai"] = float(res["hp_j"])
    meter = float(res["m"])
    if mode == "online" and not is_host:
        if float(res["stun"]) > 0.0:
            stun[foe] = float(res["stun"])
        if kind == "shield":
            shield_t[side] = float(res["dur"])
        if res["outcome"] == "shield_break":
            shield_t[foe] = 0.0
        cds[side + ":" + pid] = float(pw["cd"])
    if not fighters.has(side):
        return
    var att: Node2D = fighters[side]
    var tgt: Node2D = fighters[foe]
    var q_list: Array = QUOTES[pid]
    var quote: String = q_list[int(res["q"]) % q_list.size()]
    quotes_used.append(side.to_upper() + ": \"" + quote + "\"")
    Game.bubble(layer, quote, Game.char_head(att) + Vector2(0, -50), Color("#ffe3ec") if side == "bou" else Color("#e3f2ff"), 1.2, 240)
    var dir := 1.0 if side == "bou" else -1.0
    var from := Game.char_center(att) + Vector2(dir * 70.0, -50)
    var to := Game.char_center(tgt)
    var delay := 0.3
    match kind:
        "proj":
            Game.pose_then(att, "attack", 0.5)
            Game.sfx("whoosh")
            Game.throw_prop(layer, str(pw["icon"]), from, to, 0.3, 130, 1.0 if pid == "juta" else 0.2)
        "tornado":
            Game.pose_then(att, "attack", 0.6)
            Game.sfx("whoosh", 0.7)
            _tornado(from, to)
            delay = 0.45
        "zap":
            Game.pose_then(att, "attack", 0.5)
            Game.sfx("zap")
            _lightning(from, to)
            delay = 0.18
        "ult":
            Game.pose_then(att, "win", 0.8)
            Game.sfx("power")
            _ult_fx(side, from, to)
            delay = 0.55
        "shield":
            Game.pose_then(att, "block", float(res["dur"]))
            Game.sfx("power", 1.2)
            _shield_fx(side, float(res["dur"]))
            delay = -1.0
        "heal":
            Game.pose_then(att, "talk", 0.8)
            Game.sfx("heal")
            Game.throw_prop(layer, "pw_cha", Game.char_center(att) + Vector2(0, 40), Game.char_head(att), 0.6, 110, 0.0)
            Game.float_text(layer, "+%d HP" % int(res["heal"]), Game.char_head(att), Color("#7dff8a"), 42)
            Game.burst(layer, Game.char_center(att), Color(1, 0.7, 0.85), 10, "ui_heart")
            delay = -1.0
    if delay >= 0.0:
        var tw := create_tween()
        tw.tween_interval(delay)
        tw.tween_callback(_impact.bind(res))
    else:
        _update_bars(false)


func _impact(res: Dictionary) -> void:
    if not fighters.has("bou"):
        return
    var side: String = res["side"]
    var foe := _other(side)
    var tgt: Node2D = fighters[foe]
    var c := Game.char_center(tgt)
    var outcome: String = res["outcome"]
    if outcome == "blocked":
        Game.sfx("boing")
        Game.float_text(layer, "BLOCKED!", c + Vector2(0, -170), Color("#7fdbff"), 44)
    elif int(res["dmg"]) > 0:
        Game.pose_then(tgt, "hit", 0.5 + float(res["stun"]))
        Game.sfx("hit")
        Game.vibrate(40)
        Game.burst(layer, c, Color(1, 1, 0.6), 12)
        Game.float_text(layer, "-%d" % int(res["dmg"]), c + Vector2(0, -170), Color("#ff6b6b"), 50)
        if outcome == "shield_break":
            _remove_shield(foe)
            Game.float_text(layer, "SHIELD BROKEN!", c + Vector2(0, -230), Game.C_GOLD, 34)
        if float(res["stun"]) > 0.0:
            Game.float_text(layer, "STUNNED!" if res["pid"] == "bat" else "DISTRACTED!", c + Vector2(0, -230), Game.C_GOLD, 32)
        var kdir := 1.0 if foe == "jamai" else -1.0
        var kb := tgt.create_tween()
        kb.tween_property(tgt, "position:x", _home_x(foe) + kdir * 40.0, 0.08)
        kb.tween_property(tgt, "position:x", _home_x(foe), 0.3)
        Game.shake(layer, 9 if int(res["dmg"]) < 20 else 20, 0.3)
    if int(res["heal"]) > 0 and res["pid"] == "sorry":
        Game.float_text(layer, "+%d HP" % int(res["heal"]), Game.char_head(fighters[side]), Color("#7dff8a"), 36)
    _update_bars(false)


func _tornado(from: Vector2, to: Vector2) -> void:
    var s := Sprite2D.new()
    s.texture = Game.tex("pw_jharu")
    s.scale = Vector2(0.45, 0.45)
    s.position = from
    layer.add_child(s)
    var tw := s.create_tween().set_parallel(true)
    tw.tween_property(s, "position", to, 0.45)
    tw.tween_property(s, "rotation", TAU * 4.0, 0.45)
    tw.tween_property(s, "scale", Vector2(0.7, 0.7), 0.45)
    tw.set_parallel(false)
    tw.tween_property(s, "modulate:a", 0.0, 0.15)
    tw.tween_callback(s.queue_free)


func _lightning(from: Vector2, to: Vector2) -> void:
    Game.throw_prop(layer, "pw_bat", from, from + Vector2(30, -10), 0.2, 140, 0.0)
    var l := Line2D.new()
    l.width = 7.0
    l.default_color = Color(0.75, 0.95, 1.0)
    var pts := PackedVector2Array()
    for i in range(9):
        var p := from.lerp(to, i / 8.0)
        if i > 0 and i < 8:
            p += Vector2(randf_range(-18, 18), randf_range(-26, 26))
        pts.append(p)
    l.points = pts
    layer.add_child(l)
    var tw := l.create_tween()
    for k in range(3):
        tw.tween_property(l, "modulate:a", 0.2, 0.05)
        tw.tween_property(l, "modulate:a", 1.0, 0.05)
    tw.tween_property(l, "modulate:a", 0.0, 0.1)
    tw.tween_callback(l.queue_free)


func _ult_fx(side: String, from: Vector2, to: Vector2) -> void:
    var flash := ColorRect.new()
    flash.size = S
    flash.color = Color(1, 0.5, 0.8, 0.45)
    flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(flash)
    var ft := flash.create_tween()
    ft.tween_property(flash, "color:a", 0.0, 0.6)
    ft.tween_callback(flash.queue_free)
    Game.float_text(layer, "ULTIMATE SORRY!!", Vector2(S.x * 0.5, S.y * 0.3), Color.WHITE, 60)
    var big := Sprite2D.new()
    big.texture = Game.tex("pw_sorry")
    big.position = from
    big.scale = Vector2(0.2, 0.2)
    layer.add_child(big)
    var tw := big.create_tween()
    tw.tween_property(big, "scale", Vector2(0.8, 0.8), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(big, "position", to, 0.3)
    tw.tween_property(big, "modulate:a", 0.0, 0.15)
    tw.tween_callback(big.queue_free)
    for k in range(5):
        var t2 := create_tween()
        t2.tween_interval(k * 0.08)
        t2.tween_callback(Game.throw_prop.bind(layer, "ui_heart", from + Vector2(0, randf_range(-60, 60)), to + Vector2(randf_range(-40, 40), randf_range(-60, 60)), 0.35, 70, 0.5))
    Game.shake(layer, 22, 0.5)


func _shield_fx(side: String, dur: float) -> void:
    _remove_shield(side)
    var f: Node2D = fighters[side]
    var s := Sprite2D.new()
    s.texture = Game.tex("pw_bshield" if side == "bou" else "pw_jshield")
    s.scale = Vector2(0.55, 0.55)
    var dir := 1.0 if side == "bou" else -1.0
    s.position = Game.char_center(f) + Vector2(dir * 110.0, 0)
    layer.add_child(s)
    shield_fx[side] = s
    var tw := s.create_tween().set_loops(maxi(1, int(dur / 0.5)))
    tw.tween_property(s, "modulate:a", 0.6, 0.25)
    tw.tween_property(s, "modulate:a", 1.0, 0.25)


func _remove_shield(side: String) -> void:
    if shield_fx.has(side):
        var s = shield_fx[side]
        if is_instance_valid(s):
            s.queue_free()
        shield_fx.erase(side)


func _update_bars(instant: bool) -> void:
    for side in ["bou", "jamai"]:
        if not hp_bars.has(side):
            continue
        var hb: ProgressBar = hp_bars[side]
        if instant:
            hb.value = float(hp[side])
        else:
            var tw := create_tween()
            tw.tween_property(hb, "value", float(hp[side]), 0.3)
        var wl: Label = win_labels[side]
        var n := int(wins[side])
        wl.text = "Rounds won: %d" % n if n > 0 else ""
    if meter_bar:
        meter_bar.value = meter


# ================================================================ LOOP
func _process(delta: float) -> void:
    _poll_net(delta)
    if state == "fight":
        round_time -= delta
        if timer_label:
            timer_label.text = str(int(ceil(maxf(round_time, 0.0))))
        for k in cds.keys():
            cds[k] = maxf(0.0, float(cds[k]) - delta)
        for side in ["bou", "jamai"]:
            stun[side] = maxf(0.0, float(stun[side]) - delta)
            if float(shield_t[side]) > 0.0:
                shield_t[side] = maxf(0.0, float(shield_t[side]) - delta)
                if float(shield_t[side]) <= 0.0:
                    _remove_shield(side)
        if meter_bar:
            meter_bar.value = meter
        if (mode != "online" or is_host) and round_time <= 0.0:
            state = "ko"
            var winner := ""
            if float(hp["bou"]) > float(hp["jamai"]):
                winner = "bou"
            elif float(hp["jamai"]) > float(hp["bou"]):
                winner = "jamai"
            Game.float_text(layer, "TIME!", Vector2(S.x * 0.5, S.y * 0.36), Color.WHITE, 70)
            var tw := create_tween()
            tw.tween_interval(1.0)
            tw.tween_callback(_round_over.bind(winner))
        if mode == "cpu":
            _cpu(delta)
    _refresh_buttons()


func _refresh_buttons() -> void:
    for key in power_btns.keys():
        var b: Button = power_btns[key]
        if not is_instance_valid(b):
            continue
        var parts: PackedStringArray = str(key).split(":")
        var side: String = parts[0]
        var pid: String = parts[1]
        var l: Label = b.get_node("L")
        var cd: float = float(cds.get(key, 0.0))
        b.disabled = not (state == "fight" and _can_use(side, pid))
        if cd > 0.0:
            l.text = "%.1fs" % cd
        elif POWERS[pid]["type"] == "ult" and meter < 100.0:
            l.text = "SORRY\n%d%%" % int(meter)
        elif float(stun[side]) > 0.0:
            l.text = "STUNNED!"
        else:
            l.text = str(b.get_meta("title"))


func _cpu(delta: float) -> void:
    var side := _other(my_side)
    cpu_t -= delta
    if cpu_t > 0.0:
        return
    cpu_t = randf_range(0.8, 1.5)
    var list: Array = BOU_POWERS if side == "bou" else JAMAI_POWERS
    var avail := []
    for pid in list:
        if _can_use(side, pid):
            avail.append(pid)
    if avail.is_empty():
        return
    var choice: String = avail.pick_random()
    if avail.has("sorry"):
        choice = "sorry"
    elif avail.has("cha") and float(hp[side]) < 55.0:
        choice = "cha"
    elif (avail.has("bshield") or avail.has("jshield")) and randf() < 0.25:
        choice = "bshield" if side == "bou" else "jshield"
    elif avail.has("jharu") and float(shield_t[my_side]) > 0.0:
        choice = "jharu"
    _do(side, choice)


# ================================================================ SUMMARY
func _summary() -> void:
    state = "summary"
    var wb := int(wins["bou"])
    var wj := int(wins["jamai"])
    var winner := "bou" if wb > wj else ("jamai" if wj > wb else "")
    var title := "DRAW!"
    if winner != "":
        title = winner.to_upper() + " WINS THE MATCH!"
        var f: Node2D = fighters[winner]
        Game.set_pose(f, "win")
        var jump := f.create_tween().set_loops(4)
        jump.tween_property(f, "position:y", f.position.y - 40, 0.18)
        jump.tween_property(f, "position:y", f.position.y, 0.18)
    var lines := [
        "Rounds: BOU %d - %d JAMAI" % [wb, wj],
        "Damage: BOU %d  |  JAMAI %d" % [int(stats["bou"]["dmg"]), int(stats["jamai"]["dmg"])],
    ]
    if not quotes_used.is_empty():
        lines.append("Quote of the match: " + str(quotes_used.pick_random()))
    var won := false
    if mode == "local":
        Game.add_rewards(100, 1, 2)
        lines.append("+100 Taka  +1 star  +2 hearts")
    else:
        won = winner == my_side
        if won:
            Game.data["kombat_wins"] = int(Game.data["kombat_wins"]) + 1
            var reward := 220 if mode == "online" else 180
            Game.add_rewards(reward, 2, 1)
            lines.append("YOU WIN!  +%d Taka  +2 stars" % reward)
            Game.unlock("kombat_win")
            if mode == "online":
                Game.unlock("online_win")
            if int(Game.data["kombat_wins"]) >= 5:
                Game.unlock("kombat_5")
            Game.report("kombat_win")
        else:
            Game.add_rewards(50, 0, 1)
            lines.append("Good fight!  +50 Taka")
    Game.sfx("win" if won or mode == "local" else "lose")
    var h := 330.0 + lines.size() * 42.0
    var dim := Game.modal(layer, S, h, title, 860.0)
    var p: Panel = dim.get_node("Panel")
    var w := p.size.x
    var y := 72.0
    for ln in lines:
        Game.clabel(p, str(ln), Rect2(16, y, w - 32, 40), 22, Color.WHITE, 5)
        y += 42.0
    var bw := (w - 64) / 3.0
    var acts := [["REMATCH", "#25a065", _rematch.bind(false)], ["SWAP SIDES", "#6c3fa0", _rematch.bind(true)], ["EXIT", "#34495e", _menu]]
    for i in range(acts.size()):
        var a: Array = acts[i]
        var b := Game.button(str(a[0]), Color(str(a[1])), Vector2(bw, 76), 24)
        b.position = Vector2(16 + i * (bw + 16), p.size.y - 96)
        b.pressed.connect(a[2])
        p.add_child(b)
    if mode == "online" and not is_host:
        Game.clabel(p, "Rematch / swap asks the host", Rect2(16, p.size.y - 132, w - 32, 30), 16, Color(0.8, 0.8, 0.85), 4)


func _rematch(swap: bool) -> void:
    if mode == "online":
        if is_host:
            _rematch_host(swap)
        else:
            net_rematch.rpc_id(1, swap)
            Game.toast("Asked the host for a rematch...", Color.WHITE)
        return
    if swap:
        my_side = _other(my_side)
    _begin_match()


func _rematch_host(swap: bool) -> void:
    if swap:
        for id in lobby["picks"].keys():
            lobby["picks"][id] = _other(str(lobby["picks"][id]))
        for id in lobby["outfits"].keys():
            lobby["outfits"][id] = 0
    _net_begin()


func on_back() -> bool:
    if state != "menu":
        _menu()
        return true
    return false


func ci_poke() -> void:
    _start_cpu("bou")
    _apply_round_start(1)
    state = "fight"
    for pid in BOU_POWERS:
        cds.clear()
        stun["bou"] = 0.0
        _do("bou", pid)
    meter = 100.0
    for pid in JAMAI_POWERS:
        cds.clear()
        stun["jamai"] = 0.0
        _do("jamai", pid)
    _cpu(5.0)
    _refresh_buttons()
    _round_over("bou")
    _start_local()
    wins = {"bou": 2, "jamai": 1}
    stats = {"bou": {"dmg": 50.0, "used": 5}, "jamai": {"dmg": 30.0, "used": 4}}
    _summary()
    is_host = true
    room_code = "1234"
    lobby = {"picks": {1: "bou"}, "outfits": {1: 0}, "ready": {1: false}}
    _lobby_screen()
    _join_screen()

func _basic_controls() -> void:
    var l:=Game.button("<",Color(0.12,0.12,0.17,.86),Vector2(70,70),32);l.position=Vector2(S.x*.5-240,S.y-82);l.pressed.connect(_move_basic.bind(-1));layer.add_child(l)
    var r:=Game.button(">",Color(0.12,0.12,0.17,.86),Vector2(70,70),32);r.position=Vector2(S.x*.5-162,S.y-82);r.pressed.connect(_move_basic.bind(1));layer.add_child(r)
    var u:=Game.button("UP",Color(0.18,0.18,0.25,.86),Vector2(70,48),17);u.position=Vector2(S.x*.5-76,S.y-106);u.pressed.connect(_jump_basic);layer.add_child(u)
    var d:=Game.button("DEF",Color(0.18,0.18,0.25,.86),Vector2(70,48),15);d.position=Vector2(S.x*.5-76,S.y-54);d.pressed.connect(_def_basic);layer.add_child(d)
    var nm:="JUTA" if my_side=="bou" else "LOVE";var a:=Game.button(nm,Color("#c23866") if my_side=="bou" else Color("#2878b8"),Vector2(88,88),20);a.position=Vector2(S.x*.5+8,S.y-100);a.pressed.connect(_basic_attack);layer.add_child(a)
func _move_basic(dir:int)->void:
    if state!="fight":return
    var f:Node2D=fighters[my_side];f.position.x=clampf(f.position.x+dir*70,S.x*.2,S.x*.8);Game.sfx("whoosh")
func _jump_basic()->void:
    if state!="fight":return
    var f:Node2D=fighters[my_side];var y:=f.position.y;Game.pose_then(f,"jump",.45);var tw=f.create_tween();tw.tween_property(f,"position:y",y-105,.2);tw.tween_property(f,"position:y",y,.25);Game.sfx("boing")
func _def_basic()->void:
    if state!="fight":return
    shield_t[my_side]=.8;Game.pose_then(fighters[my_side],"block",.8);Game.sfx("boing")
func _basic_attack()->void:
    if state!="fight":return
    var foe:=_other(my_side);var att:Node2D=fighters[my_side];var tgt:Node2D=fighters[foe];Game.pose_then(att,"attack",.3);var icon:="pw_juta" if my_side=="bou" else "pw_flower";Game.throw_prop(layer,icon,Game.char_center(att),Game.char_center(tgt),.22,85,.4);var tw=create_tween();tw.tween_interval(.22);tw.tween_callback(_basic_impact.bind(foe))
func _basic_impact(foe:String)->void:
    if float(shield_t[foe])>0:Game.float_text(layer,"BLOCK!",Game.char_head(fighters[foe]),Color("#7fb3ff"),28);return
    hp[foe]=maxf(0,float(hp[foe])-4);Game.pose_then(fighters[foe],"hit",.3);Game.sfx("hit");_update_bars(false);_check_ko()
