# reinvent-artifact

A mobile-friendly, horizontally scrolling timetable of my own AWS re:Invent schedule, published as a Claude artifact (claude.ai). Built for re:Invent 2026 and kept for reuse in later years.

The official planner squeezes overlapping sessions into very narrow columns. This page gives every overlapping session its own lane, so a schedule full of bookmarks stays readable on a phone.

## Features

- Grid view: one column group per venue (Personal, Wynn/Encore, Venetian, Caesars Forum, Caesars Palace, MGM Grand, Mandalay Bay), with sticky venue heads and a sticky time axis, and scrolling in both directions. A list view groups sessions by start time.
- Each card shows the title, then session code and type, location ("MGM Grand, 3F, Room 304") and start–end time.
- Status from the planner: reserved, waitlisted, bookmarked, attended.
- Personal time from the planner gets its own lane and a hatched band across the whole day, so clashing sessions stand out. The list view says "Clashes with …".
- Meal slots (breakfast 7–9am, lunch 11am–1pm) get a dim green band.
- My own flags: TARGET and BACKUP. "Other times you saved" in the details sheet lists the repeats of the same session (`ABC123`, `ABC123-R`, `ABC123-R1` …) and can target one occurrence while flagging the rest as backups in one tap. "Hide backups" removes backups from the view.
- Attended toggle: an attended session gets a ✓ ATTENDED pill, and its other occurrences are greyed out as SEEN.
- A "now" line and a Now button. Day tabs use `#mon`, `#tue` … in the URL.
- A copy button in the details sheet gives `CODE: Title`.
- Flags and attended marks sync across devices through the artifact `db` capability, and fall back to `localStorage` when that is unavailable.

## Files

- `build.rb` turns the two raw exports into `artifact/data.json` with only the sessions I saved. It uses the Ruby standard library only.
- `artifact/index.html` is the page. It loads `data.json` from next to itself at runtime.
- The raw exports (`session-catalog.json`, `sessions.json`) and `artifact/data.json` are git-ignored. They hold my personal schedule.

## Workflow

1. Capture the two JSON responses that https://aws.amazon.com/events/reinvent/calendar/ loads (browser developer tools, Network tab, signed in), and save them next to `build.rb`:
   - `session-catalog-en-US.json` → `session-catalog.json`: the full session catalog.
   - the `sessions` request → `sessions.json`: my planner (reserved, bookmarks, personal time, attended).
2. Run `ruby build.rb`. Paths can be overridden with `ruby build.rb CATALOG PLANNER`. It prints the entry count and warns about any saved ID missing from the catalog.
3. Publish `artifact/index.html` as an artifact with `data.json` as a supporting file (Artifact tool: `file_path: artifact/index.html`, `files: {"data.json": "artifact/data.json"}`), declaring `capabilities: {db: {}, user: {}}` on the first publish.
4. On every data refresh during the conference, rerun step 2 and republish to the same artifact URL. Later publishes can omit `capabilities` to keep them.

Asking Claude Code "build and publish this as an artifact from these files" with this README in the working directory is enough to reproduce it.

## Input schemas (2026)

All examples below are fictional. Only the fields that `build.rb` reads are shown.

### `session-catalog.json`

```json
{
  "data": {
    "catalogData": {
      "cacheTimestamp": "1795000000",
      "session": [
        {
          "sessionID": "1780000000000001AbCd",
          "abbreviation": "XYZ301-R",
          "title": "Example breakout about something",
          "type": "Breakout session ",
          "Venue": "MGM Grand",
          "startTime": 1796058000000,
          "endTime": 1796061600000,
          "Session-Level": "300 – Advanced",
          "abstract": "An example abstract.",
          "speaker": [{ "fullName": "Jane Example" }],
          "sessionTime": {
            "room": "Level 3 | Room 304",
            "date": "2026-11-30",
            "time": "09:00",
            "length": "60"
          }
        }
      ]
    }
  }
}
```

- `startTime` and `endTime` are epoch milliseconds. `cacheTimestamp` is epoch seconds, as a string.
- `type` can carry trailing whitespace, so `build.rb` strips it.
- `room` is pipe-separated. The page turns `Level N` into `NF` and joins the parts with `, `.
- `abbreviation` suffixes `-R`, `-R1`, `-SC`… mark repeats. The page strips `-(R|SC)\d*$` to group them.

### `sessions.json`

```json
{
  "data": {
    "plannerData": {
      "interests": ["1780000000000001AbCd", "1780000000000002EfGh"],
      "reserved": ["1780000000000002EfGh"],
      "waitlisted": [],
      "attended": [
        { "sessionID": "1780000000000003IjKl", "abbreviation": "XYZ201", "title": "…" }
      ],
      "personal": [
        {
          "sessionID": "1780000000000009MnOp",
          "title": "Team dinner",
          "description": "Booked under my name",
          "location": "Some restaurant",
          "sessionTime": {
            "date": "2026-12-01",
            "time": "18:30",
            "length": "120",
            "timezone": "…"
          }
        }
      ]
    }
  }
}
```

- `interests` are bookmarks. `reserved` and `waitlisted` are session IDs.
- `attended` holds whole session objects rather than IDs. `build.rb` accepts either.
- `waitlisted` (and `invitedSessions`, which is unused) may contain `null`s.
- Personal entries have only a local date, a time and a length in minutes. `build.rb` assumes PST (`-08:00`). The `timezone` field was not inspected.

## `artifact/data.json`

Generated by `build.rb` and consumed by the page:

```json
{
  "snapshot": "2026-11-30T16:55:05Z",
  "sessions": [
    {
      "id": "1780000000000001AbCd",
      "code": "XYZ301-R",
      "title": "Example breakout about something",
      "type": "Breakout session",
      "venue": "MGM Grand",
      "room": "Level 3 | Room 304",
      "date": "2026-11-30",
      "start": 1796058000000,
      "end": 1796061600000,
      "level": "300 – Advanced",
      "speakers": ["Jane Example"],
      "abstract": "An example abstract.",
      "status": "bookmarked",
      "attended": false
    },
    {
      "id": "1780000000000009MnOp",
      "code": "",
      "title": "Team dinner",
      "type": "Personal",
      "venue": "Personal",
      "room": "Booked under my name · Some restaurant",
      "date": "2026-12-01",
      "start": 1796178600000,
      "end": 1796185800000,
      "level": null,
      "speakers": [],
      "abstract": null,
      "status": "personal"
    }
  ]
}
```

- `status` is one of `reserved`, `waitlisted`, `bookmarked`, `personal`.
- `code` is empty for personal entries, so the page skips copy, repeat grouping and the attended toggle for them.
- When the exports change shape, adapting `build.rb` to keep producing this file should be enough. The page depends only on this file.

## Design decisions

### Data and publishing

- One static `index.html` plus a separate `data.json`.
  - There is no framework and no build step.
  - Refreshing data never touches the page, and the page can change without regenerating data.
  - Either one can be republished on its own to the same artifact URL.
- `build.rb` keeps only the sessions I saved, not the whole catalog.
  - The catalog is about 8 MB, while my saved subset is about 110 KB.
  - The published artifact then holds nothing beyond my own schedule.
- The page reads only `data.json`, and `build.rb` is the single place that knows the portal's export format. When the export changes, fix `build.rb`.
- `build.rb` is Ruby with the standard library only, so it runs anywhere without `bundle install`.

### Layout

- Lanes scroll horizontally and never shrink.
  - The official planner fits all overlapping sessions into the screen width, so with many bookmarks every card becomes unreadably narrow.
  - Here every card keeps a fixed width, overlapping sessions get extra lanes, and the page scrolls sideways.
  - Fitting many overlaps on screen matters less than keeping each card readable.
- Lanes are grouped by venue rather than one lane per overlap.
  - Moving between venues is the real cost at re:Invent, so whether two options are in the same building should be visible at a glance.
  - Venue groups run in Strip order from north to south (Wynn/Encore down to Mandalay Bay), so neighbouring columns are physically close.
  - Personal time comes first.
- The time scale is fixed in px per minute, so session length and the gaps between sessions show as real height.
- Each card puts the facts used for deciding right under the title: code, type, place (shortened to "MGM Grand, 3F, Room 304"), and time. The code matters most, because it identifies repeats and is what people quote.
- There is also a list view, for a quick read of a day on a phone without scrolling sideways.
- Times are always shown in Las Vegas time, whatever the device's time zone. A schedule checked before flying should not shift.

### Personal time and meals

- Personal time (meetings, dinners) is drawn as a hatched band across every lane, not only in its own lane, because it rules out sessions in every venue.
- Meal windows are a dim green tint only. They are soft constraints, a hint about where to eat, never a block.

### Target and backup flags

- Bookmarks only say "interested".
  - TARGET is where I plan to be, and BACKUP is where to go if the target is full or cancelled.
  - The portal has no notion of priority, so the flags are the page's own state, keyed by session ID. A data refresh never resets them.
- Repeated sessions are grouped by session code with the repeat suffix stripped, not by title.
  - Codes follow a fixed suffix convention, while titles are free text.
  - "Target this one, back up the others" is one tap, because choosing one time for a repeated session was the most common case.
- "Hide backups" hides only sessions flagged BACKUP, not SEEN repeats.

### Attended

- Attended is separate from the flags. A session can be TARGET and attended at once.
- Planner-provided attendance is authoritative. Its toggle is locked, and only sessions the planner hasn't recorded can be marked by hand.
- Once one occurrence is attended, the other occurrences are greyed out (SEEN) more strongly than backups, since there is no reason to go again.

### Storage and sync

- Flags and attended marks live in the artifact `db` capability, under `data/users/<user id>/`.
  - That path is private to the viewer.
  - The artifact may be shared by link, and anyone opening it gets their own empty flags rather than mine.
  - Sharing flags with others was deliberately left out.
- The data is one document with whole-document last-writer-wins on `updatedAt`. It serves one person on two or three devices, so merging per field was not worth it.
- `localStorage` is a fallback when the `db` capability is unavailable (not signed in, outside claude.ai), so the page still works there, but without sync.

### Small conveniences

- Copy as `CODE: Title`, the form I use in notes and chat.
- A Now button and a now line. The page re-renders every minute so past and live sessions update, but not while the details sheet is open.

### Known limitations

- The 2026 page was only syntax-checked (`node --check` on the extracted script). It was never rendered in a local browser, because the local preview was blocked in that session.
- Fixed PST offset and fixed meal windows (see the checklist).

## Page internals

- Times: the page renders Las Vegas time with a fixed `PT_OFFSET` of −8h, plus `toLocaleTimeString` with `America/Los_Angeles`. This holds because re:Invent is in early December (PST).
- Grid scale: `--ppm` px per minute (2.4 on phones, 2.6 on desktop). Lanes are 150px (phone) and 184px (desktop) wide. Sessions are packed greedily into lanes within each venue.
- Colours are CSS tokens using `light-dark()`: one token per venue (`--wynn --ven --cf --cp --mgm --mb --oth`), plus `--per` for personal time and `--meal`.
- Sync: the doc `data/users/<user id>/flags` holds `{flags: {<session id>: "target"|"backup"}, attended: [<session id>], updatedAt}`. The doc with the newer `updatedAt` wins. Writes are serialized.
- `localStorage` keys: `riv26.flags` (same shape as the db doc), `riv26.view`, `riv26.hideBak`.
- Attended comes from either the planner (`attended: true` in data.json, which locks the toggle) or my own mark (the `attended` set).

## Checklist for next year

- [ ] Bump the year in `<title>` and `<h1>` in `artifact/index.html`.
- [ ] Rename the `riv26.*` localStorage keys if old 2026 flags should not carry over (a new artifact has a fresh origin and db anyway).
- [ ] Check the venue list in `VENUES` (name in the catalog's `Venue` field → colour token). Unknown venues fall back to `--oth` and are ordered last.
- [ ] Check the repeat suffix regex in `baseCode`.
- [ ] Check the meal windows in `MEALS`.
- [ ] Check that the event is still entirely in PST (`PT_OFFSET`, and `-08:00` in `build.rb`), or switch personal times to the `timezone` field.
- [ ] Diff the export shapes against the schemas above, and fix `build.rb` first.
- [ ] Publish a new artifact for the new year rather than overwriting the old one.
