"""Generate original, rigid articulated humanoid preview meshes.

No copyrighted game assets or external Python packages. Z up, +Y forward.
The named transforms are joint pivots, not a skinned or animated character.
"""
import math
import importlib.util
from pathlib import Path
import xml.etree.ElementTree as ET

spec=importlib.util.spec_from_file_location("preview",Path(__file__).with_name("generate-preview.py"))
preview=importlib.util.module_from_spec(spec)
spec.loader.exec_module(preview)
UNIT=preview.UNITS_PER_METRE

def ellipsoid(center,radii,rings=8,sides=12):
    cx,cy,cz=center
    rx,ry,rz=radii
    verts=[(cx,cy,cz+rz)]
    for row in range(1,rings):
        phi=math.pi*row/rings
        for side in range(sides):
            theta=2*math.pi*side/sides
            verts.append((cx+rx*math.sin(phi)*math.cos(theta),
                          cy+ry*math.sin(phi)*math.sin(theta),cz+rz*math.cos(phi)))
    bottom=len(verts)
    verts.append((cx,cy,cz-rz))
    tris=[]
    for j in range(sides):
        k=(j+1)%sides
        tris.append((0,1+j,1+k))
        for row in range(rings-2):
            a=1+row*sides
            b=a+sides
            tris.extend(((a+j,b+j,b+k),(a+j,b+k,a+k)))
        a=1+(rings-2)*sides
        tris.append((a+j,bottom,a+k))
    return verts,tris

def build(path,first_person=False,variant=None):
    root=ET.Element("COLLADA",xmlns="http://www.collada.org/2005/11/COLLADASchema",version="1.4.1")
    def el(parent,tag,attrs=None,value=None):
        n=ET.SubElement(parent,tag,attrs or {})
        if value is not None: n.text=value
        return n
    asset=el(root,"asset")
    for k,v in (("created","2026-12-09T00:00:00Z"),("modified","2026-12-09T00:00:00Z")):
        el(asset,k,value=v)
    el(asset,"unit",{"name":"engine_unit","meter":"1"})
    el(asset,"up_axis",value="Z_UP")
    effects=el(root,"library_effects")
    materials=el(root,"library_materials")
    geometries=el(root,"library_geometries")
    scenes=el(root,"library_visual_scenes")
    scene=el(scenes,"visual_scene",{"id":"scene"})
    palette={"shirt":(.27,.36,.33),"pants":(.19,.23,.28),"skin":(.74,.53,.39),
             "hair":(.17,.12,.09),"boots":(.13,.12,.11),"eyes":(.18,.15,.13)}
    variants={
        "wanderer":{"shirt":(.48,.31,.23),"pants":(.26,.25,.23),"skin":(.47,.55,.41),"eyes":(.78,.81,.66)},
        "alert":{"shirt":(.31,.27,.43),"pants":(.19,.19,.26),"skin":(.62,.60,.47),"eyes":(.89,.83,.59)},
        "heavy":{"shirt":(.32,.33,.24),"pants":(.29,.23,.20),"skin":(.52,.53,.45),"eyes":(.76,.75,.65)},
    }
    if variant: palette.update(variants[variant])
    for name,color in palette.items():
        effect=el(effects,"effect",{"id":name+"-fx"})
        tech=el(el(effect,"profile_COMMON"),"technique",{"sid":"common"})
        lambert=el(tech,"lambert")
        el(el(lambert,"ambient"),"color",value=" ".join(map(str,(*color,1))))
        el(el(lambert,"diffuse"),"color",value=" ".join(map(str,(*color,1))))
        mat=el(materials,"material",{"id":name})
        el(mat,"instance_effect",{"url":"#"+name+"-fx"})
    def vec(v): return " ".join(f"{x*UNIT:.7f}" for x in v)
    def joint(parent,name,translation):
        # COLLADA 1.4.1 node name/id are NCNames. The OSG reader prefers
        # name over id, so both must use the same space-free identifier.
        identifier=name.replace(" ","_")
        n=el(parent,"node",{"id":identifier,"name":identifier,"type":"NODE"})
        # A named rotation keeps a separate pivot even when at rest.
        el(n,"translate",{"sid":"location"},vec(translation))
        el(n,"rotate",{"sid":"rotateX"},"1 0 0 0")
        return n
    def attach(parent,name,mesh,material,smooth_normals=None):
        verts,tris=mesh
        gid=name+"-geo"
        g=el(el(geometries,"geometry",{"id":gid}),"mesh")
        src=el(g,"source",{"id":gid+"-pos"})
        el(src,"float_array",{"id":gid+"-array","count":str(len(verts)*3)},vec([v for p in verts for v in p]))
        acc=el(el(src,"technique_common"),"accessor",{"source":"#"+gid+"-array","count":str(len(verts)),"stride":"3"})
        for axis in "XYZ": el(acc,"param",{"name":axis,"type":"float"})
        normals,pairs=preview.normal_indices(mesh,smooth_normals)
        normal_src=el(g,"source",{"id":gid+"-normal"})
        el(normal_src,"float_array",{"id":gid+"-normal-array","count":str(len(normals)*3)},
           " ".join(f"{x:.9f}" for n in normals for x in n))
        normal_acc=el(el(normal_src,"technique_common"),"accessor",
                      {"source":"#"+gid+"-normal-array","count":str(len(normals)),"stride":"3"})
        for axis in "XYZ": el(normal_acc,"param",{"name":axis,"type":"float"})
        vs=el(g,"vertices",{"id":gid+"-vertices"})
        el(vs,"input",{"semantic":"POSITION","source":"#"+gid+"-pos"})
        ts=el(g,"triangles",{"count":str(len(tris)),"material":"paint"})
        el(ts,"input",{"semantic":"VERTEX","source":"#"+gid+"-vertices","offset":"0"})
        el(ts,"input",{"semantic":"NORMAL","source":"#"+gid+"-normal","offset":"1"})
        el(ts,"p",value=" ".join(map(str,pairs)))
        instance=el(parent,"instance_geometry",{"url":"#"+gid})
        el(el(el(instance,"bind_material"),"technique_common"),"instance_material",{"symbol":"paint","target":"#"+material})
    def part(node,name,center,radii,mat):
        mesh=ellipsoid(center,radii)
        # The ellipsoid gradient gives a smooth outward normal even for
        # nonuniform radii. Do not scale these direction vectors by UNIT.
        smooth=[tuple((p[i]-center[i])/(radii[i]**2) for i in range(3))
                for p in mesh[0]]
        attach(node,name,mesh,mat,smooth)
    pelvis=joint(scene,"Bip01",(0,0,.94))
    spine=joint(pelvis,"Bip01 Spine",(0,0,.13))
    chest=joint(spine,"Bip01 Spine1",(0,0,.25))
    neck=joint(chest,"Bip01 Neck",(0,0,.18))
    head=joint(neck,"Head",(0,0,.12))
    joint(head,"Camera",(0,.035,.055))
    if not first_person:
        part(pelvis,"pelvis",(0,0,0),(.19,.125,.14),"pants")
        part(spine,"abdomen",(0,0,.07),(.18,.12,.22),"shirt")
        part(chest,"torso",(0,0,-.05),(.235,.14,.23),"shirt")
        part(neck,"neck",(0,0,.02),(.06,.065,.10),"skin")
        part(head,"head",(0,0,.045),(.105,.105,.135),"skin")
        part(head,"hair",(0,-.015,.115),(.11,.10,.072),"hair")
        part(head,"nose",(0,.095,.035),(.022,.034,.032),"skin")
        for side in (-1,1):
            part(head,"eye"+str(side),(.041*side,.093,.065),(.016,.012,.012),"eyes")
    for side,label in ((-1,"L"),(1,"R")):
        arm=joint(chest,"Bip01 "+label+" UpperArm",(.245*side,0,.09))
        fore=joint(arm,"Bip01 "+label+" Forearm",(0,0,-.29))
        hand=joint(fore,"Bip01 "+label+" Hand",(0,0,-.25))
        part(arm,label+"-sleeve",(0,0,-.12),(.075,.075,.19),"shirt")
        part(fore,label+"-forearm",(0,0,-.12),(.056,.056,.15),"skin")
        part(hand,label+"-hand",(0,0,-.045),(.048,.038,.085),"skin")
        if not first_person:
            thigh=joint(pelvis,"Bip01 "+label+" Thigh",(.11*side,0,-.055))
            shin=joint(thigh,"Bip01 "+label+" Calf",(0,0,-.43))
            foot=joint(shin,"Bip01 "+label+" Foot",(0,0,-.36))
            part(thigh,label+"-thigh",(0,0,-.20),(.10,.097,.25),"pants")
            part(shin,label+"-shin",(0,0,-.17),(.072,.07,.21),"pants")
            part(foot,label+"-boot",(0,.045,-.045),(.081,.15,.075),"boots")
    if not first_person:
        # Separate, hidden collision geometry recognized by OpenMW.
        # The mesh is centered on the actor origin in XY with its feet at Z=0.
        collider=joint(scene,"Collision",(0,0,0))
        verts,tris=preview.box(.64,.64,1.80)
        attach(collider,"collision-box",([(x-.32,y-.32,z) for x,y,z in verts],tris),"pants")
    el(el(root,"scene"),"instance_visual_scene",{"url":"#scene"})
    path=Path(path)
    path.parent.mkdir(parents=True,exist_ok=True)
    ET.indent(root,space=" ")
    ET.ElementTree(root).write(path,encoding="utf-8",xml_declaration=True)

def generate(out):
    actor=Path(out)/"meshes"/"lastcolony"/"actors"
    build(actor/"survivor.dae")
    build(actor/"survivor-first.dae",True)
    for variant in ('wanderer','alert','heavy'):
        build(actor/('infected-'+variant+'.dae'),variant=variant)
