<div align="center">

<a href="https://github.com/leywino/wakepoint">
  <img src=".github/readme_images/logo.png" alt="WakePoint icon" height="200px" width="200px" />
</a>

# WakePoint

**Never miss your stop again. Even when you're fast asleep.**

</div>

<p align="center">
  <a href="https://flutter.dev">
    <img src="https://img.shields.io/badge/Flutter-Framework-blue?logo=flutter" alt="Flutter" />
  </a>
  <img src="https://img.shields.io/badge/Platform-Android-lightgrey" alt="Platform" />
  <img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="MIT License" />
  <img src="https://img.shields.io/badge/version-0.7.1-blue" alt="Version" />
</p>

<p align="center">
  <br>
  <img width="22%" src=".github/readme_images/Screenshot_Dark1.png" alt="Home screen dark theme">
  <img width="22%" src=".github/readme_images/Screenshot_Dark2.png" alt="Add location dark theme">
  <img width="22%" src=".github/readme_images/Screenshot_Dark3.png" alt="Settings dark theme">
  <img width="22%" src=".github/readme_images/Screenshot_Dark4.png" alt="Alarm screen dark theme">
  <br/>
  <img width="22%" src=".github/readme_images/Screenshot_Light1.png" alt="Home screen light theme">
  <img width="22%" src=".github/readme_images/Screenshot_Light2.png" alt="Add location light theme">
  <img width="22%" src=".github/readme_images/Screenshot_Light3.png" alt="Settings light theme">
  <img width="22%" src=".github/readme_images/Screenshot_Light4.png" alt="Alarm screen light theme">
</p>

---

##  About WakePoint

WakePoint is a location-based alarm app designed especially for people who travel and tend to fall asleep during their journey. The idea was born out of a personal experience — I used to travel home by bus every couple of weeks. These were usually overnight journeys, and I’d often sleep during the ride. One night, I slept through my stop and ended up far from my hometown. That moment sparked the idea for WakePoint.

##  Features

*  **Offline Location Tracking**: Once a location is added, the app works completely offline — no internet required!
*  **Google Maps Integration**: Search and set your destination using Google Maps.
*  **Coordinate Support**: Directly add latitude and longitude as a location point.
*  **Wakepoint Alarm**: Get notified when you're approaching your selected stop.
*  **Background Location Tracking**: The app continues to track in the background while you sleep.
*  **Trip History**: Completed and cancelled trips are stored with optional, opt-in route breadcrumbs and distance. Breadcrumbs are captured only while WakePoint is open.
*  **Backup & Restore**: Export JSON backups (and GPX for recorded routes) and import them with duplicate-safe merge or replace.
*  **Widget & Deep Links**: Android home-screen widget plus `wakepoint://start?locationId=…` and `wakepoint://stop` links.
*  **Material Design UI**: Built with clean and modern Material Design components for a smooth and intuitive user experience.
*  **Still in Development**: Expect improvements, and your bug reports or feature suggestions are highly appreciated.

##  Use Cases

* Long-distance bus/train travelers
* Power naps during commutes
* Anyone afraid of missing a destination while asleep

##  Platform support

Android is the verified platform. It supports Play Services geofencing, the
full-screen wake-up alarm, a home-screen widget, deep links, snooze,
trip history and JSON/GPX backup export.

The iOS project now contains native implementations for Core Location region
monitoring, local arrival notifications, deep links and pending-event recovery.
The iOS sound picker and home-screen widget are intentionally unavailable, and
there is no Live Activity target. **The iOS target has not been built or tested
on this machine (no macOS/Xcode).** See
[ios/PLATFORM_NOTES.md](ios/PLATFORM_NOTES.md) for the exact status, platform
constraints and remaining work.

##  Contributing

Bug reports, ideas, and feature suggestions are welcome! Open an issue or submit a pull request.

---

>  **Note**: WakePoint is still under active development. You may encounter bugs or incomplete features. Please report them via the Issues tab.

##  License

[MIT License](LICENSE)