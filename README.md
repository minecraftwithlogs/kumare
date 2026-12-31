# Kumare · Windows x64

## Run the portable launcher

Download the ZIP of the main branch and extract the entire folder. Run `Assemble.cmd` from its root. It joins all eight parts in `installer/`, checks SHA-256 and writes `Kumare.exe` in the same folder. Launch it manually. Use a fresh folder if a previous copy already exists.

**Kumare.exe** · 158,811,288 bytes  
SHA-256 `9D7C028134D9B8EE5100A7D3DC6320EEDE324C8376ABB04318F2C7BC04064F1C`

## Interface

The launcher includes accent colors, animated wallpapers, quick actions and menu sounds. The Minecraft 26.2 menu carries the selected theme into Options, Multiplayer and world selection. Its Larp compatibility layer replaces the menu panorama outside a loaded world.

The launcher sources are in `backend/`, `host/` and `ui/`. The standalone wrapper is in `portable/`. The changed 26.2 menu sources and shaders are in `ingame/26.2/`. The desktop build uses the packaged mods in `ui/ingame/dist/`.

## Build
Install stable Rust x64 MSVC 1.90+, Visual Studio 2022 Build Tools (Desktop development with C++ and Windows SDK), and Qt 6.9+ MSVC 2022 x64 with Qt Quick, Controls, Dialogs and SVG. Run `Build.cmd`. The output is `dist/Kumare/Kumare.exe` and `dist/Kumare-Rust-Windows-x64.zip`. Keep the Qt DLLs alongside the executable.

Alternatively, run the **Kumare Windows x64** workflow in GitHub Actions and download the artifact after a successful build. Python and WSL are not required. The repository stores the icon font compressed; the build restores it in the package.

Java 25 is needed for Minecraft 26.2/26.1.2, Java 21 for 1.21.11. A Microsoft account owning Minecraft Java Edition is required to play.
