import importlib.util
from pathlib import Path
import struct
import math
import json
import re
import tempfile
import unittest
import xml.etree.ElementTree as ET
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
    def test_isolated_profile(self):
        spec=importlib.util.spec_from_file_location("launcher",ROOT/"tools/launch-startup.py")
        launcher=importlib.util.module_from_spec(spec)
        spec.loader.exec_module(launcher)
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            existing=root/"existing"
            existing.mkdir()
            (existing/"openmw.cfg").write_text("content=Morrowind.esm\n")
            with self.assertRaises(ValueError): launcher.prepare_profile(existing)
            self.assertEqual((existing/"openmw.cfg").read_text(),"content=Morrowind.esm\n")
            profile=root/"preview"
            data=launcher.prepare_profile(profile)
            self.assertEqual(launcher.prepare_profile(profile),data)
            cmd=launcher.command(root/"openmw",root/"resources",profile,data)
            self.assertIn(str(root/"resources/vfs-mw"),cmd)
            self.assertIn("config",cmd)
            self.assertNotIn("Morrowind.esm",cmd)
            self.assertIn(startup.SCRIPT_LIST,cmd)
            self.assertTrue((data/startup.SCRIPT_LIST).is_file())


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
            self.assertEqual(counts[b"NPC_"],4)
            self.assertEqual(counts[b"CELL"],1)
            self.assertEqual(counts[b"MISC"],10)
            self.assertEqual(counts[b"CLOT"],3)
            self.assertEqual(counts[b"WEAP"],3)
            self.assertEqual(counts[b"ACTI"],3)
            self.assertEqual(counts[b"DOOR"],2)
            self.assertEqual(counts[b"CONT"],2)
            gmsts={fields(raw)[b"NAME"][0].rstrip(b"\0"):fields(raw) for tag,raw in recs if tag==b"GMST"}
            self.assertAlmostEqual(struct.unpack("<f",gmsts[b"fSwimHeightScale"][b"FLTV"][0])[0],.9,places=5)
            npc=next(fields(raw) for tag,raw in recs if tag==b"NPC_")
            self.assertEqual(npc[b"NAME"][0],b"player\0")
            cell=next(fields(raw) for tag,raw in recs if tag==b"CELL")
            self.assertEqual(cell[b"NAME"][0],b"LC Donor Geometry\0")
            self.assertTrue((out/"lastcolony-traffic.lcr").is_file())
            self.assertFalse((out/"lastcolony-donor.omwgame").exists())
            ns={"c":"http://www.collada.org/2005/11/COLLADASchema"}
            models=out/"meshes"/"lastcolony"/"actors"
            for name in ("survivor.dae","survivor-first.dae"):
                tree=ET.parse(models/name)
                all_nodes=tree.findall(".//c:node",ns)
                nodes={n.attrib["name"]:n for n in all_nodes}
                self.assertEqual(len(nodes),len(all_nodes))
                for node in all_nodes:
                    self.assertEqual(node.attrib["id"],node.attrib["name"])
                    self.assertRegex(node.attrib["name"],r"^[A-Za-z_][A-Za-z0-9_.-]*$")
                self.assertIn("Camera",nodes)
                self.assertIn("Head",nodes)
                self.assertIn("Bip01_L_UpperArm",nodes)
                self.assertEqual("Collision" in nodes,name=="survivor.dae")
                self.assertEqual("Bip01_L_Thigh" in nodes,name=="survivor.dae")
                # Read the shared C++ contract so XML and native binder cannot
                # silently diverge when a joint name is changed.
                header=(ROOT/"engine/openmw/apps/openmw/mwrender/lastcolonygait.hpp").read_text(encoding="utf-8")
                names=re.search(r"jointNames\s*=\s*\{([^}]+)\}",header).group(1)
                expected=re.findall(r'"([^"]+)"',names)
                self.assertEqual(len(expected),12)
                for i,joint in enumerate(expected):
                    self.assertEqual(joint in nodes,name=="survivor.dae" or i<6)
                geometries=tree.findall(".//c:geometry",ns)
                self.assertGreater(len(geometries),4)
                for g in geometries:
                    arr=g.find(".//c:float_array",ns)
                    self.assertEqual(len(arr.text.split()),int(arr.attrib["count"]))
                    tri=g.find(".//c:triangles",ns)
                    ids=list(map(int,tri.find("c:p",ns).text.split()))
                    self.assertEqual(len(ids),6*int(tri.attrib["count"]))
                    self.assertLess(max(ids[::2]),int(arr.attrib["count"])//3)
                    normal_id=tri.find("c:input[@semantic='NORMAL']",ns).attrib["source"][1:]
                    normal_arr=g.find(f".//c:source[@id='{normal_id}']/c:float_array",ns)
                    nv=list(map(float,normal_arr.text.split()))
                    self.assertEqual(len(nv),int(normal_arr.attrib["count"]))
                    self.assertLess(max(ids[1::2]),len(nv)//3)
                    for i in range(0,len(nv),3):
                        self.assertAlmostEqual(math.sqrt(sum(x*x for x in nv[i:i+3])),1,places=7)
                    if g.attrib["id"]!="collision-box-geo":
                        self.assertEqual(ids[::2],ids[1::2])
                        self.assertEqual(len(nv),int(arr.attrib["count"]))
            tree=ET.parse(models/"survivor.dae")
            c=tree.find(".//c:geometry[@id='collision-box-geo']//c:float_array",ns)
            values=list(map(float,c.text.split()))
            scale=startup.preview.UNITS_PER_METRE
            self.assertAlmostEqual(min(values[0::3])/scale,-.32,places=5)
            self.assertAlmostEqual(max(values[0::3])/scale,.32,places=5)
            self.assertAlmostEqual(min(values[2::3]),0,places=5)
            self.assertAlmostEqual(max(values[2::3])/scale,1.8,places=5)
    def test_neighborhood(self):
        objects=startup.traffic.original_neighborhood()
        by_id={name:(mesh,pos,color) for name,mesh,pos,color in objects}
        self.assertEqual(len(by_id),len(objects))
        self.assertGreaterEqual(len(objects),60)
        self.assertLess(len(objects),100)
        for house in ("house_a","house_b"):
            for name in ("roof_left","roof_right","front_left_sill","door_lintel",
                         "table_top","partition","floor","path"):
                self.assertIn("lc_demo_"+house+"_"+name,by_id)
        # Paths and front openings align, with no building overlapping a road.
        for name,(mesh,pos,_) in by_id.items():
            vertices,_=mesh
            self.assertTrue(startup.preview.face_normals(mesh))
            if name.startswith("lc_demo_house_"):
                self.assertGreaterEqual(min(v[1]+pos[1] for v in vertices),6)
                self.assertLessEqual(max(v[0]+pos[0] for v in vertices),54)
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            records=list(startup.payload_records((out/startup.GAME).read_bytes()))
            statics={fields(raw)[b"NAME"][0].rstrip(b"\0").decode():fields(raw)
                     for tag,raw in records if tag in (b"STAT",b"ACTI",b"DOOR")}
            cell=next(fields(raw) for tag,raw in records if tag==b"CELL")
            refs=[n.rstrip(b"\0").decode() for n in cell[b"NAME"][1:]]
            placed=startup.loot.PLACEMENTS+startup.infected.PLACEMENTS+startup.survival.PLACEMENTS+startup.weapons.PLACEMENTS+startup.shelter.PLACEMENTS
            self.assertEqual(set(refs),set(statics)|{name for name,_ in placed})
            self.assertEqual(len(refs),len(set(refs)))
            self.assertEqual(len(refs),9+len(objects)+len(placed)+len(startup.art.PLACEMENTS))
            for name in by_id:
                modl=statics[name][b"MODL"][0].rstrip(b"\0").decode()
                self.assertTrue((out/"meshes"/modl).is_file())
            graph=json.loads((out/"lastcolony-traffic.json").read_text())
            self.assertEqual(len(graph["nodes"]),4)
            self.assertEqual(len(graph["edges"]),4)
            self.assertTrue(all(e["width_m"]==8 and abs(e["length_m"]-60)<1e-6
                                for e in graph["edges"]))
            self.assertTrue(all(e["id"].startswith("lc_d_road_") for e in graph["edges"]))

    def test_shelter_records(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            records=list(startup.payload_records((out/startup.GAME).read_bytes()))
            doors={fields(raw)[b"NAME"][0].rstrip(b"\0").decode():fields(raw)
                   for tag,raw in records if tag==b"DOOR"}
            self.assertEqual(set(doors),{"lc_shelter_door_a","lc_shelter_door_b"})
            for data in doors.values():
                model=data[b"MODL"][0].rstrip(b"\0").decode()
                self.assertTrue((out/"meshes"/model).is_file())

    def test_original_loot(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            records=list(startup.payload_records((out/startup.GAME).read_bytes()))
            items={fields(raw)[b"NAME"][0].rstrip(b"\0").decode():fields(raw)
                   for tag,raw in records if tag==b"MISC"}
            containers={fields(raw)[b"NAME"][0].rstrip(b"\0").decode():fields(raw)
                        for tag,raw in records if tag==b"CONT"}
            self.assertEqual(set(items),{item[0] for item in startup.loot.ITEMS}|{item[0] for item in startup.survival.ITEMS if item[4] is None})
            for item,data in items.items():
                weight,value,flags=struct.unpack("<fii",data[b"MCDT"][0])
                self.assertGreater(weight,0)
                self.assertGreater(value,0)
                self.assertEqual(flags,0)
                model=out/"meshes"/data[b"MODL"][0].rstrip(b"\0").decode()
                self.assertTrue(model.is_file())
                icon=out/"icons"/data[b"ITEX"][0].rstrip(b"\0").decode()
                png=icon.read_bytes()
                self.assertEqual(png[:8],b"\x89PNG\r\n\x1a\n")
                self.assertEqual(struct.unpack_from(">II",png,16),(32,32))
            for name,label,capacity,expected in startup.loot.CONTAINERS:
                data=containers[name]
                self.assertEqual(struct.unpack("<f",data[b"CNDT"][0])[0],capacity)
                self.assertEqual(struct.unpack("<I",data[b"FLAG"][0])[0],8)
                inventory=[]
                total=0
                for raw in data[b"NPCO"]:
                    count,item=struct.unpack("<i32s",raw)
                    item=item.rstrip(b"\0").decode()
                    self.assertIn(item,items)
                    inventory.append((item,count))
                    total+=count*struct.unpack_from("<f",items[item][b"MCDT"][0])[0]
                self.assertEqual(inventory,expected)
                self.assertLess(total,capacity)
            cell=next(fields(raw) for tag,raw in records if tag==b"CELL")
            self.assertEqual(len(cell[b"FRMR"]),len(set(cell[b"FRMR"])))
            self.assertEqual(len(cell[b"NAME"])-1,len(cell[b"FRMR"]))

    def test_workbench_and_scripts(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            recs=list(startup.payload_records((out/startup.GAME).read_bytes()))
            bench=next(fields(raw) for tag,raw in recs if tag==b"ACTI")
            self.assertEqual(bench[b"NAME"][0],b"lc_demo_house_a_counter\0")
            self.assertEqual(bench[b"MODL"][0],b"lastcolony/demo/lc_demo_house_a_counter.dae\0")
            self.assertTrue((out/"meshes"/bench[b"MODL"][0][:-1].decode()).is_file())
            definitions=(out/startup.SCRIPT_LIST).read_text()
            self.assertIn("GLOBAL: scripts/lastcolony/crafting-global.lua",definitions)
            self.assertIn("PLAYER: scripts/lastcolony/crafting-player.lua",definitions)
            for name in ("crafting.lua","crafting-global.lua","crafting-player.lua"):
                self.assertEqual((out/"scripts"/"lastcolony"/name).read_bytes(),
                    (ROOT/"game"/"scripts"/"lastcolony"/name).read_bytes())
            recipe=(out/"scripts"/"lastcolony"/"crafting.lua").read_text()
            ids=set(re.findall(r"'(lc_[a-z_]+)'",recipe))
            self.assertEqual(ids, {i[0] for i in startup.loot.ITEMS if i[0]!="lc_ammo"})

    def test_original_combat_audio(self):
        import wave
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            for name in ("shot","reload","ready","empty"):
                with wave.open(str(out/"sound"/"lastcolony"/(name+".wav")),"rb") as audio:
                    self.assertEqual(audio.getnchannels(),1)
                    self.assertEqual(audio.getsampwidth(),2)
                    self.assertEqual(audio.getframerate(),22050)
                    self.assertGreater(audio.getnframes(),500)
                    self.assertTrue(any(audio.readframes(audio.getnframes())))

    def test_imported_art_and_original_ui(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            ns={"c":"http://www.collada.org/2005/11/COLLADASchema"}
            recs=list(startup.payload_records((out/startup.GAME).read_bytes()))
            statics={fields(raw)[b"NAME"][0][:-1].decode():fields(raw)
                     for tag,raw in recs if tag==b"STAT"}
            for id,name,pos in startup.art.PLACEMENTS:
                mesh=out/"meshes"/statics[id][b"MODL"][0][:-1].decode()
                tree=ET.parse(mesh)
                images=tree.findall(".//c:library_images/c:image/c:init_from",ns)
                self.assertTrue(images)
                for img in images:
                    self.assertTrue((out/img.text).read_bytes().startswith(b"\x89PNG"))
                self.assertTrue(tree.findall(".//c:triangles/c:input[@semantic='TEXCOORD']",ns))
            for name in ("target","tx_cursor","compass","menu_bar_gray","menu_thin_border_top"):
                data=(out/"textures"/(name+".dds")).read_bytes()
                self.assertEqual(data[:4],b"DDS ")
                self.assertEqual(struct.unpack_from("<I",data,4)[0],124)
                h,w=struct.unpack_from("<II",data,12)
                self.assertEqual(len(data),128+w*h*4)

    def test_native_melee_equipment(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            recs=list(startup.payload_records((out/startup.GAME).read_bytes()))
            records={fields(raw)[b"NAME"][0][:-1].decode():fields(raw)
                     for tag,raw in recs if tag==b"WEAP"}
            self.assertEqual(set(records),{w["id"] for w in startup.weapons.WEAPONS})
            for w in startup.weapons.WEAPONS:
                obj=records[w["id"]]
                values=struct.unpack("<fihHffH6Bi",obj[b"WPDT"][0])
                self.assertEqual(len(obj[b"WPDT"][0]),32)
                self.assertEqual(values[2:4],(w["kind"],w["condition"]))
                self.assertEqual(values[7:13],w["damage"])
                model=out/"meshes"/obj[b"MODL"][0][:-1].decode()
                self.assertTrue(model.is_file())
                held=model.with_name(model.stem+"-held.dae")
                self.assertTrue(held.is_file())
                self.assertNotEqual(held.read_bytes(),model.read_bytes())
                ns={"c":"http://www.collada.org/2005/11/COLLADASchema"}
                tree=ET.parse(held)
                coords=tree.find(".//c:source[@id='part0-pos']/c:float_array",ns)
                values_=list(map(float,coords.text.split()))
                self.assertGreater(max(values_[2::3])-min(values_[2::3]),
                    max(values_[1::3])-min(values_[1::3]))
                for image in tree.findall(".//c:library_images/c:image/c:init_from",ns):
                    self.assertTrue((out/image.text).is_file())
                self.assertTrue((out/"icons"/obj[b"ITEX"][0][:-1].decode()).is_file())
            rules=(out/"scripts"/"lastcolony"/"repair.lua").read_text()
            for w in startup.weapons.WEAPONS:
                self.assertIn(w["id"]+"="+str(w["condition"]),rules)
            self.assertIn("GLOBAL: scripts/lastcolony/repair-global.lua",
                (out/startup.SCRIPT_LIST).read_text())

    def test_survival_records(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            recs=list(startup.payload_records((out/startup.GAME).read_bytes()))
            objects={fields(raw)[b"NAME"][0][:-1].decode():(tag,fields(raw))
                     for tag,raw in recs if tag in (b"MISC",b"CLOT")}
            for name,label,weight,value,kind,color,boxes in startup.survival.ITEMS:
                tag,fields_=objects[name]
                self.assertEqual(tag,b"MISC" if kind is None else b"CLOT")
                self.assertTrue((out/"meshes"/fields_[b"MODL"][0][:-1].decode()).is_file())
                self.assertTrue((out/"icons"/fields_[b"ITEX"][0][:-1].decode()).is_file())
                if kind is not None:
                    t,w,v,e=struct.unpack("<ifHH",fields_[b"CTDT"][0])
                    self.assertEqual((t,v,e),(kind,value,0))
                    self.assertAlmostEqual(w,weight,places=5)
            catalog=(out/"scripts"/"lastcolony"/"survival-catalog.lua").read_text()
            self.assertEqual(set(re.findall(r"\b(lc_[a-z_]+)\s*=",catalog)),
                {i[0] for i in startup.survival.ITEMS})
            cfg=(out/startup.SCRIPT_LIST).read_text()
            self.assertIn("GLOBAL: scripts/lastcolony/survival-global.lua",cfg)
            self.assertIn("PLAYER: scripts/lastcolony/survival-player.lua",cfg)

    def test_infected_records(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            recs=list(startup.payload_records((out/startup.GAME).read_bytes()))
            npcs={fields(raw)[b"NAME"][0][:-1].decode():fields(raw) for tag,raw in recs if tag==b"NPC_"}
            self.assertEqual(set(npcs),{"player"}|{name for name,_ in startup.infected.PLACEMENTS})
            for name,pos in startup.infected.PLACEMENTS:
                npc=npcs[name]
                self.assertEqual(npc[b"RNAM"][0],b"lc_human\0")
                self.assertEqual(npc[b"CNAM"][0],b"lc_survivor\0")
                self.assertEqual(len(npc[b"NPDT"][0]),52)
                self.assertEqual(struct.unpack("<H3B3xi",npc[b"AIDT"][0]),(0,0,0,0,0))
                self.assertGreater(pos[2],0)
                variant=startup.infected.VARIANTS[name]
                self.assertEqual(npc[b"FNAM"][0][:-1].decode(),variant["label"])
                self.assertEqual(struct.unpack_from("<H",npc[b"NPDT"][0],38)[0],variant["health"])
                inventory=[]
                for raw in npc[b"NPCO"]:
                    count,item=struct.unpack("<i32s",raw)
                    inventory.append((item.rstrip(b"\0").decode(),count))
                self.assertEqual(inventory,variant["loot"])
                self.assertTrue((out/"meshes"/"lastcolony"/"actors"/(variant["model"]+".dae")).is_file())
            cfg=(out/startup.SCRIPT_LIST).read_text()
            self.assertIn("NPC: scripts/lastcolony/infected-controller.lua",cfg)
            for filename in ("infected-controller.lua","infected-brain.lua"):
                self.assertTrue((out/"scripts"/"lastcolony"/filename).is_file())

    def test_collision_manifest(self):
        spec=importlib.util.spec_from_file_location("manifest",ROOT/"tools/export-collision-fixture.py")
        manifest=importlib.util.module_from_spec(spec)
        spec.loader.exec_module(manifest)
        with tempfile.TemporaryDirectory() as d:
            out=Path(d)
            startup.generate(out)
            master=out/startup.GAME
            rows=list(manifest.placements(master))
            self.assertEqual(len(rows),9+len(startup.traffic.original_neighborhood())+len(startup.art.PLACEMENTS))
            expected={name:pos for name,mesh,pos,color in startup.traffic.original_neighborhood()}
            for name,model,pos in rows:
                self.assertTrue((out/"meshes"/model).is_file())
                if name in expected:
                    for actual,want in zip(pos,expected[name]):
                        self.assertAlmostEqual(actual/startup.preview.UNITS_PER_METRE,want,places=5)
            target=out/"lastcolony-statics.lcs"
            self.assertEqual(manifest.export(master,target),len(rows))
            self.assertEqual(target.read_text().splitlines()[0],f"LCSTATIC 1 {len(rows)}")
            self.assertEqual(len(target.read_text().splitlines()),len(rows)+1)
            bad=out/"truncated.omwgame"
            bad.write_bytes(master.read_bytes()[:-1])
            with self.assertRaises(ValueError):
                list(manifest.placements(bad))

    def test_ellipsoid_smooth_normals(self):
        center=(.2,-.1,.3)
        radii=(.1,.2,.3)
        mesh=startup.actor.ellipsoid(center,radii)
        smooth=[tuple((p[i]-center[i])/(radii[i]**2) for i in range(3)) for p in mesh[0]]
        normals,_=startup.preview.normal_indices(mesh,smooth)
        for p,n in zip(mesh[0],normals):
            self.assertGreater(sum((p[i]-center[i])*n[i] for i in range(3)),0)
        for indices,n in zip(mesh[1],startup.preview.face_normals(mesh)):
            for i in indices:
                self.assertGreater(sum(a*b for a,b in zip(normals[i],n)),0)

    def test_no_missing_numeric_settings(self):
        source=startup.DEFAULTS.read_text(encoding="utf-8")
        self.assertEqual(len(startup.numeric_defaults(source,"Floats",258,float)),258)
        self.assertEqual(len(startup.numeric_defaults(source,"Ints",89,int)),89)

if __name__=="__main__":
    unittest.main()
