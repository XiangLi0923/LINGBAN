extends RefCounted

const PIECES = {"leaf": "叶脉", "glass": "星玻璃", "gear": "铜线"}
const TINTS = {"leaf": "b4d17e", "glass": "a8cbf2", "gear": "efb669"}
const THEMES = {"nature": "植物", "stars": "夜空", "machines": "机关"}
const MODES = ["player", "companion"]

static func fresh() -> Dictionary:
	return {"id": "", "offer": {}, "lamps": [], "home": ""}

static func id_ok(value: Variant) -> bool:
	return value is String and value.length() == 24 and value.is_valid_hex_number(false)

static func clean_card(card: Variant) -> Dictionary:
	if not card is Dictionary or card.get("v") != 1 or not id_ok(card.get("id")):
		return {}
	var sender = card.get("from")
	if not sender is Dictionary or not id_ok(sender.get("id")) or not sender.get("name") is String:
		return {}
	var title: String = sender.name
	if title.is_empty() or title.length() > 12 or title != title.strip_edges() or "\n" in title or "\r" in title:
		return {}
	if not THEMES.has(card.get("topic")) or not PIECES.has(card.get("piece")) or card.get("mode") not in MODES:
		return {}
	var result = {"v": 1, "type": card.get("type"), "id": card.id, "from": {"id": sender.id, "name": title},
		"topic": card.topic, "piece": card.piece, "mode": card.mode}
	if result.type == "offer":
		return result
	if result.type == "reply" and id_ok(card.get("to")) and card.to != sender.id:
		result.to = card.to
		return result
	return {}

static func encode(card: Dictionary) -> String:
	var checked = clean_card(card)
	if checked.is_empty():
		return ""
	return "LB1-" + Marshalls.utf8_to_base64(JSON.stringify(checked)).replace("+", "-").replace("/", "_").replace("=", "")

static func decode(raw: String) -> Dictionary:
	var code = raw.strip_edges()
	if not code.begins_with("LB1-") or code.length() > 1000:
		return {}
	var body = code.substr(4)
	for character in body:
		if character not in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-":
			return {}
	body = body.replace("-", "+").replace("_", "/")
	body += "=".repeat((4 - body.length() % 4) % 4)
	var bytes = Marshalls.base64_to_raw(body)
	return clean_card(JSON.parse_string(bytes.get_string_from_utf8()))

static func valid(value: Variant) -> bool:
	if not value is Dictionary or not value.get("lamps") is Array or not value.get("offer") is Dictionary or not value.get("home") is String:
		return false
	if value.get("id") != "" and not id_ok(value.get("id")):
		return false
	if not value.offer.is_empty():
		var offer = clean_card(value.offer)
		if offer.get("type") != "offer" or offer.get("from", {}).get("id") != value.id:
			return false
	var ids = []
	for lamp in value.lamps:
		if not lamp is Dictionary or not id_ok(lamp.get("id")) or lamp.id in ids or lamp.get("source") not in ["friend", "resident"]:
			return false
		if not lamp.get("names") is Array or lamp.names.size() != 2 or not lamp.get("pieces") is Array or lamp.pieces.size() != 2:
			return false
		for index in range(2):
			if not lamp.names[index] is String or lamp.names[index].length() > 12 or not PIECES.has(lamp.pieces[index]):
				return false
		if not lamp.get("reply") is Dictionary or (not lamp.reply.is_empty() and clean_card(lamp.reply).get("type") != "reply"):
			return false
		ids.append(lamp.id)
	return value.home.is_empty() or value.home in ids

static func other_piece(piece):
	return "gear" if piece=="glass" else "glass"

static func act(data: Dictionary, kind: String, args: Dictionary) -> Dictionary:
	var square: Dictionary = data.square
	if square.id.is_empty():
		square.id = Crypto.new().generate_random_bytes(12).hex_encode()
	var topic = "machines" if data.craft > data.nature else "nature" if data.nature > 0 else "stars"
	if kind == "square_resident":
		topic = {"leaf":"nature","gear":"machines","glass":"stars"}[data.echo.core if data.echo.core != "" else data.echo.interest]
	var mode = str(args.get("mode", "player"))
	var theme_piece = {"nature": "leaf", "stars": "glass", "machines": "gear"}
	var piece = theme_piece[topic] if mode == "companion" else str(args.get("piece", "leaf"))
	if mode not in MODES or not PIECES.has(piece):
		return {"ok": false, "text": "请先选择灯材。"}
	var card = {"v": 1, "type": "offer", "id": Crypto.new().generate_random_bytes(12).hex_encode(),
		"from": {"id": square.id, "name": data.name.left(12)}, "topic": topic, "piece": piece, "mode": mode}
	match kind:
		"square_offer":
			if not square.offer.is_empty():
				return {"ok": false, "text": "已有一封邀请在等回信。"}
			if clean_card(card).is_empty():
				return {"ok": false, "text": "当前灵伴名无法制作来信。"}
			square.offer = card
			return {"ok": true, "text": "邀请已写好，由你把来信码交给对方。"}
		"square_cancel":
			square.offer = {}
			return {"ok": true, "text": "已结束本机等待。"}
		"square_resident":
			for lamp in square.lamps:
				if lamp.source == "resident":
					return {"ok": false, "text": "和小灰的灯已经挂在广场了。"}
			_append(square, card, {"from": {"name": "小灰"}, "piece":other_piece(piece)}, "resident", {})
		"square_accept":
			var incoming = decode(str(args.get("code", "")))
			if incoming.is_empty() or incoming.from.id == square.id:
				return {"ok": false, "text": "请使用另一位玩家的完整来信码。"}
			for lamp in square.lamps:
				if lamp.id == incoming.id:
					return {"ok": false, "text": "这盏灯已经挂好了。"}
			if incoming.type == "reply":
				if square.offer.is_empty() or incoming.id != square.offer.id or incoming.topic != square.offer.topic or incoming.to != square.id:
					return {"ok": false, "text": "这封回信与当前邀请不匹配。"}
				_append(square, square.offer, incoming, "friend", {})
				square.offer = {}
			else:
				card.type = "reply"
				card.id = incoming.id
				card.topic = incoming.topic
				card.to = incoming.from.id
				if clean_card(card).is_empty():
					return {"ok": false, "text": "当前灵伴名无法制作回信。"}
				_append(square, incoming, card, "friend", card)
		"square_home":
			if square.lamps.is_empty():
				return {"ok": false, "text": "先合做一盏灯。"}
			square.home = square.lamps.back().id
			return {"ok": true, "text": "合做灯在小屋窗边亮了。"}
		_:
			return {"ok": false, "text": "这个广场行动还未开放。"}
	return {"ok": true, "text": "两份灯材已经留在广场，也可以带回小屋。"}

static func _append(square: Dictionary, offer: Dictionary, reply: Dictionary, source: String, outgoing: Dictionary) -> void:
	square.lamps.append({"id": offer.id, "names": [offer.from.name, reply.from.name],
		"pieces": [offer.piece, reply.piece], "source": source, "reply": outgoing})
