import SwiftUI
import SwitchboardCore

struct CategoryDetail: View {
    let model: AppModel
    let category: FileCategory

    var body: some View {
        let rows = model.rows(for: category)
        VStack(spacing: 0) {
            header(visibleRows: rows)
            Divider()
            if rows.isEmpty {
                ContentUnavailableView.search(text: model.filterText)
            } else {
                ExtensionTable(model: model, rows: rows)
            }
        }
        .navigationTitle(category.name)
    }

    private func header(visibleRows: [ExtensionRow]) -> some View {
        HStack(alignment: .center, spacing: 12) {
            // No vertical fixedSize here: it inflates the split view's minimum height past the window.
            Text(category.summary)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Spacer(minLength: 12)
            if model.isScanning {
                ProgressView().controlSize(.small)
            }
            Button("Select All") { model.setAll(visibleRows.map(\.ext), to: true) }
            Button("Select None") { model.setAll(visibleRows.map(\.ext), to: false) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

private struct ExtensionTable: View {
    let model: AppModel
    let rows: [ExtensionRow]

    var body: some View {
        Table(rows) {
            TableColumn("") { row in
                Toggle("Include .\(row.ext)", isOn: Binding(get: { row.isSelected }, set: { _ in model.toggle(row.ext) }))
                    .labelsHidden()
                    .toggleStyle(.checkbox)
            }
            .width(22)

            TableColumn("Extension") { row in
                Text(".\(row.ext)").font(.body.monospaced())
            }
            .width(min: 80, ideal: 110)

            TableColumn("Kind") { row in
                Text(row.kind)
                    .foregroundStyle(row.status?.typeDescription == nil ? .secondary : .primary)
                    .lineLimit(1)
            }
            .width(min: 140, ideal: 220)

            TableColumn("Opens With") { row in
                AppLabel(app: row.status?.currentApp, placeholder: model.isScanning && row.status == nil ? "Checking…" : "No default")
            }
            .width(min: 140, ideal: 200)

            TableColumn("") { row in
                if let note = row.note {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                        .help(note)
                        .accessibilityLabel(note)
                }
            }
            .width(20)
        }
    }
}
