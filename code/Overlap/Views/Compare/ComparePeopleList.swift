import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// The accounts that can be compared, as full-width checkbox rows (T-17).
struct ComparePeopleList: View {
  var viewModel: CompareViewModel

  var body: some View {
    VStack(spacing: 8) {
      ForEach(viewModel.people) { person in
        let selected = viewModel.isSelected(person)
        Button {
          viewModel.toggle(personID: person.id)
        } label: {
          HStack(spacing: 12) {
            Image(systemName: selected ? "checkmark.square.fill" : "square")
              .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
              Text(viewModel.label(for: person)).fontWeight(.semibold)
              if !person.hasMarks {
                Text("compare.person.noMarks").font(.subheadline).foregroundStyle(
                  Palette.secondaryInk)
              }
            }
            Spacer()
          }
          .foregroundStyle(Palette.ink)
          .padding(14)
          .frame(minHeight: 48)
          .background(
            selected ? Palette.surface : Palette.background, in: RoundedRectangle(cornerRadius: 12)
          )
          .overlay(
            RoundedRectangle(cornerRadius: 12).strokeBorder(
              selected ? Palette.ink : Palette.border, lineWidth: selected ? 2 : 1)
          )
          .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(Text("compare.person.hint"))
        .accessibilityIdentifier("compare.person.\(person.id)")
      }
    }
    .accessibilityIdentifier("compare.people")
  }
}
