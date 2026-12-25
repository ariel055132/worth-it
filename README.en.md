# Worth It

[![CI](https://github.com/ariel055132/worth-it/actions/workflows/ci.yml/badge.svg)](https://github.com/ariel055132/worth-it/actions/workflows/ci.yml)

[繁體中文](README.md) | **English**

A macOS app that keeps track of the things you own and works out what each one costs you per day, so you can see which ones are really worth it.

> **Note:** The app's interface is currently available in Traditional Chinese only.

<p align="center">
  <img src="docs/images/Overview.png" alt="Item list: each item's daily cost and days in use, grouped by category" width="720">
</p>
<p align="center">
  <img src="docs/images/AddItem.png" alt="Add item: name, category, purchase price, date and status" width="360">
</p>

## Features

- **Daily cost**: net cost ÷ days in use. The purchase date counts as day 1, and items still in use update every day.
- **Retiring and selling**: a retired item is only counted up to its retirement date. When you sell an item, enter its resale price and it is deducted from the cost. If an item is retired first and sold later, the idle period in between is not counted.
- **Custom categories**: a set of default categories (electronics, clothing & accessories, furniture & appliances, and more) is created the first time you open the app. After that you can add, rename and delete them freely.
- **Sorting**: sort by daily cost, purchase date, price or name.
- **Archive**: retired and sold items are kept in a separate list instead of being mixed in with the items you still use.
- **Data export**: choose **File → 匯出資料…** (Export Data, ⇧⌘E) to save all your categories and items as a single JSON file, which you can keep as a backup.

## System requirements

- macOS 15 (Sequoia) or later
- Apple silicon or Intel Mac

## Installation

1. Download the latest `WorthIt-<version>.dmg` from [Releases](https://github.com/ariel055132/worth-it/releases/latest) (a `.zip` is also available).
2. Double-click the dmg to open it, then drag the **WorthIt** icon onto the **Applications** shortcut next to it in the window that appears.
   Drag the app inside the window, not the dmg file itself: putting the dmg file into the Applications folder does not install the app.
3. The first time you open it, macOS will warn that it cannot open WorthIt (see below for why). Allow it using either of the methods below.

### If macOS blocks the app on first launch

**Option 1: Terminal (the most direct way)**

Open the Terminal app, paste this line and press Return:

```bash
xattr -dr com.apple.quarantine /Applications/WorthIt.app
```

This only removes the "downloaded from the internet" flag from Worth It and does not change any other system security settings. After running it you can open the app by double-clicking it.

**Option 2: System Settings**

1. Double-click WorthIt in Applications. When the warning appears, click **Done** (not "Move to Trash").
2. **Right away**, open **System Settings → Privacy & Security** and scroll to the bottom.
3. You will see "WorthIt was blocked". Click **Open Anyway**, then enter your password or use Touch ID.
4. One more confirmation dialog appears. Click **Open Anyway** and the app will launch.

The "Open Anyway" button only appears for a while after the app has been blocked. If you can't find it, go back to step 1, double-click WorthIt again and go straight to System Settings. If it still isn't there, use Option 1 instead.

You only need to do this once. After that, the app opens normally.

> **Why is it blocked?** Worth It is not currently signed with an Apple Developer ID or notarized by Apple, and macOS blocks apps like this that are downloaded from the internet by default. To check that the files have not been tampered with, compare them against the `SHA256SUMS.txt` attached to the release:
>
> ```bash
> shasum -a 256 -c SHA256SUMS.txt
> ```

### Where your data is stored

All data stays on your Mac (SwiftData) and is never uploaded. It is stored in:

```
~/Library/Containers/dev.worthit.WorthIt/
```

To remove the app completely, delete both the app and this folder.

## Building from source

Requires Xcode 27.2 or later (the same version used by CI).

```bash
git clone https://github.com/ariel055132/worth-it.git
cd worth-it
open WorthIt.xcodeproj
```

In Xcode, select the **WorthIt** scheme, press ⌘R to run and ⌘U to run the tests.

GitHub Actions runs the tests automatically on every push to `main` and on every pull request.

## Packaging and releasing

### Automatic release (recommended)

1. Update the version number (`MARKETING_VERSION`) in Xcode, commit and push to `main`.
2. Create a tag and push it:

   ```bash
   git tag v<version> && git push origin v<version>
   ```

GitHub Actions runs the tests first and, if they pass, builds the app and creates a release with the dmg, zip and checksums attached. If the tag does not match the app's version number, the release fails immediately instead of producing files with the wrong version.

### Packaging locally

```bash
scripts/release.sh
```

The script builds a Release version (a universal binary for both Apple silicon and Intel, with an ad-hoc signature) and writes the output to `build/release/`:

| File | Description |
|---|---|
| `WorthIt-<version>.zip` | The app, compressed |
| `WorthIt-<version>.dmg` | A disk image you can drag into Applications to install |
| `SHA256SUMS.txt` | Checksums for the two files above |

## License

Released under the [MIT License](LICENSE).
