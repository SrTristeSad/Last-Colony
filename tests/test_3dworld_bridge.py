import importlib.util
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parents[1]
def load(name,path):
    spec=importlib.util.spec_from_file_location(name,ROOT/path)
    mod=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod
hooks=load("hooks","tools/patch-3dworld-export.py")
bridge=load("bridge","tools/import-3dworld.py")

class BridgeTest(unittest.TestCase):
    def test_pinned_hooks(self):
        for name,transform in (("city_gen.cpp",hooks.roads),("gen_buildings.cpp",hooks.buildings)):
            src=(ROOT/"vendor"/"3DWorld"/"src"/name).read_text(encoding="utf-8")
            patched=transform(src)
            self.assertIn(hooks.MARK,patched)
            self.assertEqual(transform(patched),patched)
    def test_geometry(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            path=root/"fixture.csv"
            path.write_text(",".join(bridge.FIELDS)+"\nwall,0,0,10,20,30,12,21,36,0,0\nroom,0,0,10,20,30,12,21,36,0,0\n",encoding="utf-8")
            self.assertEqual(bridge.convert([path],root/"out",.5,(10,20,30)),(1,1))
            mesh=next((root/"out").rglob("*.dae"))
            tree=ET.parse(mesh)
            arr=tree.find(".//{http://www.collada.org/2005/11/COLLADASchema}float_array")
            vals=list(map(float,arr.text.split()))
            self.assertAlmostEqual(max(vals[0::3]),bridge.preview.UNITS_PER_METRE,places=4)
            self.assertAlmostEqual(max(vals[2::3]),3*bridge.preview.UNITS_PER_METRE,places=4)
            self.assertTrue((root/"out"/"lastcolony-donor.omwgame").is_file())
    def test_reject_bad_scale(self):
        with self.assertRaises(ValueError): bridge.convert([],Path("."),0,(0,0,0))

if __name__=="__main__":
    unittest.main()
