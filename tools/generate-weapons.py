"""Native melee equipment for the original Last Colony game fixture."""
import importlib.util
from pathlib import Path
import struct

def module(name):
    spec=importlib.util.spec_from_file_location(name,Path(__file__).with_name(name+".py"))
    obj=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(obj)
    return obj
art=module("generate-art")
loot=module("generate-loot")
preview=loot.preview
sub,record,cstr=preview.sub,preview.record,preview.cstr

# All numbers are fictional test-game balance, not real-world weapon data.
# Native OpenMW ESM3 index 0 = short blade; 7 = one-handed axe.
WEAPONS=[
    dict(id="lc_knife",label="Knife",model="Knife",scale=.42,kind=0,
         weight=.5,value=15,condition=80,speed=1.3,reach=.65,damage=(5,12,6,14,7,16)),
    dict(id="lc_pistol",label="Pistol",model="Pistol",scale=.32,kind=0,
         weight=1.,value=45,condition=100,speed=1.,reach=1.,damage=(0,0,0,0,0,0)),
    dict(id="lc_axe",label="Axe",model="Axe",scale=.65,kind=7,
         weight=2.,value=30,condition=120,speed=.85,reach=1.,damage=(12,24,10,22,3,8)),
]
PLACEMENTS=[("lc_knife",(16.1,14.45,.85)),("lc_axe",(39.0,16.4,.95)),
            ("lc_pistol",(36.5,14.5,.85))]

def generate(out):
    out=Path(out)
    icons=out/"icons"/"lastcolony"/"weapons"
    icons.mkdir(parents=True,exist_ok=True)
    records=[]
    for w in WEAPONS:
        model=art.convert(w["model"],out,w["scale"])
        art.convert(w["model"],out,w["scale"],held=True)
        loot.icon(icons/(w["id"]+".png"),(.56,.59,.60),w["id"])
        data=sub("NAME",cstr(w["id"]))+sub("FNAM",cstr(w["label"]))+sub("MODL",cstr(model))
        data+=sub("ITEX",cstr("lastcolony/weapons/"+w["id"]+".png"))
        wpdt=struct.pack("<fihHffH6Bi",w["weight"],w["value"],w["kind"],w["condition"],
                         w["speed"],w["reach"],0,*w["damage"],0)
        records.append(record("WEAP",data+sub("WPDT",wpdt)))
    return records
