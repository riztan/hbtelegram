# hbtelegram
Class to facilitate the development of telegram bot from Harbour.

## Compilar la librería

```sh
hbmk2 hbtelegram.hbp
```

Genera `libhbtelegram.a`. Para usarla desde otro proyecto, instálala en la ruta de librerías de Harbour:

```sh
cp libhbtelegram.a /usr/local/lib/harbour/
```

## Probar el bot de ejemplo

Hay dos ejemplos en `test/`:

- **`bot.prg`** — el ejemplo mínimo: responde `/start` y `/xbase`.
- **`demo.prg`** — el demo completo y bilingüe (EN/ES). Muestra casi todas las
  capacidades de la librería: menús inline, teclado de respuesta, preguntas
  abiertas, confirmaciones, polls, fotos/documentos/audio, edición/borrado de
  mensajes, formato HTML y resolución de texto libre. Corre como poller
  persistente (no termina hasta que lo detengas).

1. Registra tu bot en Telegram vía [@BotFather](https://t.me/botfather).
2. Copia `test/bot_token.ch.example` a `test/bot_token.ch` y coloca tu token y nombre.
   > El archivo real está en `.gitignore`; nunca subas el token a un repositorio.
3. Compila y ejecuta el ejemplo que prefieras:

```sh
cd test
hbmk2 demo.prg        # o: hbmk2 bot.prg
./demo
```

4. En Telegram busca tu bot, abre un chat y selecciona "start". Verás los
   movimientos tanto localmente como en el bot.
5. Los archivos que el demo descarga (fotos, audio) se guardan en `test/media/`
   (gitignored) para no volver a descargarlos en cada ejecución.

## Uso básico

```xbase
oBot := TlgrmBot():New( BOT_TOKEN, BOT_NAME )
oBot:SetCommand( "/start", {|...| bot_Start(...) } )
oBot:SetCommand( "/ventas", {|...| bot_Ventas(...) }, { "informe de ventas", "las ventas" } )
```

El tercer parámetro de `SetCommand()` son frases clave (aliases) para resolver
texto libre con `ResolveCommandFromText()`.

## Notas

- Depende de `hbcurl` como transporte HTTP.
- La clase `TPublic`/`TObject` es 100% Harbour (no requiere `thbhash.c`).
- Puedes descargar y probar un ejemplo de hbtelegram (para Windows) en
  https://sourceforge.net/projects/hbtools/files/hbtelegram_tests/
