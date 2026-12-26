#!/bin/bash
# Prepara una versione: imposta il numero, esporta Windows e Linux, crea gli zip.
# Uso: tools/release.sh 0.1.1   (dalla cartella del progetto; GODOT = percorso dell'eseguibile di Godot 4.5.1)
set -e
V="$1"; [ -z "$V" ] && { echo "uso: $0 <versione>"; exit 1; }
GODOT="${GODOT:-godot}"
sed -i "s/^const VERSION := \".*\"/const VERSION := \"$V\"/" scripts/g.gd
sed -i "s/^config\/version=\".*\"/config\/version=\"$V\"/" project.godot
sed -i "s/version=\"[0-9.]*\"/version=\"$V.0\"/g" export_presets.cfg
mkdir -p build/windows build/linux
"$GODOT" --headless --path . --export-release "Windows" build/windows/Pandemonio.exe
"$GODOT" --headless --path . --export-release "Linux" build/linux/Pandemonio.x86_64
rm -f "build/Pandemonio_v${V}_Windows.zip" "build/Pandemonio_v${V}_Linux.zip"
(cd build/windows && zip -9 -q "../Pandemonio_v${V}_Windows.zip" Pandemonio.exe)
(cd build/linux && zip -9 -q "../Pandemonio_v${V}_Linux.zip" Pandemonio.x86_64)
ls -la build/*.zip
