import SwiftData
import SwiftUI

struct TapeLibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \MemoryTape.createdAt, order: .reverse) private var tapes: [MemoryTape]
    @State private var creating = false
    @State private var selectedTape: MemoryTape?
    @State private var deletingTape: MemoryTape?
    private let files = LocalFileStore()

    var body: some View {
        NavigationStack {
            ZStack {
                CatsetteColor.cream.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        if tapes.isEmpty { emptyState }
                        else { shelf }
                    }.padding(20)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $creating) { CreateTapeView() }
            .navigationDestination(item: $selectedTape) { TapeDetailView(tape: $0) }
            .confirmationDialog("이 기억 테이프를 지울까요?", isPresented: Binding(get: { deletingTape != nil }, set: { if !$0 { deletingTape = nil } }), titleVisibility: .visible) {
                Button("테이프 삭제", role: .destructive) { deleteSelected() }
                Button("취소", role: .cancel) { deletingTape = nil }
            } message: { Text("사진과 목소리도 이 기기에서 함께 삭제돼요.") }
        }
        .tint(CatsetteColor.coral)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("CATSETTE").font(.system(size: 34, weight: .black, design: .rounded)).tracking(2)
                Spacer()
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-CATSETTE_USE_MOCK") {
                    Text("MOCK").font(.caption2.bold()).padding(.horizontal, 8).padding(.vertical, 4).background(CatsetteColor.mustard, in: Capsule())
                }
                #endif
            }
            Text("사진 한 장, 목소리 한 조각.").font(.title3.weight(.medium)).foregroundStyle(CatsetteColor.ink.opacity(0.68))
            Button { creating = true } label: { Label("새 기억 테이프", systemImage: "plus.circle.fill") }.buttonStyle(CatsetteButtonStyle()).padding(.top, 12)
        }.foregroundStyle(CatsetteColor.ink)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            CatMascotView(state: .sleeping)
            Text("아직 선반이 조용해요").font(.title3.bold())
            Text("사진 한 장을 고르고 그날의 목소리를 들려주세요.\n첫 번째 카세트를 함께 만들어요.").multilineTextAlignment(.center).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding(.vertical, 54)
    }

    private var shelf: some View {
        LazyVStack(spacing: 18) {
            ForEach(tapes) { tape in
                Button { selectedTape = tape } label: {
                    CassetteView(title: tape.title, image: UIImage(contentsOfFile: files.url(for: tape.photoFilename).path()), seed: tape.cassetteSeed)
                }
                .buttonStyle(.plain)
                .contextMenu { Button("삭제", role: .destructive) { deletingTape = tape } }
            }
        }
    }

    private func deleteSelected() {
        guard let deletingTape else { return }
        try? MemoryRepository(files: files).delete(deletingTape, from: context)
        self.deletingTape = nil
    }
}
