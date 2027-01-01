# Kumare · Windows x64

## Run the portable launcher

Download the ZIP of the main branch and extract the entire folder. Run `Assemble.cmd` from its root. It joins all eight parts in `installer/`, checks SHA-256 and writes `Kumare.exe` in the same folder. Launch it manually. Use a fresh folder if a previous copy already exists.

**Kumare.exe** · 158,522,086 bytes  
SHA-256 `8FE6269DC630E84F674E2198DD1E12858EC1B477F90CEC149F18025C69FB4B9D`

## First launch

Kumare.exe is self-contained and includes Qt and Java 25. No previous Kumare install is required. Run it from a writable folder on Windows x64. Choose **Sign in with Microsoft** and follow the device code instructions in your browser. Internet access is required for sign-in and the first game download.

The launcher extracts its runtime into `%LOCALAPPDATA%\KumareDesktop` and keeps accounts, worlds and profiles in `%LOCALAPPDATA%\Kumare`. Existing data is reused on subsequent starts. Do not share either directory.

## Interface

The 26.2 intro displays **kumare x larp** when Fabric loads Larp Client, or **kumare** otherwise. Click to continue. The launcher includes six animated wallpaper patterns, accent colors, animated wallpapers, quick actions and menu sounds. The Minecraft 26.2 menu carries the selected theme into Options, Multiplayer and world selection. Its Larp compatibility layer replaces the menu panorama outside a loaded world.

The launcher sources are in `backend/`, `host/` and `ui/`. The standalone wrapper is in `portable/`. The changed 26.2 menu sources and shaders are in `ingame/26.2/`. The desktop build uses the packaged mods in `ui/ingame/dist/`.

## Build
Install stable Rust x64 MSVC 1.90+, Visual Studio 2022 Build Tools (Desktop development with C++ and Windows SDK), and Qt 6.9+ MSVC 2022 x64 with Qt Quick, Controls, Dialogs and SVG. Run `Build.cmd`. The output is `dist/Kumare/Kumare.exe` and `dist/Kumare-Rust-Windows-x64.zip`. Keep the Qt DLLs alongside the executable.

Alternatively, run the **Kumare Windows x64** workflow in GitHub Actions and download the artifact after a successful build. Python and WSL are not required. The repository stores the icon font compressed; the build restores it in the package.

Java 25 is needed for Minecraft 26.2/26.1.2, Java 21 for 1.21.11. A Microsoft account owning Minecraft Java Edition is required to play.
