#Include "TOTVS.ch"

/*/{Protheus.doc} CN121PED	
Efetua tratamento de campos escpecíficos no pedido de compra.

@type       User Function
@version    2.0
@author     Rafael Riego
@since      08/05/2026
@history    23/11/2026, TOTVS, Chamado 000992 (MIT031 ID244) - C7_OPER com o Tipo de Operação da medição (U_F0124403)
@return     array, cabeçalho e itens do pedido
/*/
User Function CN121PED() As Array

    Local aCabecalho    As Array
    Local aItens        As Array
    Local aRet          As Array
    Local lVenda        As Logical
    Local lCompra       As Logical
    Local oModel        As Object

    aCabecalho  := paramIXB[1]
    aItens      := paramIXB[2]

    If !(Empty(aCabecalho) .Or. Empty(aItens))
        If FindFunction("U_F0105103") .Or. FindFunction("U_F0124403")
            oModel  := FwModelActive() //Modelo do CNTA121
            lVenda  := Cn121RetSt("VENDA",  0, /*cPlan*/, /*cContra*/, .T., oModel)
            lCompra := Cn121RetSt("COMPRA", 0, /*cPlan*/, /*cContra*/, .T., oModel)

            If lCompra
                If FindFunction("U_F0105103")
                    U_F0105103(@aCabecalho, @aItens, oModel)
                EndIf

                //MIT031 ID244 - chamado 000992: Tipo de Operação da medição (CNE_XOPER) no pedido (C7_OPER)
                If FindFunction("U_F0124403")
                    U_F0124403("PED", @aItens)
                EndIf
            EndIf
        EndIf

        If FindFunction("U_F0168203")
            aRet        := U_F0168203(aCabecalho, aItens)
            aCabecalho  := aRet[1]
            aItens      := aRet[2]
        EndIf
    EndIf

Return {aCabecalho, aItens}
