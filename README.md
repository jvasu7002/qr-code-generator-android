# QR Code Generator

A Flutter Android app for generating QR codes from text or URLs, previewing them, saving PNG images to the gallery, and sharing them with Android's native share sheet.

## Run

Install the stable Flutter SDK and Android toolchain, then run:

```sh
flutter pub get
flutter run
```

The app uses `qr_flutter` for QR generation, `gal` for gallery access, and `share_plus` for sharing. Android 9 and earlier use the legacy external-storage permission; newer Android versions use scoped gallery access.
