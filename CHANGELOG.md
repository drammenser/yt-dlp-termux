# Changelog

## 1.1.0

- Recreate the isolated virtual environment after a Python minor-version change or if its pip no longer works. Use the Termux system interpreter explicitly.
- Install Node.js if a supported version (22+) is not already available. Enable Node.js in the yt-dlp launcher for JavaScript challenges.
- Verify that yt-dlp's curl_cffi networking module imports successfully, in addition to the existing live impersonation tests.
- Make the installed test command run all installation checks.
- Fix the script's shebang placement and invoke the installer with Bash explicitly from the updater/test launchers.
- Add an installer version flag and document upgrade behavior.

Thanks to the r/termux community for the feedback that motivated this release.

## 1.0.0

- Original native ARM64 Termux installer with isolated Python venv, yt-dlp, curl_cffi, launcher scripts, and Chrome/Safari impersonation tests.
- Tested on OnePlus Nord 5.
