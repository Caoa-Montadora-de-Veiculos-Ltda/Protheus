/*/{Protheus.doc} M116ACOL
Reforça o preenchimento do D1_OPER nas rotinas de preenchimento automatico
@type function
@version  1.00
@author Luiz Alves Felizardo
@since 26/11/2026
@return logical, True para permitir a inserção do registro, False para impedir a inserção do registro
/*/
User Function M116ACOL()

    Local aAreaSF4 := SF4->(GetArea())         as array
    Local cTES     := ""                       as character
    Local nColTES  := GetPosSD1("D1_TES")      as numeric
    Local nColOPER := GetPosSD1("D1_OPER")     as numeric
    Local nI       := 0                        as numeric
    Local nAtu     := PARAMIXB[2]              as numeric
    Local aColsAtu := PARAMIXB[3, 5]           as array

    cTES := aColsAtu[nColTES]
    
    DBSelectArea("SF4")
    SF4->(DBSetOrder(1))
    
    For nI := 1 To Len(aCols)
        If !Empty(aCols[nI, nColTES])
            cTES := aCols[nI, nColTES]
    
            If MsSeek(FWxFilial("SF4") + cTES)
                If Empty(aCols[nI, nColOPER])
                    aCols[nI, nColOPER] := SF4->F4_XOPER

                    //MaColsToFis(aHeader, aCols, nAtu,"MT100",.T.)
                    MaFisAlt("IT_TPOPER", SF4->F4_XOPER, nAtu)
                    // //-- Recalcula os impostos sem o vinculo
                    //MaFisToCols(aHeader, aCols, nAtu, "MT100")
                EndIf
            EndIf
        EndIf
    Next

	Eval(bGDRefresh)
	Eval(bRefresh)    

    RestArea(aAreaSF4)
Return .T.
