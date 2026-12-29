#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121603
Grava rastro append-only na P55 (muro COMEX-EIC01).
P55_OPERAC recebe o codigo 1. P55_DSCOPE recebe Adiantamento ao Fornecedor.
Na operacao 2, acao C grava a associacao com os valores recebidos.
Na operacao 2, acao A grava a geracao do titulo INV no embarque ou desembaraço.
Na operacao 4 grava o repatriamento (titulo a receber). Nao herda bloqueio
e nao preenche P55_RECWB. A chave ativa e P55_RECE1.
P55_ACAO recebe a letra. P55_DSCACA recebe o nome da acao.
A gravacao e feita por U_F0121609: a linha nova vira a ativa do titulo
e, nas operacoes 1 e 2, herda P55_BLOQUE e P55_CHAVEA da ativa anterior.
SE2 so e usado se estiver posicionado no titulo do evento.
Se a tabela ou o campo nao existir, retorna .F. e nao aborta o processo.

@type function
@author Pedro Henrique
@since 16/09/2026
@version 2.7.0
@param cAcao, character, letra A/B/C/D/E/F; na operacao 2, A ou C; na operacao 4, A/B/C/D/G/H/I
@param cOper, character, operacao 1, 2 ou 4; default 1
@param aCampos, array, pares {campo, valor} usados na operacao 2 acao C e na operacao 4
@return logical, .T. se gravou
/*/
//-------------------------------------------------------------------
User Function F0121603(cAcao, cOper, aCampos)
	Local lRet := .F.
	Local aArea := {}
	Local lSe2Ok := .F.
	Local cNum := ""
	Local cTipo := ""
	Local cParc := ""
	Local cHawb := ""
	Local cForn := ""
	Local cLoja := ""
	Local cMoeda := ""
	Local cFilOri := ""
	Local cAcaoTxt := ""
	Local aPares := {}
	Local aGrv := {}
	Local nRecWA := 0
	Local nRecWB := 0
	Local nRecSE2 := 0

	Default cAcao := "A"
	Default cOper := "1"
	Default aCampos := {}

	If ValType(aCampos) <> "A"
		aCampos := {}
	EndIf
	If AllTrim(cOper) == "2"
		If Upper(AllTrim(cAcao)) == "A"
			Return F21603Op2A()
		EndIf
		Return F21603Op2(cAcao, aCampos)
	EndIf
	If AllTrim(cOper) == "4"
		Return F21603Op4(cAcao, aCampos)
	EndIf

	aArea := GetArea()
	cAcao := Upper(AllTrim(cAcao))
	cAcaoTxt := F21603Acao(cAcao)
	If Empty(cAcaoTxt)
		RestArea(aArea)
		Return .F.
	EndIf

	If !FindFunction("U_F0121601") .Or. !U_F0121601()
		RestArea(aArea)
		Return .F.
	EndIf
	If !FindFunction("U_F0121609")
		RestArea(aArea)
		Return .F.
	EndIf

	If Select("SWA") > 0
		cHawb := SWA->WA_HAWB
		nRecWA := SWA->(RecNo())
		cFilOri := xFilial("SWA")
	EndIf

	If Select("SWB") > 0
		If Empty(cHawb)
			cHawb := SWB->WB_HAWB
		EndIf
		cForn := SWB->WB_FORN
		cLoja := SWB->WB_LOJA
		cMoeda := SWB->WB_MOEDA
		If SWB->(FieldPos("WB_NUMDUP")) > 0
			cNum := SWB->WB_NUMDUP
		EndIf
		If SWB->(FieldPos("WB_TIPOTIT")) > 0
			cTipo := SWB->WB_TIPOTIT
		EndIf
		If SWB->(FieldPos("WB_PARCELA")) > 0
			cParc := SWB->WB_PARCELA
		EndIf
		If SWB->(FieldPos("WB_FILORIG")) > 0 .And. !Empty(SWB->WB_FILORIG)
			cFilOri := SWB->WB_FILORIG
		EndIf
		nRecWB := SWB->(RecNo())
		If Empty(cFilOri)
			cFilOri := xFilial("SWB")
		EndIf
	EndIf

	If Select("TRB") > 0
		If Empty(cHawb) .And. TRB->(FieldPos("WB_HAWB")) > 0
			cHawb := TRB->WB_HAWB
		EndIf
		If Empty(cParc) .And. TRB->(FieldPos("WB_PARCELA")) > 0
			cParc := TRB->WB_PARCELA
		EndIf
		If Empty(cForn) .And. TRB->(FieldPos("WB_FORN")) > 0
			cForn := TRB->WB_FORN
		EndIf
		If Empty(cLoja) .And. TRB->(FieldPos("WB_LOJA")) > 0
			cLoja := TRB->WB_LOJA
		EndIf
		If Empty(cMoeda) .And. TRB->(FieldPos("WB_MOEDA")) > 0
			cMoeda := TRB->WB_MOEDA
		EndIf
		If Empty(cNum) .And. TRB->(FieldPos("WB_NUMDUP")) > 0
			cNum := TRB->WB_NUMDUP
		EndIf
		If Empty(cTipo) .And. TRB->(FieldPos("WB_TIPOTIT")) > 0
			cTipo := TRB->WB_TIPOTIT
		EndIf
	EndIf

	lSe2Ok := F21603Se2Ok()
	If lSe2Ok
		If Empty(cNum)
			cNum := SE2->E2_NUM
		EndIf
		If Empty(cTipo)
			cTipo := SE2->E2_TIPO
		EndIf
		If Empty(cForn)
			cForn := SE2->E2_FORNECE
		EndIf
		If Empty(cLoja)
			cLoja := SE2->E2_LOJA
		EndIf
		nRecSE2 := SE2->(RecNo())
	ElseIf Type("M->E2_PREFIXO") == "C"
		If Empty(cNum)
			cNum := M->E2_NUM
		EndIf
		If Empty(cTipo)
			cTipo := M->E2_TIPO
		EndIf
		If Empty(cForn)
			cForn := M->E2_FORNECE
		EndIf
		If Empty(cLoja)
			cLoja := M->E2_LOJA
		EndIf
	EndIf

	If Empty(cFilOri)
		cFilOri := xFilial("SWB")
	EndIf

	aAdd(aPares, {"P55_OPERAC", "1"})
	aAdd(aPares, {"P55_DSCOPE", "Adiantamento ao Fornecedor"})
	aAdd(aPares, {"P55_ACAO", cAcao})
	aAdd(aPares, {"P55_DSCACA", cAcaoTxt})
	aAdd(aPares, {"P55_FILORI", cFilOri})
	aAdd(aPares, {"P55_WAHAWB", cHawb})
	aAdd(aPares, {"P55_WBPARC", cParc})
	aAdd(aPares, {"P55_MOEDA", cMoeda})
	aAdd(aPares, {"P55_FORN", cForn})
	aAdd(aPares, {"P55_LOJA", cLoja})
	aAdd(aPares, {"P55_NUMSE2", cNum})
	aAdd(aPares, {"P55_TIPSE2", cTipo})
	aAdd(aPares, {"P55_RECWA", nRecWA})
	aAdd(aPares, {"P55_RECWB", nRecWB})
	aAdd(aPares, {"P55_RECE2", nRecSE2})

	aGrv := U_F0121609(aPares, .T., 0)
	lRet := aGrv[1]

	RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Acao
Converte a letra da acao no nome gravado em P55_DSCACA.

@type static function
@author Pedro Henrique
@since 23/09/2026
@version 1.1.0
@param cLetra, character, letra A-F
@return character, nome da acao ou vazio se invalida
/*/
//-------------------------------------------------------------------
Static Function F21603Acao(cLetra)
	Local cTxt := ""

	Do Case
		Case cLetra == "A"
			cTxt := "Incluir Parcela"
		Case cLetra == "B"
			cTxt := "Excluir Parcela"
		Case cLetra == "C"
			cTxt := "Liquidar"
		Case cLetra == "D"
			cTxt := "Estornar"
		Case cLetra == "E"
			cTxt := "Eliminar Saldo"
		Case cLetra == "F"
			cTxt := "Estornar Eliminar Saldo"
	EndCase

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Se2Ok
Indica se o SE2 esta posicionado no titulo EIC PR/PA do evento.
Select("SE2")>0 sozinho nao e suficiente.

@type static function
@author Pedro Henrique
@since 16/09/2026
@version 1.1.0
@return logical, .T. se o RecNo corrente e o titulo do evento
/*/
//-------------------------------------------------------------------
Static Function F21603Se2Ok()
	Local lOk := .F.
	Local cPref := ""
	Local cTipo := ""

	If Select("SE2") == 0
		Return .F.
	EndIf
	If SE2->(Eof()) .Or. SE2->(RecNo()) <= 0
		Return .F.
	EndIf
	If Empty(SE2->E2_NUM)
		Return .F.
	EndIf

	cPref := AllTrim(SE2->E2_PREFIXO)
	cTipo := AllTrim(SE2->E2_TIPO)
	If cPref <> "EIC"
		Return .F.
	EndIf
	If !(cTipo $ "PR/PA")
		Return .F.
	EndIf

	lOk := .T.

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Op2
Grava rastro de associacao Invoice x Adiantamento.
P55_OPERAC 2, P55_DSCOPE Invoice Embarque, P55_ACAO C.
Nao usa o filtro de tipo F. Exige callstack EICAP100.
aCampos traz os valores capturados na confirmacao da associacao.
Grava por U_F0121609, herdando o bloqueio da ativa anterior.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.1.0
@param cAcao, character, letra C
@param aCampos, array, pares {campo, valor}
@return logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F21603Op2(cAcao, aCampos)
	Local lRet := .F.
	Local aArea := {}
	Local aPares := {}
	Local aGrv := {}
	Local nI := 0

	Default cAcao := ""
	Default aCampos := {}

	aArea := GetArea()
	cAcao := Upper(AllTrim(cAcao))
	If cAcao <> "C"
		RestArea(aArea)
		Return .F.
	EndIf
	If !FwIsInCallStack("EICAP100")
		RestArea(aArea)
		Return .F.
	EndIf
	If ValType(aCampos) <> "A"
		aCampos := {}
	EndIf
	If !FindFunction("U_F0121609")
		RestArea(aArea)
		Return .F.
	EndIf

	aAdd(aPares, {"P55_OPERAC", "2"})
	aAdd(aPares, {"P55_DSCOPE", "Invoice Embarque"})
	aAdd(aPares, {"P55_ACAO", "C"})
	aAdd(aPares, {"P55_DSCACA", "Associar x Adiant. Fornec."})
	For nI := 1 To Len(aCampos)
		If ValType(aCampos[nI]) == "A" .And. Len(aCampos[nI]) >= 2
			aAdd(aPares, {aCampos[nI][1], aCampos[nI][2]})
		EndIf
	Next nI

	aGrv := U_F0121609(aPares, .T., 0)
	lRet := aGrv[1]

	RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Op2A
Grava o titulo INV gerado no embarque ou no desembaraço.
P55_OPERAC 2, P55_DSCOPE Invoice Embarque, P55_ACAO A.
Exige callstack EICDI501 ou EICDI502.
Nao preenche P55_RECWB nem P55_RECE2. A chave ativa e P55_RECSE2.
Herda P55_BLOQUE e P55_CHAVEA da ativa anterior do mesmo recno.
Na primeira geracao os dois nascem vazios e P55_ATIVO nasce S.
Falha da P55 devolve .F. e nao aborta o FINA050.

@type static function
@author Pedro Henrique
@since 28/10/2026
@version 1.0.0
@return logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F21603Op2A()
	Local lRet := .F.
	Local aArea := {}
	Local aPares := {}
	Local aGrv := {}
	Local cFilOri := ""
	Local cHawb := ""
	Local cMoeda := ""
	Local nRecW6 := 0
	Local nRecSE2 := 0
	Local lSw6 := .F.
	Local lSw9 := .F.

	aArea := GetArea()
	If !(FwIsInCallStack("EICDI501") .Or. FwIsInCallStack("EICDI502"))
		RestArea(aArea)
		Return .F.
	EndIf
	If !FindFunction("U_F0121609")
		RestArea(aArea)
		Return .F.
	EndIf
	If Select("SE2") == 0 .Or. SE2->(Eof()) .Or. SE2->(RecNo()) <= 0 .Or. Empty(SE2->E2_NUM)
		RestArea(aArea)
		Return .F.
	EndIf
	If AllTrim(SE2->E2_TIPO) <> "INV"
		RestArea(aArea)
		Return .F.
	EndIf

	nRecSE2 := SE2->(RecNo())
	lSw6 := Select("SW6") > 0 .And. SW6->(!Eof()) .And. SW6->(RecNo()) > 0 .And. !SW6->(Deleted()) .And. !Empty(SW6->W6_HAWB)
	If lSw6
		cFilOri := xFilial("SW6")
		cHawb := SW6->W6_HAWB
		nRecW6 := SW6->(RecNo())
	Else
		cFilOri := SE2->E2_FILIAL
	EndIf

	lSw9 := lSw6 .And. Select("SW9") > 0 .And. SW9->(!Eof()) .And. SW9->(RecNo()) > 0 .And. !SW9->(Deleted())
	If lSw9 .And. SW9->(FieldPos("W9_HAWB")) > 0 .And. AllTrim(SW9->W9_HAWB) == AllTrim(cHawb)
		If SW9->(FieldPos("W9_MOE_FOB")) > 0
			cMoeda := SW9->W9_MOE_FOB
		EndIf
	EndIf

	aAdd(aPares, {"P55_OPERAC", "2"})
	aAdd(aPares, {"P55_DSCOPE", "Invoice Embarque"})
	aAdd(aPares, {"P55_ACAO", "A"})
	aAdd(aPares, {"P55_DSCACA", "Geração título tipo INV"})
	aAdd(aPares, {"P55_FILORI", cFilOri})
	If !Empty(cHawb)
		aAdd(aPares, {"P55_W6HAWB", cHawb})
	EndIf
	If nRecW6 > 0
		aAdd(aPares, {"P55_RECW6", nRecW6})
	EndIf
	aAdd(aPares, {"P55_WBPARC", SE2->E2_PARCELA})
	If !Empty(cMoeda)
		aAdd(aPares, {"P55_MOEDA", cMoeda})
	EndIf
	aAdd(aPares, {"P55_FORN", SE2->E2_FORNECE})
	aAdd(aPares, {"P55_LOJA", SE2->E2_LOJA})
	aAdd(aPares, {"P55_NUMSE2", SE2->E2_NUM})
	aAdd(aPares, {"P55_TIPSE2", SE2->E2_TIPO})
	aAdd(aPares, {"P55_RECSE2", nRecSE2})

	aGrv := U_F0121609(aPares, .T., 0)
	lRet := aGrv[1]

	RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Op4
Grava rastro do repatriamento. P55_OPERAC 4, P55_DSCOPE Repatriamento.
A chave ativa e o RecNo da SE1 em P55_RECE1. Nao preenche P55_RECWB,
P55_BLOQUE nem P55_CHAVEA e nao herda bloqueio.
No cambio, le a P56 posicionada. Na rotina F0121801, usa a SE1 do
titulo corrente. aCampos complementa a associacao e pode repetir P55_MOEDA.
Sem o campo P55_RECE1, nao grava e nao aborta o processo.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@param cAcao, character, letra A, B, C, D, G, H ou I
@param aCampos, array, pares {campo, valor} da associacao
@return logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F21603Op4(cAcao, aCampos)
	Local lRet := .F.
	Local aArea := {}
	Local aAreaP56 := {}
	Local aAreaSE1 := {}
	Local aPares := {}
	Local aGrv := {}
	Local cAcaoTxt := ""
	Local cNum := ""
	Local cTipo := ""
	Local cMoeda := ""
	Local cFilOri := ""
	Local cPref := ""
	Local cParc := ""
	Local nRecSE1 := 0
	Local nI := 0
	Local lP56 := .F.
	Local lCambio := .F.

	Default cAcao := ""
	Default aCampos := {}

	aArea := GetArea()
	cAcao := Upper(AllTrim(cAcao))
	cAcaoTxt := F21603Ac4(cAcao)
	If Empty(cAcaoTxt)
		RestArea(aArea)
		Return .F.
	EndIf
	If ValType(aCampos) <> "A"
		aCampos := {}
	EndIf
	If !FindFunction("U_F0121609")
		RestArea(aArea)
		Return .F.
	EndIf

	lCambio := FwIsInCallStack("EICAP100")
	lP56 := Select("P56") > 0 .And. !P56->(Eof()) .And. P56->(RecNo()) > 0 .And. !P56->(Deleted()) .And. !Empty(P56->P56_E1NUM)
	If lP56
		aAreaP56 := P56->(GetArea())
		cPref := P56->P56_E1PREF
		cNum := P56->P56_E1NUM
		cParc := P56->P56_E1PARC
		cTipo := P56->P56_E1TIPO
		cMoeda := P56->P56_E1MOED
	EndIf
	If Select("SE1") > 0
		aAreaSE1 := SE1->(GetArea())
	EndIf

	If lCambio
		If lP56 .And. F21603Casa(cPref, cNum, cParc, cTipo)
			nRecSE1 := SE1->(RecNo())
			cFilOri := SE1->E1_FILIAL
		ElseIf lP56
			nRecSE1 := F21603Rec1(cPref, cNum, cParc, cTipo)
		EndIf
	ElseIf lP56 .And. F21603Casa(cPref, cNum, cParc, cTipo)
		nRecSE1 := SE1->(RecNo())
		cFilOri := SE1->E1_FILIAL
	ElseIf F21603Se1Rp() .Or. F21603Mod()
		nRecSE1 := SE1->(RecNo())
		cNum := SE1->E1_NUM
		cTipo := SE1->E1_TIPO
		cFilOri := SE1->E1_FILIAL
		cMoeda := F21603MoeM()
	ElseIf lP56
		nRecSE1 := F21603Rec1(cPref, cNum, cParc, cTipo)
	EndIf

	If nRecSE1 > 0 .And. Empty(cFilOri) .And. Select("SE1") > 0
		SE1->(DbGoto(nRecSE1))
		If !SE1->(Eof()) .And. SE1->(RecNo()) == nRecSE1
			cFilOri := SE1->E1_FILIAL
			If Empty(cNum)
				cNum := SE1->E1_NUM
			EndIf
			If Empty(cTipo)
				cTipo := SE1->E1_TIPO
			EndIf
		EndIf
	EndIf

	If nRecSE1 <= 0 .Or. Empty(cNum)
		ConOut("[F0121603] - SE1 do repatriamento nao localizada. Acao " + cAcao + ": " + DToC(Date()) + " " + Time())
		If Len(aAreaSE1) > 0
			RestArea(aAreaSE1)
		EndIf
		If Len(aAreaP56) > 0
			RestArea(aAreaP56)
		EndIf
		RestArea(aArea)
		Return .F.
	EndIf

	If Empty(cFilOri)
		cFilOri := xFilial("SE1")
	EndIf
	If Empty(cMoeda)
		cMoeda := F21603MoeM()
	EndIf

	aAdd(aPares, {"P55_OPERAC", "4"})
	aAdd(aPares, {"P55_DSCOPE", "Repatriamento"})
	aAdd(aPares, {"P55_ACAO", cAcao})
	aAdd(aPares, {"P55_DSCACA", cAcaoTxt})
	aAdd(aPares, {"P55_FILORI", cFilOri})
	aAdd(aPares, {"P55_MOEDA", cMoeda})
	aAdd(aPares, {"P55_NUMSE2", cNum})
	aAdd(aPares, {"P55_TIPSE2", cTipo})
	if P55->(FieldPos("P55_RECE1")) > 0
		aAdd(aPares, {"P55_RECE1", nRecSE1})
	EndIf
	For nI := 1 To Len(aCampos)
		If F21603Ass(aCampos[nI])
			aAdd(aPares, {Upper(AllTrim(aCampos[nI][1])), aCampos[nI][2]})
		EndIf
	Next nI

	aGrv := U_F0121609(aPares, .F., 0)
	lRet := aGrv[1]

	If Len(aAreaSE1) > 0
		RestArea(aAreaSE1)
	EndIf
	If Len(aAreaP56) > 0
		RestArea(aAreaP56)
	EndIf
	RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Ac4
Nome da acao do repatriamento gravado em P55_DSCACA.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@param cLetra, character, letra da acao
@return character, nome ou vazio se invalida
/*/
//-------------------------------------------------------------------
Static Function F21603Ac4(cLetra)
	Local cTxt := ""

	Do Case
		Case cLetra == "A"
			cTxt := "Incluir"
		Case cLetra == "B"
			cTxt := "Excluir"
		Case cLetra == "C"
			cTxt := "Liquidar"
		Case cLetra == "D"
			cTxt := "Estornar Liquidacao"
		Case cLetra == "G"
			cTxt := "Alterar"
		Case cLetra == "H"
			cTxt := "Compensar"
		Case cLetra == "I"
			cTxt := "Estornar Compensacao"
	EndCase

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Casa
Indica se a SE1 corrente e o titulo da P56 informada.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@param cPref, character, prefixo
@param cNum, character, numero
@param cParc, character, parcela
@param cTipo, character, tipo
@return logical, .T. se a chave confere
/*/
//-------------------------------------------------------------------
Static Function F21603Casa(cPref, cNum, cParc, cTipo)
	Local lOk := .F.

	If Select("SE1") == 0 .Or. SE1->(Eof()) .Or. SE1->(RecNo()) <= 0 .Or. Empty(SE1->E1_NUM)
		Return .F.
	EndIf
	lOk := AllTrim(SE1->E1_PREFIXO) == AllTrim(cPref)
	lOk := lOk .And. AllTrim(SE1->E1_NUM) == AllTrim(cNum)
	lOk := lOk .And. AllTrim(SE1->E1_PARCELA) == AllTrim(cParc)
	lOk := lOk .And. AllTrim(SE1->E1_TIPO) == AllTrim(cTipo)

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Se1Rp
Indica se a SE1 corrente nasceu no repatriamento.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@return logical, .T. se a origem e F01218
/*/
//-------------------------------------------------------------------
Static Function F21603Se1Rp()
	Local lOk := .F.

	If Select("SE1") == 0 .Or. SE1->(Eof()) .Or. SE1->(RecNo()) <= 0 .Or. Empty(SE1->E1_NUM)
		Return .F.
	EndIf
	If SE1->(FieldPos("E1_ORIGEM")) == 0
		Return .F.
	EndIf
	lOk := Left(SE1->E1_ORIGEM, 6) == "F01218"

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Mod
Indica se a SE1 corrente confere com o model P56 ainda nao gravado.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@return logical, .T. se a chave do model confere com a SE1
/*/
//-------------------------------------------------------------------
Static Function F21603Mod()
	Local oModel := Nil
	Local cPref := ""
	Local cNum := ""
	Local cParc := ""
	Local cTipo := ""
	Local lOk := .F.

	oModel := FWModelActive()
	If ValType(oModel) <> "O"
		Return .F.
	EndIf
	Begin Sequence
		cPref := oModel:GetValue("MODEL_P56", "P56_E1PREF")
		cNum := oModel:GetValue("MODEL_P56", "P56_E1NUM")
		cParc := oModel:GetValue("MODEL_P56", "P56_E1PARC")
		cTipo := oModel:GetValue("MODEL_P56", "P56_E1TIPO")
		lOk := .T.
	Recover
		lOk := .F.
	End Sequence
	If !lOk .Or. ValType(cNum) <> "C" .Or. Empty(cNum)
		Return .F.
	EndIf

Return F21603Casa(cPref, cNum, cParc, cTipo)

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603MoeM
Moeda do repatriamento no model MVC ativo.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@return character, P56_E1MOED ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21603MoeM()
	Local cMoeda := ""
	Local oModel := Nil

	oModel := FWModelActive()
	If ValType(oModel) <> "O"
		Return ""
	EndIf
	Begin Sequence
		cMoeda := oModel:GetValue("MODEL_P56", "P56_E1MOED")
	Recover
		cMoeda := ""
	End Sequence
	If ValType(cMoeda) <> "C"
		cMoeda := ""
	EndIf

Return cMoeda

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Rec1
RecNo da SE1 pela chave do titulo, inclusive registro deletado.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@param cPref, character, prefixo
@param cNum, character, numero
@param cParc, character, parcela
@param cTipo, character, tipo
@return numeric, RecNo ou zero
/*/
//-------------------------------------------------------------------
Static Function F21603Rec1(cPref, cNum, cParc, cTipo)
	Local nRec := 0
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local xRec := Nil

	If Empty(cNum)
		Return 0
	EndIf
	cFil := StrTran(xFilial("SE1"), "'", "''")
	cQuery := "SELECT R_E_C_N_O_ AS RECSE1 " + CRLF
	cQuery += "FROM " + RetSqlName("SE1") + " " + CRLF
	cQuery += "WHERE E1_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND E1_PREFIXO = '" + StrTran(cPref, "'", "''") + "' " + CRLF
	cQuery += "AND E1_NUM = '" + StrTran(cNum, "'", "''") + "' " + CRLF
	cQuery += "AND E1_PARCELA = '" + StrTran(cParc, "'", "''") + "' " + CRLF
	cQuery += "AND E1_TIPO = '" + StrTran(cTipo, "'", "''") + "' " + CRLF
	cQuery += "ORDER BY D_E_L_E_T_, R_E_C_N_O_ DESC"

	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		If (cAlias)->(!Eof())
			xRec := (cAlias)->RECSE1
			If ValType(xRec) == "C"
				xRec := Val(xRec)
			EndIf
			If ValType(xRec) == "N"
				nRec := xRec
			EndIf
		EndIf
		(cAlias)->(DbCloseArea())
	EndIf

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} F21603Ass
Indica se o par pode complementar a linha do repatriamento.
Nao aceita P55_RECWB, bloqueio nem chave de banco.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@param aPar, array, par {campo, valor}
@return logical, .T. se o campo entra na linha
/*/
//-------------------------------------------------------------------
Static Function F21603Ass(aPar)
	Local cCampo := ""
	Local lOk := .F.

	If ValType(aPar) <> "A" .Or. Len(aPar) < 2 .Or. ValType(aPar[2]) == "U"
		Return .F.
	EndIf
	If ValType(aPar[2]) == "C" .And. Empty(aPar[2])
		Return .F.
	EndIf
	If ValType(aPar[2]) == "N" .And. aPar[2] == 0
		Return .F.
	EndIf
	cCampo := Upper(AllTrim(aPar[1]))
	Do Case
		Case cCampo == "P55_WAHAWB"
			lOk := .T.
		Case cCampo == "P55_WBPARC"
			lOk := .T.
		Case cCampo == "P55_RECWBA"
			lOk := .T.
		Case cCampo == "P55_RECWAA"
			lOk := .T.
		Case cCampo == "P55_MOEDA"
			lOk := .T.
	EndCase

Return lOk
