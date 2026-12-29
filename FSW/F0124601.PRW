#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} F0124601
Retorna a próxima parcela disponível para geração de título no Contas a Pagar (SE2),
a partir da parcela de origem informada, considerando a chave completa do índice 1
(filial + prefixo + número + parcela + tipo + fornecedor + loja). Caso a parcela de
origem já esteja em uso para o fornecedor, incrementa sequencialmente (Soma1) até
localizar uma parcela livre.
@type function
@version 1.0
@author Saulo Colpa
@since 23/10/2026
@param cFil, caractere, Filial do título a pagar
@param cPrefixo, caractere, Prefixo do título
@param cNum, caractere, Número do título
@param cParcIni, caractere, Parcela inicial a ser verificada (parcela do título a receber de origem)
@param cTipo, caractere, Tipo do título
@param cFornece, caractere, Código do fornecedor
@param cLoja, caractere, Loja do fornecedor
@return array, {lSucesso, cParcela} - lSucesso indica se foi possível determinar a parcela; cParcela é a parcela livre encontrada
/*/
User Function F0124601(cFil, cPrefixo, cNum, cParcIni, cTipo, cFornece, cLoja)
	Local aAreaSE2 := SE2->(FWGetArea())
	Local nTamParc := TamSX3("E2_PARCELA")[1]
	Local cParcela := ""
	Local cChave   := ""
	Local nTentat  := 0
	Local nMaxTent := 999
	Local lAchou   := .F.
	Local aRet     := {.F., ""}

	Default cFil     := xFilial("SE2")
	Default cPrefixo := ""
	Default cNum     := ""
	Default cParcIni := ""
	Default cTipo    := ""
	Default cFornece := ""
	Default cLoja    := ""

	cFil     := PadR(cFil    , TamSX3("E2_FILIAL" )[1])
	cPrefixo := PadR(cPrefixo, TamSX3("E2_PREFIXO")[1])
	cNum     := PadR(cNum    , TamSX3("E2_NUM"    )[1])
	cTipo    := PadR(cTipo   , TamSX3("E2_TIPO"   )[1])
	cFornece := PadR(cFornece, TamSX3("E2_FORNECE")[1])
	cLoja    := PadR(cLoja   , TamSX3("E2_LOJA"   )[1])
	cParcela := PadR(cParcIni, nTamParc)

	SE2->(DbSetOrder(1)) // E2_FILIAL + E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO + E2_FORNECE + E2_LOJA

	Do While nTentat < nMaxTent
		cChave := cFil + cPrefixo + cNum + cParcela + cTipo + cFornece + cLoja

		If !SE2->(DbSeek(cChave))
			lAchou := .T.
			Exit
		EndIf

		// Parcela em uso: avança para a próxima
		If Empty(cParcela)
			cParcela := PadR("1", nTamParc)
		Else
			cParcela := Soma1(cParcela)
		EndIf

		nTentat++
	EndDo

	If lAchou
		aRet := {.T., cParcela}
	Else
		Help(" ", 1, "F0124601", , "Não foi possível determinar uma parcela disponível para geração do título a pagar " + ;
			AllTrim(cPrefixo) + "/" + AllTrim(cNum) + " para o fornecedor " + AllTrim(cFornece) + "/" + AllTrim(cLoja) + ".", 1, 0, , , , , , ;
			{"Verifique os títulos já gerados no Contas a Pagar para este fornecedor com o mesmo prefixo e número."})
	EndIf

	FWRestArea(aAreaSE2)

Return aRet
