#Include "TOTVS.ch"
    
Static nPosCC   As Numeric

/*/{Protheus.doc} MA110VLRAT
Validação linhaOk e TudoOk do Rateio por Centro de Custo.

@author		Rafael Riego
@type		Static Function
@since		22/10/2025
@return		logical, verdadeiro caso a linha esteja válida
/*/
User Function MA110VLRAT() As Logical

    Local aColsRatCC    As Array
    Local aHeadRatCC    As Array
    Local lOk           As Logical
    Local lStackTdOk    As Logical
    Local nLinha        As Numeric
    Local nPosDeletd    As Numeric

    aColsRatCC  := paramIXB[2]
    aHeadRatCC  := paramIXB[1]
    nPosDeletd  := Len(aColsRatCC[N])
    lOk         := .T.
    lStackTdOk  := paramIXB[4] //paramIXB[3] = LinhaOk

    nPosCC := IIf(nPosCC == Nil, AScan(aHeadRatCC, {|cabecalho| AllTrim(cabecalho[2]) == "CX_CC"}), nPosCC)

    If lStackTdOk
        For nLinha := 1 To Len(aColsRatCC)
            If !(aColsRatCC[nLinha][nPosDeletd])
                If !(lOk := U_CMVDCOM02(aColsRatCC[nLinha][nPosCC], .T.))
                    Exit
                EndIf
            EndIf
        Next nlinha
    Else
        //Valida caso linha não esteja deletada
        If !(aColsRatCC[N][nPosDeletd])
            lOk := U_CMVDCOM02(aColsRatCC[N][nPosCC], .T.)
        EndIf
    EndIf

Return lOk
