import SwiftUI
import PhotosUI

/// What is already known when adding photos: the place (from its page) and the day (from a memory).
struct MemoryPreset: Equatable {
    var subject: MemorySubject? = nil
    var day: Date? = nil
}

/// Photos chosen in the picker, waiting to be copied into the app.
struct MemoryImportSession: Identifiable {
    let id = UUID()
    let items: [PhotosPickerItem]
    let preset: MemoryPreset
}

extension View {
    /// The system photo picker (it does not ask for library permission), then the "Nuovo ricordo" sheet.
    /// `onSaved` receives the memory just created and how many photos it has.
    func addMemoryFlow(
        isPresented: Binding<Bool>,
        preset: MemoryPreset = MemoryPreset(),
        onSaved: ((MemoryAlbumKey, Int) -> Void)? = nil
    ) -> some View {
        modifier(AddMemoryFlow(isPresented: isPresented, preset: preset, onSaved: onSaved))
    }
}

/// Presents the picker and, once photos are chosen, the "Nuovo ricordo" sheet.
private struct AddMemoryFlow: ViewModifier {
    @Binding var isPresented: Bool
    let preset: MemoryPreset
    let onSaved: ((MemoryAlbumKey, Int) -> Void)?

    @State private var selection: [PhotosPickerItem] = []
    @State private var session: MemoryImportSession?

    /// Photos per batch: enough for an outing, without filling the phone at once.
    static let maxSelection = 30

    func body(content: Content) -> some View {
        content
            .photosPicker(
                isPresented: $isPresented,
                selection: $selection,
                maxSelectionCount: Self.maxSelection,
                selectionBehavior: .ordered,
                matching: .images,
                preferredItemEncoding: .current
            )
            .onChange(of: selection) { _, items in
                guard !items.isEmpty else { return }
                session = MemoryImportSession(items: items, preset: preset)
                selection = []
            }
            .sheet(item: $session) { session in
                NewMemorySheet(session: session, onSaved: onSaved)
            }
    }
}
