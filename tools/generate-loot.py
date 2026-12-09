"""Original provisional crafting loot and storage for the OpenMW fixture.

Native ESM3 MISC and CONT records; no scripts or alternate inventory system.
Items are materials only: recipes and consumption are not implemented.
"""
import importlib.util
from pathlib import Path
import struct
import zlib

spec=importlib.util.spec_from_file_location("preview",Path(__file__).with_name("generate-preview.py"))
preview=importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)
sub,record,cstr=preview.sub,preview.record,preview.cstr

# name, label, weight, provisional value, color, component boxes (x,y,z,w,d,h)
ITEMS=[
    ("lc_ammo","Pistol ammo (game token)",.02,2,(.65,.57,.34),
     [(0,0,0,.10,.07,.035)]),
    ("lc_scrap","Metal scrap",.35,3,(.46,.49,.52),
     [(0,0,0,.19,.13,.025),(.02,.025,.025,.10,.08,.02),(.13,.02,.025,.04,.09,.05)]),
    ("lc_cloth","Cloth",.15,2,(.67,.58,.46),
     [(0,0,0,.18,.12,.035),(.02,.015,.035,.14,.09,.025)]),
    ("lc_components","Electronic components",.20,5,(.24,.42,.31),
     [(0,0,0,.16,.10,.012),(.02,.02,.012,.055,.055,.018),(.095,.015,.012,.045,.025,.023),
      (.095,.055,.012,.025,.03,.015)]),
    ("lc_repair_kit","Repair kit",.85,12,(.46,.37,.26),
     [(0,0,0,.25,.16,.11),(.02,.02,.11,.21,.12,.025),(.09,.055,.135,.07,.05,.015)]),
]
CONTAINERS=[
    ("lc_supply_crate_a","Supply crate",25,[("lc_scrap",4),("lc_cloth",3),("lc_components",1)]),
    ("lc_supply_crate_b","Tool crate",25,[("lc_scrap",2),("lc_components",3),("lc_ammo",24)]),
]
# All object models use local ground/tabletop as Z=0. Fixed initial
# placement is intentional for repeatable testing, not random loot.
PLACEMENTS=[
    ("lc_scrap",(15.12,14.23,.83)),
    ("lc_cloth",(35.12,14.23,.83)),
    ("lc_components",(35.92,14.23,.83)),
    ("lc_supply_crate_a",(20.30,14.65,.05)),
    ("lc_supply_crate_b",(40.30,14.65,.05)),
]

def compound(boxes):
    vertices=[];triangles=[]
    for x,y,z,w,d,h in boxes:
        v,t=preview.box(w,d,h)
        first=len(vertices)
        vertices.extend((a+x,b+y,c+z) for a,b,c in v)
        triangles.extend(tuple(first+i for i in face) for face in t)
    return vertices,triangles

def icon(path,color,kind):
    """Simple original 32px transparent inventory icon, PNG RGBA."""
    width=height=32
    pixels=bytearray(width*height*4)
    rgb=tuple(round(x*255) for x in color)
    dark=tuple(round(x*.52) for x in rgb)
    light=tuple(min(255,round(x*1.28)) for x in rgb)
    def rect(x,y,w,h,paint):
        for row in range(y,y+h):
            for col in range(x,x+w):
                at=(row*width+col)*4
                pixels[at:at+4]=bytes((*paint,255))
    rect(4,8,24,17,dark)
    rect(5,7,22,15,rgb)
    rect(6,8,20,2,light)
    if kind=="lc_scrap":
        rect(7,12,12,8,light);rect(20,12,4,10,dark)
    elif kind=="lc_cloth":
        rect(8,12,17,2,dark);rect(9,17,16,2,light)
    elif kind=="lc_components":
        rect(8,12,7,7,(40,48,45));rect(18,12,6,3,(180,168,105));rect(18,17,5,3,dark)
    else:
        rect(13,5,6,3,dark);rect(10,14,12,3,light);rect(14,10,4,11,light)
    def chunk(tag,data):
        return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
    raw=b"".join(b"\0"+pixels[i:i+width*4] for i in range(0,len(pixels),width*4))
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+
        chunk(b"IHDR",struct.pack(">IIBBBBB",width,height,8,6,0,0,0))+
        chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))

def generate(out):
    meshes=Path(out)/"meshes"/"lastcolony"/"loot"
    icons=Path(out)/"icons"/"lastcolony"/"loot"
    for folder in (meshes,icons): folder.mkdir(parents=True,exist_ok=True)
    records=[]
    for name,label,weight,value,color,boxes in ITEMS:
        (meshes/(name+".dae")).write_text(preview.dae(compound(boxes),color),encoding="utf-8")
        icon(icons/(name+".png"),color,name)
        records.append(record("MISC",sub("NAME",cstr(name))+
            sub("MODL",cstr("lastcolony/loot/"+name+".dae"))+sub("FNAM",cstr(label))+
            sub("MCDT",struct.pack("<fii",weight,value,0))+
            sub("ITEX",cstr("lastcolony/loot/"+name+".png"))))
    # Crate and reinforced top/feet, with a single provisional material.
    crate=compound([(0,0,.035,.78,.50,.38),(-.025,-.025,.415,.83,.55,.065),
                    (.04,.04,0,.10,.42,.035),(.64,.04,0,.10,.42,.035)])
    (meshes/"crate.dae").write_text(preview.dae(crate,(.40,.33,.23)),encoding="utf-8")
    for name,label,capacity,contents in CONTAINERS:
        payload=sub("NAME",cstr(name))+sub("MODL",cstr("lastcolony/loot/crate.dae"))
        payload+=sub("FNAM",cstr(label))+sub("CNDT",struct.pack("<f",capacity))
        # Mandatory native flag, without respawn/organic flags.
        payload+=sub("FLAG",struct.pack("<I",8))
        for item,count in contents:
            if len(item.encode("ascii"))>=32 or count<=0:
                raise ValueError("Invalid fixed-width NPCO entry")
            payload+=sub("NPCO",struct.pack("<i32s",count,item.encode("ascii")))
        records.append(record("CONT",payload))
    return records

def append_refs(cell_body,first_ref,placements=PLACEMENTS):
    for i,(name,pos) in enumerate(placements,first_ref):
        cell_body+=sub("FRMR",struct.pack("<I",i))+sub("NAME",cstr(name))
        cell_body+=sub("DATA",struct.pack("<6f",*(v*preview.UNITS_PER_METRE for v in pos),0,0,0))
    return record("CELL",cell_body)
