import SwiftUI

struct PorQueVista: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Por qué un puzle").font(.titulo(.largeTitle)).accessibilityAddTraits(.isHeader)
                parte("Las ganas se alimentan de imágenes",
                      "Cuando te apetece algo, sueles imaginártelo. Una teoría sobre el deseo dice que esas imágenes lo mantienen vivo y lo hacen crecer.",
                      "Kavanagh, Andrade y May, Psychological Review, 2005", "https://eprints.whiterose.ac.uk/id/eprint/509/")
                parte("Girar piezas compite con imaginar",
                      "La idea es que imaginar y girar piezas en la cabeza usan la misma memoria, que es pequeña. No está claro que lo visual sea la clave: en uno de sus experimentos, el juego de bloques no ganó a recordar números ni a contar.",
                      "Skorka-Brown, tesis, Universidad de Plymouth, 2015", "https://pearl.plymouth.ac.uk/psy-theses/124")
                parte("Se ha probado fuera del laboratorio",
                      "Durante una semana, 31 estudiantes apuntaron sus antojos: comida, bebida, tabaco y otras actividades. A quince les tocó jugar tres minutos a un juego de encajar bloques. Después decían tener unos 14 puntos menos de ganas, en una escala de 100.",
                      "Skorka-Brown, Andrade, Whalley y May, Addictive Behaviors, 2015", "https://pearl.plymouth.ac.uk/psy-research/49")
                VStack(alignment: .leading, spacing: 10) {
                    Text("Lo que no se sabe").font(.titulo(.title2)).accessibilityAddTraits(.isHeader)
                    Text("Bajaron las ganas de ese momento, pero no cuántas veces tenían un antojo ni cuántas acababan cediendo.")
                    Text("Es un estudio pequeño, las ganas las decía cada uno y el otro grupo no las puntuó dos veces: parte de la bajada pudo venir sola. No se centró en las redes sociales ni usó esta app.")
                    Text("Por eso la app te pregunta antes y después: lo que cuenta es si a ti te sirve.")
                }
                Text("Encaje es un juego, no un tratamiento. Si el móvil, una sustancia o cualquier otra cosa te está haciendo daño, habla con tu médico.")
                    .font(.footnote).foregroundStyle(Color.suave)
            }
            .padding(24).frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.mesa.ignoresSafeArea()).foregroundStyle(Color.tinta)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func parte(_ t: String, _ x: String, _ fuente: String, _ url: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t).font(.titulo(.title2)).accessibilityAddTraits(.isHeader)
            Text(x)
            if let u = URL(string: url) {
                Link(destination: u) { Text(fuente).underline().multilineTextAlignment(.leading) }.font(.footnote)
            }
        }
    }
}
