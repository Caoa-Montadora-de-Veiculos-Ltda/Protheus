#Include "Totvs.ch"

#DEFINE GD_INSERT 1
#DEFINE GD_UPDATE 2
#DEFINE GD_DELETE 4

// colunas da grade de origens (etapa 2), na ordem da MIT031 §4
#DEFINE OC_SEL   1
#DEFINE OC_FIL   2
#DEFINE OC_TIT   3
#DEFINE OC_PT    4
#DEFINE OC_CF    5
#DEFINE OC_NOM   6
#DEFINE OC_NAT   7
#DEFINE OC_FOR   8
#DEFINE OC_EMI   9
#DEFINE OC_VOR   10
#DEFINE OC_USAR  11
#DEFINE OC_DISP  12
#DEFINE OC_MOT   13
#DEFINE OC_BXA   14
#DEFINE OC_ABE   15

// colunas da grade de destinos (etapa 3), na ordem da MIT031 §5
#DEFINE DC_PRE   1
#DEFINE DC_NUM   2
#DEFINE DC_FIL   3
#DEFINE DC_CF    4
#DEFINE DC_LJ    5
#DEFINE DC_NOM   6
#DEFINE DC_CGC   7
#DEFINE DC_NAT   8
#DEFINE DC_TIP   9
#DEFINE DC_TPC   10
#DEFINE DC_VEN   11
#DEFINE DC_VAL   12

// "Manter em aberto" na coluna Tratamento / motivo (não é sigla de motivo de baixa)
#DEFINE MOT_ABE  "***"

/*/{Protheus.doc} F0192730
Transferência de Saldos entre Carteiras (TSC) - tela. Chamado 001054 (MIT031, cenário 246).
Etapa 1: modalidade, emissão, formas e filiais (listas com marcação múltipla e "Todos") e Filtro Inteligente.
Etapa 2: títulos de origem, saldo a utilizar e tratamento da diferença (manter em aberto ou motivo de baixa).
Etapa 3: distribuição - indicadores no cabeçalho e títulos de destino (+ Incluir / Remover).
Conferência: resumo da operação (MIT031 §7) e confirmação. A gravação é do motor F0192731.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@version 12.1.2510
@param cCart, Character, carteira do menu: "R" (Funções Contas a Receber, sugere Gerar CP) / "P" (Funções Contas a
       Pagar, sugere Gerar CR)
/*/
User Function F0192730(cCart)
	Local nStep    := 1
	Local aFiltro  := {}
	Local aOri     := {}
	Local aDes     := {}
	Local cHist    := ""
	Local lCP      := (Iif(cCart == Nil, "R", cCart) == "R")
	Local aArea    := FWGetArea()
	Local cFilBkp  := cFilAnt

	Private oTSCTot := Nil
	Private cTSCTot := ""

	If !SuperGetMV("FS_TSCATV", .F., .F.)
		Help(,,"F0192730",,"Transferência de Saldos entre Carteiras desligada.",1,0,,,,,,{"Parâmetro FS_TSCATV."})
		Return Nil
	EndIf

	While nStep >= 1 .And. nStep <= 4
		Do Case
		Case nStep == 1
			nStep := fEtapa1(@lCP, @aFiltro)
		Case nStep == 2
			nStep := fEtapa2(lCP, aFiltro, @aOri)
		Case nStep == 3
			nStep := fEtapa3(lCP, aOri, @aDes, @cHist)
		Case nStep == 4
			nStep := fEtapa4(lCP, aOri, aDes, cHist)
		EndCase
	EndDo

	cFilAnt := cFilBkp
	FWRestArea(aArea)
Return Nil

// ---------------------------------------------------------------- Etapa 1
// aFiltro: {lCP, {filiais}, emissão de, emissão até, Filtro Inteligente (1 Sim / 2 Não), trecho SQL, {formas}}
Static Function fEtapa1(lCP, aFiltro)
	Local oDlg    := Nil
	Local oBrFor  := Nil
	Local oBrFil  := Nil
	Local oSayFor := Nil
	Local oOk     := LoadBitmap(GetResources(), "LBOK")
	Local oNo     := LoadBitmap(GetResources(), "LBNO")
	Local lTem    := Len(aFiltro) >= 7
	Local cModal  := Iif(lCP, "1", "2")
	Local dDe     := Iif(lTem, aFiltro[3], CToD(""))
	Local dAte    := Iif(lTem, aFiltro[4], dDataBase)
	Local cFInt   := Iif(lTem, cValToChar(aFiltro[5]), "2")
	Local aFor    := fOpcFor(lCP, Iif(lTem .And. aFiltro[1] == lCP, aFiltro[7], Nil))
	Local aFil    := fOpcFil(lCP, Iif(lTem, aFiltro[2], Nil))
	Local nRet    := 0
	Local aSelFor := {}
	Local aSelFil := {}
	Local cSql    := ""

	DEFINE MSDIALOG oDlg TITLE "Transferência de Saldos entre Carteiras - Parâmetros e filtros" FROM 0, 0 TO 560, 900 OF oMainWnd PIXEL
		@ 8, 8   SAY "Modalidade" SIZE 80, 10 OF oDlg PIXEL
		@ 18, 8  MSCOMBOBOX cModal ITEMS {"1=Gerar CP - Contas A Pagar", "2=Gerar CR - Contas A Receber"} SIZE 130, 12 OF oDlg PIXEL ;
		         ON CHANGE (aFor := fOpcFor(cModal == "1", Nil), fSetLst(oBrFor, aFor, oOk, oNo), ;
		                    aFil := fOpcFil(cModal == "1", Nil), fSetLst(oBrFil, aFil, oOk, oNo), ;
		                    oSayFor:SetText(fTitFor(cModal == "1")))
		@ 8, 150  SAY "Data de emissão - De" SIZE 80, 10 OF oDlg PIXEL
		@ 18, 150 MSGET dDe SIZE 60, 11 OF oDlg PIXEL
		@ 8, 225  SAY "Data de emissão - Até" SIZE 80, 10 OF oDlg PIXEL
		@ 18, 225 MSGET dAte SIZE 60, 11 OF oDlg PIXEL
		@ 8, 300  SAY "Filtro Inteligente CAOA" SIZE 80, 10 OF oDlg PIXEL
		@ 18, 300 MSCOMBOBOX cFInt ITEMS {"2=Não", "1=Sim"} SIZE 60, 12 OF oDlg PIXEL

		@ 40, 8   SAY oSayFor PROMPT fTitFor(lCP) SIZE 210, 10 OF oDlg PIXEL
		oBrFor := TWBrowse():New(51, 8, 210, 160, , {" ", "Opção"}, {12, 180}, oDlg, , , , , , , , , , , , .F., , .T., , .F.)
		fSetLst(oBrFor, aFor, oOk, oNo)
		@ 213, 8 SAY "Marque 1 - Todos ou as formas desejadas (duplo clique)." SIZE 210, 10 OF oDlg PIXEL

		@ 40, 232 SAY "Seleciona Filial - somente filiais autorizadas da empresa" SIZE 210, 10 OF oDlg PIXEL
		oBrFil := TWBrowse():New(51, 232, 210, 160, , {" ", "Opção"}, {12, 180}, oDlg, , , , , , , , , , , , .F., , .T., , .F.)
		fSetLst(oBrFil, aFil, oOk, oNo)
		@ 213, 232 SAY "Marque 1 - Todos ou as filiais desejadas (duplo clique)." SIZE 210, 10 OF oDlg PIXEL

		@ 232, 8   SAY "Filtro Inteligente = Não: são usados somente os parâmetros acima." SIZE 260, 10 OF oDlg PIXEL
		@ 240, 322 BUTTON "Confirmar parâmetros >" SIZE 70, 14 OF oDlg PIXEL ;
		           ACTION Iif(fOkPar(aFor, aFil, dDe, dAte, @aSelFor, @aSelFil), (nRet := 2, oDlg:End()), Nil)
		@ 240, 397 BUTTON "Fechar" SIZE 45, 14 OF oDlg PIXEL ACTION (nRet := 0, oDlg:End())
	ACTIVATE MSDIALOG oDlg CENTERED

	If nRet <> 2
		Return 0
	EndIf
	lCP := (cModal == "1")
	If cFInt == "1"
		cSql := fFiltroInt(lCP)
		If cSql == Nil
			Return 1
		EndIf
	EndIf
	aFiltro := {lCP, aSelFil, dDe, dAte, Val(cFInt), cSql, aSelFor}
Return 2

Static Function fTitFor(lCP)
Return Iif(lCP, "Seleciona Forma de Recebimento - somente formas do ES_TIPOSCR", ;
                "Seleciona Forma de Pagamento (tipo do título a pagar - FS_TSCFCP)")

// Opções de forma: Gerar CP = formas do ES_TIPOSCR (E1_XFORMA); Gerar CR = tipos elegíveis do título a pagar
// Cada opção: {marcada, texto, código}. A primeira é "1 - Todos".
Static Function fOpcFor(lCP, aSel)
	Local aRet   := {}
	Local aCod   := {}
	Local cPar   := ""
	Local cAlias := ""
	Local cQry   := ""
	Local cDesc  := ""
	Local aSX5   := {}
	Local nI     := 0

	If lCP
		cPar := StrTran(AllTrim(GetMV("ES_TIPOSCR", .F., "")), ",", ";")
		aCod := StrTokArr(cPar, ";")
	Else
		cPar := AllTrim(SuperGetMV("FS_TSCFCP", .F., "*"))
		If Empty(cPar) .Or. cPar == "*"
			cAlias := GetNextAlias()
			cQry := "SELECT DISTINCT E2_TIPO TIPO FROM " + RetSqlName("SE2") + " WHERE D_E_L_E_T_ = ' ' AND E2_SALDO > 0 AND E2_MOEDA = 1 ORDER BY E2_TIPO"
			MPSysOpenQuery(cQry, cAlias)
			While (cAlias)->(!Eof())
				If !(AllTrim((cAlias)->TIPO) $ fMV("MVABATIM") + "|" + fMV("MVPROVIS") + "|" + fMV("MVPAGANT") + "|" + fMV("MV_CPNEG"))
					aAdd(aCod, AllTrim((cAlias)->TIPO))
				EndIf
				(cAlias)->(DbSkip())
			EndDo
			(cAlias)->(DbCloseArea())
		Else
			aCod := StrTokArr(StrTran(cPar, ",", ";"), ";")
		EndIf
	EndIf

	aAdd(aRet, {.T., "1 - Todos", ""})
	For nI := 1 To Len(aCod)
		cDesc := ""
		If !lCP
			aSX5 := FWGetSX5("05", PadR(aCod[nI], TamSX3("E2_TIPO")[1]))
			If Len(aSX5) > 0
				cDesc := " - " + AllTrim(aSX5[1][4])
			EndIf
		EndIf
		aAdd(aRet, {Iif(aSel == Nil, .T., aScan(aSel, {|x| AllTrim(x) == AllTrim(aCod[nI])}) > 0), ;
		            cValToChar(nI + 1) + " - " + AllTrim(aCod[nI]) + cDesc, AllTrim(aCod[nI])})
	Next nI
	fAjTodos(aRet)
Return aRet

// Opções de filial: código de filial da tabela do título (E1_FILIAL/E2_FILIAL), conforme o compartilhamento da
// SE1/SE2, das filiais autorizadas da empresa logada. Tabela compartilhada: uma opção por código (ex.: 2010).
Static Function fOpcFil(lCP, aSel)
	Local aRet := {}
	Local aFil := U_F0192740()
	Local cAl  := Iif(lCP, "SE1", "SE2")
	Local aCod := {}
	Local cCod := ""
	Local nPos := 0
	Local nI   := 0
	For nI := 1 To Len(aFil)
		cCod := PadR(xFilial(cAl, aFil[nI][1]), Len(cFilAnt))
		nPos := aScan(aCod, {|x| x[1] == cCod})
		If nPos == 0
			aAdd(aCod, {cCod, aFil[nI][2], 1})
		Else
			aCod[nPos][3]++
		EndIf
	Next nI
	aAdd(aRet, {.T., "1 - Todos", ""})
	For nI := 1 To Len(aCod)
		aAdd(aRet, {Iif(aSel == Nil, .T., aScan(aSel, {|x| x == aCod[nI][1]}) > 0), ;
		            cValToChar(nI + 1) + " - " + AllTrim(aCod[nI][1]) + " - " + ;
		            Iif(aCod[nI][3] > 1, "compartilhada por " + cValToChar(aCod[nI][3]) + " filiais", aCod[nI][2]), aCod[nI][1]})
	Next nI
	fAjTodos(aRet)
Return aRet

// "Todos" fica marcado quando todas as opções estão marcadas
Static Function fAjTodos(aLst)
	Local nI  := 0
	Local lAll := Len(aLst) > 1
	For nI := 2 To Len(aLst)
		If !aLst[nI][1]
			lAll := .F.
		EndIf
	Next nI
	aLst[1][1] := lAll
Return Nil

Static Function fSetLst(oBrw, aLst, oOk, oNo)
	oBrw:SetArray(aLst)
	oBrw:bLine := {|| {Iif(aLst[oBrw:nAt][1], oOk, oNo), aLst[oBrw:nAt][2]}}
	oBrw:bLDblClick := {|| fTogLst(oBrw, aLst)}
	oBrw:Refresh()
Return Nil

// Duplo clique: "1 - Todos" marca/desmarca todas as opções
Static Function fTogLst(oBrw, aLst)
	Local nL := oBrw:nAt
	Local nI := 0
	Local lM := !aLst[nL][1]
	If nL == 1
		For nI := 1 To Len(aLst)
			aLst[nI][1] := lM
		Next nI
	Else
		aLst[nL][1] := lM
		fAjTodos(aLst)
	EndIf
	oBrw:Refresh()
Return Nil

Static Function fOkPar(aFor, aFil, dDe, dAte, aSelFor, aSelFil)
	Local nI := 0
	aSelFor := {}
	aSelFil := {}
	For nI := 2 To Len(aFor)
		If aFor[nI][1]
			aAdd(aSelFor, aFor[nI][3])
		EndIf
	Next nI
	For nI := 2 To Len(aFil)
		If aFil[nI][1]
			aAdd(aSelFil, aFil[nI][3])
		EndIf
	Next nI
	If Len(aSelFor) == 0
		Help(,,"F0192730",,"Marque ao menos uma forma.",1,0)
		Return .F.
	EndIf
	If Len(aSelFil) == 0
		Help(,,"F0192730",,"Marque ao menos uma filial.",1,0)
		Return .F.
	EndIf
	If Empty(dAte) .Or. (!Empty(dDe) .And. dDe > dAte)
		Help(,,"F0192730",,"Intervalo de emissão inválido.",1,0)
		Return .F.
	EndIf
Return .T.

// Filtro Inteligente: as telas atuais de Filtro Avançado (CR: F0142501 / CP: F0166701) devolvem o trecho SQL
Static Function fFiltroInt(lCP)
	Local cFunc := Iif(lCP, "U_F0142501", "U_F0166701")
	Local cRet  := ""
	If !FindFunction(cFunc)
		Help(,,"F0192730",,"Filtro Inteligente indisponível neste ambiente.",1,0)
		Return Nil
	EndIf
	cRet := &(cFunc + "()")
	If ValType(cRet) <> "C" .Or. Empty(cRet)
		Return Nil
	EndIf
Return cRet

// ---------------------------------------------------------------- Etapa 2
Static Function fEtapa2(lCP, aFiltro, aOri)
	Local oDlg     := Nil
	Local oGet     := Nil
	Local aHead    := {}
	Local aCols    := {}
	Local nRet     := 0
	Local aMot     := U_F0192739(lCP)
	Local cCbox    := MOT_ABE + "=Manter em aberto"
	Local nI       := 0
	Local aSize    := MsAdvSize()
	Local cTit     := "Transferência de Saldos entre Carteiras - " + Iif(lCP, "Gerar CP", "Gerar CR") + ;
	                  " - Seleção de títulos de origem - " + Iif(lCP, "Contas a Receber", "Contas a Pagar")

	Private aTSCRec := {}   // R_E_C_N_O_ de cada linha (não aparece na tela)
	Private aTSCSal := {}   // saldo financeiro atual de cada linha
	Private nTSCClk := 0    // hora do último clique no cabeçalho Sel. (duplo clique)

	For nI := 1 To Len(aMot)
		cCbox += ";" + aMot[nI][1] + "=" + aMot[nI][2]
	Next nI

	aHead := fHeadOri(lCP, cCbox)
	MsgRun("Pesquisando títulos...", "TSC", {|| aCols := fPesqOri(lCP, aFiltro, aOri)})
	If Len(aCols) == 0
		Help(,,"F0192730",,"Nenhum título " + Iif(lCP, "a receber", "a pagar") + " elegível para os parâmetros informados.",1,0,,,,,, ;
		     {"Revise os parâmetros" + Iif(aFiltro[5] == 1, " e o Filtro Inteligente", "") + ". A pesquisa não é ampliada automaticamente."})
		Return 1
	EndIf

	Private aTSCHOri := aHead
	DEFINE MSDIALOG oDlg TITLE cTit FROM aSize[7], 0 TO aSize[6], aSize[5] OF oMainWnd PIXEL
		oGet := MsNewGetDados():New(24, 5, (aSize[6] / 2) - 54, (aSize[5] / 2) - 5, GD_UPDATE, "AllwaysTrue", "AllwaysTrue", , ;
		                            {"TSC_USAR", "TSC_MOT"}, 0, Len(aCols), "U_F0192743('O')", "", "AllwaysFalse", oDlg, aHead, aCols)
		Private oTSCOri := oGet
		// Sel.: duplo clique na célula marca/desmarca a linha; duplo clique no cabeçalho marca/desmarca todos
		@ 8, 5 SAY "Informe o valor a transferir e o tratamento da diferença. Duplo clique em Sel. marca o título; no cabeçalho Sel., marca ou desmarca todos." SIZE (aSize[5] / 2) - 10, 12 OF oDlg PIXEL
		@ (aSize[6] / 2) - 50, 5 SAY oTSCTot VAR cTSCTot SIZE (aSize[5] / 2) - 10, 10 OF oDlg PIXEL
		@ (aSize[6] / 2) - 40, 5 SAY "* Saldo em aberto: saldo mantido em aberto na origem após a transferência e a baixa adicional." SIZE 400, 10 OF oDlg PIXEL
		@ (aSize[6] / 2) - 28, 5   BUTTON "Marcar todos"    SIZE 55, 14 OF oDlg PIXEL ACTION fMarca(oGet, .T.)
		@ (aSize[6] / 2) - 28, 65  BUTTON "Desmarcar todos" SIZE 55, 14 OF oDlg PIXEL ACTION fMarca(oGet, .F.)
		@ (aSize[6] / 2) - 28, (aSize[5] / 2) - 200 BUTTON "< Parâmetros"       SIZE 60, 14 OF oDlg PIXEL ACTION (nRet := 1, oDlg:End())
		@ (aSize[6] / 2) - 28, (aSize[5] / 2) - 135 BUTTON "Distribuir saldos >" SIZE 65, 14 OF oDlg PIXEL ACTION Iif(fOkOri(oGet, @aOri), (nRet := 3, oDlg:End()), Nil)
		@ (aSize[6] / 2) - 28, (aSize[5] / 2) - 65  BUTTON "Fechar"             SIZE 55, 14 OF oDlg PIXEL ACTION (nRet := 0, oDlg:End())
		fTotOri(oGet:aCols)
	ACTIVATE MSDIALOG oDlg CENTERED ON INIT fEvtOri(oGet)
Return nRet

// Sel.: duplo clique na célula marca/desmarca a linha (as outras colunas seguem a edição padrão);
// clique no cabeçalho Sel. marca/desmarca todos
Static Function fEvtOri(oGet)
	Local bDbl := oGet:oBrowse:bLDblClick
	oGet:oBrowse:bLDblClick   := {|| Iif(oGet:oBrowse:nColPos == OC_SEL, fSelOri(oGet, oGet:nAt, oGet:aCols[oGet:nAt][OC_SEL] <> "LBOK"), ;
	                                   Iif(ValType(bDbl) == "B", Eval(bDbl), Nil))}
	oGet:oBrowse:bHeaderClick := {|oObj, nCol| fHdrOri(oGet, nCol)}
Return Nil

Static Function fHeadOri(lCP, cCbox)
	Local aH  := {}
	Local cP  := Iif(lCP, "E1_", "E2_")
	// larguras pensadas para a grade caber inteira em 1366 px: a largura das colunas de valor vem da máscara
	// (até R$ 99.999.999,99 por título), nome e natureza curtos, títulos curtos
	Local cPv := "@E 99,999,999.99"
	aAdd(aH, fCol("Sel."                , "TSC_OK"  , "@BMP", 2, 0, "C", "", "V"))
	aAdd(aH, fCol("Filial"              , "TSC_FIL" , "@!", Len(cFilAnt), 0, "C", "", "V"))
	aAdd(aH, fCol("Prefixo / Título"    , "TSC_TIT" , "@!", TamSX3(cP + "PREFIXO")[1] + TamSX3(cP + "NUM")[1] + 1, 0, "C", "", "V"))
	aAdd(aH, fCol("Parc./Tipo"          , "TSC_PT"  , "@!", 7, 0, "C", "", "V"))
	aAdd(aH, fCol(Iif(lCP, "Cli./Loja", "Forn./Loja"), "TSC_CF", "@!", TamSX3("E1_CLIENTE")[1] + TamSX3("E1_LOJA")[1] + 1, 0, "C", "", "V"))
	aAdd(aH, fCol("Nome"                , "TSC_NOM" , "@!", 8, 0, "C", "", "V"))
	aAdd(aH, fCol("Natureza"            , "TSC_NAT" , "@!", 7, 0, "C", "", "V"))
	aAdd(aH, fCol("Forma"               , "TSC_FOR" , "@!", 3, 0, "C", "", "V"))
	aAdd(aH, fCol("Emissão"             , "TSC_EMI" , "", 8, 0, "D", "", "V"))
	aAdd(aH, fCol("Valor original"      , "TSC_VOR" , cPv, 10, 2, "N", "", "V"))
	aAdd(aH, fCol("Saldo a utilizar"    , "TSC_USAR", cPv, 10, 2, "N", "", "A", "", "U_F0192743('WU')"))
	aAdd(aH, fCol("Saldo disponível"    , "TSC_DISP", cPv, 10, 2, "N", "", "V"))
	aAdd(aH, fCol("Tratamento"          , "TSC_MOT" , "@!", 3, 0, "C", cCbox, "A", "", "U_F0192743('WM')"))
	aAdd(aH, fCol("Baixa adicional"     , "TSC_BXA" , cPv, 10, 2, "N", "", "V"))
	aAdd(aH, fCol("Saldo em aberto*"    , "TSC_ABE" , cPv, 10, 2, "N", "", "V"))
Return aH

// aHeader no layout do SX3 (13 = X3_WHEN)
Static Function fCol(cTit, cCampo, cPict, nTam, nDec, cTipo, cCbox, cVisual, cF3, cWhen)
Return {cTit, cCampo, cPict, nTam, nDec, "", "", cTipo, Iif(cF3 == Nil, "", cF3), "V", cCbox, "", Iif(cWhen == Nil, "", cWhen), cVisual}

// Pesquisa dos títulos de origem (filtros fixos + Filtro Inteligente) e elegibilidade de cada um
Static Function fPesqOri(lCP, aF, aOri)
	Local aCols  := {}
	Local cAlias := GetNextAlias()
	Local cQry   := ""
	Local cFils  := fInList(aF[2], Len(cFilAnt))
	Local cForm  := ""
	Local nPos   := 0
	Local cAlTit := Iif(lCP, "SE1", "SE2")
	Local aLin   := {}
	Local nSal   := 0

	aTSCRec := {}
	aTSCSal := {}
	If Empty(cFils) .Or. Len(aF[7]) == 0
		Return aCols
	EndIf

	If lCP
		cForm := fInList(aF[7], Iif(SE1->(FieldPos("E1_XFORMA")) > 0, TamSX3("E1_XFORMA")[1], 3))
		cQry := "SELECT SE1.R_E_C_N_O_ REC FROM " + RetSqlName("SE1") + " SE1 "
		cQry += " WHERE SE1.D_E_L_E_T_ = ' ' AND SE1.E1_FILIAL IN " + cFils + " AND SE1.E1_SALDO > 0 AND SE1.E1_NUMBOR = ' ' "
		cQry += "   AND SE1.E1_MOEDA = 1 "
		cQry += "   AND SE1.E1_EMISSAO BETWEEN '" + DToS(aF[3]) + "' AND '" + DToS(aF[4]) + "' "
		If SE1->(FieldPos("E1_XFORMA")) > 0
			cQry += " AND SE1.E1_XFORMA IN " + cForm + " "
		EndIf
		If SE1->(FieldPos("E1_XSTAPRO")) > 0
			cQry += " AND SE1.E1_XSTAPRO <> 'P' "
		EndIf
		If !Empty(aF[6])
			cQry += " AND (" + aF[6] + ") "
		EndIf
		cQry += " ORDER BY SE1.E1_EMISSAO, SE1.E1_FILIAL, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO "
	Else
		cForm := fInList(aF[7], TamSX3("E2_TIPO")[1])
		cQry := "SELECT SE2.R_E_C_N_O_ REC FROM " + RetSqlName("SE2") + " SE2 "
		cQry += " WHERE SE2.D_E_L_E_T_ = ' ' AND SE2.E2_FILIAL IN " + cFils + " AND SE2.E2_SALDO > 0 AND SE2.E2_NUMBOR = ' ' "
		cQry += "   AND SE2.E2_MOEDA = 1 AND SE2.E2_TIPO IN " + cForm + " "
		cQry += "   AND SE2.E2_EMISSAO BETWEEN '" + DToS(aF[3]) + "' AND '" + DToS(aF[4]) + "' "
		If SE2->(FieldPos("E2_XSTAPRO")) > 0
			cQry += " AND SE2.E2_XSTAPRO <> 'P' "
		EndIf
		If !Empty(aF[6])
			cQry += " AND (" + aF[6] + ") "
		EndIf
		cQry += " ORDER BY SE2.E2_EMISSAO, SE2.E2_FILIAL, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA, SE2.E2_TIPO "
	EndIf

	MPSysOpenQuery(cQry, cAlias)
	While (cAlias)->(!Eof())
		(cAlTit)->(DbGoTo((cAlias)->REC))
		If Empty(U_F0192738(lCP))
			nPos := aScan(aOri, {|x| x[1] == (cAlias)->REC})
			If lCP
				nSal := SE1->E1_SALDO
				aLin := {"LBNO", SE1->E1_FILIAL, AllTrim(SE1->E1_PREFIXO) + " " + AllTrim(SE1->E1_NUM), ;
				         Iif(Empty(SE1->E1_PARCELA), "-", AllTrim(SE1->E1_PARCELA)) + "/" + AllTrim(SE1->E1_TIPO), AllTrim(SE1->E1_CLIENTE) + "/" + AllTrim(SE1->E1_LOJA), ;
				         Left(Posicione("SA1", 1, xFilial("SA1") + SE1->E1_CLIENTE + SE1->E1_LOJA, "A1_NOME"), 18), SE1->E1_NATUREZ, ;
				         Iif(SE1->(FieldPos("E1_XFORMA")) > 0, SE1->E1_XFORMA, ""), SE1->E1_EMISSAO, SE1->E1_VALOR, ;
				         0, nSal, "   ", 0, 0, .F.}
			Else
				nSal := SE2->E2_SALDO
				aLin := {"LBNO", SE2->E2_FILIAL, AllTrim(SE2->E2_PREFIXO) + " " + AllTrim(SE2->E2_NUM), ;
				         Iif(Empty(SE2->E2_PARCELA), "-", AllTrim(SE2->E2_PARCELA)) + "/" + AllTrim(SE2->E2_TIPO), AllTrim(SE2->E2_FORNECE) + "/" + AllTrim(SE2->E2_LOJA), ;
				         Left(Posicione("SA2", 1, xFilial("SA2") + SE2->E2_FORNECE + SE2->E2_LOJA, "A2_NOME"), 18), SE2->E2_NATUREZ, ;
				         Iif(SE2->(FieldPos("E2_XTPSAP")) > 0, SE2->E2_XTPSAP, ""), SE2->E2_EMISSAO, SE2->E2_VALOR, ;
				         0, nSal, "   ", 0, 0, .F.}
			EndIf
			If nPos > 0
				aLin[OC_SEL]  := "LBOK"
				aLin[OC_USAR] := aOri[nPos][2]
				aLin[OC_MOT]  := Iif(Empty(aOri[nPos][3]), MOT_ABE, aOri[nPos][3])
			EndIf
			fCalcLin(aLin, nSal)
			aAdd(aCols, aLin)
			aAdd(aTSCRec, (cAlias)->REC)
			aAdd(aTSCSal, nSal)
		EndIf
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())
Return aCols

// Lista SQL ('A','B') com os códigos no tamanho do campo
Static Function fInList(aCod, nTam)
	Local cRet := ""
	Local nI   := 0
	For nI := 1 To Len(aCod)
		cRet += Iif(Empty(cRet), "", ",") + "'" + PadR(StrTran(aCod[nI], "'", ""), nTam) + "'"
	Next nI
Return Iif(Empty(cRet), "", "(" + cRet + ")")

// Recalcula saldo disponível, baixa adicional e saldo mantido em aberto da linha
Static Function fCalcLin(aL, nSal)
	Local lSel := aL[OC_SEL] == "LBOK"
	aL[OC_DISP] := Round(Iif(lSel, nSal - aL[OC_USAR], nSal), 2)
	If lSel .And. aL[OC_DISP] > 0
		If Empty(aL[OC_MOT])
			aL[OC_MOT] := MOT_ABE
		EndIf
		aL[OC_BXA] := Iif(aL[OC_MOT] == MOT_ABE, 0, aL[OC_DISP])
		aL[OC_ABE] := Iif(aL[OC_MOT] == MOT_ABE, aL[OC_DISP], 0)
	Else
		// sem diferença não há tratamento a escolher: a célula fica vazia
		aL[OC_MOT] := "   "
		aL[OC_BXA] := 0
		aL[OC_ABE] := 0
	EndIf
Return Nil

// Marca/desmarca uma linha: marcada sugere o saldo atual como saldo a utilizar
Static Function fSelOri(oGet, nL, lMarca)
	Local aL := oGet:aCols[nL]
	aL[OC_SEL]  := Iif(lMarca, "LBOK", "LBNO")
	aL[OC_USAR] := Iif(lMarca, aTSCSal[nL], 0)
	aL[OC_MOT]  := "   "
	fCalcLin(aL, aTSCSal[nL])
	oGet:oBrowse:Refresh()
	fTotOri(oGet:aCols)
Return Nil

// Cabeçalho Sel.: o duplo clique marca todos; outro, desmarca todos. O WebApp manda um evento por duplo clique e o
// SmartClient pode mandar dois: o segundo, em até 0,5 s, é ignorado.
Static Function fHdrOri(oGet, nCol)
	Local nAgora := Seconds()
	Local lTodos := .T.
	Local nI     := 0
	If nCol <> OC_SEL
		Return Nil
	EndIf
	If nTSCClk > 0 .And. nAgora >= nTSCClk .And. nAgora - nTSCClk <= 0.5
		Return Nil
	EndIf
	nTSCClk := nAgora
	For nI := 1 To Len(oGet:aCols)
		If oGet:aCols[nI][OC_SEL] <> "LBOK"
			lTodos := .F.
		EndIf
	Next nI
	fMarca(oGet, !lTodos)
Return Nil

Static Function fMarca(oGet, lMarca)
	Local nI := 0
	For nI := 1 To Len(oGet:aCols)
		If (oGet:aCols[nI][OC_SEL] == "LBOK") <> lMarca
			oGet:aCols[nI][OC_SEL]  := Iif(lMarca, "LBOK", "LBNO")
			oGet:aCols[nI][OC_USAR] := Iif(lMarca, aTSCSal[nI], 0)
			oGet:aCols[nI][OC_MOT]  := "   "
			fCalcLin(oGet:aCols[nI], aTSCSal[nI])
		EndIf
	Next nI
	oGet:oBrowse:Refresh()
	fTotOri(oGet:aCols)
Return Nil

// Totais da etapa 2 (abaixo da grade): quantidade, saldo inicial, saldo a utilizar, baixa adicional e saldo em aberto
Static Function fTotOri(aCols)
	Local nI   := 0
	Local nQt  := 0
	Local nSal := 0
	Local nUs  := 0
	Local nBx  := 0
	Local nAb  := 0
	For nI := 1 To Len(aCols)
		If aCols[nI][OC_SEL] == "LBOK"
			nQt++
			nSal += aTSCSal[nI]
			nUs  += aCols[nI][OC_USAR]
			nBx  += aCols[nI][OC_BXA]
			nAb  += aCols[nI][OC_ABE]
		EndIf
	Next nI
	cTSCTot := cValToChar(nQt) + " título(s) selecionado(s)     Saldo inicial: " + fV(nSal) + "     Saldo a utilizar: " + fV(nUs) + ;
	           "     Baixa adicional: " + fV(nBx) + "     Saldo em aberto: " + fV(nAb)
	If ValType(oTSCTot) == "O"
		oTSCTot:Refresh()
	EndIf
Return Nil

/*/{Protheus.doc} F0192743
Validação e modo de edição das células das grades da TSC.
"O" valida a célula da etapa 2 (origens); "D" a da etapa 3 (destinos);
"WU"/"WM" liberam Saldo a utilizar / Tratamento só em título marcado (Tratamento só com diferença);
"WD" libera a linha de destino já incluída (a última linha vazia fica bloqueada até + Incluir).
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param cGrade, Character, "O", "D", "WU", "WM" ou "WD"
@return Logical
/*/
User Function F0192743(cGrade)
	Local cVar := ReadVar()
	Local lRet := .T.
	Local nL   := 0
	Local aL   := {}

	Do Case
	Case cGrade == "WU"
		Return oTSCOri:aCols[oTSCOri:nAt][OC_SEL] == "LBOK"
	Case cGrade == "WM"
		Return oTSCOri:aCols[oTSCOri:nAt][OC_SEL] == "LBOK" .And. oTSCOri:aCols[oTSCOri:nAt][OC_DISP] > 0
	Case cGrade == "WD"
		Return !Empty(oTSCDes:aCols[oTSCDes:nAt][DC_NUM])
	Case cGrade == "O"
		nL := oTSCOri:nAt
		aL := oTSCOri:aCols[nL]
		If cVar == "M->TSC_USAR"
			If aL[OC_SEL] <> "LBOK"
				Help(,,"F0192730",,"Marque o título (Sel.) antes de informar o saldo a utilizar.",1,0)
				Return .F.
			EndIf
			If M->TSC_USAR <= 0
				Help(,,"F0192730",,"Saldo a utilizar deve ser maior que zero.",1,0)
				Return .F.
			EndIf
			If M->TSC_USAR > aTSCSal[nL]
				Help(,,"F0192730",,"Saldo a utilizar maior que o saldo atual do título (" + fV(aTSCSal[nL]) + ").",1,0)
				Return .F.
			EndIf
			aL[OC_USAR] := M->TSC_USAR
			fCalcLin(aL, aTSCSal[nL])
		ElseIf cVar == "M->TSC_MOT"
			If aL[OC_SEL] <> "LBOK" .Or. aL[OC_DISP] == 0
				Help(,,"F0192730",,"Sem diferença entre o saldo e o saldo a utilizar: não há tratamento a escolher.",1,0)
				Return .F.
			EndIf
			If Empty(M->TSC_MOT)
				Help(,,"F0192730",,"Escolha Manter em aberto ou um motivo de baixa.",1,0)
				Return .F.
			EndIf
			aL[OC_MOT] := M->TSC_MOT
			fCalcLin(aL, aTSCSal[nL])
		EndIf
		oTSCOri:oBrowse:Refresh()
		fTotOri(oTSCOri:aCols)
	Otherwise
		lRet := fVldDes(cVar)
	EndCase
Return lRet

// Confere a etapa 2 e monta as origens:
// {rec, usar, motivo (vazio = manter em aberto), forma, saldo, título, nome, baixa adicional, em aberto, motivo na tela}
Static Function fOkOri(oGet, aOri)
	Local nI := 0
	Local aL := {}
	aOri := {}
	For nI := 1 To Len(oGet:aCols)
		aL := oGet:aCols[nI]
		If aL[OC_SEL] == "LBOK"
			If aL[OC_USAR] <= 0
				Help(,,"F0192730",,"Título " + AllTrim(aL[OC_TIT]) + ": informe o saldo a utilizar.",1,0)
				Return .F.
			EndIf
			aAdd(aOri, {aTSCRec[nI], aL[OC_USAR], Iif(aL[OC_MOT] == MOT_ABE, "   ", aL[OC_MOT]), aL[OC_FOR], aTSCSal[nI], ;
			            AllTrim(aL[OC_TIT]) + "/" + AllTrim(aL[OC_PT]), AllTrim(aL[OC_NOM]), aL[OC_BXA], aL[OC_ABE], aL[OC_MOT]})
		EndIf
	Next nI
	If Len(aOri) == 0
		Help(,,"F0192730",,"Marque ao menos um título de origem.",1,0)
		Return .F.
	EndIf
Return .T.

// ---------------------------------------------------------------- Etapa 3
Static Function fEtapa3(lCP, aOri, aDes, cHist)
	Local oDlg    := Nil
	Local oGet    := Nil
	Local aHead   := fHeadDes(lCP)
	Local aCols   := {}
	Local nRet    := 0
	Local aSize   := MsAdvSize()
	Local nW      := (aSize[5] / 2)
	Local nH      := (aSize[6] / 2)
	Local nBox    := 0
	Local cTit    := "Transferência de Saldos entre Carteiras - " + Iif(lCP, "Gerar CP", "Gerar CR") + " - Distribuição e Conferência"
	Local cHistG  := PadR(cHist, 80)
	Local aAlter  := {"TSC_FIL", "TSC_CF", "TSC_LJ", "TSC_NAT", "TSC_TIP", "TSC_VEN", "TSC_VAL"}
	Local nTotOri := 0
	Local nI      := 0
	Local cErro   := ""
	Local cMotTr  := U_F0192737(Iif(lCP, "FS_C019271", "FS_C019272"), @cErro)
	Local aMet    := {}
	Local oFont   := TFont():New("Arial", , -15, , .T.)

	If lCP
		aAdd(aAlter, "TSC_TPC")
	EndIf
	For nI := 1 To Len(aOri)
		nTotOri += aOri[nI][2]
	Next nI

	aCols := aClone(aDes)
	aAdd(aCols, fLinVazia(lCP))

	Private aTSCOrig := aOri
	Private nTSCSel  := nTotOri
	Private lTSCCP   := lCP
	Private aTSCSay  := {}
	Private oTSCDes  := Nil

	// indicadores do cabeçalho (MIT031 §5): {título, detalhar (0 = não; 1 participantes; 2 motivos; 3 em aberto)}
	aMet := {{"Títulos de origem", 0}, {"Saldo selecionado", 0}, {"Títulos de destino", 0}, ;
	         {Iif(lCP, "Distribuído por fornecedor", "Distribuído por cliente"), 1}, {"Baixa adicional por motivo", 2}, ;
	         {"Saldo mantido em aberto", 3}, {"A distribuir", 0}}
	nBox := Int((nW - 10) / Len(aMet))

	DEFINE MSDIALOG oDlg TITLE cTit FROM aSize[7], 0 TO aSize[6], aSize[5] OF oMainWnd PIXEL
		For nI := 1 To Len(aMet)
			fBoxMet(oDlg, oFont, 3, 5 + (nI - 1) * nBox, nBox - 4, aMet[nI][1], aMet[nI][2], aOri)
		Next nI

		@ 58, 5 SAY Iif(lCP, "CR -> CP   Títulos de destino - Contas a Pagar", "CP -> CR   Títulos de destino - Contas a Receber") + ;
		            ". Informe os dados e o valor de cada destino. A distribuição entre as origens é automática; o número definitivo é atribuído na gravação." ;
		            SIZE nW - 140, 10 OF oDlg PIXEL
		@ 55, nW - 130 BUTTON "+ Incluir" SIZE 60, 14 OF oDlg PIXEL ACTION fIncLin(oTSCDes, lCP)
		@ 55, nW - 65  BUTTON "Remover"   SIZE 60, 14 OF oDlg PIXEL ACTION fRemLin(oTSCDes, lCP)

		oGet := MsNewGetDados():New(72, 5, nH - 76, nW - 5, GD_UPDATE, "U_F0192744()", "AllwaysTrue", , ;
		                            aAlter, 0, 999, "U_F0192743('D')", "", "AllwaysFalse", oDlg, aHead, aCols)
		oTSCDes := oGet
		@ nH - 72, 5 SAY oTSCTot VAR cTSCTot SIZE nW - 10, 10 OF oDlg PIXEL

		@ nH - 58, 5   SAY "Histórico da baixa da transferência (opcional):" SIZE 130, 10 OF oDlg PIXEL
		@ nH - 59, 135 MSGET cHistG SIZE 300, 10 OF oDlg PIXEL
		@ nH - 44, 5   SAY "Motivo da transferência: " + AllTrim(cMotTr) + " - " + Iif(lCP, "FS_C019271", "FS_C019272") + " (somente leitura)." SIZE 300, 10 OF oDlg PIXEL

		@ nH - 28, nW - 255 BUTTON "< Origens" SIZE 55, 14 OF oDlg PIXEL ACTION (aDes := fColsDes(oGet), cHist := AllTrim(cHistG), nRet := 2, oDlg:End())
		@ nH - 28, nW - 195 BUTTON "Conferir e gerar transferência" SIZE 125, 14 OF oDlg PIXEL ;
		          ACTION Iif(fOkDes(oGet), (aDes := fColsDes(oGet), cHist := AllTrim(cHistG), nRet := 4, oDlg:End()), Nil)
		@ nH - 28, nW - 65  BUTTON "Fechar"    SIZE 55, 14 OF oDlg PIXEL ACTION (nRet := 0, oDlg:End())
		fTotDes(oGet:aCols)
	ACTIVATE MSDIALOG oDlg CENTERED
Return nRet

// Um indicador do cabeçalho: título, valor, legenda e, nos de composição, o botão Detalhar
Static Function fBoxMet(oDlg, oFont, nTop, nLeft, nLarg, cTit, nDet, aOri)
	Local oGrp := Nil
	Local oVal := Nil
	Local oSub := Nil
	@ nTop, nLeft GROUP oGrp TO nTop + 48, nLeft + nLarg PROMPT " " + cTit + " " OF oDlg PIXEL
	@ nTop + 11, nLeft + 4 SAY oVal PROMPT " " SIZE nLarg - 8, 12 OF oDlg PIXEL FONT oFont
	// sem o botão Detalhar o texto pode ocupar duas linhas (não corta em telas de 1366 px)
	@ nTop + 24, nLeft + 4 SAY oSub PROMPT " " SIZE nLarg - 8, Iif(nDet > 0, 10, 20) OF oDlg PIXEL
	If nDet > 0
		@ nTop + 34, nLeft + 4 BUTTON "Detalhar" SIZE 40, 11 OF oDlg PIXEL ACTION fDetalhe(nDet)
	EndIf
	aAdd(aTSCSay, {oVal, oSub})
Return Nil

Static Function fHeadDes(lCP)
	Local aH   := {}
	Local cW   := "U_F0192743('WD')"
	aAdd(aH, fCol("Prefixo"       , "TSC_PRE", "@!", TamSX3("E1_PREFIXO")[1], 0, "C", "", "V"))
	aAdd(aH, fCol("Número"        , "TSC_NUM", "@!", TamSX3("E1_NUM")[1], 0, "C", "", "V"))
	aAdd(aH, fCol("Filial destino", "TSC_FIL", "@!", Len(cFilAnt), 0, "C", "", "A", "SM0", cW))
	aAdd(aH, fCol(Iif(lCP, "Fornecedor", "Cliente"), "TSC_CF", "@!", TamSX3("E1_CLIENTE")[1], 0, "C", "", "A", Iif(lCP, "SA2", "SA1"), cW))
	aAdd(aH, fCol("Loja"          , "TSC_LJ" , "@!", TamSX3("E1_LOJA")[1], 0, "C", "", "A", "", cW))
	aAdd(aH, fCol("Razão Social / Nome Completo", "TSC_NOM", "@!", 40, 0, "C", "", "V"))
	aAdd(aH, fCol("CPF / CNPJ"    , "TSC_CGC", "@!", 18, 0, "C", "", "V"))
	aAdd(aH, fCol("Natureza"      , "TSC_NAT", "@!", TamSX3("ED_CODIGO")[1], 0, "C", "", "A", "SED", cW))
	aAdd(aH, fCol("Tipo título"   , "TSC_TIP", "@!", TamSX3("E1_TIPO")[1], 0, "C", "", "A", "05", cW))
	aAdd(aH, fCol("Tipo CAOA"     , "TSC_TPC", "@!", 3, 0, "C", "", Iif(lCP, "A", "V"), Iif(lCP, "ZE8", ""), cW))
	aAdd(aH, fCol("Vencimento"    , "TSC_VEN", "", 8, 0, "D", "", "A", "", cW))
	aAdd(aH, fCol("Saldo a distribuir (R$)", "TSC_VAL", "@E 9,999,999,999.99", 16, 2, "N", "", "A", "", cW))
Return aH

// Última linha: vazia e bloqueada até + Incluir
Static Function fLinVazia(lCP)
Return {Space(TamSX3("E1_PREFIXO")[1]), Space(TamSX3("E1_NUM")[1]), Space(Len(cFilAnt)), Space(TamSX3("E1_CLIENTE")[1]), ;
        Space(TamSX3("E1_LOJA")[1]), Space(40), Space(18), Space(TamSX3("ED_CODIGO")[1]), Space(TamSX3("E1_TIPO")[1]), Space(3), ;
        CToD(""), 0, .F.}

// + Incluir: habilita a linha vazia com prefixo, número provisório e sugestões, e abre nova linha vazia
Static Function fIncLin(oGet, lCP)
	Local aC   := oGet:aCols
	Local nL   := Len(aC)
	Local nRes := nTSCSel
	Local nI   := 0
	Local cTpc := ""
	For nI := 1 To nL - 1
		nRes -= aC[nI][DC_VAL]
	Next nI
	If lCP .And. Len(aTSCOrig) > 0
		cTpc := fTpCaoa(aTSCOrig[1][4])
	EndIf
	aC[nL][DC_PRE] := PadR(Iif(lCP, "GCP", "GCR"), TamSX3("E1_PREFIXO")[1])
	aC[nL][DC_NUM] := PadR(U_F0192741(lCP, nL), TamSX3("E1_NUM")[1])
	aC[nL][DC_FIL] := cFilAnt
	aC[nL][DC_NAT] := PadR(SuperGetMV(Iif(lCP, "ES_NATCP", "ES_NATCR"), .F., ""), TamSX3("ED_CODIGO")[1])
	aC[nL][DC_TIP] := PadR(SuperGetMV(Iif(lCP, "FS_TSCTCP", "FS_TSCTCR"), .F., Iif(lCP, "DP", "NCC")), TamSX3("E1_TIPO")[1])
	aC[nL][DC_TPC] := PadR(cTpc, 3)
	aC[nL][DC_VEN] := dDataBase
	aC[nL][DC_VAL] := Max(0, Round(nRes, 2))
	aAdd(aC, fLinVazia(lCP))
	fPosLin(oGet, aC)
	fTotDes(oGet:aCols)
Return Nil

// Recarrega a grade a partir da primeira linha, com todas as linhas visíveis. Posicionar direto na linha nova faz o
// WebApp rolar a grade e esconder as linhas de cima; o usuário clica na linha que quer editar.
Static Function fPosLin(oGet, aC)
	oGet:SetArray(aC)
	oGet:oBrowse:GoTop()
	oGet:nAt := oGet:oBrowse:nAt := 1
	oGet:oBrowse:Refresh()
Return Nil

// Remover: exclui a linha de destino posicionada (a linha vazia não sai) e renumera os provisórios
Static Function fRemLin(oGet, lCP)
	Local aC := oGet:aCols
	Local nL := oGet:nAt
	Local nI := 0
	If nL < 1 .Or. nL >= Len(aC) .Or. Empty(aC[nL][DC_NUM])
		Help(,,"F0192730",,"Posicione na linha de destino que deseja remover.",1,0)
		Return Nil
	EndIf
	aDel(aC, nL)
	aSize(aC, Len(aC) - 1)
	For nI := 1 To Len(aC) - 1
		aC[nI][DC_NUM] := PadR(U_F0192741(lCP, nI), TamSX3("E1_NUM")[1])
	Next nI
	fPosLin(oGet, aC)
	fTotDes(oGet:aCols)
Return Nil

// Tipo CAOA sugerido pela forma da origem (ES_TPCAOA: {{"ACS","TP"},...})
Static Function fTpCaoa(cForma)
	Local cPar := AllTrim(SuperGetMV("ES_TPCAOA", .F., ""))
	Local aPar := {}
	Local nPos := 0
	If Empty(cPar)
		Return ""
	EndIf
	aPar := &(cPar)
	If ValType(aPar) == "A"
		nPos := aScan(aPar, {|x| AllTrim(x[1]) == AllTrim(cForma)})
	EndIf
Return Iif(nPos > 0, aPar[nPos][2], "")

// Validação de campo da grade de destinos
Static Function fVldDes(cVar)
	Local nL    := oTSCDes:nAt
	Local aC    := oTSCDes:aCols
	Local cCF   := ""
	Local cLj   := ""
	Local cNome := ""
	Local cCGC  := ""

	If Empty(aC[nL][DC_NUM])
		Help(,,"F0192730",,"Use + Incluir para abrir uma nova linha de destino.",1,0)
		Return .F.
	EndIf
	If cVar == "M->TSC_FIL"
		If aScan(U_F0192740(), {|x| x[1] == M->TSC_FIL}) == 0
			Help(,,"F0192730",,"Filial não autorizada ou de outra empresa.",1,0)
			Return .F.
		EndIf
	ElseIf cVar $ "M->TSC_CF|M->TSC_LJ"
		cCF := Iif(cVar == "M->TSC_CF", M->TSC_CF, aC[nL][DC_CF])
		cLj := Iif(cVar == "M->TSC_LJ", M->TSC_LJ, aC[nL][DC_LJ])
		If lTSCCP
			If Empty(cLj)
				SA2->(DbSetOrder(1))
				If SA2->(DbSeek(xFilial("SA2") + cCF))
					cLj := SA2->A2_LOJA
					aC[nL][DC_LJ] := cLj
				EndIf
			EndIf
			cNome := Posicione("SA2", 1, xFilial("SA2") + cCF + cLj, "A2_NOME")
			cCGC  := Posicione("SA2", 1, xFilial("SA2") + cCF + cLj, "A2_CGC")
		Else
			If Empty(cLj)
				SA1->(DbSetOrder(1))
				If SA1->(DbSeek(xFilial("SA1") + cCF))
					cLj := SA1->A1_LOJA
					aC[nL][DC_LJ] := cLj
				EndIf
			EndIf
			cNome := Posicione("SA1", 1, xFilial("SA1") + cCF + cLj, "A1_NOME")
			cCGC  := Posicione("SA1", 1, xFilial("SA1") + cCF + cLj, "A1_CGC")
		EndIf
		If !Empty(cCF) .And. !Empty(cLj) .And. Empty(cNome)
			Help(,,"F0192730",,Iif(lTSCCP, "Fornecedor", "Cliente") + " não cadastrado.",1,0)
			Return .F.
		EndIf
		// razão social / nome e CPF/CNPJ vêm do cadastro e não são editáveis
		aC[nL][DC_NOM] := PadR(AllTrim(cNome), 40)
		aC[nL][DC_CGC] := PadR(Iif(Empty(cCGC), "", AllTrim(Transform(cCGC, Iif(Len(AllTrim(cCGC)) > 11, "@R 99.999.999/9999-99", "@R 999.999.999-99")))), 18)
	ElseIf cVar == "M->TSC_NAT"
		If !Empty(M->TSC_NAT) .And. Empty(Posicione("SED", 1, xFilial("SED") + M->TSC_NAT, "ED_CODIGO"))
			Help(,,"F0192730",,"Natureza não cadastrada.",1,0)
			Return .F.
		EndIf
	ElseIf cVar == "M->TSC_VEN"
		If M->TSC_VEN < dDataBase
			Help(,,"F0192730",,"Vencimento anterior à data-base.",1,0)
			Return .F.
		EndIf
	ElseIf cVar == "M->TSC_VAL"
		If M->TSC_VAL <= 0
			Help(,,"F0192730",,"Valor deve ser maior que zero.",1,0)
			Return .F.
		EndIf
		aC[nL][DC_VAL] := M->TSC_VAL
	EndIf
	fTotDes(aC)
	oTSCDes:oBrowse:Refresh()
Return .T.

/*/{Protheus.doc} F0192744
Validação de linha da grade de destinos da TSC (a última linha, vazia, não é validada).
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@return Logical
/*/
User Function F0192744()
	// Só atualiza os indicadores: a linha pode ficar incompleta enquanto o usuário inclui e preenche os destinos
	// (o + Incluir troca a linha da grade e não pode cobrar fornecedor/loja de uma linha que acabou de nascer).
	// Os campos obrigatórios de cada destino são conferidos em "Conferir e gerar transferência" (fOkDes).
	fTotDes(oTSCDes:aCols)
Return .T.

// Indicadores do cabeçalho e total dos destinos no rodapé da grade
Static Function fTotDes(aC)
	Local nI   := 0
	Local nD   := 0
	Local nQt  := 0
	Local nSal := 0
	Local nBx  := 0
	Local nAb  := 0
	Local nDif := 0
	Local aV   := {}
	For nI := 1 To Len(aC)
		If !Empty(aC[nI][DC_NUM])
			nD += aC[nI][DC_VAL]
			nQt++
		EndIf
	Next nI
	For nI := 1 To Len(aTSCOrig)
		nSal += aTSCOrig[nI][5]
		nBx  += aTSCOrig[nI][8]
		nAb  += aTSCOrig[nI][9]
	Next nI
	nDif := Round(nTSCSel - nD, 2)
	aV := {{cValToChar(Len(aTSCOrig)), "Saldo inicial: " + fV(nSal)}, ;
	       {fV(nTSCSel), "Disponível para transferir"}, ;
	       {cValToChar(nQt), cValToChar(nQt) + " linha(s) cadastrada(s)"}, ;
	       {fV(nD), "Informado nos destinos"}, ;
	       {fV(nBx), "Motivos adicionais"}, ;
	       {fV(nAb), "Previsto nas origens"}, ;
	       {fV(nDif), Iif(nDif < 0, "Excedente: reduza os destinos", Iif(nDif == 0, "Distribuição conciliada", "Ainda não destinado"))}}
	For nI := 1 To Min(Len(aV), Len(aTSCSay))
		aTSCSay[nI][1]:SetText(aV[nI][1])
		aTSCSay[nI][2]:SetText(aV[nI][2])
	Next nI
	cTSCTot := "Total dos títulos de destino: " + fV(nD) + "     A distribuir: " + fV(nDif) + ;
	           Iif(nDif == 0 .And. nQt > 0, "     (distribuição conciliada)", "")
	If ValType(oTSCTot) == "O"
		oTSCTot:Refresh()
	EndIf
Return Nil

// Detalhar: 1 participantes, 2 motivos da baixa adicional, 3 origens com saldo mantido em aberto
Static Function fDetalhe(nTipo)
	Local oDlg  := Nil
	Local oBrw  := Nil
	Local aLin  := {}
	Local aCab  := {}
	Local aC    := oTSCDes:aCols
	Local nI    := 0
	Local nPos  := 0
	Local cTit  := ""
	Local cMot  := ""

	Do Case
	Case nTipo == 1
		cTit := Iif(lTSCCP, "Distribuído por fornecedor", "Distribuído por cliente")
		aCab := {Iif(lTSCCP, "Fornecedor / loja - nome", "Cliente / loja - nome"), "Títulos", "Valor"}
		For nI := 1 To Len(aC)
			If !Empty(aC[nI][DC_NUM]) .And. aC[nI][DC_VAL] > 0
				nPos := aScan(aLin, {|x| x[4] == aC[nI][DC_CF] + aC[nI][DC_LJ]})
				If nPos == 0
					aAdd(aLin, {AllTrim(aC[nI][DC_CF]) + "/" + AllTrim(aC[nI][DC_LJ]) + " - " + AllTrim(aC[nI][DC_NOM]), 0, 0, aC[nI][DC_CF] + aC[nI][DC_LJ]})
					nPos := Len(aLin)
				EndIf
				aLin[nPos][2] := aLin[nPos][2] + 1
				aLin[nPos][3] := aLin[nPos][3] + aC[nI][DC_VAL]
			EndIf
		Next nI
	Case nTipo == 2
		cTit := "Baixa adicional por motivo"
		aCab := {"Motivo", "Origens", "Valor"}
		For nI := 1 To Len(aTSCOrig)
			If aTSCOrig[nI][8] > 0
				cMot := AllTrim(aTSCOrig[nI][3])
				nPos := aScan(aLin, {|x| x[4] == cMot})
				If nPos == 0
					aAdd(aLin, {cMot + " - " + AllTrim(Posicione("F7G", 1, xFilial("F7G") + aTSCOrig[nI][3], "F7G_DESCRI")), 0, 0, cMot})
					nPos := Len(aLin)
				EndIf
				aLin[nPos][2] := aLin[nPos][2] + 1
				aLin[nPos][3] := aLin[nPos][3] + aTSCOrig[nI][8]
			EndIf
		Next nI
	Otherwise
		cTit := "Saldo mantido em aberto"
		aCab := {"Título de origem - nome", "", "Valor"}
		For nI := 1 To Len(aTSCOrig)
			If aTSCOrig[nI][9] > 0
				aAdd(aLin, {aTSCOrig[nI][6] + " - " + aTSCOrig[nI][7], "", aTSCOrig[nI][9], ""})
			EndIf
		Next nI
	EndCase
	If Len(aLin) == 0
		aAdd(aLin, {Iif(nTipo == 1, "Nenhum valor informado.", Iif(nTipo == 2, "Nenhuma baixa adicional.", "Nenhum saldo previsto em aberto.")), "", 0, ""})
	EndIf

	DEFINE MSDIALOG oDlg TITLE "Detalhar - " + cTit FROM 0, 0 TO 330, 620 OF oMainWnd PIXEL
		oBrw := TWBrowse():New(5, 5, 300, 130, , aCab, {200, 35, 60}, oDlg, , , , , , , , , , , , .F., , .T., , .F.)
		oBrw:SetArray(aLin)
		oBrw:bLine := {|| {aLin[oBrw:nAt][1], cValToChar(aLin[oBrw:nAt][2]), Transform(aLin[oBrw:nAt][3], "@E 9,999,999,999.99")}}
		@ 145, 255 BUTTON "Fechar" SIZE 50, 14 OF oDlg PIXEL ACTION oDlg:End()
	ACTIVATE MSDIALOG oDlg CENTERED
Return Nil

Static Function fOkDes(oGet)
	Local nI := 0
	Local nD := 0
	Local nQ := 0
	Local aL := {}
	For nI := 1 To Len(oGet:aCols)
		aL := oGet:aCols[nI]
		If !Empty(aL[DC_NUM])
			If Empty(aL[DC_CF]) .Or. Empty(aL[DC_LJ]) .Or. Empty(aL[DC_NAT]) .Or. Empty(aL[DC_TIP]) .Or. Empty(aL[DC_VEN]) .Or. aL[DC_VAL] <= 0
				Help(,,"F0192730",,"Destino " + cValToChar(nI) + " incompleto: fornecedor/cliente, loja, natureza, tipo, vencimento e valor são obrigatórios.",1,0)
				Return .F.
			EndIf
			nD += aL[DC_VAL]
			nQ++
		EndIf
	Next nI
	If nQ == 0
		Help(,,"F0192730",,"Inclua ao menos um título de destino (+ Incluir).",1,0)
		Return .F.
	EndIf
	If Round(nTSCSel - nD, 2) <> 0
		Help(,,"F0192730",,"A distribuir diferente de zero (" + fV(nTSCSel - nD) + "). Não é permitida sobra nem excesso.",1,0)
		Return .F.
	EndIf
Return .T.

// Destinos incluídos (sem a linha vazia)
Static Function fColsDes(oGet)
	Local aRet := {}
	aEval(oGet:aCols, {|x| Iif(!Empty(x[DC_NUM]), aAdd(aRet, aClone(x)), Nil)})
Return aRet

// ---------------------------------------------------------------- Conferência e gravação
// Resumo da MIT031 §7: somente totais; os detalhes ficam nas etapas anteriores e na rastreabilidade
Static Function fEtapa4(lCP, aOri, aDes, cHist)
	Local oOper  := fMontaOper(lCP, aOri, aDes, cHist, .T.)
	Local oSim   := Nil
	Local oRes   := Nil
	Local oDlg   := Nil
	Local oFont  := TFont():New("Arial", , -12, , .T.)
	Local nRet   := 3
	Local nI     := 0
	Local nSal   := 0
	Local nUse   := 0
	Local nDes   := 0
	Local nTrf   := 0
	Local nBxa   := 0
	Local nAbe   := 0
	Local aRes   := {}
	Local nLin   := 0
	Local cMsg   := ""

	MsgRun("Conferindo...", "TSC", {|| oSim := U_F0192731(oOper)})
	If !oSim["ok"]
		Help(,,"F0192730",,oSim["msg"],1,0)
		Return 3
	EndIf
	For nI := 1 To Len(aOri)
		nSal += aOri[nI][5]
		nUse += aOri[nI][2]
		nAbe += aOri[nI][9]
	Next nI
	For nI := 1 To Len(aDes)
		nDes += aDes[nI][DC_VAL]
	Next nI
	For nI := 1 To Len(oSim["pernas"])
		If oSim["pernas"][nI]["tpmov"] == "T"
			nTrf += oSim["pernas"][nI]["valor"]
		Else
			nBxa += oSim["pernas"][nI]["valor"]
		EndIf
	Next nI

	aRes := {{"Modalidade", Iif(lCP, "Gerar CP - Contas A Pagar", "Gerar CR - Contas A Receber")}, ;
	         {"Títulos de origem", cValToChar(Len(aOri))}, ;
	         {"Títulos de destino", cValToChar(Len(aDes))}, ;
	         {"Saldo total das origens", fV(nSal)}, ;
	         {"Saldo selecionado", fV(nUse)}, ;
	         {"Valor previsto nos destinos", fV(nDes)}, ;
	         {"Valor transferido", fV(nTrf)}, ;
	         {"Baixa residual", fV(nBxa)}, ;
	         {"Saldo não distribuído", fV(Round(nUse - nTrf, 2))}}

	DEFINE MSDIALOG oDlg TITLE "Conferência da transferência" FROM 0, 0 TO 460, 520 OF oMainWnd PIXEL
		nLin := 10
		For nI := 1 To Len(aRes)
			fLinRes(oDlg, nLin, aRes[nI][1], aRes[nI][2], Nil)
			nLin += 14
		Next nI
		@ nLin + 2, 10 SAY Replicate("_", 120) SIZE 240, 8 OF oDlg PIXEL
		nLin += 16
		fLinRes(oDlg, nLin, "Total baixado", fV(Round(nTrf + nBxa, 2)), oFont)
		nLin += 16
		fLinRes(oDlg, nLin, "Total em aberto", fV(nAbe), oFont)
		@ 200, 140 BUTTON "Voltar"    SIZE 50, 14 OF oDlg PIXEL ACTION (nRet := 3, oDlg:End())
		@ 200, 195 BUTTON "Confirmar" SIZE 50, 14 OF oDlg PIXEL ACTION (nRet := 9, oDlg:End())
	ACTIVATE MSDIALOG oDlg CENTERED

	If nRet <> 9
		Return 3
	EndIf

	// a gravação revalida saldos, permissões e cadastros antes de efetivar
	oOper["simular"] := .F.
	MsgRun("Gravando a transferência...", "TSC", {|| oRes := U_F0192731(oOper)})
	If !oRes["ok"]
		Help(,,"F0192730",,oRes["msg"],1,0)
		Return 3
	EndIf
	cMsg := oRes["msg"] + CRLF + CRLF + "Títulos gerados:" + CRLF
	For nI := 1 To Len(oRes["destinos"])
		cMsg += oRes["destinos"][nI]["chave"] + " - " + oRes["destinos"][nI]["clifor"] + " - " + fV(oRes["destinos"][nI]["valor"]) + CRLF
	Next nI
	FWAlertSuccess(cMsg, "Transferência " + oRes["id"])
Return 0

Static Function fLinRes(oDlg, nLin, cRot, cVal, oFont)
	// fonte explícita também nas linhas comuns: com a fonte padrão o WebApp cortava o último dígito do valor
	If oFont == Nil
		oFont := TFont():New("Arial", , -11, , .F.)
	EndIf
	@ nLin, 10  SAY cRot SIZE 130, 12 OF oDlg PIXEL FONT oFont
	// espaços não separáveis no fim: o WebApp cortava o último caractere do texto alinhado à direita
	@ nLin, 140 SAY cVal + Chr(160) + Chr(160) SIZE 105, 12 OF oDlg PIXEL RIGHT FONT oFont
Return Nil

Static Function fMontaOper(lCP, aOri, aDes, cHist, lSim)
	Local oOper := JsonObject():New()
	Local aO    := {}
	Local aD    := {}
	Local oItem := Nil
	Local nI    := 0
	oOper["modal"]   := Iif(lCP, "P", "R")
	oOper["hist"]    := cHist
	oOper["simular"] := lSim
	For nI := 1 To Len(aOri)
		oItem := JsonObject():New()
		oItem["rec"]    := aOri[nI][1]
		oItem["usar"]   := aOri[nI][2]
		oItem["motivo"] := AllTrim(aOri[nI][3])
		aAdd(aO, oItem)
	Next nI
	For nI := 1 To Len(aDes)
		oItem := JsonObject():New()
		oItem["filial"]   := aDes[nI][DC_FIL]
		oItem["clifor"]   := aDes[nI][DC_CF]
		oItem["loja"]     := aDes[nI][DC_LJ]
		oItem["natureza"] := aDes[nI][DC_NAT]
		oItem["tipo"]     := aDes[nI][DC_TIP]
		oItem["tpcaoa"]   := AllTrim(aDes[nI][DC_TPC])
		oItem["vencto"]   := DToS(aDes[nI][DC_VEN])
		oItem["valor"]    := aDes[nI][DC_VAL]
		aAdd(aD, oItem)
	Next nI
	oOper["origens"]  := aO
	oOper["destinos"] := aD
Return oOper

Static Function fMV(cVar)
Return AllTrim(SuperGetMV(cVar, .F., ""))

Static Function fV(nVal)
Return "R$ " + AllTrim(Transform(nVal, "@E 9,999,999,999,999.99"))
