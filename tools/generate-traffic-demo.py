"""Original synthetic road-loop fixture for the OpenMW traffic preview.

Not a 3DWorld-generated city. Run from the project root.
"""
import argparse
import importlib.util
from pathlib import Path
import tempfile

spec=importlib.util.spec_from_file_location("bridge",Path(__file__).with_name("import-3dworld.py"))
bridge=importlib.util.module_from_spec(spec)
spec.loader.exec_module(bridge)

def original_neighborhood():
    """Small original authored neighborhood; not output of 3DWorld."""
    p=bridge.preview
    objects=[]
    def add(name,mesh,pos,color):
        objects.append(("lc_demo_"+name,mesh,pos,color))
    def slab(name,x,y,w,d,bottom,top,color):
        add(name,p.box(w,d,top-bottom),(x,y,bottom),color)

    grass=(.32,.43,.27)
    concrete=(.56,.57,.54)
    path=(.65,.62,.56)
    # Interior block and a level, traversable sidewalk ring. Keep all
    # sidewalk surfaces outside the 8m carriageways.
    slab("lawn",6,6,48,48,-.12,-.10,grass)
    for name,x,y,w,d in (
        ("south_inner",4,4,52,2),("north_inner",4,54,52,2),
        ("west_inner",4,6,2,48),("east_inner",54,6,2,48),
        ("south_outer",4,-6,52,2),("north_outer",4,64,52,2),
        ("west_outer",-6,4,2,52),("east_outer",64,4,2,52)):
        slab("walk_"+name,x,y,w,d,-.12,.04,concrete)
    # Reuse the original pitched-roof building and its furnished interior.
    # The test block is designed, not procedural city generation.
    for label,x,y,wall,roof in (
        ("house_a",14,11,(.78,.73,.63),(.42,.19,.13)),
        ("house_b",34,11,(.66,.72,.70),(.32,.35,.41))):
        for name,mesh,local,color in p.scene():
            if name in ("lc_ground","lc_road"):
                continue
            if color==(.78,.73,.63): color=wall
            if color==(.42,.19,.13): color=roof
            pos=(x+local[0],y+local[1],-.10+local[2])
            add(label+"_"+name[3:],mesh,pos,color)
        slab(label+"_path",x+3.2,6,1.5,y-.4-6,-.10,.02,path)
        # Low entrance landing spans the step and reaches the threshold.
        slab(label+"_landing",x+3.25,y-.4,1.4,.4,-.10,.04,concrete)

    # Combine repeated line-markings into four meshes instead of spawning
    # a separate static for every dash. These 4mm strips are provisional
    # physical surfaces; paint/decals can replace them after graphical QA.
    for label,x,y,axis in (("south",4,0,0),("north",4,60,0),
                           ("west",0,4,1),("east",60,4,1)):
        verts=[];tris=[]
        for distance in range(3,49,6):
            dims=(2.5,.12,.004) if axis==0 else (.12,2.5,.004)
            offset=(distance,-.06,0) if axis==0 else (-.06,distance,0)
            v,t=p.box(*dims)
            start=len(verts)
            verts.extend(tuple(a+b for a,b in zip(q,offset)) for q in v)
            tris.extend(tuple(i+start for i in triangle) for triangle in t)
        add("line_"+label,(verts,tris),(x,y,.001),(.86,.79,.48))

    # Original roadside props, outside road lanes and doorways.
    for index,x in enumerate((9,28,49)):
        add("bin_"+str(index),p.box(.55,.55,.75),(x,7,-.10),(.25,.32,.29))
        add("bin_lid_"+str(index),p.box(.62,.62,.08),(x-.035,6.965,.65),(.20,.25,.23))
    for index,x in enumerate((7,30,53)):
        add("lamp_"+str(index),p.box(.12,.12,3.2),(x,6.4,-.10),(.27,.29,.31))
        add("lamp_arm_"+str(index),p.box(.12,.85,.12),(x,5.65,3.05),(.27,.29,.31))
        add("lamp_head_"+str(index),p.box(.28,.42,.16),(x-.08,5.55,2.96),(.76,.75,.61))
    return objects

def generate(output):
    rows=[
        "floor,0,0,-12,-12,-.35,72,72,-.12,0,0",
        "intersection,0,0,-4,-4,0,4,4,0,2,0",
        "intersection,0,1,56,-4,0,64,4,0,2,0",
        "intersection,0,2,56,56,0,64,64,0,2,0",
        "intersection,0,3,-4,56,0,4,64,0,2,0",
        "road,0,0,4,-4,0,56,4,0,0,0",
        "road,0,1,56,4,0,64,56,0,1,0",
        "road,0,2,4,56,0,56,64,0,0,0",
        "road,0,3,-4,4,0,4,56,0,1,0",
    ]
    with tempfile.TemporaryDirectory() as d:
        csv=Path(d)/"demo.csv"
        csv.write_text(",".join(bridge.FIELDS)+"\n"+"\n".join(rows)+"\n",encoding="ascii")
        return bridge.convert([csv],output,1,(0,0,0),extra_statics=original_neighborhood())

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,default=Path("build/traffic-demo/data"))
    args=p.parse_args()
    print("Imported, skipped:",generate(args.output))
