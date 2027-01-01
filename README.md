<div align="center">

# kumare

**Minecraft Java Edition &nbsp; · &nbsp; Windows x64**

[**Download ZIP**](https://github.com/minecraftwithlogs/kumare/archive/refs/heads/main.zip) &nbsp; · &nbsp; [Website](https://kumare.lol/) &nbsp; · &nbsp; [Join Discord](https://discord.gg/mmxEf32C35) &nbsp; · &nbsp; [Privacy](https://kumare.lol/#who-we-are)

<img src="docs/home.png" alt="Kumare launcher preview with the default profile and the sign-in button" width="920">

</div>

## Play your way

Keep a clean survival setup and a separate modded profile without swapping files by hand. Pick a profile on Home, choose a Minecraft version and press **Play**.

| | |
| --- | --- |
| **Profiles** | Keep worlds, mods, texture packs and performance settings together. |
| **Appearance** | Choose an animated wallpaper and your own accent color. |
| **Mod store** | Search Modrinth and check the game version and loader before installing. |
| **Diagnostics** | Check live logs, network activity and hardware usage when something feels slow. |

## Get started on Windows

1. [Download the repository ZIP](https://github.com/minecraftwithlogs/kumare/archive/refs/heads/main.zip) and extract it to a new folder. Keep the `installer` folder next to `Assemble.cmd`.
2. Run **Assemble.cmd**. It combines the 72 parts, checks the file and writes **Kumare.exe**. It won’t overwrite an existing copy.
3. Open **Kumare.exe** and select **Sign in**. Enter the code only on Microsoft’s website. Use an account with access to Minecraft Java Edition.
4. Choose your version and press **Play**. The portable package includes Java 21 and 25. The first launch needs an internet connection to download game files.

<details>
<summary><strong>Verify the portable download</strong> · 209.5 MiB</summary>

Run this in PowerShell from the folder containing the assembled file.

```powershell
Get-FileHash .\Kumare.exe -Algorithm SHA256
```

The expected SHA-256 for the 219,692,603-byte executable is

```text
db070f77f434b1149652f309cce0684e4c5d79f1677622b590a4807c1ad164ba
```

If the result differs, download a fresh copy before running it.

</details>

<details>
<summary><strong>Where your data lives</strong></summary>

The portable build signs in through Microsoft using MinecraftAuth. It ships without saved player accounts. On a PC where you’ve used Kumare before, it can reuse the profiles and sign-ins saved under your Windows account.

- `%LOCALAPPDATA%\Kumare` holds your profiles, worlds and preferences. Windows DPAPI protects saved refresh tokens.
- `%LOCALAPPDATA%\KumareDesktop` holds the unpacked application and runtime.

Never post a sign-in code, token or account folder. Remove private details from logs before sharing them.

</details>

<details>
<summary><strong>Build from source</strong></summary>

The source build is a separate development snapshot. To run the packaged version pictured above, use **Assemble.cmd**.

The launcher sources are in `backend/`, `host/` and `ui/`. The standalone wrapper is in `portable/`. The 26.2 menu sources and shaders are in `ingame/26.2/`. The desktop build uses the packaged mods in `ui/ingame/dist/`.

### Requirements
Install stable Rust x64 MSVC 1.90+, Visual Studio 2022 Build Tools (Desktop development with C++ and Windows SDK), and Qt 6.9+ MSVC 2022 x64 with Qt Quick, Controls, Dialogs and SVG. Run `Build.cmd`. The output is `dist/Kumare/Kumare.exe` and `dist/Kumare-Rust-Windows-x64.zip`. Keep the Qt DLLs alongside the executable.

Alternatively, run the **Kumare Windows x64** workflow in GitHub Actions and download the artifact after a successful build. Python and WSL are not required. The repository stores the icon font compressed; the build restores it in the package.

</details>

## Join the community

[**Join the Kumare Discord ↗**](https://discord.gg/mmxEf32C35) to share your setup, ask for help or suggest a feature. For a bug report, include your Minecraft version and the steps that trigger the problem.

---

<sub>Kumare is an independent launcher for Minecraft Java Edition. It is not affiliated with Mojang or Microsoft.</sub>
