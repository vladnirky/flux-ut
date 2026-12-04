# flux

An audiobook player for **Ubuntu Touch 24.04**, built around one thing that the
system media player can't do: **changing the playback speed**.

You add your own audiobook files, one file or one ZIP per book.

## Features

- **Variable speed** from 0.5× to 3× in 0.05 steps, with presets. The pitch is
  preserved, so voices sound natural at any speed. Each book remembers its own
  speed.
- **Chapters** from M4B/MP4 files and from multi-file books. The scrubber covers
  the current chapter, and the time left is shown for the whole book.
- **Resume** where you stopped. Progress is saved every few seconds and when
  the app goes to the background.
- **Sleep timer** for 5 minutes to 1 hour, or until the end of the chapter.
- **Skip** 30 seconds back or forward, and jump to the previous or next chapter.
- **Library** sorted by last listened, with search by title or author
  (ignores case and accents). Hold a book to start over or remove it.
- **Covers** read from the files or from an image in the book or ZIP.
- **Light and dark mode** following the system setting.

## Adding books

1. Get the book onto the phone: copy it from a computer over USB (for example
   into `Downloads`), or download it on the phone.
2. In flux, tap **+** and choose the **File Manager**.
3. Pick the book:
   - **One file per book** (M4B, MP3, …): pick the file. Several M4B files can
     be picked at once, each becomes a book.
   - **Many files per book** (one MP3 per chapter): put them into a **ZIP**
     first, then pick the ZIP. A folder inside the ZIP, sub folders such as
     `CD1`/`CD2` and a `cover.jpg` are fine:

     ```
     Pride and Prejudice.zip
     └── Pride and Prejudice/
         ├── 01 – Chapter 1.mp3
         ├── 02 – Chapter 2.mp3
         └── cover.jpg
     ```

     Picking several MP3 files at once also works, they become one book, but
     the File Manager makes you tap every file.

flux keeps its own copy of every book in `~/.local/share/flux.wthskll/books/`,
so the original can be deleted afterwards. Removing a book in flux (hold it in
the library) deletes that copy. Uninstalling flux does not delete the books
(see *Data* under *How it works*).

- **Formats:** MP3, M4B, M4A, AAC, OGG, Opus, FLAC, WAV, MKA and MP4 audio,
  and ZIP archives of them (without password).
- **Order:** files are played in natural order (`2` before `10`).
- **Title:** taken from the album tag (or the title tag of a single file).
  Without tags, the name of the folder in the ZIP, the ZIP or the file is used.
- **DRM:** books with copy protection can't be played.

## Playing in the background

To save battery, Ubuntu Touch pauses apps in the background or when the screen
is off, which can stop playback.

Other players aren't affected because they hand playback to the system's media
service (*media-hub*), which keeps playing while the app itself is paused. But
media-hub can't change the playback speed: it ignores every speed setting. So
flux plays audio itself, inside the app (see *How it works*), and when the
system pauses flux, the audio stops too. flux asks the system to stay awake
while playing, but the system may not allow this for apps, and an app can't
exempt itself from being paused. Only the user can do that.

To allow the app to keep running:

1. Install **UT Tweak Tool** from the OpenStore.
2. Open it, tap the menu at the top left and choose **Apps + Scopes**.
3. Tap **flux** and turn on **Prevent app suspension**.

The app shows this guide the first time you open the player. You can open it
again with *How to play books in background* in the player.

## Building

Requirements: [clickable](https://clickable-ut.dev) 8.8 or newer, Docker.

```sh
# Build the click for the phone
clickable build --arch arm64

# Install and start it on a phone connected over USB
# (Developer Mode on, phone unlocked)
clickable install --arch arm64
clickable launch --arch arm64
clickable logs --arch arm64
```


## How it works

Ubuntu Touch normally plays media through *media-hub*, which ignores playback
speed changes. So the app runs its own **GStreamer** pipeline in-process
(`playbin` + `scaletempo` for pitch-preserving speed + `pulsesink`), wrapped in
a small C++ QML plugin.

```
plugins/Audiobook/   C++ plugin
  gstplayer          GStreamer playback engine
  discoverer         reads duration, tags, chapters and covers (worker thread)
  library            the books in the app's folder, metadata cache, progress
  importer           turns files from Content Hub into books (unpacks ZIPs)
  player             one timeline over all files of a book, chapters, sleep timer
  bookfilter         search and "last listened" sorting
  systemtheme        follows the system light/dark setting
qml/                 UI (Lomiri Components), Theme.qml holds all colors and sizes
```

**Confinement:** the app uses only the `audio` and `content_exchange` policy
groups, so it needs no manual review in the OpenStore. It can't read the
user's files: books are handed over through Content Hub (the File Manager
copies them into the app's Content Hub store, `~/.local/share/flux.wthskll/Contents`),
and flux moves or unpacks them into its own `books/` folder.

**Data:**
- Progress and settings are stored in
  `~/.config/flux.wthskll/flux.conf`.
- Books, the metadata cache and extracted covers are stored in
  `~/.local/share/flux.wthskll/`.
- Uninstalling the app does **not** delete this data (Ubuntu Touch's click
  doesn't remove app data). Your books and progress are still there if you
  reinstall. To free the space, remove the books in the app before
  uninstalling, or delete the folders afterwards in a terminal:

  ```
  rm -r ~/.local/share/flux.wthskll ~/.config/flux.wthskll ~/.cache/flux.wthskll
  ```

## License

Copyright (C) 2026 wthskll

This program is free software: you can redistribute it and/or modify it under
the terms of the GNU General Public License version 3, as published by the
Free Software Foundation.

This program is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranties of MERCHANTABILITY, SATISFACTORY
QUALITY, or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License
for more details.

You should have received a copy of the GNU General Public License along with
this program. If not, see <https://www.gnu.org/licenses/>.
