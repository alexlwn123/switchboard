import SwiftUI
import SwitchboardCore

/// Bottom bar: selection summary, target app picker and the Review button.
struct ApplyBar: View {
    let model: AppModel

    var body: some View {
        HStack(spacing: 12) {
            Text(summary)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            if !model.selection.isEmpty {
                Button("Clear", action: model.clearSelection)
                    .buttonStyle(.link)
            }
            Spacer(minLength: 12)
            Text("Open with")
            TargetAppPicker(model: model)
            if model.isBusy {
                ProgressView().controlSize(.small)
            }
            Button("Review Changes…", action: model.reviewChanges)
                .keyboardShortcut(.defaultAction)
                .disabled(model.selection.isEmpty || model.targetApp == nil || model.isBusy)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar, ignoresSafeAreaEdges: .bottom)
    }

    private var summary: String {
        let count = model.selection.count
        switch count {
        case 0: return "No file types selected"
        case 1: return "1 file type selected"
        default:
            let categories = model.selectedCategoryCount
            return "\(count) file types selected" + (categories > 1 ? " in \(categories) categories" : "")
        }
    }
}

private struct TargetAppPicker: View {
    let model: AppModel

    var body: some View {
        Menu {
            let apps = model.suggestedApps
            if !apps.isEmpty {
                Section(model.selection.isEmpty ? "Apps for this category" : "Apps for your selection") {
                    ForEach(apps) { app in
                        Button {
                            model.chooseTarget(app)
                        } label: {
                            Label { Text(app.name) } icon: { Image(nsImage: IconCache.icon(for: app.url, size: 16)) }
                        }
                    }
                }
            }
            Button("Choose Another App…") {
                if let url = Panels.chooseApplication() {
                    model.chooseTarget(at: url)
                }
            }
        } label: {
            if let app = model.targetApp {
                Label { Text(app.name) } icon: { Image(nsImage: IconCache.icon(for: app.url, size: 16)) }
            } else {
                Text("Choose an App")
            }
        }
        .fixedSize()
        .help("Apps that can open more of your selection are listed first")
    }
}
