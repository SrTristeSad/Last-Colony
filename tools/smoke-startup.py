"""Linux graphical integration smoke test (run under Xvfb).

Positive checks: native active-cell traffic updates with at least one car,
and measurable player XY displacement after real X keyboard input.
Capture actual screen output for human inspection; no claim of pixel correctness.
"""
import argparse
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import time

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("launcher",ROOT/"tools/launch-startup.py")
launcher=importlib.util.module_from_spec(spec)
spec.loader.exec_module(launcher)

def run(engine,resources,out):
    out.mkdir(parents=True,exist_ok=True)
    profile=out/"profile"
    data=launcher.prepare_profile(profile)
    (profile/"settings.cfg").write_text(
        "[Video]\nresolution x = 960\nresolution y = 540\nwindow mode = 2\n"
        "minimize on focus loss = false\nframerate limit = 30\n",encoding="utf-8")
    env=os.environ.copy()
    env.update(LC_SMOKE_TEST="1",LC_TRAFFIC_GRAPH=str(data/"lastcolony-traffic.lcr"),
               LIBGL_ALWAYS_SOFTWARE="1",SDL_AUDIODRIVER="dummy")
    cmd=launcher.command(engine,resources,profile,data)+["--no-grab"]
    log=out/"runtime.log"
    result={"ready":False,"player_moved":False,"captured":False,"error":None}
    child=None
    window=None
    def x(*args,check=True):
        return subprocess.run(["xdotool",*args],check=check,capture_output=True,text=True,timeout=10)
    def wait_marker(marker,seconds):
        deadline=time.monotonic()+seconds
        while time.monotonic()<deadline:
            if child.poll() is not None:
                raise RuntimeError(f"Engine exited early: {child.returncode}")
            if marker in log.read_text(encoding="utf-8",errors="replace"):
                return
            time.sleep(.2)
        raise RuntimeError("Timed out waiting for "+marker)
    def screenshot(name,root=False):
        target="root" if root or not window else window
        subprocess.run(["import","-window",target,str(out/name)],check=True,timeout=15)
    try:
        with log.open("w",encoding="utf-8") as f:
            child=subprocess.Popen(cmd,stdout=f,stderr=subprocess.STDOUT,env=env,cwd=engine.parent)
            wait_marker("LC_SMOKE_READY",150)
            result["ready"]=True
            windows=x("search","--onlyvisible","--pid",str(child.pid)).stdout.split()
            if not windows: raise RuntimeError("No visible window for OpenMW")
            window=windows[-1]
            x("windowfocus",window)
            time.sleep(1)
            screenshot("01-start.png")
            # A pre-input movement marker must not count as a keyboard test.
            if "LC_SMOKE_MOVED" in log.read_text(encoding="utf-8",errors="replace"):
                raise RuntimeError("Player moved before keyboard input")
            x("keydown","w")
            try:
                wait_marker("LC_SMOKE_MOVED",12)
                result["player_moved"]=True
            finally:
                x("keyup","w",check=False)
            time.sleep(.5)
            screenshot("02-after-walk.png")
            result["captured"]=True
            if child.poll() is not None:
                raise RuntimeError("Engine exited after movement")
    except Exception as exc:
        result["error"]=str(exc)
        try: screenshot("failure-screen.png",root=True)
        except Exception: pass
    finally:
        if child is not None and child.poll() is None:
            # Test harness terminates process after evidence; not a graceful-exit test.
            child.terminate()
            try: child.wait(timeout=10)
            except subprocess.TimeoutExpired:
                child.kill()
                child.wait()
        (out/"result.json").write_text(json.dumps(result,indent=2)+"\n",encoding="utf-8")
    print(json.dumps(result,indent=2))
    if result["error"]:
        print(log.read_text(encoding="utf-8",errors="replace")[-10000:] if log.exists() else "No engine log")
        return 1
    return 0

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--engine",type=Path,required=True)
    p.add_argument("--resources",type=Path,required=True)
    p.add_argument("--output",type=Path,default=ROOT/"build/smoke")
    a=p.parse_args()
    raise SystemExit(run(a.engine.resolve(),a.resources.resolve(),a.output.resolve()))
