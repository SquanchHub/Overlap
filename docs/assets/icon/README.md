# App Icon Assets

The app and documentation use the same blue-and-green calendar and people artwork.

| File | Purpose |
|------|---------|
| `Team_Calendar_Icon.png` | Original artwork, 1254 × 1254 pixels |
| `XCodeIcon.png` | Existing 1024 × 1024 transparent export used by the app |
| `icon.png` | 512 × 512 documentation preview |

The installed app icon is `code/Overlap/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png`: the 1024-pixel export composited on white without an alpha channel. The project selects `AppIcon` in both Debug and Release. Xcode generates device sizes and iOS applies the icon mask.

The sign-in screen uses `AppLogo.imageset/AppLogo.png`, an unchanged copy of `XCodeIcon.png`, preserving transparency for the in-app logo.

When the artwork changes, update these exports and both app asset sets together. Keep the artwork square and let iOS apply its own corner treatment. See [design.md §2.4](../../../design.md#24-app-icon).
