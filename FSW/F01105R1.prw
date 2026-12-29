//Bibliotecas
#Include "TOTVS.CH"
#Include "FWMVCDef.CH"

//Variveis Estaticas
Static cTitulo := "Relatório - Painel de conciliação"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F01105R1
Ponto de entrada principal para a geração do Relatório de Conciliação.
Apresenta um browse com os dados conciliados e pendentes.
@type Function
@author Gilvan Reis
@since 17/04/2025
@version 1.0
/*/
User Function F01105R1(_DtDe,_DtAte,_Bco,_Emp,_Centro)

    Local aArea       := FWGetArea()
    Local oBrowse
    Local aCampos     := {}
    Local aColunas    := {}
    Local aPesquisa   := {}
    Local cQryIns     As Character

    Private oTempTable
    Private aRotina   := {}
    Private cAliasTmp := GetNextAlias()
    Private cQuery    := ""
    Private cQuery2   := ""
    Private cNameTmp  := ""
    Private cBcoSel   := ""

    fGetDados(" ","ZZZ"," ","ZZZ",_DtDe,_DtAte,_Bco,_Emp,_Centro)

    //Campos da temporária
    aAdd(aCampos, {"TMP_ID" , "C",  80, 0})
    aAdd(aCampos, {"TMP_EMI", "D",   8, 0})
    aAdd(aCampos, {"TMP_BAI", "D",   8, 0})
    aAdd(aCampos, {"TMP_CLI", "C",   9, 0})
    aAdd(aCampos, {"TMP_LOJ", "C",   4, 0})
    aAdd(aCampos, {"TMP_NOM", "C", 100, 0})
    aAdd(aCampos, {"TMP_PRF", "C",   3, 0})
    aAdd(aCampos, {"TMP_NUM", "C",   9, 0})
    aAdd(aCampos, {"TMP_PAR", "C",   3, 0})
    aAdd(aCampos, {"TMP_TIP", "C",   8, 0})
    aAdd(aCampos, {"TMP_VAL", "N",  10, 2})
    aAdd(aCampos, {"TMP_TPR", "C",   5, 0})
    aAdd(aCampos, {"TMP_POS", "C",   3, 0})
    aAdd(aCampos, {"TMP_OBS", "C", 2000, 0})

    //Cria a temporária
    oTempTable := FWTemporaryTable():New(cAliasTmp)
    oTempTable:SetFields(aCampos)
    oTempTable:AddIndex("1", {"TMP_CLI","TMP_TPR"} )
    oTempTable:Create()

    cNameTmp := oTempTable:GetRealName()

    //Insere os dados de uma query
    cQryIns := "INSERT INTO " + cNameTmp + " (TMP_ID, TMP_EMI, TMP_BAI, TMP_CLI, TMP_LOJ, TMP_NOM, TMP_PRF, TMP_NUM, TMP_PAR, TMP_TIP, TMP_VAL, TMP_TPR, TMP_POS, TMP_OBS) (" + cQuery + ")"
    If TCSQLExec(cQryIns) < 0
        MsgStop( TCSQLError(), "F01105R1 - ERRO INSERT 1" )
    EndIf
    If !Empty(cQuery2)
        cQryIns := "INSERT INTO " + cNameTmp + " (TMP_ID, TMP_EMI, TMP_BAI, TMP_CLI, TMP_LOJ, TMP_NOM, TMP_PRF, TMP_NUM, TMP_PAR, TMP_TIP, TMP_VAL, TMP_TPR, TMP_POS, TMP_OBS) (" + cQuery2 + ")"
        If TCSQLExec(cQryIns) < 0
            MsgStop( TCSQLError(), "F01105R1 - ERRO INSERT 2" )
        EndIf
    EndIf

    //Definindo as colunas que serão usadas no browse
    aAdd(aColunas, {"ID"        , "TMP_ID"  , "C",  80, 0, "@!"})
    aAdd(aColunas, {"Emissão"   , "TMP_EMI" , "D",  8,  0, "@!"})
    aAdd(aColunas, {"Baixa"     , "TMP_BAI" , "D",  8,  0, "@!"})
    aAdd(aColunas, {"Cliente"   , "TMP_CLI" , "C",  9,  0, "@!"})
    aAdd(aColunas, {"Loja"      , "TMP_LOJ" , "C",  4,  0, "@!"})
    aAdd(aColunas, {"Nome"      , "TMP_NOM" , "C",  40, 0, "@!"})
    aAdd(aColunas, {"Prefixo"   , "TMP_PRF" , "C",  3,  0, "@!"})
    aAdd(aColunas, {"Numero"    , "TMP_NUM" , "C",  9,  0, "@!"})
    aAdd(aColunas, {"Parcela"   , "TMP_PAR" , "C",  3,  0, "@!"})
    aAdd(aColunas, {"Tipo"      , "TMP_TIP" , "C",  8,  0, "@!"})
    aAdd(aColunas, {"Captura"   , "TMP_POS" , "C",  3,  0, "@!"})
    aAdd(aColunas, {"Valor"     , "TMP_VAL" , "N",  10, 2, "@E 9,999,999.99"})
    aAdd(aColunas, {"Observação", "TMP_OBS" , "C", 2000, 0, "@!"})
    
    //Adiciona os indices para pesquisar
    /*
        [n,1] Título da pesquisa
        [n,2,n,1] LookUp
        [n,2,n,2] Tipo de dados
        [n,2,n,3] Tamanho
        [n,2,n,4] Decimal
        [n,2,n,5] Título do campo
        [n,2,n,6] Máscara
        [n,2,n,7] Nome Físico do campo - Opcional - é ajustado no programa
        [n,3] Ordem da pesquisa
        [n,4] Exibe na pesquisa
    */
    aAdd(aPesquisa, {"ID"     , {{"", "C", 15, 0, "ID"      , "@!", "TMP_ID"}}  } )
    aAdd(aPesquisa, {"Cliente", {{"", "C", 6,  0, "Cliente" , "@!", "TMP_CLI"}} } )
    aAdd(aPesquisa, {"Loja"   , {{"", "C", 2,  0, "Loja"    , "@!", "TMP_LOJ"}} } )
    aAdd(aPesquisa, {"Nome"   , {{"", "C", 40, 0, "Nome"    , "@!", "TMP_NOM"}} } )
    aAdd(aPesquisa, {"Prefixo", {{"", "C",  3, 0, "Prefixo" , "@!", "TMP_PRF"}} } )
    aAdd(aPesquisa, {"Numero" , {{"", "C",  9, 0, "Numero"  , "@!", "TMP_NUM"}} } )
    aAdd(aPesquisa, {"Parcela", {{"", "C",  3, 0, "Parcela" , "@!", "TMP_PAR"}} } )
    aAdd(aPesquisa, {"Tipo"   , {{"", "C",  8, 0, "Tipo"    , "@!", "TMP_TIP"}} } )

    //Criando o browse da temporária
    oBrowse := FWMBrowse():New()
    oBrowse:SetAlias(cAliasTmp)
    oBrowse:SetTemporary(.T.)
    oBrowse:SetFields(aColunas)
    oBrowse:DisableDetails()
    oBrowse:SetDescription(cTitulo)
    oBrowse:SetSeek(.T., aPesquisa)
    oBrowse:AddLegend("Empty((cAliasTmp)->TMP_TPR)"     , "BR_VERMELHO", "Erro de Integração.")
    oBrowse:AddLegend("(cAliasTmp)->TMP_TPR == 'CBK  '" , "BR_AZUL"    , "Chargeback.")
    oBrowse:AddLegend( "TMP_TPR == 'A-ARQ'"             , "BR_AMARELO" , "CV - Título Pendente.")
    oBrowse:AddLegend( "TMP_TPR == 'C-SE1'"             , "BR_VERDE"   , "RV - Título Recebido.")
    oBrowse:AddLegend( "TMP_TPR $ ('B-REA/D-REB')"      , "BR_PRETO"   , "Valor total"         )
    


    //Observacao (P14_OBS/E1_HIST) nao aparece mais como coluna - texto memo
    //fica melhor num popup do que espremido numa coluna de grid. Duplo-clique
    //na linha abre o conteudo completo. (08/08/2026)
    oBrowse:SetDoubleClick({|| fShowObs(cAliasTmp) })

    oBrowse:Activate()

    oTempTable:Delete()

    FWRestArea(aArea)

Return Nil

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fShowObs
Exibe em um popup o conteudo completo do campo Observacao (memo) da linha
atualmente selecionada no browse do relatorio.
@type Static Function
@author Wanderley M Silva
@since 08/08/2026
@param cAlias, Character, alias da tabela temporaria posicionada na linha clicada.
/*/
//-----------------------------------------------------------------------------
Static Function fShowObs(cAlias)
	Local cObs := ""

	If Select(cAlias) > 0
		cObs := AllTrim((cAlias)->TMP_OBS)
	EndIf

	If Empty(cObs)
		cObs := "Sem observacao registrada para este item."
	EndIf

	MsgInfo(cObs, "Observacao")

Return Nil

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fGetDados
Monta a query SQL para buscar os dados do relatório com base nos parâmetros
da tela e na lógica do cockpit.
@type Function
@author Wanderley M Silva
@since 30/07/2025
@param _CliDe, Character, Cliente inicial do filtro.
@param _CliAte, Character, Cliente final do filtro.
@param _Lojde, Character, Loja inicial do filtro.
@param _LojAte, Character, Loja final do filtro.
@param _DtDe, Date, Data de emissão inicial do filtro.
@param _DtAte, Date, Data de emissão final do filtro.
@param _Bco, Character, String de códigos de bancos para o filtro.
@param _Fil, Character, Filial (não utilizada na query).
/*/
//-----------------------------------------------------------------------------
Static Function fGetDados(_CliDe,_CliAte,_Lojde,_LojAte,_DtDe,_DtAte,_Bco,_Emp,_Centro)
	Local nInic    As Number
    Local cPrefSit As Character

	nInic    := 1
    cPrefSit := SuperGetMV( "CMV_PRFSIT" ,,"SIT")

    /* ORACLE :: CAMPOS MEMO DEVE SER ULTIMO DA LISTA DE CAMPOS SELECT -> P14_OBS */

    If _Emp == "N/ESP"
        cQuery := " SELECT "
        cQuery += "     P14_ID     AS TMP_ID,"
        cQuery += "     P14_DTLANC AS TMP_EMI,"
        cQuery += "     P14_DTLANC AS TMP_BAI,"
        cQuery += "     ' '        AS TMP_CLI,"
        cQuery += "     ' '        AS TMP_LOJ,"
        cQuery += "     P14_NOMEAR AS TMP_NOM,"
        cQuery += "     ' '        AS TMP_PRF,"
        cQuery += "     ' '        AS TMP_NUM,"
        cQuery += "     ' '        AS TMP_PAR,"
        cQuery += "     ' '        AS TMP_TIP,"
        cQuery += "     P14_BRUTO  AS TMP_VAL,"
        cQuery += "     ' '        AS TMP_TPR,"
        cQuery += "     CASE WHEN P14_REDE = 'PIX' THEN 'PIX' WHEN P14_TPCAPT = '2' AND P14_REDE = 'CARTAO' THEN 'POS' ELSE 'TEF' END AS TMP_POS,"
        //Campo MEMO neste ambiente e' RAW por baixo, nao CLOB puro - precisa de
        //UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(...)) para materializar como
        //VARCHAR2 no INSERT...SELECT da temp table (senao a Observacao vinha
        //vazia no browse). TMP_OBS ampliado para C(2000) para nao truncar o
        //conteudo real do memo (pode ter varias linhas de erro). Ajustado
        //08/08/2026 (exemplo DBMS_LOB testado por Alan).
        cQuery += "     UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(P14_OBS,2000,1)) AS TMP_OBS"
        cQuery += " FROM " + RetSqlName("P14") + " P14 "
        cQuery += " WHERE P14_FILIAL = '"+xFilial("P14")+"'"
        cQuery += "   AND P14_DTLANC BETWEEN '" + DtoS(_DtDe) + "' AND '" + DtoS(_DtAte) + "'"
        cQuery += "   AND P14_MEIO = '"+Alltrim(_Bco)+"'"
        cQuery += "   AND ( P14_STATUS = 'E' OR ( P14_REDE = 'PIX' AND P14_STATUS = 'N' ) )"
        //Erros com P14_FILORI em branco sao ignorados - centro nao encontrado
        //na P43 (regra Alan/Wanderley 08/08/2026).
        cQuery += "   AND P14_FILORI <> ' '"
    Else
        // Query simplificada, partindo da SE1 e usando a mesma lógica do cockpit -> Chave Primaria: E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
        // ----------------------------------------------------------------
        // Ramo por meio. SITEF mantem a logica original (SE1-driven, os
        // titulos SITEF batem no JOIN). Demais meios (BRADESCO PIX etc.)
        // partem da P14 com LEFT JOIN na SE1: a P14 tem TODAS as vendas
        // (com ou sem titulo) e a FILORI resolvida via P43, batendo com o
        // browse de Centros; a SE1 so enriquece quando o titulo existe.
        // ----------------------------------------------------------------
        If Upper(AllTrim(_Bco)) == "SITEF"
            cQuery := " SELECT DISTINCT"
            cQuery += "     E1_NSUTEF || E1_PARCELA AS TMP_ID, "
            cQuery += "     E1_EMISSAO              AS TMP_EMI, "
            cQuery += "     E1_BAIXA                AS TMP_BAI, "
            cQuery += "     E1_CLIENTE              AS TMP_CLI, "
            cQuery += "     E1_LOJA                 AS TMP_LOJ, "
            cQuery += "     TRIM(A1_NOME)           AS TMP_NOM, "
            cQuery += "     E1_PREFIXO              AS TMP_PRF, "
            cQuery += "     E1_NUM                  AS TMP_NUM, "
            cQuery += "     E1_PARCELA              AS TMP_PAR, "
            cQuery += "     E1_TIPO                 AS TMP_TIP, "
            cQuery += "     E1_VALOR                AS TMP_VAL, "
            cQuery += "     CASE WHEN E1_SALDO = 0 THEN 'C-SE1' ELSE 'A-ARQ' END AS TMP_TPR, "
            cQuery += "     CASE WHEN P14.P14_REDE = 'PIX' THEN 'PIX' WHEN P14.P14_TPCAPT = '2' AND P14.P14_REDE = 'CARTAO' THEN 'POS' ELSE 'TEF' END AS TMP_POS, "
            cQuery += "     E1_HIST    AS TMP_OBS"
            cQuery += " FROM " + RetSqlName("SE1") + " E1 "
            cQuery += " LEFT JOIN " + RetSqlName("SA1") + " SA1 ON (SA1.A1_FILIAL = '"+xFilial("SA1")+"' AND SA1.A1_COD = E1.E1_CLIENTE AND SA1.A1_LOJA = E1.E1_LOJA AND SA1.D_E_L_E_T_ = ' ') "
            cQuery += " INNER JOIN " + RetSqlName("P14") + " P14 ON (P14.P14_FILIAL >= ' ' AND P14.P14_FILIAL <= 'zzzzzzzzzz' AND P14.P14_ID = E1.E1_NSUTEF AND P14.P14_MEIO=E1.E1_ORIGEM AND P14.D_E_L_E_T_ = ' ') "
            cQuery += " WHERE E1_FILIAL >= ' ' AND E1_FILIAL <= 'zzzzzzzzzz' AND E1.D_E_L_E_T_ = ' ' "
            cQuery += "     AND E1.E1_PREFIXO = '"+cPrefSit+"' "
            //SITEF sempre representa CV (Alan 04/08/2026 e 08/08/2026) - por isso o
            //filtro de data usa a data de EMISSAO (venda), nao a de lancamento.
            cQuery += "     AND P14.P14_EMISSA BETWEEN '" + DtoS(_DtDe) + "' AND '" + DtoS(_DtAte) + "' "
            cQuery += "     AND P14.P14_FILORI = '"+Alltrim(_Centro)+"' "
            cQuery += "     AND SUBSTR(E1.E1_FILORIG, 1, 4) = '"+AllTrim(_Emp)+"' "
            cQuery += "     AND SUBSTR(E1.E1_FILORIG, 7, 4) = '"+SubStr(AllTrim(_Centro),7,4)+"' "
            cQuery += "     AND E1.E1_ORIGEM = '"+Alltrim(_Bco)+"'"
        Else
            cQuery := " SELECT "
            cQuery += "     RTRIM(P14.P14_ID) || P14.P14_PARCPA                        AS TMP_ID, "
            cQuery += "     NVL(E1.E1_EMISSAO, P14.P14_DTLANC)                  AS TMP_EMI, "
            cQuery += "     E1.E1_BAIXA                                         AS TMP_BAI, "
            cQuery += "     NVL(E1.E1_CLIENTE, ' ')                             AS TMP_CLI, "
            cQuery += "     NVL(E1.E1_LOJA, ' ')                                AS TMP_LOJ, "
            cQuery += "     NVL(TRIM(A1.A1_NOME), SUBSTR(P14.P14_NOMEAR,1,100)) AS TMP_NOM, "
            cQuery += "     NVL(E1.E1_PREFIXO, ' ')                             AS TMP_PRF, "
            cQuery += "     NVL(E1.E1_NUM, ' ')                                 AS TMP_NUM, "
            cQuery += "     P14.P14_PARCPA                                      AS TMP_PAR, "
            cQuery += "     NVL(E1.E1_TIPO, ' ')                                AS TMP_TIP, "
            cQuery += "     P14.P14_BRUTO                                       AS TMP_VAL, "
            cQuery += "     CASE "
            //Bradesco/PIX nao usa STATUS='E' para erro - o Bradesco.tlpp sempre
            //chama o GRO06A05 com _cStatus="N" fixo, mesmo quando o ID do titulo
            //vem vazio (fica PROCES='N'). Tratado como equivalente a erro para
            //PIX. Precisa vir ANTES da regra "PIX sempre RV" abaixo, senao o
            //registro incompleto era forcado para RV mesmo sem titulo nenhum.
            //Descoberto 09/08/2026 (Alan: 4 de 5 PIX do dia eram erro, nao RV).
            cQuery += "         WHEN P14.P14_STATUS = 'E' OR ( P14.P14_REDE = 'PIX' AND P14.P14_STATUS = 'N' ) THEN '     ' "  // erro -> vermelho (TMP_TPR vazio)
            cQuery += "         WHEN P14.P14_REDE = 'PIX' THEN 'C-SE1' "  // PIX sempre RV, ja cai direto na conta (Alan 04/08/2026)
            cQuery += "         WHEN P14.P14_SEQPRO = '1' THEN 'A-ARQ' "  // CV: titulo gerado, ainda nao baixado
            cQuery += "         WHEN E1.E1_NSUTEF IS NULL THEN 'A-ARQ' "  // CV: seguranca, sem titulo casado na SE1
            cQuery += "         ELSE 'C-SE1' "                            // RV: SEQPRO 2/3/4 = baixa normal
            cQuery += "     END                                             AS TMP_TPR, "
            cQuery += "     CASE WHEN P14.P14_REDE = 'PIX' THEN 'PIX' WHEN P14.P14_TPCAPT = '2' AND P14.P14_REDE = 'CARTAO' THEN 'POS' ELSE 'TEF' END AS TMP_POS, "
            //Erro (P14_STATUS='E', ou PIX com STATUS='N') nunca tem titulo
            //casado na SE1 - E1_HIST sempre vem NULL pra esses casos. O texto
            //real do erro esta no P14_OBS. Corrigido 08/08/2026 (popup vinha
            //vazio para erros do SAFRAPAY) e estendido 09/08/2026 para PIX.
            cQuery += "     CASE WHEN P14.P14_STATUS = 'E' OR ( P14.P14_REDE = 'PIX' AND P14.P14_STATUS = 'N' ) "
            cQuery += "          THEN UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(P14.P14_OBS,2000,1)) "
            cQuery += "          ELSE NVL(E1.E1_HIST, ' ') END                  AS TMP_OBS"
            cQuery += " FROM " + RetSqlName("P14") + " P14 "
            cQuery += " LEFT JOIN " + RetSqlName("SE1") + " E1 ON ( "
            cQuery += "        E1.E1_NSUTEF  = P14.P14_ID "
            cQuery += "    AND E1.E1_PARCELA = P14.P14_PARCPA "
            cQuery += "    AND E1.E1_PREFIXO <> '"+cPrefSit+"' "  // ignora titulo guarda-chuva SITEF
            cQuery += "    AND E1.D_E_L_E_T_ = ' ') "
            cQuery += " LEFT JOIN " + RetSqlName("SA1") + " A1 ON (A1.A1_FILIAL = '"+xFilial("SA1")+"' AND A1.A1_COD = E1.E1_CLIENTE AND A1.A1_LOJA = E1.E1_LOJA AND A1.D_E_L_E_T_ = ' ') "
            cQuery += " WHERE P14.P14_FILIAL >= ' ' AND P14.P14_FILIAL <= 'zzzzzzzzzz' "
            //Data de referencia (Alan/Wanderley 08/08/2026): CV usa P14_EMISSA, RV
            //usa P14_DTLANC. Como aqui e' linha a linha (nao agregado como no
            //cockpit), a condicao de data fica composta: CV filtra por EMISSA,
            //tudo mais (RV/erro) filtra por DTLANC.
            cQuery += "     AND ( "
            cQuery += "         ( P14.P14_STATUS <> 'E' AND P14.P14_SEQPRO = '1' AND NVL(P14.P14_REDE,' ') <> 'PIX' AND P14.P14_EMISSA BETWEEN '" + DtoS(_DtDe) + "' AND '" + DtoS(_DtAte) + "' ) "
            cQuery += "         OR "
            cQuery += "         ( NOT( P14.P14_STATUS <> 'E' AND P14.P14_SEQPRO = '1' AND NVL(P14.P14_REDE,' ') <> 'PIX' ) AND P14.P14_DTLANC BETWEEN '" + DtoS(_DtDe) + "' AND '" + DtoS(_DtAte) + "' ) "
            cQuery += "     ) "
            cQuery += "     AND P14.P14_MEIO   = '"+Alltrim(_Bco)+"' "
            cQuery += "     AND P14.P14_FILORI = '"+Alltrim(_Centro)+"' "
            cQuery += "     AND P14.P14_SEQPRO NOT IN ('5','6') "  // CBK vem da cQuery2
            cQuery += "     AND P14.D_E_L_E_T_ = ' ' "
            //Erros com P14_FILORI em branco sao ignorados - centro nao encontrado
            //na P43 (regra Alan/Wanderley 08/08/2026). Reforco aqui tambem porque,
            //se _Centro chegar vazio (drill-down na linha N/ESP), o filtro de
            //FILORI acima bateria justamente com os erros sem filial. Estendido
            //09/08/2026 para tratar PIX+STATUS='N' como erro tambem.
            cQuery += "     AND NOT ( ( P14.P14_STATUS = 'E' OR ( P14.P14_REDE = 'PIX' AND P14.P14_STATUS = 'N' ) ) AND P14.P14_FILORI = ' ' ) "
            //Obs: o filtro "CV fantasma" (excluia CV quando ja existia RV irma) foi
            //removido em 08/08/2026 - com CV ancorado em EMISSA e RV em DTLANC (ver
            //acima), os dois aparecem em dias diferentes sem duplicar visualmente;
            //suprimir o CV escondia historico real de venda (ex: parcela 01 some de
            //17/12 mesmo ja tendo virado RV em 19/01).
        EndIf

        // Query separada para CBK da P14
        cQuery2 := " SELECT "
        cQuery2 += "     P14_ID                   AS TMP_ID, "
        cQuery2 += "     P14_DTLANC               AS TMP_EMI, "
        cQuery2 += "     P14_DTLANC               AS TMP_BAI, "
        cQuery2 += "     '  '                     AS TMP_CLI, "
        cQuery2 += "     '  '                     AS TMP_LOJ, "
        cQuery2 += "     SUBSTR(P14_NOMEAR,1,100) AS TMP_NOM, "
        cQuery2 += "     '   '                    AS TMP_PRF, "
        cQuery2 += "     SUBSTR(P14_ID,1,9)       AS TMP_NUM, "
        cQuery2 += "     P14_PARCPA               AS TMP_PAR, "
        cQuery2 += "     P14_SEQPRO               AS TMP_TIP, "
        cQuery2 += "     P14_BRUTO                AS TMP_VAL, "
        cQuery2 += "     'CBK  '                  AS TMP_TPR, "
        cQuery2 += "     CASE WHEN P14CBK.P14_REDE = 'PIX' THEN 'PIX' WHEN P14CBK.P14_TPCAPT = '2' AND P14CBK.P14_REDE = 'CARTAO' THEN 'POS' ELSE 'TEF' END AS TMP_POS, "
        //Campo MEMO - mesmo tratamento UTL_RAW/DBMS_LOB, ver comentario acima
        cQuery2 += "     UTL_RAW.CAST_TO_VARCHAR2(DBMS_LOB.SUBSTR(P14_OBS,2000,1)) AS TMP_OBS "
        cQuery2 += " FROM " + RetSqlName("P14") + " P14CBK "
        cQuery2 += " WHERE P14CBK.P14_FILIAL >= ' ' AND P14CBK.P14_FILIAL <= 'zzzzzzzzzz' "
        cQuery2 += "   AND P14CBK.P14_DTLANC BETWEEN '" + DtoS(_DtDe) + "' AND '" + DtoS(_DtAte) + "' "
        cQuery2 += "   AND P14CBK.P14_MEIO = '"+Alltrim(_Bco)+"' "
        cQuery2 += "   AND P14CBK.P14_FILORI = '"+Alltrim(_Centro)+"' "
        cQuery2 += "   AND P14CBK.P14_SEQPRO IN ('5','6') "
        cQuery2 += "   AND P14CBK.D_E_L_E_T_ = ' ' "
    Endif
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fGetBco
Função de gatilho para o parâmetro de Bancos (SX1), que abre uma tela
de seleção múltipla (F_Opcoes) para escolher os bancos/adquirentes.
@type Function
@author Gilvan Reis
@since 17/04/2025
@return Logic, .T. se a seleção foi bem sucedida, .F. caso contrário.
/*/
//-----------------------------------------------------------------------------
User Function fGetBco()
    Local aArea      := FWGetArea()
    Local aRet       := {}
    Local cTitulo    := "Bancos"
    Local aCod       := {}
    Local MvParDef   := ""
    Local Mvretor    := ""
    Local cTabela    := "ZC"
    Local i

    Public _cRetorno	:= ""

	MvPar	:=&(Alltrim(ReadVar()))	    // Carrega Nome da Variavel do Get em Questao
	mvRet	:=  Alltrim(ReadVar())		// Iguala Nome da Variavel ao Nome variavel de Retorno

    //Define as opções que serão exibidas
    //aAdd(aOpc, "SAFRA")
    //aAdd(aOpc, "BRADESCO")
    //aAdd(aOpc, "ITAU")
    //aAdd(aOpc, "BANCO DO BRASIL")
    //aAdd(aOpc, "SANTANDER")

    dbSelectArea("SX5")
	cChave:=If(Empty(xFilial('SX5')), Space(FWGETTAMFILIAL), xFilial('SX5'))+cTabela

	If DbSeek(cChave)

		While !Eof() .and. cChave == SX5->X5_FILIAL+SX5->X5_TABELA
			Aadd(aCod,Alltrim(SX5->X5_CHAVE)+ " - "+Alltrim(SX5->X5_DESCRI))
			MvParDef+= Alltrim(SX5->X5_CHAVE)
			dbSkip(	)
		Enddo
	Else
		Help("Cadastro de bancos (SX5/ZC) nao existe para a Filial.",1,"")
		RestArea(aArea)
		Return(.F.)
	Endif

    //Define as opções de retorno (conforme o aCod acima)
    //MvParDef := "001002003004005"

    //Abre a tela para a seleção
    If F_Opcoes(@aRet       ,;    //uVarRet
                cTitulo     ,;    //cTitulo
                aCod        ,;    //aOpcoes
                MvParDef    ,;    //cOpcoes
                12          ,;    //nLin1
                49          ,;    //nCol1
                .F.         ,;    //l1Elem
                3           ,;    //nTam
                999         ,;    //nElemRet
                .T.         ,;    //lMultSelect
                .F.         ,;    //lComboBox
                Nil         ,;    //cCampo
                .F.         ,;    //lNotOrdena
                .F.         ,;    //lNotPesq
                .T.         ,;    //lForceRe
                Nil          ;    //cF3
        )
    EndIf

    For i := 1 To Len(aRet)
        Mvretor += aRet[i]
        cBcoSel += Substr(aCod[i],7,15)+"/"
    Next

    &MvRet := alltrim(Mvretor)	//Devolve Resultado
	_cRetorno := &MvRet

    FWRestArea(aArea)

Return .T.
