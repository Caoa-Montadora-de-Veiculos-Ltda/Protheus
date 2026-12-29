#Include "TOTVS.ch"

/*/{Protheus.doc} F0120501
Valida a quantidade informada no pedido de compra quando a origem é da solicitação de compra (SC1).

@type       User Function
@author     Rafael Riego
@since      22/09/2025
@project    CAOA
@return     logical, verdadeiro caso a validação esteja ok
/*/
User Function F0120501() As Logical

    Local aArea         As Array
    Local lOK           As Logical
    Local cItemSC       As Character
    Local cNumeroSC     As Character
    Local cProduto      As Character
    Local nQuantidad    As Numeric

    aArea       := {SC1->(GetArea()), SC7->(GetArea()), GetArea()}
    cItemSC     := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_ITEMSC"})]
    cNumeroSC   := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_NUMSC"})]
    cProduto    := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_PRODUTO"})]
    lOK         := .T.
    nQuantidad  := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_QUANT"})]

    //Apenas validar quantidade quando solicitação estiver preenchida
    If !(Empty(cNumeroSC))
        SC1->(Dbsetorder(2))
        If SC1->(Dbseek(FwXFilial("SC1") + cProduto + cNumeroSC + cItemSC))
            If nQuantidad > SC1->C1_QUANT
                Help(Nil, Nil, "Quantidade", Nil, "Quantidade informada não pode ser maior que a quantidade informada na Solicitação de Compra.",;
                1, 0, Nil, Nil, Nil, Nil, Nil, {"Informe uma quantidade igual ou menor que a presente na Solicitação de Compra."})
                lOK := .F.
            EndIf
        EndIf
    EndIf

    AEval(aArea, {|area| RestArea(area)})
    FwFreeArray(aArea)

Return lOK
