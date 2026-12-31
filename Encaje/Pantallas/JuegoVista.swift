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

    @Environment(\.accessibilityReduceMotion) private var quieto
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
            HStack(spacing: 12) {
                Button("Pista") { mover { _ = partida.pista() } }.buttonStyle(BotonLleno(principal: false)).accessibilityIdentifier("juego.pista")
                if acabado { Button("Terminar", action: terminar).buttonStyle(BotonLleno()).accessibilityIdentifier("juego.terminar") }
            }
            .overlay(alignment: .top) {
                if partida.puestas.isEmpty, !acabado {
                    Text("Arrastra las piezas. Un toque las gira.").font(.subheadline).foregroundStyle(Color.suave).offset(y: -28)
                }
            }
        }
    }

    private func mover(_ f: () -> Void) { if quieto { f() } else { withAnimation(.snappy(duration: 0.25), f) } }

    private func pieza(_ p: Pieza, _ m: Medidas) -> some View {
        let f = partida.forma(p.id)
        let enMano = arrastre?.id == p.id
        let puesta = partida.puestas[p.id]
        let l = enMano || puesta != nil ? m.lado : m.ladoMesa
        let ancho = l * CGFloat(f.ancho), alto = l * CGFloat(f.alto)
        let centro: CGPoint = if enMano, let a = arrastre {
            // Por encima del dedo, para que se vea dónde cae.
            CGPoint(x: a.punto.x, y: a.punto.y - alto / 2 - 28)
        } else if let o = puesta {
            CGPoint(x: m.origen.x + CGFloat(o.x) * l + ancho / 2, y: m.origen.y + CGFloat(o.y) * l + alto / 2)
        } else { m.hueco(p.id) }

        return Contorno(celdas: f.celdas)
            .fill(Color.barros[p.id % Color.barros.count])
            .frame(width: ancho, height: alto)
            .shadow(color: .black.opacity(enMano ? 0.3 : 0), radius: 10, y: 6)
            .padding(max(0, (48 - min(ancho, alto)) / 2))
            .contentShape(.rect)
            .position(centro)
            .zIndex(enMano ? 2 : (puesta == nil ? 1 : 0))
            .onTapGesture {
                guard !partida.completa else { return }
                toques += 1
                mover { if puesta != nil { partida.quitar(p.id) } else { partida.girar(p.id) } }
            }
            .gesture(
                DragGesture(minimumDistance: 6, coordinateSpace: .named("mesa"))
                    .onChanged { v in
                        guard !partida.completa || enMano else { return }
                        if !enMano { mover { partida.quitar(p.id); arrastre = (p.id, v.location) } } else { arrastre = (p.id, v.location) }
                    }
                    .onEnded { v in
                        guard arrastre?.id == p.id else { return }
                        let a = m.lado * CGFloat(f.ancho), h = m.lado * CGFloat(f.alto)
                        let x = (v.location.x - a / 2 - m.origen.x) / m.lado, y = (v.location.y - h - 28 - m.origen.y) / m.lado
                        mover { soltar(p.id, x, y); arrastre = nil }
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("Pieza \(p.id + 1), \(f.celdas.count) cuadros, \(puesta == nil ? "en la mesa" : "puesta")")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("pieza.\(p.id)")
            .accessibilityAction(named: "Colocar en su sitio") { partida.pista(p.id) }
    }

    /// Prueba el cuadro más cercano y, si no cabe, los de alrededor a menos de un cuadro de distancia.
    private func soltar(_ id: Int, _ x: CGFloat, _ y: CGFloat) {
        let cerca = (Int(x.rounded(.down)) - 1...Int(x.rounded(.down)) + 2).flatMap { i in (Int(y.rounded(.down)) - 1...Int(y.rounded(.down)) + 2).map { Celda(i, $0) } }
            .map { ($0, hypot(CGFloat($0.x) - x, CGFloat($0.y) - y)) }
            .filter { $0.1 < 0.9 }.sorted { $0.1 < $1.1 }
        for (c, _) in cerca where partida.poner(id, en: c) { return }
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
        columnas = n <= 6 ? 3 : 4
        let filas = max(1, (n + columnas - 1) / columnas)
        techo = arriba
        paso = CGSize(width: (t.width - 24) / CGFloat(columnas), height: (t.height - arriba - 24) / CGFloat(filas))
        // La pieza más larga tiene cinco cuadros: que quepa en su hueco girada de cualquier forma.
        ladoMesa = max(1, min(lado * 0.7, min(paso.width, paso.height) / 4.4))
    }
    func hueco(_ i: Int) -> CGPoint {
        CGPoint(x: 12 + paso.width * (CGFloat(i % columnas) + 0.5), y: techo + paso.height * (CGFloat(i / columnas) + 0.5))
    }
}
