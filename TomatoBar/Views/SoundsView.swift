//
//  SoundsView.swift
//  TomatoBar
//
//  Created by Pierre Oosthuizen on 2026/04/24.
//

import SwiftUI

/// Design C "Sound" panel — two grouped panels (`SOUND` and `VOLUME`).
/// On-start/on-end rows expand into indented sub-rows that host a play
/// button, a decorative bar viz, and the sound popup. The volume slider
/// sub-row only appears when the user has opted into custom volume.
struct SoundsView: View {
    @EnvironmentObject var player: TBPlayer
    @EnvironmentObject var timer: TBTimer
    @Environment(\.tbPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            soundGroup
            volumeGroup
        }
    }

    // MARK: Sound group

    private var soundGroup: some View {
        VStack(alignment: .leading, spacing: 8) {
            groupLabel("Sound")
            VStack(spacing: 0) {
                soundRow(labelKey: "SoundsView.startSoundEnabled.label",
                         enabled: $player.startSoundEnabled,
                         soundName: $player.startSoundName,
                         accent: palette.tomato,
                         play: player.playStart)
                divider
                soundRow(labelKey: "SoundsView.endSoundEnabled.label",
                         enabled: $player.endSoundEnabled,
                         soundName: $player.endSoundName,
                         accent: palette.green,
                         play: player.playEnd)
                divider
                tickRow
            }
            .background(
                RoundedRectangle(cornerRadius: 8).fill(palette.panel2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1)
            )
        }
    }

    private func soundRow(labelKey: String,
                          enabled: Binding<Bool>,
                          soundName: Binding<String>,
                          accent: Color,
                          play: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(NSLocalizedString(labelKey, comment: ""))
                    .font(.system(size: 12))
                Spacer()
                CToggle(isOn: enabled, accent: accent)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            if enabled.wrappedValue {
                soundSubRow(soundName: soundName, accent: accent, play: play)
                    .padding(.leading, 26)
                    .padding(.trailing, 14)
                    .padding(.bottom, 10)
            }
        }
    }

    private func soundSubRow(soundName: Binding<String>,
                             accent: Color,
                             play: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Button(action: play) {
                ZStack {
                    Circle().fill(accent)
                        .shadow(color: accent.opacity(0.4), radius: 6)
                    Image(systemName: "play.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(palette.knobInk)
                }
                .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            waveform(accent: accent)
            Spacer()
            soundPopup(selection: soundName, accent: accent)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 6).fill(palette.softWell)
        )
    }

    private func waveform(accent: Color) -> some View {
        HStack(spacing: 1.5) {
            ForEach(0 ..< 24, id: \.self) { idx in
                let height = CGFloat([4, 7, 10, 14, 18, 12, 8, 16][idx % 8])
                Capsule().fill(accent.opacity(0.6))
                    .frame(width: 2, height: height)
            }
        }
    }

    private func soundPopup(selection: Binding<String>, accent: Color) -> some View {
        Picker("", selection: selection) {
            ForEach(bundledSoundNames, id: \.self) { Text($0).tag($0) }
            Divider()
            ForEach(systemSoundNames, id: \.self) { Text($0).tag($0) }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .tint(accent)
        .frame(minWidth: 150)
    }

    private var tickRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(NSLocalizedString("TickDuringWork.label", comment: ""))
                    .font(.system(size: 12))
                Text(NSLocalizedString("TickDuringWork.help", comment: ""))
                    .font(.system(size: 10))
                    .foregroundColor(palette.dim)
            }
            Spacer()
            CToggle(isOn: $timer.tickDuringWork)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: Volume group

    private var volumeGroup: some View {
        VStack(alignment: .leading, spacing: 8) {
            groupLabel("Volume")
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NSLocalizedString("SoundsView.useCustomVolume.label", comment: ""))
                            .font(.system(size: 12))
                        Text(NSLocalizedString("Volume.custom.hint", comment: ""))
                            .font(.system(size: 10))
                            .foregroundColor(palette.dim)
                    }
                    Spacer()
                    CToggle(isOn: $player.useCustomVolume)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                if player.useCustomVolume {
                    volumeSubRow
                        .padding(.leading, 14)
                        .padding(.trailing, 14)
                        .padding(.bottom, 10)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 8).fill(palette.panel2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1)
            )
        }
    }

    private var volumeSubRow: some View {
        HStack(spacing: 12) {
            Text(NSLocalizedString("Quiet", comment: ""))
                .font(.system(size: 10))
                .foregroundColor(palette.dim2)
            Slider(value: $player.customVolumeLevel, in: 0.0 ... 1.0) { editing in
                if !editing { player.playStart() }
            }
            .tint(palette.tomato)
            Text(NSLocalizedString("Loud", comment: ""))
                .font(.system(size: 10))
                .foregroundColor(palette.dim2)
            Text("\(Int(player.customVolumeLevel * 100))%")
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(palette.text)
                .frame(width: 36, alignment: .trailing)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 6).fill(palette.softWell)
        )
    }

    // MARK: Helpers

    private func groupLabel(_ key: String) -> some View {
        Text(NSLocalizedString(key, comment: ""))
            .font(.system(size: 10, weight: .medium))
            .tracking(1.5)
            .textCase(.uppercase)
            .foregroundColor(palette.dim2)
    }

    private var divider: some View {
        Rectangle().fill(palette.border2).frame(height: 1)
    }
}
