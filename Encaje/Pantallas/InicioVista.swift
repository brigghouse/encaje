import Charts
import Nucleo
import SwiftUI

struct InicioVista: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        @Bindable var estado = estado
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("¿Te pide el cuerpo mirar el móvil?").font(.titulo(.largeTitle)).accessibilityAddTraits(.isHeader)
                        Text("Encaja piezas unos minutos y mira si se te pasa.").font(.title3).foregroundStyle(Color.suave)
                    }
                    Button("Encajar \(estado.registro.minutos) minutos") { estado.empezar() }
                        .buttonStyle(BotonLleno()).accessibilityIdentifier("inicio.empezar")
                    if let m = estado.registro.medias { MediasVista(antes: m.antes, despues: m.despues, ratos: estado.registro.ratos) }
                    NavigationLink { PorQueVista() } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Por qué un puzle").font(.titulo(.title3))
                                Text("Lo que se ha estudiado y lo que no se sabe").font(.subheadline).foregroundStyle(Color.suave)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Color.suave)
                        }
                        .multilineTextAlignment(.leading)
                        .padding(.vertical, 16)
                        .overlay(alignment: .top) { Color.hueco.frame(height: 1) }
                        .overlay(alignment: .bottom) { Color.hueco.frame(height: 1) }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("inicio.porque")
                }
                .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 32)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.mesa.ignoresSafeArea())
            .foregroundStyle(Color.tinta)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ajustes", systemImage: "gearshape") { estado.ajustes = true }.accessibilityIdentifier("inicio.ajustes")
                }
            }
            .sheet(isPresented: $estado.ajustes, onDismiss: estado.ajustesCerrados) { AjustesVista() }
        }
    }
}

private struct MediasVista: View {
    let antes: Double, despues: Double
    let ratos: [Rato]
    private func n(_ d: Double) -> String { d.formatted(.number.precision(.fractionLength(0...1))) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Tus ganas, de media").font(.titulo(.title3)).accessibilityAddTraits(.isHeader)
            HStack(alignment: .firstTextBaseline, spacing: 28) {
                cifra("Antes", antes); cifra("Después", despues)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Antes \(n(antes)) de 10. Después \(n(despues)) de 10.")
            .accessibilityIdentifier("inicio.medias")
            Chart(Array(ratos.suffix(14).enumerated()), id: \.offset) { i, r in
                RuleMark(x: .value("Rato", i), yStart: .value("Antes", r.antes), yEnd: .value("Después", r.despues))
                    .lineStyle(StrokeStyle(lineWidth: 3)).foregroundStyle(Color.hueco)
                PointMark(x: .value("Rato", i), y: .value("Antes", r.antes)).foregroundStyle(Color.barros[0]).symbolSize(70)
                PointMark(x: .value("Rato", i), y: .value("Después", r.despues)).foregroundStyle(Color.barros[2]).symbol(.square).symbolSize(70)
            }
            .chartYScale(domain: 0...10).chartXAxis(.hidden)
            .chartYAxis { AxisMarks(values: [0, 5, 10]) }
            .chartXScale(domain: -0.5...(Double(max(min(ratos.count, 14), 6)) - 0.5))
            .frame(height: 130)
            .accessibilityHidden(true)
            Text("Lo que apuntas tú, sin comparar con no hacer nada. A veces las ganas bajan solas.").font(.footnote).foregroundStyle(Color.suave)
        }
    }
    private func cifra(_ t: String, _ v: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                if t == "Antes" { Circle().fill(Color.barros[0]).frame(width: 10, height: 10) } else { Rectangle().fill(Color.barros[2]).frame(width: 10, height: 10) }
                Text(t).font(.subheadline).foregroundStyle(Color.suave)
            }
            Text(n(v)).font(.titulo(.largeTitle)).monospacedDigit()
        }
    }
}
