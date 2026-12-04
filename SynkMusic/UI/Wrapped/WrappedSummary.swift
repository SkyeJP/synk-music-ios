import SwiftUI
import UIKit

/// The last slide: the year on one card. It stays until the story is closed.
struct WrappedSummarySlide: View {
    let data: WrappedData

    var body: some View {
        VStack(spacing: 0) {
            WrappedSummaryCard(data: data)
                .allowsHitTesting(false)
                .wrappedReveal(0.05, y: 24)
            if data.sources.lastfmPlays > 0 {
                Text("Includes your Last.fm scrobbles from before you joined SYNK.")
                    .font(sans: 12, 500)
                    .foregroundStyle(Color.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct WrappedSummaryCard: View {
    let data: WrappedData

    var body: some View {
        let artists = data.topArtists.prefix(5).map { $0.name }
        let songs = data.topSongs.prefix(5).map { $0.name }
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "SYNK Wrapped \(data.year)".uppercased())
                .font(sans: 12, 700)
                .tracking(3)
                .foregroundStyle(Color.white.opacity(0.7))
            Text(data.displayName)
                .font(display: 30, 800)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.top, 4)
            HStack(alignment: .top, spacing: 16) {
                stat(WrappedFormat.n(data.minutes), "Minutes")
                if let age = data.listeningAge?.age {
                    stat(String(age), "Listening age")
                } else {
                    stat(WrappedFormat.n(data.uniqueTracks), "Songs")
                }
            }
            .padding(.top, 18)
            if !artists.isEmpty || !songs.isEmpty {
                HStack(alignment: .top, spacing: 16) {
                    if !artists.isEmpty { ranked("Top artists", artists) }
                    if !songs.isEmpty { ranked("Top songs", songs) }
                }
                .padding(.top, 20)
            }
            if let g = data.topGenre {
                label("Top genre").padding(.top, 20)
                Text(g)
                    .font(display: 22, 800)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.top, 4)
            }
        }
        .foregroundStyle(Color.white)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.black.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
    }

    private func label(_ text: String) -> some View {
        Text(text.uppercased())
            .font(sans: 11, 700)
            .tracking(1.4)
            .foregroundStyle(Color.white.opacity(0.6))
    }

    private func stat(_ value: String, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(display: 38, 800)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            label(name)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func ranked(_ title: String, _ names: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            label(title).padding(.bottom, 2)
            ForEach(Array(names.enumerated()), id: \.offset) { i, name in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(String(i + 1))
                        .font(sans: 13, 700)
                        .foregroundStyle(Color.white.opacity(0.5))
                        .frame(width: 12, alignment: .leading)
                    Text(name).font(sans: 15, 600).lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
