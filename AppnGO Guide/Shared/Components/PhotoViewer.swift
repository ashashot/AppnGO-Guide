import SwiftUI
import Kingfisher

struct PhotoViewerHost: View {
    let urls: [URL]
    let initialIndex: Int
     @State private var index: Int

    init(urls: [URL], initialIndex: Int) {
        self.urls = urls
        self.initialIndex = initialIndex
         _index = State(initialValue: initialIndex)
     }

    var body: some View {
        PhotoViewer(urls: urls, selectedIndex: $index)
     }
}

struct PhotoViewer: View {
    let urls: [URL]
     @Binding var selectedIndex: Int
     @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            TabView(selection: $selectedIndex) {
                ForEach(Array(urls.enumerated()), id: \.offset) { index, url in
                    KFImage.url(url)
                         .placeholder {
                            ProgressView().tint(.white)
                         }
                         .resizable()
                         .scaledToFit()
                         .tag(index)
                 }
             }
             .tabViewStyle(.page(indexDisplayMode: urls.count > 1 ? .automatic : .never))
             .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                dismiss()
             } label: {
                Image(systemName: "xmark.circle.fill")
                     .symbolRenderingMode(.palette)
                     .foregroundStyle(.white, .black.opacity(0.4))
                     .font(.title)
             }
             .padding()
         }
     }
}
