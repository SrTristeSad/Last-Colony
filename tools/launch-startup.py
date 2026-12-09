"""Launch the original startup fixture with an isolated OpenMW profile.

Requires a locally compiled Last Colony OpenMW executable and engine resources.
This is an experimental diagnostic launcher, not a released game.
"""
import argparse
import os
from pathlib import Path
import subprocess
import importlib.util
import shlex

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("startup",ROOT/"tools/generate-startup.py")
startup=importlib.util.module_from_spec(spec)
spec.loader.exec_module(startup)

def command(executable,resources,profile,data):
    # Replace inherited asset lists rather than accidentally load Morrowind.
    return [str(executable),"--config",str(profile),"--replace","data","content","fallback-archive","groundcover",
            "--data",str(data),"--data-local",str(profile/"local"),
            "--content",startup.GAME,"--user-data",str(profile/"userdata"),
            "--resources",str(resources),"--start","LC Donor Geometry","--skip-menu","--no-sound"]

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--engine",type=Path,required=True,help="Path to compiled openmw or openmw.exe")
    p.add_argument("--resources",type=Path,required=True,help="Path to OpenMW's installed/built resources directory")
    p.add_argument("--profile",type=Path,default=ROOT/"build/startup/profile")
    p.add_argument("--dry-run",action="store_true",help="Generate files and print command without starting engine")
    a=p.parse_args()
    engine,resources,profile=(x.resolve() for x in (a.engine,a.resources,a.profile))
    if not a.dry_run and (not engine.is_file() or not resources.is_dir()):
        p.error("Compiled OpenMW executable and engine resource directory are required")
    profile.mkdir(parents=True,exist_ok=True)
    for name in ("local","userdata"):
        (profile/name).mkdir(exist_ok=True)
    data=profile/"data"
    startup.generate(data)
    # User's normal config and save directory are not overwritten.
    cfg=profile/"openmw.cfg"
    cfg.write_text("replace=config\n",encoding="utf-8")
    env=os.environ.copy()
    env["LC_TRAFFIC_GRAPH"]=str(data/"lastcolony-traffic.lcr")
    cmd=command(engine,resources,profile,data)
    if a.dry_run:
        print("LC_TRAFFIC_GRAPH="+env["LC_TRAFFIC_GRAPH"])
        print(subprocess.list2cmdline(cmd) if os.name=="nt" else shlex.join(cmd))
        return
    result=subprocess.run(cmd,env=env,cwd=engine.parent)
    raise SystemExit(result.returncode)

if __name__=="__main__":
    main()
