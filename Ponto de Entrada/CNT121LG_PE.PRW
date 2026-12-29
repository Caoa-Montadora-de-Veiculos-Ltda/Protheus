#Include "TOTVS.ch"

/*/{Protheus.doc} CNT121LG
Ponto de entrada localizado na montagem do browse possibilitando adicionar ou modificar as legendas.

@author     Rafael Riego
@since      04/08/2026
@return     array, array contendo todas as legendas que serão apresentadas
/*/
User Function CNT121LG() As Array

    Local aLegenda      As Array
    Local aNovLegend    As Array

    aLegenda := paramIXB[1]

    If FindFunction("U_F0120904")
        aNovLegend := U_F0120904(aLegenda)
    EndIf

Return aNovLegend
