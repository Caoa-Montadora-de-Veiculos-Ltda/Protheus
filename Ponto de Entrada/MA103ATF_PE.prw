#Include "Totvs.ch"

/*/{Protheus.doc} MA103ATF
    Ponto de entrada do Documento de Entrada (MATA103), na geração do bem do Ativo pela nota (TES que atualiza o
    Ativo), chamado em A103GRVATF logo antes do MSExecAuto do ATFA012, com o SD1 posicionado no item da nota.
    Recebe em PARAMIXB {aCab, aItens} e devolve {aCab, aItens}.

    Chamado 001077 - Item Contábil/Ordem Interna no bem (N1_XITEMCT). O padrão já leva o D1_ITEMCTA para o
    N3_SUBCCON (saldos do bem), mas não para a SN1. Aqui o item contábil do item da nota entra no cabeçalho do bem,
    para a CAOA pesquisar a Ordem Interna na Classificação de Compras (ATFA240).
    - Só acrescenta se o campo existir no dicionário (o fonte pode subir antes do UPD sem quebrar a nota).
    - Item da nota sem item contábil: não acrescenta nada (o bem nasce com o campo vazio, como hoje).
    - Se outro tratamento já tiver posto o campo no aCab, só troca o valor (não duplica).
@type       user function
@author     Joni
@since      17/12/2026
@version    12.1.2510
@return     Array, {aCab, aItens}
/*/
User Function MA103ATF()

	Local aCab    := PARAMIXB[1]
	Local aItens  := PARAMIXB[2]
	Local cItemCt := ""
	Local nPos    := 0

	If SN1->(FieldPos("N1_XITEMCT")) > 0 .And. SD1->(FieldPos("D1_ITEMCTA")) > 0
		cItemCt := SD1->D1_ITEMCTA
		If !Empty(cItemCt)
			nPos := AScan(aCab, {|x| ValType(x) == "A" .And. Len(x) >= 2 .And. AllTrim(Upper(x[1])) == "N1_XITEMCT"})
			If nPos > 0
				aCab[nPos][2] := cItemCt
			Else
				AAdd(aCab, {"N1_XITEMCT", cItemCt, Nil})
			EndIf
		EndIf
	EndIf

Return {aCab, aItens}
