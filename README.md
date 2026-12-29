# Kumare 2.17.15 · Windows x64

Updated Windows build with profile controls, mod catalog and refreshed Qt interface.

## Windows installer
After downloading and extracting this repository, run `Assemble.cmd` from its root. This joins the two installer parts, verifies SHA-256 and saves Kumare-Setup-2.17.15.exe without launching it.

SHA-256 `0975E20AA0083FA99233762CCA10D5979971B60B3B1C8B2992870BB0F7077BE9`

## Build
Install stable Rust x64 MSVC 1.90+, Visual Studio 2022 Build Tools (Desktop development with C++ and Windows SDK), and Qt 6.9+ MSVC 2022 x64 with Qt Quick, Controls, Dialogs and SVG. Run `Build.cmd`. The output is `dist/Kumare/Kumare.exe` and `dist/Kumare-Rust-Windows-x64.zip`. Keep the Qt DLLs alongside the executable.

Alternatively, run the **Kumare Windows x64** workflow in GitHub Actions and download the artifact after a successful build. Python and WSL are not required. The repository stores the icon font compressed; the build restores it in the package.

Java 25 is needed for Minecraft 26.2/26.1.2, Java 21 for 1.21.11. A Microsoft account owning Minecraft Java Edition is required to play.
