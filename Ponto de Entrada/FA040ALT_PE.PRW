#include "Totvs.ch"
#include "topconn.ch"
#INCLUDE "TBICONN.CH"

/*/{Protheus.doc} FA040ALT
    P.E. antes de alterar o titulo a receber, para validacao
@type function
@version  2.0
@author Ronaldo.Dantas
@since 13/03/2025
@return _lRet, retorno logico
/*/
User Function FA040ALT()

	//Declarando variaveis
	Local _aAreaAt  As array
	Local _aAreaZ12 As array
	Local _lRet     As logical
	Local lAPROV    As logical
	Local lExecAuto AS logical	
	Local lCarga    As logical
	Local lValDepto As logical
	Local cFunBkp   As character
	Local cMsg      As character
	Local cMsgAlt   As character
	Local cUserApro As character
	Local cRotinas  As character
	Local cXBLOCKP  As character
	Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
	Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

	//Atribuindo valores nas variaveis
	_aAreaAt  := GetArea()
	_aAreaZ12 := Z12->(GetArea())
	_lRet     :=.T.
	cFunBkp   := FunName()
	cMsg      := ""
	cMsgAlt   := ""
	lAPROV    := U_CheckWF() // Chamado 000620 - Enviar para WF Titulos Reprovados quando alterados
	cUserApro := ""
	cRotinas  := Upper(SuperGetMv("COA_WFROTR",,""))
	lExecAuto := isBlind()
	lCarga    := FwIsInCallStack("U_PA10002B")	//Carga CSV - ExecAuto da FINA040 (mesma ou outra empresa via StartJob)
	
    If !FwIsinCallStack("U_EVSCAMPO")
        cXBLOCKP  := SuperGetMv("COA_WFBLCK",,"")
    else
        cXBLOCKP  := M->E1_XBLQREC
    Endif

	//Validação de DEPARTAMENTO e FINALIDADE (regra única para tela e carga)
	// - Tela FINA040/FINA740: Eduardo Grando - chamado(000764) - 14.03.2025 - aplica-se somente quando a origem do título é a própria rotina
	// - Carga CSV (PA100002 -> ExecAuto FINA040): chamado 000873 - aplica-se somente a títulos de origem FINA040
	lValDepto := ( lCarga .AND. ALLTRIM(SE1->E1_ORIGEM) == 'FINA040' ) .OR. ;
	             ( !lExecAuto .AND. (cFunBkp $ "FINA040/FINA740") .AND. cFunBkp == ALLTRIM(SE1->E1_ORIGEM) )

	If lValDepto .AND. ( EMPTY(M->E1_XDEPTO) .OR. EMPTY(M->E1_XFINAL) .OR. ALLTRIM(M->E1_ORIGEM) <> 'FINA040' )
		Help(" ",,"FA040ALT",,"Os campos DEPARTAMENTO e/ou FINALIDADE não foram preenchidos",1,0,,,,,, {"Estes campos são obrigatórios."})
		RestArea(_aAreaAt)
		RestArea(_aAreaZ12)
		Return(.F.)
	EndIf

	//Carga CSV (PA100002) não passa pela integração SAP nem pela alçada/WF
	If lCarga
		RestArea(_aAreaAt)
		RestArea(_aAreaZ12)
		Return(_lRet)
	EndIf

	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
		If Findfunction("U_CMVSAP15")
			U_CMVSAP15(4)
		EndIf
	//ElseIf ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
		If Findfunction("U_ZSAPF015")
			U_ZSAPF015(4)
		EndIf
	EndIf

	/* Chamado 000663 - Guidi
	If lAPROV
		lAprov := (M->E1_XBLQREC <> " ") // Chamado 000215 - Couto
	EndIf
	*/

	// AJUSTE PARA PERMITIR QUE SEJA GERADO TITULOS COM ZE8_GERAWF = 'N'
	If lAPROV
		lAprov := ( Posicione("ZE8",1,xfilial("ZE8")+M->E1_XTPSAP,"ZE8_GERAWF") == 'S')
	EndIf

	If lAPROV //.and. sTemAlcada() 
		
		if (cFunBkp $ "FINA040 | FINA740 |"+cRotinas)
			
			IF(M->E1_XSTAPRO $ "PR")
				
				Z12->(DbGoTop())
				Z12->(DbSetOrder(4)) // Z12_FILIAL+Z12_PREFIX+Z12_TITULO+Z12_PARCEL+Z12_TIPO+Z12_CLIFOR+Z12_LOJA+Z12_APROVA+Z12_ORIGEM
				If Z12->(DbSeek(xFilial("Z12")+M->E1_PREFIXO+M->E1_NUM+M->E1_PARCELA+M->E1_TIPO+M->E1_CLIENTE+M->E1_LOJA))
					Do  While Z12->( !Eof() .And. (Z12_PREFIX == M->E1_PREFIXO) .And. (Z12_TITULO == M->E1_NUM) .And. (Z12_PARCEL == M->E1_PARCELA) .And. (Z12_TIPO == M->E1_TIPO) .And. (Z12_CLIFOR == M->E1_CLIENTE) .And. (Z12_LOJA ==M->E1_LOJA) .And. (Z12_ORIGEM =="SE1") .AND. (Z12_FILORI==M->E1_FILIAL))
						Z12->(RecLock("Z12",.F.))
						Z12->Z12_STATUS := "P"
						Z12->(MsUnLock())

						U_F040Mail((Z12->Z12_APROVA),2)

						cUserApro := Z12->Z12_APROVA

						Z12->( DbSkip() )
					EndDo
				Endif
				
				M->E1_XSTAPRO := "P"
				M->E1_XANIVEL := FirstNVL(xFilial("Z12"),M->E1_PREFIXO,M->E1_NUM,M->E1_PARCELA,M->E1_TIPO,M->E1_CLIENTE,M->E1_LOJA,"SE1",xFilial("SE1"))
				M->E1_XUAPROV := cUserApro
				M->E1_XBLQREC := "W"
				
				cSubst:= U_GetSubst(cUserApro)

				cMsgAlt := M->E1_XHISTAL +  Chr(13) + Chr(10)
				cMsgAlt += " ALTERAÇÃO TITULO MANUAL - Data: " + DTOC(dDATABASE) + " - Hora:" + TIME() + Chr(13) + Chr(10)
				cMsgAlt	+= " Valor :"+AllTrim(TransForm(M->E1_VALOR,PesqPict("SE1","E1_VALOR")))
				cMsgAlt	+= "  - Valor Origem Aprovado: "+AllTrim(TransForm(M->E1_XVLRORI,PesqPict("SE1","E1_XVLRORI"))) + Chr(13) + Chr(10)
				cMsgAlt += " Aprovador:"+cUserApro + "-" + UsrRetName(cUserApro)
				If !Empty(cSubst)
					cMsgAlt += " Substituto: "+cSubst + " - "+UsrRetName(cSubst) 
				EndIf			
				cMsgAlt += " Status: AGUARDANDO APROVAÇÃO "  + Chr(13) + Chr(10)
				cMsgAlt += " ------------------------------------------------------------ "  + Chr(13) + Chr(10)
				
				M->E1_XHISTAL := cMsgAlt

			Endif
		Endif
		
	Endif
	RestArea(_aAreaAt)
	RestArea(_aAreaZ12)

Return(_lRet)

//------------------------------------------------------------------
/*/{Protheus.doc} F040Mail
Envio de Email de aviso de titulo a aprovar
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
User Function F040Mail(cUser,nType)

	Local cPara     := UsrRetMail(cUser)
	Local cNomeUser := UsrRetName(cUser)
	Local cCC       := AllTrim(UsrRetMail(RetCodUsr()))
	Local cMailSup  := ""
	Local cCorpo    := ""
	Local cObsMail  := ""
	Local cTipo     := IIF(nType==1,"INCLUSAO","ALTERACAO")
	Local cAssunto  := "[WF INTERNO CAOA] "+cTipo+" DE TITULO AR MANUAL Nro."+Alltrim(M->E1_NUM)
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
	cCorpo += "<tr><td><b>Número do registro AR</b></td><td>" + M->E1_NUM + "</td></tr>"
	cCorpo += "<tr><td><b>Parcela AR</b></td><td>" + M->E1_PARCELA + "</td></tr>"
	cCorpo += "<tr><td><b>Código do cliente</b></td><td>" + M->E1_CLIENTE + "</td></tr>"
	cCorpo += "<tr><td><b>Loja do cliente</b></td><td>" + M->E1_LOJA + "</td></tr>"
	cCorpo += "<tr><td><b>Nome do cliente</b></td><td>" + M->E1_NOMCLI + "</td></tr>"
	cCorpo += "<tr><td><b>Emissão</b></td><td>" + Dtoc(M->E1_EMISSAO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento</b></td><td>" + Dtoc(M->E1_VENCTO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento real</b></td><td>" + Dtoc(M->E1_VENCREA) + "</td></tr>"
	cCorpo += "<tr><td><b>Valor</b></td><td>" + AllTrim(Transform(M->E1_VALOR, PesqPict("SE1", "E1_VALOR"))) + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo Protheus</b></td><td>" + M->E1_TIPO + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo CAOA</b></td><td>" + M->E1_XTPSAP + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza financeiro</b></td><td>" + M->E1_NATUREZ + "</td></tr>"
	cCorpo += "<tr><td><b>Histórico de inclusão CAOA</b></td><td>" + M->E1_HIST + "</td></tr>"
	cCorpo += "<tr><td><b>Observações e justificativa de inclusão</b></td><td>" + M->E1_XOBSJUT + "</td></tr>"
	cCorpo += "<tr><td><b>Usuário de inclusão</b></td><td>" + cUserName + "</td></tr>"
	cCorpo += "<tr><td><b>Destinado ao aprovador</b></td><td>" + cNomeUser + "</td></tr>"
	IF !Empty(cSubst)
		cCorpo += "<tr><td><b>Aprovador Substituto</b></td><td>" + UsrRetName(cSubst) + "</td></tr>"
	EndIf
	cCorpo += "<tr><td><b>Status do título</b></td><td> EM APROVAÇÂO </td></tr>"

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

//-------------------------------------------------------------------
/*/{Protheus.doc} FirstNVL
Consulta qual proximo nivel de aprovação

@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------
Static Function FirstNVL(cFilz12,cPrefixo,cTitulo,cParcela,cTipo,cForCli,cLoja,cOrigem,cFilOri)
	Local aArea		:= FWGetArea()
	Local cSql		:= ""
	Local clAlias	:= GetNextAlias()	// VIRADA24X25
	Local cRet      := ""

	cSql := " SELECT Z12_NIVEL "
	cSql += " FROM " + RetSqlName("Z12") + " Z12 "
	cSql += " WHERE Z12_FILIAL = '" + cFilz12 + "' "
	cSql += "   AND Z12_PREFIX = '" + cPrefixo + "' "
	cSql += "   AND Z12_TITULO = '" + cTitulo + "' "
	cSql += "   AND Z12_PARCEL = '" + cParcela + "' "
	cSql += "   AND Z12_TIPO   = '" + cTipo + "' "
	cSql += "   AND Z12_CLIFOR = '" + cForCli + "' "
	cSql += "   AND Z12_LOJA   = '" + cLoja + "' "
	cSql += "   AND Z12_ORIGEM = '" + cOrigem + "' "
	cSql += "   AND Z12_FILORI = '" + cFilOri + "' "
	cSql += "   AND Z12.D_E_L_E_T_ = ' ' "
	cSql += " ORDER BY Z12_NIVEL "

	If Select(clAlias) > 0
		(clAlias)->(dbCloseArea())
	Endif

	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSql),clAlias,.T.,.T.)

	(clAlias)->(dbGoTop())

	If (clAlias)->(!Eof())

		cRet := ( clAlias )->Z12_NIVEL

	EndIF

	(clAlias)->(dbCloseArea())

	FWRestArea(aArea)

Return(cRet)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sTemAlcada
  Ela é responsável por ler o parâmetro, buscar o registro, comparar os
  campos e retornar se uma alteração relevante ocorreu.

@author 	Wanderley M Silva
@since 		14/07/2025
@version 	1.0
@type 		Static Function
@return .T. se um campo não definido em COA_ALTSE1 foi alterado
*/
//-----------------------------------------------------------------------------
Static Function sTemAlcada()

Local lRet           := .F. // Inicia o retorno como falso
Local cPCampos       := GetMV("COA_ALTSE1",, "")
Local aCpFree        := StrTokArr(cPCampos, ",")
Local aStruSE1       := {}
Local nX             := 0
Local cCampo         := ""

AADD( aCpFree, "E1_XSTAPRO")
AADD( aCpFree, "E1_XANIVEL")
AADD( aCpFree, "E1_XBLQREC")
AADD( aCpFree, "E1_XUAPROV")

If !Empty(aCpFree)

    aStruSE1 := SE1->(DbStruct())

    For nX := 1 To Len(aStruSE1)
        cCampo := aStruSE1[nX][1]

        // Se o valor do campo no banco for diferente do valor na memória...
        If SE1->&(cCampo) != M->&(cCampo) 

            // ...verifica IMEDIATAMENTE se este campo está na lista de isentos
            If aScan(aCpFree, {|cAudit| Upper(AllTrim(cAudit)) == Upper(AllTrim(cCampo))}) == 0 // Verifica se o Campo precisa de alçada
                lRet := .T. 
				Help(" ",,"FA040ALT",,"O campo "+cCampo+" foi alterado",1,0,,,,,, {"Este Registro será enviado para Aprovação."})
                Exit        
            EndIf
        EndIf
	Next nX

EndIf

Return lRet
