"""Import a subset of real 3DWorld CSV geometry to an OpenMW editor cell.

Requires explicit donor units-to-metres scale and origin. Bounds for rooms,
buildings, plots, and furniture are metadata, not actual mesh geometry.
No full building shell or terrain generation is claimed.
"""
import argparse
import csv
import importlib.util
import math
from pathlib import Path
import struct

spec=importlib.util.spec_from_file_location("preview",Path(__file__).with_name("generate-preview.py"))
preview=importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)
FIELDS="kind owner index x1 y1 z1 x2 y2 z2 type flags".split()
COLORS={"wall":(.78,.73,.63),"floor":(.59,.50,.39),"ceiling":(.82,.82,.78)}
def read_rows(paths):
    for path in paths:
        with Path(path).open(newline="",encoding="utf-8") as f:
            reader=csv.DictReader(f)
            if reader.fieldnames!=FIELDS: raise ValueError("Unsupported export schema: "+str(path))
            for row in reader: yield row

def convert(paths, out, scale, origin):
    if not math.isfinite(scale) or scale<=0 or not all(math.isfinite(x) for x in origin):
        raise ValueError("Scale and origin must be finite, scale positive")
    out=Path(out)
    meshes=out/"meshes"/"lastcolony"/"donor"
    meshes.mkdir(parents=True,exist_ok=True)
    records=[]
    refs=[]
    ids=set()
    skipped=0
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
        if min(size)<=0:
            skipped+=1
            continue
        (meshes/(name+".dae")).write_text(preview.dae(preview.box(*size),COLORS[kind]),encoding="utf-8")
        records.append(preview.record("STAT",preview.sub("NAME",preview.cstr(name))+preview.sub("MODL",preview.cstr("lastcolony/donor/"+name+".dae"))))
        refs.append((name,low))
    if not refs: raise ValueError("No usable wall/floor/ceiling geometry")
    cell=preview.sub("NAME",preview.cstr("LC Donor Geometry"))
    cell+=preview.sub("DATA",struct.pack("<iii",1,0,0))
    cell+=preview.sub("AMBI",struct.pack("<IIIf",0x00909090,0x00ffffff,0x00606060,0.0))
    for i,(name,pos) in enumerate(refs,1):
        cell+=preview.sub("FRMR",struct.pack("<I",i))+preview.sub("NAME",preview.cstr(name))
        cell+=preview.sub("DATA",struct.pack("<6f",*(x*preview.UNITS_PER_METRE for x in pos),0,0,0))
    records.append(preview.record("CELL",cell))
    header=struct.pack("<fI32s256sI",1.3,1,b"Last Colony",b"3DWorld geometry import prototype",len(records))
    (out/"lastcolony-donor.omwgame").write_bytes(preview.record("TES3",preview.sub("HEDR",header))+b"".join(records))
    return len(refs),skipped

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("csv",type=Path,nargs="+")
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--metres-per-unit",type=float,required=True)
    p.add_argument("--origin",type=float,nargs=3,required=True)
    a=p.parse_args()
    print("Imported, skipped:",convert(a.csv,a.output,a.metres_per_unit,a.origin))
