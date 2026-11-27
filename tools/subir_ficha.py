"""Sube la ficha de Google Play (textos, ícono, imagen destacada y capturas) por la API.

  python tools/subir_ficha.py            -> sube todo y confirma el cambio (commit)
  python tools/subir_ficha.py --probar   -> lo arma todo pero descarta el cambio

Lee store/google_play/ficha.json (textos por idioma), icono_512.png,
imagen_destacada[_<idioma corto>]_1024x500.png y capturas/*.png (mismas en todos los idiomas).
La llave de la cuenta de servicio está en ~/.playconsole.json (no se imprime).
"""
import glob
import json
import os
import sys

from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

PKG = "com.kodyngames.riseofages"
DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "store", "google_play")


def main():
    probar = "--probar" in sys.argv
    cr = service_account.Credentials.from_service_account_file(
        os.path.expanduser("~/.playconsole.json"),
        scopes=["https://www.googleapis.com/auth/androidpublisher"])
    s = build("androidpublisher", "v3", credentials=cr, cache_discovery=False)
    ficha = json.load(open(os.path.join(DIR, "ficha.json"), encoding="utf-8"))
    capturas = sorted(glob.glob(os.path.join(DIR, "capturas", "*.png")))
    edit = s.edits().insert(packageName=PKG, body={}).execute()["id"]
    ok = False
    try:
        for lang, txt in ficha.items():
            s.edits().listings().update(packageName=PKG, editId=edit, language=lang, body=txt).execute()
            print(lang, "textos")
            corto = lang.split("-")[0]
            dest = os.path.join(DIR, "imagen_destacada_%s_1024x500.png" % corto)
            if not os.path.exists(dest):
                dest = os.path.join(DIR, "imagen_destacada_1024x500.png")
            imgs = [("icon", [os.path.join(DIR, "icono_512.png")]),
                    ("featureGraphic", [dest]),
                    ("phoneScreenshots", capturas),
                    ("tenInchScreenshots", capturas)]
            for tipo, files in imgs:
                s.edits().images().deleteall(packageName=PKG, editId=edit, language=lang, imageType=tipo).execute()
                for f in files:
                    s.edits().images().upload(packageName=PKG, editId=edit, language=lang, imageType=tipo,
                                              media_body=MediaFileUpload(f, mimetype="image/png")).execute()
                print(lang, tipo, len(files))
        if probar:
            print("prueba: no se confirma")
        else:
            s.edits().commit(packageName=PKG, editId=edit).execute()
            print("ficha confirmada")
            ok = True
    finally:
        if not ok:
            s.edits().delete(packageName=PKG, editId=edit).execute()


if __name__ == "__main__":
    main()
