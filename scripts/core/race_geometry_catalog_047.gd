extends RefCounted
## Experimental exact-byte catalog. No runtime network and no player data.
const SOURCE_GAME_SHA := "e15efce341fb417a499a97a4d7eba77891f6f152"
const PATH := "res://data/sporting_geometry_catalog_047.json"
const SAMPLES := 256
const MAX_CATALOG_BYTES := 262144
static var _catalog: Dictionary = {}

static func digest(raw: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	return ctx.finish().hex_encode()

static func load_profile(track: Dictionary) -> Dictionary:
	if _catalog.is_empty():
		var file := FileAccess.open(PATH,FileAccess.READ)
		if file == null or file.get_length() <= 0 or file.get_length() > MAX_CATALOG_BYTES:
			return {}
		var decoded: Variant = JSON.parse_string(file.get_as_text())
		if not decoded is Dictionary or decoded.get("schema") != 1 or decoded.get("source_game_sha") != SOURCE_GAME_SHA or not decoded.get("profiles") is Dictionary or decoded.profiles.size()!=20:
			return {}
		_catalog = decoded
	var code: String = str(track.get("code",""))
	var row: Variant = _catalog.profiles.get(code)
	if not row is Dictionary or row.get("track")!=code or not track.get("points") is Array:
		return {}
	if digest(var_to_bytes(track.points))!=str(row.get("points_sha256","")):
		return {}
	var raw := Marshalls.base64_to_raw(str(row.get("base64","")))
	if raw.is_empty() or raw.size()>65536 or raw.size()!=int(row.get("bytes",-1)) or digest(raw)!=str(row.get("profile_sha256","")):
		return {}
	var profile: Variant = bytes_to_var(raw)
	if not profile is Dictionary or not profile.has_all(["corners","lanes","loads","mean"]) or not profile.corners is Array or not profile.lanes is PackedFloat64Array or not profile.loads is PackedFloat64Array:
		return {}
	if profile.lanes.size()!=SAMPLES or profile.loads.size()!=SAMPLES or profile.corners.size()!=int(row.get("corners",-1)) or not is_finite(float(profile.mean)):
		return {}
	for i in range(SAMPLES):
		if not is_finite(profile.lanes[i]) or not is_finite(profile.loads[i]):
			return {}
	if digest(var_to_bytes(profile))!=str(row.profile_sha256):
		return {}
	return profile
