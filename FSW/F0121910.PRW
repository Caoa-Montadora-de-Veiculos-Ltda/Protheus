//Bibliotecas
#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "FWBROWSE.CH"

// PREMISSA (f) - a confirmar com o Joni: a Ação é escolhida ANTES de abrir a tela
// de inclusão (o MVC monta os campos da ação ao abrir a View).
// .T. = um item "Incluir" que pergunta a ação; .F. = um item de menu por ação
// ("Incluir Claim", "Incluir Garantia", "Incluir Reembolso"). Troca só aqui.
#define F10_PERGUNTA    .T.
// ID do modelo MVC: não pode começar pelas 8 letras de uma User Function
// (lição do EIC08: o MVC executa ExecBlock(<ID do modelo>)).
#define F10_MODELO      "F2191MDL"
#define F10_TITULO      "Claim, Garantia e Reembolso"

Static __nAcaoInc   := 0    // ação escolhida para a inclusão (0 = ler da P56 posicionada)
Static __cMsgOk     := ""   // mensagem de sucesso da inclusão (mostrada depois da tela)
Static __oBrwF10    := Nil  // browse ativo, para a Pesquisar Referência posicionar (chamado 001003)

/*/{Protheus.doc} F0121910
    Claim, Garantia e Reembolso (antes "Controle Fin Import")
    EIC09-ID01219 (MIT041 - Claim Garantia Reembolso), GAP ID 219

    Cópia do F0121801 (Repatriamento de Pedido, EIC06, versão de 20/10/2026,
    Gisele Morais / Alexandre Caetano) em fonte próprio, sobre a mesma P56.
    O Repatriamento não muda. Regras por ação, motor do título e trava do
    SIGAFIN na biblioteca F0121911; rastro P55 no F0121912.

    Tabelas P56, SE1, SE5, P55

@author     Joni
@since      20/10/2026
@version    12.1.2510
@type       User function
@history    20/10/2026; Joni; Criação a partir do F0121801 de 20/10/2026: browse só das ações do EIC09
            (Claim, Garantia, Reembolso), Incluir com escolha da ação, campos e obrigatórios por ação,
            sem Invoice, transação com rastro P55 na inclusão, alteração, exclusão, liquidação e estorno,
            número do título só leitura e ConfirmSX8 no sucesso, Liquidar/Estornar recusam Garantia.
@history    31/10/2026; Joni; EIC10 ID 01223: Incluir e Visualizar Taxas/IOF.
@history    05/11/2026; Joni; Taxas/IOF passa a usar a rotina da base da CAOA de 05/11 (U_F0122310(.F.), mesma
            chamada do F0121801): um item "Tarifas/IOF" no lugar de Incluir e Visualizar.
@history    10/11/2026; Joni; Retorno da CAOA (Alexandre): sem o grupo "Dados do Título" na tela (fica Dados
            Gerais e Liquidação, como no Repatriamento) e moeda estrangeira sem taxa do dia (dDataBase)
            recusada na digitação da moeda e na confirmação. Liquidação com o ParamBox igual ao do
            Repatriamento (mesma ordem e campos, contrato não obrigatório, taxa contratada começando em
            zero) e banco, agência e conta exigidos só quando o motivo movimenta banco (Dação não).
@history    11/11/2026; Joni; Retorno da CAOA (Alexandre, lista de incidentes): título "Claim, Garantia e
            Reembolso"; validações dos campos e da confirmação avisam pelo oModel:SetErrorMessage (o Help
            dentro do valid saía junto com o "Valor inválido" do MVC: dois avisos); sem Desconto na tela;
            Taxa Moeda só leitura (vem do gatilho da moeda); importador valida só o código e a loja valida o
            bloqueio; HAWB antes do PO/PI, PO só do embarque (consulta F219W2 filtrada) e trocar o embarque
            limpa o PO, nas três ações (sai o gatilho embarque -> PO); Referência (P56_E1XREF) em Dados
            Gerais, digitável na inclusão e na alteração e levada ao título (E1_XREFER).
@history    25/11/2026; Joni; Chamado 001010 (Alexandre): Claim com a estrutura da tela do Reembolso (Chassis e
            Referência; embarque e PO/PI não obrigatórios) e Claim Number (P56_NRCLAI) obrigatório; Série da NF do
            Reembolso (P56_REESER); Invoice (P56_INVOIC) nas três ações, com lupa e validação só da existência;
            colunas Claim Number, Série NF e Invoice no browse; históricos novos (F0121911 "HIST"); Outras
            Ações > Anexar Documento (banco de conhecimento, MsDocument). A rotina exige os campos novos da P56
            (UPD do chamado 001010) para abrir.
@history    09/12/2026; Joni; Chamado 001055 (Érika): Liquidar (Claim/Reembolso) com o campo Valor em R$ (Valor x
            Taxa Contratada, recalculado ao digitar a taxa) e Estorno Liquidar mostrando a taxa e o valor em R$ da
            liquidação que será estornada.
@history    18/12/2026; Joni; Chamado 001081 (Alexandre): colunas C. Custo e C. Lucro do browse com o tamanho do
            dicionário (11); Item Contábil (P56_ITEMCT) digitável na inclusão e na alteração; a inclusão e a
            alteração levam ao título Conta Contábil, Centro de Custo, Centro de Lucro e Item Contábil (F10CtbTit).
/*/
User Function F0121910()
    Local oBrowse   := Nil
    Local aAcoes    := {}

    If !FWAliasInDic("P56")
        Help(,, "F0121910",, "A tabela P56 (Controle Financeiro Importação) não existe neste ambiente.", 1, 0,,,,,, ;
            {"Aplique o dicionário do projeto (Gestor de Ambiente) antes de usar a rotina."})
        Return Nil
    EndIf

    //Campos do EIC09 na P56 (pacote 000127): sem eles o modelo não abre
    If P56->(FieldPos("P56_W6HAWB")) == 0 .Or. P56->(FieldPos("P56_CHASSI")) == 0 .Or. P56->(FieldPos("P56_REFERE")) == 0 .Or. ;
       P56->(FieldPos("P56_REEMBO")) == 0 .Or. P56->(FieldPos("P56_OBSCLM")) == 0 .Or. P56->(FieldPos("P56_VLCRUZ")) == 0
        Help(,, "F0121910",, "A P56 deste ambiente não tem os campos do Claim, Garantia e Reembolso (embarque, chassi, referência, NF, observações).", 1, 0,,,,,, ;
            {"Aplique o dicionário do projeto 000127 (Gestor de Ambiente) antes de usar a rotina."})
        Return Nil
    EndIf

    //Campos do chamado 001010 (Claim Number, Série da NF do Reembolso e Invoice)
    If P56->(FieldPos("P56_NRCLAI")) == 0 .Or. P56->(FieldPos("P56_REESER")) == 0 .Or. P56->(FieldPos("P56_INVOIC")) == 0
        Help(,, "F0121910",, "A P56 deste ambiente não tem os campos Claim Number (P56_NRCLAI), Série NF (P56_REESER) e Invoice (P56_INVOIC).", 1, 0,,,,,, ;
            {"Aplique o update de dicionário do chamado 001010 (Gestor de Ambiente) antes de usar a rotina."})
        Return Nil
    EndIf

    aAcoes          := U_F0121911("ACOES")

    //Criacao do objeto Browse
    oBrowse := FWMBrowse():New()

    //Seta o Alias Browse
    oBrowse:SetAlias("P56")

    //Seta a descricao do Browse
    oBrowse:SetDescription(F10_TITULO)
    oBrowse:SetMenuDef("F0121910")
    oBrowse:SetMainProc("F0121910")

    //Só as ações do EIC09 (o Repatriamento não aparece)
    oBrowse:SetFilterDefault("!Empty(P56_ACAO) .And. AllTrim(P56_ACAO) $ '" + aAcoes[1] + "|" + aAcoes[2] + "|" + aAcoes[3] + "'")

    //Sem "Compensado": só o Repatriamento compensa (P-12)
    oBrowse:AddLegend( " Empty(P56->P56_E1BAIX)"    , "GREEN", "Aberto"     )   //Aberto
    oBrowse:AddLegend( "!Empty(P56->P56_E1BAIX)"    , "BLUE" , "Liquidado"  )   //Liquidado

    //Colunas da Prévia (Ação, Situação, Título, PO/PI, HAWB, Chassis, Referência, NF Reemb., Emissão, Vencto, Moeda,
    //Valor, Importador, Histórico, Dt Liq.); Referência (P56_REFERE) desde o chamado 001003
    //Colunas por código (D-01 do teste 21/10): P56_W6HAWB, P56_CHASSI, P56_REEMBO e P56_E1HIST têm X3_BROWSE = N
    //no pacote 000127 e o SetOnlyFields ignora campo fora do browse. A filial não aparece no browse.
    oBrowse:SetOnlyFields({"P56_FILIAL"})
    oBrowse:SetColumns(F10ColBrw())

    //Chamado 001003: a tela muda de campos conforme a Ação do lançamento (ViewDef por F10AcaoCtx). Com o cache
    //da ViewDef (padrão do FWMBrowse), a primeira tela aberta na sessão servia para as outras: depois de um Claim,
    //a Garantia abria com os campos do Claim, sem a Referência (P56_REFERE). Sem cache, cada abertura monta a sua.
    oBrowse:SetCacheView(.F.)

    //Chamado 001003 (item 2): pesquisa pela Referência (P56_REFERE) em Outras Ações > "Pesquisar Referência"
    //(U_F01219PR). A P56 não tem índice com a Referência; a pesquisa é por parte do texto, sem dicionário novo,
    //e posiciona este browse no lançamento escolhido
    __oBrwF10           := oBrowse

    //Ativa o Browse
    oBrowse:Activate()

Return (oBrowse)
/*/{Protheus.doc} F10Sit
    Situação do lançamento posicionado (coluna do browse)

@author Joni
@since  20/10/2026
@type   Static Function
@return character, Aberto ou Liquidado
/*/
Static Function F10Sit()
Return IIf(Empty(P56->P56_E1BAIX), "Aberto", "Liquidado")
/*/{Protheus.doc} F10ColBrw
    Colunas do browse, na ordem da Prévia 6.1: Ação, Situação, Título, PO/PI,
    HAWB, Chassis, Referência (chamado 001003), NF Reemb., Emissão, Vencto,
    Moeda, Valor, Importador, Histórico, Dt Liq. Número à direita, data e
    código curto centralizados.

@author Joni
@since  21/10/2026
@type   Static Function
@return array, FWBrwColumn
/*/
Static Function F10ColBrw()
    Local aCol      := {}
    Local aDef      := {}
    Local nI        := 0
    Local oCol      := Nil
    Local cPicVal   := AllTrim(GetSX3Cache("P56_E1VALO", "X3_PICTURE"))

    //            título         bloco de dados              tipo tamanho alinhamento           máscara
    aAdd( aDef, { "Ação"       , {|| P56->P56_ACAO }       , "C", 8 , CONTROL_ALIGN_LEFT , "" } )
    aAdd( aDef, { "Situação"   , {|| F10Sit() }            , "C", 8 , CONTROL_ALIGN_LEFT , "" } )
    aAdd( aDef, { "Título"     , {|| P56->P56_E1NUM }      , "C", 6 , "CENTER"           , "" } )
    aAdd( aDef, { "PO/PI"      , {|| P56->P56_PO_NUM }     , "C", 10, CONTROL_ALIGN_LEFT , "" } )
    aAdd( aDef, { "HAWB"       , {|| P56->P56_W6HAWB }     , "C", 11, CONTROL_ALIGN_LEFT , "" } )
    aAdd( aDef, { "Chassis"    , {|| P56->P56_CHASSI }     , "C", 14, CONTROL_ALIGN_LEFT , "" } )
    //Chamado 001003 (24/11/2026): Referência da Garantia e do Reembolso (P56_REFERE, C 80) no browse
    aAdd( aDef, { "Referência" , {|| AllTrim(P56->P56_REFERE) }, "C", 30, CONTROL_ALIGN_LEFT , "" } )
    //Chamado 001010: Claim Number, Série da NF do Reembolso e Invoice
    If P56->(FieldPos("P56_NRCLAI")) > 0
        aAdd( aDef, { "Claim Number", {|| AllTrim(P56->P56_NRCLAI) }, "C", 20, CONTROL_ALIGN_LEFT , "" } )
    EndIf
    aAdd( aDef, { "NF Reemb."  , {|| P56->P56_REEMBO }     , "C", 9 , CONTROL_ALIGN_LEFT , "" } )
    If P56->(FieldPos("P56_REESER")) > 0
        aAdd( aDef, { "Série NF"   , {|| P56->P56_REESER }     , "C", 3 , "CENTER"           , "" } )
    EndIf
    If P56->(FieldPos("P56_INVOIC")) > 0
        aAdd( aDef, { "Invoice"    , {|| AllTrim(P56->P56_INVOIC) }, "C", 20, CONTROL_ALIGN_LEFT , "" } )
    EndIf
    aAdd( aDef, { "Emissão"    , {|| P56->P56_E1EMIS }     , "D", 8 , "CENTER"           , "" } )
    aAdd( aDef, { "Vencto"     , {|| P56->P56_E1VENC }     , "D", 8 , "CENTER"           , "" } )
    aAdd( aDef, { "Moeda"      , {|| P56->P56_E1MOED }     , "C", 5 , "CENTER"           , "" } )
    aAdd( aDef, { "Valor"      , {|| P56->P56_E1VALO }     , "N", 10, CONTROL_ALIGN_RIGHT, IIf(Empty(cPicVal), "@E 999,999,999.99", cPicVal) } )
    //Chamado 001061: Taxa, Valor em R$, Centro de Custo, Conta Contábil e Centro de Lucro
    aAdd( aDef, { "Taxa"       , {|| P56->P56_E1TXIN }     , "N", 11, CONTROL_ALIGN_RIGHT, "@E 9,999.99999" } )
    aAdd( aDef, { "Valor R$"   , {|| P56->P56_VLCRUZ }     , "N", 12, CONTROL_ALIGN_RIGHT, "@E 999,999,999.99" } )
    If P56->(FieldPos("P56_CCUSTO")) > 0
        aAdd( aDef, { "C. Custo"   , {|| P56->P56_CCUSTO }     , "C", TamSX3("P56_CCUSTO")[1], CONTROL_ALIGN_LEFT , "" } )   //chamado 001081: largura pelo dicionario
    EndIf
    If P56->(FieldPos("P56_CONTAB")) > 0
        aAdd( aDef, { "Conta Contábil", {|| P56->P56_CONTAB }  , "C", 20, CONTROL_ALIGN_LEFT , "" } )
    EndIf
    If P56->(FieldPos("P56_CLVL")) > 0
        aAdd( aDef, { "C. Lucro"   , {|| P56->P56_CLVL }       , "C", TamSX3("P56_CLVL")[1], CONTROL_ALIGN_LEFT , "" } )   //chamado 001081: largura pelo dicionario
    EndIf
    aAdd( aDef, { "Importador" , {|| AllTrim(P56->P56_E1CLIE) + "/" + P56->P56_E1LOJA }, "C", 8 , CONTROL_ALIGN_LEFT, "" } )
    aAdd( aDef, { "Histórico"  , {|| P56->P56_E1HIST }     , "C", 40, CONTROL_ALIGN_LEFT , "" } )   //N-1: 40 posições (E1_HIST)
    aAdd( aDef, { "Dt Liq."    , {|| P56->P56_E1BAIX }     , "D", 8 , "CENTER"           , "" } )

    For nI := 1 To Len( aDef )
        oCol := FWBrwColumn():New()
        oCol:SetTitle( aDef[nI][1] )
        oCol:SetData( aDef[nI][2] )
        oCol:SetType( aDef[nI][3] )
        oCol:SetSize( aDef[nI][4] )
        oCol:SetAlign( aDef[nI][5] )
        oCol:SetPicture( aDef[nI][6] )
        If aDef[nI][3] == "N"
            oCol:SetDecimal( 2 )
        EndIf
        aAdd( aCol, oCol )
    Next nI

Return aCol
/*/{Protheus.doc} MenuDef
Menu de opcoes MVC

@author Joni
@since  20/10/2026
/*/
Static Function MenuDef()
    Local aRotMnu := {}

    ADD OPTION aRotMnu TITLE 'Pesquisar'            ACTION 'PesqBrw'            OPERATION 1 ACCESS 0
    ADD OPTION aRotMnu TITLE 'Pesquisar Referência' ACTION 'U_F01219PR'         OPERATION 1 ACCESS 0   //chamado 001003
    ADD OPTION aRotMnu TITLE 'Visualizar'           ACTION 'VIEWDEF.F0121910'   OPERATION 2 ACCESS 0
    If F10_PERGUNTA
        ADD OPTION aRotMnu TITLE 'Incluir'          ACTION 'U_F01219IN'         OPERATION 3 ACCESS 0
    Else
        ADD OPTION aRotMnu TITLE 'Incluir Claim'    ACTION 'U_F01219IN(1)'      OPERATION 3 ACCESS 0
        ADD OPTION aRotMnu TITLE 'Incluir Garantia' ACTION 'U_F01219IN(2)'      OPERATION 3 ACCESS 0
        ADD OPTION aRotMnu TITLE 'Incluir Reembolso' ACTION 'U_F01219IN(3)'      OPERATION 3 ACCESS 0
    EndIf

    ADD OPTION aRotMnu TITLE 'Alterar'              ACTION 'VIEWDEF.F0121910'   OPERATION 4 ACCESS 0
    ADD OPTION aRotMnu TITLE 'Excluir'              ACTION 'VIEWDEF.F0121910'   OPERATION 5 ACCESS 0

    //Plus 2 (Joni 21/10): o FWMBrowse não muda o menu por registro; os itens dizem a quem servem e a
    //recusa da Garantia continua no F01219LQ/F01219EL (a Garantia é baixada pelo lote F0121913)
    ADD OPTION aRotMnu TITLE 'Liquidar (Claim/Reembolso)'          ACTION 'U_F01219LQ'  OPERATION 4 ACCESS 0
    ADD OPTION aRotMnu TITLE 'Estorno Liquidar (Claim/Reembolso)'  ACTION 'U_F01219EL'  OPERATION 4 ACCESS 0

    ADD OPTION aRotMnu TITLE 'Rastro'               ACTION 'U_F01219RS'         OPERATION 2 ACCESS 0
    //Chamado 001010: anexos do lançamento no banco de conhecimento do Protheus (como o EIC08)
    ADD OPTION aRotMnu TITLE 'Anexar Documento'     ACTION 'U_F01219AN'         OPERATION 4 ACCESS 0
    //Chamado 001061: importação de Garantias por .csv (não há mais Schedule). Operação 3: exige o direito de incluir
    ADD OPTION aRotMnu TITLE 'Importar CSV'         ACTION 'U_F0121916'         OPERATION 3 ACCESS 0
    ADD OPTION aRotMnu TITLE 'Tarifas/IOF'          ACTION 'U_F0122310(.F.)'    OPERATION 4 ACCESS 0
    ADD OPTION aRotMnu TITLE 'Legenda'              ACTION 'U_F01219LG'         OPERATION 8 ACCESS 0

Return aRotMnu
/*/{Protheus.doc} F01219IN
    Incluir: escolhe a Ação (Claim, Garantia ou Reembolso) e só então abre a
    tela já com os campos da ação. PREMISSA (f) - a confirmar.
    Valida os parâmetros da ação antes de abrir (parâmetro vazio ou inválido:
    Help e a inclusão não abre).

@author Joni
@since  20/10/2026
@type   User Function
@param  xAcao, variant, 1 Claim, 2 Garantia, 3 Reembolso; outro valor = pergunta
@return nil
/*/
User Function F01219IN(xAcao)
    Local aPar      := {}
    Local cAcao     := ""
    Local nAcao     := 0
    Local nRet      := 0

    Private INCLUI  := .T.
    Private ALTERA  := .F.

    If ValType(xAcao) == "N" .And. xAcao >= 1 .And. xAcao <= 3
        nAcao       := xAcao
    Else
        nAcao       := F10EscAcao()
    EndIf

    If nAcao == 0
        Return Nil
    EndIf

    aPar            := U_F0121911("PARAM", nAcao)
    If !aPar[1]
        Help(,, "F0121910",, aPar[6], 1, 0,,,,,, {aPar[7]})
        Return Nil
    EndIf

    cAcao           := U_F0121911("ACOES")[nAcao]
    __nAcaoInc      := nAcao
    __cMsgOk        := ""

    //Plus 4: a janela junta este título com a descrição do modelo ("Controle Fin Import - <ação>"); antes repetia
    nRet            := FWExecView("Incluir", "F0121910", MODEL_OPERATION_INSERT)

    __nAcaoInc      := 0

    If nRet == 0 .And. !Empty(__cMsgOk)
        FWAlertSuccess(__cMsgOk, F10_TITULO + " - " + cAcao)
    EndIf
    __cMsgOk        := ""

Return Nil
/*/{Protheus.doc} F10EscAcao
    Pergunta a Ação antes da inclusão (PREMISSA (f), isolada aqui).

@author Joni
@since  20/10/2026
@type   Static Function
@return numeric, 1 Claim, 2 Garantia, 3 Reembolso, 0 = cancelou
/*/
Static Function F10EscAcao()
    Local aPar      := {}
    Local aRet      := {}
    Local nRet      := 0

    // Tipo 3 (radio): tipo, descrição, inicial, opções, tamanho, validação, obrigatório
    aAdd(aPar, {3, "Ação", 1, U_F0121911("ACOES"), 80, "", .T.})

    If ParamBox(aPar, F10_TITULO + " - Incluir", @aRet, , , .T., , , , , .F., .F.)
        If ValType(aRet[1]) == "N"
            nRet    := aRet[1]
        Else
            nRet    := Val(cValToChar(aRet[1]))
        EndIf
    EndIf

    If nRet < 1 .Or. nRet > 3
        nRet        := 0
    EndIf

Return nRet
/*/{Protheus.doc} F10AcaoCtx
    Ação da tela: na inclusão, a escolhida no F01219IN; nas demais operações,
    a do lançamento posicionado (P56_ACAO).
    Rotina automática (integração/bancada, sem tela): defina antes do
    FWLoadModel("F0121910") a variável Private nF219Acao (1, 2 ou 3) e INCLUI.

@author Joni
@since  20/10/2026
@type   Static Function
@return numeric, 1 Claim, 2 Garantia, 3 Reembolso, 0 = desconhecida
/*/
Static Function F10AcaoCtx()
    Local nRet      := 0

    If Type("nF219Acao") == "N" .And. nF219Acao >= 1 .And. nF219Acao <= 3 .And. Type("INCLUI") == "L" .And. INCLUI
        nRet        := nF219Acao
    ElseIf __nAcaoInc > 0 .And. Type("INCLUI") == "L" .And. INCLUI
        nRet        := __nAcaoInc
    ElseIf Select("P56") > 0 .And. !P56->(Eof())
        nRet        := U_F0121911("ACAOIDX", P56->P56_ACAO)
    EndIf

Return nRet
/*/{Protheus.doc} F10Oper
    Operação do modelo ativo.

@author Joni
@since  20/10/2026
@type   Static Function
@return numeric, operação (MODEL_OPERATION_*), 0 sem modelo
/*/
Static Function F10Oper()
    Local oMdl      := FWModelActive()
    Local nRet      := 0

    If ValType(oMdl) == "O"
        nRet        := oMdl:GetOperation()
    EndIf

Return nRet
/*/{Protheus.doc} ModelDef
Modelo de dados MVC: estrutura completa da P56; obrigatório e when por ação;
P56_ACAO, prefixo, natureza, tipo, Tipo Doc CAOA, parcela e número do título
só leitura, vindos do parâmetro da ação.

@author Joni
@since  20/10/2026
/*/
Static Function ModelDef()
    // Cria a estrutura a ser usada no Modelo de Dados
    // lViewUsado = .F.: o pacote 000127 grava P56_W6HAWB, CHASSI, REFERE, REEMBO, OBSCLM/GRT/REE e W6RECN como
    // "não usados" (X3_USADO); com o padrão (.T.) o FWFormStruct não traria esses campos para a cópia
    Local oStruP56      := FWFormStruct(1, "P56", /*bAvalCampo*/, .F.)
    Local nAcao         := F10AcaoCtx()
    Local aPar          := {.F., "", "", "", "", "", ""}
    Local aObrig        := {}
    Local aFlds         := {}
    Local aRotulo       := {}
    Local cAcao         := ""
    Local cCpoObs       := ""
    Local nI            := 0
    Local bNunca        := {|| .F. }
    Local bInclui       := {|| F10Oper() == MODEL_OPERATION_INSERT }
    Local bIncAlt       := {|| F10Oper() == MODEL_OPERATION_INSERT .Or. F10Oper() == MODEL_OPERATION_UPDATE }
    Local bPreValidacao := {|oMdl| F10PreVld( oMdl, nAcao ) }
    Local bVldMoe       := Nil
    Local oModel        := MPFormModel():New(F10_MODELO, , {|oMdl| F10TudoOk(oMdl, nAcao)}, {|oMdl| F10Commit( oMdl, nAcao ) } )

    If nAcao > 0
        cAcao           := U_F0121911("ACOES")[nAcao]
        aPar            := U_F0121911("PARAM", nAcao)
        aObrig          := U_F0121911("OBRIG", nAcao)
        cCpoObs         := U_F0121911("CPOOBS", nAcao)
    EndIf

    oModel:SetVldActivate( bPreValidacao )

    //WHEN e OBRIGAT: nada editável nem obrigatório por padrão; abaixo, o que a ação libera
    aFlds               := oStruP56:GetFields()
    For nI := 1 To Len(aFlds)
        oStruP56:SetProperty( aFlds[nI][MODEL_FIELD_IDFIELD], MODEL_FIELD_WHEN    , bNunca )
        oStruP56:SetProperty( aFlds[nI][MODEL_FIELD_IDFIELD], MODEL_FIELD_OBRIGAT , .F.    )
    Next nI

    //Editáveis só na inclusão
    oStruP56:SetProperty( 'P56_PO_NUM'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_W6HAWB'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_E1EMIS'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_E1MOED'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_E1VALO'  ,MODEL_FIELD_WHEN   ,bInclui )   //valor nunca muda depois
    oStruP56:SetProperty( 'P56_E1DESC'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_E1CLIE'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_E1LOJA'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_E1TXIN'  ,MODEL_FIELD_WHEN   ,bInclui )   //gatilho da moeda sugere; digitável na inclusão (chamado 001061)
    //Chamado 001061: Centro de Custo, Conta Contábil e Centro de Lucro (classe de valor), depois do UPD
    //Chamado 001081: Item Contábil (P56_ITEMCT), UPD do projeto 000127 de 18/12/2026
    For nI := 1 To 4
        If oStruP56:HasField({"P56_CCUSTO", "P56_CONTAB", "P56_CLVL", "P56_ITEMCT"}[nI])
            oStruP56:SetProperty( {"P56_CCUSTO", "P56_CONTAB", "P56_CLVL", "P56_ITEMCT"}[nI], MODEL_FIELD_WHEN, bIncAlt )
        EndIf
    Next nI
    //Valor em R$ recebe o gatilho (valor x taxa) na inclusão; na tela continua só leitura (ViewDef)
    oStruP56:SetProperty( 'P56_VLCRUZ'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_E1XREF'  ,MODEL_FIELD_WHEN   ,bIncAlt )   //Referência do título: inclusão e alteração (11/11)
    oStruP56:SetProperty( 'P56_E1TXIN'  ,MODEL_FIELD_VALID  ,{|| oModel:GetValue('MODEL_P56','P56_E1TXIN') > 0 .And. ;
                                                                ( AllTrim(oModel:GetValue('MODEL_P56','P56_E1MOED')) <> "R$" .Or. oModel:GetValue('MODEL_P56','P56_E1TXIN') == 1 ) } )
    //Moeda estrangeira só com taxa do dia (dDataBase) cadastrada; mantém a validação que o campo já tinha
    bVldMoe             := oStruP56:GetProperty( 'P56_E1MOED', MODEL_FIELD_VALID )
    oStruP56:SetProperty( 'P56_E1MOED'  ,MODEL_FIELD_VALID  ,{|a, b, c, d| IIf(ValType(bVldMoe) == "B", Eval(bVldMoe, a, b, c, d), .T.) .And. ;
                                                                F10VldMoe( oModel, .T. ) } )
    //Chamado 001010: Chassis e Referência nas três ações (o Claim com a estrutura do Reembolso)
    oStruP56:SetProperty( 'P56_CHASSI'  ,MODEL_FIELD_WHEN   ,bInclui )
    oStruP56:SetProperty( 'P56_REFERE'  ,MODEL_FIELD_WHEN   ,bInclui )   //digitável (decisão do cliente 20/10)
    If nAcao == 1 .And. oStruP56:HasField('P56_NRCLAI')
        oStruP56:SetProperty( 'P56_NRCLAI'  ,MODEL_FIELD_WHEN   ,bInclui )   //Claim Number (chamado 001010)
    EndIf
    If nAcao == 3
        oStruP56:SetProperty( 'P56_REEMBO'  ,MODEL_FIELD_WHEN   ,bInclui )
        If oStruP56:HasField('P56_REESER')
            oStruP56:SetProperty( 'P56_REESER'  ,MODEL_FIELD_WHEN   ,bInclui )   //Série da NF (chamado 001010)
        EndIf
    EndIf
    //Invoice (chamado 001010): não obrigatória, na inclusão e na alteração (não vai ao título)
    If oStruP56:HasField('P56_INVOIC')
        oStruP56:SetProperty( 'P56_INVOIC'  ,MODEL_FIELD_WHEN   ,bIncAlt )
        oStruP56:SetProperty( 'P56_INVOIC'  ,MODEL_FIELD_VALID  ,{|| F10VldRes( oModel, 'P56_INVOIC', U_F0121911("VLDINV", ;
                                                                    oModel:GetValue('MODEL_P56','P56_INVOIC')) ) } )
    EndIf

    //Destinos de gatilho (histórico, nome do cliente, descrição da moeda): o gatilho precisa do campo
    //liberado no modelo; na View eles são só leitura (X3_VISUAL V e MVC_VIEW_CANCHANGE)
    oStruP56:SetProperty( 'P56_E1HIST'  ,MODEL_FIELD_WHEN   ,bIncAlt )
    oStruP56:SetProperty( 'P56_NOMCLI'  ,MODEL_FIELD_WHEN   ,bIncAlt )
    oStruP56:SetProperty( 'P56_DESMOE'  ,MODEL_FIELD_WHEN   ,bIncAlt )

    //Editáveis na inclusão e na alteração (P-08: vencimento, vencimento real e observação da ação)
    oStruP56:SetProperty( 'P56_E1VENC'  ,MODEL_FIELD_WHEN   ,bIncAlt )
    oStruP56:SetProperty( 'P56_E1VREA'  ,MODEL_FIELD_WHEN   ,bIncAlt )
    If !Empty(cCpoObs)
        oStruP56:SetProperty( cCpoObs   ,MODEL_FIELD_WHEN   ,bIncAlt )
    EndIf

    //Rótulos da Prévia (só neste modelo; o dicionário e o Repatriamento não mudam)
    aRotulo             := U_F0121911("CAMPOS", nAcao)
    For nI := 1 To Len(aRotulo)
        If oStruP56:HasField(aRotulo[nI][1])
            oStruP56:SetProperty( aRotulo[nI][1], MODEL_FIELD_TITULO, aRotulo[nI][3] )
        EndIf
    Next nI

    //OBRIGAT por ação
    For nI := 1 To Len(aObrig)
        If oStruP56:HasField(aObrig[nI])
            oStruP56:SetProperty( aObrig[nI], MODEL_FIELD_OBRIGAT, .T. )
        EndIf
    Next nI

    //INICIALIZADOR PADRÃO (o X3_RELACAO aponta para os parâmetros do Repatriamento)
    oStruP56:SetProperty( 'P56_ACAO'    ,MODEL_FIELD_INIT   ,{|| cAcao   } )
    oStruP56:SetProperty( 'P56_E1PREF'  ,MODEL_FIELD_INIT   ,{|| PadR(aPar[2], TamSX3("P56_E1PREF")[1]) } )
    oStruP56:SetProperty( 'P56_E1NATU'  ,MODEL_FIELD_INIT   ,{|| PadR(aPar[3], TamSX3("P56_E1NATU")[1]) } )
    oStruP56:SetProperty( 'P56_E1TIPO'  ,MODEL_FIELD_INIT   ,{|| PadR(aPar[4], TamSX3("P56_E1TIPO")[1]) } )
    oStruP56:SetProperty( 'P56_E1XTPS'  ,MODEL_FIELD_INIT   ,{|| PadR(aPar[5], TamSX3("P56_E1XTPS")[1]) } )
    oStruP56:SetProperty( 'P56_E1PARC'  ,MODEL_FIELD_INIT   ,{|| "01" } )

    //VALID
    //Valid sem Help: a mensagem vai ao modelo (SetErrorMessage) e o MVC mostra um aviso só (retorno da CAOA, 11/11)
    oStruP56:SetProperty( 'P56_E1VENC'  ,MODEL_FIELD_VALID  ,{|| oModel:GetValue('MODEL_P56','P56_E1VENC')  >= oModel:GetValue('MODEL_P56','P56_E1EMIS') .Or. ;
                                                                F10Erro( oModel, 'P56_E1VENC', "Vencimento menor que a emissão.", ;
                                                                "Informe um vencimento igual ou posterior à emissão." ) }  )
    oStruP56:SetProperty( 'P56_E1VREA'  ,MODEL_FIELD_VALID  ,{|| oModel:GetValue('MODEL_P56','P56_E1VREA')  >= oModel:GetValue('MODEL_P56','P56_E1VENC') .Or. ;
                                                                F10Erro( oModel, 'P56_E1VREA', "Vencimento real menor que o vencimento.", ;
                                                                "Informe um vencimento real igual ou posterior ao vencimento." ) }  )
    oStruP56:SetProperty( 'P56_PO_NUM'  ,MODEL_FIELD_VALID  ,{|| F10VldRes( oModel, 'P56_PO_NUM', U_F0121911("VLDPOM", ;
                                                                oModel:GetValue('MODEL_P56','P56_PO_NUM'), oModel:GetValue('MODEL_P56','P56_W6HAWB')) ) } )
    oStruP56:SetProperty( 'P56_W6HAWB'  ,MODEL_FIELD_VALID  ,{|| F10VldW6( oModel, nAcao ) } )
    //Código: só se existe; o bloqueio é da loja (com a loja 01 bloqueada o usuário precisa chegar na loja 02)
    oStruP56:SetProperty( 'P56_E1CLIE'  ,MODEL_FIELD_VALID  ,{|| F10VldRes( oModel, 'P56_E1CLIE', U_F0121911("VLDCOD", ;
                                                                oModel:GetValue('MODEL_P56','P56_E1CLIE')) ) } )
    oStruP56:SetProperty( 'P56_E1LOJA'  ,MODEL_FIELD_VALID  ,{|| Empty(oModel:GetValue('MODEL_P56','P56_E1LOJA')) .Or. ;
                                                                F10VldRes( oModel, 'P56_E1LOJA', U_F0121911("VLDCLIM", ;
                                                                oModel:GetValue('MODEL_P56','P56_E1CLIE'), oModel:GetValue('MODEL_P56','P56_E1LOJA')) ) } )
    oStruP56:SetProperty( 'P56_E1DESC'  ,MODEL_FIELD_VALID  ,{|| F10VldDesc( oModel, .F. ) } )

    //GATILHOS
    oStruP56:AddTrigger("P56_PO_NUM","P56_E1MOED", {|| !Empty(oModel:GetValue('MODEL_P56','P56_PO_NUM')) } ,{|| F10MoedaPO( oModel ) } )
    //Trocar o embarque limpa o PO/PI, nas três ações: o embarque pode ter vários POs e o PO é escolhido depois,
    //na lupa filtrada pelo embarque (retorno da CAOA, 11/11/2026; antes o gatilho preenchia o PO do embarque)
    oStruP56:AddTrigger("P56_W6HAWB","P56_PO_NUM", {|| .T. } ,{|| Space(TamSX3("P56_PO_NUM")[1]) } )
    oStruP56:AddTrigger("P56_E1VENC","P56_E1VREA", { || .T. }   ,{|| DataValida( oModel:GetValue('MODEL_P56','P56_E1VENC'), .T.) } )

    //HISTÓRICO AUTOMÁTICO (chamado 001010): Claim pelo Claim Number, Garantia pela referência (ou chassi),
    //Reembolso pela NF e série; recalcula ao mudar o campo de origem
    If nAcao == 1 .And. oStruP56:HasField('P56_NRCLAI')
        oStruP56:AddTrigger("P56_NRCLAI","P56_E1HIST", { || .T. }   ,{|| F10Hist( oModel, nAcao ) } )
    EndIf
    If nAcao == 2
        oStruP56:AddTrigger("P56_CHASSI","P56_E1HIST", { || .T. }   ,{|| F10Hist( oModel, nAcao ) } )
        oStruP56:AddTrigger("P56_REFERE","P56_E1HIST", { || .T. }   ,{|| F10Hist( oModel, nAcao ) } )
    EndIf
    If nAcao == 3
        oStruP56:AddTrigger("P56_REEMBO","P56_E1HIST", { || .T. }   ,{|| F10Hist( oModel, nAcao ) } )
        If oStruP56:HasField('P56_REESER')
            oStruP56:AddTrigger("P56_REESER","P56_E1HIST", { || .T. }   ,{|| F10Hist( oModel, nAcao ) } )
        EndIf
    EndIf

    //NOME DO CLIENTE
    oStruP56:AddTrigger("P56_E1LOJA","P56_NOMCLI", { || .T. }   ,{|| Posicione( 'SA1'    ,1 ,FWxFilial('SA1')                   +;
                                                                                oModel:GetValue('MODEL_P56','P56_E1CLIE')       +;
                                                                                oModel:GetValue('MODEL_P56','P56_E1LOJA')       ,;
                                                                                'A1_NREDUZ'                                      ;
                                                                              )                                                  ;
                                                                  }                                                              ;
                        )
    //DESCRIÇÃO MOEDA
    oStruP56:AddTrigger("P56_E1MOED","P56_DESMOE", { || .T. }   ,{|| Posicione( 'SYF'    , 1 ,FWxFilial('SYF')                  +;
                                                                                 oModel:GetValue('MODEL_P56','P56_E1MOED')      ,;
                                                                                'YF_DESC_SI'                                     ;
                                                                              )                                                  ;
                                                                  }                                                              ;
                        )

    //Taxa: R$ = 1; outra moeda = taxa do dia
    oStruP56:AddTrigger("P56_E1MOED","P56_E1TXIN", { || .T. }   ,{|| IIf(AllTrim(oModel:GetValue('MODEL_P56','P56_E1MOED')) == "R$", 1, ;
                                                                RecMoeda(dDataBase, Posicione('SYF', 1, FWxFilial('SYF') + oModel:GetValue('MODEL_P56','P56_E1MOED'),'YF_MOEFAT'))) }   )

    //Chamado 001061: Valor em R$ (P56_VLCRUZ) = valor x taxa, na tela; a taxa passa a ser digitável na inclusão.
    //Na gravação continua valendo o E1_VLCRUZ do título (F10Commit)
    oStruP56:AddTrigger("P56_E1MOED","P56_VLCRUZ", { || .T. }   ,{|| Round(oModel:GetValue('MODEL_P56','P56_E1VALO') * oModel:GetValue('MODEL_P56','P56_E1TXIN'), 2) } )
    oStruP56:AddTrigger("P56_E1TXIN","P56_VLCRUZ", { || .T. }   ,{|| Round(oModel:GetValue('MODEL_P56','P56_E1VALO') * oModel:GetValue('MODEL_P56','P56_E1TXIN'), 2) } )
    oStruP56:AddTrigger("P56_E1VALO","P56_VLCRUZ", { || .T. }   ,{|| Round(oModel:GetValue('MODEL_P56','P56_E1VALO') * oModel:GetValue('MODEL_P56','P56_E1TXIN'), 2) } )

    //Adicionando a estrutura ao modelo
    oModel:AddFields('MODEL_P56', /*cOwner*/ , oStruP56)

    //Definindo a chave primaria do modelo
    oModel:GetModel('MODEL_P56'):SetPrimaryKey({"P56_FILIAL", "P56_ID"})

    // Adiciona a descricao do Modelo de Dados
    oModel:SetDescription(F10_TITULO + IIf(Empty(cAcao), "", " - " + cAcao))

Return oModel
/*/{Protheus.doc} ViewDef
    Visualizacao de dados MVC: só os campos da ação (filtro do FWFormStruct),
    na ordem da Prévia; grupos Dados Gerais e Liquidação.
    Desde 10/11/2026 (retorno da CAOA) sem o grupo "Dados do Título": os campos do
    título continuam no modelo, preenchidos pelo sistema, só não aparecem na tela.

@author Joni
@since  20/10/2026
/*/
Static Function ViewDef()
    Local oModel        := FWLoadModel('F0121910')
    Local nAcao         := F10AcaoCtx()
    Local aTodos        := U_F0121911("CAMPOS", nAcao)
    Local aCpos         := {}
    Local oStruP56      := Nil
    Local oView         := FWFormView():New()
    Local cAcao         := ""
    Local cXB           := ""
    Local nI            := 0

    //Fora da tela o grupo "Dados do Título" (GRUPO03)
    For nI := 1 To Len(aTodos)
        If aTodos[nI][2] <> "GRUPO03"
            aAdd(aCpos, aTodos[nI])
        EndIf
    Next nI
    oStruP56            := FwFormStruct(2, "P56", {|cCampo| F10NaTela(cCampo, aCpos) }, .F.)   //.F.: inclui os "não usados" do 000127

    If nAcao > 0
        cAcao           := U_F0121911("ACOES")[nAcao]
    EndIf

    //Agrupamentos de Campos
    oStruP56:AddGroup( 'GRUPO01', 'Dados Gerais'                            , '', 1 )
    oStruP56:AddGroup( 'GRUPO02', 'Liquidação'                              , '', 1 )

    //Cada campo no seu grupo e na ordem da Prévia
    For nI := 1 To Len(aCpos)
        If oStruP56:HasField(aCpos[nI][1])
            oStruP56:SetProperty( aCpos[nI][1], MVC_VIEW_GROUP_NUMBER, aCpos[nI][2] )
            oStruP56:SetProperty( aCpos[nI][1], MVC_VIEW_ORDEM       , StrZero(nI, 2) )
            oStruP56:SetProperty( aCpos[nI][1], MVC_VIEW_TITULO      , aCpos[nI][3] )     //rótulo da Prévia
        EndIf
    Next nI

    //Só leitura na tela (preenchidos pelo sistema ou por gatilho)
    For nI := 1 To Len(aCpos)
        //Taxa Moeda só leitura (11/11/2026): R$ = 1, outra moeda = taxa do dia, pelo gatilho da moeda
        //Chamado 001061: Taxa Moeda digitável na inclusão; Valor em R$ calculado (só leitura)
        //Chamado 001084: Título (P56_E1NUM) na tela só leitura (gravado pelo sistema depois do FINA040)
        If aCpos[nI][2] <> "GRUPO01" .Or. aCpos[nI][1] $ "P56_ACAO|P56_E1HIST|P56_NOMCLI|P56_DESMOE|P56_VLCRUZ|P56_E1NUM"
            If oStruP56:HasField(aCpos[nI][1])
                oStruP56:SetProperty( aCpos[nI][1], MVC_VIEW_CANCHANGE, .F. )
            EndIf
        EndIf
    Next nI

    //P56_REFERE digitável no Grupo01 mesmo antes do ajuste do X3_VISUAL (guia D5)
    If oStruP56:HasField("P56_REFERE")
        oStruP56:SetProperty( 'P56_REFERE', MVC_VIEW_CANCHANGE, .T. )
    EndIf

    //Lupas do EIC09 (sem mudar o X3_F3 do pacote); sem a consulta no SXB vale a do SX3
    cXB                 := U_F0121911("XB", "W6")
    If !Empty(cXB)
        oStruP56:SetProperty( 'P56_W6HAWB', MVC_VIEW_LOOKUP, cXB )
    EndIf
    cXB                 := U_F0121911("XB", "A1")
    If !Empty(cXB)
        oStruP56:SetProperty( 'P56_E1CLIE', MVC_VIEW_LOOKUP, cXB )
    EndIf
    cXB                 := U_F0121911("XB", "W2")
    If !Empty(cXB)
        oStruP56:SetProperty( 'P56_PO_NUM', MVC_VIEW_LOOKUP, cXB )
    EndIf
    //Invoice (chamado 001010): consulta padrão de invoices do EIC (SW9_1), a mesma do X3_F3 do update
    If oStruP56:HasField("P56_INVOIC") .And. U_F0121911("TEMSXB", "SW9_1")
        oStruP56:SetProperty( 'P56_INVOIC', MVC_VIEW_LOOKUP, "SW9_1" )
    EndIf

    oView:SetModel(oModel)
    oView:SetContinuousForm(.T.)
    //Plus 4 (Joni 21/10): uma só mensagem de sucesso na inclusão (a do F01219IN, com o número do título)
    If MethIsMemberOf(oView, "ShowInsertMsg")
        oView:ShowInsertMsg(.F.)
    EndIf

    //Estrutura da View
    oView:AddField('VIEW_P56', oStruP56, 'MODEL_P56')

    //Sem EnableTitleView: o título da janela já traz "Controle Fin Import - <ação>" (antes saía repetido)

    If nAcao == 2
        //Garantia: aviso na própria tela (Prévia, passo 2), além do Help ao confirmar
        oView:CreateHorizontalBox('AVISOGRT', 34, , .T.)
        oView:CreateHorizontalBox('FIELDSP56', 100)
        oView:AddOtherObject('VIEW_AVISO', {|oPanel| F10Aviso(oPanel)})
        oView:SetOwnerView('VIEW_AVISO','AVISOGRT')
    Else
        oView:CreateHorizontalBox('FIELDSP56', 100)
    EndIf

    //Amarrando a view com as box
    oView:SetOwnerView('VIEW_P56','FIELDSP56')

Return oView
/*/{Protheus.doc} F10Aviso
    Aviso da Garantia no topo da tela: chassis ou referência, um dos dois é
    obrigatório (o TudoOk continua recusando sem os dois).

@author Joni
@since  21/10/2026
@type   Static Function
@param  oPanel, object, painel do AddOtherObject
@return nil
/*/
Static Function F10Aviso( oPanel )
    Local oFont         := TFont():New("Arial", , -13, , .T.)

    TSay():New(004, 006, {|| "Chassis ou Referência: um dos dois é obrigatório." }, oPanel, , oFont, , , , .T., ;
        RGB(0, 70, 140), , 400, 20)

Return Nil
/*/{Protheus.doc} F10NaTela
    O campo é da tela da ação? (filtro do FWFormStruct da View; bloco de código
    dentro de outro não enxerga o parâmetro do bloco de fora, por isso o laço aqui)

@author Joni
@since  20/10/2026
@param  cCampo, character, campo
@param  aCpos, array, campos da ação ({{campo, grupo}, ...})
@return logical
/*/
Static Function F10NaTela( cCampo, aCpos )
    Local lRet          := .F.
    Local nI            := 0

    cCampo              := AllTrim(cCampo)
    For nI := 1 To Len(aCpos)
        If aCpos[nI][1] == cCampo
            lRet        := .T.
            Exit
        EndIf
    Next nI

Return lRet
//-------------------------------------------------------------------
/*/{Protheus.doc} F10PreVld
    Pré-validação: só lançamentos do EIC09; alterar/excluir só em aberto;
    inclusão só com a ação escolhida e os parâmetros válidos.

@author     Joni
@since      20/10/2026
@version    12.1.2510
/*/
//-------------------------------------------------------------------
Static Function F10PreVld( oModel as object, nAcao as numeric )
    Local lRet      as logical
    Local cMsgErr   as character
    Local cMsgSol   as character
    Local aPar      as array
    Local nOper     as numeric

    lRet            := .T.
    cMsgErr         := ""
    cMsgSol         := ""
    nOper           := oModel:GetOperation()

    If nOper == MODEL_OPERATION_INSERT
        If nAcao == 0
            cMsgErr := "Ação do lançamento não informada."
            cMsgSol := "Use o botão Incluir e escolha Claim, Garantia ou Reembolso."
        Else
            aPar    := U_F0121911("PARAM", nAcao)
            If !aPar[1]
                cMsgErr := aPar[6]
                cMsgSol := aPar[7]
            EndIf
        EndIf
    ElseIf U_F0121911("ACAOIDX", P56->P56_ACAO) == 0
        cMsgErr     := "Este lançamento (" + AllTrim(P56->P56_ACAO) + ") não é do Claim, Garantia e Reembolso."
        cMsgSol     := "Use a rotina da ação do lançamento."
    ElseIf ( nOper == MODEL_OPERATION_UPDATE .Or. nOper == MODEL_OPERATION_DELETE ) .And. !Empty( P56->P56_E1BAIX )
        cMsgErr     := "Não é possível alterar nem excluir um lançamento liquidado."
        cMsgSol     := "Somente lançamentos com situação 'Aberto' podem sofrer manutenção. Estorne a liquidação antes."
    Endif

    If !Empty(cMsgErr)
        lRet        := .F.
        Help(NIL, NIL, "F0121910", NIL, cMsgErr, 1, 0, NIL, NIL, NIL, NIL, .F., {cMsgSol})
    EndIf

Return(lRet)
/*/{Protheus.doc} F10TudoOk
    Validação da tela (TudoOk) por ação.

@author Joni
@since  20/10/2026
/*/
Static Function F10TudoOk( oModel, nAcao )
    Local lRet          := .T.
    Local aRes          := {}
    Local nOper         := oModel:GetOperation()
    Local nRecSE1       := 0
    Local cMsg          := ""
    Local cSol          := ""
    Local cHawb         := ""
    Local cPO           := ""

    If nOper == MODEL_OPERATION_INSERT

        cHawb           := oModel:GetValue('MODEL_P56','P56_W6HAWB')
        cPO             := oModel:GetValue('MODEL_P56','P56_PO_NUM')

        aRes            := U_F0121911("PARAM", nAcao)
        If !aRes[1]
            cMsg        := aRes[6]
            cSol        := aRes[7]
        ElseIf Empty(oModel:GetValue('MODEL_P56','P56_E1XTPS'))
            cMsg        := "A natureza informada deve conter o Tipo Doc. CAOA!"
            cSol        := "Corrija a natureza do parâmetro da ação."
        ElseIf nAcao == 1 .And. Empty(oModel:GetValue('MODEL_P56','P56_NRCLAI'))
            //Chamado 001010: Claim Number obrigatório; embarque e PO/PI deixam de ser
            cMsg        := "No Claim o Claim Number é obrigatório."
            cSol        := "Informe o número do Claim."
        ElseIf !Empty(cPO) .And. !U_F0121911("VLDPO", cPO, .F.)
            cMsg        := "PO " + AllTrim(cPO) + " não localizado."
            cSol        := "Informe um PO existente."
        ElseIf nAcao == 2 .And. Empty(oModel:GetValue('MODEL_P56','P56_CHASSI')) .And. Empty(oModel:GetValue('MODEL_P56','P56_REFERE'))
            cMsg        := "Na Garantia o Chassi ou a Referência é obrigatório."
            cSol        := "Informe o chassi ou a referência (um dos dois)."
        ElseIf nAcao == 3 .And. Empty(oModel:GetValue('MODEL_P56','P56_REEMBO'))
            cMsg        := "No Reembolso a NF Reembolso é obrigatória."
            cSol        := "Informe a nota fiscal do reembolso."
        ElseIf oModel:GetValue('MODEL_P56','P56_E1VALO') <= 0
            cMsg        := "Valor do título deve ser maior que zero."
            cSol        := "Informe o valor."
        ElseIf !F10VldDesc( oModel, .F. )
            cMsg        := "Desconto deve estar entre zero e o valor do título."
            cSol        := "Corrija o desconto."
        ElseIf !F10VldMoe( oModel, .F., @cMsg, @cSol )
            //mensagem e solução vêm do F10VldMoe
        ElseIf AllTrim(oModel:GetValue('MODEL_P56','P56_E1MOED')) <> "R$" .And. oModel:GetValue('MODEL_P56','P56_E1TXIN') <= 0
            cMsg        := "Moeda estrangeira exige a taxa da moeda."
            cSol        := "Informe a taxa (ou cadastre a taxa do dia da moeda)."
        ElseIf oModel:GetValue('MODEL_P56','P56_E1VENC') < oModel:GetValue('MODEL_P56','P56_E1EMIS')
            cMsg        := "Vencimento menor que a emissão."
            cSol        := "Informe um vencimento igual ou posterior à emissão."
        ElseIf oModel:GetValue('MODEL_P56','P56_E1VREA') < oModel:GetValue('MODEL_P56','P56_E1VENC')
            cMsg        := "Vencimento real menor que o vencimento."
            cSol        := "Informe um vencimento real igual ou posterior ao vencimento."
        ElseIf !U_F0121911("VLDCLI", oModel:GetValue('MODEL_P56','P56_E1CLIE'), oModel:GetValue('MODEL_P56','P56_E1LOJA'), .F.)
            cMsg        := "Importador inválido: precisa existir e ter Tipo Cliente 1 (Importador) ou 4 (Todos)."
            cSol        := "Corrija o importador e a loja."
        ElseIf !Empty(cHawb)
            aRes        := U_F0121911("VLDW6", cHawb, cPO, nAcao, .F.)
            If !aRes[1]
                cMsg    := aRes[4]
                cSol    := "Corrija o embarque ou o PO."
            EndIf
        EndIf

    ElseIf nOper == MODEL_OPERATION_UPDATE .Or. nOper == MODEL_OPERATION_DELETE

        nRecSE1         := F10RecSE1()
        If !Empty(P56->P56_E1BAIX) .Or. !Empty(P56->P56_USUCOM)
            cMsg        := "Lançamento liquidado não pode ser " + IIf(nOper == MODEL_OPERATION_UPDATE, "alterado", "excluído") + "."
            cSol        := "Estorne a liquidação antes."
        ElseIf nRecSE1 == 0
            cMsg        := "Título não localizado no módulo Financeiro."
            cSol        := "Entre em contato com o administrador Protheus."
        Else
            SE1->(DbGoTo(nRecSE1))
            If SE1->E1_SALDO <> SE1->E1_VALOR
                cMsg    := "Título com baixa no Financeiro não pode ser " + IIf(nOper == MODEL_OPERATION_UPDATE, "alterado", "excluído") + "."
                cSol    := "Estorne a liquidação antes."
            ElseIf nOper == MODEL_OPERATION_UPDATE .And. oModel:GetValue('MODEL_P56','P56_E1VENC') < oModel:GetValue('MODEL_P56','P56_E1EMIS')
                cMsg    := "Vencimento menor que a emissão."
                cSol    := "Informe um vencimento igual ou posterior à emissão."
            ElseIf nOper == MODEL_OPERATION_UPDATE .And. oModel:GetValue('MODEL_P56','P56_E1VREA') < oModel:GetValue('MODEL_P56','P56_E1VENC')
                cMsg    := "Vencimento real menor que o vencimento."
                cSol    := "Informe um vencimento real igual ou posterior ao vencimento."
            EndIf
        EndIf

    EndIf

    //Invoice (chamado 001010): não obrigatória; informada, precisa existir na SW9
    If Empty(cMsg) .And. ( nOper == MODEL_OPERATION_INSERT .Or. nOper == MODEL_OPERATION_UPDATE )
        aRes            := U_F0121911("VLDINV", oModel:GetValue('MODEL_P56','P56_INVOIC'))
        If !aRes[1]
            cMsg        := aRes[2]
            cSol        := aRes[3]
        EndIf
    EndIf

    If !Empty(cMsg)
        //Sem Help: um aviso só (retorno da CAOA, 11/11/2026)
        lRet            := F10Erro( oModel, "", cMsg, cSol )
    Endif

Return lRet
/*/{Protheus.doc} F10Commit
    Gravação numa transação: título (FINA040 automático) + P56 (FWFormCommit)
    + rastro P55. Qualquer falha desfaz tudo; na inclusão, RollBackSX8 na
    falha e ConfirmSX8 no sucesso.

@author Joni
@since  20/10/2026
/*/
Static Function F10Commit( oModel, nAcao )
    Local aArea         := FWGetArea()
    Local aAreaSE1      := SE1->( FWGetArea() )
    Local aRes          := {}
    Local aW6           := {}
    Local cMsg          := ""
    Local cSol          := ""
    Local cNum          := ""
    Local cPref         := ""
    Local cParc         := ""
    Local cTipo         := ""
    Local cHist         := ""
    Local lRet          := .F.
    Local lNum          := .F.
    Local nOper         := oModel:GetOperation()
    Local nRecSE1       := 0
    Local nRecP56       := 0
    Local nGrv          := 0
    Local nTaxa         := 0
    Local oTit          := Nil

    If nOper == MODEL_OPERATION_INSERT
        cPref           := oModel:GetValue('MODEL_P56','P56_E1PREF')
        cParc           := oModel:GetValue('MODEL_P56','P56_E1PARC')
        cTipo           := oModel:GetValue('MODEL_P56','P56_E1TIPO')
        cNum            := F10Numero( cPref, cParc, cTipo )
        lNum            := .T.
        cHist           := F10Hist( oModel, nAcao )
        nTaxa           := oModel:GetValue('MODEL_P56','P56_E1TXIN')
        If AllTrim(oModel:GetValue('MODEL_P56','P56_E1MOED')) == "R$"
            nTaxa       := 1
        ElseIf nTaxa == 0
            nTaxa       := RecMoeda(dDataBase, Posicione('SYF', 1, FWxFilial('SYF') + oModel:GetValue('MODEL_P56','P56_E1MOED'),'YF_MOEFAT'))
        EndIf
        If !Empty(oModel:GetValue('MODEL_P56','P56_W6HAWB'))
            aW6         := U_F0121911("VLDW6", oModel:GetValue('MODEL_P56','P56_W6HAWB'), oModel:GetValue('MODEL_P56','P56_PO_NUM'), nAcao, .F.)
        EndIf
    EndIf

    Begin Transaction

        Do Case
            Case nOper == MODEL_OPERATION_INSERT

                oTit                := JsonObject():New()
                oTit["PREFIXO"]     := cPref
                oTit["NUM"]         := cNum
                oTit["PARCELA"]     := cParc
                oTit["TIPO"]        := cTipo
                oTit["XTPSAP"]      := oModel:GetValue('MODEL_P56','P56_E1XTPS')
                oTit["NATUREZA"]    := oModel:GetValue('MODEL_P56','P56_E1NATU')
                oTit["CLIENTE"]     := oModel:GetValue('MODEL_P56','P56_E1CLIE')
                oTit["LOJA"]        := oModel:GetValue('MODEL_P56','P56_E1LOJA')
                oTit["EMISSAO"]     := oModel:GetValue('MODEL_P56','P56_E1EMIS')
                oTit["VENCTO"]      := oModel:GetValue('MODEL_P56','P56_E1VENC')
                oTit["VENCREA"]     := oModel:GetValue('MODEL_P56','P56_E1VREA')
                oTit["VALOR"]       := oModel:GetValue('MODEL_P56','P56_E1VALO')
                oTit["HIST"]        := cHist
                oTit["MOEDA"]       := Posicione('SYF', 1, FWxFilial('SYF') + oModel:GetValue('MODEL_P56','P56_E1MOED'),'YF_MOEFAT')
                If AllTrim(oModel:GetValue('MODEL_P56','P56_E1MOED')) == "R$" .Or. oTit["MOEDA"] <= 0
                    oTit["MOEDA"]   := 1     //moeda nacional (na base de teste o "R$" da SYF tem YF_MOEFAT zero)
                EndIf
                oTit["TXMOEDA"]     := nTaxa
                oTit["DECRESC"]     := oModel:GetValue('MODEL_P56','P56_E1DESC')
                //Chamado 001010: Chassis e Referência nas três ações (antes só Garantia e Reembolso)
                oTit["CHASSI"]      := oModel:GetValue('MODEL_P56','P56_CHASSI')
                oTit["REFER"]       := oModel:GetValue('MODEL_P56','P56_REFERE')
                //Referência do título (P56_E1XREF, 11/11/2026) vai ao E1_XREFER como no Repatriamento; vazia, fica a da MIT
                If !Empty(oModel:GetValue('MODEL_P56','P56_E1XREF'))
                    oTit["REFER"]   := oModel:GetValue('MODEL_P56','P56_E1XREF')
                EndIf
                //Chamado 001081: Conta Contábil, Centro de Custo, Centro de Lucro e Item Contábil vão ao título
                F10CtbTit( oModel, oTit )

                aRes                := U_F0121911("TITINC", oTit)

                If aRes[1]
                    nRecSE1         := aRes[3]
                    SE1->(DbGoTo(nRecSE1))
                    oModel:LoadValue( 'MODEL_P56','P56_E1NUM'  ,SE1->E1_NUM     )
                    oModel:LoadValue( 'MODEL_P56','P56_E1HIST' ,cHist           )
                    oModel:LoadValue( 'MODEL_P56','P56_E1TXIN' ,nTaxa           )
                    oModel:LoadValue( 'MODEL_P56','P56_VLCRUZ' ,SE1->E1_VLCRUZ  )
                    oModel:LoadValue( 'MODEL_P56','P56_DATINC' ,dDataBase       )
                    oModel:LoadValue( 'MODEL_P56','P56_HORINC' ,Left(Time(),5)  )
                    oModel:LoadValue( 'MODEL_P56','P56_USUINC' ,RetCodUsr()     )
                    If Len(aW6) >= 3 .And. aW6[3] > 0
                        oModel:LoadValue( 'MODEL_P56','P56_W6RECN' ,aW6[3]      )
                    EndIf

                    lRet            := FWFormCommit( oModel )

                    If lRet
                        nRecP56     := U_F0121911("P56TIT", nRecSE1)
                        nGrv        := U_F0121912("GRAVA", "IN", nAcao, U_F0121911("DADOSTIT", nRecSE1, nRecP56))
                        If nGrv < 0
                            lRet    := .F.
                            cMsg    := "Falha ao gravar o rastro (P55). Nada foi gravado." + " " + U_F0121912("ULTERRO")
                        EndIf
                    Else
                        cMsg        := "Falha ao gravar o lançamento (P56). Nada foi gravado."
                    EndIf
                Else
                    cMsg            := aRes[2]
                EndIf

            Case nOper == MODEL_OPERATION_UPDATE

                nRecSE1             := F10RecSE1()
                aRes                := U_F0121911("TITALT", nRecSE1, oModel:GetValue('MODEL_P56','P56_E1VENC'), oModel:GetValue('MODEL_P56','P56_E1VREA'), ;
                                        F10RefTit( oModel, nAcao ), F10CtbTit( oModel, JsonObject():New() ))   //chamado 001081: campos contábeis

                If aRes[1]
                    oModel:LoadValue('MODEL_P56','P56_DATALT', dDataBase)
                    oModel:LoadValue('MODEL_P56','P56_HORALT', Left(Time(),5))
                    oModel:LoadValue('MODEL_P56','P56_USUALT', RetCodUsr())

                    lRet            := FWFormCommit( oModel )

                    If lRet
                        nGrv        := U_F0121912("GRAVA", "AL", nAcao, U_F0121911("DADOSTIT", nRecSE1, P56->(RecNo())), ;
                                        "Vencto " + DToC(oModel:GetValue('MODEL_P56','P56_E1VENC')) + ;
                                        " real " + DToC(oModel:GetValue('MODEL_P56','P56_E1VREA')))
                        If nGrv < 0
                            lRet    := .F.
                            cMsg    := "Falha ao gravar o rastro (P55). A alteração foi desfeita." + " " + U_F0121912("ULTERRO")
                        EndIf
                    Else
                        cMsg        := "Falha ao gravar o lançamento (P56). A alteração foi desfeita."
                    EndIf
                Else
                    cMsg            := aRes[2]
                EndIf

            Case nOper == MODEL_OPERATION_DELETE

                nRecSE1             := F10RecSE1()
                oTit                := U_F0121911("DADOSTIT", nRecSE1, P56->(RecNo()))   //lido antes de excluir
                aRes                := U_F0121911("TITEXC", nRecSE1)

                If aRes[1]
                    lRet            := FWFormCommit( oModel )

                    If lRet
                        nGrv        := U_F0121912("GRAVA", "EX", nAcao, oTit)
                        If nGrv < 0
                            lRet    := .F.
                            cMsg    := "Falha ao gravar o rastro (P55). A exclusão foi desfeita." + " " + U_F0121912("ULTERRO")
                        EndIf
                    Else
                        cMsg        := "Falha ao excluir o lançamento (P56). A exclusão foi desfeita."
                    EndIf
                Else
                    cMsg            := aRes[2]
                EndIf

        EndCase

        If !lRet
            DisarmTransaction()
        EndIf

    End Transaction

    If lNum
        If lRet
            ConfirmSX8()
        Else
            RollBackSX8()
        EndIf
    EndIf

    If lRet
        If nOper == MODEL_OPERATION_INSERT
            __cMsgOk        := "Lançamento de " + U_F0121911("ACOES")[nAcao] + " incluído." + CRLF + CRLF + ;
                               "Prefixo: " + AllTrim(cPref) + " | Título: " + AllTrim(cNum) + " | Parcela: " + AllTrim(cParc) + ;
                               " | Tipo: " + AllTrim(cTipo)
        EndIf
    Else
        cSol                := "Nada foi gravado: o título, o lançamento e o rastro ficam como estavam."
        oModel:SetErrorMessage("", , oModel:GetId(), , "F0121910", cMsg, cSol)
    EndIf

    If ValType(oTit) $ "OJ"
        FreeObj(oTit)
    EndIf

    FWRestArea(aAreaSE1)
    FWRestArea(aArea)

Return(lRet)
/*/{Protheus.doc} F10Numero
    Número do título (GetSXENum), pulando número já usado com a mesma chave
    (laço da cópia). A reserva é fechada pelo F10Commit (ConfirmSX8/RollBackSX8).

@author Joni
@since  20/10/2026
@param  cPref, character, prefixo
@param  cParc, character, parcela
@param  cTipo, character, tipo
@return character, número
/*/
Static Function F10Numero( cPref, cParc, cTipo )
    Local aAreaSE1      := SE1->( FWGetArea() )
    Local cTitulo       := ""
    Local nTamNum       := TamSX3("E1_NUM")[1]

    cTitulo             := PadR(AllTrim(GetSXENum("SE1", "E1_NUM")), nTamNum)

    SE1->( dbSetOrder(1) )  //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
    While SE1->( msSeek( FWxFilial("SE1") + PadR(cPref, TamSX3("E1_PREFIXO")[1]) + cTitulo + ;
            PadR(cParc, TamSX3("E1_PARCELA")[1]) + PadR(cTipo, TamSX3("E1_TIPO")[1]) ) )
        ConfirmSX8()
        cTitulo         := PadR(AllTrim(GetSXENum("SE1", "E1_NUM")), nTamNum)
    EndDo

    FWRestArea(aAreaSE1)

Return cTitulo
/*/{Protheus.doc} F10RecSE1
    RecNo do título a receber da P56 posicionada.

@author Joni
@since  20/10/2026
@return numeric, RecNo (0 = não localizado)
/*/
Static Function F10RecSE1()
    Local aAreaSE1      := SE1->( FWGetArea() )
    Local nRet          := 0

    SE1->( dbSetOrder(1) )  //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
    If SE1->( msSeek( FWxFilial("SE1") + P56->P56_E1PREF + P56->P56_E1NUM + P56->P56_E1PARC + P56->P56_E1TIPO ) )
        nRet            := SE1->( RecNo() )
    EndIf

    FWRestArea(aAreaSE1)

Return nRet
/*/{Protheus.doc} F10VldW6
    Valid do embarque (P56_W6HAWB).

@author Joni
@since  20/10/2026
@return logical
/*/
Static Function F10VldW6( oModel, nAcao )
    Local aRes          := {}
    Local cHawb         := oModel:GetValue('MODEL_P56','P56_W6HAWB')

    If Empty(cHawb)
        Return .T.
    EndIf

    //Sem o PO da tela: trocar o embarque limpa o PO (gatilho), então o PO antigo não pode recusar o embarque novo.
    //Sem Help: a mensagem vai ao modelo e o MVC mostra um aviso só (retorno da CAOA, 11/11/2026)
    aRes                := U_F0121911("VLDW6", cHawb, "", nAcao, .F.)
    If !aRes[1]
        F10Erro( oModel, 'P56_W6HAWB', aRes[4], "Informe um embarque válido (use a lupa)." )
    EndIf

Return aRes[1]
/*/{Protheus.doc} F10Erro
    Passa a mensagem de erro ao modelo (oModel:SetErrorMessage) e devolve .F.
    Nos valid de campo e no TudoOk, o Help() saía junto com o aviso do próprio MVC
    ("Valor inválido"): dois avisos para o mesmo erro (retorno da CAOA, 11/11/2026).

@author Joni
@since  11/11/2026
@param  oModel, object, modelo
@param  cCampo, character, campo do erro (vazio = erro do formulário)
@param  cMsg, character, problema
@param  cSol, character, solução
@return logical, sempre .F.
/*/
Static Function F10Erro( oModel, cCampo, cMsg, cSol )
    Default cCampo      := ""
    Default cSol        := ""

    oModel:SetErrorMessage("MODEL_P56", cCampo, "MODEL_P56", cCampo, "F0121910", cMsg, cSol)

Return .F.
/*/{Protheus.doc} F10VldRes
    Valid de campo a partir do retorno {lOk, cMsg, cSol} da biblioteca F0121911:
    na falha, a mensagem vai ao modelo (F10Erro).

@author Joni
@since  11/11/2026
@param  oModel, object, modelo
@param  cCampo, character, campo
@param  aRes, array, {lOk, cMsg, cSol}
@return logical
/*/
Static Function F10VldRes( oModel, cCampo, aRes )
    If !aRes[1]
        F10Erro( oModel, cCampo, aRes[2], aRes[3] )
    EndIf
Return aRes[1]
/*/{Protheus.doc} F10RefTit
    Referência do título (E1_XREFER): a Referência da tela (P56_E1XREF); vazia,
    na Garantia e no Reembolso, a Referência da MIT (P56_REFERE), como na inclusão.

@author Joni
@since  11/11/2026
@param  oModel, object, modelo
@param  nAcao, numeric, 1 Claim, 2 Garantia, 3 Reembolso
@return character, referência
/*/
Static Function F10RefTit( oModel, nAcao )
    Local cRet          := oModel:GetValue('MODEL_P56','P56_E1XREF')

    //Chamado 001010: o Claim também tem a Referência da MIT (P56_REFERE)
    If Empty(cRet) .And. nAcao >= 1 .And. nAcao <= 3
        cRet            := oModel:GetValue('MODEL_P56','P56_REFERE')
    EndIf

Return cRet
/*/{Protheus.doc} F10CtbTit
    Chamado 001081: campos contábeis do lançamento para o título (F0121911
    TITINC/TITALT): CONTAB (P56_CONTAB -> E1_CREDIT), CCUSTO (P56_CCUSTO ->
    E1_CCUSTO), CLVL (P56_CLVL -> E1_CLVL) e ITEMCT (P56_ITEMCT -> E1_ITEMCTA).
    Campo que ainda não está no modelo (UPD não aplicado) não entra.

@author Joni
@since  18/12/2026
@param  oModel, object, modelo
@param  oTit, object, JsonObject que recebe as chaves
@return object, o próprio oTit
/*/
Static Function F10CtbTit( oModel, oTit )
    Local aCpo          := {"P56_CONTAB", "P56_CCUSTO", "P56_CLVL", "P56_ITEMCT"}
    Local oStru         := oModel:GetModel('MODEL_P56'):GetStruct()
    Local nI            := 0

    For nI := 1 To Len(aCpo)
        If oStru:HasField(aCpo[nI])
            oTit[SubStr(aCpo[nI], 5)]   := oModel:GetValue('MODEL_P56', aCpo[nI])
        EndIf
    Next nI

Return oTit
/*/{Protheus.doc} F10Hist
    Histórico automático pela ação (F0121911 "HIST").

@author Joni
@since  20/10/2026
@return character, histórico
/*/
Static Function F10Hist( oModel, nAcao )
    Local cChassi       := oModel:GetValue('MODEL_P56','P56_CHASSI')
    Local cRefer        := oModel:GetValue('MODEL_P56','P56_REFERE')
    Local cNF           := ""
    Local cSerie        := ""
    Local cNrClaim      := ""

    //Chamado 001010: Claim pelo Claim Number; Reembolso pela NF e série
    If nAcao == 1 .And. P56->(FieldPos("P56_NRCLAI")) > 0
        cNrClaim        := oModel:GetValue('MODEL_P56','P56_NRCLAI')
    EndIf
    If nAcao == 3
        cNF             := oModel:GetValue('MODEL_P56','P56_REEMBO')
        If P56->(FieldPos("P56_REESER")) > 0
            cSerie      := oModel:GetValue('MODEL_P56','P56_REESER')
        EndIf
    EndIf

Return PadR(U_F0121911("HIST", nAcao, oModel:GetValue('MODEL_P56','P56_W6HAWB'), cChassi, cRefer, cNF, cSerie, cNrClaim), ;
            TamSX3("P56_E1HIST")[1])
/*/{Protheus.doc} F10VldDesc
    Desconto entre zero e o valor do título.

@author Joni
@since  20/10/2026
@return logical
/*/
Static Function F10VldDesc( oModel, lHelp )
    Local lRet          := .T.
    Local nDesc         := oModel:GetValue('MODEL_P56','P56_E1DESC')
    Local nValor        := oModel:GetValue('MODEL_P56','P56_E1VALO')

    If nDesc < 0 .Or. ( nDesc > 0 .And. nDesc > nValor )
        lRet            := .F.
        If lHelp
            Help(NIL, NIL, "F0121910", NIL, "Desconto deve estar entre zero e o valor do título.", 1, 0, NIL, NIL, NIL, NIL, .F., ;
                {"Informe um desconto até " + AllTrim(Transform(nValor, GetSX3Cache("P56_E1VALO", "X3_PICTURE"))) + "."})
        EndIf
    EndIf

Return lRet
/*/{Protheus.doc} F10VldMoe
    Moeda estrangeira só com taxa do dia (dDataBase) cadastrada: sem ela o título
    iria para o Financeiro com taxa zero (retorno da CAOA, 10/11/2026).
    R$ e moeda vazia passam. Usada no valid da moeda (com Help) e no TudoOk
    (sem Help, devolvendo a mensagem e a solução por referência).

@author Joni
@since  10/11/2026
@return logical, .T. se a moeda pode ser usada
/*/
Static Function F10VldMoe( oModel, lHelp, cMsg, cSol )
    Local lRet          := .T.
    Local cMoeda        := AllTrim(oModel:GetValue('MODEL_P56','P56_E1MOED'))
    Local nMoeFin       := 0

    Default lHelp       := .F.
    Default cMsg        := ""
    Default cSol        := ""

    If !Empty(cMoeda) .And. cMoeda <> "R$"
        nMoeFin         := Posicione('SYF', 1, FWxFilial('SYF') + oModel:GetValue('MODEL_P56','P56_E1MOED'), 'YF_MOEFAT')
        //Moeda do Financeiro 0 ou 1 é tratada como nacional na gravação (F10Commit): sem conferência de taxa
        If nMoeFin > 1 .And. RecMoeda(dDataBase, nMoeFin) <= 0
            lRet        := .F.
            cMsg        := "A moeda " + cMoeda + " não tem taxa cadastrada para " + DToC(dDataBase) + "."
            cSol        := "Cadastre a taxa da moeda nessa data antes de incluir o título."
        EndIf
        If !lRet .And. lHelp
            F10Erro( oModel, 'P56_E1MOED', cMsg, cSol )     //sem Help no valid: um aviso só (11/11/2026)
        EndIf
    EndIf

Return lRet
/*/{Protheus.doc} F10MoedaPO
    Retorna a Moeda da PO selecionada da SW2 (cópia do MoedaPO do F0121801;
    sem Help: a validação do PO já avisa).

@author Joni
@since  20/10/2026
/*/
Static Function F10MoedaPO( oModel )
    Local cQuery            := ""
    Local cAliasSW2         := ""
    Local cNumPO            := oModel:GetValue('MODEL_P56','P56_PO_NUM')
    Local cRetMoeda         := oModel:GetValue('MODEL_P56','P56_E1MOED')

    cQuery += " SELECT                                              "
    cQuery += "     SW2.W2_MOEDA                                    "
    cQuery += " FROM " + RetSqlName("SW2") + " SW2                  "
    cQuery += " WHERE                                               "
    cQuery += "     SW2.W2_FILIAL           = '" + FWxFilial("SW2") + "'    "
    cQuery += " AND SW2.W2_PO_NUM           = '" + PadR(cNumPO, TamSX3("W2_PO_NUM")[1]) + "'    "
    cQuery += " AND SW2.D_E_L_E_T_  = ' '                           "

    cAliasSW2 := MPSysOpenQuery(ChangeQuery(cQuery))

    If !(cAliasSW2)->( EoF() ) .And. !Empty((cAliasSW2)->W2_MOEDA)
        cRetMoeda := (cAliasSW2)->W2_MOEDA
    Endif

    (cAliasSW2)->( dbCloseArea() )

Return( cRetMoeda )
/*/{Protheus.doc} F01219LQ
    Liquidação de Claim e Reembolso (cópia do F01218LIQ).
    Garantia é baixada pela rotina de lote (F0121913).
    Baixa total pelo FINA070 automático + P56 + P55 "LQ" numa transação
    (motor na biblioteca F0121911 "BAIXA").
    Execução via MENUDEF

@author Joni
@since  20/10/2026
/*/
User Function F01219LQ()
    Local aArea             := FWGetArea()
    Local aAreaSE1          := SE1->( FWGetArea() )
    Local aRet              := {}
    Local aRes              := {}
    Local cHelpMsg          := ""
    Local cHelpSol          := ""
    Local cHelpTipo         := "Atenção"
    Local cChave            := ""
    Local nAcao             := U_F0121911("ACAOIDX", P56->P56_ACAO)
    Local nRecSE1           := 0

    cChave                  := "PO: " + AllTrim(P56->P56_PO_NUM) + CRLF + CRLF + "Prefixo: " + P56->P56_E1PREF + " | Título: " + P56->P56_E1NUM

    If nAcao == 0
        cHelpMsg            := "Este lançamento não é do Claim, Garantia e Reembolso."
        cHelpSol            := ""
    ElseIf nAcao == 2
        cHelpMsg            := "Garantia é baixada em Liquidação/Estorno Garantia."
        cHelpSol            := "Use SIGAEIC > Atualizações > Liquidação/Estorno Garantia."
    ElseIf !Empty( P56->P56_E1BAIX )
        cHelpMsg            := "Somente lançamentos com situação 'Aberto' podem ser liquidados."
        cHelpSol            := cChave
    Else
        nRecSE1             := F10RecSE1()
        If nRecSE1 == 0
            cHelpMsg        := "Título não localizado no módulo Financeiro" + CRLF + "Entre em contato com administrador Protheus"
            cHelpSol        := cChave
        Else
            SE1->(DbGoTo(nRecSE1))
            If SE1->E1_SALDO <> SE1->E1_VALOR
                cHelpMsg    := "O título já tem baixa no Financeiro: a liquidação do Claim, Garantia e Reembolso é sempre total."
                cHelpSol    := cChave
            Else
                //Janela de perguntas para preenchimento dos campos de Liquidacao do titulo a receber
                aRet        := F10PergLq( nAcao, nRecSE1 )

                If aRet[1]
                    FwMsgRun(,{ || aRes := U_F0121911("BAIXA", nRecSE1, aRet[2], P56->(RecNo())) }, "Aguarde", "Liquidação do título")
                    If aRes[1]
                        cHelpMsg    := "Liquidação de " + U_F0121911("ACOES")[nAcao] + " realizada com sucesso!"
                        cHelpSol    := cChave
                        cHelpTipo   := "Sucesso"
                    Else
                        cHelpMsg    := aRes[2]
                        cHelpSol    := "Nada foi gravado: o título, o lançamento e o rastro ficam como estavam."
                        cHelpTipo   := "Erro"
                    EndIf
                    FreeObj(aRet[2])
                Else
                    cHelpMsg        := "Liquidação abortada pelo usuário"
                    cHelpSol        := cChave
                EndIf
            EndIf
        EndIf
    Endif

    If cHelpTipo == "Sucesso"
        FWAlertSuccess(cHelpMsg + CRLF + CRLF + cHelpSol, F10_TITULO)
    Else
        Help(NIL, NIL, cHelpTipo, NIL, cHelpMsg, 1, 0, NIL, NIL, NIL, NIL, .F., {cHelpSol})
    EndIf

    FWRestArea( aAreaSE1    )
    FWRestArea( aArea       )

Return( Nil )
/*/{Protheus.doc} F10Pict
    Máscara do campo para o ParamBox. D-02 do teste 21/10: X3_PICTURE vazio
    chegava como espaços e, no webapp, o campo não aceitava digitação.

@author Joni
@since  21/10/2026
@param  cCampo, character, campo do SX3
@param  cPadrao, character, máscara quando o SX3 não tem
@return character
/*/
Static Function F10Pict( cCampo, cPadrao )
    Local cPict         := AllTrim(GetSX3Cache(cCampo, "X3_PICTURE"))
Return IIf(Empty(cPict), cPadrao, cPict)
/*/{Protheus.doc} F10PergLq
    ParamBox da liquidação, igual ao PergLiq do Repatriamento (F0121801) desde
    10/11/2026 (retorno da CAOA): Contrato, Banco, Agência, Conta, Referência
    (só leitura), Motivo Baixa*, Desc. Motivo, PO, Valor, Data da Baixa*, Moeda,
    Taxa Contratada* (R$ = 1, fixa; outra moeda começa em zero), Valor em R$
    (chamado 001055: Valor x Taxa, só leitura) e Observações.
    Contrato não é obrigatório; banco, agência e conta só quando o motivo
    movimenta banco (F7G_MOVBCO = S; a Dação não movimenta).

@author Joni
@since  20/10/2026
@param  nAcao, numeric, ação
@param  nRecSE1, numeric, RecNo do título
@return array, {lOk, oBx (JsonObject)}
/*/
Static Function F10PergLq( nAcao, nRecSE1 )
    Local aParParamBox      := {}
    Local aRetParamBox      := {}
    Local aRet              := {.F., Nil}
    Local nTaxaBx           := 0
    Local oBx               := Nil

    Private lTaxaBx         := .T.
    Private cMovBco         := ""

    SE1->(DbGoTo(nRecSE1))

    //Como no Repatriamento: R$ com taxa 1 fixa; outra moeda começa em zero (taxa contratada, obrigatória)
    If AllTrim(P56->P56_E1MOED) == "R$"
        lTaxaBx             := .F.
        nTaxaBx             := 1
    Else
        lTaxaBx             := .T.
        nTaxaBx             := 0
    Endif

    //01
    aAdd(aParParamBox, {1, "Contrato"       , Space(TamSX3("P56_CONTRA")[1]), F10Pict("P56_CONTRA", "@!"), "", "", "", 80, .F.})
    //02
    aAdd(aParParamBox, {1, "Banco"          , Space(TamSX3("P56_E1BANC")[1]), F10Pict("P56_E1BANC", "@!"), "Vazio() .Or. U_F01219Bc(MV_PAR02)", "SA6", "", 30, .F.})
    //03
    aAdd(aParParamBox, {1, "Agência"        , Space(TamSX3("P56_E1AGEN")[1]), F10Pict("P56_E1AGEN", "@!"), "Vazio() .Or. U_F01219Ag(MV_PAR02, MV_PAR03)", "", "", 40, .F.})
    //04
    aAdd(aParParamBox, {1, "Conta"          , Space(TamSX3("P56_E1CONT")[1]), F10Pict("P56_E1CONT", "@!"), "Vazio() .Or. U_F01219Ct(MV_PAR02, MV_PAR03, MV_PAR04)", "", "", 60, .F.})
    //05
    aAdd(aParParamBox, {1, "Referência"     , PadR(P56->P56_E1XREF, TamSX3("P56_E1XREF")[1]), F10Pict("P56_E1XREF", "@!"), "", "", ".F.", 100, .F.})
    //06
    aAdd(aParParamBox, {1, "Motivo Baixa"   , Space(TamSX3("P56_MOTBAI")[1]), F10Pict("P56_MOTBAI", "@!"), "Vazio() .Or. U_F01219Mt(MV_PAR06, 'MV_PAR07')", "F7G", "", 40, .T.})
    //07
    aAdd(aParParamBox, {1, "Desc. Motivo"   , Space(TamSX3("F7G_DESCRI")[1]), "", "", "", ".F.", 100, .F.})
    //08
    aAdd(aParParamBox, {1, "PO"             , P56->P56_PO_NUM   , "", "", "", ".F.", 100, .F.})
    //09
    aAdd(aParParamBox, {1, "Valor"          , P56->P56_E1VALO   , F10Pict("P56_E1VALO", "@E 999,999,999.99"), "", "", ".F.", 100, .F.})
    //10
    aAdd(aParParamBox, {1, "Data da Baixa"  , dDataBase, "", "U_F01219Bx(MV_PAR10)", "", "", 70, .T.})
    //11
    aAdd(aParParamBox, {1, "Moeda"          , P56->P56_E1MOED   , "", "", "", ".F.", 40, .F.})
    //12
    //Chamado 001055: a taxa recalcula o Valor em R$
    aAdd(aParParamBox, {1, "Taxa Contratada", nTaxaBx, F10Pict("P56_E1TAXA", "@E 999,999.99999999"), "U_F01219VR(MV_PAR09, MV_PAR12, 'MV_PAR13')", "", "lTaxaBx", 70, lTaxaBx})
    //13 Chamado 001055 (Érika): Valor em R$ = Valor x Taxa Contratada (só leitura; R$ = o próprio valor)
    aAdd(aParParamBox, {1, "Valor em R$"    , Round(P56->P56_E1VALO * nTaxaBx, 2), F10Pict("E1_VLCRUZ", "@E 999,999,999.99"), "", "", ".F.", 100, .F.})
    //14
    aAdd(aParParamBox, {11, "Observações"   , "", ".T.", ".T.", .F.})

    If ParamBox(aParParamBox, "Liquidação " + U_F0121911("ACOES")[nAcao], @aRetParamBox, {|| U_F01219VT("TELA") }, , .T., , , , , .F., .F.)

        If MsgYesNo("Confirma a liquidação deste lançamento?", "Atenção")
            oBx                 := JsonObject():New()
            oBx["CONTRATO"]     := aRetParamBox[1]
            oBx["BANCO"]        := aRetParamBox[2]
            oBx["AGENCIA"]      := aRetParamBox[3]
            oBx["CONTA"]        := aRetParamBox[4]
            oBx["REFER"]        := aRetParamBox[5]
            oBx["MOTBX"]        := aRetParamBox[6]
            oBx["DATA"]         := aRetParamBox[10]
            oBx["TAXA"]         := IIf(lTaxaBx, aRetParamBox[12], 1)
            oBx["OBS"]          := aRetParamBox[14]
            aRet                := {.T., oBx}
        EndIf
    Endif

Return( aRet )
/*/{Protheus.doc} F01219EL
    Estorno da liquidação de Claim e Reembolso (cópia do F01218ELI):
    cancela a baixa (FINA070 opção 5, P-11) + limpa a liquidação na P56 +
    P55 "ET" numa transação (motor F0121911 "ESTBX"). Garantia é estornada
    pela rotina de lote (F0121913).

@author Joni
@since  20/10/2026
/*/
User Function F01219EL()
    Local lRet          := .F.
    Local aSays         := {}
    Local aButtons      := {}
    Local aRes          := {}
    Local lOk           := .F.
    Local cHelpMsg      := ""
    Local cHelpSol      := ""
    Local cHelpTipo     := "Atenção"
    Local cChave        := ""
    Local nAcao         := U_F0121911("ACAOIDX", P56->P56_ACAO)
    Local nRecSE1       := 0
    Local aVlrBx        := {}

    cChave              := "PO: " + AllTrim(P56->P56_PO_NUM) + CRLF + CRLF + "Prefixo: " + P56->P56_E1PREF + " | Título: " + P56->P56_E1NUM

    If nAcao == 0
        cHelpMsg        := "Este lançamento não é do Claim, Garantia e Reembolso."
    ElseIf nAcao == 2
        cHelpMsg        := "Garantia é estornada em Liquidação/Estorno Garantia."
        cHelpSol        := "Use SIGAEIC > Atualizações > Liquidação/Estorno Garantia."
    ElseIf Empty(P56->P56_E1BAIX) .Or. !Empty(P56->P56_DATCOM) .Or. !Empty(P56->P56_USUCOM)
        cHelpMsg        := "Somente lançamentos com situação 'Liquidado' podem ter a liquidação estornada."
        cHelpSol        := cChave
    Else
        nRecSE1         := F10RecSE1()
        If nRecSE1 == 0
            cHelpMsg    := "Título não localizado no módulo Financeiro" + CRLF + "Entre em contato com administrador Protheus"
            cHelpSol    := cChave
        Else
            //Popula as linhas que serão mostradas na tela
            aAdd(aSays, "Esta ação tem como objetivo realizar o Estorno da Baixa")
            aAdd(aSays, "Título - " + P56->P56_E1NUM + "| Prefixo - " + P56->P56_E1PREF + "| Parcela - " + P56->P56_E1PARC + "| Tipo - " + P56->P56_E1TIPO )
            aAdd(aSays, "Data da Baixa - " + DtoC( P56->P56_E1BAIX) )
            aAdd(aSays, "Moeda - " + P56->P56_E1MOED + "| Valor - " + Transform( P56->P56_E1VALO    ,GetSX3Cache("P56_E1VALO"   ,"X3_PICTURE") ) )
            //Chamado 001055 (Érika): taxa e valor em R$ da liquidação que será estornada
            aVlrBx  := U_F0121911("VLRBX", nRecSE1, P56->(RecNo()))
            aAdd(aSays, "Taxa - " + AllTrim(Transform( aVlrBx[1], F10Pict("P56_E1TAXA", "@E 999,999.99999999") )) + ;
                        "| Valor em R$ - " + AllTrim(Transform( aVlrBx[2], F10Pict("E1_VLCRUZ", "@E 999,999,999.99") )) )

            //Botões da tela, cada botão tem um Bloco de Código
            aAdd(aButtons, { 1, .T., {|| lOk := .T., FechaBatch() }} )
            aAdd(aButtons, { 2, .T., {|| lOk := .F., FechaBatch() }} )

            //Chama a tela principal
            FormBatch("Estornar Liquidação - " + U_F0121911("ACOES")[nAcao], aSays, aButtons)

            If lOk
                FwMsgRun(,{ || aRes := U_F0121911("ESTBX", nRecSE1, P56->(RecNo())) }, "Aguarde", "Estorno da liquidação")
                lRet            := aRes[1]
                If lRet
                    cHelpMsg    := "Estorno da liquidação de " + U_F0121911("ACOES")[nAcao] + " realizado com sucesso!"
                    cHelpSol    := cChave
                    cHelpTipo   := "Sucesso"
                Else
                    cHelpMsg    := aRes[2]
                    cHelpSol    := "Nada foi gravado: o título, o lançamento e o rastro ficam como estavam."
                    cHelpTipo   := "Falha"
                EndIf
            Else
                cHelpMsg        := "Estorno da liquidação abortado pelo usuário"
                cHelpSol        := cChave
            EndIf
        EndIf
    Endif

    If cHelpTipo == "Sucesso"
        FWAlertSuccess(cHelpMsg + CRLF + CRLF + cHelpSol, F10_TITULO)
    Else
        Help(NIL, NIL, cHelpTipo, NIL, " " + CRLF + cHelpMsg, 1, 0, NIL, NIL, NIL, NIL, .F., {" " + CRLF + cHelpSol})
    EndIf

Return( lRet )
/*/{Protheus.doc} F01219RS
    Rastro (P55) do título do lançamento posicionado (só leitura).

@author Joni
@since  20/10/2026
/*/
User Function F01219RS()
    Local nRecSE1       := F10RecSE1()

    If nRecSE1 == 0
        Help(NIL, NIL, "F0121910", NIL, "Título não localizado no módulo Financeiro.", 1, 0, NIL, NIL, NIL, NIL, .F., ;
            {"Entre em contato com o administrador Protheus."})
    Else
        U_F0121912("CONSULTA", nRecSE1)
    EndIf

Return Nil
/*/{Protheus.doc} F10QryBco
    Query para pesquisa de Banco, Agencia e Conta Corrente (cópia do QRYBANCO)

@author Joni
@since  20/10/2026
/*/
Static Function F10QryBco(  cBanco      as character    ,;
                            cAgencia    as character    ,;
                            cConta      as character     ;
                        )
    Local cQuery  := ""

    cQuery := " SELECT                                          "
    cQuery += "         A6_COD, A6_AGENCIA, A6_NUMCON           "
    cQuery += "    FROM " + RetSqlName("SA6") + " SA6           "
    cQuery += " WHERE A6_FILIAL = '" + xFilial("SA6") + "'      "

    If !Empty(cBanco)
        cQuery += "    AND A6_COD = '" + PadR(cBanco, TamSX3("A6_COD")[1]) + "' "
    EndIf

    If !Empty(cAgencia)
        cQuery += "    AND A6_AGENCIA = '" + PadR(cAgencia, TamSX3("A6_AGENCIA")[1]) + "' "
    EndIf

    If !Empty(cConta)
        cQuery += "    AND A6_NUMCON = '" + PadR(cConta, TamSX3("A6_NUMCON")[1]) + "' "
    EndIf

    cQuery += "    AND SA6.D_E_L_E_T_ = ' ' "

Return( cQuery )
/*/{Protheus.doc} F10TemBco
    Executa a query de banco e diz se achou.

@author Joni
@since  20/10/2026
@return logical
/*/
Static Function F10TemBco( cBanco, cAgencia, cConta )
    Local cAliasA6      := MPSysOpenQuery(ChangeQuery(F10QryBco(cBanco, cAgencia, cConta)))
    Local lRet          := (cAliasA6)->(!Eof())

    (cAliasA6)->(DbCloseArea())

Return lRet
/*/{Protheus.doc} F01219Bc
    Valida o Banco (SA6) - ParamBox da liquidação (tela e lote)

@author Joni
@since  20/10/2026
/*/
User Function F01219Bc( cBanco  as character )
    Local lRet          := F10TemBco(cBanco)

    If !lRet
        Help(NIL, NIL, "Atenção", NIL, "Banco não encontrado!", 1, 0, NIL, NIL, NIL, NIL, .F., {"Informe um banco cadastrado (use a lupa)."})
    EndIf

Return( lRet )
/*/{Protheus.doc} F01219Ag
    Valida a Agência (SA6) - ParamBox da liquidação (tela e lote)

@author Joni
@since  20/10/2026
/*/
User Function F01219Ag( cBanco      as character    ,;
                        cAgencia    as character    ;
                      )
    Local lRet          := F10TemBco(cBanco, cAgencia)

    If !lRet
        Help(NIL, NIL, "Atenção", NIL, "Agência não encontrada!", 1, 0, NIL, NIL, NIL, NIL, .F., {"Informe uma agência do banco informado."})
    EndIf

Return( lRet )
/*/{Protheus.doc} F01219Ct
    Valida a Conta Corrente (SA6) - ParamBox da liquidação (tela e lote)

@author Joni
@since  20/10/2026
/*/
User Function F01219Ct( cBanco      as character    ,;
                        cAgencia    as character    ,;
                        cConta      as character     ;
                      )
    Local lRet          := F10TemBco(cBanco, cAgencia, cConta)

    If !lRet
        Help(NIL, NIL, "Atenção", NIL, "Conta não encontrada!", 1, 0, NIL, NIL, NIL, NIL, .F., {"Informe uma conta do banco e agência informados."})
    EndIf

Return(lRet)
/*/{Protheus.doc} F01219Bx
    Valida data da baixa na liquidação (validação conforme produto padrão):
    entre a emissão do título e a data base. Sem emissão (lote), só a data base.

@author Joni
@since  20/10/2026
@param  dDtBaixa, date, data da baixa
@param  dEmissao, date, emissão do título (padrão: P56 posicionada)
/*/
User Function F01219Bx( dDtBaixa as date, dEmissao as date )
    Local lRet              as logical
    Local cMsgErr           as character
    Local cMsgSol           as character

    Default dEmissao        := IIf(Select("P56") > 0, P56->P56_E1EMIS, CToD(""))

    lRet                    := .T.

    If Empty(dDtBaixa) .Or. dDtBaixa > dDataBase .Or. ( !Empty(dEmissao) .And. dDtBaixa < dEmissao )
        lRet                := .F.

        cMsgErr             :=  " "                                                                                         + CRLF  +;
                                "A Data da Baixa não pode ser maior que a data base do sistema " + DtoC(dDataBase )          + CRLF  +;
                                IIf(Empty(dEmissao), "", "nem menor que a data de emissão " + DtoC(dEmissao) )

        cMsgSol             :=  "Informe uma data válida"

        Help(NIL, NIL, "Atenção", NIL, cMsgErr, 1, 0, NIL, NIL, NIL, NIL, .F., {cMsgSol})
    Endif

Return(lRet)
/*/{Protheus.doc} F01219VR
    Chamado 001055 (Érika, 09/12/2026): recalcula o "Valor em R$" do ParamBox
    da liquidação (tela do Claim/Reembolso e lote) quando a Taxa Contratada
    muda: Valor x Taxa, arredondado em 2 casas. No lote, com a variável
    Private aF13VlBx (valores dos títulos marcados), soma o valor em R$ de
    cada título, como o Financeiro converte cada baixa. Não recusa a taxa:
    a obrigatoriedade fica no Tudo OK da tela.

@author Joni
@since  09/12/2026
@param  nValor, numeric, valor na moeda do título (total do lote)
@param  nTaxa, numeric, taxa contratada
@param  cVarRS, character, nome do MV_PAR do Valor em R$
@return logical, sempre .T.
/*/
User Function F01219VR( nValor, nTaxa, cVarRS )
    Local nValRS        := 0
    Local nI            := 0

    Default nValor      := 0
    Default nTaxa       := 0
    Default cVarRS      := ""

    If Type("aF13VlBx") == "A" .And. Len(aF13VlBx) > 0
        For nI := 1 To Len(aF13VlBx)
            nValRS      += Round(aF13VlBx[nI] * nTaxa, 2)
        Next nI
    Else
        nValRS          := Round(nValor * nTaxa, 2)
    EndIf

    If !Empty(cVarRS) .And. Type(cVarRS) == "N"
        &(cVarRS + " := " + cValToChar(nValRS))   //macro não enxerga a Local: vai o número
    EndIf

Return .T.
/*/{Protheus.doc} F01219PR
    Pesquisar Referência (chamado 001003, item 2): pede uma parte da Referência
    (P56_REFERE), procura nos lançamentos do browse (Claim, Garantia e Reembolso
    da filial) e posiciona o browse no escolhido. Mais de um: lista para escolher.
    Sem índice novo: a busca é por "contém", sem diferenciar maiúsculas.

@author Joni
@since  24/11/2026
@type   User Function
@return logical, .T. quando posicionou
/*/
User Function F01219PR()
    Local aPar      := {}
    Local aRet      := {}
    Local aLin      := {}
    Local aAcoes    := U_F0121911("ACOES")
    Local cTxt      := ""
    Local cQry      := ""
    Local cAli      := ""
    Local nSel      := 0
    Local nTam      := TamSX3("P56_REFERE")[1]
    Local oDlg      := Nil
    Local oLbx      := Nil
    Local lRet      := .F.

    aAdd(aPar, {1, "Referência (contém)", Space(nTam), "@!", "", "", "", 120, .T.})

    If !ParamBox(aPar, "Pesquisar Referência", @aRet, , , .T., , , , , .F., .F.)
        Return .F.
    EndIf

    cTxt            := Upper(AllTrim(aRet[1]))
    If Empty(cTxt)
        Return .F.
    EndIf
    cTxt            := StrTran(StrTran(cTxt, "'", "''"), "%", "")

    cQry := "SELECT P56.R_E_C_N_O_ REC, P56_ACAO, P56_E1NUM, P56_REFERE, P56_CHASSI, P56_E1EMIS "
    cQry += "  FROM " + RetSqlName("P56") + " P56 "
    cQry += " WHERE P56.D_E_L_E_T_ = ' ' "
    cQry += "   AND P56_FILIAL = '" + xFilial("P56") + "' "
    cQry += "   AND RTRIM(P56_ACAO) IN ('" + aAcoes[1] + "','" + aAcoes[2] + "','" + aAcoes[3] + "') "
    cQry += "   AND UPPER(P56_REFERE) LIKE '%" + cTxt + "%' "
    cQry += " ORDER BY P56_E1NUM, P56.R_E_C_N_O_ "
    cAli            := MPSysOpenQuery(cQry)
    While !(cAli)->(Eof())
        aAdd(aLin, {AllTrim((cAli)->P56_ACAO), (cAli)->P56_E1NUM, AllTrim((cAli)->P56_REFERE), ;
                    AllTrim((cAli)->P56_CHASSI), DToC(SToD((cAli)->P56_E1EMIS)), (cAli)->REC})
        (cAli)->(DbSkip())
    EndDo
    (cAli)->(DbCloseArea())

    If Empty(aLin)
        FWAlertWarning("Nenhum lançamento com a Referência contendo '" + AllTrim(aRet[1]) + "'." + CRLF + ;
            "Confira o texto ou pesquise só uma parte da Referência.", "Pesquisar Referência")
        Return .F.
    EndIf

    If Len(aLin) == 1
        nSel        := 1
    Else
        DEFINE MSDIALOG oDlg TITLE "Pesquisar Referência - " + cValToChar(Len(aLin)) + " lançamentos" FROM 0, 0 TO 400, 900 PIXEL
        @ 005, 005 LISTBOX oLbx FIELDS HEADER "Ação", "Título", "Referência", "Chassis", "Emissão" ;
            SIZE 440, 168 OF oDlg PIXEL ON DBLCLICK (nSel := oLbx:nAt, oDlg:End())
        oLbx:SetArray(aLin)
        oLbx:bLine  := {|| {aLin[oLbx:nAt][1], aLin[oLbx:nAt][2], aLin[oLbx:nAt][3], aLin[oLbx:nAt][4], aLin[oLbx:nAt][5]}}
        @ 180, 345 BUTTON "Posicionar" SIZE 045, 012 OF oDlg PIXEL ACTION (nSel := oLbx:nAt, oDlg:End())
        @ 180, 400 BUTTON "Cancelar"   SIZE 045, 012 OF oDlg PIXEL ACTION oDlg:End()
        ACTIVATE MSDIALOG oDlg CENTERED
    EndIf

    If nSel > 0
        P56->(DbGoTo(aLin[nSel][6]))
        If ValType(__oBrwF10) == "O"
            __oBrwF10:GoTo(aLin[nSel][6], .T.)
        EndIf
        lRet        := .T.
    EndIf

Return lRet
/*/{Protheus.doc} F01219AN
    Anexar Documento (chamado 001010): banco de conhecimento do Protheus para o
    lançamento posicionado (MsDocument da P56, em modo de manutenção). Chamado
    pelo menu: o MsDocument direto no ACTION recebia a posição do item no menu
    como opção e não abria a janela.

@author Joni
@since  25/11/2026
@type   User Function
@return nil
/*/
User Function F01219AN()
    Local aArea         := FWGetArea()

    Private cCadastro   := F10_TITULO + IIf(Empty(P56->P56_ACAO), "", " - " + AllTrim(P56->P56_ACAO) + " " + AllTrim(P56->P56_E1NUM))

    If P56->(Eof()) .Or. U_F0121911("ACAOIDX", P56->P56_ACAO) == 0
        Help(NIL, NIL, "F0121910", NIL, "Posicione um lançamento de Claim, Garantia ou Reembolso.", 1, 0, NIL, NIL, NIL, NIL, .F., {""})
    Else
        MsDocument("P56", P56->(RecNo()), 4)
    EndIf

    FWRestArea(aArea)

Return Nil
/*/{Protheus.doc} F01219LG
    Legenda

@author Joni
@since  20/10/2026
/*/
User Function F01219LG()
    Local aLegenda := {}
    Local cTitulo  := F10_TITULO

    aAdd( aLegenda, { "BR_VERDE",   "Aberto"    })
    aAdd( aLegenda, { "BR_AZUL",    "Liquidado" })

    BrwLegenda( cTitulo, "Legenda", aLegenda )

Return
/*/{Protheus.doc} F01219Mt
    Valida o Motivo da baixa (F7G) e preenche a descrição (tela e lote)

@author Joni
@since  20/10/2026
@param  cMotivo, character, sigla do motivo
@param  cVarDesc, character, nome da variável MV_PARxx que recebe a descrição
/*/
User Function F01219Mt( cMotivo, cVarDesc )
    Local lRet          as logical
    Local aAreaAtu      as array
    Local aAreaF7G      as array
    Local cMotBx        as character

    Default cMotivo     := ""
    Default cVarDesc    := ""

    lRet                := .F.
    aAreaAtu            := FWGetArea()
    aAreaF7G            := F7G->( FWGetArea() )
    cMotBx              := PadR( cMotivo   ,GetSX3Cache("F7G_SIGLA"    ,"X3_TAMANHO") )

    F7G->( dbSetOrder(1) ) //F7G_FILIAL+F7G_SIGLA

    if F7G->( msSeek( FWxFilial("F7G") + cMotBx ) )

        lRet        := .T.
        If !Empty(cVarDesc) .And. Type(cVarDesc) <> "U"
            &(cVarDesc + " := F7G->F7G_DESCRI")
        EndIf
        If Type("cMovBco") == "C"
            cMovBco     := F7G->F7G_MOVBCO
        EndIf

    Else
        Help(NIL, NIL, "Atenção", NIL, "Motivo de baixa não encontrado!", 1, 0, NIL, NIL, NIL, NIL, .F., {"Informe um motivo cadastrado (use a lupa)."})
    Endif

    FWRestArea( aAreaF7G )
    FWRestArea( aAreaAtu )

Return( lRet )
/*/{Protheus.doc} F01219VT
    Validação Tudo OK do ParamBox de liquidação (no lugar do VldTd).
    Desde 10/11/2026 (retorno da CAOA), como o VldTd do Repatriamento: data,
    motivo e, fora do R$, a taxa são obrigatórios; contrato não; banco,
    agência e conta só quando o motivo movimenta banco (F7G_MOVBCO = S).
    Banco informado precisa formar uma conta cadastrada (SA6).

@author Joni
@since  20/10/2026
@param  cLayout, character, "TELA" (F0121910) ou "LOTE" (F0121913)
/*/
User Function F01219VT( cLayout )
    Local lRet      as logical
    Local cMsgErr   as character
    Local cMsgSol   as character
    Local cAuxMsg   as character
    Local cBanco    as character
    Local cAgencia  as character
    Local cConta    as character
    Local cMotivo   as character
    Local cMovBx    as character
    Local dData     as date

    Default cLayout := "TELA"

    lRet            := .T.
    cMsgErr         := ""
    cMsgSol         := ""
    cAuxMsg         := ""

    If cLayout == "LOTE"
        // Lote: 01 Data, 02 Banco, 03 Agência, 04 Conta, 05 Motivo, 06 Desc., 07 Observação
        dData       := MV_PAR01
        cBanco      := MV_PAR02
        cAgencia    := MV_PAR03
        cConta      := MV_PAR04
        cMotivo     := MV_PAR05
    Else
        // Tela (como o Repatriamento): 01 Contrato, 02 Banco, 03 Agência, 04 Conta, 05 Ref., 06 Motivo,
        // 07 Desc., 08 PO, 09 Valor, 10 Data, 11 Moeda, 12 Taxa, 13 Valor em R$ (chamado 001055), 14 Observações
        dData       := MV_PAR10
        cBanco      := MV_PAR02
        cAgencia    := MV_PAR03
        cConta      := MV_PAR04
        cMotivo     := MV_PAR06
        If Type("lTaxaBx") == "L" .And. lTaxaBx .And. MV_PAR12 <= 0
            cAuxMsg += "Taxa Contratada" + CRLF
        Endif
    EndIf

    //O motivo diz se a baixa movimenta banco (a Dação não movimenta)
    cMovBx          := ""
    If !Empty( cMotivo )
        cMovBx      := Posicione("F7G", 1, FWxFilial("F7G") + PadR(cMotivo, GetSX3Cache("F7G_SIGLA", "X3_TAMANHO")), "F7G_MOVBCO")
    EndIf

    if Empty( dData )
        cAuxMsg     += "Data"           + CRLF
    Endif
    if Empty( cMotivo )
        cAuxMsg     += "Motivo da baixa" + CRLF
    Endif
    if cMovBx == "S"
        if Empty( cBanco )
            cAuxMsg += "Banco"          + CRLF
        Endif
        if Empty( cAgencia )
            cAuxMsg += "Agência"        + CRLF
        Endif
        if Empty( cConta )
            cAuxMsg += "Conta"          + CRLF
        Endif
    Endif

    if !Empty(cAuxMsg)
        lRet        := .F.
        cMsgErr     :=  " "                                                         + CRLF +;
                        "Existem campo(s) obrigatório(s) não informado(s)"          + CRLF + CRLF +;
                        cAuxMsg
        cMsgSol     :=  IIf(cMovBx == "S", "O motivo da baixa " + AllTrim(cMotivo) + " movimenta banco: informe os dados bancários.", ;
                        "Informe os campos obrigatórios")
    ElseIf !Empty(cBanco) .And. !F10TemBco(cBanco, cAgencia, cConta)
        lRet        := .F.
        cMsgErr     := "Banco, agência e conta não formam uma conta cadastrada."
        cMsgSol     := "Confira os dados bancários (SA6)."
    Endif

    if !lRet
        Help(NIL, NIL, "Atenção", NIL, cMsgErr, 1, 0, NIL, NIL, NIL, NIL, .F., {cMsgSol})
    Endif

Return( lRet )
