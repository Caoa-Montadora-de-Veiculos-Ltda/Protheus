#Include "Protheus.ch"
#Include "FwMVCDef.ch"

Static __cFields1 := "WB_FILIAL|WB_HAWB|WB_PO_DI"
Static __cFields2 := "WB_FILIAL|WB_XFINIMP|WB_INVOICE|WB_MOEDA|WB_FOBMOE|WB_EVENT|WB_FORN|WB_LOJA|WB_HAWB|WB_PO_DI|WB_LINHA|WB_LOTE"
//Nr. ROF e vencimento do ROF do contrato na grade (chamado 000982), só com os campos no dicionário
Static __cFieldsR := "|WB_XROF|WB_XVNCRO"
Static __lHasRof  := Nil

/*/{Protheus.doc} F0108311
Tela de vinculo entre a nova parcela de câmbio e o contrato FINIMP.

@type   User Function
@author Rafael Riego
@since  03/10/2025
@history 18/11/2026; Joni; Chamado 000982: a parcela vinculada recebe o Nr. ROF e o vencimento do ROF do contrato; desvinculada, os dois são limpos.
/*/
User Function F0108311()

    Local aArea     As Array
    Local aButtons  As Array
    Local bCancel   As Block
    Local cQuery    As Characater

    Private cIdFinImp  As Character

    aArea   := {P05->(GetArea()), SWB->(GetArea()), GetArea()}
    cQuery  := StrTran(QuerySWB(), "?", "COUNT(0) QTDREG",, 1)
    
    If MPSysExecScalar(cQuery, "QTDREG", {Space(1), FwXFilial("SWB"), SWA->WA_HAWB, SWA->WA_PO_DI, "101"}) == 0
        Help(Nil, Nil, "Parcela de Câmbio", Nil, "Processo não possui parcelas de câmbio válidas para vincular a um Contrato FINIMP.",;
            1, 0, Nil, Nil, Nil, Nil, Nil, Nil)
    Else
        bCancel     := {|| ReplicFinI()}
        cIdFinImp   := Space(TamSX3("WB_XFINIMP")[1])

        aButtons := {   {.F., Nil},;                //#01
                        {.F., Nil},;                //#02
                        {.F., Nil},;                //#03
                        {.F., Nil},;                //#04
                        {.F., Nil},;                //#05
                        {.F., Nil},;                //#06
                        {.T., "Confirmar"},;        //#07
                        {.T., "Contrato FINIMP"},;  //#08
                        {.F., Nil},;                //#09
                        {.F., Nil},;                //#10
                        {.F., Nil},;                //#11
                        {.F., Nil},;                //#12
                        {.F., Nil},;                //#13
                        {.F., Nil},;                //#14
                        {.F., Nil}}                 //#15

        FwExecView("Parcelas de Câmbio", "F0108311", MODEL_OPERATION_UPDATE,,, {|model| ModModel(model)}, 50, aButtons, bCancel)
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})
    FwFreeArray(aArea)
    FwFreeArray(aButtons)

Return Nil

/*/{Protheus.doc} F0108312
Encapsulamento da função static VldFinImp para uso no dicionário de dados.

@type       User Function
@author     Rafael Riego
@since      14/10/2025
@version    1.0
@param      cCurrency, character, moeda da parcela atual
@return     logical, retorno da função VldFinImp
/*/
User Function F0108312(cCurrency As Characater) As Logical
Return VldFinImp(cCurrency, .T.)

/*/{Protheus.doc} ModelDef
Montagem do modelo de dados da tabela SWB (Parcelas de Câmbio).

@type       Static Function
@author     Rafael Riego
@since      10/10/2025
@version    1.0
@return     object, modelo já carregado
/*/
Static Function ModelDef() As Object

    Local bCommit   As Block
    Local bLoad     As Block
    Local oModel    As Object
    Local oStruSWB  As Object
    Local oStruXXX  As Object

    bCommit     := {|model| UpdParcels(model)}
    bLoad       := {|model| LoadData(model)}

    oModel      := MPFormModel():New("M0108305", /*bPreValidacao*/, /*bPosValid*/, /*bCommit*/bCommit, /*bCancel*/)
    oStruXXX    := FwFormStruct(1, "SWB", {|field| AllTrim(field) $ __cFields1})
    oStruSWB    := FwFormStruct(1, "SWB", {|field| AllTrim(field) $ Fields2()})

    oStruSWB:SetProperty("WB_XFINIMP", MODEL_FIELD_VALID, FwBuildFeature(STRUCT_FEATURE_VALID, "U_F0108312(FwFldGet('WB_MOEDA'))"))

    oModel:AddFields("XXXMASTER", /*cOwner*/, oStruXXX, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/)

    oModel:AddGrid("SWBDETAIL", "XXXMASTER", oStruSWB, /*bLinePre*/, /*bLinePost*/, /*bPreVal*/, /*bPosVal*/, /*BLoad*/bLoad)

    oModel:SetPrimaryKey({"FwXFilial('SWB')", "WB_HAWB", "WB_PO_DI"})

    oModel:SetRelation("SWBDETAIL", {{"WB_FILIAL"}, {"WB_FILIAL"}}, SWB->(IndexKey(1)))

    oModel:GetModel("XXXMASTER"):SetDescription("Parcelas de Câmbio")

Return oModel

/*/{Protheus.doc} ViewDef
Definicação da View.

@type       Static Function
@author     Rafael Riego
@since      10/10/2025
@version    1.0
@return     oView, objeto FwFormView
/*/
Static Function ViewDef() As Object

    Local oModel    As Object
    Local oStruSWB  As Object
    Local oStruXXX  As Object
    Local oView     As Object

    oModel      := FwLoadModel("F0108311")
    oStruXXX    := FwFormStruct(2, "SWB", {|field| AllTrim(field) $ __cFields1})
    oStruSWB    := FwFormStruct(2, "SWB", {|field| AllTrim(field) $ Fields2()},,, .T.)
    oView       := FwFormView():New()

    oView:SetModel(oModel)

    oView:AddField("VIEW_XXX", oStruXXX, "XXXMASTER")
    oView:AddGrid("VIEW_SWB", oStruSWB, "SWBDETAIL")

    oView:CreateHorizontalBox("SUPERIOR", 000)
    oView:CreateHorizontalBox("INFERIOR", 100)

    oView:SetOwnerView("VIEW_XXX", "SUPERIOR")
    oView:SetOwnerView("VIEW_SWB", "INFERIOR")

    oView:EnableTitleView("VIEW_XXX", "Parcelas de Câmbio")

    oView:SetNoInsertLine("VIEW_SWB")
    oView:SetNoDeleteLine("VIEW_SWB")

    oView:SetViewProperty("VIEW_SWB", "GRIDDOUBLECLICK",;
        {{|form, fieldName, gridLine, modelLine| CanEditGrd(form, fieldName, gridLine, modelLine)}})

Return oView

/*/{Protheus.doc} ModModel
Força alteração do modelo em toda execução.

@type       Static Function
@author     Rafael Riego
@since      10/10/2025
@version    1.0
@param      oModel, object, objeto MPFormModel, modelo de dados da tabela SWB.
@return     logical, sempre verdadeiro (não deve ser modificado)
/*/
Static Function ModModel(oModel) As Logical

    Local oView   As Object

    Default oModel  := FwModelActive()

    oView   := FwViewActive()
    oModel:lModify          := .T.
    oView:oModel:lModify    := .T.
    oView:lModify           := .T.

Return AlwaysTrue()

/*/{Protheus.doc} UpdParcels
Atualiza as parcelas com os códigos FINIMP informados.

@type       Static Function
@author     Rafael Riego
@since      10/10/2025
@version    1.0
@param      oModel, object, objeto MPFormModel, modelo de dados da tabela SWB.
@return     logical, sempre verdadeiro.
/*/
Static Function UpdParcels(oModel) As Logical

    Local aArea     As Array
    Local aRof      As Array
    Local lRof      As Logical
    Local nParcel   As Numeric
    Local oModelSWB As Object

    Default oModel  := FwModelActive()

    aArea       := {GetArea(), SWB->(GetArea()), P05->(GetArea())}
    oModelSWB   := oModel:GetModel("SWBDETAIL")
    lRof        := HasRof()

    SWB->(DbSetOrder(1))

    For nParcel := 1 To oModelSWB:Length()
        oModelSWB:GoLine(nParcel)
        If SWB->(DbSeek(oModelSWB:GetValue("WB_FILIAL") + oModelSWB:GetValue("WB_HAWB") + oModelSWB:GetValue("WB_PO_DI") +;
            oModelSWB:GetValue("WB_INVOICE") + oModelSWB:GetValue("WB_FORN") + oModelSWB:GetValue("WB_LOJA") +;
            oModelSWB:GetValue("WB_LINHA")))
            cIdFinImp := oModelSWB:GetValue("WB_XFINIMP")
            //Chamado 000982: a parcela vinculada recebe o Nr. ROF e o vencimento do ROF do contrato; desvinculada, fica sem
            aRof := IIf(lRof, RofContr(cIdFinImp), {})
            If cIdFinImp != SWB->WB_XFINIMP .Or. (lRof .And. (SWB->WB_XROF != aRof[1] .Or. SWB->WB_XVNCRO != aRof[2]))
                RecLock("SWB", .F.)
                SWB->WB_XFINIMP := cIdFinImp
                If lRof
                    SWB->WB_XROF    := aRof[1]
                    SWB->WB_XVNCRO  := aRof[2]
                EndIf
                SWB->(MsUnlock())
            EndIf
        EndIf
    Next nParcel

    AEval(aArea, {|area| RestArea(area)})

Return AlwaysTrue()

/*/{Protheus.doc} LoadData
Carrega as parcelas de câmbio.

@type       Static Function
@author     Rafael Riego
@since      10/10/2025
@version    1.0
@param      oModel, object, objeto MPFormModel, modelo de dados da tabela SWB
@param      cHAWB, character, código do processo
@param      cPO_DI, character, tipo do PO DI
@return     array, parcelas encontradas para o câmbio
/*/
Static Function LoadData(oModel As Object, cHAWB As Character, cPO_DI As Character) As Array

    Local aRetorno  As Array

    Local cAliasSWB As Characater
    Local cQuery    As Characater

    Default cHAWB   := SWA->WA_HAWB
    Default cPO_DI  := SWA->WA_PO_DI

    cQuery := StrTran(QuerySWB(), "?", StrTran(StrTran(Fields2(), "|", ","), "WB_FOBMOE", U_F0108307() + " WB_FOBMOE"),, 1)

    cAliasSWB := MPSysOpenQuery(cQuery,,,, {Space(1), FwXFilial("SWB"), cHAWB, cPO_DI, "101"})

    aRetorno := FwLoadByAlias(oModel, cAliasSWB)

    (cAliasSWB)->(DbCloseArea())

Return aRetorno

/*/{Protheus.doc} ReplicFinI
Efetua a réplica do contrato FINIMP (ou em branco) para todas as parcelas

@type       Static Function
@author     Rafael Riego
@since      10/10/2025
@version    1.0
@return     logical, sempre falso para não encerrar o browse
/*/
Static Function ReplicFinI() As Logical

    Local aRof          As Array
    Local aSaveLine	    As Array
    Local lConfirm      As Logical
    Local nParcel       As Numeric
    Local oCodFinImp    As Object
    Local oDlgFinImp    As Object
    Local oModel        As Object
    Local oModelSWB     As Object

    DEFINE MSDIALOG oDlgFinImp TITLE "Contrato FINIMP" FROM 0, 0 TO 150, 270 OF oMainWnd PIXEL STYLE DS_MODALFRAME

    @ 025, 010 SAY "Contrato FINIMP" PIXEL
    @ 022, 053 MSGET oCodFinImp VAR cIdFinImp F3 "P05" VALID VldFinImp() SIZE 078, 010 OF oDlgFinImp PIXEL

    @ 045, 010 BUTTON "Confirmar"   SIZE 50, 15 ACTION {|| lConfirm := .T., oDlgFinImp:End()} PIXEL OF oDlgFinImp
    @ 045, 080 BUTTON "Cancelar"    SIZE 50, 15 ACTION {|| lConfirm := .F., oDlgFinImp:End()} PIXEL OF oDlgFinImp

    ACTIVATE MSDIALOG oDlgFinImp CENTERED

    If lConfirm
        oModel      := FwModelActive()
        oModelSWB   := oModel:GetModel("SWBDETAIL")

        aSaveLine := FwSaveRows()
        //Chamado 000982: Nr. ROF e vencimento do ROF do contrato informado (vazio = desvincula e limpa)
        aRof := IIf(HasRof(), RofContr(cIdFinImp), {})
        For nParcel := 1 To oModelSWB:Length()
            //Posiciona antes de conferir: o lote e a moeda são os da própria linha (18/11/2026)
            oModelSWB:GoLine(nParcel)
            //Não possui baixa via LOTE FFC
            If Empty(oModelSWB:GetValue("WB_LOTE")) .And. oModelSWB:GetValue("WB_MOEDA") == P05->P05_MOEDA
                oModelSWB:LoadValue("WB_XFINIMP", cIdFinImp)
                If Len(aRof) > 0
                    oModelSWB:LoadValue("WB_XROF", aRof[1])
                    oModelSWB:LoadValue("WB_XVNCRO", aRof[2])
                EndIf
            EndIf
        Next nParcel
        FwRestRows(aSaveLine)
        FwFreeArray(aSaveLine)
        oView := FwViewActive()
        oView:Refresh()
    EndIf

Return AlwaysFalse()

/*/{Protheus.doc} VldFinImp
Efetua validação do campo Código FinImp.

@type       Static Function
@author     Rafael Riego
@since      13/10/2025
@version    1.0
@param      cCurrency, character, moeda da parcela atual
@param      lFldValid, logical, se validação do campo
@return     logical, se o campo foi preenchido da forma pertmida (vazio ou com código válido)
/*/
Static Function VldFinImp(cCurrency As Characater, lFldValid As Logical) As Logical

    Local aRof          As Array
    Local cCodFinImp    As Characater
    Local cHelpMsg      As Characater
    Local cHelpSol      As Characater
    Local lReturn       As Logical
    Local oModel        As Object

    Default cCurrency   := ""
    Default lFldValid   := .F.

    lReturn     := .T.

    If lFldValid
        cCodFinImp := FwFldGet("WB_XFINIMP")
    Else
        cCodFinImp := cIdFinImp
    EndIf

    P05->(DbSetOrder(1))
    If !(Empty(cCodFinImp))
        If !(P05->(DbSeek(FwXFilial("P05") + cCodFinImp)))
            cHelpMsg := "Código de Contrato FINIMP não encontrado."
            cHelpSol := "Informe um Código de Contrato FINIMP válido."
        ElseIf !(Empty(cCurrency)) .And. P05->P05_MOEDA != cCurrency
            cHelpMsg := "Moeda do Contrato selecionado não corresponde a moeda da parcela atual."
            cHelpSol := "Informe um Código de Contrato FINIMP contendo a mesma moeda da parcela atual."
        ElseIf !(U_F0108308())
            cHelpMsg := "Contrato se encontra com status 2 = Encerrado e não pode ser selecionado."
            cHelpSol := "Informe um Código de Contrato FINIMP que não esteja encerrado."
        Else
            If lFldValid
                If P05->P05_VALOR - (nSumValue := U_F0108305(P05->P05_IDFINI)) <= 0
                    cHelpMsg := "Contrato selecionado não possui saldo."
                    cHelpSol := "Informe um Código de Contrato FINIMP que possua saldo."
                ElseIf (nSumValue + FwFldGet("WB_FOBMOE")) > P05->P05_VALOR
                    cHelpMsg := "Parcela selecionada excede o valor do Contrato selecionado."
                    cHelpSol := "Informe um Código de Contrato que possua saldo suficiente para a parcela em questão."
                EndIf
            EndIf
        EndIf

        If !(Empty(cHelpMsg))
            lReturn := .F.
            Help(Nil, Nil, "Parcela de Câmbio", Nil, cHelpMsg, 1, 0, Nil, Nil, Nil, Nil, Nil, {cHelpSol})
        EndIf
    EndIf

    //Chamado 000982: na grade, a linha mostra o Nr. ROF e o vencimento do ROF do contrato informado (vazio = limpa)
    If lReturn .And. lFldValid .And. HasRof()
        oModel := FwModelActive()
        If ValType(oModel) == "O" .And. oModel:GetId() == "M0108305"
            aRof := RofContr(cCodFinImp)
            oModel:GetModel("SWBDETAIL"):LoadValue("WB_XROF", aRof[1])
            oModel:GetModel("SWBDETAIL"):LoadValue("WB_XVNCRO", aRof[2])
        EndIf
    EndIf

Return lReturn

/*/{Protheus.doc} HasRof
Indica se o dicionário já tem o Nr. ROF e o vencimento do ROF na parcela (update do chamado 000982).

@type       Static Function
@author     Joni
@since      18/11/2026
@return     logical, verdadeiro caso os campos existam
/*/
Static Function HasRof() As Logical

    Local aArea As Array

    If __lHasRof == Nil
        aArea := GetArea()
        IIf(Select("P05") == 0, ChkFile("P05"), Nil)
        IIf(Select("SWB") == 0, ChkFile("SWB"), Nil)
        __lHasRof := Select("P05") > 0 .And. Select("SWB") > 0 .And.;
            P05->(FieldPos("P05_NRROF")) > 0 .And. P05->(FieldPos("P05_VNCROF")) > 0 .And.;
            SWB->(FieldPos("WB_XROF")) > 0 .And. SWB->(FieldPos("WB_XVNCRO")) > 0
        RestArea(aArea)
    EndIf

Return __lHasRof

/*/{Protheus.doc} Fields2
Campos da grade de parcelas: os de sempre e, com o dicionário do chamado 000982, o Nr. ROF e o vencimento do ROF.

@type       Static Function
@author     Joni
@since      18/11/2026
@return     character, lista separada por |
/*/
Static Function Fields2() As Character
Return __cFields2 + IIf(HasRof(), __cFieldsR, "")

/*/{Protheus.doc} RofContr
Nr. ROF e vencimento do ROF do contrato (P05). Contrato vazio ou não encontrado = os dois vazios.

@type       Static Function
@author     Joni
@since      18/11/2026
@param      cCodFinImp, character, código do contrato
@return     array, {Nr. ROF, vencimento do ROF}
/*/
Static Function RofContr(cCodFinImp As Character) As Array

    Local aArea As Array
    Local aRof  As Array

    aRof := {Space(TamSX3("WB_XROF")[1]), CToD("")}

    If !(Empty(cCodFinImp))
        aArea := P05->(GetArea())
        P05->(DbSetOrder(1))
        If P05->(DbSeek(FwXFilial("P05") + cCodFinImp))
            aRof := {P05->P05_NRROF, P05->P05_VNCROF}
        EndIf
        RestArea(aArea)
    EndIf

Return aRof

/*/{Protheus.doc} CanEditGrd
Só permite alterar o campo Código FINIMP (nenhum outro campo tem permissão) e apenas se o LOTE FFC não esitver preenchido.

@type       Static Function
@author     Rafael Riego
@since      13/10/2025
@version    1.0
@return     logical, se o campo foi preenchido da forma pertmida (vazio ou com código válido)
/*/
Static Function CanEditGrd(oForm, cFieldName, nGridLine, nModelLine) As Logical
Return cFieldName == "WB_XFINIMP" .And. Empty(oForm:GetModel():GetValue("WB_LOTE"))

/*/{Protheus.doc} QuerySWB
Monta query das parcelas de câmbio (SWB).

@type       Static Function
@author     Rafael Riego
@since      14/10/2025
@version    1.0
@return     character, query referente as parcelas de câmbio do processo atual
/*/
Static Function QuerySWB() As Character

    Local cQuery    As Characater

    cQuery  := " SELECT ? " //substituir pelo valor desejado utilizando StrTran apenas na posição 1
    cQuery  += " FROM " + RetSQLName("SWB") + " SWB "
    cQuery  += " WHERE SWB.D_E_L_E_T_ = ? "
    cQuery  +=   " AND SWB.WB_FILIAL = ? "
    cQuery  +=   " AND SWB.WB_HAWB = ? "
    cQuery  +=   " AND SWB.WB_PO_DI = ? "
    cQuery  +=   " AND SWB.WB_EVENT = ? "
    //cQuery  +=   " AND SWB.WB_LOTE = ? "
    cQuery  +=   U_F0108306()

Return ChangeQuery(cQuery)
