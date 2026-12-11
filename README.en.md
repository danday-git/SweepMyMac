<div align="center">

# SweepMyMac

**Find out what is filling your Mac's disk, then clean it safely.**

[![Release](https://img.shields.io/github/v/release/danday-git/SweepMyMac?color=blue)](https://github.com/danday-git/SweepMyMac/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/danday-git/SweepMyMac/total?color=blue)](https://github.com/danday-git/SweepMyMac/releases)
![Platform](https://img.shields.io/badge/macOS-14%2B-lightgrey)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[**Download**](https://github.com/danday-git/SweepMyMac/releases/latest) ·
[Quick Start](#quick-start) ·
[Screenshots](#screenshots) ·
[FAQ](#faq) ·
[Bahasa Indonesia](README.md)

<img src="docs/screenshots/Result-Dark-en.png" alt="SweepMyMac scan results" width="720">

</div>

---

## About

SweepMyMac is a native macOS app for analyzing and cleaning storage. It shows where your disk space goes, explains every finding, and only **moves files to the Trash**, never deleting them permanently.

## Features

| Feature | Description |
| --- | --- |
| **Storage breakdown** | Applications, your files, app data, developer data, caches and system |
| **Prioritized suggestions** | The three biggest ways to free up space, listed first |
| **Grouped list** | *Ready to clean*, *Needs your decision* and *Info only* |
| **Explanation per item** | What it is, and what happens if you clean it |
| **Colima profiles** | Size, status and last activity of each Docker profile |
| **Private** | No network access, no telemetry, no external dependencies |
| **Two languages** | Indonesian and English, with dark and light mode |

## Quick Start

No Terminal needed. Requires a Mac with Apple silicon (M1 or later) and macOS 14 or newer.

### Installation

1. Download **`SweepMyMac.zip`** from the [releases page](https://github.com/danday-git/SweepMyMac/releases/latest).
2. Double-click the zip file, then drag **SweepMyMac** into your **Applications** folder.
3. Open the app. The first time, macOS blocks it because it is not verified by Apple:
   - **macOS 15 or later:** open **System Settings → Privacy & Security**, then click **Open Anyway**.
   - **macOS 14:** right-click the app and choose **Open**.

### Usage

| Step | What you do |
| :---: | --- |
| **1** | Click **Start Scan**. Scanning only reads; it changes nothing. |
| **2** | Click **Clean Now**. Only safe items are selected automatically. |
| **3** | Check the list, click **Move to Trash**, then confirm. |
| **4** | Empty the **Trash** so the disk space is actually freed. |

> [!TIP]
> Picked something by mistake? Until you empty the Trash, open it, right-click the file and choose **Put Back**.

## Screenshots

### Before Scanning

| Dark Mode | Light Mode |
| :---: | :---: |
| <img src="docs/screenshots/Dark-en.png" alt="Before scanning, dark mode" width="400"> | <img src="docs/screenshots/Light-en.png" alt="Before scanning, light mode" width="400"> |

### After Scanning

| Dark Mode | Light Mode |
| :---: | :---: |
| <img src="docs/screenshots/Result-Dark-en.png" alt="After scanning, dark mode" width="400"> | <img src="docs/screenshots/Result-Light-en.png" alt="After scanning, light mode" width="400"> |

<sub>Screenshots use sample data.</sub>

## What Gets Scanned

| Category | Contents | Handling |
| --- | --- | --- |
| **App Leftovers** | Data from removed apps | Caches and logs automatically; data and settings selected manually |
| **App Caches** | `~/Library/Caches` | Only recognized caches can be cleaned |
| **Developer Data** | Xcode DerivedData, npm, Gradle, Maven, CocoaPods, Homebrew, Yarn, pnpm, Android Studio | Some automatically, some selected manually |
| **Large Files** | Files and folders of 1 GB or more | View only |

Xcode Archives, Docker data and Colima data are shown but **protected**.

## Safety

- **Trash only.** Uses the native macOS Trash API; files can be restored until you empty the Trash.
- **Always asks first.** No automatic cleanup and no background processes.
- **Re-validated.** Every item is checked again right before it is moved; symlinks and protected locations are rejected.
- **No admin rights.** Works only inside your home folder and never asks for `sudo`.

See [SECURITY.md](SECURITY.md) for details.

## FAQ

<details>
<summary><b>Why does macOS warn me when I first open the app?</b></summary>
<br>
The app is ad-hoc signed and not notarized by Apple. Follow step 3 under Installation.
</details>

<details>
<summary><b>Why did my free space not increase after cleaning?</b></summary>
<br>
The files are still in the Trash. Space is freed once you empty it.
</details>

<details>
<summary><b>Why are some caches labelled "Unrecognized"?</b></summary>
<br>
SweepMyMac does not know which app owns them, so it leaves them alone. You can inspect them with the Finder button.
</details>

<details>
<summary><b>Were some folders skipped during the scan?</b></summary>
<br>
macOS restricts access to some folders. For fuller results, enable <b>System Settings → Privacy & Security → Full Disk Access</b> for SweepMyMac.
</details>

<details>
<summary><b>Does it run on Intel Macs?</b></summary>
<br>
The release file is for Apple silicon only. On an Intel Mac, build from source.
</details>

## Build from Source

Apple Command Line Tools (`xcode-select --install`) are enough; Xcode is not required.

```bash
git clone https://github.com/danday-git/SweepMyMac.git
cd SweepMyMac
./run.sh              # build and run
./build_release.sh    # create SweepMyMac.app and SweepMyMac.zip
```

Running the tests requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
xcodebuild -scheme SweepMyMac -destination 'platform=macOS' test CODE_SIGNING_ALLOWED=NO
```

### Project structure

```
SweepMyMac/         App source (Models, Scanner, Safety, Cleanup, ViewModels, Views)
SweepMyMacTests/    Unit tests
docs/screenshots/   README images
```

## Contributing

Bug reports and ideas are welcome in [Issues](https://github.com/danday-git/SweepMyMac/issues). Pull requests too; changes that affect file removal must come with tests.

## License

[MIT](LICENSE) © 2026 danday-git
