#Include "TOTVS.ch"
#Include "FWMVCDEF.ch"

/*/{Protheus.doc} F0161001
Validação do centro custo informado linha a linha no modelo da tabela CNE.

@type   User Function
@author Rafael Riego
@since  24/02/2026
@return logical, verdadeiro caso deva permitir prosseguir
/*/
User Function F0161001(nTipo As Numeric) As Logical

    Local cCC       As Character
    Local lRetorno  As Logical
    Local oModel    As Object

    Default nTipo := 1

    lRetorno    := .T.
    oModel      := FwModelActive()

    If nTipo == 1
        cCC := oModel:GetValue("CNEDETAIL", "CNE_CC")
    ElseIf nTipo == 2
        cCC := oModel:GetValue("CNZDETAIL", "CNZ_CC")
    EndIf

    If !(Empty(cCC))
        lRetorno := U_CMVDCOM02(cCC, .T.)
    EndIf

Return lRetorno

/*/{Protheus.doc} F0161002
Validação do centro custo. Caso não seja informado na linha da CNE, o mesmo deve ser informado no rateio.

@type   User Function
@author Rafael Riego
@since  24/02/2026
@obs    não é possível usar CC linha a linha e rateio ao mesmo tempo
@param  oModel, object, modelo de dados atual
@return logical, verdadeiro caso deva permitir prosseguir
/*/
User Function F0161002(oModel As Object) As Logical

    Local aSaveLines	As Array
    Local lMsgValid     As Logical
    Local lRetorno      As Logical
    Local lOk           As Logical
    Local nItemCNE      As Numeric
    Local nItemCNZ      As Numeric
    Local oModelCNE     As Object
    Local oModelCNZ     As Object

    aSaveLines  := FwSaveRows()
    lMsgValid   := .F.
    lRetorno    := .T.

    oModelCNE := oModel:GetModel("CNEDETAIL")

    For nItemCNE := 1 To oModelCNE:Length()
        oModelCNE:GoLine(nItemCNE)
        //Se linha deletada ignora OU quantidade = 0 (item descartado na medição)
        If oModelCNE:IsDeleted() .Or. oModelCNE:GetValue("CNE_QUANT") == 0
            Loop
        //CC preenchido no item segue para o próximo
        ElseIf !(Empty(oModelCNE:GetValue("CNE_CC")))
            //Verifica se é um CC válido com alçada
            If (lMsgValid := !U_CMVDCOM02(oModelCNE:GetValue("CNE_CC"), .T.))
                lRetorno := .F.
                Exit
            EndIf
        Else
            oModelCNZ := oModel:GetModel("CNZDETAIL")
            //por rateio CC
            lOk := .F.
            For nItemCNZ := 1 To oModelCNZ:Length()
                oModelCNZ:GoLine(nItemCNZ)
                //Ignora os deletados
                If !(oModelCNZ:IsDeleted())
                    //pelo menos um item não deletado para que a validação padrão seja ativada
                    lOk := .T.
                    If Empty(oModelCNZ:GetValue("CNZ_CC")) .Or. (lMsgValid := !U_CMVDCOM02(oModelCNZ:GetValue("CNZ_CC"), .T.))
                        lRetorno := .F.
                        Exit
                    EndIf
                EndIf
            Next nItemCNZ
            //Qualquer inconsistência efetua a quebra do laço
            If !lOk .Or. !lRetorno
                lRetorno := .F.
                Exit
            EndIf
        EndIf
    Next nItemCNE

	FwRestRows(aSaveLines)
	FwFreeArray(aSaveLines)

    //Somente se for CC não preenchido corretamente e não tenha caído na validação da função CMVDCOM02
    If !lRetorno .And. !lMsgValid
        Help(Nil, Nil, "Centro de Custo", Nil, "Centro de Custo não informado.",;
            1, 0, Nil, Nil, Nil, Nil, Nil, {"Informe o Centro de Custo diretamente na linha do item ou informe o rateio na aba " +;
                "'Rateio Contábil do Item'."})
    EndIf

Return lRetorno
