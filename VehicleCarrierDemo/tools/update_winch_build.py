from pathlib import Path
p=Path('VehicleCarrierDemo/tests/WinchRenderProbe.java');p.write_text(p.read_text(encoding='utf-8-sig'),encoding='utf-8')
p=Path('VehicleCarrierDemo/build.ps1');t=p.read_text(encoding='utf-8-sig');needle=next(s for s in t.splitlines() if "'WinchProbe'" in s);t=t.replace(needle,needle+'\n'+needle.replace("'WinchProbe'","'WinchRenderProbe'"));t=t.replace('0.8.1','0.9.0');p.write_text(t,encoding='utf-8')
