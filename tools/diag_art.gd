extends SceneTree
const SD := preload("res://shared/series_data.gd")
func _initialize() -> void:
	print("[DIAG] exists_jpg=", ResourceLoader.exists("res://assets/series/ip_xiyou/art/c1.jpg"))
	print("[DIAG] exists_png=", ResourceLoader.exists("res://assets/series/ip_xiyou/art/c1.png"))
	print("[DIAG] card_art=", SD.card_art("ip_xy_c1"))
	var e: Dictionary = SD.card_entry("ip_xy_c1")
	print("[DIAG] entry art='", str(e.get("art", "")), "' keys=", e.size())
	quit(0)
