# 🚀 Universtree — Beginner-Friendly Project Setup & APK Export Guide

Welcome to **Universtree**! This guide is written in plain, simple English so that anyone—even if you have zero technical experience—can set up the project on their laptop, run it in Android Studio, and generate an installer `.apk` file.

---

## 📋 Table of Contents
1. [Prerequisites (What you need to download)](#1-prerequisites)
2. [Step 1: Clone / Download Code from GitHub](#step-1-clone--download-code-from-github)
3. [Step 2: Open the Project in Android Studio](#step-2-open-the-project-in-android-studio)
4. [Step 3: Install Flutter Dependencies](#step-3-install-flutter-dependencies)
5. [Step 4: Create & Run Android Virtual Device (Emulator)](#step-4-create--run-android-virtual-device-emulator)
6. [Step 5: Exporting the APK File](#step-5-exporting-the-apk-file)
7. [❓ Common Troubleshooting & FAQ](#-common-troubleshooting--faq)

---

## 1. Prerequisites
Before starting, ensure you have the following installed on your laptop:

1. **Git** ([Download Git](https://git-scm.com/downloads)) — Used to fetch code from GitHub.
2. **Flutter SDK** (Version 3.27 or 3.29) ([Download Flutter](https://docs.flutter.dev/get-started/install)) — The app framework.
3. **Android Studio** ([Download Android Studio](https://developer.android.com/studio)) — The code editor and Android device manager.

---

## Step 1: Clone / Download Code from GitHub

### Option A: Using Git (Recommended)
1. Open your terminal (Command Prompt / PowerShell on Windows or Terminal on Mac).
2. Choose a folder where you want to save the project (for example, `Documents` or `Desktop`):
   ```bash
   cd Documents
   ```
3. Run the following command to download the codebase:
   ```bash
   git clone https://github.com/TirumalaRaoBoddana/UniversTree.git
   ```
4. Enter the downloaded folder:
   ```bash
   cd UniversTree
   ```

### Option B: Direct Download (Zip file)
1. Open your browser and go to: `https://github.com/TirumalaRaoBoddana/UniversTree`
2. Click the green **Code** button at the top right.
3. Click **Download ZIP**.
4. Right-click the downloaded ZIP file and click **Extract All** to a folder on your computer.

---

## Step 2: Open the Project in Android Studio

1. Launch **Android Studio**.
2. On the welcome screen, click **Open** (or go to `File` ➔ `Open...` in the top menu bar).
3. Browse to the `UniversTree` folder you downloaded in Step 1 and click **OK**.
4. Wait a minute for Android Studio to load the project files.

### Install Flutter & Dart Plugins in Android Studio:
*(If you haven't installed them already)*
1. In Android Studio, go to `Settings` (or `Preferences` on Mac) ➔ `Plugins`.
2. Search for **Flutter** in the Marketplace and click **Install**. (It will automatically ask to install the **Dart** plugin as well—click **Yes**).
3. Restart Android Studio when prompted.

---

## Step 3: Install Flutter Dependencies

1. At the bottom of Android Studio, click on the **Terminal** tab.
2. Run the following command to download all required packages/modules automatically:
   ```bash
   flutter pub get
   ```
3. Wait until you see `exit code 0` or `process finished successfully`.

---

## Step 4: Create & Run Android Virtual Device (Emulator)

### 4.1 Create a Device in Device Manager:
1. In Android Studio, click on **Device Manager** on the right sidebar (or go to `Tools` ➔ `Device Manager` in the top menu).
2. Click the **`+` (Create Virtual Device)** button.
3. Select **Phone** on the left, pick **Pixel 7** or **Pixel 8**, and click **Next**.
4. Under System Image, download a modern Android version (like **API 34 / UpsideDownCake** or **API 33**). Click **Next**.
5. Click **Finish**.

### 4.2 Launch the Virtual Phone & Run the App:
1. In the Device Manager list, click the green **Play (▶)** button next to your virtual device.
2. Your virtual Android phone will boot up on screen!
3. Look at the top toolbar in Android Studio:
   - Make sure your device (e.g., `Pixel 7 API 34`) is selected in the device dropdown menu.
   - Ensure `main.dart` is selected next to it.
4. Click the green **Play (▶) Run** button (or press `Shift + F10`).
5. Android Studio will compile and open the **Universtree** app on your virtual phone screen! 🎉

---

## Step 5: Exporting the APK File

An `.apk` file is the installation file that allows you to install the app on any physical Android phone.

### How to Generate the APK File:

1. In Android Studio, open the **Terminal** tab at the bottom.
2. Run this command:
   ```bash
   flutter build apk --release
   ```
3. Wait 2 to 4 minutes while Flutter packages and builds the release app.
4. When finished, you will see a message like:
   `✓ Built build/app/outputs/flutter-apk/app-release.apk`

### Where to Find the Output File:
To get your generated `.apk` file:
1. Open File Explorer / Finder on your computer.
2. Navigate into the `UniversTree` folder ➔ `build` ➔ `app` ➔ `outputs` ➔ `flutter-apk`.
3. Locate the file named **`app-release.apk`**.
4. You can now copy this `app-release.apk` file to Google Drive, WhatsApp, or email, send it to any Android phone, and install it!

---

## ❓ Common Troubleshooting & FAQ

### Q1: `flutter: command not found` error in terminal?
- **Fix:** You need to add the Flutter SDK `bin` folder to your computer's Environment Variables PATH. Follow the official guide: `https://docs.flutter.dev/get-started/install/windows#update-your-path`

### Q2: Device Manager shows "No devices"?
- **Fix:** Click `Tools` ➔ `Device Manager` ➔ `Create Virtual Device` and make sure you click the green **Play (▶)** button on the created device so the phone opens before running `flutter run`.

### Q3: How to run on a physical Android phone?
- Enable **Developer Options** and **USB Debugging** on your real Android phone.
- Connect your phone to your laptop using a USB cable.
- Select your real phone in the device dropdown menu in Android Studio and click **Run (▶)**!

---

### 🎉 Congratulations!
You are now ready to run, test, and export **Universtree** on any laptop! If you have questions, refer back to the steps above.
