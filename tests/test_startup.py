import importlib.util
from pathlib import Path
import struct
import tempfile
import unittest
from collections import Counter

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("startup",ROOT/"tools/generate-startup.py")
startup=importlib.util.module_from_spec(spec)
spec.loader.exec_module(startup)

def fields(data):
    pos=16
    out={}
    while pos<len(data):
        tag,size=struct.unpack_from("<4sI",data,pos)
        pos+=8
        if pos+size>len(data): raise ValueError("Truncated subrecord")
        out.setdefault(tag,[]).append(data[pos:pos+size])
        pos+=size
    return out

class StartupTests(unittest.TestCase):
    def test_master(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            count=startup.generate(out)
            recs=list(startup.payload_records((out/startup.GAME).read_bytes()))
            self.assertEqual(recs[0][0],b"TES3")
            self.assertEqual(len(recs)-1,count)
            header=fields(recs[0][1])
            self.assertEqual(struct.unpack_from("<I",header[b"HEDR"][0],296)[0],count)
            self.assertNotIn(b"MAST",header)
            counts=Counter(tag for tag,_ in recs)
            self.assertEqual(counts[b"GMST"],1521)
            self.assertEqual(counts[b"GLOB"],10)
            self.assertEqual(counts[b"SKIL"],27)
            self.assertEqual(counts[b"MGEF"],143)
            self.assertEqual(counts[b"NPC_"],1)
            self.assertEqual(counts[b"CELL"],1)
            gmsts={fields(raw)[b"NAME"][0].rstrip(b"\0"):fields(raw) for tag,raw in recs if tag==b"GMST"}
            self.assertAlmostEqual(struct.unpack("<f",gmsts[b"fSwimHeightScale"][b"FLTV"][0])[0],.9,places=5)
            npc=next(fields(raw) for tag,raw in recs if tag==b"NPC_")
            self.assertEqual(npc[b"NAME"][0],b"player\0")
            cell=next(fields(raw) for tag,raw in recs if tag==b"CELL")
            self.assertEqual(cell[b"NAME"][0],b"LC Donor Geometry\0")
            self.assertTrue((out/"lastcolony-traffic.lcr").is_file())
            self.assertFalse((out/"lastcolony-donor.omwgame").exists())
    def test_no_missing_numeric_settings(self):
        source=startup.DEFAULTS.read_text(encoding="utf-8")
        self.assertEqual(len(startup.numeric_defaults(source,"Floats",258,float)),258)
        self.assertEqual(len(startup.numeric_defaults(source,"Ints",89,int)),89)

if __name__=="__main__":
    unittest.main()
