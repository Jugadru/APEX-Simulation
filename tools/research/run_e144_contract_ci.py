#!/usr/bin/env python3
"""Execute unchanged E144 final fixtures/oracles and enforce the aggregate gate."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from summarize_e144_direct import aggregate

ROOT = Path(__file__).resolve().parents[2]
STEMS = ['confirm_a', 'confirm_b', 'confirm_c', 'confirm_d']
FALLBACK = ('wet', 'switch', 'block', 'dry_slow', 'dry_switch', 'dry_block')
ACTIVE = ('dry', 'dry_fast')


def require(ok, message):
    if not ok:
        raise RuntimeError(message)


def run(args, log):
    env = dict(os.environ, OPENBLAS_NUM_THREADS='1', OMP_NUM_THREADS='1')
    proc = subprocess.run([str(a) for a in args], cwd=ROOT, env=env,
                          capture_output=True, text=True, timeout=240)
    log.write_text(proc.stdout, encoding='utf-8')
    log.with_name(log.stem + '.stderr.log').write_text(proc.stderr, encoding='utf-8')
    log.with_suffix('.exit').write_text(str(proc.returncode) + '\n', encoding='utf-8')
    require(proc.returncode == 0, f'{log.name}: exit {proc.returncode}: {proc.stderr[-2000:]}')
    return proc.stdout


def native(godot, script, args, log, marker):
    out = run([godot, '--headless', '--single-threaded-scene', '--path', ROOT,
               '--script', 'res://tests/' + script, '--', *args], log)
    err = log.with_name(log.stem + '.stderr.log').read_text(encoding='utf-8')
    require(marker in out.splitlines(), f'{script}: missing marker')
    require(not any(t in (out + '\n' + err) for t in ('ERROR:', 'SCRIPT ERROR:', 'Parse Error:')),
            f'{script}: engine error')
    print(out, end='', flush=True)


def main(godot, output):
    require(__debug__, 'Python assertions must be enabled')
    output = Path(output).resolve()
    output.mkdir(parents=True, exist_ok=False)
    # Reproduce the historical E142 report in a clean checkout. Never depend
    # on untracked archival files or regenerate from the candidate controller.
    legacy = output / 'evidence' / 'reproduction_280'
    legacy.mkdir(parents=True)
    legacy_report = legacy / 'e142.json'
    native(godot, 'adaptive_tube_e142_test.gd', [legacy_report], legacy / 'e142.log',
           'ADAPTIVE_TUBE_E142_PASS')
    d = json.loads(legacy_report.read_text(encoding='utf-8'))
    require(d['checks'] == 103813 and d['failures'] == 0 and len(d['certs']) == 2
            and len(d['rows']) == 1056 and len(d['trace']) == 31680
            and len(d['stress']) == 7680, 'legacy E142 report coverage mismatch')
    digest = hashlib.sha256(legacy_report.read_bytes()).hexdigest()
    require(digest == '76c08d292fbd17b37fb3885a71cac37a0bf32efdede8f51477df0f230a50c10d',
            'legacy E142 historical report hash mismatch: ' + digest)
    print('E144_LEGACY_E142_SHA256 ' + digest, flush=True)
    folder = output / 'evidence' / 'e144_contract_direct'
    folder.mkdir(parents=True)
    for stem in STEMS:
        p = folder / (stem + '.json')
        native(godot, 'regime_contract_direct_e144_test.gd', [p, stem],
               folder / (stem + '.log'), 'REGIME_CONTRACT_DIRECT_E144_PASS')
        d = json.loads(p.read_text(encoding='utf-8'))
        require(d['split'] == stem and d['checks'] == 12456 and d['failures'] == 0
                and len(d['rows']) == 128 and len(d['trace']) == 3840
                and len(d['stress']) == 384, 'native coverage mismatch: ' + stem)
        out = run([sys.executable, ROOT / 'tools/research/verify_regime_contract_direct_e144.py', p, legacy_report],
                  folder / (stem + '_py.log'))
        (folder / (stem + '_py.json')).write_text(out, encoding='utf-8')
        o = json.loads(out)
        require(o['failures'] == 0 and o['split'] == stem and o['checks'] > 0
                and o['trajectories'] == 128 and o['trace_steps'] == 3840
                and o['stress_steps'] == 384, 'oracle coverage mismatch: ' + stem)
        print(f'E144_ORACLE {stem} checks={o["checks"]} failures=0', flush=True)
    c = aggregate(output, 'e144_contract_direct', STEMS)
    require(c['seeds'] == [190027, 200003, 210011, 220009] and c['totals']['native'] == 49824
            and c['totals']['python'] == 1330736 and c['totals']['trajectories'] == 512
            and c['totals']['intervals'] == 15360 and c['totals']['stress'] == 1536,
            'aggregate coverage mismatch')
    require(set(c['metrics']) == set(FALLBACK + ACTIVE) and c['gates']['direct_gated'],
            'aggregate non-inferiority gate failed')
    require(all(c['paired_counts'][s] == 960 and c['exact_fallback'][s] == 960 for s in FALLBACK),
            'fallback is not exactly identical')
    require(all(c['paired_counts'][s] == 960 and c['different_issued_jerk'][s] > 0 for s in ACTIVE),
            'active optimization did not change commands')
    stress = output / 'evidence' / 'e144_direct_active_stress'
    stress.mkdir()
    p = stress / 'report.json'
    native(godot, 'regime_direct_active_stress_e144_test.gd', [p], stress / 'report.log',
           'REGIME_DIRECT_ACTIVE_STRESS_E144_PASS')
    d = json.loads(p.read_text(encoding='utf-8'))
    out = run([sys.executable, ROOT / 'tools/research/verify_regime_direct_active_stress_e144.py', p],
              stress / 'oracle.log')
    (stress / 'oracle.json').write_text(out, encoding='utf-8')
    o = json.loads(out)
    require(d['checks'] == 799 and d['failures'] == o['failures'] == 0
            and len(d['stress']) == o['stress'] == 384 and o['checks'] == 27512
            and o['active_dry'] == o['wet_fallback'] == 192, 'active stress coverage mismatch')
    summary = {'confirmation': c, 'active_stress': {'native': d['checks'], **o}}
    (output / 'summary.json').write_text(json.dumps(summary, indent=2) + '\n', encoding='utf-8')
    print('E144_CONTRACT_CI_SUMMARY ' + json.dumps(summary, separators=(',', ':')), flush=True)
    print('E144_CONTRACT_CI_PASS', flush=True)


if __name__ == '__main__':
    require(len(sys.argv) in (2, 3), 'usage: run_e144_contract_ci.py GODOT [NEW_OUTPUT_DIRECTORY]')
    if len(sys.argv) == 3:
        main(sys.argv[1], sys.argv[2])
    else:
        with tempfile.TemporaryDirectory(prefix='apex-e144-') as tmp:
            main(sys.argv[1], Path(tmp) / 'reports')
