# yt-dlp-termux

Native ARM64 Termux installer for yt-dlp with curl_cffi browser impersonation. No proot or separate Linux distribution needed.

## Requirements

- Termux on an ARM64 Android device (aarch64)
- Internet access and sufficient disk space for dependencies
- Standard Termux package prefix

The installer installs the Python and build dependencies, FFmpeg, and Node.js (22+), then installs yt-dlp and curl_cffi in an isolated Python virtual environment.

**Note:** Installation and updates run a full Termux package upgrade. Review the script before running it. It creates or replaces the three launcher files in the Termux bin directory; an existing yt-dlp launcher there will be overwritten.

## Install / upgrade from v1.0

Download or clone this repository, then run from its directory:

```bash
bash build-ytdlp-termux.sh
```

The v1.1 installer can be run over an existing v1.0 installation. Once installed, the following commands are available from anywhere in Termux:

```bash
yt-dlp --version
yt-dlp --list-impersonate-targets
yt-dlp --impersonate chrome "URL"
yt-dlp-termux-test
yt-dlp-termux-update
```

The update command uses the locally installed copy of the installer to update packages; it does not fetch a newer installer version from GitHub. To upgrade the installer itself, download the new release and run it again.

## Tests

The installer checks:

- Node.js version (22 or later).
- Python dependency consistency with pip check.
- curl_cffi import and live Chrome/Safari impersonation via tls.peet.ws.
- yt-dlp's curl_cffi networking module import and available impersonation targets.

The tests require network access to tls.peet.ws; a network error will cause the test to fail. They are not a guarantee that every extractor or website works.

## Installation layout

The application and its venv are under `~/.local/opt/yt-dlp-termux/`. Launchers are in `$PREFIX/bin`.

Following a Python minor-version upgrade, the installer rebuilds its application venv and reinstalls the dependencies. Packages installed manually in that venv will be removed if a rebuild is required.

## Compatibility

The original v1.0 script was tested on a OnePlus Nord 5. Version 1.1.0 has passed local shell syntax and simulated venv tests but still needs an on-device Termux test. Reports from other devices are welcome.

## Version

```bash
bash build-ytdlp-termux.sh --version
```

See [CHANGELOG.md](CHANGELOG.md) for the release history.
