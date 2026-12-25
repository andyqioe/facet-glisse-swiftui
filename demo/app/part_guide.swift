/// What the app says about each part.

import facet

struct PartGuide {
    let title: String
    /// What the part does.
    let lead: String
    /// The shortest code that shows the part.
    let code: String
    let rules: [String]
    /// How the room looks when the page of the part opens.
    var scene = RoomScene()
}

extension Part {
    var guide: PartGuide {
        switch self {
        case .ROOM:
            PartGuide(
                title: "Room",
                lead: "The wall, the lamp and the crystal. The GPU draws them behind your glass parts.",
                code: "Room(scene, on_turn: { scene.turn = $0 }) { … }",
                rules: [
                    "Put your glass parts inside a room. The glass bends the light that is behind it.",
                    "Change the turn, the lamp or the power when your data changes. The light then moves to its new place on the wall.",
                    "Give on_turn, and the reader can turn the crystal with a drag.",
                    "Use zoom and place to move the crystal away from your parts. A place above 1 keeps only the light in the picture.",
                    "A still room does not use the GPU.",
                ]
            )
        case .CARD:
            PartGuide(
                title: "Card",
                lead: "One plain piece of glass. Use it below your text.",
                code: "GlassCard(.REGULAR) { Text(note) }",
                rules: [
                    "Do not write directly on the wall where a shard can land. Put a card below the text.",
                    "Use REGULAR for long text. Use CLEAR only for one large word or for a lens.",
                    "All controls are glass already. A control needs a card only when text is beside it.",
                ],
                scene: RoomScene(turn: 20)
            )
        case .SCROLL_AREA:
            PartGuide(
                title: "Scroll area",
                lead: "Scrolls its content, and makes the edges soft where the content goes below a bar.",
                code: "GlassScrollArea(bar: 52) { Notes() }",
                rules: [
                    "Give it a height.",
                    "Use bar and foot to tell it how high the parts are that lie above its content.",
                ],
                scene: RoomScene(turn: 300)
            )
        case .BUTTON:
            PartGuide(
                title: "Button",
                lead: "Does one action when you tap it.",
                code: "GlassButton(\"Turn the crystal\", variant: .FILLED) { turn += 60 }",
                rules: [
                    "Use one filled button in a view, for the main action.",
                    "Start the label with a verb, such as “Turn the crystal”.",
                    "Use the role destructive only for an action that deletes something.",
                    "Use is_loading while the action is not complete. The button then shows a spinner, and you cannot tap it.",
                    "With is_round, the button shows only its icon. The label is then its name for VoiceOver.",
                ]
            )
        case .MENU:
            PartGuide(
                title: "Menu",
                lead: "Shows a list of actions. It grows out of its button.",
                code: "GlassMenu(\"Crystal\", groups: [[turn_left, turn_right], [delete]])",
                rules: [
                    "Put the action that people use most at the top, and Delete at the bottom.",
                    "Each array is one group. A line is between two groups.",
                ],
                scene: RoomScene(turn: 140)
            )
        case .CONTEXT_MENU:
            PartGuide(
                title: "Context menu",
                lead: "Shows the actions for one object at the place of the finger.",
                code: "GlassContextMenu(\"Crystal\", groups: groups) { Photo() }",
                rules: [
                    "It opens when you press and hold the object.",
                    "Give the same actions a second place, such as a menu, because the reader cannot see that this menu is there.",
                ],
                scene: RoomScene(turn: 236)
            )
        case .TOOLBAR:
            PartGuide(
                title: "Toolbar",
                lead: "Holds the title and the actions of a page, in groups of glass.",
                code: "GlassToolbar(\"Crystal\", trailing: [[morning, noon, evening]])",
                rules: [
                    "Put actions that belong together in one array. They share one piece of glass.",
                    "Give each action an icon. The label is its name for VoiceOver.",
                ]
            )
        case .SWITCH:
            PartGuide(
                title: "Switch",
                lead: "Turns one thing on or off, immediately.",
                code: "GlassSwitch(\"Lamp\", is_on: $is_on)",
                rules: [
                    "Use a checkbox when the change waits for a Save button.",
                    "Write what is on, such as “Lamp”. Do not write a question.",
                ],
                scene: RoomScene(fire: 0.04)
            )
        case .CHECKBOX:
            PartGuide(
                title: "Checkbox",
                lead: "Selects one or more things in a list.",
                code: "GlassCheckbox(\"All light\", is_on: $has_all, is_mixed: has_some)",
                rules: [
                    "A tap on the text also works.",
                    "Use is_mixed for the box of a group when only some of its boxes are on.",
                ],
                scene: RoomScene(turn: 140, fire: 0)
            )
        case .RADIO_GROUP:
            PartGuide(
                title: "Radio group",
                lead: "Selects one item, and shows all items in a list.",
                code: "GlassRadioGroup(\"Size\", items: sizes, selection: $size)",
                rules: [
                    "Use it for 2 to 6 items. Use a select for more.",
                    "Start with one item selected.",
                ],
                scene: RoomScene(turn: 140)
            )
        case .SEGMENTED_CONTROL:
            PartGuide(
                title: "Segmented control",
                lead: "Selects one of 2 to 5 items that are side by side.",
                code: "GlassSegmentedControl(\"Lamp\", items: lamps, selection: $lamp)",
                rules: [
                    "Use labels of one word, and make them about equally long.",
                    "Tap a segment, or drag the selection. While you hold it, it is a lens.",
                ],
                scene: RoomScene(lamp: .EVENING)
            )
        case .SELECT:
            PartGuide(
                title: "Select",
                lead: "Selects one item from the list of the system.",
                code: "GlassSelect(\"Side of the crystal\", items: sides, selection: $side)",
                rules: ["Use a combobox when the list has more than about 15 items."],
                scene: RoomScene(turn: 260)
            )
        case .COMBOBOX:
            PartGuide(
                title: "Combobox",
                lead: "Finds and selects one item in a long list while you type.",
                code: "GlassCombobox(\"Choose a city\", items: cities, selection: $city)",
                rules: [
                    "Use empty to say what to do when no item agrees with the text.",
                    "The list goes above the field when there is no space below it.",
                ],
                scene: RoomScene(lamp: Lamp(side: 40, height: 7))
            )
        case .SLIDER:
            PartGuide(
                title: "Slider",
                lead: "Sets a value with a drag.",
                code: "GlassSlider(\"Height of the lamp\", value: $height, in: 4...45, step: 1)",
                rules: [
                    "Use it when the reader can see the effect immediately.",
                    "Show the value beside the label when the exact number is important.",
                ],
                scene: RoomScene(lamp: Lamp(side: 48, height: 14))
            )
        case .STEPPER:
            PartGuide(
                title: "Stepper",
                lead: "Makes a number larger or smaller, one step at a time.",
                code: "GlassStepper(\"Turn\", value: $turn, in: 0...360, step: 20)",
                rules: [
                    "It does not show the number. Write the number beside it.",
                    "Use a slider for a wide range.",
                ],
                scene: RoomScene(turn: 20)
            )
        case .INPUT:
            PartGuide(
                title: "Input",
                lead: "Takes one line of text or a number.",
                code: "GlassInput(\"Turn of the crystal\", text: $turn, trailing: \"degrees\")",
                rules: [
                    "The label shows while the field is empty. It is also the name for VoiceOver.",
                    "Use trailing for a unit, such as “degrees”.",
                    "Use is_clearable when people often write a new value.",
                ]
            )
        case .SEARCH_FIELD:
            PartGuide(
                title: "Search field",
                lead: "Finds things while you type.",
                code: "GlassSearchField(\"Find a facet\", text: $query)",
                rules: [
                    "Change the results after each letter.",
                    "Say it clearly when nothing agrees with the text.",
                ],
                scene: RoomScene(turn: 20)
            )
        case .TAB_BAR:
            PartGuide(
                title: "Tab bar",
                lead: "Goes to one of the main views of an app.",
                code: "GlassTabBar(\"View\", items: views, selection: $view)",
                rules: [
                    "Use 3 to 5 tabs, each with an icon and one word.",
                    "Put it at the bottom edge on an iPhone.",
                ],
                scene: RoomScene(place: 0.55)
            )
        case .SIDEBAR:
            PartGuide(
                title: "Sidebar",
                lead: "Holds the pages of an app in a column of glass, beside the content.",
                code: "GlassSidebar(\"Facet\", groups: groups, selection: $page, is_open: $is_open) { … }",
                rules: [
                    "In a narrow window, it lies above the content, and it closes after each choice.",
                    "Put pages in groups with a label when there are more than about 7.",
                ]
            )
        case .DIALOG:
            PartGuide(
                title: "Dialog",
                lead: "Asks one question before an important action.",
                code: ".glass_dialog(\"Turn off the lamp?\", is_open: $is_open, actions: [cancel, turn_off])",
                rules: [
                    "Put the question in the title, and the effect of the action in the message.",
                    "Put the main action last, and use its verb: “Turn off”, not “OK”.",
                    "Set is_dismissible to false when you must have an answer.",
                ]
            )
        case .MODAL:
            PartGuide(
                title: "Modal",
                lead: "Opens a window for a task with more than one field.",
                code: ".glass_modal(\"New scene\", is_open: $is_open, actions: [cancel, save]) { … }",
                rules: ["Put the main action last. Each action closes the window."]
            )
        case .SHEET:
            PartGuide(
                title: "Sheet",
                lead: "Comes up from the bottom edge, with a small task that belongs to the page.",
                code: ".glass_sheet(\"Light\", is_open: $is_open, stops: [240, 480]) { … }",
                rules: [
                    "Drag it down, or tap outside, to close it.",
                    "Use stops when it must also stop at a smaller height.",
                ]
            )
        case .PROGRESS:
            PartGuide(
                title: "Progress",
                lead: "Shows how much of a task is complete.",
                code: "GlassProgress(\"Cut facets\", value: 18, total: 23)",
                rules: [
                    "Set total. Its usual value is 1, thus 0.4 is 40 percent.",
                    "Give nil when you do not know the value. The bar then moves until you do.",
                ],
                scene: RoomScene(turn: 300)
            )
        case .SPINNER:
            PartGuide(
                title: "Spinner",
                lead: "Shows that something loads, when you do not know how long it takes.",
                code: "GlassSpinner(size: .LARGE)",
                rules: [
                    "Write beside it what loads.",
                    "In a button, use is_loading. Do not add a spinner.",
                ],
                scene: RoomScene(turn: 140)
            )
        }
    }
}
