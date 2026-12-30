#INCLUDE 'PROTHEUS.CH'
#INCLUDE 'PARMTYPE.CH'

/*/{Protheus.doc} ZGETOPER

Preenchimento do campo D1_OPER, de forma automatica

@author	: Jhonatan Henrique
@since	: 19/01/2026
/*/ 

User Function ZGETOPER()
    Local aArea      := FWGetArea()
    Local aAreaSF4   := SF4->(FWGetArea())
    Local cOperacao  := "  "
    Local cD1TES     := AllTrim(GDFieldGet("D1_TES"))
    //Local cFor       := Iif(Type("cA100For") == "C" .And. !Empty(AllTrim(cA100For)), AllTrim(cA100For), AllTrim(GDFieldGet("D1_FORNECE")))
    //Local cLojaFor   := Iif(Type("cLoja")    == "C" .And. !Empty(AllTrim(cLoja))   , AllTrim(cLoja)   , AllTrim(GDFieldGet("D1_LOJA")))
    Local oGatilho   := Nil

    // Instancia o GetDados corretamente
    If Type("oGetDad") == "U"
        oGatilho := IPGetDados():New()
    Else
        oGatilho := IPGetDados():New(oGetDad)
    EndIf

    // Posiciona na SF4
    SF4->(DbSetOrder(1))
    If SF4->(MsSeek(FWxFilial("SF4") + cD1TES ))
        cOperacao := SF4->F4_XOPER
    Else
        cOperacao := "  " 
    EndIf

    M->D1_OPER := cOperacao
    MaFisRef("IT_TPOPER","MT100",cOperacao)

    //Da o "enter" no gatilho
    oGatilho:setValue("D1_OPER", cOperacao)

    FWRestArea(aAreaSF4)
    FWRestArea(aArea)
Return cOperacao
