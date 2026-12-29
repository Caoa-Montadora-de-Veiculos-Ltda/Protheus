#Include "Protheus.ch"

/** 
 * xResZI0
 * Função principal responsável por exibir um resumo de títulos por Banco/Agência utilizando interface gráfica em camadas (FwLayer).
 * - Solicita parâmetros ao usuário (data).
 * - Monta os dados a partir do banco de dados.
 * - Exibe os dados em uma árvore (DbTree) e detalha informações ao selecionar itens.
 * - Utiliza múltiplos painéis para exibir detalhes de Banco, Agência, Título e Contábil.
 * 
 * Ajustes Patini - 22/01/2026 - Chamado 517:
 * - Filtro por ZI0_ID específico quando chamado do browse
 * - Exibição de ID + Arquivo + Banco na árvore
 * - Correção de duplicação de títulos
 * - Atualização dinâmica dos painéis de detalhes
 * - Exibição de informações do cliente (Nome, Código/Loja, Carteira)
 *
 * Chamado 001021 (ID213 FEBA) - 25/11/2026 - Wanderley M Silva:
 * - Icone do titulo na arvore pela tratativa (ZI1_XTRAT pendente = vermelho)
 * - Testes de status por comparacao exata ("" $ "1|2" e verdadeiro)
 * - Carteira pela SX5 XQ (antes PZ, tabela de bloqueio)
 * - Codigo 7 (pago no banco, nao baixado) na descricao do status
 * - Acoes concluidas (Baixa, Tratar Rejeicao, Inclui) marcam ZI1_XTRAT = R
 * - D_E_L_E_T_ = ' ' nas consultas
 *
 * Chamado 001021 (ID213 FEBA) - 03/12/2026 - Wanderley M Silva:
 * - Tratativa em andamento (G RA, A nova remessa, C aguardando banco) tambem
 *   e pendente na arvore (dominio complementado, aprovado pelo Eder)
 * 
 * @return NIL
 */
User Function xResZI0(cZI0ID)
Local aArea := GetArea()
Local aPergs    := {}
Local aCoors    := FwGetDialogSize()
Local aDados    := {}
Local cBmp1 := "FOLDER10"
Local cBmp2 := "FOLDER6"
Local cBmp3 := "BR_VERDE"
Local cBmp4 := "BR_VERMELHO"
Local nX, nY, nW, nH

Default cZI0ID := "" 

Private _oDlg 
Private _cMsgBanco      := ""
Private _cMsgAgencia    := ""
Private _cMsgTitulo     := ""
Private _cNomeCli       := ""
Private _cCodLoja       := ""
Private _cCarteira      := ""
/*
Private aSize           := MsAdvSize(.F.)
Private nJanLarg        := aSize[5]
Private nJanAltu        := aSize[6]
*/
IF !PergParam(@aPergs, cZI0ID) 
    RestArea(aArea)
	Return
ENDIF

aDados := MontaDados(aPergs)

IF EMPTY(aDados)
    Alert("Não existem dados para a data informada!")
    RestArea(aArea)
    Return
ENDIF

_oDlg      := TDialog():New(aCoors[1],aCoors[2],aCoors[3],aCoors[4],,,,,,,,,,.T.)

oFwLayer := FwLayer():New()
oFwLayer:init(_oDlg,.F.)

oFWLayer:addLine("BODY", 70, .F.)
oFWLayer:addCollumn("ESQUERDA", 030, .T., "BODY")
oFWLayer:addCollumn("DIREITA", 070, .T., "BODY")

oFWLayer:addWindow("ESQUERDA", "WINH01", "Resumo por Banco/Agencia", 100, .F., .T., {||},"BODY",)
oFWLayer:addWindow("DIREITA", "WINH02", "Detalhes Banco", 20, .F., .T., {||},"BODY",)
oFWLayer:addWindow("DIREITA", "WINH03", "Detalhes Agencia", 30, .F., .T., {||},"BODY",)
oFWLayer:addWindow("DIREITA", "WINH04", "Detalhes Titulo", 30, .F., .T., {||},"BODY",)
oFWLayer:addWindow("DIREITA", "WINH05", "Titulo CR", 20, .F., .T., {||},"BODY",)

oFWLayer:addLine("BOTOES", 30, .F.) //altura de 10%
oFWLayer:addCollumn("CENTRO", 100, .T., "BOTOES")
oFWLayer:addWindow("CENTRO", "WINBTN", "Ações"     , 100, .F., .T., {||}, "BOTOES")
oBody_BTN := oFWLayer:getWinPanel("CENTRO", "WINBTN", "BOTOES")

oBody_E     := oFWLayer:getWinPanel("ESQUERDA", "WINH01", "BODY") 
oBody_D1    := oFWLayer:getWinPanel("DIREITA", "WINH02", "BODY") 
oBody_D2    := oFWLayer:getWinPanel("DIREITA", "WINH03", "BODY") 
oBody_D3    := oFWLayer:getWinPanel("DIREITA", "WINH04", "BODY") 
oBody_D4    := oFWLayer:getWinPanel("DIREITA", "WINH05", "BODY") 


oSay_1:= TSay():New(00,00,{|| _cMsgBanco},oBody_D1,,,,,,.T.,,,300,100)
oSay_2:= TSay():New(00,00,{|| _cMsgAgencia},oBody_D2,,,,,,.T.,,,300,100)
oSay_3:= TSay():New(00,00,{|| _cMsgTitulo},oBody_D3,,,,,,.T.,,,300,100)

oSayCliNome := TSay():New(00,350,{|| _cNomeCli},oBody_D3,,,,,,.T.,,,400,100)
oSayCodLoja := TSay():New(15,350,{|| _cCodLoja},oBody_D3,,,,,,.T.,,,200,100)
oSayCarteira:= TSay():New(30,350,{|| _cCarteira},oBody_D3,,,,,,.T.,,,500,100)

nObjLinha := 300
nObjColun := 220
nObjLargu := 100
nObjAltur := 15

cFontNome   := 'Tahoma'
cBtnObj0    := 'Inclui'
cBtnObj1    := 'Baixa'
cBtnObj2    := 'Estornar'
cBtnObj3    := 'Tratar Rejeicao'

bBtnObj0    := {|| U_INCTIT()}
bBtnObj1    := {|| U_BXTIT(aDados)}
bBtnObj2    := {|| fTelaEstorno()}
bBtnObj3    := {|| fTelaRejeicao()}

oFontPadrao := TFont():New(cFontNome, , -12)
lDimPixels  := .T. 

oBtnObj0  := TButton():New(10, 10, cBtnObj0, oBody_BTN, bBtnObj0, nObjLargu, nObjAltur, , oFontPadrao,, lDimPixels)

oBtnObj1  := TButton():New(10, 150, cBtnObj1, oBody_BTN, bBtnObj1, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

oBtnObj2  := TButton():New(10, 290, cBtnObj2, oBody_BTN, bBtnObj2, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

oBtnObj3  := TButton():New(10, 430, cBtnObj3, oBody_BTN, bBtnObj3, nObjLargu, nObjAltur, , oFontPadrao, , lDimPixels)

oBtnObj1:LREADONLY:=.T.

oTree := DbTree():New(0,0,(oFWLayer:getLayerHeight() / 2) * 0.91 ,(oFWLayer:getLayerWidth() / 2) * 0.285 ,oBody_E,{|| fAtuObs(aDados)},,.T.)

// Ajuste Patini - 22/01/2026 - Chamado 517: Usa IDARQ no cCargo para identificação única
For nX := 1 to Len(aDados)

    oTree:AddTree(;
                aDados[nX][1] + Space(30),;        //cPrompt (ID + Arquivo + Banco)
                .T.,;                             //lOpened
                cBmp1,;                           //cRes1
                cBmp2,;                           //cRes2
                ,;                                //cFile1
                ,;                                //cFile2
                Alltrim(aDados[nX][4]) +'.'+ Space(30);                //cCargo (usa IDARQ)
            )

    For nY := 1 to Len(aDados[nX][2])

        oTree:AddTree(;
                    "Ag: " + aDados[nX][2][nY][1] + Space(30) ,;   //cPrompt
                    .T.,;                             //lOpened
                    cBmp1,;                           //cRes1
                    cBmp2,;                           //cRes2
                    ,;                                //cFile1
                    ,;                                //cFile2
                    Alltrim(aDados[nX][4])+'.'+Alltrim(aDados[nX][2][nY][1])+'.'+Space(30);                       //cCargo (usa IDARQ)
                )
        
        For nW := 1 to Len(aDados[nX][2][nY][2])
            oTree:AddTree(;
                    "Ocorencia: " + aDados[nX][2][nY][2][nW][1] + Space(30) ,;   //cPrompt
                    .T.,;                             //lOpened
                    cBmp1,;                           //cRes1
                    cBmp2,;                           //cRes2
                    ,;                                //cFile1
                    ,;                                //cFile2
                    Alltrim(aDados[nX][4])+'.'+Alltrim(aDados[nX][2][nY][1])+'.'+Alltrim(aDados[nX][2][nY][2][nW][1])+'.'+Space(30);                       //cCargo (usa IDARQ)
                )
            For nH := 1 to Len(aDados[nX][2][nY][2][nW][2])

            oTree:AddTreeItem(;
                        STRZERO(nW,6)+" - "+Alltrim(aDados[nX][2][nY][2][nW][2][nH][1]),;                       //cPrompt
                        IF(fPendRes(aDados[nX][2][nY][2][nW][2][nH][4], aDados[nX][2][nY][2][nW][2][nH][5]),cBmp4,cBmp3),; //cRes (Chamado 001021: pendente = vermelho)
                        ,;                                                                //cFile
                        Alltrim(aDados[nX][4])+'.'+Alltrim(aDados[nX][2][nY][1])+"."+Alltrim(aDados[nX][2][nY][2][nW][1])+'.'+Alltrim(Str(aDados[nX][2][nY][2][nW][2][nH][2]))+'.'+Space(30); //cCargo (usa IDARQ)
                    )

            Next

            oTree:EndTree()
        Next

        oTree:EndTree()
    Next
    oTree:EndTree()
Next

_oDlg:Activate(,,,.T.)

RestArea(aArea)
Return


/**
 * PergParam
 * Função estática responsável por solicitar parâmetros ao usuário via ParamBox.
 * - Parâmetro obrigatório: Data.
 * - Se cZI0ID for passado, adiciona automaticamente ao array de retorno
 * - Valida se a data foi informada.
 * 
 * @param aRet Array de retorno dos parâmetros informados.
 * @param cZI0ID ID do ZI0 (opcional)
 * @return .T. se os parâmetros foram informados corretamente, .F. caso contrário.
 */
Static Function PergParam(aRet, cZI0ID)
Local aPergs     := {}
Local dDay       := dDataBase
Local lRet       := .F.

Default cZI0ID := ""

aAdd( aPergs ,{1,"Data: " ,dDay   ,"@!",'.T.','','.T.',50,.F.})  

If ParamBox(aPergs ,"Parametros ",aRet)
    IF Empty(aRet[1])
        Alert("Para prosseguir com a rotina é obrigatório informar uma data!")
    ELSE  
        // Adiciona o ZI0_ID ao array de retorno se foi passado
        IF !Empty(cZI0ID)
            AADD(aRet, cZI0ID)
        ENDIF
	    lRet := .T.   
    ENDIF
EndIf

Return lRet 


/**
 * MontaDados
 * Função estática responsável por montar a estrutura de dados a partir de uma consulta SQL.
 * - Agrupa os dados por Banco, Agência e Ocorrência.
 * - Retorna um array estruturado para alimentar a árvore de visualização.
 * 
 * @param aPergs Array de parâmetros informados pelo usuário.
 * @return Array estruturado com os dados agrupados por Banco, Agência e Ocorrência.
 */
Static Function MontaDados(aPergs)
Local aRet := {}
Local cQuery := ""
Local cZI0ID := ""
Local cIdArq := ""
Local cNomeArq := ""
Local cBanco := ""
Local cAgencia := ""
Local cOcorr := ""
Local nPos := 0
Local X := 0
Local Y := 0
Local Z := 0
Local lTemTrat := ZI1->(FieldPos("ZI1_XTRAT")) > 0  // Chamado 001021

IF Select("TMPZI0") > 0
    TMPZI0->(DbCloseArea())
ENDIF

// Ajuste Patini - 22/01/2026 - Chamado 517: Busca direto da ZI1 para refletir exatamente o arquivo
cQuery := "Select ZI0.ZI0_ID, ZI1.ZI1_IDARQ as FI0_IDARQ, "
cQuery += "(SELECT FI0.FI0_ARQ FROM "+RetSqlName("FI0")+" FI0 WHERE FI0.D_E_L_E_T_ = ' ' AND FI0.FI0_IDARQ = ZI1.ZI1_IDARQ AND ROWNUM = 1) as FI0_ARQ, "
cQuery += "(SELECT FI0.FI0_BCO FROM "+RetSqlName("FI0")+" FI0 WHERE FI0.D_E_L_E_T_ = ' ' AND FI0.FI0_IDARQ = ZI1.ZI1_IDARQ AND ROWNUM = 1) as FI0_BCO, "
cQuery += "(SELECT FI0.FI0_AGE FROM "+RetSqlName("FI0")+" FI0 WHERE FI0.D_E_L_E_T_ = ' ' AND FI0.FI0_IDARQ = ZI1.ZI1_IDARQ AND ROWNUM = 1) as FI0_AGE, "
cQuery += "ZI1.ZI1_OCORR, ZI1.ZI1_NUMTIT, ZI1.ZI1_VALREC, ZI1.R_E_C_N_O_ as Z1RECNO, ZI1.ZI1_STATUS, ZI1.ZI1_XCODST, "
cQuery += IIf(lTemTrat, "ZI1.ZI1_XTRAT ", "' ' ZI1_XTRAT ") // Chamado 001021
cQuery += "From "+RetSqlName("ZI0")+" ZI0 "
cQuery += "Inner Join "+RetSqlName("ZI1")+" ZI1 On ZI1.D_E_L_E_T_ = ' ' AND ZI1.ZI1_ZI0ID = ZI0.ZI0_ID "
cQuery += "Where ZI0.D_E_L_E_T_ = ' ' AND  ZI0.ZI0_DATA = '"+DTOS(aPergs[1])+"' "
// Se foi passado um ZI0_ID específico, filtra apenas ele
IF Len(aPergs) > 1 .AND. !Empty(aPergs[2])
    cQuery += "AND ZI0.ZI0_ID = '"+AllTrim(aPergs[2])+"' "
ENDIF
cQuery += "Order By ZI1.ZI1_IDARQ, FI0_BCO, FI0_AGE, ZI1.ZI1_OCORR, ZI1.ZI1_NUMTIT "

dbUseArea( .T., "TOPCONN", TcGenQry( ,, ChangeQuery(cQuery) ) , "TMPZI0", .T., .F. )

// Ajuste Patini - 22/01/2026 - Chamado 517: Agrupamento por IDARQ + Banco com exibição de ID + Arquivo
While !TMPZI0->(EOF())
    // Controle APENAS por IDARQ + Banco (IDARQ é único por arquivo)
    IF cIdArq + cBanco <> TMPZI0->FI0_IDARQ + TMPZI0->FI0_BCO
        cZI0ID := TMPZI0->ZI0_ID
        cIdArq := TMPZI0->FI0_IDARQ
        cNomeArq := TMPZI0->FI0_ARQ
        cBanco := TMPZI0->FI0_BCO
        cAgencia := ""
        cOcorr := ""
        AADD(aRet, {"ID: " + AllTrim(cZI0ID) + " - Arq: " + AllTrim(cNomeArq) + " - Bco: " + cBanco,{},{},cIdArq})
    ENDIF
    //aRet[1] --> ID + Nome Arquivo + Banco (para exibição)
    //aRet[2] --> Array de Agencias
    //aRet[3] --> Array de Total de Ocorrencia por Banco
    //aRet[4] --> IDARQ (chave única do arquivo)

    X := Len(aRet)
    IF cAgencia <> TMPZI0->FI0_AGE
        cAgencia := TMPZI0->FI0_AGE
        cOcorr := ""
        AADD(aRet[X][2],{cAgencia,{},{}})
    ENDIF
    //aRet[2][X][1] --> Agencia
    //aRet[2][X][2] --> Array de Ocorrencia x Agencia
    //aRet[2][X][3] --> Array de Total de Ocorrencia por Agencia

    Y := Len(aRet[X][2])
    IF cOcorr <> TMPZI0->ZI1_OCORR
        cOcorr := TMPZI0->ZI1_OCORR
        AADD(aRet[X][2][Y][2],{cOcorr,{}})
    ENDIF
    //aRet[2][X][2][Y][1] --> Ocorrencia
    //aRet[2][X][2][Y][2] --> Array de Titulos

    Z := Len(aRet[X][2][Y][2])

    // Ajuste Patini - 22/01/2026 - Chamado 517: Adiciona todos os títulos do arquivo (mesmo duplicados)
    AADD(aRet[X][2][Y][2][Z][2],{TMPZI0->ZI1_NUMTIT,TMPZI0->Z1RECNO,TMPZI0->ZI1_STATUS,TMPZI0->ZI1_XCODST,TMPZI0->ZI1_XTRAT}) // Chamado 001021: [5] = ZI1_XTRAT
    
    // Atualiza totais por banco
    nPos := aScan(aRet[X][3], {|x| x[1] == TMPZI0->ZI1_OCORR })

    IF nPos == 0
        AADD(aRet[X][3], {TMPZI0->ZI1_OCORR, 1, TMPZI0->ZI1_VALREC})
    ELSE
        aRet[X][3][nPos][2] += 1
        aRet[X][3][nPos][3] += TMPZI0->ZI1_VALREC
    ENDIF

    // Atualiza totais por agência
    nPos := aScan(aRet[X][2][Y][3], {|x| x[1] == TMPZI0->ZI1_OCORR })

    IF nPos == 0
        AADD(aRet[X][2][Y][3], {TMPZI0->ZI1_OCORR, 1, TMPZI0->ZI1_VALREC})
    ELSE
        aRet[X][2][Y][3][nPos][2] += 1
        aRet[X][2][Y][3][nPos][3] += TMPZI0->ZI1_VALREC
    ENDIF

    TMPZI0->(DbSkip())
EndDo

TMPZI0->(DbCloseArea())
Return aRet



/**
 * fAtuObs
 * Função estática responsável por atualizar as mensagens de detalhes nos painéis ao selecionar itens na árvore.
 * - Atualiza as variáveis globais de mensagem (Banco, Agência, Título).
 * - Busca informações detalhadas conforme o nível selecionado na árvore.
 * - Atualiza os componentes visuais (TSay) e o diálogo.
 * 
 * @param aDados Array de dados estruturados retornados por MontaDados.
 * @return NIL
 */
Static Function fAtuObs(aDados)
Local aItem := Separa(oTree:GetCargo(),'.')
Local nPosBco := 0
Local nPosAge := 0
Local nX := 0
//Local aDCli := {}
Local cQryCli := ""
Local cAliasCli := ""

oBtnObj1:LREADONLY:=.T.

// Ajuste Patini - 22/01/2026 - Chamado 517: Busca pelo IDARQ em vez do label completo
IF Len(aItem) > 1
    _cMsgBanco := aDados[1][1]  // Exibe o label completo (ID + Arquivo + Banco)
    nPosBco := aScan(aDados,{|x| Alltrim(x[4]) == aItem[1] })  // Busca pelo IDARQ
    IF nPosBco > 0
        _cMsgBanco += Chr(13)+Chr(10) + Chr(13)+Chr(10)
        _cMsgBanco += "Total por Ocorrencias: "
        For nX := 1 to Len(aDados[nPosBco][3])
            _cMsgBanco += Chr(13) + Chr(10) + Chr(13) + Chr(10) + Alltrim(aDados[nPosBco][3][nX][1]) + " - Qtd Titulos: " + ;
                          PADR(alltrim(Str(aDados[nPosBco][3][nX][2])),6) + " - Valor: R$ " + ;
                          Transform(aDados[nPosBco][3][nX][3],"@E 999,999,999.99")
        Next
        _cMsgBanco += Chr(13)+Chr(10)
    ENDIF
ELSE
    _cMsgBanco := ""
ENDIF

IF Len(aItem) > 2
    _cMsgAgencia := "Agência: "+ aItem[2]
    IF nPosBco > 0
        nPosAge := aScan(aDados[nPosBco][2],{|x| Alltrim(x[1]) == aItem[2] })
        IF nPosAge > 0
            _cMsgAgencia += Chr(13)+Chr(10) + Chr(13)+Chr(10)
            _cMsgAgencia += "Total por Ocorrencias: "
            For nX := 1 to Len(aDados[nPosBco][2][nPosAge][3])
                _cMsgAgencia += Chr(13)+Chr(10) + Chr(13)+Chr(10) + Alltrim(aDados[nPosBco][2][nPosAge][3][nX][1]) + " - Qtd Titulos: " + ;
                              PADR(alltrim(Str(aDados[nPosBco][2][nPosAge][3][nX][2])),6) + " - Valor: R$ " + ;
                              Transform(aDados[nPosBco][2][nPosAge][3][nX][3],"@E 999,999,999.99")
            Next
            _cMsgAgencia += Chr(13)+Chr(10)
        ENDIF
    ENDIF
ELSE
    _cMsgAgencia := ""
ENDIF

IF Len(aItem) > 4
    IF Val(aItem[4]) > 0
        ZI1->(DbGoTo(Val(aItem[4])))
        _cMsgTitulo := "Número Titulo Banco: "+ Alltrim(ZI1->ZI1_NUMTIT) + "  -  "
        _cMsgTitulo += "Nosso Número: "+ Alltrim(ZI1->ZI1_NSNUM) + "  -  "
        _cMsgTitulo += "Ocorrencia: "+ Alltrim(ZI1->ZI1_OCORR) + "  -  "
        _cMsgTitulo += "Data: "+ DTOC(ZI1->ZI1_DTBX) + Chr(13)+Chr(10) + Chr(13)+Chr(10)
		
        IF ZI1->ZI1_VALREC > 0
            _cMsgTitulo += "Valor: R$ " + Transform(ZI1->ZI1_VALREC,"@E 999,999,999.99") + "  -  "
            _cMsgTitulo += "Dt Credito: "+ DTOC(ZI1->ZI1_DTCRED) + Chr(13)+Chr(10) + Chr(13)+Chr(10)
        ENDIF

        IF !EMPTY(ZI1->ZI1_NUM)
            _cMsgTitulo += "Número CR: " + Alltrim(ZI1->ZI1_PREFIX) + Alltrim(ZI1->ZI1_NUM) + Alltrim(ZI1->ZI1_PARCEL) + Alltrim(ZI1->ZI1_TPTIT) + "  -  " + Chr(13)+Chr(10)
        ELSE
            _cMsgTitulo += "Não encontrado titulo a receber para este registro." + Chr(13)+Chr(10) + Chr(13)+Chr(10)
        ENDIF
		
		// Ajuste Patini - 22/01/2026 - Chamado 517: Busca informacoes do cliente e carteira
		_cNomeCli := ""
		_cCodLoja := ""
		_cCarteira := ""
		
		If !EMPTY(ZI1->ZI1_NUM)
			cAliasCli := GetNextAlias()
			
			cQryCli := " SELECT SA1.A1_NREDUZ, SE1.E1_CLIENTE, SE1.E1_LOJA, SE1.E1_XCONVEN, SX5.X5_DESCRI "
			cQryCli += " FROM "+ RetSqlName("SE1") +" SE1 "
			cQryCli += " INNER JOIN "+ RetSqlName("SA1") +" SA1 "
			cQryCli += "    ON SA1.A1_FILIAL = '"+ xFilial("SA1") +"' "
			cQryCli += "   AND SA1.A1_COD = SE1.E1_CLIENTE "
			cQryCli += "   AND SA1.A1_LOJA = SE1.E1_LOJA "
			cQryCli += "   AND SA1.D_E_L_E_T_ = ' ' "
			cQryCli += " LEFT JOIN "+ RetSqlName("SX5") +" SX5 "
			cQryCli += "    ON SX5.X5_FILIAL = '"+ xFilial("SX5") +"' "
			cQryCli += "   AND SX5.X5_TABELA = 'XQ' " // Chamado 001021: carteiras de cobranca (MIT: SX5 XQ); PZ e a tabela de bloqueio
			cQryCli += "   AND SX5.X5_CHAVE = SE1.E1_XCONVEN "
			cQryCli += "   AND SX5.D_E_L_E_T_ = ' ' "
			cQryCli += " WHERE SE1.E1_FILIAL = '"+ xFilial("SE1") +"' "
			cQryCli += "   AND SE1.E1_PREFIXO = '"+ alltrim(ZI1->ZI1_PREFIX) +"' "
			cQryCli += "   AND SE1.E1_NUM = '"+ alltrim(ZI1->ZI1_NUM) +"' "
			cQryCli += "   AND SE1.E1_PARCELA = '"+ alltrim(ZI1->ZI1_PARCEL) +"' "
			cQryCli += "   AND SE1.E1_TIPO = '"+ alltrim(ZI1->ZI1_TPTIT) +"' "
			cQryCli += "   AND SE1.D_E_L_E_T_ = ' ' "
			
			cQryCli := ChangeQuery(cQryCli)
			DbUseArea(.T., 'TOPCONN', TCGenQry(,,cQryCli), (cAliasCli), .F., .T.)
			
			If (cAliasCli)->(!Eof())
				_cNomeCli := "Nome: " + Alltrim((cAliasCli)->A1_NREDUZ)
				_cCodLoja := "Codigo cliente + Loja: " + Alltrim((cAliasCli)->E1_CLIENTE) + "/" + Alltrim((cAliasCli)->E1_LOJA)
				
				If !Empty((cAliasCli)->E1_XCONVEN)
					_cCarteira := "Carteira: " + Alltrim((cAliasCli)->E1_XCONVEN)
					If !Empty((cAliasCli)->X5_DESCRI)
						_cCarteira += " - " + Alltrim((cAliasCli)->X5_DESCRI)
					EndIf
				EndIf
			EndIf
			
			If Select(cAliasCli) > 0
				(cAliasCli)->(DbCloseArea())
			EndIf
		EndIf

        _cMsgTitulo += "Status: " + fDescrStatusZI1(ZI1->ZI1_XCODST) + Chr(13)+Chr(10)
        If !Empty(AllTrim(ZI1->ZI1_STATUS))
            _cMsgTitulo += "Obs.: " + Alltrim(ZI1->ZI1_STATUS) + Chr(13)+Chr(10)
        EndIf
		
        // Chamado 001021 - comparacao exata: "" $ "1|2" e verdadeiro
        If !(AllTrim(ZI1->ZI1_XCODST) == "1" .Or. AllTrim(ZI1->ZI1_XCODST) == "2")
            oBtnObj1:LREADONLY:=.F.
        EndIf

    ENDIF

    
ELSE
    _cMsgTitulo := ""
ENDIF

oSay_1:Refresh()
oSay_2:Refresh()
oSay_3:Refresh()
oSayCliNome:Refresh()
oSayCodLoja:Refresh()
oSayCarteira:Refresh()
oBtnObj1:Refresh()
_oDlg:Refresh()

Return

/*/{Protheus.doc} BXTIT
    Filtrar o título a ser baixado e atualizar o status
    @type  Function
    Edson Bella
    @since 01/09/2025
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
    /*/
User Function BXTIT(_adad)

    Local cFunBkp   := FunName()
    Local _cFilSE1  :="E1_FILIAL=='"+xFilial("SE1")+"' .And. E1_PREFIXO=='"+ZI1->ZI1_PREFIX+"' .And. E1_NUM='"+ZI1->ZI1_NUM+"' .And. E1_PARCELA='"+Left(ZI1->ZI1_PARCEL,2)+"' "

    SE1->(DbSetFilter({|| &(_cFilSE1)}, _cFilSE1))

    SetFunName("U_xResZI0")         
    FINA070()
    SetFunName(cFunBkp)

    If !Empty(SE1->E1_BAIXA)
        dbSelectArea("ZI1")
        RecLock("ZI1",.F.)
            ZI1->ZI1_XCODST  :="2" // MIT044/GAP019 (ID213): 2 = Titulo baixado sem credito gerado (baixa manual via FINA070, sem geracao de NCC)
            ZI1->ZI1_STATUS:="Titulo baixado - MANUALMENTE" // mantido como campo de observacao livre, sem mudanca de comportamento
            If ZI1->(FieldPos("ZI1_XTRAT")) > 0
                ZI1->ZI1_XTRAT := "R" // Chamado 001021: tratativa concluida
            EndIf
        MsUnlock()

    End

    SE1->(DbClearFilter())

Return

/*/{Protheus.doc} INCTIT
    Chamada Titulo a Receber
    @type  Function
    Edson Bella
    @since 01/09/2025
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
    /*/
User Function INCTIT()

    Local cFunBkp   := FunName()
    Local cFilSE1   := ""
    Local nRecZI1   := ZI1->(Recno())          // Chamado 001021
    Local cCodAnt   := AllTrim(ZI1->ZI1_XCODST) // Chamado 001021

    cFilSE1  := "E1_FILIAL=='"+xFilial("SE1")+"' .And. E1_IDCNAB == '"+ AllTrim(ZI1->ZI1_NUMTIT) +"' "

    SE1->(DbSetFilter({|| &(cFilSE1)}, cFilSE1))

    SE1->(dbgotop())

    SetFunName("U_xResZI0")         
        u_F0242601()
    SetFunName(cFunBkp)

    SE1->(DbClearFilter())

    // Chamado 001021 - o F0242601 regulariza o titulo gravando ZI1_XCODST = "0"
    // (F0242601.prw:248): marca a tratativa como concluida
    ZI1->(DbGoTo(nRecZI1))
    If ZI1->(FieldPos("ZI1_XTRAT")) > 0 .And. !ZI1->(Eof()) .And. ;
       AllTrim(ZI1->ZI1_XCODST) == "0" .And. !(cCodAnt == "0")
        RecLock("ZI1", .F.)
            ZI1->ZI1_XTRAT := "R"
        ZI1->(MsUnlock())
    EndIf

Return

/*/{Protheus.doc} fTelaEstorno
Tela de selecao do tipo de operacao a estornar e captura da
justificativa (obrigatoria), conforme MIT044/GAP019 (ID213) - 3.10.
Apos confirmacao, chama U_C68ESTOR (F0121305.PRW) que executa o
estorno de fato.
@type  Static Function
@author Wanderley M Silva
@since 01/09/2026
/*/
Static Function fTelaEstorno()
    Local oDlgEst
    Local oComboEst
    Local oMemoJust
    Local aOpcTipo  := {"Baixa Manual","Baixa via Retorno CNAB","Geracao de RA","Geracao/Vinculacao de NCC"}
    Local aCodTipo  := {"BAIXA_MAN","BAIXA_CNAB","RA","NCC"}
    Local nOpcSel   := 1
    Local cJustif   := Space(200)
    Local lConfirma := .F.

    DEFINE MSDIALOG oDlgEst FROM 000,000 TO 180,350 TITLE "Estorno de Operacao - FEBA" PIXEL

    @ 010,010 SAY "Operacao a estornar:" SIZE 150,08 OF oDlgEst PIXEL
    @ 020,010 MSCOMBOBOX oComboEst VAR nOpcSel ITEMS aOpcTipo SIZE 200,011 OF oDlgEst PIXEL

    @ 040,010 SAY "Justificativa (obrigatoria):" SIZE 150,08 OF oDlgEst PIXEL
    @ 050,010 GET oMemoJust VAR cJustif OF oDlgEst MEMO SIZE 200,60 PIXEL

    TButton():New(120,010,"Confirmar",oDlgEst,{|| lConfirma := .T., oDlgEst:End() },50,011,,,,.T.,,,,,,)
    TButton():New(120,070,"Cancelar" ,oDlgEst,{|| lConfirma := .F., oDlgEst:End() },50,011,,,,.T.,,,,,,)

    ACTIVATE MSDIALOG oDlgEst CENTERED

    If lConfirma
        If U_C68ESTOR(aCodTipo[nOpcSel], cJustif)
            MsgInfo("Estorno realizado com sucesso.", "FEBA")
        Else
            MsgAlert("Nao foi possivel realizar o estorno. Verifique o log.", "FEBA")
        EndIf
    EndIf

Return

/*/{Protheus.doc} fTelaRejeicao
Tela de tratamento de titulo rejeitado: exibe motivo/Nosso Numero e
captura a descricao da correcao realizada (obrigatoria), conforme
MIT044/GAP019 (ID213) - 3.10. Apos confirmacao, chama U_C68TRJEI
(F0121306.PRW) que libera o titulo para nova remessa.
@type  Static Function
@author Wanderley M Silva
@since 01/09/2026
/*/
Static Function fTelaRejeicao()
    Local oDlgRej
    Local oMemoCor
    Local cCorrecao := Space(200)
    Local lConfirma := .F.
    Local cMsgDet   := ""

    If AllTrim(ZI1->ZI1_XCODST) <> "3"
        MsgAlert("Este registro nao esta classificado como Rejeitado (codigo 3).", "Tratamento de Rejeicao")
        Return
    EndIf

    // MIT044/ID213 - 3.10: complementa o detalhe com Motivo Baixa
    // (ZI1_MOTBX) e dados do arquivo de origem (banco/arquivo/data de
    // processamento), localizados via FI0 usando ZI1_IDARQ=FI0_IDARQ.
    cMsgDet := "Titulo: " + AllTrim(ZI1->ZI1_NUMTIT) + CRLF + ;
        "Nosso Numero: " + AllTrim(ZI1->ZI1_NSNUM) + CRLF + ;
        "Ocorrencia/Motivo: " + AllTrim(ZI1->ZI1_OCORR) + " - " + AllTrim(ZI1->ZI1_MOTBX) + CRLF + ;
        fDadosArqFI0(ZI1->ZI1_IDARQ)

    DEFINE MSDIALOG oDlgRej FROM 000,000 TO 200,350 TITLE "Tratamento de Rejeicao - FEBA" PIXEL

    @ 010,010 SAY cMsgDet SIZE 320,40 OF oDlgRej PIXEL

    @ 060,010 SAY "Correcao realizada (obrigatoria):" SIZE 200,08 OF oDlgRej PIXEL
    @ 070,010 GET oMemoCor VAR cCorrecao OF oDlgRej MEMO SIZE 200,60 PIXEL

    TButton():New(140,010,"Confirmar",oDlgRej,{|| lConfirma := .T., oDlgRej:End() },50,011,,,,.T.,,,,,,)
    TButton():New(140,070,"Cancelar" ,oDlgRej,{|| lConfirma := .F., oDlgRej:End() },50,011,,,,.T.,,,,,,)

    ACTIVATE MSDIALOG oDlgRej CENTERED

    If lConfirma
        // Chamado 001021 - tratativa concluida quando o titulo foi liberado
        If U_C68TRJEI(cCorrecao) .And. ZI1->(FieldPos("ZI1_XTRAT")) > 0
            RecLock("ZI1", .F.)
                ZI1->ZI1_XTRAT := "R"
            ZI1->(MsUnlock())
        EndIf
    EndIf

Return

/*/{Protheus.doc} fDadosArqFI0
MIT044/ID213 - 3.10: busca Banco, nome do Arquivo de retorno e Data de
processamento na FI0, a partir do ID do arquivo gravado no titulo
(ZI1_IDARQ = FI0_IDARQ), para completar o detalhe da tela de
tratamento de rejeicao conforme pedido pela MIT.
@type  Static Function
@author Wanderley M Silva
@since 01/09/2026
/*/
Static Function fDadosArqFI0(cIdArq)
    Local cAlias := GetNextAlias()
    Local cRet   := "Arquivo de retorno: [nao localizado]"

    BeginSQL Alias cAlias
        SELECT FI0_BCO, FI0_ARQ, FI0_DTPRC
        FROM %Table:FI0% FI0
        WHERE FI0.%NotDel%
        AND   FI0_IDARQ = %Exp:cIdArq%
        FETCH FIRST 1 ROWS ONLY
    EndSQL

    (cAlias)->(DbGoTop())

    If (cAlias)->(!Eof())
        cRet := "Banco: " + AllTrim((cAlias)->FI0_BCO) + CRLF + ;
            "Arquivo: " + AllTrim((cAlias)->FI0_ARQ) + CRLF + ;
            "Data Processamento: " + DtoC((cAlias)->FI0_DTPRC)
    EndIf

    (cAlias)->(DbCloseArea())

Return cRet

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  RecITC  º Autor:Eduardo Bego Mantoan  º Data ³  14/01/2026   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Retorna dados do cliente/titulo                    		  º±±
±±º          ³ Financeiro                           					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
/*/{Protheus.doc} fDescrStatusZI1
MIT044/GAP019 (ID213) - 3.10: mapeia o codigo do campo NOVO ZI1_XCODST
(dominio criado no Configurador) para o texto descritivo exibido ao
usuario. O ZI1_STATUS original NAO foi alterado - continua sendo
exibido a parte, como campo de observacao livre (ver "Obs.:" na tela).
Codigos do ZI1_XCODST: 0=Entrada Confirmada;1=Baixado c/Credito;
2=Baixado s/Credito;3=Rejeitado;4=Duplicado;5=Nao Encontrado;
6=Aguardando Compensacao.
@type  Static Function
@author Wanderley M Silva
@since 27/08/2026
/*/
Static Function fDescrStatusZI1(cStatus)
	Local cRet := ""

	Do Case
		Case AllTrim(cStatus) == "0"
			cRet := "Entrada Confirmada"
		Case AllTrim(cStatus) == "1"
			cRet := "Titulo baixado com credito gerado"
		Case AllTrim(cStatus) == "2"
			cRet := "Titulo baixado sem credito gerado"
		Case AllTrim(cStatus) == "3"
			cRet := "Rejeitado"
		Case AllTrim(cStatus) == "4"
			cRet := "Registro duplicado"
		Case AllTrim(cStatus) == "5"
			cRet := "Titulo nao encontrado"
		Case AllTrim(cStatus) == "6"
			cRet := "Aguardando Compensacao"
		Case AllTrim(cStatus) == "7" // Chamado 001021
			cRet := "Pago/baixado no banco, titulo aberto no Protheus"
		OtherWise
			// Registro anterior a padronizacao do dominio - exibe o texto bruto
			cRet := AllTrim(cStatus)
	EndCase

Return cRet

/*/{Protheus.doc} fPendRes
Chamado 001021 - indica se o registro exige tratativa (icone vermelho na
arvore). Com o campo ZI1_XTRAT: pendente = "P". Sem o campo: codigo fora
de 0/1/2 (comparacao exata).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cCod , Character, ZI1_XCODST
@param   cTrat, Character, ZI1_XTRAT
@return  Logical, .T. se pendente
/*/
Static Function fPendRes(cCod, cTrat)
	cCod  := AllTrim(cValToChar(cCod))
	cTrat := AllTrim(cValToChar(cTrat))

	If ZI1->(FieldPos("ZI1_XTRAT")) > 0
		// Chamado 001021 - G/A/C (tratativa em andamento) tambem sao pendentes
		Return cTrat == "P" .Or. cTrat == "G" .Or. cTrat == "A" .Or. cTrat == "C"
	EndIf

Return !(cCod == "0" .Or. cCod == "1" .Or. cCod == "2")

Static Function RecITC(cTFil,cNum,cParcela,cTipo) 
	
	Local cQuery 	:= ""
	Local cAlias 	
	Local aRet		:= {}
	
	Default cTFil 	:= ""
	Default cNum 	:= ""
	Default cParcela:= ""
	Default cTipo	:= ""
	
	If !Empty(cNum)
	
		cAlias := GetNextAlias()
		
		cQuery := " Select A1_NREDUZ,A1_COD,A1_LOJA,E1_XCONVEN,E1_PREFIXO,E1_NUM,E1_PARCELA,E1_TIPO "
		cQuery += " From "+ RetSqlName("SE1")+" SE1 "
		cQuery += " Inner Join "+ RetSqlName("SA1")+" SA1 on A1_COD = E1_CLIENTE and A1_LOJA = E1_LOJA and SA1.D_E_L_E_T_ = ' ' "
		cQuery += " Where SE1.D_E_L_E_T_ = ' ' "
		cQuery += " And E1_FILIAL = '"+ cTFil +"' "
		cQuery += " And E1_NUM = '"+ cNum +"' "
		
		If !Empty(cParcela)
			cQuery += " And E1_PARCELA = '"+ cParcela +"' "
		EndIf
		
		If !Empty(cTipo)
			cQuery += " And E1_TIPO = '"+ cTipo +"' "
		EndIf
		
		DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cAlias),.F.,.T.)

		If (cAlias)->(!Eof())
			aAdd(aRet,(cAlias)->A1_NREDUZ)
			aAdd(aRet,(cAlias)->A1_COD + (cAlias)->A1_LOJA)
			aAdd(aRet,(cAlias)->E1_XCONVEN)
		EndIf 
		
		(cAlias)->(DbCloseArea())
	EndIf 
	
Return aRet
