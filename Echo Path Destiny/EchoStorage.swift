import Foundation

protocol EchoStateStoring {
    func load() async throws -> EchoAppState
    func save(_ state: EchoAppState) async throws
}

final class JSONEchoStateStore: EchoStateStoring {
    private let fileURL: URL

    init(fileManager: FileManager = .default) {
        let directory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
        self.fileURL = (directory ?? URL(fileURLWithPath: NSTemporaryDirectory()))
            .appendingPathComponent("echo_path_state.json")
    }

    func load() async throws -> EchoAppState {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return EchoAppState()
        }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder.echo.decode(EchoAppState.self, from: data)
    }

    func save(_ state: EchoAppState) async throws {
        let data = try JSONEncoder.echo.encode(state)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
    }
}

private extension JSONEncoder {
    static var echo: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var echo: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
