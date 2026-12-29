

/*/{Protheus.doc} M110EXIT
Ponto de entrada localizado no cancelamento da Inclusão da Solicitação de Compra.

@author Rafael Riego
@since  14/05/2026
/*/
User Function M110EXIT() As Logical

    Local lOk   As Logical

    lOk := .T.

    //Gap 120 - Apenas Inclusão ou Cópia
    If FindFunction("U_F0112004") .And. FwIsInCallStack("A110Inclui")
        U_F0112004("MATA110")
    EndIf

Return lOk
