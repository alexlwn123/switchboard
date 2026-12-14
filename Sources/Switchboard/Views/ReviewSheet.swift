import SwiftUI
import SwitchboardCore

/// Confirms a change before anything is written.
struct ReviewSheet: View {
    let request: ReviewRequest
    let onCancel: () -> Void
    let onApply: () -> Void

    private var plan: HandlerPlan { request.plan }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    groups
                    nonTextWarnings
                    sideEffects
                    notes
                    skipped
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 140, maxHeight: 320)
            Label(
                "Switchboard backs up your current settings first, then restarts lsd, the macOS service that tracks default apps. Undo puts everything back. If some files still open in the old app, log out and back in.",
                systemImage: "info.circle"
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel, action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Apply", action: onApply)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 580)
    }

    private var header: some View {
        HStack(spacing: 12) {
            AppIcon(url: request.app.url, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text("Open \(plan.extensions.count) file \(plan.extensions.count == 1 ? "type" : "types") with \(request.app.name)?")
                    .font(.title3.weight(.semibold))
                Text(request.app.bundleID)
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var groups: some View {
        let byCategory = Dictionary(grouping: plan.extensions) { Catalog.category(containing: $0)?.name ?? "Other" }
        return ForEach(byCategory.keys.sorted(), id: \.self) { name in
            let extensions = byCategory[name] ?? []
            VStack(alignment: .leading, spacing: 4) {
                Text("\(name) (\(extensions.count))").font(.headline)
                Text(extensions.map { ".\($0)" }.joined(separator: "  "))
                    .font(.callout.monospaced())
                    .textSelection(.enabled)
            }
        }
    }

    /// Code and text extensions that macOS also knows as something that isn't text (`.ts` video).
    @ViewBuilder private var nonTextWarnings: some View {
        let types = plan.nonTextTypes.filter { type in
            type.selectedExtensions.contains { Catalog.category(containing: $0)?.group == .codeAndText }
        }
        if !types.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label("Not just text files", systemImage: "exclamationmark.octagon")
                    .font(.headline)
                Text("macOS knows these extensions as another kind of file too. Those files will open in \(request.app.name) as well.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                ForEach(types) { type in
                    Text("\(Self.dotted(type.selectedExtensions)): \(type.typeDescription ?? type.identifier)")
                        .font(.callout)
                }
            }
        }
    }

    @ViewBuilder private var sideEffects: some View {
        if !plan.sideEffects.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label("These will change too", systemImage: "arrow.triangle.branch")
                    .font(.headline)
                Text("macOS treats them as the same file type as something you picked.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                ForEach(plan.sideEffects) { type in
                    Text("\(type.typeDescription ?? type.identifier): \(Self.dotted(type.otherExtensions))")
                        .font(.callout)
                }
            }
        }
    }

    @ViewBuilder private var skipped: some View {
        if !plan.skippedTypes.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label("Left alone", systemImage: "lock")
                    .font(.headline)
                Text("App and plug-in bundles that share these extensions keep their current app.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                ForEach(plan.skippedTypes, id: \.identifier) { type in
                    Text(type.typeDescription ?? type.identifier).font(.callout)
                }
            }
        }
    }

    private static func dotted(_ extensions: [String]) -> String {
        extensions.map { ".\($0)" }.joined(separator: ", ")
    }

    @ViewBuilder private var notes: some View {
        let notes = plan.extensions.compactMap { ext in Catalog.notes[ext].map { (ext, $0) } }
        if !notes.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label("Worth knowing", systemImage: "exclamationmark.triangle")
                    .font(.headline)
                ForEach(notes, id: \.0) { ext, note in
                    Text(".\(ext): \(note)").font(.callout)
                }
            }
        }
    }
}
