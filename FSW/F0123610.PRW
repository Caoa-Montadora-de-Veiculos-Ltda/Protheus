#Include 'TOTVS.ch'
#Include 'FwMVCDef.ch'
/*/{Protheus.doc} F0123610
Rotina: FINA740
@type function
@version   
@author Edson Bella - TOTVS
@since      03/08/2026
@params cModel  ,Character  ,FINA665=Cadastro de Viagem;FINA667=Adiantamento de Viagem;
@return lRet    ,Logical    ,TRUE / FALSE (Se existe viagem vinculada)
/*/
User Function F0123610(cModel)

    Local aAreas    As Array
    Local lVisual   As Logical
    Local cHistor   := " "

    Default cModel  := "VALIDA"

    aAreas  := {FL5->(FwGetArea()),FLD->(FwGetArea()),FwGetArea()}

    FL5->(DbSetOrder(1)) //FL5_FILIAL+FL5_VIAGEM
    FLD->(DbSetOrder(1)) //FLD_FILIAL+FLD_VIAGEM+FLD_ADIANT

    If (nPresta := AT("PC-" ,Upper(SE1->E1_HIST))) > 0
        nPresta += 3
    EndIf

    nPartic := AT("PART.",Upper(SE1->E1_HIST)) + 5

    If (lVisual := nPresta > 0 .And. nPartic > 5)
    
        aAreas  := {FLF->(FwGetArea()),FwGetArea()}

        FLF->(DbSetOrder(1)) //FLF_FILIAL+FLF_TIPO+FLF_PRESTA+FLF_PARTIC

        cHistor := SubStr(SE1->E1_HIST,nPresta,GetSX3Cache("FLF_PRESTA","X3_TAMANHO")) 
        cHistor += SubStr(SE1->E1_HIST,nPartic,GetSX3Cache("FLF_PARTIC","X3_TAMANHO"))

        lVisual := FLF->(DbSeek(xFilial("FLF")+"1"+cHistor))

    EndIf

    If (lVisual := FLD->(DbSeek(xFilial("FLD")+cHistor)))
        lVisual := FL5->(DbSeek(xFilial("FL5")+FLD->FLD_VIAGEM))
    EndIf

    If cModel $ "FINA665|FINA677" .And. lVisual
        FWExecView("VISUALIZAR",cModel,MODEL_OPERATION_VIEW,,{||.T.})
    EndIf

    aEval(aAreas, {|x| FwRestArea(x)})

Return lVisual
