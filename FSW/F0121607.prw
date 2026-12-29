#include "totvs.ch"
#include "protheus.ch"
#include "fwbrowse.ch"

Static oBrw := Nil
Static oTmp := Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121607
Monitor analitico EIC03 - Consulta do Log (MIT). Janela de filtros e,
em seguida, browse com o rastro da P55. Por padrao mostra somente as
acoes do monitor (P55_OPERAC = 9), com status Sucesso/Falha e o log da
falha; o filtro "Mostrar" permite ver todo o rastro. Somente as opcoes
Visualizar e Sair ficam disponiveis.

@type function
@author Pedro Henrique
@since 27/10/2026
@version 3.0.0
@return nil
@history 08/11/2026; Joni; Consulta do log conforme a MIT: filtros e colunas da MIT, status e log das falhas, somente acoes por padrao, Visualizar sem RecNo.
@history 08/11/2026; Joni; Filtro: PO/PI, Embarque e Invoice em uma linha (separados por ;) para a janela caber na tela.
@history 10/11/2026; Joni; Origem do a receber pelo P55_DSCOPE (Repatriamento ou EIC09 Claim, Garantia, Reembolso).
/*/
//-------------------------------------------------------------------
User Function F0121607()
	Local aFilt := {}
	Local nQtd := 0
	Local aSize := {}
	Local oDlg
	Local oPanAct
	Local oPanDad
	Local nCol := 0
	Local oFWLayer

	aFilt := F21607Flt()
	If aFilt == NIL
		Return NIL
	EndIf

	nQtd := F21607Car(aFilt)
	If nQtd <= 0
		F21607Fim()
		MsgInfo("Nenhum registro encontrado.", "EIC03")
		Return NIL
	EndIf

	aSize := FWGetDialogSize(oMainWnd)
	oDlg := MSDialog():New(aSize[1], aSize[2], aSize[3], aSize[4], "Consulta do Log - EIC03", , , , nOr(WS_VISIBLE, WS_POPUP), , , , , .T., , , , .F.)

	oFWLayer := FWLayer():New()
	oFWLayer:Init( oDlg, .F., .T. )
	oFWLayer:AddLine( 'UP', 15, .T. )
	oFWLayer:AddLine( 'DOWN', 85, .T. )

	oPanAct := oFWLayer:GetlinePanel( 'UP' )
	oPanDad := oFWLayer:GetlinePanel( 'DOWN' )

	// somente consulta: Visualizar e Legenda; o Sair e o Fechar da barra (sem botao Confirmar)
	nCol := 6
	TButton():New(8, nCol, "Visualizar", oPanAct, {|| F21607Vis()}, 55, 14, , , .F., .T., .F., , .F., , , .F.)
	nCol += 60
	TButton():New(8, nCol, "Legenda", oPanAct, {|| F21607Leg()}, 55, 14, , , .F., .T., .F., , .F., , , .F.)

	F21607BR(oPanDad)
	oDlg:Activate(, , , , , , EnchoiceBar(oDlg, {||}, {|| oDlg:End()}, , , , , , , .F., .F.))
	F21607Fim()

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Flt
Filtro da Consulta do Log (MIT). Campo vazio nao filtra.
Cancelar devolve NIL.

Posicoes do retorno:
 1 data da acao de, 2 data da acao ate, 3 usuario, 4 acao (vazio = todas),
 5 banco, 6 titulo, 7 prefixo, 8 parcela, 9 tipo, 10 fornecedor, 11 loja,
 12 .T. = somente acoes do monitor, 13 PO/PI, 14 embarque, 15 invoice.

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 3.0.0
@return array, quinze posicoes ou NIL
/*/
//-------------------------------------------------------------------
Static Function F21607Flt()
	Local aPergs := {}
	Local aRet := {}
	Local aFilt := {}
	Local aAcoes := {}
	Local aMostra := {}
	Local aTms := {}
	Local cAcao := ""
	Local nI := 0
	Local dVazio := CToD("")

	aAcoes := {"Todas", "Bloquear", "Desbloquear", "Chavear", "Deschavear", "Trocar banco"}
	aMostra := {"Somente acoes do monitor", "Todo o rastro"}
	aTms := F21607Tms()

	aAdd(aPergs, {1, "Data da acao de", dVazio, "", ".T.", "", ".T.", 50, .F.})
	aAdd(aPergs, {1, "Data da acao ate", dVazio, "", ".T.", "", ".T.", 50, .F.})
	aAdd(aPergs, {1, "Usuario", Space(30), "", ".T.", "", ".T.", 80, .F.})
	aAdd(aPergs, {2, "Acao", 1, aAcoes, 80, ".T.", .F.})
	aAdd(aPergs, {1, "Banco", Space(3), "@!", ".T.", "SA6", ".T.", 30, .F.})
	aAdd(aPergs, {1, "Titulo", Space(aTms[2]), "@!", ".T.", "", ".T.", 50, .F.})
	aAdd(aPergs, {1, "Prefixo", Space(3), "@!", ".T.", "", ".T.", 30, .F.})
	aAdd(aPergs, {1, "Parcela", Space(aTms[3]), "@!", ".T.", "", ".T.", 30, .F.})
	aAdd(aPergs, {1, "Tipo", Space(3), "@!", ".T.", "", ".T.", 30, .F.})
	aAdd(aPergs, {1, "Fornecedor", Space(aTms[4]), "@!", ".T.", "SA2", ".T.", 50, .F.})
	aAdd(aPergs, {1, "Loja", Space(aTms[5]), "@!", ".T.", "", ".T.", 30, .F.})
	aAdd(aPergs, {2, "Mostrar", 1, aMostra, 100, ".T.", .F.})
	// uma linha so (varios valores separados por ;): com tres campos de varias linhas a janela
	// passava da altura da tela e o Ok ficava cortado (teste de 08/11/2026)
	aAdd(aPergs, {1, "PO/PI (separe por ;)", Space(150), "@!", ".T.", "", ".T.", 120, .F.})
	aAdd(aPergs, {1, "Embarque (separe por ;)", Space(150), "@!", ".T.", "", ".T.", 120, .F.})
	aAdd(aPergs, {1, "Invoice (separe por ;)", Space(150), "@!", ".T.", "", ".T.", 120, .F.})

	If !ParamBox(aPergs, "Filtro - Consulta do Log", @aRet, , , .T., 0, 0, , , .F., .F.)
		Return NIL
	EndIf

	aFilt := {dVazio, dVazio, "", "", "", "", "", "", "", "", "", .T., "", "", ""}
	If Len(aRet) >= 15
		aFilt[1] := F21607Dt(aRet[1])
		aFilt[2] := F21607Dt(aRet[2])
		aFilt[3] := Upper(AllTrim(cValToChar(aRet[3])))
		cAcao := F21607Cbo(aRet[4], aAcoes)
		aFilt[4] := IIf(cAcao == "Todas", "", Upper(cAcao))
		For nI := 5 To 11
			aFilt[nI] := Upper(AllTrim(cValToChar(aRet[nI])))
		Next nI
		aFilt[12] := !(F21607Cbo(aRet[12], aMostra) == "Todo o rastro")
		aFilt[13] := Upper(cValToChar(aRet[13]))
		aFilt[14] := Upper(cValToChar(aRet[14]))
		aFilt[15] := Upper(cValToChar(aRet[15]))
	EndIf

Return aFilt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Cbo
Normaliza o retorno de combo do ParamBox: numero da opcao (quando o
usuario nao mexe) ou texto da opcao escolhida.

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param xVal, variant, retorno do ParamBox
@param aOpc, array, opcoes do combo
@return character, texto da opcao (primeira opcao quando nao reconhece)
/*/
//-------------------------------------------------------------------
Static Function F21607Cbo(xVal, aOpc)
	Local cRet := ""
	Local nPos := 0

	Default aOpc := {}

	If ValType(xVal) == "N"
		nPos := xVal
	ElseIf ValType(xVal) == "C"
		cRet := AllTrim(xVal)
		If Len(cRet) == 1 .And. IsDigit(cRet)
			nPos := Val(cRet)
			cRet := ""
		EndIf
	EndIf

	If nPos >= 1 .And. nPos <= Len(aOpc)
		cRet := aOpc[nPos]
	EndIf
	If Empty(cRet) .And. Len(aOpc) > 0
		cRet := aOpc[1]
	EndIf

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Tam
Tamanho do campo no dicionario, com valor padrao se nao achar.

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param cCampo, character, nome do campo
@param nPad, numeric, tamanho padrao
@return numeric
/*/
//-------------------------------------------------------------------
Static Function F21607Tam(cCampo, nPad)
	Local aTam := {}
	Local nRet := 0

	Default nPad := 1

	nRet := nPad
	aTam := TamSX3(cCampo)
	If ValType(aTam) == "A" .And. Len(aTam) > 0 .And. ValType(aTam[1]) == "N" .And. aTam[1] > 0
		nRet := aTam[1]
	EndIf

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Tms
Tamanhos das colunas variaveis da grade (mesmos no filtro, na
temporaria e no SELECT).

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@return array, {filial, titulo, parcela, fornecedor, loja}
/*/
//-------------------------------------------------------------------
Static Function F21607Tms()
	Local nFil := 0

	nFil := FWSizeFilial()
	If ValType(nFil) <> "N" .Or. nFil <= 0
		nFil := F21607Tam("P55_FILORI", 8)
	EndIf

Return {nFil, F21607Tam("P55_NUMSE2", 9), Max(F21607Tam("P55_WBPARC", 2), F21607Tam("E1_PARCELA", 2)), F21607Tam("P55_FORN", 6), F21607Tam("P55_LOJA", 2)}

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Txt
Texto do filtro pronto para literal SQL (maiusculo, sem espacos nas
pontas e com aspas dobradas).

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param cTxt, character, texto digitado
@return character
/*/
//-------------------------------------------------------------------
Static Function F21607Txt(cTxt)
	Default cTxt := ""
Return StrTran(Upper(AllTrim(cValToChar(cTxt))), "'", "''")

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Dt
Normaliza o retorno de data do ParamBox.

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 1.0.0
@param xVal, variant, data ou caractere
@return date
/*/
//-------------------------------------------------------------------
Static Function F21607Dt(xVal)
	Local dRet := CToD("")

	If ValType(xVal) == "D"
		dRet := xVal
	ElseIf ValType(xVal) == "C"
		dRet := CToD(AllTrim(xVal))
	EndIf

Return dRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607In
Monta lista IN a partir de valores separados por virgula, ponto e virgula ou quebra de linha.

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 1.0.0
@param cLista, character, Valores separados por , ; ou CRLF
@return character, ('A','B') ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21607In(cLista)
	Local aItens := {}
	Local cNorm := ""
	Local cItem := ""
	Local nI := 0

	Default cLista := ""

	cNorm := cValToChar(cLista)
	cNorm := StrTran(cNorm, Chr(13) + Chr(10), ";")
	cNorm := StrTran(cNorm, Chr(13), ";")
	cNorm := StrTran(cNorm, Chr(10), ";")
	cNorm := StrTran(cNorm, ",", ";")
	aItens := StrTokArr(cNorm, ";")
	cNorm := ""

	For nI := 1 To Len(aItens)
		cItem := StrTran(Upper(AllTrim(aItens[nI])), "'", "''")
		If !Empty(cItem)
			If !Empty(cNorm)
				cNorm += ";"
			EndIf
			cNorm += cItem
		EndIf
	Next nI

	If Empty(cNorm)
		Return ""
	EndIf

Return FormatIn(cNorm, ";")

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Car
Cria a temporaria E3LOG e carrega via INSERT SELECT. O campo ORDEM
(indice 01) deixa a grade em data e hora decrescentes.

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 3.0.0
@param aFilt, array, filtros
@return numeric, quantidade
/*/
//-------------------------------------------------------------------
Static Function F21607Car(aFilt)
	Local nQtd := 0
	Local cQuery := ""
	Local aStru := {}
	Local aTms := {}
	Local lNova := .F.

	Default aFilt := {}

	lNova := ValType(oTmp) <> "O"
	If lNova
		aTms := F21607Tms()
		aStru := { ;
			{"DTACAO", "D", 8, 0}, ;
			{"HORA", "C", 8, 0}, ;
			{"NOMUSR", "C", 50, 0}, ;
			{"ACAO", "C", 50, 0}, ;
			{"SITUAC", "C", 7, 0}, ;
			{"BANCO", "C", 3, 0}, ;
			{"MOTIVO", "C", 200, 0}, ;
			{"LOGACA", "C", 200, 0}, ;
			{"FILORI", "C", aTms[1], 0}, ;
			{"NUMERO", "C", aTms[2], 0}, ;
			{"PREFIX", "C", 3, 0}, ;
			{"PARCEL", "C", aTms[3], 0}, ;
			{"TIPO", "C", 3, 0}, ;
			{"FORNEC", "C", aTms[4], 0}, ;
			{"LOJA", "C", aTms[5], 0}, ;
			{"ORIGEM", "C", 30, 0}, ;
			{"POPI", "C", 30, 0}, ;
			{"EMBARQ", "C", 30, 0}, ;
			{"INVOIC", "C", 30, 0}, ;
			{"OPERAC", "C", 2, 0}, ;
			{"RECP55", "N", 10, 0}, ;
			{"ORDEM", "N", 10, 0} }
		If Select("E3LOG") > 0
			E3LOG->(dbCloseArea())
		EndIf
		Begin Sequence
			oTmp := FWTemporaryTable():New("E3LOG")
			oTmp:SetFields(aStru)
			oTmp:AddIndex("01", {"ORDEM"})
			oTmp:Create()
		Recover
			oTmp := Nil
		End Sequence
		If ValType(oTmp) <> "O" .Or. Select("E3LOG") == 0
			Return 0
		EndIf
	EndIf

	FWMsgRun(, {|oSay| CursorWait(), cQuery := F21607Qry(aFilt), nQtd := F21607Ins(cQuery, oSay), CursorArrow()}, "Aguarde...", "Atualizando Dados no Browser")

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Qry
SELECT da grade E3LOG. Mesmos joins do monitor para PO/PI, embarque,
invoice e prefixo, sem filtrar P55_ATIVO (as falhas gravam 'N').

Duas camadas: a interna (B) le a P55 e o memo P55_OBSERV; a externa
separa Acao, Status, Motivo e Log:
- falha: P55_DSCACA "<acao> - Falha" e P55_OBSERV "<motivo> | Falha: <mensagem>";
- motivo: P55_OBSERV sem o " | Falha: ..." e sem o texto da carta de
  credito ("Carta <n> rev. <r> - Vinculo do PA ... | <motivo>");
- log: mensagem da falha ou "Registro atualizado com sucesso." (op 9).

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 3.0.0
@param aFilt, array, filtros (ver F21607Flt)
@return character, consulta
/*/
//-------------------------------------------------------------------
Static Function F21607Qry(aFilt)
	Local cQuery := ""
	Local cBase := ""
	Local cFil := ""
	Local cFilW2 := ""
	Local cFilP56 := ""
	Local cAlvo := ""
	Local cEmb := ""
	Local cInv := ""
	Local cInvD := ""
	Local cInvW9 := ""
	Local cPre := ""
	Local cPar := ""
	Local cTxt := ""
	Local cFalPos := ""
	Local cParte := ""
	Local cMot := ""
	Local cLog := ""
	Local aTms := {}
	Local nTam := 0

	Default aFilt := {}

	aTms := F21607Tms()
	cFil := StrTran(xFilial("P55"), "'", "''")
	cFilW2 := StrTran(xFilial("SW2"), "'", "''")
	cFilP56 := StrTran(xFilial("P56"), "'", "''")
	nTam := TamSX3("W2_PO_NUM")[1]

	// invoice do titulo INV: vem da parcela de cambio do processo D (o INV nasce na P55 sem P55_RECWB),
	// com a invoice do embarque (SW9) como alternativa - mesma regra do F0121606 (08/11/2026)
	cInvD := "(SELECT MIN(TRIM(SWBI.WB_INVOICE)) FROM " + RetSqlName("SWB") + " SWBI WHERE SWBI.D_E_L_E_T_ = ' ' "
	cInvD += "AND SWBI.WB_FILIAL = '" + StrTran(xFilial("SWB"), "'", "''") + "' AND SWBI.WB_PO_DI = 'D' "
	cInvD += "AND TRIM(SWBI.WB_HAWB) = TRIM(P55.P55_W6HAWB) AND TRIM(SWBI.WB_NUMDUP) = TRIM(P55.P55_NUMSE2) "
	cInvD += "AND SWBI.WB_FORN = P55.P55_FORN AND SWBI.WB_LOJA = P55.P55_LOJA AND TRIM(SWBI.WB_PARCELA) = TRIM(P55.P55_WBPARC))"
	// subconsulta (e nao JOIN) para nao duplicar linhas do log
	cInvW9 := "(SELECT MIN(TRIM(SW9X.W9_INVOICE)) FROM " + RetSqlName("SW9") + " SW9X WHERE SW9X.D_E_L_E_T_ = ' ' "
	cInvW9 += "AND SW9X.W9_FILIAL = SW6.W6_FILIAL AND SW9X.W9_HAWB = SW6.W6_HAWB AND SW9X.W9_NUM = P55.P55_NUMSE2)"

	cPre := "CASE WHEN SE2.R_E_C_N_O_ IS NOT NULL THEN NVL(TRIM(SE2.E2_PREFIXO), ' ') WHEN SE1.R_E_C_N_O_ IS NOT NULL THEN NVL(TRIM(SE1.E1_PREFIXO), ' ') ELSE ' ' END"
	cPar := "CASE WHEN TRIM(P55.P55_OPERAC) = '4' AND SE1.R_E_C_N_O_ IS NOT NULL THEN SE1.E1_PARCELA ELSE P55.P55_WBPARC END"

	// camada interna: P55 + origem do titulo
	cBase := "SELECT " + CRLF
	cBase += "P55.P55_DATA AS DTACAO, " + CRLF
	cBase += "SUBSTR(P55.P55_HORA, 1, 8) AS HORA, " + CRLF
	cBase += "NVL(TRIM(P55.P55_NOMUSR), NVL(TRIM(P55.P55_CODUSR), ' ')) AS NOMUSR, " + CRLF
	cBase += "NVL(TRIM(P55.P55_DSCACA), ' ') AS DSC, " + CRLF
	cBase += "SUBSTR(NVL(TRIM(P55.P55_CHAVEA), ' '), 1, 3) AS BANCO, " + CRLF
	cBase += "SUBSTR(NVL(TRIM(P55.P55_FILORI), P55.P55_FILIAL), 1, " + cValToChar(aTms[1]) + ") AS FILORI, " + CRLF
	cBase += "SUBSTR(P55.P55_NUMSE2, 1, " + cValToChar(aTms[2]) + ") AS NUMERO, " + CRLF
	cBase += "SUBSTR(" + cPre + ", 1, 3) AS PREFIX, " + CRLF
	cBase += "SUBSTR(" + cPar + ", 1, " + cValToChar(aTms[3]) + ") AS PARCEL, " + CRLF
	cBase += "SUBSTR(P55.P55_TIPSE2, 1, 3) AS TIPO, " + CRLF
	cBase += "SUBSTR(P55.P55_FORN, 1, " + cValToChar(aTms[4]) + ") AS FORNEC, " + CRLF
	cBase += "SUBSTR(P55.P55_LOJA, 1, " + cValToChar(aTms[5]) + ") AS LOJA, " + CRLF
	cBase += "SUBSTR(CASE WHEN TRIM(P55.P55_OPERAC) = '3' THEN 'Carta de Credito' WHEN TRIM(P55.P55_OPERAC) = '4' THEN 'A Receber - ' || NVL(TRIM(P55.P55_DSCOPE), 'Repatriamento') ELSE 'A Pagar' END, 1, 30) AS ORIGEM, " + CRLF
	cBase += "SUBSTR(CASE " + CRLF
	cBase += "WHEN TRIM(P55.P55_OPERAC) = '4' AND P56.R_E_C_N_O_ IS NOT NULL AND TRIM(P56.P56_PO_NUM) IS NOT NULL THEN TRIM(P56.P56_PO_NUM) " + CRLF
	cBase += "WHEN SW2.R_E_C_N_O_ IS NOT NULL AND TRIM(SW2.W2_PO_NUM) IS NOT NULL THEN TRIM(SW2.W2_PO_NUM) " + CRLF
	cBase += "WHEN SWB.R_E_C_N_O_ IS NOT NULL AND TRIM(SWB.WB_NUMPO) IS NOT NULL THEN TRIM(SWB.WB_NUMPO) " + CRLF
	cBase += "WHEN SWA.R_E_C_N_O_ IS NOT NULL AND SUBSTR(SWA.WA_PO_DI, 1, 1) = 'F' THEN " + CRLF
	cBase += "CASE WHEN TRIM(P55.P55_WAHAWB) IS NOT NULL THEN TRIM(P55.P55_WAHAWB) ELSE NVL(TRIM(SWA.WA_HAWB), ' ') END " + CRLF
	cBase += "ELSE ' ' END, 1, 30) AS POPI, " + CRLF
	cBase += "SUBSTR(CASE " + CRLF
	cBase += "WHEN TRIM(P55.P55_W6HAWB) IS NOT NULL THEN TRIM(P55.P55_W6HAWB) " + CRLF
	cBase += "WHEN TRIM(P55.P55_OPERAC) = '4' AND TRIM(P55.P55_WAHAWB) IS NOT NULL THEN TRIM(P55.P55_WAHAWB) " + CRLF
	cBase += "WHEN SW6.R_E_C_N_O_ IS NOT NULL THEN NVL(TRIM(SW6.W6_HAWB), ' ') " + CRLF
	cBase += "ELSE ' ' END, 1, 30) AS EMBARQ, " + CRLF
	cBase += "SUBSTR(NVL(TRIM(CASE " + CRLF
	cBase += "WHEN TRIM(P55.P55_OPERAC) = '4' THEN SWBR.WB_INVOICE " + CRLF
	cBase += "WHEN P55.P55_RECWB = 0 AND TRIM(P55.P55_TIPSE2) = 'INV' THEN NVL(" + cInvD + ", " + cInvW9 + ") " + CRLF
	cBase += "ELSE SWB.WB_INVOICE END), ' '), 1, 30) AS INVOIC, " + CRLF
	cBase += "SUBSTR(P55.P55_OPERAC, 1, 2) AS OPERAC, " + CRLF
	cBase += "P55.R_E_C_N_O_ AS RECP55, " + CRLF
	cBase += "NVL(TRIM(UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(P55.P55_OBSERV, 2000, 1))), ' ') AS OBS " + CRLF
	cBase += "FROM " + RetSqlName("P55") + " P55 " + CRLF
	cBase += "LEFT JOIN " + RetSqlName("SWB") + " SWB ON SWB.R_E_C_N_O_ = P55.P55_RECWB AND SWB.D_E_L_E_T_ = ' ' AND P55.P55_RECWB > 0 " + CRLF
	cBase += "LEFT JOIN " + RetSqlName("SE2") + " SE2 ON SE2.R_E_C_N_O_ = " + CRLF
	cBase += "CASE WHEN P55.P55_RECE2 > 0 THEN P55.P55_RECE2 ELSE P55.P55_RECSE2 END " + CRLF
	cBase += "AND SE2.D_E_L_E_T_ = ' ' AND (P55.P55_RECE2 > 0 OR P55.P55_RECSE2 > 0) " + CRLF
	cBase += "LEFT JOIN " + RetSqlName("SW6") + " SW6 ON SW6.R_E_C_N_O_ = P55.P55_RECW6 AND SW6.D_E_L_E_T_ = ' ' AND P55.P55_RECW6 > 0 " + CRLF
	cBase += "LEFT JOIN " + RetSqlName("SWA") + " SWA ON SWA.R_E_C_N_O_ = P55.P55_RECWA AND SWA.D_E_L_E_T_ = ' ' AND P55.P55_RECWA > 0 " + CRLF
	If nTam > 0
		cBase += "LEFT JOIN ( " + CRLF
		cBase += "SELECT TRIM(SW2X.W2_PO_NUM) AS W2_PO_NUM, MIN(SW2X.R_E_C_N_O_) AS R_E_C_N_O_ " + CRLF
		cBase += "FROM " + RetSqlName("SW2") + " SW2X " + CRLF
		cBase += "WHERE SW2X.D_E_L_E_T_ = ' ' " + CRLF
		cBase += "AND SW2X.W2_FILIAL = '" + cFilW2 + "' " + CRLF
		cBase += "AND TRIM(SW2X.W2_PO_NUM) IS NOT NULL " + CRLF
		cBase += "GROUP BY TRIM(SW2X.W2_PO_NUM) " + CRLF
		cBase += ") SW2 ON SW2.W2_PO_NUM = SUBSTR(TRIM(P55.P55_WAHAWB), 1, " + cValToChar(nTam) + ") " + CRLF
		cBase += "AND TRIM(P55.P55_WAHAWB) IS NOT NULL " + CRLF
	Else
		cBase += "LEFT JOIN ( " + CRLF
		cBase += "SELECT TRIM(SW2X.W2_PO_NUM) AS W2_PO_NUM, MIN(SW2X.R_E_C_N_O_) AS R_E_C_N_O_ " + CRLF
		cBase += "FROM " + RetSqlName("SW2") + " SW2X " + CRLF
		cBase += "WHERE 1 = 0 " + CRLF
		cBase += "GROUP BY TRIM(SW2X.W2_PO_NUM) " + CRLF
		cBase += ") SW2 ON 1 = 0 " + CRLF
	EndIf
	cBase += "LEFT JOIN " + RetSqlName("SE1") + " SE1 ON SE1.R_E_C_N_O_ = P55.P55_RECE1 AND SE1.D_E_L_E_T_ = ' ' AND P55.P55_RECE1 > 0 " + CRLF
	cBase += "LEFT JOIN " + RetSqlName("P56") + " P56 ON P56.D_E_L_E_T_ = ' ' " + CRLF
	cBase += "AND P56.P56_FILIAL = '" + cFilP56 + "' " + CRLF
	cBase += "AND P56.P56_E1PREF = SE1.E1_PREFIXO " + CRLF
	cBase += "AND P56.P56_E1NUM = SE1.E1_NUM " + CRLF
	cBase += "AND P56.P56_E1PARC = SE1.E1_PARCELA " + CRLF
	cBase += "AND P56.P56_E1TIPO = SE1.E1_TIPO " + CRLF
	cBase += "AND SE1.R_E_C_N_O_ IS NOT NULL " + CRLF
	cBase += "LEFT JOIN " + RetSqlName("SWB") + " SWBR ON SWBR.R_E_C_N_O_ = P55.P55_RECWBA AND SWBR.D_E_L_E_T_ = ' ' AND P55.P55_RECWBA > 0 " + CRLF
	cBase += "WHERE P55.D_E_L_E_T_ = ' ' " + CRLF
	cBase += "AND P55.P55_FILIAL = '" + cFil + "' " + CRLF

	If Len(aFilt) >= 15
		// padrao da MIT: somente as acoes do monitor; "Todo o rastro" traz todas as operacoes
		If aFilt[12]
			cBase += "AND TRIM(P55.P55_OPERAC) = '9' " + CRLF
		EndIf
		If !Empty(aFilt[1])
			cBase += "AND P55.P55_DATA >= '" + DToS(aFilt[1]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[2])
			cBase += "AND P55.P55_DATA <= '" + DToS(aFilt[2]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[3])
			cTxt := F21607Txt(aFilt[3])
			cBase += "AND (UPPER(P55.P55_NOMUSR) LIKE '%" + cTxt + "%' OR UPPER(TRIM(P55.P55_CODUSR)) = '" + cTxt + "') " + CRLF
		EndIf
		If !Empty(aFilt[4])
			// a acao com falha grava "<acao> - Falha"
			cTxt := F21607Txt(aFilt[4])
			cBase += "AND UPPER(TRIM(P55.P55_DSCACA)) IN ('" + cTxt + "', '" + cTxt + " - FALHA') " + CRLF
		EndIf
		If !Empty(aFilt[5])
			cBase += "AND UPPER(TRIM(P55.P55_CHAVEA)) = '" + F21607Txt(aFilt[5]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[6])
			cBase += "AND UPPER(TRIM(P55.P55_NUMSE2)) = '" + F21607Txt(aFilt[6]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[7])
			cBase += "AND UPPER(TRIM(" + cPre + ")) = '" + F21607Txt(aFilt[7]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[8])
			cBase += "AND UPPER(TRIM(" + cPar + ")) = '" + F21607Txt(aFilt[8]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[9])
			cBase += "AND UPPER(TRIM(P55.P55_TIPSE2)) = '" + F21607Txt(aFilt[9]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[10])
			cBase += "AND UPPER(TRIM(P55.P55_FORN)) = '" + F21607Txt(aFilt[10]) + "' " + CRLF
		EndIf
		If !Empty(aFilt[11])
			cBase += "AND UPPER(TRIM(P55.P55_LOJA)) = '" + F21607Txt(aFilt[11]) + "' " + CRLF
		EndIf
		cAlvo := F21607In(aFilt[13])
		If !Empty(cAlvo)
			cBase += "AND ( " + CRLF
			cBase += "UPPER(TRIM(SWB.WB_NUMPO)) IN " + cAlvo + " " + CRLF
			cBase += "OR UPPER(TRIM(SW2.W2_PO_NUM)) IN " + cAlvo + " " + CRLF
			cBase += "OR (SUBSTR(SWA.WA_PO_DI, 1, 1) = 'F' AND UPPER(TRIM(P55.P55_WAHAWB)) IN " + cAlvo + ") " + CRLF
			cBase += "OR UPPER(TRIM(P56.P56_PO_NUM)) IN " + cAlvo + " " + CRLF
			cBase += ") " + CRLF
		EndIf
		cEmb := F21607In(aFilt[14])
		If !Empty(cEmb)
			cBase += "AND UPPER(TRIM(CASE WHEN TRIM(P55.P55_W6HAWB) IS NOT NULL THEN P55.P55_W6HAWB " + CRLF
			cBase += "WHEN TRIM(P55.P55_OPERAC) = '4' AND TRIM(P55.P55_WAHAWB) IS NOT NULL THEN P55.P55_WAHAWB " + CRLF
			cBase += "WHEN SW6.R_E_C_N_O_ IS NOT NULL THEN SW6.W6_HAWB ELSE ' ' END)) IN " + cEmb + " " + CRLF
		EndIf
		cInv := F21607In(aFilt[15])
		If !Empty(cInv)
			cBase += "AND (UPPER(TRIM(SWB.WB_INVOICE)) IN " + cInv + " " + CRLF
			cBase += "OR UPPER(TRIM(SWBR.WB_INVOICE)) IN " + cInv + " " + CRLF
			cBase += "OR (P55.P55_RECWB = 0 AND TRIM(P55.P55_TIPSE2) = 'INV' AND UPPER(" + cInvD + ") IN " + cInv + ")) " + CRLF
		EndIf
	EndIf

	// camada externa: recorte do memo (mesma regra da F21607Prt, usada no Visualizar)
	cFalPos := "INSTR(B.OBS, ' | Falha: ')"
	cParte := "(CASE WHEN " + cFalPos + " > 0 THEN SUBSTR(B.OBS, 1, " + cFalPos + " - 1) ELSE B.OBS END)"
	cMot := "CASE WHEN SUBSTR(" + cParte + ", 1, 6) = 'Carta ' AND INSTR(" + cParte + ", 'nculo do PA') > 0 AND INSTR(" + cParte + ", ' | ') > 0 "
	cMot += "THEN SUBSTR(" + cParte + ", INSTR(" + cParte + ", ' | ') + 3) ELSE " + cParte + " END"
	cLog := "CASE WHEN TRIM(B.OPERAC) = '9' AND INSTR(B.DSC, ' - Falha') > 0 THEN "
	cLog += "CASE WHEN " + cFalPos + " > 0 THEN SUBSTR(B.OBS, " + cFalPos + " + 10) ELSE ' ' END "
	cLog += "WHEN TRIM(B.OPERAC) = '9' THEN 'Registro atualizado com sucesso.' ELSE ' ' END"

	cQuery := "SELECT " + CRLF
	cQuery += "B.DTACAO, B.HORA, " + CRLF
	cQuery += "SUBSTRB(B.NOMUSR, 1, 50) AS NOMUSR, " + CRLF
	cQuery += "SUBSTRB(CASE WHEN INSTR(B.DSC, ' - Falha') > 0 THEN NVL(TRIM(SUBSTR(B.DSC, 1, INSTR(B.DSC, ' - Falha') - 1)), ' ') ELSE B.DSC END, 1, 50) AS ACAO, " + CRLF
	cQuery += "CASE WHEN TRIM(B.OPERAC) = '9' THEN CASE WHEN INSTR(B.DSC, ' - Falha') > 0 THEN 'Falha' ELSE 'Sucesso' END ELSE ' ' END AS SITUAC, " + CRLF
	cQuery += "B.BANCO, " + CRLF
	cQuery += "SUBSTRB(NVL(TRIM(" + cMot + "), ' '), 1, 200) AS MOTIVO, " + CRLF
	cQuery += "SUBSTRB(NVL(TRIM(" + cLog + "), ' '), 1, 200) AS LOGACA, " + CRLF
	cQuery += "B.FILORI, B.NUMERO, B.PREFIX, B.PARCEL, B.TIPO, B.FORNEC, B.LOJA, " + CRLF
	cQuery += "B.ORIGEM, B.POPI, B.EMBARQ, B.INVOIC, B.OPERAC, B.RECP55 " + CRLF
	cQuery += "FROM (" + CRLF + cBase + ") B " + CRLF

Return cQuery

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Ins
Grava o SELECT na temporaria E3LOG pelo nome real. ORDEM numera as
linhas por data e hora decrescentes (mais recente primeiro).

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 3.0.0
@param cQuery, character, SELECT da grade
@param oSay, object, mensagem do FWMsgRun
@return numeric, quantidade gravada
/*/
//-------------------------------------------------------------------
Static Function F21607Ins(cQuery, oSay)
	Local cInsert := ""
	Local cCampos := ""
	Local cSelect := ""
	Local cOrdem := ""
	Local nSQLError := 0
	Local nQtd := 0

	Default cQuery := ""
	Default oSay := Nil

	If Empty(cQuery) .Or. ValType(oTmp) <> "O"
		Return 0
	EndIf

	If oSay <> Nil
		oSay:cCaption := "Carregando dados na temporaria"
		ProcessMessages()
	EndIf

	oTmp:Zap()

	cCampos := "DTACAO, HORA, NOMUSR, ACAO, SITUAC, BANCO, MOTIVO, LOGACA, FILORI, NUMERO, PREFIX, PARCEL, TIPO, FORNEC, LOJA, ORIGEM, POPI, EMBARQ, INVOIC, OPERAC, RECP55, ORDEM"
	cSelect := "SRC.DTACAO, SRC.HORA, SRC.NOMUSR, SRC.ACAO, SRC.SITUAC, SRC.BANCO, SRC.MOTIVO, SRC.LOGACA, SRC.FILORI, SRC.NUMERO, SRC.PREFIX, SRC.PARCEL, SRC.TIPO, SRC.FORNEC, SRC.LOJA, SRC.ORIGEM, SRC.POPI, SRC.EMBARQ, SRC.INVOIC, SRC.OPERAC, SRC.RECP55"
	cOrdem := "SRC.DTACAO DESC, SRC.HORA DESC, SRC.RECP55 DESC"

	cInsert := "INSERT INTO " + oTmp:GetRealName() + " (" + cCampos + ") " + CRLF
	cInsert += "SELECT " + cSelect + ", ROW_NUMBER() OVER (ORDER BY " + cOrdem + ") " + CRLF
	cInsert += "FROM (" + cQuery + ") SRC " + CRLF
	cInsert += "ORDER BY " + cOrdem

	nSQLError := TCSQLExec(cInsert)
	If nSQLError < 0
		MsgStop(TCSQLError(), "F0121607 - Erro INSERT TMP")
		Return 0
	EndIf

	dbSelectArea("E3LOG")
	E3LOG->(dbSetOrder(1))
	E3LOG->(dbGoTop())
	nQtd := E3LOG->(RecCount())
	If nQtd <= 0 .And. !E3LOG->(Eof())
		nQtd := 1
	EndIf

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Prt
Separa o P55_OBSERV em texto da carta, motivo e log (mesma regra da
camada externa da F21607Qry).

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param cObs, character, conteudo do P55_OBSERV
@param cOper, character, P55_OPERAC da linha
@param cSit, character, status da grade (Sucesso, Falha ou vazio)
@return array, {texto da carta, motivo, log}
/*/
//-------------------------------------------------------------------
Static Function F21607Prt(cObs, cOper, cSit)
	Local cCarta := ""
	Local cMot := ""
	Local cLog := ""
	Local cParte := ""
	Local nPos := 0

	Default cObs := ""
	Default cOper := ""
	Default cSit := ""

	cObs := AllTrim(cValToChar(cObs))
	nPos := At(" | Falha: ", cObs)
	If nPos > 0
		cParte := AllTrim(Left(cObs, nPos - 1))
	Else
		cParte := cObs
	EndIf

	If AllTrim(cOper) == "9"
		If AllTrim(cSit) == "Falha"
			cLog := IIf(nPos > 0, AllTrim(SubStr(cObs, nPos + 10)), "")
		Else
			cLog := "Registro atualizado com sucesso."
		EndIf
	EndIf

	// PA vinculado a carta de credito: "Carta <n> rev. <r> - Vinculo do PA ... | <motivo>"
	// (compara sem o acento de "Vinculo" para nao depender do encoding)
	cMot := cParte
	If Left(cParte, 6) == "Carta " .And. "nculo do PA" $ cParte
		nPos := At(" | ", cParte)
		If nPos > 0
			cCarta := AllTrim(Left(cParte, nPos - 1))
			cMot := AllTrim(SubStr(cParte, nPos + 3))
		EndIf
	EndIf

Return {cCarta, cMot, cLog}

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Vis
Mostra a linha da grade em janela so de leitura: dados da acao, titulo,
processo, motivo e log completos (lidos do memo P55_OBSERV) e o texto
da carta de credito, quando houver.

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 3.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21607Vis()
	Local aArea := GetArea()
	Local aAreaP55 := {}
	Local aPrt := {}
	Local nRec := 0
	Local cMemo := ""
	Local cMot := ""
	Local cLog := ""
	Local cCarta := ""
	Local cTitulo := "Visualizar - Consulta do Log"
	Local oCourierNw
	Local oDlg
	Local oMemo

	If Select("E3LOG") == 0 .Or. E3LOG->(Eof())
		Return NIL
	EndIf

	// valores da grade (ate 200); trocados pelo texto completo do memo quando a P55 for lida
	cMot := AllTrim(E3LOG->MOTIVO)
	cLog := AllTrim(E3LOG->LOGACA)

	nRec := E3LOG->RECP55
	If nRec > 0
		Begin Sequence
			If Select("P55") == 0
				ChkFile("P55")
			EndIf
		Recover
			ConOut("[F0121607] - Tabela P55 nao disponivel: " + DToC(dDataBase) + " " + Time())
		End Sequence
		dbSelectArea("P55")
		If Select("P55") > 0
			aAreaP55 := P55->(GetArea())
			P55->(dbGoto(nRec))
			If !P55->(Eof()) .And. P55->(RecNo()) == nRec .And. !P55->(Deleted()) .And. P55->(FieldPos("P55_OBSERV")) > 0
				aPrt := F21607Prt(P55->P55_OBSERV, E3LOG->OPERAC, E3LOG->SITUAC)
				cCarta := aPrt[1]
				cMot := aPrt[2]
				cLog := aPrt[3]
			EndIf
			RestArea(aAreaP55)
		EndIf
	EndIf

	cMemo := "Data/Hora ....: " + DToC(E3LOG->DTACAO) + " " + AllTrim(E3LOG->HORA) + CRLF
	cMemo += "Usuario ......: " + AllTrim(E3LOG->NOMUSR) + CRLF
	cMemo += "Acao .........: " + AllTrim(E3LOG->ACAO) + CRLF
	cMemo += "Status .......: " + AllTrim(E3LOG->SITUAC) + CRLF
	cMemo += "Banco ........: " + AllTrim(E3LOG->BANCO) + CRLF
	cMemo += "Filial .......: " + AllTrim(E3LOG->FILORI) + CRLF
	cMemo += "Titulo .......: " + AllTrim(E3LOG->NUMERO) + "   Prefixo: " + AllTrim(E3LOG->PREFIX) + ;
		"   Parcela: " + AllTrim(E3LOG->PARCEL) + "   Tipo: " + AllTrim(E3LOG->TIPO) + CRLF
	cMemo += "Fornecedor ...: " + AllTrim(E3LOG->FORNEC) + "   Loja: " + AllTrim(E3LOG->LOJA) + CRLF
	cMemo += "Origem .......: " + AllTrim(E3LOG->ORIGEM) + CRLF
	cMemo += "PO/PI ........: " + AllTrim(E3LOG->POPI) + CRLF
	cMemo += "Embarque .....: " + AllTrim(E3LOG->EMBARQ) + CRLF
	cMemo += "Invoice ......: " + AllTrim(E3LOG->INVOIC) + CRLF
	cMemo += CRLF + "Motivo" + CRLF + cMot + CRLF
	cMemo += CRLF + "Log" + CRLF + cLog + CRLF
	If !Empty(cCarta)
		cMemo += CRLF + "Carta de credito" + CRLF + cCarta + CRLF
	EndIf

	oCourierNw := TFont():New("Courier New",,,,.F.,,,,.F.,.F.)
	Begin Sequence
		Define MsDialog oDlg From 0,0 To 420 , 835 Title OemToAnsi(cTitulo) Pixel
		@ 007,010 Get oMemo VAR cMemo MEMO SIZE 400,175 OF oDlg Pixel FONT oCourierNw
		oMemo:lReadOnly := .T.
		@ 190,190 BUTTON "Fechar" SIZE 40,13 PIXEL OF oDlg ACTION (oDlg:End())
		Activate MsDialog oDlg CENTERED
	End Sequence

	RestArea(aArea)

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Leg
Legenda da grade.

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21607Leg()
	Local aLeg := {}

	aAdd(aLeg, {"BR_VERDE", "Sucesso - acao do monitor gravada"})
	aAdd(aLeg, {"BR_VERMELHO", "Falha - acao do monitor nao gravada"})
	aAdd(aLeg, {"BR_CINZA", "Demais movimentos do rastro"})
	BrwLegenda("Consulta do Log", "Legenda", aLeg)

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607Fim
Fecha e apaga a temporaria da consulta.

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 1.0.0
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21607Fim()
	oBrw := Nil
	If ValType(oTmp) == "O"
		oTmp:Delete()
		oTmp := Nil
	EndIf
	If Select("E3LOG") > 0
		E3LOG->(dbCloseArea())
	EndIf
Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21607BR
Monta o FWMBrowse da consulta no painel da grade, com as colunas da
MIT e a legenda Sucesso/Falha. Sem opcoes de inclusao/alteracao.

@type static function
@author Pedro Henrique
@since 27/10/2026
@version 3.0.0
@param oPan, object, painel da grade
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21607BR(oPan)
	Local aCols := {}
	Local aDef := {}
	Local oCol
	Local nI := 0
	Local cCmp := ""

	aDef := { ;
		{"DTACAO", "Data", 10, "D"}, ;
		{"HORA", "Hora", 8, "C"}, ;
		{"NOMUSR", "Usuario", 20, "C"}, ;
		{"ACAO", "Acao", 16, "C"}, ;
		{"SITUAC", "Status", 8, "C"}, ;
		{"BANCO", "Banco", 5, "C"}, ;
		{"MOTIVO", "Motivo", 80, "C"}, ;
		{"LOGACA", "Log", 80, "C"}, ;
		{"FILORI", "Filial", 10, "C"}, ;
		{"NUMERO", "Titulo", 10, "C"}, ;
		{"PREFIX", "Prefixo", 6, "C"}, ;
		{"PARCEL", "Parcela", 6, "C"}, ;
		{"TIPO", "Tipo", 5, "C"}, ;
		{"FORNEC", "Fornecedor", 10, "C"}, ;
		{"LOJA", "Loja", 5, "C"}, ;
		{"ORIGEM", "Origem", 22, "C"}, ;
		{"POPI", "PO/PI", 15, "C"}, ;
		{"EMBARQ", "Embarque", 15, "C"}, ;
		{"INVOIC", "Invoice", 15, "C"} }

	For nI := 1 To Len(aDef)
		cCmp := aDef[nI][1]
		oCol := FWBrwColumn():New()
		oCol:SetData(&("{|| E3LOG->" + cCmp + "}"))
		oCol:SetTitle(aDef[nI][2])
		oCol:SetSize(aDef[nI][3])
		oCol:SetType(aDef[nI][4])
		oCol:SetDecimal(0)
		aAdd(aCols, oCol)
	Next nI

	oBrw := FWMBrowse():New()
	oBrw:SetOwner(oPan)
	oBrw:SetDataTable(.T.)
	oBrw:DisableConfig()
	oBrw:DisableReport()
	oBrw:SetAlias("E3LOG")
	oBrw:AddLegend("AllTrim(OPERAC)=='9'.And.AllTrim(SITUAC)=='Falha'", "RED", "Falha - acao do monitor nao gravada", "001")
	oBrw:AddLegend("AllTrim(OPERAC)=='9'.And.AllTrim(SITUAC)<>'Falha'", "GREEN", "Sucesso - acao do monitor gravada", "001")
	oBrw:AddLegend("AllTrim(OPERAC)<>'9'", "BR_CINZA", "Demais movimentos do rastro", "001")
	oBrw:SetColumns(aCols)
	oBrw:bLDblClick := {|| F21607Vis()}
	oBrw:Activate()

Return NIL
