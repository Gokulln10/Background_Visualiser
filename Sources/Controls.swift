import SwiftUI

private extension Palette {
    var gradient: LinearGradient {
        let stops = colors.map { n in
            Color(red: Double(n >> 16)/255, green: Double((n >> 8) & 255)/255, blue: Double(n & 255)/255)
        }
        return LinearGradient(colors: stops, startPoint: .bottomLeading, endPoint: .topTrailing)
    }
}

private struct Glass: ViewModifier {
    var radius: CGFloat = 22
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content.background(Color(red: 0.058, green: 0.056, blue: 0.09).opacity(0.92), in: shape)
            .overlay(shape.strokeBorder(.white.opacity(0.16), lineWidth: 1))
            .shadow(color: .black.opacity(0.4), radius: 16, y: 8)
    }
}

private struct ControlStyle: ButtonStyle {
    @State private var hovered = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .background(.white.opacity(hovered ? 0.11 : 0), in: RoundedRectangle(cornerRadius: 13))
            .opacity(configuration.isPressed ? 0.65 : 1)
            .onHover { hovered = $0 }
    }
}

private struct Thumbnail: View {
    let scene: SceneStyle
    var body: some View {
        Image(nsImage: NSImage(named: "scene-\(scene.id)") ?? NSImage())
            .resizable().aspectRatio(contentMode: .fill)
    }
}

struct Controls: View {
    @ObservedObject var player: Player
    let pipeline: ScenePipeline
    @State private var browsingAmbient = false

    private func toggle(_ panel: Panel) {
        if panel == .scenes { browsingAmbient = player.scene.isAmbient }
        player.panel = player.panel == panel ? nil : panel
        player.interact()
    }

    var body: some View {
        ZStack {
            VisualCanvas(pipeline: pipeline, player: player).ignoresSafeArea()
                .onTapGesture { player.panel = nil; player.interact() }
            VStack(spacing: 0) {
                HStack(spacing: 7) {
                    Image(systemName: "waveform").font(.system(size: 19, weight: .bold))
                        .foregroundStyle(player.palette.gradient)
                    Text("Overtone").font(.system(size: 15, weight: .semibold))
                }
                .shadow(color: .black, radius: 4)
                .padding(.top, 17)
                .frame(maxWidth: .infinity)
                .background(LinearGradient(colors: [.black.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom))
                Spacer(minLength: 4)
                VStack(spacing: 10) {
                    if let notice = player.notice {
                        HStack(spacing: 14) {
                            Image(systemName: "speaker.badge.exclamationmark")
                            Text(notice).font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
                            Button("Settings") {
                                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                                    NSWorkspace.shared.open(url)
                                }
                            }.buttonStyle(.bordered)
                            Button { player.notice = nil; player.interact() } label: {
                                Image(systemName: "xmark").frame(width: 22, height: 22)
                            }
                        }.frame(width: 460).padding(14).modifier(Glass(radius: 16))
                    } else if let result = player.checkResult {
                        HStack(spacing: 12) {
                            Text(result)
                            Button(player.source == .off ? "Done" : "Cancel") { player.stop() }
                                .buttonStyle(.bordered)
                        }.padding(14).modifier(Glass(radius: 16))
                    } else if player.panel == .scenes {
                        scenes
                    } else if player.panel == .appearance {
                        appearance
                    }
                    bar
                }
                .buttonStyle(ControlStyle())
                .onHover { inside in player.hovering = inside; player.interact() }
                .padding(.bottom, 25)
            }
            .opacity(player.controls ? 1 : 0)
            .allowsHitTesting(player.controls)
            .animation(.easeOut(duration: 0.26), value: player.controls)
            .animation(.easeOut(duration: 0.16), value: player.panel)
        }
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var scenes: some View {
        VStack(spacing: 10) {
            Picker("Scene type", selection: $browsingAmbient) {
                Text("Reactive").tag(false)
                Text("Ambient").tag(true)
            }
            .pickerStyle(.segmented).labelsHidden()
            .frame(width: 250)
            ViewThatFits(in: .vertical) {
                sceneGrid(height: 76)
                sceneGrid(height: 54)
                sceneGrid(height: 40)
            }
            if browsingAmbient {
                Text("Plays without audio. Selecting a scene stops listening.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(13).modifier(Glass())
    }

    private func sceneGrid(height: CGFloat) -> some View {
        let options = browsingAmbient ? SceneStyle.ambient : SceneStyle.reactive
        let columns = 4
        return VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: options.count, by: columns)), id: \.self) { start in
                sceneRow(options.dropFirst(start).prefix(columns), height: height)
            }
        }
    }

    private func sceneRow(_ options: ArraySlice<SceneStyle>, height: CGFloat) -> some View {
        HStack(spacing: 8) {
            ForEach(options) { scene in
                Button { player.select(scene) } label: {
                    ZStack(alignment: .bottomLeading) {
                        Thumbnail(scene: scene).frame(width: 130, height: height).clipped()
                        LinearGradient(colors: [.clear,.black.opacity(0.88)], startPoint: .center, endPoint: .bottom)
                        HStack {
                            Text(scene.name).font(.system(size: 12, weight: .semibold))
                            Spacer()
                            if scene == player.scene { Image(systemName: "checkmark.circle.fill") }
                        }.padding(9)
                    }
                    .frame(width: 130, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                    .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(.white.opacity(scene == player.scene ? 0.97 : 0.15),
                                                                         lineWidth: scene == player.scene ? 2 : 1))
                }.help("\(scene.name)  (\(scene.shortcut.uppercased()))")
            }
        }
    }

    private var appearance: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Colour palette").fontWeight(.semibold)
                Spacer()
                Text(player.palette.name).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 8) {
                ForEach(Palette.all) { option in
                    let selected = option.id == player.palette.id
                    Button { player.palette = option } label: {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(option.gradient).frame(height: 32)
                            .overlay {
                                if selected {
                                    Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
                                        .frame(width: 20, height: 20)
                                        .background(.black.opacity(0.62), in: Circle())
                                }
                            }
                    }
                    .help(option.name).accessibilityLabel(option.name)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            Divider()
            if player.scene.isAmbient {
                setting("Animation speed", value: $player.ambientSpeed, range: 0.25...2,
                        help: "Change how quickly the ambient scene moves.")
            } else {
                setting("Sensitivity", value: $player.sensitivity, range: 0.25...2.5,
                        help: "Adjust how strongly the analyser picks up quieter sounds.")
                setting("Visual intensity", value: $player.intensity, range: 0.25...1.75,
                        help: "Change how far shapes move and how strongly colours and particles react.")
            }
        }
        .frame(width: 300).padding(20).modifier(Glass())
    }

    @ViewBuilder
    private func setting(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, help: String) -> some View {
        HStack {
            Text(title).fontWeight(.semibold)
            Spacer()
            Text("\(Int((value.wrappedValue*100).rounded()))%").monospacedDigit().foregroundStyle(.secondary)
        }
        Slider(value: value, in: range, step: 0.05)
            .tint(.white).accessibilityLabel(title).help(help)
    }

    private var separator: some View { Rectangle().fill(.white.opacity(0.15)).frame(width: 1, height: 24) }

    private var bar: some View {
        HStack(spacing: 8) {
            Button { toggle(.scenes) } label: {
                HStack(spacing: 10) {
                    Thumbnail(scene: player.scene).frame(width: 46, height: 30)
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                    Text(player.scene.name)
                    Image(systemName: player.panel == .scenes ? "chevron.down" : "chevron.up")
                        .font(.system(size: 10, weight: .bold)).opacity(0.65)
                }.padding(.horizontal, 9).frame(height: 40)
            }.help("Choose a reactive or ambient scene (arrow keys to cycle)")
            separator
            Button { toggle(.appearance) } label: {
                HStack(spacing: 9) {
                    Circle().fill(player.palette.gradient).frame(width: 19, height: 19)
                    Image(systemName: "slider.horizontal.3").font(.system(size: 16))
                }.padding(.horizontal, 10).frame(height: 40)
            }
            .help(player.scene.isAmbient ? "Colour and animation speed" : "Colour, sensitivity and intensity")
            .accessibilityLabel(player.scene.isAmbient ? "Colour and animation speed" : "Colour, sensitivity and intensity")
            separator
            if !player.scene.isAmbient && (player.source == .off || player.source == .preview) {
                Button { player.preview() } label: {
                    HStack(spacing: 7) {
                        Image(systemName: player.source == .preview ? "stop.fill" : "play.fill").font(.system(size: 11))
                        Text(player.source == .preview ? "End preview" : "Preview")
                    }.padding(.horizontal, 10).frame(height: 40)
                }.help("Preview reactions without sound (P)")
            }
            Button { player.togglePlayback() } label: {
                HStack(spacing: 8) {
                    if player.scene.isAmbient {
                        Image(systemName: player.source == .ambient ? "pause.fill" : "play.fill")
                        Text(player.source == .ambient ? "Pause" : "Resume")
                    } else if player.source == .listening {
                        Circle().fill(player.receiving ? .mint : .orange).frame(width: 8, height: 8)
                        Text(player.receiving ? "Listening" : "Waiting for audio")
                        Image(systemName: "stop.fill").font(.system(size: 11))
                    } else if player.source == .connecting {
                        Text("Cancel connection")
                    } else {
                        Image(systemName: "waveform").font(.system(size: 16, weight: .semibold))
                        Text("Start listening")
                    }
                }
                .foregroundStyle(player.source == .listening ? Color.white : Color.black)
                .padding(.horizontal, 16).frame(height: 38)
                .background(player.source == .listening ? Color.white.opacity(0.10) : .white, in: Capsule())
            }
            .help(player.scene.isAmbient ? "Pause or resume animation (Space)" :
                  (player.source == .listening ? "Stop listening (Space)" : "Listen to Mac audio (Space)"))
            Button { player.window?.toggleFullScreen(nil) } label: {
                Image(systemName: player.fullScreen ? "arrow.down.forward.and.arrow.up.backward" :
                        "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 16, weight: .medium)).frame(width: 36, height: 38)
            }.help("Toggle full screen (F)").accessibilityLabel("Toggle full screen")
        }
        .font(.system(size: 13, weight: .semibold))
        .padding(9).modifier(Glass(radius: 24))
    }
}
