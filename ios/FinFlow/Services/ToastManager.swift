import Foundation
import SwiftUI

enum ToastKind {
    case success
    case error
    case info

    var symbol: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .error:   return "exclamationmark.triangle.fill"
        case .info:    return "info.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .success: return Theme.Palette.income
        case .error:   return Theme.Palette.danger
        case .info:    return Theme.Palette.textPrimary
        }
    }
}

struct Toast: Identifiable, Equatable {
    let id = UUID()
    let kind: ToastKind
    let message: String
    /// Optional inline action (e.g. "Undo"). When invoked, dismisses the toast.
    let actionLabel: String?
    let action: (@MainActor () -> Void)?
    let duration: TimeInterval

    static func == (lhs: Toast, rhs: Toast) -> Bool { lhs.id == rhs.id }
}

@MainActor
@Observable
final class ToastManager {
    private(set) var current: Toast?
    private var dismissTask: Task<Void, Never>?

    func show(_ kind: ToastKind, _ message: String, duration: TimeInterval = 2.5,
              actionLabel: String? = nil, action: (@MainActor () -> Void)? = nil) {
        let toast = Toast(kind: kind, message: message, actionLabel: actionLabel, action: action, duration: duration)
        current = toast
        dismissTask?.cancel()
        dismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                if self?.current?.id == toast.id { self?.current = nil }
            }
        }
    }

    func success(_ message: String) { show(.success, message) }
    func error(_ message: String) { show(.error, message, duration: 3.5) }
    func info(_ message: String) { show(.info, message) }

    func dismiss() {
        dismissTask?.cancel()
        current = nil
    }
}

struct ToastHostView: View {
    @Environment(ToastManager.self) private var toasts

    var body: some View {
        VStack {
            if let toast = toasts.current {
                toastView(toast)
                    .padding(.horizontal, Theme.Spacing.l)
                    .padding(.top, Theme.Spacing.s)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: toasts.current)
        .allowsHitTesting(toasts.current != nil)
    }

    private func toastView(_ toast: Toast) -> some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: toast.kind.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(toast.kind.tint)

            Text(toast.message)
                .font(FFFont.ui(13, weight: .semibold))
                .foregroundStyle(Theme.Palette.textPrimary)
                .lineLimit(2)

            Spacer(minLength: 0)

            if let label = toast.actionLabel, let action = toast.action {
                Button {
                    action()
                    toasts.dismiss()
                } label: {
                    Text(label.uppercased())
                        .font(FFFont.mono(10, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(toast.kind.tint)
                }
                .buttonStyle(.plain)
            }

            Button { toasts.dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.Palette.textMuted)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss notification")
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Palette.surfaceHi)
        .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
        .overlay(alignment: .leading) {
            Rectangle().fill(toast.kind.tint).frame(width: 2)
        }
    }
}
