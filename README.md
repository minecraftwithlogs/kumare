# Kumare 2.17.0 — Rust Windows x64

Rust backend with a native Qt 6/QML host. This repository contains source code, not a prebuilt Windows EXE.

## Build
Install stable Rust x64 MSVC 1.90+, Visual Studio 2022 Build Tools (Desktop development with C++ and Windows SDK), and Qt 6.9+ MSVC 2022 x64 with Qt Quick, Controls, Dialogs and SVG. Run `Build.cmd`. The output is `dist/Kumare/Kumare.exe` and `dist/Kumare-Rust-Windows-x64.zip`. Keep the Qt DLLs alongside the executable.

Alternatively, run the **Kumare Windows x64** workflow in GitHub Actions and download the artifact after a successful build. Python and WSL are not required. The repository stores the icon font compressed; the build restores it in the package.

Java 25 is needed for Minecraft 26.2/26.1.2, Java 21 for 1.21.11. A Microsoft account owning Minecraft Java Edition is required to play.
