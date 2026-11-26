
/*/{Protheus.doc} MT100LOK
Reforça o preenchimento do D1_OPER nas rotinas de preenchimento automatico
@type function
@version  1.00
@author Luiz Alves Felizardo
@since 26/11/2026
@return logical, True para permitir a inserção do registro, False para impedir a inserção do registro
/*/
User Function MT100LOK()

    Local aAreaSF4 := SF4->(GetArea())      as array
    Local cTES     := ""                    as character
    Local nColTES  := GetPosSD1("D1_TES")   as numeric
    Local nColOPER := GetPosSD1("D1_OPER")  as numeric

    cTES := aCols[n, nColTES]
    
    DBSelectArea("SF4")
    SF4->(DBSetOrder(1))
    If MsSeek(FWxFilial("SF4") + cTES)
        If !Empty(aCols[n, nColOPER])
            aCols[n, nColOPER] := SF4->F4_XOPER

            MaColsToFis(aHeader,aCols,n,"MT100",.T.)
            MaFisAlt("IT_TPOPER", SF4->F4_XOPER, n)
            //-- Recalcula os impostos sem o vinculo
            MaFisToCols(aHeader, aCols, n, "MT100")
        EndIf
    EndIf

    RestArea(aAreaSF4)
Return .T.
