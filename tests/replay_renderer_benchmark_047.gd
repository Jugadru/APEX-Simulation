extends SceneTree
const RendererFixture=preload("res://tests/replay_renderer_fixture_047.gd")
const OUTPUT="user://renderer_047_receipt.json"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if OS.get_environment("APEX_RENDERER_BENCH_APPROVED")!="1" or FileAccess.file_exists(OUTPUT):
		printerr("RENDERER_047_BLOCKED explicit idle approval and unused output required")
		quit(2)
		return
	var fixture=RendererFixture.new()
	root.add_child(fixture)
	var report: Dictionary=await fixture.run_renderer(true,640)
	if report.has("error"):
		printerr("RENDERER_047_BLOCKED ",report.error)
		quit(2)
		return
	var file:=FileAccess.open(OUTPUT,FileAccess.WRITE)
	if file==null:
		printerr("RENDERER_047_BLOCKED report open")
		quit(2)
		return
	file.store_string(JSON.stringify(report))
	file.flush()
	var error: Error=file.get_error()
	file.close()
	if error!=OK:
		printerr("RENDERER_047_BLOCKED report write")
		quit(2)
		return
	print("RENDERER_047_OBSERVED ",JSON.stringify({"ticks":report.ticks,"draws":report.draw_rows.size(),"trace_sha256":report.trace_sha256,"frozen_tick":report.frozen_tick}))
	quit(0)
