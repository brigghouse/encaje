import Nucleo
import SwiftUI

/// Un rato entero: cuántas ganas hay, jugar, cuántas quedan y fuera.
struct RatoVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @Environment(\.scenePhase) private var fase
    @State private var paso = Paso.antes
    @State private var antes = 5
    @State private var despues = 5
    @State private var figuras = 0
    @State private var jugados = 0
    @State private var partida: Partida?

    enum Paso { case antes, jugar, despues, fin }
    private var total: Int { max(estado.segundos, 1) }
    private var acabado: Bool { jugados >= total }

    var body: some View {
        NavigationStack {
            Group {
                switch paso {
                case .antes:
                    GanasVista(titulo: "¿Cuántas ganas tienes de mirar el móvil?", boton: "Empezar", ganas: $antes) {
                        partida = estado.nuevaPartida(primera: true); paso = .jugar
                    }
                case .jugar:
                    if let p = Binding($partida) {
                        VStack(spacing: 0) {
                            ProgressView(value: Double(min(jugados, total)), total: Double(total))
                                .tint(Color.tinta).padding(.horizontal, 24)
                                .accessibilityLabel("Tiempo").accessibilityValue("\(min(jugados, total)) de \(total) segundos")
                            JuegoVista(partida: p, acabado: acabado, seguir: siguiente, terminar: acabar)
                        }
                    }
                case .despues:
                    GanasVista(titulo: "¿Y ahora, cuántas ganas te quedan?", boton: "Apuntar", ganas: $despues) {
                        estado.apuntar(antes: antes, despues: despues, figuras: figuras); paso = .fin; estado.enElFinal = true
                    }
                case .fin: FinVista(antes: antes, despues: despues, figuras: figuras) { cerrar() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.mesa.ignoresSafeArea())
            .foregroundStyle(Color.tinta)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if paso != .fin {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cerrar", systemImage: "xmark") { cerrar() }.accessibilityIdentifier("rato.cerrar")
                    }
                }
            }
        }
        // Solo cuenta el tiempo con la app delante.
        .task(id: paso == .jugar && fase == .active) {
            guard paso == .jugar, fase == .active else { return }
            while !Task.isCancelled, !acabado {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled { jugados += 1 }
            }
        }
        .onChange(of: partida?.completa) { _, si in if si == true { figuras += 1 } }
    }

    /// Se parte de lo que se dijo antes: si no se mueve la barra, el resultado es «siguen igual».
    private func acabar() { despues = antes; paso = .despues }
    private func siguiente() { partida = estado.nuevaPartida(primera: false) }
}

private struct GanasVista: View {
    let titulo: String, boton: String
    @Binding var ganas: Int
    let seguir: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    Text(titulo).font(.titulo(.largeTitle)).accessibilityAddTraits(.isHeader)
                    Text("\(ganas)").font(.system(size: 120, weight: .semibold, design: .serif)).monospacedDigit()
                        .contentTransition(.numericText()).frame(maxWidth: .infinity).accessibilityHidden(true)
                    VStack(spacing: 8) {
                        Slider(value: Binding(get: { Double(ganas) }, set: { v in withAnimation(.snappy) { ganas = Int(v.rounded()) } }), in: 0...10, step: 1)
                            .accessibilityLabel("Ganas").accessibilityValue("\(ganas) de 10").accessibilityIdentifier("ganas.barra")
                        HStack { Text("Ninguna"); Spacer(); Text("Muchísimas") }.font(.subheadline).foregroundStyle(Color.suave)
                    }
                }
                .padding(24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .sensoryFeedback(.selection, trigger: ganas)
            Button(boton, action: seguir).buttonStyle(BotonLleno()).padding(24).accessibilityIdentifier("ganas.seguir")
        }
    }
}

private struct FinVista: View {
    let antes: Int, despues: Int, figuras: Int
    let cerrar: () -> Void
    private var frase: String {
        if despues < antes { "Han bajado" } else if despues == antes { "Siguen igual" } else { "Han subido" }
    }
    private var detalle: String {
        despues < antes ? "Buen momento para dejar el móvil en la mesa y hacer otra cosa."
            : "Pasa a veces. Las ganas suelen ir y venir: prueba a dejar el móvil en otra habitación un rato."
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(frase).font(.titulo(.largeTitle)).accessibilityAddTraits(.isHeader)
                    HStack(spacing: 16) {
                        Text("\(antes)"); Image(systemName: "arrow.right").font(.title2); Text("\(despues)")
                    }
                    .font(.system(size: 88, weight: .semibold, design: .serif)).monospacedDigit().minimumScaleFactor(0.5)
                    .accessibilityElement(children: .ignore).accessibilityLabel("De \(antes) a \(despues)").accessibilityIdentifier("fin.cifras")
                    Text(detalle).font(.title3)
                    if figuras > 0 { Text(figuras == 1 ? "Has completado 1 figura." : "Has completado \(figuras) figuras.").foregroundStyle(Color.suave) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(24)
            }
            .scrollBounceBehavior(.basedOnSize)
            Button("Listo", action: cerrar).buttonStyle(BotonLleno()).padding(24).accessibilityIdentifier("fin.listo")
        }
    }
}
