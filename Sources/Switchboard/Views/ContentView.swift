import SwiftUI
import SwitchboardCore

struct ContentView: View {
    @Bindable var model: AppModel

    var body: some View {
        NavigationSplitView {
            CategorySidebar(model: model)
                .navigationSplitViewColumnWidth(min: 240, ideal: 300)
        } detail: {
            VStack(spacing: 0) {
                detailContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                footer
            }
        }
        .searchable(text: $model.filterText, placement: .toolbar, prompt: "Extension, kind or app")
        .toolbar {
            ToolbarItem {
                Button {
                    Task { await model.refresh() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .help("Re-check what opens each file type")
                .disabled(model.isScanning)
            }
        }
        .sheet(item: $model.review) { request in
            ReviewSheet(request: request, onCancel: { model.review = nil }, onApply: { Task { await model.confirm(request) } })
        }
        .alert(
            model.alert?.title ?? "",
            isPresented: Binding(get: { model.alert != nil }, set: { if !$0 { model.alert = nil } }),
            presenting: model.alert
        ) { _ in
            Button("OK") {}
        } message: { alert in
            Text(alert.message)
        }
    }

    @ViewBuilder private var detailContent: some View {
        if let category = model.focusedCategory {
            CategoryDetail(model: model, category: category)
        } else {
            ContentUnavailableView("Pick a category", systemImage: "square.grid.2x2")
        }
    }

    /// Kept inside the detail column so the table ends above it and the floating sidebar runs full height.
    private var footer: some View {
        VStack(spacing: 0) {
            Divider()
            if let banner = model.banner {
                StatusBanner(
                    banner: banner,
                    showsUndo: banner.canUndo && model.canUndo,
                    onUndo: { Task { await model.undoLastChange() } },
                    onDismiss: { model.banner = nil }
                )
                Divider()
            }
            ApplyBar(model: model)
        }
    }
}
