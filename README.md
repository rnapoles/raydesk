# RayDesk

A desktop receiver for the `ray()` PHP library, written with Free Pascal, LCL,
fpjson and `TFPHTTPServer` running in a `TThread`.

## Build

Requirements: FPC 3.2.2+, Lazarus 3.0+ (with the bundled `TurboPowerIPro` package)
and the SQLite 3 runtime library.

Linux (`sudo apt install fpc lazarus libsqlite3-0 make`):

    make            # bin/RayDesk and bin/raydesk-cli
    make cli        # only the command line server
    make test       # CLI smoke tests (needs curl)
    sudo make install

Windows, with MinGW's make:

    mingw32-make -f Makefile.win
    mingw32-make -f Makefile.win LAZBUILD=D:/lazarus/lazbuild.exe SQLITE_DLL=C:/tools/sqlite3.dll

`sqlite3.dll` must sit next to the executables (or be on `PATH`) and match their
bitness. Download it from sqlite.org.

## Desktop app arguments

    RayDesk --port 8000 --db ./debug.sqlite
    RayDesk --no-db
    make run ARGS="--port 8000"

`-p/--port`, `--allow-remote`, `--db`, `--no-db`, `--retention-days`, `--config`,
`--help` and `--version` work as in `raydesk-cli`, and override the ini file. Output,
pause and filter options belong to the CLI only and are rejected. On Windows, help
and errors appear in a dialog.

## Single instance

Starting RayDesk again restores the running window and exits. The scope is one
instance per user.

    RayDesk                                 # restores the running copy
    RayDesk --message "deploy finished"     # shows the text in it
    RayDesk --multiple --port 8000 --no-db  # a second, independent copy

To always allow copies, use **Options > Allow multiple instances**, or set
`allow_multiple=1` under `[app]` in `raydesk.ini`. Each copy needs its own port;
use `--db` or `--no-db` so copies do not share the history file.

In code (`Instance.SingletonApplication`):

    App := TSingletonApplication.Create(GetAppConfigDir(False), AllowMultiple);
    if App.IsRunning then
    begin
      ExitCode := Ord(not App.ShowRunning);  // or App.SendMessage('text')
      Exit;
    end;

## Command line server

    raydesk-cli                                   # listen on 23517 and print entries
    raydesk-cli --port 8000 --pause ask --db ./debug.sqlite
    raydesk-cli --json --no-db                    # one JSON object per line, nothing stored
    raydesk-cli list --search invoice --color red --limit 20
    raydesk-cli show --id 12
    raydesk-cli delete --older-than 7             # preview
    raydesk-cli delete --older-than 7 --yes       # delete
    raydesk-cli --help                            # every option

Arguments override the ini file. Without a window, `ray()->pause()` continues
automatically unless `--pause stop` or `--pause ask` is given. Point the CLI and the
desktop app at different ports if both must run at once.

## History

Every entry is stored in SQLite (`history.sqlite` in the configuration folder,
shared by both programs). The **History** button browses it with text, type,
project, color and age filters, and deletes selected or matching entries.

- Clearing a screen or `ray()->clearAll()` empties the view, not the history.
- `ray()->remove()` deletes the entry from the history too.
- Archived entries return to the Archive tab after a restart.
- A retention period deletes old unarchived entries at start and hourly.
- The file holds whatever your code sent, including any secrets, unencrypted.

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

## Images

    ray()->image('https://picsum.photos/200/300');
    ray()->image('/home/user/kitten.jpg');
    ray()->image('data:image/png;base64,iVBORw0KGgo...');
    ray()->image('iVBORw0KGgo...');

The same loading applies to `<img>` tags in `ray()->html()` and mail previews.
Relative addresses start at the folder of the PHP file that sent them. Web and
`mailto:` links open in the system browser; other links are ignored.

- Formats: PNG, JPEG, GIF (first frame) and BMP, up to 10 MB each. WebP and SVG
  show a placeholder, as does any image that cannot be loaded.
- Local paths are read by RayDesk, so they must exist on the machine it runs on
  (not inside a container or a remote server).
- Web images are downloaded in the background and cached until you quit; a failed
  download is not retried in the same session. Previewing mail therefore also
  requests its tracking pixels. Network share paths are never opened.
- HTTPS needs OpenSSL. Linux normally has it. On Windows, put the OpenSSL 1.1
  DLLs (`libssl-1_1-x64.dll`, `libcrypto-1_1-x64.dll` for 64-bit) next to the
  executable.
- `placekitten.com` is reported to be offline; `picsum.photos` works as a
  substitute in examples.

## Configuration

Optional `raydesk.ini` in the application configuration folder
(`~/.config/RayDesk/` on Linux):

    [server]
    port=23517
    allow_remote=0

    [history]
    ; an empty value disables storage
    database=/path/to/history.sqlite
    ; 0 keeps everything
    retention_days=0

Only loopback clients are accepted. Set `allow_remote=1` for Docker or virtual
machines; the server has no authentication, so use it only on a trusted network.

## Layout

One class or interface per unit under `src/`:

- `domain`: entries, store, filter, lock contract
- `formatting`: one formatter per payload family (`IEntryFormatter`)
- `processing`: request decoding and payload handlers (`IPayloadHandler`)
- `server`: HTTP thread, router and routes (`IRoute`)
- `persistence`: SQLite wrapper and entry repository
- `instance`: single instance lock and messaging
- `app`: settings, paths and composition (`App.ServerCore` is shared)
- `images`: one `IImageSource` per address kind (data, file, web)
- `ui`: main form, history window, tabs, list, color bar, tray
- `cli`: options, commands and console output

To support a new payload type, add a formatter and register it in
`App.ServerCore.pas` before the generic one.

## Test

    RAY_AUTOLOAD=/path/to/vendor/autoload.php php tests/send_demo.php --pause
    RAY_AUTOLOAD=/path/to/vendor/autoload.php php tests/send_images.php [url-or-path ...]

## Verification and limits

- Built and tested on Ubuntu 24.04 (GTK2) with FPC 3.2.2 and Lazarus 3.0.
- Version 1.2.0 cross-compiled to Windows x64 from Linux, but those executables
  were not run, and `Makefile.win` was only dry-run with GNU make.
- The single-instance code was tested on Linux only; its Windows branch
  (named pipe, foreground handover) was not compiled.
- macOS has not been built.
- Laravel payloads were tested with simulated data, not with a Laravel application.
- The live view keeps the latest 2000 entries; the History window shows 500 at a time.
- Image support was tested on Linux with local HTTP and HTTPS servers, not with
  public sites. It has not been compiled for Windows or macOS.
- On Linux desktops without a tray (some GNOME setups), enable a tray extension
  before closing the window, otherwise it may hide with no visible icon.
- GTK may print Pango UTF-8 warnings when the viewer shows some non-Latin text.
