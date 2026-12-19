import Foundation

struct Song: Identifiable, Equatable {
    let videoID: String
    let title: String
    let artist: String
    var id: String { videoID }
}

/// 歌單：之後擴充到 155 首只要往這個陣列加。
let playlist: [Song] = [
    Song(videoID: "tRwHpyOq4P4", title: "オトノケ", artist: "Creepy Nuts"),
    Song(videoID: "LmZD-TU96q4", title: "IRIS OUT", artist: "米津玄師"),
    Song(videoID: "Y4nEEZwckuU", title: "群青", artist: "YOASOBI"),
]
