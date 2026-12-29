#Include "TOTVS.ch"

/*/{Protheus.doc} MT103QPC
PE para modificaçao de query que busca pedidos e itens do pedido nas rotinas documento de entrada e pré-nota de entrada.

@type       User Function
@author     Rafael Riego
@since      27/11/2025
@return     character, query com filtros customizados
/*/
User Function MT103QPC() As Character

    Local cQuery    As Character
    Local nExecucao As Numeric

    cQuery      := paramIXB[1] //query com filtros padrão
    nExecucao   := paramIXB[2] //momento da execuçao sendo: 1=Pedido (A103ForF4); 2=Item do Pedido (A103ItemPC)

    If FindFunction("U_F0103507")
        cQuery := U_F0103507(cQuery, nExecucao)
    EndIf

    If FindFunction("U_F0144802")
        cQuery := U_F0144802(cQuery, nExecucao)
    EndIf

Return cQuery
