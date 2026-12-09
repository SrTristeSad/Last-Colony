"""Create an original OpenMW editor test cell, without commercial assets.

The cell is deliberately not a complete game: no player/race/animation records.
All dimensions and placements are authored in metres, Z up.
"""
import argparse
import math
from pathlib import Path
import struct

UNITS_PER_METRE = 69.99125109
CELL_NAME = "LC Test Street"

def sub(tag, data):
    return struct.pack("<4sI", tag.encode("ascii"), len(data)) + data

def record(tag, data):
    return struct.pack("<4sIII", tag.encode("ascii"), len(data), 0, 0) + data

def cstr(value):
    return value.encode("ascii") + b"\0"

def prism(profile, y0, y1):
    # Counterclockwise convex X/Z profile, extruded along Y.
    n = len(profile)
    vertices = [(x,y,z) for y in (y0,y1) for x,z in profile]
    triangles = [(0,i,i+1) for i in range(1,n-1)]
    triangles += [(n,n+i+1,n+i) for i in range(1,n-1)]
    for i in range(n):
        j = (i+1)%n
        triangles += [(i,i+n,j+n),(i,j+n,j)]
    return vertices, triangles

def box(width, depth, height):
    return prism([(0,0),(width,0),(width,height),(0,height)],0,depth)

def normalized(v):
    length=math.sqrt(sum(x*x for x in v))
    if not math.isfinite(length) or length<=1e-12:
        raise ValueError("Degenerate or nonfinite normal")
    return tuple(x/length for x in v)

def face_normals(mesh):
    """One outward normal per oriented triangle, in unscaled mesh space."""
    vertices, triangles = mesh
    normals=[]
    for a,b,c in triangles:
        u=[vertices[b][i]-vertices[a][i] for i in range(3)]
        v=[vertices[c][i]-vertices[a][i] for i in range(3)]
        normals.append(normalized((u[1]*v[2]-u[2]*v[1],
                                   u[2]*v[0]-u[0]*v[2],
                                   u[0]*v[1]-u[1]*v[0])))
    return normals

def normal_indices(mesh, smooth=None):
    """Return normal vectors and paired COLLADA position/normal indices."""
    _, triangles=mesh
    normals=face_normals(mesh) if smooth is None else [normalized(n) for n in smooth]
    if smooth is not None and len(normals)!=len(mesh[0]):
        raise ValueError("Expected one smooth normal per vertex")
    indices=[value for i,triangle in enumerate(triangles) for j in triangle
             for value in (j,i if smooth is None else j)]
    return normals,indices

def dae(mesh, color):
    vertices, triangles = mesh
    # COLLADA uses native engine units here. Unit metadata is 1 so that
    # loaders do not apply an additional metres-to-units conversion.
    coords = " ".join(f"{v*UNITS_PER_METRE:.6f}" for point in vertices for v in point)
    normals, pairs = normal_indices(mesh)
    normal_values = " ".join(f"{v:.9f}" for n in normals for v in n)
    indices = " ".join(map(str,pairs))
    rgb = " ".join(map(str, color))
    return f"""<?xml version="1.0" encoding="utf-8"?>
<COLLADA xmlns="http://www.collada.org/2005/11/COLLADASchema" version="1.4.1">
 <asset><contributor><author>Last Colony</author></contributor><created>2026-12-09T00:00:00Z</created><modified>2026-12-09T00:00:00Z</modified><unit name="engine_unit" meter="1"/><up_axis>Z_UP</up_axis></asset>
 <library_effects><effect id="paint-fx"><profile_COMMON><technique sid="common"><lambert><ambient><color>{rgb} 1</color></ambient><diffuse><color>{rgb} 1</color></diffuse></lambert></technique></profile_COMMON></effect></library_effects>
 <library_materials><material id="paint"><instance_effect url="#paint-fx"/></material></library_materials>
 <library_geometries><geometry id="shape"><mesh>
 <source id="positions"><float_array id="positions-array" count="{len(vertices)*3}">{coords}</float_array><technique_common><accessor source="#positions-array" count="{len(vertices)}" stride="3"><param name="X" type="float"/><param name="Y" type="float"/><param name="Z" type="float"/></accessor></technique_common></source>
 <source id="normals"><float_array id="normals-array" count="{len(normals)*3}">{normal_values}</float_array><technique_common><accessor source="#normals-array" count="{len(normals)}" stride="3"><param name="X" type="float"/><param name="Y" type="float"/><param name="Z" type="float"/></accessor></technique_common></source>
 <vertices id="vertices"><input semantic="POSITION" source="#positions"/></vertices>
 <triangles material="surface" count="{len(triangles)}"><input semantic="VERTEX" source="#vertices" offset="0"/><input semantic="NORMAL" source="#normals" offset="1"/><p>{indices}</p></triangles>
 </mesh></geometry></library_geometries>
 <library_visual_scenes><visual_scene id="scene"><node id="object"><instance_geometry url="#shape"><bind_material><technique_common><instance_material symbol="surface" target="#paint"/></technique_common></bind_material></instance_geometry></node></visual_scene></library_visual_scenes>
 <scene><instance_visual_scene url="#scene"/></scene>
</COLLADA>
"""

def scene():
    # Each static is a separately placed object for future damage/persistence.
    items = []
    def add(name, mesh, position, color):
        items.append(("lc_"+name, mesh, position, color))
    add("ground",box(30,24,.2),(-10,-8,-.22),(.28,.39,.26))
    add("road",box(5,24,.1),(-7,-8,-.02),(.20,.22,.24))
    add("floor",box(8,6,.15),(0,0,0),(.59,.50,.39))
    wall=(.78,.73,.63)
    add("back",box(8,.18,2.7),(0,5.82,.15),wall)
    add("left",box(.18,5.64,2.7),(0,.18,.15),wall)
    add("right",box(.18,5.64,2.7),(7.82,.18,.15),wall)
    # Windows are genuine openings with separate lintels and sills.
    for name,x,width in (("left",0,3.4),("right",4.5,3.5)):
        a,b=.85,2.25
        add("front_"+name+"_pier_a",box(a,.18,2.7),(x,0,.15),wall)
        add("front_"+name+"_pier_b",box(width-b,.18,2.7),(x+b,0,.15),wall)
        add("front_"+name+"_sill",box(b-a,.18,.9),(x+a,0,.15),wall)
        add("front_"+name+"_lintel",box(b-a,.18,.55),(x+a,0,2.3),wall)
    add("door_lintel",box(1.1,.18,.55),(3.4,0,2.3),wall)
    add("partition",box(.12,3,2.7),(4.5,2.82,.15),wall)
    # Gable roof with a pitched profile, not a rectangular block.
    # Two thin sloped roof panels; the attic is now hollow.
    add("roof_left",prism([(-.25,0),(4,1.7),(4,1.82),(-.25,.12)],-.25,6.25),(0,0,2.85),(.42,.19,.13))
    add("roof_right",prism([(4,1.7),(8.25,0),(8.25,.12),(4,1.82)],-.25,6.25),(0,0,2.85),(.42,.19,.13))
    for name,y in (("front",0),("back",5.82)):
        add("gable_"+name,prism([(0,0),(8,0),(4,1.7)],0,.18),(0,y,2.85),wall)
    add("entrance_step",box(1.3,.4,.08),(3.3,-.4,0),(.48,.48,.45))
    # Original furniture, rough geometry for collision and scale checks.
    add("table_top",box(1.4,.8,.08),(1,3.2,.85),(.45,.27,.14))
    for i,(x,y) in enumerate(((1.05,3.25),(2.28,3.25),(1.05,3.88),(2.28,3.88))):
        add(f"table_leg_{i}",box(.07,.07,.7),(x,y,.15),(.35,.20,.11))
    add("counter",box(2,.6,.9),(5.2,5.1,.15),(.69,.69,.63))
    return items

def bootstrap_records():
    """Experimental TES3 RPG records only; no character assets included."""
    race = struct.pack("<14i16i4fi", *([-1,0]*7), *([40]*16), 1.,1.,1.,1.,1)
    klass = struct.pack("<13iB3xi", 0,5,0,*range(10),1,0)
    stats = struct.pack("<h8B27Bx3H3Bxi",1,*([40]*8),*([20]*27),100,0,100,50,0,0,0)
    return [
        record("RACE",sub("NAME",cstr("lc_human"))+sub("FNAM",cstr("Human"))+sub("RADT",race)),
        record("CLAS",sub("NAME",cstr("lc_survivor"))+sub("FNAM",cstr("Survivor"))+sub("CLDT",klass)),
        record("NPC_",sub("NAME",cstr("player"))+sub("FNAM",cstr("Survivor"))+
               sub("RNAM",cstr("lc_human"))+sub("CNAM",cstr("lc_survivor"))+
               sub("NPDT",stats)+sub("FLAG",struct.pack("<I",8))),
    ]

def export(out, bootstrap=False):
    out = Path(out)
    meshes = out / "meshes" / "lastcolony"
    meshes.mkdir(parents=True, exist_ok=True)
    objects = scene()
    records=bootstrap_records() if bootstrap else []
    for name, mesh, position, color in objects:
        (meshes/(name+".dae")).write_text(dae(mesh,color),encoding="utf-8")
        records.append(record("STAT",sub("NAME",cstr(name))+sub("MODL",cstr("lastcolony/"+name+".dae"))))
    # TES3 version 1.3 legacy record format, compatible with OpenMW's ESM3 reader.
    cell = sub("NAME",cstr(CELL_NAME))+sub("DATA",struct.pack("<iii",1,0,0))
    cell += sub("AMBI",struct.pack("<IIIf",0x00909090,0x00ffffff,0x00606060,0.0))
    for index,(name,mesh,position,color) in enumerate(objects,1):
        cell += sub("FRMR",struct.pack("<I",index))+sub("NAME",cstr(name))
        cell += sub("DATA",struct.pack("<6f",*(v*UNITS_PER_METRE for v in position),0,0,0))
    records.append(record("CELL",cell))
    header = struct.pack("<fI32s256sI",1.3,1,b"Last Colony",b"Original editor geometry test",len(records))
    (out/("lastcolony-bootstrap.omwgame" if bootstrap else "lastcolony-preview.omwgame")).write_bytes(record("TES3",sub("HEDR",header))+b"".join(records))
    return len(objects)

if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,default=Path("build/preview/data"))
    parser.add_argument("--bootstrap",action="store_true",help="Include experimental RPG records; not a playable game yet")
    args=parser.parse_args()
    print(f"Exported {export(args.output,args.bootstrap)} original statics to {args.output}")
