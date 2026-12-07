#include "totvs.ch"
#include "topconn.ch"

/*/{Protheus.doc} ZPECR016
Gera o relatório de pedidos de venda e picking em planilha Excel.
@type user function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 08/12/2021
@return nil, A rotina não possui retorno
@history 23/11/2026, Filipe F S Nantes, Refatoração estrutural e otimização das consultas
/*/
User Function ZPECR016()
    Processa({|| Z16Run()}, "Gerando Relatório...")
Return Nil

/*/{Protheus.doc} Z16Run
Coordena a coleta dos parâmetros, a consulta e a exportação do relatório.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@return nil, A função não possui retorno
/*/
Static Function Z16Run()
    Local aArea      := GetArea()
    Local aParams    := {}
    Local aBind      := {}
    Local cAliasQry  := ""
    Local cSql       := ""

    If Z16Params(aParams)
        cSql      := Z16Sql(aParams, aBind)
        ProcRegua(4)
        IncProc("Consultando pedidos...")
        ConOut("[ZPECR016] " + Time() + " Inicio da abertura da consulta")
        cAliasQry := Z16Open(cSql, aBind)

        If !Empty(cAliasQry)
            Z16Export(cAliasQry)
            Z16Close(cAliasQry)
        EndIf
    EndIf

    RestArea(aArea)
Return Nil

/*/{Protheus.doc} Z16Params
Monta e exibe os 18 parâmetros funcionais do relatório.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param aParams, array, Array preenchido com as respostas informadas pelo usuário
@return logical, .T. quando os parâmetros forem confirmados
/*/
Static Function Z16Params(aParams)
    Local aPergs     := {}
    Local aMarca     := {"CHE", "HYU", "SBR", "CHA", "   "}
    Local aStatus    := {"NAO", "SIM"}
    Local cPedAw     := Space(20)
    Local cNota      := Space(9)
    Local cGrupo     := Space(4)
    Local cOrc       := Space(8)
    Local cCod       := Space(TamSx3("B1_COD")[1])
    Local cTpPed     := Space(3)
    Local cCnpj      := Space(14)
    Local dDataIni   := Date()
    Local dDataFim   := Date()

    aAdd(aPergs, {1, "Pedido AW",              cPedAw,   "@!",, "VS1AW",  ".T.", 60, .F.})
    aAdd(aPergs, {1, "Nota Fiscal",            cNota,    "@!",, "SF2",    ".T.", 20, .F.})
    aAdd(aPergs, {1, "Data Inicial",           dDataIni, "@D",, "",       "",    60, .T.})
    aAdd(aPergs, {1, "Data Final",             dDataFim, "@D",, "",       "",    60, .T.})
    aAdd(aPergs, {1, "Orçamento",              cOrc,     "@!",, "VS1ORC", ".T.", 20, .F.})
    aAdd(aPergs, {1, "Código",                 cCod,     "@!",, "SB1",    ".T.", 50, .F.})
    aAdd(aPergs, {2, "Marca",                  "Marca", aMarca, 30, "", .F.})
    aAdd(aPergs, {1, "Tipo Pedido",            cTpPed,   "@!",, "Z00",    ".T.", 20, .F.})
    aAdd(aPergs, {1, "Grupo",                  cGrupo,   "@!",, "SBM",    ".T.", 20, .F.})
    aAdd(aPergs, {2, "Impr Status Pedido",     "StatusC", aStatus, 30, "", .F.})
    aAdd(aPergs, {1, "CNPJ Cliente",           cCnpj,    "@!",, "CLICGC", ".T.", 90, .F.})
    aAdd(aPergs, {5, "EM ANALISE",             .T., 90, "", .F.})
    aAdd(aPergs, {5, "BLOQUEADO POR CRÉDITO", .T., 90, "", .F.})
    aAdd(aPergs, {5, "B.O.",                   .T., 90, "", .F.})
    aAdd(aPergs, {5, "FATURADO",               .T., 90, "", .F.})
    aAdd(aPergs, {5, "SEPARAÇÃO",              .T., 90, "", .F.})
    aAdd(aPergs, {5, "CANCELADO",              .T., 90, "", .F.})
    aAdd(aPergs, {5, "AG REPROCESS",           .T., 90, "", .F.})

Return ParamBox(aPergs, "Parâmetros p/ Relatório", aParams, , , , , , , , , , ,.T.)

/*/{Protheus.doc} Z16Columns
Retorna a definição das 32 colunas da planilha na ordem original.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@return array, Título, alinhamento e formato de cada coluna
/*/
Static Function Z16Columns()
    Local aColumns := {;
        {"Cnpj",             1, 1},;
        {"Nome Fantasia",    1, 1},;
        {"Estado",           1, 1},;
        {"Pedido Web",       1, 1},;
        {"Data Pedido",      1, 1},;
        {"Hora Pedido",      1, 1},;
        {"Marca",            1, 1},;
        {"Orcamento",        1, 1},;
        {"Data Orc",         1, 1},;
        {"Hora Orc",         1, 1},;
        {"Tipo Pedido",      1, 1},;
        {"Transporte",       1, 1},;
        {"Picking",          1, 1},;
        {"Data Pick",        1, 1},;
        {"Hora Pick",        1, 1},;
        {"Aglutina",         1, 1},;
        {"Nota Fiscal",      1, 1},;
        {"Serie",            1, 1},;
        {"Emissao",          1, 1},;
        {"Produto",          1, 1},;
        {"Descricao",        1, 1},;
        {"Linha",            1, 1},;
        {"Sub Linha",        1, 1},;
        {"Grupo",            1, 1},;
        {"Chassis",          1, 1},;
        {"Tes",              1, 1},;
        {"Valor",            3, 2},;
        {"Qtde Pedido",      3, 2},;
        {"Qtde Reservada",   3, 2},;
        {"Qtde Atendida",    3, 2},;
        {"Status Item",      1, 1},;
        {"Status Pedido",    1, 1}}
Return aColumns

/*/{Protheus.doc} Z16StatusWhere
Monta o filtro dos status selecionados respeitando a regra de cada legenda.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param aParams, array, Respostas dos parâmetros do relatório
@return character, Predicado SQL agrupado ou vazio
/*/
Static Function Z16StatusWhere(aParams)
    Local cRet := ""

    If aParams[12]
        cRet := Z16Or(cRet, "(B.VS1_STATUS = '0' AND B.VS1_XBO = ' ')")
    EndIf
    If aParams[13]
        cRet := Z16Or(cRet, "B.VS1_STATUS = '3'")
    EndIf
    If aParams[14]
        cRet := Z16Or(cRet, "(B.VS1_STATUS = '0' AND B.VS1_XBO = 'S')")
    EndIf
    If aParams[15]
        cRet := Z16Or(cRet, "B.VS1_STATUS = 'X'")
    EndIf
    If aParams[16]
        cRet := Z16Or(cRet, "B.VS1_STATUS IN ('4','F')")
    EndIf
    If aParams[17]
        cRet := Z16Or(cRet, "B.VS1_STATUS = 'C'")
    EndIf
    If aParams[18]
        cRet := Z16Or(cRet, "NOT ((B.VS1_STATUS = '0' AND B.VS1_XBO IN (' ','S')) OR B.VS1_STATUS IN ('3','4','F','X','C'))")
    EndIf

    If !Empty(cRet)
        cRet := " AND (" + cRet + ")"
    EndIf
Return cRet

/*/{Protheus.doc} Z16Or
Acrescenta uma condição a uma expressão SQL ligada por OR.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param cCurrent, character, Expressão já montada
@param cCondition, character, Nova condição
@return character, Expressão combinada
/*/
Static Function Z16Or(cCurrent, cCondition)
    If !Empty(cCurrent)
        cCurrent += " OR "
    EndIf
Return cCurrent + cCondition

/*/{Protheus.doc} Z16Sql
Monta a consulta única do relatório com filtros parametrizados.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param aParams, array, Respostas dos parâmetros do relatório
@param aBind, array, Lista de valores vinculados à consulta
@return character, Instrução SQL pronta para FWExecStatement
@table VS1, VS3, SB1, SB5, SA1, VX5, SF2, SD2
@obs O valor faturado e o status consolidado são resolvidos na consulta para evitar consultas por linha.
/*/
Static Function Z16Sql(aParams, aBind)
    Local cSql       := ""
    Local lStatus    := AllTrim(aParams[10]) == "SIM"

    cSql += "WITH BASE AS (" + CRLF
    cSql += " SELECT B.VS1_FILIAL, B.VS1_NUMORC, B.VS1_DATORC, B.VS1_XDESMB," + CRLF
    cSql += "        B.VS1_STATUS, B.VS1_XBO, B.VS1_XPVAW, B.VS1_XDTIMP," + CRLF
    cSql += "        B.VS1_XHSIMP, B.VS1_XMARCA, B.VS1_HORORC, B.VS1_XTPPED," + CRLF
    cSql += "        B.VS1_XTPTRA, B.VS1_XPICKI, B.VS1_XDTEPI, B.VS1_XHSPIC," + CRLF
    cSql += "        B.VS1_XAGLU, B.VS1_NUMNFI, B.VS1_SERNFI, B.VS1_CLIFAT," + CRLF
    cSql += "        B.VS1_LOJA, B.VS1_XCHASS" + CRLF
    cSql += "   FROM " + RetSqlName("VS1") + " B" + CRLF
    cSql += " WHERE B.VS1_FILIAL = " + Z16Bind(aBind, xFilial("VS1")) + CRLF
    cSql += "   AND B.D_E_L_E_T_ = ' '" + CRLF
    cSql += "   AND B.VS1_DATORC BETWEEN " + Z16Bind(aBind, DToS(aParams[3])) + " AND " + Z16Bind(aBind, DToS(aParams[4])) + CRLF

    If !Empty(aParams[1])
        cSql += "   AND B.VS1_XPVAW = " + Z16Bind(aBind, aParams[1]) + CRLF
    EndIf
    If !Empty(aParams[5])
        cSql += "   AND B.VS1_NUMORC = " + Z16Bind(aBind, aParams[5]) + CRLF
    EndIf
    If !Empty(aParams[7])
        cSql += "   AND B.VS1_XMARCA = " + Z16Bind(aBind, aParams[7]) + CRLF
    EndIf
    If !Empty(aParams[8])
        cSql += "   AND B.VS1_XTPPED = " + Z16Bind(aBind, aParams[8]) + CRLF
    EndIf

    cSql += Z16StatusWhere(aParams) + CRLF
    cSql += ")" + CRLF

    If lStatus
        cSql += ", KEYS AS (" + CRLF
        cSql += " SELECT DISTINCT B.VS1_FILIAL, B.VS1_XDESMB AS STATUS_KEY" + CRLF
        cSql += "   FROM BASE B WHERE B.VS1_XDESMB <> ' '" + CRLF
        cSql += "), VSTAT AS (" + CRLF
        cSql += " SELECT S.VS1_FILIAL, S.VS1_XDESMB AS STATUS_KEY," + CRLF
        cSql += "        MIN(CASE WHEN S.VS1_STATUS <> 'C' THEN S.VS1_STATUS END) AS MIN_ST," + CRLF
        cSql += "        MAX(CASE WHEN S.VS1_STATUS <> 'C' THEN S.VS1_STATUS END) AS MAX_ST," + CRLF
        cSql += "        MAX(S.VS1_XBO) KEEP (DENSE_RANK FIRST ORDER BY S.R_E_C_N_O_) AS INI_XBO," + CRLF
        cSql += "        MAX(S.VS1_STATUS) KEEP (DENSE_RANK FIRST ORDER BY S.R_E_C_N_O_) AS INI_STATUS" + CRLF
        cSql += " FROM " + RetSqlName("VS1") + " S" + CRLF
        cSql += " INNER JOIN KEYS K ON K.VS1_FILIAL = S.VS1_FILIAL AND K.STATUS_KEY = S.VS1_XDESMB" + CRLF
        cSql += " WHERE S.D_E_L_E_T_ = ' '" + CRLF
        cSql += " GROUP BY S.VS1_FILIAL, S.VS1_XDESMB" + CRLF
        cSql += ")" + CRLF
    EndIf

    cSql += "SELECT SA1.A1_CGC AS CNPJ," + CRLF
    cSql += "       SA1.A1_NREDUZ AS NOME_FANTASIA," + CRLF
    cSql += "       SA1.A1_EST AS UF," + CRLF
    cSql += "       B.VS1_XPVAW AS PED_WEB," + CRLF
    cSql += "       B.VS1_XDTIMP AS DATA_PED," + CRLF
    cSql += "       B.VS1_XHSIMP AS HORA_PED," + CRLF
    cSql += "       B.VS1_XMARCA AS MARCA," + CRLF
    cSql += "       B.VS1_NUMORC AS ORCAMENTO," + CRLF
    cSql += "       B.VS1_DATORC AS DATA_ORC," + CRLF
    cSql += "       SUBSTR(LPAD(B.VS1_HORORC,4,0),1,2)||':'||SUBSTR(LPAD(B.VS1_HORORC,4,0),3,2) AS HORA_ORC," + CRLF
    cSql += "       NVL(RTRIM(VX5A.VX5_DESCRI),'-') AS DESC_TP_PEDIDO," + CRLF
    cSql += "       NVL(RTRIM(VX5B.VX5_DESCRI),'-') AS MOD_TRANS," + CRLF
    cSql += "       B.VS1_XPICKI AS PICKING," + CRLF
    cSql += "       B.VS1_XDTEPI AS DATA_PICK," + CRLF
    cSql += "       B.VS1_XHSPIC AS HORA_PIC," + CRLF
    cSql += "       B.VS1_XAGLU AS AGLUTINA," + CRLF
    cSql += "       B.VS1_NUMNFI AS NOTA," + CRLF
    cSql += "       B.VS1_SERNFI AS SERIE," + CRLF
    cSql += "       SF2.F2_EMISSAO AS EMISSAO," + CRLF
    cSql += "       V3.VS3_CODITE AS PRODUTO," + CRLF
    cSql += "       TRIM(SB1.B1_DESC) AS DESCRI," + CRLF
    cSql += "       SB1.B1_TIPO AS LINHA," + CRLF
    cSql += "       NVL(SB5.B5_CODLIN,'-') AS SUBLINHA," + CRLF
    cSql += "       SB1.B1_GRUPO AS GRUPO," + CRLF
    cSql += "       B.VS1_XCHASS AS CHASSIS," + CRLF
    cSql += "       V3.VS3_CODTES AS TIPO_TES," + CRLF
    cSql += "       NVL((SELECT MAX(D2.D2_VALBRUT) KEEP (DENSE_RANK FIRST ORDER BY D2.R_E_C_N_O_)" + CRLF
    cSql += "              FROM " + RetSqlName("SD2") + " D2" + CRLF
    cSql += "             WHERE D2.D2_FILIAL = B.VS1_FILIAL AND D2.D2_DOC = B.VS1_NUMNFI" + CRLF
    cSql += "               AND D2.D2_SERIE = B.VS1_SERNFI AND D2.D2_CLIENTE = SF2.F2_CLIENTE" + CRLF
    cSql += "               AND D2.D2_LOJA = SF2.F2_LOJA AND D2.D2_COD = V3.VS3_CODITE" + CRLF
    cSql += "               AND D2.D2_TES = V3.VS3_CODTES AND D2.D2_EMISSAO = SF2.F2_EMISSAO" + CRLF
    cSql += "               AND D2.D2_QUANT = CASE WHEN B.VS1_STATUS = 'X' THEN V3.VS3_QTDITE ELSE 0 END" + CRLF
    cSql += "               AND D2.D_E_L_E_T_ = ' ')," + CRLF
    cSql += "           NVL(ROUND(V3.VS3_VALTOT+V3.VS3_VICMSB+V3.VS3_VALPIS+V3.VS3_VALCOF,2),0)) AS VALOR_ITEM," + CRLF
    cSql += "       NVL(V3.VS3_QTDITE,0) AS QTD_PED," + CRLF
    cSql += "       CASE WHEN B.VS1_STATUS IN ('4','F') THEN V3.VS3_QTDITE ELSE 0 END AS QTD_RES," + CRLF
    cSql += "       CASE WHEN B.VS1_STATUS = 'X' THEN V3.VS3_QTDITE ELSE 0 END AS QTD_ATEND," + CRLF
    cSql += "       CASE WHEN B.VS1_STATUS = '0' AND B.VS1_XBO = ' ' THEN 'EM ANALISE'" + CRLF
    cSql += "            WHEN B.VS1_STATUS = '3' THEN 'BLOQUEADO POR CRÉDITO'" + CRLF
    cSql += "            WHEN B.VS1_STATUS = '0' AND B.VS1_XBO = 'S' THEN 'B.O.'" + CRLF
    cSql += "            WHEN B.VS1_STATUS = 'X' THEN 'FATURADO'" + CRLF
    cSql += "            WHEN B.VS1_STATUS IN ('4','F') THEN 'SEPARAÇÃO'" + CRLF
    cSql += "            WHEN B.VS1_STATUS = 'C' THEN 'CANCELADO' ELSE 'AG.REPROC' END AS STATUS_ITEM," + CRLF

    If lStatus
        cSql += "       CASE WHEN B.VS1_XDESMB = ' ' THEN ' '" + CRLF
        cSql += "            WHEN VST.MIN_ST = '0' AND (VST.MAX_ST = '0' OR VST.MAX_ST IS NULL) AND VST.INI_XBO = ' ' THEN 'EM ANALISE'" + CRLF
        cSql += "            WHEN VST.MIN_ST <= '3' AND VST.MAX_ST = '3' THEN 'BLOQUEADO POR CRÉDITO'" + CRLF
        cSql += "            WHEN VST.MIN_ST = '0' AND (VST.MAX_ST = '0' OR VST.MAX_ST IS NULL) AND VST.INI_XBO = 'S' THEN 'B.O.'" + CRLF
        cSql += "            WHEN VST.MIN_ST IN ('4','F') AND VST.MAX_ST IN ('4','F') THEN 'SEPARAÇÃO TOTAL'" + CRLF
        cSql += "            WHEN VST.MIN_ST < '4' AND VST.MAX_ST IN ('4','F') THEN 'SEPARAÇÃO PARCIAL'" + CRLF
        cSql += "            WHEN VST.MIN_ST = 'X' AND VST.MAX_ST = 'X' THEN 'FATURADO TOTAL'" + CRLF
        cSql += "            WHEN VST.MIN_ST <> 'X' AND VST.MAX_ST = 'X' THEN 'FATURADO PARCIAL'" + CRLF
        cSql += "            WHEN VST.INI_STATUS = 'C' AND (VST.MIN_ST IS NULL OR VST.MIN_ST = 'C') THEN 'CANCELADO'" + CRLF
        cSql += "            ELSE 'AG.REPROC' END AS STATUS_PEDIDO" + CRLF
    Else
        cSql += "       ' ' AS STATUS_PEDIDO" + CRLF
    EndIf

    cSql += "  FROM BASE B" + CRLF
    cSql += " INNER JOIN " + RetSqlName("VS3") + " V3 ON V3.VS3_FILIAL = B.VS1_FILIAL AND V3.VS3_NUMORC = B.VS1_NUMORC AND V3.D_E_L_E_T_ = ' '" + CRLF
    cSql += "  LEFT JOIN " + RetSqlName("SB1") + " SB1 ON SB1.B1_FILIAL = " + Z16Bind(aBind, xFilial("SB1")) + " AND SB1.B1_COD = V3.VS3_CODITE AND SB1.D_E_L_E_T_ = ' '" + CRLF
    cSql += "  LEFT JOIN " + RetSqlName("SB5") + " SB5 ON SB5.B5_FILIAL = SB1.B1_FILIAL AND SB5.B5_COD = SB1.B1_COD AND SB5.D_E_L_E_T_ = ' '" + CRLF
    cSql += "  LEFT JOIN " + RetSqlName("SA1") + " SA1 ON SA1.A1_FILIAL = " + Z16Bind(aBind, xFilial("SA1")) + " AND SA1.A1_COD = B.VS1_CLIFAT AND SA1.A1_LOJA = B.VS1_LOJA AND SA1.D_E_L_E_T_ = ' '" + CRLF
    cSql += "  LEFT JOIN " + RetSqlName("VX5") + " VX5A ON VX5A.VX5_FILIAL = " + Z16Bind(aBind, xFilial("VX5")) + " AND VX5A.VX5_CHAVE = 'Z00' AND VX5A.VX5_CODIGO = B.VS1_XTPPED AND VX5A.D_E_L_E_T_ = ' '" + CRLF
    cSql += "  LEFT JOIN " + RetSqlName("VX5") + " VX5B ON VX5B.VX5_FILIAL = " + Z16Bind(aBind, xFilial("VX5")) + " AND VX5B.VX5_CHAVE = 'Z01' AND VX5B.VX5_CODIGO = B.VS1_XTPTRA AND VX5B.D_E_L_E_T_ = ' '" + CRLF
    cSql += "  LEFT JOIN " + RetSqlName("SF2") + " SF2 ON SF2.F2_FILIAL = B.VS1_FILIAL AND SF2.F2_DOC = B.VS1_NUMNFI AND SF2.F2_SERIE = B.VS1_SERNFI AND SF2.D_E_L_E_T_ = ' '" + CRLF

    If lStatus
        cSql += "  LEFT JOIN VSTAT VST ON VST.VS1_FILIAL = B.VS1_FILIAL AND VST.STATUS_KEY = B.VS1_XDESMB" + CRLF
    EndIf

    cSql += " WHERE 1 = 1" + CRLF
    If !Empty(aParams[2])
        cSql += "   AND SF2.F2_DOC = " + Z16Bind(aBind, aParams[2]) + CRLF
    EndIf
    If !Empty(aParams[6])
        cSql += "   AND V3.VS3_CODITE = " + Z16Bind(aBind, aParams[6]) + CRLF
    EndIf
    If !Empty(aParams[9])
        cSql += "   AND SB1.B1_GRUPO = " + Z16Bind(aBind, aParams[9]) + CRLF
    EndIf
    If !Empty(aParams[11])
        cSql += "   AND SA1.A1_CGC = " + Z16Bind(aBind, aParams[11]) + CRLF
    EndIf
    cSql += " ORDER BY B.VS1_NUMORC, B.VS1_DATORC" + CRLF
Return cSql

/*/{Protheus.doc} Z16Bind
Registra um valor de bind e retorna o marcador da consulta.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param aBind, array, Lista de valores vinculados
@param cValue, character, Valor do marcador
@return character, Marcador de parâmetro SQL
/*/
Static Function Z16Bind(aBind, cValue)
    aAdd(aBind, cValue)
Return "?"

/*/{Protheus.doc} Z16Open
Executa a consulta parametrizada e retorna o alias aberto.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param cSql, character, Instrução SQL parametrizada
@param aBind, array, Valores dos parâmetros na ordem dos marcadores
@return character, Alias da consulta aberta
/*/
Static Function Z16Open(cSql, aBind)
    Local oStmt      := FWExecStatement():New(cSql)
    Local cAliasQry  := ""
    Local nBind      := 0

    For nBind := 1 To Len(aBind)
        oStmt:SetString(nBind, aBind[nBind])
    Next nBind

    cAliasQry := oStmt:OpenAlias()
    oStmt:Destroy()
Return cAliasQry

/*/{Protheus.doc} Z16Export
Percorre o resultado e gera a planilha Excel sem novas consultas ao banco.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param cAliasQry, character, Alias com os dados do relatório
@return nil, A função não possui retorno
/*/
Static Function Z16Export(cAliasQry)
    Local oExcelXml  := Z16NewExcel()
    Local oExcel
    Local cSheet     := "Pedido Vendas"
    Local cTable     := " "
    Local cFile      := Z16File()
    Local nCurrent   := 0

    DbSelectArea(cAliasQry)
    IncProc("Lendo os pedidos e montando a planilha...")
    ConOut("[ZPECR016] " + Time() + " Inicio da leitura e montagem das linhas")

    While !(cAliasQry)->(EoF())
        nCurrent++
        oExcelXml:AddRow(cSheet, cTable, Z16Row(cAliasQry))
        (cAliasQry)->(DbSkip())
    EndDo

    IncProc("Gerando arquivo XML...")
    ConOut("[ZPECR016] " + Time() + " Inicio do XML; linhas=" + CValToChar(nCurrent))
    oExcelXml:Activate()
    oExcelXml:GetXMLFile(cFile)

    IncProc("Abrindo a planilha no Excel...")
    ConOut("[ZPECR016] " + Time() + " Inicio da abertura no Excel")
    oExcel := MsExcel():New()
    oExcel:WorkBooks:Open(cFile)
    oExcel:SetVisible(.T.)
    oExcel:Destroy()
    ConOut("[ZPECR016] " + Time() + " Fim da exportacao")
Return Nil

/*/{Protheus.doc} Z16NewExcel
Cria a planilha e inclui suas colunas na ordem definida.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@return object, Objeto FWMSExcel configurado
/*/
Static Function Z16NewExcel()
    Local oExcelXml  := FWMSExcel():New()
    Local aColumns   := Z16Columns()
    Local cSheet     := "Pedido Vendas"
    Local cTable     := " "
    Local nColumn    := 0

    oExcelXml:AddWorkSheet(cSheet)
    oExcelXml:AddTable(cSheet, cTable)

    For nColumn := 1 To Len(aColumns)
        oExcelXml:AddColumn(cSheet, cTable, aColumns[nColumn, 1], aColumns[nColumn, 2], aColumns[nColumn, 3], .F.)
    Next nColumn
Return oExcelXml

/*/{Protheus.doc} Z16Row
Converte o registro atual da consulta nos 32 valores da planilha.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param cAliasQry, character, Alias posicionado no registro atual
@return array, Valores da linha na ordem das colunas
/*/
Static Function Z16Row(cAliasQry)
    Local aRow := {;
        (cAliasQry)->CNPJ,;
        (cAliasQry)->NOME_FANTASIA,;
        (cAliasQry)->UF,;
        (cAliasQry)->PED_WEB,;
        SToD((cAliasQry)->DATA_PED),;
        (cAliasQry)->HORA_PED,;
        (cAliasQry)->MARCA,;
        (cAliasQry)->ORCAMENTO,;
        SToD((cAliasQry)->DATA_ORC),;
        (cAliasQry)->HORA_ORC,;
        (cAliasQry)->DESC_TP_PEDIDO,;
        (cAliasQry)->MOD_TRANS,;
        (cAliasQry)->PICKING,;
        SToD((cAliasQry)->DATA_PICK),;
        (cAliasQry)->HORA_PIC,;
        (cAliasQry)->AGLUTINA,;
        (cAliasQry)->NOTA,;
        (cAliasQry)->SERIE,;
        SToD((cAliasQry)->EMISSAO),;
        (cAliasQry)->PRODUTO,;
        (cAliasQry)->DESCRI,;
        (cAliasQry)->LINHA,;
        (cAliasQry)->SUBLINHA,;
        (cAliasQry)->GRUPO,;
        (cAliasQry)->CHASSIS,;
        (cAliasQry)->TIPO_TES,;
        (cAliasQry)->VALOR_ITEM,;
        (cAliasQry)->QTD_PED,;
        (cAliasQry)->QTD_RES,;
        (cAliasQry)->QTD_ATEND,;
        (cAliasQry)->STATUS_ITEM,;
        (cAliasQry)->STATUS_PEDIDO}

Return aRow

/*/{Protheus.doc} Z16File
Monta o nome único do arquivo XML temporário da planilha.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@return character, Caminho completo do arquivo temporário
/*/
Static Function Z16File()
    Local cDate := DToS(Date())
    Local cTime := StrTran(Time(), ":", "")
Return GetTempPath() + "PedVenda" + cDate + "_" + cTime + ".xml"

/*/{Protheus.doc} Z16Close
Fecha o alias temporário utilizado pelo relatório.
@type function
@author CAOA - Evandro A Mariano dos Santos; Filipe F S Nantes - Refatoracao
@since 23/11/2026
@param cAliasQry, character, Alias a ser encerrado
@return nil, A função não possui retorno
/*/
Static Function Z16Close(cAliasQry)
    If !Empty(cAliasQry) .And. Select(cAliasQry) > 0
        (cAliasQry)->(DbCloseArea())
    EndIf
Return Nil
