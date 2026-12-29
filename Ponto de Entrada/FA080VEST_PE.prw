#Include "Totvs.ch"

/*/{Protheus.doc} FA080VEST
Ponto de entrada FA080VEST (FINA080): valida o título a pagar posicionado antes de escolher a baixa a cancelar
ou excluir. Retorno lógico: .F. não deixa seguir.
Chamado 001041 (MIT031 GAP227): título com baixa ativa feita pela Baixa em Massa/Lote CAOA (F0143201) só tem a
baixa cancelada pelo Canc. Baixa em Massa/Lote CAOA (U_F0171501), que cancela o lote inteiro.
@type user function
@author Joni (TOTVS)
@since 04/12/2026
@version 12.1.2510
@param ParamIxb, numerico, nOpcx da FINA080 (5 = cancelamento, 6 = exclusão)
@return logico, .T. permite seguir com o cancelamento/exclusão
/*/
User Function FA080VEST()

    Local nOpcx   := IIf(ValType(ParamIxb) == "N", ParamIxb, 5)
    Local cMsgOpc := IIf(nOpcx == 6, "Exclusão", "Cancelamento")
    Local cLote   := ""

    If FwIsInCallStack("U_F0171501") .Or. SE2->(Eof())
        Return .T.
    EndIf

    cLote := LoteAtivo()
    If !Empty(cLote)
        Help(,,"FA080VEST",,cMsgOpc + " da Baixa não permitido. O título tem baixa feita pela Baixa em Massa/Lote CAOA (lote " + cLote + ").",1,0,,,,,, ;
             {"Use a opção Canc. Baixa em Massa/Lote CAOA, que cancela o lote inteiro."})
        Return .F.
    EndIf

Return .T.

/*/{Protheus.doc} LoteAtivo
Chamado 001041: número do lote da baixa ativa (sem estorno) do título a pagar posicionado feita pela
Baixa em Massa/Lote CAOA, identificada pela modalidade (E5_XBXCTB) ou pelo histórico "BX LOTE: ".
@author Joni (TOTVS)
@since 04/12/2026
@return caractere, número do lote ou vazio
/*/
Static Function LoteAtivo()

    Local aArea   := FWGetArea()
    Local cAliasQ := GetNextAlias()
    Local cTabSE5 := RetSqlName("SE5")
    Local cQry    := ""
    Local cRet    := ""
    Local lCpoMod := SE5->(FieldPos("E5_XBXCTB")) > 0

    cQry := "SELECT A.E5_HISTOR, A.E5_LOTE "
    cQry += "  FROM " + cTabSE5 + " A "
    cQry += " WHERE A.E5_FILIAL  = '" + SE2->E2_FILIAL  + "' "
    cQry += "   AND A.E5_PREFIXO = '" + SE2->E2_PREFIXO + "' "
    cQry += "   AND A.E5_NUMERO  = '" + SE2->E2_NUM     + "' "
    cQry += "   AND A.E5_PARCELA = '" + SE2->E2_PARCELA + "' "
    cQry += "   AND A.E5_TIPO    = '" + SE2->E2_TIPO    + "' "
    cQry += "   AND A.E5_CLIFOR  = '" + SE2->E2_FORNECE + "' "
    cQry += "   AND A.E5_LOJA    = '" + SE2->E2_LOJA    + "' "
    cQry += "   AND A.E5_RECPAG  = 'P' "
    cQry += "   AND A.E5_TIPODOC IN ('BA','VL') "
    cQry += "   AND A.E5_SITUACA <> 'C' "
    cQry += "   AND (A.E5_HISTOR LIKE 'BX LOTE: %' " + IIf(lCpoMod, "OR A.E5_XBXCTB <> ' '", "") + ") "
    cQry += "   AND A.D_E_L_E_T_ = ' ' "
    cQry += "   AND NOT EXISTS (SELECT 1 FROM " + cTabSE5 + " B "
    cQry += "                    WHERE B.E5_FILIAL  = A.E5_FILIAL "
    cQry += "                      AND B.E5_PREFIXO = A.E5_PREFIXO "
    cQry += "                      AND B.E5_NUMERO  = A.E5_NUMERO "
    cQry += "                      AND B.E5_PARCELA = A.E5_PARCELA "
    cQry += "                      AND B.E5_TIPO    = A.E5_TIPO "
    cQry += "                      AND B.E5_CLIFOR  = A.E5_CLIFOR "
    cQry += "                      AND B.E5_LOJA    = A.E5_LOJA "
    cQry += "                      AND B.E5_SEQ     = A.E5_SEQ "
    cQry += "                      AND B.E5_TIPODOC = 'ES' "
    cQry += "                      AND B.D_E_L_E_T_ = ' ') "

    MPSysOpenQuery(cQry, cAliasQ)
    If !(cAliasQ)->(EoF())
        cRet := IIf(Left((cAliasQ)->E5_HISTOR, 9) == "BX LOTE: ", AllTrim(SubStr((cAliasQ)->E5_HISTOR, 10)), AllTrim((cAliasQ)->E5_LOTE))
        If Empty(cRet)
            cRet := "?"
        EndIf
    EndIf
    (cAliasQ)->(DbCloseArea())

    FWRestArea(aArea)

Return cRet
