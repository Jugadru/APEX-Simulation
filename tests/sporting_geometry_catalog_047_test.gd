extends SceneTree
# External candidate harness for a disposable checkout of game SHA e15efce341fb417a499a97a4d7eba77891f6f152.
# Drive the actual main scene, never call RaceEngine.step or replace its scheduler.
const Fixture = preload("res://tests/motion_fixture_09173.gd")
const Codec = preload("res://scripts/core/race_state_codec_0660.gd")
const Line047 = preload("res://scripts/core/race_racing_line_091710.gd")
const Catalog047 = preload("res://scripts/core/race_geometry_catalog_047.gd")
const EXPECTED_PREFIX := ["8628167f90fe29794549986b0263c375130e9fab9b9dab2cbaffae267bfb0463","aa7644a5001cfd6db6b809d9b1a09144493a0fd7c4aa7a501bb530ce489e0d85","f4b16680d49b707ba35b3b53f03daa4893687ff4abcda2b90b239f699bbbd2a7","2d363de008bb2f80e5d45f7e8d1d2b1cdf7de47d90cf92e0f8ffc61dc6236dc9","f44655281fe3d22b2f51105d3455152763c8c5e57f657d6911fe5d9a7f909126","068f9ca47777e22658720bbd28aeba3e8511f72a2a24d5b7da0fc0325b9def68","6667b3a9a10c84cd109f59881ef53c021e88a955e34577189d3d3f67e47641b9","e180b069632e576a9bee0eb42faabe8efb181091c5d76acdf76d5c873b0135f5","3b91a590173baa41b6954719277c84fef546f62779b208c07e250c1f200fca10","0e770f39fab9ca9f604aa14c5f76e90505e8004015715b3de317f1230b43610e","8edf75e4c89de59258b61d761997bafe9e25856f308cea37703e2f9e4f0b8ba9","477ac76bf4546ad21b45286236c2f9824b777354caec5ff5939b77e17ce6b119","80e34449ed565d5b4ed18d400446acbec7fe9448b5acee4cdfcd65b7742feaab","b48d6b14568e8b62f289137fbcb47eca410749a3e71b2e414ee33d6672260436","59bcf727a40e5fe34df401fe0a48e7d10c7462eae88e8436b3b7f2aa79314e4f","d6fcecd4d3acab428fd7818163a4bee638b8e96ea3eefeca9c29c2d632bf6301","2b1f788a354af3cac12b3e09b897ff51e895e4aedf7ab5cbc72740515505512e","42ed76c1506926fca7d32d1a9c7002f0ae0b6da78b25b7e43b674501ba39ca18","692608803036a9a29fb999724fac0785e8de77d589e6f37aad3ceaf89eb0ac25","a378aa53739954c4ef74cb99ba4d474b863d2025ca3111ed2ec30dd06eb302ae","9a7ec819bc41acd3780ed34c74c1b32cf2bb9ae80a1dbbcbe9c22e37261df7aa","f05c49a39d6a2705cd799d3a38b8928b97d767786d2e7fceafa2f5d3aded14b9","6596d540e85e0d8b6ef913768ced376a127a3a121380b4d886d8431e786369aa","c0b8e10a13536eb82408f95fb0fe66ba45e793376a95bc7e171b051519b12bcc","af80e22de8d0eb87c08e8e27b5aca0da0ce85f264f8c28855195a8a635179da4","a23c8d10929cc8b19f792b6e2b65097a05075ad4fec3b28aa75688433cb47da1","efacd3ffdeba71be152611f8e4f2b286a1a1dbb37731b5649ebeee37afd57bf3","43b98ff8b82f3a52504e5c71aca19e050f419ac4a2a2092c173049453f1ee673","cf0c7c3febc300781755f7b0406b8093384caa5054c5edcd3b53e74122dde55f","f211cc4c787d59218eb1b9507a072c118f3eaa02623b3c1b6dfc538294134cc4","6ec318bb13c9cbae1e1d836be7eabc9c44150f264cecbaa7bc6bea5131245af3","3dcd379eaac5a822d86d5e70eef6f93c3fb1f3862a7141adc17350c825a1c760","3d7f15041bb78af2d73500f371da832586e75682242550ccb20043b648997d6b","0af1b3de9baf538dc76236b49140a95da761dd2ec29e12022670764bc9881424","95a1454d5af0031d5277f8e3667d14e04201e8b52173130699435901ed4dcae0","a38cbec244ad19c51768906ad7f1a71dfd05b48f5cb5d04dcfabcf7031c922e5","d52643d9880840dc6997aeef40ee76c7226dd339ce62bbf90f1ecd6303be5f1d","c8c6fa7088b266540bf4aa35d62bbab453387d732cbb114f4268950dce1997b1","e584399c99eb6e3614dd6655c86d41f950d8fa0cb0b1c0df0b1706262fc3c37c","27dfd63c9556b7465661b237536e8eace7eb03f3110971b6733587033025ebed","e0b28bd95cff126733ab98548b6acf8e3f841799c01cc4139f29983be13f43c9","672b5096556dbd2dd559908304f6e8ca4f092f355581ee2c25de1dd361787fa9","9a5bd39f075bd90778e047fec6afb0e2d6a387339cb7f7cbcadfbd1553078e24","7df3b9df762f9a0a07630deebfd13201e237f5047c3aa5eb29258abbec8898a7","e0cfbf728ed65cbdbdac4fe55da00a07efc2b998bd509f03568cdb411117286c","d333bdb5af38f82ace7578d8cd6c164ba7d28bc68aaa9f937cbc8930d4b35219","7b6989a02ef7fee59c039a112dcecc0c75ec96fc4bc0f8af85f27d79c1ad467b","2f04d6f3640275cc3816c6d5504f3a663e680eb6642342dcd56da200a71f1773","7fb5ad32ee780c89ba84e1815f14247f5258832fc00cd85c3f187095bf4a8816","4b089c9ee75ef25f280d1b6729d10e8c6be701811185bd3f2e98976c514a6240","ef0283d9cc54fbb04affb8512081918b74ea5b6f17c71adf1e15ce4f8ddba13b","4eeab3562d53722dd4b6ba7a764cec3bc3d0ead4b5b1c2c75d76ebee16e0e07a","8240e2d361f940379343abca0c842815f04e36cf577604b367ed9053643cdae8","4e25c2b0a1d0bd8b9f1169a1ad1b83febede4b9458034cb046b95969713d3d23","ecc4f661baf88d5e9b5530068020ef24e1963fd2e99dd7df3606331d53aa941a","9f6dfb91eecab7fd2eba4c6a6bf44351c3382ebc471c57f5d4df22d8346af871","032102dfd44c5f3f5467a9125f698e24ed5128b3350d9f3c71029c938f384213","11a253e648796142e7927432609fc9d44b7bba39cb7559b535541eb243e40589","793f763d61c4c9a5e50aacf5b979ce28e19953fcf4cb4f03ae789eac99346e43","64585074c4888c162f35fab2054ac8ab9f8b5873e36e1b26906450fc50466a26","0c6ef0b6890caa9b800de3c943ca429aeb4a047bf1b9557f01e342f048cc7ef0","6ba829cc7f4b83bda037af3f35ea3a544d403c763155ab02ff83447d721e2f75","aa1579f19d2c3aac2b6be3d2051148975b49f1d7e7c65e4bb7f5adc5273d0c53","0a7eb1d5930f776faf7b99adf7a35773e53c876335041e57121c7a6d6e0a1fd5","47fafdb3e76d618bb4951f47a977bce4eba904a373c9baa8cff665ccf8212e4b","23fac644437c4d3354e9eabf865c34fe3e3b463b611ed5d7ad8df700dd1ade35","27bf16f161e04e3fd4a06ac322cc8399bc7fc13a3ab40de90c089101b483239f","ed4a80363048e974b058f48005758fcad9497ea561cd81ec564e236006a9fd4c","6e3d76f57007b9a6eec8d145bd5ea0899790371f33bc8e9a8ee01276ae4b50e1","5d0e663b07edb929200a94bec6243a84671651ce95de6614b22921b1033cdb19","f2e7021e90a8d15525c464a53eb536c5ab10a0976ece979f758765c25a1c98c1","906024257ef50b6d5990afb549ebc3e0e8b00636f621ef547df4097f15a62bf5","5bd7c7c5f94c5db7199dca9618c7d2e8653e654dc467e0044a757af312421821","99c41b8b70e6c623ede6c0f14ec12343511354084a0264f8b989b1ad2444a0e1","6b6f57b82157374a5bb48fa33e6bd82a506f6b9cdea3191eb4b72325778b8134","1e326420bdf2dc89e9dcb7fa273b6a6a58063483bba5c1d68ab234a977acfb22","525a6fcb2402387c5d7e6841bdeb2fca50c950146387c12ce230d8e9c89ec732","712d726446c0fa3e1271f77b6ed5186156534a27f15c18fbe5574d4d740463dc","fb04e2ce4d51b91da2108d3889cab68dfd481d18167eeb9c3af98d8163ed1220","99eb7a9b78fb5e2810fc17948f453b195b264d0dcb782106b49c66c7a079cd1f","f441a649ee977dc6b4ed8491ede35b41145987798b7e14640f06ae1b1507646e","502de15ac7b115430041b14ed78c3fc025fc809216e732016db3f1a56b08363e","6811822da8ace6508c9834472af01f953777302089f4a663da5553a928fdb927","25b1626573a4d06ee46135aef847f56360373dc2086f6add3840d57822516269","7e197870a332a7d5e604d329c422a7f5baeade488a0be72e1e1fd9c4440e3fc6","f400a5f85df91023d3e3bf6bb8ab52ea5035e6f43f9e15aab32f2ec625ef429b","9e3f1168429a6280d6b702398b77853baa5b1993ec4774b88d542043487811c1","99324c8849bafef0ce68861e1ebdb0249c0f7dcd60c21e52b31ec034674dcff6","33e2c6a272759ac6f11db30e7b87ace672ed914253887490783050c2a3d9623d","fbf3ce6a786f33940187238742d9dac3e4b2a9dc416e7195101901f987492c1b","4fbb85eca310fd0fa8f57e63aac02fdcaa3e6f7d2ef06f17e4ce4cdd84074513","18cf891e3a50563b4eddbfba5dcdd9a0778a4c3365a7c1360b10b953313327e2","85d0d5a69e02aef6175d64b22bcdab01b4ae8220e750865d7a9b2626cf16d02c","1a0e658d85b8c8317752d9e5d99d5276fcda559e84d6764b5a7c219a5778aeb6","b023a82eb928c6afcf154ece38ceb9bf0a8b9be4f2e2f303b4ee42c8bc436884","2dfd667f75b34da042a24f1813007a1df5b24f8ce2353e829620d3c3519cc2b1","0a87c9b52d17acb2e559c2a3c02ca5a37f947a67f8bd857964fb84b8587b53bb","cbb3174e835055f3e2da56dbc84312e1d866266f8f8277bf77b83fa170620b42","d1d9c043a96a8ce5382cae4cabd64a61e444c74faef419709583852716145f3a","5fae80581d6048b2da0fd771d781265453d838f9335a51b99fd1c0befa1f902d","b41dcc0d87b3bc4588b4bd5903b4f1db6a3d4e19286a536381bf712a6ea5f41c","cf147429aad6bed3c8409921e0b4393de150276698a21bb453605757778a45e6","578dae3321f1557a179e8e152067031aef95ccd8fe86f954988c19f5c69a38c1","3f94cd08b0dae7ac2b75bf2a521b01a6b2c849c663bab02eb7e7ed177e870598","1505ecacc6ef22e8b5f2634b3e4f7b69d3b0057c08e8ba4397cae76e6d3c7d5d","b210000bab1cbf1c3ea109246d2a0a640b5865b3dfe463fef27063c54c5c031e","c87ad063baf02f79c4904734c65347d255ca04542a73533af3d11ecd0b181e5e","1b85c35ae03c73be3c8b4ffe31efee7b7ff827f7fdddb0ed5d0a92e407214177","b3ddb5a02b4c05e56f32f3bbf8b77c2f384f1e951c421834de5ce9b7c17c8033","124905be0bc263d41e2c462c56b1b12ada74d1beb4b6dbc3bd932085e707221a","1e944117be275082922530aa343ece9c9960c9cda9789387a6531231cdffd6e1","826f20988348740fb396cf1802d50175bae59322a83de038e13c9cd986c3a8f1","6fb8431757fad2fd004e8b1e617f8a1e09ff56deebec45a52f91754da8e07191","5b05e33227355cc04eaebf0ab4e7ee390942791578746dba38488b6bc5ae71c2","bf06ccda4e1ea65fd22e29245364be0148ecbef1694d2b396fc9d3a14104b436","b6a83108b0030ab19d8575c5ee8d97f8f2c95ad3f351f35a44d86e33d29799b2","8174f67877b85aa4bf681b0dfc3d1da28d1fb54df013b36b867d690fe23d20ed","1712b762311c18c528b658cb8bb76b1cb3498e023e80ac9244fac264aa7869ac","34dfe6906b8f9c08117565b7367ab646f1704e47c72efbb92d9b300c385fdc5d","97e1c27b8ed69d4ea47aa85a16e3701114c51105e18ccc18c0dca77493540c35","1e7bbac30e8d5ea5da5b038c936412383a5c49a02f6bdfa030f93de31a68d495","83206cf1ea9b01122234e1c106ee5ac5f7e4f8e1fc90186d8c4968e7f8d062f0","45dd6b120c65e482f1a8b7552834240143e28c2aef6becc267642df645a5e020","c7ff1ee58eb64aa291ea3bfdffb461c483dd5ec4d782a44aa0a7558e217a7923","35146bc9665cd6fef1fbcb92cdd7662e19da0cd6dc0ac2203315b593fd1dfe23","af2a4c9020b9f3c0323da0955d1aa51399486b1a5c31c74790f8fd0c3d280c33","110cea117712cd71d49c69d8b0d172d03ebd728c7f268c6caada862882d663d0","80e511eb32916023a999940175498ec4f64eea82690494eb2a7258a5ae48e605","1191db97791990cb575d30983ddf0b99b650002846de5f0afd9caeeb18d71d93","5c9ead47550dddbdb5d8f6fec888942f05d0e350b6042df27f28875d5d3c478e","7486a3ad48a07e41f35522d7c4e2d100c1afbc65d327f72d26795fd1a615a325","b7fe4157be00a46c7a300988b3160f506028d73996dafc3b5872fa14dbe9f7e4","653c22c13417596c4b5a2c56b501b2792376e2cd7db64a317e4282827aee8364","b25eda9e7fc0c070c0196006db110fde78d83453b1755ad442947bf34bc63b42","1830b8abb8fce2593941a2dd337f2f80c985df619261b7829b05068da3bcefa7","5d7dfd2063dc40bfee34e898d9676c73256a61fd2d24b3268eeb3c694eaa4f8e","42fe8d90385c40dd5d9fb4d916a990355560b059176e5b1ff54e11078067d7d1","fcd8102b1ab82f2fdd0fa8fbb0dcdeec3315225d64004c176f664af3142aa7ce","66c58710890f2c8e1cc80d8253ac9456d72b5877a64271ecaebb1274a93683ce","51a1bcc5eba54fc1878918fd2cbb8203d76608c443b6582aea242ce8ebffe1b9","0eac8cbc34ff1ae6d6a9857907ecc253460fe976f1412bacbdac8b7f5344fa1b","3279c2515457047eb2f2e728c06b7429cf6f1b0962734199520c80a01e7088a2","c512ac405620666043666734e67d0cc4023689f49bc850300a71d39937dacbce","26ad02b88f95653d7b2dcc36cd74346f784c015a99688234f868b5e40d9062b3"]
const MAX_FRAMES := 500000
const MAX_TICKS := 100000
const MAX_WALL_USEC := 3600000000
const OUTPUT := "user://apex_full_race_monza.json"
var host
var active := false
var render := false
var frame_rows: Array = []
var previous_usec: int = 0
var overflow := false
var first_tick: int = -1
var memory_samples: Array = []
var next_memory_usec: int = 0
var race_start_usec: int = 0
var sync_checked: int = 0
var sync_mismatches: int = 0
var world_draw_frames: int = 0
var process_start_ticks: int = -1
var race_start_uptime_ms: int = -1

func proc_start_ticks() -> int:
	var file := FileAccess.open("/proc/self/stat",FileAccess.READ)
	if file == null: return -1
	var line := file.get_line()
	var fields := line.substr(line.rfind(")")+2).split(" ",false)
	return int(fields[19]) if fields.size()>19 and fields[19].is_valid_int() else -1

func uptime_ms() -> int:
	var file := FileAccess.open("/proc/uptime",FileAccess.READ)
	if file == null: return -1
	var fields := file.get_line().split(" ",false)
	return int(round(float(fields[0])*1000.0)) if fields.size()>0 and fields[0].is_valid_float() else -1

func memory_sample(now: int) -> void:
	if memory_samples.size() >= 3602: return
	var file := FileAccess.open("/proc/self/status",FileAccess.READ)
	var rss := -1
	var hwm := -1
	if file != null:
		for i in range(512):
			if file.eof_reached(): break
			var line := file.get_line()
			if line.begins_with("VmRSS:") or line.begins_with("VmHWM:"):
				var fields := line.replace("\t"," ").split(" ",false)
				if fields.size()==3 and fields[1].is_valid_int() and fields[2]=="kB":
					if fields[0]=="VmRSS:": rss=int(fields[1])
					else: hwm=int(fields[1])
	memory_samples.append({"elapsed_usec":now-race_start_usec,"rss_kib":rss,"hwm_kib":hwm,
		"engine_video_memory_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)})
	next_memory_usec=now+1000000

func sync_sample(tick: int) -> void:
	if tick<1: return
	sync_checked+=1
	var ok: bool = host.presentation_race==host.race and host.presented_3d_active and host.presented_3d_revision==host.presentation.revision
	var completed: Dictionary = host.presentation.completed_targets
	var live: Dictionary = host.world_view.live_cars
	ok = ok and completed.size()==host.race.cars.size() and live.size()==host.race.cars.size()
	for car in host.race.cars:
		var id: int = int(car.id)
		if not completed.has(id) or not live.has(id):
			ok=false
			continue
		var target: Dictionary = completed[id]
		ok = ok and float(target.progress)==float(car.progress) and target.lane==car.get("race_lane") and str(target.stage)==str(car.get("pit_stage","none")) and bool(target.finished)==bool(car.get("finished",false))
	if not ok: sync_mismatches+=1

func _initialize() -> void:
	call_deferred("run")

func fail(reason: String) -> void:
	active = false
	printerr("APEX_FULL_RACE_BLOCKED ", reason)
	quit(2)

func post_draw() -> void:
	if not active: return
	var now := Time.get_ticks_usec()
	var tick: int = host.replay_session.tick
	sync_sample(tick)
	if host.world_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)>0:
		world_draw_frames+=1
	if now>=next_memory_usec: memory_sample(now)
	if first_tick < 0: first_tick = tick
	if previous_usec > 0:
		if frame_rows.size() >= MAX_FRAMES:
			overflow = true
			active = false
			return
		var draws: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		frame_rows.append([now-previous_usec,tick,draws])
	previous_usec = now

func run() -> void:
	var season: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	if not season is Dictionary or season.tracks.size()!=20:
		fail("experiment default or season")
		return
	for track in season.tracks:
		var exact: Dictionary = Catalog047.load_profile(track)
		if exact.is_empty():
			fail("catalog profile "+str(track.code))
			return
		var pristine_hash: String = Codec.digest(exact)
		exact.lanes[0]=12345.0
		if Codec.digest(Catalog047.load_profile(track))!=pristine_hash:
			fail("profile shared state")
			return
		var modified: Dictionary = track.duplicate(true)
		modified.points[0][0]=float(modified.points[0][0])+0.01
		if not Catalog047.load_profile(modified).is_empty():
			fail("changed geometry accepted")
			return
	var mode := "headless"
	var render_smoke := mode == "render_smoke"
	var smoke := mode == "smoke" or render_smoke
	if mode != "headless":
		fail("explicit operator mode and approval required")
		return
	render = mode == "render" or render_smoke
	if render == (DisplayServer.get_name().to_lower() == "headless") or FileAccess.file_exists(OUTPUT):
		fail("wrong display or existing report")
		return
	var version := Engine.get_version_info()
	if int(version.major) != 4 or int(version.minor) != 7 or int(version.patch) != 2:
		fail("Godot 4.7.2 required")
		return
	host = load("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	for i in range(5): await process_frame
	host.set_process(false)
	Fixture.configure(host,"stock",660)
	var found := false
	for i in range(host.season_tracks.size()):
		if str(host.season_tracks[i].code) == "ITA":
			host.selected_track_index = i
			found = true
			break
	if not found:
		fail("Monza not found")
		return
	host.replay_recording_enabled = true
	host._start_race()
	if not Fixture.matches(host,"stock",660) or host.race.lap_count != 53 or host.replay_session == null:
		fail("fixture mismatch")
		return
	host._change_speed(5)
	host._change_visual_setting(2)
	var session = host.replay_session
	var legacy_initial: Dictionary=session.checkpoint()
	var legacy_profile: String=Codec.digest(host.race.racing_line_profile)
	if not session.enable_catalog_geometry_047() or session.enable_catalog_geometry_047():
		fail("session geometry opt-in")
		return
	var native_restored=Codec.restore(legacy_initial.state)
	if native_restored==null or Codec.digest(native_restored.racing_line_profile)!=legacy_profile:
		fail("legacy default profile changed")
		return
	if session.experimental_position_segments:
		fail("segment default changed")
		return
	session.experimental_position_segments=true
	var player: Array = host.race.player_cars()
	var compound: String = host.race.available_pit_compounds()[0]
	for car in player:
		if not session.enqueue("order_pit",[int(car.id),compound],3):
			fail("command enqueue failed")
			return
	var initial_hash: String = Codec.sporting_hash(host.race,session.policy)
	var command_hash: String = JSON.stringify(session.commands).sha256_text()
	for i in range(5): await process_frame
	if host.render_mode != 1 or not host.world_container.is_visible_in_tree() or (render and root.size != Vector2i(1920,1080)):
		fail("3D or exact viewport unavailable")
		return
	if render_smoke:
		var adapter_lower := RenderingServer.get_video_adapter_name().to_lower()
		if RenderingServer.get_current_rendering_method()!="forward_plus" or not ("llvmpipe" in adapter_lower or "lavapipe" in adapter_lower):
			fail("software Forward+ renderer not confirmed")
			return
	if render: RenderingServer.frame_post_draw.connect(post_draw)
	process_start_ticks=proc_start_ticks()
	race_start_uptime_ms=uptime_ms()
	var start := Time.get_ticks_usec()
	race_start_usec=start
	next_memory_usec=start
	memory_sample(start)
	active = render
	host.race.running = true
	host.set_process(true)
	while not host.race.finished:
		await process_frame
		if not render and Time.get_ticks_usec()>=next_memory_usec: memory_sample(Time.get_ticks_usec())
		if Time.get_ticks_usec()-start > MAX_WALL_USEC or session.tick >= MAX_TICKS or overflow or not session.error.is_empty():
			fail("bounded window or replay failure")
			return
		if host.replay_session != session or host.render_mode != 1 or not host.world_container.is_visible_in_tree() or host.sim_speed != 32.0 or not host.game_root.visible:
			# Preserve all five original guards; record the first failing state only.
			printerr("APEX_FULL_RACE_PRESENTATION_DIAGNOSTIC ",JSON.stringify({
				"expected_tick":session.tick,"elapsed_usec":Time.get_ticks_usec()-start,
				"same_session":host.replay_session==session,
				"session_tick":host.replay_session.tick if host.replay_session!=null else -1,
				"render_mode":host.render_mode,"visual_setting":host.visual_setting,
				"world_visible":host.world_container.is_visible_in_tree(),
				"world_local_visible":host.world_container.visible,
				"sim_speed":host.sim_speed,"game_visible":host.game_root.visible,
				"game_visible_in_tree":host.game_root.is_visible_in_tree(),
				"visual_picker":host.visual_picker.selected if host.visual_picker!=null else -1,
				"speed_picker":host.speed_picker.selected if host.speed_picker!=null else -1,
				"viewport":[root.size.x,root.size.y],"window_focused":root.has_focus(),
				"running":host.race.running,"finished":host.race.finished,
				"draw_intervals":frame_rows.size(),"sync_checked":sync_checked,
				"sync_mismatches":sync_mismatches}))
			fail("presentation or session changed")
			return
		if not host.race.running and not host.race.finished:
			fail("race stopped prematurely")
			return
		if render and root.size != Vector2i(1920,1080):
			fail("viewport changed")
			return
		if session.tick >= 640:
			host.set_process(false)
			active=false
			if Array(session.hashes).slice(0,144)!=EXPECTED_PREFIX or session.hashes.size()!=session.tick or session.cursor!=2:
				fail("candidate prefix")
				return
			if Codec.digest(host.race.racing_line_profile)!="19973693316d3a3f131efcb3ca57cd46ec6b68d9dfb616a3245572c45c969429":
				fail("candidate profile")
				return
			var anchors: Array = []
			for cp in session.checkpoints:
				anchors.append(int(cp.tick))
			if anchors != [0,300,600]:
				fail("candidate checkpoints")
				return
			for cp in session.checkpoints:
				if int(cp.tick)>0 and (cp.get("position_segment_schema")!=1 or session._checkpoint_state(cp).is_empty()):
					fail("combined checkpoint representation")
					return
			var archive: Dictionary=session.export_data()
			if session.experimental_export_decode_reuse:
				fail("export decode reuse default")
				return
			session.experimental_export_decode_reuse=true
			if var_to_bytes(session.export_data())!=var_to_bytes(archive):
				fail("canonical export reuse bytes")
				return
			if archive.get("format")!=session.GEOMETRY_ARCHIVE_FORMAT_047 or archive.get("geometry_profile_sha256")!="19973693316d3a3f131efcb3ca57cd46ec6b68d9dfb616a3245572c45c969429":
				fail("canonical archive identity")
				return
			var corrupt: Dictionary=archive.duplicate(true)
			corrupt.geometry_profile_sha256="0".repeat(64)
			if session.get_script().new().load_data(corrupt):
				fail("incorrect profile accepted")
				return
			corrupt=archive.duplicate(true)
			corrupt.erase("geometry_profile_sha256")
			if session.get_script().new().load_data(corrupt):
				fail("missing profile accepted")
				return
			corrupt=archive.duplicate(true)
			corrupt.format="APEX_REPLAY_0660"
			if session.get_script().new().load_data(corrupt):
				fail("ambiguous legacy archive accepted")
				return
			var legacy_session=session.get_script().new()
			legacy_session.attach(Codec.restore(legacy_initial.state))
			if legacy_session.export_data().get("format")!="APEX_REPLAY_0660" or legacy_session.export_data().has("geometry_profile_sha256"):
				fail("legacy schema changed")
				return
			legacy_session.commands=session.commands.duplicate(true)
			for i in range(144):
				if not legacy_session.step_tick():
					fail("legacy tick")
					return
			var legacy_archive: Dictionary=legacy_session.export_data()
			var mixed=session.get_script().new()
			if not mixed.load_data(archive) or not mixed.seek(121):
				fail("mixed canonical first")
				return
			if not mixed.load_data(legacy_archive) or not mixed.seek(144) or Codec.digest(mixed.race.racing_line_profile)!=legacy_profile or Codec.sporting_hash(mixed.race,mixed.policy)!=legacy_session.hashes[-1]:
				fail("mixed legacy seek")
				return
			if not mixed.load_live_session(session) or not mixed.seek(601) or Codec.digest(mixed.race.racing_line_profile)!=archive.geometry_profile_sha256:
				fail("mixed canonical fork")
				return
			var path := "user://sporting_geometry_catalog_047_test.replay"
			if FileAccess.file_exists(path) or not session.save_file(path):
				fail("candidate replay save")
				return
			var replay = session.get_script().new()
			if not replay.load_file(path):
				fail("candidate replay import")
				return
			if replay.experimental_hot_seek_encoding:
				fail("hot seek encoding default")
				return
			replay.experimental_hot_seek_encoding=true
			for target in [299,301,599,601,121,640]:
				if not replay.seek(target) or replay.tick!=target or Codec.sporting_hash(replay.race,replay.policy)!=session.hashes[target-1] or Codec.digest(replay.race.racing_line_profile)!="19973693316d3a3f131efcb3ca57cd46ec6b68d9dfb616a3245572c45c969429":
					fail("candidate replay seek "+str(target))
					return
				if target not in anchors:
					var actual_hot: Dictionary=replay.hot_seek_checkpoints[-1].duplicate()
					actual_hot.erase("audit")
					if var_to_bytes(actual_hot)!=var_to_bytes(replay._packed_checkpoint(replay.checkpoint())):
						fail("canonical hot seek encoding bytes")
						return
			print("SPORTING_GEOMETRY_047_PASS ",JSON.stringify({"profiles":20,"official_prefix":144,"ticks":session.tick,"checkpoints":anchors,"seeks":6,"experimental_only":true,"mixed_session_restore":true,"negative_archive_controls":3,"combined_segment_storage":true}))
			quit(0)
			return
		if smoke:
			if Time.get_ticks_usec()-start > (90000000 if render_smoke else 30000000) or (render_smoke and session.tick>128):
				fail("native smoke deadline or tick bound")
				return
			if session.tick >= 8 and (not render_smoke or frame_rows.size()>=3):
				host.set_process(false)
				if host.race.finished or session.hashes.size()!=session.tick or session.cursor!=2 or session.commands.size()!=2:
					fail("native smoke sporting trace or command coverage")
					return
				active=false
				if not render_smoke: sync_sample(session.tick)
				var ended_smoke := Time.get_ticks_usec()
				memory_sample(ended_smoke)
				var sample: Dictionary = memory_samples[-1]
				if sync_checked<1 or (not render_smoke and sync_checked!=1) or sync_mismatches!=0 or process_start_ticks<=0 or race_start_uptime_ms<0 or int(sample.rss_kib)<=0 or int(sample.hwm_kib)<int(sample.rss_kib):
					fail("native smoke presentation handoff or process counters")
					return
				if render_smoke:
					if world_draw_frames!=frame_rows.size()+1:
						fail("software world viewport draw coverage")
						return
					for row in frame_rows:
						if int(row[0])<=0 or int(row[2])<=0:
							fail("software frame counters")
							return
				# The short smoke never writes a full race receipt.
				var marker := "APEX_FULL_RACE_RENDER_SMOKE_PASS " if render_smoke else "APEX_FULL_RACE_NATIVE_SMOKE_PASS "
				print(marker,JSON.stringify({"ticks":session.tick,"cars":host.race.cars.size(),"laps":host.race.lap_count,"commands_consumed":session.cursor,"hashes":session.hashes.size(),"handoff_checked":true,"rss_observed":true,"full_race":false,"physical_gpu":false,
					"initial_hash":initial_hash,"command_hash":command_hash,"prefix_hashes":Array(session.hashes).slice(0,8),
					"frame_intervals":frame_rows.size(),"world_draw_frames":world_draw_frames,"sync_checked":sync_checked,"sync_mismatches":sync_mismatches,
					"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),"viewport":[root.size.x,root.size.y]}))
				quit(0)
				return
	active = false
	var ended := Time.get_ticks_usec()
	var elapsed := ended-start
	if memory_samples[-1].elapsed_usec != elapsed: memory_sample(ended)
	var end_uptime_ms := uptime_ms()
	host.set_process(false)
	if session.hashes.size() != session.tick or session.tick == 0:
		fail("incomplete hash sequence")
		return
	# RaceEngine can terminate when every car retires; that is not a 53-lap benchmark.
	var actual_finishers := 0
	var full_distance_finishers := 0
	var max_completed_laps := 0
	for car in host.race.cars:
		if bool(car.get("finished",false)) and float(car.get("finish_time",-1.0))>=0.0 and not bool(car.get("classified_no_finish",false)) and not bool(car.get("fuel_dnf_0701",false)):
			actual_finishers+=1
			var completed_laps: int = int(car.get("finish_laps",0))
			max_completed_laps=maxi(max_completed_laps,completed_laps)
			if completed_laps>=53: full_distance_finishers+=1
	if host.race.cars.size()!=24 or not host.race.finish_results_validated or host.race.first_finish_at<0.0 or full_distance_finishers<1 or session.cursor!=2 or session.commands.size()!=2:
		fail("full-distance finish or classification missing")
		return
	var final_hash: String = Codec.sporting_hash(host.race,session.policy)
	var hashes: Array = Array(session.hashes)
	var report := {"schema":2,"mode":mode,"track":"ITA","laps":53,"seed":660,"fixture":"stock_ui_v1",
		"speed_requested":32,"explicit_3d":true,"finished":host.race.finished,"ticks":session.tick,
		"initial_hash":initial_hash,"command_hash":command_hash,"last_hash":hashes[-1],"final_state_hash":final_hash,
		"hashes":hashes,"elapsed_usec":elapsed,"frames":frame_rows,"first_draw_tick":first_tick,
		"viewport":[root.size.x,root.size.y],"world_viewport":[host.world_viewport.size.x,host.world_viewport.size.y],
		"godot_version":[version.major,version.minor,version.patch],"display":DisplayServer.get_name(),
		"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),
		"vendor":RenderingServer.get_video_adapter_vendor(),
		"telemetry":{"pid":OS.get_process_id(),"start_ticks":process_start_ticks,"start_uptime_ms":race_start_uptime_ms,
			"end_uptime_ms":end_uptime_ms,"memory_samples":memory_samples,"sync_checked":sync_checked,
			"sync_mismatches":sync_mismatches,"world_draw_frames":world_draw_frames}}
	var out := FileAccess.open(OUTPUT,FileAccess.WRITE)
	if out == null:
		fail("report write failed")
		return
	out.store_string(JSON.stringify(report))
	out.close()
	print("APEX_FULL_RACE_FINISH ",JSON.stringify({"cars":host.race.cars.size(),"actual_finishers":actual_finishers,"full_distance_finishers":full_distance_finishers,"max_completed_laps":max_completed_laps,"classification_validated":true,"commands_consumed":session.cursor,"ticks":session.tick,"last_hash":hashes[-1]}))
	print("APEX_FULL_RACE_RECORDED ",session.tick," ",hashes[-1])
	quit(0)
