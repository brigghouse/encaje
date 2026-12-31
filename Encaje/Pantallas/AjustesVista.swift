import Nucleo
import SwiftUI

struct AjustesVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var preguntar = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Duración", selection: Binding(get: { estado.registro.minutos }, set: { estado.ponerMinutos($0) })) {
                        ForEach(Registro.duraciones, id: \.self) { Text("\($0) minutos") }
                    }
                } footer: { Text("En el estudio jugaron tres minutos.") }
                Section {
                    Text("Con la app Atajos puedes hacer que Encaje se abra cuando abras una red social: crea una automatización y elige la acción «Encajar un rato».")
                    Button("Abrir Atajos") { if let u = URL(string: "shortcuts://") { UIApplication.shared.open(u) } }
                } header: { Text("Con otras apps") }
                Section("Privacidad") { Text("Sin cuenta, sin anuncios y sin conexión. Lo que apuntas se queda en este iPhone.") }
                Section {
                    if let u = URL(string: "https://brigghouse.github.io/encaje/privacidad.html") { Link("Política de privacidad", destination: u) }
                    if let u = URL(string: "mailto:ian@brighousesec.com?subject=Encaje") { Link("Escribirnos", destination: u) }
                    Button("Borrar lo apuntado", role: .destructive) { preguntar = true }.accessibilityIdentifier("ajustes.borrar")
                }
            }
            .navigationTitle("Ajustes").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { cerrar() } } }
            .alert("¿Borrar todo?", isPresented: $preguntar) {
                Button("Borrar", role: .destructive) { estado.borrarTodo() }
                Button("Cancelar", role: .cancel) {}
            } message: { Text("Se borran los ratos apuntados y tus ajustes. No se puede deshacer.") }
        }
    }
}
