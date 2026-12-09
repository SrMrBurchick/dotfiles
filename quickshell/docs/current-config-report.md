# Current Quickshell configuration report

Date: 2026-10-06

## Scope and overall purpose

This is a custom QML desktop shell for Hyprland on Wayland. It provides a top bar, a clock-triggered dashboard, workspace switching, a keyboard layout indicator, media playback controls, session controls, and a notification server. Its visual design uses dark surfaces, muted purple/lavender accents, pink highlights, rounded corners, and animated hover feedback.

This report describes the source currently in this directory. Features marked as connected are instantiated or referenced by the entry-point component tree; that does not establish that they work in a running session. No live shell was launched, no notification daemon ownership was changed, and no power/session commands were executed.

## Features and implementation

| Feature | Current implementation | Status / limits |
| --- | --- | --- |
| Multi-monitor shell | `MainRender.qml` uses `Variants` over `Quickshell.screens`, creating a rendering scope and panel for each screen. | Connected; startup concerns are listed below. |
| Top bar | `TopBar.qml` places workspaces at the left, a centered clock, and keyboard layout at the right. The configured bar height is 40 px. | Connected. No network, audio, battery, or system tray widget is instantiated. |
| Workspace switching | `Workspaces.qml` repeats `Hyprland.workspaces`; `WorkspaceButton.qml` calls `workspace.activate()` on click. Focus and hover alter icon, color, and scale. | Connected. Workspaces are refreshed every second. There is no screen-specific filtering or fixed numbered workspace list. |
| Date and time | `Clock.qml` binds text to `SystemClock`, formatting the date as `dddd dd MMM` and time as `hh:mm:ss`. | Connected. Clicking toggles the dashboard. |
| Keyboard layout | `HyprlandSocket.qml` listens to `Hyprland.rawEvent`; `activelayout` event payloads update `currentKbLayout`. `KbLayout.qml` displays that property. | Connected. Initial text is hardcoded to `English (US)` until an event arrives; no initial layout query is implemented. |
| Dashboard | `DashBoard.qml` assembles user info, calendar, system controls, and music player in a `RowLayout`. `AppletWindow.qml` supplies a centered, modal popup directly below the bar. | Connected through the clock. |
| User information | `UserInfo.qml` displays a bundled circular avatar and runs `Scripts/system_fetch.py` when becoming visible. The script returns JSON containing username, uptime, and `XDG_CURRENT_DESKTOP`. | Connected. The `Arch Linux` label is hardcoded. Script location assumes installation at `~/.config/quickshell`. |
| Calendar | `Calendar.qml` uses `DayOfWeekRow` and `MonthGrid` for the current month and year, highlighting today and animating day hover. | Connected. Locale is `en_US`; no month navigation, appointments, or date-click action. |
| Media player | `MusicPlayer.qml` displays title, artist, artwork inside a vinyl image, and previous/play-pause/next buttons. Vinyl rotates every eight seconds while playing; long titles scroll back and forth. | Connected. No seek bar, volume widget, or player selection UI. |
| Media command interface | `Players.qml` exposes an `IpcHandler` with target `mpris`: `getActive`, `list`, `play`, `pause`, `playPause`, `previous`, `next`, and `stop`. | Implemented through the media service. Most commands check the player's capability flags. Shortcut definitions are commented out. |
| Power and session actions | `SystemControll.qml` starts processes for `systemctl poweroff`, `systemctl hibernate`, `systemctl reboot`, and `hyprctl dispatch exit`. | Connected. Each button requires a second click within three seconds to confirm. Command failures are not presented in the UI. |
| Notifications | `NotificationService.qml` runs a Quickshell `NotificationServer`, retains incoming notifications, and adds wrappers to a list. `MainRender.qml` repeats that list with summary text, a close button, and a five-second dismissal timer. | Connected, but presentation and input-region issues exist. The current UI does not show body text, images, or action buttons. |
| PipeWire audio service | `Audio.qml` tracks the default sink/source and exposes output mute/volume state plus `setVolume()`, which unmutes before changing volume. | Available in source; no current UI references it. |
| Japanese input detection | `IBus.qml` launches `ibus_watch.py`, parses engine names from stdout, and exposes `japaneseActive` for exact engine name `mozc-on`. | The label override in `KbLayout.qml` is commented out, so this feature is not connected to the displayed indicator. |
| Network widget | `Network.qml` contains a clock and dashboard toggle rather than network status code. | Imported by `TopBar.qml` but never instantiated; no network monitoring is implemented. |

## Architecture

```mermaid
flowchart TD
    Shell[shell.qml: ShellRoot] --> Main[MainRender: one Scope per screen]
    Main --> Exclusion[Exclusion: compositor reserved edges]
    Main --> Panel[BaseWindow: transparent PanelWindow]
    Panel --> Bar[BarRender → TopBar]
    Bar --> Workspaces[Hyprland workspaces]
    Bar --> Clock[Clock]
    Bar --> Keyboard[Keyboard layout]
    Clock --> Applet[AppletWindow → Dashboard]
    Applet --> User[UserInfo → Python JSON helper]
    Applet --> Calendar[Calendar]
    Applet --> Power[System controls → Process]
    Applet --> Music[MusicPlayer → Players → MPRIS]
    Keyboard --> Events[Hyprland raw events]
    Panel --> Notices[Notification summary delegates]
    Notices --> Service[NotificationService → NotificationServer]
    Applet --> Manager[RenderManager → popup input regions]
```

### Entry point and windows

`shell.qml` creates a `ShellRoot` containing `MainRender`. Components use local directory imports, often with the `root:` URL prefix.

`Widgets/BaseWindow.qml` wraps `PanelWindow` with a transparent background and a Wayland layer-shell namespace of `burchick-${name}`. `MainRender` stretches its `drawers` window across the entire screen and sets its exclusion mode to ignore compositor space reservation.

Space reservation is handled separately by `Exclusion.qml`: it creates transparent windows reserving 40 px at the top and 10 px at the left, right, and bottom. These reservations affect the usable area for application windows, not just the bar's visual size.

### Popup interaction and input masks

The full-screen panel defines a `Region` mask intended to allow desktop click-through outside shell content. `AppletWindow` registers itself with the `RenderManager` singleton on open and unregisters on close. Each screen scope maintains matching popup regions and subtracts their rectangles from the mask construction.

The dashboard is a Qt Quick Controls `Popup` parented to `Overlay.overlay`, with focus and modality enabled. Its position is centered horizontally and begins at the bar height. Popup geometry and region bookkeeping are therefore important to both rendering and mouse interaction.

### Data sources and updates

The config mostly uses QML bindings and service signals. Hyprland supplies workspace objects and keyboard events; MPRIS supplies media metadata/playback; the notification server supplies notification objects; Qt supplies the clock and calendar models.

There are two explicit external helpers:

- `system_fetch.py` runs `whoami` and `uptime -p`, reads `XDG_CURRENT_DESKTOP`, and prints a JSON snapshot. It is invoked through `sh -c` when the user-info item becomes visible. JSON parsing has no error handling.
- `ibus_watch.py` uses Python GI bindings for IBus and GLib. It listens for engine changes, reads the initial engine asynchronously, clears state on disconnect, and uses a revision counter to avoid stale initial replies overwriting newer events. Missing bindings result in an empty output line and a clean exit. This integration is optional and its UI override is currently disabled.

The workspace component additionally polls with `Hyprland.refreshWorkspaces()` every second. Uptime is a snapshot, rather than a continuously updating counter.

### Media selection

`Services/Players.qml` obtains players from `Mpris.players.values`. Selection priority is `manualActive`, then a player whose identity is exactly `Spotify`, then the first available player, then `null`. There is no on-screen control for setting `manualActive`.

The music UI directly invokes previous, toggle-playing, and next. Unlike most IPC methods, those buttons do not check the relevant MPRIS capability flags before calling the methods.

### Notification lifecycle

Incoming notifications are marked `tracked`, wrapped in `RawNotification` objects, and appended to `NotificationService.list`. Wrappers expose summary, body, application identity/icon, image, urgency, and actions. Retainable lifecycle signals remove dropped notifications and destroy wrappers.

The currently connected renderer uses only the summary. It exists on every screen and reads the same shared list, so notifications are rendered on every screen rather than only the focused monitor. Each delegate dismisses its underlying notification after five seconds, independent of urgency or any application-requested lifetime. Notifications are not preserved across reloads (`keepOnReload: false`).

`activeScreen` is updated on focused-monitor changes, but the current renderer does not use it. The separate `Components/Notification/NotificationPopup.qml` supports an icon and top-left positioning, yet its service-side component is never instantiated.

## Styling and reusable components

`Configs/Config.qml` centralizes semantic colors, dimensions, font names/sizes, opacity, and animation timing. Fonts are IBM Plex Sans, JetBrains Mono NF, and Material Symbols Rounded; many displayed icons are Nerd Font glyphs. Base text defaults to bold JetBrains Mono NF at 18 px.

`Components/Base/Module.qml` supplies reusable card backgrounds, padding, borders, hover signals, and animated scale/color changes. Callers can change border visibility, opacity, radius, and colors. Most shared animations use 200 ms, with some workspace/media effects using 150 ms.

`ScrollingText.qml` clips overflowing text and uses a repeating pause/scroll/pause/return animation. `Components/Base/System/ControlButton.qml` handles confirmation state, a three-second timeout, tooltip text, and hover feedback for system actions.

`MediaStyle.qml` and `CalendarStyle.qml` are separate style singletons, but the current media and calendar widgets use the main `Config` instead. `Pallete`, the draw.io file, and the KiloCode handoff directory are reference/design artifacts rather than instantiated shell components.

## Dependencies and environment assumptions

- Quickshell with Qt Quick/Controls/Layouts, Wayland layer-shell, Hyprland integration, notifications, MPRIS, and PipeWire modules as applicable.
- A Hyprland Wayland session for workspace activation, layout events, focused-monitor tracking, and logout.
- Python 3, `sh`, `whoami`, and `uptime` for the user-info helper.
- `systemctl` and system support for the configured power actions; `hyprctl` for logout.
- MPRIS-capable applications for media controls.
- The configured fonts and bundled image resources for intended appearance.
- Optional PyGObject and IBus introspection bindings for the unconnected Japanese input feature.

The source does not provide a dependency manifest, explicit supported Quickshell version, automated tests, or a startup/install script. Existing input-indicator documentation mentions Quickshell 0.2.1; this is historical documentation rather than a verified version requirement.

## Current issues and incomplete wiring

These findings come from source inspection and should be checked in a running session before assigning exact runtime symptoms.

1. **Undefined visibility state.** `MainRender.qml` passes `visibilities: visibilities` to `BarRender`, but no corresponding property/object is declared in the supplied source. Both `BarRender` and `TopBar` require a `PersistentProperties visibilities` property, although neither otherwise uses it. This is an unresolved binding in the startup path.
2. **Duplicate config header.** `Configs/Config.qml` repeats `pragma Singleton` and its initial imports. This is redundant and may cause a parser/tooling diagnostic depending on the QML environment.
3. **Popup removal uses the wrong object.** `RenderManager.removeRegion(region)` calls `root.popups.indexOf(popups)` instead of looking up `region`. The usual result is index `-1`, removing the last entry rather than the requested popup. The screen-scope removal also has no guard against an absent region.
4. **Notification delegates do not stack.** The notification `Repeater` is inside a plain `Item`, with no `Column`, layout, or delegate `y` offset. All delegates therefore begin at the same coordinates and can overlap. The container's height expression does not arrange children.
5. **Notification mouse input is not explicitly registered.** Notification rectangles are not added to the popup-region model. Their placement falls inside the intended desktop click-through area, so the close button may not receive input depending on the resulting mask.
6. **The Japanese indicator docs describe disabled behavior.** `docs/input-indicator.md` says `mozc-on` displays `日本語`, but the expression implementing that override is commented out in `KbLayout.qml`.
7. **The notification docs describe a different path.** `docs/notifications.md` describes creating popups on the focused monitor. The current service does not create those popups; the active renderer is inside `MainRender` on every screen.
8. **User info assumes a fixed installation path.** Running this checkout from another location can prevent its helper from being found. The distro label also remains `Arch Linux` regardless of the actual system.
9. **Artwork can remain stale.** The music widget retains its previous artwork when a new artwork URL is empty, and does not explicitly refresh when the selected player changes. It only refreshes at construction and on a track-art URL change signal.
10. **Unused and unfinished components remain.** `Components/Notifications/Notification.qml` references an unresolved `Notifs.Notif` type. The separate notification popup is unused, network code is a clock duplicate, audio has no UI consumer, and media shortcuts are commented out.
11. **Some geometry needs runtime verification.** The workspace container supplies no implicit width despite owning a row of buttons. Dashboard popup size overrides are commented out. These should be checked for correct layout and hit regions on the actual display setup.

## Verification boundary

The entry point, component connections, service implementations, Python helpers, resources, and existing documentation were inspected. The machine has `quickshell` and `qmllint` available, but this report does not claim a successful launch or lint result. No config behavior was changed while preparing the report.

The most useful next validation would be a supervised shell startup, followed by workspace/layout events, dashboard sizing and nested-button interaction, multiple simultaneous notifications, and media-player changes. That would establish which source-level concerns have observable effects in this session.
