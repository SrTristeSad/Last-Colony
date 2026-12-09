"""Import a subset of real 3DWorld CSV geometry to an OpenMW editor cell.

Requires explicit donor units-to-metres scale and origin. Roads preserve slope; intersections are flat surfaces. Bounds for rooms,
buildings, plots, and furniture are metadata, not actual mesh geometry.
No full building shell or terrain generation is claimed.
"""
import argparse
import csv
import importlib.util
import math
import json
from pathlib import Path
import struct

spec=importlib.util.spec_from_file_location("preview",Path(__file__).with_name("generate-preview.py"))
preview=importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)
FIELDS="kind owner index x1 y1 z1 x2 y2 z2 type flags".split()
COLORS={"wall":(.78,.73,.63),"floor":(.59,.50,.39),"ceiling":(.82,.82,.78),
        "road":(.19,.21,.22),"intersection":(.19,.21,.22)}
def read_rows(paths):
    for path in paths:
        with Path(path).open(newline="",encoding="utf-8") as f:
            reader=csv.DictReader(f)
            if reader.fieldnames!=FIELDS: raise ValueError("Unsupported export schema: "+str(path))
            for row in reader: yield row

def road_mesh(size, axis, reverse, thickness=.12):
    """The donor road z bounds are endpoint surface heights, not thickness."""
    width,depth,rise=size
    if axis not in (0,1) or reverse not in (0,1) or min(width,depth)<=0 or rise<0:
        raise ValueError("Invalid road geometry")
    xy=[(0,0),(width,0),(width,depth),(0,depth)]
    def elevation(x,y):
        t=(x/width,y/depth)[axis]
        return rise*(1-t if reverse else t)
    vertices=[(x,y,elevation(x,y)+dz) for dz in (-thickness,0) for x,y in xy]
    triangles=[(0,2,1),(0,3,2),(4,5,6),(4,6,7)]
    for i in range(4):
        j=(i+1)%4
        triangles.extend(((i,j,j+4),(i,j+4,i+4)))
    return vertices,triangles

def road_endpoints(low,high,axis,reverse):
    ends=[]
    for i in (0,1):
        p=[(a+b)/2 for a,b in zip(low,high)]
        p[axis]=(low,high)[i][axis]
        p[2]=(low,high)[i^reverse][2]
        ends.append(p)
    return ends

def make_traffic_graph(roads, intersections, tolerance=.25):
    """Provisional graph of road centrelines. No lane or traffic simulation yet.
    Match road ends against intersection bounds with a height tolerance.
    Unmatched ends are not guessed into a junction.
    """
    nodes={}
    edges=[]
    for key,owner,low,high in sorted(intersections):
        nodes[key]={"position":[(low[0]+high[0])/2,(low[1]+high[1])/2,high[2]],"kind":"intersection"}
    # Index junction bounds on 16m spatial bins rather than compare every road
    # with every intersection.
    bins={}
    def tile(v): return math.floor(v/16)
    for item in intersections:
        key,owner,low,high=item
        for x in range(tile(low[0]-tolerance),tile(high[0]+tolerance)+1):
            for y in range(tile(low[1]-tolerance),tile(high[1]+tolerance)+1):
                bins.setdefault((x,y),[]).append(item)
    def endpoint(key,owner,point):
        candidates=[]
        for j,city,low,high in bins.get((tile(point[0]),tile(point[1])),[]):
            if (low[0]-tolerance<=point[0]<=high[0]+tolerance and
                low[1]-tolerance<=point[1]<=high[1]+tolerance and
                abs(point[2]-high[2])<=tolerance):
                candidates.append((city!=owner,math.dist(point,nodes[j]["position"]),j))
        if candidates:
            return min(candidates)[2]
        # Exact endpoint reuse (millimetre precision), not arbitrary proximity.
        node="end:"+":".join(str(round(v*1000)) for v in point)
        nodes.setdefault(node,{"position":point,"kind":"endpoint"})
        return node
    for key,owner,width,points in sorted(roads):
        a,b=[endpoint(key,owner,p) for p in points]
        if a==b: continue
        path=[nodes[a]["position"],*points,nodes[b]["position"]]
        path=[p for i,p in enumerate(path) if i==0 or math.dist(p,path[i-1])>1e-6]
        edges.append({"id":key,"from":a,"to":b,"width_m":width,
                      "length_m":sum(math.dist(p,q) for p,q in zip(path,path[1:])),
                      "polyline_m":path,"bidirectional":True})
    return {"version":1,"units":"metres","axis_up":"Z","nodes":nodes,"edges":edges,
            "connectivity":"geometric-provisional"}

def write_native_graph(path, graph):
    # Deliberately simple, versioned interchange; all coordinates are metres.
    with Path(path).open("w",encoding="ascii",newline="\n") as f:
        f.write("LCROADS 1\n")
        f.write(str(len(graph["edges"]))+"\n")
        for e in graph["edges"]:
            points=e["polyline_m"]
            f.write(f'{e["id"]} {e["from"]} {e["to"]} {e["width_m"]:.9g} {int(e["bidirectional"])} {len(points)}\n')
            for p in points:
                f.write(" ".join(format(v,".12g") for v in p)+"\n")

def convert(paths, out, scale, origin, *, extra_statics=()):
    if not math.isfinite(scale) or scale<=0 or not all(math.isfinite(x) for x in origin):
        raise ValueError("Scale and origin must be finite, scale positive")
    out=Path(out)
    meshes=out/"meshes"/"lastcolony"/"donor"
    meshes.mkdir(parents=True,exist_ok=True)
    records=[]
    refs=[]
    ids=set()
    skipped=0
    roads=[]
    intersections=[]
    for row in read_rows(paths):
        kind=row["kind"]
        if kind not in COLORS:
            skipped+=1
            continue
        owner,index,typ=map(int,(row["owner"],row["index"],row["type"]))
        if min(owner,index,typ)<0: raise ValueError("Negative source identifier")
        name=f"lc_d_{kind}_{owner}_{typ}_{index}"
        if name in ids: raise ValueError("Duplicate donor ID: "+name)
        ids.add(name)
        low=[(float(row[f"{a}1"])-o)*scale for a,o in zip("xyz",origin)]
        high=[(float(row[f"{a}2"])-o)*scale for a,o in zip("xyz",origin)]
        size=[b-a for a,b in zip(low,high)]
        if not all(math.isfinite(v) for v in low+high+size): raise ValueError("Nonfinite donor bounds")
        if kind in ("road","intersection"):
            if min(size[:2])<=0 or size[2]<0:
                skipped+=1
                continue
            if kind=="road":
                reverse=int(row["flags"])
                mesh=road_mesh(size,typ,reverse)
                roads.append((name,owner,size[1-typ],road_endpoints(low,high,typ,reverse)))
            else:
                # Donor intersection surface is at z2.
                mesh=road_mesh([*size[:2],0],0,0)
                low[2]=high[2]
                intersections.append((name,owner,low,high))
        else:
            if min(size)<=0:
                skipped+=1
                continue
            mesh=preview.box(*size)
        (meshes/(name+".dae")).write_text(preview.dae(mesh,COLORS[kind]),encoding="utf-8")
        records.append(preview.record("STAT",preview.sub("NAME",preview.cstr(name))+preview.sub("MODL",preview.cstr("lastcolony/donor/"+name+".dae"))))
        refs.append((name,low))
    if not refs: raise ValueError("No usable donor geometry")
    # Optional original, metre-based scene pieces. They are not donor rows
    # and must not enter the traffic graph. Real donor imports use none.
    originals=out/"meshes"/"lastcolony"/"demo"
    for name,mesh,pos,color in extra_statics:
        if (not name.startswith("lc_demo_") or not name.isascii()
                or not name.replace("_","").isalnum() or name in ids):
            raise ValueError("Invalid or duplicate original static ID: "+name)
        if len(pos)!=3 or not all(math.isfinite(v) for v in pos):
            raise ValueError("Invalid original static placement")
        ids.add(name)
        originals.mkdir(parents=True,exist_ok=True)
        (originals/(name+".dae")).write_text(preview.dae(mesh,color),encoding="utf-8")
        records.append(preview.record("STAT",preview.sub("NAME",preview.cstr(name))
            +preview.sub("MODL",preview.cstr("lastcolony/demo/"+name+".dae"))))
        refs.append((name,pos))
    cell=preview.sub("NAME",preview.cstr("LC Donor Geometry"))
    cell+=preview.sub("DATA",struct.pack("<iii",1,0,0))
    cell+=preview.sub("AMBI",struct.pack("<IIIf",0x00909090,0x00ffffff,0x00606060,0.0))
    for i,(name,pos) in enumerate(refs,1):
        cell+=preview.sub("FRMR",struct.pack("<I",i))+preview.sub("NAME",preview.cstr(name))
        cell+=preview.sub("DATA",struct.pack("<6f",*(x*preview.UNITS_PER_METRE for x in pos),0,0,0))
    records.append(preview.record("CELL",cell))
    header=struct.pack("<fI32s256sI",1.3,1,b"Last Colony",b"3DWorld geometry import prototype",len(records))
    (out/"lastcolony-donor.omwgame").write_bytes(preview.record("TES3",preview.sub("HEDR",header))+b"".join(records))
    graph=make_traffic_graph(roads,intersections)
    (out/"lastcolony-traffic.json").write_text(json.dumps(graph,indent=2,sort_keys=True)+"\n",encoding="utf-8")
    write_native_graph(out/"lastcolony-traffic.lcr",graph)
    return len(refs),skipped

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("csv",type=Path,nargs="+")
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--metres-per-unit",type=float,required=True)
    p.add_argument("--origin",type=float,nargs=3,required=True)
    a=p.parse_args()
    print("Imported, skipped:",convert(a.csv,a.output,a.metres_per_unit,a.origin))
