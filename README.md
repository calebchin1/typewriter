# Better Keyboard

Menu bar app for macOS that plays keyboard sounds system-wide.

    ./scripts/build.sh
    open "build/Better Keyboard.app"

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

`python3 scripts/make_typewriter_pack.py` builds the "Real Typewriter" pack from
the BigSoundBank (CC0) recordings IDs 1065, 2841, 2842 and 2843.

## Layout

- `Sources/KeyboardCore`: key map, voicing, synth, packs, audio engine, listener, settings
- `Sources/BetterKeyboard`: menu bar app and diagnostics

macOS hides keystrokes while a password field is focused, so those are silent.
