import Foundation

/// Una vez que se jugó por no abrir otra cosa. Las ganas van de 0 a 10 y las dice la persona.
public struct Rato: Codable, Hashable, Identifiable, Sendable {
    public var id: Date { fecha }
    public let fecha: Date
    public let antes: Int
    public let despues: Int
    public let figuras: Int
    public init(fecha: Date, antes: Int, despues: Int, figuras: Int) {
        self.fecha = fecha; self.antes = min(max(antes, 0), 10); self.despues = min(max(despues, 0), 10); self.figuras = figuras
    }
}

public struct Registro: Codable, Equatable, Sendable {
    public private(set) var ratos: [Rato] = []
    public var minutos = 3
    /// Figuras ya vistas en esta vuelta: no se repite ninguna hasta haberlas visto todas.
    public private(set) var vistas: [String] = []

    public init() {}

    public mutating func apuntar(_ r: Rato) {
        ratos.append(r)
        if ratos.count > 2000 { ratos.removeFirst(ratos.count - 2000) }
    }

    public mutating func siguienteFigura(con azar: inout some RandomNumberGenerator) -> Figura {
        var quedan = Figura.todas.filter { !vistas.contains($0.id) }
        if quedan.isEmpty {
            let ultima = vistas.last
            vistas = []
            quedan = Figura.todas.filter { $0.id != ultima }
        }
        let f = quedan.randomElement(using: &azar)!
        vistas.append(f.id)
        return f
    }

    /// Medias de antes y después. Con menos de tres ratos no se enseña: no diría nada.
    public var medias: (antes: Double, despues: Double)? {
        guard ratos.count >= 3 else { return nil }
        let n = Double(ratos.count)
        return (Double(ratos.reduce(0) { $0 + $1.antes }) / n, Double(ratos.reduce(0) { $0 + $1.despues }) / n)
    }
}

/// Guarda el registro en un fichero de la app, entero y de una vez.
public struct Almacen: Sendable {
    public let carpeta: URL
    public init(carpeta: URL) { self.carpeta = carpeta }
    private var fichero: URL { carpeta.appendingPathComponent("registro.json") }

    public func leer() -> Registro {
        guard let d = try? Data(contentsOf: fichero) else { return Registro() }
        if let r = try? JSONDecoder().decode(Registro.self, from: d) { return r }
        // Ilegible: se aparta en vez de pisarlo, por si se puede recuperar.
        let copia = carpeta.appendingPathComponent("registro-ilegible.json")
        try? FileManager.default.removeItem(at: copia)
        try? FileManager.default.moveItem(at: fichero, to: copia)
        return Registro()
    }
    public func guardar(_ r: Registro) throws {
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        try JSONEncoder().encode(r).write(to: fichero, options: .atomic)
    }
    public func borrar() throws {
        if FileManager.default.fileExists(atPath: carpeta.path) { try FileManager.default.removeItem(at: carpeta) }
    }
}
