#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE 'fileio.ch'
#Include "fw-tlpp-object.th"

#define CRLF chr(13) + chr(10)

/*/{Protheus.doc} ZFATF31B
Funcionalidades relacionadas a E-mail e Logs 
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		
https://codigofacil.com.br/editor-html/
/*/


/////////////////////////////////////////////////////////////////////
/*/{Protheus.doc} U_ZFAT31ES
Envia E-mail para Aprovação 
__cStatus 1=Aprovado 	2=Aprovado Alçada  3=Reprovado   5=Estorno
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		
/*/
Function U_ZFAT31ES(_cTipoSCR, _cNumDoc, _cCodProd, _cAssunto, _nRegDoc, _lAprovado, _lRejeitado)
Local __cStatus                                                                                  As CHARACTER            
Local _cNomeAprov                                                                               As CHARACTER            
Local _cMens																					As CHARACTER
Local _cAliasPesq  	:= GetNextAlias()															As CHARACTER
Local _cObs 																					As CHARACTER
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))								As CHARACTER

Local _lMens        := IsBlind()                                                                As LOGICAL
//Local _lEnviado     := .F.                                                                      As LOGICAL

Local _aStatus      := {"","Bloqueado","Em Aprovação","Aprovado","Reprovado","Aprov. Usuario"}  As ARRAY
Local _aMsg			:= {}																		As ARRAY
Local _aArea        := GetArea()
Local _aAreaSCR     := SCR->(GetArea())
Local _aAreaZZR     := ZZR->(GetArea())
Local _aMens        := {}                                                                       As ARRAY     

Local _nRegSCR                                                                                  As NUMERIC
Local _nPos                                                                                     As NUMERIC            


Default _cTipoSCR   := ""
Default _cNumDoc    := ""
Default _cAssunto   := "APROVACAO ALCADAS SOLICITACAO REMESSA DE VEICULO "+_cNumDoc
Default _nRegZZR    := 0
Default _lRejeitado	:= .F. 

Begin sequence
    //Informação não pode deixar de Existir
    If Empty(_cTipoSCR) .Or. Empty(_cNumDoc)
	    Aadd(_aMens, "Problemas com Parametros do envio alçadas para a Solicitação "+_cNumDoc+", comunicar ADM SISTEMAS !")  
        Break
    Endif 

  	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	ISNULL( SCR.R_E_C_N_O_, 0)  AS  NREGSCR
		FROM  	%Table:SCR% SCR
		WHERE 	SCR.%notDel% 
			AND SCR.CR_FILIAL 	= %xFilial:SCR%
			AND SCR.CR_NUM		= %Exp:AllTrim(_cNumDoc)%
			AND SCR.CR_TIPO		= %Exp:_cTipoSCR%	
			AND SCR.CR_DATALIB 	= ' '
        ORDER BY SCR.CR_NIVEL 
	EndSql
	//        ORDER BY SCR.CR_NIVEL DESC
    //If (_cAliasPesq)->(Eof())
	    //Aadd(_aMens, "Não localizado alçadas para a Solicitação "+_cNumDoc)  //deixar help padrão
        //Break
    //Endif  
    //Caso loclizou SCR verificar ZZR
    If  _nRegDoc == 0
        If !Empty(ZZR->ZZR_NUM) .And. AllTrim(ZZR->ZZR_NUM) == AllTrim(_cNumDoc)
            _nRegDoc    := ZZR->(Recno())
        ElSeif !Empty(ZZR->ZZR_NUM) .And. ZZR->(MsSeek(FwXFilial("ZZR")+AllTrim(_cNumDoc)))
            _nRegDoc    := ZZR->(Recno())
        Endif 
    Endif 

	If _lRejeitado 
		U_ZFT31ESol( _nRegDoc, "R")  //Enviar Email para o Solicitante 
		Break
	//Caso não tenha mais itens a serem aprovados enviar e-mail para solicitante e sair
	ElseIf (_cAliasPesq)->(Eof()) .And. !Empty(ZZR->ZZR_DTLIB)
		U_ZFT31ESol( _nRegDoc, "A" )  //Enviar Email para o Solicitante 
		Break
	Endif 

    ZZR->(DbGoto(_nRegDoc))
    If Empty(_cCodProd)
        _cCodProd := ZZR->ZZR_PRODUT
    Endif     

	VV1->(DbSetOrder(2))
	SB1->(DbSetOrder(1))
	SA1->(DbSetorder(1))
	SX5->(DbSetOrder(1)) // X5_FILIAL + X5_TABELA + X5_CHAVE

    _aMsg := {}
	//verificar por niveis, caso sejam todos iguais a zero enviará todos os workflows caso não enviará somente o primeiro e no retorno deverá tratar os demais
    While (_cAliasPesq)->(!Eof())
        // Configuracao padrao MATA097 Aprovacao de Compras:
        // Para o tipo de WF == "PC"
        // CR_STATUS== "01" Bloqueado p/ sistema (aguardando outros niveis)
        // CR_STATUS== "02" Aguardando Liberacao do usuario
        // CR_STATUS== "03" Pedido Liberado pelo usuario
        // CR_STATUS== "04" Pedido Bloqueado pelo usuario
        // CR_STATUS== "05" Pedido Liberado por outro usuario
        SCR->(DbGoto((_cAliasPesq)->NREGSCR))
        __cStatus := _aStatus[ Val(SCR->CR_STATUS)+1 ] //Somo mais um para não dar erro se estiver zerado
        //Usuarios liberados para envio de workflow
        //If SCR->CR_STATUS == "02"  .And. Empty(SCR->CR_XSOLIC) //Implementado quando enviado o WF Atualizar campo CR_XSOLIC no caso de Envio de Remessa 
        _nRegSCR    := SCR->(Recno())  //Garantir a atualização da alçada
        _cNomeAprov := Upper(AllTrim(FwGetUserName(SCR->CR_USER))) //Retorna o nome completo do usuário  __cUserId
        _cEmails    := AllTrim(UsrRetMail(SCR->CR_USER))
		_cNivel 	:= SCR->CR_NIVEL  //Caso estejam no mesmo nivel
		//Coleta dados para envio		
		_aMsg := U_ZFT31TEX( .F., _nRegDoc, _nRegSCR)
        //If Empty(SCR->CR_XSOLIC) //Implementado quando enviado o WF Atualizar campo CR_XSOLIC no caso de Envio de Remessa 
        lEnviado := U_ZFT31ENS( SCR->CR_USER, _aMsg, AllTrim(SCR->CR_NUM), _cCodProd, _cAssunto, _cEmails, /*_cEMailCopia*/, /*_aAnexos*/,  _lMens)
        //Atualizar SCR e ZZZR 
        If lEnviado
            SCR->(DbGoto(_nRegSCR))
	        If SCR->(RecLock("SCR",.F.))
                SCR->CR_XSOLIC 	:= ZZR->ZZR_USUSOL //SCR->CR_USER
				SCR->CR_STATUS  := '02'
                SCR->(MsUnlock())
            Endif
            If _cTipoSCR $ _cTpdocPar
                ZZR->(DbGoto(_nRegDoc))
	            If ZZR->(RecLock('ZZR',.F.))
		            _cObs 	:= "Enviado e-mail Alçada para o Aprovador "+SCR->CR_USER+" "+_cNomeAprov+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
                    ZZR->ZZR_USUAPR 	:= SCR->CR_USER  //SCR->CR_APROV
					If ZZR->(FieldPos("ZZR_OBSMOV")) > 0
		            	ZZR->ZZR_OBSMOV 	    := Upper(_cObs) + CRLF + AllTrim(ZZR->ZZR_OBSMOV) 
					Endif 
					ZZR->(MsUnlock())
                Endif 
            Endif 
        Else  //Caso não consiga enviar
            If _cTipoSCR $ _cTpdocPar 
                ZZR->(DbGoto(_nRegDoc))
	            If ZZR->(RecLock('ZZR',.F.))
		            _cObs 	:= "Não foi possivel enviar e-mail para "+_cEmails+", referente  Alçada Aprovador "+SCR->CR_USER+" "+_cNomeAprov+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
                    ZZR->ZZR_USUAPR 	:= SCR->CR_USER
		            //ZZR->ZZR_OBS 	    := _cObs + CRLF + AllTrim(ZZR->ZZR_OBS) 
					If ZZR->(FieldPos("ZZR_OBSMOV")) > 0
		            	ZZR->ZZR_OBSMOV 	    := Upper(_cObs) + CRLF + AllTrim(ZZR->ZZR_OBSMOV) 
					Endif 	
					ZZR->(MsUnlock())
                Endif 
            Endif 
        Endif 
        (_cAliasPesq)->(DbSkip()) 
		//Caso estejam no mesmo nivel Sair envia para Cada Aprovador
		SCR->(DbGoto((_cAliasPesq)->NREGSCR))
		If _cNivel 	<> SCR->CR_NIVEL  
			Exit
		Endif	
    Enddo
End Sequence 

If Len(_aMens) > 0
	_cMens := ""
	For _nPos := 1 To Len(_aMens)
		_cMens += CRLF+ _aMens[_nPos]
	Next 
	If _lMens 
		FWAlertWarning(_cMens,"ATENCAO")
	Endif 
	//Gravar msgem na Trilha Solicitação	
	U_ZFT31ZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMens)
    U_ZGenConOut("ZFATF031 "+_cMens,"ZFATF031-Email")
Endif 
	
RestArea( _aAreaZZR )
RestArea( _aAreaSCR )
RestArea( _aArea )
If Select((_cAliasPesq)) <> 0
    (_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return Nil


///////////////////////////////////////////////////////////////////////////
/*
=====================================================================================
Programa.:              U_ZFT31ENS  ---ZFAT31ENSR
@param 					_aMens   	= Mensagens de erro 
						_cAssunto   = Assunto do e-mail 
						_cEmails    = Destinatário do e-mail 
						_cEMailCopia= Destinatarios em cópia 
						_aAnexos 	= Localização e nome do arquivo anexo 
						_cRotina    = Rotina que chamou o processo
						lSchedule	= Esta rodando em job se verdadeiro não emitira msg em tela
Autor....:              CAOA - DAC Denilso 
Data.....:              10/07/2020
Descricao / Objetivo:   Funcao para processar o envio das notificacoes
Doc. Origem:            GAP COM027
Solicitante:            Compras
Uso......:              ZCOLF001
Obs......:

=====================================================================================
*/
Function U_ZFT31ENS( _cUserApv, _aMsg, _cDoc, _cCodProd, _cAssunto, _cEmails, _cEMailCopia, _aAnexos,  lSchedule)
Local _cTexto   		:= ""
Local _cEmailDest 		:= ""
Local _lMsgOK			:= .T.
Local _lMsgErro			:= .F.
Local _cObsMail			:= ""
Local _cReplyTo			:= ""
//Local _cCorItem			:= "FFFFFF"
Local _lEnvia			:= .F.
//Local _cLogo  			:= FisxLogo("1") //'https://tinyurl.com/logocaoa'  //"lg_caoa.png"
Local _cNomeUsu 		:= ""  	//Upper(FwGetUserName(RetCodUsr())) //Retorna o nome completo do usuário  __cUserId
Local _cCodUsu			:= ""	//RetCodUsr()
Local _cDescProd		:= ""
Local _cRotina			:= "ZFATF031"
Local _nPos

Default _cUserApv		:= ""
Default _aMsg			:= {}
Default _cCodProd		:= ""
Default _cAssunto		:= Upper("Solicitação Remessa de Veiculo "+AllTrim(_cDoc)+" [ZFATF031]") 
Default _cEmails 		:= "denilso.carvalho@caoa.com" //"evandro.mariano@caoa.com.br"  //E-mail para envio problemas integração  
Default _cEMailCopia	:= ""
Default _aAnexos		:= {}
Default _lSchedule   	:= IsBlind()

Begin Sequence 
	_lMsgErro			:= IF( _lSchedule == .F., .T. , .F. )
	
	If !Empty(_cUserApv)
		_cCodUsu	:= _cUserApv
		_cNomeUsu 	:= Upper(FwGetUserName(_cCodUsu)) //Retorna o nome completo do usuário  __cUserId
	Else 
		_cCodUsu	:= ""
		_cNomeUsu 	:= ""
	Endif 
	//Não foi enviado
	If Empty(_cEmails) 
		_cTexto := "**** Informações de Remessa de Veículo ZFATF031 não informado e_mails****"
		_cTexto += "     Os mesmos serão gravados no log do Sistema conforme informações abaixo" 
        U_ZGenConOut(_cTexto,"ZFATF031")
		For _nPos := 1 To Len(_aMsg)
            U_ZGenConOut(_aMsg[_nPos],"ZFATF031")
		Next 
		Break
	EndIf	

	//localizar o produto
	If !Empty(_cCodProd)
		SB1->(DbSetOrder(1))  //B1_FILIAL+B1_COD
		If SB1->(MsSeek(XFilial("SB1") + _cCodProd))
			_cDescProd := AllTrim(SB1->B1_DESC)
		EndIf
	Endif

	_cEmailDest := _cEmails

	_cHtml := FMontaHtml( _cDoc, _cCodUsu )
	/*	
	_cHtml := ""
	_cHtml += "<html>"+ CRLF
	_cHtml += "	<head>"+ CRLF
	_cHtml += "		<title>Solicitação de Remessa Veículos [ZFATF031] </title>"+ CRLF
	_cHtml += "	</head>"+ CRLF
	_cHtml += "	<body leftmargin='0' topmargin='0' rightmargin='0' bottommargin='0'>"+ CRLF
	_cHtml += "		<table width='100%' height='100%' border='0' cellpadding='0' cellspacing='0'>"+ CRLF
	_cHtml += "			<tr>"+ CRLF
	_cHtml += "				<th width='1200' height='100%' align='center' valign='top' scope='col'>"+ CRLF
	_cHtml += "					<table width='90%' height='50%' border='0' cellpadding='0' cellspacing='0'>"+ CRLF
	_cHtml += "						<tr>"+ CRLF
	_cHtml += "							<th width='100%' height='100' scope='col'>"+ CRLF
	_cHtml += "								<table width='100%' height='60%' border='3' cellpadding='0' cellspacing='0' >"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<th width='12%' height='0' scope='col'><img src='" + _cLogo + "' width='118' height='40'></th>"+ CRLF
	_cHtml += "										<td width='67%' align='center' valign='middle' scope='col'><font face='Arial' size='+1'><b>Solicitações de Remessa Aprovação</b></font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "								</table>"+ CRLF
	_cHtml += "							</th>"+ CRLF
	_cHtml += "						</tr>"+ CRLF
	_cHtml += "						<tr>"+ CRLF
	_cHtml += "							<th width='100' height='100' scope='col'>"+ CRLF
	_cHtml += "								<table width='100%' height='100%' border='2' cellpadding='2' cellspacing='1' >"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Empresa:	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+AllTrim(FWFilialName(,SM0->M0_CODFIL))+"</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Responsável(is):	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>" + _cCodUsu+"-"+_cNomeUsu + "</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Solicitação :	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+ _cDoc +"</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Produto:	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+ _cCodProd + " - "+_cDescProd+"</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF

	_cHtml += "								</table>"+ CRLF
	_cHtml += "							</th>"+ CRLF
	_cHtml += "						</tr>"+ CRLF
	_cHtml += "						<tr >"+ CRLF
	_cHtml += "							<td height='25' style='padding-top:1em;'>"+ CRLF
	_cHtml += "								<table width='100%' height='100%' border='2' cellpadding='2' cellspacing='0' >"+ CRLF
	_cHtml += "									<tr bgcolor='#4682B4'>"+ CRLF
	_cHtml += "										<th width='10%' height='100%' align='center' valign='middle' scope='col'><font face='Arial' size='2'><b>Ações a serem Efetuadas		</b></font></th>"+ CRLF
	_cHtml += "									</tr>"+ CRLF

	For _nPos := 1 To Len(_aMsg)
		_cHtml += "									<tr> <!--while advpl-->"+ CRLF
		_cMsgErro := _aMsg[_nPos]
		_cHtml += "										<td width='10%' height='16' align='left'	valign='middle' bgcolor='#"+_cCorItem+"' scope='col'><font size='1' face='Arial'>"+_cMsgErro+"</font></td>"+ CRLF
		_cHtml += "									</tr>"+ CRLF
	Next
	
	_cHtml += "					</table>"+ CRLF
	_cHtml += "				</th >"+ CRLF
	_cHtml += "			</tr>"+ CRLF
	_cHtml += "		</table >"+ CRLF
	_cHtml += "	</body >"+ CRLF

    _cHtml +=    "<br/> <br/> <br/> <br/>" 
    _cHtml +=    " <h5>Esse email foi gerado pela rotina " + FunName() + " </h5>"       
	*/
	/*
	cMailDestino	- E-mail de Destino
	cMailCopia		- E-mail de cópia
	cAssunto		- Assunto do E-mail
	cHtml			- Corpo do E-mail
	aAnexos			- Anexos que será enviado
	lMsgErro		- .T. Exige msgn na tela - .F. Exibe somente por Conout
	cReplyTo		- Responder para outra pessoa.
	cRotina			- Rotina que está sendo executada.
	cObsMail		- Observação para Gravação do Log.
	*/
	_cEMailCopia := "denilso.carvalho@caoa.com.br"
	If _lSchedule
		_lEnvia := U_ZGENMAIL(_cEmailDest, _cEMailCopia, _cAssunto, _cHtml, _aAnexos, _lMsgErro, _lMsgOK, _cRotina, _cObsMail, _cReplyTo)
	Else
		MsgRun("Enviando e-mail de notificação. Aguarde!!!","CAOA",{|| _lEnvia := U_ZGENMAIL(_cEmailDest,_cEMailCopia,_cAssunto,_cHtml,_aAnexos,_lMsgErro,_lMsgOK,_cRotina,_cObsMail,_cReplyTo) })
	EndIf

	If !_lEnvia
		If lSchedule
			_cTexto := "**** [ ZFATF031 ] - E-mail não enviado por problemas no envio função ZGENMAIL - Solicitar apoio do administrador! (Aprovação Remessa Veiculo"+ CRLF
            U_ZGenConOut(_cTexto,"ZFATF031")
		Else
			_cTexto := "E-mail não enviado - Solicitar apoio do administrador!! (ADM Sistemas)"
			ApMsgInfo(_cTexto,"ERRO EMAIL")
            U_ZGenConOut(_cTexto,"ZFATF031")
		EndIf
		//Gravar msgem na Trilha Solicitação	
		U_ZFT31ZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cTexto)
	EndIf
End Sequence
Return _lEnvia


//Envia E-mail para Solicitante
Function U_ZFT31ESol( _nRegZZR, __cStatus )   //Enviar Email para o Solicitante 
Local _aMsg 													As ARRAY
Local _lEnviado													As LOGICAL
Local _lAprovado 	:= .F.										As LOGICAL
Local _lRejeitado 	:= .F.										As LOGICAL
Local _cAssunto		:= ""										As CHARACTER
Local _cEmails													As CHARACTER
Local _cObs														As CHARACTER
Local _lMens 		:= IsBlind()                                As LOGICAL
Local _nRegSCR		:= 0 										As NUMERIC

Default _nRegZZR	:= 0
Default __cStatus 	:= "" 

	If __cStatus == "A"
		_cAssunto   := "APROVADOR APROVOU  SOLICITACAO REMESSA DE VEICULO "+ZZR->ZZR_NUM+" EM "+DtoC(ZZR->ZZR_DTLIB)+" "+ZZR->ZZR_HRLIB 
		_lAprovado	:= .T.
	ElseIf __cStatus == "R"
		_cAssunto   := "APROVADOR REJEITOU SOLICITACAO REMESSA DE VEICULO "+ZZR->ZZR_NUM+" EM "+DtoC(Date())+" "+SubsTr(Time(),1,5) 
		_lRejeitado	:= .T.
	ElseIf __cStatus == "S"
		_cAssunto   := "SOLICITANTE APROVAR SOLICITACAO REMESSA DE VEICULO "+ZZR->ZZR_NUM+" EM "+DtoC(Date())+" "+SubsTr(Time(),1,5) 
	Endif 
	ZZR->(DbGoto(_nRegZZR))
    _cEmails    := AllTrim(UsrRetMail(ZZR->ZZR_USUSOL))
	//Gravar msgem na Trilha Solicitação	
	//FAtuNFSZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMens)
	If !Empty(_cEmails)
		U_ZFT31TEX( _lAprovado, _nRegZZR, _nRegSCR, _lRejeitado)
		_aMsg := U_ZFT31TEX( _lAprovado, _nRegZZR, _nRegSCR)
    	_lEnviado := U_ZFT31ENS( ZZR->ZZR_USUSOL, _aMsg, AllTrim(ZZR->ZZR_NUM), ZZR->ZZR_PRODUT, _cAssunto, _cEmails, /*_cEMailCopia*/, /*_aAnexos*/,  _lMens)
	Else 
		_lEnviado := .F. 
    	_cEmails    := ZZR->ZZR_USUSOL  //Acrescento codigo para gerar informação
	Endif 
	_cObs 	:= If(_lEnviado, "Enviado","Não foi possivel enviar")+"  e-mail para "+_cEmails+", referente  Aprovacao de Envio Remessa "+ZZR->ZZR_NUM+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
	U_ZFT31ZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/,  Upper(_cObs))

Return Nil

//Receber dados para chamar fiuncionalidade  para gerar texto
Function U_ZFT31TEX( _laprovado, _nRegZZR, _nRegSCR, _lRejeitado)
Local _aMsg			:= {}													As ARRAY
Local _cObs																	As CHARACTER
Local _cCorExt																As CHARACTER
Local _cNumDoc																As CHARACTER
Local _cUsuAprov	:= ""													As CHARACTER
Local _cNomeAprov	:= ""													As CHARACTER
Local _cChaveMotivo	:= AllTrim(SuperGetMv('CAOA_NFR11',.F.,"SR"))	        As CHARACTER

Default _laprovado  := .F. 
Default _nRegZZR 	:= 0
Default _nRegSCR	:= 0
Default _lRejeitado := .F. 

Begin Sequence 
	If 	_nRegZZR == 0  //erro não pode acontecer
		Break 
	Else 
		ZZR->(DbGoto(_nRegZZR))
		_cUsuAprov := ZZR->ZZR_USUAPR
	Endif 	
	If _nRegSCR > 0
		SCR->(DbGoto(_nRegSCR))
		_cUsuAprov 	:= SCR->CR_USER
	ElseIf AllTrim(SCR->CR_NUM) = AllTrim(ZZR->ZZR_NUM)
		_cUsuAprov 	:= SCR->CR_USER
	Endif 
	_cNumDoc := ZZR->ZZR_NUM
	_cNomeAprov := Upper(AllTrim(FwGetUserName(_cUsuAprov))) //Retorna o nome completo do usuário  __cUserId

    //If Empty(SCR->CR_XSOLIC) //Implementado quando enviado o WF Atualizar campo CR_XSOLIC no caso de Envio de Remessa 
	VV1->(MsSeek(FwXFilial("VV1")+ZZR->ZZR_CHASSI))
	VV2->(MsSeek(FwxFilial("Vv2")+VV1->VV1_CODMAR+VV1->VV1_MODVEI+VV1->VV1_SEGMOD))
	SB1->(MsSeek(FWxFilial("SB1")+ZZR->ZZR_PRODUT))
	SA1->(MsSeek(FWxFilial("SB1")+ZZR->ZZR_CODCLI+ZZR->ZZR_LOJCLI))
    SX5->(MsSeek(FWxFilial("SX5") + _cChaveMotivo +ZZR->ZZR_MOTIVO ))		//Tabela DJ é ref operação 
	_cObs 		:= ZZR->ZZR_OBS + CRLF
	_cCorExt	:= AllTrim( GetAdvFVal("VVC","VVC_DESCR",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") )
	If _lRejeitado
        Aadd(_aMsg, "SOLICITACAO REJEITADA: "			+_cNumDoc) 
	ElseIf _laprovado
    	Aadd(_aMsg, "SOLICITACAO aprovado : "			+_cNumDoc) 
	Else 
        Aadd(_aMsg, "SOLICITACAO AGUARDANDO APROVAÇÃO: "+_cNumDoc) 
	Endif 
    Aadd(_aMsg, "DATA DA SOLICITACAO: "			+ Dtoc(ZZR->ZZR_DTINC)+ " " + ZZR->ZZR_HRINC) 
	Aadd(_aMsg, "SOLICITANTE: "					+ ZZR->ZZR_USUSOL+"-"+Upper(AllTrim(FwGetUserName(ZZR->ZZR_USUSOL))))  
	Aadd(_aMsg, "VEICULO: "						+ ZZR->ZZR_CHASSI+" - "+AllTrim(SB1->B1_DESC)+"     "+_cCorExt )
	Aadd(_aMsg, "MODELO: "						+ VV2->VV2_DESMOD+" ANO/MODELO "+TransForm(ZZR->ZZR_FABMOD, "@R 9999/9999")  )
    Aadd(_aMsg, "DESTINADO AO CLIENTE: "		+ ZZR->ZZR_CODCLI+"-"+ZZR->ZZR_LOJCLI+" "+AllTrim(SA1->A1_NOME)+" "+AllTrim(SA1->A1_END)+" "+AllTrim(SA1->A1_MUN)+"-"+AllTrim(SA1->A1_EST)   )   
	Aadd(_aMsg, "JUSTIFICATIVA: "				+ AllTrim(Upper(_cObs))) 
	Aadd(_aMsg, "MOTIVO := "					+ AllTrim(Upper(SX5->X5_DESCRI)))
	//If !_laprovado .And. AllTrim(SCR->CR_NUM) = AllTrim(ZZR->ZZR_NUM) 
    Aadd(_aMsg, "APROVADOR RESPONSAVEL "	+ _cUsuAprov+"-"+_cNomeAprov )   
	//Endif 
End Sequecne 
Return _aMsg


////////////////////////////////////////////////////////////////
/*
=====================================================================================
Programa.:              ZRESTPRVMonitor
@param 					__cStatus   	= Status que será gerado no SZ1 1-OK 2-Divergência 
						_cTab		= Tabela principal que esta sendo gravada na integração
						_cDoc   	= Numero do Documento a ser gravado, ja contém a série 
						_cErro    	= mensagem a ser gravada podendo ser de erro e ou exito 
						_dDataIni	= data inicial da importação 
						_cHsIni 	= hora inicial da importação 
						_cJson    	= Json para importação
						_nErro		= numero de retorno que ocasionou erro e ou exito
Autor....:              CAOA - DAC Denilso 
Data		            14/11/2022
Descricao / Objetivo	Funcionalidade que efetuara a gravação de dados no monitor 
Doc. Origem            	PEC020 - Monitor de Integrações WIS
Solicitante            	CAOA
Uso              		ZWSR012
Obs                     Para executar esta função é necessário ter cadastro na tabela SZ2 com dódigo relativo a variavel _cProcesso abaixo
                        Caso seja necessário também envio de e-mail cadatrar inofrmações na tabela SZ3
@menu       			Nao Informado
@menu       			Nao Informado
@return					_lRet 		- Verdadeiro ou falso
@history 				DAC - 	15/02/2023 
								Implementação de envio de campos a serem gravados para SZ1	
=====================================================================================
*/
Static Function	ZRESTPRVMonitor(_cSt, _cTab, _cDoc, _cErro, _dDataIni, _cHsIni, _xJson, _nStatus, __cStatus, _cMens )	
Local _cProcesso	:= "000"			As Character
Local _cOperacao	:= "SRV"			As Character
Local _cUserName 	:= RetCodUsr()		AS Character   
Local _cIdJson		:= ""				As Character

Local _aCampos	 	:= {}				AS Array

Local _lJob			:= IsBlind()		As Logical

Local _nErro							As Numeric

Default _cSt		:= ""
Default _cTab 		:= "ZZR"
Default _cDoc 		:= ""
Default _cErro 		:= ""
Default _dDataIni	:= Date()
Default _cHsIni		:= Time()
Default _xJson		:= ""
Default _nStatus	:= 0
Default __cStatus 	:= "0"
Default _cMens 		:= ""

	If _nStatus == 0
		//Gravar informações recebidas 
		_nErro	:= 0
	Endif 

	//Se vir por job 
	If _lJob
		_cUserName := "ZFATF031"
	Endif 
	_cIdJson	:= "SRVEIC|"+_cDoc + "|"+AllTrim(Str(_nStatus))+ "|"+ DtoS(Date())+SubsTr(Time(),1,2)+SubsTr(Time(),4,2) 
	If !Empty(_cMens)
		_cMens := CRLF+_cMens
	Endif	
	AAdd(_aCampos,{"Z1_IDJSON"	, _cIdJson 	, "id"   		})
	//AAdd(_aCampos,{"Z1_PEDAUT"	, _cDoc 	, "ped autoware"   		})

	//TEMPORARIAMENTE POIS A ESTRUTURA NOVA NÃO ESTA MAIS NO BANCO AJUSTAR ESTRUTURA PARA O CAMPO DE MSG POR ENQUANTO JOGANDO NO CAMPO JSON
	_xJson := _cErro 

	U_CAOA_GRVMONITOR(XFilial(_cTab),;		//Filail
				_cSt,;						//Status
				_cProcesso,;				//Código do Processo
				_cOperacao,;					//Código do tipo
				Upper(_cErro),;				//Mensagem de retorno
				_cDoc,;						//Documento
				_dDataIni,;					//Data Inicio
				_cHsIni,;					//Hora Final
				_xJson,;					//Json
				/*_nRecno*/,; 				//Numero do Registro
				_cUserName,;				//Nome do Usuário na inclusão
				_nErro,;					//Retorno código
				_aCampos,;					//Campos pré definidos para gravar no SZ1 
				/*Upper(_cMens)*/)				//Mensagens referente processo campo memo
Return Nil
//CAOA_GRVMONITOR(_cFil, __cStatus, _cCodint, _cCodtpint, _cErro, _cDocori, _dDataIni, _cHoraIni, _cJSON, _nRecnoDoc, _cUserName, _xHTTP, _aCampos)




//Gravar dados dos acessorio para integração com SEFAZ
Function U_Z31FGCD9(	  _lGrava	, _cTipoNf	, _cChassi	, _cCodProd	, _cEspecie	, _cNota, _cSerieNF ;
							, _cCliFor	, _cLoja 	, _cItem	, _cFabMod	, _cEstadoVei ;
							, _cSerMotor, _cNumMotor, _cRenavan	, _cVin		, _aMsg		, _oSay )

Local _cAliasPesq  	:= GetNextAlias()						As CHARACTER
Local _cTabNF												As CHARACTER

Local _lRet			:= .T. 									As LOGICAL

Default	_cNota  	:= ""
Default _cEstadoVei := ""
Default	_lGrava 	:= .T. 

Begin Sequence
	//Não pode estar com nota em branco
	If _lGrava .And. Empty(_cNota)
		Aadd(_aMsg, "Nao localizado relacionamento NF/Pedido tipo "+_cTipoNf+" para o Chassi dados do Veiculo "+ZZR->ZZR_CHASSI)
		_lRet := .F. 
	Endif  
	/*  Alterado Talyson reclamou de unique constraite 20/08/2025
	If CD9->(DbSeek(FwxFilial("CD9")+_cTipoNf+_cSerieNF+;
					_cNota+_cCliFor+_cLoja+Padr(_cItem,TamSx3("CD9_ITEM")[1])+_cCodProd))     
		//Aadd(_aMsg, "Ja existe Acessorio cadastrados na CD9 referente NF "+_cNota+" "+_cSerieNF+" para o Chassi Chassi "+ZZR->ZZR_CHASSI+" ref a Nota, "+_cNota)
		Break
	Endif 
	*/

	//Atualizar tabela apoio para descrição na nota 
	//Verifica se ja existe CD9, somente quando for para gravar 
	If _lGrava 
		CD9->(DbSetOrder(1))    ////CD9_FILIAL+CD9_TPMOV+CD9_SERIE+CD9_DOC+CD9_CLIFOR+CD9_LOJA+CD9_ITEM+CD9_COD
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
    	    SELECT  ISNULL( CD9.R_E_C_N_O_, 0)  AS  NREGCD9
    	    FROM %Table:CD9% CD9
    	    WHERE CD9.%NotDel% 
				AND CD9.CD9_FILIAL 	= %xFilial:CD9%
				AND CD9.CD9_TPMOV	= %Exp:_cTipoNf%
				AND CD9.CD9_SERIE	= %Exp:_cSerieNF%
				AND CD9.CD9_DOC		= %Exp:_cNota%
				AND CD9.CD9_CLIFOR	= %Exp:_cCliFor%
				AND CD9.CD9_LOJA	= %Exp:_cLoja%
				AND CD9.CD9_ITEM	= %Exp:Padr(_cItem,TamSx3("CD9_ITEM")[1])%
				AND CD9.CD9_COD		= %Exp:_cCodProd%
		EndSql
		//Nota ja existe não incluir
		If (_cAliasPesq)->(!Eof()) .And. (_cAliasPesq)->NREGCD9 > 0
			Break   //no caso de ja existir posso sair e não continuar com a gravação
		Endif 
	Endif 
	If _cTipoNf == "E"
		_cTabNF := "SF1"
	ElseIf _cTipoNf == "S"
		_cTabNF := "SF2"
	Endif
	If Empty(_cEstadoVei)
		_cEstadoVei := "0"
	Endif 
	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
	Endif
	//Atualizar tabela apoio para descrição na nota
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        SELECT  ISNULL( SB1.R_E_C_N_O_, 0)  AS  NREGSB1
				,ISNULL( VV2.R_E_C_N_O_, 0) AS  NREGVV2
        FROM %Table:SB1% SB1
		LEFT JOIN %Table:VV2% VV2
			ON  VV2.%NotDel% 
			AND VV2.VV2_FILIAL 	= %xFilial:VV2%
			AND VV2.VV2_PRODUT	= SB1.B1_COD 
        WHERE SB1.%NotDel% 
			AND SB1.B1_FILIAL 	= %xFilial:SB1%
			AND SB1.B1_COD		= %Exp:_cCodProd%
	EndSql
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSB1 == 0
		Aadd(_aMsg, "Nao localizado relacionamento NF/Pedido para o Chassi dados do Veiculo "+ZZR->ZZR_CHASSI+If(Empty(_cNota),"", " ref a Nota, "+_cNota))
		_lRet := .F. 
		Break
	Endif 
	//Neste momento somente estou validando não é para gravar
	If !_lGrava
		Break  
	Endif 
	SB1->(DbGoto((_cAliasPesq)->NREGSB1))
	VV2->(DbGoto((_cAliasPesq)->NREGVV2))
	RecLock( "CD9", .T. )
		CD9->CD9_FILIAL := FwXfilial(_cTabNF)
		CD9->CD9_TPMOV  := _cTipoNf
		CD9->CD9_DOC    := _cNota
		CD9->CD9_SERIE  := _cSerieNF
		CD9->CD9_ESPEC  := _cEspecie
		CD9->CD9_CLIFOR := _cCliFor
		CD9->CD9_LOJA   := _cLoja
		CD9->CD9_ITEM   := _cItem 
		CD9->CD9_COD    := _cCodProd

		CD9->CD9_TPOPER := _cEstadoVei//Tipo de Operação
		CD9->CD9_CHASSI := _cChassi //Chassi

		CD9->CD9_CORDE  := AllTrim( GetAdvFVal("VVC","VVC_GRUCOR",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") ) //Código da Cor segundo as regras de pré-cadastro do DENATRAN.
		CD9->CD9_CODCOR := AllTrim( GetAdvFVal("VVC","VVC_GRUCOR",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") ) //Codigo da cor definido pela montadora
		CD9->CD9_DSCCOR := AllTrim( GetAdvFVal("VVC","VVC_DESCRI",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") ) //Descrição da Cor

		CD9->CD9_POTENC := cValToChar( VV2->VV2_POTMOT ) //Potência máxima do motor do veículo em cavalo vapor (CV - potência veículo).
		CD9->CD9_CM3POT := VV2->VV2_CM3 //Capacidade voluntária do motor expressa em centímetros cúbicos (CC - cilindradas).
		CD9->CD9_PESOLI := SB1->B1_PESO //Peso Liquido
		CD9->CD9_PESOBR := SB1->B1_PESO //Peso Bruto
		CD9->CD9_SERIAL := _cSerMotor  //VV1->VV1_SERMOT//Serial (série)
		CD9->CD9_TPCOMB := FDeParaComb( VV2->VV2_COMVEI ) //Tipo Combustível
		CD9->CD9_NMOTOR := _cNumMotor //VV1->VV1_NUMMOT //Numero do Motor
		CD9->CD9_CMKG   := cValToChar( VV2->VV2_CAPTRA ) //CMT - Capacidade máxima de tração - em toneladas.
		CD9->CD9_DISTEI := cValToChar( VV2->VV2_DISEIX ) //Distancia entre eixos
		CD9->CD9_RENAVA := Val(_cRenavan) //Val( "0" ) / Val( VV1->VV1_RENAVA ) //Renavam
		CD9->CD9_ANOMOD := Val( AllTrim( SubStr( _cFabMod, 5, 4 ) ) ) //Ano Modelo
		CD9->CD9_ANOFAB := Val( AllTrim( SubStr( _cFabMod, 1, 4 ) ) ) //Ano Frabricação
		CD9->CD9_TPPINT := AllTrim( GetAdvFVal("VVC","VVC_TIPCOR",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") ) 
		CD9->CD9_TPVEIC := VV2->VV2_TIPVEI //Tipo de Veículo 06 = Automovel; 14 = Caminhao; 07 = Microonibus; 08 = Onibus; 10 = Reboque; 17 = C Trator

		CD9->CD9_ESPVEI := AllTrim( GetAdvFVal("VVE", "VVE_ESPREN", xFilial( "VVE" ) + VV2->VV2_ESPVEI, 1, "") )

		CD9->CD9_CONVIN := _cVin	//"R"  /  IIF( VV1->VV1_PROVEI $ "01", "N", "R" ) //Informe se o veículo tem VIN (chassi) remarcado. 1 = Importado; 2 = Nacional
		CD9->CD9_CONVEI := "1" //Condição do Veículo 1 = Acabado; 2 = Inacabado; 3 = Semi-acabado
		CD9->CD9_CODMOD := VV2->VV2_MODFAB
		CD9->CD9_CILIND := cValToChar( VV2->VV2_CILMOT ) //Cilindradas
		CD9->CD9_TRACAO := cValToChar( VV2->VV2_CAPTRA ) //Máxima Tração
		CD9->CD9_LOTAC  := VV2->VV2_QTDPAS //Quantidade máxima permitida de passageiros sentados, inclusive motorista.
		CD9->CD9_RESTR  := "0" //Restrição
		CD9->( MsUnLock() )
	CD9->( MsUnLock() )
End Sequence

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet


//Funcionalidade de para combustivel
Static Function FDeParaComb( _cCombVV1 )
Local _cRetorno := ""
	Do Case
	Case _cCombVV1 == "0" ; _cRetorno := "02" // Gasolina
	Case _cCombVV1 == "1" ; _cRetorno := "01" // Alcool
	Case _cCombVV1 == "2" ; _cRetorno := "03" // Diesel
	Case _cCombVV1 == "3" ; _cRetorno := "15" // Gas Natural
	Case _cCombVV1 == "4" ; _cRetorno := "16" // Alcool/Gasolina
	Case _cCombVV1 == "5" ; _cRetorno := "17" // Alcool/Gasolina/GNV
	Case _cCombVV1 == "9" ; _cRetorno := ""// Sem Combustivel
	Case _cCombVV1 == "A" ; _cRetorno := "04" // Gasogenio
	Case _cCombVV1 == "B" ; _cRetorno := "05" // Gas Metano
	Case _cCombVV1 == "C" ; _cRetorno := "06" // Eletrico/Fonte Interna
	Case _cCombVV1 == "D" ; _cRetorno := "07" // Eletrico/Fonte Externa
	Case _cCombVV1 == "E" ; _cRetorno := "08" // Gasol/Gas Natural Combustivel
	Case _cCombVV1 == "F" ; _cRetorno := "09" // Alcool/Gas Natural Combustivel
	Case _cCombVV1 == "G" ; _cRetorno := "10" // Diesel/Gas Natural Combustivel
	Case _cCombVV1 == "H" ; _cRetorno := "12" // Alcool/Gas Natural Veicular
	Case _cCombVV1 == "I" ; _cRetorno := "13" // Gasolina/Gas Natural Veicular
	Case _cCombVV1 == "J" ; _cRetorno := "14" // Diesel/Gas Natural Veicular    
	Case _cCombVV1 == "K" ; _cRetorno := "18" // Gasolina/Eletrico
	Case _cCombVV1 == "L" ; _cRetorno := "19" // Gasolina/Alcool/Eletrico
	EndCase 

Return _cRetorno




//prepara os cados para inclusão
Static Function FMontaHtml( _cNumDoc, _cCodAprova )
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))							As CHARACTER
Local _cArquivo 	:= AllTrim(SuperGetMv("CAOA_NFRX0", .F., "APROVSR.HTM"))				As CHARACTER
Local _cDir 		:= AllTrim(SuperGetMv("CAOA_NFRX1", .F., "/Caoa_Interno/SRemessa/"))	As CHARACTER
Local _cHtml		:= ""																	As CHARACTER
Local _cAliasPesq  	:= GetNextAlias()														As CHARACTER
Local _cTpFrete  	:= ""																	As CHARACTER
Local _cCampo 																				As CHARACTER
Local _aChave		:= {}																	As ARRAY
Local _aAprov 		:= {}																	As ARRAY

Local _nPos 	    																		As NUMERIC
Local _nPrzDevol																			As NUMERIC

Default _cNumDoc	:= ""
Default _cCodAprova	:= ""

Begin Sequence 	


	If !File( _cDir + _cArquivo, 0, .F. )
		Break
	Endif 

	_cHtml    := StrTran(StrTran(StrTran(MemoRead(_cDir + _cArquivo), chr(09), ""), chr(10), ""), chr(13), "")
	If Empty(_cHtml)
		Break
	Endif 

  	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	  ISNULL( ZZR.R_E_C_N_O_, 0)  AS  NREGZZR
				, ISNULL( SB1.R_E_C_N_O_, 0)  AS  NREGSB1
				, ISNULL( SA1.R_E_C_N_O_, 0)  AS  NREGSA1
				, ISNULL( VV1.R_E_C_N_O_, 0)  AS  NREGVV1
				, ISNULL( VV2.R_E_C_N_O_, 0)  AS  NREGVV2
				, ISNULL( SCR.R_E_C_N_O_, 0)  AS  NREGSCR
				, ISNULL( SE4.R_E_C_N_O_, 0)  AS  NREGSE4
		FROM  	%Table:ZZR% ZZR
		LEFT JOIN %Table:SB1% SB1
			ON 	SB1.%notDel% 
			AND SB1.B1_FILIAL 	= %xFilial:SB1%
			AND SB1.B1_COD 		= ZZR.ZZR_PRODUT
		LEFT JOIN %Table:SA1% SA1
			ON 	SA1.%notDel% 
			AND SA1.A1_FILIAL 	= %xFilial:SA1%
			AND SA1.A1_COD		= ZZR.ZZR_CODCLI
			AND SA1.A1_LOJA 	= ZZR.ZZR_LOJCLI
		LEFT JOIN %Table:VV1% VV1
			ON VV1.%notDel% 
			AND VV1.VV1_FILIAL 	= %xFilial:VV1%
			AND VV1.VV1_CHASSI 	= ZZR.ZZR_CHASSI
		LEFT JOIN %Table:VV2% VV2
			ON VV2.%notDel% 
			AND VV2.VV2_FILIAL 	= %xFilial:VV2%
			AND VV2.VV2_CODMAR 	= VV1.VV1_CODMAR
			AND VV2.VV2_MODVEI 	= VV1.VV1_MODVEI
			AND VV2.VV2_SEGMOD 	= VV1.VV1_SEGMOD
		LEFT JOIN %Table:SCR% SCR 	
			ON	SCR.%notDel% 
			AND SCR.CR_FILIAL 	= %xFilial:SCR%
			AND SCR.CR_NUM		= ZZR.ZZR_NUM
			AND SCR.CR_TIPO		= %Exp:_cTpdocPar%	
		LEFT JOIN %Table:SE4% SE4
			ON SE4.%notDel% 
			AND SE4.E4_FILIAL 	= %xFilial:SE4%
			AND SE4.E4_CODIGO 	= ZZR.ZZR_CONDPG
		WHERE 	ZZR.%notDel% 
			AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
			AND ZZR.ZZR_NUM		= %Exp:AllTrim(_cNumDoc)%
        ORDER BY SCR.CR_NIVEL 
	EndSql
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGZZR == 0 
		Break 
	Endif 
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	SB1->(DbGoto((_cAliasPesq)->NREGSB1))
	SA1->(DbGoto((_cAliasPesq)->NREGSA1))
	VV1->(DbGoto((_cAliasPesq)->NREGVV1))
	VV2->(DbGoto((_cAliasPesq)->NREGVV2))
	SCR->(DbGoto((_cAliasPesq)->NREGSCR))
	SE4->(DbGoto((_cAliasPesq)->NREGSE4))	
	//	C=CIF;F=FOB;T=Por conta terceiros;R=Por conta remetente;D=Por conta destinatario;S=Sem frete  
	_cTpFrete  	:= ""                                  
	_cCampo 	:= GetSX3Cache("ZZR_TPFRET", "X3_CBOX")
	_aChave  	:= StrTokArr2(AllTrim(_cCampo),";")
	For _nPos := 1 To Len(_aChave)
		If SubsTr(_aChave[_nPos],1,1) == ZZR->ZZR_TPFRET
			_cTpFrete := _aChave[_nPos]
		Endif 
	Next 	
	_nPrzDevol := If(!Empty(ZZR->ZZR_DTRCLI), ZZR->ZZR_DTRCLI - Date(), 0 )
	//Carregat dados
	_cHtml := StrTran(_cHtml, "|TITULO|"		, "Aprovação Solicitação de Remessa")
	_cHtml := StrTran(_cHtml, "|ZZR_NUM|"		, _cNumDoc)

	_cHtml := StrTran(_cHtml, "|CSOLICITANTE|"	, ZZR->ZZR_USUSOL +" "+ AllTrim(FWSFALLUSERS({ZZR->ZZR_USUSOL})[1,4]))
	_cHtml := StrTran(_cHtml, "|CAPROVADOR|"	, _cCodAprova	  +" "+ AllTrim(FWSFALLUSERS({_cCodAprova})[1,4]))
	_cHtml := StrTran(_cHtml, "|CDTSOLICITA|"	, DtoC(ZZR->ZZR_SOLDTA))
	_cHtml := StrTran(_cHtml, "|CTOTAL|"		, TransForm(ZZR->ZZR_TOTAL,"@E 999,999,999.99"))
	_cHtml := StrTran(_cHtml, "|CCLIENTE|"		, AllTrim(SA1->A1_NOME))
	_cHtml := StrTran(_cHtml, "|CCIDADE|"		, AllTrim(SA1->A1_MUN))
	_cHtml := StrTran(_cHtml, "|CUF|"			, AllTrim(SA1->A1_EST))
	_cHtml := StrTran(_cHtml, "|CCONDPG|"		, AllTrim(SE4->E4_DESCRI))
	_cHtml := StrTran(_cHtml, "|CTPFRETE|"		, _cTpFrete)
	_cHtml := StrTran(_cHtml, "|CCENTROCUSTO|"	, AllTrim(ZZR->ZZR_CC))
	_cHtml := StrTran(_cHtml, "|CDTRETORNO|"	, DtoC(ZZR->ZZR_DTRCLI))

	_cHtml := StrTran(_cHtml, "|it.1|"			, "001")
	_cHtml := StrTran(_cHtml, "|it.2|"			, AllTrim(ZZR->ZZR_PRODUT))
	_cHtml := StrTran(_cHtml, "|it.3|"			, AllTrim(SB1->B1_DESC))
	_cHtml := StrTran(_cHtml, "|it.4|"			, SB1->B1_UM)
	_cHtml := StrTran(_cHtml, "|it.5|"			, TransForm(ZZR->ZZR_QUANT	,"@E 99,999"))
	_cHtml := StrTran(_cHtml, "|it.6|"			, TransForm(ZZR->ZZR_VALOR	,"@E 999,999,999.99")) 
	_cHtml := StrTran(_cHtml, "|it.7|"			, TransForm(ZZR->ZZR_TOTAL	,"@E 999,999,999.99"))
	_cHtml := StrTran(_cHtml, "|it.8|"			, TransForm(_nPrzDevol		,"@E 99,999"))
	_cHtml := StrTran(_cHtml, "|it.9|"			, AllTrim(ZZR->ZZR_CC))

	_cHtml := StrTran(_cHtml, "%COBS%"			, AllTrim(ZZR->ZZR_OBS))

	_cHtml := StrTran(_cHtml, "|CTPAPROVACAO|"	, Upper("Aprovação Solicitação Remessa "+|CTPAPROVACAO|))


	//pega dados do SCR caso tenha, caso não tenha é para aprovação solicitante
	If (_cAliasPesq)->NREGSCR > 0
		While (_cAliasPesq)->(!Eof())
			SCR->(DbGoto((_cAliasPesq)->NREGSCR))
			Aadd(_aAprov , FVerStSCR() )
			(_cAliasPesq)->(DbSkip())
		EndDo
	Else		//incluir solicitante 
		Aadd(_aAprov ,FVerStSOL() )	
	Endif 

    For _nPos := 1 to Len(_aAprov)
		_cHtml := StrTran(_cHtml, "|proc.1|"			, aAprov[_nPos,1])      //nivel
		_cHtml := StrTran(_cHtml, "|proc.2|"			, aAprov[_nPos,2])		//Codigo aprovador
		_cHtml := StrTran(_cHtml, "|proc.3|"			, aAprov[_nPos,3])		//Status
		_cHtml := StrTran(_cHtml, "|proc.4|"			, aAprov[_nPos,4])		//Aprovado por
		_cHtml := StrTran(_cHtml, "|proc.5|"			, aAprov[_nPos,5])		//Data da Aprovação
		_cHtml := StrTran(_cHtml, "|proc.6|"			, aAprov[_nPos,6])		//Observação

      //Guardar para envio de mensagem para usuário
    Next     

End Sequence 
Return _cHtml




//Aprovadores
Static Function FVerStSCR()	
Local _cStatus		:= "Documento aprovado" 
Local _cSituacao	:= ""
Local _aSCR 		:= {}

	Do Case
		Case SCR->CR_TIPO = "SC" .OR. SCR->CR_TIPO = "IP") .And. SCR->CR_STATUS == "01" .And. SCR->DBM_APROV == "1"
			_cSituacao := "Aprovado" //"Aprovado"
		Case SCR->CR_STATUS == "01"
			_cSituacao := "Pendente em níveis anteriores" //"Pendente em níveis anteriores"
			If _cStatus == "Documento aprovado" //"Documento aprovado"
				_cStatus := "Aguardando liberação(ões)" //"Aguardando liberação(ões)"
			EndIf
		Case (SCR->CR_TIPO = "SC" .OR. SCR->CR_TIPO = "IP") .And. SCR->CR_STATUS == "02" .And. SCR->DBM_APROV == "1"
			_cSituacao := "Aprovado" //"Aprovado"
		Case SCR->CR_STATUS == "02"
			_cSituacao := "Pendente" //"Pendente"
			If _cStatus == "Documento aprovado" //"Documento aprovado"
				_cStatus := "Aguardando liberação(ões)" //"Aguardando liberação(ões)"
			EndIf
		Case SCR->CR_STATUS == "03"
			_cSituacao := "Aprovado" //"Aprovado"
		Case SCR->CR_STATUS == "04"
			_cSituacao := "Bloqueado" //"Bloqueado"
			If _cStatus # "Documento aprovado" //"Documento aprovado"
				_cStatus := "Documento bloqueado" //"Documento bloqueado"
			EndIf
		Case SCR->CR_STATUS == "05"
			_cSituacao := "Aprovado/rejeitado pelo nível" //"Aprovado/rejeitado pelo nível"
		Case SCR->CR_STATUS == "06"
			_cSituacao := "Rejeitado"	//"Rejeitado"
			If _cStatus # "Documento rejeitado"   //"Documento rejeitado"
				_cStatus := "Documento rejeitado" //"Documento rejeitado"
			EndIf
		Case SCR->CR_STATUS == "07"
			_cSituacao := "Rejeitado/bloqueado por outro usuário"	//"Rejeitado/bloqueado por outro usuário"
			If _cStatus # "Documento rejeitado"   //"Documento rejeitado"
				_cStatus := "Documento rejeitado" //"Documento rejeitado"
			EndIf						
	EndCase
    Aadd( _aSCR,{	SCR->CR_NIVEL,;           					 //1
                	SCR->CR_APROV,;           					 //2
                   	_cStatus,;                          		//3
                   	AllTrim(UsrFullName(SCR->CR_USER)),; 		//4   
                   	DToC(SCR->CR_DATALIB),;    					//5
                   	SCR->CR_OBS,;              					//6
                   	SCR->CR_STATUS,;           					//7
                   	SCR->CR_IDWF,;             					//8
                   	SCR->NREGSCR}              					//9
					_cSituacao )								//10

Return _aSCR


//Solicitante
Static Function FVerStSOL()	
Local _aSCR			:= {}
Local _cStatus		:= "Aguardando Aprovação Solicitante"
Local _cSituacao	:= "Pendente de Aprovação"

    Aadd( _aSCR,{	"000",;           					 //1
                	ZZR->ZZR_USUSOL,;           					 //2
                   	_cStatus,;                          		//3
                   	AllTrim(UsrFullName(ZZR->ZZR_USUSOL)),; 		//4   
                   	DToC(ZZR->ZZR_SOLDTA),;    					//5
                   	ZZR->ZZR_OBS,;              					//6
                   	"",;           					//7
                   	"",;             					//8
                   	""}              					//9
					_cSituacao )								//10
Return _aSCR



