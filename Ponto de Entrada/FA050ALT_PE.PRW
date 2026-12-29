#Include "Totvs.ch"
#include "topconn.ch"
#INCLUDE "TBICONN.CH"
#Include "FWMVCDef.ch"

/*/{Protheus.doc} FA050ALT
    O ponto de entrada FA050ALT será executado na validação da Tudo Ok na alteração dos dados do contas a pagar.
@type function
@version  3.0
@author Ronaldo.Dantas
@since 13/03/2025
@return _lRet, retorno logico
@obs Chamado 733: Gatilho E2_NATUREZ reativado para alterações automáticas (isBlind).
     Para alterações manuais (FINA050/FINA750) prevalece a regra de Depto/Finalidade (GAP002).
@history 04/09/2026; Pedro Oliveira; Ao alterar titulo com E2_XPLACA preenchida (valor do banco), exclui Z02 pelo recno do SE2 (U_CAZ02Del).
@history 17/12/2026; Joni; Chamado 001079 (EIC08-ID01222): PR vinculada a carta de crédito não pode ser alterada (NEGTRAVA "TITULO" da F0122216).
/*/
User Function FA050ALT()
	//Declarando variaveis
	Local _aAreaAt  As array
	Local _aAreaZ12 As array
	Local _lRet     As logical
	Local lAPROV    As logical
	Local cFunBkp   As character
	Local cMsg      As character
	Local cMsgAlt   As character
	Local cXBLOCKP  As character
    Local cUserApro As character
	//Local cCorigem  As character
	Local cRotinas  As character
    Local lExecAuto As Logical
       

	//Atribuindo valor nas variaveis
	_aAreaAt  := GetArea()
	_aAreaZ12 := Z12->(GetArea())
	_lRet     := .T.
	cFunBkp   := FunName()
	cMsg      := ""
	cMsgAlt   := ""
	lAPROV    := U_CheckWF()
    cUserApro := ""
	cOrigem   := ""
	cRotinas  := Upper(SuperGetMv("COA_WFROTP",,""))
    lExecAuto := isBlind()

	//-------------------------------------------------------------------
	// Chamado 001079 (EIC08-ID01222, D-06/7): PR vinculada a carta de crédito não pode ser alterada.
	// SE2 ainda está com o registro original (ver z02FindDel abaixo).
	//-------------------------------------------------------------------
	cMsg := F50TrvLC()
	If !Empty(cMsg)
		Help(" ",,"FA050ALT",,cMsg,1,0,,,,,, {"Desvincule a parcela na carta de crédito (Negociações da LC) antes de alterar o título."})
		RestArea(_aAreaAt)
		RestArea(_aAreaZ12)
		Return(.F.)
	EndIf

	//-------------------------------------------------------------------
	// Chamado 733 - GAP022: Para alterações AUTOMÁTICAS (isBlind),
	// executa o comportamento dos gatilhos E2_NATUREZ (seq 001 e 502)
	// que foram removidos do SX7, preenchendo E2_CONTAD e E2_XTPSAP
	// a partir do cadastro de Naturezas (SED).
	// Para alterações MANUAIS (FINA050/FINA750), esses campos são
	// preenchidos via regra de Depto x Finalidade (P75/P76) — gatilhos
	// E2_XFINAL seq 501-506. Os gatilhos E2_NATUREZ NAO devem existir
	// no SX7 para nao interferir na entrada manual.
	//-------------------------------------------------------------------
	If lExecAuto .And. !Empty(M->E2_NATUREZ)
		M->E2_CONTAD := Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ, "ED_CONTA")
		M->E2_XTPSAP := Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ, "ED_XTIPO")
	EndIf
	//-------------------------------------------------------------------

	IF !lExecAuto .and. (FunName() $ "FINA050/FINA750") .AND. FunName() == ALLTRIM(SE2->E2_ORIGEM)//Eduardo Grando - chamado(000764) - 14.03.2025 - Validação de DEPARTAMENTO e FINALIDADE para alterações manuais (FINA050/FINA750) com origem FINA050, CASO ORIGEM SEJA DIFERENTE DE FINA050, A REGRA NÃO SE APLICA.
        _lRet := !EMPTY(M->E2_XDEPTO) .AND. !EMPTY(M->E2_XFINAL) .AND. ALLTRIM(M->E2_ORIGEM) == 'FINA050'
            
        If !_lRet
            Help(" ",,"FA040ALT",,"Os campos DEPARTAMENTO e/ou FINALIDADE não foram preenchidos",1,0,,,,,, {"Estes campos são obrigatórios."})
            RestArea(_aAreaAt)
			RestArea(_aAreaZ12)
            Return(_lRet)
        EndIf
    EndIF

    If !FwIsinCallStack("U_EVSCAMPO")
        cXBLOCKP  := SuperGetMv("COA_WFBLCK",,"")
    else
        cXBLOCKP  := M->E2_XBLOCKP
    Endif

	/*
	If lAPROV
		lAprov := (M->E2_XBLOCKP <> " ") // Chamado 000215 - Couto
	EndIf
	*/

	// AJUSTE PARA PERMITIR QUE SEJA GERADO TITULOS COM ZE8_GERAWF = 'N'
	If lAPROV //.and. sTemAlcada() )
		lAprov := ( Posicione("ZE8",1,xfilial("ZE8")+M->E2_XTPSAP,"ZE8_GERAWF") == 'S')
	EndIf

	
	if cFunBkp $ "FINA050 | FINA750 |"+cRotinas 

		// Chama a função estática e age conforme seu retorno booleano
		
		If lAPROV //.and. sTemAlcada()
			
			IF(Alltrim(M->E2_XSTAPRO) $ "PR")

				Z12->(DbGoTop())
				Z12->(DbSetOrder(4)) // Z12_FILIAL+Z12_PREFIX+Z12_TITULO+Z12_PARCEL+Z12_TIPO+Z12_CLIFOR+Z12_LOJA+Z12_APROVA+Z12_ORIGEM
				If Z12->(DbSeek(xFilial("Z12")+M->E2_PREFIXO+M->E2_NUM+M->E2_PARCELA+M->E2_TIPO+M->E2_FORNECE+M->E2_LOJA))
					Do  While Z12->( !Eof() .And. (Z12_PREFIX == M->E2_PREFIXO) .And. (Z12_TITULO == M->E2_NUM) .And. (Z12_PARCEL == M->E2_PARCELA) .And. (Z12_TIPO == M->E2_TIPO) .And. (Z12_CLIFOR == M->E2_FORNECE) .And. (Z12_LOJA ==M->E2_LOJA) .And. (Z12_ORIGEM =="SE2") )
						Z12->(RecLock("Z12",.F.))
						Z12->Z12_STATUS := "P"
						Z12->(MsUnLock())

						U_F050Mail((Z12->Z12_APROVA),2)

                        cUserApro := Z12->Z12_APROVA

						Z12->( DbSkip() )
					EndDo
				Endif

			M->E2_XSTAPRO := "P"
			M->E2_XANIVEL := FirstNVL(xFilial("Z12"),M->E2_PREFIXO,M->E2_NUM,M->E2_PARCELA,M->E2_TIPO,M->E2_FORNECE,M->E2_LOJA,"SE2",xFilial("SE2"))
			M->E2_XBLOCKP := cXBLOCKP
            M->E2_XUAPROV := cUserApro
            
			cSubst:= U_GetSubst(cUserApro)
			
			cMsgAlt := M->E2_XHISTAL + Chr(13) + Chr(10) + " ALTERAÇÃO TITULO MANUAL - Data: " + DTOC(dDATABASE) + " - Hora:" + TIME() + Chr(13) + Chr(10)
			cMsgAlt	+= " Valor :"+AllTrim(TransForm(M->E2_VALOR,PesqPict("SE2","E2_VALOR")))
			cMsgAlt	+= "  - Valor Origem Aprovado: "+AllTrim(TransForm(M->E2_XVLRORI,PesqPict("SE2","E2_XVLRORI"))) + Chr(13) + Chr(10)
			cMsgAlt += " Aprovador:"+cUserApro + "-" + UsrRetName(cUserApro)
			If !Empty(cSubst)
				cMsgAlt += " Substituto: "+cSubst + " - "+UsrRetName(cSubst) 
			EndIf			
			cMsgAlt += " Status: AGUARDANDO APROVAÇÃO "  + Chr(13) + Chr(10)
			cMsgAlt += " ------------------------------------------------------------ "  + Chr(13) + Chr(10)
			
			M->E2_XHISTAL := cMsgAlt
			Endif
		Endif

	Endif


	// SE2->E2_XPLACA ainda nao foi gravado: e a placa original do titulo.
	// Remove o controle Z02 vinculado ao recno do SE2 para o job POPUZ02 reprocessar.
	If _lRet .And. !Empty(SE2->E2_XPLACA)
		z02FindDel(SE2->(RecNo()), SE2->E2_FILORIG, SE2->E2_XPLACA)
	EndIf

	RestArea(_aAreaAt)
	RestArea(_aAreaZ12)

Return(_lRet)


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
	Local clAlias	:= GetNextAlias()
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
@return .T. se um campo não definido em COA_ALTSE2 foi alterado
*/
//-----------------------------------------------------------------------------
Static Function sTemAlcada()

Local lRet           := .F. // Inicia o retorno como falso
Local cPCampos       := GetMV("COA_ALTSE2",, "")
Local aCpFree        := StrTokArr(cPCampos, ",")
Local aStruSE2       := {}
Local nX             := 0
Local cCampo         := ""

AADD( aCpFree, "E2_XSTAPRO")
AADD( aCpFree, "E2_XANIVEL")
AADD( aCpFree, "E2_XBLOCKP")
AADD( aCpFree, "E2_XUAPROV")

If !Empty(aCpFree)

    aStruSE2 := SE2->(DbStruct())

    For nX := 1 To Len(aStruSE2)
        cCampo := aStruSE2[nX][1]

        // Se o valor do campo no banco for diferente do valor na memória...
        If SE2->&(cCampo) != M->&(cCampo) .AND. (ALLTRIM(cCampo) <> "E2_XSTAPRO")
            // ...verifica IMEDIATAMENTE se este campo está na lista de isentos
            If aScan(aCpFree, {|cAudit| Upper(AllTrim(cAudit)) == Upper(AllTrim(cCampo))}) == 0 // Verifica se o Campo precisa de alçada
                lRet := .T. 
				Help(" ",,"FA050ALT",,"O campo "+cCampo+" foi alterado",1,0,,,,,, {"Este Registro será enviado para Aprovação."})
                Exit        
            EndIf
        EndIf
    Next nX

EndIf

Return lRet


//---------------------------------------------------------------------
/*/{Protheus.doc} F50TrvLC
Chamado 001079 (D-06/7): o título PR posicionado (SE2) está vinculado a uma carta
de crédito? Acha a parcela da SWB (tipo F) pelo título e pergunta à biblioteca da
carta (NEGTRAVA, momento TITULO). Não barra a própria negociação (flag __lNegLC
ou pilha F22BxTit/F22Negoc).
@author     Joni
@since      17/12/2026
@return     character, motivo da recusa (vazio = pode alterar)
/*/
//---------------------------------------------------------------------
Static Function F50TrvLC()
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
