#Include "Totvs.ch"

// colunas da consulta (U_F0192736)
#DEFINE C_SEL    1
#DEFINE C_DATA   2
#DEFINE C_HORA   3
#DEFINE C_ID     4
#DEFINE C_PERNA  5
#DEFINE C_MODAL  6
#DEFINE C_ORI    7
#DEFINE C_PORI   8
#DEFINE C_DES    9
#DEFINE C_PDES   10
#DEFINE C_MOT    11
#DEFINE C_VALOR  12
#DEFINE C_HIST   13
#DEFINE C_SITD   14
#DEFINE C_SITB   15
#DEFINE C_IMP    16
#DEFINE C_TPMOV  17
#DEFINE C_REC    18

/*/{Protheus.doc} F0192735
Transferência de Saldos entre Carteiras (TSC) - Rastreabilidade / Cancelar baixa e Exportar Excel.
Chamado 001054 (MIT031, cenário 246). Consulta uma linha por movimento (perna), com origem, destino, motivo, valor,
histórico, situação do destino, situação da baixa e o impedimento de cancelamento. Cancela as pernas marcadas
(motor F0192732, tudo ou nada) e exporta a consulta para Excel.
Sem tela: U_F0192735("XLS", cFiltroJson, cArquivo) gera o Excel no servidor e devolve o caminho (vazio se não gerou).
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@version 12.1.2510
@param cModo, Character, vazio = tela; "XLS" = só gera o Excel
@param cFiltro, Character, filtro em JSON (ver U_F0192736)
@param cArq, Character, arquivo de saída no servidor (modo "XLS")
@return Character, no modo "XLS" o arquivo gerado
/*/
User Function F0192735(cModo, cFiltro, cArq)
	Local oDlg    := Nil
	Local oBrw    := Nil
	Local aLin    := {}
	Local aSize   := MsAdvSize()
	Local cTexto  := Space(40)
	Local cModal  := "3"
	Local dDe     := FirstDate(dDataBase)
	Local dAte    := dDataBase
	Local cSit    := "4"
	Local oOk     := LoadBitmap(GetResources(), "LBOK")
	Local oNo     := LoadBitmap(GetResources(), "LBNO")
	// Situação e impedimento antes do histórico: são as colunas que dizem se a perna pode ser cancelada
	Local aCab    := {"Sel.", "Data", "Hora", "ID TSC", "Perna", "Modalidade", "Título origem", "Cliente/Fornecedor origem", "Título destino", ;
	                  "Cliente/Fornecedor destino", "Motivo", "Valor", "Situação destino", "Situação baixa", "Impedimento", "Histórico"}

	Private nTSCClk := 0    // hora do último clique no cabeçalho Sel. (duplo clique)
	Private oTSCQtd := Nil
	Private cTSCQtd := "0 pernas selecionadas"
	Private oTSCDet := Nil   // linha abaixo da grade com histórico, situação e impedimento da perna posicionada
	Private cTSCDet := " "

	If ValType(cModo) == "C" .And. cModo == "XLS"
		Return fExcel(U_F0192736(cFiltro), cArq, .F.)
	EndIf

	aLin := fConsulta(cTexto, cModal, dDe, dAte, cSit)

	DEFINE MSDIALOG oDlg TITLE "Transferência de Saldos entre Carteiras - Rastreabilidade / Cancelar baixa" FROM aSize[7], 0 TO aSize[6], aSize[5] OF oMainWnd PIXEL
		@ 8, 5   SAY "Pesquisar (ID, número, nome):" SIZE 80, 10 OF oDlg PIXEL
		@ 7, 85  MSGET cTexto SIZE 110, 10 OF oDlg PIXEL
		@ 8, 200 SAY "Modalidade:" SIZE 35, 10 OF oDlg PIXEL
		@ 7, 235 MSCOMBOBOX cModal ITEMS {"1=Gerar CP", "2=Gerar CR", "3=Todas"} SIZE 55, 12 OF oDlg PIXEL
		@ 8, 295 SAY "De:" SIZE 12, 10 OF oDlg PIXEL
		@ 7, 307 MSGET dDe SIZE 50, 10 OF oDlg PIXEL
		@ 8, 362 SAY "Até:" SIZE 14, 10 OF oDlg PIXEL
		@ 7, 376 MSGET dAte SIZE 50, 10 OF oDlg PIXEL
		@ 8, 431 SAY "Situação:" SIZE 30, 10 OF oDlg PIXEL
		@ 7, 461 MSCOMBOBOX cSit ITEMS {"1=Efetivadas", "2=Estornadas", "3=Com impedimento", "4=Todas"} SIZE 70, 12 OF oDlg PIXEL
		@ 6, 536 BUTTON "Pesquisar" SIZE 45, 13 OF oDlg PIXEL ACTION (aLin := fConsulta(cTexto, cModal, dDe, dAte, cSit), fBrwSet(oBrw, aLin, oOk, oNo))

		// larguras para caber em 1366 px até o Impedimento; o texto inteiro da perna posicionada aparece abaixo da grade
		oBrw := TWBrowse():New(25, 5, (aSize[5] / 2) - 10, (aSize[6] / 2) - 80, , aCab, ;
		                       {12, 32, 28, 34, 16, 32, 58, 60, 58, 60, 20, 40, 58, 46, 66, 200}, oDlg, , , , , , , , , , , , .F., , .T., , .F., , .T., .T.)
		fBrwSet(oBrw, aLin, oOk, oNo)
		oBrw:bLDblClick   := {|| fMarca(oBrw, aLin)}
		oBrw:bHeaderClick := {|oObj, nCol| fHdrSel(oBrw, aLin, nCol)}
		oBrw:bChange      := {|| fDetLin(oBrw, aLin)}
		@ (aSize[6] / 2) - 52, 5 SAY oTSCDet VAR cTSCDet SIZE (aSize[5] / 2) - 10, 10 OF oDlg PIXEL

		@ (aSize[6] / 2) - 38, 5 SAY "Duplo clique em Sel. marca/desmarca a perna; no cabeçalho Sel., marca/desmarca somente as pernas elegíveis. A exportação independe da marcação." SIZE 500, 10 OF oDlg PIXEL
		@ (aSize[6] / 2) - 28, 5   BUTTON "Marcar todos"    SIZE 55, 14 OF oDlg PIXEL ACTION fMarcaTd(oBrw, aLin, .T.)
		@ (aSize[6] / 2) - 28, 65  BUTTON "Desmarcar todos" SIZE 55, 14 OF oDlg PIXEL ACTION fMarcaTd(oBrw, aLin, .F.)
		@ (aSize[6] / 2) - 25, 130 SAY oTSCQtd VAR cTSCQtd SIZE 120, 10 OF oDlg PIXEL
		@ (aSize[6] / 2) - 28, (aSize[5] / 2) - 245 BUTTON "Cancelar baixa"   SIZE 60, 14 OF oDlg PIXEL ACTION (fCancela(aLin), aLin := fConsulta(cTexto, cModal, dDe, dAte, cSit), fBrwSet(oBrw, aLin, oOk, oNo))
		@ (aSize[6] / 2) - 28, (aSize[5] / 2) - 180 BUTTON "Exportar Excel"   SIZE 60, 14 OF oDlg PIXEL ACTION fExcel(aLin, "", .T.)
		@ (aSize[6] / 2) - 28, (aSize[5] / 2) - 65  BUTTON "Fechar"           SIZE 55, 14 OF oDlg PIXEL ACTION oDlg:End()
	ACTIVATE MSDIALOG oDlg CENTERED
Return ""

// Consulta; sem resultado devolve uma linha de aviso (não selecionável)
Static Function fConsulta(cTexto, cModal, dDe, dAte, cSit)
	Local oF   := JsonObject():New()
	Local aRet := {}
	oF["texto"]    := AllTrim(cTexto)
	oF["modal"]    := Iif(Left(cModal, 1) == "1", "P", Iif(Left(cModal, 1) == "2", "R", ""))
	oF["dtde"]     := DToS(dDe)
	oF["dtate"]    := DToS(dAte)
	oF["situacao"] := Iif(Left(cSit, 1) == "1", "A", Iif(Left(cSit, 1) == "2", "E", Iif(Left(cSit, 1) == "3", "I", "")))
	aRet := U_F0192736(oF:ToJson())
	If Len(aRet) == 0
		aAdd(aRet, {.F., CToD(""), "", "", "", "", "", "", "", "", "", 0, "Nenhum movimento para os filtros informados.", "", "", "", "", 0})
	EndIf
Return aRet

Static Function fBrwSet(oBrw, aLin, oOk, oNo)
	oBrw:SetArray(aLin)
	oBrw:bLine := {|| {Iif(aLin[oBrw:nAt][C_SEL], oOk, oNo), aLin[oBrw:nAt][C_DATA], aLin[oBrw:nAt][C_HORA], aLin[oBrw:nAt][C_ID], ;
	                   aLin[oBrw:nAt][C_PERNA], aLin[oBrw:nAt][C_MODAL], aLin[oBrw:nAt][C_ORI], aLin[oBrw:nAt][C_PORI], ;
	                   aLin[oBrw:nAt][C_DES], aLin[oBrw:nAt][C_PDES], aLin[oBrw:nAt][C_MOT], ;
	                   Transform(aLin[oBrw:nAt][C_VALOR], "@E 9,999,999,999.99"), aLin[oBrw:nAt][C_SITD], ;
	                   aLin[oBrw:nAt][C_SITB], aLin[oBrw:nAt][C_IMP], aLin[oBrw:nAt][C_HIST]}}
	oBrw:Refresh()
	fQtdSel(aLin)
	fDetLin(oBrw, aLin)
Return Nil

// Texto inteiro da perna posicionada: situação, impedimento e histórico (as colunas largas podem ficar estreitas na grade)
Static Function fDetLin(oBrw, aLin)
	Local nL := oBrw:nAt
	cTSCDet := " "
	If nL >= 1 .And. nL <= Len(aLin) .And. !Empty(aLin[nL][C_ID])
		cTSCDet := "Perna " + aLin[nL][C_PERNA] + ": " + AllTrim(aLin[nL][C_SITD]) + Iif(Empty(aLin[nL][C_SITD]), "", " / ") + ;
		           AllTrim(aLin[nL][C_SITB]) + Iif(Empty(aLin[nL][C_IMP]), "", " - Impedimento: " + AllTrim(aLin[nL][C_IMP])) + ;
		           " - Histórico: " + AllTrim(aLin[nL][C_HIST])
	EndIf
	If ValType(oTSCDet) == "O"
		oTSCDet:Refresh()
	EndIf
Return Nil

Static Function fMarca(oBrw, aLin)
	Local nL := oBrw:nAt
	If nL < 1 .Or. nL > Len(aLin) .Or. Empty(aLin[nL][C_ID])
		Return Nil
	EndIf
	If !aLin[nL][C_SEL] .And. !Empty(aLin[nL][C_IMP])
		Help(,,"F0192735",,"Perna " + AllTrim(aLin[nL][C_ID]) + "/" + aLin[nL][C_PERNA] + " não pode ser cancelada: " + aLin[nL][C_IMP] + ".",1,0)
		Return Nil
	EndIf
	aLin[nL][C_SEL] := !aLin[nL][C_SEL]
	oBrw:Refresh()
	fQtdSel(aLin)
Return Nil

// Marcar todos: somente pernas de transferência elegíveis (sem impedimento); a baixa adicional tem cancelamento próprio
Static Function fMarcaTd(oBrw, aLin, lMarca)
	Local nI := 0
	For nI := 1 To Len(aLin)
		aLin[nI][C_SEL] := lMarca .And. fElegivel(aLin[nI])
	Next nI
	oBrw:Refresh()
	fQtdSel(aLin)
Return Nil

Static Function fElegivel(aL)
Return !Empty(aL[C_ID]) .And. Empty(aL[C_IMP]) .And. aL[C_TPMOV] == "T"

// Cabeçalho Sel.: o duplo clique chega como um único evento; marca as elegíveis ou, se já estão todas marcadas,
// desmarca todas. Eventos repetidos em menos de meio segundo são ignorados.
Static Function fHdrSel(oBrw, aLin, nCol)
	Local nAgora := Seconds()
	Local lTodas := .T.
	Local nI     := 0
	If nCol <> C_SEL
		Return Nil
	EndIf
	If nTSCClk > 0 .And. nAgora >= nTSCClk .And. nAgora - nTSCClk <= 0.5
		Return Nil
	EndIf
	nTSCClk := nAgora
	For nI := 1 To Len(aLin)
		If fElegivel(aLin[nI]) .And. !aLin[nI][C_SEL]
			lTodas := .F.
		EndIf
	Next nI
	fMarcaTd(oBrw, aLin, !lTodas)
Return Nil

Static Function fQtdSel(aLin)
	Local nQt := 0
	Local nI  := 0
	For nI := 1 To Len(aLin)
		If aLin[nI][C_SEL]
			nQt++
		EndIf
	Next nI
	cTSCQtd := cValToChar(nQt) + Iif(nQt == 1, " perna selecionada", " pernas selecionadas")
	If ValType(oTSCQtd) == "O"
		oTSCQtd:Refresh()
	EndIf
Return Nil

// Cancela as pernas marcadas (uma transferência por vez): conferência antes/depois e justificativa obrigatória
Static Function fCancela(aLin)
	Local aMarc  := {}
	Local aRecs  := {}
	Local cId    := ""
	Local oRes   := Nil
	Local nI     := 0
	Local nVal   := 0
	Local cJust  := ""

	For nI := 1 To Len(aLin)
		If aLin[nI][C_SEL]
			If !Empty(cId) .And. cId <> aLin[nI][C_ID]
				Help(,,"F0192735",,"Marque pernas de uma transferência por vez.",1,0,,,,,,{"Pesquise pelo ID da transferência e marque as pernas dela."})
				Return Nil
			EndIf
			cId := aLin[nI][C_ID]
			aAdd(aMarc, aLin[nI][C_PERNA])
			aAdd(aRecs, nI)
			nVal += aLin[nI][C_VALOR]
		EndIf
	Next nI
	If Len(aMarc) == 0
		Help(,,"F0192735",,"Marque ao menos uma perna (duplo clique em Sel.).",1,0)
		Return Nil
	EndIf

	cJust := fConfCanc(aLin, aRecs, cId, aMarc, nVal)
	If Empty(cJust)
		Return Nil
	EndIf
	MsgRun("Cancelando...", "TSC", {|| oRes := U_F0192732(cId, aMarc, cJust)})
	If oRes["ok"]
		FWAlertSuccess(oRes["msg"], "TSC " + AllTrim(cId))
	Else
		Help(,,"F0192735",,oRes["msg"],1,0)
	EndIf
Return Nil

// Conferência do cancelamento (MIT031 §9): saldos de origem a reabrir, valores de destino antes/depois e tratamento
// de cada destino, com justificativa obrigatória. Devolve a justificativa (vazio = não confirmou).
Static Function fConfCanc(aLin, aIdx, cId, aMarc, nVal)
	Local oDlg   := Nil
	Local oBrO   := Nil
	Local oBrD   := Nil
	Local oMemo  := Nil
	Local aOri   := {}   // {chave, título / participante, antes, estorno}
	Local aDes   := {}   // {seq. destino, título / participante, antes, estorno}
	Local cJust  := ""
	Local lOk    := .F.
	Local nI     := 0
	Local nPos   := 0
	Local cCh    := ""
	Local nAntes := 0
	Local aL     := {}

	For nI := 1 To Len(aIdx)
		aL := aLin[aIdx[nI]]
		ZT3->(DbGoTo(aL[C_REC]))
		cCh := ZT3->(ZT3_FILORI + ZT3_PREORI + ZT3_NUMORI + ZT3_PARORI + ZT3_TIPORI + ZT3_CLIORI + ZT3_LOJORI)
		nPos := aScan(aOri, {|x| x[1] == cCh})
		If nPos == 0
			nAntes := 0
			If ZT3->ZT3_CART == "R"
				SE1->(DbSetOrder(1))
				If SE1->(DbSeek(ZT3->(ZT3_FILORI + ZT3_PREORI + ZT3_NUMORI + ZT3_PARORI + ZT3_TIPORI)))
					nAntes := SE1->E1_SALDO
				EndIf
			Else
				SE2->(DbSetOrder(1))
				If SE2->(DbSeek(cCh))
					nAntes := SE2->E2_SALDO
				EndIf
			EndIf
			aAdd(aOri, {cCh, aL[C_ORI] + " - " + aL[C_PORI], nAntes, 0})
			nPos := Len(aOri)
		EndIf
		aOri[nPos][4] := aOri[nPos][4] + aL[C_VALOR]

		If aL[C_TPMOV] == "T"
			nPos := aScan(aDes, {|x| x[1] == ZT3->ZT3_SEQDES})
			If nPos == 0
				ZT2->(DbSetOrder(1))
				nAntes := Iif(ZT2->(DbSeek(xFilial("ZT2") + ZT3->ZT3_ID + ZT3->ZT3_SEQDES)), ZT2->ZT2_VLVIGE, 0)
				aAdd(aDes, {ZT3->ZT3_SEQDES, aL[C_DES] + " - " + aL[C_PDES], nAntes, 0})
				nPos := Len(aDes)
			EndIf
			aDes[nPos][4] := aDes[nPos][4] + aL[C_VALOR]
		EndIf
	Next nI

	aEval(aOri, {|x| aSize(x, 6), x[5] := Round(x[3] + x[4], 2), x[6] := "Reabrir saldo da origem"})
	aEval(aDes, {|x| aSize(x, 6), x[5] := Round(x[3] - x[4], 2), x[6] := Iif(Round(x[3] - x[4], 2) <= 0, "Excluir destino", "Reduzir valor do destino")})
	If Len(aDes) == 0
		aAdd(aDes, {"", "Baixa adicional: nenhum título de destino é alterado.", 0, 0, 0, ""})
	EndIf

	DEFINE MSDIALOG oDlg TITLE "Cancelar baixa - Conferência das pernas selecionadas" FROM 0, 0 TO 560, 900 OF oMainWnd PIXEL
		@ 6, 8 SAY "Transferência " + AllTrim(cId) + " - " + cValToChar(Len(aMarc)) + " perna(s) - " + AllTrim(Transform(nVal, "@E 9,999,999,999.99")) + ;
		           "   Pernas: " + ArrTokStr(aMarc, ", ") SIZE 430, 10 OF oDlg PIXEL
		@ 20, 8 SAY "Origens - saldos a reabrir" SIZE 200, 10 OF oDlg PIXEL
		oBrO := TWBrowse():New(30, 8, 434, 62, , {"Título / participante", "Antes", "Estorno", "Depois", "Tratamento"}, ;
		                       {200, 55, 55, 55, 90}, oDlg, , , , , , , , , , , , .F., , .T., , .F.)
		oBrO:SetArray(aOri)
		oBrO:bLine := {|| {aOri[oBrO:nAt][2], fTr(aOri[oBrO:nAt][3]), fTr(aOri[oBrO:nAt][4]), fTr(aOri[oBrO:nAt][5]), aOri[oBrO:nAt][6]}}
		@ 98, 8 SAY "Destinos - valores a adequar" SIZE 200, 10 OF oDlg PIXEL
		oBrD := TWBrowse():New(108, 8, 434, 62, , {"Título / participante", "Antes", "Estorno", "Depois", "Tratamento"}, ;
		                       {200, 55, 55, 55, 90}, oDlg, , , , , , , , , , , , .F., , .T., , .F.)
		oBrD:SetArray(aDes)
		oBrD:bLine := {|| {aDes[oBrD:nAt][2], fTr(aDes[oBrD:nAt][3]), fTr(aDes[oBrD:nAt][4]), fTr(aDes[oBrD:nAt][5]), aDes[oBrD:nAt][6]}}
		@ 176, 8 SAY "Justificativa do cancelamento *" SIZE 200, 10 OF oDlg PIXEL
		@ 186, 8 GET oMemo VAR cJust MEMO SIZE 434, 34 OF oDlg PIXEL
		@ 224, 8 SAY "As outras pernas e as baixas adicionais/independentes não serão alteradas. Todos os movimentos são revalidados antes do estorno; se um estiver impedido, nada é estornado." SIZE 434, 16 OF oDlg PIXEL
		@ 242, 312 BUTTON "Voltar" SIZE 50, 14 OF oDlg PIXEL ACTION (lOk := .F., oDlg:End())
		@ 242, 367 BUTTON "Confirmar cancelamento" SIZE 75, 14 OF oDlg PIXEL ;
		           ACTION Iif(Empty(cJust), Help(,,"F0192735",,"Justificativa é obrigatória.",1,0), (lOk := .T., oDlg:End()))
	ACTIVATE MSDIALOG oDlg CENTERED
Return Iif(lOk, AllTrim(cJust), "")

Static Function fTr(nVal)
Return Iif(ValType(nVal) == "N", Transform(nVal, "@E 9,999,999,999.99"), "")

// Exportar Excel (.xlsx; sem o gerador xlsx no servidor, cai no .xml do Excel)
Static Function fExcel(aLin, cArq, lTela)
	Local cAba    := "TSC"
	Local cTab    := "Transferência de Saldos entre Carteiras"
	Local lXlsx   := .T.
	Local cDir    := ""
	Local cLocal  := ""
	Local aCols   := {{"Data", 1}, {"Hora", 1}, {"ID TSC", 1}, {"Perna", 1}, {"Modalidade", 1}, {"Título origem", 1}, ;
	                  {"Cliente/Fornecedor origem", 1}, {"Título destino", 1}, {"Cliente/Fornecedor destino", 1}, {"Motivo", 1}, ;
	                  {"Valor", 3}, {"Histórico", 1}, {"Situação destino", 1}, {"Situação baixa", 1}, {"Impedimento", 1}}

	If Len(aLin) == 0 .Or. (Len(aLin) == 1 .And. Empty(aLin[1][C_ID]))
		If lTela
			Help(,,"F0192735",,"Consulta vazia: nenhum arquivo gerado.",1,0)
		EndIf
		Return ""
	EndIf

	If Empty(cArq)
		cDir := "\spool\"
		cArq := cDir + "tsc_" + DToS(Date()) + "_" + StrTran(Time(), ":", "") + ".xlsx"
	EndIf

	lXlsx := fGera(.T., aCols, aLin, cAba, cTab, cArq)
	If !lXlsx
		cArq := StrTran(cArq, ".xlsx", ".xml")
		fGera(.F., aCols, aLin, cAba, cTab, cArq)
	EndIf

	If !File(cArq)
		If lTela
			Help(,,"F0192735",,"Não foi possível gerar o arquivo.",1,0)
		EndIf
		Return ""
	EndIf

	If lTela
		cLocal := GetTempPath()
		If CpyS2T(cArq, cLocal)
			ShellExecute("open", cLocal + SubStr(cArq, RAt("\", cArq) + 1), "", cLocal, 1)
		Else
			FWAlertInfo("Arquivo gerado no servidor: " + cArq, "TSC")
		EndIf
	EndIf
Return cArq

// Gera a planilha: lXlsx = FWMsExcelXlsx (.xlsx); senão FWMsExcelEx (.xml do Excel)
Static Function fGera(lXlsx, aCols, aLin, cAba, cTab, cArq)
	Local oExcel := Nil
	Local nI     := 0
	Local bErro  := ErrorBlock({|e| Break(e)})
	Local lOk    := .F.

	Begin Sequence
		oExcel := Iif(lXlsx, FWMsExcelXlsx():New(), FWMsExcelEx():New())
		oExcel:AddWorkSheet(cAba)
		oExcel:AddTable(cAba, cTab)
		For nI := 1 To Len(aCols)
			oExcel:AddColumn(cAba, cTab, aCols[nI][1], Iif(aCols[nI][2] == 3, 3, 1), Iif(aCols[nI][2] == 3, 2, 1))
		Next nI
		For nI := 1 To Len(aLin)
			oExcel:AddRow(cAba, cTab, {DToC(aLin[nI][C_DATA]), aLin[nI][C_HORA], AllTrim(aLin[nI][C_ID]), aLin[nI][C_PERNA], aLin[nI][C_MODAL], ;
			                           aLin[nI][C_ORI], aLin[nI][C_PORI], aLin[nI][C_DES], aLin[nI][C_PDES], aLin[nI][C_MOT], aLin[nI][C_VALOR], ;
			                           aLin[nI][C_HIST], aLin[nI][C_SITD], aLin[nI][C_SITB], aLin[nI][C_IMP]})
		Next nI
		oExcel:Activate()
		oExcel:GetXMLFile(cArq)
		oExcel:DeActivate()
		lOk := File(cArq)
	Recover
		lOk := .F.
	End Sequence
	ErrorBlock(bErro)
Return lOk
