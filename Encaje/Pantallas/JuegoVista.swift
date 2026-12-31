import Nucleo
import SwiftUI

/// Los cuadros de una pieza, unidos en una sola forma con las esquinas suaves.
struct Contorno: Shape {
    let celdas: [Celda]
    func path(in r: CGRect) -> Path {
        let ancho = CGFloat((celdas.map(\.x).max() ?? 0) + 1), l = r.width / ancho, m = l * 0.035
        let hay = Set(celdas)
        var p = Path()
        for c in celdas {
            let q = CGRect(x: CGFloat(c.x) * l, y: CGFloat(c.y) * l, width: l, height: l).insetBy(dx: m, dy: m)
            p = p.union(Path(roundedRect: q, cornerRadius: l * 0.2))
            // Puentes entre cuadros vecinos: tapan la junta y las esquinas interiores.
            if hay.contains(Celda(c.x + 1, c.y)) { p = p.union(Path(CGRect(x: q.midX, y: q.minY, width: l, height: q.height))) }
            if hay.contains(Celda(c.x, c.y + 1)) { p = p.union(Path(CGRect(x: q.minX, y: q.midY, width: q.width, height: l))) }
            // Cuatro cuadros en bloque dejan un hueco en el centro.
            if hay.contains(Celda(c.x + 1, c.y)), hay.contains(Celda(c.x, c.y + 1)), hay.contains(Celda(c.x + 1, c.y + 1)) {
                p = p.union(Path(CGRect(x: q.midX, y: q.midY, width: l, height: l)))
            }
        }
        return p
    }
}

struct JuegoVista: View {
    @Binding var partida: Partida
    let acabado: Bool
    let seguir: () -> Void
    let terminar: () -> Void

    @Environment(\.dynamicTypeSize) private var letra
    @Environment(\.accessibilityReduceMotion) private var quieto
    @Environment(\.scenePhase) private var escena
    /// iOS lo suelta también cuando corta el gesto (una llamada, el centro de control), sin avisar con `onEnded`.
    @GestureState private var dedo: Int?
    @State private var arrastre: (id: Int, punto: CGPoint)?
    @State private var toques = 0

    private var figura: Figura { partida.puzle.figura }
    private var piezas: [Pieza] { partida.puzle.piezas }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { g in
                let m = Medidas(g.size, figura, piezas.count)
                ZStack(alignment: .topLeading) {
                    Contorno(celdas: figura.celdas.sorted()).fill(Color.hueco)
                        .frame(width: m.lado * CGFloat(figura.ancho), height: m.lado * CGFloat(figura.alto))
                        .offset(x: m.origen.x, y: m.origen.y)
                        .accessibilityHidden(true)
                    ForEach(piezas) { p in pieza(p, m) }
                }
                .coordinateSpace(.named("mesa"))
            }
            pie.padding(.horizontal, 24).padding(.vertical, 16)
        }
        .onChange(of: dedo) { _, d in if d == nil { Task { devolver() } } }
        .onChange(of: escena) { _, e in if e != .active { devolver() } }
        .onChange(of: partida.completa) { _, si in if si { AccessibilityNotification.Announcement("\(figura.id), completa").post() } }
        .sensoryFeedback(.impact(weight: .medium), trigger: partida.puestas.count)
        .sensoryFeedback(.selection, trigger: toques)
        .sensoryFeedback(.success, trigger: partida.completa) { _, si in si }
    }

    @ViewBuilder private var pie: some View {
        if partida.completa {
            VStack(spacing: 10) {
                Text(figura.id).font(.titulo(.title)).accessibilityAddTraits(.isHeader).accessibilityIdentifier("juego.nombre")
                if acabado {
                    Button("Terminar", action: terminar).buttonStyle(BotonLleno()).accessibilityIdentifier("juego.terminar")
                } else {
                    Button("Otra figura", action: seguir).buttonStyle(BotonLleno()).accessibilityIdentifier("juego.otra")
                }
            }
        } else {
            VStack(spacing: 10) {
            // La ayuda guarda siempre su sitio: al desaparecer no se mueve el tablero.
            Text("Arrastra las piezas. Un toque las gira.").font(.subheadline).foregroundStyle(Color.suave)
                .multilineTextAlignment(.center).dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .opacity(partida.puestas.isEmpty && !acabado ? 1 : 0).accessibilityHidden(!partida.puestas.isEmpty)
            // Con letra grande no caben al lado.
            let fila = letra.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
            fila {
                Button("Pista") { mover { _ = partida.pista() } }.buttonStyle(BotonLleno(principal: false)).accessibilityIdentifier("juego.pista")
                if acabado { Button("Terminar", action: terminar).buttonStyle(BotonLleno()).accessibilityIdentifier("juego.terminar") }
            }
            }
        }
    }

    /// La pieza que se quedó en el aire vuelve a la mesa: si no, bloquearía a las demás.
    private func devolver() { if arrastre != nil { mover { arrastre = nil } } }
    private func mover(_ f: () -> Void) { if quieto { f() } else { withAnimation(.snappy(duration: 0.25), f) } }

    private func centro(_ p: Pieza, _ m: Medidas, _ t: CGSize) -> CGPoint {
        // En la mano va por encima del dedo, para que se vea dónde cae.
        if let a = arrastre, a.id == p.id { return CGPoint(x: a.punto.x, y: a.punto.y - t.height / 2 - 28) }
        guard let o = partida.puestas[p.id] else { return m.hueco(p.id) }
        let x: CGFloat = m.origen.x + CGFloat(o.x) * m.lado + t.width / 2
        let y: CGFloat = m.origen.y + CGFloat(o.y) * m.lado + t.height / 2
        return CGPoint(x: x, y: y)
    }

    private func pieza(_ p: Pieza, _ m: Medidas) -> some View {
        let f = partida.forma(p.id)
        let enMano = arrastre?.id == p.id
        let puesta = partida.puestas[p.id] != nil
        let l: CGFloat = enMano || puesta ? m.lado : m.ladoMesa
        let t = CGSize(width: l * CGFloat(f.ancho), height: l * CGFloat(f.alto))
        let nombre = "Pieza \(p.id + 1), \(f.celdas.count) cuadros, " + (puesta ? "puesta" : "en la mesa")
        return PiezaVista(forma: f, color: Color.barros[p.id % Color.barros.count], medida: t, enMano: enMano)
            .position(centro(p, m, t))
            .zIndex(enMano ? 2 : (puesta ? 0 : 1))
            .onTapGesture { tocar(p.id, puesta) }
            .gesture(arrastrar(p.id, f, m))
            .accessibilityElement()
            .accessibilityLabel(nombre)
            .accessibilityValue("\(f.ancho) de ancho, \(f.alto) de alto")
            .accessibilityHint(puesta ? "Un toque la devuelve a la mesa" : "Un toque la gira")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("pieza.\(p.id)")
            .accessibilityAction(named: "Colocar en su sitio") { partida.pista(p.id) }
    }

    private func tocar(_ id: Int, _ puesta: Bool) {
        guard !partida.completa else { return }
        toques += 1
        mover { if puesta { partida.quitar(id) } else { partida.girar(id) } }
    }

    private func arrastrar(_ id: Int, _ f: Forma, _ m: Medidas) -> some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .named("mesa"))
            .updating($dedo) { _, d, _ in d = id }
            .onChanged { v in
                if arrastre?.id == id { arrastre = (id, v.location); return }
                guard !partida.completa, arrastre == nil else { return }
                mover { partida.quitar(id); arrastre = (id, v.location) }
            }
            .onEnded { v in
                guard arrastre?.id == id else { return }
                let ancho: CGFloat = m.lado * CGFloat(f.ancho), alto: CGFloat = m.lado * CGFloat(f.alto)
                let x: CGFloat = (v.location.x - ancho / 2 - m.origen.x) / m.lado
                let y: CGFloat = (v.location.y - alto - 28 - m.origen.y) / m.lado
                mover { soltar(id, x, y); arrastre = nil }
            }
    }

    /// Prueba el cuadro más cercano y, si no cabe, los de alrededor a menos de un cuadro de distancia.
    private func soltar(_ id: Int, _ x: CGFloat, _ y: CGFloat) {
        var cerca: [(celda: Celda, lejos: CGFloat)] = []
        let cx = Int(x.rounded()), cy = Int(y.rounded())
        for i in (cx - 1)...(cx + 1) {
            for j in (cy - 1)...(cy + 1) {
                let d: CGFloat = hypot(CGFloat(i) - x, CGFloat(j) - y)
                if d < 0.9 { cerca.append((Celda(i, j), d)) }
            }
        }
        cerca.sort { $0.lejos < $1.lejos }
        for c in cerca where partida.poner(id, en: c.celda) { return }
    }
}

private struct PiezaVista: View {
    let forma: Forma
    let color: Color
    let medida: CGSize
    let enMano: Bool

    var body: some View {
        // Aunque la pieza sea pequeña, el dedo tiene al menos 48 puntos.
        let aire: CGFloat = max(0, (48 - min(medida.width, medida.height)) / 2)
        Contorno(celdas: forma.celdas)
            .fill(color)
            .frame(width: medida.width, height: medida.height)
            .shadow(color: .black.opacity(enMano ? 0.3 : 0), radius: 10, y: 6)
            .padding(aire)
            .contentShape(.rect)
    }
}

/// Dónde va cada cosa: el dibujo arriba y las piezas sueltas debajo, en filas.
private struct Medidas {
    let lado: CGFloat, ladoMesa: CGFloat, origen: CGPoint
    private let columnas: Int, paso: CGSize, techo: CGFloat

    init(_ t: CGSize, _ f: Figura, _ n: Int) {
        let arriba = t.height * 0.56
        lado = max(1, min((t.width - 48) / CGFloat(max(f.ancho, 6)), (arriba - 32) / CGFloat(f.alto)))
        origen = CGPoint(x: (t.width - lado * CGFloat(f.ancho)) / 2, y: 16 + (arriba - 32 - lado * CGFloat(f.alto)) / 2)
        columnas = n <= 4 ? 2 : (n <= 6 ? 3 : 4)
        let filas = max(1, (n + columnas - 1) / columnas)
        techo = arriba
        paso = CGSize(width: (t.width - 24) / CGFloat(columnas), height: (t.height - arriba - 24) / CGFloat(filas))
        // La pieza más larga tiene cinco cuadros: que quepa en su hueco girada de cualquier forma.
        ladoMesa = max(1, min(lado * 0.8, min(paso.width, paso.height) / 4.4))
    }
    func hueco(_ i: Int) -> CGPoint {
        CGPoint(x: 12 + paso.width * (CGFloat(i % columnas) + 0.5), y: techo + paso.height * (CGFloat(i / columnas) + 0.5))
    }
}
