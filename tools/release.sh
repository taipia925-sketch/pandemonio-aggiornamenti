#!/bin/bash
# Prepara una versione: imposta il numero, esporta Windows e Linux, crea gli zip.
# Uso: tools/release.sh 0.1.1   (dalla cartella del progetto; GODOT = percorso dell'eseguibile di Godot 4.5.1)
set -e
V="$1"; [ -z "$V" ] && { echo "uso: $0 <versione>"; exit 1; }
GODOT="${GODOT:-godot}"
sed -i "s/^const VERSION := \".*\"/const VERSION := \"$V\"/" scripts/g.gd
sed -i "s/^config\/version=\".*\"/config\/version=\"$V\"/" project.godot
sed -i "s/version=\"[0-9.]*\"/version=\"$V.0\"/g" export_presets.cfg
# Android: nome e numero di versione (1.9.0 -> 10900; deve sempre crescere)
IFS=. read -r MA MI PA <<< "$V"
sed -i "s/^version\/name=\".*\"/version\/name=\"$V\"/" export_presets.cfg
sed -i "s/^version\/code=.*/version\/code=$((MA * 10000 + MI * 100 + PA))/" export_presets.cfg
mkdir -p build/windows build/linux build/android
"$GODOT" --headless --path . --export-release "Windows" build/windows/Pandemonio.exe
"$GODOT" --headless --path . --export-release "Linux" build/linux/Pandemonio.x86_64
# APK firmato: la chiave è in android/firma.env (NON va pubblicata: serve per firmare anche i prossimi aggiornamenti)
if [ -f android/firma.env ]; then
	set -a; . android/firma.env; set +a
	"$GODOT" --headless --path . --export-release "Android" build/android/Pandemonio.apk
	cp build/android/Pandemonio.apk "build/Pandemonio_v${V}_Android.apk"
else
	echo "android/firma.env mancante: salto l'APK"
fi
rm -f "build/Pandemonio_v${V}_Windows.zip" "build/Pandemonio_v${V}_Linux.zip"
(cd build/windows && zip -9 -q "../Pandemonio_v${V}_Windows.zip" Pandemonio.exe)
(cd build/linux && zip -9 -q "../Pandemonio_v${V}_Linux.zip" Pandemonio.x86_64)
ls -la build/*.zip build/*.apk 2>/dev/null || true
