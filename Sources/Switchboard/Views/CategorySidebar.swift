import SwiftUI
import SwitchboardCore

struct CategorySidebar: View {
    @Bindable var model: AppModel

    var body: some View {
        List(selection: $model.focusedCategoryID) {
            ForEach(CategoryGroup.allCases) { group in
                Section(group.rawValue) {
                    ForEach(Catalog.categories(in: group)) { category in
                        CategoryRow(
                            category: category,
                            state: model.checkState(for: category),
                            selectedCount: model.selectedCount(in: category),
                            onToggle: { model.toggleCategory(category) }
                        )
                        .tag(category.id)
                    }
                }
            }
        }
        .listStyle(.sidebar)
    }
}

private struct CategoryRow: View {
    let category: FileCategory
    let state: CheckState
    let selectedCount: Int
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            CheckboxButton(state: state, label: "Select all \(category.name)", action: onToggle)
            Label(category.name, systemImage: category.symbol)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(countText)
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }

    private var countText: String {
        selectedCount > 0 ? "\(selectedCount)/\(category.extensions.count)" : "\(category.extensions.count)"
    }
}
