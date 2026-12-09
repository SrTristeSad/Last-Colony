"""Native swing doors and interior reinforcement controls for the demo houses."""
import importlib.util
from pathlib import Path

spec=importlib.util.spec_from_file_location("loot",Path(__file__).with_name("generate-loot.py"))
loot=importlib.util.module_from_spec(spec)
spec.loader.exec_module(loot)
p=loot.preview
sub,record,cstr=p.sub,p.record,p.cstr
PLACEMENTS=[]
for suffix,x in (("a",14),("b",34)):
    # Door origin is its hinge. Opening is 1.10m wide and 2.15m high.
    PLACEMENTS.extend([
        ("lc_shelter_door_"+suffix,(x+3.41,11.09,.05)),
        ("lc_shelter_panel_"+suffix,(x+4.65,11.24,1.15)),
    ])

def generate(out):
    meshes=Path(out)/"meshes/lastcolony/shelter"
    meshes.mkdir(parents=True,exist_ok=True)
    door=loot.compound([(0,-.045,0,1.08,.09,2.13),(.87,-.08,1.02,.08,.16,.06)])
    panel=loot.compound([(0,0,0,.28,.10,.22),(.035,.10,.035,.21,.035,.15)])
    (meshes/"door.dae").write_text(p.dae(door,(.36,.22,.12)),encoding="utf-8")
    (meshes/"panel.dae").write_text(p.dae(panel,(.42,.43,.37)),encoding="utf-8")
    result=[]
    for name,_ in PLACEMENTS:
        is_door="_door_" in name
        model="door" if is_door else "panel"
        label="Shelter door" if is_door else "Door reinforcement"
        result.append(record("DOOR" if is_door else "ACTI",
            sub("NAME",cstr(name))+sub("MODL",cstr("lastcolony/shelter/"+model+".dae"))+
            sub("FNAM",cstr(label))))
    return result
