extends RefCounted
## Experimental switched tube; no sporting authority. Old sources unchanged.
const A=preload("res://scripts/experimental/race_adaptive_tube_e142.gd")
const T=preload("res://scripts/experimental/race_invariant_tube_e141.gd")
const R=preload("res://scripts/experimental/race_robust_tracking_e14.gd")
const B=preload("res://scripts/experimental/race_closed_loop_e13.gd")
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const PAD=1e-8
const NEW_N=[[-1.0,2.4492935982947064e-16],[-0.9978589232386035,-0.26161251692057147],[-0.9978589232386035,0.26161251692057247],[-0.9807852804032304,-0.3901806440322567],[-0.9807852804032304,0.3901806440322572],[-0.9914448613738104,-0.5221047688802071],[-0.9914448613738104,0.522104768880208],[-0.9807852804032305,-0.7803612880645117],[-0.9807852804032304,0.7803612880645127],[-0.9238795325112868,-0.7653668647301793],[-0.9238795325112867,0.7653668647301798],[-0.9659258262890683,-1.0352761804100832],[-0.9659258262890682,1.035276180410084],[-0.8314696123025455,-1.111140466039204],[-0.8314696123025453,1.1111404660392044],[-0.9469301294951057,-1.2857578612126461],[-0.9469301294951056,1.285757861212647],[-0.9238795325112868,-1.5307337294603587],[-0.9238795325112867,1.5307337294603596],[-0.8968727415326883,-1.7691547608760059],[-0.8968727415326881,1.7691547608760068],[-0.7071067811865477,-1.414213562373095],[-0.7071067811865475,1.4142135623730951],[-0.8660254037844388,-1.999999999999999],[-0.8660254037844387,1.9999999999999998],[-0.8314696123025455,-2.222280932078408],[-0.831469612302545,2.22228093207841],[-0.5555702330196022,-1.6629392246050905],[-0.555570233019602,1.662939224605091],[-0.7933533402912352,-2.4350457160348826],[-0.793353340291235,2.4350457160348835],[-0.7518398074789775,-2.6373832604002754],[-0.7518398074789773,2.637383260400276],[-0.7071067811865479,-2.8284271247461885],[-0.7071067811865475,2.8284271247461903],[-0.6593458151000691,-3.007359229915909],[-0.6593458151000688,3.0073592299159095],[-0.38268343236509034,-1.847759065022573],[-0.3826834323650897,1.8477590650225735],[-0.6087614290087209,-3.1734133611649398],[-0.6087614290087207,3.1734133611649407],[-0.5555702330196022,-3.325878449210181],[-0.5555702330196023,3.3258784492101805],[-0.5000000000000004,-3.4641016151377535],[-0.4999999999999998,3.464101615137755],[-0.44228869021900136,-3.587490966130753],[-0.44228869021900113,3.5874909661307535],[-0.3826834323650895,-3.6955181300451474],[-0.3826834323650895,3.6955181300451474],[-0.19509032201612866,-1.9615705608064606],[-0.1950903220161282,1.9615705608064609],[-0.3214394653031618,-3.7877205179804223],[-0.3214394653031616,3.7877205179804228],[-0.25881904510252063,-3.8637033051562732],[-0.25881904510252063,3.8637033051562732],[-0.19509032201612866,-3.9231411216129213],[-0.1950903220161282,3.9231411216129217],[-0.13052619222005163,-3.9657794454952415],[-0.1305261922200516,3.9657794454952415],[-0.06540312923014273,-3.991435692954414],[-0.06540312923014314,3.991435692954414],[-1.8369701987210297e-16,-2.0],[6.123233995736766e-17,2.0],[0.06540312923014237,-3.9914356929544144],[0.06540312923014327,3.991435692954414],[0.13052619222005127,-3.965779445495242],[0.1305261922200517,3.9657794454952415],[0.1950903220161283,-3.9231411216129217],[0.19509032201612833,3.9231411216129217],[0.2588190451025203,-3.8637033051562737],[0.25881904510252074,3.8637033051562732],[0.3214394653031615,-3.7877205179804228],[0.3214394653031617,3.7877205179804223],[0.1950903220161283,-1.9615705608064609],[0.19509032201612833,1.9615705608064609],[0.38268343236508917,-3.695518130045148],[0.38268343236508984,3.695518130045147],[0.442288690219001,-3.587490966130754],[0.44228869021900125,3.5874909661307535],[0.5000000000000001,-3.4641016151377544],[0.5000000000000001,3.4641016151377544],[0.5555702330196018,-3.325878449210182],[0.5555702330196024,3.3258784492101805],[0.6087614290087199,-3.173413361164943],[0.6087614290087207,3.1734133611649407],[0.38268343236509,-1.8477590650225733],[0.38268343236508984,1.8477590650225735],[0.6593458151000691,-3.0073592299159086],[0.6593458151000688,3.0073592299159095],[0.7071067811865474,-2.8284271247461907],[0.7071067811865476,2.82842712474619],[0.7518398074789775,-2.637383260400275],[0.7518398074789774,2.6373832604002754],[0.7933533402912349,-2.4350457160348835],[0.7933533402912352,2.4350457160348826],[0.5555702330196018,-1.662939224605091],[0.5555702330196023,1.6629392246050905],[0.8314696123025448,-2.222280932078412],[0.8314696123025452,2.2222809320784087],[0.8660254037844384,-2.0000000000000018],[0.8660254037844387,1.9999999999999998],[0.7071067811865474,-1.4142135623730954],[0.7071067811865476,1.414213562373095],[0.8968727415326883,-1.7691547608760056],[0.8968727415326884,1.769154760876005],[0.9238795325112868,-1.5307337294603582],[0.9238795325112867,1.5307337294603591],[0.9469301294951056,-1.2857578612126475],[0.9469301294951057,1.2857578612126463],[0.8314696123025452,-1.1111404660392044],[0.8314696123025452,1.1111404660392044],[0.9659258262890681,-1.0352761804100863],[0.9659258262890683,1.035276180410083],[0.9238795325112865,-0.7653668647301808],[0.9238795325112867,0.7653668647301796],[0.9807852804032303,-0.7803612880645149],[0.9807852804032304,0.780361288064513],[0.9914448613738104,-0.5221047688802067],[0.9914448613738104,0.5221047688802063],[0.9807852804032303,-0.39018064403225744],[0.9807852804032304,0.3901806440322565],[0.9978589232386035,-0.2616125169205712],[0.9978589232386035,0.26161251692057225],[1.0,0.0]]
const NEW_H=[7.586661304413107,7.570391521001232,7.601366475886143,7.440846719775687,7.506273915912638,7.521704158869209,7.624870893806348,7.440807704776305,7.645838417114661,7.009084568576046,7.214036825298934,7.328048569758396,7.680611667021442,6.307967228149781,6.7517563608471995,7.183909605742727,7.70228567494022,7.009008037901829,7.693177796046977,6.804092821600571,7.663920297865097,5.36443824469834,6.05573413092182,6.570041435254318,7.605575047255876,6.307856122831621,7.5308042273983355,4.214756907918608,5.170211832664724,6.018659602091694,7.431862230275473,5.703690256934611,7.309575915813634,5.364296834451305,7.171863433579116,5.00193266938147,7.01857608216497,2.9031048268343205,4.1666485426963185,4.618149460711099,6.841148029312064,4.214590627059186,6.635620715474129,3.792984269306916,6.407448369876758,3.355135770604356,6.1558507799894535,2.9029200654426823,5.886170509227401,1.47988805533857,3.074701942769078,2.490715347390462,5.599380645933889,2.7322678980756687,5.2995533666675785,3.0244386913147507,4.993788558936787,3.3452638676797153,4.677856183733553,3.6711061464859207,4.347401304678099,2.0042102945048383,2.004210294504839,4.347401304678098,3.6711061464859167,4.677856183733554,3.3452638676797135,4.99378855893679,3.0244386913147525,5.29955336666758,2.732267898075668,5.599380645933891,2.490715347390462,3.0747019427690807,1.4798880553385647,5.886170509227402,2.9029200654426797,6.155850779989459,3.3551357706043508,6.407448369876764,3.7929842693069094,6.635620715474133,4.214590627059185,6.841148029312066,4.618149460711095,4.166648542696323,2.903104826834315,7.018576082164974,5.001932669381466,7.171863433579121,5.3642968344513,7.309575915813643,5.7036902569346095,7.431862230275479,6.018659602091694,5.170211832664729,4.21475690791861,7.530804227398341,6.30785612283162,7.605575047255879,6.570041435254317,6.055734130921824,5.36443824469834,7.663920297865102,6.804092821600573,7.6931777960469825,7.00900803790183,7.702285674940224,7.18390960574273,6.751756360847204,6.307967228149782,7.680611667021447,7.3280485697583995,7.214036825298936,7.009084568576048,7.645838417114665,7.440807704776309,7.624870893806351,7.5217041588692135,7.506273915912641,7.440846719775691,7.601366475886146,7.570391521001237,7.586661304413112]

static func inside(e: Array,alpha: float,c: Dictionary) -> bool:
	if c.is_empty() or e.size()!=2 or not is_finite(e[0]) or not is_finite(e[1]) or not is_finite(alpha) or alpha<0.0 or alpha>1.0: return false
	for i in range(c.half.size()):
		if c.normals[i][0]*e[0]+c.normals[i][1]*e[1]>alpha*c.half[i]+1e-9: return false
	return true

static func vertices(c: Dictionary) -> Array:
	var vs: Array=[]
	for i in range(c.half.size()):
		for j in range(i+1,c.half.size()):
			var n: Array=c.normals[i]; var m: Array=c.normals[j]
			var det: float=n[0]*m[1]-n[1]*m[0]
			if absf(det)<1e-10: continue
			var e: Array=[(c.half[i]*m[1]-n[1]*c.half[j])/det,(n[0]*c.half[j]-c.half[i]*m[0])/det]
			if not inside(e,1.0,c): continue
			var found: bool=false
			for q in vs:
				if absf(e[0]-q[0])<1e-8 and absf(e[1]-q[1])<1e-8: found=true; break
			if not found: vs.append(e)
	return vs

static func mode(h: float,g: int,c: Dictionary,vs: Array) -> Dictionary:
	var k: Array=A.gains(h,g)
	var sv: float=0.0; var sa0: float=0.0; var sa2: float=0.0; var sah: float=0.0; var sj: float=0.0
	var fs: Array=[]; var bs: Array=[]; var slack: float=INF
	for i in range(c.half.size()):
		var n: Array=c.normals[i]; var f: float=-INF
		var b: float=absf(n[0]*0.5*h*h+n[1]*h)
		for x in vs:
			var y: Array=T.propagate(x[0],x[1],-k[0]*x[0]-k[1]*x[1],h)
			f=maxf(f,n[0]*y[0]+n[1]*y[1])
		fs.append(f); bs.append(b)
		slack=minf(slack,c.half[i]-f-b*(A.W+0.6*k[0]+0.3*k[1]))
	for x in vs:
		var j: float=-k[0]*x[0]-k[1]*x[1]
		sv=maxf(sv,T.quadratic_max(x[0],x[1],j,2.0)); sa0=maxf(sa0,absf(x[1])); sa2=maxf(sa2,absf(x[1]+2.0*j)); sah=maxf(sah,absf(x[1]+h*j)); sj=maxf(sj,absf(j))
	return {"h":h,"g":g,"k":k,"f":fs,"b":bs,"slack":slack,"sv":sv,"sa0":sa0,"sa2":sa2,"sah":sah,"sj":sj}

static func certificate(floor_w: float,refined: bool) -> Dictionary:
	if floor_w!=0.0 and floor_w!=1.0: return {}
	var c: Dictionary={"wet_floor":floor_w,"refined":refined,"normals":NEW_N if refined else A.NORMALS,"half":NEW_H if refined else A.H}
	var vs: Array=vertices(c)
	if vs.size()<3: return {}
	# Every vertex, all six mode/facet inclusions. Also check containment in
	# old polytope to numerical tolerance (not an exact subset claim).
	if refined:
		for v in vs:
			if not A.inside(v[0],v[1],1.0): return {}
	var ms: Array=[0.0,0.0,0.0]; var modes: Array=[]
	for h in A.HS:
		for g in range(2):
			var m: Dictionary=mode(h,g,c,vs)
			if m.slack<=PAD: return {}
			modes.append(m)
			var q: Array=A.margins(m,1.0,0.6,0.3)
			for i in range(3): ms[i]=maxf(ms[i],q[i])
	var common: Dictionary=A.tightened(floor_w,ms)
	if common.is_empty(): return {}
	c.merge({"modes":modes,"common":common,"margins":ms,"vertices":vs},true)
	return c

static func possible(e: Array,alpha: float,ob: Dictionary,c: Dictionary) -> bool:
	for i in range(c.half.size()):
		var n: Array=c.normals[i]
		if n[0]*e[0]+n[1]*e[1]>alpha*c.half[i]+absf(n[0])*ob.ev+absf(n[1])*ob.ea+PAD: return false
	return true

static func radius_next(m: Dictionary,alpha: float,ob: Dictionary,c: Dictionary) -> float:
	var n: float=m.k[0]*ob.ev+m.k[1]*ob.ea; var r: float=0.0
	for i in range(c.half.size()): r=maxf(r,(alpha*m.f[i]+m.b[i]*(A.W+n))/c.half[i])
	return r+PAD

# Independent factors: radius, gain schedule and forecast. Observation
# tightening uses actual causal bounds for every factorial arm. Grid generation
# is identical at the same state, independent of forecast enable/penalty.
static func policy(rad: bool,gain: bool,forecast: int,jpen: float=0.0,dpen: float=0.0) -> Dictionary:
	return {"rad":rad,"gain":gain,"forecast":forecast,"jpen":jpen,"dpen":dpen}

static func valid_policy(p: Dictionary) -> bool:
	return p.get("rad") is bool and p.get("gain") is bool and p.get("forecast") in [0,1,2] and L._num(p.get("jpen")) and L._num(p.get("dpen")) and p.jpen>=0.0 and p.dpen>=0.0

static func predicted_slope(slope: float,changed: bool,ob: Dictionary,p: Dictionary) -> float:
	if p.forecast==0: return 0.0
	if p.forecast==2 and (changed or ob.t>0.4): return 0.0
	return clampf(slope,-2.0,2.0)

static func targets(r: float,v: float,a: float,trend: float,arm: Dictionary,fb: float,prev: float) -> Array:
	var ts: Array=[]
	for value in T.grid(r,v,a,arm)+[trend,2.0*(r-v)+trend,a,a+2.0*fb,a+2.0*(prev+fb)]:
		var target: float=clampf(value,arm.lo,arm.hi)
		if not ts.has(target): ts.append(target)
	return ts

static func context(z: Array,ob: Dictionary,h: float,wet: float,alpha: float,c: Dictionary,p: Dictionary) -> Dictionary:
	if c.is_empty() or z.size()!=2 or not A.HS.has(h) or wet not in [0.0,1.0] or wet>c.wet_floor or not T.viable(z[0],z[1],c.common) or not is_finite(alpha) or alpha<0.0 or alpha>1.0 or not valid_policy(p) or not A.observation_contract(ob): return {}
	if not possible([ob.v-z[0],ob.a-z[1]],alpha,ob,c): return {}
	var g: int=1 if p.gain and ob.t>0.4 else 0
	var m: Dictionary=c.modes[2*A.HS.find(h)+g]
	var rad: float=alpha if p.rad else 1.0
	var na: float=radius_next(m,rad,ob,c) if p.rad else 1.0
	if na>1.0: return {}
	var arm: Dictionary=A.tightened(c.wet_floor,A.margins(m,rad,ob.ev,ob.ea))
	if arm.is_empty(): return {}
	return {"m":m,"g":g,"next_alpha":na,"arm":arm,"fb":m.k[0]*(ob.v-z[0])+m.k[1]*(ob.a-z[1])}

static func command(z: Array,ob: Dictionary,r: float,trend: float,h: float,wet: float,alpha: float,c: Dictionary,p: Dictionary,prev: float,changed: bool,backup: bool=false) -> Dictionary:
	var out: Dictionary={"ok":false,"motion_authorized":false,"sporting_ready":false,"reason":"unavailable"}
	var cx: Dictionary=context(z,ob,h,wet,alpha,c,p)
	if cx.is_empty() or not is_finite(r) or r<0.0 or r>120.0 or not is_finite(trend) or not is_finite(prev): return out
	var arm: Dictionary=cx.arm; var fb: float=cx.fb
	var sp: float=predicted_slope(trend,changed,ob,p)
	var r1: float=clampf(r+sp*h,0.0,120.0); var r2: float=clampf(r+sp*(h+1.0),0.0,120.0)
	var best: float=INF
	for t in ([0.0] if backup else targets(r,z[0],z[1],trend,arm,fb,prev)):
		var u: float=(t-z[1])/2.0; var j: float=u-fb
		if not T.nominal_arm(z[0],z[1],u,arm): continue
		var z1: Array=T.propagate(z[0],z[1],u,h)
		if not T.viable(z1[0],z1[1],c.common): continue
		for t2 in ([0.0] if backup else targets(r,z1[0],z1[1],trend,c.common,0.0,u)):
			var u2: float=(t2-z1[1])/2.0
			if not T.nominal_arm(z1[0],z1[1],u2,c.common): continue
			var z2: Array=T.propagate(z1[0],z1[1],u2,1.0)
			if not T.viable(z2[0],z2[1],c.common): continue
			# Penalize issued jerk and its change, second move only nominal.
			var cost: float=h*(pow(z1[0]-r1,2)+0.15*pow(z1[1]-sp,2)+0.03*u*u)+3.0*pow(z2[0]-r2,2)+1.5*pow(z2[1]-sp,2)+0.03*u2*u2+p.jpen*(h*j*j+u2*u2)+p.dpen*(pow(j-prev,2)+pow(u2-u,2))
			if cost<best-1e-10:
				best=cost
				out.merge({"ok":true,"u":u,"u2":u2,"j":j,"next_z":z1,"next_alpha":cx.next_alpha,"gain":cx.g,"cost":cost,"slope":sp,"r1":r1,"r2":r2,"arm":arm,"reason":"backup" if backup else "switch_grid"},true)
	return out

static func recover(ob: Dictionary,c: Dictionary) -> Dictionary:
	var fail: Dictionary={"ok":false,"motion_authorized":false,"sporting_ready":false}
	if c.is_empty() or not A.observation_contract(ob) or not T.viable(ob.v,ob.a,c.common): return fail
	var rad: float=0.0
	for i in range(c.half.size()): rad=maxf(rad,(absf(c.normals[i][0])*ob.ev+absf(c.normals[i][1])*ob.ea)/c.half[i])
	rad+=PAD
	if rad>1.0: return fail
	return {"ok":true,"z":[ob.v,ob.a],"alpha":rad,"new_segment":true,"motion_authorized":false,"sporting_ready":false}

# Privileged lab gate, never an optimization input. Original physical arm
# and actual interval gates remain authoritative. A rejected step is atomic.
static func execute(x: Dictionary,z: Array,ob: Dictionary,cmd: Dictionary,h: float,wet: float,alpha: float,c: Dictionary,p: Dictionary,d: float) -> Dictionary:
	var reject: Dictionary={"ok":false,"state":x.duplicate(true),"motion_authorized":false,"sporting_ready":false,"reason":"certificate_veto"}
	var cx: Dictionary=context(z,ob,h,wet,alpha,c,p)
	if cx.is_empty() or not B._valid_state(x) or not is_finite(d) or absf(d)>A.W or cmd.get("ok")!=true: return reject
	if not inside([x.v-z[0],x.a-z[1]],alpha,c) or absf(ob.v-x.v)>ob.ev+1e-10 or absf(ob.a-x.a)>ob.ea+1e-10: return reject
	for key in ["u","j","next_alpha","gain"]:
		if not L._num(cmd.get(key)): return reject
	var z1: Array=T.propagate(z[0],z[1],cmd.u,h)
	if cmd.next_alpha!=cx.next_alpha or cmd.gain!=cx.g or cmd.get("next_z")!=z1 or cmd.j!=cmd.u-cx.fb or not T.nominal_arm(z[0],z[1],cmd.u,cx.arm) or not T.viable(z1[0],z1[1],c.common): return reject
	var actual: Dictionary=R.execute(x,{"ok":true,"j":cmd.j,"observed_a":ob.a,"target":ob.a+2.0*cmd.j},h,wet,d)
	if not actual.ok: return actual
	if not inside([actual.state.v-z1[0],actual.state.a-z1[1]],cx.next_alpha,c): return reject
	return actual
