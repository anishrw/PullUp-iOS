# PullUp

Find a nearby basketball court and check how many hoops are free before you head out. PullUp for iOS shows the latest player report, including a photo when available. Conditions can change between reports.

## Try it

1. **Find a court.** Browse nearby courts on Home, search by name, or explore pins on the map. If a court is missing, tap the map in Add Court to place a pin and save its details.
2. **Check availability.** Open Court Details for a map preview, the latest status, and a recent photo. Report photos disappear from this view after three hours unless replaced.
3. **Share an update.** Choose Report Status, enter the number of available hoops, and optionally take or select a photo. Preview it before submitting.
4. **Follow a court.** Save it to My Courts and enable notifications. A Firestore listener triggers a local alert when a saved court opens. Swipe left in My Courts to remove a saved court or one of your reports.

Settings lets you change your display name, appearance, and default court order, or sign out.

## Run in Xcode

The team used Xcode 26.5, Swift 5, and Firebase 12.16.0 through Swift Package Manager.

1. Open `PullUp.xcodeproj` and let Xcode resolve the packages.
2. Choose a unique bundle identifier and your own signing team in Xcode. Register the app in your Firebase project, enable email/password authentication, Cloud Firestore and Storage, and add the downloaded `GoogleService-Info.plist` to the PullUp target inside `PullUp/`. Set access rules before using any real data.
3. Select the iPhone 17 simulator and press **⌘R**. Create a test account and allow location access to see distances.
4. Try a library photo in the simulator. Use a physical iPhone to test the camera.

## Team and contributions

Group 5 built PullUp together. This source snapshot excludes private Git history and the shared Firebase configuration. The percentages below are the team's estimates for each feature.

- **[Anish Roy](https://github.com/anishrw)** built the reporting and camera flows and led Court Details.
- **Advay Majunath** led Firestore integration, Add Court, My Courts, and animations, and built Settings.
- **[Jay Bhalala](https://github.com/Jay-Bhalala)** led court discovery and location features and built the MapKit integration.
- **[Ryan Virkar](https://github.com/rvirkar)** led interface design and built authentication and local alerts.

### Feature breakdown

| Feature | Work | Team share |
| --- | --- | --- |
| Welcome and accounts | Welcome screen, sign-up, login, and password reset | Ryan 100% |
| Home, Search, and Map | Personalized greeting, discovery, and fixes for logout, sorting, saved links, and duplicate loads | Jay 90%, Advay 10% |
| Court Details | Map snapshot, status, latest photo, and expiry handling | Anish 80%, Advay 20% |
| Report Status | Court status, hoop count, and optional photo upload | Anish 100% |
| Camera | Capture, library selection, and preview | Anish 100% |
| Add Court | Court details, pin placement, saving, and confirmation | Advay 90%, Jay 10% |
| My Courts | Saved courts, submitted reports, swipe actions, and navigation to reporting | Advay 70%, Anish 25%, Jay 5% |
| Settings | Profile, appearance, sorting, and sign-out | Advay 100% |
| Local notifications | Saved court availability alerts | Ryan 100% |

### Shared implementation

| Area | Work | Team share |
| --- | --- | --- |
| Interface | Ryan handled styling, navigation, app icon, and shared layouts. Jay handled constraints for Home, Search, and Map, Advay for Add Court, Settings, and My Courts, and Anish for Camera, Court Details, and Report Status. | Ryan 85%, Jay 5%, Advay 5%, Anish 5% |
| Firestore and Storage | Shared courts, user preferences, saved courts, reports, photo links, photo expiry, and cleanup of courts without reports for three months | Advay 50%, Ryan 20%, Anish 20%, Jay 10% |
| Core Location | Jay handled distances on Home and Search and map centering on Map and Add Court. Anish handled Court Details. | Jay 80%, Anish 20% |
| MapKit | Court pins, live location, zoom controls, and pin placement | Jay 100% |
| Animations | Advay built Settings transitions, list entrances, save feedback, and the Home greeting fade. Ryan animated the welcome logo. | Advay 90%, Ryan 10% |
