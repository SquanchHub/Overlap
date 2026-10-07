# App Icon Assets

Replace `icon.png` with your team's app icon. The project README displays this file.

## Requirements for `icon.png`

- **Size:** exactly 512 × 512 px
- **Format:** 32-bit PNG (with an alpha channel)
- **Shape:** a full square. Do not add rounded corners or a drop shadow.

## Why These Requirements

These are the specifications Google Play uses for an app's store-listing icon, the high-resolution version of the icon that represents the app outside the device. Meeting them means:

- **Your app is ready to publish.** If your team ever releases the app on Google Play, you already have the required icon.
- **The icon looks sharp everywhere you use it,** including the README, your final presentation, and your demo slides. A 512 × 512 image scales down cleanly; a small image enlarged looks blurry.
- **The icon is consistent with how Android displays it.** Google Play applies rounded corners and shadows automatically, just as launchers mask adaptive icons into their own shapes, so the artwork itself stays square.

This file is separate from the launcher icons the app uses on a device, which are generated in `code/` from your adaptive icon layers (see [design.md](../../../design.md#app-icon)).

## Source Files

Keep your icon's source files in this folder as well, for example the foreground, background, and monochrome layers (`.svg` or your design file).
