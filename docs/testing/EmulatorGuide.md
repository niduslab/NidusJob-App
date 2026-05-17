# Android Emulator Guide (Lightweight)

This project uses a standalone Android Emulator setup (no Android Studio required).

## 1. Start the Emulator
Run the batch script located in the project root:
```powershell
..\..\run_emulator.bat
```
*Wait for the virtual phone to show the home screen.*

## 2. Run the App
Navigate to the app folder and run:
```powershell
cd nidusjobapp
flutter run
```

## Troubleshooting
- **Not found?** Run `flutter devices` to ensure the emulator is connected.
- **Slow?** Ensure "Virtual Machine Platform" is enabled in Windows Features.
