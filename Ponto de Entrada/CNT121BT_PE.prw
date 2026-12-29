#Include 'Protheus.ch'
#INCLUDE "TOPCONN.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} CNT121BT
Ponto de entrada localizado no menudef para adicionar novas opções no menu da rotina CNTA121

@author     Rafael Riego
@since      22/06/2026
/*/
User Function CNT121BT()

    AAdd(aRotina, {"Gera Pedido de Compra", "U_F0120903()", 0, 4, 4, Nil})

Return Nil

/*/{Protheus.doc} CNTA121
Ponto de entrada MVC da rotina Nova Medição (CNTA121)

@author     Rodrigo Lima
@version    P12.1.23
@since      07/01/25
@obs        Medição de Contrato
@project    CAOA - BACKOFFICE
@history    17/11/2026, TOTVS, Chamado 000978 (MIT031 ID244) - FORMLINEPOS da CNEDETAIL usa a grade recebida no PE em vez de FwModelActive() (error.log "invalid class FWMODELACTIVE" ao marcar a planilha) e não valida a Ordem Interna na carga dos itens (CN121Item)
@history    23/11/2026, TOTVS, Chamado 000987 - Desfazer Revisão do contrato: a medição que está na revisão anterior não é estornada (o pedido de compra e a medição ficam como estão); só com MV_CNREVMD = .F.
/*/
User Function CNTA121()

    Local aParam        As Array
    Local oModel        As Object
    Local xRet          := .T.
    Local cIdPonto      := ""
    Local cIdModel      := ""
    Local cContra       := ""
    Local cRevisa       := ""
    Local cPlani        := ""
    Local cTpContr      := ""
    Local cProduto      := ""
    Local cClassif      := ""
    Local cCampo        := ""
    Local cAcao         := ""
    Local nOpc          := 0
    Local nVlUnit       := 0
    Local oModelCNE
    Local oModelCXN
    Local oGridCNE      := Nil
    Local cFilVld       := xFilial("CNA")

    If (aParam := paramIXB) <> NIL

        oModel  := aParam[1]
        cIdPonto:= aParam[2]
        cIdModel:= aParam[3]
        If Len(aParam) >= 6
            cAcao   := aParam[5]
            cCampo  := aParam[6]
        EndIf
        If cIdPonto == "MODELVLDACTIVE"
            //Chamado 000987 - Desfazer Revisão (CN300DesRv > CNA300RvMd > EstMedRev > CN121Estorn): com MV_CNREVMD = .F.
            //a medição não é copiada para a revisão nova e continua na revisão anterior; o padrão a trata como
            //medição a desfazer, estorna (exclui o pedido) e apaga. O Desfazer deve só desfazer a revisão vigente:
            //recusar a ativação do estorno aqui faz o padrão manter a medição e o pedido como estão.
            If FwIsInCallStack("ESTMEDREV") .And. FwIsInCallStack("CN300DESRV") .And. !SuperGetMV("MV_CNREVMD", .F., .T.)
                xRet := .F.
            Else
                //GAP 131 - Numeração da medição unificada
                xRet := U_F0113101("CNTA121", oModel)
            EndIf
            // Ponto de entrada BUTTONBAR para adicionar botões na barra de ferramentas
        ElseIf cIdPonto == "MODELCANCEL"
            //GAP 131 - Numeração do contrato unificada - Libera semaforo
            U_F0113103("CNTA121")
        ElseIf cIdPonto == "BUTTONBAR"
            xRet := { {'Pesquisa Avancada', 'BUDGET', { |x| u_pesqavd(x) }, 'Pesquisa Avancada' } }
        ElseIf cIdPonto == "FORMPRE"
            If oModel:GetId() == "CNEDETAIL" .And. cCampo == "CNE_QUANT" .And.;
                cAcao == "SETVALUE" .And. FwIsInCallStack("CN121Item")
                //Id 226 - Origem/ICMS-ST
                U_F0122607(oModel)
            EndIf
        ElseIf cIdPonto == "MODELCOMMITTTS"
            //Id 682 - Encerramento de medição
            If FwIsInCallStack("CN121MedEnc") .And. FindFunction("U_F0168204")
                U_F0168204(oModel)
            EndIf
        ElseIf cIdPonto == "MODELCOMMITNTTS"

            nOpc      := oModel:GetOperation()

            // Implementacao do Gap 000261
            // Significa que gerou o PC atraves da opcao Encerramento da Medicao
            If !((PedidoCNT(CND->CND_CONTRA, CND->CND_REVISA, CND->CND_NUMMED)))
                If nOpc == MODEL_OPERATION_INSERT .Or. nOpc == MODEL_OPERATION_UPDATE
                    U_F0226902(CND->CND_CONTRA,CND->CND_NUMMED) //269
                EndIf
            EndIf

            U_F0113103("CNTA121")
             
        ElseIf cIdPonto == "MODELPOS"

            xRet := .T.

            If oModel:GetOperation() == MODEL_OPERATION_INSERT .Or. oModel:GetOperation() == MODEL_OPERATION_UPDATE

                oModel 		:= aParam[1] //instância de MPFormModel
				oModelCNE	:= oModel:GetModel("CNEDETAIL") // Pega o modelo dos Itens
                cContrato 	:= oModel:GetValue("CNDMASTER", "CND_CONTRA")

                //Model Ativo (Total)
                oModel := FwModelActive()

                //Regra de Faturamento Mínimo
                xRet := xRet .And. RegraFatMin(oModel)

                xRet := xRet .And. U_F0161002(oModel)

                xRet := xRet .And. IIf(FindFunction("U_F0122614"), U_F0122614("CNE", 2), .T.)
            EndIf
        ElseIf cIdPonto == 'FORMLINEPOS'

            oModelCXN  := oModel:GetModel('CXNDETAIL')
            oModelCNE  := oModel:GetModel('CNEDETAIL')

            cContra := oModelcxn:GetValue("CXNDETAIL","CXN_CONTRA")
            cRevisa := oModelcxn:GetValue("CXNDETAIL","CXN_REVISA")
            cPlani  := oModelcxn:GetValue("CXNDETAIL","CXN_NUMPLA")
            nVlUnit := oModelCNE:GetValue("CNEDETAIL","CNE_VLUNIT")

            CNA->(DbSetOrder(1))
            DbSelectArea("CNA")

            //posiciono na planilha do contrato e verifico se trata de um serviço
            IF MsSeek(cFilVld + AvKey(cContra,"CNA_CONTRA") + AvKey(cRevisa,"CNA_REVISA") + AvKey(cPlani,"CNA_NUMERO"))
                cTpContr := CNA->CNA_XSERVI //1-Sim
            Endif

            //Apenas modifica o campo CNE_QUANT quando estiver no contexto
            If Alltrim(cTpContr) == "1" .And. cIdModel == "CNEDETAIL"
                /* Para ctr de servico inicio a quantidade fixa com 1 */
                oModelCNE:LoadValue("CNEDETAIL","CNE_QUANT", 1)
            EndIf
            CNA->(DbCloseArea())

            //Id 051
            U_F0105106(@oModelCNE)

            cProduto := oModelCNE:GetValue("CNEDETAIL","CNE_PRODUT")
            cClassif := oModelCNE:GetValue("CNEDETAIL","CNE_XTPSC")
            xRet := U_F0105102(cProduto, cClassif)
            //Id 051

            //MIT031 ID244 - Ordem Interna = Item Contábil (CNE_ITEMCT), obrigatória nas classificações 1 a 4 (U_F0124401)
            //Chamado 000978: a grade é a do próprio PE (PARAMIXB[1]); FwModelActive() falha quando o CN121Item carrega
            //os itens ao marcar a planilha. Na carga não valida: a linha é validada ao sair dela e no Confirmar
            If xRet .And. cIdModel == "CNEDETAIL" .And. !FwIsInCallStack("CN121Item")
                oGridCNE := aParam[1]
                If ValType(oGridCNE) == "O" .And. !oGridCNE:IsDeleted()
                    xRet := U_F0124401("VALIDOI", cClassif, "CNE",;
                        IIf(oGridCNE:GetStruct():HasField("CNE_ITEMCT"), oGridCNE:GetValue("CNE_ITEMCT"), Nil))
                EndIf
            EndIf
            If cIdModel == "CNEDETAIL"
                xRet := xRet .And. IIf(FindFunction("U_F0122614"), U_F0122614("CNE", 1), .T.)
            EndIf
        EndIf
    EndIf

Return xRet

User Function pesqavd(oView)

    Local aArea     := FWGetArea()
    Local oModel    := FWModelActive()
    Local oModelCNE := oModel:GetModel("CNEDETAIL")
    Local cBusca    := ""

    //Mostra a tela pesquisa avancada
    cBusca := FWInputBox("Informe a Descricao Produto")


    If ! Empty(cBusca)
       //Parâmetros: <aBusca >, [ lDeleted ], [lLocate]
        oModelCNE:SeekLine({{"CNE_DESCRI", cBusca}})
    EndIf

    FWRestArea(aArea)
Return

/*/{Protheus.doc} RegraFatMin
Encapsulamento da regra de faturamento mínimo.

@type       Static Function
@author     Rafael Riego
@since      14/11/2025
@param      oModelAtiv, object, model (total) ativo
@return     logical, retorno se atendeu ou não a regra
/*/
Static Function RegraFatMin(oModelAtiv)

    Local aRegFatMin    As Array
    Local cConsFrete    As Character
    Local cContrato     As Character
	Local cFilMedic     As Character    // Filial da Medição (Centro)
    Local cFornecedor   As Character
    Local cMsgErro      As Character
    Local lValidado     As Logical
    Local oModelCNE     As Object       // Modelo de Itens (CNEDETAIL)
    Local nLinha        As Numeric
    Local nValorFrete   As Numeric
    Local nValorMin     As Numeric
    Local nVlrCompar    As Numeric
    Local nVlrMedicao   As Numeric


    lValidado := .T.

    // 1. Pega os dados da medição atual
    cContrato   := oModelAtiv:GetValue("CNDMASTER", "CND_CONTRA")
    cFilMedic   := FwXFilial("CND") // Centro (Filial da medição)
    cFornecedor := oModelAtiv:GetValue("CXNDETAIL", "CXN_FORCLI") //Fornecedor da Planilha
    nVlrMedicao := oModelAtiv:GetValue("CNDMASTER", "CND_VLTOT")  // Valor Total

    // 2. Busca a regra de faturamento mínimo mais específica na P82
    aRegFatMin := GetFatMin(cFornecedor, cContrato, cFilMedic)

    nValorMin   := aRegFatMin[1]
    cConsFrete  := aRegFatMin[2] // P82_FRETE ("1" ou "2")
    If nVlrMedicao > 0
        // 3. Aplica a validação se uma regra foi encontrada (Valor > 0)
        If nValorMin > 0

            nVlrCompar := nVlrMedicao

            // Se a regra P82_FRETE for "2" (Não), subtrai o frete do valor total
            If cConsFrete == "2" // Assumindo "2" = Não
                // Soma o CNE_FRETE de todos os itens
                nValorFrete := 0
                oModelCNE := oModelAtiv:GetModel("CNEDETAIL") // Pega o modelo dos Itens
                For nLinha := 1 To oModelCNE:Length()
                    nValorFrete += oModelCNE:GetValue("CNE_FRETE", nLinha)
                Next nLinha
                nVlrCompar := nVlrCompar - nValorFrete
            EndIf

            // 4. Compara o valor da medição (com ou sem frete) com o valor mínimo
            If nVlrCompar < nValorMin
                cMsgErro := "Valor da Medição (" + AllTrim(Transform(nVlrCompar, "@E 999,999,999.99")) + ") "
                cMsgErro += "é menor que o Faturamento Mínimo (" + AllTrim(Transform(nValorMin, "@E 999,999,999.99")) + ") "
                cMsgErro += "definido na regra P82."

                Help(Nil, Nil, "Faturamento Mínimo", Nil, cMsgErro, 1, 0, Nil, Nil, Nil, Nil, Nil, Nil)
                lValidado := .F.
            EndIf
        EndIf
    EndIf
    FwFreeArray(aRegFatMin)

Return lValidado

/*/{Protheus.doc} GetFatMin
Busca a regra de faturamento mínimo (P82_VLEFET) na P82 seguindo a hierarquia de regras via Query SQL.
(Performance aceitável pois P82 é pequena, < 100 registros).

@type       Static Function
@author     Wanderley M Silva
@update     Rafael Riego, 14/11/2025, ajuste na query para validaçao das regras
@since      29/10/2025
@version    1.2 (Query Aprovada)
@param      cFornecedor, character, Código do Fornecedor
@param      cContrato, character, Número do Contrato
@param      cFilMedic, character, Código da Filial (Centro)
@return     array, {1=Valor Mínimo; 2=Considera Frete}
/*/
Static Function GetFatMin(cFornecedor As Character, cContrato As Character, cFilMedic As Character) As Array

    Local cAliasQry     As Character
    Local cEstFilial    As Character
    Local cFrete        As Character
    Local cQuery        As Character
    Local nValorMin     As Numeric

    //Tamanhos dos campos (para comparar com não-preenchidos)
    Local nTamDocCom    As Numeric
    Local nTamEst       As Numeric
    Local nTamCentro    As Numeric

    //Inicialização
    nValorMin   := 0
    cFrete      := "1" // Padrão 1='Sim', considera frete
    cEstFilial  := FwSM0Util():GetSM0Data(cEmpAnt, cFilMedic, {"M0_ESTENT"})[1][2]

    cP82SQL     := RetSqlName("P82")
    nTamDocCom  := TamSX3("P82_DOCCOM")[1]
    nTamEst     := TamSX3("P82_EST")[1]
    nTamCentro  := TamSX3("P82_CENTRO")[1]

    //Montagem da Query hierárquica
    // Usamos UNION ALL e "ORDER BY ORDEM" para pegar o TOP 1 mais específico. Convertido para padrao Oracle
    cQuery := " SELECT P82_VLEFET, P82_FRETE FROM ( "

    // Tentativa 1: (Mais específica) Fornecedor + Contrato + Filial da Medição
    cQuery += " SELECT P82_VLEFET, P82_FRETE, 1 AS ORDEM "
    cQuery += " FROM " + cP82SQL + " (NOLOCK) "
    cQuery += " WHERE D_E_L_E_T_ = ' ' "
    cQuery +=   " AND P82_STATUS <> '1' " //Diferente de 1=Sim (Bloqueado)
    cQuery +=   " AND P82_FORNEC = '"   + cFornecedor   + "' "
    cQuery +=   " AND P82_DOCCOM = '"   + cContrato     + "' "
    cQuery +=   " AND P82_CENTRO = '"   + cFilMedic     + "' "

    cQuery += " UNION ALL "

    // Tentativa 2: Fornecedor + Contrato + Estado (UF) da Medição
    If !(Empty(cEstFilial))
        cQuery += " SELECT P82_VLEFET, P82_FRETE, 2 AS ORDEM "
        cQuery += " FROM " + cP82SQL + " (NOLOCK) "
        cQuery += " WHERE D_E_L_E_T_ = ' ' "
        cQuery +=   " AND P82_STATUS <> '1' " //Diferente de 1=Sim (Bloqueado)
        cQuery +=   " AND P82_FORNEC = '"   + cFornecedor   + "' "
        cQuery +=   " AND P82_DOCCOM = '"   + cContrato     + "' "
        cQuery +=   " AND P82_EST = '"      + cEstFilial    + "' "
        //IN "   + FormatIn(cFilialMed, "/") + " "
        cQuery += " UNION ALL "
    EndIf

    // Tentativa 3: Fornecedor + Contrato (Estado (UF) e Filial da Medição em branco)
    cQuery += " SELECT P82_VLEFET, P82_FRETE, 3 AS ORDEM "
    cQuery += " FROM " + cP82SQL + " (NOLOCK) "
    cQuery += " WHERE D_E_L_E_T_ = ' ' "
    cQuery +=   " AND P82_STATUS <> '1' " //Diferente de 1=Sim (Bloqueado)
    cQuery +=   " AND P82_FORNEC = '"       + cFornecedor           + "' "
    cQuery +=   " AND P82_DOCCOM = '"       + cContrato             + "' "
    cQuery +=   " AND (P82_EST = '"             + Space(nTamEst)    + "' "
    cQuery +=        " OR P82_EST IS NULL) "
    cQuery +=   " AND (P82_CENTRO = '"          + Space(nTamCentro) + "' "
    cQuery +=        " OR P82_CENTRO IS NULL) "

    cQuery += " UNION ALL "

    // Tentativa 4: (Mais genérica) Apenas Fornecedor (Contrato, Estado e Filial da Medição em branco)
    cQuery += " SELECT P82_VLEFET, P82_FRETE, 4 AS ORDEM "
    cQuery += " FROM " + cP82SQL + " (NOLOCK) "
    cQuery += " WHERE D_E_L_E_T_ = ' ' "
    cQuery +=   " AND P82_STATUS <> '1' " //Diferente de 1=Sim (Bloqueado)
    cQuery +=   " AND P82_FORNEC = '"           + cFornecedor       + "' "
    cQuery +=   " AND (P82_DOCCOM = '"          + Space(nTamDocCom) + "' "
    cQuery +=        " OR P82_DOCCOM IS NULL) "
    cQuery +=   " AND (P82_EST = '"             + Space(nTamEst)    + "' "
    cQuery +=        " OR P82_EST IS NULL) "
    cQuery +=   " AND (P82_CENTRO = '"          + Space(nTamCentro) + "' "
    cQuery +=        " OR P82_CENTRO IS NULL) "

    cQuery += " ) RESULTADO WHERE ROWNUM = 1"

    //Execução da Query
    cAliasQry := MPSysOpenQuery(ChangeQuery(cQuery))

    If (cAliasQry)->(!EoF())
        nValorMin   := (cAliasQry)->P82_VLEFET
        cFrete      := (cAliasQry)->P82_FRETE
    EndIf
    (cAliasQry)->(DbCloseArea())

Return {nValorMin, cFrete}

/*/{Protheus.doc} PedidoCNT
Verifica se a medição atual possui pedido. Se faz necessário pois podem existir aprovações parciais onde o item posicionado
(normalmente primeiro item) foi rejeitado e não gerou pedido.

@type	Static Function
@author	Rafael Riego
@since	26/11/2025
@param	cContrato, character, contrato
@param	cRevisao, character, código da revisão
@param	cMedicao, character, código da medição 
@return	logical, verdadeiro caso a medição tenha um pedido vinculado
/*/
Static Function PedidoCNT(cContrato As Character, cRevisao As Character, cMedicao As Character) As Logical

    Local aArea     As Array
    Local cChaveCNE As Character
    Local lTemPedido As Logical

    aArea := {CNE->(FwGetArea()), FwGetArea()}

    cChaveCNE := FwXFilial("CNE") + cContrato + cRevisao + cMedicao
    lTemPedido := .F.

    CNE->(DbSetOrder(5))   //CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMMED
    If CNE->(DbSeek(cChaveCNE))
        While CNE->(!(EoF())) .And. CNE->(CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMMED) == cChaveCNE
            If (lTemPedido := !(Empty(CNE->CNE_PEDIDO)))
                Exit
            EndIf
            CNE->(DbSkip())
        End
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})
    FwFreeArray(aArea)

Return lTemPedido
