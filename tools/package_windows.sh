#!/bin/sh
# Builds the Windows version and zips it: tools/package_windows.sh out.zip
set -e
cd "$(dirname "$0")/.."
mkdir -p build/windows; touch build/.gdignore
godot --headless --path . --export-release Windows build/windows/BuryTheKing.exe >/dev/null 2>&1
python3 -c "import zipfile,sys; zipfile.ZipFile(sys.argv[1],'w',zipfile.ZIP_DEFLATED,compresslevel=9).write('build/windows/BuryTheKing.exe','BuryTheKing.exe')" "$1"
