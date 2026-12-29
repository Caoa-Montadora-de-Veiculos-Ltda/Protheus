#Include 'TOTVS.ch'
#Include 'FwMVCDef.ch'


/*/{Protheus.doc} F0233910
ID 339 - Outras Acoes - Visualizacao Cadastro/Adiantamento de Viagem
Rotina: FINA750
@type function
@version  
@author Plinio Ribeiro
@since      17/12/2025
@history    26/02/2026, Plinio Ribeiro, ID 619 - FINA677=Prestacao de Contas
@params cModel  ,Character  ,FINA665=Cadastro de Viagem;FINA667=Adiantamento de Viagem;
@return lRet    ,Logical    ,TRUE / FALSE (Se existe viagem vinculada)
/*/
User Function F0233910(cModel)

    Local aAreas    As Array
    Local lVisual   As Logical

    Default cModel  := "VALIDA"

    aAreas  := {FL5->(FwGetArea()),FLD->(FwGetArea()),FwGetArea()}

    FL5->(DbSetOrder(1)) //FL5_FILIAL+FL5_VIAGEM
    FLD->(DbSetOrder(6)) //FLD_FILIAL+FLD_PREFIX+FLD_TITULO+FLD_PARCEL+FLD_TIPO+FLD_FORNEC+FLD_LOJA

    If (lVisual := FLD->(DbSeek(xFilial("FLD")+SE2->(E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA))))
        lVisual := FL5->(DbSeek(xFilial("FL5")+FLD->FLD_VIAGEM))
    EndIf

    If cModel $ "FINA665|FINA667" .And. lVisual
        FWExecView("VISUALIZAR",cModel,MODEL_OPERATION_VIEW,,{||.T.})
    EndIf

    aEval(aAreas, {|x| FwRestArea(x)})

Return lVisual
