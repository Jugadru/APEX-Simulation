extends SceneTree
## Adapter for the existing no-argument FAST runner. The Python harness invokes
## the unchanged native confirmation and active-stress fixtures and oracles.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var python: String=OS.get_environment("APEX_E144_PYTHON")
	if python.is_empty(): python="python3"
	var args=PackedStringArray([ProjectSettings.globalize_path("res://tools/research/run_e144_contract_ci.py"),OS.get_executable_path()])
	var report_dir: String=OS.get_environment("APEX_E144_REPORT_DIR")
	if not report_dir.is_empty(): args.append(report_dir)
	var output: Array=[]
	var status: int=OS.execute(python,args,output,true)
	var log: String=str(output[0]) if not output.is_empty() else ""
	print(log)
	if status!=0 or not log.split("\n").has("E144_CONTRACT_CI_PASS"):
		printerr("E144 contract integration failed: ",status)
		quit(1)
		return
	print("REGIME_CONTRACT_DIRECT_E144_CI_PASS")
	quit(0)
