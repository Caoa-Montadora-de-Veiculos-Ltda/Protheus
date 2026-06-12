#include "totvs.ch"

/*/{Protheus.doc} ZPECF044
Define TES de acordo com o grupo de tributação do item
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 01/04/2026
@return character, TES a ser usado na emissão da nota fiscal
/*/
User Function ZPECF044()

    Local aAreaSB1    := GetArea("SB1")
    Local nColOper    := aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_OPER"  })
    Local nColPrd     := aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_CODITE"})
    Local nColXREGFI  := aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_XREGFI"})
    Local nColTESAtu  := aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_CODTES"})
    Local cTES        := ""
    Local cParamOp    := AllTrim(SuperGetMV("CMV_OPER"  ))
    Local cParamGp    := AllTrim(SuperGetMV("CMV_GRPTES"))
    Local cPaGTBAS	  := AllTrim(SuperGetMV("CMV_GTBAS" ))
    Local cPaGTMON 	  := AllTrim(SuperGetMV("CMV_GTMON" ))
    Local cPaGTBTE 	  := AllTrim(SuperGetMV("CMV_GTBTE" ))
    Local cPaGTMTE 	  := AllTrim(SuperGetMV("CMV_GTMTE" ))
    Local cOper       := IIF(AllTrim(ReadVar()) = "M->VS3_OPER"  , &(ReadVar()), aCols[n, nColOper  ]) 
    Local cCodPrd     := IIF(Alltrim(ReadVar()) = "M->VS3_CODITE", &(ReadVar()), aCols[n, nColPrd   ])
    Local cXREGFI     := IIF(Alltrim(ReadVar()) = "M->VS3_XREGFI", &(ReadVar()), aCols[n, nColXREGFI])
    Local cTESAtu     := IIF(Alltrim(ReadVar()) = "M->VS3_CODTES", &(ReadVar()), aCols[n, nColTESAtu])

    DBSelectArea("SB1")
    SB1->(DBSetOrder(1))
    SB1->(MsSeek(FWxFilial("SB1")+cCodPrd))
    
    If cXREGFI = "T"
        cTES := cTESAtu
    Else
        cTES := Alltrim(MaTesInt(2, cOper, M->VS1_CLIFAT, M->VS1_LOJA,"C", SB1->B1_COD))
    EndIf

    if !Empty(cParamOp) .and. !Empty(cParamGp)			      
        _cGrupoSB1 	:= AllTrim(SB1->B1_GRUPO)
        _aGrp   	:= Strtokarr2( cParamGp, ";", .T.)
        _aOper      := Strtokarr2( cParamOp, ";", .T.)
        nPosOp 	   	:= aScan(_aOper, {|x| AllTrim(x) == AllTrim(cOper) })
        nPosGp 	   	:= aScan(_aGrp , {|x| AllTrim(x) == AllTrim(_cGrupoSB1)})
        if nPosOp > 0 .and. nPosGp > 0
            _cGrpTrSB1 := AllTrim(SB1->B1_GRTRIB)
            Do Case
                Case _cGrpTrSB1 == cPaGTBAS 		//Básico
                    cTES := cPaGTBTE 				//526
                Case _cGrpTrSB1 == cPaGTMON		//Monofásico
                    cTES := cPaGTMTE 				//507
            EndCase
        endif
    EndIf

    RestArea(aAreaSB1)
Return(cTES)
