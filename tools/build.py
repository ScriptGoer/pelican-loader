"""Generate standalone runtime blocks, synchronize the manifest, and hash release files."""
from pathlib import Path
import argparse
import hashlib
import re

ROOT = Path(__file__).resolve().parents[1]
BEGIN, END = '-- BEGIN GENERATED PLATFORM\n', '-- END GENERATED PLATFORM\n'
CORE_BEGIN, CORE_END = '-- BEGIN GENERATED FF3 ENGINE\n', '-- END GENERATED FF3 ENGINE\n'
PLAN_BEGIN, PLAN_END = '-- BEGIN GENERATED PRACTICE PLANNER\n', '-- END GENERATED PRACTICE PLANNER\n'
TARGETS = ['loader.lua', 'games/ff3/auto_qb.lua', 'games/ff3/practice.lua',
           'games/ff3/mobile_jump.lua',
           'games/threshold/init.lua', 'games/threshold/farm.lua',
           'games/threshold/navigator.lua', 'games/threshold/roller_fast.lua',
           'games/threshold/roller_ui.lua', 'diagnostics/ff3_los_search.lua',
           'diagnostics/ff3_los_trace.lua', 'diagnostics/ff3_stats_recorder.lua',
           'diagnostics/yuna_gui_recorder.lua']

def release_paths():
    paths = list(ROOT.glob('*.lua')) + [p for p in ROOT.glob('*.md') if p.name != 'AGENTS.md']
    paths += [ROOT / '.gitignore', ROOT / '.gitattributes']
    for folder in ('shared', 'games', 'diagnostics', 'tools', 'tests', '.github'):
        paths += [p for p in (ROOT / folder).rglob('*') if p.is_file() and '__pycache__' not in p.parts]
    return sorted(set(paths), key=lambda p: p.relative_to(ROOT).as_posix())

def generated():
    runtime = (ROOT / 'shared/platform.lua').read_text(encoding='utf-8').rstrip()
    block = BEGIN + 'local PelicanUI = (function()\n' + runtime + '\nend)()\n' + END
    result = {}
    core = CORE_BEGIN
    for filename, variable in [('games/ff3/ballistics.lua', 'PelicanBallistics'), ('games/ff3/adapter.lua', 'PelicanFF3')]:
        core += 'local ' + variable + ' = (function()\n' + (ROOT / filename).read_text(encoding='utf-8').rstrip() + '\nend)()\n'
    core += CORE_END
    for path in TARGETS:
        old = (ROOT / path).read_text(encoding='utf-8')
        body = re.sub(re.escape(BEGIN) + r'.*?' + re.escape(END), '', old, count=1, flags=re.S)
        body = re.sub(re.escape(CORE_BEGIN) + r'.*?' + re.escape(CORE_END), '', body, count=1, flags=re.S)
        body = re.sub(re.escape(PLAN_BEGIN) + r'.*?' + re.escape(PLAN_END), '', body, count=1, flags=re.S)
        if path in ('games/ff3/auto_qb.lua', 'games/ff3/practice.lua'):
            forbidden = re.search(r'\b(getconnections|getupvalues?|getconstants|setupvalue|hookfunction|hookmetamethod)\s*\(', body)
            if forbidden: raise SystemExit(f'{path} reintroduced forbidden third-party introspection: {forbidden[1]}')
            if re.search(r'\b70000000\b|table\.unpack\(packet,\s*1,\s*5\)', body):
                raise SystemExit(f'{path} reintroduced the obsolete shifted/five-argument transport')
        planner = PLAN_BEGIN + 'local PelicanPracticePlanner = (function()\n' + (ROOT / 'games/ff3/practice_planner.lua').read_text(encoding='utf-8').rstrip() + '\nend)()\n' + PLAN_END if path == 'games/ff3/practice.lua' else ''
        result[path] = block + (core if path in ('games/ff3/auto_qb.lua', 'games/ff3/practice.lua') else '') + planner + body.rstrip() + '\n'
    probe = 'diagnostics/ff3_engine_probe.lua'
    body = (ROOT / probe).read_text(encoding='utf-8')
    body = re.sub(re.escape(CORE_BEGIN) + r'.*?' + re.escape(CORE_END), '', body, count=1, flags=re.S)
    result[probe] = core + body.rstrip() + '\n'
    manifest = (ROOT / 'manifest.lua').read_text(encoding='utf-8')
    refs = re.findall(r'\bRef = "([^"]+)"', manifest)
    if len(refs) != 4 or not all(re.fullmatch(r'[a-f0-9]{40}', ref) for ref in refs):
        raise SystemExit('All four active platform routes must pin immutable commit SHAs')
    manifest = manifest[manifest.index('return {') + len('return '):].strip()
    result['loader.lua'] = re.sub(r'(?s)(-- BEGIN INLINE MANIFEST.*?\n)local manifest = .*?\n(-- END INLINE MANIFEST)',
                                lambda m: m[1] + 'local manifest = ' + manifest + '\n' + m[2], result['loader.lua'])
    return result

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    failures = []
    for path, expected in generated().items():
        target = ROOT / path
        if args.check:
            if target.read_bytes() != expected.encode(): failures.append(path)
        else: target.write_bytes(expected.encode())
    hashes = ''.join(hashlib.sha256(p.read_bytes()).hexdigest() + '  ' + p.relative_to(ROOT).as_posix() + '\n' for p in release_paths())
    target = ROOT / 'SHA256SUMS'
    if args.check:
        if target.read_bytes() != hashes.encode(): failures.append('SHA256SUMS')
        if failures: raise SystemExit('Generated files out of date: ' + ', '.join(failures))
        print('Runtime blocks, inline manifest and all release checksums verified')
    else:
        target.write_bytes(hashes.encode())
        print(f'Generated {len(TARGETS)} standalone chunks; hashed {len(release_paths())} files')

if __name__ == '__main__': main()
