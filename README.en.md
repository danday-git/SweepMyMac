# SweepMyMac

[Bahasa Indonesia](README.md) · **English**

![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)
![UI](https://img.shields.io/badge/UI-SwiftUI-blue)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

A macOS app that shows what is filling your disk and helps you clean it safely. Files are only **moved to the Trash**, never permanently deleted.

## 🚀 Quick Start (for Beginners)

No Terminal and no coding needed. For Macs with Apple silicon (M1 or later), macOS 14 or newer.

### 1. Download

Open the [download page](https://github.com/danday-git/SweepMyMac/releases/latest) and click **SweepMyMac.zip**.

### 2. Install

Double-click the zip file, then drag **SweepMyMac** into your **Applications** folder.

### 3. Open it (only needed once)

Double-click **SweepMyMac**. macOS will block it because the app is not verified by Apple. Close the message, then open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

(On macOS 14: right-click the app → **Open**.)

### 4. Clean up

| Step | What you do |
| :---: | --- |
| 1 | Click **Start Scan** and wait. No file is changed. |
| 2 | Click **Clean Now**. Safe items are already selected. |
| 3 | Check the list, click **Move to Trash**, then confirm. |
| 4 | Empty the **Trash** so the disk space is actually freed. |

> [!TIP]
> Picked something by mistake? Until you empty the Trash you can get it back: open the Trash, right-click the file → **Put Back**.

## Screenshots

### Before Scanning

| Dark Mode | Light Mode |
| :---: | :---: |
| <img src="docs/screenshots/Dark-en.png" alt="Before Scanning, Dark Mode" width="400"> | <img src="docs/screenshots/Light-en.png" alt="Before Scanning, Light Mode" width="400"> |

### After Scanning

| Dark Mode | Light Mode |
| :---: | :---: |
| <img src="docs/screenshots/Result-Dark-en.png" alt="After Scanning, Dark Mode" width="400"> | <img src="docs/screenshots/Result-Light-en.png" alt="After Scanning, Light Mode" width="400"> |

<sub>Screenshots use sample data.</sub>

## Table of Contents

- [Quick Start](#-quick-start-for-beginners)
- [Screenshots](#screenshots)
- [Features](#features)
- [Build from Source](#build-from-source)
- [What Gets Scanned](#what-gets-scanned)
- [Safety](#safety)
- [Development](#development)
- [Contributing](#contributing)
- [License](#license)

## Features

- **Storage breakdown from real data**: Applications, Your Files, App Data, Developer Data, Caches, and System & Other.
- **Ways to Free Up Space**: the three biggest opportunities are listed first.
- **Grouped list**: *Ready to clean*, *Needs your decision*, and *Info only*.
- **An explanation for every item**: the ⓘ button says what it is and what happens if you clean it.
- **Colima (Docker) profiles**: size, status and last activity of each profile.
- **Scan progress**: timer and per-step status.
- **Indonesian & English**, dark & light mode.
- No external dependencies and no telemetry.

## Build from Source

Apple Command Line Tools (`xcode-select --install`) are enough; Xcode is not required.

```bash
git clone https://github.com/danday-git/SweepMyMac.git
cd SweepMyMac
./run.sh
```

To create `SweepMyMac.app` and `SweepMyMac.zip`:

```bash
./build_release.sh
```

The build targets the architecture of the Mac that builds it (not a Universal Binary).

## What Gets Scanned

| Category | Contents | Cleaned? |
| --- | --- | --- |
| App Leftovers | Data from removed apps | Caches and logs automatically; data and settings only if you select them |
| App Caches | `~/Library/Caches` | Recognized caches only |
| Developer Data | Xcode DerivedData, npm, Gradle, Maven, CocoaPods, Homebrew, Yarn, pnpm, Android Studio | Some automatically, some only if you select them |
| Large Files | Files and folders of 1 GB or more | No, view only |

Xcode Archives, Docker data and Colima data are shown but **protected**. For Colima profiles, the app only copies a command for you to run in Terminal.

## Safety

- Uses only the native macOS Trash API. Files can be restored until you empty the Trash.
- No automatic cleanup and no background processes.
- Every item is validated again right before it is moved; symlinks and protected locations are rejected.
- Works only inside your home folder and never asks for `sudo`.

See [SECURITY.md](SECURITY.md) for details.

> [!TIP]
> macOS restricts some folders, and those are skipped. For fuller results, enable **System Settings → Privacy & Security → Full Disk Access** for SweepMyMac.

## Development

```
SweepMyMac/         App source (Models, Scanner, Safety, Cleanup, ViewModels, Views)
SweepMyMacTests/    Unit tests
docs/screenshots/   README images
```

Running the tests requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
xcodebuild -scheme SweepMyMac -destination 'platform=macOS' test CODE_SIGNING_ALLOWED=NO
```

## Contributing

Issues and pull requests are welcome. Changes that affect file removal should come with tests.

## License

[MIT](LICENSE) © 2026 danday-git
