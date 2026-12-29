#INCLUDE "Protheus.ch"
#Include "TOPCONN.CH"
#Include "TbiConn.ch"


//-----------------------------------------------------------------------------
/*/{Protheus.doc} FA050DEL
Ponto de Entrada na exclusão de Títulos a Pagar (FINA050) para impedir
que usuários não autorizados excluam títulos com status "Aprovado".
A autorização é validada pelo grupo do usuário contra o parâmetro MV_COAWFMS.
@type User Function
@author Victor Ramon DV2
@since 22/11/2024
@history 18/08/2025; Wanderley M Silva; Criação da trava de exclusão.
@history 27/01/2026 ,Plinio Ribeiro ,Validacao e Gravacao da Justificativa do Reembolso (GAP516)
@history 18/03/2026 ,Plinio Ribeiro ,Validacao da permissao para exclusao do Titulo - Chamado 679
@history 09/12/2026 ,Joni ,Chamado 001054 (MIT031 TSC, cenário 246): título gerado pela Transferência de Saldos entre Carteiras só é excluído pelo cancelamento da TSC
@history 17/12/2026 ,Joni ,Chamado 001079 (EIC08-ID01222): PR vinculada a carta de crédito não pode ser excluída (NEGTRAVA "TITULO" da F0122216); estorno da negociação (__lNegLC) exclui o PA dela sem a checagem do grupo COA_WFMSTR
@version 1.0
@return lRet, Logical, Retorna .T. para permitir a exclusão ou .F. para bloquear.
/*/
//-----------------------------------------------------------------------------
User Function FA050DEL()

	Local lRET      := .T.
	Local cNF       := SE2->E2_NUM                 // PEGA A O NUMERO TITULO QUE ESTA SENDO EXCLUIDO
	Local cSer      := SE2->E2_PREFIXO             // PEGA SERIE
	Local cCodCli   := SE2->E2_FORNECE             // PEGA CLIENTE
	Local cLoja     := SE2->E2_LOJA                // PEGA LOJA
	Local cParcela  := SE2->E2_PARCELA
	Local cTipo     := SE2->E2_TIPO
	Local cNome     := SE2->E2_NOMFOR
	Local nValor    := SE2->E2_VALOR
	Local nRecSE2   := SE2->(RecNo())
	Local cFilSE2   := SE2->E2_FILORIG
	Local cPlaca    := SE2->E2_XPLACA
	Local cOBS		:= ""
	Local cGrpMaster:= ""
	Local cCodUsr   := RetCodUsr()
	Local cNomUsr   := UsrRetName(cCodUsr)
	Local aGrpUser  := {}
	Local lPodeExc  := .F. // Inicia presumindo que não tem permissão
	Local ni         := 0
	
	//Chamado 001054 (TSC) - 09/12/2026: título a pagar gerado pela Transferência de Saldos entre Carteiras é excluído
	//só pelo cancelamento da TSC (U_F0192732), que estorna as baixas das origens junto
	If !FWIsInCallStack("U_F0192732") .And. FindFunction("U_F0192734")
		cOBS := U_F0192734("P")
		If !Empty(cOBS)
			Help(,,"FA050DEL",,"Este título foi gerado pela Transferência de Saldos entre Carteiras (ID " + cOBS + ").",1,0,,,,,, ;
				{"Use Rastreabilidade / Cancelar baixa da TSC para estornar a transferência."})
			Return .F.
		EndIf
		cOBS := ""
	EndIf

	//Chamado 001079 (EIC08-ID01222, D-06/7) - 17/12/2026: PR vinculada a carta de crédito não é excluída no financeiro
	//(a própria negociação da carta troca PR por PA pelo FINA050 automático e passa livre)
	cOBS := F50TrvLC(nRecSE2)
	If !Empty(cOBS)
		Help(,,"FA050DEL",,cOBS,1,0,,,,,,{"Desvincule a parcela na carta de crédito (Negociações da LC) antes de excluir o título."})
		Return .F.
	EndIf
	cOBS := ""

	//PCCRFO - 18/03/2026 - Chamado 679
	// COMEX-EIC01: ExecAuto do cambio (EICAP100/EICFI400) deve excluir/liquidar parcela mesmo aprovada.
	If Type("lF050Auto") == "L" .And. !lF050Auto .And. !(cCodUsr $ SuperGetMV("FS_C016791",.F.,""))
		If !(FindFunction("U_F0121601") .And. U_F0121601())
			Help(,,"FA050DEL",,"Usuário sem permissão para exclusão de Títulos a Pagar.",1,0,,,,,,{"Entre em contato com o Administrador do Sistema."})
			Return .F.
		EndIf
	EndIf

	//PCCRFO - 18/11/2026 - Chamado 000962
	If !FWIsInCallStack("U_J01DCPAG")

		If !Empty(SE2->E2_XCR) .And. !FWIsInCallStack("U_FA070CAN")
			Help(,,"FA050DEL",,"Este título foi gerado pelo contas a receber, 'GERACP', exclua o título de origem!",1,0,,,,,,{"Entre em contato com o Administrador do Sistema."})
			Return .F.
		Endif

		// 1. Valida se o título está com o status "Aprovado"
		//Chamado 001079 (EIC08-ID01222) - 17/12/2026: o estorno da negociação da carta de crédito (F0122216, flag __lNegLC)
		//exclui o PA que a própria negociação gerou; não passa pela checagem do grupo
		If ( SE2->E2_XSTAPRO == "A" .or. EMPTY(SE2->E2_XSTAPRO) ) .And. !(FindFunction("U_F0121601") .And. U_F0121601()) ;
			.And. !(Type("__lNegLC") == "L" .And. __lNegLC)
			
			// 2. Busca o parâmetro com os grupos mestres
			cGrpMaster  := SuperGetMV("COA_WFMSTR",, "")
			
			// 3. Busca TODOS os grupos aos quais o usuário logado pertence
			aGrpUser := UsrRetGrp(cNomUsr, cCodUsr)
			
			// 4. Verifica se PELO MENOS UM dos grupos do usuário está na lista de permissão
			For ni := 1 To Len(aGrpUser)
				If AllTrim(aGrpUser[ni]) $ cGrpMaster
					lPodeExc := .T.
					Exit // Encontrou um grupo válido, pode parar de procurar
				Endif
			Next ni
			
			// 5. Se, após verificar todos os grupos, não encontrou permissão, bloqueia.
			If !lPodeExc
				Help(,,"FA050DEL",,"Usuário não pertence a um grupo com permissão para excluir títulos já aprovados.",1,0,,,,,,{"Entre em contato com o Administrador do Sistema."})
				lRet := .F.
			EndIf

		EndIf

	EndIf

	//PCCRFO - 27/01/2026 - Valida o Estorno Reembolso (GAP156)
	If lRet .And. AllTrim(SE2->E2_XIDREE) == "1" .And. !Empty(SE2->E2_XREEMB)
		If (lRet := FWIsInCallStack("U_F0251620"))
			cOBS := AllTrim(SE2->E2_HIST) + CRLF + CRLF + AllTrim(SE2->E2_XOBSJUT)
		Else
			Help(,,"FA050DEL",,"Exclusão do Titulo de Reembolso não permitido.",1,0,,,,,,{"Execute o estorno de Reembolso no Contas a Receber."})
		EndIf
	EndIf

	If lRet

		cCGC  := Posicione("SA2",1,xFilial("SA2")+cCodCli+cLoja,"A2_CGC")

		oLog     := EVS_LOG_GENERICO():New()
		oLog:AddLog("SE2", SE2->(RECNO()), "CONTAS A PAGAR", cNF,cSer,cCodCli,cLoja,cNome,nValor,cParcela,cTipo,"EXCLUSAO", "Nota titulo a pagar",cCGC)
		FREEOBJ( oLog )

		//PCCRFO - 27/01/2026 - Grava o Historico e Justificativa do Reembolso na Tabela ZH1 (GAP156)
		If !Empty(cOBS)

			cCodCli := PadR(cCodCli	,GetSX3Cache("ZH1_CLIFOR"	,"X3_TAMANHO"))
			cLoja	:= PadR(cLoja	,GetSX3Cache("ZH1_LOJA"		,"X3_TAMANHO"))
			cNF		:= PadR(cNF		,GetSX3Cache("ZH1_DOC"		,"X3_TAMANHO"))
			cSer	:= PadR(cSer	,GetSX3Cache("ZH1_SERIE"	,"X3_TAMANHO"))
			cParcela:= PadR(cParcela,GetSX3Cache("ZH1_PARCEL"	,"X3_TAMANHO"))
			cTipo	:= PadR(cTipo	,GetSX3Cache("ZH1_TIPO"		,"X3_TAMANHO"))

			ZH1->(DbSetOrder(1)) //ZH1_FILIAL+ZH1_CLIFOR+ZH1_LOJA+ZH1_DOC+ZH1_SERIE+ZH1_PARCEL+ZH1_TIPO
			If ZH1->(DbSeek(xFilial("ZH1")+cCodCli+cLoja+cNF+cSer+cParcela+cTipo))
				RecLock("ZH1",.F.)
				ZH1->ZH1_OBS := cOBS
				ZH1->(MsUnLock())
			EndIf
			
		EndIf
		If !Empty(cPlaca)
			z02FindDel(nRecSE2,cFilSE2,cPlaca)
		EndIf
	EndIf

	
Return lRet

//---------------------------------------------------------------------
/*/{Protheus.doc} F50TrvLC
Chamado 001079 (D-06/7): título PR posicionado que está vinculado a uma carta de
crédito. Acha a parcela da SWB (tipo F) pelo título e pergunta à biblioteca da
carta (NEGTRAVA, momento TITULO). Não barra a própria negociação (flag __lNegLC
ou pilha F22BxTit/F22Negoc, que exclui o PR pelo FINA050 automático).
@author     Joni
@since      17/12/2026
@param      nRecSE2, numeric, RecNo do SE2 em exclusão
@return     character, motivo da recusa (vazio = pode excluir)
/*/
//---------------------------------------------------------------------
Static Function F50TrvLC(nRecSE2)
	Local cMsg      := ""
	Local cAliQ     := ""
	Local nRecSWB   := 0
	Local cFilSWB   := ""
	Local cPref     := ""
	Local cNum      := ""
	Local cParc     := ""
	Local cForn     := ""
	Local cLoja     := ""

	If AllTrim(SE2->E2_TIPO) <> "PR" .Or. !FindFunction("U_F0122216")
		Return ""
	EndIf
	If (Type("__lNegLC") == "L" .And. __lNegLC) .Or. FWIsInCallStack("F22BXTIT") .Or. FWIsInCallStack("F22NEGOC")
		Return ""
	EndIf

	cFilSWB := xFilial("SWB", SE2->E2_FILIAL)
	cPref   := SE2->E2_PREFIXO
	cNum    := SE2->E2_NUM
	cParc   := SE2->E2_PARCELA
	cForn   := SE2->E2_FORNECE
	cLoja   := SE2->E2_LOJA

	cAliQ   := GetNextAlias()
	BeginSql Alias cAliQ
		SELECT SWB.R_E_C_N_O_ AS RECSWB
		  FROM %table:SWB% SWB
		 WHERE SWB.WB_FILIAL  = %exp:cFilSWB%
		   AND SWB.WB_PO_DI   = 'F'
		   AND SWB.WB_PREFIXO = %exp:cPref%
		   AND SWB.WB_NUMDUP  = %exp:cNum%
		   AND SWB.WB_PARCELA = %exp:cParc%
		   AND SWB.WB_FORN    = %exp:cForn%
		   AND SWB.WB_LOJA    = %exp:cLoja%
		   AND SWB.%notDel%
	EndSql
	If !(cAliQ)->(Eof())
		nRecSWB := (cAliQ)->RECSWB
	EndIf
	(cAliQ)->(DbCloseArea())

	If nRecSWB > 0
		cMsg := U_F0122216("NEGTRAVA", nRecSWB, "TITULO")
		If ValType(cMsg) <> "C"
			cMsg := ""
		EndIf
	EndIf

Return cMsg

//---------------------------------------------------------------------
/*/{Protheus.doc} z02FindDel
Localiza o registro na tabela Z02 e exclui o registro.
@author     Pedro Oliveira
@since      11/08/2026
@version    1.0 
/*/
//---------------------------------------------------------------------
Static Function z02FindDel(nRecSE2,cFilSE2,cPlaca)
	Local aArea := GetArea()
	Local cQuery := ""
	Local cAliasQry := ""
	cQuery := " SELECT R_E_C_N_O_ AS RECZ02 "
	cQuery += " FROM " + RetSqlName("Z02") + " "
	cQuery += " WHERE Z02_FILIAL = '" + xFilial("Z02") + "' "
	cQuery += " AND Z02_E2FORI = '" + cFilSE2 + "' "	
	cQuery += " AND Z02_RECSE2 = " + Str(nRecSE2)
	cQuery += " AND Z02_PLACAF = '" + cPlaca + "' "
	cAliasQry := MPSysOpenQuery(ChangeQuery(cQuery))
	While (cAliasQry)->(!Eof())
		Z02->(DbGoTo((cAliasQry)->RECZ02))
		RecLock("Z02", .F.)
			Z02->(DbDelete())
		Z02->(MsUnlock())
		(cAliasQry)->(DbSkip())		
	EndDo
	(cAliasQry)->(DbCloseArea())
	RestArea(aArea)
Return
