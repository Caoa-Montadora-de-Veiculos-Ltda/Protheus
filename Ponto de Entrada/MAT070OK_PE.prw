#Include "Totvs.ch"

/*/{Protheus.doc} MAT070OK
Ponto de entrada MAT070OK (MATA070 - Bancos): validação da inclusão e da alteração (M->A6_*).
Retorno lógico: .F. não deixa gravar.
Chamado 001041 (MIT031 GAP227) - Baixa em Massa/Lote CAOA:
- o Banco Emp (A6_XBCOEM) é único na filial do banco (A6_FILIAL);
- o Banco Emp já usado em baixas da Baixa em Massa/Lote CAOA (E5_XBCOEM) não pode ser trocado,
  porque a contabilização e o cancelamento do lote localizam o banco por ele.
@type user function
@author Joni (TOTVS)
@since 04/12/2026
@version 12.1.2510
@return logico, .T. permite gravar
/*/
User Function MAT070OK()

    Local aArea   := FWGetArea()
    Local lRet    := .T.
    Local nOpc    := 0
    Local nRecAtu := 0
    Local oModel  := Nil
    Local cBcoNov := ""
    Local cFilSA6 := ""
    Local cOutro  := ""

    If SA6->(FieldPos("A6_XBCOEM")) == 0 .Or. Type("M->A6_XBCOEM") <> "C"
        Return .T.
    EndIf

    oModel := FwModelActive()
    If ValType(oModel) == "O"
        nOpc := oModel:GetOperation()
    ElseIf Type("INCLUI") == "L" .And. INCLUI
        nOpc := 3
    Else
        nOpc := 4
    EndIf

    cBcoNov := M->A6_XBCOEM
    cFilSA6 := xFilial("SA6")
    nRecAtu := IIf(nOpc == 3, 0, SA6->(Recno()))

    //Banco Emp em uso em baixas do lote: não pode ser trocado na alteração
    If nOpc == 4 .And. !Empty(SA6->A6_XBCOEM) .And. SA6->A6_XBCOEM <> cBcoNov .And. FindFunction("U_F432BUSO")
        If U_F432BUSO(SA6->A6_FILIAL, SA6->A6_XBCOEM)
            Help(,,"MAT070OK",,"O Banco Emp " + AllTrim(SA6->A6_XBCOEM) + " já foi usado em baixas da Baixa em Massa/Lote CAOA e não pode ser alterado.",1,0,,,,,, ;
                 {"Mantenha o Banco Emp atual. Para usar outro código, cadastre um novo banco."})
            lRet := .F.
        EndIf
    EndIf

    //Banco Emp único na filial
    If lRet .And. !Empty(cBcoNov)
        cOutro := BcoEmpDup(cFilSA6, cBcoNov, nRecAtu)
        If !Empty(cOutro)
            Help(,,"MAT070OK",,"O Banco Emp " + AllTrim(cBcoNov) + " já está informado no banco " + cOutro + " desta filial.",1,0,,,,,, ;
                 {"Informe um Banco Emp que não esteja em outro banco da filial."})
            lRet := .F.
        EndIf
    EndIf

    FWRestArea(aArea)

Return lRet

/*/{Protheus.doc} BcoEmpDup
Chamado 001041: banco/agência/conta de outro registro da SA6 da mesma filial com o mesmo Banco Emp.
@author Joni (TOTVS)
@since 04/12/2026
@return caractere, "banco/agência/conta" do outro registro ou vazio
/*/
Static Function BcoEmpDup(cFilSA6, cBcoEmp, nRecAtu)

    Local cAliasQ := GetNextAlias()
    Local cQry    := ""
    Local cRet    := ""

    cQry := "SELECT A6_COD, A6_AGENCIA, A6_NUMCON "
    cQry += "  FROM " + RetSqlName("SA6")
    cQry += " WHERE A6_FILIAL  = '" + cFilSA6 + "' "
    cQry += "   AND A6_XBCOEM  = '" + cBcoEmp + "' "
    cQry += "   AND R_E_C_N_O_ <> " + cValToChar(nRecAtu)
    cQry += "   AND D_E_L_E_T_ = ' ' "
    MPSysOpenQuery(cQry, cAliasQ)
    If !(cAliasQ)->(EoF())
        cRet := AllTrim((cAliasQ)->A6_COD) + "/" + AllTrim((cAliasQ)->A6_AGENCIA) + "/" + AllTrim((cAliasQ)->A6_NUMCON)
    EndIf
    (cAliasQ)->(DbCloseArea())

Return cRet
