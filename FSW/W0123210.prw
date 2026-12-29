#Include "Totvs.ch"
#Include "Restful.ch"

/*/{Protheus.doc} CAOARM
    Serviço REST para Integração BackOffice Protheus x RM (CAOA)
    @type Web function
    @author Denis Rodrigues
    @since 13/08/2026
    @update Rafael Riego, 18/09/2026, refatoração parcial do código
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example(examples)
    @see
/*/
WSRESTFUL CAOARM DESCRIPTION "API Integração RM x Protheus" SECURITY "MATA410" FORMAT APPLICATION_JSON

    WSDATA A1_CGC AS STRING
    WSDATA A2_CGC AS STRING

    // GETs - Consultas Cadastrais e Baixas
    WSMETHOD GET GETNATUREZ DESCRIPTION "API Rest para retornar as Naturezas Financeiras (SED)"     WSSYNTAX "/GETNATUREZ/" PATH "/GETNATUREZ/"
    WSMETHOD GET GETTIPODOC DESCRIPTION "API Rest para retornar os Tipos de Documentos (SX5)"       WSSYNTAX "/GETTIPODOC/" PATH "/GETTIPODOC/"
    WSMETHOD GET GETCENTROC DESCRIPTION "API Rest para retornar os Centro de Custos (CTT)"          WSSYNTAX "/GETCENTROC/" PATH "/GETCENTROC/"
    WSMETHOD GET GETCLIENTE DESCRIPTION "API Rest para retornar o Cliente pelo campo CGC (SA1)"     WSSYNTAX "/GETCLIENTE/a1_cgc=95198758233" PATH "/GETCLIENTE/"
    WSMETHOD GET GETFORNECE DESCRIPTION "API Rest para retornar o Fornecedores pelo campoCGC (SA2)" WSSYNTAX "/GETFORNECE/a2_cgc=95198758233" PATH "/GETFORNECE/"
    WSMETHOD GET GETBXRESE1 DESCRIPTION "API Rest para retorna as Baixas a Receber (SE1)"           WSSYNTAX "/GETBXRESE1/" PATH "/GETBXRESE1/"
    WSMETHOD GET GETBXPGSE2 DESCRIPTION "API Rest para retorna as Baixas a Pagar (SE2)"             WSSYNTAX "/GETBXPGSE2/" PATH "/GETBXPGSE2/"
    WSMETHOD GET GETCLVALOR DESCRIPTION "API Rest para retornar as Classes de Valor (CTH)"          WSSYNTAX "/GETCLVALOR/" PATH "/GETCLVALOR/"
    WSMETHOD GET GETITCTB   DESCRIPTION "API Rest para retornar os Itens Contabeis (CTD)"           WSSYNTAX "/GETITCTB/"   PATH "/GETITCTB/"

    // POSTs - Inserção de Movimentos
    WSMETHOD POST RECSE1    DESCRIPTION "API Rest para Integração do Contas a Receber (P90/SE1)"    WSSYNTAX "/RECSE1/"     PATH "/RECSE1/"
    WSMETHOD POST PAGSE2    DESCRIPTION "API Rest para Integração do Contas a Pagar (P91/SE2)"      WSSYNTAX "/PAGSE2/"     PATH "/PAGSE2/"

END WSRESTFUL

/*/{Protheus.doc} GetNaturez
    Retorna Naturezas Financeiras novas ou alteradas e atualiza flag de envio.
    @author Denis Rodrigues
    @since 13/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/getnaturez
/*/
WSMETHOD GET GETNATUREZ WSRECEIVE NULLPARAM WSSERVICE CAOARM

    Local cSQL   := ""
    Local cAliasT:= GetNextAlias()
    Local aNatur := {}
    Local oJSON  := JSONObject():New()
    Local oItem

    ::SetContentType("application/json")

    cSQL := "SELECT ED_CODIGO,"
    cSQL += "       ED_DESCRIC,"
    cSQL += "       ED_TIPO,"
    cSQL += "       ED_COND,"
    cSQL += "       ED_MSBLQL,"
    cSQL += "       ED_XCTRRM,"
    cSQL += "       R_E_C_N_O_ AS SEDREC "
    cSQL += "FROM " + RetSqlName("SED")
    cSQL += "WHERE ED_FILIAL = '" + FwXFilial("SED") + "' "
    cSQL += "  AND ED_XDATRM = ' ' "
    cSQL += "  AND ((ED_XCTRRM IN (' ', 'A') AND D_E_L_E_T_ = ' ') "
    cSQL += "     OR (ED_XCTRRM = 'X'         AND D_E_L_E_T_ = '*'))"

    cSQL := ChangeQuery(cSQL)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSQL),cAliasT,.F.,.T.)

    While (cAliasT)->(!Eof())

        oItem := JSONObject():New()
        oItem["ED_CODIGO"]  := AllTrim((cAliasT)->ED_CODIGO)
        oItem["ED_DESCRIC"] := AllTrim((cAliasT)->ED_DESCRIC)
        oItem["ED_TIPO"]    := (cAliasT)->ED_TIPO
        oItem["ED_COND"]    := (cAliasT)->ED_COND
        oItem["ED_MSBLQL"]  := (cAliasT)->ED_MSBLQL
        oItem["DELETED"]    := IIf((cAliasT)->ED_XCTRRM == 'X',.T.,.F.) // Identifica se foi exclusão
        AAdd(aNatur,oItem)

        SED->(dbGoto((cAliasT)->SEDREC))
        RecLock("SED", .F.)
            SED->ED_XDATRM := Date()
        SED->(MsUnlock())

        (cAliasT)->(DbSkip())

    EndDo

    (cAliasT)->(DbCloseArea())

    oJSON["NATUREZAS"] := aNatur
    ::SetResponse(oJSON:ToJSON())

Return(.T.)

/*/{Protheus.doc} GetTipoDoc
    Retorna Tipos de Documento da Tabela SX5.
    @author Denis Rodrigues
    @since 13/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/gettipodoc
/*/
WSMETHOD GET GETTIPODOC WSRECEIVE NULLPARAM WSSERVICE CAOARM

    Local cQuery  := ""
    Local cAliasT := GetNextAlias()
    Local oJSON   := JSONObject():New()
    Local oItem
    Local aTipoDoc:= {}

    ::SetContentType("application/json")

    cQuery := "SELECT X5_CHAVE,"
    cQuery += "       X5_DESCRI"
    cQuery += "FROM " + RetSqlName("SX5")
    cQuery += "WHERE X5_FILIAL = '" + FwXFilial("SX5") + "' "
    cQuery += "  AND X5_TABELA = '05' "
    cQuery += "  AND D_E_L_E_T_ = ' ' "

    cQuery := ChangeQuery(cQuery)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasT,.F.,.T.)

    While (cAliasT)->(!Eof())

        oItem := JSONObject():New()
        oItem["X5_CHAVE"]  := AllTrim((cAliasT)->X5_CHAVE)
        oItem["X5_DESCRI"] := AllTrim(EncodeUTF8((cAliasT)->X5_DESCRI))
        AAdd(aTipoDoc, oItem)
        (cAliasT)->(DbSkip())

    EndDo
    (cAliasT)->(DbCloseArea())

    oJSON["TIPODOCUMENTO"] := aTipoDoc
    ::SetResponse(oJSON:ToJSON())

Return(.T.)

/*/{Protheus.doc} GETCENTROC
    Méto para retornar os Centros de Custo .
    @author Denis Rodrigues
    @since 13/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/getcentroc
/*/
WSMETHOD GET GETCENTROC WSRECEIVE NULLPARAM WSSERVICE CAOARM

    Local cSQL     := ""
    Local cAliasT  := GetNextAlias()
    Local aCentroC := {}
    Local oJSON    := JSONObject():New()
    Local oItem

    ::SetContentType("application/json")

    cSQL := "SELECT	CTT_CUSTO,"
    cSQL += "       CTT_DESC01,"
    cSQL += "       CTT_BLOQ,"
    cSQL += "       CTT_XCTRRM,"
    cSQL += "       R_E_C_N_O_ AS CTTREC "
    cSQL += "FROM " + RetSQLName("CTT")
    cSQL += "WHERE CTT_FILIAL = '" + FWxFilial("CTT") + "'"
    cSQL += "  AND CTT_XDATRM = ' '"
    cSQL += "  AND ((CTT_XCTRRM IN (' ', 'A') AND D_E_L_E_T_ = ' ')"
    cSQL += "  OR (CTT_XCTRRM = 'X' AND D_E_L_E_T_ = '*'))"

    cSQL := ChangeQuery(cSQL)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSQL),cAliasT,.F.,.T.)

    While (cAliasT)->(!Eof())

        oItem := JSONObject():New()
        oItem["CTT_CUSTO"]  := AllTrim((cAliasT)->CTT_CUSTO)
        oItem["CTT_DESC01"] := AllTrim((cAliasT)->CTT_DESC01)
        oItem["CTT_BLOQ"]   := (cAliasT)->CTT_BLOQ
        oItem["DELETED"]    := IIf((cAliasT)->CTT_XCTRRM == 'X', .T., .F.)// Identifica se foi exclusão
        AAdd(aCentroC,oItem)
        CTT->(dbGoto((cAliasT)->CTTREC))
        RecLock("CTT", .F.)
            CTT->CTT_XDATRM := Date()
        CTT->(MsUnlock())
        (cAliasT)->(DbSkip())
    EndDo

    (cAliasT)->(DbCloseArea())

    oJSON["CENTROCUSTO"] := aCentroC
    ::SetResponse(oJSON:ToJSON())

Return(.T.)

/*/{Protheus.doc} GETCLIENTE
    Retorna os dados cadastrais de Clientes (SA1) pesquisando pelo CGC/CPF/RG recebido no querystring.
    @author Denis Rodrigues
    @since 13/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/getcliente
/*/
WSMETHOD GET GETCLIENTE WSRECEIVE A1_CGC WSSERVICE CAOARM

    Local aClientes:= {}
    Local cSQL     := ""
    Local cAliasT  := GetNextAlias()
    Local cCGC     := AllTrim(self:A1_CGC)
    Local lOK      := .T.
    Local oJSON    := JSONObject():New()
    Local oItem

    ::SetContentType("application/json")

    If Empty(cCGC)
        lOK := .F.
        oItem := JSONObject():New()
        oItem["A1_COD"] := "Informar o parametro 'A1_CGC' com conteudo para realizar a consulta."
        AAdd(aClientes, oItem)
        oJSON["CLIENTES"] := aClientes
        ::SetResponse(oJSON:ToJSON())
    EndIf

    If lOK

        cCGC := StrTran(StrTran(StrTran(cCGC, ".", ""), "-", ""), "/", "")// Tratativa de Segurança/Dados: Removemos formatações (pontos, traços e barras)

        cSQL := "SELECT A1_COD,"
        cSQL += "       A1_LOJA,"
        cSQL += "       A1_CGC,"
        cSQL += "       A1_NOME,"
        cSQL += "       A1_NREDUZ,"
        cSQL += "       A1_END,"
        cSQL += "       A1_COMPLEM,"
        cSQL += "       A1_BAIRRO,"
        cSQL += "       A1_COD_MUN,"
        cSQL += "       A1_MUN,"
        cSQL += "       A1_EST,"
        cSQL += "       A1_CEP,"
        cSQL += "       A1_EMAIL,"
        cSQL += "       A1_MSBLQL "
        cSQL += "FROM " + RetSQLName("SA1")
        cSQL += "WHERE A1_FILIAL = '" + FwXFilial("SA1") + "'"
        cSQL += "  AND (A1_CGC = '" + cCGC + "' OR A1_PFISICA = '" + cCGC + "') "
        cSQL += "  AND D_E_L_E_T_ = ' ' "

        cSQL := ChangeQuery(cSQL)
        dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSQL),cAliasT,.F.,.T.)

        While (cAliasT)->(!Eof())

            oItem := JSONObject():New()
            oItem["A1_COD"]    := AllTrim((cAliasT)->A1_COD)
            oItem["A1_LOJA"]   := AllTrim((cAliasT)->A1_LOJA)
            oItem["A1_CGC"]    := AllTrim((cAliasT)->A1_CGC)
            oItem["A1_NOME"]   := AllTrim((cAliasT)->A1_NOME)
            oItem["A1_NREDUZ"] := AllTrim((cAliasT)->A1_NREDUZ)
            oItem["A1_END"]    := AllTrim((cAliasT)->A1_END)
            oItem["A1_COMPLEM"]:= AllTrim((cAliasT)->A1_COMPLEM)
            oItem["A1_BAIRRO"] := AllTrim((cAliasT)->A1_BAIRRO)
            oItem["A1_COD_MUN"]:= AllTrim((cAliasT)->A1_COD_MUN)
            oItem["A1_MUN"]    := AllTrim((cAliasT)->A1_MUN)
            oItem["A1_EST"]    := AllTrim((cAliasT)->A1_EST)
            oItem["A1_CEP"]    := AllTrim((cAliasT)->A1_CEP)
            oItem["A1_EMAIL"]  := AllTrim((cAliasT)->A1_EMAIL)
            oItem["A1_MSBLQL"] := AllTrim((cAliasT)->A1_MSBLQL)
            AAdd(aClientes, oItem)

            (cAliasT)->(DbSkip())

        EndDo

        (cAliasT)->(DbCloseArea())

        oJSON["CLIENTES"] := aClientes
        ::SetResponse(oJSON:ToJSON())

    EndIf

Return(.T.)

/*/{Protheus.doc} GETFORNECE
    Retorna os dados cadastrais de Fornecedores (SA2) pesquisando pelo CGC recebido querystring
    @author Denis Rodrigues
    @since 13/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/getfornece
/*/
WSMETHOD GET GETFORNECE WSRECEIVE A2_CGC WSSERVICE CAOARM

    Local cSQL    := ""
    Local cAliasT := GetNextAlias()
    Local cCGC    := AllTrim(self:A2_CGC)
    Local aForn   := {}
    Local lOK     := .T.
    Local oJSON   := JSONObject():New()
    Local oItem

    ::SetContentType("application/json")

    If Empty(cCGC)

        lOK := .F.
        oItem := JSONObject():New()
        oItem["A2_COD"] := "Informar o parametro 'A2_CGC' com conteudo para realizar a consulta."
        AAdd(aForn,oItem)
        oJSON["FORNECEDORES"] := aForn
        ::SetResponse(oJSON:ToJSON())

    EndIf

    If lOK
        cCGC := StrTran(StrTran(StrTran(cCGC, ".", ""), "-", ""), "/", "")

        cSQL := "SELECT A2_COD,"
        cSQL += "       A2_LOJA,"
        cSQL += "       A2_CGC,"
        cSQL += "       A2_NOME,"
        cSQL += "       A2_NREDUZ,"
        cSQL += "       A2_END,"
        cSQL += "       A2_COMPLEM,"
        cSQL += "       A2_BAIRRO,"
        cSQL += "       A2_COD_MUN,"
        cSQL += "       A2_MUN,"
        cSQL += "       A2_EST,"
        cSQL += "       A2_CEP,"
        cSQL += "       A2_EMAIL,"
        cSQL += "       A2_MSBLQL"
        cSQL += "FROM " + RetSqlName("SA2")
        cSQL += "WHERE A2_FILIAL = '" + FwXFilial("SA2") + "'"
        cSQL += "  AND A2_CGC = '" + cCGC + "'"
        cSQL += "  AND D_E_L_E_T_ = ' ' "

        cSQL := ChangeQuery(cSQL)
        dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSQL),cAliasT,.F.,.T.)

        While (cAliasT)->(!Eof())

            oItem := JSONObject():New()
            oItem["A2_COD"]     := AllTrim((cAliasT)->A2_COD)
            oItem["A2_LOJA"]    := AllTrim((cAliasT)->A2_LOJA)
            oItem["A2_CGC"]     := AllTrim((cAliasT)->A2_CGC)
            oItem["A2_NOME"]    := AllTrim((cAliasT)->A2_NOME)
            oItem["A2_NREDUZ"]  := AllTrim((cAliasT)->A2_NREDUZ)
            oItem["A2_END"]     := AllTrim((cAliasT)->A2_END)
            oItem["A2_COMPLEM"] := AllTrim((cAliasT)->A2_COMPLEM)
            oItem["A2_BAIRRO"]  := AllTrim((cAliasT)->A2_BAIRRO)
            oItem["A2_COD_MUN"] := AllTrim((cAliasT)->A2_COD_MUN)
            oItem["A2_MUN"]     := AllTrim((cAliasT)->A2_MUN)
            oItem["A2_EST"]     := AllTrim((cAliasT)->A2_EST)
            oItem["A2_CEP"]     := AllTrim((cAliasT)->A2_CEP)
            oItem["A2_EMAIL"]   := AllTrim((cAliasT)->A2_EMAIL)
            oItem["A2_MSBLQL"]  := AllTrim((cAliasT)->A2_MSBLQL)
            AAdd(aForn,oItem)

            (cAliasT)->(DbSkip())
        EndDo

        (cAliasT)->(DbCloseArea())

        oJSON["FORNECEDORES"] := aForn
        ::SetResponse(oJSON:ToJSON())
    EndIf

Return(.T.)

/*/{Protheus.doc} GETBXRESE1
    Retorna baixas de títulos a receber integrados pelo RM.
    @author Denis Rodrigues
    @since 13/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/getbxrese1
/*/
WSMETHOD GET GETBXRESE1 WSRECEIVE NULLPARAM WSSERVICE CAOARM

    Local cSQL    := ""
    Local cAliasT := GetNextAlias()
    Local aBaixas := {}
    Local oJSON   := JSONObject():New()
    Local oItem

    ::SetContentType("application/json")

    cSQL := "SELECT '001' AS E1_XIDPART," //retirar no desenv da CAOA
    cSQL += "       E1_BAIXA,"
    cSQL += "       E1_VALOR,"
    cSQL += "       E1_SALDO,"
    cSQL += "       E1_DESCONT,"
    cSQL += "       E1_JUROS,"
    cSQL += "       E1_MULTA,"
    cSQL += "       (E1_IRRF+E1_ISS+E1_INSS+E1_PIS+E1_COFINS+E1_CSLL) AS E1_TOTIMP,"
    cSQL += "       R_E_C_N_O_ AS SE1REC "
    cSQL += "FROM " + RetSqlName("SE1")
    cSQL += "WHERE E1_FILIAL  = '" + FwXFilial("SE1") + "' "
    /*cSQL += "  AND E1_XBXRM   = 'B' "
    cSQL += "  AND E1_XBXDRM  = ' ' "
    cSQL += "  AND D_E_L_E_T_ = ' ' "*/

    cSQL := ChangeQuery(cSQL)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSQL),cAliasT,.F.,.T.)

    While (cAliasT)->(!Eof())

        oItem := JSONObject():New()
        oItem["IDPART"]     := AllTrim((cAliasT)->E1_XIDPART)
        oItem["E1_BAIXA"]   := DToS(SToD((cAliasT)->E1_BAIXA))
        oItem["E1_VALOR"]   := (cAliasT)->E1_VALOR
        oItem["E1_SALDO"]   := (cAliasT)->E1_SALDO
        oItem["E1_DESCONT"] := (cAliasT)->E1_DESCONT
        oItem["E1_JUROS"]   := (cAliasT)->E1_JUROS
        oItem["E1_MULTA"]   := (cAliasT)->E1_MULTA
        oItem["IMPOSTOS"]   := (cAliasT)->E1_TOTIMP
        AAdd(aBaixas,oItem)

        /*SE1->(dbGoto((cAliasT)->SE1REC))
        RecLock("SE1",.F.)
            SE1->E1_XBXDRM := Date()
        SE1->(MsUnlock()) */

        (cAliasT)->(DbSkip())

    EndDo
    (cAliasT)->(DbCloseArea())

    oJSON["BAIXASRECEBER"] := aBaixas
    ::SetResponse(oJSON:ToJSON())

Return(.T.)

/*/{Protheus.doc} GETBXSE2
    Retorna baixas de títulos a pagar (SE2) integrados pelo RM que ainda não foram enviadas.
    @author Denis Rodrigues
    @since 13/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/getbxpgse2
/*/
WSMETHOD GET GETBXPGSE2 WSRECEIVE NULLPARAM WSSERVICE CAOARM

    Local cSQL    := ""
    Local cAliasT := GetNextAlias()
    Local aBaixas := {}
    Local oJSON   := JSONObject():New()
    Local oItem

    ::SetContentType("application/json")

    cSQL := "SELECT E2_XIDPART,"
    cSQL += "       E2_BAIXA,"
    cSQL += "       E2_VALOR,"
    cSQL += "       E2_SALDO,"
    cSQL += "       E2_DESCONT,"
    cSQL += "       E2_JUROS,"
    cSQL += "       E2_MULTA, "
    cSQL += "       (E2_IRRF+E2_ISS+E2_INSS+E2_PIS+E2_COFINS+E2_CSLL) AS E2_TOTIMP,"
    cSQL += "       R_E_C_N_O_ AS SE2REC "
    cSQL += "FROM " + RetSqlName("SE2")
    cSQL += "WHERE E2_FILIAL = '" + FwXFilial("SE2") + "' "
    cSql += "  AND E2_XBXRM  = 'B' "
    cSql += "  AND E2_XBXDRM = ' ' "
    cSQL += "  AND D_E_L_E_T_= ' ' "

    cSQL := ChangeQuery(cSQL)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSQL),cAliasT,.F.,.T.)

    While (cAliasT)->(!Eof())
        oItem := JSONObject():New()

        oItem["IDPART"]     := AllTrim((cAliasT)->E2_XIDPART)
        oItem["E2_BAIXA"]   := DToS(SToD((cAliasT)->E2_BAIXA))
        oItem["E2_VALOR"]   := (cAliasT)->E2_VALOR
        oItem["E2_SALDO"]   := (cAliasT)->E2_SALDO
        oItem["E2_DESCONT"] := (cAliasT)->E2_DESCONT
        oItem["E2_JUROS"]   := (cAliasT)->E2_JUROS
        oItem["E2_MULTA"]   := (cAliasT)->E2_MULTA
        oItem["IMPOSTOS"]   := (cAliasT)->E2_TOTIMP
        AAdd(aBaixas, oItem)

        SE2->(dbGoto((cAliasT)->SE2REC))
        RecLock("SE2", .F.)
            SE2->E2_XBXDRM := Date()
        SE2->(MsUnlock())

        (cAliasT)->(DbSkip())
    EndDo

    (cAliasT)->(DbCloseArea())

    oJSON["BAIXASPAGAR"] := aBaixas

    ::SetResponse(oJSON:ToJSON())

Return(.T.)

/*/{Protheus.doc} GETCLVALOR
    Retorna as Classes de Valor (CTH) ativas e analiticas (CTH_BLOQ <> '1' e CTH_CLASSE = '2'). Somente leitura.
    @author Pedro Henrique
    @since 02/12/2026
    @linkapi http://ip_server:port/rest/CAOARM/getclvalor
/*/
WSMETHOD GET GETCLVALOR WSRECEIVE NULLPARAM WSSERVICE CAOARM

    Local cSQL     := ""
    Local cAliasT  := GetNextAlias()
    Local aClasses := {}
    Local oJSON    := JSONObject():New()
    Local oItem

    ::SetContentType("application/json")

    cSQL := "SELECT CTH_CLVL,"
    cSQL += "       CTH_DESC01,"
    cSQL += "       CTH_BLOQ "
    cSQL += "FROM " + RetSQLName("CTH")
    cSQL += " WHERE CTH_FILIAL = '" + FWxFilial("CTH") + "' "
    cSQL += "   AND CTH_BLOQ <> '1' "
    cSQL += "   AND CTH_CLASSE = '2' "
    cSQL += "   AND D_E_L_E_T_ = ' ' "
    cSQL += " ORDER BY CTH_CLVL"

    cSQL := ChangeQuery(cSQL)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSQL),cAliasT,.F.,.T.)

    While (cAliasT)->(!Eof())

        oItem := JSONObject():New()
        oItem["CTH_CLVL"]   := AllTrim((cAliasT)->CTH_CLVL)
        oItem["CTH_DESC01"] := AllTrim(EncodeUTF8((cAliasT)->CTH_DESC01))
        oItem["CTH_BLOQ"]   := (cAliasT)->CTH_BLOQ
        AAdd(aClasses, oItem)

        (cAliasT)->(DbSkip())

    EndDo

    (cAliasT)->(DbCloseArea())

    oJSON["CLASSEVALOR"] := aClasses
    ::SetResponse(oJSON:ToJSON())

Return(.T.)

/*/{Protheus.doc} GETITCTB
    Retorna os Itens Contabeis (CTD) ativos e analiticos (CTD_BLOQ <> '1' e CTD_CLASSE = '2'). Somente leitura.
    @author Pedro Henrique
    @since 02/12/2026
    @linkapi http://ip_server:port/rest/CAOARM/getitctb
/*/
WSMETHOD GET GETITCTB WSRECEIVE NULLPARAM WSSERVICE CAOARM

    Local cSQL     := ""
    Local cAliasT  := GetNextAlias()
    Local aItens   := {}
    Local oJSON    := JSONObject():New()
    Local oItem

    ::SetContentType("application/json")

    cSQL := "SELECT CTD_ITEM,"
    cSQL += "       CTD_DESC01,"
    cSQL += "       CTD_BLOQ "
    cSQL += "FROM " + RetSQLName("CTD")
    cSQL += " WHERE CTD_FILIAL = '" + FWxFilial("CTD") + "' "
    cSQL += "   AND CTD_BLOQ <> '1' "
    cSQL += "   AND CTD_CLASSE = '2' "
    cSQL += "   AND D_E_L_E_T_ = ' ' "
    cSQL += " ORDER BY CTD_ITEM"

    cSQL := ChangeQuery(cSQL)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSQL),cAliasT,.F.,.T.)

    While (cAliasT)->(!Eof())

        oItem := JSONObject():New()
        oItem["CTD_ITEM"]   := AllTrim((cAliasT)->CTD_ITEM)
        oItem["CTD_DESC01"] := AllTrim(EncodeUTF8((cAliasT)->CTD_DESC01))
        oItem["CTD_BLOQ"]   := (cAliasT)->CTD_BLOQ
        AAdd(aItens, oItem)

        (cAliasT)->(DbSkip())

    EndDo

    (cAliasT)->(DbCloseArea())

    oJSON["ITEMCONTABIL"] := aItens
    ::SetResponse(oJSON:ToJSON())

Return(.T.)

/*/{Protheus.doc} RECSE1
    Grava Títulos a Receber na tabela Muro (P90) e processa a FINA040.
    @author Denis Rodrigues
    @since 19/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/RECSE1
/*/
WSMETHOD POST RECSE1 WSRECEIVE NULLPARAM WSSERVICE CAOARM

    Local nI        := 0
    Local cBody     := ::GetContent()
    Local cValCmp   := ""
    Local cIdPart   := ""
    Local cMsgRet   := ""
    Local cStatus   := ""
    Local cSeek     := ""
    Local cChavSE1  := ""
    Local cAliasP90 := ""
    Local cQuery    := ""
    Local cClVl     := ""
    Local cItemCta  := ""
    Local cCCusto   := ""
    Local lOK	    := .T.
    Local aTitJson  := {}
    Local aRetorno  := {}
    Local aTitSE1   := {}
    Local aLogMuro  := {}
    Local aRetTit   := {}
    Local oJSON     := JSONObject():New()
    Local oResponse := JSONObject():New()
    Local oRetItem

    ::SetContentType("application/json")

    // Valida estrutura inicial
    If oJSON:FromJSON(cBody) != Nil

        SetRestFault(400, "Corpo da requisicao invalido ou Json mal formatado.")
        cMsgRet := "Corpo da requisicao invalido ou Json mal formatado."
        lOK := .F.

        //========= Dados da Tabela Muro=================================================================================================//
        AAdd(aLogMuro,FWUUIDV4()) //01-P90_ID
        AAdd(aLogMuro,"")         //02-P90_IDPART - Tag[IDPART]
        AAdd(aLogMuro,"")         //03-P90_OPERAC - Tag[OPERACAO]
        AAdd(aLogMuro,"9")        //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
        AAdd(aLogMuro,Date())     //05-P90_DATREC
        AAdd(aLogMuro,Time())     //06-P90_HORREC
        AAdd(aLogMuro,cMsgRet)    //07-P90_LOGREC - Validações de entrada (Mensagens)
        AAdd(aLogMuro,"9")        //08-P90_STAPRC - Sucesso = 1, Falha = 9
        AAdd(aLogMuro,CToD("//")) //09-P90_DATPRC - Data fim do processamento
        AAdd(aLogMuro,"")         //10-P90_HORPRC - Hora fim do processamento
        AAdd(aLogMuro,"")         //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
        AAdd(aLogMuro,"")         //12-P90_FILORI - Tag[E1_FILORIG]
        AAdd(aLogMuro,"")         //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
        AAdd(aLogMuro,cBody)      //14-P90_JSON - Body enviado pelo RM
        AAdd(aLogMuro,"")         //15-P90_E1FIL - E1_FILIAL
        AAdd(aLogMuro,"")         //16-P90_E1PREF - E1_PREFIXO
        AAdd(aLogMuro,"")         //17-P90_E1NUM - E1_NUM
        AAdd(aLogMuro,"")         //18-P90_E1PARC - E1_PARCELA
        AAdd(aLogMuro,"")         //19-P90_E1TIPO - E1_TIPO
        AAdd(aLogMuro,"")         //20-P90_E1CLIE - E1_CLIENTE
        AAdd(aLogMuro,"")         //21-P90_E1LOJA - E1_LOJA
        AAdd(aLogMuro,CToD("//")) //22-P90_E1EMIS - E1_EMISSAO
        AAdd(aLogMuro,CToD("//")) //23-P90_E1VENC - E1_VENCTO
        MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
        //========= Dados da Tabela Muro=================================================================================================//
    EndIf

    aTitJson := oJSON:GetJSONObject("TITULOS")

    If ValType(oJSON:GetJSONObject("TITULOS")) == "A"

        DbSelectArea("SA1")
        SA1->(DbSetOrder(1))//A1_FILIAL+A1_COD+A1_LOJA
        DbSelectArea("SED")
        SED->(DbSetOrder(1))//ED_FILIAL+ED_CODIGO
        DbSelectArea("CTH")
        CTH->(DbSetOrder(1))//CTH_FILIAL+CTH_CLVL
        DbSelectArea("CTD")
        CTD->(DbSetOrder(1))//CTD_FILIAL+CTD_ITEM
        DbSelectArea("CTT")
        CTT->(DbSetOrder(1))//CTT_FILIAL+CTT_CUSTO
        DbSelectArea("SE1")
        SE1->(DbSetOrder(1))//E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO

        For nI := 1 To Len(aTitJson)

            cStatus  := ""
            cMsgRet  := ""
            cSeek    := ""
            cClVl    := IIf(ValType(aTitJson[nI]:GetJSONObject("E1_CLVL"))    == "C", AllTrim(aTitJson[nI]:GetJSONObject("E1_CLVL")),    "")
            cItemCta := IIf(ValType(aTitJson[nI]:GetJSONObject("E1_ITEMCTA")) == "C", AllTrim(aTitJson[nI]:GetJSONObject("E1_ITEMCTA")), "")
            cCCusto  := IIf(ValType(aTitJson[nI]:GetJSONObject("E1_CCUSTO"))  == "C", AllTrim(aTitJson[nI]:GetJSONObject("E1_CCUSTO")),  "")
            lOK      := .T.
            aRetTit := {}
            aTitSE1 := {}
            aLogMuro:= {}
            oRetItem := JSONObject():New()

            //Valida os campos obrigatorios
            If Empty(aTitJson[nI]:GetJSONObject("IDPART"))    .Or. ValType(aTitJson[nI]:GetJSONObject("IDPART")) == "U"     .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("OPERACAO"))  .Or. ValType(aTitJson[nI]:GetJSONObject("OPERACAO")) == "U"   .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E1_FILORIG")).Or. ValType(aTitJson[nI]:GetJSONObject("E1_FILORIG")) == "U" .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E1_NUM"))    .Or. ValType(aTitJson[nI]:GetJSONObject("E1_NUM")) == "U"     .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E1_PREFIXO")).Or. ValType(aTitJson[nI]:GetJSONObject("E1_PREFIXO")) == "U" .Or. ;
               ValType(aTitJson[nI]:GetJSONObject("E1_PARCELA")) == "U" .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E1_TIPO"))   .Or. ValType(aTitJson[nI]:GetJSONObject("E1_TIPO")) == "U"

                cValCmp := "IDPART | OPERACAO | E1_FILORIG | E1_NUM | E1_PREFIXO | E1_PARCELA | E1_TIPO"
                cIdPart := ""
                cMsgRet := "Tag(s) obrigatoria(s) no JSON, nao enviadas. " + cValCmp
                cStatus := "9"
                lOK := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro:= {}
                AAdd(aLogMuro,FWUUIDV4()) //01-P90_ID
                AAdd(aLogMuro,"")         //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,"")         //03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")        //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())     //05-P90_DATREC
                AAdd(aLogMuro,Time())     //06-P90_HORREC
                AAdd(aLogMuro,cMsgRet)    //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")        //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//")) //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")         //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")         //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,"")         //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,"")         //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)      //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,"")         //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,"")         //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,"")         //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,"")         //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,"")         //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,"")         //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,"")         //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD("//")) //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD("//")) //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida a Operação SE1
            If !CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")) $ "3|4|5"

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "Permitido apenas as operacoes '3' (incluir), '4' (alterar) e '5' (excluir). Foi informado "
                cMsgRet += CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO"))
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE1 := FwXFilial("SE1")
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])

                AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Validação da Filial de Origem
            If !W01VALFIL(aTitJson[nI]:GetJSONObject("E1_FILORIG"))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "Filial de origem informada no campo 'E1_FILORIG', nao existe no sistema. (" + aTitJson[nI]:GetJSONObject("E1_FILORIG") + ")"
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE1 := FwXFilial("SE1")
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida o cliente
            If !(SA1->(DbSeek(FwXFilial("SA1") + aTitJson[nI]:GetJSONObject("E1_CLIENTE") + aTitJson[nI]:GetJSONObject("E1_LOJA"))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "O cliente informado nao existe no cadastro. "
                cMsgRet += "(" + aTitJson[nI]:GetJSONObject("E1_CLIENTE") + "-" + aTitJson[nI]:GetJSONObject("E1_LOJA") + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE1 := FwXFilial("SE1")
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida a natureza
            If !(SED->(DbSeek(FwXFilial("SED") + aTitJson[nI]:GetJSONObject("E1_NATUREZ"))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "A natureza informada nao existe no cadastro. "
                cMsgRet += "(" + aTitJson[nI]:GetJSONObject("E1_NATUREZ") + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE1 := FwXFilial("SE1")
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida a classe de valor (opcional)
            If !Empty(cClVl) .And. !(CTH->(DbSeek(FwXFilial("CTH") + PadR(cClVl, TamSX3("E1_CLVL")[01]))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "A classe de valor informada nao existe no cadastro. "
                cMsgRet += "(" + cClVl + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE1 := FwXFilial("SE1")
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida o item contabil (opcional)
            If !Empty(cItemCta) .And. !(CTD->(DbSeek(FwXFilial("CTD") + PadR(cItemCta, TamSX3("E1_ITEMCTA")[01]))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "O item contabil informado nao existe no cadastro. "
                cMsgRet += "(" + cItemCta + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE1 := FwXFilial("SE1")
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida o centro de custo (opcional)
            If !Empty(cCCusto) .And. !(CTT->(DbSeek(FwXFilial("CTT") + PadR(cCCusto, TamSX3("E1_CCUSTO")[01]))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "O centro de custo informado nao existe no cadastro. "
                cMsgRet += "(" + cCCusto + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE1 := FwXFilial("SE1")
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            cIdPart := AllTrim(aTitJson[nI]:GetJSONObject("IDPART"))

            //Valida duplicidade de IDPART na tabela Muro (MIT044 - Item D)
            If aTitJson[nI]:GetJSONObject("OPERACAO") == 3 .And. lOK

                cAliasP90 := GetNextAlias()
                cQuery := "SELECT COUNT(*) AS EXISTE "
                cQuery += "FROM " + RetSqlName("P90") + " P90 "
                cQuery += "WHERE P90.P90_IDPART = '" + StrTran(cIdPart, "'", "''") + "' "
                cQuery += "  AND P90.P90_OPERAC = '3' "
                cQuery += "  AND P90.P90_STAPRC = '1' "
                cQuery += "  AND P90.D_E_L_E_T_ = ' ' "

                cQuery := ChangeQuery(cQuery)
                dbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasP90, .F., .T.)

                If (cAliasP90)->EXISTE > 0

                    cMsgRet := "Duplicidade de IDPART detectada. O IDPART informado ja foi processado com sucesso anteriormente. "
                    cMsgRet += "(" + cIdPart + ") "
                    cStatus := "9"
                    lOk := .F.

                    //========= Dados da Tabela Muro=========//
                    aLogMuro := {}
                    cChavSE1 := FwXFilial("SE1")
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                    AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                    AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART
                    AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC
                    AAdd(aLogMuro,"9")                                                 //04-P90_STAREC
                    AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                    AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                    AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC
                    AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC
                    AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC
                    AAdd(aLogMuro,"")                                                  //10-P90_HORPRC
                    AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI
                    AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET
                    AAdd(aLogMuro,cBody)                                               //14-P90_JSON
                    AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC
                    MUROLOG(aLogMuro,"SE1")
                    //========= Dados da Tabela Muro=========//
                EndIf
                (cAliasP90)->(DbCloseArea())
            EndIf

            //Valida a existência do Titulo SE1 na inclusão
            If aTitJson[nI]:GetJSONObject("OPERACAO") == 3 .And. lOK

                cSeek := FwXFilial("SE1")
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])

                If SE1->(DbSeek(cSeek))

                    cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                    cMsgRet := "O Titulo informado ja foi cadastrado no Contas a Receber. "
                    cMsgRet += "(" + aTitJson[nI]:GetJSONObject("E1_NUM") + ") "
                    cStatus := "9"
                    lOk     := .F.

                    //========= Dados da Tabela Muro=================================================================================================//
                    aLogMuro := {}
                    cChavSE1 := FwXFilial("SE1")
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                    AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                    AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                    AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                    AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                    AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                    AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                    AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                    AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                    AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                    AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                    AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                    AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                    AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                    AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                    MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                    //========= Dados da Tabela Muro=================================================================================================//
                EndIf
            EndIf

            //Valida a existência do Titulo SE1 na alteração ou exclusão
            If aTitJson[nI]:GetJSONObject("OPERACAO") == 4 .Or. aTitJson[nI]:GetJSONObject("OPERACAO") == 5

                cSeek := FwXFilial("SE1")
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])

                If !(SE1->(DbSeek(cSeek)))

                    cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                    cMsgRet := "O Titulo informado nao existe. "
                    cMsgRet += "(" + aTitJson[nI]:GetJSONObject("E1_NUM") + ") "
                    cStatus := "9"
                    lOk     := .F.

                    //========= Dados da Tabela Muro=================================================================================================//
                    aLogMuro := {}
                    cChavSE1 := FwXFilial("SE1")
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                    cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                    AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                    AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                    AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                    AAdd(aLogMuro,"9")                                                 //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                    AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                    AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                    AAdd(aLogMuro,cMsgRet)                                             //07-P90_LOGREC - Validações de entrada (Mensagens)
                    AAdd(aLogMuro,"9")                                                 //08-P90_STAPRC - Sucesso = 1, Falha = 9
                    AAdd(aLogMuro,CToD("//"))                                          //09-P90_DATPRC - Data fim do processamento
                    AAdd(aLogMuro,"")                                                  //10-P90_HORPRC - Hora fim do processamento
                    AAdd(aLogMuro,"")                                                  //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                    AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                    AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                    AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                    MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                    //========= Dados da Tabela Muro=================================================================================================//
                EndIf
            EndIf

            If !lOK
                oRetItem["IDPART"]  := cIdPart
                oRetItem["Status"]  := cStatus
                oRetItem["Mensagem"]:= cMsgRet
                oRetItem["IDRET"]   := ""
                AAdd(aRetorno, oRetItem)
            Else
                AAdd(aTitSE1, {"IDPART"    ,aTitJson[nI]:GetJSONObject("IDPART")                                       , Nil})
                AAdd(aTitSE1, {"OPERACAO"  ,aTitJson[nI]:GetJSONObject("OPERACAO")                                     , Nil})
                AAdd(aTitSE1, {"E1_PREFIXO",PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])  , Nil})
                AAdd(aTitSE1, {"E1_NUM"    ,PadR(aTitJson[nI]:GetJSONObject("E1_NUM"),TamSX3("E1_NUM")[01])          , Nil})
                AAdd(aTitSE1, {"E1_PARCELA",PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])  , Nil})
                AAdd(aTitSE1, {"E1_TIPO"   ,PadR(aTitJson[nI]:GetJSONObject("E1_TIPO"),TamSX3("E1_TIPO")[01])         , Nil})
                AAdd(aTitSE1, {"E1_FILORIG",aTitJson[nI]:GetJSONObject("E1_FILORIG")                                   , Nil})
                AAdd(aTitSE1, {"E1_XDEPTO" ,aTitJson[nI]:GetJSONObject("E1_XDEPTO") , Nil})
                AAdd(aTitSE1, {"E1_XFINAL" ,aTitJson[nI]:GetJSONObject("E1_XFINAL") , Nil})
                AAdd(aTitSE1, {"E1_XTPSAP" ,aTitJson[nI]:GetJSONObject("E1_XTPSAP") , Nil})
                AAdd(aTitSE1, {"E1_CLIENTE",aTitJson[nI]:GetJSONObject("E1_CLIENTE")                                   , Nil})
                AAdd(aTitSE1, {"E1_LOJA"   ,aTitJson[nI]:GetJSONObject("E1_LOJA")                                      , Nil})
                AAdd(aTitSE1, {"E1_NATUREZ",aTitJson[nI]:GetJSONObject("E1_NATUREZ")                                   , Nil})
                AAdd(aTitSE1, {"E1_EMISSAO",CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO"))                           , Nil})
                AAdd(aTitSE1, {"E1_VENCTO" ,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO"))                            , Nil})
                AAdd(aTitSE1, {"E1_VENCREA",CToD(aTitJson[nI]:GetJSONObject("E1_VENCREA"))                           , Nil})
                AAdd(aTitSE1, {"E1_VALOR"  ,aTitJson[nI]:GetJSONObject("E1_VALOR")                                     , Nil})
                AAdd(aTitSE1, {"E1_VENCORI",CToD(aTitJson[nI]:GetJSONObject("E1_VENCORI"))                           , Nil})
                AAdd(aTitSE1, {"E1_HIST"   ,SubStr(aTitJson[nI]:GetJSONObject("E1_HIST"),1,TamSX3("E1_HIST")[01])    , Nil})
                If !Empty(cClVl)
                    AAdd(aTitSE1, {"E1_CLVL"   ,PadR(cClVl   ,TamSX3("E1_CLVL")[01])   , Nil})
                EndIf
                If !Empty(cItemCta)
                    AAdd(aTitSE1, {"E1_ITEMCTA",PadR(cItemCta,TamSX3("E1_ITEMCTA")[01]), Nil})
                EndIf
                If !Empty(cCCusto)
                    AAdd(aTitSE1, {"E1_CCUSTO" ,PadR(cCCusto ,TamSX3("E1_CCUSTO")[01]) , Nil})
                EndIf

                ConOut(VarINfo("a",aTitSE1))

                aRetTit := W01GERTIT(aTitSE1,"SE1",aTitJson[nI]:GetJSONObject("OPERACAO"))//Função para gerar o titulo no Contas a Receber

                cStatus := IIf(aRetTit[1], "1", "9")
                cMsgRet := aRetTit[2]

                oRetItem["IDPART"]  := cIdPart
                oRetItem["Status"]  := cStatus

                If aRetTit[1]//Sucesso
                    oRetItem["Mensagem"]:= cMsgRet
                    oRetItem["IDRET"] := aRetTit[3]
                Else//Falha
                    oRetItem["Mensagem"]:= cMsgRet + " " + aRetTit[3]
                    oRetItem["IDRET"] := ""
                EndIf
                AAdd(aRetorno, oRetItem)

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE1 := FwXFilial("SE1")
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PREFIXO"),TamSX3("E1_PREFIXO")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_NUM")    ,TamSX3("E1_NUM")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_PARCELA"),TamSX3("E1_PARCELA")[01])
                cChavSE1 += PadR(aTitJson[nI]:GetJSONObject("E1_TIPO")   ,TamSX3("E1_TIPO")[01])
                AAdd(aLogMuro,FWUUIDV4())                                          //01-P90_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P90_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P90_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"")                                                  //04-P90_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P90_DATREC
                AAdd(aLogMuro,Time())                                              //06-P90_HORREC
                AAdd(aLogMuro,"")                                                  //07-P90_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,cStatus)                                             //08-P90_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,Date())                                              //09-P90_DATPRC - Data fim do processamento
                AAdd(aLogMuro,Time())                                              //10-P90_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,cMsgRet)                                             //11-P90_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_FILORIG"))            //12-P90_FILORI - Tag[E1_FILORIG]
                AAdd(aLogMuro,cChavSE1)                                            //13-P90_IDRET - Chave única SE1 (E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
                AAdd(aLogMuro,cBody)                                               //14-P90_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE1"))                                      //15-P90_E1FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PREFIXO"))            //16-P90_E1PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_NUM"))                //17-P90_E1NUM - E1_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_PARCELA"))            //18-P90_E1PARC - E1_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_TIPO"))               //19-P90_E1TIPO - E1_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_CLIENTE"))            //20-P90_E1CLIE - E1_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E1_LOJA"))               //21-P90_E1LOJA - E1_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_EMISSAO")))    //22-P90_E1EMIS - E1_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E1_VENCTO")))     //23-P90_E1VENC - E1_VENCTO
                MUROLOG(aLogMuro,"SE1")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf
        Next nI
    EndIf

    oResponse["RETORNO"] := aRetorno
    ::SetResponse(oResponse:ToJSON())

Return(.T.)

/*/{Protheus.doc} PAGSE2
    Grava Títulos a Pagar na tabela Muro (P91) e processa a FINA050 (MsExecAuto).
    @author Denis Rodrigues
    @since 20/08/2026
    @linkapi http://ip_server:port/rest/CAOARM/PAGSE2
/*/
WSMETHOD POST PAGSE2 WSRECEIVE NULLPARAM WSSERVICE CAOARM

    GeraPagar(::GetContent(), Self)

Return .T.

/*/{Protheus.doc} GeraPagar
Rotina que valida e gera título a pagar.
A lógica dessa rotina estava no método WS Rest PAGSE2 e foi transferida para essa função visando poder ser executada também via POC.

Originalmente criada pelo DEV Denis Rodrigues.

@type   Static Function
@author Rafael Riego
@since  18/09/2026
@param  cBody, character, json a ser executado
@param  oSelf, object, objeto self usado no método Rest
@return object, objeto JSON contendo todos os retornos (1-N títulos)
/*/
Static Function GeraPagar(cBody As Character, oSelf As Object) As Object

    Local nI        := 0
    Local cValCmp   := ""
    Local cIdPart   := ""
    Local cMsgRet   := ""
    Local cStatus   := ""
    Local cSeek     := ""
    Local cChavSE2  := ""
    Local cAliasP91 := ""
    Local cQuery    := ""
    Local cClVl     := ""
    Local cItemCta  := ""
    Local cCCusto   := ""
    Local lOK	    := .T.
    Local aTitJson  := {}
    Local aRetorno  := {}
    Local aTitSE2   := {}
    Local aLogMuro  := {}
    Local aRetTit   := {}
    Local oJSON     := JSONObject():New()
    Local oResponse := JSONObject():New()
    Local oRetItem
    //Caso a função não seja U_POCSE2 (POC para testes) considera como REST
    Local lRest     := !(FwIsInCallStack("U_POCSE2"))

    Default oSelf   := Nil

    If lRest .And. oSelf != Nil
        oSelf:SetContentType("application/json")
    EndIf

    // Valida estrutura inicial
    If oJSON:FromJSON(cBody) != Nil
        If lRest
            SetRestFault(400, "Corpo da requisicao invalido ou Json mal formatado.")
        EndIf

        cMsgRet := "Corpo da requisicao invalido ou Json mal formatado."
        lOK := .F.

        //========= Dados da Tabela Muro=================================================================================================//
        AAdd(aLogMuro,FWUUIDV4()) //01-P91_ID
        AAdd(aLogMuro,"")         //02-P91_IDPART - Tag[IDPART]
        AAdd(aLogMuro,"")         //03-P91_OPERAC - Tag[OPERACAO]
        AAdd(aLogMuro,"9")        //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
        AAdd(aLogMuro,Date())     //05-P91_DATREC
        AAdd(aLogMuro,Time())     //06-P91_HORREC
        AAdd(aLogMuro,cMsgRet)    //07-P91_LOGREC - Validações de entrada (Mensagens)
        AAdd(aLogMuro,"9")        //08-P91_STAPRC - Sucesso = 1, Falha = 9
        AAdd(aLogMuro,CToD("//")) //09-P91_DATPRC - Data fim do processamento
        AAdd(aLogMuro,"")         //10-P91_HORPRC - Hora fim do processamento
        AAdd(aLogMuro,"")         //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
        AAdd(aLogMuro,"")         //12-P91_FILORI - Tag[E2_FILORI]
        AAdd(aLogMuro,"")         //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
        AAdd(aLogMuro,cBody)      //14-P91_JSON - Body enviado pelo RM
        AAdd(aLogMuro,"")         //15-P91_E2FIL - E2_FILIAL
        AAdd(aLogMuro,"")         //16-P91_E2PREF - E2_PREFIXO
        AAdd(aLogMuro,"")         //17-P91_E2NUM - E2_NUM
        AAdd(aLogMuro,"")         //18-P91_E2PARC - E2_PARCELA
        AAdd(aLogMuro,"")         //19-P91_E2TIPO - E2_TIPO
        AAdd(aLogMuro,"")         //20-P91_E2FORN - E2_CLIENTE
        AAdd(aLogMuro,"")         //21-P91_E2LOJA - E2_LOJA
        AAdd(aLogMuro,CToD("//")) //22-P91_E2EMIS - E2_EMISSAO
        AAdd(aLogMuro,CToD("//")) //23-P91_E2VENC - E2_VENCTO
        MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
        //========= Dados da Tabela Muro=================================================================================================//
    EndIf

    aTitJson := oJSON:GetJSONObject("TITULOS")

    If ValType(oJSON:GetJSONObject("TITULOS")) == "A"

        DbSelectArea("SA2")
        SA2->(DbSetOrder(1))//A2_FILIAL+A2_COD+A2_LOJA

        DbSelectArea("SED")
        SED->(DbSetOrder(1))//ED_FILIAL+ED_CODIGO

        DbSelectArea("CTH")
        CTH->(DbSetOrder(1))//CTH_FILIAL+CTH_CLVL

        DbSelectArea("CTD")
        CTD->(DbSetOrder(1))//CTD_FILIAL+CTD_ITEM

        DbSelectArea("CTT")
        CTT->(DbSetOrder(1))//CTT_FILIAL+CTT_CUSTO

        DbSelectArea("SE2")
        SE2->(DbSetOrder(1))//E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA

        For nI := 1 To Len(aTitJson)

            cIdPart  := ""
            cStatus  := ""
            cMsgRet  := ""
            cSeek    := ""
            cClVl    := IIf(ValType(aTitJson[nI]:GetJSONObject("E2_CLVL"))    == "C", AllTrim(aTitJson[nI]:GetJSONObject("E2_CLVL")),    "")
            cItemCta := IIf(ValType(aTitJson[nI]:GetJSONObject("E2_ITEMCTA")) == "C", AllTrim(aTitJson[nI]:GetJSONObject("E2_ITEMCTA")), "")
            cCCusto  := IIf(ValType(aTitJson[nI]:GetJSONObject("E2_CCUSTO"))  == "C", AllTrim(aTitJson[nI]:GetJSONObject("E2_CCUSTO")),  "")
            lOK      := .T.
            aRetTit := {}
            aTitSE2 := {}
            aLogMuro:= {}
            oRetItem := JSONObject():New()

            //Valida os campos obrigatorios
            If Empty(aTitJson[nI]:GetJSONObject("IDPART"))    .Or. ValType(aTitJson[nI]:GetJSONObject("IDPART")) == "U"     .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("OPERACAO"))  .Or. ValType(aTitJson[nI]:GetJSONObject("OPERACAO")) == "U"   .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E2_FILORIG")).Or. ValType(aTitJson[nI]:GetJSONObject("E2_FILORIG")) == "U" .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E2_NUM"))    .Or. ValType(aTitJson[nI]:GetJSONObject("E2_NUM")) == "U"     .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E2_PREFIXO")).Or. ValType(aTitJson[nI]:GetJSONObject("E2_PREFIXO")) == "U" .Or. ;
               ValType(aTitJson[nI]:GetJSONObject("E2_PARCELA")) == "U" .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E2_TIPO"))   .Or. ValType(aTitJson[nI]:GetJSONObject("E2_TIPO")) == "U"    .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E2_FORNECE")).Or. ValType(aTitJson[nI]:GetJSONObject("E2_FORNECE")) == "U" .Or. ;
               Empty(aTitJson[nI]:GetJSONObject("E2_LOJA"))   .Or. ValType(aTitJson[nI]:GetJSONObject("E2_LOJA")) == "U"

                cValCmp := "IDPART | OPERACAO | E2_FILORIG | E2_NUM | E2_PREFIXO | E2_PARCELA | E2_TIPO | E2_FORNECE | E2_LOJA"
                cIdPart := ""
                cMsgRet := "Tag(s) obrigatoria(s) no JSON, nao enviadas. " + cValCmp
                cStatus := "9"
                lOK := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                AAdd(aLogMuro,FWUUIDV4()) //01-P91_ID
                AAdd(aLogMuro,"")         //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,"")         //03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")        //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())     //05-P91_DATREC
                AAdd(aLogMuro,Time())     //06-P91_HORREC
                AAdd(aLogMuro,cMsgRet)    //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")        //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//")) //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")         //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")         //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,"")         //12-P91_FILORI - Tag[E2_FILORI]
                AAdd(aLogMuro,"")         //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)      //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,"")         //15-P91_E2FIL - E2_FILIAL
                AAdd(aLogMuro,"")         //16-P91_E2PREF - E2_PREFIXO
                AAdd(aLogMuro,"")         //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,"")         //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,"")         //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,"")         //20-P91_E2FORN - E2_CLIENTE
                AAdd(aLogMuro,"")         //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD("//")) //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD("//")) //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida a Operação SE2
            If !CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")) $ "3|4|5"

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "Permitido apenas as operacoes '3' (incluir), '4' (alterar) e '5' (excluir). Foi informado "
                cMsgRet += CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO"))
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE2 := FwXFilial("SE2")
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE2"))                                      //15-P91_E2FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_CLIENTE"))            //20-P91_E2FORN - E2_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Validação da Filial de Origem
            If !W01VALFIL(aTitJson[nI]:GetJSONObject("E2_FILORIG"))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "Filial de origem informada no campo 'E2_FILORIG', nao existe no sistema. (" + aTitJson[nI]:GetJSONObject("E2_FILORIG") + ")"
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE2 := FwXFilial("SE2")
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE2"))                                      //15-P91_E2FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_CLIENTE"))            //20-P91_E2FORN - E2_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida o Fornecedor
            If !(SA2->(DbSeek(FwXFilial("SA2") + aTitJson[nI]:GetJSONObject("E2_FORNECE") + aTitJson[nI]:GetJSONObject("E2_LOJA"))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "O forncedor informado nao existe no cadastro. "
                cMsgRet += "(" + aTitJson[nI]:GetJSONObject("E2_FORNECE") + "-" + aTitJson[nI]:GetJSONObject("E2_LOJA") + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE2 := FwXFilial("SE2")
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE2"))                                      //15-P91_E2FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_CLIENTE"))            //20-P91_E2FORN - E2_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida a natureza
            If !(SED->(DbSeek(FwXFilial("SED") + aTitJson[nI]:GetJSONObject("E2_NATUREZ"))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "A natureza informada nao existe no cadastro. "
                cMsgRet += "(" + aTitJson[nI]:GetJSONObject("E2_NATUREZ") + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE2 := FwXFilial("SE2")
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE2"))                                      //15-P91_E2FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_CLIENTE"))            //20-P91_E2FORN - E2_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida a classe de valor (opcional)
            If !Empty(cClVl) .And. !(CTH->(DbSeek(FwXFilial("CTH") + PadR(cClVl, TamSX3("E2_CLVL")[01]))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "A classe de valor informada nao existe no cadastro. "
                cMsgRet += "(" + cClVl + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE2 := FwXFilial("SE2")
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE2"))                                    //15-P91_E2FIL - E2_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E2_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FORNECE"))            //20-P91_E2FORN - E2_FORNECE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida o item contabil (opcional)
            If !Empty(cItemCta) .And. !(CTD->(DbSeek(FwXFilial("CTD") + PadR(cItemCta, TamSX3("E2_ITEMCTA")[01]))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "O item contabil informado nao existe no cadastro. "
                cMsgRet += "(" + cItemCta + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE2 := FwXFilial("SE2")
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE2"))                                    //15-P91_E2FIL - E2_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E2_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FORNECE"))            //20-P91_E2FORN - E2_FORNECE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida o centro de custo (opcional)
            If !Empty(cCCusto) .And. !(CTT->(DbSeek(FwXFilial("CTT") + PadR(cCCusto, TamSX3("E2_CCUSTO")[01]))))

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cMsgRet := "O centro de custo informado nao existe no cadastro. "
                cMsgRet += "(" + cCCusto + ") "
                cStatus := "9"
                lOk     := .F.

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE2 := FwXFilial("SE2")
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE2"))                                    //15-P91_E2FIL - E2_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E2_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FORNECE"))            //20-P91_E2FORN - E2_FORNECE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf

            //Valida duplicidade de IDPART na tabela Muro (MIT044 - Item D)
            If aTitJson[nI]:GetJSONObject("OPERACAO") == 3 .And. lOK

                cIdPart   := AllTrim(aTitJson[nI]:GetJSONObject("IDPART"))
                cAliasP91 := GetNextAlias()
                cQuery := "SELECT COUNT(*) AS EXISTE "
                cQuery += "FROM " + RetSqlName("P91") + " P91 "
                cQuery += "WHERE P91.P91_IDPART = '" + StrTran(cIdPart, "'", "''") + "' "
                cQuery += "  AND P91.P91_OPERAC = '3' "
                cQuery += "  AND P91.P91_STAPRC = '1' "
                cQuery += "  AND P91.D_E_L_E_T_ = ' ' "

                cQuery := ChangeQuery(cQuery)
                dbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasP91, .F., .T.)

                If (cAliasP91)->EXISTE > 0

                    cMsgRet := "Duplicidade de IDPART detectada. O IDPART informado ja foi processado com sucesso anteriormente. "
                    cMsgRet += "(" + cIdPart + ") "
                    cStatus := "9"
                    lOk     := .F.

                    //========= Dados da Tabela Muro=========//
                    aLogMuro := {}
                    cChavSE2 := FwXFilial("SE2")
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])
                    AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                    AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART
                    AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC
                    AAdd(aLogMuro,"9")                                                 //04-P91_STAREC
                    AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                    AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                    AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC
                    AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC
                    AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC
                    AAdd(aLogMuro,"")                                                  //10-P91_HORPRC
                    AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI
                    AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET
                    AAdd(aLogMuro,cBody)                                               //14-P91_JSON
                    AAdd(aLogMuro,FwXFilial("SE2"))                                    //15-P91_E2FIL
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FORNECE"))            //20-P91_E2FORN
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC
                    MUROLOG(aLogMuro,"SE2")
                    //========= Dados da Tabela Muro=========//
                EndIf
                (cAliasP91)->(DbCloseArea())
            EndIf

            //Valida a existência do Titulo SE2 na inclusão
            If aTitJson[nI]:GetJSONObject("OPERACAO") == 3 .And. lOK

                cSeek := FwXFilial("SE2")
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_FORNECE"),TamSX3("A2_COD")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_LOJA")   ,TamSX3("A2_LOJA")[01])

                If SE2->(DbSeek(cSeek))

                    cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                    cMsgRet := "O Titulo informado ja foi cadastrado no Contas a Pagar. "
                    cMsgRet += "(" + aTitJson[nI]:GetJSONObject("E2_NUM") + ") "
                    cStatus := "9"
                    lOk     := .F.

                    //========= Dados da Tabela Muro=================================================================================================//
                    aLogMuro := {}
                    cChavSE2 := FwXFilial("SE2")
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                    AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                    AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                    AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                    AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                    AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                    AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                    AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                    AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                    AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                    AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                    AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                    AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                    AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                    AAdd(aLogMuro,FwXFilial("SE2"))                                      //15-P91_E2FIL - E1_FILIAL
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E1_PREFIXO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_CLIENTE"))            //20-P91_E2FORN - E2_CLIENTE
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                    MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                    //========= Dados da Tabela Muro=================================================================================================//
                EndIf
            EndIf

            //Valida a existência do Titulo SE2 na alteração ou exclusão
            If aTitJson[nI]:GetJSONObject("OPERACAO") == 4 .Or. aTitJson[nI]:GetJSONObject("OPERACAO") == 5

                cSeek := FwXFilial("SE2")
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_FORNECE"),TamSX3("A2_COD")[01])
                cSeek += PadR(aTitJson[nI]:GetJSONObject("E2_LOJA")   ,TamSX3("A2_LOJA")[01])

                If !(SE2->(DbSeek(cSeek)))

                    cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                    cMsgRet := "O Titulo informado nao existe. "
                    cMsgRet += "(" + aTitJson[nI]:GetJSONObject("E2_NUM") + ") "
                    cStatus := "9"
                    lOk     := .F.

                    //========= Dados da Tabela Muro=================================================================================================//
                    aLogMuro := {}
                    cChavSE2 := FwXFilial("SE2")
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                    cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])

                    AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                    AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                    AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                    AAdd(aLogMuro,"9")                                                 //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                    AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                    AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                    AAdd(aLogMuro,cMsgRet)                                             //07-P91_LOGREC - Validações de entrada (Mensagens)
                    AAdd(aLogMuro,"9")                                                 //08-P91_STAPRC - Sucesso = 1, Falha = 9
                    AAdd(aLogMuro,CToD("//"))                                          //09-P91_DATPRC - Data fim do processamento
                    AAdd(aLogMuro,"")                                                  //10-P91_HORPRC - Hora fim do processamento
                    AAdd(aLogMuro,"")                                                  //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                    AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                    AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                    AAdd(aLogMuro,FwXFilial("SE2"))                                      //15-P91_E2FIL - E1_FILIAL
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E1_PREFIXO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_CLIENTE"))            //20-P91_E2FORN - E2_CLIENTE
                    AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                    AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                    MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                    //========= Dados da Tabela Muro=================================================================================================//
                EndIf
            EndIf

            If !lOK
                oRetItem["IDPART"]  := cIdPart
                oRetItem["Status"]  := cStatus
                oRetItem["Mensagem"]:= cMsgRet
                oRetItem["IDRET"]   := ""
                AAdd(aRetorno, oRetItem)
            Else
                AAdd(aTitSE2, {"IDPART"    ,aTitJson[nI]:GetJSONObject("IDPART")    , Nil})
                AAdd(aTitSE2, {"OPERACAO"  ,aTitJson[nI]:GetJSONObject("OPERACAO")  , Nil})
                AAdd(aTitSE2, {"E2_PREFIXO",aTitJson[nI]:GetJSONObject("E2_PREFIXO"), Nil})
                AAdd(aTitSE2, {"E2_PARCELA",aTitJson[nI]:GetJSONObject("E2_PARCELA"), Nil})
                AAdd(aTitSE2, {"E2_NUM"    ,aTitJson[nI]:GetJSONObject("E2_NUM")    , Nil})
                AAdd(aTitSE2, {"E2_TIPO"   ,aTitJson[nI]:GetJSONObject("E2_TIPO")   , Nil})
                AAdd(aTitSE2, {"E2_FILORIG",aTitJson[nI]:GetJSONObject("E2_FILORIG"), Nil})
                //AAdd(aTitSE2, {"E2_XDEPTO" ,aTitJson[nI]:GetJSONObject("E2_XDEPTO") , Nil})
                //AAdd(aTitSE2, {"E2_XFINAL" ,aTitJson[nI]:GetJSONObject("E2_XFINAL") , Nil})
                //AAdd(aTitSE2, {"E2_XTPSAP" ,aTitJson[nI]:GetJSONObject("E2_XTPSAP") , Nil})
                AAdd(aTitSE2, {"E2_FORNECE",aTitJson[nI]:GetJSONObject("E2_FORNECE"), Nil})
                AAdd(aTitSE2, {"E2_LOJA"   ,aTitJson[nI]:GetJSONObject("E2_LOJA")   , Nil})
                AAdd(aTitSE2, {"E2_NATUREZ",aTitJson[nI]:GetJSONObject("E2_NATUREZ"), Nil})
                AAdd(aTitSE2, {"E2_EMISSAO",CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")), Nil})
                AAdd(aTitSE2, {"E2_VENCTO" ,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")) , Nil})
                AAdd(aTitSE2, {"E2_VENCREA",CToD(aTitJson[nI]:GetJSONObject("E2_VENCREA")), Nil})
                AAdd(aTitSE2, {"E2_VALOR"  ,aTitJson[nI]:GetJSONObject("E2_VALOR")  , Nil})
                AAdd(aTitSE2, {"E2_VENCORI",CToD(aTitJson[nI]:GetJSONObject("E2_VENCORI")), Nil})
                AAdd(aTitSE2, {"E2_HIST"   ,SubStr(aTitJson[nI]:GetJSONObject("E2_HIST"),1,TamSX3("E2_HIST")[01]) , Nil})
                If !Empty(cClVl)
                    AAdd(aTitSE2, {"E2_CLVL"   ,PadR(cClVl   ,TamSX3("E2_CLVL")[01])   , Nil})
                EndIf
                If !Empty(cItemCta)
                    AAdd(aTitSE2, {"E2_ITEMCTA",PadR(cItemCta,TamSX3("E2_ITEMCTA")[01]), Nil})
                EndIf
                If !Empty(cCCusto)
                    AAdd(aTitSE2, {"E2_CCUSTO" ,PadR(cCCusto ,TamSX3("E2_CCUSTO")[01]) , Nil})
                EndIf

                ConOut(VarINfo("a",aTitSE2))

                aRetTit := W01GERTIT(aTitSE2,"SE2",aTitJson[nI]:GetJSONObject("OPERACAO"))//Função para gerar o titulo no Contas a Pagar

                cIdPart := aTitJson[nI]:GetJSONObject("IDPART")
                cStatus := IIf(aRetTit[1], "1", "9")
                cMsgRet := aRetTit[2]

                oRetItem["IDPART"]  := cIdPart
                oRetItem["Status"]  := cStatus

                If aRetTit[1]
                    oRetItem["Mensagem"]:= cMsgRet
                    oRetItem["IDRET"] := aRetTit[3]
                Else
                    oRetItem["Mensagem"]:= cMsgRet + " " + aRetTit[3]
                    oRetItem["IDRET"] := ""
                EndIf
                AAdd(aRetorno, oRetItem)

                //========= Dados da Tabela Muro=================================================================================================//
                aLogMuro := {}
                cChavSE2 := FwXFilial("SE2")
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PREFIXO"),TamSX3("E2_PREFIXO")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_NUM")    ,TamSX3("E2_NUM")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_PARCELA"),TamSX3("E2_PARCELA")[01])
                cChavSE2 += PadR(aTitJson[nI]:GetJSONObject("E2_TIPO")   ,TamSX3("E2_TIPO")[01])
                AAdd(aLogMuro,FWUUIDV4())                                          //01-P91_ID
                AAdd(aLogMuro,cIdPart)                                             //02-P91_IDPART - Tag[IDPART]
                AAdd(aLogMuro,CValToChar(aTitJson[nI]:GetJSONObject("OPERACAO")))//03-P91_OPERAC - Tag[OPERACAO]
                AAdd(aLogMuro,"")                                                  //04-P91_STAREC - Validações de entrada (Dado Válido = 1, Inválido = 9)
                AAdd(aLogMuro,Date())                                              //05-P91_DATREC
                AAdd(aLogMuro,Time())                                              //06-P91_HORREC
                AAdd(aLogMuro,"")                                                  //07-P91_LOGREC - Validações de entrada (Mensagens)
                AAdd(aLogMuro,cStatus)                                             //08-P91_STAPRC - Sucesso = 1, Falha = 9
                AAdd(aLogMuro,Date())                                              //09-P91_DATPRC - Data fim do processamento
                AAdd(aLogMuro,Time())                                              //10-P91_HORPRC - Hora fim do processamento
                AAdd(aLogMuro,cMsgRet)                                             //11-P91_LOGPRC - Resultado do processamento do dado (Mensagens)
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_FILORIG"))            //12-P91_FILORI - Tag[E2_FILORIG]
                AAdd(aLogMuro,cChavSE2)                                            //13-P91_IDRET - Chave única SE2 (E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)
                AAdd(aLogMuro,cBody)                                               //14-P91_JSON - Body enviado pelo RM
                AAdd(aLogMuro,FwXFilial("SE2"))                                      //15-P91_E2FIL - E1_FILIAL
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PREFIXO"))            //16-P91_E2PREF - E1_PREFIXO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_NUM"))                //17-P91_E2NUM - E2_NUM
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_PARCELA"))            //18-P91_E2PARC - E2_PARCELA
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_TIPO"))               //19-P91_E2TIPO - E2_TIPO
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_CLIENTE"))            //20-P91_E2FORN - E2_CLIENTE
                AAdd(aLogMuro,aTitJson[nI]:GetJSONObject("E2_LOJA"))               //21-P91_E2LOJA - E2_LOJA
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_EMISSAO")))    //22-P91_E2EMIS - E2_EMISSAO
                AAdd(aLogMuro,CToD(aTitJson[nI]:GetJSONObject("E2_VENCTO")))     //23-P91_E2VENC - E2_VENCTO
                MUROLOG(aLogMuro,"SE2")//Função para salvar o log na tabela Muro
                //========= Dados da Tabela Muro=================================================================================================//
            EndIf
            FwFreeArray(aLogMuro)
            FwFreeArray(aTitSE2)
        Next nI
    EndIf

    oResponse["RETORNO"] := aRetorno

    If lRest .And. oSelf != Nil
        oSelf:SetResponse(oResponse:ToJSON())
    EndIf

Return .T.

/*/{Protheus.doc} W01VALFIL
Função para validar a filial de Origem no sistema
@type   Static Function
@author Denis Rodrigues
@update Rafael Riego, refatoração da função
@since  19/08/2026
@param  cFilOrig, character, filial de origem a ser pesquisada.
@return logical, verdadeiro caso tenha sido encontrada
/*/
Static Function W01VALFIL(cFilOrig As Character) As Logical

    Local cQuery    As Character

    cQuery := " SELECT COUNT(1) EXISTE "
    cQuery += " FROM SYS_COMPANY SM0 "
    cQuery += " WHERE SM0.M0_CODFIL = ? "
	cQuery +=   " AND SM0.D_E_L_E_T_ = ? "

Return MpSysExecScalar(ChangeQuery(cQuery), "EXISTE", {cFilOrig, Space(1)}) > 0

/*/{Protheus.doc} W01GERTIT
    Função para gerar o titulo no Contas a Recebere Contas a Pagar via execauto
    @type  Static Function
    @author Denis Rodrigues
    @since 19/08/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example (examples)
    @see (links_or_references)
/*/
Static Function W01GERTIT(aTitFin,cTab,nOper)

    Local aRet    := {.T.,"",""}
    Local aMsg    := {}
    Local cError  := ""
    Local cTxtOpc1:= ""
    Local cTxtOpc2:= ""
    Local aTitAux := {}

    Private lMsErroAuto    := .F.
	Private lAutoErrNoFile := .T.

    Do Case
        Case nOper = 3
            cTxtOpc1 := "incluido"
            cTxtOpc2 := "incluir"

        Case nOper = 4
            cTxtOpc1 := "alterado"
            cTxtOpc2 := "alterar"

        Case nOper = 5
            cTxtOpc1 := "excluido"
            cTxtOpc2 := "excluir"
    EndCase

    ConOut(nOper)

    If cTab == "SE1"//ExecAuto Contas a Receber
        lMsErroAuto    := .F.
        lAutoErrNoFile := .T.
        aTitAux := FwVetByDic(aTitFin, "SE1")
        MSExecAuto({|x,y,z| Fina040(x,y,z)},aTitAux,nOper)

        If lMsErroAuto
            aMsg := GetAutoGRLog()
            aEval(aMsg,{|x| cError += x + CRLF })
            ConOut(cError)
            aRet := {.F.,"Erro ao " + cTxtOpc2 + " o Titulo a Receber.",cError}
        Else
            aRet := {.T.,"Titulo a Receber " + cTxtOpc1 + " com sucesso.",SE1->E1_FILIAL+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO}
        EndIf

    Else//SE2 - ExecAuto Contas a Pagar

        lMsErroAuto    := .F.
        lAutoErrNoFile := .T.
        aTitAux := FwVetByDic(aTitFin, "SE2")
        MsExecAuto({ |x,y,z| FINA050(x,y,z)}, aTitAux,,nOper)

        If lMsErroAuto
            aMsg := GetAutoGRLog()
            AEval(aMsg,{|x| cError += x + CRLF })
            ConOut(cError)
            aRet := {.F.,"Erro ao " + cTxtOpc2 + " o Titulo a Receber.",cError}
        Else
            aRet := {.T.,"Titulo a Pagar " + cTxtOpc1 + " com sucesso.",SE2->E2_FILIAL+SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO}
        EndIf
    EndIf

    FwFreeArray(aTitAux)

Return(aRet)

/*/{Protheus.doc} MUROLOG
    Rotina para salvar os dados na tabela muro de log P90 (SE1) e P91(SE2)
    @type  Static Function
    @author Denis Rodrigues
    @since 21/08/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example(examples)
    @see (links_or_references)
/*/
Static Function MUROLOG(aLog,cTab)

    If cTab == "SE1"
        Reclock("P90",.T.)
        P90->P90_ID	     := aLog[01]
        P90->P90_IDPART	 := aLog[02]
        P90->P90_OPERAC	 := aLog[03]
        P90->P90_STAREC	 := aLog[04]
        P90->P90_DATREC	 := aLog[05]
        P90->P90_HORREC	 := aLog[06]
        P90->P90_LOGREC	 := aLog[07]
        P90->P90_STAPRC	 := aLog[08]
        P90->P90_DATPRC	 := aLog[09]
        P90->P90_HORPRC	 := aLog[10]
        P90->P90_LOGPRC	 := aLog[11]
        P90->P90_FILORIG := aLog[12]
        P90->P90_IDRET	 := aLog[13]
        P90->P90_JSON	 := aLog[14]
        P90->P90_E1FIL	 := aLog[15]
        P90->P90_E1PREF	 := aLog[16]
        P90->P90_E1NUM	 := aLog[17]
        P90->P90_E1PARC	 := aLog[18]
        P90->P90_E1TIPO	 := aLog[19]
        P90->P90_E1CLIE  := aLog[20]
        P90->P90_E1LOJA  := aLog[21]
        P90->P90_E1EMIS	 := aLog[22]
        P90->P90_E1VENC	 := aLog[23]
        P90->(MsUnlock())
    Else//SE2
        Reclock("P91",.T.)
        P91->P91_ID	     := aLog[01]
        P91->P91_IDPART	 := aLog[02]
        P91->P91_OPERAC	 := aLog[03]
        P91->P91_STAREC	 := aLog[04]
        P91->P91_DATREC	 := aLog[05]
        P91->P91_HORREC	 := aLog[06]
        P91->P91_LOGREC	 := aLog[07]
        P91->P91_STAPRC	 := aLog[08]
        P91->P91_DATPRC	 := aLog[09]
        P91->P91_HORPRC	 := aLog[10]
        P91->P91_LOGPRC	 := aLog[11]
        P91->P91_FILORIG := aLog[12]
        P91->P91_IDRET	 := aLog[13]
        P91->P91_JSON	 := aLog[14]
        P91->P91_E2FIL	 := aLog[15]
        P91->P91_E2PREF	 := aLog[16]
        P91->P91_E2NUM	 := aLog[17]
        P91->P91_E2PARC	 := aLog[18]
        P91->P91_E2TIPO	 := aLog[19]
        P91->P91_E2FORN  := aLog[20]
        P91->P91_E2LOJA  := aLog[21]
        P91->P91_E2EMIS	 := aLog[22]
        P91->P91_E2VENC	 := aLog[23]
        P91->(MsUnlock())
    EndIf

Return
