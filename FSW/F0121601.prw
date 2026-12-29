#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121601
Indica se o titulo/processo corrente e contexto COMEX-EIC01
(callstack EICAP100/EICFI400, prefixo EIC, tipo PR/PA, cambio tipo F).

@type function
@author Pedro Henrique
@since 16/09/2026
@version 1.0.0
@param lAssoc, logical, .T. ignora tipo F da SWA e tipo PR/PA (associacao)
@return logical, .T. se for EIC01
/*/
//-------------------------------------------------------------------
User Function F0121601(lAssoc)
	Local lRet := .F.
	Local cPrefixo := ""
	Local cTipo := ""
	Local cPoDi := ""

	Default lAssoc := .F.

	If !(FwIsInCallStack("EICAP100") .Or. FwIsInCallStack("EICFI400") .Or. FwIsInCallStack("AP100ElSdo") .Or. FwIsInCallStack("AP100POsAdto") .Or. FwIsInCallStack("AP100CriaParc"))
		Return .F.
	EndIf

	If Type("M->E2_PREFIXO") == "C"
		cPrefixo := AllTrim(M->E2_PREFIXO)
	EndIf
	If !lAssoc .And. Empty(cPrefixo) .And. F21601Se2Ok()
		cPrefixo := AllTrim(SE2->E2_PREFIXO)
	EndIf
	If Empty(cPrefixo) .And. Select("SWB") > 0
		If SWB->(FieldPos("WB_PREFIXO")) > 0
			cPrefixo := AllTrim(SWB->WB_PREFIXO)
		EndIf
	EndIf
	If Empty(cPrefixo) .And. Select("TRB") > 0
		If TRB->(FieldPos("WB_PREFIXO")) > 0
			cPrefixo := AllTrim(TRB->WB_PREFIXO)
		EndIf
	EndIf

	If !lAssoc .And. !Empty(cPrefixo) .And. cPrefixo <> "EIC"
		Return .F.
	EndIf

	If Type("M->E2_TIPO") == "C"
		cTipo := AllTrim(M->E2_TIPO)
	EndIf
	If !lAssoc .And. Empty(cTipo) .And. F21601Se2Ok()
		cTipo := AllTrim(SE2->E2_TIPO)
	EndIf
	If Empty(cTipo) .And. Select("SWB") > 0
		If SWB->(FieldPos("WB_TIPOTIT")) > 0
			cTipo := AllTrim(SWB->WB_TIPOTIT)
		EndIf
	EndIf

	If !lAssoc .And. !Empty(cTipo) .And. !(cTipo $ "PR/PA")
		Return .F.
	EndIf

	If Select("SWA") > 0
		cPoDi := Left(AllTrim(SWA->WA_PO_DI), 1)
	EndIf
	If !lAssoc .And. !Empty(cPoDi) .And. cPoDi <> "F"
		Return .F.
	EndIf

	lRet := .T.

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21601Se2Ok
Indica se o SE2 esta posicionado em titulo EIC PR/PA.

@type static function
@author Pedro Henrique
@since 16/09/2026
@version 1.1.0
@return logical, .T. se RecNo corrente e valido
/*/
//-------------------------------------------------------------------
Static Function F21601Se2Ok()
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
