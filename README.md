# cfc iOS App

**English** · [简体中文](README.zh-CN.md)

Point your iPhone camera at an animated cimbar barcode on another screen to receive a file offline. cfc reconstructs the file on your phone without a network connection, Bluetooth, or device pairing.

This project is an iOS port of CameraFileCopy for Android ([sz3/cfc v0.6.8](https://github.com/sz3/cfc/tree/v0.6.8)). The iOS app currently supports receiving files only.

<p align="center">
  <img src="docs/screenshots/receive-en.png" width="280" alt="cfc scanning a Mode B barcode with transfer progress, speed, and estimated finish time shown in English">
</p>

## Receive a file

1. Open [cimbar.org](https://cimbar.org/) on a computer or another device. Choose a file and leave the animated barcode running.
2. Open cfc on your iPhone and allow camera access. Hold the phone upright and fit all four corner markers inside the viewfinder. The app automatically detects `4C`, `Bu`, `Bm`, or `B` mode.
3. Keep the camera steady until the iOS save dialog appears. Stop the animation to avoid receiving the file again, then choose where to save it.

Tap **Pause** to keep your progress and the live preview. Tap **Resume** to continue. To discard the transfer, pause it, then hold **×**, slide all the way to the right, and release.

### File size limits

The compressed data, including the filename and other metadata, must be smaller than 32 MiB. The restored file can be up to 64 MiB. The progress bar tracks compressed bytes.

## Build and test

The app requires an iPhone running iOS 17 or later. It uses Swift 6, SwiftUI, and AVFoundation. The repository includes the codec source files.

```sh
open cfc.xcodeproj
```

Select the `cfc` scheme in Xcode and press `⌘U` to run the unit tests. To test the camera, choose your team and set a unique bundle identifier under **Signing & Capabilities**. Select a connected iPhone and press `⌘R`.

## Upstream projects

- [sz3/cfc](https://github.com/sz3/cfc) is the original CameraFileCopy app for Android.
- [sz3/libcimbar](https://github.com/sz3/libcimbar) implements the cimbar barcode format and file transfer protocol. The iOS port uses a subset of the sources bundled with cfc v0.6.8.

## License

This project is licensed under the [MIT License](LICENSE) unless otherwise noted. The libcimbar source files and their modifications remain under MPL 2.0. Other third-party components retain their respective licenses. See the [third-party notices](cfc/ThirdPartyNotices.txt).
