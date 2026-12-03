# RaceCar Controller

A web page and iPhone app that drive Anki Overdrive cars. Built to get these cars racing again after the official app stopped being supported.

> This is an unofficial app, not affiliated with Anki or Digital Dream Labs. Anki and Overdrive are trademarks of their respective owners.

![App screenshot](docs/screenshot.png)

## Play in your browser (no install)

**https://gogobarry.github.io/racecar-controller/play/**

Works in Chrome or Edge on Windows, Mac, Android and Chromebook. On iPhone, use the Bluefy browser or install the app below.

## Features
- Connect several cars over Bluetooth
- Speed control, 4-lane switching, stop
- Change the car's light color
- Lap count, last lap and best lap times
- 3-2-1 countdown race start and Stop All
- Battery voltage

## iPhone app install (Mac required)

This app isn't on the App Store, so you install it on your iPhone with Xcode on a Mac.

1. Install **Xcode** from the Mac App Store (free).
2. Download this repository: click the green **Code → Download ZIP** button and unzip it.
3. Double-click `OverdriveApp.xcodeproj` to open it in Xcode.
4. In **Xcode → Settings → Accounts**, click **+** and sign in with your Apple ID.
5. Select the **OverdriveApp** project → **Signing & Capabilities** tab.
   - Set **Team** to your **(Personal Team)**.
   - Change **Bundle Identifier** to something unique, e.g. `com.yourname.racecar`.
6. Plug your iPhone into the Mac and tap **Trust** on the iPhone.
7. Pick your iPhone in the device menu at the top of Xcode and press **▶**.
8. The first time only, on the iPhone:
   - **Settings → Privacy & Security → Developer Mode** → on (restart, then tap **Turn On**)
   - **Settings → General → VPN & Device Management →** your Apple ID → **Trust**

With a free Apple ID, **the app stops opening after 7 days.** Plug the iPhone in again and press ▶ to reinstall.

## How to use
1. Wake the car by setting it on the charger for a moment, then place it on the track.
2. Tap **Find Cars** in the app and pick your car.
3. Drive with the speed slider and lane buttons.

A charge takes 8–10 minutes and lasts about 20 minutes.

## For developers
- SwiftUI + CoreBluetooth, iOS 16+
- The Xcode project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen): `xcodegen generate`
- The Bluetooth protocol follows the Drive SDK that Anki published: `Sources/Protocol.swift`
