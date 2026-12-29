#Include "TOTVS.ch"
#Include "FwMVCDef.ch"

Static __cFields    := Nil
Static __cMkBrw     := "XX"
Static __cQryMark   := Nil
Static __lModCurr   := .F.
//Dicionário com o Nr. ROF e o vencimento do ROF (chamado 000982); Nil = ainda não conferido
Static __lHasRof    := Nil
//Parcela PR/PA guarda o valor em WB_PGTANT (WB_FOBMOE zerado)
Static __cVlrSWB    := "CASE WHEN SWB.WB_FOBMOE > 0 THEN SWB.WB_FOBMOE ELSE SWB.WB_PGTANT END"

/*/{Protheus.doc} F0108301
Rotina de cadastro de Contrato FINIMP.

@type       User Function
@author     Rafael Riego
@since      08/07/2025
@project    CAOA
@history    06/11/2026; Joni; Vlr Vinculado e Saldo Disponível depois do Vlr Contrato; câmbio liquidado fora do contrato não aparece para vincular.
@history    18/11/2026; Joni; Chamado 000982: Nr. ROF e Data Vencimento do ROF no contrato (P05_NRROF/P05_VNCROF) e nas parcelas vinculadas (WB_XROF/WB_XVNCRO); contrato baixado aceita alterar só o ROF e o vencimento.
/*/
User Function F0108301()

    Local aColumns      As Array
    Local aRotBackup    As Array

    Local oMarkBrows    As Object

    aRotBackup := {}

    If Type("aRotina") == "A" 
        aRotBackup := AClone(aRotina)
        aRotina := {}
    EndIf

    oMarkBrows:= FwMBrowse():New()
    oMarkBrows:SetAlias("P05")
    oMarkBrows:SetDescription(FwX2Nome("P05"))
    oMarkBrows:SetMenuDef("F0108301")
    oMarkBrows:SetMainProc("F0108301")
    //Valor vinculado e saldo disponível do contrato (retorno de 03/11/2026), depois do Vlr Contrato (retorno de 06/11/2026).
    //O browse põe as colunas do fonte antes das do dicionário: todas são montadas aqui, na ordem da tela
    oMarkBrows:SetOnlyFields({"P05_FILIAL"})
    aColumns := {ColCampo("P05_IDFINI"), ColCampo("P05_DESCRI", 20), ColCampo("P05_DTINC"), ColCampo("P05_MOEDA"),;
        ColCampo("P05_VALOR"), ColValor("Vlr Vinculado", .F.), ColValor("Saldo Disponível", .T.)}
    //Nr. ROF e vencimento do ROF depois do saldo (chamado 000982)
    If HasRof()
        AAdd(aColumns, ColCampo("P05_NRROF"))
        AAdd(aColumns, ColCampo("P05_VNCROF"))
    EndIf
    AAdd(aColumns, ColCampo("P05_DATABX"))
    AAdd(aColumns, ColCampo("P05_STATUS", 25))
    oMarkBrows:SetColumns(aColumns)
    oMarkBrows:Activate()

    oMarkBrows:DeActivate()

    If Len(aRotBackup) > 0
        aRotina := AClone(aRotBackup)
        FwFreeArray(aRotBackup)
    EndIf

Return Nil

/*/{Protheus.doc} ColCampo
Coluna da lista de contratos com um campo da P05, com título, tipo e máscara do dicionário.

@type       Static Function
@author     Joni
@since      06/11/2026
@param      cField, character, campo da P05
@param      nSize, numeric, largura da coluna; padrão = tamanho do campo
@return     object, coluna do browse
/*/
Static Function ColCampo(cField As Character, nSize As Numeric) As Object

    Local cType     As Character
    Local oColumn   As Object

    cType   := GetSX3Cache(cField, "X3_TIPO")
    oColumn := FWBrwColumn():New()
    oColumn:SetTitle(AllTrim(GetSX3Cache(cField, "X3_TITULO")))
    If !(Empty(GetSX3Cache(cField, "X3_CBOX")))
        //Campo com lista de opções: mostra a descrição (ex.: Em Aberto)
        oColumn:SetData(&("{|| X3Combo('" + cField + "', P05->" + cField + ")}"))
        cType := "C"
        oColumn:SetSize(IIf(ValType(nSize) == "N", nSize, 15))
    Else
        //Texto sem os espaços do fim: senão a coluna estreita mostra "..." em descrição curta
        oColumn:SetData(&("{|| " + IIf(cType == "C", "AllTrim(P05->" + cField + ")", "P05->" + cField) + "}"))
        oColumn:SetSize(IIf(ValType(nSize) == "N", nSize, GetSX3Cache(cField, "X3_TAMANHO")))
        oColumn:SetDecimal(GetSX3Cache(cField, "X3_DECIMAL"))
        oColumn:SetPicture(AllTrim(GetSX3Cache(cField, "X3_PICTURE")))
    EndIf
    oColumn:SetType(cType)

Return oColumn

/*/{Protheus.doc} ColValor
Coluna de valor do contrato na lista de contratos: vinculado (soma das parcelas) ou saldo (valor menos vinculado).

@type       Static Function
@author     Joni
@since      04/11/2026
@param      cTitle, character, título da coluna
@param      lSaldo, logical, verdadeiro para o saldo disponível; falso para o valor vinculado
@return     object, coluna do browse
/*/
Static Function ColValor(cTitle As Character, lSaldo As Logical) As Object

    Local oColumn As Object

    oColumn := FWBrwColumn():New()
    oColumn:SetTitle(cTitle)
    If lSaldo
        oColumn:SetData({|| P05->P05_VALOR - SumTotal(P05->P05_IDFINI)})
    Else
        oColumn:SetData({|| SumTotal(P05->P05_IDFINI)})
    EndIf
    oColumn:SetType("N")
    oColumn:SetPicture("@E 999,999,999.99")
    oColumn:SetSize(14)
    oColumn:SetDecimal(2)

Return oColumn

/*/{Protheus.doc} MenuDef
Definição do menu.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@return array, opções do menu
/*/
Static Function MenuDef() As Array

    Local aRoutine As Array

    aRoutine := {}

    ADD OPTION aRoutine TITLE "Visualizar"                          ACTION "VIEWDEF.F0108301"   OPERATION MODEL_OPERATION_VIEW   ACCESS 0
    ADD OPTION aRoutine TITLE "Incluir"                             ACTION "U_F0108303()"       OPERATION MODEL_OPERATION_INSERT ACCESS 0
    ADD OPTION aRoutine TITLE "Alterar"                             ACTION "VIEWDEF.F0108301"   OPERATION MODEL_OPERATION_UPDATE ACCESS 0
    ADD OPTION aRoutine TITLE "Excluir"                             ACTION "VIEWDEF.F0108301"   OPERATION MODEL_OPERATION_DELETE ACCESS 0
    ADD OPTION aRoutine TITLE "Contrato FINIMP x Parcela de Câmbio" ACTION "U_F0108302()"       OPERATION MODEL_OPERATION_UPDATE ACCESS 0

Return aRoutine

/*/{Protheus.doc} ModelDef
Definição do modelo de dados.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  Nil
@return object, modelo de dados
/*/
Static Function ModelDef() As Object

    Local aTrigger      As Array

    Local bLoad         As Block
    Local bCommit       As Block
    Local bPostValid    As Block

    Local oEvent        As Object
    Local oModel        As Object
    Local oStructP05    As Object
    Local oStructSWB    As Object

    bCommit     := {|model| CommitData(model)}
    bPostValid  := {|model| PostValid(model)}
    oModel      := MPFormModel():New("M0108301",, bPostValid, bCommit)
    oStructP05  := FwFormStruct(1, "P05")
    oStructSWB  := ModStruct()
    oEvent      := M0108301():New()
    bLoad       := {|oGridModel, lCopy| LoadGrid(oGridModel, lCopy)}

    //Chamado 000982: apagar o Nr. ROF apaga o vencimento do ROF; contrato baixado (sem saldo) aceita alterar só os dois
    If HasRof()
        aTrigger := FwStruTrigger("P05_NRROF", "P05_VNCROF", "CToD('')", .F., "", 0, "", "Empty(FwFldGet('P05_NRROF'))")
        oStructP05:AddTrigger(aTrigger[1], aTrigger[2], aTrigger[3], aTrigger[4])
        AEval(oStructP05:GetFields(), {|field| IIf(AllTrim(field[MODEL_FIELD_IDFIELD]) $ "P05_NRROF|P05_VNCROF", Nil,;
            oStructP05:SetProperty(field[MODEL_FIELD_IDFIELD], MODEL_FIELD_WHEN,;
                WhenOpen(oStructP05:GetProperty(field[MODEL_FIELD_IDFIELD], MODEL_FIELD_WHEN))))})
    EndIf

    oModel:AddFields("MASTER",, oStructP05)
    oModel:SetDescription(FwX2Nome("P05"))
    oModel:SetPrimaryKey({"P05_IDFINI"})
    oModel:AddGrid("DETAIL", "MASTER", oStructSWB, /*bLinePre*/, /*bLinePost*/, /*bPre - Grid Inteiro*/, /*bPos - Grid Inteiro*/, bLoad)
    oModel:GetModel("DETAIL"):SetOptional(.T.)
    oModel:GetModel("DETAIL"):SetNoInsertLine(.T.)
    oModel:GetModel("DETAIL"):SetNoDeleteLine(.T.)

    //Instalação dos eventos adicionais
    oModel:InstallEvent("F0108301",, oEvent)

Return oModel

/*/{Protheus.doc} LoadFields
Efetua a carga dos campos que serão usados nas rotinas: Grid MVC e MarkBrowse.

@type       Static Function
@author     Rafael Riego
@since      08/07/2025
/*/
Static Function LoadFields()

    //Lista delimitada dos dois lados: o filtro compara o nome inteiro ("|WB_TIPO|" não casa com WB_TIPOTIT)
    __cFields   := "|"
    aStructSWB  := LdSWBField()
    AEval(aStructSWB, {|field| __cFields += AllTrim(field[1]) + "|"})
    FwFreeArray(aStructSWB)

Return Nil

/*/{Protheus.doc} IsGrdField
Indica se o campo da SWB faz parte da grade (nome exato, sem casar por pedaço do nome).

@type       Static Function
@author     Joni
@since      04/11/2026
@param      cField, character, nome do campo
@return     logical, verdadeiro caso o campo esteja na lista
/*/
Static Function IsGrdField(cField As Character) As Logical
Return "|" + AllTrim(cField) + "|" $ __cFields

/*/{Protheus.doc} ModStruct
Efetua a definição da estrutura de dados usada no Modelo. 

@type       Static Function
@author     Rafael Riego
@since      08/07/2025
@return     object, estrutura de dados da tabela SWB (parcela de câmbio)
/*/
Static Function ModStruct() As Object

    Local oStructSWB    As Object

    IIf(__cFields == Nil, LoadFields(), Nil)
    oStructSWB  := FwFormStruct(1, "SWB", {|field| IsGrdField(field)})

    oStructSWB:SetProperty("*", MODEL_FIELD_WHEN,   {|| .F.})
    oStructSWB:SetProperty("*", MODEL_FIELD_VALID,  {|| .F.})

Return oStructSWB

/*/{Protheus.doc} ViewlDef
Definicação da View.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@return object, objeto view
/*/
Static Function ViewDef() As Object

    Local oModel        As Object
    Local oStructP05    As Object
    Local oStructSWB    As Object
    Local oView         As Object

    oView       := FwFormView():New()
    oStructP05  := FwFormStruct(2, "P05")

    oModel  := FwLoadModel("F0108301")
    oView:SetModel(oModel)
    //Observações por último: o Nr. ROF e o vencimento do ROF (chamado 000982) ficam junto dos demais dados do contrato
    If HasRof()
        oStructP05:SetProperty("P05_OBSERV", MVC_VIEW_ORDEM, "99")
    EndIf
    oView:AddField("VIEW_P05", oStructP05, "MASTER")

    If Inclui
        oView:CreateHorizontalBox("HEADER", 100)
    Else
        IIf(__cFields == Nil, LoadFields(), Nil)
        oStructSWB := FwFormStruct(2, "SWB", {|field| IsGrdField(field)},,, .T.)
        //Campos já estão no cabeçalho
        oStructSWB:RemoveField("WB_XFINIMP")
        oStructSWB:RemoveField("WB_MOEDA")
        //"Tipo" (D/F) é o PO/DI do câmbio: título próprio para não confundir com o Tipo Título (04/11/2026)
        oStructSWB:SetProperty("WB_PO_DI", MVC_VIEW_TITULO, "Tipo PO/DI")
        //Nr. ROF e vencimento do ROF logo depois do vencimento da parcela (chamado 000982)
        If HasRof()
            oStructSWB:SetProperty("WB_XROF", MVC_VIEW_ORDEM, "18")
            oStructSWB:SetProperty("WB_XVNCRO", MVC_VIEW_ORDEM, "19")
        EndIf
        oView:AddGrid("VIEW_SWB", oStructSWB, "DETAIL")
        oView:SetViewProperty("DETAIL", "ONLYVIEW")
        oView:CreateHorizontalBox("HEADER", 45)
        oView:CreateHorizontalBox("DETAIL", 55)
        oView:SetOwnerView("VIEW_SWB", "DETAIL")
        oView:SetAfterViewActivate({|| LoadValues()})
    EndIf

    oView:SetOwnerView("VIEW_P05", "HEADER")

Return oView

/*/{Protheus.doc} F0108303
Rotina de cadastro (incluir) do Contrato FINIMP.

@type       User Function
@author     Rafael Riego
@since      08/07/2025
/*/
User Function F0108303()

    FwExecView(FwX2Nome("P05"), "F0108301", MODEL_OPERATION_INSERT,, {||.T.})

Return Nil

/*/{Protheus.doc} LoadGrid
Realiza a carga das parcelas de câmbio vinculadas ao contrato.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  oGridModel, object, modelo MVC referente ao grid
@param  lCopy, logical, se é cópia ou não (a rotina não possui a opção cópia)
@return array, array no formato LoadByAlias
/*/
Static Function LoadGrid(oGridModel As Object, lCopy As Logical) As Array

    Local aLoad     As Array

    Local oTempSWB  As Object

    oTempSWB := IIf(oTempSWB == Nil, SetTmpTb(,,,,, .T.), oTempSWB)

    aLoad := FwLoadByAlias(oGridModel, oTempSWB:GetAlias(), oTempSWB:GetRealName())

    If oTempSWB != Nil
        oTempSWB:Delete()
        FreeObj(oTempSWB)
    EndIf

Return aLoad

/*/{Protheus.doc} PostValid
Realiza a pós validação do modelo (após o confirmar).

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  oModel, object, modelo MVC (geral)
@return logical, verdadeiro caso a validação tenha sido atendida
/*/
Static Function PostValid(oModel As Object) As Logical

    Local cCodFinImp    As Character

    Local lOk           As Logical

    Local oModMaster    As Object

    Default oModel := FwModelActive()

    lOk := .T.

    oModMaster := oModel:GetModel("MASTER")
    cCodFinImp := oModMaster:GetValue("P05_IDFINI")

    //Chamado 000982: Nr. ROF e vencimento do ROF andam juntos (informou um, exige o outro)
    If HasRof() .And. oModel:GetOperation() != MODEL_OPERATION_DELETE .And.;
        Empty(oModMaster:GetValue("P05_NRROF")) != Empty(oModMaster:GetValue("P05_VNCROF"))
        oModel:SetErrorMessage("MASTER", IIf(Empty(oModMaster:GetValue("P05_NRROF")), "P05_NRROF", "P05_VNCROF"), "MASTER",;
            IIf(Empty(oModMaster:GetValue("P05_NRROF")), "P05_NRROF", "P05_VNCROF"), "F0108301",;
            "Nr. ROF e Data de Vencimento do ROF devem ser informados juntos.",;
            "Informe os dois campos ou deixe os dois em branco (apagar o Nr. ROF apaga também o vencimento).")
        Return .F.
    EndIf

    If oModel:GetOperation() == MODEL_OPERATION_DELETE
        If SearchByCod(cCodFinImp)
            lOk := MsgYesNo("Existem parcelas de câmbio vinculadas ao contrato. Caso confirme a exclusão, o vínculo será desfeito." +;
                "Deseja seguir com a deleção do contrato?")
        EndIf
    ElseIf oModel:GetOperation() == MODEL_OPERATION_UPDATE
        //Se possui parcelas vinculadas e a moeda foi modificada
        If SearchByCod(cCodFinImp) .And. oModMaster:IsFieldUpdated("P05_MOEDA")
            If (lOk := MsgYesNo("A moeda do contrato foi modificada e existem parcelas de câmbio vinculadas ao contrato." +;
                " Caso prossiga, o vínculo será desfeito." + CRLF +;
                    "Deseja seguir com a alteração?"))
                __lModCurr := .T.
            Else
                Help(Nil, Nil, "Moeda do Contrato", Nil, "Não é possível prosseguir com a alteração.",;
                    1, 0, Nil, Nil, Nil, Nil, Nil, {"Mantenha a mesma moeda ou confirme a exclusão das parcelas vinculadas."})
            EndIf
        EndIf
    EndIf

Return lOk

/*/{Protheus.doc} CommitData
Realiza a persistência dos dados do modelo.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  oModel, object, modelo de dados (geral)
@return logical, verdadeiro caso o modelo tenha sido persistido
/*/
Static Function CommitData(oModel As Object) As Logical

    Local lCommit       As Logical

    Local nOperation    As Numeric

    nOperation := oModel:GetOperation()

    If nOperation == MODEL_OPERATION_INSERT
        lCommit := FwFormCommit(oModel)
    ElseIf nOperation == MODEL_OPERATION_DELETE
        lCommit := DelFinImp(oModel:GetValue("MASTER", "P05_IDFINI")) .And. FwFormCommit(oModel)
    ElseIf nOperation == MODEL_OPERATION_UPDATE
        lCommit := IIf(__lModCurr, DelFinImp(oModel:GetValue("MASTER", "P05_IDFINI")), .T.) .And. FwFormCommit(oModel)
        //Chamado 000982: ROF e vencimento alterados ou apagados chegam a todas as parcelas vinculadas, inclusive liquidadas e em lote FFC
        lCommit := lCommit .And. RofUpd(oModel:GetValue("MASTER", "P05_IDFINI"), oModel:GetValue("MASTER", "P05_NRROF"),;
            oModel:GetValue("MASTER", "P05_VNCROF"))
    EndIf

Return lCommit

/*/{Protheus.doc} HasRof
Indica se o dicionário já tem o Nr. ROF e o vencimento do ROF no contrato e na parcela (update do chamado 000982).

@type       Static Function
@author     Joni
@since      18/11/2026
@return     logical, verdadeiro caso os quatro campos existam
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

/*/{Protheus.doc} WhenOpen
Bloco WHEN de um campo do contrato: contrato baixado (sem saldo) não altera o campo; mantém o WHEN do dicionário.
Função própria para cada campo guardar o seu bloco original.

@type       Static Function
@author     Joni
@since      18/11/2026
@param      bWhen, block, WHEN original do campo (pode ser Nil)
@return     block, novo WHEN
/*/
Static Function WhenOpen(bWhen As Block) As Block
Return {|oModel, cField, xValue, xOld| IsOpen() .And. (ValType(bWhen) != "B" .Or. Eval(bWhen, oModel, cField, xValue, xOld))}

/*/{Protheus.doc} IsOpen
Indica se o contrato em edição não está baixado (P05_STATUS diferente de 2 no modelo ativo).

@type       Static Function
@author     Joni
@since      18/11/2026
@return     logical, verdadeiro caso o contrato aceite alterar todos os campos
/*/
Static Function IsOpen() As Logical

    Local oModel As Object

    oModel := FwModelActive()

Return ValType(oModel) != "O" .Or. oModel:GetId() != "M0108301" .Or. oModel:GetValue("MASTER", "P05_STATUS") != "2"

/*/{Protheus.doc} RofSet
Trecho SET do UPDATE da SWB com o Nr. ROF e o vencimento do ROF.

@type       Static Function
@author     Joni
@since      18/11/2026
@param      cRof, character, Nr. ROF (vazio = limpa)
@param      dVnc, date, vencimento do ROF (vazio = limpa)
@return     character, trecho SQL (WB_XROF = ..., WB_XVNCRO = ...)
/*/
Static Function RofSet(cRof As Character, dVnc As Date) As Character
Return " WB_XROF = " + RofVal(cRof) + ", WB_XVNCRO = " + RofVal(IIf(Empty(dVnc), "", DToS(dVnc)))

/*/{Protheus.doc} RofVal
Literal SQL de um texto: vazio vira ' ' (como o restante do fonte grava campo em branco).

@type       Static Function
@author     Joni
@since      18/11/2026
@param      cValue, character, texto
@return     character, literal entre aspas
/*/
Static Function RofVal(cValue As Character) As Character
Return "'" + IIf(Empty(cValue), " ", StrTran(RTrim(cValue), "'", "''")) + "'"

/*/{Protheus.doc} RofUpd
Grava o Nr. ROF e o vencimento do ROF em todas as parcelas vinculadas ao contrato (liquidadas e em lote FFC também),
só nas que estão diferentes. Não mexe no vencimento da parcela (WB_DT_VEN) nem no título.

@type       Static Function
@author     Joni
@since      18/11/2026
@param      cCodFinImp, character, código do contrato
@param      cRof, character, Nr. ROF (vazio = limpa)
@param      dVnc, date, vencimento do ROF (vazio = limpa)
@return     logical, verdadeiro caso a atualização tenha ocorrido sem erro
/*/
Static Function RofUpd(cCodFinImp As Character, cRof As Character, dVnc As Date) As Logical

    Local cUpdate   As Character
    Local lOk       As Logical

    lOk := .T.

    If HasRof() .And. !(Empty(cCodFinImp))
        cUpdate := " UPDATE " + RetSQLName("SWB")
        cUpdate += " SET " + RofSet(cRof, dVnc)
        cUpdate += " WHERE D_E_L_E_T_ = ' ' "
        cUpdate +=   " AND WB_XFINIMP = '" + cCodFinImp + "' "
        cUpdate +=   " AND (WB_XROF <> " + RofVal(cRof) + " OR WB_XVNCRO <> " + RofVal(IIf(Empty(dVnc), "", DToS(dVnc))) + ") "

        If TCSQLExec(cUpdate) < 0
            Help(Nil, Nil, "Parcela de Câmbio", Nil, "Erro ao gravar o Nr. ROF nas parcelas de câmbio do contrato.", 1, 0,;
                Nil, Nil, Nil, Nil, Nil, {"Execute a operação novamente."})
            lOk := .F.
        EndIf
    EndIf

Return lOk

/*/{Protheus.doc} F0108313
Grava nas parcelas vinculadas ao contrato o Nr. ROF e o vencimento do ROF que estão no contrato (P05).
Para uso nas telas de vínculo (F0108301 e F0108311).

@type       User Function
@author     Joni
@since      18/11/2026
@param      cCodFinImp, character, código do contrato
@return     logical, verdadeiro caso a atualização tenha ocorrido sem erro
/*/
User Function F0108313(cCodFinImp As Character) As Logical

    Local aArea As Array
    Local lOk   As Logical

    lOk := .T.

    If HasRof() .And. !(Empty(cCodFinImp))
        aArea := P05->(GetArea())
        P05->(DbSetOrder(1))
        If P05->(DbSeek(FwXFilial("P05") + cCodFinImp))
            lOk := RofUpd(P05->P05_IDFINI, P05->P05_NRROF, P05->P05_VNCROF)
        EndIf
        RestArea(aArea)
    EndIf

Return lOk

/*/{Protheus.doc} F0108314
Trecho SET do UPDATE da SWB que limpa o Nr. ROF e o vencimento do ROF, para quem desfaz o vínculo com o contrato.
Vazio se o dicionário ainda não tem os campos.

@type       User Function
@author     Joni
@since      18/11/2026
@return     character, trecho SQL iniciado por vírgula
/*/
User Function F0108314() As Character
Return IIf(HasRof(), ", " + RofSet("", CToD("")), "")

/*/{Protheus.doc} SrchByCurr
Busca parcelas de câmbio (invoices) referentes a moeda informada. 

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  cCurrency, characater, moeda
@return logical, verdadeiro caso existam parcelas de câmbio na moeda informada
/*/
Static Function SrchByCurr(cCurrency As Character) As Logical

    Local cQuery    As Character

    Local lExists   As Logical

    Default cCurrency := P05->P05_MOEDA

    cQuery := " SELECT COUNT(0) QTDREG "
    cQuery += " FROM " + RetSqlName("SWB") + " SWB "
    cQuery += " WHERE 1 = 1 "
    cQuery +=   " AND SWB.D_E_L_E_T_ = ? " //#1
    cQuery +=   " AND SWB.WB_MOEDA   = ? " //#2
    cQuery +=   " AND SWB.WB_EVENT   = ? " //#3 101 = Apenas invoice antecipada
    cQuery := ChangeQuery(cQuery)

    If !(lExists := MpSysExecScalar(cQuery, "QTDREG", {Space(1), cCurrency, "101"}) > 0)
        FwAlertWarning("Nenhuma parcela de câmbio encontrada para a moeda do contrato (" + AllTrim(cCurrency) + ")." + CRLF +;
            "Não será possível vincular parcelas no momento.", "Parcela de Câmbio")
    EndIf

Return lExists

/*/{Protheus.doc} SearchByCod
Busca parcelas de câmbio (invoices) referentes a moeda informada. 

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  cCodFinImp, characater, código do contrato FINIMP
@return logical, verdadeiro caso exista parcelas de câmbio vinculadas em contrato informado
/*/
Static Function SearchByCod(cCodFinImp As Character) As Logical

    Local cQueryDel As Character

    Local lFound    As Logical

    Default cCodFinImp := P05->P05_IDFINI

    cQueryDel := " SELECT COUNT(0) QTDREG "
    cQueryDel += " FROM " + RetSQLName("SWB") + " SWB "
    cQueryDel += " WHERE 1 = 1 "
    cQueryDel +=   " AND SWB.D_E_L_E_T_ = ? "
    cQueryDel +=   " AND SWB.WB_XFINIMP = ? "
    cQueryDel := ChangeQuery(cQueryDel)

    lFound := MpSysExecScalar(cQueryDel, "QTDREG", {Space(1), cCodFinImp}) > 0

Return lFound

/*/{Protheus.doc} DelFinImp
realiza a desvinculação do contrato finimp x parcelas de câmbio.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  cCodFinImp, characater, código do contrato FINIMP
@return logical, caso a desvinculação tenha sido fetuada com sucesso
/*/
Static Function DelFinImp(cCodFinImp As Character) As Logical

    Local cHelpMsg  As Character
    Local cHelpSol  As Character
    Local cUpdate   As Character

    Local lOk       As Logical

    Default cCodFinImp := P05->P05_IDFINI

    lOk     := .T.
    cUpdate := " UPDATE " + RetSQLName("SWB")
    //Desfaz o vínculo e limpa o Nr. ROF e o vencimento do ROF (chamado 000982)
    cUpdate += " SET WB_XFINIMP = ' ' " + U_F0108314()
    cUpdate += " WHERE 1 = 1 "
    cUpdate +=   " AND D_E_L_E_T_ = ' ' "
    cUpdate +=   " AND WB_XFINIMP = '" + cCodFinImp + "' "

    If TCSQLExec(cUpdate) < 0
        cHelpMsg := "Erro ao desvincular parcela de câmbio do contrato."
        cHelpSol := "Execute a operação novamente."
        Help(Nil, Nil, "Parcela de Câmbio", Nil, cHelpMsg, 1, 0, Nil, Nil, Nil, Nil, Nil, {cHelpSol})
        lOk := .F.
    EndIf

Return lOk

/*/{Protheus.doc} M0108301
Classe referente aos eventos extras que ocorrem no modelo de dados.

@type   Class
@author Rafael Riego
@since  08/07/2025
/*/
Class M0108301 From FwModelEvent

    Method New()
    Method VldActivate()
    Method AfterTTS()

End Class

/*/{Protheus.doc} New
Método instância da classe M0108301.

@type   Method
@author Rafael Riego
@since  08/07/2025
/*/
Method New() Class M0108301
Return Nil

/*/{Protheus.doc} VldActivate
Método de ativação do modelo de dados.

@type   Method
@author Rafael Riego
@since  08/07/2025
@param  oModel, object, modelo de dados (geral)
@param  lCopy, logical, verdadeiro caso seja uma cópia
@return logical, verdadeiro caso a ativação ocorra com sucesso
/*/
Method VldActivate(oModel, lCopy) Class M0108301

    Local lVldActivt As Logical

    lVldActivt := .T.

    If !(oModel:GetOperation() == MODEL_OPERATION_INSERT) .And. !(oModel:GetOperation() == MODEL_OPERATION_VIEW)
        //Chamado 000982: contrato baixado entra na alteração; sem saldo, só o Nr. ROF e o vencimento do ROF ficam editáveis
        If P05->P05_STATUS == "2" .And. oModel:GetOperation() == MODEL_OPERATION_UPDATE
            If !(U_F0108308()) .And. !(HasRof())
                lVldActivt := .F.
                Help(Nil, Nil, "Contrato FINIMP", Nil, "Status do Contrato FINIMP não permite alteração.",;
                    1, 0, Nil, Nil, Nil, Nil, Nil, {"Selecione um Contrato com status 1 - Aberto."})
            EndIf
        ElseIf P05->P05_STATUS == "2"
            lVldActivt := .F.
            Help(Nil, Nil, "Contrato FINIMP", Nil, "Status do Contrato FINIMP não permite exclusão.",;
                1, 0, Nil, Nil, Nil, Nil, Nil, {"Selecione um Contrato com status 1 - Aberto."})
        EndIf
    EndIf

Return lVldActivt

/*/{Protheus.doc} AfterTTS
Executado após a gravação da transação.

@type   Method
@author Rafael Riego
@since  08/07/2025
@param  oModel, object, modelo de dados (geral)
@param  cModelId, character, id do modelo de dados
/*/
Method AfterTTS(oModel, cModelId) Class M0108301
    
    Local aArea     As Array
    
    aArea := {P05->(GetArea()), SWB->(GetArea()), GetArea()}

    //restaura o valor após o commit
    __lModCurr := .F.

    //Caso não seja rótina automática e seja inclusão/alteração
    If !(IsBlind())
        //Contrato baixado sem saldo (alteração só do ROF, chamado 000982) não recebe parcela: não pergunta
        If (oModel:GetOperation() == MODEL_OPERATION_INSERT .Or. oModel:GetOperation() == MODEL_OPERATION_UPDATE) .And. P05->P05_STATUS != "2"
            If SrchByCurr(P05->P05_MOEDA) .And. MsgYesNo("Deseja vincular parcelas de câmbio ao Contrato FINMP?")
                U_F0108302(P05->P05_IDFINI, P05->P05_MOEDA)
            EndIf
        EndIf
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} F0108302
Tela de Markbrowse para vincular parcelas de câmbio ao contrato finimp posicionado.

@type   User Function
@author Rafael Riego
@since  08/07/2025
@param  cCodFinImp, object, código do contrato atual
@param  cCurrency, character, moeda atual
/*/
User Function F0108302(cCodFinImp As Character, cCurrency As Character, cStatus As Characater)

    Local aFieldsSWB    As Array
    Local aHeaderSWB    As Array
    Local aSize         As Array

    Local cAliasSWB     As Character

    Local oBtnOK        As Object  
    Local nColBtn       As Numeric
    Local oBtnSair      As Object
    Local oDialog       As Object
    Local oMarkBrw      As Object
    Local oPnlBrw       As Object
    Local oPnlTop       As Object
    Local oRmngTotal    As Object
    Local oSelcTotal    As Object
    Local oTmpTblSWB    As Object
    Local oTotal        As Object

    Private nTotal        := P05->P05_VALOR
    Private nTotSelect    := 0
    Private nRmngTotal    := 0

    Default cCodFinImp  := P05->P05_IDFINI
    Default cCurrency   := P05->P05_MOEDA
    Default cStatus     := P05->P05_STATUS

    //Apenas contratos abertos permitem vinculo de parcelas (baixado com saldo volta a ficar aberto)
    If cStatus == "1" .Or. U_F0108308()
        If SrchByCurr(cCurrency)
            aFieldsSWB  := LdSWBField()
            cAliasSWB   := GetNextAlias()
            oTmpTblSWB  := SetTmpTb(cAliasSWB, aFieldsSWB, cCodFinImp, cCurrency)
            aHeaderSWB  := SetHeader(aFieldsSWB)

            aSize   := FwGetDialogSize(oMainWnd)
            oDialog := MsDialog():New(  aSize[1],;
                                        aSize[2],;
                                        aSize[3],;
                                        aSize[4],,,,,;
                                        NOr(WS_VISIBLE, WS_POPUP),;
                                        CLR_BLACK,;
                                        CLR_WHITE,,,;
                                        .T.,,,,;
                                        .T.)

            //Totais e botões em faixa própria acima do browse: não encavalam em monitor menor
            nColBtn := Int((aSize[4] - aSize[2]) / 2) - 120
            oPnlTop := TPanel():New(0, 0, "", oDialog,,,,, CLR_WHITE, 0, 024)
            oPnlTop:Align := CONTROL_ALIGN_TOP
            oPnlBrw := TPanel():New(0, 0, "", oDialog,,,,, CLR_WHITE, 0, 0)
            oPnlBrw:Align := CONTROL_ALIGN_ALLCLIENT

            //Browse
            oMarkBrw := FwMarkBrowse():New()
            oMarkBrw:SetAlias(cAliasSWB)
            //Lote FFC gerado não liquida: a liquidação é o fechamento do lote, que grava WB_CA_DT
            oMarkBrw:AddLegend("STATUS == '1'", "BLUE",   "Vinculada")
            oMarkBrw:AddLegend("STATUS == '2'", "YELLOW", "Em lote FFC, aguardando liquidação")
            oMarkBrw:AddLegend("STATUS == '3'", "RED",    "Liquidada")
            oMarkBrw:AddLegend("STATUS == '4'", "GREEN",  "Disponível")
            oMarkBrw:SetFields(aHeaderSWB)
            oMarkBrw:SetTemporary(.T.)
            oMarkBrw:SetFieldMark("OK")
            oMarkBrw:SetDescription("Contrato FINIMP x Parcela de Câmbio")
            oMarkBrw:SetUseFilter(.T.)
            oMarkBrw:SetFixedBrowse(.T.)
            oMarkBrw:ForceQuitButton()
            oMarkBrw:SetIgnoreARotina(.T.)
            oMarkBrw:SetMenuDef("")
            oMarkBrw:DisableConfig()
            oMarkBrw:DisableDetails()
            oMarkBrw:DisableLocate()
            oMarkBrw:DisableReport()
            oMarkBrw:DisableSaveConfig()
            oMarkBrw:SetFilterDefault("")
            oMarkBrw:SetOwner(oPnlBrw)
            oMarkBrw:SetSeeAll(.T.)
            oMarkBrw:SetSeek(.T., SetSeek())
            oMarkBrw:SetMark(__cMkBrw, cAliasSWB, "OK")
            oMarkBrw:bMark := {|| UpdMark(oTmpTblSWB)}
            //oMarkBrw:SetAfterMark({|| UpdMark(oTmpTblSWB), oMarkBrw:Refresh(), oMarkBrw:oBrowse:Refresh(),;
            //                        oRmngTotal:Refresh(), oSelcTotal:Refresh()})
            oMarkBrw:SetAllMark({|| UpdMarkAll(oTmpTblSWB), oMarkBrw:Refresh(), oMarkBrw:oBrowse:Refresh(),;
                                    oRmngTotal:Refresh(), oSelcTotal:Refresh()})
            
            oMarkBrw:Activate()

            @ 005, nColBtn BUTTON oBtnOK    PROMPT "Confirmar"  SIZE 050, 013 OF oPnlTop ;
                ACTION {|| IIf(UpdateSWB(cCodFinImp, oTmpTblSWB:GetRealName()), oDialog:End(), Nil)} PIXEL
            
            @ 005, nColBtn + 056 BUTTON oBtnSair  PROMPT "Cancelar"   SIZE 050, 013 OF oPnlTop ;
                ACTION {|| oDialog:End()} PIXEL

            CalcTotals(cCodFinImp)

            //Total do Contrato
            @ 007, 006 SAY      "Total Contrato"            SIZE 040, 012 OF oPnlTop PIXEL
            @ 005, 048 MSGET    oTotal      Var nTotal      SIZE 060, 012 OF oPnlTop PIXEL WHEN .F. PICTURE "@E 999,999,999.99" HASBUTTON 

            //Total Selecionado
            @ 007, 116 SAY      "Total Selecionado"         SIZE 050, 012 OF oPnlTop PIXEL
            @ 005, 166 MSGET    oSelcTotal  Var nTotSelect  SIZE 060, 012 OF oPnlTop PIXEL WHEN .F. PICTURE "@E 999,999,999.99" HASBUTTON 

            //Total Selecionado
            @ 007, 234 SAY      "Total Restante"            SIZE 040, 012 OF oPnlTop PIXEL
            @ 005, 276 MSGET    oRmngTotal  Var nRmngTotal  SIZE 060, 012 OF oPnlTop PIXEL WHEN .F. PICTURE "@E 999,999,999.99" HASBUTTON 

            oDialog:Activate(,,, .T.)

            oMarkBrw:DeActivate()
            FwFreeArray(aFieldsSWB)
            FwFreeArray(aHeaderSWB)
            __cQryMark := Nil
            If oTmpTblSWB <> Nil
                oTmpTblSWB:Delete()
                FreeObj(oTmpTblSWB)
            EndIf
        EndIf
    Else
        Help(Nil, Nil, "Contrato FINIMP", Nil, "Status do Contrato FINIMP não permite alterações.",;
            1, 0, Nil, Nil, Nil, Nil, Nil, {"Selecione um Contrato com status 1 - Aberto."})
    EndIf

Return Nil

/*/{Protheus.doc} LdSWBField
Efetua a criação da estrutura de campos da tabela SWB que será usada por todas as rotinas.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@return array, array de estrutura da tabela SWB
/*/
Static Function LdSWBField() As Array

    Local aSWBFields    As Array
    Local aSWBFldStr    As Array
    Local nCampo        As Numeric

    aSWBFldStr  := {}
    aSWBFields  := {    "WB_FILIAL",;
                        "WB_EVENT",;
                        "WB_HAWB",;
                        "WA_DI_NUM",;
                        "WA_DTREG_D",;
                        "WB_INVOICE",;
                        "WB_NUMDUP",;
                        "WB_PARCELA",;
                        "WB_TIPOTIT",;
                        "WB_FORN",;
                        "WB_LOJA",;
                        "WB_PO_DI",;
                        "WB_MOEDA",;
                        "WB_FOBMOE",;
                        "WB_CA_TX",;
                        "WB_DT_VEN",;
                        "WB_CA_DT",;
                        "WB_XFINIMP",;
                        "WB_LINHA",;
                        "WB_LOTE";
                }

    //Nr. ROF e vencimento do ROF depois do contrato (chamado 000982)
    If HasRof()
        nCampo := AScan(aSWBFields, {|field| field == "WB_XFINIMP"})
        ASize(aSWBFields, Len(aSWBFields) + 2)
        AIns(aSWBFields, nCampo + 1)
        AIns(aSWBFields, nCampo + 1)
        aSWBFields[nCampo + 1] := "WB_XROF"
        aSWBFields[nCampo + 2] := "WB_XVNCRO"
    EndIf

    For nCampo := 1 To Len(aSWBFields)
        AAdd(aSWBFldStr, {  aSWBFields[nCampo]                              ,;
                            GetSX3Cache(aSWBFields[nCampo], "X3_TIPO")      ,;
                            GetSX3Cache(aSWBFields[nCampo], "X3_TAMANHO")   ,;
                            GetSX3Cache(aSWBFields[nCampo], "X3_DECIMAL")   ;
        })
    Next nCampo

Return aSWBFldStr

/*/{Protheus.doc} CalcTotals
Efetua o cálculo referente a soma das parcelas vinculadas e valor remanescente.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  cCodFinImp, character, código do contrato
/*/
Static Function CalcTotals(cCodFinImp As Character)

    nTotSelect  := SumTotal(cCodFinImp)
    nRmngTotal  := nTotal - nTotSelect

Return Nil

/*/{Protheus.doc} UpdMark
Realiza a marcação unitária.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  oTmpTblSWB, object, tabela temporária do mark browse.
/*/
Static Function UpdMark(oTmpTblSWB As Object)

    Local cAliasMark    As Character
    Local lUnmarked     As Logical

    cAliasMark  := oTmpTblSWB:GetAlias()
    lUnmarked   := .T.

    //Tentativa de desmarcação - devolve marca
    If Empty((cAliasMark)->OK) .And. !(Empty((cAliasMark)->WB_LOTE))
        FwAlertWarning("Não é possível desmarcar uma Parcela de Câmbio que já possua Lote FFC.", "Seleção de Parcela")
        RecLock(cAliasMark, .F.)
        (cAliasMark)->OK := __cMkBrw
        (cAliasMark)->(MsUnlock())
    Else
        If __cQryMark == Nil
            __cQryMark := " SELECT SUM(WB_FOBMOE) TOTAL"
            __cQryMark += " FROM " + oTmpTblSWB:GetRealName()
            __cQryMark += " WHERE OK = ? "
            __cQryMark := ChangeQuery(__cQryMark)
        EndIf
        nTotalMark := MpSysExecScalar(__cQryMark, "TOTAL", {__cMkBrw})

        //Se preenchido = tentou marcar
        If !(Empty((cAliasMark)->OK)) .And. nTotalMark > nTotal
            FwAlertWarning("Não foi possível selecionar Parcela de Câmbio, pois a soma das parcelas selecionadas" +;
                " ultrapassa o valor do Contrato.", "Seleção de Parcela")
            RecLock(cAliasMark, .F.)
            (cAliasMark)->OK := "  "
            (cAliasMark)->(MsUnlock())
            lUnmarked := .F.
        EndIf

        If !(Empty((cAliasMark)->OK))
            nTotSelect := nTotalMark
        ElseIf lUnmarked
            nTotSelect -= (cAliasMark)->WB_FOBMOE
        EndIf
        nRmngTotal := nTotal - nTotSelect
    EndIf

Return Nil

/*/{Protheus.doc} UpdMarkAll
Realiza a marcação dos dados ao clicar na coluna (Marcar Tudo).

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  oTmpTblSWB, object, tabela temporária do mark browse.
/*/
Static Function UpdMarkAll(oTmpTblSWB As Object)

    Local cAliasMark    As Character
    Local nTotalMark    As Numeric

    cAliasMark := oTmpTblSWB:GetAlias()

    //Verifica se tem algum registro marcado
    If __cQryMark == Nil
        __cQryMark := " SELECT SUM(WB_FOBMOE) TOTAL"
        __cQryMark += " FROM " + oTmpTblSWB:GetRealName()
        __cQryMark += " WHERE OK = ? "
        __cQryMark := ChangeQuery(__cQryMark)
    EndIf

    //Caso exista algum registro marcado, desmarca todos e zera os valores
    If (nTotalMark := MpSysExecScalar(__cQryMark, "TOTAL", {__cMkBrw})) > 0 
        TCSQLExec("UPDATE " + oTmpTblSWB:GetRealName() + " SET OK = ' ' WHERE WB_LOTE = ' ' ")
        nTotSelect := MpSysExecScalar(__cQryMark, "TOTAL", {__cMkBrw})
        nRmngTotal := nTotal - nTotSelect
    Else
        //Percorre a tabela inteira verificando quais parcelas cabem no valor do contrato
        //Caso ultrapasse o valor a parcela é ignorada e a próxima parcela será verificada
        (cAliasMark)->(DbGoTop())
        While (cAliasMark)->(!(EoF()))
            If !(Empty((cAliasMark)->WB_LOTE))
                (cAliasMark)->(DbSkip())
                Loop
            EndIf
            If nTotSelect + (cAliasMark)->WB_FOBMOE <= nTotal
                nTotSelect += (cAliasMark)->WB_FOBMOE
                RecLock(cAliasMark, .F.)
                (cAliasMark)->OK := __cMkBrw
                (cAliasMark)->(MsUnlock())
            EndIf
            (cAliasMark)->(DbSkip())
        End
        //Atualiza o valor remanescente
        nRmngTotal := nTotal - nTotSelect
    EndIf
    (cAliasMark)->(DbGoTop())   

Return Nil 

/*/{Protheus.doc} SetTmpTb
Realiza a montagem da tabela temporária usada no browse de marcação.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  cAliasTMP, character, alias da tabela temporária
@param  aSWBStruct, array, array de estrutura da tabela SWB
@param  cCodFinImp, character, código do contrato
@param  cCurrency, character, moeda atual
@param  oTempTable, object, tabela temporária
@param  lLoadGrid, logical, verdadeiro caso seja carga do grid
@return object, tabela temporária preparada para uso
/*/
Static Function SetTmpTb(cAliasTMP As Character, aSWBStruct As Array, cCodFinImp As Character, cCurrency As Character,;
oTempTable As Object, lLoadGrid As Logical) As Object

    Local aFields       As Array

    Default cAliasSWB   := GetNextAlias()
    Default aSWBStruct  := LdSWBField()
    Default cCodFinImp  := P05->P05_IDFINI
    Default cCurrency   := P05->P05_MOEDA
    Default oTempTable  := Nil
    Default lLoadGrid   := .F.

    If Select(cAliasSWB) > 0
        (cAliasSWB)->(DbCloseArea())
    EndIf

    If oTempTable <> Nil
        oTempTable:Delete()
    EndIf

    aFields := {}

    If !lLoadGrid
        AAdd(aFields, {"OK",    "C", 02, 0})
        AAdd(aFields, {"RECNO", "N", 20, 0})
        AAdd(aFields, {"STATUS", "C", 01, 0})
        AAdd(aFields, {"SITUACAO", "C", 15, 0})
    EndIf

    AEval(aSWBStruct, {|field| AAdd(aFields, {field[1], field[2], field[3], field[4]})})

    oTempTable := FwTemporaryTable():New(cAliasTMP)
    oTempTable:SetFields(aFields)

    If !lLoadGrid
        //A pesquisa por coluna da tela lista os campos do índice da chave escolhida, pelo nome do dicionário:
        //só campos que aparecem na tela, e com Nro.Titulo, Tipo Titulo e Fornecedor para pesquisar por eles
        //01 é a ordem da tela: situação numerada (as do contrato primeiro) e processo
        oTempTable:AddIndex("01", {"SITUACAO", "WB_HAWB", "WB_INVOICE", "WB_LINHA", "WB_NUMDUP", "WB_TIPOTIT", "WB_FORN"})
        oTempTable:AddIndex("02", {"WB_HAWB", "WB_INVOICE", "WB_LINHA", "WB_NUMDUP", "WB_TIPOTIT", "WB_FORN"})
        oTempTable:AddIndex("03", {"WB_XFINIMP", "WB_HAWB", "WB_INVOICE", "WB_LINHA", "WB_NUMDUP", "WB_TIPOTIT", "WB_FORN"})
        oTempTable:AddIndex("04", {"WA_DI_NUM", "WA_DTREG_D"})
        oTempTable:AddIndex("05", {"WA_DTREG_D", "WA_DI_NUM"})
    Else
        oTempTable:AddIndex("01", {"WB_FILIAL", "WB_HAWB", "WB_PO_DI", "WB_INVOICE", "WB_FORN", "WB_LOJA", "WB_LINHA"})
    EndIf

    oTempTable:Create()

    LoadTemp(aSWBStruct, oTempTable:GetRealName(), cCodFinImp, cCurrency, lLoadGrid)

Return oTempTable

/*/{Protheus.doc} SetHeader
Realiza a montagem da tabela temporária usada no browse de marcação.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  aFieldsSWB, array, campos que farão parte do cabeçalho do browse de marcação
@return array, header no formato para o browse de marcação
/*/
Static Function SetHeader(aFieldsSWB As Array) As Array

    Local aHeaderSWB    As Array
    Local nField        As Numeric

    aHeaderSWB := {{"Situação", "SITUACAO", "C", 15, 0, ""}}

    For nField := 1 To Len(aFieldsSWB)
        //"Tipo" (D/F) é o PO/DI do câmbio: título próprio para não confundir com o Tipo Título (04/11/2026)
        AAdd(aHeaderSWB, {;
            IIf(aFieldsSWB[nField][1] == "WB_PO_DI", "Tipo PO/DI", GetSX3Cache(aFieldsSWB[nField][1], "X3_TITULO")),;
            aFieldsSWB[nField][1]                               ,;
            aFieldsSWB[nField][2]                               ,;
            aFieldsSWB[nField][3]                               ,;
            aFieldsSWB[nField][4]                               ,;
            GetSX3Cache(aFieldsSWB[nField][1], "X3_PICTURE")    ;
            })
    Next nField

Return aHeaderSWB

/*/{Protheus.doc} SetSeek
Realiza a montagem da tabela temporária usada no browse de marcação.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  aFieldsSWB, array, campos que farão parte do cabeçalho do browse de marcação
@return array, header no formato para o browse de marcação
/*/
Static Function SetSeek(cAliasSWB As Character) As Array

    Local aSeek As Array

    aSeek := {}

    //A primeira chave define a ordem da tela: as do contrato primeiro (situação 1 a 3), depois pelo processo
    AAdd(aSeek, {"Situação + Processo", {{cAliasSWB, "C", 15, 0, "Situação", "@!"},;
                                       {cAliasSWB, "C", TamSX3("WB_HAWB")[1], 0, "Processo", "@!"}}, 1, .T.})
    AAdd(aSeek, {"Processo"        , {{cAliasSWB, "C", TamSX3("WB_HAWB")[1], 0, "Processo", "@!"}}, 2, .T.})
    AAdd(aSeek, {"DI"              , {{cAliasSWB, "C", TamSX3("WA_DI_NUM")[1], 0, "DI", "@!"}}, 4, .T.})
    AAdd(aSeek, {"Data Registro"   , {{cAliasSWB, "D", 8, 0, "Data Registro", ""}}, 5, .T.})
    AAdd(aSeek, {"Contrato FINIMP" , {{cAliasSWB, "C", TamSX3("WB_XFINIMP")[1], 0, "Contrato FINIMP", "@!"}}, 3, .T.})

Return aSeek

/*/{Protheus.doc} LoadTemp
Efetua a carga da tabela temporária através de insert + select.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  aFields, array, campos da tabela temporária
@param  cTableName, character, nome real da tabela temporária
@param  cCodFinImp, character, código do contrato
@param  cCurrency, character, moeda atual
@param  lLoadGrid, logical, verdadeiro caso seja carga do grid
/*/
Static Function LoadTemp(aFields As Array, cTableName As Character, cCodFinImp As Character, cCurrency As Character,;
 lLoadGrid As Logical)

    Local cFields   As Character
    Local cInsert   As Character
    Local nSQLError As Numeric

    Default lLoadGrid := .F.

    cFields := ""

    AEval(aFields, {|field| cFields += "," + field[1]})
    cFields := SubStr(cFields, 2)

    cInsert     := " INSERT INTO " + cTableName

    If !lLoadGrid
        cInsert     += " (OK, RECNO, STATUS, SITUACAO, " + cFields + ") "
    Else
        cInsert     += " (" + cFields + ") "
    EndIf

    cInsert     += QuerySWB(aFields, cCodFinImp, cCurrency, lLoadGrid)
    nSQLError   := TCSQLExec(cInsert)

Return Nil

/*/{Protheus.doc} QuerySWB
Efetua a montagem da query que será usada na carga da tabela temporária.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  aFields, array, campos da tabela temporária
@param  cCodFinImp, character, código do contrato
@param  cCurrency, character, moeda atual
@param  lLoadGrid, logical, verdadeiro caso seja carga do grid
@return character, select para uso em conjunto do insert
/*/
Static Function QuerySWB(aFields As Array, cCodFinImp As Character, cCurrency As Character, lLoadGrid As Logical) As Character

    Local cQuery    As Character
    Local cFields   As Character

    Default lLoadGrid := .F.

    cFields := ""

    AEval(aFields, {|field| cFields += "," + field[1]})

    cFields := SubStr(cFields, 2)
    cFields := StrTran(cFields, "WB_FOBMOE", __cVlrSWB)
    cFields := StrTran(cFields, "WA_DI_NUM", "COALESCE(SWA.WA_DI_NUM, ' ')")
    cFields := StrTran(cFields, "WA_DTREG_D", "COALESCE(SWA.WA_DTREG_D, ' ')")

    cQuery := " SELECT "
    If !lLoadGrid
        //Liquidada = data de liquidação (WB_CA_DT), gravada no fechamento do lote. Lote só gerado = Em lote.
        //O número do status ordena a tela: as do contrato (1 a 3) antes das disponíveis (4)
        cQuery += " CASE WHEN WB_XFINIMP = '" + cCodFinImp + "' THEN '" + __cMkBrw + "' ELSE ' ' END, "
        cQuery += " SWB.R_E_C_N_O_, "
        cQuery += " CASE WHEN WB_XFINIMP = '" + cCodFinImp + "' THEN "
        cQuery +=   " CASE WHEN WB_CA_DT <> ' ' THEN '3' WHEN WB_LOTE <> ' ' THEN '2' ELSE '1' END "
        cQuery += " ELSE '4' END, "
        cQuery += " CASE WHEN WB_XFINIMP = '" + cCodFinImp + "' THEN "
        cQuery +=   " CASE WHEN WB_CA_DT <> ' ' THEN '3 - Liquidada' WHEN WB_LOTE <> ' ' THEN '2 - Em lote' ELSE '1 - Vinculada' END "
        cQuery += " ELSE '4 - Disponivel' END, "
    EndIf
    cQuery += cFields
    cQuery += " FROM " + RetSqlName("SWB") + " SWB "
    cQuery += " LEFT JOIN " + RetSqlName("SWA") + " SWA ON SWA.WA_FILIAL = SWB.WB_FILIAL AND SWA.WA_HAWB = SWB.WB_HAWB "
    cQuery +=   " AND SWA.WA_PO_DI = SWB.WB_PO_DI AND SWA.D_E_L_E_T_ = ' ' "
    cQuery += " WHERE 1 = 1 "
    cQuery +=   " AND SWB.D_E_L_E_T_ = ' ' "
    If !lLoadGrid
        //igual ao código atual/vazio OU com lote FFC em branco (não atribuído a nenhum outro Contrato)
        cQuery +=   " AND ((SWB.WB_XFINIMP = ' ' AND SWB.WB_LOTE = ' ') OR (SWB.WB_XFINIMP = '" + cCodFinImp + "'))"
        //Câmbio já liquidado fora do contrato não pode ser financiado: não aparece para vincular (retorno de 06/11/2026)
        cQuery +=   " AND (SWB.WB_XFINIMP = '" + cCodFinImp + "' OR SWB.WB_CA_DT = ' ')"
        cQuery +=   " AND SWB.WB_MOEDA = '" + cCurrency + "' "
        cQuery +=   " AND SWB.WB_EVENT = '101' " //Apenas invoice antecipada
        cQuery +=   U_F0108306(cCodFinImp)
    Else
        //apenas igual ao Contrato atual
        cQuery +=   " AND SWB.WB_XFINIMP = '" + cCodFinImp + "' "
    EndIf

    cQuery := ChangeQuery(cQuery)

Return cQuery

/*/{Protheus.doc} UpdateSWB
Efetua a atualização dos registros marcados/desmarcados da tabela temporária.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  cCodFinImp, character, código do contrato
@param  cTableName, character, nome real da tabela temporária
@return logical, verdadeiro caso tenha ocorrido com sucesso
/*/
Static Function UpdateSWB(cCodFinImp As Character, cTableName As Character) As Logical

    Local cHelpMsg      As Character
    Local cHelpSol      As Character
    Local cUpdSWB1      As Character
    Local cUpdSWB2      As Character
    Local lOK           As Logical

    lOK := .T.
    cHelpMsg    := "Falha na atualização das parcelas de câmbio."
    cMsgOK      := "Vínculo entre Contrato FINIMP e Parcelas de Câmbio realizado com sucesso."
    cHelpSol    := "Tente novamente em alguns instantes."

    cTableSWB  := RetSQLName("SWB")

    //1. atualizar os que foram removidos no contrato (limpa também o Nr. ROF e o vencimento do ROF, chamado 000982)
    cUpdSWB1 := " UPDATE " + cTableSWB + " SET " + cTableSWB + ".WB_XFINIMP = ' ' " + U_F0108314()
    cUpdSWB1 += " WHERE 1 = 1 "
    cUpdSWB1 +=   " AND " + cTableSWB + ".D_E_L_E_T_ = ' ' "
    cUpdSWB1 +=   " AND EXISTS (SELECT 1 "
    cUpdSWB1 +=               " FROM " + cTableName + " TEMP "
    cUpdSWB1 +=               " WHERE TEMP.OK = ' ' "
    cUpdSWB1 +=                 " AND TEMP.WB_XFINIMP = '" + cCodFinImp + "' "
    cUpdSWB1 +=                 " AND TEMP.RECNO = " + cTableSWB + ".R_E_C_N_O_ )"
    cUpdSWB1 +=   " AND " + cTableSWB + ".WB_XFINIMP = '" + cCodFinImp + "'"

    //2. atualizar os que foram inseridos no contrato
    cUpdSWB2 := " UPDATE " + cTableSWB + " SET " + cTableSWB + ".WB_XFINIMP = '" + cCodFinImp + "' "
    cUpdSWB2 += " WHERE 1 = 1 "
    cUpdSWB2 +=   " AND " + cTableSWB + ".D_E_L_E_T_ = ' ' "
    cUpdSWB2 +=   " AND EXISTS (SELECT 1 "
    cUpdSWB2 +=               " FROM " + cTableName + " TEMP "
    cUpdSWB2 +=               " WHERE TEMP.OK = '" + __cMkBrw + "' "
    cUpdSWB2 +=                 " AND TEMP.WB_XFINIMP = ' ' "
    cUpdSWB2 +=                 " AND TEMP.RECNO = " + cTableSWB + ".R_E_C_N_O_ )"
    cUpdSWB2 +=   " AND " + cTableSWB + ".WB_XFINIMP = ' ' "

    //3. as vinculadas recebem o Nr. ROF e o vencimento do ROF do contrato (chamado 000982)
    If TCSQLExec(cUpdSWB1) < 0 .Or. TCSQLExec(cUpdSWB2) < 0
        Help(Nil, Nil, "Parcela de Câmbio", Nil, cHelpMsg, 1, 0, Nil, Nil, Nil, Nil, Nil, {cHelpSol})
        lOk := .F.
    ElseIf !(U_F0108313(cCodFinImp))
        lOk := .F.
    Else
        FwAlertSuccess(cMsgOK, "Parcela de Câmbio")
    EndIf

Return lOK

/*/{Protheus.doc} F0108304
Função SearchByCod encapsulada em user function para uso em outros fontes.

@type   User Function
@author Rafael Riego
@since  08/07/2025
@param  cCodFinImp, character, código do contrato
@return logical, verdadeiro caso tenha encontrado parcelas de câmbio vinculadas ao contrato informado
/*/
User Function F0108304(cCodFinimp As Character) As Logical
Return SearchByCod(cCodFinimp)

/*/{Protheus.doc} F0108306
Condição das parcelas que podem ser vinculadas a um Contrato FINIMP. As já vinculadas continuam na tela,
para seguirem na soma do contrato e poderem ser desvinculadas.

@type       User Function
@author     Joni
@since      30/10/2026
@param      cCodFinImp, character, código do contrato; vazio = vinculada a qualquer contrato
@return     character, trecho de SQL sobre o alias SWB
/*/
User Function F0108306(cCodFinImp As Character) As Character

    Local cLinked   As Character
    Local cQuery    As Character

    Default cCodFinImp := ""

    cLinked := IIf(Empty(cCodFinImp), "SWB.WB_XFINIMP <> ' '", "SWB.WB_XFINIMP = '" + cCodFinImp + "'")

    cQuery := " AND " + __cVlrSWB + " > 0 " //Apenas com valor maior que 0
    cQuery += " AND (" + cLinked + " OR SWB.WB_TIPOTIT = 'PR ' OR (SWB.WB_TIPOTIT = 'INV' AND SWB.WB_PGTANT = 0)) "
    cQuery += " AND EXISTS (SELECT SE2.R_E_C_N_O_ FROM " + RetSQLName("SE2") + " SE2 "
    cQuery += " WHERE SE2.E2_PREFIXO = SWB.WB_PREFIXO "
    cQuery +=   " AND SE2.E2_NUM = SWB.WB_NUMDUP "
    cQuery +=   " AND SE2.E2_PARCELA = SWB.WB_PARCELA "
    cQuery +=   " AND SE2.E2_TIPO = SWB.WB_TIPOTIT  "
    cQuery +=   " AND SE2.E2_FORNECE = SWB.WB_FORN "
    cQuery +=   " AND SE2.E2_LOJA = SWB.WB_LOJA "
    cQuery +=   " AND (" + cLinked + " OR (SE2.E2_XSTAPRO IN ('A', ' ') AND SE2.E2_XBLOCKP = ' ')) "
    cQuery +=   " AND SE2.D_E_L_E_T_ = ' ')"

Return cQuery

/*/{Protheus.doc} F0108307
Expressão SQL do valor da parcela de câmbio, para uso em outros fontes.

@type       User Function
@author     Joni
@since      30/10/2026
@return     character, expressão sobre o alias SWB
/*/
User Function F0108307() As Character
Return __cVlrSWB

/*/{Protheus.doc} F0108308
Contrato baixado que ainda tem saldo volta para 1 = Aberto. Contrato posicionado na P05.

@type       User Function
@author     Joni
@since      30/10/2026
@return     logical, verdadeiro caso o contrato esteja aberto
/*/
User Function F0108308() As Logical

    Local lOpen As Logical

    lOpen := P05->P05_STATUS != "2"

    If !lOpen .And. P05->P05_VALOR - SumTotal(P05->P05_IDFINI) > 0
        RecLock("P05", .F.)
        P05->P05_STATUS := "1"
        P05->P05_DATABX := CToD("//")
        P05->(MsUnlock())
        lOpen := .T.
    EndIf

Return lOpen

/*/{Protheus.doc} F0108310
Busca o Contrato FINIMP vinculado às parcelas de câmbio do processo.

@type       User Function
@author     Joni
@since      30/10/2026
@param      cHawb, character, processo
@param      cInvoice, character, invoice; vazio = todas do processo
@param      cForn, character, fornecedor da invoice
@param      cLoja, character, loja da invoice
@return     character, código do contrato; vazio se nenhuma parcela estiver vinculada
/*/
User Function F0108310(cHawb As Character, cInvoice As Character, cForn As Character, cLoja As Character) As Character

    Local aParam    As Array
    Local cQuery    As Character
    Local cReturn   As Character

    Default cInvoice := ""
    Default cForn    := ""
    Default cLoja    := ""

    aParam := {Space(1), FwXFilial("SWB"), cHawb, Space(1)}

    cQuery := " SELECT MIN(SWB.WB_XFINIMP) FINIMP "
    cQuery += " FROM " + RetSqlName("SWB") + " SWB "
    cQuery += " WHERE SWB.D_E_L_E_T_ = ? "
    cQuery +=   " AND SWB.WB_FILIAL = ? "
    cQuery +=   " AND SWB.WB_HAWB = ? "
    cQuery +=   " AND SWB.WB_XFINIMP <> ? "

    If !(Empty(cInvoice))
        cQuery += " AND SWB.WB_INVOICE = ? AND SWB.WB_FORN = ? AND SWB.WB_LOJA = ? "
        AAdd(aParam, cInvoice)
        AAdd(aParam, cForn)
        AAdd(aParam, cLoja)
    EndIf

    cReturn := MpSysExecScalar(ChangeQuery(cQuery), "FINIMP", aParam)
    FwFreeArray(aParam)

Return IIf(ValType(cReturn) == "C", AllTrim(cReturn), "")

/*/{Protheus.doc} F0108309
Validação de chave estrangeira na tabela SYE (usada diretamente no dicionário de dados).

@type   StatiUserc Function
@author Rafael Riego
@since  08/07/2025
@return logical, verdadeiro caso o código exista na tabela SYE
/*/
User Function F0108309() As Logical
Return ExistCpo("SYE",, 2)

/*/{Protheus.doc} F0108305
Somatória do contrato informado por parâmetro.

@type   User Function
@author Rafael Riego
@since  08/07/2025
@param  cCodFinImp, character, código do contrato
@return logical, somatória das parcelas de câmbio
/*/
User Function F0108305(cCodFinImp As Character) As Numeric

    Default cCodFinImp := P05->P05_IDFINI

Return SumTotal(cCodFinImp)

/*/{Protheus.doc} SumTotal
Realiza a somatória de todas as parcelas vinculadas o Contrato FINIMP.

@type   Static Function
@author Rafael Riego
@since  08/07/2025
@param  cCodFinImp, character, código do contrato
@return numeric, somatória das parcelas de câmbio
/*/
Static Function SumTotal(cCodFinImp As Character) As Numeric

    Local cQryTotal     As Character
    Local nSum          As Numeric

    Default cCodFinImp := P05->P05_IDFINI

    cQryTotal := " SELECT SUM(" + __cVlrSWB + ") TOTAL"
    cQryTotal += " FROM " + RetSqlName("SWB") + " SWB "
    cQryTotal += " WHERE 1 = 1 "
    cQryTotal +=   " AND SWB.D_E_L_E_T_ = ? "
    cQryTotal +=   " AND SWB.WB_XFINIMP = ? "
    cQryTotal := ChangeQuery(cQryTotal)
    nSum      := MpSysExecScalar(cQryTotal, "TOTAL", {Space(1), cCodFinImp})

//Contrato sem parcela: a soma vem nula
Return IIf(ValType(nSum) == "N", nSum, 0)

/*/{Protheus.doc} LoadValues
Atualiza os campos virtuais Valor Vinculado e Valor Restante.

@type   Static Function
@author Rafael Riego
@since  14/10/2025
@history 05/11/2026; Joni; não recalcula na exclusão (FWFormFieldsModel:LoadValue recusa a operação).
@return Nil
/*/
Static Function LoadValues()

    Local nLinkedTot    As Numeric
    Local oModel        As Object
    Local oModelP05     As Object
    Local oView         As Object

    oModel := FwModelActive()

    //Na exclusão o modelo não aceita LoadValue: a tela abre sem recalcular os totais (erro relatado em 05/11/2026)
    If oModel:GetOperation() != MODEL_OPERATION_INSERT .And. oModel:GetOperation() != MODEL_OPERATION_DELETE
        oView       := FwViewActive()
        oModelP05   := oModel:GetModel("MASTER")
        nLinkedTot  := SumTotal(oModelP05:GetValue("P05_IDFINI"))
        oModelP05:LoadValue("P05_VLRTOT", nLinkedTot)
        oModelP05:LoadValue("P05_VLREST", oModelP05:GetValue("P05_VALOR") - nLinkedTot)
        oView:Refresh()
    EndIf

Return Nil
