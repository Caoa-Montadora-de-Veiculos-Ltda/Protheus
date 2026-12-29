#Include "TOTVS.CH"

/*/{Protheus.doc} F0121390
Chamado 001056 (MIT031 GAP 213, Devolucao Parcelada - cenario 181)
Cancelamento bancario automatico dos titulos da venda quando o DealerNet integra a
devolucao (documento P45_TPDOC = "DV"), com as mesmas regras ja usadas no cancelamento
do DealerNet (xCadZ07.prw, U_xPrcZ07) e no Controle de Titulos no Banco (CAOA68):

Titulos da venda = mesmo cliente/loja e mesma atribuicao (E1_XNUMATR igual a base
"PR:22863" ou "PR:22863-n"), tipo de documento CAOA diferente de DV, com saldo e sem
instrucao de cancelamento em andamento (E1_INSTR1 02 ou 12).

 - Em bordero com remessa CNAB (Z20_STATUS 3 em diante):
     MEMO do DealerNet (E1_XCODRAZ = "F"): E1_INSTR1 = "02" + Z20 "7", como o
       U_xPrcZ07. O job da CAOA68 gera a instrucao 02 na remessa, retira do bordero
       e exclui o titulo (fProcCancDealer > C68DelDev).
     Titulo da NF: E1_INSTR1 = "12" + Z20 "7", o mesmo cancelamento do Controle de
       Titulos no Banco: o job gera a instrucao 02 na remessa, retira do bordero e
       MANTEM o titulo na SE1 (E1_INSTR1 12 impede novo bordero). Fora do bordero, a
       compensacao do GAP 212 (ID64MIT) passa a encontrar o titulo.
 - Em bordero sem remessa (Z20 vazio, 1 ou 2): retira do bordero (U_C68CANCT), sem
   remessa de cancelamento. MEMO: excluida em seguida. NF: recebe E1_INSTR1 "12".
 - Fora do bordero: MEMO excluida (FINA040, opcao 5); titulo da NF recebe E1_INSTR1
   "12" (nao volta para bordero) e fica em aberto para a compensacao.
 - MEMO com baixa: nao mexe e avisa.
Falha ao retirar do bordero: o titulo continua no bordero e, por isso, fora da
compensacao do GAP 212. Reprocessar a devolucao nao gera nova marca (E1_INSTR1 02/12).
Tudo fica registrado no Z20_LOG (Reg. Acoes do Controle de Titulos no Banco).

@type	User Function
@author	Joni
@since	09/12/2026
@param	cNumAtr,  Character, atribuicao da linha da devolucao (P45_NUMATR)
@param	cCliente, Character, cliente da devolucao
@param	cLoja,    Character, loja da devolucao
@param	cDocDev,  Character, documento da devolucao (P45_NUMDOC), so para o log
@return	Character, linhas de aviso (vazio quando nao havia titulo a tratar)
/*/
User Function F0121390(cNumAtr, cCliente, cLoja, cDocDev)

	Local aArea		:= GetArea()
	Local aAreaSE1	:= SE1->(GetArea())
	Local cBase		:= fAtrBase(cNumAtr)
	Local cAlias	:= ""
	Local cRet		:= ""
	Local aRecs		:= {}
	Local nI		:= 0
	Local cErro		:= ""
	Local bErro		:= Nil

	Default cDocDev := ""

	If Empty(cBase) .Or. Empty(cCliente)
		RestArea(aAreaSE1)
		RestArea(aArea)
		Return ""
	EndIf

	//Falha aqui nao pode derrubar a integracao da devolucao (a DV ja foi incluida): vira aviso
	bErro := ErrorBlock({|e| cErro := e:Description, Break(e)})
	BEGIN SEQUENCE
		cAlias := MPSysOpenQuery(fQryVenda(cBase, cCliente, cLoja))
		While (cAlias)->(!EoF())
			AAdd(aRecs, (cAlias)->RECSE1)
			(cAlias)->(DbSkip())
		EndDo
		(cAlias)->(DbCloseArea())

		For nI := 1 To Len(aRecs)
			cRet += fTrataTit(aRecs[nI], cBase, AllTrim(cDocDev))
		Next nI
	END SEQUENCE
	ErrorBlock(bErro)

	If !Empty(cErro)
		cRet += "FALHA no cancelamento bancario automatico: " + cErro + ". Conferir no Controle de Titulos no Banco." + CRLF
	EndIf

	If !Empty(cRet)
		cRet := "Devolucao " + AllTrim(cDocDev) + " (" + cBase + ") - titulos da venda:" + CRLF + cRet
		FWLogMsg("INFO", , "F0121390", "F0121390", "", "001056", cRet, 0, 0, {})
	EndIf

	RestArea(aAreaSE1)
	RestArea(aArea)

Return cRet

/*/{Protheus.doc} fAtrBase
Base da atribuicao: "PR:22863-2" -> "PR:22863" (o sufixo -n e a parcela).
@type Static Function
/*/
Static Function fAtrBase(cNumAtr)

	Local cAtr	:= AllTrim(cNumAtr)
	Local nPos	:= RAt("-", cAtr)

	If nPos > At(":", cAtr) .And. nPos > 1 .And. IsDigit(SubStr(cAtr, nPos + 1, 1))
		cAtr := SubStr(cAtr, 1, nPos - 1)
	EndIf

Return cAtr

/*/{Protheus.doc} fQryVenda
Titulos da venda devolvida (mesma atribuicao, cliente e loja; tipo CAOA diferente de DV).
@type Static Function
/*/
Static Function fQryVenda(cBase, cCliente, cLoja)

	Local oQuery	:= Nil
	Local cQuery	:= ""
	Local nPar		:= 1

	cQuery := " SELECT SE1.R_E_C_N_O_ RECSE1 "
	cQuery += "   FROM " + RetSqlName("SE1") + " SE1 "
	cQuery += "  WHERE SE1.D_E_L_E_T_ = ' ' "
	cQuery += "    AND SE1.E1_FILIAL  = ? "
	cQuery += "    AND SE1.E1_CLIENTE = ? "
	cQuery += "    AND SE1.E1_LOJA    = ? "
	cQuery += "    AND ( SE1.E1_XNUMATR = ? OR SE1.E1_XNUMATR LIKE ? ) "
	cQuery += "    AND SE1.E1_XTPSAP <> 'DV' "
	cQuery += "    AND RTRIM(SE1.E1_TIPO) NOT IN ('NCC','RA','PA') "
	cQuery += "    AND RTRIM(SE1.E1_TIPO) NOT LIKE '%-' "
	cQuery += "    AND SE1.E1_SALDO > 0 "
	cQuery += "    AND (SE1.E1_INSTR1 IS NULL OR SE1.E1_INSTR1 NOT IN ('02','12')) "
	cQuery += "  ORDER BY SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA "

	oQuery := FwExecStatement():New(ChangeQuery(cQuery))
	oQuery:SetString(nPar++, xFilial("SE1"))
	oQuery:SetString(nPar++, cCliente)
	oQuery:SetString(nPar++, cLoja)
	oQuery:SetString(nPar++, cBase)
	oQuery:SetString(nPar++, cBase + "-%")

Return oQuery:GetFixQuery()

/*/{Protheus.doc} fTrataTit
Trata um titulo da venda devolvida. Retorna a linha do aviso.
@type Static Function
/*/
Static Function fTrataTit(nRecSE1, cBase, cDocDev)

	Local cTit		:= ""
	Local cStat		:= ""
	Local cErro		:= ""
	Local cRet		:= ""
	Local cBord		:= ""
	Local lMemo		:= .F.
	Local lBord		:= .F.
	Local lRemessa	:= .F.

	SE1->(DbGoTo(nRecSE1))
	If SE1->(EoF()) .Or. SE1->(Deleted())
		Return ""
	EndIf

	cTit	 := AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA) + " " + AllTrim(SE1->E1_TIPO)
	lMemo	 := AllTrim(SE1->E1_XCODRAZ) == "F"
	cBord	 := AllTrim(SE1->E1_NUMBOR)
	lBord	 := !Empty(cBord)
	cStat	 := fStatZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO)
	lRemessa := lBord .And. !Empty(cStat) .And. cStat >= "3"

	If lMemo .And. (!Empty(SE1->E1_BAIXA) .Or. SE1->E1_SALDO <> SE1->E1_VALOR)
		Return cTit + " (MEMO): possui baixa e nao foi cancelada. Estornar a baixa e cancelar pelo Contas a Receber." + CRLF
	EndIf

	If lRemessa
		If cStat == "7"
			Return ""	//ja aguardando a remessa de cancelamento
		EndIf
		RecLock("SE1", .F.)
			SE1->E1_INSTR1 := IIf(lMemo, "02", "12")
		SE1->(MsUnlock())
		U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, IIf(lMemo, "02", "12"), "7")
		If lMemo
			fLogZ20(nRecSE1, "Devolucao DealerNet " + cDocDev + " (" + cBase + "): MEMO no bordero " + cBord + " com remessa. " + ;
				"Cancelamento (instrucao 02) aguardando o job da remessa, que retira do bordero e exclui o titulo.")
			cRet := cTit + " (MEMO): bordero " + cBord + " com remessa - cancelamento (instrucao 02) aguardando o job; depois sai do bordero e e excluida." + CRLF
		Else
			fLogZ20(nRecSE1, "Devolucao DealerNet " + cDocDev + " (" + cBase + "): titulo da NF no bordero " + cBord + " com remessa. " + ;
				"Cancelamento (instrucao 02) aguardando o job da remessa, que retira do bordero e mantem o titulo para a compensacao (GAP 212).")
			cRet := cTit + ": bordero " + cBord + " com remessa - cancelamento (instrucao 02) aguardando o job; depois sai do bordero e fica para a compensacao." + CRLF
		EndIf
		Return cRet
	EndIf

	If lBord
		//Bordero sem remessa CNAB: so retira do bordero, como o U_F0121302 (Z20 2)
		If !U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, .F.)
			fLogZ20(nRecSE1, "Devolucao DealerNet " + cDocDev + " (" + cBase + "): FALHA ao retirar do bordero " + cBord + " (sem remessa).")
			Return cTit + ": FALHA ao retirar do bordero " + cBord + " - continua no bordero e fora da compensacao." + CRLF
		EndIf
		SE1->(DbGoTo(nRecSE1))
		fLogZ20(nRecSE1, "Devolucao DealerNet " + cDocDev + " (" + cBase + "): retirado do bordero " + cBord + " sem remessa de cancelamento (bordero ainda sem CNAB).")
		cRet := cTit + ": retirado do bordero " + cBord + " (ainda sem remessa)."
		If !lMemo
			fMarca12(nRecSE1)
			Return cRet + " Fica para a compensacao." + CRLF
		EndIf
		cRet += " "
	ElseIf !lMemo
		//Titulo da NF fora do bordero: so a marca 12, para o job nao o colocar em novo bordero antes da compensacao
		fMarca12(nRecSE1)
		Return cTit + ": fora do bordero, sem remessa a cancelar. Fica para a compensacao (nao entra em novo bordero)." + CRLF
	EndIf

	If lMemo
		If fExcMemo(nRecSE1, @cErro)
			cRet += cTit + " (MEMO): excluida do Contas a Receber." + CRLF
		Else
			cRet += cTit + " (MEMO): nao foi excluida - " + cErro + CRLF
		EndIf
	EndIf

Return cRet

/*/{Protheus.doc} fMarca12
Titulo da NF da venda devolvida, fora do bordero: E1_INSTR1 = "12", a mesma marca do
cancelamento pelo Controle de Titulos no Banco, que impede o job de bordero de
seleciona-lo de novo. O titulo continua em aberto para a compensacao do GAP 212.
@type Static Function
/*/
Static Function fMarca12(nRecSE1)

	SE1->(DbGoTo(nRecSE1))
	If SE1->(!EoF()) .And. Empty(SE1->E1_NUMBOR) .And. AllTrim(SE1->E1_INSTR1) <> "12"
		RecLock("SE1", .F.)
			SE1->E1_INSTR1 := "12"
		SE1->(MsUnlock())
	EndIf

Return Nil

/*/{Protheus.doc} fStatZ20
Status do controle bancario (Z20) do titulo. Vazio quando nao tem Z20.
@type Static Function
/*/
Static Function fStatZ20(cFilTit, cPref, cNum, cParc, cTipo)

	Local cAliasZ20	:= GetNextAlias()
	Local cStatus	:= ""

	BeginSql Alias cAliasZ20
		SELECT Z20.Z20_STATUS AS STATUS
		  FROM %Table:Z20% Z20
		 WHERE Z20.Z20_FILIAL = %Exp:cFilTit%
		   AND Z20.Z20_PREFIX = %Exp:cPref%
		   AND Z20.Z20_TITULO = %Exp:cNum%
		   AND Z20.Z20_PARCEL = %Exp:cParc%
		   AND Z20.Z20_TIPO   = %Exp:cTipo%
		   AND Z20.%NotDel%
	EndSql

	If (cAliasZ20)->(!EoF())
		cStatus := AllTrim((cAliasZ20)->STATUS)
	EndIf
	(cAliasZ20)->(DbCloseArea())

Return cStatus

/*/{Protheus.doc} fLogZ20
Acrescenta uma linha no Z20_LOG do titulo (Reg. Acoes do Controle de Titulos no Banco).
@type Static Function
/*/
Static Function fLogZ20(nRecSE1, cTexto)

	Local aArea		:= GetArea()
	Local cAliasZ20	:= GetNextAlias()
	Local cFilTit	:= ""
	Local cPref		:= ""
	Local cNum		:= ""
	Local cParc		:= ""
	Local cTipo		:= ""

	SE1->(DbGoTo(nRecSE1))
	cFilTit := SE1->E1_FILIAL
	cPref   := SE1->E1_PREFIXO
	cNum    := SE1->E1_NUM
	cParc   := SE1->E1_PARCELA
	cTipo   := SE1->E1_TIPO

	If Select("Z20") == 0
		ChkFile("Z20")
	EndIf

	BeginSql Alias cAliasZ20
		SELECT Z20.R_E_C_N_O_ AS RECZ20
		  FROM %Table:Z20% Z20
		 WHERE Z20.Z20_FILIAL = %Exp:cFilTit%
		   AND Z20.Z20_PREFIX = %Exp:cPref%
		   AND Z20.Z20_TITULO = %Exp:cNum%
		   AND Z20.Z20_PARCEL = %Exp:cParc%
		   AND Z20.Z20_TIPO   = %Exp:cTipo%
		   AND Z20.%NotDel%
	EndSql

	While (cAliasZ20)->(!EoF())
		Z20->(DbGoTo((cAliasZ20)->RECZ20))
		If Z20->(!EoF())
			RecLock("Z20", .F.)
				Z20->Z20_LOG := AllTrim(Z20->Z20_LOG) + CRLF + cTexto + " Em " + DtoC(Date()) + " " + Time() + "."
			Z20->(MsUnlock())
		EndIf
		(cAliasZ20)->(DbSkip())
	EndDo
	(cAliasZ20)->(DbCloseArea())

	RestArea(aArea)

Return Nil

/*/{Protheus.doc} fExcMemo
Exclui a MEMO pela FINA040 (opcao 5), como o U_xPrcZ07 no cancelamento do DealerNet:
perguntas FIN040 sem contabilizar e E1_LA limpo antes do ExecAuto. As perguntas em uso
(MV_PAR) sao preservadas.
@type Static Function
/*/
Static Function fExcMemo(nRecSE1, cErro)

	Local lRet		:= .T.
	Local aTit		:= {}
	Local aLog		:= {}
	Local aParAnt	:= {}
	Local aVarTmp	:= {}
	Local cLAAnt	:= ""
	Local nI		:= 0

	Private lMsErroAuto		:= .F.
	Private lMsHelpAuto		:= .T.
	Private lAutoErrNoFile	:= .T.

	For nI := 1 To 60
		If Type("MV_PAR" + StrZero(nI, 2)) == "U"
			Exit
		EndIf
		AAdd(aParAnt, &("MV_PAR" + StrZero(nI, 2)))
	Next nI

	Pergunte("FIN040", .F.)
	aVarTmp := {MV_PAR01, MV_PAR02, MV_PAR03}
	SetMVValue("FIN040", "MV_PAR01", 2)	//Mostra Lanc Contab  ? 1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR02", 2)	//Contab.Tit.Provisor ? 1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR03", 2)	//Contabiliza on Line ? 1=Sim;2=Nao

	SE1->(DbGoTo(nRecSE1))
	cLAAnt := SE1->E1_LA
	RecLock("SE1", .F.)
		SE1->E1_LA := " "
	SE1->(MsUnlock())

	AAdd(aTit, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil})
	AAdd(aTit, {"E1_NUM"    , SE1->E1_NUM    , Nil})
	AAdd(aTit, {"E1_PARCELA", SE1->E1_PARCELA, Nil})
	AAdd(aTit, {"E1_TIPO"   , SE1->E1_TIPO   , Nil})
	AAdd(aTit, {"E1_CLIENTE", SE1->E1_CLIENTE, Nil})
	AAdd(aTit, {"E1_LOJA"   , SE1->E1_LOJA   , Nil})

	MsExecAuto({|x, y| FINA040(x, y)}, aTit, 5)

	If lMsErroAuto
		lRet := .F.
		aLog := GetAutoGRLog()
		For nI := 1 To Len(aLog)
			cErro += AllTrim(aLog[nI]) + " "
		Next nI
		If Empty(cErro)
			cErro := "falha na exclusao (FINA040)"
		EndIf
		SE1->(DbGoTo(nRecSE1))
		If SE1->(!EoF()) .And. SE1->(!Deleted())
			RecLock("SE1", .F.)
				SE1->E1_LA := cLAAnt
			SE1->(MsUnlock())
		EndIf
	EndIf

	For nI := 1 To Len(aVarTmp)
		SetMVValue("FIN040", "MV_PAR" + StrZero(nI, 2), aVarTmp[nI])
	Next nI
	For nI := 1 To Len(aParAnt)
		&("MV_PAR" + StrZero(nI, 2)) := aParAnt[nI]
	Next nI

Return lRet
