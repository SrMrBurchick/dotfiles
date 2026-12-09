# Keyboard and Japanese input indicator

The bar displays `日本語` when IBus reports the selected engine `mozc-on`.
For `mozc-off`, all other engines, and while IBus is unavailable or
initializing, it displays the latest Hyprland XKB layout name. XKB updates
continue while the Japanese label is visible. The indicator follows engine
selection and does not track Mozc's internal composition mode.

## XKB initialization and device selection

`Services/HyprlandSocket.qml` listens for Hyprland `activelayout` events and runs
`hyprctl -j devices` once at startup. Events received during the query take
precedence over the snapshot for the same device. After selecting a keyboard,
the service only applies events from that device.

The service excludes Hyprland's `hl-virtual-keyboard-` devices, including the
IBus virtual keyboard. It ignores Hyprland's `main` flag. It uses
`Config.preferredKeyboardName` when that device has a valid layout. The current
preference is the primary Compx receiver interface with letter keys and keyboard
LEDs. If the preference is absent, it uses the first eligible `-keyboard`
device in lexical order, or the first remaining eligible name in lexical order.
If neither the snapshot nor buffered events yield a layout, the label starts
at `English (US)` and the first valid nonvirtual event establishes the device.
Device selection stays fixed until Quickshell reloads, so reload after changing
keyboards if the indicator is still following the old device.

## IBus lifecycle

`Services/IBus.qml` runs one `Scripts/ibus_watch.py` process shared by all
monitors. The helper requires Python 3, PyGObject and IBus introspection
bindings. Missing bindings clear the engine and exit cleanly.

The helper uses libibus to discover the private bus, wait for it if necessary,
and reconnect after disconnection. It subscribes to `GlobalEngineChanged` and
queries the selected engine once per connection. A revision protects against
stale query replies. Disconnects send a blank line, which Quickshell 0.2.1's
`SplitParser` delivers as an empty string. Process exit also clears the
override. An unexpectedly terminated helper stays stopped until Quickshell
reloads. Neither state source uses periodic polling.

## Manual verification

- Switch between English and Ukrainian with Super+Space and reload Quickshell
  in each layout. All bars should show the active layout of the selected keyboard.
- Use Super+J to select `mozc-on`. Check that all bars render `日本語` and that
  the label survives a Quickshell reload.
- While Japanese is displayed, switch XKB layouts with Super+Space. The Japanese
  label should stay visible. Use Super+Shift+J to reveal the latest XKB layout.
- During an intentional IBus restart, check that the bar falls back to XKB
  during the disconnect and resumes reflecting the selected engine on reconnect.
