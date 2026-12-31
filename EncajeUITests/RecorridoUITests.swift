import XCTest

@MainActor
final class RecorridoUITests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = false }

    private func lanzar(_ extra: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-limpio", "-fijo", "-AppleLanguages", "(es)", "-AppleLocale", "es_ES"] + extra
        app.launch()
        return app
    }
    private func foto(_ n: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a)
    }
    private func que(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func toca(_ app: XCUIApplication, _ id: String) {
        let e = que(app, id)
        XCTAssertTrue(e.waitForExistence(timeout: 30), "No sale \(id)")
        e.tap()
    }
    private func pistas(_ app: XCUIApplication) {
        for _ in 0..<12 where !que(app, "juego.nombre").exists { toca(app, "juego.pista") }
        XCTAssertTrue(que(app, "juego.nombre").waitForExistence(timeout: 5))
    }

    func testRatoEntero() {
        let app = lanzar("-segundos", "15")
        toca(app, "inicio.empezar")
        XCTAssertTrue(app.sliders["ganas.barra"].waitForExistence(timeout: 10))
        app.sliders["ganas.barra"].adjust(toNormalizedSliderPosition: 0.8)
        foto("ganas")
        toca(app, "ganas.seguir")
        XCTAssertTrue(que(app, "pieza.0").waitForExistence(timeout: 10))
        foto("juego")
        toca(app, "juego.pista"); toca(app, "juego.pista"); sleep(1); foto("juego a medias")
        pistas(app); sleep(1); foto("juego completo")
        XCTAssertTrue(que(app, "juego.terminar").waitForExistence(timeout: 30))
        toca(app, "juego.terminar")
        XCTAssertTrue(app.sliders["ganas.barra"].waitForExistence(timeout: 10))
        app.sliders["ganas.barra"].adjust(toNormalizedSliderPosition: 0.3)
        toca(app, "ganas.seguir")
        XCTAssertTrue(que(app, "fin.cifras").waitForExistence(timeout: 10))
        foto("fin")
        toca(app, "fin.listo")
        XCTAssertTrue(que(app, "inicio.empezar").waitForExistence(timeout: 10))
    }

    /// Una pieza se puede arrastrar al dibujo con el dedo, y un toque la devuelve a la mesa.
    func testArrastrar() {
        let app = lanzar()
        toca(app, "inicio.empezar"); toca(app, "ganas.seguir")
        XCTAssertTrue(que(app, "pieza.0").waitForExistence(timeout: 10))
        let ventana = app.windows.firstMatch
        let puestas = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'pieza.' AND label ENDSWITH 'puesta'"))
        // Se prueban varios puntos: dónde cabe depende de la pieza y de la pantalla.
        for y in [0.50, 0.45, 0.40] {
            for x in [0.5, 0.4, 0.6, 0.3, 0.7] where puestas.count == 0 {
                que(app, "pieza.0").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                    .press(forDuration: 0.1, thenDragTo: ventana.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)))
            }
        }
        XCTAssertEqual(puestas.count, 1, "No se ha podido poner arrastrando")
        foto("arrastrada")
        puestas.firstMatch.tap()
        XCTAssertTrue(puestas.firstMatch.waitForNonExistence(timeout: 5), "Un toque no la devuelve a la mesa")
    }

    func testInicioPorQueYAjustes() {
        let app = lanzar("-ejemplo")
        XCTAssertTrue(que(app, "inicio.medias").waitForExistence(timeout: 30))
        foto("inicio")
        toca(app, "inicio.porque"); sleep(1); foto("por que")
        app.navigationBars.buttons.firstMatch.tap()
        toca(app, "inicio.ajustes"); sleep(1); foto("ajustes")
        toca(app, "ajustes.borrar")
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5))
        app.alerts.buttons["Borrar"].tap()
        app.buttons["Listo"].tap()
        XCTAssertFalse(que(app, "inicio.medias").waitForExistence(timeout: 2))
    }

    func testOscuro() {
        let app = lanzar("-ejemplo", "-oscuro")
        XCTAssertTrue(que(app, "inicio.medias").waitForExistence(timeout: 30)); foto("oscuro inicio")
        toca(app, "inicio.empezar"); toca(app, "ganas.seguir"); toca(app, "juego.pista"); sleep(1); foto("oscuro juego")
    }

    func testLetraEnorme() {
        let app = lanzar("-ejemplo", "-segundos", "6", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertTrue(que(app, "inicio.empezar").waitForExistence(timeout: 30)); foto("grande inicio")
        toca(app, "inicio.empezar"); foto("grande ganas"); toca(app, "ganas.seguir"); sleep(1); foto("grande juego")
        XCTAssertTrue(que(app, "juego.terminar").waitForExistence(timeout: 20)); foto("grande juego acabado")
        toca(app, "juego.terminar"); toca(app, "ganas.seguir")
        XCTAssertTrue(que(app, "fin.cifras").waitForExistence(timeout: 10)); foto("grande fin")
    }

    /// La acción de Atajos llega con Ajustes abierto, que es donde se deja al ir a crearla.
    func testAtajoConAjustesAbierto() {
        let app = lanzar("-atajo", "30")
        toca(app, "inicio.ajustes")
        XCTAssertTrue(que(app, "ajustes.borrar").waitForExistence(timeout: 10))
        XCTAssertTrue(app.sliders["ganas.barra"].waitForExistence(timeout: 60), "El atajo no empieza el rato")
    }

    /// La acción de Atajos llega con el resultado del rato anterior en pantalla: empieza otro.
    func testAtajoConElResultadoEnPantalla() {
        let app = lanzar("-segundos", "1", "-atajo", "90")
        toca(app, "inicio.empezar"); toca(app, "ganas.seguir"); toca(app, "juego.terminar"); toca(app, "ganas.seguir")
        XCTAssertTrue(que(app, "fin.cifras").waitForExistence(timeout: 10))
        XCTAssertEqual(que(app, "fin.cifras").label, "De 5 a 5")
        XCTAssertTrue(app.sliders["ganas.barra"].waitForExistence(timeout: 110), "El atajo no empieza otro rato")
    }

    /// Las capturas de la ficha. Solo las hace el flujo `capturas`.
    func testTienda() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURAS_TIENDA"] == "1")
        let app = lanzar("-ejemplo", "-segundos", "20")
        XCTAssertTrue(que(app, "inicio.medias").waitForExistence(timeout: 60)); foto("tienda-5-inicio")
        toca(app, "inicio.porque"); sleep(1); foto("tienda-6-porque")
        app.navigationBars.buttons.firstMatch.tap()
        toca(app, "inicio.empezar")
        XCTAssertTrue(app.sliders["ganas.barra"].waitForExistence(timeout: 10))
        app.sliders["ganas.barra"].adjust(toNormalizedSliderPosition: 0.8); sleep(1); foto("tienda-1-ganas")
        toca(app, "ganas.seguir"); toca(app, "juego.pista"); toca(app, "juego.pista"); toca(app, "juego.pista"); sleep(1); foto("tienda-2-juego")
        pistas(app); sleep(1); foto("tienda-3-completo")
        XCTAssertTrue(que(app, "juego.terminar").waitForExistence(timeout: 40)); toca(app, "juego.terminar")
        XCTAssertTrue(app.sliders["ganas.barra"].waitForExistence(timeout: 10))
        app.sliders["ganas.barra"].adjust(toNormalizedSliderPosition: 0.3); toca(app, "ganas.seguir")
        XCTAssertTrue(que(app, "fin.cifras").waitForExistence(timeout: 10)); sleep(1); foto("tienda-4-fin")
    }
}
