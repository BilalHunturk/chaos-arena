#!/usr/bin/env bash
# Tüm testleri çalıştırır. Godot yolu: $GODOT ya da varsayılan kurulum yeri.
# Bir test çalışma hatası (SCRIPT ERROR) verirse de başarısız sayılır,
# çünkü GDScript'te hata fırlatma yok; hatalı test sessizce yarıda kalabilir.
# Kullanım: tools/run_tests.sh [dosya-adı-filtresi]
set -u
cd "$(dirname "$0")/.."
G="${GODOT:-/c/Users/HateM/AppData/Local/Programs/Godot/Godot_v4.7.2-stable_win64_console.exe}"
"$G" --headless --path . --import >/dev/null 2>&1
out=$("$G" --headless --path . -s res://tests/run_tests.gd -- "$@" 2>&1)
code=$?
printf '%s\n' "$out" | grep -v '^Godot Engine v'
if printf '%s\n' "$out" | grep -qE 'SCRIPT ERROR|Parse Error|Compile Error'; then
	echo "!! Betik hatası bulundu — başarısız sayılıyor."
	exit 1
fi
exit $code
