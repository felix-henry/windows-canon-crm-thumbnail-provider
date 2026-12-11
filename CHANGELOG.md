# Changelog

All notable technical changes to **Canon CRM Thumbnail Provider** are documented in this file.  
For short, plain-English release notes used automatically on GitHub Releases (`v*`), see [RELEASES.md](RELEASES.md).

## Unreleased

- **Windows Explorer Thumbnails & Metadata (`CRMThumbnailProvider.dll`)**:
  - Added `CRMThumbnailProvider.dll` implementing `IInitializeWithStream`, `IThumbnailProvider` (`CLSID_CRMThumbnailProvider`), and read-only `IPropertyStore` / `IPropertyStoreCapabilities` (`CLSID_CRMPropertyHandler`) bound strictly to `.crm` (`PerceivedType = video`) without colliding with `.CR3` WIC codecs or Windows Photos.
  - Added a Zero-LibRaw ISO-BMFF fast path (`ScanCrmFastPreview` + `CrmDemuxer` + `IWICBitmapScaler`) extracting `uuid`/`PRVW` and `THMB` previews in ~1–3 ms without loading `libraw.dll` or OpenMP in Explorer workers.
  - Defaults to unmodified camera previews (`ThumbnailMode = 2`, keeping `CLog2`, `CLog3`, `PQ`, and `HLG` authentically flat as shot), with optional calibrated `CLog2`/`CLog3`/`PQ`/`HLG` → sRGB in-place Viewing-LUT (`ThumbnailMode = 0`) and `LibRaw` half-size CRX RAW fallback (`ThumbnailMode = 1`, including `CRM LightRaw` `Quality == 130` / `7` white-balance guard and `OMP_WAIT_POLICY=PASSIVE` prior to `/DELAYLOAD:libraw.dll`).
  - Exposes clip duration, frame dimensions, milliframes/s, Canon compression (`StandardRaw`/`LightRaw` + gamma/HDR profile), bitrates, PCM audio layout, and camera Make/Model (`CMT1`) in Windows Explorer columns, Details pane, and hover InfoTips.
- **64-bit ISO-BMFF Container Demuxer & Diagnostic CLI (`CrmDemuxer`, `crm_probe.exe`)**:
  - Built 64-bit `StreamDatastream` (`4 × 64 KB` LRU cache + `>= 128 KB` bypass) and `CrmDemuxer` (`ftypcrx `, `moov`, `CRAW`, `in24`/`ipcm` 24-bit BE→LE PCM, `tmcd`, `CTMD`) supporting multi-gigabyte clips without full-file buffering.
  - Added `crm_probe.exe` for container box inspection, `--tracks`, `--audio-info`, `--seek-ms`, synchronized 24-bit WAV export (`--audio-out`, `--audio-channels 2|4`), single-frame PNG extraction (`--out`, `--half|--full|--thumb`), and 512 KB low-stack verification (`--low-stack`).
- **Windows 11 Dark Native Installer, Packaging & Test Suite (`Setup.exe`, `Install.exe`, `Uninstall.exe`, `scripts/`, `tests/`)**:
  - Built native Direct2D/DWrite/DWM dark-mode `Setup.exe` (single LZMS-compressed EXE), `Install.exe`, and `Uninstall.exe` supporting per-user (`HKCU`, no admin) and system-wide (`HKLM`, UAC shield) scopes, Maintenance Mode (*Repair / Update* + in-window *Uninstall*), optional Viewing-LUT checkbox (`--thumb-lut`), lock-safe `*.old.*` DLL swaps, uninstall delete retries, and legacy key cleanup (`UnregisterLegacyCrmVideoStackScope`).
  - Added `scripts/build.ps1 -Package`, `install.ps1`, `uninstall.ps1`, `update.ps1`, and modular PowerShell/C++ verification suites (`tests/run_tests.ps1`, `test_releases.ps1`, `test_stack_audit.ps1` enforcing `0` frames `>= 4096` bytes, `test_thumbnails.ps1`, and `test_packaging_e2e.ps1`).
