#INCLUDE "Totvs.ch"

Static cLogRot := ""

/*/{Protheus.doc} F0124501
    Classificação automática dos bens componentes em andamento (SN3->N3_TIPO = "03"), pendentes de
    classificação (N1_STATUS = "0"), cujo item da nota de entrada tem Item Contábil / Ordem Interna
    (D1_ITEMCTA). Faz o mesmo que a classificação manual de compras (ATFA240) faz na CAOA:
      - Grupo do bem = 1200 (Bens em Construção) - parâmetro CMV_ATF245, padrão "1200";
      - Repete Chapa = Sim;
      - Bem principal = bem cujo código é o D1_ITEMCTA da nota (Bem em Construção N1_SLBMCON e Item
        N1_CDCONTR não são gravados - Chamado 001072);
      - CIAP do bem principal (N1_CODCIAP): se o principal ainda não tem, é criado (SF9 tipo 02) como
        o padrão faz na classificação (ATFA012, CIAPBMCONT) e o CIAP do componente é baixado para ele
        (F9_CODBAIX);
      - Campos de amarração contábil da SN3 (centro de custo, item contábil e classe de valor)
        replicados, como no ID29 (F02ATF12) e no AF240CLA.
    O bem principal precisa existir na filial com Tipo do Bem = "1 - Bem em Construção" e pendente
    (mesmo filtro da consulta SN1BMC do campo Bem em Construção). Sem ele o componente fica pendente
    e entra de novo na próxima execução.
    Código do bem: numeração única por grupo (mesma regra e mesmo lock do AF240CLA).
    Chamada pelo job J0124501 (Schedule, um agendamento por filial), como o F02ATF12 pelo J02ATF12.
@type       user function
@author     FSW - SP
@since      19/11/2026
@version    12.1.2510
@history    08/12/2026, Joni, Chamado 001048 - Data de classificação (N1_DTCLASS) gravada com a data-base. O
            ATFA012 padrão só grava essa data quando o ATFA240 está na pilha de chamadas, o que não acontece
            no Schedule; o bem ficava classificado com a data em branco. Data já preenchida não é alterada.
@history    14/12/2026, Joni, Chamado 001072 - A classificação não grava mais Bem em Construção (N1_SLBMCON) nem
            Item do Bem em Construção (N1_CDCONTR); esses campos ficam para o Agrupamento de Bem em Construção padrão.
@param      lOpenEnv, logical  , .T. = chamado pelo Schedule (sem tela)
@param      cDocFil , character, opcional: restringe a uma nota (N1_NFISCAL), para teste
@param      cSerFil , character, opcional: série da nota (N1_NSERIE)
@return     character, log da execução
/*/
User Function F0124501(lOpenEnv, cDocFil, cSerFil)
	Local aArea      As Array
	Local aParam     As Array
	Local aCab       As Array
	Local aItens     As Array
	Local aErro      As Array
	Local aRecnoSN4  As Array
	Local nX         As Numeric
	Local nTamCbase  As Numeric
	Local nTamGrp    As Numeric
	Local nTenta     As Numeric
	Local nTxBep     As Numeric
	Local nOk        As Numeric
	Local nLidos     As Numeric
	Local lLocked    As Logical
	Local dIndDepr   As Date
	Local cFunAnt    As Character
	Local cGrupo     As Character
	Local cQuery     As Character
	Local cAlias     As Character
	Local cProcess   As Character
	Local cChave     As Character
	Local cBase      As Character
	Local cBaseAnt   As Character
	Local cItemAnt   As Character
	Local cN3cDep    As Character
	Local cN3dDep    As Character
	Local cLockNm    As Character
	Local cPrinc     As Character
	Local cItPrinc   As Character
	Local cCiapPri   As Character
	Local nRecPri    As Numeric
	Local bErrBlq    As CodeBlock

	Default lOpenEnv := .F.
	Default cDocFil  := ""
	Default cSerFil  := ""

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	Private cN3CCONTAB     As Character

	aArea     := {SN1->(FWGetArea()), SN3->(FWGetArea()), SNG->(FWGetArea()), SF4->(FWGetArea()), SN4->(FWGetArea()), SD1->(FWGetArea()), SF9->(FWGetArea())}
	aParam    := {}
	aErro     := {}
	dIndDepr  := RetDinDepr(dDataBase)
	cFunAnt   := FunName()
	cGrupo    := PadR(AllTrim(SuperGetMV("CMV_ATF245", .F., "1200")), GetSx3Cache("N1_GRUPO", "X3_TAMANHO"))
	cQuery    := ""
	cProcess  := "|"
	cN3cDep   := ""
	cN3dDep   := ""
	nTxBep    := 0
	nOk       := 0
	nLidos    := 0
	nTamCbase := GetSx3Cache("N1_CBASE", "X3_TAMANHO")
	nTamGrp   := GetSx3Cache("N1_GRUPO", "X3_TAMANHO")
	cLockNm   := ""
	lLocked   := .F.
	cAlias    := ""
	cLogRot   := ""
	bErrBlq   := ErrorBlock({|e| fErroEx(e)})

	//Mesmo tratamento do F02ATF12: perguntas da classificação (F12)
	SetFunName("ATFA240")
	SetMVValue("AFA240", "MV_PAR01", 2)
	SetMVValue("AFA240", "MV_PAR02", 1)
	SetMVValue("AFA240", "MV_PAR03", 2)

	//Componentes (tipo 03) pendentes de classificação, com item contábil na nota de entrada
	cQuery += "SELECT DISTINCT N.N1_FILIAL, N.N1_CBASE, N.N1_ITEM, N.N1_CODCIAP, N.N1_NFISCAL, N.N1_NSERIE, " + CRLF
	cQuery += "       D.D1_TES, D.D1_ITEMCTA, N.R_E_C_N_O_ RENON1, O.R_E_C_N_O_ RENON3 " + CRLF
	cQuery += "  FROM " + RetSqlName("SN1") + " N " + CRLF
	cQuery += " INNER JOIN " + RetSqlName("SN3") + " O ON O.N3_FILIAL = N.N1_FILIAL " + CRLF
	cQuery += "       AND O.N3_CBASE = N.N1_CBASE AND O.N3_ITEM = N.N1_ITEM " + CRLF
	cQuery += "       AND O.N3_TIPO = '03' AND O.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += " INNER JOIN " + RetSqlName("SD1") + " D ON D.D1_FILIAL = N.N1_FILIAL " + CRLF
	cQuery += "       AND D.D1_DOC = N.N1_NFISCAL AND D.D1_SERIE = N.N1_NSERIE " + CRLF
	cQuery += "       AND D.D1_FORNECE = N.N1_FORNEC AND D.D1_LOJA = N.N1_LOJA " + CRLF
	cQuery += "       AND D.D1_COD = N.N1_PRODUTO AND D.D1_ITEM = N.N1_NFITEM " + CRLF
	cQuery += "       AND D.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += " WHERE N.N1_FILIAL = '" + xFilial("SN1") + "' " + CRLF
	cQuery += "   AND N.N1_STATUS = '0' " + CRLF
	cQuery += "   AND N.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "   AND D.D1_ITEMCTA <> ' ' " + CRLF
	If !Empty(cDocFil)
		cQuery += "   AND N.N1_NFISCAL = '" + StrTran(cDocFil, "'", "") + "' " + CRLF
		cQuery += "   AND N.N1_NSERIE = '" + StrTran(cSerFil, "'", "") + "' " + CRLF
	EndIf
	cQuery += " ORDER BY N.N1_CBASE, N.N1_ITEM "
	cQuery := ChangeQuery(cQuery)

	Begin Sequence

		cAlias := MPSysOpenQuery(cQuery)

		//Parâmetros da classificação (mesmos do F02ATF12)
		aAdd(aParam, {"MV_PAR01", 2}) //Mostra Lançamento CTB    = Não
		aAdd(aParam, {"MV_PAR02", 1}) //Repete Chapa             = Sim
		aAdd(aParam, {"MV_PAR03", 2}) //Copiar Valores           = Não
		aAdd(aParam, {"MV_PAR04", 2}) //Exibe painel de detalhes = Não
		aAdd(aParam, {"MV_PAR05", 2}) //Contabilizar Online
		aAdd(aParam, {"MV_PAR06", 2}) //Aglutina lançamentos     = Não

		SN1->(DbSetOrder(1)) //N1_FILIAL+N1_CBASE+N1_ITEM
		SN3->(DbSetOrder(1)) //N3_FILIAL+N3_CBASE+N3_ITEM+N3_TIPO+N3_BAIXA+N3_SEQ
		SNG->(DbSetOrder(1)) //NG_FILIAL+NG_GRUPO
		SF4->(DbSetOrder(1)) //F4_FILIAL+F4_CODIGO
		SN4->(DbSetOrder(1)) //N4_FILIAL+N4_CBASE+N4_ITEM+...
		SF9->(DbSetOrder(1)) //F9_FILIAL+F9_CODIGO

		If !SNG->(MsSeek(xFilial("SNG") + cGrupo))
			fLog("Grupo " + AllTrim(cGrupo) + " (Bens em Construção) não cadastrado na SNG. Nada processado.")
			Break
		EndIf
		cN3CCONTAB := SNG->NG_CCONTAB
		cN3cDep    := SNG->NG_CDEPREC
		cN3dDep    := SNG->NG_CCDEPR
		nTxBep     := SNG->NG_TXDEPR1
		If Empty(cN3CCONTAB)
			fLog("Grupo " + AllTrim(cGrupo) + " sem conta contábil (NG_CCONTAB). Nada processado.")
			Break
		EndIf

		(cAlias)->(DbGoTop())
		While (cAlias)->(!EoF())

			cChave := (cAlias)->N1_CBASE + (cAlias)->N1_ITEM
			If "|" + cChave + "|" $ cProcess
				(cAlias)->(DbSkip())
				Loop
			EndIf
			cProcess += cChave + "|"
			nLidos++

			cBaseAnt := (cAlias)->N1_CBASE
			cItemAnt := (cAlias)->N1_ITEM

			SN1->(DbGoTo((cAlias)->RENON1))
			SN3->(DbGoTo((cAlias)->RENON3))
			If SN1->(EoF()) .Or. SN3->(EoF()) .Or. SN1->N1_STATUS != "0"
				fLog(fId(cBaseAnt, cItemAnt) + "Registro do bem não localizado ou já classificado.")
				(cAlias)->(DbSkip())
				Loop
			EndIf

			//TES da nota precisa atualizar o Ativo
			If SF4->(MsSeek(xFilial("SF4") + (cAlias)->D1_TES))
				If SF4->F4_BENSATF != "1" .And. SF4->F4_ATUATF != "S"
					fLog(fId(cBaseAnt, cItemAnt) + "TES " + (cAlias)->D1_TES + " não é de ativo. Não classificado.")
					(cAlias)->(DbSkip())
					Loop
				EndIf
			EndIf

			//Bem principal: código = Item Contábil / Ordem Interna da nota, Tipo do Bem = Bem em Construção
			cPrinc   := ""
			cItPrinc := ""
			nRecPri  := 0
			If !fPrincipal((cAlias)->D1_ITEMCTA, nTamCbase, @cPrinc, @cItPrinc, @nRecPri)
				fLog(fId(cBaseAnt, cItemAnt) + "Bem principal " + AllTrim((cAlias)->D1_ITEMCTA) + " não encontrado como Bem em Construção pendente na filial " + xFilial("SN1") + ". Fica pendente.")
				(cAlias)->(DbSkip())
				Loop
			EndIf

			SN1->(DbGoTo((cAlias)->RENON1))
			SN3->(DbGoTo((cAlias)->RENON3))

			aCab := {}
			AAdd(aCab, {"N1_CBASE"  , SN1->N1_CBASE  , Nil})
			AAdd(aCab, {"N1_ITEM"   , SN1->N1_ITEM   , Nil})
			AAdd(aCab, {"N1_AQUISIC", SN1->N1_AQUISIC, Nil})
			AAdd(aCab, {"N1_DESCRIC", SN1->N1_DESCRIC, Nil})
			AAdd(aCab, {"N1_QUANTD" , SN1->N1_QUANTD , Nil})
			AAdd(aCab, {"N1_CHAPA"  , SN1->N1_CBASE  , Nil}) //Repete Chapa
			AAdd(aCab, {"N1_PATRIM" , SN1->N1_PATRIM , Nil})
			AAdd(aCab, {"N1_GRUPO"  , cGrupo         , Nil})
			AAdd(aCab, {"N1_STATUS" , "1"            , Nil})
			If Empty(SN1->N1_DTCLASS) //Chamado 001048 - fora do ATFA240 o ATFA012 não grava a data de classificação
				AAdd(aCab, {"N1_DTCLASS", dDataBase  , Nil})
			EndIf
			aCab := FWVetByDic(aCab, "SN1", .F.)

			aItens := {}
			AAdd(aItens, {;
				{"N3_CBASE"   , SN3->N3_CBASE                   , Nil},;
				{"N3_ITEM"    , SN3->N3_ITEM                    , Nil},;
				{"N3_TIPO"    , SN3->N3_TIPO                    , Nil},;
				{"N3_BAIXA"   , SN3->N3_BAIXA                   , Nil},;
				{"N3_HISTOR"  , Upper(AllTrim(SN1->N1_DESCRIC)) , Nil},;
				{"N3_CCDESP"  , SN3->N3_CUSTBEM                 , Nil},;
				{"N3_CCCDEP"  , SN3->N3_CUSTBEM                 , Nil},;
				{"N3_CCCDES"  , SN3->N3_CUSTBEM                 , Nil},;
				{"N3_CCCORR"  , SN3->N3_CUSTBEM                 , Nil},;
				{"N3_SUBCTA"  , SN3->N3_SUBCCON                 , Nil},;
				{"N3_SUBCDEP" , SN3->N3_SUBCCON                 , Nil},;
				{"N3_SUBCCDE" , SN3->N3_SUBCCON                 , Nil},;
				{"N3_SUBCDES" , SN3->N3_SUBCCON                 , Nil},;
				{"N3_SUBCCOR" , SN3->N3_SUBCCON                 , Nil},;
				{"N3_CLVL"    , SN3->N3_CLVLCON                 , Nil},;
				{"N3_CLVLDEP" , SN3->N3_CLVLCON                 , Nil},;
				{"N3_CLVLCDE" , SN3->N3_CLVLCON                 , Nil},;
				{"N3_CLVLDES" , SN3->N3_CLVLCON                 , Nil},;
				{"N3_CLVLCOR" , SN3->N3_CLVLCON                 , Nil},;
				{"N3_CCONTAB" , cN3CCONTAB                      , Nil},;
				{"N3_CDEPREC" , cN3cDep                         , Nil},;
				{"N3_CCDEPR"  , cN3dDep                         , Nil},;
				{"N3_TXDEPR1" , nTxBep                          , Nil},;
				{"N3_DINDEPR" , dIndDepr                        , Nil}})
			aItens := FWVetByDic(aItens, "SN3", .T.)

			lMsErroAuto := .F.
			MSExecAuto({|a, b, c, d| ATFA012(a, b, c, d)}, aCab, aItens, 4, aParam)

			If lMsErroAuto
				aErro := GetAutoGRLog()
				fLog(fId(cBaseAnt, cItemAnt) + "Erro na classificação (ATFA012):")
				For nX := 1 To Len(aErro)
					fLog("    " + aErro[nX])
				Next nX
				(cAlias)->(DbSkip())
				Loop
			EndIf

			//Numeração única por Grupo do Bem - mesmo lock do AF240CLA (classificação manual do grupo)
			cBase   := ""
			lLocked := .F.
			cLockNm := "AF240CLA_" + AllTrim(cGrupo)
			For nTenta := 1 To 30
				If LockByName(cLockNm, .F., .F., .F.)
					lLocked := .T.
					Exit
				EndIf
				Sleep(1000)
			Next nTenta

			If !lLocked
				fLog(fId(cBaseAnt, cItemAnt) + "Classificado, mas sem lock de numeração do grupo " + AllTrim(cGrupo) + ": código do bem mantido.")
			Else
				cBase := fNxtBase(cGrupo, nTamGrp, nTamCbase)
			EndIf

			Begin Transaction

				SN1->(DbGoTo((cAlias)->RENON1))
				RecLock("SN1", .F.)
				If !Empty(cBase)
					SN1->N1_CBASE := cBase
					SN1->N1_ITEM  := "0001"
				EndIf
				SN1->N1_GRUPO   := cGrupo
				// Chamado 001072 - Bem em Construção (N1_SLBMCON) e Item do Bem em Construção (N1_CDCONTR) não são
				// mais gravados na classificação: ficam para o processo padrão de Agrupamento de Bem em Construção.
				// O bem principal continua sendo localizado pelo D1_ITEMCTA para o CIAP (fCiapPri) e para o log.
				SN1->N1_STATUS  := "1" //Classificado
				If Empty(SN1->N1_DTCLASS) //Chamado 001048
					SN1->N1_DTCLASS := dDataBase
				EndIf
				SN1->(MsUnLock())

				SN3->(DbGoTo((cAlias)->RENON3))
				RecLock("SN3", .F.)
				If !Empty(cBase)
					SN3->N3_CBASE := cBase
					SN3->N3_ITEM  := "0001"
				EndIf
				SN3->N3_CCDESP  := SN3->N3_CUSTBEM
				SN3->N3_CCCDEP  := SN3->N3_CUSTBEM
				SN3->N3_CCCDES  := SN3->N3_CUSTBEM
				SN3->N3_CCCORR  := SN3->N3_CUSTBEM
				SN3->N3_SUBCTA  := SN3->N3_SUBCCON
				SN3->N3_SUBCDEP := SN3->N3_SUBCCON
				SN3->N3_SUBCCDE := SN3->N3_SUBCCON
				SN3->N3_SUBCDES := SN3->N3_SUBCCON
				SN3->N3_SUBCCOR := SN3->N3_SUBCCON
				SN3->N3_CLVL    := SN3->N3_CLVLCON
				SN3->N3_CLVLDEP := SN3->N3_CLVLCON
				SN3->N3_CLVLCDE := SN3->N3_CLVLCON
				SN3->N3_CLVLDES := SN3->N3_CLVLCON
				SN3->N3_CLVLCOR := SN3->N3_CLVLCON
				SN3->N3_CDEPREC := cN3cDep
				SN3->N3_CCDEPR  := cN3dDep
				SN3->(MsUnLock())

				//Itens de controle do ativo (SN4) com o código novo
				If !Empty(cBase)
					aRecnoSN4 := {}
					SN4->(DbSeek(xFilial("SN4") + cBaseAnt + cItemAnt))
					While SN4->(!EoF()) .And. SN4->N4_FILIAL == xFilial("SN4") .And. SN4->N4_CBASE == cBaseAnt .And. SN4->N4_ITEM == cItemAnt
						AAdd(aRecnoSN4, SN4->(Recno()))
						SN4->(DbSkip())
					EndDo
					For nX := 1 To Len(aRecnoSN4)
						SN4->(DbGoTo(aRecnoSN4[nX]))
						RecLock("SN4", .F.)
						SN4->N4_CBASE := cBase
						SN4->N4_ITEM  := "0001"
						SN4->(MsUnLock())
					Next nX
				EndIf

				//CIAP no bem principal (mesma regra do ATFA012 na classificação com bem em construção)
				SN1->(DbGoTo((cAlias)->RENON1))
				cCiapPri := fCiapPri(nRecPri, SN1->N1_CODCIAP, SN1->N1_UTIPATR)

			End Transaction

			If lLocked
				UnLockByName(cLockNm, .F., .F., .F.)
				lLocked := .F.
			EndIf

			nOk++
			fLog(fId(cBaseAnt, cItemAnt) + "Classificado: código " + AllTrim(IIf(Empty(cBase), cBaseAnt, cBase)) + "/0001, grupo " + AllTrim(cGrupo) + ;
				", bem principal " + AllTrim(cPrinc) + "/" + cItPrinc + ", CIAP do componente " + AllTrim(SN1->N1_CODCIAP) + ;
				IIf(Empty(cCiapPri), " (principal sem CIAP: componente sem CIAP)", ", CIAP do principal " + AllTrim(cCiapPri)) + ".")

			(cAlias)->(DbSkip())
		EndDo

	End Sequence

	If lLocked
		UnLockByName(cLockNm, .F., .F., .F.)
		lLocked := .F.
	EndIf

	If !Empty(cAlias) .And. Select(cAlias) > 0
		(cAlias)->(DbCloseArea())
	EndIf

	ErrorBlock(bErrBlq)

	fLog("Componentes lidos: " + cValToChar(nLidos) + " | classificados: " + cValToChar(nOk) + ".")

	If lOpenEnv
		Conout("------------------------------------")
		Conout("F0124501 - Classificação automática - Bens em Andamento - filial " + cFilAnt)
		Conout(cLogRot)
		Conout("------------------------------------")
	EndIf

	SetFunName(cFunAnt)
	AEval(aArea, {|area| FWRestArea(area)})

Return cLogRot

/*/{Protheus.doc} fPrincipal
    Localiza o bem principal (bem em construção) pelo Item Contábil / Ordem Interna da nota.
    Mesmo filtro da consulta SN1BMC do campo N1_SLBMCON: N1_BMCONTR = "1" e N1_STATUS = "0".
@type       static function
@return     logical, .T. quando encontrou
/*/
Static Function fPrincipal(cItemCta, nTamCbase, cPrinc, cItPrinc, nRecPri)
	Local lRet    := .F.
	Local cCodigo := AllTrim(cItemCta)
	Local aAreaN1 := SN1->(FWGetArea())

	If !Empty(cCodigo) .And. Len(cCodigo) <= nTamCbase
		cCodigo := PadR(cCodigo, nTamCbase)
		SN1->(DbSetOrder(1))
		SN1->(MsSeek(xFilial("SN1") + cCodigo))
		While SN1->(!EoF()) .And. SN1->N1_FILIAL == xFilial("SN1") .And. SN1->N1_CBASE == cCodigo
			If SN1->N1_BMCONTR == "1" .And. SN1->N1_STATUS == "0"
				cPrinc   := SN1->N1_CBASE
				cItPrinc := SN1->N1_ITEM
				nRecPri  := SN1->(Recno())
				lRet     := .T.
				Exit
			EndIf
			SN1->(DbSkip())
		EndDo
	EndIf

	FWRestArea(aAreaN1)
Return lRet

/*/{Protheus.doc} fCiapPri
    Gera o CIAP do bem principal quando ele ainda não tem e baixa o CIAP do componente para ele,
    como o ATFA012 faz na classificação (ATFA240) com bem em construção: SF9 tipo 02 pela
    CIAPBMCONT e F9_CODBAIX do componente = CIAP do principal. Só atua se o componente tem CIAP.
@type       static function
@param      nRecPri , numeric  , Recno do bem principal na SN1
@param      cCiapCmp, character, CIAP do componente
@param      cUtiPatr, character, N1_UTIPATR do componente (função do CIAP)
@return     character, CIAP do bem principal
/*/
Static Function fCiapPri(nRecPri, cCiapCmp, cUtiPatr)
	Local aAreaN1  := SN1->(FWGetArea())
	Local aBmContr := {}
	Local cCiapPri := ""
	Local cFunCit  := ""

	If Empty(cCiapCmp)
		Return ""
	EndIf

	SN1->(DbGoTo(nRecPri))
	If Empty(SN1->N1_CODCIAP)
		If !Empty(AllTrim(cUtiPatr))
			SN0->(DbSetOrder(1))
			If SN0->(DbSeek(FWxFilial("SN0") + "12" + AllTrim(cUtiPatr)))
				cFunCit := AllTrim(SN0->N0_DESC01)
			EndIf
		EndIf

		cCiapPri := GetSx8Num("SF9", "F9_CODIGO")

		AAdd(aBmContr, AllTrim(cCiapPri))
		AAdd(aBmContr, AllTrim(SN1->N1_DESCRIC))
		AAdd(aBmContr, AllTrim(SN1->N1_FORNEC))
		AAdd(aBmContr, AllTrim(SN1->N1_LOJA))
		AAdd(aBmContr, AllTrim(SN1->N1_NFISCAL))
		AAdd(aBmContr, AllTrim(SN1->N1_NSERIE))
		AAdd(aBmContr, AllTrim(FunName()))
		AAdd(aBmContr, cFunCit)

		CIAPBMCONT(aBmContr)

		SN1->(DbGoTo(nRecPri))
		RecLock("SN1", .F.)
		SN1->N1_CODCIAP := cCiapPri //CIAP gerado no bem principal (bem em construção)
		SN1->(MsUnLock())

		ConfirmSX8()
	Else
		cCiapPri := SN1->N1_CODCIAP
	EndIf

	SF9->(DbSetOrder(1))
	If SF9->(DbSeek(xFilial("SF9") + cCiapCmp))
		RecLock("SF9", .F.)
		SF9->F9_CODBAIX := cCiapPri
		SF9->(MsUnLock())
	EndIf

	FWRestArea(aAreaN1)
Return cCiapPri

/*/{Protheus.doc} fNxtBase
    Próximo código do bem (N1_CBASE) do grupo: mesma regra do F02ATF12/AF240CLA (numeração única,
    sem filtro de filial; empresas do escopo pelo CMV_ATF001; deletados contam).
@type       static function
/*/
Static Function fNxtBase(cGrupo, nTamGrp, nTamCbase)
	Local aTab := fTabSN1()
	Local cQry := ""
	Local cAls := GetNextAlias()
	Local cRet := ""
	Local cGrp := AllTrim(cGrupo)
	Local nIni := nTamGrp + 1
	Local nSeq := 0
	Local nI   := 0

	If Len(aTab) == 0
		Return ""
	EndIf

	cQry += "SELECT MAX(MAXSEQ) MAXSEQ FROM ( " + CRLF
	For nI := 1 To Len(aTab)
		If nI > 1
			cQry += " UNION ALL " + CRLF
		EndIf
		cQry += "SELECT MAX(SUBSTR(N1_CBASE," + cValToChar(nIni) + ",6)) MAXSEQ " + CRLF
		cQry += "  FROM " + aTab[nI] + " " + CRLF
		cQry += " WHERE N1_CBASE LIKE '" + cGrp + "%' " + CRLF
		cQry += "   AND LENGTH(RTRIM(N1_CBASE)) = " + cValToChar(nIni + 5) + " " + CRLF
		cQry += "   AND SUBSTR(N1_CBASE," + cValToChar(nIni) + ",6) BETWEEN '000000' AND '999999' " + CRLF
	Next nI
	cQry += ") "

	cQry := ChangeQuery(cQry)
	MPSysOpenQuery(cQry, cAls)

	If !(cAls)->(EoF())
		nSeq := Val((cAls)->MAXSEQ)
	EndIf
	(cAls)->(DbCloseArea())

	nSeq++
	If nSeq <= 999999
		cRet := PadR(cGrp + StrZero(nSeq, 6), nTamCbase)
	EndIf

Return cRet

/*/{Protheus.doc} fTabSN1
    Tabelas físicas da SN1 no escopo da numeração única (CMV_ATF001), como no F02ATF12.
@type       static function
/*/
Static Function fTabSN1()
	Local aRet  := {}
	Local aEmp  := {}
	Local cEmps := AllTrim(SuperGetMV("CMV_ATF001", .F., "01"))
	Local cTab  := ""
	Local nI    := 0

	If !Empty(cEmps)
		aEmp := StrTokArr(cEmps, "/")
	Else
		aEmp := {cEmpAnt}
	EndIf

	For nI := 1 To Len(aEmp)
		cTab := "SN1" + AllTrim(aEmp[nI]) + "0"
		If TCCanOpen(cTab) .And. AScan(aRet, {|x| x == cTab}) == 0
			AAdd(aRet, cTab)
		EndIf
	Next nI

	cTab := RetSqlName("SN1")
	If AScan(aRet, {|x| x == cTab}) == 0
		AAdd(aRet, cTab)
	EndIf

Return aRet

Static Function fId(cBase, cItem)
Return "[" + AllTrim(cBase) + "-" + AllTrim(cItem) + "] "

Static Function fLog(cTxt)
	cLogRot += cTxt + CRLF
Return Nil

/*/{Protheus.doc} fErroEx
    Controle de erro por break sequence (mesmo do F02ATF12).
@type       static function
/*/
Static Function fErroEx(oErro)
	Local nI := 2

	If oErro:GenCode > 0
		cLogRot += "(" + AllTrim(Str(oErro:GenCode)) + ") : " + AllTrim(oErro:Description) + " | "
	EndIf
	Do While !Empty(ProcName(nI))
		cLogRot += Trim(ProcName(nI)) + "(" + AllTrim(Str(ProcLine(nI))) + ") | "
		nI++
	EndDo
	cLogRot += CRLF
	If InTransact()
		cLogRot += "Transação desarmada | " + CRLF
		DisarmTransaction()
	EndIf
	Break

Return Nil
