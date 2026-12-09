# SprueHolder

A parametric model kit sprue holder, written in Swift with [Cadova](https://github.com/tomasf/Cadova).
It is published as a web customizer at https://xeresrazor.github.io/SprueHolder/ and listed on
https://xeresrazor.github.io/.

## Layout

- `SprueHolderModels`, the library: the input with its defaults (`SprueHolderInput`), its ranges
  (`SprueHolderLimits`) and the geometry (`SprueHolderDesign`).
- `sprue-holder`, the executable: the customizer page's project. Built natively
  (`swift run sprue-holder`), every parameter has its default value and the 3MF is written to `Models/`.

## Test models

The page has four extra tabs that print in minutes, each testing one mechanism with the page's
parameters. Print the test plate first, adjust the parameters, and print it again until the pieces
work. Each piece also has its own tab, so you can reprint just that one. Then print the full
holder with the same values.

| Tab | Tests | What to check |
|---|---|---|
| Test: snap fit | The jaw to base connection | The insert snaps in with a click, cannot be pulled out, and breaks at the neck under a hard twist. The stub then pushes out through the shaft. The TPU face bonds to the PLA, and the grooves are clean. |
| Test: spring | One wavy spring between two blocks | Squeeze it by the stroke plus the preload and release: it returns fully and does not crack. The full base has one spring per arm, all in parallel, so it is about that many times stiffer. |
| Test: guides | The arm clearances and the wings | The two halves are free, slide along the squeeze axis, rock only by the guide clearance sideways, and cannot be lifted off. |
| Test plate | All of the above | One print job. |

The snap head, the spring and the guide halves print in PETG, and the insert in PLA with a TPU face.

## Development

```
swift build
swift test
swift run sprue-holder
```

The geometry is a placeholder block until the design is settled.
