/** demo.prg — hbtelegram feature showcase bot.
 *
 *  A complete, self-contained example of almost everything you can do with
 *  the hbtelegram library. It runs as a persistent poller (long loop), so it
 *  stays alive answering commands and buttons until you kill it.
 *
 *  Compile from this directory:
 *      hbmk2 demo.prg
 *
 *  Run:
 *      ./demo
 *
 *  The bot token/name are read from bot_token.ch (see bot_token.ch.example).
 *  Files it downloads (pictures, audio, generated documents) are stored in
 *  the ./media/ subdirectory, which is gitignored.
 *
 *  Commands available (also try the free-text aliases, e.g. "help", "foto"):
 *      /start  /help  /lang  /whoami  /menu  /keyboard  /yesno  /si  /no
 *      /confirm  /confirme  /question  /cancelar  /poll  /photo  /document
 *      /voice  /edit  /delete  /html  /admin
 *
 *  Each handler below shows one (or two) library methods, with comments
 *  explaining what the code does.
 *
 *  NOTE about Harbour strings: this build does not interpret "\xNN" hex
 *  escapes nor the \" quote escape. Emoji/UTF-8 must be real characters in
 *  the source file, and a literal double quote is built with CHR(34).
 */

#include "tpy_hb.ch"
#include "bot_token.ch"

#define LINE   hb_eol() + repli("-", 50) + hb_eol()

STATIC hLang := { => }          // per-user language ("en" / "es") by telegram_id


PROCEDURE main()

   LOCAL oBot, oUpdates, oUpdate

   hb_CdpSelect( "UTF8" )

   oBot := TlgrmBot():New( BOT_TOKEN, BOT_NAME )
   IF oBot = NIL
      Alert( "Could not create the bot. Check bot_token.ch" )
      RETURN
   ENDIF

   Demo_RegisterCommands( oBot )

   ? "Polling started. Press Ctrl+C to stop."
   DO WHILE .T.
      oUpdates := oBot:getUpdates()
      IF !hb_isObject( oUpdates )
         hb_idleSleep( 5 )
         LOOP
      ENDIF

      WHILE !oUpdates:Eof()
         oUpdate := oUpdates:Current()
         IF hb_isNIL( oUpdate )
            oUpdates:Skip()
            LOOP
         ENDIF

         Demo_Process( oBot, oUpdate )

         oUpdates:Skip()
      ENDDO

      oUpdates:End()
      hb_idleSleep( 2 )
   ENDDO

RETURN


/** Registers every command. The third parameter of SetCommand() is an array
 *  of "aliases": free-text phrases that trigger the command through
 *  ResolveCommandFromText(). Commands are stored UPPERCASE internally.
 */
PROCEDURE Demo_RegisterCommands( oBot )

   oBot:SetCommand( "/start",    {|oF,oU,oM,oB| Demo_Start(   oF,oU,oM,oB ) }, { "hola", "hello", "ayuda" } )
   oBot:SetCommand( "/help",     {|oF,oU,oM,oB| Demo_Help(    oF,oU,oM,oB ) }, { "comandos", "commands" } )
   oBot:SetCommand( "/lang",     {|oF,oU,oM,oB| Demo_Lang(    oF,oU,oM,oB ) }, { "idioma", "language" } )
   oBot:SetCommand( "/whoami",   {|oF,oU,oM,oB| Demo_Whoami(  oF,oU,oM,oB ) }, { "quien soy", "who am i" } )
   oBot:SetCommand( "/menu",     {|oF,oU,oM,oB| Demo_Menu(    oF,oU,oM,oB ) }, { "menu", "opciones" } )
   oBot:SetCommand( "/keyboard", {|oF,oU,oM,oB| Demo_Keyboard(oF,oU,oM,oB ) } )
   oBot:SetCommand( "/yesno",    {|oF,oU,oM,oB| Demo_YesNo(   oF,oU,oM,oB ) } )
   oBot:SetCommand( "/si",       {|oF,oU,oM,oB| Demo_Si(      oF,oU,oM,oB ) } )
   oBot:SetCommand( "/no",       {|oF,oU,oM,oB| Demo_No(      oF,oU,oM,oB ) } )
   oBot:SetCommand( "/confirm",  {|oF,oU,oM,oB| Demo_Confirm( oF,oU,oM,oB ) } )
   oBot:SetCommand( "/confirme", {|oF,oU,oM,oB| Demo_Confirme(oF,oU,oM,oB ) } )
   oBot:SetCommand( "/question", {|oF,oU,oM,oB| Demo_Question(oF,oU,oM,oB ) } )
   oBot:SetCommand( "/cancelar", {|oF,oU,oM,oB| Demo_Cancelar(oF,oU,oM,oB ) } )
   oBot:SetCommand( "/poll",     {|oF,oU,oM,oB| Demo_Poll(    oF,oU,oM,oB ) }, { "encuesta" } )
   oBot:SetCommand( "/photo",    {|oF,oU,oM,oB| Demo_Photo(   oF,oU,oM,oB ) }, { "foto", "imagen" } )
   oBot:SetCommand( "/document", {|oF,oU,oM,oB| Demo_Document(oF,oU,oM,oB ) }, { "documento", "archivo" } )
   oBot:SetCommand( "/voice",    {|oF,oU,oM,oB| Demo_Voice(   oF,oU,oM,oB ) } )
   oBot:SetCommand( "/edit",     {|oF,oU,oM,oB| Demo_Edit(    oF,oU,oM,oB ) } )
   oBot:SetCommand( "/delete",   {|oF,oU,oM,oB| Demo_Delete(  oF,oU,oM,oB ) } )
   oBot:SetCommand( "/html",     {|oF,oU,oM,oB| Demo_Html(    oF,oU,oM,oB ) }, { "formato", "html" } )
   oBot:SetCommand( "/admin",    {|oF,oU,oM,oB| Demo_Admin(   oF,oU,oM,oB ) } )

RETURN


/** Dispatches every incoming update:
 *  - callback queries (button presses) are answered by oBot:Reply()
 *  - free text first tries ResolveCommandFromText (aliases), then shows help
 *  - command messages are handled by oBot:Reply()
 */
PROCEDURE Demo_Process( oBot, oUpdate )

   LOCAL oFrom, oMsg, cQuestion

   IF oUpdate:type = "callback_query"
      oBot:Reply()
      RETURN
   ENDIF

   IF !oUpdate:isDef( "message" )
      RETURN
   ENDIF

   oFrom := oUpdate:getFrom()
   oMsg  := oUpdate:message

   //-- Open question: a previous /question is waiting for a free-text reply.
   cQuestion := oBot:OpenQuestion( oFrom:id )
   IF !Empty( cQuestion )
      Demo_AnswerQuestion( oBot, oFrom, oUpdate, oMsg, cQuestion )
      RETURN
   ENDIF

   //-- Free text (no leading "/"): try aliases via ResolveCommandFromText().
   IF oMsg:isDef( "text" ) .AND. LEFT( ALLTRIM( oMsg:text ), 1 ) != "/"
      IF oBot:ResolveCommandFromText( oMsg:text, oFrom, oUpdate, oMsg )
         RETURN
      ENDIF
   ENDIF

   //-- Everything else goes through the command engine.
   oBot:Reply()

RETURN


/** Bilingual helper. Returns the English or Spanish text depending on the
 *  language stored for the given user (detected from Telegram's own
 *  "language_code" on first contact, or switched manually with /lang).
 */
FUNCTION Demo_T( cEn, cEs, oFrom )
   RETURN iif( Demo_UserLang( oFrom ) = "es", cEs, cEn )


/** Returns the stored language for a user ("en"/"es"). On first contact it
 *  reads Telegram's "language_code" from the user profile ("es" -> Spanish).
 */
FUNCTION Demo_UserLang( oFrom )
   LOCAL cLang := "en"

   IF hb_isObject( oFrom ) .AND. oFrom:IsDef( "id" ) .AND. !Empty( oFrom:id )
      IF !hb_hHasKey( hLang, oFrom:id )
         IF oFrom:IsDef( "language_code" ) .AND. !Empty( oFrom:language_code ) ;
            .AND. LOWER( oFrom:language_code ) = "es"
            hLang[ oFrom:id ] := "es"
         ELSE
            hLang[ oFrom:id ] := "en"
         ENDIF
      ENDIF
      cLang := hLang[ oFrom:id ]
   ENDIF

RETURN cLang


PROCEDURE Demo_Start( oFrom, oUpdate, oMsg, oBot )
   LOCAL cText

   cText := "<b>" + Demo_T( "Welcome to the hbtelegram demo bot!", ;
                            "Bienvenido al bot demo de hbtelegram!", oFrom ) ;
            + "</b>" + hb_eol() + hb_eol()

   cText += Demo_T( ;
      "This bot shows most of the things you can do with the <b>hbtelegram</b> library.", ;
      "Este bot muestra casi todo lo que puedes hacer con la libreria <b>hbtelegram</b>.", oFrom ) ;
            + hb_eol() + hb_eol()

   cText += Demo_T( "Tap the menu below or type /help to list all commands.", ;
                    "Toca el menu abajo o escribe /help para ver todos los comandos.", ;
                    oFrom )

   oBot:sendMessage( oFrom:id, cText )
   Demo_Menu( oFrom, oUpdate, oMsg, oBot )

RETURN


PROCEDURE Demo_Help( oFrom, oUpdate, oMsg, oBot )
   LOCAL cText, cCmds

   //-- getCommands() returns the hash of registered commands.
   cCmds := hb_valToExp( hb_hKeys( oBot:getCommands() ) )

   cText := "<b>" + Demo_T( "Available commands", "Comandos disponibles", oFrom ) + "</b>" + hb_eol() + hb_eol()
   cText += "<code>" + cCmds + "</code>" + hb_eol() + hb_eol()
   cText += Demo_T( "Also try free text: help, menu, foto, documento, encuesta, hola.", ;
                    "Tambien prueba texto libre: ayuda, menu, foto, documento, encuesta, hola.", ;
                    oFrom )
   oBot:sendMessage( oFrom:id, cText, oMsg )

RETURN


PROCEDURE Demo_Lang( oFrom, oUpdate, oMsg, oBot )
   LOCAL cText, cLang

   //-- Demo_UserLang() auto-detects on first contact; here we toggle it
   //-- for THIS user only (stored per-user in the hLang hash).
   cLang := Demo_UserLang( oFrom )
   IF cLang = "es"
      hLang[ oFrom:id ] := "en"
   ELSE
      hLang[ oFrom:id ] := "es"
   ENDIF
   oBot:setLang( hLang[ oFrom:id ] )

   cText := Demo_T( "Language set to English. " + Demo_Flag( "gb" ), ;
                    "Idioma configurado a Espanol. " + Demo_Flag( "es" ), ;
                    oFrom )
   oBot:sendMessage( oFrom:id, cText, oMsg )

RETURN


PROCEDURE Demo_Whoami( oFrom, oUpdate, oMsg, oBot )
   LOCAL oMe, cText

   //-- getMe() returns the bot's own profile (id, name, username).
   oMe := oBot:getMe()
   IF hb_isObject( oMe )
      cText := "<b>" + Demo_T( "Bot", "Bot", oFrom ) + ":</b> " + oMe:username + " (id " + oMe:id + ")" + hb_eol()
      cText += "<b>" + Demo_T( "First name", "Nombre", oFrom ) + ":</b> " + oMe:first_name + hb_eol() + hb_eol()
   ELSE
      cText := Demo_T( "Could not query getMe().", "No se pudo consultar getMe().", oFrom ) + hb_eol() + hb_eol()
   ENDIF

   //-- oFrom comes from the update and describes the user who wrote us.
   cText += "<b>" + Demo_T( "You", "Tu", oFrom ) + ":</b> " + oFrom:first_name
   IF oFrom:IsDef( "last_name" ) .AND. !Empty( oFrom:last_name )
      cText += " " + oFrom:last_name
   ENDIF
   cText += " (id " + oFrom:id + ")"
   IF oFrom:IsDef( "username" ) .AND. !Empty( oFrom:username )
      cText += " @" + oFrom:username
   ENDIF
   cText += hb_eol()

   oBot:sendMessage( oFrom:id, cText, oMsg )

RETURN


/** InlineChoice(): buttons shown below a message. Each button carries a
 *  callback_data that is routed back to the command engine as a "/..." token.
 */
PROCEDURE Demo_Menu( oFrom, oUpdate, oMsg, oBot )
   LOCAL aOptions

   aOptions := { ;
      { {"text" => Demo_Icon("cam") + " " + Demo_T( "Photo", "Foto", oFrom ),       "callback_data" => "/photo"} }, ;
      { {"text" => Demo_Icon("doc") + " " + Demo_T( "Document", "Documento", oFrom ),"callback_data" => "/document"} }, ;
      { {"text" => Demo_Icon("poll") + " " + Demo_T( "Poll", "Encuesta", oFrom ),    "callback_data" => "/poll"} }, ;
      { {"text" => Demo_Icon("edit") + " " + Demo_T( "Edit", "Editar", oFrom ),      "callback_data" => "/edit"} }, ;
      { {"text" => Demo_Icon("pencil") + " " + Demo_T( "Format", "Formato", oFrom ), "callback_data" => "/html"} }  }

   oBot:InlineChoice( oFrom:id, Demo_T( "Main menu", "Menu principal", oFrom ), aOptions, oMsg )

RETURN


/** KeyboardChoice(): a physical (reply) keyboard replaces the chat input line.
 */
PROCEDURE Demo_Keyboard( oFrom, oUpdate, oMsg, oBot )
   LOCAL aChoices

   aChoices := { ;
      { Demo_Icon("cam") + " " + Demo_T( "photo", "foto", oFrom ), ;
        Demo_Icon("doc") + " " + Demo_T( "document", "documento", oFrom ), ;
        Demo_Icon("poll") + " " + Demo_T( "poll", "encuesta", oFrom ) }, ;
      { "/help", "/lang" }  }

   oBot:KeyboardChoice( oFrom:id, Demo_T( "Choose one:", "Elige uno:", oFrom ), aChoices, .T., .T. )

RETURN


/** sendYesNo(): two buttons (Si/No) wired to the /si and /no commands.
 */
PROCEDURE Demo_YesNo( oFrom, oUpdate, oMsg, oBot )
   oBot:SendYesNo( oFrom:id, Demo_T( "Are you having fun?", "Te estas divirtiendo?", oFrom ), oMsg )
RETURN

PROCEDURE Demo_Si( oFrom, oUpdate, oMsg, oBot )
   oBot:sendMessage( oFrom:id, Demo_Icon("happy") + " " + Demo_T( "Great!", "Genial!", oFrom ) )
RETURN

PROCEDURE Demo_No( oFrom, oUpdate, oMsg, oBot )
   oBot:sendMessage( oFrom:id, Demo_Icon("sad") + " " + Demo_T( "Too bad!", "Que lastima!", oFrom ) )
RETURN


/** sendConfirmation(): uses cLang and the open-question id to build the
 *  /confirme <id>:SI|NO buttons.
 */
PROCEDURE Demo_Confirm( oFrom, oUpdate, oMsg, oBot )
   oBot:sendConfirmation( oFrom:id, Demo_T( "Confirm the operation?", ;
                                             "Confirmas la operacion?", oFrom ), oMsg )
RETURN

PROCEDURE Demo_Confirme( oFrom, oUpdate, oMsg, oBot )
   LOCAL cData, cResp, cText

   //-- The callback token looks like:  /confirme <id>:SI
   cData := oUpdate:callback_query:data
   cResp := UPPER( ATail( hb_aTokens( cData ) ) )
   IF "NO" $ cResp
      cText := Demo_T( "Operation <b>cancelled</b>.", "Operacion <b>cancelada</b>.", oFrom )
   ELSE
      cText := Demo_T( "Operation <b>confirmed</b>.", "Operacion <b>confirmada</b>.", oFrom )
   ENDIF
   oBot:sendMessage( oFrom:id, cText, oMsg )
RETURN


/** sendQuestion(): stores an open question id, then the next free-text
 *  message from that user is treated as the answer (see Demo_AnswerQuestion).
 */
PROCEDURE Demo_Question( oFrom, oUpdate, oMsg, oBot )
   oBot:sendQuestion( oFrom:id, "demo_question", ;
      Demo_T( "Type a free-text reply (any word).", ;
              "Escribe una respuesta libre (cualquier palabra).", oFrom ), oMsg )
RETURN

PROCEDURE Demo_AnswerQuestion( oBot, oFrom, oUpdate, oMsg, cQuestion )
   LOCAL cText

   //-- getOpenQuestionTime() shows how long ago the question was asked.
   cText := "<b>" + Demo_T( "Answer received", "Respuesta recibida", oFrom ) + "</b>" + hb_eol()
   IF oMsg:isDef( "text" )
      cText += oMsg:text + hb_eol() + hb_eol()
   ENDIF
   cText += Demo_T( "Your answer to question '", "Tu respuesta a la pregunta '", oFrom ) ;
        + cQuestion + "' " + Demo_T( "was registered.", "fue registrada.", oFrom ) + hb_eol()
   cText += "<i>" + Demo_T( "(type /cancelar to close it)", "(escribe /cancelar para cerrarla)", oFrom ) + "</i>"

   oBot:sendMessage( oFrom:id, cText, oMsg )
RETURN

PROCEDURE Demo_Cancelar( oFrom, oUpdate, oMsg, oBot )
   //-- clearQuestion() removes the pending question for this user.
   oBot:clearQuestion( oFrom:id )
   oBot:sendMessage( oFrom:id, Demo_T( "Question closed.", "Pregunta cerrada.", oFrom ), oMsg )
RETURN


/** SendPoll(): native Telegram poll. hOptionals can turn it into a quiz.
 */
PROCEDURE Demo_Poll( oFrom, oUpdate, oMsg, oBot )
   LOCAL aOptions, hOpts

   aOptions := { "Harbour", "xHarbour", "Clipper", "dBase" }
   hOpts    := { "is_anonymous" => .F., "allows_multiple_answers" => .F. }

   oBot:SendPoll( oFrom:id, Demo_T( "Which language do you love most?", ;
                                    "Cual lenguaje amas mas?", oFrom ), aOptions, hOpts )

   //-- A quiz variant: only one correct answer, shown at the end.
   aOptions := { "TPublic", "TLGRMBOT", "RCursor", "NetIO" }
   hOpts    := { "type" => "quiz", "correct_option_id" => 1, "is_anonymous" => .F. }
   oBot:SendPoll( oFrom:id, Demo_T( "What class did I see in hbtelegram today?", ;
                                    "Que clase vi en hbtelegram hoy?", oFrom ), aOptions, hOpts )

RETURN


/** sendPhoto(): uploads a local image (multipart). We download a sample
 *  image with curl if it is not already in ./media/.
 */
PROCEDURE Demo_Photo( oFrom, oUpdate, oMsg, oBot )
   LOCAL cFile, cCaption

   cFile := Demo_GetMedia( "harbour-logo.jpg", ;
              "https://www.harbour-project.com.br/art/harbour-logo.jpg" )
   IF Empty( cFile )
      oBot:sendMessage( oFrom:id, ;
         Demo_T( "Could not download the image. Is there internet access / curl installed?", ;
                 "No se pudo descargar la imagen. Hay acceso a internet / esta instalado curl?", oFrom ) )
      RETURN
   ENDIF

   cCaption := "<b>Harbour</b> - " + Demo_T( "the next-generation Clipper compatible compiler", ;
                                              "el compilador compatible con Clipper de proxima generacion", oFrom )
   oBot:sendPhoto( oFrom:id, cCaption, cFile, oMsg )

RETURN


/** sendDocument(): uploads any local file. We generate a small .txt file.
 */
PROCEDURE Demo_Document( oFrom, oUpdate, oMsg, oBot )
   LOCAL cFile, cContent

   cFile := "media/demo_document.txt"
   cContent := Demo_T( "hbtelegram demo document", "documento de demo de hbtelegram", oFrom ) + hb_eol()
   cContent += repli( "=", 40 ) + hb_eol()
   cContent += Demo_T( "Generated on:", "Generado el:", oFrom ) + " " + DToC( Date() ) + " " + Time() + hb_eol()
   cContent += Demo_T( "Sent with sendDocument() from Harbour.", ;
                       "Enviado con sendDocument() desde Harbour.", oFrom ) + hb_eol()
   hb_MemoWrit( cFile, cContent )

   oBot:sendDocument( oFrom:id, Demo_T( "Generated <b>from Harbour</b>", ;
                                        "Generado <b>desde Harbour</b>", oFrom ) + " " + Demo_Icon("ok"), cFile, oMsg )

RETURN


/** sendVoice(): uploads an audio file. We fetch a short MP3 sample first.
 */
PROCEDURE Demo_Voice( oFrom, oUpdate, oMsg, oBot )
   LOCAL cFile

   cFile := Demo_GetMedia( "sample-3s.mp3", ;
              "https://samplelib.com/lib/preview/mp3/sample-3s.mp3" )
   IF Empty( cFile )
      oBot:sendMessage( oFrom:id, Demo_T( "Could not download the audio sample.", ;
                                          "No se pudo descargar la muestra de audio.", oFrom ) )
      RETURN
   ENDIF

   oBot:sendVoice( oFrom:id, Demo_T( "A <b>3 second</b> sample", "Una muestra de <b>3 segundos</b>", oFrom ), cFile, oMsg )

RETURN


/** editMessageText(): change the text of a message already sent.
 *  We first send the message with Execute(), read its message_id from the
 *  reply, then edit it a moment later.
 */
PROCEDURE Demo_Edit( oFrom, oUpdate, oMsg, oBot )
   LOCAL hSent, nMsgId, cText

   cText := Demo_T( "This message will change in 3 seconds...", ;
                    "Este mensaje cambiara en 3 segundos...", oFrom )

   hSent := oBot:Execute( "sendMessage", ;
             { "chat_id" => oFrom:id, "text" => hb_StrToUtf8( cText ) } )
   IF !hb_isHash( hSent ) .OR. !hSent["ok"]
      RETURN
   ENDIF

   nMsgId := hSent["result"]["message_id"]
   hb_idleSleep( 3 )

   oBot:editMessageText( "<b>Edited!</b> " + Demo_T( "Now it says this.", ;
                        "Ahora dice esto.", oFrom ), ;
                          { "chat_id" => oFrom:id, "message_id" => nMsgId } )

RETURN


/** delMessage(): delete a message we sent earlier.
 */
PROCEDURE Demo_Delete( oFrom, oUpdate, oMsg, oBot )
   LOCAL hSent, nMsgId

   hSent := oBot:Execute( "sendMessage", ;
             { "chat_id" => oFrom:id, ;
               "text" => Demo_T( "This message will be deleted in 3 seconds...", ;
                                  "Este mensaje sera eliminado en 3 segundos...", oFrom ) } )
   IF !hb_isHash( hSent ) .OR. !hSent["ok"]
      RETURN
   ENDIF

   nMsgId := hSent["result"]["message_id"]
   hb_idleSleep( 3 )

   oBot:delMessage( oFrom:id, nMsgId )

RETURN


/** sendMessage() with parse_mode=HTML supports tags: b, i, u, code, pre, a.
 */
PROCEDURE Demo_Html( oFrom, oUpdate, oMsg, oBot )
   LOCAL cText

   cText := "<b>bold</b>, <i>italic</i>, <u>underline</u>, <s>strike</s>" + hb_eol()
   cText += "<code>code block</code>" + hb_eol()
   cText += "<pre>pre-formatted" + hb_eol() + "second line</pre>" + hb_eol()
   cText += "<a href=" + CHR(34) + "https://harbour.github.io" + CHR(34) + ">Harbour Project</a>"
   oBot:sendMessage( oFrom:id, cText, oMsg )

RETURN


/** getChatAdministrators(): works in groups/supergroups only; in a private
 *  chat Telegram will answer with an error code, which we just report.
 */
PROCEDURE Demo_Admin( oFrom, oUpdate, oMsg, oBot )
   LOCAL cResp, cText

   cResp := oBot:getChatAdministrators( oMsg:chat:id )
   IF Empty( cResp )
      oBot:sendMessage( oFrom:id, Demo_T( "No administrators (private chat? /bot not admin?)", ;
                                          "Sin administradores (chat privado? /bot no es admin?)", oFrom ), oMsg )
   ELSE
      cText := "<b>getChatAdministrators:</b>" + hb_eol() + "<code>" + cResp + "</code>"
      oBot:sendMessage( oFrom:id, cText, oMsg )
   ENDIF

RETURN


/** Downloads a file to ./media/ if it does not exist yet. Returns the local
 *  path, or "" on failure.
 */
FUNCTION Demo_GetMedia( cFileName, cURL )
   LOCAL cDir := "./media/", cPath

   cPath := cDir + cFileName
   IF FILE( cPath )
      RETURN cPath
   ENDIF

   hb_run( 'mkdir -p "' + cDir + '"' )

   hb_run( 'curl -s -o "' + cPath + '" "' + cURL + '"' )
   IF FILE( cPath )
      RETURN cPath
   ENDIF

RETURN ""


/** Returns a UTF-8 emoji icon. Since this Harbour build does not interpret
 *  "\xNN" escapes, the icons are declared here as real UTF-8 characters.
 */
FUNCTION Demo_Icon( cName )

   DO CASE
   CASE cName = "cam"     ; RETURN "" + hb_utf8Chr( 0x1F4F7 )   // photo
   CASE cName = "doc"     ; RETURN "" + hb_utf8Chr( 0x1F4C4 )   // document
   CASE cName = "poll"    ; RETURN "" + hb_utf8Chr( 0x1F5F3 )   // ballot
   CASE cName = "edit"    ; RETURN "" + hb_utf8Chr( 0x1F4CB )   // clipboard
   CASE cName = "pencil"  ; RETURN "" + hb_utf8Chr( 0x270D ) + hb_utf8Chr( 0xFE0F )   // pencil
   CASE cName = "happy"   ; RETURN "" + hb_utf8Chr( 0x1F601 )   // smile
   CASE cName = "sad"     ; RETURN "" + hb_utf8Chr( 0x1F625 )   // sad
   CASE cName = "ok"      ; RETURN "" + hb_utf8Chr( 0x2714 )    // check
   ENDCASE

RETURN ""


/** Returns a UTF-8 regional flag emoji.
 */
FUNCTION Demo_Flag( cCountry )
   LOCAL n1, n2

   IF cCountry = "gb"      ; n1 := 0x1F1EC ; n2 := 0x1F1E7
   ELSEIF cCountry = "es"  ; n1 := 0x1F1EA ; n2 := 0x1F1F8
   ELSE                    ; RETURN ""
   ENDIF

RETURN hb_utf8Chr( n1 ) + hb_utf8Chr( n2 )

//eof
