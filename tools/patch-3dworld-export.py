"""Install opt-in export hooks in the pinned 3DWorld source checkout.

Only edits two donor translation units. No OpenGL calls added.
Run on the donor checkout before compiling it; idempotent.
"""
import argparse
from pathlib import Path

MARK = "// LAST_COLONY_EXPORT_V1"
HEADER = r'''
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <locale>
#include <stdexcept>
''' 
HELPER = r'''
namespace {
template<class Box>
void lc_export_box(std::ostream& out, const char* kind, unsigned owner,
                   unsigned index, const Box& b, unsigned type = 0,
                   unsigned flags = 0) {
    out << kind << ',' << owner << ',' << index << ','
        << b.x1() << ',' << b.y1() << ',' << b.z1() << ','
        << b.x2() << ',' << b.y2() << ',' << b.z2() << ','
        << type << ',' << flags << '\n';
}
void lc_export_header(std::ofstream& out) {
    if (!out) throw std::runtime_error("Last Colony export file could not be opened");
    out.imbue(std::locale::classic());
    out << std::setprecision(9);
    out << "kind,owner,index,x1,y1,z1,x2,y2,z2,type,flags\n";
}
}
'''
ROAD_METHOD = r'''
    void lc_export(std::ostream& out, unsigned owner) const {
        for (unsigned i=0; i<segs.size(); ++i) {
            const auto& s=segs[i];
            lc_export_box(out,"road",owner,i,s,unsigned(s.dim),unsigned(s.slope));
        }
        for (unsigned i=0; i<plots.size(); ++i)
            lc_export_box(out,"plot",owner,i,plots[i]);
        for (unsigned type=0; type<3; ++type)
            for (unsigned i=0; i<isecs[type].size(); ++i)
                lc_export_box(out,"intersection",owner,i,isecs[type][i],type);
    }
'''
NETWORK_METHOD = r'''
    void lc_export(std::ostream& out) const {
        for (unsigned i=0; i<road_networks.size(); ++i)
            road_networks[i].lc_export(out,i);
        global_rn.lc_export(out,unsigned(-1));
    }
'''
CITY_METHOD = r'''
    void lc_export(std::ostream& out) const { road_gen.lc_export(out); }
'''
CITY_HOOK = r'''
    if (const char* path = std::getenv("LC_ROAD_EXPORT")) {
        std::ofstream out(path);
        lc_export_header(out);
        city_gen.lc_export(out);
        if (!out) throw std::runtime_error("Last Colony road export failed");
    }
'''
BUILDING_METHOD = r'''
    void lc_export(std::ostream& out) const {
        for (unsigned i=0; i<buildings.size(); ++i) {
            const auto& b=buildings[i];
            lc_export_box(out,"building",i,0,b.bcube,unsigned(b.btype),unsigned(b.is_rotated()));
            // Bounds below are local to unrotated building geometry.
            // Do not silently export rotated geometry as if axis aligned.
            if (b.is_rotated() || !b.interior) continue;
            const auto& in=*b.interior;
            for (unsigned j=0; j<in.rooms.size(); ++j)
                lc_export_box(out,"room",i,j,in.rooms[j],unsigned(in.rooms[j].get_room_type(0)));
            for (unsigned j=0; j<in.floors.size(); ++j)
                lc_export_box(out,"floor",i,j,in.floors[j]);
            for (unsigned j=0; j<in.ceilings.size(); ++j)
                lc_export_box(out,"ceiling",i,j,in.ceilings[j]);
            for (unsigned dim=0; dim<2; ++dim)
                for (unsigned j=0; j<in.walls[dim].size(); ++j)
                    lc_export_box(out,"wall",i,j,in.walls[dim][j],dim);
            for (unsigned j=0; j<in.doors.size(); ++j)
                lc_export_box(out,"door",i,j,in.doors[j]);
            // Furniture is lazy-generated in the donor; export only existing objects.
            if (in.room_geom)
                for (unsigned j=0; j<in.room_geom->objs.size(); ++j)
                    lc_export_box(out,"furniture",i,j,in.room_geom->objs[j]);
        }
    }
'''
BUILDING_HOOK = r'''
    if (const char* path = std::getenv("LC_BUILDING_EXPORT")) {
        std::ofstream out(path);
        lc_export_header(out);
        building_creator_city.lc_export(out);
        if (!out) throw std::runtime_error("Last Colony building export failed");
    }
'''
def after(text, anchor, insertion):
    if text.count(anchor) != 1:
        raise ValueError("Missing or ambiguous pinned source anchor: "+anchor)
    return text.replace(anchor, anchor+insertion, 1)

def roads(text):
    if MARK in text: return text
    text=after(text,"public:\n\troad_network_t() : city_id(CONN_CITY_IX) {} // global road network ctor",ROAD_METHOD)
    text=after(text,"public:\n\tbool empty() const {return road_networks.empty();}",NETWORK_METHOD)
    text=after(text,"city_gen_t() : car_manager(road_gen), ped_manager(road_gen, car_manager) {}",CITY_METHOD)
    text=after(text,"city_gen.gen_cities();\n\tcity_gen.invalidate_heightmap(); // caller holds the reference to heightmap, so it's not valid after this call",CITY_HOOK)
    return MARK+"\n"+HEADER+HELPER+text

def buildings(text):
    if MARK in text: return text
    text=after(text,"building_creator_t(bool is_city_=0) : is_city(is_city_), building_draw(is_city), building_draw_vbo(is_city) {}",BUILDING_METHOD)
    text=after(text,"} else {building_creator .gen(global_building_params, 0, 0, 0, 1);} // mixed/non-city buildings",BUILDING_HOOK)
    return MARK+"\n"+HEADER+HELPER+text

def install(root):
    plans=[]
    for name,transform in (("city_gen.cpp",roads),("gen_buildings.cpp",buildings)):
        path=root/"src"/name
        old=path.read_text(encoding="utf-8")
        plans.append((path,old,transform(old)))
    for path,old,new in plans:
        if old!=new: path.write_text(new,encoding="utf-8")
    return sum(old!=new for _,old,new in plans)

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("checkout",type=Path)
    args=p.parse_args()
    print("Patched files:",install(args.checkout))
