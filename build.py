from pathlib import Path
import zipfile, hashlib
root=Path(__file__).resolve().parent
src=root
pack=root/'build'
dst=pack/'shaders'
files={}
def write(name,txt):
    p=dst/name
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_text(txt.strip()+'\n',encoding='utf8',newline='\n')
    files[p.relative_to(pack).as_posix()]=p.read_bytes()
write('LICENSE.txt',(root/'LICENSE').read_text(encoding='utf8'))
for p in src.iterdir():
    if p.is_file() and p.suffix in ('.glsl','.vsh','.fsh','.properties','.lang'):
        sub='lang' if p.suffix=='.lang' else '' if p.suffix=='.properties' else 'lib'
        write(Path(sub)/(p.name.lower() if p.suffix=='.lang' else p.name),p.read_text(encoding='utf8'))
for dim,folder in [('OVERWORLD',''),('NETHER','world-1/'),('END_LAND','world1/')]:
    def emit(name,v,f,flags=''):
        header='#version 150\n#define '+dim+' 1\n'+''.join('#define '+flag+' 1\n' for flag in flags.split())
        for shader,ext in ((v,'vsh'),(f,'fsh')):
            more='#include "/lib/buffers.glsl"\n' if ext=='fsh' and name=='composite' else ''
            write(folder+name+'.'+ext,header+more+f'#include "/lib/{shader}.{ext}"')
    for name,flags in {'basic':'UNTEXTURED','textured':'','textured_lit':'','skybasic':'EMPTY_SKY UNTEXTURED',
        'skytextured':'EMPTY_SKY','clouds':'EMPTY_SKY','terrain':'DATA BLOCKS SOLID_LAND','damagedblock':'BLOCKS',
        'block':'DATA','line':'UNTEXTURED OUTLINE','entities':'DATA ACTOR','spidereyes':'FULLBRIGHT','beaconbeam':'FULLBRIGHT',
        'armor_glint':'FULLBRIGHT','hand':'ACTOR DATA HELD_ITEM','weather':'WEATHER','water':'DATA TRANSLUCENT BLOCKS',
        'hand_water':'ACTOR DATA HELD_ITEM'}.items():
        emit('gbuffers_'+name,'surface','surface',flags)
    if dim=='OVERWORLD':
        emit('shadow','surface','shadow','BLOCKS SHADOW_PASS')
        emit('deferred','screen','clouds')
    emit('deferred1' if dim=='OVERWORLD' else 'deferred','screen','resolve')
    passes=['shafts','composite','bloom'] if dim=='OVERWORLD' else ['composite','bloom']
    for i,v in enumerate(passes):
        k='composite'+(str(i) if i else '')
        emit(k,'screen',v)
    emit('final','screen','final')
out=pack/'LumenTide-1.2-OptiFine.zip'
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
    # Stable directory entries and timestamps on Windows and Unix.
    for name in sorted({k.rsplit('/',1)[0]+'/' for k in files}):
        info=zipfile.ZipInfo(name)
        info.create_system=3
        info.external_attr=(0o40755 << 16) | 0x10
        z.writestr(info,b'')
    for name,data in sorted(files.items()):
        info=zipfile.ZipInfo(name)
        info.create_system=3
        info.external_attr=0o100644 << 16
        z.writestr(info,data,compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
    for name in ['shaders/','shaders/world1/','shaders/world-1/']:
        assert name in z.namelist()
        for program in ['gbuffers_terrain','gbuffers_water','deferred','composite','composite1','final']:
            for ext in ('.vsh','.fsh'):assert z.read(name+program+ext).startswith(b'#version 150')
    assert 'shaders/lang/zh_cn.lang' in z.namelist()
    import re
    for name in z.namelist():
        for inc in re.findall(r'#include "/(.*?)"',z.read(name).decode('utf-8')):
            assert 'shaders/'+inc in z.namelist()
    print(len(z.namelist()),out.stat().st_size,hashlib.sha256(out.read_bytes()).hexdigest())
