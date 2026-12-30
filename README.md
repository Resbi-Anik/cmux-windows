# cmux for Windows

Native 64-bit Windows builds of [cmux](https://github.com/manaflow-ai/cmux)'s terminal
multiplexer (`cmux-tui`): workspaces, panes, tabs, a sidebar and the `cmux` control CLI,
running inside Windows Terminal. Panes run real Windows shells through ConPTY.

This is the terminal (TUI) cmux. The cmux macOS desktop app (Swift and AppKit) does not run
on Windows. Upstream labels Windows support **experimental**.

## Install

You need Windows 10 (1809 or later) or Windows 11 on x64. No administrator rights are
needed.

### Option 1: download the zip

1. Open this repo's **Releases** page and download `cmux-windows-x86_64.zip`.
2. Right-click the zip, choose **Extract All…**, and open the extracted `cmux` folder.
3. In that folder, right-click an empty area, choose **Open in Terminal**, and run:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```

4. Close the terminal and open a new one, then run `cmux`.

The installer copies `cmux.exe` and `cmux-tui-hook.exe` to
`%LOCALAPPDATA%\Programs\cmux` and adds that folder to your user `PATH`.

### Option 2: one command (public repo only)

```powershell
irm https://raw.githubusercontent.com/Resbi-Anik/cmux-windows/main/install.ps1 -OutFile $env:TEMP\cmux-install.ps1
powershell -ExecutionPolicy Bypass -File $env:TEMP\cmux-install.ps1 -Download
```

`-Download` fetches the latest release, checks its SHA-256, and installs it. This works
only while the repo is public, because GitHub does not serve a private repo's files
without signing in.

### Manual install

Unzip the release anywhere, for example `C:\Tools\cmux`, add that folder to `PATH`, and
keep `cmux.exe` and `cmux-tui-hook.exe` in the same folder.

### Update and uninstall

- **Update:** install a newer release the same way. Stop running sessions first
  (`cmux server stop`).
- **Uninstall:**

  ```powershell
  powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\Programs\cmux\install.ps1" -Uninstall
  ```

  If that copy of the script is gone, run `install.ps1 -Uninstall` from any release zip.

If Windows SmartScreen warns about an unrecognized app, the binaries are unsigned. Choose
**More info**, then **Run anyway**, or check the zip against its `.sha256` file first.

## Use

Run these in Windows Terminal (recommended; the old console host renders less well):

```powershell
cmux                                  # start or attach the default "main" session
cmux --session agents                 # a named session
cmux server start --session agents    # durable headless session
cmux attach --session agents
cmux server stop --session agents
cmux workspace create --name api      # control CLI, from inside a session
cmux --help
```

- New panes run `pwsh.exe`. Without it they use `powershell.exe`, then `cmd.exe`.
- The prefix key is `Ctrl-b`. `Ctrl-b d` detaches.
- Config lives at `%APPDATA%\cmux\cmux-tui.json`; set `CMUX_TUI_CONFIG` to use another
  file.
- Logs go to `%LOCALAPPDATA%\cmux-tui\client.log`.

Keyboard, mouse and configuration docs:
[cmux-tui docs](https://github.com/manaflow-ai/cmux/tree/main/cmux-tui/docs).

## Known limits on Windows

- `machine-agent` and the `remote` daemon commands need Unix sockets, so they are
  unavailable on Windows.
- SSH machine targets need a Linux host. For a Windows machine, install a Linux
  distribution in WSL 2 and connect to it over SSH.
- The chatmux relay is not included. Upstream has no tested Windows PTY backend for it.
- The binaries are unsigned.

## How it is built

[`.github/workflows/build-windows.yml`](.github/workflows/build-windows.yml) checks out
`manaflow-ai/cmux` at the commit in [`CMUX_REF`](CMUX_REF), with the `ghostty` submodule.
It then builds `cmux-tui` on a `windows-2025` runner the same way upstream's own Windows
job does: Zig 0.16.0 builds `libghostty-vt`, and Rust builds for
`x86_64-pc-windows-gnu`, linking with LLVM `lld`. A smoke test runs the binary, and the
job uploads `cmux-windows-x86_64.zip`.

- **Every push:** the zip is attached to the workflow run as an artifact.
- **Publish a release:** push a tag (`git tag v0.1.0 && git push origin v0.1.0`), or run
  the workflow manually from the **Actions** tab and tick **release**.
- **Build another upstream version:** change `CMUX_REF`, or set `cmux_ref` when you run
  the workflow manually.

Each zip's `BUILD-INFO.txt` names the exact cmux and Ghostty commits it came from.

## License

The binaries are built from cmux and Ghostty source without changes. They ship with their
license files (`LICENSE-cmux.txt`, `LICENSE-ghostty.txt`, `THIRD_PARTY_LICENSES.md`,
`ATTRIBUTIONS.md`). The corresponding source is the upstream commit named in
`BUILD-INFO.txt`. This repo is not affiliated with Manaflow.
