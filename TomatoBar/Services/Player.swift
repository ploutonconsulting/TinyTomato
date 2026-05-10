import AppKit
import SwiftUI

/// Bundled sounds shipped with the app (loaded from Assets.xcassets).
let bundledSoundNames = ["Ding", "Ticking", "Windup"]

/// System sounds available in /System/Library/Sounds/.
let systemSoundNames = [
    "Basso", "Blow", "Bottle", "Frog", "Funk", "Glass", "Hero",
    "Morse", "Ping", "Pop", "Purr", "Sosumi", "Submarine", "Tink"
]

class TBPlayer: ObservableObject {
    private var startSound: NSSound?
    private var endSound: NSSound?

    @AppStorage("startSoundEnabled") var startSoundEnabled = true
    @AppStorage("endSoundEnabled") var endSoundEnabled = true
    @AppStorage("startSoundName") var startSoundName = "Windup" {
        didSet { reloadStartSound() }
    }
    @AppStorage("endSoundName") var endSoundName = "Ding" {
        didSet { reloadEndSound() }
    }
    @AppStorage("useCustomVolume") var useCustomVolume = false
    @AppStorage("customVolumeLevel") var customVolumeLevel = 0.7

    init() {
        startSound = Self.loadSound(startSoundName)
        endSound = Self.loadSound(endSoundName)
    }

    func playStart() {
        guard startSoundEnabled else { return }
        play(startSound)
    }

    func playEnd() {
        guard endSoundEnabled else { return }
        play(endSound)
    }

    /// Quiet metronome blip used by the "Tick during work" Behavior toggle.
    /// Reuses the bundled "Ticking" sample at one-quarter custom volume so
    /// it stays under the start/end accent sounds.
    func playTick() {
        guard let asset = NSDataAsset(name: "ticking"),
              let sound = NSSound(data: asset.data) else { return }
        sound.volume = useCustomVolume ? Float(customVolumeLevel) * 0.25 : 0.25
        sound.play()
    }

    /// Plays a copy of the sound, applying custom volume if enabled.
    /// Copying allows concurrent playback (e.g. preview + timer).
    private func play(_ sound: NSSound?) {
        guard let sound = sound?.copy() as? NSSound else { return }
        if useCustomVolume {
            sound.volume = Float(customVolumeLevel)
        }
        sound.play()
    }

    private func reloadStartSound() {
        startSound = Self.loadSound(startSoundName)
        play(startSound)
    }

    private func reloadEndSound() {
        endSound = Self.loadSound(endSoundName)
        play(endSound)
    }

    /// Loads a sound by name — bundled assets take priority over system sounds.
    private static func loadSound(_ name: String) -> NSSound? {
        if bundledSoundNames.contains(name),
           let asset = NSDataAsset(name: name.lowercased()) {
            return NSSound(data: asset.data)
        }
        let url = URL(fileURLWithPath: "/System/Library/Sounds/\(name).aiff")
        return NSSound(contentsOf: url, byReference: true)
    }
}
