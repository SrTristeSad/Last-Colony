"""Original minimal DDS interface artwork for the standalone preview.

Not copied from Morrowind. Resource names match OpenMW's native GUI skins.
Uncompressed BGRA8 DDS, no Pillow/Blender dependency.
"""
from pathlib import Path
import struct

def dds(path,w,h,pixel):
    path.parent.mkdir(parents=True,exist_ok=True)
    # DDS_HEADER with pitch and a 32-bit alpha/RGB pixel format.
    header=struct.pack("<7I11I8I5I",124,0x100f,h,w,w*4,0,0,*([0]*11),
        32,0x41,0,32,0x00ff0000,0x0000ff00,0x000000ff,0xff000000,0x1000,0,0,0,0)
    data=bytearray()
    for y in range(h):
        for x in range(w):
            r,g,b,a=pixel(x,y)
            data.extend((b,g,r,a))
    path.write_bytes(b"DDS "+header+data)

def generate(out):
    out=Path(out)
    textures=out/"textures"
    white=(240,241,235,255)
    clear=(0,0,0,0)
    frame=(111,125,127,255)
    def solid(name,w,h,color):
        dds(textures/(name+".dds"),w,h,lambda x,y:color)
    def target(x,y):
        # Small white dot and four separated, dark-edged arms in a 27px skin.
        if (x-13)**2+(y-13)**2<=1: return white
        if (x==13 and (5<=y<=9 or 17<=y<=21)) or (y==13 and (5<=x<=9 or 17<=x<=21)):
            return white
        if (abs(x-13)<=1 and (4<=y<=10 or 16<=y<=22)) or (abs(y-13)<=1 and (4<=x<=10 or 16<=x<=22)):
            return (20,24,25,180)
        return clear
    dds(textures/"target.dds",32,32,lambda x,y:target(x-3,y-3))
    solid("menu_bar_gray",16,16,(235,235,235,255))
    for side in ("top","bottom","left","right","top_left_corner","top_right_corner","bottom_left_corner","bottom_right_corner"):
        solid("menu_thin_border_"+side,2,2,frame)
        solid("menu_thick_border_"+side,4,4,frame)
    for side in ("top","bottom","vert"): solid("menu_small_energy_bar_"+side,2,2,frame)
    # The compass arrow is drawn over the live map, not a fake map image.
    def compass(x,y):
        if 3<=y<=26 and abs(x-15.5)<=min((y-3)*.43,5):
            if y<17 or abs(x-15.5)<2: return white
        return clear
    dds(textures/"compass.dds",32,32,compass)
    def arrow(x,y):
        if 0<=y<=23 and 7<=x<=7+min(y*.62,13) and (y<=16 or x<=12):
            return white if x>7 and x<7+min(y*.62,13)-1 else (20,24,25,255)
        return clear
    dds(textures/"tx_cursor.dds",32,32,arrow)
    dds(textures/"tx_cursormove.dds",32,32,lambda x,y:white if (abs(y-14)<2 and 4<=x<=28) or
        (abs(y-14)<=5 and (4<=x<=9 or 23<=x<=28) and abs(y-14)<=min(x-4,28-x)) else clear)
    dds(textures/"cursor_drop_ground.dds",32,32,lambda x,y:white if
        (abs(x-15)<=1 and 3<=y<=24) or (19<=y<=28 and abs(x-15)<=28-y) else clear)
    # Default unarmed/empty spell resource is a restrained original icon.
    for icon in ("stealth_handtohand","stealth_sneak","health","magicka","fatigue"):
        dds(out/"icons"/"k"/(icon+".dds"),32,32,lambda x,y:frame if 8<=x<=23 and 8<=y<=23 and
            (x in (8,23) or y in (8,23)) else clear)
