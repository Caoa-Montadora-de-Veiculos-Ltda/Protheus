#Include "TOTVS.ch"
    
Static nPosCC   As Numeric

/*/{Protheus.doc} MT120VLRAT
Validação linha a linha do Rateio por Centro de Custo.

@author		Rafael Riego
@type		Static Function
@since		22/10/2025
@return		logical, verdadeiro caso a linha esteja válida
/*/
User Function MT120VlRat() As Logical

    Local aColsRatCC    As Array
    Local aHeadRatCC    As Array
    Local lOk           As Logical
    Local nLinhaAtu     As Numeric

    aColsRatCC  := paramIXB[1]
    aHeadRatCC  := paramIXB[2]
    lOk         := .T.
    nLinhaAtu   := paramIXB[3]

    nPosCC := IIf(nPosCC == Nil, AScan(aHeadRatCC, {|cabecalho| AllTrim(cabecalho[2]) == "CH_CC"}), nPosCC)

    //Valida caso linha não esteja deletada
    If !(aColsRatCC[nLinhaAtu][Len(aColsRatCC[nLinhaAtu])])
        lOk := U_CMVDCOM02(aColsRatCC[nLinhaAtu][nPosCC], .T.)
    EndIf

Return lOk
