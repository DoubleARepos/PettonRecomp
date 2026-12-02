# PettonRecomp

An unofficial native static recompilation project for the original PSP release of LocoRoco, built on [PortableKit](https://github.com/TeamGDB/PortableKit). This is a **v0.1.0 public-preview release candidate**, not an emulator distribution or an official Sony product.

## Compatibility

Target: North American UCUS-98662, Windows x64, strict AOT. Title and opening movie, gameplay, saving/loading, controls and corrected scenery, jump behavior, circular transitions and stage silhouettes have been tested in the development build. The separate Windows x64 release-candidate build passed all 11 gameplay acceptance checks on December 2, 2026, after manually deploying missing runtime DLLs. Automated runtime deployment still needs a fresh-launch check. Audio uses a game-specific approximately -3 dB SAS balance adjustment on mixed grains; relative musical desynchronization during lag remains a known limitation. The pixel-mask and rotated-sprite corrections cover tested cases, not all PSP rendering behavior. Other regions and platforms are untested.

## Requirements

- Git, PowerShell, CMake 3.20+, Visual Studio 2022 C++ build tools (x64), Python 3.
- SDL3 development package, Vulkan SDK with glslangValidator on PATH, FFmpeg dependencies per the [pinned upstream build guide](https://github.com/TeamGDB/PortableKit/blob/33800c4060c53f3233e08f8ab2cc4590a0872063/docs/BUILDING.md).
- Your own North American UMD ISO and a matching already-decrypted EBOOT ELF. No game data is included. The built-in ISO installer is not supported by this provisional profile; do not use `--install`.

## Build from source (Windows)

Clone this repository and open PowerShell in its root. You may need to allow local scripts using `powershell -NoProfile -ExecutionPolicy Bypass -File ...` for the script you intend to run.

```powershell
.\scripts\Prepare-LocalEboot.ps1 -Source 'C:\path\to\your\decrypted\EBOOT.BIN'
# Copy your own matching disc ISO to game\disc.iso.
.\scripts\Build.ps1 -SDL3Dir 'C:\path\to\SDL3\lib\cmake\SDL3'
.\scripts\Play.ps1
```

`-SDL3Dir` can be omitted when CMake finds SDL3 automatically. Check configure output for Vulkan renderer and FFmpeg availability; a headless build is not a playable release. The build script fetches the pinned upstream checkout and applies our compatibility patch locally. It stages the bundled FFmpeg runtime DLLs alongside the Release executable. It validates the decrypted EBOOT SHA-256, generates the corpus locally with load base `0x08804000`, unit span `0x4000`, and the additional executable range `0x089B3948-0x089B4C90`, then builds the native target. Expected development generation: 89 units, 354441 registered blocks. `Play.ps1` disables interpreter fallback. Do not distribute the generated corpus or resulting game executable without appropriate rights.

## Default controls

| Action | Key |
|---|---|
| L / R | Q / W |
| Jump (L+R) | Space |
| Cross / Circle | Z / X |
| Square / Triangle | A / S |
| Start / Select | Enter / Backspace |
| D-pad | Arrow keys |

Existing PortableKit user settings may override new defaults. Save data remains local; the original data organization is retained for compatibility.

## Credits and licensing

PortableKit and PSPRecomp contributors, and the respective upstream dependency authors. LocoRoco and its game assets belong to their respective rights holders. No affiliation with Sony. The compatibility patch includes upstream source context under its MIT license; see `LICENSE-PORTABLEKIT` and `THIRD_PARTY_NOTICES.md`. The project owner's license for original PettonRecomp contributions is to be confirmed before publication.

Original PettonRecomp contributions are licensed under the MIT License. PortableKit and PSPRecomp retain their respective upstream licenses. Original game data and assets are not included or covered by this license.
