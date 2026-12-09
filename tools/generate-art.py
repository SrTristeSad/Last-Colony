"""Convert the selected CC0 glTF environment props into OpenMW COLLADA.

Limited deliberately to the six checked, static, self-contained glTF 2.0
files. No animation/skin conversion, external downloads or Blender runtime.
The original embedded diffuse atlas is extracted, with UVs preserved.
"""
import base64
import hashlib
import json
import math
from pathlib import Path
import struct
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/"vendor/Quaternius/zombie-apocalypse"
UNITS=69.99125109
NS="http://www.collada.org/2005/11/COLLADASchema"
ET.register_namespace("",NS)
def el(parent,tag,attrs=None,value=None):
    n=ET.SubElement(parent,"{"+NS+"}"+tag,attrs or {})
    if value is not None: n.text=str(value)
    return n

# The lamp origin stays at its ground-level post (not its overhang centre).
# All other source origins are preserved, and models are grounded at min Z.
SCALES={"StreetLights":.65,"FireHydrant":1,"TrashBag_1":1,"Barrel":.9,"Couch":.76,"Pallet":1}
PLACEMENTS=[
    ("lc_art_lamp_a","StreetLights",(7,6.4,-.10)),
    ("lc_art_lamp_b","StreetLights",(30,6.4,-.10)),
    ("lc_art_lamp_c","StreetLights",(53,6.4,-.10)),
    ("lc_art_hydrant","FireHydrant",(24,5.05,.04)),
    ("lc_art_trash","TrashBag_1",(10.05,7.5,-.10)),
    ("lc_art_barrel","Barrel",(26.5,10.4,-.10)),
    ("lc_art_pallet","Pallet",(27.6,11.5,-.10)),
    ("lc_art_couch_a","Couch",(16.2,16.1,.05)),
    ("lc_art_couch_b","Couch",(36.2,16.1,.05)),
]

class Model:
    def __init__(self,path):
        self.g=json.loads(path.read_text(encoding="utf-8"))
        g=self.g
        if g["asset"]["version"]!="2.0" or g.get("skins") or g.get("animations"):
            raise ValueError("Expected static glTF 2.0")
        if len(g["buffers"])!=1 or len(g["nodes"])!=1 or len(g["meshes"])!=1:
            raise ValueError("Only checked single-node assets are supported")
        node=g["nodes"][0]
        if node.get("mesh")!=0 or any(k in node for k in ("matrix","translation","rotation","scale","children")):
            raise ValueError("Unsupported source node transform")
        uri=g["buffers"][0]["uri"]
        prefix="data:application/octet-stream;base64,"
        if not uri.startswith(prefix):
            raise ValueError("External source buffer not allowed")
        self.data=base64.b64decode(uri[len(prefix):],validate=True)
        if len(self.data)!=g["buffers"][0]["byteLength"]:
            raise ValueError("Unexpected source buffer length")

    def view(self,index):
        b=self.g["bufferViews"][index]
        if b["buffer"]!=0: raise ValueError("Unexpected source buffer index")
        start=b.get("byteOffset",0); end=start+b["byteLength"]
        if start<0 or end>len(self.data): raise ValueError("Buffer view out of bounds")
        return self.data[start:end]

    def accessor(self,index,kind):
        a=self.g["accessors"][index]
        if a["type"]!=kind or "sparse" in a or a.get("normalized"):
            raise ValueError("Unsupported accessor")
        fmt={5123:"H",5125:"I",5126:"f"}.get(a["componentType"])
        if fmt is None or (kind!="SCALAR" and fmt!="f"): raise ValueError("Unsupported accessor format")
        width={"SCALAR":1,"VEC2":2,"VEC3":3}[kind]
        fmt="<"+fmt*width
        size=struct.calcsize(fmt)
        b=self.g["bufferViews"][a["bufferView"]]
        raw=self.view(a["bufferView"])
        start=a.get("byteOffset",0); stride=b.get("byteStride",size)
        count=a["count"]
        if count<=0 or count>100000 or stride<size or start<0 or start+(count-1)*stride+size>len(raw):
            raise ValueError("Accessor out of bounds")
        return [struct.unpack_from(fmt,raw,start+i*stride) for i in range(count)]

    def atlas(self,material,out):
        tex=material.get("pbrMetallicRoughness",{}).get("baseColorTexture")
        if tex is None: return None
        if tex.get("texCoord",0)!=0: raise ValueError("Only UV0 supported")
        image=self.g["images"][self.g["textures"][tex["index"]]["source"]]
        if image["mimeType"]!="image/png": raise ValueError("Expected embedded PNG")
        raw=self.view(image["bufferView"])
        if raw[:8]!=b"\x89PNG\r\n\x1a\n": raise ValueError("Invalid atlas")
        path="textures/lastcolony/art/atlas-"+hashlib.sha256(raw).hexdigest()[:16]+".png"
        target=out/path
        target.parent.mkdir(parents=True,exist_ok=True)
        target.write_bytes(raw)
        return path

def array(mesh,name,values,params):
    n=len(params)
    source=el(mesh,"source",{"id":name})
    flat=" ".join(format(x,".8g") for v in values for x in v)
    el(source,"float_array",{"id":name+"-array","count":str(len(values)*n)},flat)
    accessor=el(el(source,"technique_common"),"accessor",
        {"source":"#"+name+"-array","count":str(len(values)),"stride":str(n)})
    for p in params: el(accessor,"param",{"name":p,"type":"float"})

def convert(name,out,scale=None,*,held=False):
    model=Model(SOURCE/(name+".gltf"))
    g=model.g
    prims=g["meshes"][0]["primitives"]
    positions=[model.accessor(p["attributes"]["POSITION"],"VEC3") for p in prims]
    ground=min(v[1] for part in positions for v in part)
    scale=SCALES[name] if scale is None else scale
    if not math.isfinite(scale) or scale<=0: raise ValueError("Invalid art scale")
    root=ET.Element("{"+NS+"}COLLADA",{"version":"1.4.1"})
    asset=el(root,"asset")
    el(el(asset,"contributor"),"author",value="Quaternius; Last Colony conversion")
    el(asset,"created",value="2026-12-09T00:00:00Z")
    el(asset,"modified",value="2026-12-09T00:00:00Z")
    el(asset,"unit",{"name":"engine_unit","meter":"1"});el(asset,"up_axis",value="Z_UP")
    images=el(root,"library_images");effects=el(root,"library_effects")
    materials=el(root,"library_materials");geometries=el(root,"library_geometries")
    scene=el(el(root,"library_visual_scenes"),"visual_scene",{"id":"scene"})
    node=el(scene,"node",{"id":"object","name":"object"})
    for i,(primitive,vertices) in enumerate(zip(prims,positions)):
        if primitive.get("mode",4)!=4: raise ValueError("Only triangle lists")
        if any(not all(math.isfinite(x) for x in v) for v in vertices): raise ValueError("Nonfinite vertices")
        tag="part"+str(i)
        mat=g["materials"][primitive["material"]]
        texture=model.atlas(mat,out)
        profile=el(el(effects,"effect",{"id":tag+"-fx"}),"profile_COMMON")
        if texture:
            el(el(images,"image",{"id":tag+"-img"}),"init_from",value=texture)
            surface=el(el(profile,"newparam",{"sid":tag+"-surface"}),"surface",{"type":"2D"})
            el(surface,"init_from",value=tag+"-img")
            sampler=el(el(profile,"newparam",{"sid":tag+"-sampler"}),"sampler2D")
            el(sampler,"source",value=tag+"-surface")
            el(sampler,"wrap_s",value="WRAP");el(sampler,"wrap_t",value="WRAP")
            el(sampler,"minfilter",value="LINEAR");el(sampler,"magfilter",value="LINEAR")
        lambert=el(el(profile,"technique",{"sid":"common"}),"lambert")
        color=mat.get("pbrMetallicRoughness",{}).get("baseColorFactor",[1,1,1,1])
        el(el(lambert,"ambient"),"color",value=" ".join(map(str,color)))
        diffuse=el(lambert,"diffuse")
        if texture: el(diffuse,"texture",{"texture":tag+"-sampler","texcoord":"UV0"})
        else: el(diffuse,"color",value=" ".join(map(str,color)))
        el(el(materials,"material",{"id":tag+"-mat"}),"instance_effect",{"url":"#"+tag+"-fx"})
        mesh=el(el(geometries,"geometry",{"id":tag+"-geo"}),"mesh")
        # glTF Y-up to OpenMW Z-up: a proper +90-degree X rotation.
        if held:
            # Source weapon grip is near the original origin. Rotate 180
            # degrees about X into the local hand's downward longitudinal
            # axis, and move the grip into the palm, not the wrist.
            coords=[(x*scale*UNITS,-y*scale*UNITS,(-z*scale-.045)*UNITS)
                    for x,y,z in vertices]
        else:
            coords=[(x*scale*UNITS,-z*scale*UNITS,(y-ground)*scale*UNITS) for x,y,z in vertices]
        normals=[]
        for x,y,z in model.accessor(primitive["attributes"]["NORMAL"],"VEC3"):
            d=math.sqrt(x*x+y*y+z*z)
            if not math.isfinite(d) or d<1e-8: raise ValueError("Invalid normal")
            normals.append((x/d,-y/d,-z/d) if held else (x/d,-z/d,y/d))
        if len(normals)!=len(coords): raise ValueError("Normal count mismatch")
        array(mesh,tag+"-pos",coords,"XYZ");array(mesh,tag+"-nrm",normals,"XYZ")
        if texture:
            uvs=[(u,1-v) for u,v in model.accessor(primitive["attributes"]["TEXCOORD_0"],"VEC2")]
            if len(uvs)!=len(coords): raise ValueError("UV count mismatch")
            array(mesh,tag+"-uv",uvs,"ST")
        verts=el(mesh,"vertices",{"id":tag+"-verts"})
        el(verts,"input",{"semantic":"POSITION","source":"#"+tag+"-pos"})
        indices=[v[0] for v in model.accessor(primitive["indices"],"SCALAR")]
        if len(indices)%3 or max(indices)>=len(coords): raise ValueError("Invalid triangle indices")
        triangles=el(mesh,"triangles",{"count":str(len(indices)//3),"material":"paint"})
        el(triangles,"input",{"semantic":"VERTEX","source":"#"+tag+"-verts","offset":"0"})
        el(triangles,"input",{"semantic":"NORMAL","source":"#"+tag+"-nrm","offset":"1"})
        if texture: el(triangles,"input",{"semantic":"TEXCOORD","source":"#"+tag+"-uv","offset":"2","set":"0"})
        el(triangles,"p",value=" ".join(str(v) for j in indices for v in [j]*(3 if texture else 2)))
        inst=el(node,"instance_geometry",{"url":"#"+tag+"-geo"})
        bind=el(el(el(inst,"bind_material"),"technique_common"),"instance_material",
            {"symbol":"paint","target":"#"+tag+"-mat"})
        if texture: el(bind,"bind_vertex_input",{"semantic":"UV0","input_semantic":"TEXCOORD","input_set":"0"})
    el(el(root,"scene"),"instance_visual_scene",{"url":"#scene"})
    path=out/"meshes"/"lastcolony"/"art"/(name.lower()+("-held" if held else "")+".dae")
    path.parent.mkdir(parents=True,exist_ok=True)
    ET.ElementTree(root).write(path,encoding="utf-8",xml_declaration=True)
    return "lastcolony/art/"+path.name

def generate(out,preview):
    out=Path(out)
    models={name:convert(name,out) for name in SCALES}
    return [preview.record("STAT",preview.sub("NAME",preview.cstr(id))+
        preview.sub("MODL",preview.cstr(models[name]))) for id,name,pos in PLACEMENTS]

def refs():
    return [(id,pos) for id,name,pos in PLACEMENTS]
