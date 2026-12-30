# Widget tilt

Turn any [Serpantinum](https://serpantinum.dev) desktop widget to any angle, or pull its corners so it lies in
perspective.

![A tilted clock in the widget editor](preview.png)

## Use

Open the desktop widget editor, select a widget and press 󰑵 in its controls.

- Drag a corner to tilt the widget.
- Drag the round handle to turn it, or use **−** and **+** for one degree.
- Hold Shift to snap: 15 degrees for turning, 10 pixels for corners.
- **Straighten** puts it back. Esc or **Done** leaves.

Only the drawing is tilted. The box you click and move in the editor stays straight.

Turning the plugin off shows your widgets straight again. The tilt is kept for when you turn it back on.

## Permissions

None. It needs no other programs and no internet.

## How it works

The plugin SDK has no way to change the shell's own widgets, so this uses parts outside it (`qs`, `qs.widgets`,
`qs.reusables`). It changes no shell files, and the top of `Main.qml` explains it.

MIT license.
