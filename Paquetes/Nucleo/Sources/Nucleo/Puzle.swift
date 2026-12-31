/// Un cuadro del tablero.
public struct Celda: Hashable, Comparable, Codable, Sendable {
    public var x: Int
    public var y: Int
    public init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
    public static func < (a: Celda, b: Celda) -> Bool { (a.y, a.x) < (b.y, b.x) }
    var vecinas: [Celda] { [Celda(x + 1, y), Celda(x - 1, y), Celda(x, y + 1), Celda(x, y - 1)] }
}

/// Unos cuadros pegados entre sí, con la esquina de arriba a la izquierda en (0, 0).
public struct Forma: Hashable, Sendable {
    public let celdas: [Celda]
    public let ancho: Int
    public let alto: Int

    public init(_ sueltas: some Collection<Celda>) {
        let mx = sueltas.map(\.x).min() ?? 0, my = sueltas.map(\.y).min() ?? 0
        celdas = sueltas.map { Celda($0.x - mx, $0.y - my) }.sorted()
        ancho = (celdas.map(\.x).max() ?? -1) + 1
        alto = (celdas.map(\.y).max() ?? -1) + 1
    }

    /// Un cuarto de vuelta hacia la derecha.
    public var girada: Forma { Forma(celdas.map { Celda(alto - 1 - $0.y, $0.x) }) }
    public func girada(_ veces: Int) -> Forma { (0..<(((veces % 4) + 4) % 4)).reduce(self) { f, _ in f.girada } }
    public func en(_ o: Celda) -> Set<Celda> { Set(celdas.map { Celda($0.x + o.x, $0.y + o.y) }) }
}

public struct Pieza: Identifiable, Hashable, Sendable {
    public let id: Int
    /// Tal como va en la solución. `sitio` es dónde.
    public let forma: Forma
    public let sitio: Celda
}

/// Un dibujo hecho de cuadros que hay que rellenar.
public struct Figura: Identifiable, Hashable, Sendable {
    public let id: String
    public let celdas: Set<Celda>
    public let ancho: Int
    public let alto: Int

    init(_ id: String, _ filas: [String]) {
        self.id = id
        var c = Set<Celda>()
        for (y, f) in filas.enumerated() { for (x, l) in f.enumerated() where l == "#" { c.insert(Celda(x, y)) } }
        celdas = c
        ancho = filas.map(\.count).max() ?? 0
        alto = filas.count
    }

    public static let todas: [Figura] = [
        Figura("Taza", ["#### ", "#####", "#####", "#### "]),
        Figura("Casa", ["  #  ", " ### ", "#####", "#####", "#####"]),
        Figura("Corazón", [" # # ", "#####", "#####", " ### ", "  #  "]),
        Figura("Seta", [" ### ", "#####", "#####", " ### ", " ### "]),
        Figura("Barco", ["  #   ", "  ##  ", "  ### ", "######", " #### "]),
        Figura("Pez", [" ### #", "######", "######", " ### #"]),
        Figura("Llave", ["###   ", "######", "######", "### # "]),
        Figura("Manzana", ["  ## ", " ### ", "#####", "#####", "#####", " ### "]),
        Figura("Árbol", ["  #  ", " ### ", "#####", " ### ", "#####", "#####", "  #  "]),
        Figura("Gato", ["#   #", "#####", "#####", "#####", " ### ", "#####"]),
        Figura("Paraguas", ["  ##  ", " #### ", "######", "######", "  ##  ", "  ##  ", " ###  "]),
        Figura("Montaña", ["   #  ", "  ### ", " #####", "######", "######", "######"]),
        Figura("Pato", [" ##   ", "###   ", " ## ##", " #####", " #### "]),
        Figura("Cohete", ["  #  ", " ### ", " ### ", " ### ", "#####", "#   #"]),
        Figura("Sombrero", [" #### ", " #### ", " #### ", "######"]),
        Figura("Bota", ["###   ", "###   ", "###   ", "##### ", "######"]),
        Figura("Elefante", [" #### ", "######", "######", "# ####", "# #  #"]),
        Figura("Avión", ["  ##  ", "  ##  ", "######", "######", "  ##  ", " #### "]),
        Figura("Tulipán", ["# # #", "#####", "#####", " ### ", "  #  ", "  #  "]),
        Figura("Copa", ["#####", "#####", " ### ", "  #  ", "  #  ", " ### "]),
        Figura("Castillo", ["# ## #", "######", "######", "##  ##", "##  ##"]),
        Figura("Perro", ["##    ", "###  #", " #####", " #### ", " #  # "]),
        Figura("Camión", ["####  ", "####  ", "######", "######", " #  # "]),
        Figura("Dinosaurio", ["   ###", "   ###", "#  ## ", "##### ", " #### ", " #  # "]),
    ]
}

public struct Rompecabezas: Sendable {
    public let figura: Figura
    public let piezas: [Pieza]
    public let giros: [Int]

    /// Corta la figura al azar en piezas de 3 a 5 cuadros. Como sale de cortarla, siempre tiene solución.
    public init(_ figura: Figura, con azar: inout some RandomNumberGenerator) {
        self.figura = figura
        var trozos = [Set<Celda>]()
        for _ in 0..<2000 {
            if let t = Self.cortar(figura.celdas, &azar) { trozos = t; break }
        }
        // No debería pasar (hay una prueba para cada figura), pero así nunca sale un puzle vacío.
        if trozos.isEmpty { trozos = [figura.celdas] }
        trozos.shuffle(using: &azar)
        piezas = trozos.enumerated().map { i, t in
            Pieza(id: i, forma: Forma(t), sitio: Celda(t.map(\.x).min() ?? 0, t.map(\.y).min() ?? 0))
        }
        giros = piezas.map { _ in Int.random(in: 0..<4, using: &azar) }
    }

    private static func cortar(_ todas: Set<Celda>, _ azar: inout some RandomNumberGenerator) -> [Set<Celda>]? {
        var libres = todas, trozos = [Set<Celda>]()
        // Se empieza por los rincones: si se dejan para el final quedan cuadros sueltos.
        func salidas(_ c: Celda) -> Int { c.vecinas.count { libres.contains($0) } }
        func arrinconada(_ entre: [Celda]) -> Celda? {
            let menos = entre.map(salidas).min()
            return entre.sorted().filter { salidas($0) == menos }.randomElement(using: &azar)
        }
        while let primera = arrinconada(Array(libres)) {
            var t: Set<Celda> = [primera]
            libres.remove(primera)
            let meta = [3, 4, 4, 4, 5].randomElement(using: &azar)!
            while t.count < meta {
                let borde = Array(Set(t.flatMap(\.vecinas)).intersection(libres))
                guard !borde.isEmpty else { break }
                let c = Bool.random(using: &azar) ? arrinconada(borde)! : borde.sorted().randomElement(using: &azar)!
                t.insert(c); libres.remove(c)
            }
            if t.count < 3 { return nil }
            trozos.append(t)
        }
        return trozos
    }
}

/// Una figura a medio encajar.
public struct Partida: Sendable {
    public let puzle: Rompecabezas
    public private(set) var giros: [Int]
    /// Dónde está la esquina de cada pieza puesta.
    public private(set) var puestas: [Int: Celda] = [:]

    public init(_ puzle: Rompecabezas) { self.puzle = puzle; giros = puzle.giros }

    public func forma(_ id: Int) -> Forma { puzle.piezas[id].forma.girada(giros[id]) }
    public func celdas(_ id: Int) -> Set<Celda> { puestas[id].map { forma(id).en($0) } ?? [] }
    public var completa: Bool { puestas.count == puzle.piezas.count }

    public func cabe(_ id: Int, en o: Celda) -> Bool {
        let c = forma(id).en(o)
        guard c.isSubset(of: puzle.figura.celdas) else { return false }
        return puestas.keys.allSatisfy { $0 == id || celdas($0).isDisjoint(with: c) }
    }

    @discardableResult
    public mutating func poner(_ id: Int, en o: Celda) -> Bool {
        guard cabe(id, en: o) else { return false }
        puestas[id] = o
        return true
    }
    public mutating func quitar(_ id: Int) { puestas[id] = nil }
    /// Solo se gira lo que no está puesto.
    public mutating func girar(_ id: Int) { if puestas[id] == nil { giros[id] = (giros[id] + 1) % 4 } }

    /// Pone una pieza en su sitio y devuelve a la mesa las que estorben. Repetida, siempre acaba el puzle.
    @discardableResult
    public mutating func pista(_ cual: Int? = nil) -> Int? {
        func bien(_ p: Pieza) -> Bool { puestas[p.id] == p.sitio && forma(p.id) == p.forma }
        guard let p = puzle.piezas.first(where: { (cual == nil || cual == $0.id) && !bien($0) }) else { return nil }
        let suyo = p.forma.en(p.sitio)
        for id in Array(puestas.keys) where id == p.id || !celdas(id).isDisjoint(with: suyo) { puestas[id] = nil }
        giros[p.id] = 0
        puestas[p.id] = p.sitio
        return p.id
    }
}
