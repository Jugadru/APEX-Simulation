extends RefCounted
## Experimental recorder-local position history storage. Never a public archive format.
const MAX_ROWS := 20000
const MAX_CHUNKS := 128
const MAX_RAW := 128 * 1024 * 1024
const MAX_PACKED := 32 * 1024 * 1024
# Additional raw + compressed payload retained only during one export.
const MAX_EXPORT_REUSE_BYTES := 8 * 1024 * 1024
const CODEC := FileAccess.COMPRESSION_ZSTD
const SCALARS := [TYPE_NIL,TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_STRING,TYPE_STRING_NAME]
var _rows: Array[Dictionary] = []
var _chunks: Array[Dictionary] = []
var _raw_total: int = 0
var _packed_total: int = 0

func reset() -> void:
	_rows.clear()
	_chunks.clear()
	_raw_total=0
	_packed_total=0

static func digest(raw: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	return ctx.finish().hex_encode()

func pack(state: Dictionary, tick: int, cursor: int, policy: Dictionary) -> Dictionary:
	var values: Variant = state.telemetry.get("position_history")
	if not values is Array or not values.is_typed() or values.get_typed_builtin()!=TYPE_DICTIONARY:
		return {}
	var old: int = _rows.size()
	if values.size()<old or values.size()>MAX_ROWS or _chunks.size()>=MAX_CHUNKS:
		return {}
	for i in range(old):
		if not values[i].is_read_only() or not is_same(values[i],_rows[i]):
			return {}
	# Validate ALL new records before freezing any of them.
	for i in range(old,values.size()):
		var row: Dictionary=values[i]
		for key in row:
			if typeof(key)!=TYPE_STRING or typeof(row[key]) not in SCALARS:
				return {}
	var tail: Array=values.slice(old)
	var tail_raw: PackedByteArray=var_to_bytes(tail)
	if tail_raw.is_empty() or tail_raw.size()>MAX_RAW-_raw_total:
		return {}
	var tail_packed: PackedByteArray=tail_raw.compress(CODEC)
	if tail_packed.is_empty() or tail_packed.size()>MAX_PACKED-_packed_total:
		return {}
	# Only this newly built property map is edited, not the telemetry object.
	state.telemetry.position_history=values.slice(0,0)
	var raw: PackedByteArray=var_to_bytes(state)
	if raw.is_empty() or raw.size()>MAX_RAW-_raw_total-tail_raw.size():
		return {}
	var packed: PackedByteArray=raw.compress(CODEC)
	if packed.is_empty() or packed.size()>MAX_PACKED-_packed_total-tail_packed.size():
		return {}
	for row in tail:
		row.make_read_only()
	var segment: Dictionary={"start":old,"count":tail.size(),"raw_size":tail_raw.size(),"packed":tail_packed,"sha256":digest(tail_raw)}
	segment.make_read_only()
	_chunks.append(segment)
	_rows.append_array(tail)
	_raw_total+=tail_raw.size()
	_packed_total+=tail_packed.size()
	var chunks: Array=_chunks.duplicate()
	chunks.make_read_only()
	return {"tick":tick,"cursor":cursor,"state_bytes":raw.size(),"packed_state":packed,"policy":policy.duplicate(true),"position_segment_schema":1,"position_count":values.size(),"position_chunks":chunks,"state_sha256":digest(raw)}

static func new_export_decode_cache(budget: int = MAX_EXPORT_REUSE_BYTES) -> Dictionary:
	return {"entries":{},"bytes":0,"budget":clampi(budget,0,MAX_EXPORT_REUSE_BYTES),"hits":0,"misses":0}

# Reuse only already verified bytes for an exactly equal compressed payload.
# Decode fresh typed rows on every reference: exported states never alias.
static func _segment_raw(chunk: Dictionary, reuse: Variant) -> PackedByteArray:
	var size: int=chunk.raw_size
	var sha: Variant=chunk.get("sha256")
	if reuse!=null:
		if typeof(sha)!=TYPE_STRING:
			return PackedByteArray()
		var entry: Dictionary=reuse.entries.get(sha,{})
		if not entry.is_empty() and entry.raw.size()==size and entry.packed==chunk.packed:
			reuse.hits+=1
			return entry.raw
		reuse.misses+=1
	var raw: PackedByteArray=chunk.packed.decompress(size,CODEC)
	if raw.size()!=size or digest(raw)!=sha:
		return PackedByteArray()
	if reuse!=null and not reuse.entries.has(sha):
		var cost: int=raw.size()+chunk.packed.size()
		if reuse.entries.size()<MAX_CHUNKS and cost<=int(reuse.budget)-int(reuse.bytes):
			reuse.entries[sha]={"raw":raw,"packed":chunk.packed}
			reuse.bytes+=cost
	return raw

static func decode(cp: Dictionary, reuse: Variant = null) -> Dictionary:
	if cp.get("position_segment_schema")!=1:
		return {}
	var chunks: Variant=cp.get("position_chunks")
	if not chunks is Array or chunks.is_empty() or chunks.size()>MAX_CHUNKS:
		return {}
	if typeof(cp.get("state_bytes"))!=TYPE_INT or not cp.get("packed_state") is PackedByteArray:
		return {}
	var n: int=cp.state_bytes
	var packed_total: int=cp.packed_state.size()
	if n<=0 or n>MAX_RAW or packed_total<=0 or packed_total>MAX_PACKED:
		return {}
	var raw: PackedByteArray=cp.packed_state.decompress(n,CODEC)
	if raw.size()!=n or digest(raw)!=cp.get("state_sha256"):
		return {}
	var state: Variant=bytes_to_var(raw)
	if not state is Dictionary or not state.get("telemetry") is Dictionary:
		return {}
	var history: Variant=state.telemetry.get("position_history")
	if not history is Array or not history.is_typed() or history.get_typed_builtin()!=TYPE_DICTIONARY or not history.is_empty():
		return {}
	var count: int=0
	for chunk in chunks:
		if not chunk is Dictionary or not chunk.get("packed") is PackedByteArray:
			return {}
		if typeof(chunk.get("start"))!=TYPE_INT or typeof(chunk.get("count"))!=TYPE_INT or typeof(chunk.get("raw_size"))!=TYPE_INT:
			return {}
		var size: int=chunk.raw_size
		var rows: int=chunk.count
		if chunk.start!=count or rows<0 or rows>MAX_ROWS-count or size<=0 or size>MAX_RAW-n:
			return {}
		if chunk.packed.is_empty() or chunk.packed.size()>MAX_PACKED-packed_total:
			return {}
		n+=size
		packed_total+=chunk.packed.size()
		var segment_raw: PackedByteArray=_segment_raw(chunk,reuse)
		if segment_raw.size()!=size:
			return {}
		var decoded: Variant=bytes_to_var(segment_raw)
		if not decoded is Array or not decoded.is_typed() or decoded.get_typed_builtin()!=TYPE_DICTIONARY or decoded.size()!=rows:
			return {}
		history.append_array(decoded)
		count+=rows
	if typeof(cp.get("position_count"))!=TYPE_INT or count!=cp.position_count:
		return {}
	return state
