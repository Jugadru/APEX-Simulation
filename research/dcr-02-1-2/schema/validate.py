"""Reconstruct the exact 42 historical receipt-derived documents; validate without network."""
import hashlib,json,sys,uuid,copy
from pathlib import Path
from jsonschema import Draft7Validator,FormatChecker
from referencing import Registry,Resource
R=Path(__file__).parent
def sha(b):return hashlib.sha256(b).hexdigest()
def gitsha(b):return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
def emit(**x):print(json.dumps(x,sort_keys=True),flush=True)
def obj(p):return json.loads(p.read_text())
def build(out):
    frozen=obj(R.parent/'historical-locks.json')
    profiles=['asset-factory-image','engineering-lab-outline','simulation-gdscript','simulation-native','simulation-outline','simulation-security','simulation-visual']
    roots=[['pillow'],['svgpathtools'],['gdtoolkit'],['scons','psutil'],['svgpathtools'],['bandit'],['pillow']]
    edges={
      'engineering-lab-outline':[('svgpathtools','numpy'),('svgpathtools','svgwrite'),('svgpathtools','scipy'),('scipy','numpy')],
      'simulation-outline':[('svgpathtools','numpy'),('svgpathtools','svgwrite'),('svgpathtools','scipy'),('scipy','numpy')],
      'simulation-gdscript':[('gdtoolkit','lark'),('gdtoolkit','docopt-ng'),('gdtoolkit','pyyaml'),('gdtoolkit','radon'),('gdtoolkit','setuptools'),('lark','regex'),('radon','mando'),('radon','colorama'),('mando','six')],
      'simulation-security':[('bandit','pyyaml'),('bandit','stevedore'),('bandit','rich'),('rich','markdown-it-py'),('rich','pygments'),('markdown-it-py','mdurl')]}
    w=[];groups={}
    for ver in ('3.10.22','3.12.16','3.13.18'):
        groups[ver]={}
        for p in profiles:
            ids={}
            for n,v in sorted(frozen[ver][p].items()):
                t=(n,v['version'],v['sha256'])
                if t not in w:w.append(t)
                ids[n]=w.index(t)
            groups[ver][p]=ids
    assert len(w)==38
    pkgs=[];comps=[]
    for i,(n,v,h) in enumerate(w):
        pkgs.append({'SPDXID':'SPDXRef-Wheel-'+str(i),'name':n,'versionInfo':v,'downloadLocation':'NOASSERTION','filesAnalyzed':False,'checksums':[{'algorithm':'SHA256','checksumValue':h}],'licenseConcluded':'NOASSERTION','licenseDeclared':'NOASSERTION','copyrightText':'NOASSERTION'})
        comps.append({'type':'library','bom-ref':'wheel-'+str(i),'name':n,'version':v,'purl':'pkg:pypi/'+n+'@'+v,'hashes':[{'alg':'SHA-256','content':h}]})
    for ver,ps in groups.items():
        for k,p in enumerate(profiles):
            idx=ps[p];ids=list(idx.values());rootids=[idx[n] for n in roots[k]]
            e=sorted((idx[a],idx[b]) for a,b in edges.get(p,[]))
            name=ver+'-'+p;rid='SPDXRef-Profile';rootref='profile'
            relationships=[{'spdxElementId':'SPDXRef-DOCUMENT','relationshipType':'DESCRIBES','relatedSpdxElement':rid}]+[{'spdxElementId':rid,'relationshipType':'DEPENDS_ON','relatedSpdxElement':'SPDXRef-Wheel-'+str(i)} for i in rootids]+[{'spdxElementId':'SPDXRef-Wheel-'+str(a),'relationshipType':'DEPENDS_ON','relatedSpdxElement':'SPDXRef-Wheel-'+str(b)} for a,b in e]
            doc={'spdxVersion':'SPDX-2.3','dataLicense':'CC0-1.0','SPDXID':'SPDXRef-DOCUMENT','name':name,'documentNamespace':'https://github.com/Jugadru/APEX-Simulation/dcr-research/'+str(uuid.uuid5(uuid.NAMESPACE_URL,name+'-48343269771')),'creationInfo':{'created':'2026-12-09T00:00:00Z','creators':['Tool: APEX-DCR-receipt-reconstruction'],'comment':'Historical CI receipt-derived Python runtime profile; native/vendored/build components not complete; timestamp is date label.'},'packages':[{'SPDXID':rid,'name':p,'downloadLocation':'NOASSERTION','filesAnalyzed':False,'licenseConcluded':'NOASSERTION','licenseDeclared':'NOASSERTION','copyrightText':'NOASSERTION'}]+[pkgs[i] for i in ids],'relationships':relationships}
            bom={'bomFormat':'CycloneDX','specVersion':'1.6','version':1,'metadata':{'component':{'type':'application','bom-ref':rootref,'name':p,'version':ver},'properties':[{'name':'apex:scope','value':'historical Python runtime receipt; native/vendored/build not complete'}]},'components':[comps[i] for i in ids],'dependencies':[{'ref':rootref,'dependsOn':['wheel-'+str(i) for i in rootids]}]+[{'ref':'wheel-'+str(i),'dependsOn':['wheel-'+str(b) for a,b in e if a==i]} for i in ids],'compositions':[{'aggregate':'incomplete','assemblies':[rootref]}]}
            for suffix,o in [('spdx',doc),('cdx',bom)]:(out/f'{name}.{suffix}.json').write_text(json.dumps(o,indent=2)+'\n')
def validators(sp,cd):
    entries=[(sp/'schemas/spdx-schema.json','ee61e6686e885f8139c132647fd0b4f483b8fb81'),(cd/'schema/bom-1.6.schema.json','45fd8e20d612ea261d59d6e5191001f6a9b6d027'),(cd/'schema/spdx.schema.json','3406c45c026bdf2ba000d8e42d008a807587b226'),(cd/'schema/jsf-0.82.schema.json','f46bfb1e52731ad1280123ff3e2bd29bd18d4bc2')]
    schemas=[]
    for p,h in entries:
        raw=p.read_bytes()
        if gitsha(raw)!=h:raise ValueError('schema blob mismatch '+str(p))
        s=json.loads(raw);Draft7Validator.check_schema(s);schemas.append(s);emit(kind='schema',file=p.name,git_blob=h,sha256=sha(raw))
    registry=Registry().with_resources([(s['$id'],Resource.from_contents(s)) for s in schemas])
    return {k:Draft7Validator(s,registry=registry,format_checker=FormatChecker()) for k,s in [('spdx',schemas[0]),('cdx',schemas[1])]}
def main(out,sp,cd):
    out.mkdir();build(out)
    expected={}
    for l in (R/'expected.txt').read_text().splitlines():
        n,a,b=l.split();expected[n+'.spdx.json']=a;expected[n+'.cdx.json']=b
    actual={p.name:sha(p.read_bytes()) for p in out.glob('*.json')}
    if actual!=expected:raise ValueError('checkpoint hash mismatch '+str([n for n,h in expected.items() if actual.get(n)!=h]))
    emit(kind='historical_exact',count=len(actual))
    vs=validators(sp,cd);ok=0;errors=0
    for p in sorted(out.glob('*.json')):
        k=p.name.split('.')[-2];d=obj(p);v=vs[k];err=list(v.iter_errors(d))
        emit(kind='formal_schema',file=p.name,status='FAIL' if err else 'PASS',errors=[{'path':list(e.absolute_path),'message':e.message} for e in err[:5]])
        if err:errors+=1
        else:ok+=1
    for k,v in vs.items():
        p=next(out.glob('*.'+k+'.json'));d=obj(p)
        d.pop('bomFormat' if k=='cdx' else 'spdxVersion')
        if v.is_valid(d):raise ValueError('negative control accepted')
        emit(kind='negative_schema',format=k,status='PASS')
    emit(kind='final',passed=ok,failed=errors,promotion='BLOCKED')
    if errors:raise ValueError('schema violations')
if __name__=='__main__': main(*map(Path,sys.argv[1:]))
