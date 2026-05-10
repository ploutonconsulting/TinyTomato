//
//  SoundsView.swift
//  TomatoBar
//
//  Created by Pierre Oosthuizen on 2026/04/24.
//

import SwiftUI

struct SoundsView: View {
    @EnvironmentObject var player: TBPlayer

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $player.startSoundEnabled) {
                    Text(NSLocalizedString("SoundsView.startSoundEnabled.label",
                                           comment: "Start sound label"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.toggleStyle(.switch).tint(.tbTomato)
                if player.startSoundEnabled {
                    Picker(NSLocalizedString("SoundsView.startSoundName.label",
                                             comment: "Start sound picker label"),
                           selection: $player.startSoundName) {
                        ForEach(bundledSoundNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                        Divider()
                        ForEach(systemSoundNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                }
                Toggle(isOn: $player.endSoundEnabled) {
                    Text(NSLocalizedString("SoundsView.endSoundEnabled.label",
                                           comment: "End sound label"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.toggleStyle(.switch).tint(.tbTomato)
                if player.endSoundEnabled {
                    Picker(NSLocalizedString("SoundsView.endSoundName.label",
                                             comment: "End sound picker label"),
                           selection: $player.endSoundName) {
                        ForEach(bundledSoundNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                        Divider()
                        ForEach(systemSoundNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                }
            } header: {
                groupHeader("Sound")
            }

            Section {
                Toggle(isOn: $player.useCustomVolume) {
                    Text(NSLocalizedString("SoundsView.useCustomVolume.label",
                                           comment: "Custom volume label"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.toggleStyle(.switch).tint(.tbTomato)
                if player.useCustomVolume {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(NSLocalizedString("SoundsView.customVolumeLevel.label",
                                               comment: "Volume label"))
                        Slider(value: $player.customVolumeLevel, in: 0.0 ... 1.0) { editing in
                            if !editing { player.playStart() }
                        }
                        .tint(.tbTomato)
                        HStack {
                            Text(NSLocalizedString("Quiet", comment: ""))
                            Spacer()
                            Text(NSLocalizedString("Loud", comment: ""))
                        }
                        .font(.system(size: 10))
                        .foregroundColor(.tbLabelSub)
                    }
                }
            } header: {
                groupHeader("Volume")
            }
        }
        .formStyle(.grouped)
    }

    private func groupHeader(_ titleKey: String) -> some View {
        Text(NSLocalizedString(titleKey, comment: ""))
            .textCase(.uppercase)
            .font(.system(size: 11, weight: .medium))
            .tracking(0.4)
            .foregroundColor(.tbLabelSub)
    }
}
