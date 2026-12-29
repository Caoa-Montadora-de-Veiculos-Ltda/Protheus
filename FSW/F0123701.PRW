#Include "TOTVS.ch"

/*/{Protheus.doc} F0123701
@Edson Bella
@type user function
ID237 - Traz o campo CNB_XMOVES e CNB_XDESAT(item do contrato)
para o C7_XMOVEST e C7_XDESATV do Pedido de Compra gerado no Encerramento da Medição
Busca somente pelo Contrato + Item do Contrato, não depende de Solicitação de Compra)
@since 12/08/2026
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
/*/

Static __lCompra := Nil

User Function F0123701(aItemAtual As Array)

    Local aBind     As Array
    Local nPosCtr   As Numeric
    Local nPosRev   As Numeric
    Local nPosPla   As Numeric
    Local nPosItEd  As Numeric
    Local cContra   As Character
    Local cContRev  As Character
    Local cPlanil   As Character
    Local cItemCt   As Character
    Local cQuery    As Character
    Local cAlias    As Character
    Local _cFilial    := SuperGetMV( "CMV_TESINT" ,,"20102001;20103003")


    oModel := FwModelActive()

    aBind   := {}

    If __lCompra == Nil
        __lCompra := Cn121RetSt("COMPRA", 0, /*cPlan*/, /*cContra*/, .T., oModel)
    EndIf
    
    If __lCompra
        // Localiza nos pares {campo,valor} do item os dados usados para amarrar com a CNB
        nPosCtr  := aScan(aItemAtual, {|x| AllTrim(x[1]) == "C7_CONTRA" })
        nPosRev  := aScan(aItemAtual, {|x| AllTrim(x[1]) == "C7_CONTREV"})
        nPosPla  := aScan(aItemAtual, {|x| AllTrim(x[1]) == "C7_PLANILH"})
        nPosItEd := aScan(aItemAtual, {|x| AllTrim(x[1]) == "C7_ITEMED" })
        If nPosCtr > 0 .And. nPosPla > 0 .And. nPosItEd > 0
            cContra := AllTrim(aItemAtual[nPosCtr][2])
            cPlanil := AllTrim(aItemAtual[nPosPla][2])
        cItemCt := AllTrim(aItemAtual[nPosItEd][2])
        cContRev:= If(nPosRev > 0, AllTrim(aItemAtual[nPosRev][2]), "")
        If !Empty(cContra) .And. !Empty(cPlanil) .And. !Empty(cItemCt)
            cQuery := " SELECT CNB.CNB_XMOVES AS XMOVES, CNB.CNB_XDESAT AS XDESAT "
            cQuery += " FROM " + RetSqlName("CNB") + " CNB "
            cQuery += " WHERE CNB.CNB_FILIAL = ? "
            cQuery += "   AND CNB.CNB_CONTRA = ? "
            cQuery += "   AND CNB.CNB_NUMERO = ? "
            cQuery += "   AND CNB.CNB_ITEM   = ? "
            AAdd(aBind, xFilial("CNB"))
            AAdd(aBind, cContra)
            AAdd(aBind, cPlanil)
            AAdd(aBind, cItemCt)
            If !Empty(cContRev)
                    cQuery += "   AND CNB.CNB_REVISA = ? "
                    AAdd(aBind, cContRev)
                EndIf
                cQuery += "   AND CNB.D_E_L_E_T_  = ? "
                AAdd(aBind, Space(1))
                cAlias := MPSysOpenQuery(ChangeQuery(cQuery),,,, aBind)
                If (cAlias)->(!Eof())
                    // Adiciona o novo par {campo,valor} no item do pedido a ser gerado
                    If !(AllTrim(xFilial())) $ Alltrim(_cFilial)
                        aAdd(aItemAtual, {"C7_XMOVEST", (cAlias)->XMOVES, Nil})
                    End

                    aAdd(aItemAtual, {"C7_XDESATV", (cAlias)->XDESAT, Nil})
                
                EndIf
                (cAlias)->(dbCloseArea())
            EndIf
        EndIf
    EndIf

    FwFreeArray(aBind)

Return Nil

User Function F0123702()
    __lCompra := Nil
Return Nil
