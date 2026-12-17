# Cooking Calendar

Cooking Calendar is a Flutter preview app for planning meals, collecting recipes,
and tracking what has been cooked. Recipes, photos, and meal plans are stored
locally on the device; they do not sync between devices.

## Download and run

### Windows

Download the [portable Windows ZIP](dist/cooking_calendar_windows_portable.zip),
install the [Microsoft Visual C++ 2015-2022 Redistributable (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe)
if it is not already installed, then extract the **entire** ZIP to a folder
and double-click `cooking_calendar.exe`. Keep the executable,
`flutter_windows.dll`, and `data` folder together. Do not download individual
DLL files from third-party sites.

This is a debug preview build and is not optimized.

### Android

Download [Cooking_Calendar.apk](dist/cooking_calendar_android/Cooking_Calendar.apk)
to an Android phone and open it from Downloads or the Files app. If Android
prompts you, allow that app to install unknown apps, return to the APK, and tap
**Install**. Then launch Cooking Calendar from the home screen or app list.

This preview APK is signed with a development key and is not a Play Store
release. Uninstalling it removes its locally saved data.

### macOS

Download [Cooking_Calendar_macOS.dmg](dist/Cooking_Calendar_macOS.dmg), open
the disk image, and drag Cooking Calendar to Applications. This preview is not
signed or notarized. The first time you open it, Control-click the app, choose
**Open**, then confirm the prompt. Recipes and meal plans are stored locally.

## Distribution files

- [Windows installation notes](dist/cooking_calendar_windows_portable/README.txt)
- [Android installation notes](dist/cooking_calendar_android/INSTALL.txt)
- [macOS installation notes](dist/cooking_calendar_macos/INSTALL.txt)

## Development

Run the app with `flutter run`. Check the project with `flutter analyze` and
`flutter test`.
