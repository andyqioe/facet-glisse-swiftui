# Facet for SwiftUI

Facet gives SwiftUI the 23 components of [Glisse](https://glisse.kelvinzhang.ca/), in a room with a cut crystal. The crystal breaks the light of one lamp into shards, and each piece of glass bends the light that is behind it. Metal draws the room and the glass.

![Three screens of the demo app on an iPhone. The crystal turns, and the light on the wall moves.](screenshots/demo.webp)

There is also a [version for React](https://github.com/andyqioe/facet-glisse).

## Demo

These pictures come from the demo app in the simulator of an iPhone 18 Pro with iOS 27.

| Button | Menu | Switch | Slider |
| --- | --- | --- | --- |
| <img src="screenshots/button.jpg" width="180" alt="Four buttons: one is gold, and one is red"> | <img src="screenshots/menu.jpg" width="180" alt="A menu with four actions"> | <img src="screenshots/switch.jpg" width="180" alt="Two switches: one for the lamp and one for the colored fringes"> | <img src="screenshots/slider.jpg" width="180" alt="A slider that sets the height of the lamp"> |
| **Segmented control** | **Toolbar** | **Select** | **Combobox** |
| <img src="screenshots/segmented_control.jpg" width="180" alt="A segmented control with Morning, Noon and Evening"> | <img src="screenshots/toolbar.jpg" width="180" alt="A toolbar with three groups of glass"> | <img src="screenshots/select.jpg" width="180" alt="The four sides of the crystal in a list"> | <img src="screenshots/combobox.jpg" width="180" alt="A field with a list that shows Tokyo"> |
| **Card** | **Dialog** | **Modal** | **Sheet** |
| <img src="screenshots/card.jpg" width="180" alt="Three cards: default, regular and clear"> | <img src="screenshots/dialog.jpg" width="180" alt="A dialog that asks to turn off the lamp"> | <img src="screenshots/modal.jpg" width="180" alt="A window with a field, a select and a switch"> | <img src="screenshots/sheet.jpg" width="180" alt="A sheet with a switch and a slider"> |
| **Tab bar** | **Sidebar** | **Radio group** | **Progress** |
| <img src="screenshots/tab_bar.jpg" width="180" alt="A tab bar with three tabs"> | <img src="screenshots/sidebar.jpg" width="180" alt="A sidebar with the four sides of the crystal"> | <img src="screenshots/radio_group.jpg" width="180" alt="Three sizes of the crystal, with one selected"> | <img src="screenshots/progress.jpg" width="180" alt="Two progress bars on a card"> |

The app also has a page that sets the glass, a list of all pages, and the rules for each part:

| Set the glass | With cut corners | All pages | Rules |
| --- | --- | --- | --- |
| <img src="screenshots/glass.jpg" width="180" alt="A round lens in front of the crystal, and four sliders"> | <img src="screenshots/glass_cut.jpg" width="180" alt="The same page. All corners are cut"> | <img src="screenshots/pages.jpg" width="180" alt="The list of all pages"> | <img src="screenshots/rules.jpg" width="180" alt="The rules for the switch"> |

On an iPad, the list of pages is beside the content:

![The demo app on an iPad](screenshots/tablet.jpg)

To see the demo app, open `demo/facet_demo.xcodeproj` in Xcode, and run the scheme `facet_demo`. For your own iPhone, first select your team and write your own bundle identifier in **Signing & Capabilities**.

## Start

You must have Xcode 26 or later. Facet works on iPhone and iPad with iOS 18 or later. In Xcode, select **File > Add Package Dependencies**, and give this address:

```
https://github.com/andyqioe/facet-glisse-swiftui
```

There are no version tags, thus select the branch `main`. Then put your parts in a `Room`:

```swift
import facet
import SwiftUI

struct ContentView: View {
    @State private var is_on = true

    var body: some View {
        Room(RoomScene(power: is_on ? 1 : 0)) {
            GlassCard {
                GlassSwitch("Lamp", is_on: $is_on)
            }
            .padding()
        }
    }
}
```

## The parts

| Part | Code |
| --- | --- |
| Card | `GlassCard(.REGULAR) { … }` |
| Scroll area | `GlassScrollArea(bar: 52) { … }` |
| Button | `GlassButton("Save", variant: .FILLED) { save() }` |
| Menu | `GlassMenu("Crystal", groups: [[turn_left, turn_right], [delete]])` |
| Context menu | `GlassContextMenu("Crystal", groups: groups) { … }` |
| Toolbar | `GlassToolbar("Crystal", trailing: [[morning, noon, evening]])` |
| Switch | `GlassSwitch("Lamp", is_on: $is_on)` |
| Checkbox | `GlassCheckbox("Lamp", is_on: $is_on)` |
| Radio group | `GlassRadioGroup("Size", items: sizes, selection: $size)` |
| Segmented control | `GlassSegmentedControl("Lamp", items: lamps, selection: $lamp)` |
| Select | `GlassSelect("Side", items: sides, selection: $side)` |
| Combobox | `GlassCombobox("Choose a city", items: cities, selection: $city)` |
| Slider | `GlassSlider("Height", value: $height, in: 4...45, step: 1)` |
| Stepper | `GlassStepper("Turn", value: $turn, in: 0...360, step: 20)` |
| Input | `GlassInput("Name", text: $name, is_clearable: true)` |
| Search field | `GlassSearchField("Find a facet", text: $query)` |
| Tab bar | `GlassTabBar("View", items: views, selection: $view)` |
| Sidebar | `GlassSidebar("Pages", groups: groups, selection: $page, is_open: $is_open) { … }` |
| Dialog | `.glass_dialog("Turn off the lamp?", is_open: $is_open, actions: [cancel, turn_off])` |
| Modal | `.glass_modal("New scene", is_open: $is_open, actions: [cancel, save]) { … }` |
| Sheet | `.glass_sheet("Light", is_open: $is_open) { … }` |
| Progress | `GlassProgress("Cut facets", value: 18, total: 23)` |
| Spinner | `GlassSpinner(size: .LARGE)` |

An item of a list is a `GlassItem("Noon", value: Lamp.NOON)`, and a group of the sidebar is a `SidebarGroup("Start", items: pages)`. An action is a `GlassAction("Turn off", role: .destructive) { … }`. Text uses `.text_style(.TITLE)`, and the colors are in `Tint`, such as `Tint.GOLD`.

[`demo/app/part_guide.swift`](demo/app/part_guide.swift) has the rules for each part, and [`demo/app/examples`](demo/app/examples) has a live example of it.

## The room

`Room(scene, on_turn:) { … }` puts your parts in front of the wall. When the scene changes, the light moves to its new place. With `on_turn`, the reader can turn the crystal with a drag.

| Value of `RoomScene` | Default | Effect |
| --- | --- | --- |
| `lamp` | `.MORNING` | Where the lamp is, in degrees: `Lamp(side: 48, height: 21)`. There are also `.NOON` and `.EVENING`. |
| `power` | `1` | Brightness of the lamp. 0 is off. |
| `turn` | `80` | Turn of the crystal, in degrees |
| `fire` | `0.02` | Width of the colored fringes. 0 gives white light only. |
| `place` | `0.6` | Where the crystal stands, from the left edge (0) to the right edge (1) |
| `zoom` | `0.85` | Size of the crystal. At 1, it is about half as high as the room. |

## The glass

Make a `GlassSettings()`, change its values, and give it to all parts below a view: `.glass_settings(settings)`.

| Value of `GlassSettings` | Default | Effect |
| --- | --- | --- |
| `bend` | `2.8` | How far the edge of the glass moves the picture behind it |
| `dispersion` | `2.4` | How far red light and blue light go apart |
| `frost` | `2` | Blur behind the controls and the cards, in points |
| `gain` | `0.5` | Share of the light that goes through the glass |
| `shine`, `shine_deep` | `0.8`, `0.6` | Light on the edge of a control, and on the edge of a card |
| `corner` | `.ROUND` | `.ROUND`, `.SQUIRCLE` or `.CUT`. With `.CUT`, all corners are cut like the crystal. |

## How it works

1. `crystal.swift` cuts the crystal: a convex solid with 23 flat faces. `beams.swift` follows the light of the lamp through these faces, for red light and for blue light. Each path makes one beam with flat sides, thus `landing.swift` finds the exact corners of its shard.
2. `renderer.swift` draws the shards, the wall, the plinth and the crystal with Metal. For each pixel of the crystal, a shader follows a ray through the same faces.
3. Each piece of glass is a small Metal layer. Its shader, `glass.metal`, reads the picture of the room at the place of the glass, bends it at the edge, and splits its colors. The formula comes from Glisse.
4. `room_view.swift` draws the room and all of its glass in the same transaction as SwiftUI. Thus the glass agrees with the room while you scroll, or while a sheet moves.
5. Glass on glass, such as a switch on a card, is a SwiftUI shader. It does not bend the light a second time.
6. While you hold a switch, a slider or a segment, its thumb is a lens that bends what is below it.

A still room does not use the GPU. When the GPU is slow, `pace.swift` lowers the resolution of the room until the movement stops.

## Files

| Path | Contents |
| --- | --- |
| `Sources/facet/light` | The geometry of the crystal and its light |
| `Sources/facet/room` | The room, and its renderer and shaders |
| `Sources/facet/glass` | One piece of glass, and its shader |
| `Sources/facet/style` | Colors, type and spaces |
| `Sources/facet/parts` | The controls |
| `Sources/facet/overlays` | Menus, dialogs, modals and sheets |
| `Tests` | Tests of the light, the crystal and the pictures of the GPU |
| `demo` | The demo app, and the tests that use each part in it |

## Commands

| Command | Result |
| --- | --- |
| `xcodebuild test -scheme facet-glisse-swiftui -destination "platform=iOS Simulator,name=iPhone 17 Pro"` | Tests the light, the crystal and the pictures of the GPU |
| `xcodebuild test -project demo/facet_demo.xcodeproj -scheme facet_demo -destination "platform=iOS Simulator,name=iPhone 17 Pro"` | Uses each part in the demo app |

Set `TEST_RUNNER_FACET_PICTURES` to a folder, and the second command also takes the pictures of this file.

## Checks and limits

- On each push, GitHub builds the demo app for a real iPhone, and runs the tests in the iPhone simulator with iOS 18, iOS 26 and iOS 27. One more test uses an iPad, and you must start it on your computer.
- These tests do not measure the speed on a real iPhone. When the GPU is too slow, the room uses fewer pixels while something moves.
- The glass bends the room. It does not bend other views that are behind it, such as text.
- With **Reduce Motion**, the light goes to its new place at once. With **Reduce Transparency** or **Increase Contrast**, the glass becomes a solid color.
- A slider, a switch and a row of segments go from left to right in all languages.
- VoiceOver reads the names of a few small buttons, such as “Clear” and “Close”, in English in all languages.
- The names in the code use snake_case, also where Swift uses another style.

## License

Facet has the [MIT license](LICENSE). It is not an official project of Glisse.

- The formula of the glass, and the list of components, come from [Glisse](https://github.com/0kzh/glisse). It has the [MIT license](licenses/glisse.txt), Copyright (c) 2026 Kelvin Zhang.
- Commissioner has the [SIL Open Font License 1.1](Sources/facet/resources/OFL.txt).
