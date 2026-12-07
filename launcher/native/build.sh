#!/bin/sh
# Cross-compiles win11-catppuccin-tui.exe from Linux with LLVM (clang, lld-link, llvm-dlltool, llvm-rc).
# On Windows you can use ..\..\build.ps1 instead (C# version, same behavior).
set -e
cd "$(dirname "$0")"
OUT=../../win11-catppuccin-tui.exe
llvm-dlltool -m i386:x86-64 -d kernel32.def -l kernel32.lib
llvm-dlltool -m i386:x86-64 -d user32.def   -l user32.lib
llvm-rc /fo launcher.res launcher.rc
clang --target=x86_64-pc-windows-msvc -O2 -ffreestanding -fno-builtin -fno-stack-protector \
      -mno-stack-arg-probe -c launcher.c -o launcher.obj
lld-link /nologo /subsystem:console /entry:entry /nodefaultlib /out:$OUT \
         launcher.obj launcher.res kernel32.lib user32.lib
rm -f launcher.obj launcher.res kernel32.lib user32.lib
echo "Built $OUT"
