# American Tough Fitness — iOS app

This is the complete iOS version of the gym app, built to feel like
a real iPhone app rather than a website in a frame. Everything is
built and set:

- A native iPhone tab bar along the bottom — Home, Memberships,
  Calendar, Shop, Fitness, Account — styled black with the gym's
  cyan accent. All tabs share one web view of the live gym site
  (american-tough-fitness.onrender.com), so the member signs in once
  and stays signed in across tabs, and every website update reaches
  iPhone members with no new build — exactly like the Android app.
  Tapping a tab asks the site to switch sections, and the tab
  highlight follows when members navigate inside a section (the
  Fitness tab covers the tracker, timer, nutrition, measurements
  and programs pages).
- Native link handling: the gym's phone number opens the dialer,
  email opens Mail, texts open Messages, and links to other websites
  (the privacy policy, social pages) open in Safari instead of
  trapping members inside the app.
- Your load-screen video plays once on a true cold start, with your
  sound, and never when someone just taps back into the open app.
- Camera is granted for the site only, so the nutrition barcode
  scanner works.
- Swipe back goes back through the app's pages; a load failure shows
  a Retry screen instead of a blank page.
- App name, gem-bull icon (all sizes), privacy manifest, and bundle
  ID `com.brent.americantough` (same as Android) are set.

## The one thing only you + a Mac can do

Apple only lets iOS apps be built and signed on a Mac with Xcode
(free from the Mac App Store), using your Apple ID. There is no way
around that step — it's Apple's rule, not a limitation of this
project. Once it's open in Xcode it takes about five minutes.

### Try it on your own iPhone (free)

1. On a Mac, unzip this folder and open
   `AmericanToughFitness.xcodeproj` in Xcode.
2. Click the blue project icon (top left) → select the
   AmericanToughFitness target → **Signing & Capabilities** tab →
   tick **Automatically manage signing** → set **Team** to your
   Apple ID (add it under Xcode → Settings → Accounts if it's not
   listed).
3. Plug in your iPhone (or pick it from the device menu), press **▶
   Run**. The app installs on the phone.
4. First launch: iPhone Settings → General → VPN & Device
   Management → trust your developer profile.

Note: installs signed with a free personal Apple ID stop working
after 7 days. That's fine for a look — for members, use the
Developer Program below.

### Put it in members' hands — TestFlight / App Store ($99/year)

1. Join the Apple Developer Program (developer.apple.com, $99/year)
   with the gym's Apple ID.
2. In Xcode, sign with that team (same Signing tab as above).
3. **Product → Archive**, then **Distribute App → App Store
   Connect → Upload**.
4. In App Store Connect (appstoreconnect.apple.com) the build
   appears under your app. Add testers under **TestFlight** and send
   them the public link — that's Apple's version of Play closed
   testing — or submit it for App Store review when you're ready.

### No Mac?

A cloud Mac (e.g. MacinCloud) or a build service (e.g. Codemagic)
can open and build this same project — the steps above are identical
once you're looking at Xcode.

## From your Android phone (no Mac at all)

Xcode itself only runs on a Mac — but Codemagic rents you one in the
cloud and its whole dashboard works in your phone's browser. This
folder already contains the build recipe (`codemagic.yaml`), so once
the accounts exist it's mostly tapping **Start build**:

1. **Apple Developer Program** — join at developer.apple.com
   ($99/year) with the gym's Apple ID. (Needed for TestFlight/App
   Store; there's no way around Apple for this part.)
2. **Put this project on GitHub** — create a new empty repository
   (github.com → New) and tell Muse its name; Muse pushes these
   files into it. (Muse can't create the repo itself.) Two files
   can't travel through Muse's GitHub connection because they're
   binary — upload these two by hand on the repo's upload pages,
   exactly where the links in Muse's message point:
   `AmericanToughFitness/intro.mp4` and
   `AmericanToughFitness/Assets.xcassets/AppIcon.appiconset/icon-1024.png`.
   Every other icon size is generated from that master during the
   Codemagic build, so nothing else is missing. (Done 2026-12-29 for
   the repo `american-tough-fitness-ios`: code pushed, the two
   uploads are Brent's step.)
3. **Codemagic** — sign up at codemagic.io with that GitHub account,
   add the repository, and under Teams → Integrations connect **App
   Store Connect**: in App Store Connect
   (appstoreconnect.apple.com → Users and Access → Integrations)
   create an API key with the Admin role, download the `.p8` file
   once, and paste its Key ID, Issuer ID and the file into
   Codemagic. **Name the integration exactly `Codemagic`** — the
   build recipe in this folder looks for that name.
4. In App Store Connect, create the app listing once (My Apps → +,
   bundle ID `com.brent.americantough`) so TestFlight has somewhere
   to receive builds.
5. Back in Codemagic, pick the **iOS — Build & send to TestFlight**
   workflow and tap **Start new build**. Codemagic's Mac builds and
   signs the app and sends it to TestFlight; your testers get it
   through Apple's TestFlight app, the same idea as Play closed
   testing.

## Files

- `AmericanToughFitness.xcodeproj` — the Xcode project.
- `AmericanToughFitness/ViewController.swift` — the app itself.
- `AmericanToughFitness/intro.mp4` — your load-screen video.
- `AmericanToughFitness/Assets.xcassets` — the app icon set.
