import AppIntents

struct EmpezarRato: AppIntent {
    static let title: LocalizedStringResource = "Encajar un rato"
    static let description = IntentDescription("Abre Encaje para jugar unos minutos.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    @MainActor
    func perform() async throws -> some IntentResult {
        Estado.compartido.jugando = true
        return .result()
    }
}

struct AtajosDeEncaje: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: EmpezarRato(), phrases: ["Un rato de \(.applicationName)", "Jugar a \(.applicationName)"],
                    shortTitle: "Encajar un rato", systemImageName: "square.grid.2x2")
    }
}
