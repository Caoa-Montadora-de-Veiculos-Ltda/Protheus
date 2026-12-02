/*/{Protheus.doc} MT116OK
Reforça o preenchimento do D1_OPER nas rotinas de preenchimento automatico
@type function
@version  1.00
@author Luiz Alves Felizardo
@since 26/11/2026
@return logical, True para permitir a inserção do registro, False para impedir a inserção do registro
/*/
User Function MT116OK()

    Local aAreaSF4 := SF4->(GetArea())         as array
    Local cTES     := ""                       as character
    Local nColTES  := GetPosSD1("D1_TES")      as numeric
    Local nColOPER := GetPosSD1("D1_OPER")     as numeric
    Local nAtu     := 0                        as numeric

    DBSelectArea("SF4")
    SF4->(DBSetOrder(1))

    For nAtu := 1 To Len(aCols)
        If !Empty(aCols[nAtu, nColOPER])
            Loop
        EndIf
        cTES := aCols[nAtu, nColTES]

        If !MsSeek(FWxFilial("SF4") + cTES)
            Loop
        EndIf

        aCols[nAtu, nColOPER] := SF4->F4_XOPER

        MaColsToFis(aHeader, aCols, nAtu,"MT100",.T.)
        MaFisAlt("IT_TPOPER", SF4->F4_XOPER, nAtu)
        // //-- Recalcula os impostos sem o vinculo
        MaFisToCols(aHeader, aCols, nAtu, "MT100")
    Next

    RestArea(aAreaSF4)
Return .T.
