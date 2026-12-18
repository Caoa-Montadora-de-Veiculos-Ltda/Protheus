#include "totvs.ch"

/*/{Protheus.doc} ZPECF044
Define TES de acordo com o grupo de tributação do item
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 01/04/2026
@return character, TES a ser usado na emissão da nota fiscal
/*/
User Function ZPECF044(cOper, cCodCli, cLojCli,cXREGFI, cCodPrd,cTesAtu)

    Local aAreaSB1    := GetArea("SB1")
    Local nColOper    := iif(Type('aHeader') == "A" ,aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_OPER"  }),0)
    Local nColPrd     := iif(Type('aHeader') == "A" ,aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_CODITE"}),0)
    Local nColXREGFI  := iif(Type('aHeader') == "A" ,aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_XREGFI"}),0)
    Local nColTESAtu  := iif(Type('aHeader') == "A" ,aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_CODTES"}),0)
    Local cTES        := ""
    Local cParamOp    := AllTrim(SuperGetMV("CMV_OPER"  ))
    Local cParamGp    := AllTrim(SuperGetMV("CMV_GRPTES"))
    Local cPaGTBAS	  := AllTrim(SuperGetMV("CMV_GTBAS" ))
    Local cPaGTMON 	  := AllTrim(SuperGetMV("CMV_GTMON" ))
    Local cPaGTBTE 	  := AllTrim(SuperGetMV("CMV_GTBTE" ))
    Local cPaGTMTE 	  := AllTrim(SuperGetMV("CMV_GTMTE" ))
    Local _lMata410   := FWIsInCallStack("MATA410")
    Local _lZPECF013  := FWIsInCallStack("U_ZPECF013")

    If Type('aHeader') == "A"
        
        nColOper    := iif( !_lMata410 , aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_OPER"  }) , aScan(aHeader, {|x| AllTrim(x[2]) == "C6_OPER"   }))
        nColPrd     := iif( !_lMata410 , aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_CODITE"}) , aScan(aHeader, {|x| AllTrim(x[2]) == "C6_PRODUTO"}))
        nColXREGFI  := iif( !_lMata410 , aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_XREGFI"}) , aScan(aHeader, {|x| AllTrim(x[2]) == "C6_XREGFI" }))
        nColTESAtu  := iif( !_lMata410 , aScan(aHeader, {|x| AllTrim(x[2]) == "VS3_CODTES"}) , aScan(aHeader, {|x| AllTrim(x[2]) == "C6_TES"    }))

        Default cOper       := IIF(AllTrim(ReadVar()) = "M->VS3_OPER"  , &(ReadVar()), aCols[n, nColOper  ])
        Default cCodCli     := IIF(!_lMata410 , M->VS1_CLIFAT,M->C5_CLIENT)
        Default cLojCli     := IIF(!_lMata410 , M->VS1_LOJA  ,M->C5_LOJACLI)
        Default cCodPrd     := IIF(Alltrim(ReadVar()) = "M->VS3_CODITE", &(ReadVar()), aCols[n, nColPrd   ])
        Default cTESAtu     := IIF(Alltrim(ReadVar()) = "M->VS3_CODTES", &(ReadVar()), aCols[n, nColTESAtu])
        Default cXREGFI     := IIF(Alltrim(ReadVar()) = "M->VS3_XREGFI", &(ReadVar()), IIF(_lMata410 ,'T', aCols[n, nColXREGFI] ))  
    Else
        Default cOper       := IIF(_lMata410 , SC6->C6_OPER    , VS3->VS3_OPER   )
        Default cCodCli     := IIF(_lMata410 , SC5->C5_CLIENT  , VS1->VS1_CLIFAT )
        Default cLojCli     := IIF(_lMata410 , SC5->C5_LOJA    , VS1->VS1_LOJA   )
        Default cCodPrd     := IIF(_lMata410 , SC6->C6_COD     , VS3->VS3_CODITE )
        Default cTESAtu     := IIF(_lMata410 , SC6->C6_TES     , VS3->VS3_CODTES )
        Default cXREGFI     := IIF(_lMata410 , IIF(!_lZPECF013,"T","O") , VS3->VS3_XREGFI )
    EndIf

    DBSelectArea("SB1")
    SB1->(DBSetOrder(1))
    SB1->(MsSeek(FWxFilial("SB1")+cCodPrd))
    
    If cXREGFI = "T"
        cTES := cTESAtu
    Else
        cTES := Alltrim(MaTesInt(2, cOper, cCodCli, cLojCli,"C", SB1->B1_COD))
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
