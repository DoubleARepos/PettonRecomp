# PettonRecomp

An unofficial native static recompilation project for the original PSP release of LocoRoco, built on [PortableKit](https://github.com/TeamGDB/PortableKit). This is a public-preview project, not an emulator distribution or an official Sony product.

## Release v0.1.3

This public preview supports local compilation from a single user-supplied ISO, standalone play and RecompLauncher integration. The release package contains project source, patches, scripts and the setup wrapper, not the compiled game or original game data.

## Compatibility

Target: North American UCUS-98662, Windows x64, strict AOT. Title and opening movie, gameplay, saving/loading, controls and corrected scenery, jump behavior, circular transitions and stage silhouettes have been tested in the development build. The separate Windows x64 release-candidate build passed all 11 gameplay acceptance checks on December 2, 2026, after manually deploying missing runtime DLLs. All 20 final clean RecompLauncher installation checks passed on December 6, 2026, on the development machine, including non-administrator preparation, automatic dependency discovery, runtime deployment, gameplay, managed save and settings persistence, save backup and restoration, and repeated preparation. A separate fresh Windows machine and cross-version upgrades have not yet been tested. Audio uses a game-specific approximately -3 dB SAS balance adjustment on mixed grains; relative musical desynchronization during lag remains a known limitation. The pixel-mask and rotated-sprite corrections cover tested cases, not all PSP rendering behavior. Other regions and platforms are untested.

## Requirements

- Windows x64, Git, Windows PowerShell, CMake 3.20+, Visual Studio 2022 C++ build tools (x64), Python 3 and Vulkan SDK with glslangValidator.
- Your own North American LocoRoco UMD ISO (UCUS-98662). No separate decrypted executable is required.
- Internet access for pinned PortableKit and SDL3 dependencies. SDL3 is resolved or downloaded automatically; FFmpeg is supplied by the upstream dependency.

## Prepare and play (Windows)

Extract the portable release ZIP and open PowerShell in its root:

```powershell
.\PettonSetup.exe --prepare 'C:\Games\LocoRoco.iso'
.\PettonSetup.exe --play
```

The wrapper builds the game locally from your ISO. It does not install system tools or require a pre-generated game corpus. Close the game before rebuilding. The first build can take considerable time. The original ISO is retained locally as game/disc.iso. The scripts verify the original executable hashes and reconstruct the exact supported ELF. Do not distribute game data, generated code or the locally built game executable.

For a repository checkout without the wrapper, use `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Prepare.ps1 -IsoPath <path>` (replace `<path>` with your quoted ISO path), then run Play.ps1 in the same manner. The upstream built-in `--install` remains unsupported.

## RecompLauncher (Windows)

The integration was validated using RecompLauncher 0.95.0-beta.1 and a locally registered developer build. Public catalog availability is not implied.

1. Install the Windows toolchain prerequisites listed above.
2. For a local release package, extract the ZIP and register its root using Settings > Developers > Developer tools > Add a build.
3. Select PettonRecomp, choose Easy Setup and supply your North American LocoRoco ISO.
4. Wait for local compilation to finish, then select Play.

Preparation downloads and verifies SDL3 when needed, fetches the pinned PortableKit revision, applies the compatibility, persistent-data and clean shutdown patches, generates the AOT corpus and deploys the runtime DLLs. Repeated preparation can reuse existing artifacts. No administrator privileges were required in the tested configuration.

## Building the setup wrapper

Open the x64 Native Tools Command Prompt for Visual Studio 2022 and run the following command from the repository root:

```cmd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\Build-Launcher.ps1
```

The build script compiles `PettonSetup.exe` as a Windows GUI-subsystem executable with an embedded `asInvoker` application manifest. This allows RecompLauncher to launch PettonRecomp without displaying an additional console window or requiring administrator privileges.

Easy Setup continues to provide preparation progress, and normal game closure returns a successful exit status.

The setup wrapper contains no original game data or generated game recompilation code.

## Building the setup wrapper

Open the x64 Native Tools Command Prompt for Visual Studio 2022 and run the following command from the repository root:

```cmd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\Build-Launcher.ps1
```

The build script compiles `PettonSetup.exe` with an embedded `asInvoker` application manifest, allowing RecompLauncher to start the setup utility without requiring administrator privileges.

The setup wrapper contains no original game data or generated game recompilation code.

## Save data and settings

Standalone installations retain PSP savedata under `game/ms0/PSP/SAVEDATA/` and settings under `%APPDATA%\LocoRoco1PortableKit\UCUS98662\settings.ini`.

When launched with RecompLauncher-managed data, PSP savedata is stored under `{data}/ms0/PSP/SAVEDATA/` and settings under `{data}/settings.ini`, where `{data}` denotes the launcher's managed data directory. The manifest declares the savedata directory for launcher backups. Backup and restoration of game progress have been tested; settings persist but are not included in that declaration.

Standalone and managed data are separate; existing standalone saves are not automatically migrated. Back up both saves and settings before replacing an installation. Cross-version update compatibility remains unverified.



## Default controls

| Action | Key |
|---|---|
| L / R | Q / W |
| Jump (L+R) | Space |
| Cross / Circle | Z / X |
| Square / Triangle | A / S |
| Start / Select | Enter / Backspace |
| D-pad | Arrow keys |

Existing PortableKit user settings may override new defaults. The original standalone data organization is retained for compatibility.

## Optional executable icon

PettonRecomp does not distribute copyrighted game artwork.

Users may optionally supply their own Windows `.ico` file at `resources/LocoRoco_Kulche.ico` before running preparation. If this file is absent, PettonRecomp builds without a custom executable icon.

Personal icon files are excluded from version control and must not be included in public release archives.

## Credits and licensing

PortableKit and PSPRecomp contributors, and the respective upstream dependency authors. LocoRoco and its game assets belong to their respective rights holders. No affiliation with Sony. The compatibility patch includes upstream source context under its MIT license; see `LICENSE-PORTABLEKIT` and `THIRD_PARTY_NOTICES.md`.

Original PettonRecomp contributions are licensed under the MIT License. PortableKit and PSPRecomp retain their respective upstream licenses. Original game data and assets are not included or covered by this license.
