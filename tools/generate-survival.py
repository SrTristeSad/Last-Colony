"""Native collectible food, water and clothing for the survival test fixture."""
import importlib.util
from pathlib import Path
import struct

spec=importlib.util.spec_from_file_location("loot",Path(__file__).with_name("generate-loot.py"))
loot=importlib.util.module_from_spec(spec)
spec.loader.exec_module(loot)
p=loot.preview
sub,record,cstr=p.sub,p.record,p.cstr

# ESM3 CTDT types: pants=0, shoes=1, shirt=2. Clothes have no
# body-part attachments yet; equipping changes insulation, not the rig art.
ITEMS=[
    ("lc_bandage","Bandage",.08,6,None,(.85,.82,.72),[(0,0,0,.08,.06,.04)]),
    ("lc_inhibitor","Experimental inhibitor",.10,25,None,(.38,.72,.57),[(0,0,0,.045,.045,.09),(.008,.008,.09,.03,.03,.02)]),
    ("lc_medkit","First aid kit",.50,20,None,(.70,.22,.24),[(0,0,0,.24,.16,.09)]),
    ("lc_canned_food","Canned food",.35,5,None,(.60,.43,.24),[(0,0,0,.085,.085,.12)]),
    ("lc_water_bottle","Water bottle",.65,4,None,(.32,.57,.72),[(0,0,0,.075,.075,.20),(.02,.02,.20,.035,.035,.025)]),
    ("lc_warm_jacket","Warm jacket",1.2,12,2,(.31,.38,.44),[(0,0,0,.32,.23,.09),(.06,.03,.09,.20,.17,.04)]),
    ("lc_warm_pants","Warm trousers",.85,8,0,(.32,.29,.25),[(0,0,0,.27,.20,.075)]),
    ("lc_warm_boots","Warm boots",1.1,10,1,(.23,.22,.20),[(0,0,0,.11,.27,.16),(.14,0,0,.11,.27,.16)]),
]
PLACEMENTS=[
    ("lc_bandage",(16.55,14.55,.83)),
    ("lc_inhibitor",(36.85,14.45,.83)),
    ("lc_medkit",(35.10,14.85,.83)),
    ("lc_canned_food",(15.50,14.55,.83)),
    ("lc_water_bottle",(15.82,14.55,.83)),
    ("lc_warm_jacket",(20.0,16.30,.95)),
    ("lc_warm_pants",(35.50,14.55,.83)),
    ("lc_warm_boots",(40.1,15.7,.05)),
]

def generate(out):
    meshes=Path(out)/"meshes"/"lastcolony"/"survival"
    icons=Path(out)/"icons"/"lastcolony"/"survival"
    for folder in (meshes,icons):
        folder.mkdir(parents=True,exist_ok=True)
    result=[]
    for name,label,weight,value,kind,color,boxes in ITEMS:
        mesh=loot.compound(boxes)
        (meshes/(name+".dae")).write_text(p.dae(mesh,color),encoding="utf-8")
        loot.icon(icons/(name+".png"),color,name)
        data=sub("NAME",cstr(name))+sub("MODL",cstr("lastcolony/survival/"+name+".dae"))
        data+=sub("FNAM",cstr(label))+sub("ITEX",cstr("lastcolony/survival/"+name+".png"))
        if kind is None:
            result.append(record("MISC",data+sub("MCDT",struct.pack("<fii",weight,value,0))))
        else:
            result.append(record("CLOT",data+sub("CTDT",struct.pack("<ifHH",kind,weight,value,0))))
    return result
