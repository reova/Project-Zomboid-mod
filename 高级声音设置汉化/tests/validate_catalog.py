from __future__ import annotations
import json
import sys
import tempfile
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(PROJECT/'tools'))
import build_gamesound_translations as g
import audit_local_sounds as a

def main():
    before = g.OUTPUT.read_bytes()
    g.main()
    assert g.OUTPUT.read_bytes() == before, 'Rebuild must preserve reviewed translations'
    catalog = g.read_json_relaxed(g.OUTPUT)
    old = g.read_json_relaxed(PROJECT/'本地扫描记录/2026-10-02/更新前Contents/mods/高级声音设置汉化/common/media/lua/shared/Translate/CN/GameSound.json')
    assert all(catalog.get(k)==v for k,v in old.items()), 'Old translations changed'
    packages = a.inventory()
    with tempfile.TemporaryDirectory() as tmp:
        package = Path(tmp)
        (package/'common/media/scripts').mkdir(parents=True)
        (package/'42').mkdir()
        (package/'42/mod.info').write_text('id=SharedResourcesTest\n',encoding='utf-8')
        assert package/'common' in g.effective_directories(package,(42,20,4)), 'common without mod.info must be scanned'
    selected = g.active_directories(sorted(packages),packages,g.current_game_version())
    sounds,categories,_ = a.collect_sounds(selected)
    baseline,_ = a.language_catalogs(selected)
    added = set(catalog)-set(old)
    assert not any(g.contains_han(baseline['CN'].get(k,'')) for k in added), 'New keys overlap existing Chinese'
    combined = dict(baseline['CN']); combined.update(catalog)
    missing = [n for n in sounds if not g.contains_han(combined.get('GameSound_'+n,''))]
    missing += [c for c in categories if not g.contains_han(combined.get('GameSound_Category_'+c,''))]
    assert not missing, missing
    mutant_sounds = {n for n in sounds if n.startswith('PZTheMutants_')}
    assert len(mutant_sounds)==9, mutant_sounds
    assert all('GameSound_'+n in catalog for n in mutant_sounds)
    assert catalog['GameSound_PZTheMutants_Wrecker_ChargeWarn']=='变异感染者：破坏者冲锋预警'
    assert list(a.sound_blocks('sound One {category = UI, clip {file=x,}} sound Two {clip {file=y,}}')) == [('One','UI'),('Two','General')]
    assert list(a.sound_blocks('// sound Fake {category = Bad,}\nsound Real {category = World, clip {file="brace}.wav",}}')) == [('Real','World')]
    assert catalog['GameSound_MDAD_Voice_detour_ja']=='自动驾驶语音：绕行（日语）'
    assert catalog['GameSound_ABBADancingQueenCD']=='音乐：ABBA - Dancing Queen （光盘）'
    assert catalog['GameSound_HorseWalkDirt']=='马蹄声：泥地慢步'
    assert catalog['GameSound_RVC_NaturalRain']=='自然雨声'
    assert catalog['GameSound_gongdeHit']=='功德+1棍：击中'
    assert catalog['GameSound_MDAD_Voice_leg_next_zh_stacy_brief']=='自动驾驶语音：前往下一段路线（中文） - Stacy（简洁）'
    assert catalog['GameSound_MDAD_Voice_priority_ja_classic']=='自动驾驶语音：优先前往新目标（日语） - 经典（旧版语音）'
    assert catalog['GameSound_Bullet_Puddles_6']=='枪弹弹壳落地：水洼 6'
    assert catalog['GameSound_Shells_Snow_1']=='霰弹弹壳落地：雪地 1'
    assert catalog['GameSound_40mm_Concrete_5']=='40毫米榴弹弹壳落地：水泥地 5'
    assert catalog['GameSound_TikitownPowerStartLightOff']=='提基镇电厂：炉膛点火'
    assert catalog['GameSound_DisassembleAmmoBulk']=='批量拆解弹药'
    assert catalog['GameSound_Bicycle_Bell']=='自行车：车铃'
    assert catalog['GameSound_TLOUNewMusicPart1Volume101']=='音乐：曲目 01：The Quarantine Zone (20 Years Later)'
    assert catalog['GameSound_MDAD_Voice_priority_zh']=='自动驾驶语音：优先前往新目标（中文）'
    assert catalog['GameSound_Category_SnakeMods']=='Snake 系列音效'
    sandbox=g.read_json_relaxed(g.OUTPUT.with_name('Sandbox.json'))
    assert sandbox['Sandbox_ZombieVirusVaccineBETA_AutopsySoundVolume']=='解剖音效音量'
    assert g.read_json_relaxed(g.OUTPUT.with_name('UI.json'))['UI_P4PumpPury_Options_SoundVolume_ListItem1']=='关闭'
    for path in (PROJECT/'Contents').rglob('*.json'):
        raw=path.read_bytes()
        assert not raw.startswith(b'\xef\xbb\xbf')
        data=json.loads(raw.decode('utf-8'))
        assert all('\ufffd' not in v and '\x00' not in v for v in data.values())
    lua=list((PROJECT/'Contents').rglob('*.lua'))
    assert len(lua)==1 and lua[0].name=='AdvancedSoundCN_ModOptionsLabels.lua'
    print(f'PASS old_preserved={len(old)} new_sound_keys={len(added)} sounds={len(sounds)} categories={len(categories)} missing=0; UTF8, source metadata, idempotence passed')
    return 0

if __name__=='__main__':
    raise SystemExit(main())
