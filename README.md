<p align="center"><img src="docs/banner.png" alt="Plain: a clear, text-only app launcher widget for iPhone" width="880"></p>

**Plain** is a Home Screen widget that shows your apps as a plain list of names, drawn straight on your wallpaper. It has no card, no blur and no tint, so you can change your wallpaper whenever you like and the widget never needs redoing.

If you've used text-launcher widgets like *Dumb Phone*, Plain does the same job. The difference is that it's truly see-through, opens apps without bouncing through itself first, and never shows a loading skeleton.

[Plain on my website](https://sennenac.com/#plain)

<p align="center"><img src="docs/hero.png" alt="Plain in the large and medium sizes" width="760"></p>

## Features

- **Truly clear.** In the Default and Dark icon styles the widget has no background at all. Nothing else in WidgetKit lets you do that (see [how](#1-a-truly-clear-background)).
- **Opens apps directly.** Tapping a name opens that app. Plain itself doesn't flash up first.
- **No loading skeleton.** The widget always shows its last state, so the names are there to tap even while iOS reloads it.
- **Names that fill the space.** Text is sized to the widget's real height and to your longest app name, in every size.
- **Live clock and date** that iOS keeps ticking by itself, with no reloads.
- **Optional extras:** current weather (from [Open-Meteo](https://open-meteo.com), no API key) and your next calendar event.
- **Lists and looks.** Keep several lists and pick one per widget. Choose the text size, weight, font (plain, narrow, rounded, serif, mono), alignment and lowercase.
- Medium, large and extra-large sizes.

<p align="center"><img src="docs/wallpapers.png" alt="The same widget on four different wallpapers" width="880"><br>
<sub>One widget, any wallpaper.</sub></p>

## Install

You need iOS 27 on the phone, plus Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) on a Mac.

### With Xcode (any Apple ID)

```bash
git clone https://github.com/sennnen/plain && cd plain
cp Config/Local.example.xcconfig Config/Local.xcconfig   # set your team ID and a bundle ID
xcodegen generate && open Plain.xcodeproj
```

Run the **Plain** scheme on your phone. With a free Apple ID, the install expires after 7 days. A paid account lasts a year.

### Unsigned IPA (Sideloadly, AltStore, …)

Grab `Plain.ipa` from [Releases](../../releases), or build it yourself with `scripts/build-ipa.sh`. Your sideloading tool signs it when it installs.

### Set it up

1. Open Plain, make a list and add your apps: Apple's own apps, anything from an App Store search, or any bundle ID typed by hand.
2. Add the **Plain** widget to your Home Screen.
3. Hold the widget, tap **Edit Widget**, and choose the same apps in **App 1**, **App 2** and so on, in list order. This is what lets taps open apps directly. Any slot left empty still works, it just opens through Plain.

## How it works

Most of this isn't possible with public WidgetKit alone. Here's what Plain does and why.

### 1. A truly clear background

Since iOS 26, every widget sits on a background the system draws for it: opaque, or glass in the Clear and Tinted icon styles. The `containerBackground` API only changes what's drawn *inside* that.

Behind the scenes, each widget sends the system a `CHSWidgetDescriptor`, and that object has a private `preferredBackgroundStyle`: `0` is opaque, `1` is clear and `2` is blur. iOS's own widgets use `1`. Plain's widget extension swizzles `-[CHSWidgetDescriptor encodeWithCoder:]` and sets the value to `1` just before the descriptor is encoded ([`Widgets/Transparent.m`](Widgets/Transparent.m)). From then on, the system draws no background behind Plain.

Limits, found by reading how ChronoUIServices picks the background mode:

- In the **Default** and **Dark** icon styles, the widget is fully clear.
- In the **Clear** and **Tinted** icon styles, iOS always draws its glass panel and never asks the widget. No widget can opt out of it.

<p align="center"><img src="docs/styles.png" alt="Default style (clear) next to the Tinted style (glass)" width="640"><br>
<sub>Left: Default or Dark icon style. Right: Clear or Tinted.</sub></p>

> Don't reach for `containerBackgroundRemovable(false)` instead. It turns off the widget's accented rendering and still doesn't remove the glass.

### 2. Opening apps without opening Plain first

A widget's `Link` can only open a URL, and widgets can't launch other apps themselves. So most launcher widgets open their own app, which then opens yours. You see a flash of the launcher every time.

iOS 27 adds `RunSystemShortcutIntent`, which takes a `SystemShortcut` (an app picked by the user). Inside a widget `Button(intent:)`, the system runs it and goes straight to that app. WidgetKit can't fill a `SystemShortcut` in for you; it has to come from the widget's configuration. That's why there are **App 1 … App 11** pickers in Edit Widget, matched to the list by position.

A slot that hasn't been picked falls back to a `Link` to `plainlauncher://open/<bundle ID>`. Plain then opens the app with the private `LSApplicationWorkspace openApplicationWithBundleID:` and, if that's refused, with the app's URL scheme.

### 3. No skeleton, ever

iOS shows a redacted placeholder whenever it doesn't yet have a timeline. Plain avoids that like this:

- Every time it draws, it saves the result per widget size in the shared app group. `placeholder(in:)` returns that saved state instead of a blank one.
- Its views are `.unredacted()`.
- It keeps the timeline to one entry. The clock uses system-updated date text instead of one entry per minute, and the timeline only refreshes when weather or calendar is switched on.
- The app asks for a redraw only when something actually changed, plus once after each update.

### 4. Text that fills the widget

Each timeline entry carries `context.displaySize`, minus the widget's content margins. From that, the view works out one row height and one font size: the largest size that fits the height and still fits the longest name across the width.

A debugging note for anyone building widgets: **never put `.fixedSize()` on live date text** (`Text(date, style:)` or `Text(.currentDate, format:)`). The widget's layout can't measure it, so it hits an assertion in `GeometryReaderLayout` and the extension crashes on every draw. iOS then quietly keeps showing the last snapshot that worked, so it looks as if your update did nothing. The crash only shows up in the device's crash logs (`PlainWidgets-*.ips`).

### 5. Weather and calendar

- **Weather:** Open-Meteo, cached for 20 minutes, kept for up to 3 hours when offline. All that's sent is your city search, then that city's coordinates rounded to 2 decimal places. Your real location is never used.
- **Calendar:** read with EventKit on the phone, and never sent anywhere.

## Privacy

There are no accounts, analytics or tracking. Plain only goes online for two things: the optional weather lookup described above, and when you search for an app to add, which sends your search to Apple's public iTunes Search API.

## Caveats

Plain uses private APIs: the background style, `LSApplicationWorkspace` and a selector swizzle. It isn't App Store material, and an iOS update could break any of these. If the clear background stops working, the widget still works with the normal system background.

## Project layout

```
App/        the Plain app: lists, looks, extras, the open-app fallback
Widgets/    the widget extension and the clear-background hook (Transparent.m)
Shared/     model, weather and calendar, and the launcher view both use
Config/     build settings; your own go in the git-ignored Local.xcconfig
scripts/    build-ipa.sh, which makes an unsigned IPA
```

## License

[MIT](LICENSE). Not affiliated with Apple or with Dumb Phone.
