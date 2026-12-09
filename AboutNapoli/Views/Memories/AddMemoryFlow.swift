import SwiftUI
import PhotosUI

/// Cosa si sa già quando si aggiungono foto: il posto (dalla sua scheda) e il giorno (da un ricordo).
struct MemoryPreset: Equatable {
    var subject: MemorySubject? = nil
    var day: Date? = nil
}

/// Foto scelte nel selettore, in attesa di essere copiate nell'app.
struct MemoryImportSession: Identifiable {
    let id = UUID()
    let items: [PhotosPickerItem]
    let preset: MemoryPreset
}

extension View {
    /// Selettore delle foto di sistema (non chiede il permesso alla libreria) e poi il foglio "Nuovo ricordo".
    /// `onSaved` riceve il ricordo appena creato e quante foto contiene.
    func addMemoryFlow(
        isPresented: Binding<Bool>,
        preset: MemoryPreset = MemoryPreset(),
        onSaved: ((MemoryAlbumKey, Int) -> Void)? = nil
    ) -> some View {
        modifier(AddMemoryFlow(isPresented: isPresented, preset: preset, onSaved: onSaved))
    }
}

private struct AddMemoryFlow: ViewModifier {
    @Binding var isPresented: Bool
    let preset: MemoryPreset
    let onSaved: ((MemoryAlbumKey, Int) -> Void)?

    @State private var selection: [PhotosPickerItem] = []
    @State private var session: MemoryImportSession?

    /// Foto per volta: abbastanza per un'uscita, senza riempire il telefono in un colpo.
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
