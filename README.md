# RayDesk

A desktop receiver for the `ray()` PHP library, written with Free Pascal, LCL,
fpjson and `TFPHTTPServer` running in a `TThread`.

## Build

Requirements: FPC 3.2.2+ and Lazarus 3.0+ (with the bundled `TurboPowerIPro` package).

    lazbuild RayDesk.lpi
    ./bin/RayDesk

Debian/Ubuntu: `sudo apt install fpc lazarus`. On Windows and macOS, install Lazarus
and open `RayDesk.lpi`.

## Use

The PHP library connects to `localhost:23517` by default, so `ray('hello')` works
without configuration.

| Feature | How |
|---|---|
| Tabs | One per screen (`ray()->newScreen('Jobs')`), plus Archive |
| Filtering | Search box (Ctrl+F, Esc clears) and color dots (click the active dot to clear) |
| Labels, colors, size | `->label()`, `->color()`, `->small()`, `->large()` |
| Archive | Keeps an entry when screens are cleared |
| Pause | `ray()->pause()`, then Continue or Stop script |
| Tray | Minimizing or closing hides the window; Quit is in the tray menu |

Rendered types: strings, arrays, objects, tables, JSON, HTML, traces, callers,
exceptions, measures, dates, and the Laravel payloads for queries, mails, events
and models. Unknown types are shown as key/value tables.

## Configuration

Optional `raydesk.ini` in the application configuration folder
(`~/.config/RayDesk/` on Linux):

    [server]
    port=23517
    allow_remote=0

Only loopback clients are accepted. Set `allow_remote=1` for Docker or virtual
machines; the server has no authentication, so use it only on a trusted network.

## Layout

One class or interface per unit under `src/`:

- `domain`: entries, store, filter, lock contract
- `formatting`: one formatter per payload family (`IEntryFormatter`)
- `processing`: request decoding and payload handlers (`IPayloadHandler`)
- `server`: HTTP thread, router and routes (`IRoute`)
- `ui`: main form, tabs, list, color bar, tray

To support a new payload type, add a formatter and register it in
`App.Composition.pas` before the generic one.

## Test

    RAY_AUTOLOAD=/path/to/vendor/autoload.php php tests/send_demo.php --pause

## Verification and limits

- Compiled and run on Ubuntu 24.04 (GTK2) with FPC 3.2.2 and Lazarus 3.0. Windows
  and macOS builds have not been tested.
- Laravel payloads were tested with simulated data, not with a Laravel application.
- History is kept in memory (2000 entries) and is lost on quit.
- Remote images inside HTML or mail previews are not downloaded.
- On Linux desktops without a tray (some GNOME setups), enable a tray extension
  before closing the window, otherwise it may hide with no visible icon.
- GTK may print Pango UTF-8 warnings when the viewer shows some non-Latin text.
