#!/usr/bin/env python3
"""Enciende el iPhone simulado en un Mac de GitHub y dice en qué se va el tiempo.

    encender.py prepara              elige iOS, enciende el iPhone y pone serve-sim. Va en segundo plano mientras baja la app
    encender.py acaba --app X.app    espera a lo anterior, instala la app y deja UDID y BUNDLE en GITHUB_ENV
    encender.py guarda               comprime el iPhone recién estrenado, para que el próximo Mac no lo estrene

El primer encendido de un iPhone es el caro: iOS prepara sus datos. Por eso se guarda ya estrenado, apagado y sin
ninguna app, y se reutiliza mientras no cambie la versión de iOS. Además arranca ya en su idioma: en el primer
encendido, la pantalla de inicio (que es quien pide los permisos) sale siempre en inglés.
"""
import json, os, plistlib, re, shutil, subprocess, sys, threading, time
from pathlib import Path

TEMP = Path(os.environ.get("RUNNER_TEMP", "/tmp")) / "iphone"
CAJA = TEMP / "caja/iphone.tar.zst"           # lo que guarda y trae actions/cache
COPIA, ESTADO = TEMP / "copia", TEMP / "estado.json"
SETS = Path.home() / "Library/Developer/CoreSimulator/Devices"
SERVE = "serve-sim@0.1.50"
# Lo que iOS hace por su cuenta y no se ve en una prueba. Se apaga al encender.
SOBRA = []
tiempos = {}


def manda(*a, plazo=900, exige=True, **k):
    r = subprocess.run([str(x) for x in a], capture_output=True, text=True, timeout=plazo, **k)
    if exige and r.returncode: raise RuntimeError(f"{' '.join(str(x) for x in a[:5])}: {(r.stderr or r.stdout)[-600:]}")
    return r.stdout.strip()


def sim(*a, **k): return manda("xcrun", "simctl", *a, **k)


class fase:
    def __init__(self, que): self.que = que
    def __enter__(self): self.t = time.monotonic()
    def __exit__(self, *_):
        tiempos[self.que] = round(time.monotonic() - self.t, 1); print(f"{tiempos[self.que]:7.1f} s  {self.que}", flush=True)


def elige(runtimes, version):
    """El iOS más nuevo que empiece por `version`."""
    r = [x for x in runtimes if x["isAvailable"] and x["platform"] == "iOS" and x["version"].startswith(version)]
    if not r: raise RuntimeError(f"este Mac no tiene iOS {version}")
    return max(r, key=lambda x: [int(i) for i in x["version"].split(".")])


def sirve(disp, runtime, modelo):
    """El iPhone guardado vale si es del mismo modelo y del mismo iOS, también la compilación."""
    try: s = json.loads((disp / "robot.json").read_text())
    except (OSError, ValueError): return False
    return s == {"ios": runtime["buildversion"], "modelo": modelo}


def enciende(u):
    sim("boot", u, *(f"--disabledJob={j}" for j in SOBRA), exige=False); sim("bootstatus", u, exige=False)
    if u not in sim("list", "devices", "booted"): raise RuntimeError("el iPhone no enciende")


def pon_idioma(u, idioma):
    sim("spawn", u, "defaults", "write", "-g", "AppleLanguages", "-array", idioma)
    sim("spawn", u, "defaults", "write", "-g", "AppleLocale", "-string", idioma.replace("-", "_"))


def pon_serve():
    with fase("npm: serve-sim"):
        for i in range(4):
            try: manda("npm", "i", "-g", "--no-audit", "--no-fund", "--prefer-offline", SERVE); break
            except RuntimeError as e:
                if i == 3: raise
                print(e, flush=True); time.sleep(20)
        # La cámara simulada da 1280x720 apaisado: en vertical no se lee nada. Se fija a 1080x1920.
        c = Path(manda("npm", "root", "-g")) / "serve-sim/dist/simcam/serve-sim-camera-helper"; real = c.with_name(c.name + ".real")
        if not real.exists():
            c.rename(real); c.write_text(f'#!/bin/bash\nexec "{real}" "$@" --width 1080 --height 1920\n'); c.chmod(0o755)


def prepara():
    modelo, idioma = os.environ["MODELO"], os.environ["IDIOMA"]; todo = time.monotonic(); TEMP.mkdir(parents=True, exist_ok=True)
    x = manda("bash", "-c", "ls -d /Applications/Xcode_*.app | sort -V | tail -1"); manda("sudo", "xcode-select", "-s", x)
    fallo = []
    def npm():
        try: pon_serve()
        except Exception as e: fallo.append(e)
    hilo = threading.Thread(target=npm); hilo.start()
    # El Mac se pone a indexar cada fichero del iPhone: no hace falta.
    subprocess.run(["sudo", "mdutil", "-a", "-i", "off"], capture_output=True)
    if CAJA.exists():
        with fase("sacar el iPhone guardado"):
            SETS.mkdir(parents=True, exist_ok=True); manda("bash", "-c", f'zstd -dc "{CAJA}" | tar -xf - -C "{SETS}"')
            subprocess.run(["killall", "-9", "com.apple.CoreSimulator.CoreSimulatorService"], capture_output=True)      # que vea el nuevo
    with fase("buscar el iOS"):
        rt = elige(json.loads(sim("list", "runtimes", "-j"))["runtimes"], os.environ.get("IOS", "")); print(f"           {x}, iOS {rt['version']} ({rt['buildversion']})")
    hay = json.loads(sim("list", "devices", "-j"))["devices"].get(rt["identifier"], [])
    u = next((d["udid"] for d in hay if d.get("isAvailable") and sirve(SETS / d["udid"], rt, modelo)), None); frio = not u
    if frio:
        with fase("crear"):
            try: u = sim("create", "prueba", modelo, rt["identifier"])
            except RuntimeError: print(sim("list", "devicetypes")); raise
        with fase("primer encendido"): enciende(u)
        pon_idioma(u, idioma)
        with fase("apagar y copiar"):
            sim("shutdown", u); (SETS / u / "robot.json").write_text(json.dumps({"ios": rt["buildversion"], "modelo": modelo}))
            COPIA.mkdir(exist_ok=True); manda("cp", "-cR", SETS / u, COPIA / u, exige=False)
    with fase("encendido"): enciende(u)
    with fase("ajustes"):
        pon_idioma(u, idioma)      # el guardado ya lo trae; si no, vale para la app
        sim("ui", u, "appearance", os.environ.get("ASPECTO") or "light"); sim("ui", u, "content_size", os.environ.get("LETRA") or "large")
        sim("status_bar", u, "override", "--time", "9:41", "--batteryState", "charged", "--batteryLevel", "100")
        # Con el teclado del Mac conectado, el del iPhone no sale en pantalla.
        manda("defaults", "write", "com.apple.iphonesimulator", "ConnectHardwareKeyboard", "-bool", "false")
    hilo.join()
    if fallo: raise fallo[0]
    with fase("serve-sim"):
        try: manda("serve-sim", "--detach", u)
        except RuntimeError: time.sleep(20); manda("serve-sim", "--detach", u)
    tiempos["total"] = round(time.monotonic() - todo, 1); print(f"{tiempos['total']:7.1f} s  en total, {'recién estrenado' if frio else 'guardado'}", flush=True)
    return {"udid": u, "frio": frio, "tiempos": tiempos}


def ensayo():
    """Compila la app de ensayo del robot (ensayo/Ensayo.swift) sin proyecto de Xcode."""
    d = TEMP / "Ensayo.app"; d.mkdir(exist_ok=True); arco = manda("uname", "-m")
    (d / "Info.plist").write_bytes(plistlib.dumps({"CFBundleIdentifier": "com.ejemplo.ensayo", "CFBundleExecutable": "Ensayo", "CFBundleName": "Ensayo", "CFBundleDisplayName": "Ensayo",
        "CFBundlePackageType": "APPL", "CFBundleShortVersionString": "1.0", "CFBundleVersion": "1", "MinimumOSVersion": "26.0", "UIDeviceFamily": [1], "LSRequiresIPhoneOS": True,
        "CFBundleSupportedPlatforms": ["iPhoneSimulator"], "UILaunchScreen": {}, "CFBundleDevelopmentRegion": "es"}))
    manda("xcrun", "-sdk", "iphonesimulator", "swiftc", "-parse-as-library", "-target", f"{arco}-apple-ios26.0-simulator", Path(__file__).parent / "ensayo/Ensayo.swift", "-o", d / "Ensayo")
    manda("codesign", "-f", "-s", "-", d); return d


def acaba(app):
    fin = time.monotonic() + 1800
    while not ESTADO.exists():
        if time.monotonic() > fin: raise RuntimeError("el iPhone no acaba de encender")
        time.sleep(1)
    registro = TEMP / "encender.log"
    if registro.exists(): print(registro.read_text(errors="replace"))
    e = json.loads(ESTADO.read_text())
    if e.get("fallo"): sys.exit(f"::error::{e['fallo']}")
    guiones = "codigo/Pruebas/recorridos"
    if os.environ.get("SOLO", "").startswith("_robot"):
        with fase("compilar la app de ensayo"): app = ensayo()
        guiones = Path(__file__).parent / "ensayo"
    with fase("instalar la app"): sim("install", e["udid"], app)
    b = plistlib.loads((Path(app) / "Info.plist").read_bytes())["CFBundleIdentifier"]
    with open(os.environ["GITHUB_ENV"], "a") as f: f.write(f"UDID={e['udid']}\nBUNDLE={b}\nFRIO={'si' if e['frio'] else ''}\nGUIONES={guiones}\n")
    print(manda("bash", "-c", "uptime; ps -Aro %cpu,comm | head -14", exige=False))


def guarda():
    CAJA.parent.mkdir(parents=True, exist_ok=True)
    with fase("comprimir el iPhone"): manda("bash", "-c", f'tar -cf - -C "{COPIA}" . | zstd -q -T0 -3 -o "{CAJA}"')
    print(f"           {CAJA.stat().st_size / 1e6:.0f} MB, sin comprimir {manda('du', '-sm', COPIA).split()[0]} MB")


if __name__ == "__main__":
    que = sys.argv[1]
    if que == "prepara":
        try: e = prepara()
        except Exception as x: e = {"fallo": str(x)[:900].replace("\n", " ")}; print("!!", e["fallo"], flush=True)
        f = ESTADO.with_suffix(".tmp"); TEMP.mkdir(parents=True, exist_ok=True); f.write_text(json.dumps(e)); f.replace(ESTADO)
    elif que == "acaba": acaba(sys.argv[sys.argv.index("--app") + 1])
    elif que == "guarda": guarda()
