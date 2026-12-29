#Include "TOTVS.ch"
#Include "FwMVCDef.ch"

#Define POS_RECNO   1
#Define POS_ITEMMED 2
#Define POS_ORIGEM  3
#Define POS_ORIORIG 4
#Define POS_PROCESS 5

Static __aRecSB1    := {}
Static __cChave     := "F0122601_"
Static __cCodigo    := ""
Static __cDataLog   := ""
Static __cFields1   := "P84_FILIAL|P84_CODIGO|P84_FILMED|P84_FILMED|P84_DATA|P84_HORA"
Static __cHoraLog   := ""
Static __cMsgErro   := ""
Static __lErroBlk   := .F.

/*/{Protheus.doc} F0122601
Log de troca de Produto x Origem.

@type   User Function
@author Rafael Riego
@since  11/08/2026
/*/
User Function F0122601()

    Local oBrowse   As Object

    oBrowse := FwMBrowse():New()
    oBrowse:SetAlias("P84")
    oBrowse:SetMainProc("F0122601")
    oBrowse:SetDescription("Produto x Origem")
    oBrowse:DisableDetails()
    oBrowse:Activate()

Return Nil

/*/{Protheus.doc} MenuDef
Menu de opções da rotina F0122601.

@type   Static Function
@author Rafael Riego
@since  11/08/2026
/*/
Static Function MenuDef() As Array

    Local aRotina As Array

    aRotina := {}

    //Adicionando opcoes do menu
    ADD OPTION aRotina TITLE "Visualizar"           ACTION "VIEWDEF.F0122601"   OPERATION 1 ACCESS 0
    ADD OPTION aRotina TITLE "Restaurar Origens"    ACTION "U_F0122602"         OPERATION 5 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Montagem do modelo de dados da tabela P84 (Parcelas de Câmbio).

@type       Static Function
@author     Rafael Riego
@since      17/08/2026
@version    1.0
@return     object, modelo já carregado
/*/
Static Function ModelDef() As Object

    Local bCommit       As Block
    Local bLoad         As Block
    Local oModel        As Object
    Local oStruP84Gr    As Object
    Local oStruP84Hd    As Object

    bLoad := {|model| LoadData(model)}

    oModel      := MPFormModel():New("M0122601", /*bPreValidacao*/, /*bPosValid*/, /*bCommit*/bCommit, /*bCancel*/)
    oStruP84Gr  := FwFormStruct(1, "P84", {|field| AllTrim(field) $ __cFields1})
    oStruP84Hd  := FwFormStruct(1, "P84", {|field| !(AllTrim(field) $ __cFields1)})

    oModel:AddFields("XXXMASTER", /*cOwner*/, oStruP84Gr, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/)

    oModel:AddGrid("P84DETAIL", "XXXMASTER", oStruP84Hd, /*bLinePre*/, /*bLinePost*/, /*bPreVal*/, /*bPosVal*/, /*BLoad*/bLoad)

    oModel:SetPrimaryKey({"FwXFilial('P84')", "P84_CODIGO"})

    oModel:SetRelation("P84DETAIL", {{"P84_FILIAL"}, {"P84_CODIGO"}}, P84->(IndexKey(1)))

    oModel:GetModel("XXXMASTER"):SetDescription("Produto x Origem")

Return oModel

/*/{Protheus.doc} ViewDef
Definicação da View.

@type       Static Function
@author     Rafael Riego
@since      17/08/2026
@version    1.0
@return     oView, objeto FwFormView
/*/
Static Function ViewDef() As Object

    Local oModel        As Object
    Local oStruP84Gr    As Object
    Local oStruP84Hd    As Object
    Local oView         As Object

    oModel      := FwLoadModel("F0122601")
    oStruP84Gr  := FwFormStruct(2, "P84", {|field| AllTrim(field) $ __cFields1})
    oStruP84Hd  := FwFormStruct(2, "P84", {|field| !(AllTrim(field) $ __cFields1)},,, .F.)
    oView       := FwFormView():New()

    oView:SetModel(oModel)

    oView:AddField("VIEW_XXX", oStruP84Gr, "XXXMASTER")
    oView:AddGrid("VIEW_P84", oStruP84Hd, "P84DETAIL")

    oView:CreateHorizontalBox("SUPERIOR", 020)
    oView:CreateHorizontalBox("INFERIOR", 080)

    oView:SetOwnerView("VIEW_XXX", "SUPERIOR")
    oView:SetOwnerView("VIEW_P84", "INFERIOR")

    oView:EnableTitleView("VIEW_XXX", "Produto x Origem")

    oView:SetNoInsertLine("VIEW_P84")
    oView:SetNoDeleteLine("VIEW_P84")

Return oView

/*/{Protheus.doc} LoadData
Realiza carga do modelo.

@type       Static Function
@author     Rafael Riego
@since      17/08/2026
@version    1.0
@param      oModel, object, objeto MPFormModel, modelo de dados da tabela P84
@return     array, trocas de origem
/*/
Static Function LoadData(oModel As Object) As Array

    Local aRetorno  As Array
    Local cAliasP84 As Character
    Local cQuery    As Character

    cQuery := StrTran(QueryP84(), "?", StrTran(__cFields2, "|", ","),, 1)

    cAliasP84 := MPSysOpenQuery(cQuery,,,, {Space(1), P84->P84_FILIAL, P84->P84_CODIGO})

    aRetorno := FwLoadByAlias(oModel, cAliasP84)

    (cAliasP84)->(DbCloseArea())

Return aRetorno

/*/{Protheus.doc} QueryP84
Monta query de produto x origem (P84).

@type       Static Function
@author     Rafael Riego
@since      17/08/2026
@version    1.0
@return     character, query produto x origem
/*/
Static Function QueryP84() As Character

    Local cQuery    As Character

    cQuery  := " SELECT ? " //substituir pelo valor desejado utilizando StrTran apenas na posição 1
    cQuery  += " FROM " + RetSQLName("P84") + " P84 "
    cQuery  += " WHERE P84.D_E_L_E_T_ = ? "
    cQuery  +=   " AND P84.P84_FILIAL = ? "
    cQuery  +=   " AND P84.P84_CODIGO = ? "

Return ChangeQuery(cQuery)

/*/{Protheus.doc} F0122602
Processa o estorno completo dos registros da tabela P84. 
Esse cenário ocorre em caso de queda do sistema

@type   User Function
@author Rafael Riego
@since  18/08/2026
@param  aParam, array, array contendo empresa e filial para iniciar em caso de job
@return Nil
/*/
User Function F0122602(aParam As Array)

    If IsBlind() //Via JOB
        RestTdsOri(aParam[1], aParam[2])
    Else
        Processa({|| RestTdsOri()}, "Restaurando Origens dos Produtos...")
    EndIf

Return Nil

/*/{Protheus.doc} F0122603
Realiza a validação e trava dos registros CND e CNE com origem modificada.

@type   Static Function
@author Rafael Riego
@since  19/08/2026
@param  nRecnoCND, numeric, recno da medição (CND)
@return logical, verdadeiro caso consiga travar 100% da medição e seus itens com origem modificada
/*/
User Function F0122603(nRecnoCND As Numeric) As Logical

    Local aArea     As Array
    Local cChaveCNE As Character
    Local lSucesso  As Logical

    lSucesso    := .T.
    aArea       := {CNE->(GetArea()), GetArea()}

    CND->(DbGoTo(nRecnoCND))
    If TravaMedic(CND->CND_FILIAL, CND->CND_NUMMED)
        CNE->(DbSetOrder(5)) //CND_FILIAL + CND_CONTRA + CND_REVISA + CND_NUMMED
        cChaveCNE := FwXFilial("CNE") + CND->CND_CONTRA + CND->CND_REVISA + CND->CND_NUMMED
        If CNE->(DbSeek(cChaveCNE))
            While CNE->(!(EoF())) .And. CNE->(CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMMED) == cChaveCNE
                //Somente itens liberados - não deve tentar travar nenhum item que tenha sido recusado na aprovação 
                If CNE->CNE_XSITUA == "L"
                    //Caso não consiga travar os produtos atualiza campo de erro e libera as travas
                    If !(lSucesso := TravaProdt(CNE->CNE_PRODUT))
                        AtuCpoErro()
                        LibMedicao(CNE->CNE_FILIAL, CNE->CNE_NUMMED)
                        Exit
                    EndIf
                EndIf
                CNE->(DbSkip())
            End
        EndIf
    Else
        lSucesso := .F.
        AtuCpoErro()
    EndIf

    If !lSucesso
        If IsBlind()
            Help(Nil, Nil, "Trava", Nil, __cMsgErro, 1, 0, Nil, Nil, Nil, Nil, Nil, {"Tente novamente após alguns segundos."})
            FwLogMsg("INFO",, "INFO",,,, __cMsgErro,,,)
        Else
            FwAlertHelp(__cMsgErro, "Tente novamente após alguns segundos.")
        EndIf
    EndIf

    LimpaStatic()

    AEval(aArea, {|area| FwRestArea(area)})

Return lSucesso

/*/{Protheus.doc} F0122604
Efetua a troca das origens de todos os produtos que foram travados com semáforo. Caso não consiga, não segue com a execução.

@type   User Function
@author Rafael Riego
@since  21/08/2026
@return logical, verdadeiro caso tenha travado todos os produtos e efetuado a troca das origens
/*/
User Function F0122604() As Logical

    Local lSucesso  As Logical
    Local nProduto  As Numeric

    lSucesso := .T.

    For nProduto := 1 To Len(__aRecSB1)
        SB1->(DbGoTo(__aRecSB1[nProduto][POS_RECNO]))
        //Em caso de erro não efetua a troca de outros produtos 
        If !(lSucesso := SB1->(SimpleLock()))
            __lErroBlk := .T.
            MsgErro("Não foi possível realizar a trava do produto." + CRLF +;
                        "Produto: " + AllTrim(SB1->B1_COD) + " - " + AllTrim(SB1->B1_DESC) + ".")
            Help(Nil, Nil, "Trava", Nil, __cMsgErro, 1, 0, Nil, Nil, Nil, Nil, Nil,;
                {"Tente novamente após alguns segundos."})
            Exit
        EndIf
        SB1->B1_ORIGEM := __aRecSB1[nProduto][POS_ORIGEM]
    Next nProduto

Return lSucesso

/*/{Protheus.doc} F0122605
Adiciona o campo ou atualiza o campo C7_XPRDORI na linha atual do pedido de compra (SC7).

@type   User Function
@author Rafael Riego
@since  21/08/2026
@param  aItemAtual, array, linha atual do pedido de compra (SC7)
/*/
User Function F0122605(aItemAtual As Array)

    Local aArea         As Array
    Local cOrigemPed    As Character
    Local nPosPrdOri    As Numeric
    Local nPosProd      As Numeric
    Local lSucesso      As Logical

    aArea       := {SB1->(GetArea()), GetArea()}
    lSucesso    := .T.
    nPosProd    := AScan(aItemAtual, {|campo| AllTrim(campo[1]) == "C7_PRODUTO"})
    
    If Empty(cOrigemPed := CNE->CNE_XORIGE)
        SB1->(DbSetOrder(1))
        If SB1->(DbSeek(FwXFilial("SB1") + aItemAtual[nPosProd]))
            cOrigemPed := SB1->B1_ORIGEM
        EndIf
    EndIf

    If (nPosPrdOri  := AScan(aItemAtual, {|campo| AllTrim(campo[1]) == "C7_XPRDORI"})) == 0
        AAdd(aItemAtual, {"C7_XPRDORI", cOrigemPed, Nil})
    Else
        aItemAtual[nPosPrdOri][2] := cOrigemPed
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} F0122606
Efetua a liberação da medição posicionada e todos seus itens.

@type   User Function
@author Rafael Riego
@since  24/08/2026
/*/
User Function F0122606()

    LibMedicao(CND->CND_FILIAL, CND->CND_NUMMED)

Return Nil

/*/{Protheus.doc} F0122607
Carrega Origem contida no item do contrato (CNB) para a medição (CNE).
Função executada durante o SetValue do campo CNE_QUANT pós seleção de planilha.

@type   User Function
@author Rafael Riego
@since  19/08/2026
@param  oModel, object, modelo da tabela CNE - Itens da Medição
@return Nil
/*/
User Function F0122607(oModel As Object)

    //Caso seja excedente (produto em branco) não traz origem
    If !(Empty(oModel:GetValue("CNE_PRODUT")))
        oModel:LoadValue("CNE_XORIGE", CNB->CNB_XORIGE)
    EndIf

Return Nil

/*/{Protheus.doc} F0122608
Rotina executada no ponto de entrada MT120LOK para realizar a restauração da origem do produto.

@type   User Function
@author Rafael Riego
@since  25/08/2026
@param  cProduto, character, código do produto atual
@param  cItemMedic, character, item da medição
@return Nil
/*/
User Function F0122608(cProduto As Character, cItemMedic As Character)

    Local aArea     As Array
    Local nPosProd  As Numeric
    Local nProduto  As Numeric
    Local lRestaura As Logical

    aArea       := {SB1->(GetArea()), GetArea()}
    lRestaura   := Len(__aRecSB1) > 0 //Apenas se tiver algum produto para restaurar

    SB1->(DBSetOrder(1))
    If lRestaura .And. SB1->(MsSeek(FwXFilial("SB1") + cProduto))
        nSB1Recno := SB1->(RecNo())
        For nProduto := 1 To Len(__aRecSB1)
            //Verifica todos os produtos iguais
            If __aRecSB1[nProduto][POS_RECNO] == nSB1Recno
                If nPosProd == Nil
                    nPosProd := nProduto
                EndIf
                //Se não for o mesmo item e não estiver processado marca para não resutarar origem
                If AllTrim(__aRecSB1[nProduto][POS_ITEMMED]) != AllTrim(cItemMedic)
                    If !__aRecSB1[nProduto][POS_PROCESS]
                        lRestaura := .F.
                    EndIf
                Else
                    __aRecSB1[nProduto][POS_PROCESS] := .T.
                EndIf
            EndIf
        Next nProduto
        //Apenas se produto tiver a troca de origem
        If lRestaura .And. nPosProd != Nil
            //produto já lockado pela função U_F0122604
            SB1->B1_ORIGEM := __aRecSB1[nPosProd][POS_ORIORIG]
            SB1->(MsUnlock())
        EndIf
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} F0122609
Rotina executada no ponto de entrada MT103IPC para cada item executado.
Recarrega o valor do campo D1_CLASFIS com base no campo customiado C7_XPRDORI.

@type   User Function
@author Rafael Riego
@since  26/08/2026
@param  nItem, numeric, número do item sendo executado.
@return Nil
/*/
User Function F0122609(nItem As Numeric) As Character

    Local nPosSitTrb    As Numeric
    Local cCpoSitTrb    As Character

    Default nItem := n

    cCpoSitTrb  := "D1_CLASFIS"
    nPosSitTrb  := AScan(aHeader, {|header| AllTrim(header[2]) == cCpoSitTrb})

    If !(Empty(SC7->C7_XPRDORI)) .And. SubStr(aCols[nItem][nPosSitTrb], 1, 1) != SC7->C7_XPRDORI
        __ReadVar := PadR(cCpoSitTrb, 10)
        &("M->" + __ReadVar) := SC7->C7_XPRDORI + SubStr(aCols[nItem][nPosSitTrb], 2, 2) //Ex.: "1" + "00" = "100"
        &(GetSX3Cache(__ReadVar, "X3_VALID"))
        RunTrigger(2, nItem, Nil,, __ReadVar)
        A103Trigger(cCpoSitTrb)
    EndIf

Return Nil

/*/{Protheus.doc} F0122610
Retorna se houve erro durante a trava dos registros (lock).

@type   User Function
@author Rafael Riego
@since  01/09/2026
@return logical, retorna o conteúdo da variável __lErroBlk. Verdadeiro = erro.
/*/
User Function F0122610()
Return __lErroBlk

/*/{Protheus.doc} F0122611
Reseta variável __lErroBlk para falso após execução.

@type   User Function
@author Rafael Riego
@since  01/09/2026
/*/
User Function F0122611()
    __lErroBlk := .F.
Return Nil

/*/{Protheus.doc} F0122612
Job para reprocessamento em caso de erro por bloqueio (lock) de registros.

@type   User Function
@author Rafael Riego
@since  02/09/2026
@param  cEmpJob, character, empresa para logar via job
@param  cFilJob, character, filial para logar via job
@return Nil
/*/
User Function F0122612(cEmpJob As Character, cFilJob As Character)

    Local cCodigoAnt    As Character
    Local cBkpFilial    As Character
    Local cBkpNumEmp    As Character
    Local lAmbAberto    As Logical
    Local nSM0Recno     As Numeric

    lAmbAberto := .F.
    cCodigoAnt := ""

    If Type("cEmpAnt") == "U" .Or. Type("cFilAnt") == "U"
        lAmbAberto  := .T.
        RPCSetEnv(cEmpJob, cFilJob,,, "GCT")
    Else
        cBkpFilial  := cFilAnt
        nSM0Recno   := SM0->(RecNo())
        cBkpNumEmp  := cNumEmp
    EndIf

    cAliasCND := QueryCND()

    While (cAliasCND)->(!(EoF()))
        CND->(DbGoTo((cAliasCND)->CNDRECNO))

        //Posiciona na filial correta para o processamento
        If cFilAnt != CND->CND_FILIAL
            cFilAnt := CND->CND_FILIAL
            cNumEmp := cEmpAnt + cFilAnt
            SM0->(DbSeek(cEmpAnt + cFilAnt))
        EndIf

        U_F0120901(CND->(RecNo()), .T.)

        (cAliasCND)->(DbSkip())
    End

    If lAmbAberto
        RPCClearEnv()
    Else
        SM0->(DbGoTo(nSM0Recno))
        cFilAnt := cBkpFilial
        cNumEmp := cBkpNumEmp
    EndIf

Return Nil

/*/{Protheus.doc} F0122613
Valida se permite alterar/excluir um produto. Localizado no ponto de entrada MATA010.

@type   Static Function
@author Rafael Riego
@since  11/09/2026
@return logical, verdadeiro caso permita alterar o produto
/*/
User Function F0122613() As Logical

    Local lPermite As Logical

    If !(lPermite := DelProdAnt(SB1->B1_FILIAL, SB1->B1_COD))
        Help(Nil, Nil, "Origem do Produto", Nil, "Produto se encontra em uso pela rotina de Medição de Contrato.",;
            1, 0, Nil, Nil, Nil, Nil, Nil, {"Tente novamente após alguns instantes."})
    EndIf

Return lPermite

/*/{Protheus.doc} F0122614
Valida origem (CNB_XORIGE ou CNE_XORIGE) para produtos iguais na mesma planilha/medição.

@type   Static Function
@author Rafael Riego
@since  14/09/2026
@param  cTabela, character, tabela a ser verificada (CNE ou CNB)
@param  nMomento, numeric, 1 = Linha Ok; 2 = Tudo Ok
@return logical, verdadeiro caso permita seguir
/*/
User Function F0122614(cTabela As Character, nMomento As Numeric) As Logical
    
    Local oModel    As Object
    Local lOk       As Logical

    Default nMomento := 1 

    oModel  := FwModelActive()
    lOk     := .T.

    //Chamada na validação total do modelo - equivalente à TudoOk
    If nMomento == 1
        lOk := VerifItPla(  cTabela,;
                            FwFldGet(cTabela + "_PRODUT"),;
                            FwFldGet(cTabela + "_ITEM"),;
                            FwFldGet(cTabela + "_XORIGE"),;
                            oModel:GetModel(IIf(cTabela == "CNB", "CNBDETAIL", "CNEDETAIL"))) //Itens da Planilha
    Else
        lOk := VerifPlani(cTabela, oModel)
    EndIf

Return lOk

/*/{Protheus.doc} VerifPlani
Valida a origem de todos os produtos da mesma planilha.

@type   Static Function
@author Rafael Riego
@since  23/09/2026
@param  cTabela, character, tabela a ser verificada
@param  oModel, object, modelo de dados atual
@return logical, verdadeiro caso a origem esteja igual para todos os produtos iguais
/*/
Static Function VerifPlani(cTabela As Character, oModel As Object) As Logical

    Local aPlaniProd    As Array
    Local aSaveLines    As Array
    Local cPlanilha     As Character     
    Local cProduto      As Character      
    Local lMedicao      As Logical
    Local lOk           As Logical
    Local nItem         As Numeric
    Local nPlanilha     As Numeric
    Local nPosProdut    As Numeric
    Local oModelPlan    As Object
    Local oModelItem    As Object

    aSaveLines  := FwSaveRows()
    lOk         := .T.
    lMedicao    := cTabela == "CNE" //se CNE = Medição; Se CNB = Contrato
    oModelPlan  := oModel:GetModel(IIf(!lMedicao, "CNADETAIL", "CXNDETAIL"))

    For nPlanilha := 1 To oModelPlan:Length()
        aPlaniProd  := {}
        oModelPlan:GoLine(nPlanilha)
        //Verifica se planilha está deletada ou se é medição e se a planilha está selecionada
        If oModelPlan:IsDeleted() .Or. (lMedicao .And. !oModelPlan:GetValue("CXN_CHECK"))
            Loop
        EndIf
        oModelItem  := oModel:GetModel(IIf(!lMedicao, "CNBDETAIL", "CNEDETAIL"))
        cPlanilha   := oModelPlan:GetValue(IIf(!lMedicao, "CNA_NUMERO", "CXN_NUMPLA"))
        For nItem := 1 To oModelItem:Length()
            oModelItem:GoLine(nItem)
            cProduto := FwFldGet(cTabela + "_PRODUT")

            //Se deletado ou Produto já verificado
            If oModelItem:IsDeleted() .Or. (nPosProdut := AScan(aPlaniProd, {|produto| produto == cProduto}) > 0)
                Loop
            EndIf

            If !(lOk := VerifItPla( cTabela,;
                                    FwFldGet(cProduto),;
                                    FwFldGet(cTabela + "_ITEM"),;
                                    FwFldGet(cTabela + "_XORIGE"),;
                                    oModel:GetModel(IIf(!lMedicao, "CNBDETAIL", "CNEDETAIL")))) //Itens da Planilha
                Exit
            Else
                AAdd(aPlaniProd, cProduto)
            EndIf
        Next nItem
        FwFreeArray(aPlaniProd)
        //Em caso de erro no item encerra laço
        If !lOk
            Exit
        EndIf
    Next nPlanilha

    FwFreeArray(aPlaniProd)
    FwRestRows(aSaveLines)
    FwFreeArray(aSaveLines)

Return lOk

/*/{Protheus.doc} VerifItPla
Valida produto + item com o restante da planilha.

@type   Static Function
@author Rafael Riego
@since  22/09/2026
@param  cTabela, character, tabela a ser verificada
@param  cProdAtual, character, código do produto atual
@param  cItemAtual, character, item atual 
@param  cOriPrdAtu, character, origem do produto atual
@param  oModelItem, object, modelo de dados atual
@return logical, verdadeiro caso permita alterar o produto
/*/
Static Function VerifItPla(cTabela As Character, cProdAtual As Character, cItemAtual As Character, cOriPrdAtu, oModelItem As Object) As Logical

    Local aSaveLines    As Array
    Local lOk           As Logical
    Local nItem         As Numeric

    aSaveLines  := FwSaveRows()
    lOk         := .T.

    For nItem := 1 To oModelItem:Length()
        oModelItem:GoLine(nItem)
        //Apenas valida itens diferentes
        If cItemAtual == oModelItem:GetValue(cTabela + "_ITEM")
            Loop
        //Não permite Produtos iguais com Origens diferentes
        ElseIf cProdAtual == oModelItem:GetValue(cTabela + "_PRODUT") .And. cOriPrdAtu != oModelItem:GetValue(cTabela + "_XORIGE")
            lOk := .F.
            Help(Nil, Nil, "Origem do Produto", Nil, "Não é permitido que o mesmo produto possua origens diferentes na mesma planilha do contrato.",;
                1, 0, Nil, Nil, Nil, Nil, Nil, {"Informe a mesma origem para o mesmo produto para prosseguir."})
            Exit
        EndIf
    Next nItem

    FwRestRows(aSaveLines)
    FwFreeArray(aSaveLines)

Return lOk

/*/{Protheus.doc} QueryCND
Restaura todas as origens. Rotina executada via menu ou job.

@type   Static Function
@author Rafael Riego
@since  03/09/2026
@return character, query para buscar medições a serem reprocessadas
/*/
Static Function QueryCND() As Character

    Local cQuery As Character

    cQuery := " SELECT CND.R_E_C_N_O_ CNDRECNO "
    cQuery += " FROM " + RetSQLName("CND") + " CND "
    cQuery += " WHERE 1 = 1 "
    cQuery +=   " AND CND.D_E_L_E_T_ = ? "
    cQuery +=   " AND CND.CND_SITUAC = ? "
    cQuery +=   " AND CND.CND_XERRBL = ? "
    cQuery += " ORDER BY CND.CND_FILIAL, CND.CND_NUMMED "

Return MPSysOpenQuery(ChangeQuery(cQuery),,,, {Space(1), "A", "1"})

/*/{Protheus.doc} RestTdsOri
Restaura todas as origens. Rotina executada via menu ou job.

@type   Static Function
@author Rafael Riego
@since  18/08/2026
@param  cEmpJob, character, empresa para logar via job
@param  cFilJob, character, filial para logar via job
/*/
Static Function RestTdsOri(cEmpJob As Character, cFilJob As Character)

    Local cCodigoAnt    As Character
    Local lAmbAberto    As Logical

    lAmbAberto := .F.
    cCodigoAnt := ""

    If Type("cEmpAnt") == "U" .Or. Type("cFilAnt") == "U"
        lAmbAberto := .T.
        //PCCRFO - 13/11/2026 - Chamado 000963
        RPCSetEnv(cEmpJob, cFilJob) //,,,, GetEnvServer(), {})
    EndIf

    P84->(DbGoTop())
    While P84->(!(EoF()))
        If cCodigoAnt == P84->P84_CODIGO
            P84->(DbSkip())
            Loop
        EndIf
        cCodigoAnt := P84->P84_CODIGO
        RestOrigem(P84->P84_CODIGO)
        P84->(DbSkip())
    End

    If lAmbAberto
        RPCClearEnv()
    EndIf

Return Nil

/*/{Protheus.doc} RestOrigem
Resutara todos os produtos com base no código do processo (P84_CODIGO).

@type   Static Function
@author Rafael Riego
@since  18/08/2026
@param  cCodigo, character, Código do processo (P84_CODIGO)
@return logical, falso em caso de falha em alguma restauração 
/*/
Static Function RestOrigem(cCodigo As Character)

    Local aArea         As Array
    Local cChaveSema    As Character
    Local lSucesso      As Logical

    aArea := {P84->(GetArea()), GetArea()}

    lSucesso := .T. //Sempre que UM erro ocorrer a variável deve ficar .F. e não retornar para .T.

    //Posiciona no primeiro registro busca o código atual
    P84->(DbGoTop())
    P84->(DbSetOrder(1))
    If P84->(DbSeek(FwXFilial("P84") + cCodigo))
        //Semáforo da Medição inteira 
        If LockByName(cChaveSema := __cChave + P84->(P84_FILMED + P84_NUMMED))
            While P84->(!(EoF())) .And. P84->P84_CODIGO == cCodigo
                If P84->(SimpleLock()) .And. RestProdut(P84->P84_FILPRD, P84->P84_PRODUT, P84->P84_ORIGEM)
                    P84->(DbDelete())
                    P84->(MsUnlock())
                Else
                    lSucesso := .F.
                EndIf
                P84->(DbSkip())
            End
            //Todo - Ativar após validação completa da rotina
            //DbSelectArea("P84")
            //Pack
            UnlockByName(cChaveSema)
        Else
            lSucesso := .F.
        EndIf
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return lSucesso

/*/{Protheus.doc} RestProdut
Restaura origem do produto com base na tabela P84.

@type   Static Function
@author Rafael Riego
@since  18/08/2026
@param  cFilProdut, character, filial do produto
@param  cProduto, character, código do produto
@param  cOrigemOri, character, origem do produto antes da alteração
@return logical, verdadeiro em caso de restauração com sucesso
/*/
Static Function RestProdut(cFilProdut As Character, cProduto As Character, cOrigemOri As Character) As Logical

    Local aArea         As Array
    Local cChaveSema    As Character
    Local lSucesso      As Logical

    aArea       := {SB1->(GetArea()), GetArea()}
    lSucesso    := .T.

     //Caso consiga travar o produto realiza
    If SB1->(DbSeek(cFilProdut + cProduto))
        If (lSucesso := LockByName(cChaveSema := __cChave + cFilProdut + cProduto))
            If SB1->B1_ORIGEM != cOrigemOri
                If SB1->(SimpleLock())
                    SB1->B1_ORIGEM := cOrigemOri
                    SB1->(MsUnlock())
                Else
                    lSucesso := .F.
                    MsgErro("Não foi possível realizar a trava do produto para restauração da origem." + CRLF +;
                                "Produto: "    + AllTrim(SB1->B1_COD) + " - " + AllTrim(SB1->B1_DESC) + ".")
                EndIf
            EndIf
            UnlockByName(cChaveSema)
        EndIf
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return lSucesso

/*/{Protheus.doc} TravaMedic
Realiza a validação e trava dos registros CND/CNE com origem modificada.

@type   Static Function
@author Rafael Riego
@since  19/08/2026
@param  cFilMedica, character, filial da medição
@param  cMedicao, numeric, número da medição
@return logical, verdadeiro caso consiga travar a medição
/*/
Static Function TravaMedic(cFilMedica As Character, cMedicao As Character) As Logical

    Local lTrava As Logical

    lTrava := .T.

    //Se conseguir travar a medição retorna .T., caso contrário .F.
    If !(lTrava := LockByName(__cChave + cFilMedica + cMedicao))
        __cMsgErro := "Medição se encontra em uso por outra rotina."   
    Else
        lTrava := DelMedAnt(cFilMedica, cMedicao)
    EndIf

Return lTrava

/*/{Protheus.doc} DelMedAnt
Restaura e exclui a medição passada por parâmetro.

@type   Static Function
@author Rafael Riego
@since  21/08/2026
@param  cFilMedica, character, filial da medição
@param  cMedicao, numeric, número da medição
@return logical, verdadeiro caso consiga restaurar e deletar a medição
/*/
Static Function DelMedAnt(cFilMedica As Character, cMedicao As Character)

    Local aArea         As Array
    Local lSucesso      As Logical

    aArea       := {SB1->(GetArea()), GetArea()}
    lSucesso    := .T.

    P84->(DbSetOrder(2))
    If P84->(DbSeek(cFilMedica + cMedicao))
        lSucesso := RestOrigem(P84->P84_CODIGO)
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return lSucesso

/*/{Protheus.doc} LibMedicao
Realiza a liberação do semáforo da medição (completa).

@type   Static Function
@author Rafael Riego
@since  19/08/2026
@param  cFilMedica, character, filial da medição
@param  cMedicao, numeric, número da medição
/*/
Static Function LibMedicao(cFilMedica As Character, cMedicao As Character)
    DelMedAnt(cFilMedica + cMedicao)
    UnlockByName(__cChave + cFilMedica + cMedicao)
    LibTravas()
Return Nil

/*/{Protheus.doc} TravaProdt
Realiza a trava do produto informado via parâmetro.

@type   Static Function
@author Rafael Riego
@since  19/08/2026
@param  cProduto, character, código do produto
@return logical, verdadeiro caso consiga travar o produto
/*/
Static Function TravaProdt(cProduto As Character) As Logical

    Local lSucesso  As Logical

    lSucesso := .T.

    SB1->(DbSetOrder(1))
    //Só adiciona caso consiga travar o produto e a origem seja diferente
    If SB1->(DbSeek(FwXFilial("SB1") + cProduto))
        //Trava produto para verificar trocas de origem
        If (lSucesso := LockByName(__cChave + SB1->(B1_FILIAL + B1_COD)))
            If (lSucesso := DelProdAnt(SB1->B1_FILIAL, SB1->B1_COD))
                If SB1->B1_ORIGEM != CNE->CNE_XORIGE
                    AAdd(__aRecSB1, {SB1->(RecNo()), CNE->CNE_ITEM, CNE->CNE_XORIGE, SB1->B1_ORIGEM, .F.}) //.F. = Não Processado / .T. = Processado
                    GravaLog(CNE->CNE_FILIAL, CNE->CNE_NUMMED, SB1->B1_FILIAL, SB1->B1_COD, SB1->B1_ORIGEM)
                Else
                    //Libera produto caso não a trava não seja mais necessária 
                    UnlockByName(__cChave + SB1->(B1_FILIAL + B1_COD))
                EndIf
            EndIf
        Else
            __cMsgErro := "Não foi possível realizar a trava do produto " + AllTrim(SB1->B1_COD) + " - " +;
                AllTrim(SB1->B1_DESC) + "."
        EndIf
    EndIf

Return lSucesso

/*/{Protheus.doc} DelProdAnt
Restaura e exclui todas as ocorrências de alteração de origem do mesmo produto, independente da medição.

@type   Static Function
@author Rafael Riego
@since  24/08/2026
@param  cFilProdut, character, filial do produto
@param  cProduto, character, código do produto
@return logical, verdadeiro caso consiga restaurar e excluir todas as ocorrências pendentes do mesmo produto
/*/
Static Function DelProdAnt(cFilProdut As Character, cProduto As Character) As Logical

    Local aArea         As Array
    Local cChave        As Character
    Local lSucesso      As Logical
    Local lAlteraPrd    As Logical

    aArea       := {P84->(GetArea()), GetArea()}
    cChave      := cFilProdut + cProduto
    lSucesso    := .T.

    P84->(DbSetOrder(3)) //P84_FILPRD + P84_PRODUT
    If P84->(DbSeek(cChave))
        While P84->(!(EoF())) .And. P84->(P84_FILPRD + P84_PRODUT) == cChave
            lAlteraPrd := .T.
            If P84->(SimpleLock())
                If P84->P84_ORIGEM != SB1->B1_ORIGEM
                    //Se for de origem diferente e não conseguir lockar = retorna falso
                    If (lAlteraPrd := SB1->(SimpleLock()))
                        SB1->B1_ORIGEM := P84->P84_ORIGEM
                        SB1->(MsUnlock())
                    EndIf
                EndIf
                //Só deleta se conseguir alterar o produto (caso necessário)
                If lAlteraPrd
                    P84->(DbDelete())
                Else
                    //Uma vez lSucesso = .F. não deixa seguir pois significa que um ou mais produtos não foram restaurados
                    lSucesso := .F.
                    MsgErro("Não foi possível realizar a trava do produto para restauração da origem." + CRLF +;
                        "Produto: " + AllTrim(SB1->B1_COD) + " - " + AllTrim(SB1->B1_DESC) + ".")
                EndIf
                P84->(MsUnlock())
            Else
                //Uma vez lSucesso = .F. não deixa seguir pois significa que um ou mais produtos não foram restaurados
                lSucesso := .F.
                MsgErro("Não foi possível realizar a trava do registro de log para restauração." + CRLF +;
                        "Filial: "      + AllTrim(P84->P84_FILMED) +;
                        "/Medição: "    + AllTrim(P84->P84_NUMMED) +;
                        "/Produto: "    + AllTrim(P84->P84_PRODUT) + ".")
            EndIf
            //Em caso de falha sai do laço
            If !lSucesso
                Exit
            EndIf
            P84->(DbSkip())
        End
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return lSucesso

/*/{Protheus.doc} LibTravas
Libera as travas de dos os produtos que foram bloqueados via semafo

@type   Static Function
@author Rafael Riego
@since  19/08/2026
/*/
Static Function LibTravas()

    Local nProduto As Numeric

    For nProduto := 1 To Len(__aRecSB1)
        SB1->(DbGoTo(__aRecSB1[nProduto][POS_RECNO]))
        UnlockByName(__cChave + SB1->(B1_FILIAL + B1_COD))
    Next nProduto

    FwFreeArray(__aRecSB1)
    __aRecSB1 := {}

Return Nil

/*/{Protheus.doc} AtuCpoErro
Atualiza o campo de erro por bloqueio.

@type   Static Function
@author Rafael Riego
@since  19/08/2026
/*/
Static Function AtuCpoErro()

    RecLock("CND", .F.)
    CND->CND_XERRBL := "1"
    CND->(MsUnLock())

Return Nil

/*/{Protheus.doc} GravaLog
Grava log após travar o registro (CNE - Item da Medição).

@type   Static Function
@author Rafael Riego
@since  19/08/2026
@param  cFilMedica, character, filial da medição
@param  cMedicao, character, código da Medição
@param  cFilProd, character filial do produto
@param  cProduto, character, código do produto
@param  cOrigemOri, character, origem do produto antes da alteração
/*/
Static Function GravaLog(cFilMedica As Character, cMedicao As Character, cFilProd As Character, cProduto As Character, cOrigemOri As Character)

    __cDataLog  := IIf(Empty(__cDataLog), Date(), __cDataLog)
    __cHoraLog  := IIf(Empty(__cHoraLog), Time(), __cHoraLog)

    If Empty(__cCodigo)
        __cCodigo := GetSXENum("P84", "P84_CODIGO")
        P84->(ConfirmSX8())
    EndIf

    RecLock("P84", .T.)
    P84->P84_FILIAL := FwXFilial("P84")
    P84->P84_CODIGO := __cCodigo
    P84->P84_DATA   := __cDataLog
    P84->P84_HORA   := __cHoraLog
    P84->P84_FILMED := cFilMedica
    P84->P84_NUMMED := cMedicao
    P84->P84_FILPRD := cFilProd
    P84->P84_PRODUT := cProduto
    P84->P84_ORIGEM := cOrigemOri
    P84->(MsUnlock())

Return Nil

/*/{Protheus.doc} LimpaStatic
Limpa variáveis static para próximo log.

@type   Static Function
@author Rafael Riego
@since  19/08/2026
/*/
Static Function LimpaStatic()

    __cCodigo   := ""
    __cDataLog  := ""
    __cHoraLog  := ""
    __cMsgErro := ""

Return Nil

/*/{Protheus.doc} MsgErro
Concatena a mensagem de erro passada por parâmetro a variável static de erro (__cMsgErro).

@type   Static Function
@author Rafael Riego
@since  19/08/2026
@param  cMensagem, character, nova mensagem de erro a ser concatenada
/*/
Static Function MsgErro(cMensagem As Character)

    __cMsgErro := IIf(Empty(__cMsgErro), cMensagem, CRLF + cMensagem)

Return Nil
