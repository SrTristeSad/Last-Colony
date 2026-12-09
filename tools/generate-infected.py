"""Two original infected NPCs for native pathfinding diagnostics.

They reuse the lc_human preview rig and existing class, with no authored attacks.
"""
import importlib.util
from pathlib import Path
import struct

spec=importlib.util.spec_from_file_location("preview",Path(__file__).with_name("generate-preview.py"))
preview=importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)
sub,record,cstr=preview.sub,preview.record,preview.cstr

PLACEMENTS=[
    ("lc_infected_a",(12,8,.2)),
    ("lc_infected_b",(46,22,.2)),
]

def records():
    result=[]
    for name,_ in PLACEMENTS:
        # Same native NPDT52 structure as the original player. Explicit
        # stats and zero stock AI aggression; our local script owns travel.
        attrs=[30,10,10,30,35,45,10,10]
        stats=struct.pack("<h8B27Bx3H3Bxi",1,*attrs,*([10]*27),70,0,100,0,0,0,0)
        data=sub("NAME",cstr(name))+sub("FNAM",cstr("Infected"))
        data+=sub("RNAM",cstr("lc_human"))+sub("CNAM",cstr("lc_survivor"))
        data+=sub("NPDT",stats)+sub("FLAG",struct.pack("<I",8))
        data+=sub("AIDT",struct.pack("<H3B3xi",0,0,0,0,0))
        result.append(record("NPC_",data))
    return result
