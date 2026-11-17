extends Control
# COUPLE KOMBAT: simple 1v1 cartoon fight. Modes: vs CPU, 2 players on one phone,
# 2 phones on the same Wi-Fi (room code). Best of 3 rounds, asymmetric powers.

const POWERS := {
    "juta": {"side": "bou", "name": "Juta Express", "icon": "icon_slipper", "cd": 1.2, "dmg": 9.0, "type": "proj"},
    "jharu": {"side": "bou", "name": "Jharu Tornado", "icon": "icon_jharu", "cd": 4.5, "dmg": 16.0, "type": "tornado"},
    "balish": {"side": "bou", "name": "Balish Blast", "icon": "icon_pillow", "cd": 2.6, "dmg": 11.0, "type": "proj"},
    "bat": {"side": "bou", "name": "Mosquito Bat Shock", "icon": "icon_bat", "cd": 5.0, "dmg": 13.0, "type": "zap", "stun": 1.2},
    "ragmax": {"side": "bou", "name": "RAG MAX", "icon": "icon_star", "cd": 2.0, "dmg": 28.0, "type": "ult"},
    "bshield": {"side": "bou", "name": "Balish Shield", "icon": "icon_shield", "cd": 5.5, "dmg": 0.0, "type": "shield", "dur": 2.5},
    "shield": {"side": "jamai", "name": "Balish Shield", "icon": "icon_shield", "cd": 5.5, "dmg": 0.0, "type": "shield", "dur": 2.5},
    "cha": {"side": "jamai", "name": "Cha Break", "icon": "icon_cha", "cd": 8.0, "dmg": 0.0, "type": "heal", "heal": 14.0},
    "flower": {"side": "jamai", "name": "Flower Distraction", "icon": "icon_flowers", "cd": 6.0, "dmg": 6.0, "type": "proj", "stun": 1.4},
    "dash": {"side": "jamai", "name": "Panic Dash", "icon": "face_jamai_shocked", "cd": 4.0, "dmg": 8.0, "type": "dash", "dur": 1.0},
    "excuse": {"side": "jamai", "name": "Lame Excuse", "icon": "face_jamai_laugh", "cd": 5.0, "dmg": 7.0, "type": "confuse"},
    "sorry": {"side": "jamai", "name": "ULTIMATE SORRY", "icon": "icon_sorry", "cd": 2.0, "dmg": 24.0, "type": "ult", "heal": 10.0},
}
const BOU_POWERS := ["juta", "jharu", "bshield", "bat"]
const JAMAI_POWERS := ["flower", "shield", "cha", "sorry"]
const QUOTES := {
    "juta": ["Juta chinish?!", "Catch, Mr. Late!", "Slipper delivery!"],
    "jharu": ["Jharu tornado!", "Sweeping your excuses away!", "Ghor porishkar!"],
    "balish": ["Balish blast!", "Pillow talk is OVER!", "Sleep on THIS!"],
    "bat": ["Mosha marar bat!", "Bzzzt! Zap!", "You're the mosquito now!"],
    "ragmax": ["RAG MAX!!!", "DON'T ANGRY ME!!", "Ajke tor khobor ache!"],
    "shield": ["Balish shield!", "Can't touch this!", "Pillow fort activated!"],
    "cha": ["Cha break... ahh.", "One cup of peace", "Doodh cha, extra sugar"],
    "flower": ["Flowers for you, jaan!", "Rose diye dilam!", "Look! Flowers! Hehe"],
    "dash": ["Panic dash!", "Bachao!!", "Byeee!"],
    "excuse": ["Traffic chilo!", "Network problem!", "The cat did it!"],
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
var host_side := "bou"
var hp := {"bou": 100.0, "jamai": 100.0}
var meter := {"bou": 0.0, "jamai": 0.0}
var cds := {}
var stun := {"bou": 0.0, "jamai": 0.0}
var shield_t := {"bou": 0.0, "jamai": 0.0}
var dash_t := {"bou": 0.0, "jamai": 0.0}
var confused := {"bou": false, "jamai": false}
var wins := {"bou": 0, "jamai": 0}
var stats := {}
var round_no := 0
var round_time := ROUND_TIME
var cpu_t := 1.0
var quotes_used := []
var layer: Control
var fighters := {}
var hp_bars := {}
var meter_bars := {}
var win_labels := {}
var timer_label: Label
var power_btns := {}
var shield_sprite: Sprite2D
var peer: ENetMultiplayerPeer
var udp: PacketPeerUDP
var room_code := ""
var disc_t := 0.0
var searching := false
var search_t := 0.0
var lobby_status: Label
var code_edit: LineEdit
var ip_edit: LineEdit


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
    meter_bars.clear()
    win_labels.clear()
    power_btns.clear()
    shield_sprite = null


# ================================================================ MENU
func _menu() -> void:
    state = "menu"
    mode = ""
    _new_layer()
    Game.add_bg(layer, "bg_rooftop", S, 0.45)
    var b := Game.make_char("bou", "attack", 300)
    b.position = Vector2(S.x * 0.27, 470)
    layer.add_child(b)
    var j := Game.make_char("jamai", "attack", 290)
    j.position = Vector2(S.x * 0.75, 470)
    layer.add_child(j)
    Game.clabel(layer, "COUPLE KOMBAT", Rect2(0, 100, S.x, 80), 60, Color("#ff4d6d"), 14)
    Game.clabel(layer, "Best of 3 rounds. Every power has its own animation!", Rect2(20, 474, S.x - 40, 50), 21)
    var items := [
        ["VS CPU - play as BOU", "#d63a6a", _start_cpu.bind("bou")],
        ["VS CPU - play as JAMAI", "#2f86c4", _start_cpu.bind("jamai")],
        ["2 PLAYERS - ONE PHONE", "#8e44ad", _start_local],
        ["2 PHONES - HOST ROOM", "#25a065", _host_lobby],
        ["2 PHONES - JOIN ROOM", "#c0602a", _join_lobby],
    ]
    for i in range(items.size()):
        var it: Array = items[i]
        var bt := Game.button(str(it[0]), Color(str(it[1])), Vector2(S.x - 80, 96), 28)
        bt.position = Vector2(40, 536 + i * 110)
        bt.pressed.connect(it[2])
        layer.add_child(bt)
    Game.top_bar(layer, "COUPLE KOMBAT", S)


func _start_cpu(side: String) -> void:
    mode = "cpu"
    my_side = side
    _begin_match()


func _start_local() -> void:
    mode = "local"
    my_side = "bou"
    _begin_match()


# ================================================================ ONLINE LOBBY
func _local_ips() -> Array:
    var out := []
    for a in IP.get_local_addresses():
        var s := str(a)
        if s.count(".") == 3 and not s.begins_with("127.") and not s.begins_with("169.254"):
            out.append(s)
    return out


func _host_lobby() -> void:
    _close_net()
    state = "lobby"
    mode = "online"
    is_host = true
    _new_layer()
    Game.add_bg(layer, "bg_rooftop", S, 0.6)
    Game.top_bar(layer, "HOST A ROOM", S)
    peer = ENetMultiplayerPeer.new()
    var err := peer.create_server(PORT, 1)
    if err != OK:
        Game.clabel(layer, "Could not open a room on this network (error %d)." % err, Rect2(30, 300, S.x - 60, 120), 26)
        return
    multiplayer.multiplayer_peer = peer
    room_code = str(randi_range(1000, 9999))
    udp = PacketPeerUDP.new()
    udp.set_broadcast_enabled(true)
    udp.set_dest_address("255.255.255.255", DISC_PORT)
    Game.clabel(layer, "ROOM CODE", Rect2(0, 140, S.x, 50), 32, Color("#ffd23f"))
    Game.clabel(layer, room_code, Rect2(0, 190, S.x, 130), 120, Color.WHITE, 16)
    var ips := _local_ips()
    var ip_text := "Your IP: " + (", ".join(PackedStringArray(ips)) if ips.size() > 0 else "not on Wi-Fi?")
    Game.clabel(layer, ip_text, Rect2(20, 330, S.x - 40, 50), 22, Color(0.85, 0.9, 1))
    Game.clabel(layer, "Both phones must be on the SAME Wi-Fi.\nOn the other phone: COUPLE KOMBAT > JOIN ROOM > enter this code (or the IP).", Rect2(30, 390, S.x - 60, 130), 22)
    lobby_status = Game.clabel(layer, "Waiting for your partner...", Rect2(20, 540, S.x - 40, 60), 28, Color("#7dff8a"))
    var sw := Game.button("I PLAY AS: " + host_side.to_upper(), Color("#8e44ad"), Vector2(S.x - 120, 90), 28)
    sw.name = "SwapBtn"
    sw.position = Vector2(60, 630)
    sw.pressed.connect(_toggle_host_side)
    layer.add_child(sw)
    var st := Game.button("START FIGHT", Color("#25a065"), Vector2(S.x - 120, 100), 32)
    st.name = "StartBtn"
    st.position = Vector2(60, 740)
    st.disabled = true
    st.pressed.connect(_net_begin)
    layer.add_child(st)


func _toggle_host_side() -> void:
    host_side = _other(host_side)
    var sw = layer.get_node_or_null("SwapBtn")
    if sw:
        sw.text = "I PLAY AS: " + host_side.to_upper()


func _join_lobby() -> void:
    _close_net()
    state = "lobby"
    mode = "online"
    is_host = false
    _new_layer()
    Game.add_bg(layer, "bg_rooftop", S, 0.6)
    Game.top_bar(layer, "JOIN A ROOM", S)
    Game.clabel(layer, "Enter the 4-digit room code shown on your partner's phone", Rect2(30, 130, S.x - 60, 90), 26)
    code_edit = LineEdit.new()
    code_edit.placeholder_text = "1234"
    code_edit.max_length = 4
    code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
    code_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
    code_edit.position = Vector2(S.x * 0.5 - 150, 230)
    code_edit.size = Vector2(300, 100)
    code_edit.add_theme_font_size_override("font_size", 64)
    layer.add_child(code_edit)
    var fb := Game.button("FIND ROOM", Color("#25a065"), Vector2(S.x - 120, 96), 30)
    fb.position = Vector2(60, 350)
    fb.pressed.connect(_search_room)
    layer.add_child(fb)
    Game.clabel(layer, "Not found? Type the IP shown on the host phone:", Rect2(30, 470, S.x - 60, 70), 22)
    ip_edit = LineEdit.new()
    ip_edit.placeholder_text = "192.168.1.25"
    ip_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
    ip_edit.position = Vector2(60, 545)
    ip_edit.size = Vector2(S.x - 120, 80)
    ip_edit.add_theme_font_size_override("font_size", 36)
    layer.add_child(ip_edit)
    var cb := Game.button("CONNECT BY IP", Color("#2f86c4"), Vector2(S.x - 120, 90), 28)
    cb.position = Vector2(60, 640)
    cb.pressed.connect(_connect_ip_from_edit)
    layer.add_child(cb)
    lobby_status = Game.clabel(layer, "", Rect2(20, 750, S.x - 40, 90), 26, Color("#7dff8a"))


func _search_room() -> void:
    if code_edit.text.strip_edges().length() != 4:
        lobby_status.text = "Enter the 4-digit code first."
        return
    if udp:
        udp.close()
    udp = PacketPeerUDP.new()
    udp.set_broadcast_enabled(true)
    var err := udp.bind(DISC_PORT)
    if err != OK:
        lobby_status.text = "Search failed (error %d). Try CONNECT BY IP." % err
        return
    searching = true
    search_t = 10.0
    lobby_status.text = "Searching for room " + code_edit.text + "..."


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
    lobby_status.text = "Connecting to " + ip + "..."


func _on_peer_connected(_id: int) -> void:
    if is_host and state == "lobby":
        if lobby_status:
            lobby_status.text = "Partner connected! Press START."
        var st = layer.get_node_or_null("StartBtn")
        if st:
            st.disabled = false
        Game.sfx("win")


func _on_peer_disconnected(_id: int) -> void:
    if mode == "online":
        Game.toast("Your partner left the room", Color("#ff6b6b"))
        _close_net()
        _menu()


func _on_connected_to_server() -> void:
    if lobby_status:
        lobby_status.text = "Connected! Waiting for the host to start..."
    Game.sfx("win")


func _on_connection_failed() -> void:
    if lobby_status:
        lobby_status.text = "Connection failed. Same Wi-Fi? Try again."


func _on_server_disconnected() -> void:
    if mode == "online":
        Game.toast("Host left the room", Color("#ff6b6b"))
        _close_net()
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
            var txt := pkt.get_string_from_utf8()
            if txt == "DAM|" + code_edit.text.strip_edges():
                searching = false
                udp.close()
                udp = null
                _connect_ip(ip)
                return
        if search_t <= 0.0:
            searching = false
            lobby_status.text = "Room not found. Same Wi-Fi? Or use CONNECT BY IP."


func _net_begin() -> void:
    if is_host and peer:
        net_begin.rpc(host_side)


@rpc("authority", "call_local", "reliable")
func net_begin(hs: String) -> void:
    mode = "online"
    host_side = hs
    my_side = hs if is_host else _other(hs)
    _begin_match()


@rpc("any_peer", "call_remote", "reliable")
func net_request(pid: String) -> void:
    if not is_host or state != "fight":
        return
    _do(_other(host_side), pid)


@rpc("any_peer", "call_remote", "reliable")
func net_rematch() -> void:
    if is_host:
        _net_begin()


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
    _build_arena()
    if mode != "online" or is_host:
        var tw := create_tween()
        tw.tween_interval(0.4)
        tw.tween_callback(_start_round)


func _build_arena() -> void:
    state = "between"
    _new_layer()
    Game.add_bg(layer, "bg_rooftop", S, 0.0)
    var feet := S.y * 0.6
    for side in ["bou", "jamai"]:
        var f := Game.make_char(side, "idle", 390)
        f.position = Vector2(S.x * (0.26 if side == "bou" else 0.74), feet)
        layer.add_child(f)
        fighters[side] = f
        Game.idle_bob(f, 0.02, 0.5)
    Game.top_bar(layer, "COUPLE KOMBAT", S)
    var bw := S.x * 0.4
    for side in ["bou", "jamai"]:
        var x := 16.0 if side == "bou" else S.x - 16.0 - bw
        var nm: String = str(side).to_upper()
        if mode == "cpu":
            nm += " (YOU)" if side == my_side else " (CPU)"
        elif mode == "online":
            nm += " (YOU)" if side == my_side else ""
        var l := Game.label(nm, 22, Color("#ffd23f"), 6)
        l.position = Vector2(x, 98)
        layer.add_child(l)
        hp_bars[side] = Game.bar(layer, Rect2(x, 130, bw, 30), Color("#e74c3c") if side == "bou" else Color("#3498db"), 100)
        meter_bars[side] = Game.bar(layer, Rect2(x, 166, bw, 14), Color("#ffd23f"), 0)
        var wl := Game.label("", 22, Color.WHITE, 6)
        wl.position = Vector2(x, 184)
        layer.add_child(wl)
        win_labels[side] = wl
    timer_label = Game.clabel(layer, "60", Rect2(S.x * 0.5 - 50, 120, 100, 60), 44, Color.WHITE, 10)
    _build_controls()
    _update_bars(true)


func _build_controls() -> void:
    var top := S.y * 0.64
    var area_h := S.y - top - 12
    if mode == "local":
        var cw := (S.x - 30) / 2.0
        _column("bou", Rect2(10, top, cw, area_h))
        _column("jamai", Rect2(20 + cw, top, cw, area_h))
    else:
        var list: Array = BOU_POWERS if my_side == "bou" else JAMAI_POWERS
        var cols := 4
        var rows := int(ceil(list.size() / float(cols)))
        var bw := (S.x - 30) / 2.0
        var bh := minf(120.0, (area_h - (rows - 1) * 10) / rows)
        for i in range(list.size()):
            var r := Rect2(10 + (i % cols) * (bw + 10), top + int(i / cols) * (bh + 10), bw, bh)
            _power_button(my_side, list[i], r)


func _column(side: String, rect: Rect2) -> void:
    var list: Array = BOU_POWERS if side == "bou" else JAMAI_POWERS
    var bh := (rect.size.y - (list.size() - 1) * 6) / list.size()
    for i in range(list.size()):
        _power_button(side, list[i], Rect2(rect.position.x, rect.position.y + i * (bh + 6), rect.size.x, bh))


func _power_button(side: String, pid: String, r: Rect2) -> void:
    var pw: Dictionary = POWERS[pid]
    var col := Color("#c0392b") if side == "bou" else Color("#2471a3")
    if pw["type"] == "ult":
        col = Color("#d4ac0d")
    var b := Game.button("", col, r.size, 18)
    b.position = r.position
    var isz := minf(r.size.y - 10, 70.0)
    b.add_child(Game.icon_rect(pw["icon"], Rect2(6, (r.size.y - isz) * 0.5, isz, isz)))
    var l := Game.label(str(pw["name"]), 19 if r.size.y > 70 else 16, Color.WHITE, 5)
    l.name = "L"
    l.position = Vector2(isz + 10, 0)
    l.size = Vector2(r.size.x - isz - 14, r.size.y)
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    b.add_child(l)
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
    meter = {"bou": meter.get("bou", 0.0) * 0.5, "jamai": meter.get("jamai", 0.0) * 0.5}
    cds.clear()
    stun = {"bou": 0.0, "jamai": 0.0}
    shield_t = {"bou": 0.0, "jamai": 0.0}
    dash_t = {"bou": 0.0, "jamai": 0.0}
    confused = {"bou": false, "jamai": false}
    round_time = ROUND_TIME
    cpu_t = 1.2
    for side in fighters.keys():
        var f: Node2D = fighters[side]
        Game.set_pose(f, "idle")
        f.rotation = 0.0
        f.position.x = S.x * (0.26 if side == "bou" else 0.74)
    _update_bars(true)
    state = "between"
    Game.float_text(layer, "ROUND %d" % n, Vector2(S.x * 0.5, S.y * 0.3), Color("#ffd23f"), 70)
    Game.sfx("power")
    var tw := create_tween()
    tw.tween_interval(1.1)
    tw.tween_callback(_fight_now)


func _fight_now() -> void:
    state = "fight"
    Game.float_text(layer, "FIGHT!", Vector2(S.x * 0.5, S.y * 0.33), Color("#ff3b3b"), 90)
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
    if pw["type"] == "ult" and float(meter[side]) < 100.0:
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
    if pw["side"] != side or not _can_use(side, pid):
        return {}
    var kind: String = pw["type"]
    var foe := _other(side)
    if kind == "ult":
        meter[side] = 0.0
    cds[side + ":" + pid] = float(pw["cd"])
    var q_list: Array = QUOTES[pid]
    var res := {"side": side, "pid": pid, "dmg": 0, "heal": 0, "outcome": "hit", "q": randi() % q_list.size(), "stun": 0.0, "dur": 0.0}
    var dmg: float = float(pw.get("dmg", 0.0))
    if dmg > 0.0:
        if bool(confused[side]) and kind != "ult":
            confused[side] = false
            res["outcome"] = "confused"
            dmg = 0.0
        elif float(shield_t[foe]) > 0.0 and kind != "ult":
            if kind == "tornado":
                shield_t[foe] = 0.0
                dmg *= 0.5
                res["outcome"] = "shield_break"
            else:
                dmg = 0.0
                res["outcome"] = "blocked"
        elif float(dash_t[foe]) > 0.0 and kind != "ult":
            dmg = 0.0
            res["outcome"] = "dodged"
        if dmg > 0.0:
            dmg *= randf_range(0.9, 1.15)
            hp[foe] = maxf(0.0, float(hp[foe]) - dmg)
            if pw.has("stun"):
                stun[foe] = float(pw["stun"])
                res["stun"] = float(pw["stun"])
            meter[side] = minf(100.0, float(meter[side]) + dmg * 1.6 + 6.0)
            meter[foe] = minf(100.0, float(meter[foe]) + dmg * 1.2)
            stats[side]["dmg"] = float(stats[side]["dmg"]) + dmg
    else:
        res["outcome"] = "self"
    match kind:
        "shield":
            shield_t[side] = float(pw["dur"])
            res["dur"] = float(pw["dur"])
            meter[side] = minf(100.0, float(meter[side]) + 10.0)
        "heal":
            var h := float(pw["heal"])
            hp[side] = minf(100.0, float(hp[side]) + h)
            res["heal"] = int(h)
            meter[side] = minf(100.0, float(meter[side]) + 10.0)
        "dash":
            dash_t[side] = float(pw["dur"])
            res["dur"] = float(pw["dur"])
        "confuse":
            confused[foe] = true
    if pid == "sorry":
        var h2 := float(pw["heal"])
        hp[side] = minf(100.0, float(hp[side]) + h2)
        res["heal"] = int(h2)
    stats[side]["used"] = int(stats[side]["used"]) + 1
    res["dmg"] = int(round(dmg))
    res["hp_b"] = hp["bou"]
    res["hp_j"] = hp["jamai"]
    res["m_b"] = meter["bou"]
    res["m_j"] = meter["jamai"]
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
        var f: Node2D = fighters[_other(winner)]
        Game.set_pose(f, "hit")
        var tw0 := f.create_tween()
        tw0.tween_property(f, "rotation", -0.35 if winner == "jamai" else 0.35, 0.3)
        Game.burst(layer, Game.char_center(fighters[winner]), Color(1, 0.9, 0.4), 18)
    Game.float_text(layer, msg, Vector2(S.x * 0.5, S.y * 0.3), Color("#ffd23f"), 46)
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
    meter["bou"] = float(res["m_b"])
    meter["jamai"] = float(res["m_j"])
    if mode == "online" and not is_host:
        if float(res["stun"]) > 0.0:
            stun[foe] = float(res["stun"])
        if kind == "shield":
            shield_t[side] = float(res["dur"])
        if kind == "dash":
            dash_t[side] = float(res["dur"])
        if side == my_side:
            cds[side + ":" + pid] = float(pw["cd"])
    if not fighters.has(side):
        return
    var att: Node2D = fighters[side]
    var tgt: Node2D = fighters[foe]
    var q_list: Array = QUOTES[pid]
    var quote: String = q_list[int(res["q"]) % q_list.size()]
    quotes_used.append(side.to_upper() + ": \"" + quote + "\"")
    Game.bubble(layer, quote, Game.char_center(att) + Vector2(0, -290), Color("#ffe3ec") if side == "bou" else Color("#e3f2ff"), 1.2, 240)
    Game.set_pose(att, "attack")
    var dir := 1.0 if side == "bou" else -1.0
    var home_x := S.x * (0.26 if side == "bou" else 0.74)
    var lunge := att.create_tween()
    lunge.tween_property(att, "position:x", home_x + dir * 45.0, 0.1)
    lunge.tween_property(att, "position:x", home_x, 0.25)
    var back := create_tween()
    back.tween_interval(0.5)
    back.tween_callback(_idle_if_alive.bind(side))
    var from := Game.char_center(att) + Vector2(dir * 60.0, -40)
    var to := Game.char_center(tgt)
    var delay := 0.28
    match kind:
        "proj":
            Game.sfx("whoosh")
            Game.throw_prop(layer, pw["icon"], from, to, 0.28, 120)
        "tornado":
            Game.sfx("whoosh", 0.7)
            _tornado(from, to)
            delay = 0.45
        "zap":
            Game.sfx("zap")
            Game.throw_prop(layer, "icon_bat", from, from + Vector2(dir * 40.0, -20), 0.15, 110)
            _lightning(from, to)
            delay = 0.18
        "ult":
            Game.sfx("power")
            _ult_fx(side, from, to, str(pw["icon"]))
            delay = 0.55
        "shield":
            Game.sfx("power", 1.2)
            _shield_fx(side, float(res["dur"]))
            delay = -1.0
        "heal":
            Game.sfx("heal")
            Game.throw_prop(layer, "icon_cha", Game.char_center(att) + Vector2(0, 40), Game.char_center(att) + Vector2(0, -160), 0.6, 110)
            Game.float_text(layer, "+%d HP" % int(res["heal"]), Game.char_center(att) + Vector2(0, -180), Color("#7dff8a"), 42)
            Game.burst(layer, Game.char_center(att), Color(1, 0.7, 0.85), 10, "icon_heart")
            delay = -1.0
        "dash":
            Game.sfx("whoosh", 1.4)
            var dt := att.create_tween()
            dt.tween_property(att, "modulate:a", 0.35, 0.08)
            dt.tween_property(att, "position:x", home_x + dir * 260.0, 0.14)
            dt.tween_property(att, "position:x", home_x, 0.2)
            dt.tween_property(att, "modulate:a", 1.0, 0.1)
            delay = 0.2
        "confuse":
            Game.sfx("boing")
            Game.float_text(layer, "???", Game.char_center(tgt) + Vector2(0, -230), Color("#c39bd3"), 64)
            delay = 0.25
    if delay >= 0.0:
        var tw := create_tween()
        tw.tween_interval(delay)
        tw.tween_callback(_impact.bind(res))
    else:
        _update_bars(false)


func _idle_if_alive(side: String) -> void:
    if fighters.has(side) and float(hp[side]) > 0.0 and state != "between":
        Game.set_pose(fighters[side], "idle")


func _impact(res: Dictionary) -> void:
    if not fighters.has("bou"):
        return
    var side: String = res["side"]
    var foe := _other(side)
    var tgt: Node2D = fighters[foe]
    var c := Game.char_center(tgt)
    var outcome: String = res["outcome"]
    match outcome:
        "blocked":
            Game.sfx("boing")
            Game.float_text(layer, "BLOCKED!", c + Vector2(0, -170), Color("#7fdbff"), 44)
        "dodged":
            Game.sfx("miss")
            Game.float_text(layer, "MISS!", c + Vector2(0, -170), Color(0.85, 0.85, 0.9), 44)
        "confused":
            Game.sfx("miss")
            Game.float_text(layer, "CONFUSED - MISSED!", Game.char_center(fighters[side]) + Vector2(0, -170), Color("#c39bd3"), 36)
        _:
            if int(res["dmg"]) > 0:
                Game.set_pose(tgt, "hit")
                Game.sfx("hit")
                Game.vibrate(40)
                Game.burst(layer, c, Color(1, 1, 0.6), 12)
                Game.float_text(layer, "-%d" % int(res["dmg"]), c + Vector2(0, -170), Color("#ff6b6b"), 50)
                if outcome == "shield_break":
                    Game.float_text(layer, "SHIELD BROKEN!", c + Vector2(0, -230), Color("#ffd23f"), 34)
                var kdir := 1.0 if foe == "jamai" else -1.0
                var home_x := S.x * (0.26 if foe == "bou" else 0.74)
                var kb := tgt.create_tween()
                kb.tween_property(tgt, "position:x", home_x + kdir * 40.0, 0.08)
                kb.tween_property(tgt, "position:x", home_x, 0.3)
                Game.shake(layer, 9 if int(res["dmg"]) < 20 else 20, 0.3)
                var back := create_tween()
                back.tween_interval(0.5)
                back.tween_callback(_idle_if_alive.bind(foe))
                if float(res["stun"]) > 0.0:
                    Game.float_text(layer, "STUNNED!", c + Vector2(0, -230), Color("#ffd23f"), 32)
    _update_bars(false)


func _tornado(from: Vector2, to: Vector2) -> void:
    var s := Sprite2D.new()
    s.texture = Game.tex("icon_jharu")
    s.scale = Vector2(0.55, 0.55)
    s.position = Vector2(from.x, S.y * 0.6 - 90)
    layer.add_child(s)
    var tw := s.create_tween().set_parallel(true)
    tw.tween_property(s, "position:x", to.x, 0.45)
    tw.tween_property(s, "rotation", TAU * 4.0, 0.45)
    tw.tween_property(s, "scale", Vector2(0.9, 0.9), 0.45)
    tw.set_parallel(false)
    tw.tween_property(s, "modulate:a", 0.0, 0.15)
    tw.tween_callback(s.queue_free)


func _lightning(from: Vector2, to: Vector2) -> void:
    var l := Line2D.new()
    l.width = 7.0
    l.default_color = Color(0.75, 0.95, 1.0)
    var pts := PackedVector2Array()
    for i in range(9):
        var t := i / 8.0
        var p := from.lerp(to, t)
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


func _ult_fx(side: String, from: Vector2, to: Vector2, icon: String) -> void:
    var flash := ColorRect.new()
    flash.size = S
    flash.color = Color(1, 0.1, 0.1, 0.45) if side == "bou" else Color(1, 0.5, 0.8, 0.45)
    flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(flash)
    var ft := flash.create_tween()
    ft.tween_property(flash, "color:a", 0.0, 0.6)
    ft.tween_callback(flash.queue_free)
    Game.float_text(layer, "RAG MAX!!" if side == "bou" else "ULTIMATE SORRY!!", Vector2(S.x * 0.5, S.y * 0.25), Color.WHITE, 60)
    var att: Node2D = fighters[side]
    var big := att.create_tween()
    big.tween_property(att, "scale", Vector2(1.25, 1.25), 0.15)
    big.tween_property(att, "scale", Vector2.ONE, 0.4)
    var props := ["icon_slipper", "icon_jharu", "icon_pillow", "icon_bat", "icon_slipper", "icon_pillow"] if side == "bou" else ["icon_sorry", "icon_flowers", "icon_heart", "icon_sorry", "icon_flowers", "icon_heart"]
    for k in range(props.size()):
        var tw := create_tween()
        tw.tween_interval(k * 0.07)
        tw.tween_callback(Game.throw_prop.bind(layer, props[k], from + Vector2(0, randf_range(-60, 60)), to + Vector2(randf_range(-40, 40), randf_range(-60, 60)), 0.3, 100))
    Game.shake(layer, 22, 0.5)


func _shield_fx(side: String, dur: float) -> void:
    if shield_sprite and is_instance_valid(shield_sprite):
        shield_sprite.queue_free()
    var f: Node2D = fighters[side]
    shield_sprite = Sprite2D.new()
    shield_sprite.texture = Game.tex("icon_shield")
    shield_sprite.scale = Vector2(0.75, 0.75)
    var dir := -1.0 if side == "jamai" else 1.0
    shield_sprite.position = Game.char_center(f) + Vector2(dir * 90.0, 0)
    layer.add_child(shield_sprite)
    var tw := shield_sprite.create_tween()
    tw.tween_property(shield_sprite, "modulate:a", 0.6, 0.25)
    tw.tween_property(shield_sprite, "modulate:a", 1.0, 0.25)
    tw.set_loops(int(dur / 0.5))
    var gone := create_tween()
    gone.tween_interval(dur)
    gone.tween_callback(_remove_shield)


func _remove_shield() -> void:
    if shield_sprite and is_instance_valid(shield_sprite):
        shield_sprite.queue_free()
    shield_sprite = null


func _update_bars(instant: bool) -> void:
    for side in ["bou", "jamai"]:
        if not hp_bars.has(side):
            continue
        var hb: ProgressBar = hp_bars[side]
        var mb: ProgressBar = meter_bars[side]
        if instant:
            hb.value = float(hp[side])
            mb.value = float(meter[side])
        else:
            var tw := create_tween().set_parallel(true)
            tw.tween_property(hb, "value", float(hp[side]), 0.3)
            tw.tween_property(mb, "value", float(meter[side]), 0.3)
        var wl: Label = win_labels[side]
        var n := int(wins[side])
        wl.text = "Rounds won: %d" % n if n > 0 else ""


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
            shield_t[side] = maxf(0.0, float(shield_t[side]) - delta)
            dash_t[side] = maxf(0.0, float(dash_t[side]) - delta)
        if (mode != "online" or is_host) and round_time <= 0.0:
            state = "ko"
            var winner := ""
            if float(hp["bou"]) > float(hp["jamai"]):
                winner = "bou"
            elif float(hp["jamai"]) > float(hp["bou"]):
                winner = "jamai"
            Game.float_text(layer, "TIME!", Vector2(S.x * 0.5, S.y * 0.3), Color.WHITE, 70)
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
        var ok := state == "fight" and _can_use(side, pid)
        b.disabled = not ok
        if cd > 0.0:
            l.text = "%s  %.1fs" % [b.get_meta("title"), cd]
        elif POWERS[pid]["type"] == "ult" and float(meter[side]) < 100.0:
            l.text = "%s  %d%%" % [b.get_meta("title"), int(meter[side])]
        elif float(stun[side]) > 0.0:
            l.text = "STUNNED!"
        else:
            l.text = str(b.get_meta("title"))


func _cpu(delta: float) -> void:
    var side := _other(my_side)
    cpu_t -= delta
    if cpu_t > 0.0:
        return
    cpu_t = randf_range(0.7, 1.4)
    var list: Array = BOU_POWERS if side == "bou" else JAMAI_POWERS
    var avail := []
    for pid in list:
        if _can_use(side, pid):
            avail.append(pid)
    if avail.is_empty():
        return
    var choice: String = avail.pick_random()
    if avail.has("ragmax"):
        choice = "ragmax"
    elif avail.has("sorry"):
        choice = "sorry"
    elif avail.has("cha") and float(hp[side]) < 50.0:
        choice = "cha"
    _do(side, choice)


# ================================================================ SUMMARY
func _summary() -> void:
    state = "summary"
    var wb := int(wins["bou"])
    var wj := int(wins["jamai"])
    var winner := "bou" if wb > wj else ("jamai" if wj > wb else "")
    var title := "DRAW!"
    if winner != "":
        title = winner.to_upper() + " WINS!"
        Game.set_pose(fighters[winner], "idle")
        var f: Node2D = fighters[winner]
        var jump := f.create_tween().set_loops(4)
        jump.tween_property(f, "position:y", f.position.y - 40, 0.18)
        jump.tween_property(f, "position:y", f.position.y, 0.18)
    var lines := [
        "Rounds: BOU %d - %d JAMAI" % [wb, wj],
        "Damage: BOU %d  |  JAMAI %d" % [int(stats["bou"]["dmg"]), int(stats["jamai"]["dmg"])],
        "Powers used: BOU %d  |  JAMAI %d" % [int(stats["bou"]["used"]), int(stats["jamai"]["used"])],
    ]
    if quotes_used.size() > 0:
        lines.append("Quote of the match:")
        lines.append(str(quotes_used.pick_random()))
    var won := false
    if mode == "local":
        Game.add_rewards(100, 1, 2)
        lines.append("+100 Taka  +1 star  +2 hearts")
    else:
        won = winner == my_side
        if won:
            Game.data["kombat_wins"] = int(Game.data["kombat_wins"]) + 1
            Game.add_rewards(220 if mode == "online" else 180, 2, 1)
            lines.append("YOU WIN! +%d Taka  +2 stars" % (220 if mode == "online" else 180))
            Game.unlock("kombat_win")
            if int(Game.data["kombat_wins"]) >= 5:
                Game.unlock("kombat_5")
            Game.report("kombat_win")
        else:
            Game.add_rewards(50, 0, 1)
            lines.append("Good fight! +50 Taka")
    _summary_panel(title, lines, won or mode == "local")


func _summary_panel(title: String, lines: Array, win: bool) -> void:
    Game.sfx("win" if win else "lose")
    var h := 360.0 + lines.size() * 44.0
    var dim := Game.modal(layer, S, h, title)
    var p: Panel = dim.get_node("Panel")
    var y := 84.0
    for ln in lines:
        Game.clabel(p, str(ln), Rect2(16, y, S.x - 92, 42), 22, Color.WHITE, 5)
        y += 44.0
    var bw := (S.x - 60 - 50) / 2.0
    var r := Game.button("REMATCH", Color("#25a065"), Vector2(bw, 80), 26)
    r.position = Vector2(16, h - 196)
    r.pressed.connect(_rematch)
    p.add_child(r)
    var sw := Game.button("SWAP SIDES", Color("#8e44ad"), Vector2(bw, 80), 26)
    sw.position = Vector2(34 + bw, h - 196)
    sw.pressed.connect(_swap_sides)
    sw.disabled = mode == "online" and not is_host
    p.add_child(sw)
    var m := Game.button("KOMBAT MENU", Color("#34495e"), Vector2(S.x - 60 - 32, 80), 26)
    m.position = Vector2(16, h - 104)
    m.pressed.connect(_leave)
    p.add_child(m)


func _rematch() -> void:
    if mode == "online":
        if is_host:
            _net_begin()
        else:
            net_rematch.rpc_id(1)
            Game.toast("Asked the host for a rematch...", Color.WHITE)
        return
    _begin_match()


func _swap_sides() -> void:
    if mode == "online":
        if is_host:
            host_side = _other(host_side)
            _net_begin()
        return
    my_side = _other(my_side)
    _begin_match()


func _leave() -> void:
    _close_net()
    _menu()


func on_back() -> bool:
    if state != "menu":
        _leave()
        return true
    return false


func ci_poke() -> void:
    _start_cpu("bou")
    _apply_round_start(1)
    state = "fight"
    for pid in BOU_POWERS:
        cds.clear()
        meter["bou"] = 100.0
        _do("bou", pid)
    for pid in JAMAI_POWERS:
        cds.clear()
        stun["jamai"] = 0.0
        meter["jamai"] = 100.0
        _do("jamai", pid)
    _cpu(5.0)
    _refresh_buttons()
    _round_over("bou")
    _start_local()
    wins = {"bou": 2, "jamai": 1}
    _summary()
