# Better Keyboard

Menu bar app for macOS that plays keyboard sounds system-wide.

## Quick start

Paste into Terminal:

```sh
git clone https://github.com/calebchin1/typewriter.git ~/typewriter &&
cd ~/typewriter &&
./scripts/build.sh &&
open "build/Better Keyboard.app"
```

Needs macOS 13 or later with Apple's Command Line Tools. If `git` or `swift` is missing, run
`xcode-select --install`, let it finish, then paste the block again.
The app appears in the menu bar, not the Dock.

Grant **Input Monitoring** when asked (System Settings > Privacy & Security).
The build is ad-hoc signed, so after a rebuild macOS may need the entry removed
and added again.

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
