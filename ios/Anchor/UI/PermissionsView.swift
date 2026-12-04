import SwiftUI
import UIKit

/// First launch: location is required, notifications are recommended and can be skipped. The words scroll and the
/// button stays put, so nothing is ever squeezed into "…" on a small phone or at a large text size.
struct PermissionsView: View {
    @Environment(AppModel.self) private var model
    @State private var askedNotifications = false
    @State private var askedMotion = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                VStack(spacing: 12) {
                    PermissionRow(symbol: "location.fill", tint: Palette.blue, title: "Location", tag: "REQUIRED",
                                  detail: "To know when you leave your spot. Choose Always, with Precise on.",
                                  done: model.hasLocation)
                    PermissionRow(symbol: "figure.walk", tint: Palette.blue, title: "Motion & Fitness", tag: "RECOMMENDED",
                                  detail: "Makes your 25 m exact, so GPS drift or shaking can't free you.",
                                  done: model.motionAllowed)
                    PermissionRow(symbol: "bell.fill", tint: Palette.red, title: "Notifications", tag: "RECOMMENDED",
                                  detail: "The annoying part. Without them Anchor can't buzz you.",
                                  done: model.notificationsAllowed)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            buttons
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
                .background(Palette.ground)
        }
        .foregroundStyle(Palette.ink)
        .background(Palette.ground.ignoresSafeArea())
        .task { await model.refreshPermissions() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.blue)
                .frame(width: 56, height: 56)
                .overlay(AnchorMark(size: 30))
                .shadow(color: Palette.blue.opacity(0.3), radius: 12, y: 8)
            // Two lines, always whole: on a narrow phone the type shrinks a little rather than cutting off.
            Text("Study where you sit.\nLeave to quit.")
                .font(.system(size: 34, weight: .bold))
                .tracking(-0.8)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Drop an anchor where you study, or walk into a library study area. Pick up your phone there and Anchor makes it miserable. Walk away and it lets you go.")
                .font(.body)
                .foregroundStyle(Palette.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        VStack(spacing: 10) {
            if model.locationDenied {
                Text("Location is off for Anchor. Turn it on in Settings › Anchor › Location.")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.red)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .buttonStyle(ProminentButtonStyle())
            } else if !model.hasLocation {
                Button("Allow Location") { model.requestLocation() }
                    .buttonStyle(ProminentButtonStyle())
            } else if !model.motionAllowed && !model.motionDenied && !askedMotion {
                Button("Allow Motion & Fitness") {
                    Task {
                        await model.requestMotion()
                        askedMotion = true
                    }
                }
                .buttonStyle(ProminentButtonStyle())
                Button("Not now") { askedMotion = true }
                    .font(.body.weight(.semibold))
                    .frame(minHeight: 44)
            } else if !model.notificationsAllowed && !askedNotifications {
                Button("Turn On Buzzing") {
                    Task {
                        await model.requestNotifications()
                        askedNotifications = true
                    }
                }
                .buttonStyle(ProminentButtonStyle(color: Palette.ink))
                Button("Not now") { askedNotifications = true }
                    .font(.body.weight(.semibold))
                    .frame(minHeight: 44)
            } else {
                Button("Continue") { model.finishOnboarding() }
                    .buttonStyle(ProminentButtonStyle())
            }
        }
    }
}

private struct PermissionRow: View {
    let symbol: String
    let tint: Color
    let title: String
    let tag: String
    let detail: String
    let done: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: done ? "checkmark" : symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title).font(.headline)
                    Spacer()
                    Text(done ? "ON" : tag)
                        .font(.caption.weight(.bold))
                        .tracking(0.4)
                        .foregroundStyle(done ? Palette.away : tag == "REQUIRED" ? Palette.blue : Palette.secondary)
                }
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
