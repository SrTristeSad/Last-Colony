import importlib.util
from pathlib import Path
import tempfile
import json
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
    def test_sloped_roads_and_junctions(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            p=root/"roads.csv"
            p.write_text(",".join(bridge.FIELDS)+"\n"
                "intersection,0,0,0,0,0,4,4,0,2,0\n"
                "road,0,0,4,1,0,14,3,2,0,0\n"
                "intersection,0,1,14,0,2,18,4,2,2,0\n"
                "road,0,1,15,4,0,17,14,2,1,1\n"
                "intersection,0,2,14,14,0,18,18,0,2,0\n"
                "road,0,2,30,0,0,40,2,0,0,0\n",encoding="utf-8")
            self.assertEqual(bridge.convert([p],root/"out",1,(0,0,0)),(6,0))
            graph=json.loads((root/"out"/"lastcolony-traffic.json").read_text())
            self.assertTrue((root/"out"/"lastcolony-traffic.lcr").read_text().startswith("LCROADS 1\n3\n"))
            self.assertEqual(len(graph["edges"]),3)
            by_id={e["id"]:e for e in graph["edges"]}
            edges=[by_id[name] for name in ("lc_d_road_0_0_0","lc_d_road_0_1_1","lc_d_road_0_0_2")]
            self.assertEqual(edges[0]["to"],edges[1]["from"])
            self.assertEqual(edges[0]["polyline_m"][1:3],[[4,2,0],[14,2,2]])
            self.assertEqual(edges[1]["polyline_m"][1:3],[[16,4,2],[16,14,0]])
            self.assertAlmostEqual(edges[0]["width_m"],2)
            self.assertEqual(graph["nodes"][edges[2]["from"]]["kind"],"endpoint")
            verts,_=bridge.road_mesh([10,2,2],0,1)
            self.assertEqual([p[2] for p in verts[4:]],[2,0,0,2])
            self.assertAlmostEqual(verts[0][2],1.88)
            for axis in (0,1):
                for reverse in (0,1):
                    mesh=bridge.road_mesh([10,2,2],axis,reverse)
                    normals=bridge.preview.face_normals(mesh)
                    self.assertLess(normals[0][2],0)
                    self.assertGreater(normals[2][2],0)
                    # Surface normal follows the slope, not a flat vertical approximation.
                    self.assertGreater(abs(normals[2][axis]),.1)
                    self.assertGreater(normals[2][axis] if reverse else -normals[2][axis],0)
    def test_height_separation(self):
        graph=bridge.make_traffic_graph(
            [("bridge",0,2,[[4,2,5],[14,2,5]])],
            [("junction",0,[0,0,0],[4,4,0])])
        self.assertNotEqual(graph["edges"][0]["from"],"junction")
    def test_reject_bad_scale(self):
        with self.assertRaises(ValueError): bridge.convert([],Path("."),0,(0,0,0))

if __name__=="__main__":
    unittest.main()
