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
        "floor,1,0,15,15,-.12,23,21,.03,0,0",
        "wall,1,0,15,20.8,.03,23,21,2.8,0,0",
        "wall,1,1,15,15,.03,15.2,20.8,2.8,1,0",
        "wall,1,2,22.8,15,.03,23,20.8,2.8,1,0",
        "wall,1,3,15,15,.03,18,15.2,2.8,0,0",
        "wall,1,4,19.2,15,.03,23,15.2,2.8,0,0",
    ]
    with tempfile.TemporaryDirectory() as d:
        csv=Path(d)/"demo.csv"
        csv.write_text(",".join(bridge.FIELDS)+"\n"+"\n".join(rows)+"\n",encoding="ascii")
        return bridge.convert([csv],output,1,(0,0,0))

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,default=Path("build/traffic-demo/data"))
    args=p.parse_args()
    print("Imported, skipped:",generate(args.output))
