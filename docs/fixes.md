# Fixes

What went wrong, why, and how it was solved, newest first. For whoever touches the same thing later.

## Live broadcasts

2026-12-30 · `Music.qml`, `MusicPage.qml`

- **What.** The music tab showed a length of thousands of years.
- **Why.** A broadcast has no end, so the browser gives the largest number there is (9223372036854775807 microseconds). What Brave gave with a real one of each:

  | | Length | Current time | When it stops |
  |---|---|---|---|
  | Kick | endless | goes up since it was opened | "Paused", with the time at 0 once it is over |
  | YouTube | endless | goes up to 15 seconds and starts again | not checked |
  | TikTok | endless | goes up since it was opened | not checked |

  Twitch was not checked.
- **How.** A length over 1e9 seconds is taken for a broadcast, and there is no bar. How long it has been playing is counted in `Music.qml`, only with the time at which it started, because the one of YouTube cannot be trusted. It starts from the one of the browser, in case it was open before the shell. Paused and over are the same for the browser, so both say "Stopped". For how long the channel has been broadcasting is not given.

## The clipboard showed things without asking

2026-12-30 · `ClipboardList.qml`

- **What.** Moving the pointer over the list changed the other side.
- **Why.** It was chosen by pointing, which is easy to do by accident, and each row read its file or loaded its image.
- **How.** A click chooses, and a double click copies and closes.

## The notifications of the calendar had another icon

2026-12-30 · `NotificationPicture.qml`, `GoogleCalendar.qml`

- **What.** It was a realistic one, unlike the rest of the shell.
- **Why.** The shell asked for `office-calendar`, which the icon theme draws.
- **How.** The notification carries the hint `x-shell-glyph` with the name of an icon of `Drawings.qml`. Any other of the shell can use it.

## Deleting something pinned with a single click

2026-12-29 · `ClipboardDetail.qml`

- **What.** After the first click, choosing something else kept the button waiting for the second one.
- **Why.** The button did not know that what it was going to delete had changed.
- **How.** It stops waiting when what is chosen changes. Fixed before it was in use.

## Lyrics without a current line

2026-12-29 · `Lyrics.qml`

- **What.** With the song paused when the shell started, no line was marked.
- **Why.** The line was only looked for while the song played.
- **How.** It is also looked for when the lyrics are shown.

## The calendar opened with the events of tomorrow

2026-12-29 · `GoogleCalendar.qml`, `Weather.qml`

- **What.** It happened from 19:00 to 20:00, five hours behind Greenwich.
- **Why.** `Qt.formatDate()` gives the day of Greenwich when the time is midnight there.
- **How.** `Qt.formatDateTime(date, "yyyy-MM-dd")`, which always uses the local day.

## Memory of the icons

2026-12-29 · `Drawings.qml`, `Glyph.qml`

- **What.** The shell started with some 25 MB more than now.
- **Why.** Each icon on the screen had its own copy of all the drawings.
- **How.** There is a single copy in `Drawings.qml`, and an icon is not drawn until it is first seen.

## A hole in the 4 of the candles

2026-12-29 · `CandleTime.qml`

- **What.** It was empty where its two lines cross.
- **Why.** The shapes of Qt leave empty what two pieces cover (`OddEven`).
- **How.** The 4 is drawn in one piece.

## The weather icon of the bar was blurred at some hours

2026-12-29 · `Clock.qml`

- **What.** It changed with the time.
- **Why.** The width of the time has decimals, so the icon after it fell between two pixels.
- **How.** The width is rounded.
