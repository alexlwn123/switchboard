import SwiftUI
import SwitchboardCore

struct AppIcon: View {
    let url: URL
    var size: CGFloat = 16

    var body: some View {
        Image(nsImage: IconCache.icon(for: url, size: size))
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// An app's icon and name, or a placeholder.
struct AppLabel: View {
    let app: AppInfo?
    let placeholder: String

    var body: some View {
        if let app {
            HStack(spacing: 6) {
                AppIcon(url: app.url)
                Text(app.name).lineLimit(1)
            }
        } else {
            Text(placeholder).foregroundStyle(.secondary)
        }
    }
}

/// A checkbox that can also show a mixed state.
struct CheckboxButton: View {
    let state: CheckState
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .foregroundStyle(state == .off ? Color.secondary : Color.accentColor)
                .imageScale(.large)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(label)
        .accessibilityValue(state == .on ? "on" : state == .mixed ? "partly on" : "off")
    }

    private var symbol: String {
        switch state {
        case .on: "checkmark.square.fill"
        case .mixed: "minus.square.fill"
        case .off: "square"
        }
    }
}

struct StatusBanner: View {
    let banner: Banner
    let showsUndo: Bool
    let onUndo: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            icon
            Text(banner.message)
                .lineLimit(3)
            Spacer(minLength: 8)
            if showsUndo {
                Button("Undo", action: onUndo)
            }
            Button(action: onDismiss) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Dismiss")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(tint.opacity(0.12), ignoresSafeAreaEdges: .bottom)
    }

    @ViewBuilder private var icon: some View {
        switch banner.kind {
        case .info:
            ProgressView().controlSize(.small)
        case .success:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(tint)
        case .warning:
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(tint)
        }
    }

    private var tint: Color {
        switch banner.kind {
        case .info: .accentColor
        case .success: .green
        case .warning: .orange
        }
    }
}
