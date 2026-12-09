import importlib.util
from pathlib import Path
import struct
import math
import tempfile
import unittest
import xml.etree.ElementTree as ET

spec=importlib.util.spec_from_file_location("preview",Path(__file__).resolve().parents[1]/"tools"/"generate-preview.py")
preview=importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)

def chunks(data, header_size):
    offset=0
    while offset<len(data):
        tag,size=struct.unpack_from("<4sI",data,offset)
        start=offset+header_size
        end=start+size
        if end>len(data):
            raise ValueError("truncated record")
        yield tag,data[start:end]
        offset=end

class PreviewTest(unittest.TestCase):
    def test_export(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder)
            count=preview.export(root)
            content=(root/"lastcolony-preview.omwgame").read_bytes()
            records=list(chunks(content,16))
            self.assertEqual(records[0][0],b"TES3")
            header=dict(chunks(records[0][1],8))[b"HEDR"]
            self.assertEqual(struct.unpack_from("<I",header,296)[0],len(records)-1)
            self.assertEqual(len(records),count+2)
            ids=set()
            for tag,data in records[1:-1]:
                self.assertEqual(tag,b"STAT")
                fields=dict(chunks(data,8))
                ids.add(fields[b"NAME"])
                mesh=root/"meshes"/fields[b"MODL"].rstrip(b"\0").decode("ascii")
                tree=ET.parse(mesh)
                ns={"c":"http://www.collada.org/2005/11/COLLADASchema"}
                tri=tree.find(".//c:triangles",ns)
                points=tree.find(".//c:float_array",ns)
                indices=[int(v) for v in tri.find("c:p",ns).text.split()]
                self.assertEqual(len(indices),6*int(tri.attrib["count"]))
                self.assertLess(max(indices[::2]),int(points.attrib["count"])//3)
                normals=tree.find(".//c:float_array[@id='normals-array']",ns)
                self.assertLess(max(indices[1::2]),int(normals.attrib["count"])//3)
                self.assertEqual(tri.find("c:input[@semantic='NORMAL']",ns).attrib["offset"],"1")
                vectors=list(map(float,normals.text.split()))
                for i in range(0,len(vectors),3):
                    self.assertAlmostEqual(math.sqrt(sum(x*x for x in vectors[i:i+3])),1,places=7)
            cell=list(chunks(records[-1][1],8))
            self.assertEqual(records[-1][0],b"CELL")
            refs=[data for tag,data in cell[3:] if tag==b"NAME"]
            self.assertEqual(set(refs),ids)
            self.assertEqual(len(refs),count)
            self.assertEqual(len({data for tag,data in cell if tag==b"FRMR"}),count)
    def test_bootstrap_records(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder)
            preview.export(root,bootstrap=True)
            records=list(chunks((root/"lastcolony-bootstrap.omwgame").read_bytes(),16))
            self.assertEqual([tag for tag,_ in records[1:4]],[b"RACE",b"CLAS",b"NPC_"])
            race,klass,npc=[dict(chunks(data,8)) for _,data in records[1:4]]
            self.assertEqual(len(race[b"RADT"]),140)
            self.assertEqual(len(klass[b"CLDT"]),60)
            self.assertEqual(len(npc[b"NPDT"]),52)
            self.assertEqual(npc[b"RNAM"],race[b"NAME"])
            self.assertEqual(npc[b"CNAM"],klass[b"NAME"])
            self.assertEqual(npc[b"NAME"],b"player\0")
    def test_flat_normal_orientation(self):
        # Every convex prism face should point away from its centre.
        for name,mesh,_,_ in preview.scene():
            vertices,triangles=mesh
            center=[sum(p[i] for p in vertices)/len(vertices) for i in range(3)]
            for (a,b,c),n in zip(triangles,preview.face_normals(mesh)):
                midpoint=[(vertices[a][i]+vertices[b][i]+vertices[c][i])/3 for i in range(3)]
                self.assertGreater(sum((midpoint[i]-center[i])*n[i] for i in range(3)),0,name)
        with self.assertRaises(ValueError):
            preview.face_normals(([(0,0,0),(1,0,0),(2,0,0)],[(0,1,2)]))

    def test_roof_geometry(self):
        objects={name:mesh for name,mesh,_,_ in preview.scene()}
        for name in ("lc_roof_left","lc_roof_right"):
            vertices,_=objects[name]
            self.assertEqual(len(vertices),8)
            levels={x:[] for x,y,z in vertices}
            for x,y,z in vertices:
                levels[x].append(z)
            for values in levels.values():
                self.assertAlmostEqual(max(values)-min(values),.12)
    def test_repeatable(self):
        with tempfile.TemporaryDirectory() as a,tempfile.TemporaryDirectory() as b:
            preview.export(a)
            preview.export(b)
            files=lambda d:{p.relative_to(d):p.read_bytes() for p in Path(d).rglob("*") if p.is_file()}
            self.assertEqual(files(a),files(b))

if __name__=="__main__":
    unittest.main()
