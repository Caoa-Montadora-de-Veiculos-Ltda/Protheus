#Include "TOTVS.ch"

/*/{Protheus.doc} MT120LEG
Manipula as legendas da rotina Pedido de Compras.

@type   User Function
@author Rafael Riego
@since  30/09/2025
@return array, array contendo as legendas
/*/
User Function MT120LEG()

    Local aLocLeg As Array

    aLocLeg := paramIXB[1] //Legenda Padrão

    //Somente quando a rotina é chamada pelo ações relacionadas já com o registro aberto
    If FwIsInCallStack("ACTIONITEM")
        //MIT031 - ID 239 - Apenas dentro do ações relacionadas do registro, não exibe nova legenda no Browse
        If FindFunction("U_F0123901")
            AAdd(aLocLeg, {"BR_VERDE", "Item PC em Inclusão"})
        EndIf
    EndIf

    //MIT044 - ID 200 - Legenda pedido/item cancelado
    If FindFunction("U_F0103501")
        AAdd(aLocLeg, {SuperGetMV("FS_C010351", .F., "BR_PINK"), "Item Cancelado"})
    EndIf

    //MIT0XX - ID 448 - Legenda pedido/item Em Elaboração
    If FindFunction("U_F0144801")
        AAdd(aLocLeg, {"BR_VERDE_ESCURO", "Em Elaboração"})
    EndIf

Return aLocLeg
