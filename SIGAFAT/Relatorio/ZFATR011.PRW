#Include "Protheus.Ch"
#Include "Totvs.Ch"

/*/{Protheus.doc} ZFATR011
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
User Function ZFATR011()

Local _lJob 		:= IsBlind()										As Logical
Local _lAbre		:= .F.												As Logical
Local _lRet																As Logical
Local _nPos																As Numeric 
Local _cEmpresa															As Character	
Local _cFilial															As Character

Begin Sequence

	_cMsg := "[ ZFATF040 ] - Iniciando a leitura do arquivo de Retorno do Faturamento (Floor Plan - CAOA)"
	U_ZGenConOut( _cMsg, "ZFATJ040")

	//sendo job testar parametros
	If _lJob

		If ValType(_aParam) == "A"

			_cEmpresa 	:=  _aParam[1]
			_cFilial 	:=  _aParam[2]
			U_ZGenConOut("INICIANDO EMPRESA " + _cEmpresa)
			U_ZGenConOut("INICIANDO FILIAL "  + _cFilial)
			RpcClearEnv()
			RpcSetType(3)
			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"
			_lAbre		:= .T.

		ElseIf Type("cFilAnt") <> "C"

			_cEmpresa	:=	"01"
			_cFilial	:=  "2010022001"
			U_ZGenConOut("INICIANDO EMPRESA "+_cEmpresa)
			U_ZGenConOut("INICIANDO FILIAL "+_cFilial)
			RpcClearEnv()
			RpcSetType(3)
			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"
			_lAbre		:= .T.

		EndIf

        If !LockByName("ZFATJ040",.T.,.T.)  

            //tentar locar por 10 segundos caso não consiga não prosseguir
            _lRet := .F.

            For _nPos := 1 To 10

                Sleep( 1000 ) // Para o processamento por 1 segundo

                If LockByName("ZFATJ040",.T.,.T.)

                    _lRet := .T.

                EndIf

            Next	

            If !_lRet

                If !_lJob

                    MsgInfo("Já existe um processamento em execução rotina ZFATJ040, aguarde!")

                Endif 

                _cMsg := "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ040] Já existe um processamento em execução, aguarde!"
                U_ZGenConOut( _cMsg, "ZFATJ040")
                Break

            EndIf

        EndIf
    
    EndIf

    If !_lJob

		FWMsgRun(,{| _oSay | ZFATR011M(_lJob) },,"Buscando arquivo de Retorno do Faturamento para leitura, aguarde...")

	Else

		U_ZGenConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ040] Iniciado a leitura do arquivo de Retorno do Faturamento")
		ZFATR011J(_lJob)

	Endif

	UnLockByName("ZFATJ040",.T.,.T.)
	_cMsg	:= "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ040] Finalizado a leitura do arquivo de Retorno do Faturamento"
	U_ZGenConOut( _cMsg, "ZFATJ040")

End Sequence

//Caso abriu o processo empresa e filial tem que fechar
If  _lAbre	

	Reset Environment
	
Endif

Return 

/*/{Protheus.doc} ZFATR011J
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
Static Function ZFATR011J(param_name)

NotificaFalha( aFidc , cErro ) // Envia email de notificação de falha na leitura do arquivo
    
Return return_var

/*/{Protheus.doc} ZFATR011M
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
Static Function ZFATR011M(param_name)
    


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
Local cAssunto	    := "Pagamentos Efetivados - FIDC"
Local cHtml         := ""
Local aAttach       := ""
Local lMsgErro      := .F.
Local lMsgOK        := .F.
Local cObservacao   := ""
Local cReplyTo	    := ""
Local cRotina       := "ZFATR011"
Local n             := 0

Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

cHtml := "<div style='font-family: Arial, sans-serif; font-size: 14px;'>"          
cHtml += "<p> Olá, " + cMailCopia + "</p>"
cHtml += "<p> Segue abaixo a lista dos Pagamentos Efetivados - FIDC </p>"
//cHtml += "<p> <strong>Nome do Arquivo:</strong> " + cArq + "</p>"
cHtml += "<p> <strong>Data da execução:</strong> " + DToC(Date()) + " " + time() + "</p>"
//cHtml += "<p> Por favor, informe ao setor de T.I.</p>"
cHtml += "<p> <strong>Detalhes:</strong></p>"
cHtml += "</div>"

If !Empty(aFidc)

    cHtml += "<table style='border-collapse: collapse; width: 100%;'>" // Estilo da tabela
    cHtml += "<thead>" // Cabeçalho da tabela
    cHtml += "  <tr>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CNPJ</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>NOME_CLIENTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>NOTA_FISCAL</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>SERIE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>LOTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>VALOR</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>DATA_LOTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>SEQUENCIAL</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CHAVE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CHASSI</th>"
    cHtml += "  </tr>"
    cHtml += "</thead>"
    cHtml += "<tbody>" // Registros da tabela
    For n := 1 To Len(aFidc)

        cHtml += "  <tr>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][01][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][02][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][03][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][04][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][05][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][06][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][07][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][08][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][09][02] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aFidc[n][10][02] + " </td>"
        cHtml += "  </tr>"

    Next n
    cHtml += "</tbody>"
    cHtml += "</table>"

Else

    cHtml += " " + cMsgErr + " " // Caso não tenha registros de Pagamentos Efetivados

EndIf

cHtml += "<h5>Este e-mail foi gerado pela rotina " + cRotina + " no ambiente " + GetEnvServer() + " </h5>"     

lRes := U_ZGENMAIL( cMailDestino , cMailCopia , cAssunto , cHtml , aAttach , lMsgErro , lMsgOK , cRotina , cObservacao , cReplyTo )

return
