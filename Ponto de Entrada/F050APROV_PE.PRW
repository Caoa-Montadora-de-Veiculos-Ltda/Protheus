#Include "PROTHEUS.CH"
#Include "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"

//------------------------------------------------------------------
/*/{Protheus.doc} F050Aprov
    Função para gerar Alçada de Aprovação  de acordo para o titulos
@author     Roberto Marques 
@since 		21/08/2024  
@version 	1.0
@type 		User function
@history    27/03/2025" + "<br>" Wanderley Silva" + "<br>" Ajustes e correções de erros
/*/
//------------------------------------------------------------------- 
User Function  F050Aprov(cFILIAL,cPREFIXO,cTitulo,cPARCELA,cTIPO,cFORNCLI,cLOJA,nValor,cTPSAP,cOrigem,nMoeda,nTXMoeda,lMemory)
	Local mSQL := ""
	Local cAliasTrb := GetNextAlias()

	Local cMsgRet   := ""
	Local cMsg      := ""
	Local cNivel1   := ""
	Local cUserApro := ""
	Local cSubst    := ""

	Local cQuery    := ""
	Local cAlias 	:= ""
	Local lEnvMail  := .F.

	DEFAULT lMemory := .T.

	mSQL := "SELECT DHL_COD, DHL_DESCRI, DHL_COD, ZE5_CC, ZE5_USER, ZE5_NIVEL "
	mSQL += "  FROM " + RetSqlName("DHL") + " DHL "
	mSQL += " INNER JOIN " + RetSqlName("ZE5") + " ZE5 "
	mSQL += "         ON ZE5_FILIAL = '" + xFilial("ZE5") + "' "
	mSQL += "        AND ZE5_PERFIL = DHL_COD  "
	mSQL += "        AND ZE5.D_E_L_E_T_ = ' ' "
	mSQL += " WHERE " + STR(nValor, 17, 2) + " BETWEEN DHL_LIMMIN AND DHL_LIMMAX "
	mSQL += "   AND DHL_COD = ZE5_PERFIL "
	mSQL += "   AND DHL.D_E_L_E_T_ = ' ' "
	mSQL += "   AND DHL_FILIAL = '" + xFilial("DHL") + "' "
	mSQL += "   AND ZE5_CARTEI = 'P' "
	mSQL += "   AND INSTR(ZE5_TPSAP,'" + Alltrim(cTPSAP) + "') > 0 "
	mSQL += " ORDER BY ZE5_NIVEL "

	mSQL := ChangeQuery(mSQL)
	dbUseArea(.T.,"TOPCONN",TcGenQry(,,mSQL),cAliasTrb,.T.,.F.)
	DbSelectArea(cAliasTrb)
	(cAliasTrb)->(dbGoTop())

	cMsgRet := ""

	While !(cAliasTrb)->(EOF())

		cSubst:= U_GetSubst((cAliasTrb)->ZE5_USER)
		
		cMsg := " INCLUSÃO TITULO MANUAL - Data: " + DTOC(dDATABASE) 
		cMsg += " - Hora:" + TIME() + Chr(13) + Chr(10)
		cMsg += " Usuario: "+__cUserID + " - "+UsrRetName(__cUserID) 
		cMsg +=	"  - Aprovador: " + (cAliasTrb)->ZE5_USER + " - " + UsrRetName((cAliasTrb)->ZE5_USER) 
		If !Empty(cSubst)
			cMsg += " Substituto: "+cSubst + " - "+UsrRetName(cSubst) 
		EndIf
		cMsg += Chr(13) + Chr(10) + " Valor: "+AllTrim(TransForm(nValor,PesqPict("SE2","E2_VALOR")))
		cMsg +=	"  - Moeda:" + Str(nMoeda) 
        cMsg += "  - Taxa Moeda: " + AllTrim(TransForm(nTXMoeda,PesqPict("SE2","E2_TXMOEDA"))) + Chr(13) + Chr(10)
		cMsg += " Status: AGUARDANDO APROVAÇÃO "  + Chr(13) + Chr(10)
		cMsg += " ------------------------------------------------------------ "  + Chr(13) + Chr(10)
		
		// Início 393
		cAlias := GetNextAlias()

		cQuery := " Select Z12_NUM "
		cQuery += " From "+ RetSqlName("Z12") +" Z12 "
		cQuery += " Where Z12.D_E_L_E_T_ = ' ' "
		cQuery += " And Z12_ORIGEM = '"+ cOrigem +"' "
		cQuery += " And Z12_FILIAL = '"+ xFilial("Z12") +"' "
		cQuery += " And Z12_PREFIX = '"+ cPrefixo +"' "
		cQuery += " And Z12_TITULO = '"+ cTitulo +"' "
		cQuery += " And Z12_PARCEL = '"+ cPARCELA +"' "
		cQuery += " And Z12_TIPO = '"+ cTipo +"' "
		cQuery += " And Z12_CLIFOR = '"+ cFORNCLI +"' "
		cQuery += " And Z12_LOJA = '"+ cLOJA +"' "
		cQuery += " And Z12_DATA = '"+ DtoS(dDataBase) +"' "
		cQuery += " And Z12_APROVA = '"+ (cAliasTrb)->ZE5_USER +"' "
		cQuery += " And Z12_STATUS = 'P' "

		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAlias,.T.,.F.)

		If Empty(cNivel1)	//PCCRFO - 07/08/2026 - Chamado 000800
			cNivel1   := (cAliasTrb)->ZE5_NIVEL
			cUserApro := (cAliasTrb)->ZE5_USER
		EndIf

		If (cAlias)->(Eof()) // se não encontrar

			Z12->(RecLock("Z12",.T.))
		
				Z12->Z12_FILIAL  := xFilial("Z12")
				Z12->Z12_NUM     := GETSXENUM("Z12","Z12_NUM")
				Z12->Z12_ORIGEM  := cOrigem
				Z12->Z12_PREFIX  := cPrefixo
				Z12->Z12_TITULO  := cTitulo
				Z12->Z12_PARCEL  := cPARCELA
				Z12->Z12_TIPO    := cTipo
				Z12->Z12_CLIFOR  := cFORNCLI
				Z12->Z12_LOJA    := cLOJA
				Z12->Z12_DATA    := dDataBase
				Z12->Z12_STATUS  := "P"
				Z12->Z12_NIVEL   := (cAliasTrb)->ZE5_NIVEL
				Z12->Z12_APROVA  := (cAliasTrb)->ZE5_USER
				Z12->Z12_APRNOM  := UsrRetName((cAliasTrb)->ZE5_USER)
				Z12->Z12_FILORI  := cFILIAL
				Z12->Z12_OBS     := cMsg

			Z12->(MsUnLock())
			ConfirmSX8()

			If !lEnvMail
				U_F050Mail((cAliasTrb)->ZE5_USER,1)
				lEnvMail := .T.
			EndIF

		EndIf

		cMsgRet  += cMsg

		(cAlias)->(dbCloseArea())
		// Fim 393
		(cAliasTrb)->(DbSkip())
	EndDo

	IF lMemory
		M->E2_XANIVEL := cNivel1
		M->E2_XUAPROV := cUserApro
	Else
		SE2->E2_XANIVEL := cNivel1
		SE2->E2_XUAPROV := cUserApro
	EndIf

	(cAliasTrb)->(dbCloseArea())

Return cMsgRet

//------------------------------------------------------------------
/*/{Protheus.doc} F050DelAp
    Função para Estornar Aprovadores Existentes na Alçada
@author     Roberto Marques 
@since 		21/08/2024  
@version 	1.0
@type 		User function
@history    27/03/2025" + "<br>" Wanderley Silva" + "<br>" Ajustes e correções de erros
@see  FA050ALT, FA040ALT
/*/
//------------------------------------------------------------------- 
User Function  F050DelAp(cFILIAL,cOrigem,cPREFIXO,cTitulo,cPARCELA,cTIPO,cFORNCLI,cLOJA,cFilOri)

	dbSelectArea("Z12")
	Z12->(dbSetOrder(4))//Z12_FILIAL+Z12_ORIGEM+Z12_PREFIX+Z12_TITULO+Z12_PARCEL+Z12_TIPO+Z12_CLIFOR+Z12_LOJA
	Z12->(ddbSeek(xFilial("Z12")+cOrigem+cPREFIXO+cTitulo+cPARCELA+cTIPO+cFORNCLI+cLOJA+cFilOri))
	While Z12->(!EOF()) .AND. Z12->(Z12_FILIAL+Z12_ORIGEM+Z12_PREFIX+Z12_TITULO+Z12_PARCEL+Z12_TIPO+Z12_CLIFOR+Z12_LOJA+Z12_FILORI) = xFilial("Z12")+cOrigem+cPREFIXO+cTitulo+cPARCELA+cTIPO+cFORNCLI+cLOJA+cFilOri
		RecLock("Z12", .F.)
		ddbDelete()
		msUnlock()
		Z12->(ddbSkip())
	enddo
Return

//------------------------------------------------------------------
/*/{Protheus.doc} F050Mail
Envio de Email de aviso de titulo a aprovar
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
User Function F050Mail(cUser,nType)
	
	Local cPara     := UsrRetMail(cUser)
	Local cNomeUser := UsrRetName(cUser)
	Local cCC       := AllTrim(UsrRetMail(RetCodUsr()))
	Local cMailSup  := ""
    Local cCorpo    := ""
	Local cObsMail  := ""
	Local cTipo     := IIF(nType==1,"INCLUSAO","ALTERACAO")
    Local cAssunto  := "[WF INTERNO CAOA] "+cTipo+" DE TITULO AP MANUAL Nro."+Alltrim(M->E2_NUM)

	Local cGrpCaoa  := SuperGetMV( "CMV_GRPWFL" ,,"")
	Local aSuperior := FWSFUsrSup(RetCodUsr())
	
	If !empty(aSuperior)
		cMailSup  := FWSFALLUSERS({aSuperior[1]})[1,5]
	EndIF

	cSubst:= U_GetSubst(cUser)

	IF !Empty(cSubst)
		cCC += ";"+UsrRetMail(cSubst)
	EndIF
		

	cCC += iif(!Empty(cMailSup),";"+cMailSup,"") 
	cCC += iif(!Empty(cGrpCaoa),";"+cGrpCaoa,"")


    cCorpo := "Olá, "+ cNomeUser +" <br>"
 	cCorpo += "<br>"
    cCorpo += IIF(nType==1,"Inclusao","Alteracao")+" de título manual AP, o qual será submetido a análise de gestores!<br>"
    cCorpo += "<br>"
	cCorpo += "Informações do título AP manual: <br><br>"
		
	cCorpo := "<table border='1' cellspacing='0' cellpadding='4' style='border-collapse:collapse;font-family:Arial;font-size:12px;'>"

	cCorpo += "<tr><td><b>Empresa do grupo</b></td><td>" + xFilial("SE2") + "</td></tr>"
	cCorpo += "<tr><td><b>Filial</b></td><td>" + xFilial("Z12") + "</td></tr>"
	cCorpo += "<tr><td><b>Número do registro AP</b></td><td>" + M->E2_NUM + "</td></tr>"
	cCorpo += "<tr><td><b>Parcela AP</b></td><td>" + M->E2_PARCELA + "</td></tr>"
	cCorpo += "<tr><td><b>Código do fornecedor</b></td><td>" + M->E2_FORNECE + "</td></tr>"
	cCorpo += "<tr><td><b>Loja do fornecedor</b></td><td>" + M->E2_LOJA + "</td></tr>"
	cCorpo += "<tr><td><b>Nome do fornecedor</b></td><td>" + M->E2_NOMFOR + "</td></tr>"
	cCorpo += "<tr><td><b>Emissão</b></td><td>" + Dtoc(M->E2_EMISSAO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento</b></td><td>" + Dtoc(M->E2_VENCTO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento real</b></td><td>" + Dtoc(M->E2_VENCREA) + "</td></tr>"
	cCorpo += "<tr><td><b>Valor</b></td><td>" + AllTrim(Transform(M->E2_VALOR, PesqPict("SE2", "E2_VALOR"))) + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo Protheus</b></td><td>" + M->E2_TIPO + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo CAOA</b></td><td>" + M->E2_XTPSAP + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza financeiro</b></td><td>" + M->E2_NATUREZ + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza CAOA</b></td><td>" + M->E2_XTNATUR + "</td></tr>"
	cCorpo += "<tr><td><b>Histórico de inclusão CAOA</b></td><td>" + M->E2_HIST + "</td></tr>"
	cCorpo += "<tr><td><b>Observações e justificativa de inclusão</b></td><td>" + M->E2_XOBSJUT + "</td></tr>"
	cCorpo += "<tr><td><b>Usuário de inclusão</b></td><td>" + cUserName + "</td></tr>"
	cCorpo += "<tr><td><b>Destinado ao aprovador</b></td><td>" + cNomeUser + "</td></tr>"
	IF !Empty(cSubst)
		cCorpo += "<tr><td><b>Aprovador Substituto</b></td><td>" + UsrRetName(cSubst) + "</td></tr>"
	EndIf
	cCorpo += "<tr><td><b>Status do título</b></td><td> EM APROVAÇÃO </td></tr>"

	cCorpo += "</table>"
	cCorpo += "<br><br>"
    
    cCorpo += "Atenciosamente"
    cCorpo += "<br>"
    cCorpo += "Setor Financeiro - CAOA"
    cCorpo += "<br>"

	cObsMail := "Usuario: "+cUser + " - "+ cNomeUser + CRLF
    cObsMail += "Envio de Alçada:   " + dtoc(date())
              	
    //   	  (cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,Rotina ,	Observação	, cReplyTo	)
    U_ZGENMAIL( cPara,cCC,cAssunto,cCorpo,,.F.,.F.,,cObsMail )  

Return(NIL)

Static Function RetMailSup(cUseCod)
cRet:= FWSFALLUSERS({FWSFUsrSup(cUseCod)[1]})[1,5]
Return cRet


