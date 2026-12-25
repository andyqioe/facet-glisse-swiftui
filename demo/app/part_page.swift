/// The page of one part: the part in the room, and a card that tells what it is for.

import facet
import SwiftUI

struct PartPage: View {
    let part: Part
    @Binding var scene: RoomScene
    @State private var _shows_rules = false

    var body: some View {
        let guide = part.guide
        PageLayout {
            _PartExample(part: part, scene: $scene).padding(.top, Gap.PART).frame(maxHeight: .infinity, alignment: .top)
        } card: {
            VStack(alignment: .leading, spacing: Gap.TIGHT) {
                Text(guide.title).text_style(.HEADING).accessibilityAddTraits(.isHeader)
                Text(guide.lead)
                GlassButton("How to use it") { _shows_rules = true }.padding(.top, 4)
            }
        }
        .glass_sheet("How to use it", is_open: $_shows_rules) { _Rules(guide: guide) }
    }
}

private struct _Rules: View {
    let guide: PartGuide

    var body: some View {
        VStack(alignment: .leading, spacing: Gap.LINE) {
            Text(guide.code)
                .font(.system(.footnote, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Gap.LINE)
                .background(Tint.GROOVE, in: .rect(cornerRadius: 12))
            ForEach(guide.rules, id: \.self) { rule in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("•").foregroundStyle(Tint.GOLD).accessibilityHidden(true)
                    Text(rule)
                }
            }
        }
        .text_style(.LABEL)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The live part. Most of them change the scene, and the light on the wall answers.
private struct _PartExample: View {
    let part: Part
    @Binding var scene: RoomScene

    var body: some View {
        switch part {
        case .ROOM: RoomExample(scene: $scene)
        case .CARD: CardExample()
        case .SCROLL_AREA: ScrollAreaExample()
        case .BUTTON: ButtonExample(turn: $scene.turn)
        case .MENU: MenuExample(turn: $scene.turn)
        case .CONTEXT_MENU: ContextMenuExample(turn: $scene.turn)
        case .TOOLBAR: ToolbarExample(scene: $scene)
        case .SWITCH: SwitchExample(scene: $scene)
        case .CHECKBOX: CheckboxExample(scene: $scene)
        case .RADIO_GROUP: RadioGroupExample(zoom: $scene.zoom)
        case .SEGMENTED_CONTROL: LampControl(lamp: $scene.lamp)
        case .SELECT: SelectExample(turn: $scene.turn)
        case .COMBOBOX: ComboboxExample(lamp: $scene.lamp)
        case .SLIDER: SliderExample(height: $scene.lamp.height)
        case .STEPPER: StepperExample(turn: $scene.turn)
        case .INPUT: InputExample(turn: $scene.turn)
        case .SEARCH_FIELD: SearchFieldExample()
        case .TAB_BAR: TabBarExample(scene: $scene)
        case .SIDEBAR: SidebarExample(turn: $scene.turn)
        case .DIALOG: DialogExample(scene: $scene)
        case .MODAL: ModalExample(turn: $scene.turn)
        case .SHEET: SheetExample(scene: $scene)
        case .PROGRESS: ProgressExample()
        case .SPINNER: SpinnerExample()
        }
    }
}
