#Include "Protheus.ch"
#Include "FWMVCDef.ch"

/*/{Protheus.doc} F0124403
Tipo de Operação da TES Inteligente do contrato até o pedido de compras gerado pela medição.
MIT031 ID244 - chamado 000992 (23/11/2026).

  cAcao "CNE": copia o Tipo de Operação do item do contrato (CNB_XOPER) para o item da medição (CNE_XOPER).
               Chamada pela U_F0105106 (PE MVC CNTA121, FORMLINEPOS), que roda também na carga dos itens.
               Só preenche quando o CNE_XOPER está vazio: se o usuário trocar o tipo na medição, vale o que ele informou.
               Usa LoadValue para não disparar o gatilho do CNE_XOPER: a TES da medição continua a que veio do contrato.
  cAcao "PED": acrescenta o C7_OPER (= CNE_XOPER do item da medição) nos itens do pedido de compras gerado pela
               medição. Chamada pelo PE CN121PED (CN121PED_PE.PRW), só para contrato de compra. O C7_OPER entra
               antes do C7_TES, para que a TES informada pela medição prevaleça sobre a do gatilho do C7_OPER.

@type    User Function
@author  TOTVS
@since   23/11/2026
@param   cAcao, character, "CNE" ou "PED"
@param   xPar1, variant, "CNE": modelo da medição (CNTA121) / "PED": itens do pedido (array, alterado por referência)
@return  Nil
/*/
User Function F0124403(cAcao, xPar1)

    If cAcao == "CNE"
        OperMed(xPar1)
    ElseIf cAcao == "PED"
        OperPed(xPar1)
    EndIf

Return Nil

/*/{Protheus.doc} OperMed
CNB_XOPER -> CNE_XOPER na linha atual da CNEDETAIL.
@type  Static Function
@param oModel, object, modelo da medição (CNTA121)
/*/
Static Function OperMed(oModel)

    Local aAreaCNB  := {}
    Local oModelCNE := Nil
    Local cProduto  := ""
    Local cOper     := ""
    Local cChave    := ""

    If ValType(oModel) != "O" .Or. CNB->(FieldPos("CNB_XOPER")) == 0
        Return Nil
    EndIf

    oModelCNE := oModel:GetModel("CNEDETAIL")
    If ValType(oModelCNE) != "O" .Or. !oModelCNE:GetStruct():HasField("CNE_XOPER")
        Return Nil
    EndIf

    cProduto := oModelCNE:GetValue("CNE_PRODUT")
    If Empty(cProduto) .Or. !Empty(oModelCNE:GetValue("CNE_XOPER"))
        Return Nil
    EndIf

    cChave := oModel:GetValue("CNDMASTER", "CND_FILCTR") +;
              oModelCNE:GetValue("CNE_CONTRA")           +;
              oModelCNE:GetValue("CNE_REVISA")           +;
              oModelCNE:GetValue("CNE_NUMERO")           +;
              oModelCNE:GetValue("CNE_ITEM")

    aAreaCNB := CNB->(FwGetArea())
    CNB->(DbSetOrder(1)) //CNB_FILIAL + CNB_CONTRA + CNB_REVISA + CNB_NUMERO + CNB_ITEM
    If CNB->(MsSeek(cChave)) .And. CNB->CNB_PRODUT == cProduto
        cOper := CNB->CNB_XOPER
    EndIf
    FwRestArea(aAreaCNB)

    If !Empty(cOper)
        oModelCNE:LoadValue("CNE_XOPER", cOper)
    EndIf

Return Nil

/*/{Protheus.doc} OperPed
C7_OPER nos itens do pedido de compras gerado pela medição, com o CNE_XOPER do item da medição.
O item da medição é lido da CNE pela chave que o padrão manda em cada item do pedido
(C7_CONTRA, C7_CONTREV, C7_PLANILH, C7_MEDICAO, C7_ITEMED), como no U_F0168203.
@type  Static Function
@param aItens, array, itens do pedido recebidos do CN121PED (alterado por referência)
/*/
Static Function OperPed(aItens)

    Local aAreaCNE  := {}
    Local nI        := 0
    Local nPosCtr   := 0
    Local nPosRev   := 0
    Local nPosPla   := 0
    Local nPosMed   := 0
    Local nPosIte   := 0
    Local nPosOpe   := 0
    Local nPosTes   := 0
    Local cOper     := ""

    If ValType(aItens) != "A" .Or. SC7->(FieldPos("C7_OPER")) == 0 .Or. CNE->(FieldPos("CNE_XOPER")) == 0
        Return Nil
    EndIf

    aAreaCNE := CNE->(FwGetArea())
    CNE->(DbSetOrder(1)) //CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMERO + CNE_NUMMED + CNE_ITEM

    For nI := 1 To Len(aItens)

        //Posições buscadas em cada item: a ordem e a quantidade dos campos podem variar
        nPosOpe := AScan(aItens[nI], {|x| AllTrim(x[1]) == "C7_OPER"})
        If nPosOpe > 0 .And. !Empty(aItens[nI][nPosOpe][2])
            Loop //o pedido já veio com o tipo de operação
        EndIf

        nPosCtr := AScan(aItens[nI], {|x| AllTrim(x[1]) == "C7_CONTRA"})
        nPosRev := AScan(aItens[nI], {|x| AllTrim(x[1]) == "C7_CONTREV"})
        nPosPla := AScan(aItens[nI], {|x| AllTrim(x[1]) == "C7_PLANILH"})
        nPosMed := AScan(aItens[nI], {|x| AllTrim(x[1]) == "C7_MEDICAO"})
        nPosIte := AScan(aItens[nI], {|x| AllTrim(x[1]) == "C7_ITEMED"})
        If nPosCtr == 0 .Or. nPosPla == 0 .Or. nPosMed == 0 .Or. nPosIte == 0
            Loop
        EndIf

        cOper := ""
        If CNE->(MsSeek(FwXFilial("CNE")                                                           +;
                        PadR(aItens[nI][nPosCtr][2], Len(CNE->CNE_CONTRA))                         +;
                        PadR(IIf(nPosRev > 0, aItens[nI][nPosRev][2], ""), Len(CNE->CNE_REVISA))   +;
                        PadR(aItens[nI][nPosPla][2], Len(CNE->CNE_NUMERO))                         +;
                        PadR(aItens[nI][nPosMed][2], Len(CNE->CNE_NUMMED))                         +;
                        PadR(aItens[nI][nPosIte][2], Len(CNE->CNE_ITEM))))
            cOper := CNE->CNE_XOPER
        EndIf

        If Empty(cOper)
            Loop
        EndIf

        If nPosOpe > 0
            aItens[nI][nPosOpe][2] := cOper
        Else
            //Antes do C7_TES: o gatilho do C7_OPER calcula a TES e, em seguida, vale a TES que veio da medição
            nPosTes := AScan(aItens[nI], {|x| AllTrim(x[1]) == "C7_TES"})
            If nPosTes > 0
                AAdd(aItens[nI], Nil)
                AIns(aItens[nI], nPosTes)
                aItens[nI][nPosTes] := {"C7_OPER", cOper, Nil}
            Else
                AAdd(aItens[nI], {"C7_OPER", cOper, Nil})
            EndIf
        EndIf

    Next nI

    FwRestArea(aAreaCNE)

Return Nil
