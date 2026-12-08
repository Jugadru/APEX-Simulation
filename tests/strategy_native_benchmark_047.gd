extends SceneTree
const NativeFixture=preload("res://tests/strategy_native_fixture_047.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var variant: String=OS.get_environment("APEX_STRATEGY_BENCH_VARIANT")
	var profiler: String=OS.get_environment("APEX_STRATEGY_BENCH_PROFILE")
	var path: String=OS.get_environment("APEX_STRATEGY_BENCH_OUTPUT")
	if OS.get_environment("APEX_STRATEGY_BENCH_APPROVED")!="1" or not variant in ["control","compact","adaptive"] or not profiler in ["0","1"] or not path.begins_with("user://strategy_047_") or not path.ends_with(".json") or path.contains("..") or FileAccess.file_exists(path):
		printerr("STRATEGY_NATIVE_047_BLOCKED explicit options and unused output required")
		quit(2)
		return
	var fixture=NativeFixture.new()
	root.add_child(fixture)
	var report: Dictionary=await fixture.run(variant,true,profiler=="1",640)
	if report.has("error"):
		printerr("STRATEGY_NATIVE_047_BLOCKED ",report.error)
		quit(2)
		return
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:
		printerr("STRATEGY_NATIVE_047_BLOCKED report open")
		quit(2)
		return
	file.store_string(JSON.stringify(report))
	file.flush()
	var error: Error=file.get_error()
	file.close()
	if error!=OK:
		printerr("STRATEGY_NATIVE_047_BLOCKED report write")
		quit(2)
		return
	print("STRATEGY_NATIVE_047_OBSERVED ",JSON.stringify({"variant":variant,"profile":profiler,"observed_ticks":report.observed_ticks,"exact_endpoint":report.exact_endpoint,"frames":report.frames.size(),"sync_mismatches":report.sync_mismatches,"full_race":false}))
	quit(0)
