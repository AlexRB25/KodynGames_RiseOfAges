# Anuncios

Solo los ven quienes **no tienen el Game Pass Premium** de la temporada.
El código está en `scripts/net/ads.gd` (autoload `Ads`), copiado de Zombie War.

| Tipo | Cuándo | Premio |
|---|---|---|
| Pantalla completa | Al volver a la pantalla principal, cada 3 partidas. Nunca a media partida ni en el tutorial | — |
| Video con premio | Botón **VIDEO +20** junto a las monedas (lo pulsa el jugador) | 20 monedas, hasta 5 al día |

Las monedas las entrega Supabase (`roa_ad_reward`, en `supabase/anuncios.sql`): lleva el tope
diario y una espera de 20 s entre videos. Para cambiar el premio o el tope, edita
`roa_ad_coins()` y `roa_ad_daily()`. Mientras no se corra ese SQL, el botón no aparece.

## Estado (2026-12-04)

- App de AdMob creada: App ID `ca-app-pub-4677435818964998~9424122811` (en `project.godot`, `[admob]`).
- Intersticial: `ca-app-pub-4677435818964998/9148790642`. `test: false`.
- Bonificado: `ca-app-pub-4677435818964998/1270300628`.
- Sitio web de la ficha de Play = `https://zombie-masters.onrender.com/` (sitio estático de Zombie War, con la misma línea de AdMob). La web de Render de Rise of Ages es plan gratis: dormida, Render le contesta `Disallow` a Google y AdMob no verifica.

## Configuración (`data/online.json` → `ads`)

```json
"ads": {
  "test": true,
  "web_client": "",
  "android_interstitial": "ca-app-pub-XXXX/YYYY",
  "android_rewarded": "ca-app-pub-XXXX/ZZZZ",
  "ios_interstitial": "",
  "ios_rewarded": ""
}
```

- `test: true` usa los anuncios de prueba de Google. **Déjalo así hasta publicar**:
  hacer clic en tus propios anuncios reales puede cerrar tu cuenta de AdMob.
- `simulate: true` (o abrir el juego con `-- --ads-test`) muestra un anuncio falso de
  3 segundos en la PC. Prueba: `tests/ads_check.tscn -- --demo-tienda --ads-test` (con ventana).

## Por plataforma

- **Android — AdMob.** Plugin **Poing Studios v5.1.0** en `addons/admob` (copiado de Zombie War).
  Solo funciona en el **AAB** (perfil **Android Play**, con Gradle: `tools/compilar_aab.ps1`);
  el APK rápido sale sin anuncios.
  1. En admob.google.com: Apps → Agregar app → Android → "Sí, está en Play" y busca
     `com.kodyngames.riseofages`. Copia el **App ID** (`ca-app-pub-…~…`).
  2. Crea dos bloques: **Intersticial** y **Bonificado**. Copia sus IDs (`ca-app-pub-…/…`).
  3. App ID → `project.godot` → sección `[admob]`, `general/android/app_id="ca-app-pub-…~…"`
     (hoy usa el de prueba de Google, que es el valor por defecto).
  4. IDs de bloques → `data/online.json` → `android_interstitial` / `android_rewarded`,
     y `"test": false` solo en la versión que se sube a Play.
  5. Privacidad y mensajes → crea un mensaje **RGPD (Europa)**. El juego lo muestra solo donde
     la ley lo pide, y en Configuración sale "Privacidad de anuncios" para cambiarlo.
  6. app-ads.txt: AdMob te da una línea. Va en `server/public/app-ads.txt` si la web de la
     ficha de Play es la de Render.
  Los anuncios piden clasificación máxima **T** (adolescentes). El permiso
  `com.google.android.gms.permission.AD_ID` ya está en los perfiles de Android.
- **Web — H5 Games Ads (AdSense).** Pide acceso en AdSense ("Juegos H5"), pon tu `ca-pub-…`
  en `web_client` y publica. Sin `web_client` la Web no tiene anuncios.
- **iOS:** el plugin está, pero falta probarlo (y poner los IDs `ios_*`).
- **PC:** sin anuncios.

## Play Console

- **Contiene anuncios: Sí.**
- **Seguridad de los datos:** además de lo de la cuenta, «Dispositivo u otros IDs» (ID de
  publicidad, compartido, fin Publicidad) y los «Registros de fallas»/«Diagnóstico» que junta
  el SDK de AdMob. La política de privacidad (`/privacidad/`) ya lo explica.

## Sin probar todavía

- AdMob en un teléfono real. Lo que sí se probó: el flujo completo con el anuncio simulado
  y el SQL con PGlite.
