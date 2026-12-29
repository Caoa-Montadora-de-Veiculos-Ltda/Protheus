#Include 'FWMvcDef.ch'
#include "totvs.ch"
#INCLUDE "TOPCONN.CH"
#INCLUDE "FIVEWIN.CH"
#INCLUDE "RWMAKE.CH"
#include 'parmtype.ch'
#Include 'Protheus.ch'

#DEFINE DSG_ALIAS "TMPDSG"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0102011
Monitor de Estorno de Aglutinação (Cockpit).
Exibe títulos aglutinados (Tipo AGC) e permite o estorno caso não tenham sido
enviados ao banco.

@author     Wanderley M Silva
@since      22/12/2025
@version    1.0
/*/
//-----------------------------------------------------------------------------
User Function F0102011(dDataIni, dDataFim)
	Local oBrwSE2
	Local aParam   := {}
	Local aRet     := {}
	Local cTipoAgl := SuperGetMv("COA_AGLTIP", .T., "AGC") // Tipo padrao AGC
	Local cFiltro  := ""
	Local nTamBor  := TamSX3("E2_NUMBOR")[1]
	Local nVis     := 1
	Local xVisual  := Nil

	Default dDataIni := CTOD('01/01/2010')
	Default dDataFim := dDataBase

	// Filtros da consulta. O borderô não é obrigatório, pois os títulos
	// rejeitados no retorno CNAB deixam de possuir vínculo com borderô.
	AAdd(aParam, {1, "Data de pagamento de "  , dDataIni      , "", "", "", "", 60, .T.})
	AAdd(aParam, {1, "Data de pagamento até " , dDataFim      , "", "", "", "", 60, .T.})
	AAdd(aParam, {1, "Borderô               " , Space(nTamBor), "", "", "", "", 60, .F.})
	AAdd(aParam, {2, "Visualizar            " , 1, {"1 - Todos", "2 - Apenas rejeitados"}, 80, "", .T.})

	If !ParamBox(aParam, "Monitor de Aglutinações - Filtros", @aRet)
		Return Nil
	EndIf

	// A combo pode retornar a posição ou o texto, conforme a versão
	xVisual := aRet[4]
	If ValType(xVisual) == "N"
		nVis := xVisual
	Else
		nVis := Val(SubStr(AllTrim(cValToChar(xVisual)), 1, 1))
	EndIf
	If nVis != 2
		nVis := 1
	EndIf

	Private dDtIni  := aRet[1]
	Private dDtFim  := aRet[2]
	Private cBorFil := StrTran(AllTrim(aRet[3]), "'", "")
	Private nVisual := nVis

	// Títulos rejeitados perdem o vínculo com o borderô, portanto os dois
	// filtros são mutuamente excludentes
	If nVisual == 2 .And. !Empty(cBorFil)
		Help(, , "F0102011", , "Filtros incompatíveis.", 1, 0, , , , , , ;
			{"Títulos rejeitados não possuem mais vínculo com borderô. Deixe o borderô em branco para visualizar apenas os rejeitados."})
		Return Nil
	EndIf

	// Configura o Browse
	oBrwSE2 := FWMBrowse():New()
	oBrwSE2:SetAlias("SE2")
	oBrwSE2:SetDescription("Monitor de Aglutinações (Estorno)")

	// --- FILTRO PADRÃO ---
	// 1. Período informado nos filtros, sobre a data de pagamento (E2_XAGECAO)
	// 2. Tipo igual ao parâmetro COA_AGLTIP
	// 3. Origem da rotina de aglutinação do Cockpit
	// 4. Borderô, quando informado
	// 5. Somente rejeitados, quando selecionada a opção 2
	//
	// A origem e comparada pelos 8 primeiros caracteres, contemplando as
	// variacoes gravadas pela rotina de aglutinacao conforme o tamanho do
	// campo no dicionario: F0102010, U_F01020 e U_F0102010
	cFiltro := "(E2_XAGECAO >= dDtIni .AND. E2_XAGECAO <= dDtFim)"
	cFiltro += " .AND. E2_TIPO = '" + cTipoAgl + "'"
	cFiltro += " .AND. (SubStr(E2_ORIGEM, 1, 8) == 'F0102010'"
	cFiltro += "        .OR. SubStr(E2_ORIGEM, 1, 8) == 'U_F01020'"
	cFiltro += "        .OR. 'F0102010' $ E2_HIST)"

	// Borderô é opcional e só se aplica à opção 1 - Todos, já que o título
	// rejeitado deixa de possuir o vínculo.
	If !Empty(cBorFil)
		cFiltro += " .AND. AllTrim(E2_NUMBOR) == '" + cBorFil + "'"
	EndIf

	// Apenas rejeitados: o título deixou de ter vínculo com borderô.
	// Utiliza-se Empty(E2_NUMBOR), condição convertível pelo DBAccess e
	// que aproveita índice. A verificação contra a SEA, mais rigorosa,
	// permanece na tela de seleção e na validação do processamento.
	If nVisual == 2
		cFiltro += " .AND. Empty(E2_NUMBOR)"
	EndIf

	oBrwSE2:SetFilterDefault(cFiltro)

	// --- LEGENDAS (UX: Status Visual Rápido) ---
	oBrwSE2:AddLegend("Empty(E2_BAIXA)" , "GREEN", "Disponível para desaglutinação")
	oBrwSE2:AddLegend("!Empty(E2_BAIXA)", "RED"  , "Fatura já baixada (bloqueado)")

	// Adiciona botão no menu
	oBrwSE2:SetMenuDef("F0102011")

	// Ativa
	oBrwSE2:Activate()

Return Nil

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Define o menu do Browse
/*/
//-----------------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina := {}

	ADD OPTION aRotina TITLE "Titulos"      ACTION "U_F010VTit" OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar"   ACTION "U_F010Visu" OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Desaglutinar" ACTION "U_RunEst"   OPERATION 4 ACCESS 0

Return aRotina


//-----------------------------------------------------------------------------
/*/{Protheus.doc} RunEst
Função intermediária chamada pelo botão "Desaglutinar".
Abre a tela de seleção múltipla de títulos aglutinados.

@type function
@version 2.0
@author Saulo Colpa
@since 11/08/2026
@return Nil
/*/
//-----------------------------------------------------------------------------
User Function RunEst()

	DsgMass()

Return


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgMass
Tela de seleção múltipla de títulos aglutinados para desaglutinação em massa.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@return Nil
/*/
//-----------------------------------------------------------------------------
Static Function DsgMass()

	Local aArea     := FWGetArea()
	Local aAreaE2   := SE2->(FWGetArea())
	Local nVisSel   := IIf(Type("nVisual") == "N", nVisual, 1)
	Local lTodos    := SuperGetMv("COA_DSGTOD", .T., .F.) .And. nVisSel != 2
	Local nRegs     := 0
	Local oBrwDsg
	Local oTmpTab

	DsgClose()

	oTmpTab := FWTemporaryTable():New(DSG_ALIAS)
	oTmpTab:SetFields(DsgStru())
	oTmpTab:AddIndex("01", {"TMP_FILIAL", "TMP_PREFIX", "TMP_NUM", "TMP_PARCEL"})
	oTmpTab:AddIndex("02", {"TMP_FORNEC", "TMP_LOJA", "TMP_NUM"})
	oTmpTab:AddIndex("03", {"TMP_VENCTO", "TMP_NUM"})
	oTmpTab:AddIndex("04", {"TMP_EMISSA", "TMP_NUM"})
	oTmpTab:AddIndex("05", {"TMP_NUMBOR", "TMP_NUM"})
	oTmpTab:AddIndex("06", {"TMP_STATUS", "TMP_FILIAL", "TMP_NUM"})
	oTmpTab:AddIndex("07", {"TMP_PREFIX", "TMP_NUM", "TMP_PARCEL"})
	oTmpTab:Create()

	nRegs := DsgQry(lTodos)

	If nRegs == 0
		DsgDrop(@oTmpTab)
		Help(, , "F0102011", , "Não há títulos aglutinados elegíveis para desaglutinação.", 1, 0, , , , , , ;
			{"Verifique o período informado no monitor, se os títulos foram gerados pela rotina de aglutinação do Cockpit de Pagamentos e se ainda possuem vínculo com borderô."})
		FWRestArea(aAreaE2)
		FWRestArea(aArea)
		Return Nil
	EndIf

	(DSG_ALIAS)->(DbGoTop())

	oBrwDsg := FWMarkBrowse():New()
	oBrwDsg:SetAlias(DSG_ALIAS)
	oBrwDsg:SetTemporary(.T.)
	oBrwDsg:SetDescription("Desaglutinação de Títulos - Seleção")
	oBrwDsg:SetFieldMark("TMP_OK")
	oBrwDsg:SetColumns(DsgCols())
	oBrwDsg:SetMenuDef("")
	oBrwDsg:DisableDetails()
	oBrwDsg:SetProfileID("F0102011DSG")
	oBrwDsg:SetAllMark({|| oBrwDsg:AllMark()})

	oBrwDsg:AddLegend("TMP_STATUS == '1'", "GREEN", "Elegível para desaglutinação")
	oBrwDsg:AddLegend("TMP_STATUS != '1'", "RED"  , "Não elegível - vide coluna Situação")

	oBrwDsg:AddButton("Desaglutinar Selecionados", {|| DsgProc()}, , 4)
	oBrwDsg:AddButton("Sair"                     , {|| CloseBrowse()}, , 5)

	oBrwDsg:Activate()

	DsgDrop(@oTmpTab)

	FWRestArea(aAreaE2)
	FWRestArea(aArea)

Return Nil


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgStru
Retorna a estrutura da tabela temporária utilizada na seleção.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@return array, Estrutura de campos
/*/
//-----------------------------------------------------------------------------
Static Function DsgStru()
	Local aEstru := {}

	AAdd(aEstru, {"TMP_OK"    , "C", 002, 0})
	AAdd(aEstru, {"TMP_FILIAL", "C", TamSX3("E2_FILIAL")[1] , 0})
	AAdd(aEstru, {"TMP_PREFIX", "C", TamSX3("E2_PREFIXO")[1], 0})
	AAdd(aEstru, {"TMP_NUM"   , "C", TamSX3("E2_NUM")[1]    , 0})
	AAdd(aEstru, {"TMP_PARCEL", "C", TamSX3("E2_PARCELA")[1], 0})
	AAdd(aEstru, {"TMP_TIPO"  , "C", TamSX3("E2_TIPO")[1]   , 0})
	AAdd(aEstru, {"TMP_FORNEC", "C", TamSX3("E2_FORNECE")[1], 0})
	AAdd(aEstru, {"TMP_LOJA"  , "C", TamSX3("E2_LOJA")[1]   , 0})
	AAdd(aEstru, {"TMP_NOMFOR", "C", TamSX3("E2_NOMFOR")[1] , 0})
	AAdd(aEstru, {"TMP_NUMBOR", "C", TamSX3("E2_NUMBOR")[1] , 0})
	AAdd(aEstru, {"TMP_EMISSA", "D", 008, 0})
	AAdd(aEstru, {"TMP_VENCTO", "D", 008, 0})
	AAdd(aEstru, {"TMP_VALOR" , "N", 016, 2})
	AAdd(aEstru, {"TMP_SALDO" , "N", 016, 2})
	AAdd(aEstru, {"TMP_QTDFIL", "N", 004, 0})
	AAdd(aEstru, {"TMP_STATUS", "C", 001, 0})
	AAdd(aEstru, {"TMP_MOTIVO", "C", 100, 0})
	AAdd(aEstru, {"TMP_RECNO" , "N", 012, 0})

Return aEstru


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgCols
Monta as colunas apresentadas no browse de seleção.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@return array, Objetos FWBrwColumn
/*/
//-----------------------------------------------------------------------------
Static Function DsgCols()
	Local aCols := {}

	AAdd(aCols, DsgCol("Filial"      , {|| TMPDSG->TMP_FILIAL}, "C", TamSX3("E2_FILIAL")[1] , 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Prefixo"     , {|| TMPDSG->TMP_PREFIX}, "C", TamSX3("E2_PREFIXO")[1], 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Fatura"      , {|| TMPDSG->TMP_NUM   }, "C", TamSX3("E2_NUM")[1]    , 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Parcela"     , {|| TMPDSG->TMP_PARCEL}, "C", TamSX3("E2_PARCELA")[1], 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Tipo"        , {|| TMPDSG->TMP_TIPO  }, "C", TamSX3("E2_TIPO")[1]   , 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Fornecedor"  , {|| TMPDSG->TMP_FORNEC}, "C", TamSX3("E2_FORNECE")[1], 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Loja"        , {|| TMPDSG->TMP_LOJA  }, "C", TamSX3("E2_LOJA")[1]   , 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Razão Social", {|| TMPDSG->TMP_NOMFOR}, "C", TamSX3("E2_NOMFOR")[1] , 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Emissão"     , {|| TMPDSG->TMP_EMISSA}, "D", 008, 0, ""                        , 2))
	AAdd(aCols, DsgCol("Vencimento"  , {|| TMPDSG->TMP_VENCTO}, "D", 008, 0, ""                        , 2))
	AAdd(aCols, DsgCol("Valor"       , {|| TMPDSG->TMP_VALOR }, "N", 016, 2, "@E 999,999,999.99"       , 1))
	AAdd(aCols, DsgCol("Saldo"       , {|| TMPDSG->TMP_SALDO }, "N", 016, 2, "@E 999,999,999.99"       , 1))
	AAdd(aCols, DsgCol("Qt.Títulos"  , {|| TMPDSG->TMP_QTDFIL}, "N", 004, 0, "@E 9999"                 , 1))
	AAdd(aCols, DsgCol("Borderô"     , {|| TMPDSG->TMP_NUMBOR}, "C", TamSX3("E2_NUMBOR")[1] , 0, "@!"  , 2))
	AAdd(aCols, DsgCol("Situação"    , {|| TMPDSG->TMP_MOTIVO}, "C", 100, 0, "@!"                      , 2))

Return aCols


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgCol
Instancia um objeto de coluna do browse de seleção.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@param cTitulo, character, Título da coluna
@param bData, codeblock, Bloco de código com o conteúdo
@param cTipo, character, Tipo do dado
@param nTam, numeric, Tamanho
@param nDec, numeric, Decimais
@param cPict, character, Máscara de exibição
@param nAlign, numeric, Alinhamento
@return object, Objeto FWBrwColumn
/*/
//-----------------------------------------------------------------------------
Static Function DsgCol(cTitulo, bData, cTipo, nTam, nDec, cPict, nAlign)
	Local oCol := FWBrwColumn():New()

	Default cPict  := ""
	Default nAlign := 2

	oCol:SetData(bData)
	oCol:SetTitle(cTitulo)
	oCol:SetType(cTipo)
	oCol:SetSize(nTam)
	oCol:SetDecimal(nDec)
	oCol:SetAlign(nAlign)

	If !Empty(cPict)
		oCol:SetPicture(cPict)
	EndIf

Return oCol


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgQry
Carrega a tabela temporária com os títulos aglutinados do período.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@param lTodos, logical, Indica se títulos não elegíveis também são listados
@return numeric, Quantidade de registros carregados
/*/
//-----------------------------------------------------------------------------
Static Function DsgQry(lTodos)

	Local aArea     := FWGetArea()
	Local cAliasQry := GetNextAlias()
	Local cTipoAgl  := SuperGetMv("COA_AGLTIP", .T., "AGC")
	Local cMotivo   := ""
	Local cQry      := ""
	Local cBorSel   := IIf(Type("cBorFil") == "C", PadR(cBorFil, TamSX3("E2_NUMBOR")[1]), "")
	Local dIni      := IIf(Type("dDtIni") == "D", dDtIni, CtoD("01/01/2010"))
	Local dFim      := IIf(Type("dDtFim") == "D", dDtFim, dDataBase)
	Local lElegiv   := .T.
	Local nTotal    := 0

	Default lTodos := .F.

	cQry := " SELECT SE2.R_E_C_N_O_ AS RECSE2, "
	cQry += "        SE2.E2_FILIAL, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA, "
	cQry += "        SE2.E2_TIPO, SE2.E2_FORNECE, SE2.E2_LOJA, SE2.E2_NOMFOR, "
	cQry += "        SE2.E2_EMISSAO, SE2.E2_VENCTO, SE2.E2_VALOR, SE2.E2_SALDO, "
	cQry += "        SE2.E2_NUMBOR, "
	cQry += "        (SELECT COUNT(*) FROM " + RetSqlName("SE2") + " SE2F "
	cQry += "          WHERE SE2F.D_E_L_E_T_ = ' ' "
	cQry += "            AND SE2F.E2_FATURA  = SE2.E2_NUM "
	cQry += "            AND SE2F.E2_FATPREF = SE2.E2_PREFIXO) AS QTDFIL, "
	cQry += "        (SELECT COUNT(*) FROM " + RetSqlName("SEA") + " SEAB "
	cQry += "          WHERE SEAB.D_E_L_E_T_ = ' ' "
	cQry += "            AND SEAB.EA_FILIAL  = SE2.E2_FILIAL "
	cQry += "            AND SEAB.EA_NUMBOR  = SE2.E2_NUMBOR "
	cQry += "            AND SEAB.EA_PREFIXO = SE2.E2_PREFIXO "
	cQry += "            AND SEAB.EA_NUM     = SE2.E2_NUM "
	cQry += "            AND SEAB.EA_PARCELA = SE2.E2_PARCELA "
	cQry += "            AND SEAB.EA_TIPO    = SE2.E2_TIPO "
	cQry += "            AND SEAB.EA_FORNECE = SE2.E2_FORNECE "
	cQry += "            AND SEAB.EA_LOJA    = SE2.E2_LOJA) AS QTDBOR "
	cQry += "   FROM " + RetSqlName("SE2") + " SE2 "
	cQry += "  WHERE SE2.D_E_L_E_T_  = ' ' "
	cQry += "    AND SE2.E2_TIPO     = '" + cTipoAgl + "' "
	cQry += "    AND SE2.E2_XAGECAO >= '" + DtoS(dIni) + "' "
	cQry += "    AND SE2.E2_XAGECAO <= '" + DtoS(dFim) + "' "
	cQry += "    AND (SE2.E2_ORIGEM LIKE 'F0102010%' OR SE2.E2_ORIGEM LIKE 'U_F01020%' "
	cQry += "         OR SE2.E2_HIST LIKE '%F0102010%') "

	// Mesmo borderô informado nos filtros do monitor, quando preenchido
	If !Empty(cBorSel)
		cQry += "    AND SE2.E2_NUMBOR = '" + cBorSel + "' "
	EndIf
	cQry += "  ORDER BY SE2.E2_FILIAL, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA "

	MPSysOpenQuery(ChangeQuery(cQry), cAliasQry)

	While (cAliasQry)->(!Eof())

		cMotivo := ""
		lElegiv := .T.

		If (cAliasQry)->E2_SALDO <= 0
			cMotivo := "Título aglutinado já baixado. Cancele a baixa antes de desaglutinar."
			lElegiv := .F.
		ElseIf (cAliasQry)->E2_SALDO < (cAliasQry)->E2_VALOR
			cMotivo := "Título aglutinado com baixas ou abatimentos parciais."
			lElegiv := .F.
		ElseIf (cAliasQry)->QTDBOR > 0
			cMotivo := "Retorne o arquivo CNAB para que o título saia do borderô."
			lElegiv := .F.
		ElseIf (cAliasQry)->QTDFIL == 0
			cMotivo := "Não foram localizados os títulos originais da aglutinação."
			lElegiv := .F.
		EndIf

		If lElegiv .Or. lTodos

			RecLock(DSG_ALIAS, .T.)
			(DSG_ALIAS)->TMP_OK     := ""
			(DSG_ALIAS)->TMP_FILIAL := (cAliasQry)->E2_FILIAL
			(DSG_ALIAS)->TMP_PREFIX := (cAliasQry)->E2_PREFIXO
			(DSG_ALIAS)->TMP_NUM    := (cAliasQry)->E2_NUM
			(DSG_ALIAS)->TMP_PARCEL := (cAliasQry)->E2_PARCELA
			(DSG_ALIAS)->TMP_TIPO   := (cAliasQry)->E2_TIPO
			(DSG_ALIAS)->TMP_FORNEC := (cAliasQry)->E2_FORNECE
			(DSG_ALIAS)->TMP_LOJA   := (cAliasQry)->E2_LOJA
			(DSG_ALIAS)->TMP_NOMFOR := (cAliasQry)->E2_NOMFOR
			(DSG_ALIAS)->TMP_NUMBOR := (cAliasQry)->E2_NUMBOR
			(DSG_ALIAS)->TMP_EMISSA := StoD((cAliasQry)->E2_EMISSAO)
			(DSG_ALIAS)->TMP_VENCTO := StoD((cAliasQry)->E2_VENCTO)
			(DSG_ALIAS)->TMP_VALOR  := (cAliasQry)->E2_VALOR
			(DSG_ALIAS)->TMP_SALDO  := (cAliasQry)->E2_SALDO
			(DSG_ALIAS)->TMP_QTDFIL := (cAliasQry)->QTDFIL
			(DSG_ALIAS)->TMP_STATUS := IIf(lElegiv, "1", "2")
			(DSG_ALIAS)->TMP_MOTIVO := IIf(lElegiv, "Elegível para desaglutinação", cMotivo)
			(DSG_ALIAS)->TMP_RECNO  := (cAliasQry)->RECSE2
			(DSG_ALIAS)->(MsUnlock())

			nTotal++
		EndIf

		(cAliasQry)->(DbSkip())
	EndDo

	(cAliasQry)->(DbCloseArea())

	FWRestArea(aArea)

Return nTotal


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgProc
Processa a desaglutinação dos títulos marcados na tela de seleção.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@return Nil
/*/
//-----------------------------------------------------------------------------
Static Function DsgProc()

	Local aArea   := FWGetArea()
	Local aAreaE2 := SE2->(FWGetArea())
	Local aRet    := {}
	Local nMarcad := 0

	nMarcad := DsgConta()

	If nMarcad == 0
		Help(, , "F0102011", , "Nenhum título foi selecionado.", 1, 0, , , , , , ;
			{"Marque ao menos um título aglutinado para executar a desaglutinação."})
		FWRestArea(aAreaE2)
		FWRestArea(aArea)
		Return Nil
	EndIf

	If !MsgYesNo("Deseja realmente estornar a aglutinação dos " + cValToChar(nMarcad) + " título(s) selecionado(s)?" + CRLF + ;
			"Os títulos aglutinados serão excluídos e os títulos originais serão restaurados.", "Confirmar Desaglutinação")
		FWRestArea(aAreaE2)
		FWRestArea(aArea)
		Return Nil
	EndIf

	Processa({|| aRet := DsgExec(nMarcad)}, "Desaglutinação de Títulos", "Processando títulos selecionados...", .F.)

	FWRestArea(aAreaE2)
	FWRestArea(aArea)

	DsgLog(aRet[1], aRet[2], aRet[3])

	CloseBrowse()

Return Nil


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgExec
Executa o laço de desaglutinação dos títulos marcados.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@param nMarcad, numeric, Quantidade de títulos marcados
@return array, {aLog, nOk, nErro}
/*/
//-----------------------------------------------------------------------------
Static Function DsgExec(nMarcad)

	Local aLog    := {}
	Local cMotivo := ""
	Local cMsgRet := ""
	Local nErro   := 0
	Local nOk     := 0

	Default nMarcad := 0

	ProcRegua(nMarcad)

	(DSG_ALIAS)->(DbGoTop())

	While (DSG_ALIAS)->(!Eof())

		If Empty((DSG_ALIAS)->TMP_OK)
			(DSG_ALIAS)->(DbSkip())
			Loop
		EndIf

		IncProc("Desaglutinando " + AllTrim((DSG_ALIAS)->TMP_PREFIX) + "-" + AllTrim((DSG_ALIAS)->TMP_NUM) + "...")

		DbSelectArea("SE2")
		SE2->(DbGoTo((DSG_ALIAS)->TMP_RECNO))

		cMotivo := ""
		cMsgRet := ""

		If SE2->(Eof()) .Or. AllTrim(SE2->E2_NUM) != AllTrim((DSG_ALIAS)->TMP_NUM)
			nErro++
			AAdd(aLog, DsgLin("2", "Título não localizado. Atualize a consulta e tente novamente."))
		ElseIf !DsgVld(@cMotivo)
			nErro++
			AAdd(aLog, DsgLin("2", cMotivo))
		ElseIf EstAglut(.T., @cMsgRet)
			nOk++
			AAdd(aLog, DsgLin("1", "Desaglutinação realizada com sucesso."))
		Else
			nErro++
			AAdd(aLog, DsgLin("2", cMsgRet))
		EndIf

		(DSG_ALIAS)->(DbSkip())
	EndDo

Return {aLog, nOk, nErro}


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgConta
Retorna a quantidade de títulos marcados na tela de seleção.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@return numeric, Quantidade de títulos marcados
/*/
//-----------------------------------------------------------------------------
Static Function DsgConta()
	Local nMarcad := 0
	Local nRegAtu := (DSG_ALIAS)->(Recno())

	(DSG_ALIAS)->(DbGoTop())

	While (DSG_ALIAS)->(!Eof())
		If !Empty((DSG_ALIAS)->TMP_OK)
			nMarcad++
		EndIf
		(DSG_ALIAS)->(DbSkip())
	EndDo

	(DSG_ALIAS)->(DbGoTo(nRegAtu))

Return nMarcad


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgLin
Monta uma linha do log de processamento a partir do registro temporário.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@param cStatus, character, 1 = Sucesso / 2 = Não processado
@param cMsg, character, Mensagem da ocorrência
@return array, Linha do log
/*/
//-----------------------------------------------------------------------------
Static Function DsgLin(cStatus, cMsg)
	Local aLinha := {}

	AAdd(aLinha, IIf(cStatus == "1", "OK", "NAO PROC."))
	AAdd(aLinha, AllTrim((DSG_ALIAS)->TMP_FILIAL))
	AAdd(aLinha, AllTrim((DSG_ALIAS)->TMP_PREFIX))
	AAdd(aLinha, AllTrim((DSG_ALIAS)->TMP_NUM))
	AAdd(aLinha, AllTrim((DSG_ALIAS)->TMP_FORNEC) + "/" + AllTrim((DSG_ALIAS)->TMP_LOJA))
	AAdd(aLinha, AllTrim((DSG_ALIAS)->TMP_NOMFOR))
	AAdd(aLinha, (DSG_ALIAS)->TMP_VALOR)
	AAdd(aLinha, Left(AllTrim(cMsg), 200))

Return aLinha


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgVld
Valida se o título posicionado na SE2 pode ser desaglutinado.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@param cMotivo, character, Motivo do impedimento (passado por referência)
@return logical, .T. quando o título é elegível
/*/
//-----------------------------------------------------------------------------
Static Function DsgVld(cMotivo)

	Local lRet := .T.

	cMotivo := ""

	If !DsgOrig()
		cMotivo := "Título não gerado pela rotina de aglutinação do Cockpit de Pagamentos."
		lRet    := .F.
	EndIf

	If lRet .And. SE2->E2_SALDO <= 0
		cMotivo := "Título aglutinado já baixado. Cancele a baixa antes de desaglutinar."
		lRet    := .F.
	EndIf

	If lRet .And. SE2->E2_SALDO < SE2->E2_VALOR
		cMotivo := "Título aglutinado com baixas ou abatimentos parciais."
		lRet    := .F.
	EndIf

	// Verificação rigorosa contra a SEA, a mesma usada no processamento
	If lRet .And. !U_F010Rej()
		cMotivo := "Retorne o arquivo CNAB para que o título saia do borderô."
		lRet    := .F.
	EndIf

	DbSelectArea("SE2")

Return lRet


//-----------------------------------------------------------------------------
/*/{Protheus.doc} F010Rej
Indica se o título posicionado na SE2 teve o vínculo com o borderô removido,
situação dos títulos rejeitados no retorno CNAB ou cujo borderô foi desfeito
por manutenção.

@type function
@version 1.0
@author Saulo Colpa
@since 03/09/2026
@return logical, .T. quando não há registro do título na SEA
/*/
//-----------------------------------------------------------------------------
User Function F010Rej()

	Local aArea   := FWGetArea()
	Local aAreaEA := SEA->(FWGetArea())
	Local lRet    := .T.

	If !Empty(SE2->E2_NUMBOR)
		DbSelectArea("SEA")
		SEA->(DbSetOrder(1))
		If SEA->(DbSeek(FWxFilial("SEA", SE2->E2_FILIAL) + SE2->E2_NUMBOR + SE2->E2_PREFIXO + SE2->E2_NUM + ;
				SE2->E2_PARCELA + SE2->E2_TIPO + SE2->E2_FORNECE + SE2->E2_LOJA))
			lRet := .F.
		EndIf
	EndIf

	FWRestArea(aAreaEA)
	FWRestArea(aArea)

Return lRet


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgOrig
Verifica se o título posicionado na SE2 foi gerado pela rotina de aglutinação
do Cockpit de Pagamentos.

@type function
@version 1.0
@author Saulo Colpa
@since 25/08/2026
@return logical, .T. quando a origem é da rotina customizada
/*/
//-----------------------------------------------------------------------------
Static Function DsgOrig()

	Local cOrig := AllTrim(SE2->E2_ORIGEM)
	Local lRet  := .F.

	// Contempla as variações gravadas pela rotina de aglutinação conforme o
	// tamanho do campo no dicionário: F0102010, U_F01020 e U_F0102010
	lRet := (Left(cOrig, 8) == "F0102010") .Or. (Left(cOrig, 8) == "U_F01020")

	If !lRet
		lRet := ("F0102010" $ SE2->E2_HIST)
	EndIf

Return lRet


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgLog
Apresenta o resultado do processamento em massa.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@param aLog, array, Linhas do log
@param nOk, numeric, Quantidade processada com sucesso
@param nErro, numeric, Quantidade não processada
@return Nil
/*/
//-----------------------------------------------------------------------------
Static Function DsgLog(aLog, nOk, nErro)

	Local aCpoLog  := {}
	Local aEstru   := {}
	Local cAliasLg := GetNextAlias()
	Local cMark    := GetMark()
	Local cResumo  := ""
	Local lInverte := .F.
	Local nI       := 0
	Local oDlg
	Local oMrkLog
	Local oTmpLog

	Default nOk   := 0
	Default nErro := 0

	If Len(aLog) == 0
		Return Nil
	EndIf

	AAdd(aEstru, {"LOG_OK"    , "C", 002, 0})
	AAdd(aEstru, {"LOG_STATU" , "C", 010, 0})
	AAdd(aEstru, {"LOG_FILIAL", "C", TamSX3("E2_FILIAL")[1] , 0})
	AAdd(aEstru, {"LOG_PREFIX", "C", TamSX3("E2_PREFIXO")[1], 0})
	AAdd(aEstru, {"LOG_NUM"   , "C", TamSX3("E2_NUM")[1]    , 0})
	AAdd(aEstru, {"LOG_FORNEC", "C", 015, 0})
	AAdd(aEstru, {"LOG_NOMFOR", "C", TamSX3("E2_NOMFOR")[1] , 0})
	AAdd(aEstru, {"LOG_VALOR" , "N", 016, 2})
	AAdd(aEstru, {"LOG_MSG"   , "C", 200, 0})

	oTmpLog := FWTemporaryTable():New(cAliasLg)
	oTmpLog:SetFields(aEstru)
	oTmpLog:Create()

	For nI := 1 To Len(aLog)
		RecLock(cAliasLg, .T.)
		(cAliasLg)->LOG_OK     := ""
		(cAliasLg)->LOG_STATU  := aLog[nI, 1]
		(cAliasLg)->LOG_FILIAL := aLog[nI, 2]
		(cAliasLg)->LOG_PREFIX := aLog[nI, 3]
		(cAliasLg)->LOG_NUM    := aLog[nI, 4]
		(cAliasLg)->LOG_FORNEC := aLog[nI, 5]
		(cAliasLg)->LOG_NOMFOR := aLog[nI, 6]
		(cAliasLg)->LOG_VALOR  := aLog[nI, 7]
		(cAliasLg)->LOG_MSG    := aLog[nI, 8]
		(cAliasLg)->(MsUnlock())
	Next nI

	(cAliasLg)->(DbGoTop())

	aCpoLog := {;
		{ "LOG_OK"    , , ""            , "@!"},;
		{ "LOG_STATU" , , "Status"      , "@!"},;
		{ "LOG_FILIAL", , "Filial"      , "@!"},;
		{ "LOG_PREFIX", , "Prefixo"     , "@!"},;
		{ "LOG_NUM"   , , "Fatura"      , "@!"},;
		{ "LOG_FORNEC", , "Fornecedor"  , "@!"},;
		{ "LOG_NOMFOR", , "Razão Social", "@!"},;
		{ "LOG_VALOR" , , "Valor"       , "@E 999,999,999.99"},;
		{ "LOG_MSG"   , , "Ocorrência"  , "@!"} }

	cResumo := "Processados com sucesso: " + cValToChar(nOk) + "     |     Não processados: " + cValToChar(nErro)

	DEFINE MSDIALOG oDlg TITLE "Resultado da Desaglutinação de Títulos" FROM 000, 000 TO 350, 900 PIXEL

	@ 006, 006 SAY cResumo SIZE 400, 010 OF oDlg PIXEL

	oMrkLog := MsSelect():New(cAliasLg, "LOG_OK", "", aCpoLog, @lInverte, @cMark, {018, 005, 145, 440},,,,,)

	@ 152, 330 BUTTON "Exportar TXT" SIZE 050, 012 OF oDlg PIXEL ACTION (DsgTxt(aLog, nOk, nErro))
	@ 152, 385 BUTTON "Fechar"       SIZE 050, 012 OF oDlg PIXEL ACTION (oDlg:End())

	ACTIVATE MSDIALOG oDlg CENTERED

	DsgDrop(@oTmpLog)

	// Devolve o foco ao browse de seleção antes do encerramento em DsgProc
	If Select(DSG_ALIAS) > 0
		DbSelectArea(DSG_ALIAS)
	EndIf

Return Nil


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgTxt
Exporta o log de processamento para arquivo texto no servidor.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@param aLog, array, Linhas do log
@param nOk, numeric, Quantidade processada com sucesso
@param nErro, numeric, Quantidade não processada
@return Nil
/*/
//-----------------------------------------------------------------------------
Static Function DsgTxt(aLog, nOk, nErro)

	Local cArq   := "\system\F0102011_DESAGLUTINACAO_" + DtoS(Date()) + StrTran(Time(), ":", "") + ".TXT"
	Local cTexto := ""
	Local nI     := 0

	cTexto += "RESULTADO DA DESAGLUTINACAO DE TITULOS" + CRLF
	cTexto += "Data/Hora......: " + DtoC(Date()) + " " + Time() + CRLF
	cTexto += "Usuario........: " + AllTrim(cUsuario) + CRLF
	cTexto += "Filial acesso..: " + cFilAnt + " (processamento multi-filial)" + CRLF
	cTexto += "Processados....: " + cValToChar(nOk) + CRLF
	cTexto += "Nao processados: " + cValToChar(nErro) + CRLF
	cTexto += Replicate("-", 150) + CRLF

	For nI := 1 To Len(aLog)
		cTexto += PadR(aLog[nI, 1], 10) + " | "
		cTexto += PadR(aLog[nI, 2], 08) + " | "
		cTexto += PadR(aLog[nI, 3], 05) + " | "
		cTexto += PadR(aLog[nI, 4], 12) + " | "
		cTexto += PadR(aLog[nI, 5], 12) + " | "
		cTexto += PadR(aLog[nI, 6], 30) + " | "
		cTexto += PadL(Transform(aLog[nI, 7], "@E 999,999,999.99"), 16) + " | "
		cTexto += AllTrim(aLog[nI, 8]) + CRLF
	Next nI

	MemoWrite(cArq, cTexto)

	FWAlertSuccess("Arquivo gerado no servidor:" + CRLF + cArq, "Exportação concluída")

Return Nil


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgClose
Fecha a área da tabela temporária caso esteja aberta.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@return Nil
/*/
//-----------------------------------------------------------------------------
Static Function DsgClose()

	If Select(DSG_ALIAS) > 0
		(DSG_ALIAS)->(DbCloseArea())
	EndIf

Return Nil


//-----------------------------------------------------------------------------
/*/{Protheus.doc} DsgDrop
Elimina a tabela temporária utilizada na seleção.

@type function
@version 1.0
@author Saulo Colpa
@since 11/08/2026
@param oTmpTab, object, Objeto FWTemporaryTable
@return Nil
/*/
//-----------------------------------------------------------------------------
Static Function DsgDrop(oTmpTab)

	If ValType(oTmpTab) == "O"
		oTmpTab:Delete()
		oTmpTab := Nil
	EndIf

Return Nil


//-----------------------------------------------------------------------------
/*/{Protheus.doc} EstAglut
Rotina de Estorno de Aglutinação de Borderôs (Reverso da F0102010).

Objetivo:
1. Estornar o título aglutinado (Ex: AGC).
2. Restaurar os títulos originais e abatimentos.
3. Re-inserir os títulos originais no Borderô (SEA).

@type function
@version 2.0
@author     Wanderley M Silva
@since      19/12/2025
@param lAuto, logical, Executa sem interação com o usuário
@param cMsgRet, character, Mensagem de retorno (passada por referência)
@return logical, .T. quando o estorno foi concluído
/*/
//-----------------------------------------------------------------------------
Static Function EstAglut(lAuto, cMsgRet)

	Local aArea       := GetArea()
	Local aAreaSE2    := SE2->(GetArea())
	Local aAreaSEA    := SEA->(GetArea())
	Local cFatura     := SE2->E2_NUM
	Local cPrefFat    := SE2->E2_PREFIXO
	Local cTipoFat    := SE2->E2_TIPO
	Local cForn       := SE2->E2_FORNECE
	Local cLoja       := SE2->E2_LOJA
	Local cNumBor     := SE2->E2_NUMBOR
	Local cFilBor     := SE2->E2_FILIAL // Assume filial do titulo como do bordero
	Local aAreaAux    := {}
	Local cAbatim     := SuperGetMv("MV_ABATIM",.F.,"PA,NCC")
	Local cBlockP     := SuperGetMv("COA_DSGBLQ",.T.,"C")
	Local lAbat       := .F.
	Local nAbat       := 0
	Local lBordero    := SuperGetMv("COA_ESTBOR",.T.,.F.)
	Local lErroTrn    := .F.
	Local lRet        := .F.

	// Variáveis para recompor o SEA (Lidas do título aglutinador)
	Local cModPgto    := ""
	Local cTipoPag    := ""
	Local cPortado    := ""
	Local cAgencia    := ""
	Local cNumCon     := ""
	Local dDtBorde    := SE2->E2_EMISSAO
	Local cSituacao   := ""

	// Demais dados do registro do bordero, necessarios a recomposicao do SEA
	Local xXDtPag     := Nil
	Local xAprovad    := Nil
	Local xDtAprov    := Nil

	Local aAltBor     := {}
	Local nValLiq     := 0
	Local nSaldoRes   := 0

	Local cQuery      := ""
	Local cAliasFilhos:= ""
	Local lEncontrouSEA := .F.
	Local lConfirma   := .F.

	Default lAuto   := .F.
	Default cMsgRet := ""

	cMsgRet := ""

	// 1. VALIDAÇÃO INICIAL
	// Verifica se é um título de aglutinação gerado pela rotina
	// Verifica E2_ORIGEM ou E2_HIST se a origem não estiver gravada
	If !DsgOrig()
		cMsgRet := "Este título não parece ter sido gerado pela rotina de aglutinação customizada (Origem inválida). Estorno não permitido."
		If !lAuto
			FWAlertWarning(cMsgRet, "Atenção")
		EndIf
		Return .F.
	EndIf

	If SE2->E2_SALDO < SE2->E2_VALOR
		cMsgRet := "O título aglutinado já possui baixas ou abatimentos parciais. Faça o estorno dessas baixas antes de desfazer a aglutinação."
		If !lAuto
			FWAlertWarning(cMsgRet, "Atenção")
		EndIf
		Return .F.
	EndIf

	If lAuto
		lConfirma := .T.
	Else
		lConfirma := MsgYesNo("Deseja realmente estornar a aglutinação do título " + AllTrim(cPrefFat) + "-" + AllTrim(cFatura) + "?" + CRLF + ;
			"Isso excluirá este título e restaurará os títulos originais" + iif(lBordero," no Borderô " + cNumBor,"") + ".", "Confirmar Estorno")
	EndIf

	If lConfirma

		// 2. RECUPERAÇÃO DE DADOS DO BORDERÔ (Via SEA do Pai)
		// Precisamos saber qual Modelo/Tipo estava no SEA para devolver aos filhos
		DbSelectArea("SEA")
		SEA->(DbSetOrder(1)) // EA_FILIAL + EA_NUMBOR + EA_PREFIXO...
		If SEA->(DbSeek(FWxFilial("SEA", cFilBor) + cNumBor + cPrefFat + cFatura + SE2->E2_PARCELA + cTipoFat + cForn + cLoja))
			cModPgto  := SEA->EA_MODELO
			cTipoPag  := SEA->EA_TIPOPAG
			cPortado  := SEA->EA_PORTADO
			cAgencia  := SEA->EA_AGEDEP
			cNumCon   := SEA->EA_NUMCON
			dDtBorde  := SEA->EA_DATABOR
			cSituacao := SEA->EA_APROVAC
			xXDtPag   := SEA->EA_XDTPAG
			xAprovad  := SEA->EA_APROVAD
			xDtAprov  := SEA->EA_DTAPROV
			lEncontrouSEA := .T.
		Else
			// Se não achou no SEA, tenta pegar do próprio SE2 ou assume padrão
			cModPgto := "01"
			cPortado := SE2->E2_PORTADO
			If !lAuto
				FWAlertInfo("Atenção: Registro do borderô não encontrado para o título aglutinador. Os títulos originais serão restaurados com dados parciais.", "Aviso")
			EndIf
		EndIf

		// INÍCIO DA TRANSAÇÃO
		Begin Transaction

			// 3. EXCLUI O TÍTULO AGLUTINADOR (PAI)

			// Remove do SEA
			If lEncontrouSEA
				RecLock("SEA", .F.)
				SEA->(DbDelete())
				SEA->(MsUnlock())

				aAltBor := {}
				AAdd(aAltBor, {"MANUTENÇÃO BORDERÔ CP", "", "", "", ;
					" Efetuada exclusão do Título aglutinado " + AllTrim(cPrefFat) + "-" + AllTrim(cFatura) + ;
					" do borderô CP " + AllTrim(cNumBor)})
				FinaCONC(aAltBor)
			EndIf

			// Remove do SE2
			DbSelectArea("SE2") // Garante foco no pai
			If !RecLock("SE2", .F.)
				lErroTrn := .T.
				cMsgRet  := "Título aglutinado em uso por outro usuário ou processo. Estorno não realizado."
				DisarmTransaction()
				Break
			EndIf
			SE2->(DbDelete())
			SE2->(MsUnlock())

			// 4. RESTAURA OS TÍTULOS ORIGINAIS (FILHOS + ABATIMENTOS)

			cQuery := "SELECT R_E_C_N_O_ AS REC_SE2, E2_PREFIXO, E2_NUM, E2_PARCELA, E2_TIPO, E2_FORNECE, E2_LOJA, E2_VALLIQ "
			cQuery += " FROM " + RetSqlName("SE2") + " SE2 "
			cQuery += " WHERE SE2.D_E_L_E_T_ = ' ' "
			cQuery += " AND SE2.E2_FATURA = '" + cFatura + "' "
			cQuery += " AND SE2.E2_FATPREF = '" + cPrefFat + "' "
			cQuery += " ORDER BY CASE WHEN RTRIM(SE2.E2_TIPO) IN " + FormatIn(cAbatim, ",") + " THEN 0 ELSE 1 END, "
			cQuery += "          SE2.E2_FILIAL, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA "

			cAliasFilhos := GetNextAlias()
			MPSysOpenQuery(ChangeQuery(cQuery), cAliasFilhos)

			DbSelectArea("SE2")

			While (cAliasFilhos)->(!Eof())

				lAbat     := (RTrim((cAliasFilhos)->E2_TIPO) $ cAbatim)
				nAbat     := 0
				nValLiq   := 0
				nSaldoRes := 0

				SE2->(DbGoTo((cAliasFilhos)->REC_SE2))

				// Os abatimentos sao restaurados primeiro pela ordenacao da consulta.
				// O saldo do titulo principal recompoe o abatimento devolvido a cada
				// titulo de abatimento, evitando deducao em duplicidade.
				If !lAbat
					aAreaAux := SE2->(GetArea())
					nAbat    := SomaAbat(SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, "P", SE2->E2_MOEDA, , ;
						SE2->E2_FORNECE, SE2->E2_LOJA, , , SE2->E2_TIPO)
					RestArea(aAreaAux)
					DbSelectArea("SE2")
					SE2->(DbGoTo((cAliasFilhos)->REC_SE2))
				EndIf

				// --- A. Estorno Financeiro no SE2 ---
				If RecLock("SE2", .F.)

					// O valor liquido e a origem do saldo restaurado, por isso e
					// lido antes de qualquer gravacao e so depois zerado
					nValLiq   := SE2->E2_VALLIQ
					nSaldoRes := nValLiq + nAbat

					SE2->E2_SALDO   := nSaldoRes

					// Limpa campos de Baixa/Fatura
					SE2->E2_VALLIQ  := 0
					SE2->E2_BAIXA   := CtoD("//")
					SE2->E2_MOVIMEN := CtoD("//")
					SE2->E2_FATURA  := ""
					SE2->E2_FATPREF := ""
					SE2->E2_TIPOFAT := ""
					SE2->E2_DTFATUR := CtoD("//")
					SE2->E2_FLAGFAT := ""
					SE2->E2_FATFOR  := ""
					SE2->E2_FATLOJ  := ""

					// Mantem o bloqueio de pagamento, obrigando a analise do
					// motivo da rejeicao antes de novo envio ao bordero
					If SE2->(FieldPos("E2_XBLOCKP")) > 0
						SE2->E2_XBLOCKP := cBlockP
					EndIf

					// Restaura vínculo com Borderô no SE2
					// Apenas se NÃO for título de abatimento (PA/NCC) e se o
					// registro do borderô do título aglutinador foi localizado

					If lBordero .AND. lEncontrouSEA .AND. !lAbat
						SE2->E2_NUMBOR  := cNumBor
						SE2->E2_PORTADO := cPortado
						SE2->E2_DTBORDE := dDtBorde
					ElseIf !lEncontrouSEA .AND. AllTrim(SE2->E2_NUMBOR) == AllTrim(cNumBor)
						// Evita vínculo pendente no SE2 apontando para borderô inexistente na SEA
						SE2->E2_NUMBOR  := ""
						SE2->E2_DTBORDE := CtoD("//")
					EndIf

					SE2->(MsUnlock())
				Else
					// Sem o lock o titulo original nao seria restaurado, mas o
					// titulo aglutinado ja foi excluido. Desfaz tudo.
					lErroTrn := .T.
					cMsgRet  := "Título original " + AllTrim((cAliasFilhos)->E2_PREFIXO) + "-" + ;
						AllTrim((cAliasFilhos)->E2_NUM) + " em uso por outro usuário ou processo. Estorno não realizado."
					(cAliasFilhos)->(DbCloseArea())
					DisarmTransaction()
					Break
				EndIf

				// --- B. Reinsere no Borderô (SEA) ---
				// Apenas títulos principais (não abatimentos) voltam para o borderô.
				// Bloco inalcançável no fluxo atual: o critério de elegibilidade
				// exige ausência de registro na SEA, portanto lEncontrouSEA é
				// sempre falso. Mantido íntegro para o caso de a regra mudar.

				If lBordero .AND. lEncontrouSEA .AND. !lAbat

					DbSelectArea("SEA")
					// Verifica se já não existe (por segurança de reprocessamento)
					If !SEA->(DbSeek(FWxFilial("SEA", cFilBor) + cNumBor + (cAliasFilhos)->E2_PREFIXO + (cAliasFilhos)->E2_NUM + ;
							(cAliasFilhos)->E2_PARCELA + (cAliasFilhos)->E2_TIPO + (cAliasFilhos)->E2_FORNECE + (cAliasFilhos)->E2_LOJA))

						If RecLock("SEA", .T.)
							SEA->EA_FILIAL  := cFilBor // Filial Original
							SEA->EA_NUMBOR  := cNumBor
							SEA->EA_PREFIXO := (cAliasFilhos)->E2_PREFIXO
							SEA->EA_NUM     := (cAliasFilhos)->E2_NUM
							SEA->EA_PARCELA := (cAliasFilhos)->E2_PARCELA
							SEA->EA_TIPO    := (cAliasFilhos)->E2_TIPO
							SEA->EA_FORNECE := (cAliasFilhos)->E2_FORNECE
							SEA->EA_LOJA    := (cAliasFilhos)->E2_LOJA

							// Dados recuperados do Pai Aglutinador
							SEA->EA_MODELO  := cModPgto
							SEA->EA_TIPOPAG := cTipoPag
							SEA->EA_PORTADO := cPortado
							SEA->EA_AGEDEP  := cAgencia
							SEA->EA_NUMCON  := cNumCon
							SEA->EA_DATABOR := dDtBorde
							SEA->EA_APROVAC := cSituacao
							SEA->EA_CART    := "P"
							SEA->EA_FILORIG := cFilBor
							SEA->EA_ORIGEM  := "F0102011"

							// Demais campos de controle, equivalentes aos gravados
							// pela rotina de aglutinação na inclusão no borderô
							SEA->EA_SALDO   := nSaldoRes
							SEA->EA_BORAPI  := "N"
							SEA->EA_IDTRANS := 0

							If xXDtPag != Nil
								SEA->EA_XDTPAG := xXDtPag
							EndIf
							If xAprovad != Nil
								SEA->EA_APROVAD := xAprovad
							EndIf
							If xDtAprov != Nil
								SEA->EA_DTAPROV := xDtAprov
							EndIf

							If SEA->(FieldPos("EA_VERSAO")) > 0
								SEA->EA_VERSAO := "0001"
							EndIf

							SEA->(MsUnlock())

							aAltBor := {}
							AAdd(aAltBor, {"MANUTENÇÃO BORDERÔ CP", "", "", "", ;
								" Efetuada reinclusão do Título a Pagar " + ;
								AllTrim((cAliasFilhos)->E2_PREFIXO) + "-" + AllTrim((cAliasFilhos)->E2_NUM) + ;
								" no borderô CP " + AllTrim(cNumBor)})
							FinaCONC(aAltBor)
						EndIf
					EndIf
					DbSelectArea("SE2") // Volta foco
				EndIf

				(cAliasFilhos)->(DbSkip())
			EndDo

			(cAliasFilhos)->(DbCloseArea())

		End Transaction

		lRet := !lErroTrn

		If lErroTrn
			If !lAuto
				Help(, , "F0102011", , cMsgRet, 1, 0, , , , , , ;
					{"Verifique se o título está sendo utilizado em outra estação ou processo e repita a operação."})
			EndIf
		ElseIf !lAuto
			If lBordero .And. lEncontrouSEA
				FWAlertSuccess("Estorno realizado com sucesso!" + CRLF + "Títulos originais restaurados ao borderô " + cNumBor + ".", "Sucesso")
			Else
				FWAlertWarning("Estorno realizado com sucesso!" + CRLF + "Títulos originais restaurados não foram reinseridos no borderô.", "Atenção")
			EndIF
		EndIf
	Else
		cMsgRet := "Operação cancelada pelo usuário."
	EndIf

	RestArea(aAreaSEA)
	RestArea(aAreaSE2)
	RestArea(aArea)

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F010VTit
Visualiza os títulos de origem (filhos) que compõem a fatura aglutinada.
Exibe em uma janela modal semelhante ao padrão do sistema.

@author     Wanderley M Silva
@since      22/12/2025
/*/
//-----------------------------------------------------------------------------
User Function F010VTit()
	Local oDlg
	Local oMarkVis
	Local cMark      := GetMark()
	Local lInverte   := .F.
	Local cAliasVis  := "TRBVIS"
	Local _struVis   := {}
	Local aCpoVis    := {}

	Local cFatura    := SE2->E2_NUM
	Local cFatPref   := SE2->E2_PREFIXO
	Local cFilSE2    := FWxFilial("SE2", SE2->E2_FILIAL)

	Local cQry       := ""
	Local cAliasQry  := GetNextAlias()

	Local oTmpTab1

	// 1. Validação
	If Empty(cFatura) .Or. Empty(cFatPref)
		Return
	EndIf

	// 2. Definição da Estrutura da Tabela Temporária (Igual ao CAFINA01)
	AADD(_struVis, { "OK"        , "C", 02, 0 })
	AADD(_struVis, { "E2_PREFIXO", "C", 03, 0 })
	AADD(_struVis, { "E2_NUM"    , "C", 09, 0 })
	AADD(_struVis, { "E2_PARCELA", "C", 02, 0 })
	AADD(_struVis, { "E2_TIPO"   , "C", 03, 0 })
	AADD(_struVis, { "E2_FORNECE", "C", 06, 0 })
	AADD(_struVis, { "E2_LOJA"   , "C", 02, 0 })
	AADD(_struVis, { "E2_NOMFOR" , "C", 20, 0 })
	AADD(_struVis, { "E2_EMISSAO", "D", 08, 0 })
	AADD(_struVis, { "E2_VENCTO" , "D", 08, 0 })
	AADD(_struVis, { "E2_VALOR"  , "N", 12, 2 })
	AADD(_struVis, { "E2_VALLIQ" , "N", 12, 2 })

	// Cria o Arquivo Temporário
	U_CriaTabelaTemp(@oTmpTab1, cAliasVis, _struVis, Nil)

	// 3. Popula a Tabela Temporária com dados da SE2
	cQry := "SELECT E2_PREFIXO, E2_NUM, E2_PARCELA, E2_TIPO, E2_FORNECE, E2_LOJA, E2_NOMFOR, "
	cQry += "       E2_EMISSAO, E2_VENCTO, E2_VALOR, E2_VALLIQ "
	cQry += " FROM " + RetSqlName("SE2") + " SE2 "
	cQry += " WHERE SE2.D_E_L_E_T_ = ' ' "
	cQry += " AND E2_FATURA = '" + cFatura + "' "
	cQry += " AND E2_FATPREF = '" + cFatPref + "' "
	cQry += " AND E2_FILIAL = '" + cFilSE2 + "' "
	cQry += " ORDER BY E2_TIPO, E2_NUM, E2_PARCELA "

	cQry := ChangeQuery(cQry)
	MPSysOpenQuery(cQry, cAliasQry)

	If (cAliasQry)->(EOF())
		MsgInfo("Não foram encontrados títulos vinculados a esta fatura.", "Atenção")
	Else
		While (cAliasQry)->(!EOF())
			RecLock(cAliasVis, .T.)
			(cAliasVis)->OK         := "" // Sem marca
			(cAliasVis)->E2_PREFIXO := (cAliasQry)->E2_PREFIXO
			(cAliasVis)->E2_NUM     := (cAliasQry)->E2_NUM
			(cAliasVis)->E2_PARCELA := (cAliasQry)->E2_PARCELA
			(cAliasVis)->E2_TIPO    := (cAliasQry)->E2_TIPO
			(cAliasVis)->E2_FORNECE := (cAliasQry)->E2_FORNECE
			(cAliasVis)->E2_LOJA    := (cAliasQry)->E2_LOJA
			(cAliasVis)->E2_NOMFOR  := (cAliasQry)->E2_NOMFOR
			(cAliasVis)->E2_EMISSAO := StoD((cAliasQry)->E2_EMISSAO)
			(cAliasVis)->E2_VENCTO  := StoD((cAliasQry)->E2_VENCTO)
			(cAliasVis)->E2_VALOR   := (cAliasQry)->E2_VALOR
			(cAliasVis)->E2_VALLIQ  := (cAliasQry)->E2_VALLIQ
			MsUnlock()
			(cAliasQry)->(DbSkip())
		EndDo

		(cAliasQry)->(DbCloseArea())
		(cAliasVis)->(DbGoTop())

		// 4. Configuração das Colunas do MsSelect
		aCpoVis := {;
			{ "OK"        , , ""            , "@!"},;
			{ "E2_PREFIXO", , "Prefixo"     , "@!"},;
			{ "E2_NUM"    , , "Número"      , "@!"},;
			{ "E2_PARCELA", , "Parc"        , "@!"},;
			{ "E2_TIPO"   , , "Tipo"        , "@!"},;
			{ "E2_FORNECE", , "Forn."       , "@!"},;
			{ "E2_LOJA"   , , "Lj"          , "@!"},;
			{ "E2_NOMFOR" , , "Razão Social", "@!"},;
			{ "E2_EMISSAO", , "Emissão"     , "@D"},;
			{ "E2_VENCTO" , , "Vencto Orig.", "@D"},;
			{ "E2_VALOR"  , , "Valor Orig." , "@E 999,999,999.99"},;
			{ "E2_VALLIQ" , , "Vlr Baixado" , "@E 999,999,999.99"} }

		// 5. Interface Visual
		DEFINE MSDIALOG oDlg TITLE "Detalhes da Aglutinação: " + AllTrim(cFatPref) + "-" + AllTrim(cFatura) FROM 000,000 TO 310,800 PIXEL

		oMarkVis := MsSelect():New(cAliasVis, "OK", "", aCpoVis, @lInverte, @cMark, {05, 05, 130, 395},,,,,)

		// Botão Sair
		@ 135, 345 BUTTON "Fechar" SIZE 050, 015 OF oDlg PIXEL ACTION (oDlg:End())

		ACTIVATE MSDIALOG oDlg CENTERED

	Endif

	If Select(cAliasQry) > 0
		(cAliasQry)->(DbCloseArea())
	EndIf
	If ValType(oTmpTab1)	==	"O"
		oTmpTab1:Delete() //Exclui a temporária
	Endif

Return


/*/{Protheus.doc} F010Visu
    - Visualiza o titulo posicionado
    @type  Function
    @author Gilvan Reis
    @since 06/08/2025
/*/
User Function F010Visu()

	Local aArea       := FWGetArea()
	Local aAreaE2     := SE2->(FWGetArea())
	Local nOpcao      := 0
	lOCAL nRECSE2     := SE2->(RECNO())

	Private cCadastro 	:= "Fatura Aglutinada"

	SE2->(dbGoto(nRECSE2))

	//Chama a função
	nOpcao := AxVisual("SE2",nRECSE2,2)

	FWRestArea(aAreaE2)
	FWRestArea(aArea)

Return .T.
