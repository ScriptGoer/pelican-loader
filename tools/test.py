"""Compile every release chunk and execute UI/loader behavior in isolated Luau."""
from pathlib import Path
import argparse
import re
import shutil
import subprocess
import sys
import build

ROOT = build.ROOT

def literal(value):
    level = '='
    while ']' + level + ']' in value: level += '='
    return '[' + level + '[\n' + value + ']' + level + ']'

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--luau')
    parser.add_argument('--compile')
    args=parser.parse_args()
    suffix='.exe' if sys.platform=='win32' else ''
    luau=args.luau or shutil.which('luau') or str(ROOT/'.tools'/'luau'/('luau'+suffix))
    compiler=args.compile or shutil.which('luau-compile') or str(ROOT/'.tools'/'luau'/('luau-compile'+suffix))
    release=[p for p in build.release_paths() if p.suffix=='.lua' and 'tests' not in p.parts]
    subprocess.run([compiler,'--null',*[str(p) for p in release]],check=True)
    # Embedded farm runners and queued teleport code must compile independently too.
    out=ROOT/'.test-output';out.mkdir(exist_ok=True)
    farm=(ROOT/'games/threshold/farm.lua').read_text(encoding='utf-8')
    embedded=re.findall(r'local (RUN_SOURCE|SCROW_SOURCE) = \[====\[(.*?)\]====\]',farm,re.S)
    for name,body in embedded:
        path=out/(name+'.lua');path.write_text(body,encoding='utf-8')
        subprocess.run([compiler,'--null',str(path)],check=True)
    assert len(embedded)==2
    lines=['local Mock = (function()\n'+(ROOT/'tests/mock_roblox.lua').read_text(encoding='utf-8')+'\nend)()',
           'local UI = (function()\n'+(ROOT/'shared/platform.lua').read_text(encoding='utf-8')+'\nend)()',
           'local LegacyCases = (function()\n'+(ROOT/'tests/legacy_cases.lua').read_text(encoding='utf-8')+'\nend)()', 'local Sources = {}']
    for p in release:
        lines.append('Sources[ '+literal(p.relative_to(ROOT).as_posix())+' ] = '+literal(p.read_text(encoding='utf-8')))
    spec=(ROOT/'tests/spec.lua').read_text(encoding='utf-8')
    marker="if active then active.pg:Destroy() end\nassert(Mock.connections()==0,'Leaked test/runtime listeners')"
    assert marker in spec
    spec=spec.replace(marker,(ROOT/'tests/engine_spec.lua').read_text(encoding='utf-8')+'\n'+
                      (ROOT/'tests/native_geometry_spec.lua').read_text(encoding='utf-8')+'\n'+marker)
    lines.append(spec)
    runner=out/'controlled.lua';runner.write_text('\n'.join(lines),encoding='utf-8')
    subprocess.run([luau,str(runner)],check=True)
    print(f'Compiled {len(release)} release files and {len(embedded)} embedded runners')

if __name__=='__main__': main()
