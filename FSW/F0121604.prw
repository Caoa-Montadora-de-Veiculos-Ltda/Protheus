#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121604
Append da linha padrao de observacao em WB_XOBSERV.
Formato:
Rotulo DD/MM/AAAA | HH:MM Usuario texto

@type function
@author Pedro Henrique
@since 21/09/2026
@version 1.0.0
@param cRotulo, character, Liquidacao / Estorno Liquidacao / Eliminacao / Estorno Eliminacao
@param cObs, character, texto digitado pelo usuario
@return logical, .T. se gravou em algum alias
/*/
//-------------------------------------------------------------------
User Function F0121604(cRotulo, cObs)
	Local lRet := .F.
	Local aArea := {}
	Local cLinha := ""
	Local cHora := ""

	Default cRotulo := ""
	Default cObs := ""

	aArea := GetArea()
	cHora := Left(Time(), 5)
	cLinha := AllTrim(cRotulo) + " " + DToC(dDataBase) + " | " + cHora + " "
	cLinha += AllTrim(UsrRetName(RetCodUsr())) + " " + AllTrim(cObs) + CRLF

	If Type("M->WB_XOBSERV") == "C" .Or. Type("M->WB_XOBSERV") == "M"
		M->WB_XOBSERV := F21604Join(M->WB_XOBSERV, cLinha)
		lRet := .T.
	EndIf

	If F21604Put("TRB", cLinha)
		lRet := .T.
	EndIf
	If F21604Put("SWB", cLinha)
		lRet := .T.
	EndIf

	RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21604Put
Append no alias informado se o campo existir.

@type static function
@author Pedro Henrique
@since 21/09/2026
@version 1.0.0
@param cAlias, character, TRB ou SWB
@param cLinha, character, linha ja formatada
@return logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F21604Put(cAlias, cLinha)
	Local lRet := .F.
	Local lLock := .F.
	Local cCampo := ""

	If !F21604PosOk(cAlias)
		Return .F.
	EndIf

	If (cAlias)->(FieldPos("WB_XOBSERV")) > 0
		cCampo := "WB_XOBSERV"
	EndIf

	If Empty(cCampo)
		Return .F.
	EndIf

	Begin Sequence
		lLock := (cAlias)->(SimpleLock())
		If lLock
			(cAlias)->&(cCampo) := F21604Join((cAlias)->&(cCampo), cLinha)
			(cAlias)->(MsUnLock())
			lRet := .T.
		EndIf
	Recover
		lRet := .F.
	End Sequence

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21604PosOk
Indica se o alias esta posicionado (nao EOF) para RecLock/SimpleLock.

@type static function
@author Pedro Henrique
@since 22/09/2026
@version 1.1.0
@param cAlias, character, TRB ou SWB
@return logical, .T. se pode gravar
/*/
//-------------------------------------------------------------------
Static Function F21604PosOk(cAlias)
	Local lOk := .F.

	If Select(cAlias) == 0
		Return .F.
	EndIf
	If (cAlias)->(Eof()) .Or. (cAlias)->(RecNo()) <= 0
		Return .F.
	EndIf

	lOk := .T.

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21604Join
Concatena memo existente com a nova linha.

@type static function
@author Pedro Henrique
@since 21/09/2026
@version 1.0.0
@param cAtual, character, conteudo atual
@param cLinha, character, nova linha com CRLF
@return character, memo concatenado
/*/
//-------------------------------------------------------------------
Static Function F21604Join(cAtual, cLinha)
	Local cRet := ""

	Default cAtual := ""
	Default cLinha := ""

	cRet := cAtual
	If !Empty(cRet)
		If Right(cRet, 2) <> CRLF
			cRet += CRLF
		EndIf
	EndIf
	cRet += cLinha

Return cRet
