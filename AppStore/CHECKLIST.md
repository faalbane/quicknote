# Putting QuickNote in the Mac App Store

Everything here is ready except what only the account holder can do. Allow about ten minutes, plus Apple's review.

## Before you start

- [ ] The Apple Developer membership of NextUp Technologies LLC (team KG995F45CM) is active.
- [ ] In App Store Connect, under Business, the Free Apps agreement is accepted.
- [ ] Xcode > Settings > Accounts shows that team.
- [ ] The newest run of **App Store version** on this repository's Actions page is green. It builds this project,
      checks that it is sandboxed, and starts it.

## Submit

1. App Store Connect > Apps > + > New App. Platform macOS, name **NextUp QuickNote**, language English (U.S.),
   bundle ID `co.nextuptechnologies.quicknote` (register it when asked), SKU `quicknote-mac`.
2. Open `AppStore/QuickNote.xcodeproj`, choose the QuickNote scheme, then Product > Archive. Only archive: pressing Run
   would move the note on this Mac into the sandbox.
3. In the Organizer: Distribute App > App Store Connect > Upload.
4. Paste the texts from `LISTING.md` and add the pictures from `screenshots`.
5. App Privacy: **Data Not Collected**. Privacy policy: https://nextuptechnologies.co/mac-privacy#quicknote
6. Age rating: answer None everywhere. Price: Free. Encryption is already answered in Info.plist.
7. Paste the review notes from `LISTING.md`, choose the build, and press Submit for Review.
8. Once it is in the store, add to the README: "Quit the downloaded QuickNote before you open the App Store version for
   the first time."

## What this version does differently

The project compiles the same source with `APPSTORE`. That
- runs the app in the App Sandbox with no extra rights at all;
- hides "Check for updates" and the tip jar, because the store handles both (guidelines 2.4.5 and 3.1.1);
- moves the note of the downloaded version into the sandbox at the first start (`container-migration.plist`). If that
  version is still running, it asks to quit it first, because it would go on writing in the old place;
- leaves the path of the note out of Settings, because it is inside the sandbox now. "Show in Finder" opens it.

## Already checked

- No private API, no network connections, no downloaded code.
- The icon has every size up to 1024 pixels.
- It asks for no permissions.
- "Open at login" uses `SMAppService` and is off until someone turns it on (guideline 2.4.5).

## Watch for in review

- The store has other apps with similar names. If Apple objects to **NextUp QuickNote**, change only the store name.
- "More apps by NextUp Technologies" opens a web page that sells licenses for other apps. This app has nothing to
  unlock, so guideline 3.1.1 should not apply. If a reviewer disagrees, hide the link with
  `#if !APPSTORE` in its three places: the menu and About (`Menus.swift`) and Settings (`NextUpViews.swift`).
