import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = PlayerViewModel()
    @AppStorage("autoplayEnabled") private var autoplayEnabled = true
    @AppStorage("shuffleEnabled") private var shuffleEnabled = false

    var body: some View {
        VStack(spacing: 24) {
            YouTubeWebView(viewModel: viewModel)
                .aspectRatio(16 / 9, contentMode: .fit)
                .cornerRadius(12)

            VStack(spacing: 4) {
                Text(viewModel.currentSong.title)
                    .font(.title2.bold())
                Text(viewModel.currentSong.artist)
                    .foregroundStyle(.secondary)
                if !viewModel.isReady {
                    Text("播放器載入中…")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 32) {
                Button {
                    viewModel.previous()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 36))
                        .frame(width: 72, height: 72)
                }

                Button {
                    viewModel.togglePlayPause()
                } label: {
                    Image(systemName: viewModel.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 84))
                        .frame(width: 96, height: 96)
                }

                Button {
                    viewModel.next()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 36))
                        .frame(width: 72, height: 72)
                }
            }

            VStack(spacing: 12) {
                Toggle(isOn: $autoplayEnabled) {
                    Label("自動播放", systemImage: "play.circle")
                        .font(.title3)
                }
                Toggle(isOn: $shuffleEnabled) {
                    Label("隨機播放", systemImage: "shuffle")
                        .font(.title3)
                }
            }
            .padding(.horizontal, 8)

            List(Array(playlist.enumerated()), id: \.element.id) { index, song in
                Button {
                    viewModel.select(index: index)
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(song.title)
                            Text(song.artist)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if index == viewModel.currentIndex {
                            Image(systemName: "speaker.wave.2.fill")
                        }
                    }
                }
                .foregroundStyle(.primary)
            }
            .listStyle(.plain)
        }
        .padding()
        .onAppear {
            viewModel.autoplayEnabled = autoplayEnabled
            viewModel.shuffleEnabled = shuffleEnabled
        }
        .onChange(of: autoplayEnabled) { _, newValue in
            viewModel.autoplayEnabled = newValue
        }
        .onChange(of: shuffleEnabled) { _, newValue in
            viewModel.shuffleEnabled = newValue
        }
    }
}
