import Foundation
import Nucleo
import Observation

@MainActor @Observable
final class Estado {
    /// Uno solo: lo usan las pantallas y la acción de Atajos, que corre en este mismo proceso.
    static let compartido = Estado()

    private(set) var registro: Registro
    var jugando = false
    var ajustes = false
    /// Cambia al empezar otro rato sin haber cerrado la pantalla del anterior.
    private(set) var rato = 0
    /// El rato en pantalla ya ha enseñado el resultado.
    var enElFinal = false
    private var alCerrarAjustes = false
    var falloAlGuardar = false
    private let almacen: Almacen

    /// Lo que dura un rato. Las pruebas lo acortan.
    var segundos: Int {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-segundos"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        #endif
        return registro.minutos * 60
    }

    private init() {
        var carpeta = URL.applicationSupportDirectory.appending(path: "Encaje")
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-limpio") { carpeta = URL.temporaryDirectory.appending(path: UUID().uuidString) }
        #endif
        almacen = Almacen(carpeta: carpeta)
        registro = almacen.leer()
        #if DEBUG
        // Como si a los N segundos llegara la acción de Atajos.
        if let i = args.firstIndex(of: "-atajo"), i + 1 < args.count, let n = Double(args[i + 1]) {
            Task { try? await Task.sleep(for: .seconds(n)); empezar() }
        }
        if args.contains("-ejemplo") {
            for (i, r) in [(8, 5), (6, 5), (9, 6), (7, 3), (7, 6), (8, 4)].enumerated() {
                registro.apuntar(Rato(fecha: .now.addingTimeInterval(Double(i - 6) * 50_000), antes: r.0, despues: r.1, figuras: 2 + i % 2))
            }
        }
        #endif
    }

    /// Desde el botón o desde Atajos, esté lo que esté en pantalla.
    func empezar() {
        // Con la hoja de Ajustes abierta iOS no enseña el rato: primero se cierra.
        if ajustes { alCerrarAjustes = true; ajustes = false; return }
        if jugando, enElFinal { rato += 1 }
        enElFinal = false
        jugando = true
    }
    func ajustesCerrados() { if alCerrarAjustes { alCerrarAjustes = false; empezar() } }

    func nuevaPartida(primera: Bool) -> Partida {
        var r = registro
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-fijo") {
            var d = Fijo()
            return Partida(Rompecabezas(Figura.todas[2], con: &d))
        }
        #endif
        var azar = SystemRandomNumberGenerator()
        let f = r.siguienteFigura(primera: primera, con: &azar)
        cambiar(a: r)
        return Partida(Rompecabezas(f, con: &azar))
    }

    func apuntar(antes: Int, despues: Int, figuras: Int) {
        var r = registro
        r.apuntar(Rato(fecha: .now, antes: antes, despues: despues, figuras: figuras))
        cambiar(a: r)
    }
    func ponerMinutos(_ m: Int) { var r = registro; r.minutos = m; cambiar(a: r) }
    func borrarTodo() {
        do { try almacen.borrar(); registro = Registro() } catch { falloAlGuardar = true }
    }

    private func cambiar(a r: Registro) {
        registro = r
        do { try almacen.guardar(r) } catch { falloAlGuardar = true }
    }
}

#if DEBUG
/// Azar repetible para las capturas.
private struct Fijo: RandomNumberGenerator {
    var s: UInt64 = 5
    mutating func next() -> UInt64 {
        s &+= 0x9E37_79B9_7F4A_7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
#endif
