# Cooking Calendar

Cooking Calendar is a Flutter preview app for planning meals, collecting recipes,
and tracking what has been cooked. Recipes, photos, and meal plans are stored
locally on the device; they do not sync between devices.

## Download and run

### Windows

Download the [portable Windows ZIP](dist/cooking_calendar_windows_portable.zip),
extract the **entire** ZIP to a folder, then double-click `cooking_calendar.exe`.
Keep the executable, `flutter_windows.dll`, and `data` folder together.

This is a debug preview build and is not optimized.

### Android

Download [Cooking_Calendar.apk](dist/cooking_calendar_android/Cooking_Calendar.apk)
to an Android phone and open it from Downloads or the Files app. If Android
prompts you, allow that app to install unknown apps, return to the APK, and tap
**Install**. Then launch Cooking Calendar from the home screen or app list.

This preview APK is signed with a development key and is not a Play Store
release. Uninstalling it removes its locally saved data.

## Distribution files

- [Windows installation notes](dist/cooking_calendar_windows_portable/README.txt)
- [Android installation notes](dist/cooking_calendar_android/INSTALL.txt)

## Development

Run the app with `flutter run`. Check the project with `flutter analyze` and
`flutter test`.
