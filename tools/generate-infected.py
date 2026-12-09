"""Original infected NPC records with native inventory loot."""
import importlib.util
from pathlib import Path
import struct

spec=importlib.util.spec_from_file_location("preview",Path(__file__).with_name("generate-preview.py"))
preview=importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)
sub,record,cstr=preview.sub,preview.record,preview.cstr
VARIANTS={
    "lc_infected_a":dict(label="Wandering infected",health=70,speed=35,
        model="infected-wanderer",loot=[("lc_cloth",2),("lc_scrap",1)]),
    "lc_infected_b":dict(label="Alert infected",health=50,speed=55,
        model="infected-alert",loot=[("lc_bandage",1),("lc_ammo",3)]),
    "lc_infected_c":dict(label="Heavy infected",health=110,speed=25,
        model="infected-heavy",loot=[("lc_components",2),("lc_canned_food",1)]),
}
PLACEMENTS=[
    ("lc_infected_a",(12,8,.2)),
    ("lc_infected_b",(46,22,.2)),
    ("lc_infected_c",(43,35,.2)),
]
def records():
    result=[]
    for name,_ in PLACEMENTS:
        v=VARIANTS[name]
        attrs=[30,10,10,30,v["speed"],45,10,10]
        stats=struct.pack("<h8B27Bx3H3Bxi",1,*attrs,*([10]*27),v["health"],0,100,0,0,0,0)
        data=sub("NAME",cstr(name))+sub("FNAM",cstr(v["label"]))
        data+=sub("RNAM",cstr("lc_human"))+sub("CNAM",cstr("lc_survivor"))
        data+=sub("NPDT",stats)+sub("FLAG",struct.pack("<I",8))
        data+=sub("AIDT",struct.pack("<H3B3xi",0,0,0,0,0))
        for item,count in v["loot"]:
            data+=sub("NPCO",struct.pack("<i32s",count,item.encode("ascii")))
        result.append(record("NPC_",data))
    return result
