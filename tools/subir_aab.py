"""Sube build/android/RiseOfAges.aab a Google Play, pista de producción.

  python tools/subir_aab.py "Notas de la versión en español"

La llave de la cuenta de servicio está en ~/.playconsole.json (no se imprime).
"""
import os
import sys

import httplib2
from google.oauth2 import service_account
from google_auth_httplib2 import AuthorizedHttp
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

PKG = "com.kodyngames.riseofages"
AAB = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "android", "RiseOfAges.aab")


def main():
    notas = sys.argv[1] if len(sys.argv) > 1 else "Mejoras y correcciones."
    cr = service_account.Credentials.from_service_account_file(
        os.path.expanduser("~/.playconsole.json"),
        scopes=["https://www.googleapis.com/auth/androidpublisher"])
    http = httplib2.Http(timeout=1800)
    http.redirect_codes = set(http.redirect_codes) - {308}
    s = build("androidpublisher", "v3", http=AuthorizedHttp(cr, http=http), cache_discovery=False)
    edit = s.edits().insert(packageName=PKG, body={}).execute()["id"]
    ok = False
    try:
        req = s.edits().bundles().upload(packageName=PKG, editId=edit,
                                         media_body=MediaFileUpload(AAB, mimetype="application/octet-stream",
                                                                    resumable=True, chunksize=8 * 1024 * 1024))
        res = None
        while res is None:
            st, res = req.next_chunk()
            if st:
                print("subiendo %d %%" % int(st.progress() * 100))
        code = res["versionCode"]
        print("versionCode", code)
        s.edits().tracks().update(packageName=PKG, editId=edit, track="production", body={
            "track": "production",
            "releases": [{"versionCodes": [str(code)], "status": "completed",
                          "releaseNotes": [{"language": "es-419", "text": notas}]}],
        }).execute()
        s.edits().commit(packageName=PKG, editId=edit).execute()
        ok = True
        print("enviada a producción")
    finally:
        if not ok:
            s.edits().delete(packageName=PKG, editId=edit).execute()


if __name__ == "__main__":
    main()
