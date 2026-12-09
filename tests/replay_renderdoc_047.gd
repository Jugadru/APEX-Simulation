extends SceneTree
const RendererFixture=preload("res://tests/replay_renderer_fixture_047.gd")
const OUTPUT="user://renderdoc_047_receipt.json"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var target: String=OS.get_environment("APEX_RENDERDOC_TARGET")
	if OS.get_environment("APEX_RENDERDOC_APPROVED")!="1" or OS.get_environment("APEX_RENDERER_BENCH_APPROVED")!="1" or not target in ["1","21","66","285","446"] or FileAccess.file_exists(OUTPUT):
		printerr("RENDERDOC_047_BLOCKED explicit approval, target and unused output required")
		quit(2)
		return
	var fixture=RendererFixture.new()
	root.add_child(fixture)
	var report: Dictionary=await fixture.run_renderer(true,640,int(target))
	if report.has("error"):
		printerr("RENDERDOC_047_BLOCKED ",report.error)
		if report.has("diagnostic"):
			printerr("RENDERDOC_047_FAILURE_RECEIPT ",JSON.stringify(report.diagnostic))
		quit(2)
		return
	var file:=FileAccess.open(OUTPUT,FileAccess.WRITE)
	if file==null:
		printerr("RENDERDOC_047_BLOCKED report open")
		quit(2)
		return
	file.store_string(JSON.stringify(report))
	file.flush()
	var error: Error=file.get_error()
	file.close()
	if error!=OK:
		printerr("RENDERDOC_047_BLOCKED report write")
		quit(2)
		return
	print("RENDERDOC_047_OBSERVED ",JSON.stringify({"inspection":report.inspection,"ticks":report.ticks,"trace_sha256":report.trace_sha256,"frozen_sporting_hash":report.frozen_sporting_hash}))
	quit(0)
