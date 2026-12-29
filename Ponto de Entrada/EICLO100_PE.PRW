#Include "TOTVS.ch"

//Operação financeira do FINIMP é feita no Gesplan: a baixa é por dação, sem movimento bancário
#Define MOT_FINIMP  "DAC"

//Data final de vencimento usada internamente no filtro por contrato
#Define DT_FINIMP   "01/01/1900"

//Baixa de parcela FINIMP não confirmada no Financeiro: as demais parcelas do lote não são gravadas
Static __lFalhaBx   := .F.
//Data final de vencimento e DI informados pelo usuário no filtro, antes da pesquisa por contrato
Static __dVencUsr   := Nil
Static __cDIUsr     := Nil
//Motivo da baixa informado na liquidação do FFC (retorno de 09/11/2026)
Static __cMotBx     := ""

/*/{Protheus.doc} EICLO100
Ponto de entrada na rotina EICLO100 (Lote FFC).

@type       User Function
@author     Rafael Riego
@since      08/07/2025
@project    CAOA
@history    09/11/2026, Joni, Retorno CAOA: sai o aviso "Lote FFC"; a liquidação do lote pede o motivo da baixa (AskMotBx)
/*/
User Function EICLO100() As Logical

    Local cMsgHelp  As Character
    Local cParam    As Character
    Local cSolHelp  As Character
    Local lReturn   As Logical
    Local nColSay   As Numeric
    Local nLinGet   As Numeric
    Local nLinSay   As Numeric

    cParam  := paramIXB
    lReturn := .T. 

    If cParam == "ANTES_VALID"
        //Adiciona Sim e Não para não perder nenhum item devido a divergênci de PO/DI
        If !(Empty(__TFinImp))
            //Guarda o que o usuário informou: volta para a tela de filtro depois da pesquisa (DIALOGET)
            If DtFinVenc != CToD(DT_FINIMP)
                __dVencUsr := DtFinVenc
                __cDIUsr   := IIf(Type("TemDI") == "C", TemDI, Nil)
            EndIf
            DtFinVenc := CToD(DT_FINIMP)
        EndIf
        //Se Lote vazio + Contrato Informado + Status igual a 2
        If cFlag == "Import" .And. Empty(TLote) .And. !(Empty(__TFinImp)) .And. P05->(DbSeek(FwXFilial("P05") + __TFinImp)) .And. P05->P05_STATUS == "2"
            cMsgHelp := "Contrato FINIMP se encontra com status baixado."
            cSolHelp := "Informe um Contrato FINIMP que não tenha sido baixado."
            Help(Nil, Nil, "Parcela de Câmbio", Nil, cMsgHelp, 1, 0, Nil, Nil, Nil, Nil, Nil, {cSolHelp})
            lExit       := .T.
            lReturn    := .F.
        EndIf
        //Retorno de 09/11/2026: sai o aviso "Lote FFC" de parcelas em lote aguardando liquidação.
        //A regra continua: parcela que já está em lote não entra em lote novo (o padrão não a lista).
    ElseIf cParam == "DIALOSAY"
        //Valor fixo devido ao fato das variáveis nLin e nColS2 chegarem nulas
        //If l1Vez 
        If nOpca == 0 //execução na tela de filtro
            nLinSay := 099
            nColSay := 148
            @ nLinSay, nColSay SAY "Contr. FINIMP" OF oPanel Pixel
        ElseIf nOpca == 1 .And. !(Empty(__TFinImp))//execução no markbrowse
            nLinSay := 006
            nColSay := 315
            @ nLinSay, nColSay SAY "Contr. FINIMP" OF oPanel1 Pixel
        EndIf
        //EndIf
    ElseIf cParam == "DIALOGET"
        //Limpa as variáveis públicas
        If nOpca == 0
            FreeObj(__oFinImp)
            __TFinImp   := Space(TamSX3("WB_XFINIMP")[1])
            __TFinDesc  := Space(TamSX3("P05_DESCRI")[1])
            //A data interna do contrato e o DI de cada parcela não ficam na tela de filtro (retorno de 04/11/2026)
            If Type("DtFinVenc") == "D" .And. DtFinVenc == CToD(DT_FINIMP)
                DtFinVenc := IIf(ValType(__dVencUsr) == "D", __dVencUsr, CToD(""))
                If ValType(__cDIUsr) == "C" .And. Type("TemDI") == "C"
                    TemDI := __cDIUsr
                EndIf
            EndIf
            __dVencUsr := Nil
            __cDIUsr   := Nil
        EndIf
        //Valor fixo devido ao fato das variáveis nLin e nColS2 chegarem nulas
        //If l1Vez
        If !(Empty(TLote))
            If !(Empty(__TFinImp := CodByLote(TLote)))
                P05->(DbSetOrder(1))
                If P05->(DbSeek(FwXFilial("P05") + __TFinImp))
                    __TFinDesc := P05->P05_DESCRI
                EndIf
            EndIf
        EndIf
        If nOpca == 0 //execução na tela de filtro
            nLinGet := 099
            @ nLinGet, 192 MSGET __oFinImp VAR __TFinImp F3 "P05" PICTURE "@!" WHEN .T.;
                        VALID ValidFill() SIZE 045, 8 OF oPanel PIXEL
            @ nLinGet, 238 MSGET __TFinDesc PICTURE "@!" WHEN .F.;
                        VALID .T. SIZE 080, 8 OF oPanel PIXEL
        ElseIf nOpca == 1 //execução no markbrowse
            //Apenas Exibir na parte superior quando o mesmo tiver sido informado
            If !(Empty(__TFinImp))
                nLinGet := 006
                @ nLinGet, 355 MSGET __oFinImp VAR __TFinImp F3 "P05" PICTURE "@!" WHEN .F.;
                        VALID .T. SIZE 045, 8 OF oPanel1 PIXEL
                @ nLinGet, 403 MSGET __TFinDesc PICTURE "@!" WHEN .F.;
                        VALID .T. SIZE 120, 8 OF oPanel1 PIXEL
            EndIf
        EndIf
        //EndIf
    ElseIf cParam == "DIALOG01"
        //criação da variável pública na primeira execução do ponto de entrada para uso no TGET 
        Public __oFinImp    := Nil
        Public __TFinImp    := Space(TamSX3("WB_XFINIMP")[1])
        Public __TFinDesc   := Space(TamSX3("P05_DESCRI")[1])
    ElseIf cParam == "VALIDAVENC" // sem validação customizada
        //por padrão sem o PE ele retorna verdadeiro
        //Ajuste adiciondo para que quando o contrato FINIMP for informado, o mesmo não retirar os itens com DI
        If !(Empty(__TFinImp)) .And. SWB->WB_PO_DI == "D"
            TemDI   := IIf(Empty(SW6->W6_DI_NUM), "Não", "Sim")
            lReturn := .F.
        EndIf
    ElseIf cParam == "LOVAL_FORN" // sem validação customizada
    ElseIf cParam == "LOVAL_MOEDA" // sem validação customizada
    ElseIf cParam == "MODALID" // Validação para trazer apenas itens referentes ao contrato FINIMP escolhido
        //1. Se lote preenchido traz todos sempre
        //2. Se contrato preenchido traz apenas os que forem do mesmo
        //3. Se contrato vazio traz apenas registros em branco
        lReturn := !(Empty(TLote)) .Or. (IIf(!(Empty(__TFinImp)), SWB->WB_XFINIMP == __TFinImp, Empty(SWB->WB_XFINIMP)))
    ElseIf cParam == "VALFECHA_EST"
        //Antes da tela de liquidação (nOpca 3); o estorno (nOpca 4) não passa aqui
        If nOpca == 3
            __cMotBx := ""
            lSair := !ValidTitle()
            //Retorno de 09/11/2026: motivo da baixa informado na liquidação do FFC
            If !lSair
                lSair := !AskMotBx()
            EndIf
        EndIf
    ElseIf cParam == "ANTES_FECHAMTO" .Or. cParam == "ANTES_ESTORNO"
        __lFalhaBx := .F.
    ElseIf cParam == "ANTES_GRAVA_FECHAMENTO"
        //WB_MOTBX tem prioridade sobre o motivo do F12 (EICTMB), que é por usuário
        If !(Empty(__cMotBx)) .Or. IsFinImp()
            RecLock("SWB", .F.)
            SWB->WB_MOTBX := IIf(!(Empty(__cMotBx)), __cMotBx, MOT_FINIMP)
            SWB->(MsUnlock())
        EndIf
    ElseIf cParam == "BAIXA_LOTE"
        //Depois do DisarmTransaction o padrão continua o laço e grava as parcelas seguintes fora da transação
        If __lFalhaBx
            bBlock := {|| .F.}
        EndIf
    ElseIf cParam == "FECHAMENTO"
        //FA080TIT recusa sem acusar erro na rotina automática: o padrão não desfaz a parcela sozinho
        If !__lFalhaBx .And. IsFinImp() .And. !TitleDown()
            __lFalhaBx := .T.
            DisarmTransaction()
            Help(Nil, Nil, "Liquidação FFC", Nil, "Baixa não confirmada no Financeiro para o título " + AllTrim(SWB->WB_PREFIXO) + " " + AllTrim(SWB->WB_NUMDUP) + "/" + AllTrim(SWB->WB_PARCELA) + ".", 1, 0, Nil, Nil, Nil, Nil, Nil, {"Liquidação não realizada, nenhuma parcela foi liquidada. Confira a aprovação e o bloqueio do título no Contas a Pagar."})
        EndIf
    ElseIf cParam == "FIM_GRAVA_FECHAMENTO"
        If !__lFalhaBx .And. !(Empty(__TFinImp := CodByLote(TLote))) .And. ClosedCont(__TFinImp) //só atualiza se não tiver mais nenhuma FFC pendente
            UpdContrac(__TFinImp, "2")
            __TFinImp := ""
        EndIf
    ElseIf cParam == "FIM_GRAVA_ESTORNO"
        If !(Empty(__TFinImp := CodByLote(TLote))) .And. !ClosedCont(__TFinImp)
            UpdContrac(__TFinImp, "1") //Qualquer estorno atualiza o contrato
            __TFinImp := ""
        EndIf
    EndIf

Return lReturn

/*/{Protheus.doc} AskMotBx
Pede o motivo da baixa antes da tela de liquidação do lote FFC (retorno de 09/11/2026). Lote de Contrato FINIMP:
vem com DAC (dação) e é obrigatório. Outros lotes: vazio mantém o motivo do F12 (EICTMB), como antes.
O motivo vai para WB_MOTBX no ANTES_GRAVA_FECHAMENTO, e a baixa automática do padrão usa o WB_MOTBX.

@type       Static Function
@author     Joni
@since      09/11/2026
@return     logical, falso se o usuário cancelou ou não informou o motivo obrigatório
/*/
Static Function AskMotBx() As Logical

    Local aPergs    As Array
    Local aRet      As Array
    Local lFinImp   As Logical
    Local cIni      As Character

    aPergs  := {}
    aRet    := {}
    lFinImp := Type("TLote") == "C" .And. !(Empty(TLote)) .And. !(Empty(CodByLote(TLote)))
    cIni    := PadR(IIf(lFinImp, MOT_FINIMP, ""), TamSX3("WB_MOTBX")[1])

    aAdd(aPergs, {1, IIf(lFinImp, "Motivo da baixa", "Motivo da baixa (vazio usa o F12)"), cIni, "@!", ".T.", "MOT", ".T.", 30, lFinImp})
    If !ParamBox(aPergs, "Liquidação do lote FFC", @aRet, Nil, Nil, .T., Nil, Nil, Nil, Nil, .F., .F.)
        Return .F.
    EndIf
    __cMotBx := Upper(AllTrim(cValToChar(aRet[1])))
    If lFinImp .And. Empty(__cMotBx)
        Help(Nil, Nil, "Liquidação FFC", Nil, "Informe o motivo da baixa.", 1, 0)
        Return .F.
    EndIf

Return .T.

/*/{Protheus.doc} IsFinImp
Verifica se a parcela posicionada na SWB é de um Contrato FINIMP e baixa título existente (invoice).

@type       Static Function
@author     Joni
@since      01/11/2026
@return     logical, verdadeiro caso a liquidação dependa da baixa do título
/*/
Static Function IsFinImp() As Logical
Return !(Empty(SWB->WB_XFINIMP)) .And. SWB->WB_PO_DI == "D"

/*/{Protheus.doc} TitleKey
Chave do título da parcela posicionada na SWB, igual à usada pela baixa automática do padrão (índice 1 da SE2).

@type       Static Function
@author     Joni
@since      01/11/2026
@return     character, chave de busca na SE2
/*/
Static Function TitleKey() As Character
Return xFilial("SE2") + SWB->(WB_PREFIXO + WB_NUMDUP + WB_PARCELA + WB_TIPOTIT + WB_FORN + WB_LOJA)

/*/{Protheus.doc} ValidTitle
Confere se os títulos das parcelas FINIMP do lote existem na filial do Financeiro. Sem isso a baixa automática
falha com "Pesquisa nao encontrada" depois de o usuário preencher a liquidação.

@type       Static Function
@author     Joni
@since      01/11/2026
@return     logical, verdadeiro caso todos os títulos sejam encontrados
/*/
Static Function ValidTitle() As Logical

    Local aAreaSE2  As Array
    Local aAreaSWB  As Array
    Local cMsgHelp  As Character
    Local cSolHelp  As Character
    Local cTitles   As Character
    Local nRecWork  As Numeric

    aAreaSE2    := SE2->(GetArea())
    aAreaSWB    := SWB->(GetArea())
    cTitles     := ""
    nRecWork    := Work1->(Recno())

    SE2->(DbSetOrder(1))
    Work1->(DbGoTop())
    While Work1->(!EoF())
        If !(Empty(Work1->WKFLAG)) .And. !Empty(Work1->WKREC_SWB)
            SWB->(DbGoTo(Work1->WKREC_SWB))
            If SWB->WB_LOTE == TLote .And. IsFinImp() .And. !SE2->(DbSeek(TitleKey()))
                cTitles += CRLF + AllTrim(SWB->WB_PREFIXO) + " " + AllTrim(SWB->WB_NUMDUP) + "/" + AllTrim(SWB->WB_PARCELA)
            EndIf
        EndIf
        Work1->(DbSkip())
    EndDo
    Work1->(DbGoTo(nRecWork))

    RestArea(aAreaSE2)
    RestArea(aAreaSWB)

    If !(Empty(cTitles))
        cMsgHelp := "Título não encontrado na filial " + AllTrim(xFilial("SE2")) + " do Financeiro:" + cTitles
        cSolHelp := "Liquidação não realizada, nenhuma parcela foi liquidada. Confira a filial do título no Contas a Pagar."
        Help(Nil, Nil, "Liquidação FFC", Nil, cMsgHelp, 1, 0, Nil, Nil, Nil, Nil, Nil, {cSolHelp})
    EndIf

Return Empty(cTitles)

/*/{Protheus.doc} TitleDown
Confere se o título da parcela posicionada na SWB foi baixado no Financeiro.

@type       Static Function
@author     Joni
@since      01/11/2026
@return     logical, verdadeiro caso o título tenha baixa
/*/
Static Function TitleDown() As Logical

    Local aAreaSE2  As Array
    Local lDown     As Logical

    aAreaSE2 := SE2->(GetArea())
    SE2->(DbSetOrder(1))
    lDown := SE2->(DbSeek(TitleKey())) .And. !(Empty(SE2->E2_BAIXA))
    RestArea(aAreaSE2)

Return lDown

/*/{Protheus.doc} ValidFill
Valida o Contrato FINIMP informado.

@type       Static Function
@author     Rafael Riego
@since      08/07/2025
@return     logical, verdadeiro caso o contrato seja válido
/*/
Static Function ValidFill() As Logical

    Local lSuccess  As Logical
    Local cMsgHelp  As Character
    Local cSolHelp  As Character

    lSuccess := .T.

    //diferente de vazio = foi manualmente preenchido 
    If !(Empty(__TFinImp))
        P05->(dbSetOrder(1))
        If !(lSuccess := P05->(DbSeek(FwXFilial("P05") + __TFinImp)))
            cMsgHelp := "Contrato FINIMP informado não encontrado."
            cSolHelp := "Informe um Contrato FINIMP válido ou utilize a opção de busca."
        ElseIf !(lSuccess := P05->P05_STATUS == "1")
            cMsgHelp := "Contrato FINIMP se encontra baixado."
            cSolHelp := "Informe um Contrato FINIMP que esteja com o Status 'Em Aberto'."
        ElseIf !(lSuccess:= U_F0108304(__TFinImp))
            cMsgHelp := "Contrato FINIMP não possui parcelas vinculadas."
            cSolHelp := "Informe um Contrato FINIMP que possua uma ou mais parcelas vinculadas a ele."
        Else
             __TFinDesc := P05->P05_DESCRI
            __oFinImp:Refresh()           
        EndIf

        If !lSuccess
            Help(Nil, Nil, "Contrato FINIMP", Nil, cMsgHelp, 1, 0, Nil, Nil, Nil, Nil, Nil, {cSolHelp})
        EndIf
    EndIf

Return lSuccess

/*/{Protheus.doc} CodByLote
Resgata o código do contrato FINIMP referente ao Lote FFC informado.

@type       Static Function
@author     Rafael Riego
@since      08/07/2025
@param      cLoteFFC, character, Lote FFC atual
@return     character, código do contrato caso encontrado
/*/
Static Function CodByLote(cLoteFFC As Character) As Character

    Local cQuery    As Character

    cQuery := " SELECT SWB.WB_XFINIMP FINIMP "
    cQuery += " FROM " + RetSQLName("SWB") + " SWB "
    cQuery += IIf(InTransact(), " (NOLOCK)", " ")
    cQuery += " WHERE 1 = 1 
    cQuery +=   " AND SWB.WB_LOTE = ? "     //#1
    cQuery +=   " AND SWB.D_E_L_E_T_ = ? "  //#2
    cQuery +=   " AND ROWNUM <= 1 "
    cQuery := ChangeQuery(cQuery)

Return MpSysExecScalar(cQuery, "FINIMP", {cLoteFFC, " "})

/*/{Protheus.doc} ClosedCont
Verifica se o Contrato FINIMP possui alguma parcela aberta (sem liquidação/baixa via Lote FFC).

@type       Static Function
@author     Rafael Riego
@since      08/07/2025
@param      cCodFinImp, character, código do contrato
@return     logical, verdadeiro caso o contrato infromado esteja baixado
/*/
Static Function ClosedCont(cCodFinImp As Character) As Logical

    Local cQuery    As Character
    Local lClosed   As Logical

    cQuery := " SELECT COUNT(0) ABERTOS "
    cQuery += " FROM " + RetSQLName("SWB") + " SWB "
    cQuery += " WHERE 1 = 1 "
    cQuery +=   " AND SWB.D_E_L_E_T_ = ? "
    cQuery +=   " AND SWB.WB_XFINIMP = ? "
    cQuery +=   " AND SWB.WB_CA_DT   = ? "
    cQuery := ChangeQuery(cQuery)

    lClosed := MpSysExecScalar(cQuery, "ABERTOS", {" ", cCodFinImp, " "}) == 0

    //Contrato com saldo continua aberto para receber novas parcelas
    If lClosed
        P05->(DbSetOrder(1))
        lClosed := P05->(DbSeek(FwXFilial("P05") + cCodFinImp)) .And. P05->P05_VALOR - U_F0108305(cCodFinImp) <= 0
    EndIf

Return lClosed

/*/{Protheus.doc} UpdContrac
Atualiza Contrato FINIMP com o status informado.

@type       Static Function
@author     Rafael Riego
@since      08/07/2025
@param      cCodFinImp, character, código do contrato
@param      cStatus, character, status a ser gravado no contrato
/*/
Static Function UpdContrac(cCodFinImp As Character, cStatus As Character)

    P05->(DbSetOrder(1))
    If P05->(DbSeek(FwXFilial("P05") + cCodFinImp))
        RecLock("P05", .F.)
        P05->P05_DATABX := IIf(cStatus == "1", CToD("//"), dDataBase) //limpa o campo caso o status seja retornado para 1=Aberto
        P05->P05_STATUS := cStatus
        P05->(MsUnlock())
    EndIf

Return Nil
