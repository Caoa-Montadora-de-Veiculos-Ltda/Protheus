#Include "Protheus.Ch"
#Include "Totvs.Ch"

/*/{Protheus.doc} ZFATF041
Relatório consolidado de baixas FIDC
@type user function
@author Victor Gisoldi Matos
@since 25/09/2026
@version 1.0
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
/*/
User Function ZFATF041()

Local lJob  := .F.
Local aFidc := {}

If lJob == .T.

    ZFATF041J

Else

    ZFATF041M

EndIf

Return 

/*/{Protheus.doc} ZFATF041J
    Executa o relatório via Job. Este será enviado por e-mail para as pessoas contidas no parâmetro.
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 29/09/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function ZFATF041J(param_name)

NotificaFalha( aFidc , cErro ) // Envia email de notificação de falha na leitura do arquivo
    
Return return_var

/*/{Protheus.doc} ZFATF041M
    Executa o relatório manual via Rotina do menu. Este será gerado em arquivo de excel.
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 29/09/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function nomeStaticFunction(param_name)
    


Return return_var

/*/{Protheus.doc} NotificaEmail
    (long_description)
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 20/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function NotificaEmail(aFidc , cMsgErr)

Local aMailDest     := StrTokArr( AllTrim(SuperGetMV("CMV_FAT026",,"victor.gmatos@caoa.com.br")),  ";" )
Local cMailDestino  := aMailDest[1]
Local cMailCopia    := ""
Local cAssunto	    := "Falha na leitura do arquivo de Retorno de Faturamento - Floor Plan"
Local cHtml         := ""
Local aAttach       := ""
Local lMsgErro      := .F.
Local lMsgOK        := .F.
Local cObservacao   := ""
Local cReplyTo	    := ""
Local cRotina       := "ZFATF040"
Local nErr          := 0

Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

cHtml := "<div style='font-family: Arial, sans-serif; font-size: 14px;'>"          
cHtml += "<p> Olá, " + cMailCopia + "</p>"
cHtml += "<p> Houve uma falha na leitura do arquivo de Retorno de Faturamento - Floor Plan.</p>"
cHtml += "<p> <strong>Nome do Arquivo:</strong> " + cArq + "</p>"
cHtml += "<p> <strong>Data da execução:</strong> " + DToC(Date()) + " " + time() + "</p>"
cHtml += "<p> Por favor, informe ao setor de T.I.</p>"
cHtml += "<p> <strong>Detalhe do erro:</strong></p>"
cHtml += "</div>"

If !Empty(aMsgErr)

    cHtml += "<table style='border-collapse: collapse; width: 100%;'>" // Estilo da tabela
    cHtml += "<thead>" // Cabeçalho da tabela
    cHtml += "  <tr>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>LOTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>DATA_LOTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>SEQUENCIAL</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>NOTA_FISCAL</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CHAVE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CHASSI</th>"
    cHtml += "  </tr>"
    cHtml += "</thead>"
    cHtml += "<tbody>" // Registros da tabela
    For nErr := 1 To Len(aMsgErr)

        cHtml += "  <tr>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][1][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][2][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][3][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][4][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][5][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][6][2] + " </td>"
        cHtml += "  </tr>"

    Next nErr
    cHtml += "</tbody>"
    cHtml += "</table>"

Else

    cHtml += " " + cMsgErr + " "

EndIf

cHtml += "<h5>Esse email foi gerado pela rotina " + cRotina + " no ambiente " + GetEnvServer() + " </h5>"     

lRes := U_ZGENMAIL( cMailDestino , cMailCopia , cAssunto , cHtml , aAttach , lMsgErro , lMsgOK , cRotina , cObservacao , cReplyTo )

return
