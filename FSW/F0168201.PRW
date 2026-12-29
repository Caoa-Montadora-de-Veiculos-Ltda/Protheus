#Include "TOTVS.ch"

/*/{Protheus.doc} F0168201	
Efetua tratamento de campos escpecíficos no pedido de compra.

@type       User Function
@version    2.0
@author     Rafael Riego 
@since      08/05/2026
@param      aDocumento, array, array contendo informações da alçada
@param      nOperacao, numeric, operação sendo executada (1=Inclusão; 3=Deleção)
@return     logical, verdadeiro caso deva gerar alçada (sempre verdadeiro)
/*/
User Function F0168201(aDocumento As Array, nOperacao As Numeric) As Logical

    Local lOK       As Logical
    Local cItensInv As Character

    lOK := .T.

    If nOperacao == 1 //Inclusão
        //Medição OU Solicitação
        If aDocumento[2] == "IM" .Or. aDocumento[2] == "SC" 
            AltAlcada(aDocumento[1], aDocumento[2])
            AltSolicit(aDocumento[1])
        EndIf

        /*+-----------------------------------------------------------+
			| Não permite avançar o Pedido de Compra quando existir     |
			| item de Uso e Consumo (C7_XTPSC = "2" ou "5") sem o       |
			| Gera Estoque (C7_XMOVEST) preenchido                      |
			| Validação realizada item a item (linha a linha) do PC     |
			| MIT031 ID244 - 13/11/2026 - era o "4"; códigos pela       |
			| U_F0124401; exceção das filiais do CMV_TESINT             |
			+-----------------------------------------------------------*/
        If aDocumento[2] == "PC"
            cItensInv := ChkXMovEst(aDocumento[1])
            If !Empty(cItensInv)
                lOK := .F.
                Help(, , "F0168201", , "Não é permitido avançar o Pedido de Compra. O(s) item(ns) " + cItensInv + " estão sem o Gera Estoque.", 1, 0, , , , , ,;
                    {"Informar o Gera Estoque nos itens de Uso e Consumo."})
            EndIf
        EndIf

    EndIf

Return lOK

/*/{Protheus.doc} ChkXMovEst
Valida item a item (linha a linha) do Pedido de Compra: para cada item de
Uso e Consumo (C7_XTPSC = "2" ou "5"; até 13/11/2026 era o "4"), verifica se o
campo C7_XMOVEST (Gera Estoque) está preenchido. Nas filiais do CMV_TESINT o
Gera Estoque não é exigido (mesma exceção do MT120LOK e do F0123701).
MIT031 ID244: repõe a condição do laço, que estava ausente (listava todos os
itens do pedido e recusava sempre).

@type	Static Function
@author	Edson Bella
@since	12/08/2026
@param	cNumPC, character, número do pedido de compra (C7_NUM)
@return	character, lista (separada por vírgula) dos itens (C7_ITEM) que estão em branco. Vazio caso todos estejam OK
/*/
Static Function ChkXMovEst(cNumPC As Character) As Character

    Local cItensInv As Character
    Local aArea     As Array

    cItensInv := ""
    aArea     := SC7->(GetArea())

    SC7->(DbSetOrder(1)) //C7_FILIAL+C7_NUM+C7_ITEM
    If SC7->(DbSeek(FwXFilial("SC7") + cNumPC))
        //Percorre item a item (linha a linha) do Pedido de Compra
        While SC7->(!EoF()) .And. SC7->C7_FILIAL == FwXFilial("SC7") .And. SC7->C7_NUM == cNumPC

            //Trata cada linha individualmente: só bloqueia a linha que atende a regra
            //MIT031 ID244 - condição reposta (o If tinha se perdido e todos os itens entravam na lista)
            If U_F0124401("GERAEST", SC7->C7_XTPSC) .And. Empty(SC7->C7_XMOVEST) .And.;
                    !U_F0124401("FILEXC", AllTrim(xFilial("SC7")))
                cItensInv += If(Empty(cItensInv), "", ", ") + AllTrim(SC7->C7_ITEM)
            EndIf
            SC7->(DbSkip())
        End
    EndIf

    RestArea(aArea)

Return cItensInv

/*/{Protheus.doc} AltAlcada
Grava campos customizados na tabela DBM.

@type	Static Function
@author	Rafael Riego
@since	08/05/2026
@param	cDocumento, character, contrato
@param	cTipo, character, código da revisão
/*/
Static Function AltAlcada(cDocumento As Character, cTipo As Character)

    Local aArea     As Array
    Local cQuery    As Character

    aArea := {DBM->(GetArea()), SCR->(GetArea()), GetArea()}

    cQuery := " SELECT DBM.R_E_C_N_O_ AS RECNUM "
    cQuery += " FROM " + RetSQLName("DBM") + " DBM "
    cQuery += " WHERE DBM.D_E_L_E_T_ = ? "
    cQuery +=   " AND DBM.DBM_FILIAL = ? "
    cQuery +=   " AND DBM.DBM_TIPO = ? "
    cQuery +=   " AND DBM.DBM_NUM = ? "
    cQuery += " ORDER BY DBM_NUM, DBM_USER, DBM_ITEM, DBM_GRUPO, DBM_ITGRP "

    cAliasDBM := MPSysOpenQuery(ChangeQuery(cQuery),,,, {Space(1), FwXFilial("DBM"), cTipo, cDocumento})

    While (cAliasDBM)->(!(EoF()))
        DBM->(DbGoTo((cAliasDBM)->RECNUM))
        RecLock("DBM", .F.)
        DBM->DBM_XSTATU := Posicione("SCR", 2, FwXFilial("SCR") + DBM->(DBM_TIPO + DBM_NUM + DBM_USER), "CR_STATUS")
        DBM->(MsUnlock())
        (cAliasDBM)->(DbSkip())
    End
    (cAliasDBM)->(DbCloseArea())

    AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} F0168202
Exclui itens rejeitados da medição dos arrays private. Deve retirar itens e rateio dos itens (casa tenha rateio).

@type	User Function
@author	Rafael Riego
@since	08/05/2026
/*/
User Function F0168202()

    Local aArea         As Array
    Local aNovoRatei    As Array
    Local nItem         As Numeric
    Local nPosItem      As Numeric
    Local nPosContra    As Numeric
    Local nPosItemMd    As Numeric
    Local nPosMedica    As Numeric
    Local nPosPlanil    As Numeric
    Local nPosRevisa    As Numeric

    //Executa apenas se for encerramento de medição
    If !(FwIsInCallStack("CN121MEDENC")) .Or. nAutoAdt != 3
        Return Nil
    EndIf

    aArea       := {CND->(GetArea()), CNE->(GetArea()), GetArea()}
    aNovoRatei  := {}

    CNE->(DbSetOrder(1)) //CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMERO + CNE_NUMMED + CNE_ITEM
    For nItem := 1 To Len(aAutoItens)

        //Busca pela posição dos campos dentro do laço pois ordem/quantidade dos campos pode variar de item para item
        nPosContra  := AScan(aAutoItens[nItem], {|campo| AllTrim(campo[1]) == "C7_CONTRA"})
        nPosItem    := AScan(aAutoItens[nItem], {|campo| AllTrim(campo[1]) == "C7_ITEM"})
        nPosItemMd  := AScan(aAutoItens[nItem], {|campo| AllTrim(campo[1]) == "C7_ITEMED"})
        nPosMedica  := AScan(aAutoItens[nItem], {|campo| AllTrim(campo[1]) == "C7_MEDICAO"})
        nPosPlanil  := AScan(aAutoItens[nItem], {|campo| AllTrim(campo[1]) == "C7_PLANILH"})
        nPosRevisa  := AScan(aAutoItens[nItem], {|campo| AllTrim(campo[1]) == "C7_CONTREV"})

        If CNE->(DbSeek(FwXFilial("CNE") +  aAutoItens[nItem][nPosContra][2] +;
                                            aAutoItens[nItem][nPosRevisa][2] +;
                                            aAutoItens[nItem][nPosPlanil][2] +;
                                            aAutoItens[nItem][nPosMedica][2] +;
                                            aAutoItens[nItem][nPosItemMd][2] ))

            //Somente se item liberado. Pode existir itens que foram rejeitados na aprovação
            If CNE->CNE_XSITUA == "L"
                //Caso item tenha rateio realiza cópia
                If (nPosRateio := ASCan(aRatCTBPC, {|rateio| rateio[1] == aAutoItens[nItem][nPosItem][2]})) > 0
                    AAdd(aNovoRatei, AClone(aRatCTBPC[nPosRateio]))
                EndIf
            EndIf
        EndIf
    Next nItem

    aRatCTBPC   := AClone(aNovoRatei)
    FwFreeArray(aNovoRatei)

    AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} F0168203
Exclui do modelo de dados as linhas referente a tabela CXJ de itens rejeitados.

@type	User Function
@author	Rafael Riego
@since	08/05/2026
@param  aCabecalho, array, cabeçalho do pedido
@param  aItens, array, itens do pedido
@return array, cabeçalho e itens do pedido
/*/
User Function F0168203(aCabecalho As Array, aItens As Array) As Array
 
    Local aArea         As Array
    Local aNovoItem     As Array
    Local nItem         As Numeric
    Local nPosItem      As Numeric
    Local nPosContra    As Numeric
    Local nPosItemMd    As Numeric
    Local nPosMedica    As Numeric
    Local nPosPlanil    As Numeric
    Local nPosRevisa    As Numeric

    aArea       := {CND->(GetArea()), CNE->(GetArea()), GetArea()}
    aNovoItem   := {}

    CNE->(DbSetOrder(1)) //CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMERO + CNE_NUMMED + CNE_ITEM
    For nItem := 1 To Len(aItens)

        //Busca pela posição dos campos dentro do laço pois ordem/quantidade dos campos pode variar de item para item
        nPosContra  := AScan(aItens[nItem], {|campo| AllTrim(campo[1]) == "C7_CONTRA"})
        nPosItem    := AScan(aItens[nItem], {|campo| AllTrim(campo[1]) == "C7_ITEM"})
        nPosItemMd  := AScan(aItens[nItem], {|campo| AllTrim(campo[1]) == "C7_ITEMED"})
        nPosMedica  := AScan(aItens[nItem], {|campo| AllTrim(campo[1]) == "C7_MEDICAO"})
        nPosPlanil  := AScan(aItens[nItem], {|campo| AllTrim(campo[1]) == "C7_PLANILH"})
        nPosRevisa  := AScan(aItens[nItem], {|campo| AllTrim(campo[1]) == "C7_CONTREV"})

        If CNE->(DbSeek(FwXFilial("CNE") +  aItens[nItem][nPosContra][2] +;
                                            aItens[nItem][nPosRevisa][2] +;
                                            aItens[nItem][nPosPlanil][2] +;
                                            aItens[nItem][nPosMedica][2] +;
                                            aItens[nItem][nPosItemMd][2] ))

            //Somente se item liberado. Pode existir itens que foram rejeitados na aprovação
            If CNE->CNE_XSITUA == "L"

              /*+-----------------------------------------------+
				| Traz o campo CNB_XMOVES para SC7->C7_XMOVEST  |
                | e CNB_XDESAT para SC7->C7_XDESATV             |
				| após aprovação da medição do contrato			|
				| ID 237   	                                    |
				| Edson Bella 12/08/26							|
				+-----------------------------------------------+*/
                If FindFunction("U_F0123701")
                    U_F0123701(aItens[nItem])
                EndIf
            
                If FindFunction("U_F0122605")
                    U_F0122605(aItens[nItem])
                EndIf
                AAdd(aNovoItem, AClone(aItens[nItem]))

            Else
                //Deleta linha da CXJ para nao gerar registro em branco na tabela CXJ após commit/transação
                oModel := FwModelActive()
                oModelCXJ := oModel:GetModel("CXJDETAIL")
                oModelCXJ:SeekLine({{"CXJ_NUMPLA", CNE->CNE_NUMERO}, {"CXJ_ITEMPL", CNE->CNE_ITEM}})
                oModelCXJ:DeleteLine()
            EndIf
        EndIf
    Next nItem

    If FindFunction("U_F0123702") //reseta variável static __lCompra
        U_F0123702()
    EndIf

    FwFreeArray(aItens)
    aItens := AClone(aNovoItem)
    FwFreeArray(aNovoItem)

    AEval(aArea, {|area| RestArea(area)})

Return {aCabecalho, aItens}

/*/{Protheus.doc} F0168203
Efetua correção da tabela CXJ.

@type	User Function
@author	Rafael Riego
@since	08/05/2026
@param  oModel, object, modelo de dados atual (completo)
@return array, cabeçalho e itens do pedido
/*/
User Function F0168204(oModel As Object)

    Local aArea         As Array
    Local aSaveLines    As Array
    Local nItem         As Numeric
    Local nPlanilha     As Numeric
    Local oModelCXN     As Object
    Local oModelCXJ     As Object

    Default oModel  := FwModelActive()

    aArea       := {CXN->(GetArea()), CXJ->(GetArea()), GetArea()}
    aSaveLines  := FwSaveRows()
    oModelCXJ   := oModel:GetModel("CXJDETAIL")
    oModelCXN   := oModel:GetModel("CXNDETAIL")

    For nPlanilha := 1 To oModelCXN:Length()
        //Posiciona CND - Planilhas
        oModelCXN:GoLine(nPlanilha)

        If oModelCXN:IsDeleted()
            Loop    
        EndIf   

        //Percorre todos os itens da planilha
        For nItem := 1 To oModelCXJ:Length()
            oModelCXJ:GoLine(nItem)
            //Deleta caso não tenha pedido de vinculado            
            If !(oModelCXJ:IsDeleted()) .And. Empty(oModelCXJ:GetValue("CXJ_NUMPED"))
                oModelCXJ:DeleteLine()
            EndIf
        Next nItem
    Next nPlanilha

    FwRestRows(aSaveLines)
    FwFreeArray(aSaveLines)

    AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} AltSolicit
Reseta campos de recusa SC (ZCOMF032) toda vez que a solicitação de compra for alterada (nova alçada incluída).
Alteração via Id 850.

@type	Static Function
@author	Rafael Riego
@since	09/10/2026
@param  cNumDoc, character, número do documento (SC)
/*/
Static Function AltSolicit(cNumDoc As Character)

    Local aArea     As Array 
    Local cChave    As Character
    
    aArea   := {SC1->(GetArea()), GetArea()}
    cChave  := FwXFilial("SC1") + Left(cNumDoc, TamSX3("C1_NUM")[1])

    SC1->(DbSetOrder(1))
    If SC1->(DbSeek(cChave))
        While SC1->(!(EoF())) .And. SC1->(C1_FILIAL + C1_NUM) == cChave
            RecLock("SC1", .F.)
            SC1->C1_XOBSMRE := ""
            SC1->C1_XMOTR   := ""
            SC1->(MsUnlock())
            SC1->(DbSkip())
        End
    EndIf

    AEval(aArea, {|area| RestArea(area)})

Return Nil
