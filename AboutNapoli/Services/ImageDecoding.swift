import Foundation

/// Coda per decodificare le foto (HEIC) fuori dai thread di Swift Concurrency.
///
/// Il decodificatore HEVC, mentre lavora, aspetta altri thread con un semaforo. Se tante decodifiche
/// partono insieme sul pool cooperativo (pochi thread, che non aumentano) lo occupano tutto e si
/// bloccano a vicenda: succedeva con le miniature di un itinerario lungo, che restavano icone per sempre.
/// Questa coda usa thread propri, al massimo tre decodifiche per volta.
enum ImageDecoding {
    private static let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "ImageDecoding"
        queue.maxConcurrentOperationCount = 3
        queue.qualityOfService = .userInitiated
        return queue
    }()

    /// Esegue `work` sulla coda delle foto e ne restituisce il risultato.
    static func run<T: Sendable>(_ work: @escaping @Sendable () -> T) async -> T {
        await withCheckedContinuation { continuation in
            queue.addOperation { continuation.resume(returning: work()) }
        }
    }
}
