import Foundation
import Testing
@testable import Nucleo

/// Azar repetible (SplitMix64).
struct Dado: RandomNumberGenerator {
    var s: UInt64
    mutating func next() -> UInt64 {
        s &+= 0x9E37_79B9_7F4A_7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

func pegadas(_ c: Set<Celda>) -> Bool {
    guard let p = c.first else { return false }
    var visto: Set<Celda> = [p], cola = [p]
    while let x = cola.popLast() { for v in x.vecinas where c.contains(v) && visto.insert(v).inserted { cola.append(v) } }
    return visto == c
}

@Test(arguments: Figura.todas) func cadaFiguraSeCortaYSeResuelve(f: Figura) {
    #expect(pegadas(f.celdas), "\(f.id) está partida")
    #expect((15...32).contains(f.celdas.count))
    for semilla in 0..<60 {
        var d = Dado(s: UInt64(semilla))
        let r = Rompecabezas(f, con: &d)
        #expect(r.piezas.allSatisfy { (3...5).contains($0.forma.celdas.count) }, "\(f.id) \(semilla)")
        #expect(r.piezas.allSatisfy { pegadas(Set($0.forma.celdas)) })
        #expect(r.piezas.reduce(into: Set<Celda>()) { $0.formUnion($1.forma.en($1.sitio)) } == f.celdas)
        #expect(r.piezas.reduce(0) { $0 + $1.forma.celdas.count } == f.celdas.count)
        var p = Partida(r)
        for z in r.piezas {
            while p.forma(z.id) != z.forma { p.girar(z.id) }
            let bien = p.poner(z.id, en: z.sitio)
            #expect(bien)
        }
        #expect(p.completa)
    }
}

@Test func girarCuatroVecesDejaIgual() {
    let l = Forma([Celda(0, 0), Celda(0, 1), Celda(0, 2), Celda(1, 2)])
    #expect(l.girada != l)
    #expect(l.girada(4) == l)
    #expect(l.girada.ancho == l.alto)
    #expect(l.girada == Forma([Celda(0, 0), Celda(1, 0), Celda(2, 0), Celda(0, 1)]))
}

@Test func noSePisanNiSeSalen() {
    var d = Dado(s: 7)
    let r = Rompecabezas(Figura.todas[0], con: &d)
    var p = Partida(r)
    p.pista(0)
    let ocupada = r.piezas[0].sitio
    #expect(!r.piezas.dropFirst().contains { !p.forma($0.id).en(ocupada).isDisjoint(with: p.celdas(0)) && p.cabe($0.id, en: ocupada) })
    let fuera = p.poner(1, en: Celda(-3, 0))
    #expect(!fuera)
    let g = p.giros[0]
    p.girar(0)
    #expect(p.giros[0] == g, "una pieza puesta no gira")
    p.quitar(0)
    #expect(p.puestas.isEmpty)
}

@Test func laPistaSiempreAcaba() {
    for s in 0..<40 {
        var d = Dado(s: UInt64(s))
        let r = Rompecabezas(Figura.todas.randomElement(using: &d)!, con: &d)
        var p = Partida(r)
        // Se ensucia antes: una pieza donde quepa, aunque no sea su sitio.
        for c in r.figura.celdas.sorted() where p.puestas.isEmpty { p.poner(0, en: c) }
        var vueltas = 0
        while !p.completa, vueltas < 50 { p.pista(); vueltas += 1 }
        #expect(p.completa)
    }
}

@Test func noRepiteFigurasHastaVerlasTodas() {
    var r = Registro(), d = Dado(s: 1)
    let n = Figura.todas.count
    let una = (0..<n).map { r.siguienteFigura(primera: $0 % 3 == 0, con: &d).id }
    #expect(Set(una).count == n)
    #expect(r.siguienteFigura(primera: true, con: &d).id != una.last)
}

@Test func laPrimeraDelRatoEsPequena() {
    let tamanos = Figura.todas.map(\.celdas.count).sorted(), tercio = tamanos[tamanos.count / 3]
    #expect(Set(Figura.todas.map(\.id)).count == Figura.todas.count)
    for s in 0..<60 {
        var d = Dado(s: UInt64(s)), r = Registro()
        let a = r.siguienteFigura(primera: true, con: &d), b = r.siguienteFigura(primera: false, con: &d)
        #expect(a.celdas.count <= tercio)
        #expect(b.celdas.count >= a.celdas.count)
    }
}

@Test func leeLoQueSePuedaDeUnRegistroRaro() throws {
    let c = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let a = Almacen(carpeta: c)
    try FileManager.default.createDirectory(at: c, withIntermediateDirectories: true)
    // Sin «vistas», con una duración imposible, un rato fuera de rango y otro a medias.
    let raro = #"{"ratos":[{"fecha":100,"antes":44,"despues":-2,"figuras":1},{"fecha":5}],"minutos":0,"futuro":true}"#
    try Data(raro.utf8).write(to: c.appendingPathComponent("registro.json"))
    let r = a.leer()
    #expect(r.ratos.count == 1 && r.ratos.first?.antes == 10 && r.ratos.first?.despues == 0)
    #expect(r.minutos == 3 && r.vistas.isEmpty)
    try a.borrar()
}

@Test func mediasSoloConTresRatos() {
    var r = Registro()
    for i in 0..<2 { r.apuntar(Rato(fecha: Date(timeIntervalSince1970: Double(i)), antes: 8, despues: 5, figuras: 1)) }
    #expect(r.medias == nil)
    r.apuntar(Rato(fecha: Date(timeIntervalSince1970: 9), antes: 99, despues: -4, figuras: 2))
    #expect(r.ratos.last?.antes == 10 && r.ratos.last?.despues == 0)
    #expect(abs((r.medias?.antes ?? 0) - 26.0 / 3) < 0.001)
}

@Test func guardarLeerYApartarLoIlegible() throws {
    let c = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let a = Almacen(carpeta: c)
    #expect(a.leer() == Registro())
    var r = Registro()
    r.apuntar(Rato(fecha: Date(timeIntervalSince1970: 100), antes: 7, despues: 3, figuras: 2))
    r.minutos = 5
    try a.guardar(r)
    #expect(a.leer() == r)
    try Data("roto".utf8).write(to: c.appendingPathComponent("registro.json"))
    #expect(a.leer() == Registro())
    #expect(FileManager.default.fileExists(atPath: c.appendingPathComponent("registro-ilegible.json").path))
    try a.borrar()
    #expect(!FileManager.default.fileExists(atPath: c.path))
}
