import AVFoundation
import MediaPlayer
import SwiftUI
import UIKit

/// Keeps the volume from going below 3 of 16 notches during a session (outside library mode), and holds it at
/// exactly half while the siren plays. iOS has no API to set the volume; the slider inside a system volume view does
/// it, so one sits invisibly in Anchor's window.
@MainActor
final class VolumeGuard {
    private var observation: NSKeyValueObservation?
    private(set) var isEnforcing = false
    private(set) var isSiren = false
    /// The volume just before the siren started, to put back when it stops. Kept on disk too, so a siren cut short by
    /// Anchor being closed still gets the volume put back once Anchor runs again.
    private static let savedKey = "anchor.volumeBeforeSiren.v1"
    private var volumeBeforeSiren: Float? {
        get { UserDefaults.standard.object(forKey: Self.savedKey) as? Float }
        set { UserDefaults.standard.set(newValue, forKey: Self.savedKey) }
    }
    /// A volume asked for before the hidden volume view existed, set as soon as it does.
    private var pendingTarget: Float?
    weak var slider: UISlider? {
        didSet {
            guard slider != nil, let target = pendingTarget else { return }
            pendingTarget = nil
            set(target)
        }
    }

    func setEnforcing(_ on: Bool) {
        guard on != isEnforcing else { return }
        if !on { setSiren(false) }
        isEnforcing = on
        if on {
            // A siren that Anchor being closed cut short: put the volume back first.
            if !isSiren, let previous = volumeBeforeSiren {
                volumeBeforeSiren = nil
                set(VolumeRule.afterSiren(previous: previous))
            }
            observation = AVAudioSession.sharedInstance().observe(\.outputVolume, options: [.initial, .new]) { @Sendable [weak self] session, change in
                let volume = change.newValue ?? session.outputVolume
                Task { @MainActor in self?.check(volume) }
            }
        } else {
            observation?.invalidate()
            observation = nil
            pendingTarget = nil
        }
    }

    /// The siren started or stopped: go to half volume, then back to where it was. Safe to call every tick.
    func setSiren(_ on: Bool) {
        guard on != isSiren, isEnforcing || !on else { return }
        isSiren = on
        if on {
            volumeBeforeSiren = AVAudioSession.sharedInstance().outputVolume
            set(VolumeRule.sirenLevel)
        } else if let previous = volumeBeforeSiren {
            volumeBeforeSiren = nil
            set(VolumeRule.afterSiren(previous: previous))
        }
    }

    private func check(_ volume: Float) {
        guard isEnforcing, let target = VolumeRule.corrected(volume, siren: isSiren) else { return }
        set(target)
    }

    private func set(_ target: Float) {
        guard let slider else {
            pendingTarget = target
            return
        }
        // Setting it in the same turn as the button press is ignored; a moment later it sticks.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(50))
            slider.setValue(target, animated: false)
            slider.sendActions(for: .valueChanged)
        }
    }
}

/// The invisible system volume view whose slider `VolumeGuard` moves.
struct VolumeHost: UIViewRepresentable {
    let guardian: VolumeGuard

    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: CGRect(x: -200, y: -200, width: 100, height: 40))
        view.alpha = 0.01
        view.isUserInteractionEnabled = false
        guardian.slider = view.subviews.compactMap { $0 as? UISlider }.first
        return view
    }

    func updateUIView(_ view: MPVolumeView, context: Context) {
        if guardian.slider == nil {
            guardian.slider = view.subviews.compactMap { $0 as? UISlider }.first
        }
    }
}
