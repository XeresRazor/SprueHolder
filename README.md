# SprueHolder

A parametric model kit sprue holder, written in Swift with [Cadova](https://github.com/tomasf/Cadova).
It is published as a web customizer at https://xeresrazor.github.io/SprueHolder/ and listed on
https://xeresrazor.github.io/.

## Layout

- `SprueHolderModels`, the library: the input with its defaults (`SprueHolderInput`), its ranges
  (`SprueHolderLimits`) and the geometry (`SprueHolderDesign`).
- `sprue-holder`, the executable: the customizer page's project. Built natively
  (`swift run sprue-holder`), every parameter has its default value and the 3MF is written to `Models/`.

## Development

```
swift build
swift test
swift run sprue-holder
```

The geometry is a placeholder block until the design is settled.
