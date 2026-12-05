# Better Keyboard

Menu bar app for macOS that plays keyboard sounds system-wide.

## Quick start

Paste into Terminal (the same command installs, reinstalls and updates):

```sh
curl -fsSL https://raw.githubusercontent.com/calebchin1/typewriter/main/scripts/install.sh | sh
```

It downloads to `~/typewriter`, builds the app, opens it, and opens the Input
Monitoring settings page. The one thing macOS makes you do by hand is switch
**Better Keyboard** on there. The app lives in the menu bar, not the Dock.

Needs macOS 13 or later. If Apple's Command Line Tools are missing, the command
starts their installer; let it finish, then paste the command again.

Diagnostics:

    swift run BetterKeyboard --selftest
    swift run BetterKeyboard --demo [typewriter|creamy|deep|poppy]

## Sound packs

Make a folder in `~/Library/Application Support/BetterKeyboard/Packs/` containing
files named `<category>-<down|up>[-n].wav` (aiff, caf, mp3, m4a also work).

Categories: standard, space, enter, backspace, escape, shift, command, option,
modifier (control, fn, caps lock).

Files longer than 2 seconds are cut. Missing categories use the built-in sound.
Stereo placement applies to every pack; position-based pitch is reduced to a
quarter for file packs so recordings stay realistic.

The "Real Typewriter" pack ships with the app (`Packs/`, copied in by
`scripts/build.sh`). It was cut from the BigSoundBank (CC0) recordings IDs 1065,
2841, 2842 and 2843; `python3 scripts/make_typewriter_pack.py` regenerates it if
those recordings are in the project folder. A folder of the same name in your own
Packs folder takes priority over the bundled one.

## Layout

- `Sources/KeyboardCore`: key map, voicing, synth, packs, audio engine, listener, settings
- `Sources/BetterKeyboard`: menu bar app and diagnostics

macOS hides keystrokes while a password field is focused, so those are silent.
