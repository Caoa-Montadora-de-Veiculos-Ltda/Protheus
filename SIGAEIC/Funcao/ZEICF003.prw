#include 'TOPCONN.CH'
#include 'totvs.ch'


/*=====================================================================================
Programa.:              ZEICF003
Autor....:              CAOA - Valter Carvalho
Data.....:              17/08/2020
Descricao / Objetivo:   Le uma planilha  e ajusta os dados Efetua ajustes no conteudo das tabelas W3, W5, E W8
Solicitante:            Evandro Mariano
Uso......:              EICOR100          
===================================================================================== */
User Function  ZEICF003()
    Local aPergs    := {}
    Local aRetP     := {}

    Private bHawb   := {|| Iif(Vazio(Posicione("SW6", 1, Xfilial("SW6") + MV_PAR02, "W6_HAWB")) , ( MsgInfo(MV_PAR02 + " Hawb nao existe.", ""), .F.), .T.) }
    Private aCampos := SetCampos()
    Private oCpHash := AToHM(aCampos)
    Private lUsuAlto:= .F.
    Private cFilSW7 := FWxFilial("SW7")
    Private cFilSA5 := FWxFilial("SA5")
    Private cFilSYD := FWxFilial("SYD")
    Private cFilSB1 := FWxFilial("SB1")
    Private cTabSW7 := RetSqlname("SW7")
    Private cTabEIJ := RetSqlname("EIJ")

    MostraMsg()

    aAdd(aPergs, {6, "Arquivo", Space(1024), "", "", "", 90, .F., "Planilha Excel|*.xlsx|Arquivo Excel 2003|*.xls", Strtran(GetTempPath(), "\AppData\Local\Temp\", "")})
    Aadd(aPergs, {1, "No Embarque:", Space(TamSX3("W7_HAWB")[1]) ,   "",   'Eval(bHawb)', "SW6", "", 90, .F.})

    lUsuAlto := u_zgenuser( RetCodUsr() ,"ZEICF003", .F.)
    If lUsuAlto = .T.
        Aadd(aPergs, {5, "Ajusta NCM ? ", .F., 90, "", .F.})
    Else
        Aadd( aPergs, {9, "Sem acesso p/ NCM (zgenuser)", 100, 20, .T.})
    EndIf

    Aadd(aPergs, {5, "Ajusta peso ?", .F., 90, "", .F.})

    Aadd(aPergs, {5, "Serie motor (se houver)?", .F., 90, .T., .F.})

    If 1 = 2
        Aadd(aPergs, {5, "Ajusta descricao ? ", .F., 90, "", .F.})
    Else
        // Aadd( aPergs, {9, "Sem acesso p/ descricao (zgenuser)", 100, 20, .T.})
        Aadd( aPergs, {9, ".", 100, 20, .T.})
    EndIf

    If ParamBox(aPergs, "Dados do embarque:", aRetP, Nil, Nil, Nil, Nil, Nil, Nil, Nil, .T., .T.) = .T.
    	Processa({|| zAtualizar() }, "[ZEICF003]", "Processando planilha" )
    EndIf

Return

/*=====================================================================================
Programa.:              MostraMsg
Autor....:              CAOA - Valter Carvalho
Data.....:              17/08/2020
Descricao / Objetivo:   Mensagem de orientacao sobre a rotina
Solicitante:            Evandro Mariano
Uso......:              
===================================================================================== */
Static Function MostraMsg()
    Local cMsg := ""
    cMsg += CRLF + "  Essa rotina efetua atualizacao dos itens do embarque." + CRLF
    cMsg += CRLF + "  Para a correta importacao, deve-se observar o seguinte:"
    cMsg += CRLF + " - O arquivo deve ser tipo XLSX ou XLS"
    cMsg += CRLF + " - A planilha lida sera a PRIMEIRA da pasta"
    cMsg += CRLF + ' - Remover Quebra de linha, virgula, ponto e virgula e aspas simples/duplas '
    cMsg += CRLF + '   dos campos que tem informacao em texto (descricao, ncm, ex-ncm)
    cMsg += CRLF + ' - Remover das quantidades o separador de 1000'
    cMsg += CRLF + ' - Remover dos NCM pontos '
    cMsg += CRLF + ' - O campo peso total deve estar com 5 casas decimais.'
    cMsg += CRLF + " - O cabecalho deve estar na 1a linha e os itens iniciam na 2a linha"
    cMsg += CRLF + " - As colunas do cabecalho nao podem ter nomes repetidos"
    cMsg += CRLF + " - Deixe nenhuma planilha oculta"
    cMsg += CRLF + " - Ordem dos campos: SEG, COD.P, COD.S,DESC.PORT, UNID DE MEDIDA,NCM, QUANT, PESO LIQ UN, PESO LIQ. TOTAL"

    ApMsgInfo(cMsg, FunName())
Return

/*===================================================================================
Programa.:              MostraMsg
Autor....:              CAOA - Valter Carvalho
Data.....:              17/08/2020
Descricao / Objetivo:   Efetua a logica do programa
Solicitante:            Evandro Mariano
Uso......:              
===================================================================================== */
Static Function zAtualizar()

    Local cAux      := ""
    Local nPosPrd   := 0
    Local i         := 1
    Local cW7Forn   := ""
    Local cW7Loj    := ""
    Local cHawb     := MV_PAR02
    Local cCodProd  := ""
    Local aIt       := u_XlsxToArr(Alltrim(MV_PAR01), "1", nil, .T.)
    Local cPesq     := ""
    Local aNCM      := {"",""}
    Local aPesoU    := {"",""}
    Local aPesoT    := {"",""}
    Local aDscCp    := {"",""}
    Local aDesc     := {"",""}
    Local aPrd      := GetItHawb(cHawb)  // produtos do embarque
    Local aCps      := ""
    Local nLinIni   := 2
    Local nTotLin   := 0
    Local aPoolW5   := {}
    Local aPoolW7   := {}
    Local aPoolW8   := {}
    Local _aPesoT   := {}
    Local _aPesoU   := {}

    Private aErr    := {}

    ProcRegua(Len(aIt))

    If Empty(aIt)
        ApMsgInfo("Importacao cancelada ou arquivo vazio", FunName())
        Return
    EndIf

    DbSelectArea("SW7")
    DbSetOrder(1)

    DbSelectArea("SB1")
    DbSetOrder(1)

    DbSelectArea("SA5")
    DbSetOrder(14)

    DbSelectArea("SYD")
    DbSetOrder(1)

    // Pegar o codigo do Forn e o numero Pgi (constante para todo o Hawb, buscado 1x)
    If SW7->(!MsSeek(cFilSW7 + cHawb))
        ApMsgInfo("Hawb nao encontrado na SW7: " + cHawb, FunName())
        Return
    EndIf
    cW7Forn := SW7->W7_FORN
    cW7Loj  := SW7->W7_FORLOJ

    // Pre-carrega os recnos de SW5/SW7/SW8 do Hawb, agrupados por produto,
    // evitando reabrir 1 query por tabela a cada linha da planilha
    aPoolW5 := zBuildPool("SW5", cHawb)
    aPoolW7 := zBuildPool("SW7", cHawb)
    aPoolW8 := zBuildPool("SW8", cHawb)

    nTotLin := Len(aIt)

    For i:= nLinIni to nTotLin

        IncProc(cValToChar(i) + " de " + cValToChar(nTotLin))

        If Len(aIt[i]) <  aCampos[Len(aCampos), 3]
            Aadd(aErr, " - Linha " + cValToChar(i) + " ERRO, quant campos linha: " + cValToChar(Len(aIt[i])) + " esperado " + cValToChar(aCampos[Len(aCampos), 3]) )
            Loop
        EndIf

        // PEGAR O CODIGO DO PRODUTO
        If Empty(aIt[i, GetCp("codp")]) = .T.
            Loop
        EndIf

        If SA5->(!MsSeek(cFilSA5 + cW7Forn + cW7Loj + Upper(aIt[i, GetCp("codp")])))
            Aadd(aErr, " - Linha " + cValToChar(i) + ", ERRO: Produto x Fornecedor esta incoerente: " + aIt[i, GetCp("codp")]   )
            Loop
        EndIf

        cCodProd := SA5->A5_PRODUTO

        If SYD->(!MsSeek(cFilSYD + xSohNum(aIt[i, GetCp("ncm")])))
            Aadd(aErr, " Linha " + cValToChar(i) + " AVISO: NCM nao existe no cadastro NCM: " + aIt[i, GetCp("ncm")]   )
            Loop
        EndIf

        If Val(aIt[i, GetCp("Tpeso")]) = 0
            Aadd(aErr, " - Linha " + cValToChar(i) + " Erro: Peso do produto zerado ")
            Loop
        EndIf

        If Val(aIt[i, GetCp("Bpeso")]) = 0
            Aadd(aErr, " - Linha " + cValToChar(i) + " Erro: Peso Bruto do produto zerado ")
            Loop
        EndIf

        // Remover do array dos produtos faltantes
        nPosPrd := aScan(aPrd, cCodProd)
        If  (nPosPrd > 0) .AND. nPosPrd <= Len(aPrd)
            Adel(aPrd, aScan(aPrd, cCodProd))
            Asize(aPrd,  Len(aPrd)-1)
        EndIf

        aNCM[1] := "" 
        If ValType(MV_PAR03) == "L" 
            If MV_PAR03 = .T.
                aNCM[1] := Alltrim(aIt[i, GetCp("ncm")])
            EndIf                
        EndIf

        If MV_PAR04 = .T. 
            aPesoT[1] := Val(aIt[i, GetCp("Tpeso")])
            aPesoT[1] := NoRound(aPesoT[1], 5)
            aPesoU[1] := aPesoT[1] / Val(aIt[i, GetCp("qt")])
        EndIf    

        // pegar descricao complementar - numero de serie -
        If ( MV_PAR05 = .T.)
            aDscCp[1] := Alltrim(aIt[i, GetCp("cdsComp")])
        Else
            aDscCp[1] := ""
        EndIf    

        // SW5
        aPesoU[2]   := "W5_PESO"
        aCps        := {aPesoU}
        zAtuW578(i, "SW5", Upper(aIt[i, GetCp("codp")]), cCodProd, aCps, @aPoolW5)

        // SW7
        aPesoU[2]   := "W7_PESO"
        aDscCp[2]   := "W7_XDSCOMP"
        aCps        := {aPesoU, aDscCp}
        zAtuW578(i, "SW7", Upper(aIt[i, GetCp("codp")]), cCodProd, aCps, @aPoolW7)

        // SW8
        _aPesoT := aClone(aPesoT)
        _aPesoU := aClone(aPesoU)
        If MV_PAR04 = .T.
            aPesoT[1] := Val(aIt[i, GetCp("Bpeso")])
            aPesoT[1] := NoRound(aPesoT[1], 5)

            aPesoU[1] := aPesoT[1]
        EndIf
        aPesoU[2]   := "W8_PESO_BR"
        aCps        := {aPesoU}
        zAtuW578(i, "SW8", Upper(aIt[i, GetCp("codp")]), cCodProd, aCps, @aPoolW8)
        aPesoT := aClone(_aPesoT)
        aPesoU := aClone(_aPesoU)

        // atualize o peso , rateando
        If MV_PAR04 = .T.
            cAux := zRatPeso( cHawb, cCodProd, aPesoT )
            If Vazio(cAux) = .F.
                Aadd(aErr, " - Linha " + cValToChar(i) + cAux)
            EndIf
        EndIf

        fAtuEIJ(cHawb, aPesoU[1], cCodProd)       

        If ValType(MV_PAR06) == "L" 
            If MV_PAR06 = .T.
                aDesc[1] := aIt[i, GetCp("desc")]
                aDesc[1] := Strtran(aDesc[1], char(13), " ")
                aDesc[1] := Strtran(aDesc[1], char(10), " ")

                If SB1->(MsSeek(cFilSB1 + cCodProd)) = .T.
                    Msmm(,TamSx3("B1_VM_GI")[1],, aDesc[1], 1, 100, .T.,"SB1","B1_DESC_GI")  //descricao Li
                Else
                    Aadd(aErr, " - Linha " + cValToChar(i) + " Erro: Nao achei o produto no cadastro de produto SB1")
                EndIf            
            EndIf
        EndIf            

    Next

    // Os produtos que sobraram no array aPrd nao estao na planilha
    Aeval( aPrd, {|cPrd| Aadd(aErr, " - Erro: Produto do embarque nao consta na planilha: " + Alltrim(cPrd) + " Descricao:" + Posicione("SB1", 1, Xfilial("SB1") + cPrd, "B1_DESC") )})

    If Len(aErr) > 0
        cPesq := "Validacao do processo: " + cHawb + CHAR(13) + CHAR(10)
        cPesq += "Arquivo:" + Alltrim(MV_PAR01)  + CHAR(13) + CHAR(10) + CHAR(13) + CHAR(10)
        
        Aeval(aErr, {|x|  cPesq += x + CHAR(13) + CHAR(10)   } )
        
        EecView(cPesq, "Problemas encontrados na rotina:")
    Else
        ApMsgInfo("Nao foram encontradas ocorrencias na importacao dos dados da planilha." + CRLF + ;
                "Arquivo:" + Alltrim(MV_PAR01) + CRLF + ;
                "Atualizacao concluida com sucesso"                                                 , FunName())
        
    EndIf

Return

/*
Ratear os pesos dos produtos na W7
*/
Static Function zRatPeso(cHawb, cCod, aPsT)
    Local cTb      := GetNextAlias()
    Local cmd      := ""
    Local cTabName := "%" + cTabSW7 + "%"
    Local nResiduo := aPsT[1]
    Local nRecUlt  := 0

    BeginSQL Alias cTb
        SELECT
            TAB.R_E_C_N_O_ AS RECNO
        FROM
            %Exp:cTabName% TAB
        WHERE
            TAB.%notDel%
        AND TAB.W7_FILIAL  = %Exp:cFilSW7%
        AND TAB.W7_HAWB    = %Exp:cHawb%
        AND TAB.W7_COD_I   = %Exp:cCod%
        ORDER BY
            TAB.R_E_C_N_O_
    EndSql

    DBSelectArea(cTb)

    If (cTb)->(Eof())
        (cTb)->(DbCloseArea())
        Return " - Nao encontrado o item na SW7 para ratear o peso " + cCod
    EndIf

    // Rateio principal: 1 UPDATE set-based, calculado por linha no proprio banco
    // (a versao anterior lia SW7->W7_QTDE/W7_PESO sem reposicionar o alias no
    // recno corrente, gravando o mesmo valor em todas as linhas do rateio)
    cmd := " UPDATE " + cTabSW7 + " SET W7_XPESOD = ROUND(W7_QTDE * W7_PESO, 5)"
    cmd += " WHERE W7_FILIAL = '" + cFilSW7 + "'"
    cmd += " AND W7_HAWB = '"    + cHawb    + "'"
    cmd += " AND W7_COD_I = '"   + cCod     + "'"

    If TCSqlExec( cmd ) < 0
        (cTb)->(DbCloseArea())
        Return " - Erro ao ratear peso do produto " + cCod + ": " + TCSQLError()
    EndIf

    // Recalcula o residuo do arredondamento reposicionando o SW7 em cada recno
    While (cTb)->(!Eof())
        SW7->(DbGoto((cTb)->RECNO))
        nResiduo := nResiduo - NoRound(SW7->W7_QTDE * SW7->W7_PESO, 5)
        nRecUlt  := (cTb)->RECNO

        (cTb)->(DbSkip())
    EndDo

    // aplicar o residuo do rateio na ultima linha
    If nResiduo > 0
        cmd := " UPDATE " + cTabSW7 + " SET W7_XPESOD = W7_XPESOD + (" + cValToChar(nResiduo) + ")"
        cmd += " WHERE R_E_C_N_O_ = " + cValToChar(nRecUlt)

        if TCSqlExec( cmd ) < 0
            (cTb)->(DbCloseArea())
            Return " - Erro ao ajustar residuo do rateio do produto " + cCod + ": " + TCSQLError()
        EndIf
    EndIF

    (cTb)->(DbCloseArea())

Return ""


/*=====================================================================================
Programa.:              MostraMsg
Autor....:              CAOA - Valter Carvalho
Data.....:              17/08/2020
Descricao / Objetivo:   Atualiza as tabelas
Solicitante:            Evandro Mariano
Uso......:              
===================================================================================== */
Static Function zAtuW578(i, cTb, cProdPlan, cProd, aCps, aPool)
    Local j      := 1
    Local cmd    := ""
    Local cCampo := ""
    Local xValor := Nil
    Local cTabX  := RetSqlname(cTb)
    Local nPos   := aScan(aPool, {|aItem| AllTrim(aItem[1]) == AllTrim(cProd)})
    Local nRecno := 0

    If nPos == 0 .Or. Len(aPool[nPos, 2]) == 0
        Aadd(aErr, " - Linha " + cValToChar(i) + " - Erro: Produto " + Alltrim(cProdPlan) + "(" + Alltrim(cProd) + ") nao encontrado na Tabela " + cTb + "-" + Posicione("SX2", 1, cTb, "X2_NOME" ) )
        Return
    EndIf

    // Consome 1 recno do pool pre-carregado do produto (evita reabrir query por linha)
    nRecno := aPool[nPos, 2, 1]
    Adel(aPool[nPos, 2], 1)
    Asize(aPool[nPos, 2], Len(aPool[nPos, 2]) - 1)

    For j:=1 to Len(aCps)

        if Empty(aCps[j, 1]) = .T.
            Loop
        EndIf
        cCampo := aCps[j, 2]
        xValor := aCps[j, 1]

        If TamSx3(cCampo)[3] == "N"
            xValor := cValToChar(aCps[j,1])
        Else
            xValor := " '" + Strtran(aCps[j,1], "'", "''") + "' "
        EndIf

        cmd := " UPDATE " + cTabX + " SET " + cCampo + " = " + xValor
        cmd += " WHERE R_E_C_N_O_ = " + cValToChar(nRecno)

        if TCSqlExec( cmd ) < 0
            Alert("Erro de execucao:" + TCSQLError() )
        EndIf
    Next

Return

/*=====================================================================================
Programa.:              zBuildPool
Autor....:              CAOA - Valter Carvalho
Data.....:              17/08/2020
Descricao / Objetivo:   Pre-carrega, em 1 unica query, os recnos de SW5/SW7/SW8 do
                         Hawb informado, agrupados por produto. Usado por zAtuW578
                         para evitar reabrir 1 query dinamica por linha da planilha.
Solicitante:            Evandro Mariano
Uso......:
===================================================================================== */
Static Function zBuildPool(cTb, cHawb)
    Local aPool := {}
    Local cQr   := GetNextAlias()
    Local cProd := ""
    Local nPos  := 0

    Do Case
    Case cTb == "SW5"
        BeginSql Alias cQr
            SELECT
                TAB.R_E_C_N_O_ AS RECNO,
                TAB.W5_COD_I   AS CODI
            FROM
                %Table:SW5% TAB
            WHERE
                TAB.%notDel%
            AND TAB.W5_FILIAL = %Exp:cFilAnt%
            AND TAB.W5_HAWB   = %Exp:cHawb%
            ORDER BY
                TAB.R_E_C_N_O_
        EndSql
    Case cTb == "SW7"
        BeginSql Alias cQr
            SELECT
                TAB.R_E_C_N_O_ AS RECNO,
                TAB.W7_COD_I   AS CODI
            FROM
                %Table:SW7% TAB
            WHERE
                TAB.%notDel%
            AND TAB.W7_FILIAL = %Exp:cFilAnt%
            AND TAB.W7_HAWB   = %Exp:cHawb%
            ORDER BY
                TAB.R_E_C_N_O_
        EndSql
    Case cTb == "SW8"
        BeginSql Alias cQr
            SELECT
                TAB.R_E_C_N_O_ AS RECNO,
                TAB.W8_COD_I   AS CODI
            FROM
                %Table:SW8% TAB
            WHERE
                TAB.%notDel%
            AND TAB.W8_FILIAL = %Exp:cFilAnt%
            AND TAB.W8_HAWB   = %Exp:cHawb%
            ORDER BY
                TAB.R_E_C_N_O_
        EndSql
    EndCase

    DbSelectArea(cQr)

    While (cQr)->(!Eof())
        cProd := Alltrim((cQr)->CODI)
        nPos  := aScan(aPool, {|aItem| aItem[1] == cProd})
        If nPos == 0
            Aadd(aPool, {cProd, {}})
            nPos := Len(aPool)
        EndIf
        Aadd(aPool[nPos, 2], (cQr)->RECNO)

        (cQr)->(DbSkip())
    EndDo

    (cQr)->(DbCloseArea())
Return aPool

/*=====================================================================================
Programa.:              MostraMsg
Autor....:              CAOA - Valter Carvalho
Data.....:              17/08/2020
Descricao / Objetivo:   Inicia  o array acampos
Solicitante:            Evandro Mariano
Uso......:              
===================================================================================== */
Static Function SetCampos()
    Local aRes := {}
    Aadd(aRes, {"codp",   "Fornecedor"     , 02})
    Aadd(aRes, {"desc",   "Loja forn"      , 04})
    Aadd(aRes, {"ncm",    "NCM"            , 06})
    Aadd(aRes, {"qt",     "Quantidade"     , 07})
    Aadd(aRes, {"Upeso",  "Peso unitario)" , 08})
    Aadd(aRes, {"Tpeso",  "Peso unitario)" , 09})
    Aadd(aRes, {"cdsComp","numero deserie)", 22})
    Aadd(aRes, {"Bpeso",  "Peso Bruto)"    , 23})
Return aRes


/*=====================================================================================
Programa.:              GetCp
Autor....:              CAOA - Valter Carvalho
Data.....:              17/08/2020
Descricao / Objetivo:   Retorna o id do array 
Solicitante:            Evandro Mariano
Uso......:              
===================================================================================== */
Static Function GetCp(cCampo)
    Local oVal  := Nil

    HMGet(oCpHash, cCampo, oVal)
Return oVal[1,3]


/*=====================================================================================
Programa.:              GetItHawb
Autor....:              CAOA - Valter Carvalho
Data.....:              17/08/2020
Descricao / Objetivo:   Retorna a lista de itens do embarque
Solicitante:            Evandro Mariano
Uso......:              
===================================================================================== */
Static Function GetItHawb(cHawb)
    
    Local aRes := {}

    SW7->(MsSeek(cFilSW7 + cHawb ))
    While SW7->W7_FILIAL + SW7->W7_HAWB == cFilSW7 + cHawb
        aAdd(aRes, SW7->W7_COD_I)
        
        SW7->(DbSkip())
    End

    SW7->(DbCloseArea())
Return aRes


Static Function xSohNum(cValor)
    Local cNums := "0123456789"
    Local i     := 1
    Local cRes  := ""
    
    For i:=1 to Len(cValor)
        If (Substr(cValor,i,1) $ cNums) = .T.
            cRes += Substr(cValor,i,1)
        EndIf
    Next
Return cRes

Static Function fAtuEIJ(cHawb as character, nPeso as numeric, cCodProd as character)

    Local cAliQry := GetNextAlias() as character
    Local cmd      := "" as character

    BeginSql Alias cAliQry
        SELECT 
            EIJ.R_E_C_N_O_ AS RECEIJ
        FROM 
            %Table:SWV% SWV
            INNER JOIN %Table:SW7% SW7 
                ON  SW7.W7_FILIAL  = SWV.WV_FILIAL 
                AND SW7.W7_HAWB    = SWV.WV_HAWB 
                AND SW7.W7_PGI_NUM = SWV.WV_PGI_NUM
                AND SW7.W7_CC      = SWV.WV_CC
                AND SW7.W7_SI_NUM  = SWV.WV_SI_NUM
                AND SW7.W7_COD_I   = SWV.WV_COD_I
                AND SW7.W7_POSICAO = SWV.WV_POSICAO
                AND SW7.W7_FORN    = SWV.WV_FORN
                AND SW7.W7_FORLOJ  = SWV.WV_FORLOJ
                AND SW7.W7_PO_NUM  = SWV.WV_PO_NUM
                AND SW7.%notDel%
            INNER JOIN %Table:SW8% SW8 
                ON  SW8.W8_FILIAL  = SW7.W7_FILIAL
                AND SW8.W8_HAWB    = SW7.W7_HAWB
                AND SW8.W8_PO_NUM  = SW7.W7_PO_NUM
                AND SW8.W8_CC      = SW7.W7_CC
                AND SW8.W8_FORN    = SW7.W7_FORN
                AND SW8.W8_FORLOJ  = SW7.W7_FORLOJ
                AND SW8.W8_SI_NUM  = SW7.W7_SI_NUM
                AND SW8.W8_FABR    = SW7.W7_FABR
                AND SW8.W8_FABLOJ  = SW7.W7_FABLOJ
                AND SW8.W8_COD_I   = SW7.W7_COD_I
                AND SW8.W8_POSICAO = SW7.W7_POSICAO
                AND SW8.%notDel%
            LEFT JOIN 
                %Table:EIJ% EIJ 
                ON  EIJ.EIJ_FILIAL = SWV.WV_FILIAL 
                AND EIJ.EIJ_HAWB   = SWV.WV_HAWB 
                AND EIJ.EIJ_PO_NUM = SWV.WV_PO_NUM
                AND EIJ.EIJ_FORN   = SWV.WV_FORN
                AND EIJ.EIJ_FORLOJ = SWV.WV_FORLOJ
                AND EIJ.EIJ_IDWV   = SWV.WV_ID
                AND EIJ.%notDel%
            WHERE 
                    EIJ.%notDel%
                AND EIJ.EIJ_HAWB  = %Exp:cHawb%
                AND SWV.WV_COD_I  = %Exp:cCodProd%          
    EndSql

    While (cAliQry)->(Eof()) = .F.
        cmd := " UPDATE " + cTabEIJ + " SET EIJ_PESOL = " + cValToChar(nPeso)
        cmd += " WHERE R_E_C_N_O_ = " + cValToChar((cAliQry)->RECEIJ)

        if TCSqlExec( cmd ) < 0
            Alert("Erro de execucao:" + TCSQLError() )
            (cAliQry)->(DbCloseArea())
            Return()
        EndIf

        (cAliQry)->(DbSkip())
    End

    (cAliQry)->(DbCloseArea())
Return()
