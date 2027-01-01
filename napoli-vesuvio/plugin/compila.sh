#!/usr/bin/env bash
# napoli-vesuvio/plugin/compila.sh   crea dist/PoloNapoli/PoloNapoli.asi. Serve clang-18 e lld-18, e build/napoli-vesuvio/polo.bin (grafica/crea_polo.py).
set -euo pipefail
qui=$(cd "$(dirname "$0")" && pwd); root=$(cd "$qui/../.." && pwd); o=$root/build/napoli-vesuvio/plugin; out=$root/dist/PoloNapoli
bin=$root/build/napoli-vesuvio/polo.bin; [ -f "$bin" ] || python3 "$qui/../grafica/crea_polo.py"
v=-18; mkdir -p "$o" "$out"
lib() { { echo "LIBRARY $1"; echo EXPORTS; printf '%s\n' "${@:2}"; } > "$o/$1.def"; lld-link$v /lib /machine:x64 /def:"$o/$1.def" /out:"$o/$1.lib" >/dev/null; }
lib ViceHook.dll scriptRegister scriptUnregister scriptWait nativeInit nativeCall keyboardHandlerRegister keyboardHandlerUnregister \
  showNotification logLine memRead memWrite pedWornKeys pedWornRemove pedWornEquip
lib KERNEL32.dll VirtualQuery GetTickCount QueryPerformanceCounter GetModuleFileNameW CreateFileW GetFileSizeEx ReadFile CloseHandle
cc="clang$v --target=x86_64-pc-windows-msvc -O2 -Wall -Wextra -Werror -ffreestanding -fno-exceptions -fno-rtti -fno-threadsafe-statics -mno-stack-arg-probe"
$cc -std=c++20 -c "$qui/polo.cpp" -o "$o/polo.obj"; $cc -std=c++20 -fno-builtin -c "$qui/base.cpp" -o "$o/base.obj"
printf '.section .rdata,"dr"\n.globl g_polo\n.balign 64\ng_polo:\n.incbin "%s"\n' "$bin" > "$o/dati.s"; clang$v --target=x86_64-pc-windows-msvc -c "$o/dati.s" -o "$o/dati.obj"
lld-link$v /dll /nodefaultlib /entry:DllMain /machine:x64 /timestamp:0 /out:"$out/PoloNapoli.asi" /implib:"$o/x.lib" "$o"/{polo,base,dati}.obj "$o"/{ViceHook,KERNEL32}.dll.lib
cp "$qui/../LICENZE.txt" "$out/"
echo "${out#"$root"/}/PoloNapoli.asi"
