#INCLUDE "Protheus.ch"
#INCLUDE "Totvs.Ch"

/*
=====================================================================================
Programa.:              ZGENMAIL
Autor....:              CAOA - Evandro A Mariano dos Santos 
Data.....:              28/06/19
Descricao / Objetivo:   Função para enviar e-mail
Doc. Origem:
Solicitante:            TI
Uso......:
Obs......:
=====================================================================================
*/
User Function ZGENMAIL(	Param01		,Param02	,Param03	,Param04	,Param05	,Param06	,Param07	,Param08, 	Param09		, Param10, Param11	)
	//		  		  (cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,Rotina,	Observação	, cReplyTo, cFrom	)

	Local oMailServer 	:= Nil
	Local cRotina		:= Param08
	Local nSMTPPort   	:= IIF(cRotina == "CFG10EGR", 0, GetMV("MV_PORSMTP"))   			// Porta SMTP.
	Local cSMTPAddr   	:= IIF(cRotina == "CFG10EGR", "smtp.caoa.com.br:587", AllTrim( GetMV("MV_RELSERV") ))  	// Endereco SMTP.
	Local cUserAut     	:= IIF(cRotina == "CFG10EGR", "caoa_totvs_prd@caoa.com.br", AllTrim( GetMV("MV_RELACNT") )) 	// Conta a ser utilizada no envio de E-Mail para os relatorios.
	Local cPassAut     	:= IIF(cRotina == "CFG10EGR", "C@0AT0tvs*!", GetMV("MV_RELPSW"))  				// Senha da Conta de E-Mail para envio de relatorios.
	Local lAutentica  	:= IIF(cRotina == "CFG10EGR", .T., GetMV("MV_RELAUTH")) 				// Servidor de EMAIL necessita de Autenticacao?
	Local nSMTPTime	  	:= IIF(cRotina == "CFG10EGR", 120, GetMV("MV_RELTIME")) 				// Timeout no Envio de EMAIL.
	Local lSSL        	:= IIF(cRotina == "CFG10EGR", .F., GetMV("MV_RELSSL"))  				// Define se o envio e recebimento de e-mails na rotina SPED utilizara conexao segura (SSL).
	Local lTLS        	:= IIF(cRotina == "CFG10EGR", .F., GetMV("MV_RELTLS"))  				// Informe se o servidor de SMTP possui conexao do tipo segura ( SSL/TLS ).
	Local nError      	:= 0  								// Controle de Erro.
	Local nPortAddSrv 	:= 0
	Local nX          	:= 0
	Local lRetorno    	:= .F.
	Local xRet			:= .T.
	Local lMsgErro		:= Param06
	Local lMsgOk		:= Param07
	Local cAnexos		:= ""
	Local cObsMail		:= Param09
	Local cSendError	:= ""

	Local cTo       	:= ""
	Local cCc       	:= ""
	Local cSubject  	:= ""
	Local cBody     	:= ""
	Local aAttach		:= 	{}
	Local cFrom     	:=	AllTrim(GetMV("MV_RELACNT",.F.,""))  	// E-mail utilizado no campo FROM no envio de relatorios por e-mail
	Local cBcc      	:= 	""
	Local cReplyTo  	:= ""
	//Local cFrom     	:= ""	// E-mail utilizado no campo FROM no envio de relatorios por e-mail

	Local	nxi 		:= 0
	Local	nxj 		:= 0

	Default lAuto     	:= .F.
	Default cCodEnt   	:= ""
	Default Param01     := ""
	Default Param02     := ""
	Default Param03     := ""
	Default Param04     := ""
	Default Param05		:=	{}
	Default Param06		:=	.F.
	Default Param07		:=	.F.
	Default Param08		:=	""
	Default Param09		:=	""
	Default Param10     := ""
	Default Param11     := ""

	Default	aAttach		:= {}
	Default cBcc      	:= ""
	Default cCodEnt   	:= ""
	Default lAuto     	:= .F.

	cTo       	:= Param01
	cCc       	:= Param02
	cSubject  	:= Param03
	cBody     	:= Param04
	cReplyTo  	:= Param10
	cFrom     	:= Param11  	// E-mail utilizado no campo FROM no envio de relatorios por e-mail

	If Empty(cFrom)
		cFrom := IIF(cRotina == "CFG10EGR", "caoa_totvs_prd@caoa.com.br", AllTrim( GetMV("MV_RELACNT",.F.,"") ))
	EndIf

	If ValType(Param05) == "C"
		aAttach := STRTOKARR( Param05, "," )
	ElseIf ValType(Param05) == "A"
		aAttach := Param05
	EndIf

	lMsgErro			:= Param06
	lMsgOk				:= Param07

	cRotina				:= Param08
	nSMTPPort   		:= IIF(cRotina == "CFG10EGR", 0, GetMV("MV_PORSMTP"))   			// Porta SMTP.
	cSMTPAddr   		:= IIF(cRotina == "CFG10EGR", "smtp.caoa.com.br:587", AllTrim( GetMV("MV_RELSERV") ))  	// Endereco SMTP.
	cUserAut     		:= IIF(cRotina == "CFG10EGR", "caoa_totvs_prd@caoa.com.br", AllTrim( GetMV("MV_RELACNT") )) 	// Conta a ser utilizada no envio de E-Mail para os relatorios.
	cPassAut     		:= IIF(cRotina == "CFG10EGR", "C@0AT0tvs*!", GetMV("MV_RELPSW"))  				// Senha da Conta de E-Mail para envio de relatorios.
	lAutentica  		:= IIF(cRotina == "CFG10EGR", .T., GetMV("MV_RELAUTH")) 				// Servidor de EMAIL necessita de Autenticacao?
	nSMTPTime	  		:= IIF(cRotina == "CFG10EGR", 120, GetMV("MV_RELTIME")) 				// Timeout no Envio de EMAIL.
	lSSL        		:= IIF(cRotina == "CFG10EGR", .F., GetMV("MV_RELSSL"))  				// Define se o envio e recebimento de e-mails na rotina SPED utilizara conexao segura (SSL).
	lTLS        		:= IIF(cRotina == "CFG10EGR", .F., GetMV("MV_RELTLS"))  				// Informe se o servidor de SMTP possui conexao do tipo segura ( SSL/TLS ).
	cFrom     			:= IIF(cRotina == "CFG10EGR", "caoa_totvs_prd@caoa.com.br", AllTrim( GetMV("MV_RELACNT",.F.,"") ))  	// E-mail utilizado no campo FROM no envio de relatorios por e-mail

	cObsMail			:= Param09

	cReplyTo  			:= Param10
	oMailServer := TMailManager():New()

// Usa SSL, TLS ou nenhum na inicializacao
	If lSSL
		oMailServer:SetUseSSL(lSSL)
	ElseIf lTLS
		oMailServer:SetUseTLS(lTLS)
	Endif

// Inicializacao do objeto de Email
	If nError == 0
		//Prioriza se a porta está no endereço correto
		nPortAddSrv := AT(":",cSMTPAddr)

		If nPortAddSrv > 0
			nSMTPPort := Val(Substr(cSMTPAddr, nPortAddSrv + 1,Len(cSMTPAddr)))
			cSMTPAddr := Substr(cSMTPAddr, 0, nPortAddSrv - 1)
		EndIf

		nError := oMailServer:Init("",cSMTPAddr,cUserAut,cPassAut,,nSMTPPort)
		If nError <> 0
			cSendError := "[ZGENMAIL] Falha ao conectar:"+ oMailServer:GetErrorString(nError)
			If lMsgErro
				Aviso("Erro de Conexão",cSendError,{"&Ok"},, )
			Else
				Conout(cSendError)
			EndIf
		EndIf
	Endif

// Define o Timeout SMTP
	If ( nError == 0 .And. oMailServer:SetSMTPTimeout(nSMTPTime) <> 0 )
		cSendError := "[ZGENMAIL] Falha ao definir timeout"
		nError := 1
		If lMsgErro
			Aviso("Erro de Conexão",cSendError,{"&Ok"},,)
		Else
			Conout(cSendError)
		EndIf
	EndIf

// Conecta ao servidor
	If nError == 0
		nError := oMailServer:SmtpConnect()
		If nError <> 0
			cSendError := "[ZGENMAIL] Falha ao conectar: " + oMailServer:GetErrorString(nError)
			If lMsgErro
				Aviso("Erro de Conexão",cSendError,{"&Ok"},,)
			Else
				Conout(cSendError)
			EndIf
			oMailServer:SMTPDisconnect()
		EndIf
	EndIf

// Realiza autenticacao no servidor
	If nError == 0 .And. lAutentica
		nError	:= oMailServer:SmtpAuth(cUserAut,cPassAut)
		If nError <> 0
			cSendError := "[ZGENMAIL] Falha ao autenticar "+ oMailServer:GetErrorString(nError)
			If lMsgErro
				Aviso("Erro de Conexão",cSendError,{"&Ok"},, )
			Else
				Conout(cSendError)
			EndIf
			oMailServer:SMTPDisconnect()
		EndIf
	EndIf

	If nError == 0

		oMessage := TMailMessage():New()
		oMessage:Clear()

		//Validação para retirar e-mail duplicados para envio oMessage:cTo
		ArrcTo		:= 	{}
		_cArrcTo	:=	{}
		cToValid	:=	""
		nPoscTo 	:=	0
		_cXCto    	:=	""
		nxi 		:= 0
		nxj 		:= 0
    	If !Empty(cTo)
        	ArrcTo := StrTokArr(cTo,";")
        	If Len(ArrcTo) > 0
            	For nxi := 1 To Len(ArrcTo)
					_cXCto    :=  ArrcTo[nxi]   //E-mail
					nPoscTo 	:=	aScan(_cArrcTo, {|x| AllTrim(Upper(x[1])) == AllTrim(Upper(_cXCto)) }) // Pesquisa se e-mail existe;
					If nPoscTo = 0 .And. !Empty(_cXCto)
						AADD(_cArrcTo,{_cXCto})    //  Adiciono E-mail
					Endif
				Next nxi
				If Len(_cArrcTo) > 0
					For nxj := 1 To Len(_cArrcTo)
						cToValid	+=	_cArrcTo[nxj][1] + ';'   //E-mail
					Next nxj	
				Endif
				If Empty(cToValid)
					Conout("[ZGENMAIL] Não há destinatarios " + cToValid + " informados!")
				Else
					cTo	:=	cToValid
				Endif
    	    Endif
	    Endif


		//Validação para retirar e-mail duplicados para envio oMessage:cCc
		ArrcCc		:= 	{}
		_cArrcCc	:=	{}
		cCcValid	:=	""
		nPoscCc 	:=	0
		_cXcCc    	:=	""
		nxi 		:= 0
		nxj 		:= 0
    	If !Empty(cCc)
        	ArrcCc := StrTokArr(cCc,";")
        	If Len(ArrcCc) > 0
            	For nxi := 1 To Len(ArrcCc)
					_cXcCc    :=  ArrcCc[nxi]   //E-mail
					nPoscCc 	:=	aScan(_cArrcCc, {|x| AllTrim(Upper(x[1])) == AllTrim(Upper(_cXcCc)) }) // Pesquisa se e-mail existe;
					nPoscTo 	:=	aScan(_cArrcTo, {|x| AllTrim(Upper(x[1])) == AllTrim(Upper(_cXcCc)) }) // Pesquisa se e-mail existe;
					If nPoscCc = 0 .And. nPoscTo = 0 .And.!Empty(_cXcCc)
						AADD(_cArrcCc,{_cXcCc})    //  Adiciono E-mail
					Endif
				Next nxi
				If Len(_cArrcCc) > 0
					For nxj := 1 To Len(_cArrcCc)
						cCcValid	+=	_cArrcCc[nxj][1] + ';'   //E-mail
					Next nxj	
				Endif
				If Empty(cCcValid)
					Conout("[ZGENMAIL] Não há Destinatarios em Cópias " + cCcValid + " informados!")
				Else
					cCc	:=	cCcValid
				Endif
    	    Endif
	    Endif
		oMessage:cFrom    := cFrom
		oMessage:cTo      := cTo
		oMessage:cCc      := cCc
		oMessage:cBcc     := cBcc
		oMessage:cSubject := cSubject
		oMessage:cBody    := cBody
		If !Empty(cReplyTo)
			//VERIFICA SE O ENVIO DO EMAIL JÁ CONSTA NO cTo OU cCc, CASO ESTEJA NÃO NO REPLY
			If ( AllTrim(UPPER(cReplyTo)) $ AllTrim(UPPER(cTo)) .Or. AllTrim(UPPER(cReplyTo)) $ AllTrim(UPPER(cCc)) )
			Else
				oMessage:cReplyTo := cReplyTo
			EndIf
		EndIf
		If Len(aAttach) > 0
			For nX := 1 To Len(aAttach)
				xRet := oMessage:AttachFile(aAttach[nX])
				If xRet < 0
					If lMsgErro
						Aviso("[ZGENMAIL] Enviar email - Anexos",;
								"O arquivo " + ATail(StrTokArr(aAttach[nX],"\")) + " não foi anexado!",;
								{"&Ok"},2)
					Else
						Conout("[ZGENMAIL] O arquivo " + aAttach[nX] + " não foi anexado!")
					EndIf
					Return .F. 
				EndIf
					//Grava nome do arquivo para salvar no Log.
				cAnexos	+= aAttach[nX] +CRLF
			Next nX
		EndIf

		nError := oMessage:Send( oMailServer )

		If nError <> 0 // nError = 67 EMAIL DESTINO @CAOAMONTADORA | @CAOA INEXISTENTE ; 12 FROM DIFERENTE DA CONTA EMAIL AUTENTICADA
			cSendError := "[ZGENMAIL] Falha no envio do Email - " + "{" + CVALTOCHAR( nError ) + "} " + oMailServer:GetErrorString(nError)
			If lMsgErro
				Aviso("Erro de Envio",cSendError,{"&Ok"},,)
			Else
				Conout(cSendError)
			EndIf
		Else
			lRetorno := .T.
			//Id 278 - Retirada dependência de apenas apresentar msg de sucesso quando o parâmetro lMsgErro estiver como .T.
			If lMsgErro
				If lMsgOk
					Aviso("Finalizado.","[ZGENMAIL] Email enviado com sucesso...",{"&Ok"},,)
				EndIf
			Else
				Conout("[ZGENMAIL] Email enviado com sucesso.")
			EndIf
		EndIf

		oMailServer:SmtpDisconnect()

		
		//Grava Tabela de Log, envio de e-mail
		RecLock("SZU",.T.)
			SZU->ZU_FILIAL	:= xFilial("SZU")
			SZU->ZU_DATA	:= DDataBase
			SZU->ZU_HORA	:= Time()
			SZU->ZU_STATUS	:= If(lRetorno , "1",	"2")
			SZU->ZU_ROTINA	:= cRotina
			SZU->ZU_USER	:= If(Empty(LogUserName()),"JOB-SCHEDULE",LogUserName())
			SZU->ZU_FROM	:= cFrom
			SZU->ZU_TO		:= cTo
			SZU->ZU_CC		:= cCc
			SZU->ZU_BCC		:= cBCc
			SZU->ZU_REPLYTO	:= cReplyTo
			SZU->ZU_SUBJECT	:= cSubject
			SZU->ZU_BODY	:= cBody
			SZU->ZU_ATTACH	:= cAnexos
			SZU->ZU_OBSERV	:= If(lRetorno , cObsMail, cObsMail +" - "+ cSendError) 
		SZU->(MsUnlock())
		
		
	EndIf
Return(lRetorno)

/*
=================================================================================================
Programa.:              ZMAILJOB
Autor....:              Gilvan Reis  
Data.....:              20/03/26
Descricao / Objetivo:   Função para enviar e-mail com os sem anexos com chamada via thread/job
Doc. Origem:
Solicitante:            Projeto CAOA - ID 000678
Uso......:
Obs......:
=================================================================================================
*/
User Function ZMAILJOB(cPara,cMailCC,cAssunto,cCorpo,aAnexos,lMostraLog,lMsgErro,lMsgOK,cRotina,cObsMail,cReplyTo,_aMatriz)
  
    Local nAtual       := 0
    Local lRet         := .T.
    Local oMsg         := Nil
    Local oSrv         := Nil
    Local nRet         := 0
	Local nPortAddSrv  := 0
	Local nSMTPPort    := 0  
	Local cSMTPAddr    := "" 
    Local cFrom        := "" 
    Local cUserAut     := "" 
    Local cPassAut     := "" 
    Local nTimeOut     := 0  
	Local lUsaTLS      := .F.
    Local cLog         := ""
	Local cAnexos	   := ""
    Default cPara      := ""
	Default cMailCC    := ""
    Default cAssunto   := ""
	Default cBcc       := ""
    Default cCorpo     := ""
	Default cObsMail   := ""
	Default cReplyTo   := ""
    Default aAnexos    := {}
	Default _aMatriz   := {}
    Default lMostraLog := .F.

	IF Alltrim(cRotina) == "MT094END"
		//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
		RpcSetEnv(_aMatriz[1],_aMatriz[2],,,"COM")
	Endif

	nSMTPPort    := IIF(cRotina == "CFG10EGR", 0, GetMV("MV_PORSMTP")) // Porta SMTP.
	cSMTPAddr    := IIF(cRotina == "CFG10EGR", "smtp.caoa.com.br:587", AllTrim( GetMV("MV_RELSERV") ))  
    cFrom        := Alltrim(GetMV("MV_RELACNT"))
    cUserAut     := IIF(cRotina == "CFG10EGR", "caoa_totvs_prd@caoa.com.br", AllTrim( GetMV("MV_RELACNT") )) 	// Conta a ser utilizada no envio de E-Mail para os relatorios.
    cPassAut     := IIF(cRotina == "CFG10EGR", "C@0AT0tvs*!", GetMV("MV_RELPSW"))  
    nTimeOut     := GetMV("MV_RELTIME")
	lUsaTLS      := IIF(cRotina == "CFG10EGR", .F., GetMV("MV_RELTLS")) 
   
  	If Empty(cFrom)
		cFrom := IIF(cRotina == "CFG10EGR", "caoa_totvs_prd@caoa.com.br", AllTrim( GetMV("MV_RELACNT",.F.,"") ))
	EndIf

    If Empty(cPara) .Or. Empty(cAssunto) .Or. Empty(cCorpo)
        cLog += "[ZMAILJOB] 001 - Destinatario, Assunto ou Corpo do e-Mail vazio(s)!" + CRLF
		Conout(cLog)
        lRet := .F.
    EndIf
  
    If lRet
        //Cria mensagem
        oMsg := TMailMessage():New()
        oMsg:Clear()
  
        oMsg:cFrom    := cFrom
        oMsg:cTo      := cPara
		oMsg:cCc      := cMailCC
		oMsg:cBcc     := cBcc
        oMsg:cSubject := cAssunto
        oMsg:cBody    := cCorpo
		If !Empty(cReplyTo)
			oMsg:cReplyTo := cReplyTo
		EndIf
  
        //Adiciona os anexos
        For nAtual := 1 To Len(aAnexos)

            If File(aAnexos[nAtual])
  
                nRet := oMsg:AttachFile(aAnexos[nAtual])
                If nRet < 0
                    cLog += "[ZMAILJOB] 002 - Nao foi possivel anexar o arquivo '"+aAnexos[nAtual]+"'!" + CRLF
					ConOut(cLog)
                EndIf

				cAnexos	+= aAnexos[nAtual] +CRLF
  
            Else
                cLog += "[ZMAILJOB] 003 - Arquivo '"+aAnexos[nAtual]+"' nao encontrado!" + CRLF
				ConOut(cLog)
            EndIf
        Next
  
        oSrv := tMailManager():New()
  
        If lUsaTLS
            oSrv:SetUseTLS(.T.)
        EndIf

		nPortAddSrv := AT(":",cSMTPAddr)

		If nPortAddSrv > 0
			nSMTPPort := Val(Substr(cSMTPAddr, nPortAddSrv + 1,Len(cSMTPAddr)))
			cSMTPAddr := Substr(cSMTPAddr, 0, nPortAddSrv - 1)
		EndIf
  
        //Inicializa conexão
        nRet := oSrv:Init("",cSMTPAddr,cUserAut,cPassAut,,nSMTPPort)
        If nRet != 0
            cLog += "[ZMAILJOB] 004 - Nao foi possivel inicializar o servidor SMTP: " + oSrv:GetErrorString(nRet) + CRLF
			ConOut(cLog)
            lRet := .F.
        EndIf
  
        If lRet

            nRet := oSrv:SetSMTPTimeout(nTimeOut)
            If nRet != 0
                cLog += "[ZMAILJOB] 005 - Nao foi possivel definir o TimeOut '"+cValToChar(nTimeOut)+"'" + CRLF
				ConOut(cLog)
            EndIf
  
            nRet := oSrv:SMTPConnect()
            If nRet <> 0
                cLog += "[ZMAILJOB] 006 - Nao foi possivel conectar no servidor SMTP: " + oSrv:GetErrorString(nRet) + CRLF
				ConOut(cLog)
                lRet := .F.
            EndIf
  
            If lRet
                
                nRet := oSrv:SmtpAuth(cFrom, cPassAut)
                If nRet <> 0
                    cLog += "[ZMAILJOB] 007 - Nao foi possivel autenticar no servidor SMTP: " + oSrv:GetErrorString(nRet) + CRLF
					ConOut(cLog)
                    lRet := .F.
                EndIf
  
                If lRet
                    nRet := oMsg:Send(oSrv)
                    If nRet <> 0
                        cLog += "[ZMAILJOB] 008 - Nao foi possivel enviar a mensagem: " + oSrv:GetErrorString(nRet) + CRLF
						ConOut(cLog)
                        lRet := .F.
                    EndIf
                EndIf
  
                //Disconecta do servidor
                nRet := oSrv:SMTPDisconnect()
                If nRet <> 0
                    cLog += "[ZMAILJOB] 009 - Nao foi possivel disconectar do servidor SMTP: " + oSrv:GetErrorString(nRet) + CRLF
					ConOut(cLog)
                EndIf
            EndIf
        EndIf
    EndIf
  
    If !Empty(cLog)
        cLog := "[ZMAILJOB] Falha no envio do Email - "+dToC(Date())+ " " + Time() + CRLF + CRLF + cLog
        ConOut(cLog)
    EndIf

	//Grava Tabela de Log, envio de e-mail
	RecLock("SZU",.T.)
		SZU->ZU_FILIAL	:= xFilial("SZU")
		SZU->ZU_DATA	:= DDataBase
		SZU->ZU_HORA	:= Time()
		SZU->ZU_STATUS	:= If(lRet , "1",	"2")
		SZU->ZU_ROTINA	:= cRotina
		SZU->ZU_USER	:= If(Empty(LogUserName()),"JOB-SCHEDULE",LogUserName())
		SZU->ZU_FROM	:= cFrom
		SZU->ZU_TO		:= cPara
		SZU->ZU_CC		:= cMailCC
		SZU->ZU_BCC		:= cBCc
		SZU->ZU_REPLYTO	:= cReplyTo
		SZU->ZU_SUBJECT	:= cAssunto
		SZU->ZU_BODY	:= cCorpo
		SZU->ZU_ATTACH	:= cAnexos
		SZU->ZU_OBSERV	:= If(lRet , cObsMail, cObsMail +" - "+ cLog) 
	SZU->(MsUnlock())
  
Return lRet
