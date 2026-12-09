"""Assemble a standalone experimental Last Colony master from the pinned engine.

This intentionally generates compatibility records, not a finished RPG.
The only data file loaded is the generated original test world.
"""
import argparse
import importlib.util
import re
import struct
import shutil
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
DEFAULTS=ROOT/"engine/openmw/apps/opencs/model/world/defaultgmsts.cpp"

def load_module(name):
    spec=importlib.util.spec_from_file_location(name,Path(__file__).with_name(name+".py"))
    mod=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod

preview=load_module("generate-preview")
traffic=load_module("generate-traffic-demo")
actor=load_module("generate-humanoid")
loot=load_module("generate-loot")
infected=load_module("generate-infected")
survival=load_module("generate-survival")
art=load_module("generate-art")
ui_art=load_module("generate-ui-art")
weapons=load_module("generate-weapons")
shelter=load_module("generate-shelter")
combat_audio=load_module("generate-combat-audio")
sub,record,cstr=preview.sub,preview.record,preview.cstr
GAME="lastcolony-startup.omwgame"
SCRIPT_LIST="lastcolony.omwscripts"

def array(source,name):
    start=re.search(r"::"+re.escape(name)+r"\[[^\]]+\]\s*=\s*\{",source)
    if not start:
        raise ValueError("Missing OpenMW default array: "+name)
    return source[start.end():source.index("};",start.end())]

def names(source,name,count):
    result=re.findall(r'"([^"]+)"',array(source,name))
    if len(result)!=count or len(set(x.lower() for x in result))!=count:
        raise ValueError("Unexpected GMST names: "+name)
    return result

def numeric_defaults(source,name,count,convert):
    result=[]
    for line in array(source,name+"DefaultValues").splitlines():
        if not line.strip(): continue
        value,comment=line.split("//",1)
        result.append((comment.strip(),convert(value.strip().rstrip(",").rstrip("f"))))
    expected=names(source,name,count)
    if [n for n,_ in result]!=expected:
        raise ValueError("OpenMW default values no longer match "+name)
    return result

def game_settings():
    source=DEFAULTS.read_text(encoding="utf-8")
    out=[]
    for name,value in numeric_defaults(source,"Floats",258,float):
        out.append(record("GMST",sub("NAME",cstr(name))+sub("FLTV",struct.pack("<f",value))))
    for name,value in numeric_defaults(source,"Ints",89,int):
        out.append(record("GMST",sub("NAME",cstr(name))+sub("INTV",struct.pack("<i",value))))
    # Editor defaults are blank strings; a few labels are original placeholders.
    labels={"sHealth":"Health","sFatigue":"Stamina","sMagicka":"Reserve","sInventory":"Inventory",
            "sNewGame":"New game","sLoadGame":"Load game","sSaveGame":"Save game",
            "sOptions":"Options","sExit":"Exit","sOK":"OK","sCancel":"Cancel",
            "sYes":"Yes","sNo":"No","sName":"Name","sLevel":"Level"}
    for name in names(source,"Strings",1174):
        out.append(record("GMST",sub("NAME",cstr(name))+sub("STRV",cstr(labels.get(name,"")))))
    return out

def global_records():
    values={"Day":1,"DaysPassed":1,"GameHour":12,"Month":0,"PCRace":0,
            "PCVampire":0,"PCWerewolf":0,"PCYear":1,"TimeScale":30,"CharGenState":-1}
    return [record("GLOB",sub("NAME",cstr(name))+sub("FNAM",cstr("f" if name in ("GameHour","TimeScale") else "l"))
                   +sub("FLTV",struct.pack("<f",value))) for name,value in values.items()]

def skill_records():
    # Compatibility slots required by OpenMW. Not the final survival skill tree.
    attrs=[5,0,5,5,0,0,0,5,4,1,2,2,6,1,2,2,1,4,1,5,0,5,4,5,6,6,4]
    return [record("SKIL",sub("INDX",struct.pack("<i",i))+
                   sub("SKDT",struct.pack("<ii4f",attr,0 if i<9 else 1 if i<17 else 2,1,1,1,1)))
            for i,attr in enumerate(attrs)]

def effect_records():
    # OpenMW-CS blank compatibility records. No spells granted to player.
    return [record("MGEF",sub("INDX",struct.pack("<i",i))+
                   sub("MEDT",struct.pack("<if4i3f",0,0,0,0,0,0,0,1,0))) for i in range(143)]

def payload_records(data):
    pos=0
    while pos<len(data):
        if pos+16>len(data): raise ValueError("Truncated TES3 record header")
        tag,size,_,_=struct.unpack_from("<4sIII",data,pos)
        end=pos+16+size
        if end>len(data): raise ValueError("Truncated TES3 record")
        yield tag,data[pos:end]
        pos=end

def workbench(raw):
    # Convert one existing placed counter into a native activator. Preserve
    # its ID, model, exact reference placement and collision geometry.
    body=raw[16:]
    name=sub("NAME",cstr("lc_demo_house_a_counter"))
    if not body.startswith(name):
        return raw
    return record("ACTI",body+sub("FNAM",cstr("Workbench - repair kit")))

def install_scripts(out):
    folder=ROOT/"game"
    shutil.copyfile(folder/SCRIPT_LIST,out/SCRIPT_LIST)
    scripts=out/"scripts"/"lastcolony"
    scripts.mkdir(parents=True,exist_ok=True)
    for path in sorted((folder/"scripts"/"lastcolony").glob("*.lua")):
        shutil.copyfile(path,scripts/path.name)

def generate(out):
    out=Path(out)
    traffic.generate(out)
    actor.generate(out)
    geometry=out/"lastcolony-donor.omwgame"
    records=list(payload_records(geometry.read_bytes()))
    if not records or records[0][0]!=b"TES3":
        raise ValueError("Expected original traffic fixture")
    base=game_settings()+global_records()+skill_records()+effect_records()+preview.bootstrap_records()
    statics=[raw for tag,raw in records[1:] if tag==b"STAT"]
    cells=[raw for tag,raw in records[1:] if tag==b"CELL"]
    if len(cells)!=1 or len(statics)+1!=len(records)-1:
        raise ValueError("Expected a single original static fixture cell")
    # The fixture importer writes contiguous reference numbers, one per static.
    converted=[workbench(raw) for raw in statics]
    if sum(raw[:4]==b"ACTI" for raw in converted)!=1:
        raise ValueError("Expected exactly one original workbench counter")
    cell_body=cells[0][16:]
    # Daylight palette for the synthetic test cell only; donor import stays neutral.
    old=sub("AMBI",struct.pack("<IIIf",0x00909090,0x00ffffff,0x00606060,0.0))
    new=sub("AMBI",struct.pack("<IIIf",0x00d0cbc5,0x00eff6ff,0x00cbbba9,0.0))
    if cell_body.count(old)!=1: raise ValueError("Unexpected fixture lighting")
    cell_body=cell_body.replace(old,new)
    props=art.generate(out,preview)
    ui_art.generate(out)
    combat_audio.generate(out)
    body=base+loot.generate(out)+survival.generate(out)+infected.records()+weapons.generate(out)+converted+props+shelter.generate(out)+[
        loot.append_refs(cell_body,len(statics)+1,
            loot.PLACEMENTS+infected.PLACEMENTS+survival.PLACEMENTS+art.refs()+weapons.PLACEMENTS+shelter.PLACEMENTS)]
    install_scripts(out)
    header=struct.pack("<fI32s256sI",1.3,1,b"Last Colony",b"Original startup compatibility fixture",len(body))
    (out/GAME).write_bytes(record("TES3",sub("HEDR",header))+b"".join(body))
    # This directory is dedicated to the runtime fixture; remove duplicate master.
    geometry.unlink()
    return len(body)

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,default=ROOT/"build/startup/data")
    args=p.parse_args()
    print(f"Generated {generate(args.output)} records in {args.output/GAME}")
