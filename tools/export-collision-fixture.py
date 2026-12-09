"""Extract original static placements from the generated ESM3 test master.

Diagnostic only, not a general ESM parser. Coordinates are engine units.
Stationary ACTI refs are included; known MISC/CONT/NPC refs are validated but excluded.
Reject unknown refs, rotations and unsupported layouts instead of guessing.
"""
import argparse
import math
from pathlib import Path, PurePosixPath
import struct

def chunks(data,header):
    at=0
    while at<len(data):
        if len(data)-at<header:
            raise ValueError("Truncated record header")
        tag,size=struct.unpack_from("<4sI",data,at)
        end=at+header+size
        if end>len(data):
            raise ValueError("Truncated record body")
        yield tag,data[at+header:end]
        at=end

def string(value):
    if not value.endswith(b"\0") or b"\0" in value[:-1]:
        raise ValueError("Expected a terminated string")
    result=value[:-1].decode("ascii")
    if not result or any(c.isspace() for c in result):
        raise ValueError("Invalid static identifier or model path")
    return result

def placements(master):
    models={}
    interactive=set()
    cells=[]
    for tag,body in chunks(Path(master).read_bytes(),16):
        if tag in (b"STAT",b"ACTI"):
            fields=dict(chunks(body,8))
            name,model=string(fields[b"NAME"]),string(fields[b"MODL"])
            p=PurePosixPath(model)
            if p.is_absolute() or ".." in p.parts or "\\" in model or p.suffix!=".dae":
                raise ValueError("Unsupported model path")
            if name in models or name in interactive:
                raise ValueError("Duplicate static ID")
            models[name]=model
        elif tag in (b"MISC",b"CONT",b"NPC_",b"CLOT",b"WEAP"):
            name=string(dict(chunks(body,8))[b"NAME"])
            if name in interactive or name in models:
                raise ValueError("Duplicate interactive ID")
            interactive.add(name)
        elif tag==b"CELL":
            cells.append(list(chunks(body,8)))
    if len(cells)!=1:
        raise ValueError("Expected exactly one fixture cell")
    cell=cells[0]
    if [t for t,_ in cell[:3]]!=[b"NAME",b"DATA",b"AMBI"] or cell[0][1]!=b"LC Donor Geometry\0":
        raise ValueError("Unexpected fixture cell")
    refs=cell[3:]
    if len(refs)%3:
        raise ValueError("Unexpected reference layout")
    ids=set()
    for i in range(0,len(refs),3):
        group=refs[i:i+3]
        if [t for t,_ in group]!=[b"FRMR",b"NAME",b"DATA"]:
            raise ValueError("Unsupported reference")
        ref=struct.unpack("<I",group[0][1])[0]
        if ref in ids or ref==0:
            raise ValueError("Duplicate or zero reference number")
        ids.add(ref)
        name=string(group[1][1])
        pos=struct.unpack("<6f",group[2][1])
        if not all(math.isfinite(x) for x in pos) or any(pos[3:]):
            raise ValueError("Unsupported position or rotation")
        if name in interactive:
            continue
        if name not in models:
            raise ValueError("Not a known object: "+name)
        yield name,models[name],pos[:3]

def export(master,output):
    rows=list(placements(master))
    if not rows:
        raise ValueError("No static placements")
    with Path(output).open("w",encoding="ascii",newline="\n") as f:
        f.write(f"LCSTATIC 1 {len(rows)}\n")
        for name,model,pos in rows:
            f.write(f"{name} {model} "+" ".join(format(x,".9g") for x in pos)+"\n")
    return len(rows)

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("master",type=Path)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    print("Exported static placements:",export(a.master,a.output))
