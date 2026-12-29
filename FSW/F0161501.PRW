#Include "TOTVS.ch"

/*/{Protheus.doc} F0161501
Efetua o preenchimento dos dados customizados da SC dentro dos itens da planilha do contrato (tabela CNB).

@type   User Function
@author Rafael Riego
@since  03/03/2026
@param  oModel, object, modelo da dados
/*/
User Function F0161501(oModel As Object)

    If FwIsInCallStack("CN300ADDPRD")
        //SC1 já posicionada corretamente + modelo atual da CNB
        oModel:SetValue("CNB_XTPSC",     SC1->C1_XTPSC)
        oModel:SetValue("CNB_XCODCM",    SC1->C1_XCODCOM)
        oModel:SetValue("CNB_XNOMCM",    Posicione("SY1", 1, FwXFilial("SY1") + SC1->C1_XCODCOM, "Y1_NOME"))
    EndIf

Return Nil
