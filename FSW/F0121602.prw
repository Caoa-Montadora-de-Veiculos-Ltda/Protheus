#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121602
Monta o historico oficial E2_HIST do COMEX-EIC01:
CMB|{processo}-{parcela}|{fase} cortado no tamanho de E2_HIST.

@type function
@author Pedro Henrique
@since 16/09/2026
@version 1.0.0
@param cFase, character, IN, LQ, EL ou AS
@return character, historico
/*/
//-------------------------------------------------------------------
User Function F0121602(cFase)
	Local cHist := ""
	Local cHawb := ""
	Local cParc := ""
	Local nTam := 40

	Default cFase := "IN"

	If Select("SWA") > 0
		cHawb := AllTrim(SWA->WA_HAWB)
	EndIf
	If Empty(cHawb) .And. Select("SWB") > 0
		cHawb := AllTrim(SWB->WB_HAWB)
	EndIf
	If Empty(cHawb) .And. Select("TRB") > 0
		If TRB->(FieldPos("WB_HAWB")) > 0
			cHawb := AllTrim(TRB->WB_HAWB)
		EndIf
	EndIf

	If Select("SWB") > 0
		cParc := AllTrim(SWB->WB_PARCELA)
	EndIf
	If Empty(cParc) .And. Select("TRB") > 0
		If TRB->(FieldPos("WB_PARCELA")) > 0
			cParc := AllTrim(TRB->WB_PARCELA)
		EndIf
	EndIf
	If Empty(cParc) .And. AllTrim(cFase) <> "AS" .And. F21602Se2Ok()
		cParc := AllTrim(SE2->E2_PARCELA)
	EndIf
	If Empty(cParc) .And. AllTrim(cFase) <> "AS" .And. Type("M->E2_PARCELA") == "C"
		cParc := AllTrim(M->E2_PARCELA)
	EndIf

	If TamSX3("E2_HIST")[1] > 0
		nTam := TamSX3("E2_HIST")[1]
	EndIf

	cHist := "CMB|" + cHawb + "-" + cParc + "|" + AllTrim(cFase)
	cHist := Left(cHist, nTam)

Return cHist

//-------------------------------------------------------------------
/*/{Protheus.doc} F21602Se2Ok
Indica se o SE2 esta posicionado em titulo EIC PR/PA.

@type static function
@author Pedro Henrique
@since 16/09/2026
@version 1.1.0
@return logical, .T. se RecNo corrente e valido
/*/
//-------------------------------------------------------------------
Static Function F21602Se2Ok()
	Local lOk := .F.

	If Select("SE2") == 0
		Return .F.
	EndIf
	If SE2->(Eof()) .Or. SE2->(RecNo()) <= 0
		Return .F.
	EndIf
	If Empty(SE2->E2_NUM)
		Return .F.
	EndIf
	If AllTrim(SE2->E2_PREFIXO) <> "EIC"
		Return .F.
	EndIf
	If !(AllTrim(SE2->E2_TIPO) $ "PR/PA")
		Return .F.
	EndIf

	lOk := .T.

Return lOk
