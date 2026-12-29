#Include "TOTVS.ch"

/*/{Protheus.doc} MA235PC
Ponto de entrada para definir se o pedido de compra pode ter eliminaçao de resíduo ou não.

@type   User Function
@author Rafael Riego
@since  26/11/2025
@return logical, se permite eliminação de resíduo ou não
/*/
User Function MT235G2() As Logical

    Local cAliasPE  As Character
    Local lRetorno  As Logical
    Local nExecucao As Numeric

    cAliasPE    := paramIXB[1] //Alias atual - SC7
    lRetorno    := .T.
    nExecucao   := paramIXB[2] //1-SC7; 2-SC3; 3-SC1

    If nExecucao == 1
        lRetorno := IIf(FindFunction("U_F0103504"), U_F0103504(.F.), .T.)

        lRetorno := lRetorno .And. IIf(FindFunction("U_F0144803"), U_F0144803(.F.), .T.)
    EndIf

Return lRetorno
