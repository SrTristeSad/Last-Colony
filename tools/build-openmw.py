#!/usr/bin/env python3
"""Configure and build the pinned OpenMW engine as its own CMake project."""
import argparse
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "engine" / "openmw"

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build-dir", type=Path, default=ROOT / "build" / "openmw")
    parser.add_argument("--config", choices=["Debug", "Release", "RelWithDebInfo"], default="Release")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--configure-only", action="store_true")
    parser.add_argument("--cmake-arg", action="append", default=[], help="Extra CMake argument; use --cmake-arg=-DNAME=VALUE")
    args = parser.parse_args()
    if args.jobs < 1:
        parser.error("--jobs must be positive")
    if not (SOURCE / "CMakeLists.txt").is_file():
        parser.error("OpenMW source missing. Clone the current Last Colony main branch, which includes engine/openmw.")
    build = args.build_dir.resolve()
    subprocess.run(["cmake", "-S", str(SOURCE), "-B", str(build),
                    "-DBUILD_OPENMW=ON", "-DBUILD_OPENCS=ON",
                    "-DBUILD_LAUNCHER=OFF", "-DBUILD_WIZARD=OFF",
                    "-DBUILD_MWINIIMPORTER=OFF", "-DBUILD_ESSIMPORTER=OFF",
                    "-DBUILD_BSATOOL=OFF", "-DBUILD_ESMTOOL=OFF",
                    "-DBUILD_NIFTEST=OFF", "-DBUILD_NAVMESHTOOL=OFF",
                    "-DBUILD_BULLETOBJECTTOOL=OFF",
                    f"-DCMAKE_BUILD_TYPE={args.config}", *args.cmake_arg], check=True)
    if not args.configure_only:
        subprocess.run(["cmake", "--build", str(build), "--config", args.config,
                        "--parallel", str(args.jobs)], check=True)

if __name__ == "__main__":
    main()
