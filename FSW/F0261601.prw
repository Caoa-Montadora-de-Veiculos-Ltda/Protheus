#INCLUDE "TOTVS.ch"

/*/{Protheus.doc} F0261601
Gravação do número do contrato na Solicitação de Compras
@type   Function
@author Edson Bella
@since 26/02/2026
/*/

User Function F0261601()

Local cAlias    := GetNextAlias()
Local cAliasC1  := GetNextAlias()
Local cQuery    := ""

cQuery := " SELECT CNB_CONTRA, CNB_REVISA, CNB_NUMSC, CNB_ITEMSC, D_E_L_E_T_ DELE "
cQuery += " FROM " + RetSqlName("CNB")
cQuery += " WHERE CNB_FILIAL = '" + xFilial("CNB") + "' "
cQuery += " AND CNB_CONTRA = '"+CNB->CNB_CONTRA+"' AND CNB_REVISA='"+CNB->CNB_REVISA+"' "
cQuery += " ORDER BY D_E_L_E_T_ DESC, CNB_NUMSC, CNB_ITEMSC "

DbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAlias, .F., .T.)
DbGoTop()
Whil !Eof()

    cQuery := " SELECT C1_NUM, C1_ITEM, R_E_C_N_O_ RECC1 "
    cQuery += " FROM " + RetSqlName("SC1")
    cQuery += " WHERE C1_FILIAL = '" + xFilial("SC1") + "' "
    cQuery += " AND C1_NUM='"+(cAlias)->CNB_NUMSC+"' AND C1_ITEM='"+(cAlias)->CNB_ITEMSC+"' AND C1_XNUMCT='"+(cAlias)->CNB_CONTRA+"' AND C1_XCODREQ = 'ZRCO' "
    cQuery += " AND D_E_L_E_T_=' '"
    
    DbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasC1, .F., .T.)
    DbGoTop()

    If !EMPTY((cAliasC1)->RECC1)
        DbSelectArea("SC1")
        dbGoTo((cAliasC1)->RECC1)
        RecLock("SC1")
        SC1->C1_XNUMCT:=" "
        MsUnlock()
    End

    (cAliasC1)->(DbCloseArea())

    If (cAlias)->DELE = ' ' .And. (INCLUI .Or. ALTERA)
    
        DbSelectArea("SC1")
        DbSetOrder(1)

        If DbSeek(xFilial("SC1")+(cAlias)->CNB_NUMSC+(cAlias)->CNB_ITEMSC) .AND. C1_XCODREQ == "ZRCO"
            RecLock("SC1")
            SC1->C1_XNUMCT:=CNB->CNB_CONTRA
            MsUnlock()
        End

    
    End

    DbSelectArea(cAlias)
    DBSkip()
End

(cAlias)->(DbCloseArea())

Return .T.
