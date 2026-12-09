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
    return [str(executable),"--config",str(profile),"--replace","config","data","content","fallback-archive","groundcover",
            "--data",str(resources/"vfs-mw"),"--data",str(data),"--data-local",str(profile/"local"),
            "--content",startup.GAME,"--content",startup.SCRIPT_LIST,"--user-data",str(profile/"userdata"),
            "--resources",str(resources),"--start","LC Donor Geometry","--skip-menu","--no-sound"]

PROFILE_MARKER=".lastcolony-preview-profile"

def prepare_profile(profile):
    # Never overwrite an existing OpenMW profile selected by mistake.
    profile=Path(profile)
    profile.mkdir(parents=True,exist_ok=True)
    marker=profile/PROFILE_MARKER
    if any(profile.iterdir()) and (not marker.is_file() or marker.read_text(encoding="utf-8")!="Last Colony preview v1\n"):
        raise ValueError("Use an empty directory or an existing Last Colony preview profile")
    marker.write_text("Last Colony preview v1\n",encoding="utf-8")
    for name in ("local","userdata"):
        (profile/name).mkdir(exist_ok=True)
    data=profile/"data"
    startup.generate(data)
    (profile/"openmw.cfg").write_text("replace=config\n",encoding="utf-8")
    return data

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--engine",type=Path,required=True,help="Path to compiled openmw or openmw.exe")
    p.add_argument("--resources",type=Path,required=True,help="Path to OpenMW's installed/built resources directory")
    p.add_argument("--profile",type=Path,default=ROOT/"build/startup/isolated-profile")
    p.add_argument("--sound",action="store_true",help="Enable audio in the preview")
    p.add_argument("--dry-run",action="store_true",help="Generate files and print command without starting engine")
    a=p.parse_args()
    engine,resources,profile=(x.resolve() for x in (a.engine,a.resources,a.profile))
    if not a.dry_run and (not engine.is_file() or not resources.is_dir()):
        p.error("Compiled OpenMW executable and engine resource directory are required")
    try:
        data=prepare_profile(profile)
    except ValueError as e:
        p.error(str(e))
    env=os.environ.copy()
    env["LC_TRAFFIC_GRAPH"]=str(data/"lastcolony-traffic.lcr")
    cmd=command(engine,resources,profile,data)
    if a.sound: cmd.remove('--no-sound')
    if a.dry_run:
        print("LC_TRAFFIC_GRAPH="+env["LC_TRAFFIC_GRAPH"])
        print(subprocess.list2cmdline(cmd) if os.name=="nt" else shlex.join(cmd))
        return
    result=subprocess.run(cmd,env=env,cwd=engine.parent)
    raise SystemExit(result.returncode)

if __name__=="__main__":
    main()
