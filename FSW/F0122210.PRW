#INCLUDE 'TOTVS.CH'
#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'FWBROWSE.CH'

Static __cMarca  := GetMark()
Static __cEvtKey := ""      // evita rastro duplicado no InTTS

//------------------------------------------------------------------
/*/{Protheus.doc} F0122210
            Manutenção de Carta de Crédito CAOA
            EIC08-ID01222-Carta de Crédito (MIT041 V3)
            Browse da P57 (só revisão ativa por padrão) com legenda; vínculos de
            PA (F0122211), renovação (F0122212/13), Cockpit (F0122214) e tela de
            vínculo pela liquidação do câmbio (F0122215). Regras e gravações na
            biblioteca F0122216.

@author     Alexandre Caetano
@since      02/10/2026
@version    12.1.2510
@type       User function
@history    19/10/2026; Joni; Browse com filtro da revisão ativa e legenda; ID de modelo próprio (F2210MDL);
            travas do Alterar (32B-Amount, 31D, nº da carta e saldos; 59/32B com vínculo); saldos reais (F0122216);
            Excluir desvincula tudo dentro da transação do MVC (FWModelEvent); menu com Desvincular, Anexos,
            Relatório; vínculos com busca real de PAs e marcação corrigida; renovação em transação;
            Cockpit; F0122215 recebe o PA do câmbio. Removidos os dados de TESTE e a U_GatCalcP57.
@history    26/10/2026; Joni; Retorno da CAOA: só PA sem associação na vinculação (P-09); rótulos das telas
            de vínculo/Cockpit iguais ao cadastro; 44C <= 31D; Visualizar embarque pela manutenção padrão
            (DI500Manut); revisão começa em "0" (F10ProxRev).
@history    28/10/2026; Joni; Retorno da CAOA (rodada 4): carta encerrada (P57_FIM) com legenda própria e sem
            movimento; Adiant. Vinculados na barra e Desvincular em Outras Ações; browse abre por L/C+Revisão e
            ordena pelo clique no título (L/C, 59-Benef, 31D, 44C); câmbio vincula pela Carta L/C da parcela
            (F0122215 sem a tela de escolha).
@history    29/10/2026; Odair Junior; Retorno da CAOA (rodada 5): no Alterar, 59-Benef/Loja e 32B-Moeda fechados sempre
            (antes só com vínculo); inclusão recusa 20-Doc Num que já existe na filial (F10NumOk); browse com a
            Filial do próprio FWMBrowse (código - nome) logo após a legenda e com 59-Cod Benef, Loja e 31C-Dt Issue;
            saldos arredondados (sem -0,00).
@history    11/11/2026; Joni; Incidente da CAOA (movimentação do browser): na Vinculação de Adiantamentos, marcar uma
            linha redesenhava a grade a partir da linha marcada (linhas de cima sumiam e voltavam embaralhadas ao
            andar com as setas). Marcar uma atualiza só a linha (LineRefresh); marcar todas volta ao topo com a
            grade inteira (Refresh(.T.)).
@history    13/11/2026; Joni; Retorno da CAOA (13/11): as validações da tela (campos, confirmação e abertura) avisam
            pelo oModel:SetErrorMessage (F10Erro), um aviso só; antes o Help() saía junto com o "Valor inválido" do
            MVC (ex.: 20-Doc Num repetido). Nome do 59-Benef no vínculo, no cabeçalho e na escolha do PA busca a SA2
            com o código/loja no tamanho do A2_COD/A2_LOJA.
@history    17/11/2026; Joni; Chamado 000972: campos novos da P57 (Tipo, SAP/Gesplan, Desemb. Ini, Prazo, Comissão,
            Cob Comiss. e Fech Cambio), de digitação livre, no grupo "Dados complementares" do cabeçalho (F10Compl).
            A renovação (RevLC) já copia todos os campos reais da carta, inclusive estes.
@history    17/12/2026; Joni; Chamado 001079 (reestruturação EIC08-ID01222): a carta passa a vincular PR (aprovada,
            não liquidada, sem carta e sem associação a invoice) de qualquer filial selecionada no filtro (seleção de
            filiais da SM0, as da empresa da filial logada já marcadas); textos PA -> PR; novo item "Negociações" em
            Outras Ações (U_F0122217): Nova Negociação (filiais, PR vinculadas e não negociadas, dados da baixa, baixa
            PR -> PA pela biblioteca, log com Salvar) e Negociações da LC (P59/P63 com Estornar e Desvincular).
@history    17/12/2026; Joni; Chamado 001079 (rodada 2, alinhamento com a biblioteca): NEGITENS lido no formato da
            biblioteca (status e mensagem do item na grade; item desvinculado não marca); negociações da carta pela
            filial e pelo número (todas as revisões); "Valor Vinc." (P57_VALVIN) e "Valor Neg." (D-07) no cabeçalho,
            no rodapé do cadastro e na renovação; 'Adiant. Vinculados' passa a 'PR Vinculadas' e textos do vínculo PR.
/*/
//-------------------------------------------------------------------
User Function F0122210()
    Local oBrowse as object
    Local cFim    as character

    //Criação do objeto Browse
    oBrowse := FWMBrowse():New()

    //Seta o Alias Browse
    oBrowse:SetAlias('P57')
    oBrowse:SetMenuDef("F0122210")

    //Seta a descrição do Browse
    oBrowse:SetDescription('Manutenção de Carta de Crédito CAOA')

    // Rodada 2 (20/10): colunas da Previa (20-Doc Num, Revisao, 59-Benef, 32B-Moeda/Amount, Saldo, 31D, 44C)
    // Barra do FWMBrowse (webapp): um botao por operacao principal (3, 4 e 2). Rodada 4 (28/10, CAOA): o
    // Adiant. Vinculados e o primeiro item de operacao 2 do MenuDef e ocupa essa vaga; Desvincular e
    // Visualizar ficam em Outras Acoes e o Visualizar segue no duplo clique.

    //Legenda (antes das colunas). Carta encerrada (P57_FIM = 1, rodada 4) vem antes das situacoes da ativa
    cFim    := IIf( P57->( FieldPos("P57_FIM") ) > 0, " .And. P57_FIM <> '1'", "" )
    oBrowse:AddLegend("P57_BLOQRV == 'S'"                                                                                   ,"GRAY"   ,"Revisão antiga (bloqueada)"  )
    If !Empty( cFim )
        oBrowse:AddLegend("P57_BLOQRV <> 'S' .And. P57_FIM == '1'"                                                          ,"BLACK"  ,"Carta encerrada"             )
    EndIf
    oBrowse:AddLegend("P57_BLOQRV <> 'S'" + cFim + " .And. !Empty(P57_DTEXP) .And. P57_DTEXP < dDataBase"                      ,"RED"    ,"Vencida (31D)"               )
    oBrowse:AddLegend("P57_BLOQRV <> 'S'" + cFim + " .And. (Empty(P57_DTEXP) .Or. P57_DTEXP >= dDataBase) .And. P57_SLDDIS <= 0" ,"YELLOW" ,"Ativa sem saldo disponível"  )
    oBrowse:AddLegend("P57_BLOQRV <> 'S'" + cFim + " .And. (Empty(P57_DTEXP) .Or. P57_DTEXP >= dDataBase) .And. P57_SLDDIS > 0"  ,"GREEN"  ,"Ativa com saldo disponível"  )

    //Por padrão só a revisão ativa (o usuário pode desmarcar o filtro)
    // Colunas. A Filial e a do proprio FWMBrowse (codigo - nome da filial), pelo SetOnlyFields. Rodada 5 (29/10,
    // CAOA): ela deve vir logo apos a legenda. Com o SetColumns (rodadas 2 a 4) as colunas do fonte ficavam antes
    // das do dicionario e a Filial ia para o fim; por isso as colunas da F10ColBrw passaram para o SetFields.
    // O X3_BROWSE da P57 nao entra neste browse.
    oBrowse:SetOnlyFields( {'P57_FILIAL'} )
    oBrowse:SetFields( F10ColBrw( oBrowse ) )

    oBrowse:AddFilter("Somente revisão ativa", "P57_BLOQRV <> 'S'", .F., .T.)

    // Rodada 4: abre ordenado por L/C + Revisão (índice 3); sem ele, pelo número (índice 2)
    P57->( DbSetOrder( IIf( Empty( P57->( IndexKey(3) ) ), 2, 3 ) ) )

    //Ativa o Browse
    oBrowse:Activate()

Return()
//-------------------------------------------------------------------
/*/{Protheus.doc} F10ColBrw
            Colunas do browse da carta que vêm do fonte (rodada 5, CAOA 29/10): 20-Doc Num, Revisao,
            59-Cod Benef, Loja, 59-Benef, 32B-Curr Cod, 32B-Amount, Saldo Disp., 31D-Dt Expir,
            44C-Late Shi e 31C-Dt Issue. A Filial (código - nome) é a do próprio FWMBrowse.
@author     Joni
@since      20/10/2026
@type       Static Function
@param      oBrowse, object, browse da carta (clique no título ordena - rodada 4)
@return     array, colunas no formato do SetFields: título, dado, tipo, picture, alinhamento, tamanho,
            decimal e, na posição 13, o clique no título
@history    29/10/2026; Odair Junior; 59-Cod Benef (clique ordena pelo índice 4), Loja e 31C-Dt Issue; colunas para o
            SetFields (antes FWBrwColumn para o SetColumns), para a Filial do FWMBrowse vir antes delas.
/*/
//-------------------------------------------------------------------
Static Function F10ColBrw( oBrowse )
    Local aCol      := {}
    Local aDef      := {}
    Local bClick    := Nil
    Local nI        := 0

    //            titulo                              bloco de dados                                                                                           tipo tamanho                   alinhamento (0=centro) picture             indice do clique no titulo (0 = nao ordena)
    aAdd( aDef, { GetSX3Cache('P57_NUMLC','X3_TITULO') , {|| P57->P57_NUMLC }                                                                                    , 'C', 16                        , CONTROL_ALIGN_LEFT  , '@!'                  , 3 } )
    aAdd( aDef, { 'Revisão LC'                       , {|| P57->P57_REVLC }                                                                                    , 'C', 6                         , 0                     , '@!'                  , 0 } )
    aAdd( aDef, { F10TitCpo('P57_FORNEC', 'Fornecedor'), {|| P57->P57_FORNEC }                                                                                   , 'C', Max( TamSX3('P57_FORNEC')[1], 10 ), CONTROL_ALIGN_LEFT, '@!'             , 4 } )
    aAdd( aDef, { F10TitCpo('P57_LOJA', 'Loja')        , {|| P57->P57_LOJA }                                                                                     , 'C', 8                         , 0                     , '@!'                  , 0 } )
    aAdd( aDef, { GetSX3Cache('P57_NOMFOR','X3_TITULO'), {|| Posicione('SA2',1,FWxFilial('SA2')+PadR(P57->P57_FORNEC,TamSX3('A2_COD')[1])+P57->P57_LOJA,'A2_NOME') }, 'C', 27                        , CONTROL_ALIGN_LEFT  , '@!'                  , 4 } )
    aAdd( aDef, { GetSX3Cache('P57_MOEDA','X3_TITULO') , {|| P57->P57_MOEDA }                                                                                    , 'C', 8                         , 0                     , '@!'                  , 0 } )
    aAdd( aDef, { GetSX3Cache('P57_AMOUNT','X3_TITULO'), {|| P57->P57_AMOUNT }                                                                                   , 'N', 8                         , CONTROL_ALIGN_RIGHT , '@E 999,999,999.99'   , 0 } )
    aAdd( aDef, { GetSX3Cache('P57_SLDDIS','X3_TITULO'), {|| P57->P57_SLDDIS }                                                                                   , 'N', 8                         , CONTROL_ALIGN_RIGHT , '@E 999,999,999.99'   , 0 } )
    aAdd( aDef, { GetSX3Cache('P57_DTEXP','X3_TITULO') , {|| P57->P57_DTEXP }                                                                                    , 'D', 10                        , 0                     , ''                    , 5 } )
    aAdd( aDef, { GetSX3Cache('P57_DTSHIP','X3_TITULO'), {|| P57->P57_DTSHIP }                                                                                   , 'D', 10                        , 0                     , ''                    , 6 } )
    aAdd( aDef, { F10TitCpo('P57_DTISSU', '31C-Dt Issue'), {|| P57->P57_DTISSU }                                                                                 , 'D', 10                        , 0                     , ''                    , 0 } )

    // formato do SetFields: [1] título, [2] dado, [3] tipo, [4] picture, [5] alinhamento, [6] tamanho, [7] decimal,
    // [8] edita, [9] valid, [10] imagem, [11] duplo clique, [12] ReadVar, [13] clique no título, [14] deletada
    For nI := 1 To Len( aDef )
        bClick      := Nil
        If aDef[nI][7] > 0 .And. oBrowse != Nil
            bClick  := F10BlkOrd( oBrowse, aDef[nI][7] )
        EndIf
        aAdd( aCol, { AllTrim( aDef[nI][1] ), aDef[nI][2], aDef[nI][3], aDef[nI][6], aDef[nI][5], aDef[nI][4],;
                      IIf( aDef[nI][3] == 'N', 2, 0 ), Nil, Nil, Nil, Nil, Nil, bClick, Nil } )
    Next nI

Return aCol
//-------------------------------------------------------------------
/*/{Protheus.doc} F10BlkOrd
            Bloco do clique no título da coluna do browse (rodada 4): ordena
            pelo índice da P57 (3 L/C+Revisão, 4 Fornecedor, 5 31D, 6 44C).
            Bloco montado aqui para não capturar a variável do laço.
@author     Joni
@since      28/10/2026
@type       Static Function
@param      oBrowse, object, browse
@param      nOrdem, numeric, índice da P57
@return     codeblock, bloco do clique
/*/
//-------------------------------------------------------------------
Static Function F10BlkOrd( oBrowse, nOrdem )
Return {|| F10Ordem( oBrowse, nOrdem ) }
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Ordem
            Troca a ordem do browse da carta. Índice que não existe no
            dicionário (versão anterior) é ignorado.
@author     Joni
@since      28/10/2026
@type       Static Function
@param      oBrowse, object, browse
@param      nOrdem, numeric, índice da P57
@return     logical, .T.
/*/
//-------------------------------------------------------------------
Static Function F10Ordem( oBrowse, nOrdem )

    If !Empty( P57->( IndexKey( nOrdem ) ) )
        P57->( DbSetOrder( nOrdem ) )
        oBrowse:Refresh( .T. )
    EndIf

Return .T.
//-------------------------------------------------------------------
/*/{Protheus.doc} F10TitCpo
            Título do campo no SX3 para as colunas do browse, sem o TAB que os
            títulos do pacote trazem no fim; sem título, usa o padrão.
@author     Odair Junior
@since      29/10/2026
@type       Static Function
@param      cCampo, character, campo
@param      cPadrao, character, título quando o SX3 não tem
@return     character, título
/*/
//-------------------------------------------------------------------
Static Function F10TitCpo( cCampo, cPadrao )
    Local cTit      := GetSX3Cache( cCampo, 'X3_TITULO' )

    cTit            := IIf( ValType( cTit ) == 'C', AllTrim( StrTran( cTit, Chr(9), '' ) ), '' )

Return IIf( Empty( cTit ), cPadrao, F10Acento( cTit ) )
//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
        Manutenção de Carta de Crédito CAOA - Menu Funcional
@author Alexandre Caetano
@since  02/10/2026
@history 19/10/2026; Joni; Desvincular, Anexos (Banco de Conhecimento) e Relatório no menu.
@history 28/10/2026; Joni; CAOA (rodada 4): Adiant. Vinculados na barra; Desvincular em Outras Ações.
@history 17/12/2026; Joni; Chamado 001079: Negociações em Outras Ações (U_F0122217); 'Adiant. Vinculados' passa a 'PR Vinculadas'.
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
    Local aRot      as array

    aRot            := {}

    ADD OPTION aRot TITLE 'PR Vinculadas'           ACTION 'U_F0122211'             OPERATION 2 ACCESS 0   // 001079: era 'Adiant. Vinculados' (pedido 1B)
    ADD OPTION aRot TITLE 'Visualizar'              ACTION 'VIEWDEF.F0122210'       OPERATION 2 ACCESS 0
    ADD OPTION aRot TITLE 'Incluir'                 ACTION 'VIEWDEF.F0122210'       OPERATION 3 ACCESS 0
    ADD OPTION aRot TITLE 'Alterar'                 ACTION 'VIEWDEF.F0122210'       OPERATION 4 ACCESS 0

    // Adiant. Vinculados (1o item de operacao 2) vai para a barra; o resto em Outras Acoes
    ADD OPTION aRot TITLE 'Desvincular'             ACTION 'U_F0122211("D")'        OPERATION 2 ACCESS 0
    ADD OPTION aRot TITLE 'Negociações'             ACTION 'U_F0122217'             OPERATION 2 ACCESS 0   // 001079 (17/12/2026)
    ADD OPTION aRot TITLE 'Cockpit L/C'             ACTION 'U_F0122214'             OPERATION 2 ACCESS 0
    ADD OPTION aRot TITLE 'Renovar L/C'             ACTION 'U_F0122212'             OPERATION 4 ACCESS 0
    ADD OPTION aRot TITLE 'Anexos (Conhecimento)'   ACTION 'MsDocument'             OPERATION 4 ACCESS 0
    ADD OPTION aRot TITLE 'Relatório L/C c/ Saldo'  ACTION 'U_F01222R1'             OPERATION 2 ACCESS 0
    ADD OPTION aRot TITLE 'Excluir'                 ACTION 'VIEWDEF.F0122210'       OPERATION 5 ACCESS 0
    ADD OPTION aRot TITLE 'Imprimir'                ACTION 'VIEWDEF.F0122210'       OPERATION 8 ACCESS 0
    ADD OPTION aRot TITLE 'Pesquisar'               ACTION 'PesqBrw'                OPERATION 1 ACCESS 0

Return aRot
//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
        Manutenção de Carta de Crédito CAOA - Modelo de Dados
@author Alexandre Caetano
@since  02/10/2026
@history 19/10/2026; Joni; ID próprio F2210MDL; travas do Alterar; rodapé real; FWModelEvent (InTTS).
@history 29/10/2026; Odair Junior; CAOA (rodada 5): 59-Benef/Loja e 32B-Moeda só na inclusão; 20-Doc Num repetido recusado.
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
    // Cria a estrutura a ser usada no Modelo de Dados
    Local oStruP57          as object
    Local oModel            as object
    Local bPosValidacao     as codeblock
    Local bPreValidacao     as codeblock
    Local bVldNum           := Nil
    Local aTrava            as array
    Local aSaldo            as array
    Local aSoInc            as array
    Local nI                as numeric

    bPosValidacao           := {|oMdl| VldTudoP57(oMdl) }
    bPreValidacao           := {|oMdl| PreVldP57(oMdl)  }
    aTrava                  := {'P57_NUMLC', 'P57_AMOUNT', 'P57_DTEXP'}                                     // só pela inclusão/renovação
    aSaldo                  := {'P57_SLDDIS', 'P57_VALNEG', 'P57_VALLIQ', 'P57_VALPEN', 'P57_BLOQRV', 'P57_REVLC', 'P57_ID_LC'}
    aSoInc                  := {'P57_FORNEC', 'P57_LOJA', 'P57_MOEDA'}                                      // só na inclusão (CAOA 29/10; antes travados só com vínculo, P-05)
    nI                      := 0
    If P57->( FieldPos('P57_VALVIN') ) > 0                                                                  // 001079 (D-07): Valor Vinc., calculado
        aAdd( aSaldo, 'P57_VALVIN' )
    EndIf

    // No Modelo, trazemos TODOS os campos do banco (sem filtro)
    oStruP57 := FWFormStruct( 1, 'P57', /*bAvalCampo*/,/*lViewUsado*/ )

    // Cria o objeto do Modelo de Dados (ID próprio - antes 'M0100110', herdado de outro fonte)
    // ID do modelo NAO pode comecar por 'F0122210': o MVC chama ExecBlock(<ID do modelo>) como ponto de entrada
    // e, em .prw, U_F0122210M e truncado para U_F0122210 (10 posicoes) = o proprio browse (correcao teste 19/10)
    oModel := MPFormModel():New('F2210MDL'   ,/*bPreValidacao*/  ,bPosValidacao,/*bCommit*/, /*bCancel*/ )

    oModel:SetVldActivate( bPreValidacao )

    // Adiciona ao modelo uma estrutura de formulário de edição por campo
    oModel:AddFields( 'P57MASTER', /*cOwner*/, oStruP57, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

    // Rodapé: ao informar o 32B-Amount recalcula Saldo e Pendente a partir do Negociado/Liquidado do modelo
    oStruP57:SetProperty( 'P57_AMOUNT'  , MODEL_FIELD_VALID, {|| F10Rodape() }                                       )
    oStruP57:SetProperty( 'P57_ID_LC'   , MODEL_FIELD_INIT , {|| FWUUIDV4() }                                        )
    oStruP57:SetProperty( 'P57_REVLC'   , MODEL_FIELD_INIT , {|| iIf( oModel:GetOperation() == MODEL_OPERATION_INSERT    ,F10ProxRev("")  ,P57->P57_REVLC ) }  )
    // Rodada 2 (20/10): nomes de banco, beneficiario e moeda na carga do Visualizar/Alterar/Excluir
    // (P57_DESBAN veio sem X3_RELACAO no pacote; nao depende do dicionario)
    oStruP57:SetProperty( 'P57_DESBAN'  , MODEL_FIELD_INIT , {|| F10Virt( 'P57_DESBAN', oModel ) } )
    oStruP57:SetProperty( 'P57_NOMFOR'  , MODEL_FIELD_INIT , {|| F10Virt( 'P57_NOMFOR', oModel ) } )
    oStruP57:SetProperty( 'P57_DESMOE'  , MODEL_FIELD_INIT , {|| F10Virt( 'P57_DESMOE', oModel ) } )

    // Travas do Alterar (R-05): valor, vencimento e nº só na inclusão; saldos nunca (calculados)
    For nI := 1 To Len(aTrava)
        oStruP57:SetProperty( aTrava[nI], MODEL_FIELD_WHEN, {|| F10WhenIn() } )
    Next nI
    For nI := 1 To Len(aSaldo)
        oStruP57:SetProperty( aSaldo[nI], MODEL_FIELD_WHEN, {|| .F. } )
    Next nI
    // Rodada 5 (CAOA 29/10): 59-Benef/Loja e 32B-Moeda fechados no Alterar, com ou sem vínculo
    For nI := 1 To Len(aSoInc)
        oStruP57:SetProperty( aSoInc[nI], MODEL_FIELD_WHEN, {|| F10WhenIn() } )
    Next nI

    // Rodada 5 (CAOA 29/10): 20-Doc Num que já existe na filial é recusado ao sair do campo, depois da
    // validação do dicionário (que continua valendo). O TudoOk (VldTudoP57) confere de novo ao confirmar.
    bVldNum                 := oStruP57:GetProperty( 'P57_NUMLC', MODEL_FIELD_VALID )
    oStruP57:SetProperty( 'P57_NUMLC', MODEL_FIELD_VALID, {|oMdl, cCampo, xNovo, xAnt| IIf( ValType( bVldNum ) == "B", Eval( bVldNum, oMdl, cCampo, xNovo, xAnt ), .T. ) .And. F10NumOk( xNovo ) } )

    // Rodada 4: encerramento (P57_FIM) só se informa na alteração; na inclusão a carta nasce aberta
    If P57->( FieldPos("P57_FIM") ) > 0
        oStruP57:SetProperty( 'P57_FIM', MODEL_FIELD_WHEN, {|| !F10WhenIn() } )
    EndIf

    //Chave Primaria
    oModel:SetPrimarykey({'P57_FILIAL','P57_NUMLC','P57_REVLC'})

    // Gravações auxiliares dentro da transação do commit (exclusão desvincula tudo; rastro P55)
    oModel:InstallEvent("F2210EVT", /*cOwner*/, F2210Evt():New())

    // Adiciona a descricao do Modelo de Dados
    oModel:SetDescription( 'Manutenção de Carta de Crédito CAOA' )

    // Adiciona a descricao do Componente do Modelo de Dados
    oModel:GetModel( 'P57MASTER' ):SetDescription( 'Manutenção de Carta de Crédito CAOA' )

Return oModel
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
            Manutenção de Carta de Crédito CAOA - Interface com usuário
@author     Alexandre Caetano
@since      02/10/2026
@version    12.1.2510
@history    17/11/2026; Joni; Chamado 000972: grupo "Dados complementares" com os 7 campos novos (F10Compl).
/*/
//-------------------------------------------------------------------
Static Function ViewDef()
    Local oModel     as object
    Local oStruP57   as object
    Local oStruRod   as object
    Local oView      as object

    // Cabeçalho: Retorna .T. (Verdadeiro) se o campo NÃO for nenhum dos 4 do rodapé
    // 001079 (D-07): P57_VALVIN (Valor Vinc.) também vai para o rodapé
    Local bFldCabec  := {|cCampo| !( '|' + AllTrim(cCampo) + '|' $ '|P57_SLDDIS|P57_VALVIN|P57_VALNEG|P57_VALLIQ|P57_VALPEN|P57_ID_LC|' ) }

    // Rodapé: Retorna .T. (Verdadeiro) SOMENTE se o campo for um dos saldos
    Local bFldRodape := {|cCampo| '|' + AllTrim(cCampo) + '|' $ '|P57_SLDDIS|P57_VALVIN|P57_VALNEG|P57_VALLIQ|P57_VALPEN|' }

    oModel := FWLoadModel( 'F0122210' )

    // Cria as estruturas visuais filtrando os campos pelo Bloco de Código
    oStruP57 := FWFormStruct( 2, 'P57', bFldCabec   )   // Traz todos, EXCETO os 4 do rodapé
    oStruRod := FWFormStruct( 2, 'P57', bFldRodape  )   // Traz SOMENTE os saldos do rodapé

    // 001079 (D-07): com o P57_VALVIN, a ordem do rodapé fica Saldo Disp., Valor Vinc., Valor Neg., Liquidado, Pendente
    If oStruRod:HasField( 'P57_VALVIN' )
        oStruRod:SetProperty( 'P57_SLDDIS', MVC_VIEW_ORDEM, '01' )
        oStruRod:SetProperty( 'P57_VALVIN', MVC_VIEW_ORDEM, '02' )
        oStruRod:SetProperty( 'P57_VALNEG', MVC_VIEW_ORDEM, '03' )
        oStruRod:SetProperty( 'P57_VALLIQ', MVC_VIEW_ORDEM, '04' )
        oStruRod:SetProperty( 'P57_VALPEN', MVC_VIEW_ORDEM, '05' )
    EndIf

    // Títulos com acento na tela (o SX3 do pacote veio sem; ver SPEC-NOVA-VERSAO, rodada 2 de 20/10)
    oStruP57:SetProperty( 'P57_REVLC' , MVC_VIEW_TITULO, 'Revisão LC'  )
    oStruP57:SetProperty( 'P57_OBS'   , MVC_VIEW_TITULO, 'Observações' )

    // Chamado 000972 (17/11/2026): campos complementares (digitação livre) num grupo próprio no fim do cabeçalho
    F10Compl( oStruP57 )

    // Cria o objeto de View
    oView := FWFormView():New()
    oView:SetModel( oModel )

    // Adiciona na View as duas estruturas, ambas apontando para o MESMO modelo (P57MASTER)
    oView:AddField( 'VIEW_P57', oStruP57, 'P57MASTER' )
    oView:AddField( 'VIEW_ROD', oStruRod, 'P57MASTER' )

    // Criar as caixas visuais dividindo a proporção da tela
    // 85/15 (era 90/10): no Excluir a faixa de confirmacao do MVC come o espaco e os 4 saldos ficavam cortados (teste 19/10)
    oView:CreateHorizontalBox( 'SUPERIOR' , 85 )
    oView:CreateHorizontalBox( 'INFERIOR' , 15 )

    // Relaciona os IDs das Views com os boxes criados
    oView:SetOwnerView( 'VIEW_P57', 'SUPERIOR' )
    oView:SetOwnerView( 'VIEW_ROD', 'INFERIOR' )

    // Cria uma barra de título separadora para o rodapé
    oView:EnableTitleView('VIEW_ROD', 'Resumo de Saldos e Valores Vinculados')

    // Título no bloco superior
    oView:EnableTitleView('VIEW_P57', 'Dados Principais da Carta de Crédito')

    // Indica se a janela deve ser fechada ao final da operação
    oView:bCloseOnOK := {|| .T.}

Return oView
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Compl
            Chamado 000972 (EIC08): os 7 campos complementares da carta (P57_TIPO, P57_SAPGES,
            P57_DESINI, P57_PRAZO, P57_COMISS, P57_COBCOM e P57_FECCOM) vêm do dicionário (usados,
            alteráveis e opcionais, sem validação) e ficam no grupo "Dados complementares", depois
            dos demais campos do cabeçalho. Sem nenhum deles no dicionário a tela fica como antes.
@author     Joni
@since      17/11/2026
@type       Static Function
@param      oStruP57, object, estrutura da view do cabeçalho (FWFormStruct 2 da P57)
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function F10Compl( oStruP57 )
    Local aCompl    := {'P57_TIPO', 'P57_SAPGES', 'P57_DESINI', 'P57_PRAZO', 'P57_COMISS', 'P57_COBCOM', 'P57_FECCOM'}
    Local lTem      := .F.
    Local nI        := 0

    For nI := 1 To Len( aCompl )
        lTem        := lTem .Or. oStruP57:HasField( aCompl[nI] )
    Next nI
    If !lTem
        Return Nil
    EndIf

    // Grupo 1 sem título: os campos de sempre, no mesmo lugar; grupo 2: os complementares
    oStruP57:AddGroup( 'GRP_CARTA', ''                    , '', 2 )
    oStruP57:AddGroup( 'GRP_COMPL', 'Dados complementares', '', 2 )
    oStruP57:SetProperty( '*', MVC_VIEW_GROUP_NUMBER, 'GRP_CARTA' )
    For nI := 1 To Len( aCompl )
        If oStruP57:HasField( aCompl[nI] )
            oStruP57:SetProperty( aCompl[nI], MVC_VIEW_GROUP_NUMBER, 'GRP_COMPL' )
        EndIf
    Next nI

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Rodape
            Validação do 32B-Amount: recalcula o rodapé no modelo.
            Saldo Disp. = Amount - Valor Vinc. (001079, D-07; o Pendente não
            depende do Amount). (Substitui a U_GatCalcP57 de teste do esboço.)
@author     Joni
@since      19/10/2026
@type       Static Function
@return     logical, .T. se o valor é válido
@history    17/12/2026; Joni; Chamado 001079 (D-07): saldo pelo Valor Vinc.; Pendente fica como a biblioteca gravou.
/*/
//-------------------------------------------------------------------
Static Function F10Rodape()
    Local oModel    as object
    Local oMdlP57   as object
    Local oView     as object
    Local nAmount   as numeric
    Local nNeg      as numeric

    oModel          := FWModelActive()
    oView           := FWViewActive()
    nAmount         := 0
    nNeg            := 0

    If oModel == Nil
        Return .T.
    EndIf

    oMdlP57         := oModel:GetModel("P57MASTER")
    nAmount         := oMdlP57:GetValue("P57_AMOUNT")

    If nAmount < 0
        Return F10Erro("O 32B-Amount não pode ser negativo.", "Informe um valor maior ou igual a zero.", "P57_AMOUNT")
    EndIf

    // 001079 (D-07): Saldo Disp. = Amount - Valor Vinc. (P57_VALVIN; sem o campo novo, P57_VALNEG ainda é o
    // vinculado). O Pendente (Negociado - Liquidado) não depende do Amount: fica como a biblioteca gravou.
    If P57->( FieldPos("P57_VALVIN") ) > 0
        nNeg        := oMdlP57:GetValue("P57_VALVIN")
    Else
        nNeg        := oMdlP57:GetValue("P57_VALNEG")
    EndIf

    // arredondado nas casas do campo: sem o resíduo de ponto flutuante que aparece como -0,00 (rodada 5)
    oMdlP57:LoadValue("P57_SLDDIS", F10Rnd( nAmount - nNeg, "P57_SLDDIS" ))

    If oView != Nil
        oView:Refresh()
    EndIf

Return .T.
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Virt
            Inicializador dos campos virtuais da carta (nome do banco, do beneficiario e
            da moeda) fora da inclusao. Rodada 2 do teste, 20/10/2026.
@author     Joni
@since      20/10/2026
@type       Static Function
@param      cCampo, character, campo virtual
@param      oModel, object, modelo da carta
@return     character, conteudo do campo
/*/
//-------------------------------------------------------------------
Static Function F10Virt( cCampo, oModel )
    Local cRet      := ""

    If oModel != Nil .And. oModel:GetOperation() != MODEL_OPERATION_INSERT
        Do Case
            Case cCampo == "P57_DESBAN"
                cRet := Posicione( "SA6", 1, FWxFilial("SA6") + P57->P57_BANCO, "A6_NOME" )
            Case cCampo == "P57_NOMFOR"
                cRet := Posicione( "SA2", 1, FWxFilial("SA2") + PadR(P57->P57_FORNEC, TamSX3("A2_COD")[1]) + PadR(P57->P57_LOJA, TamSX3("A2_LOJA")[1]), "A2_NOME" )
            Case cCampo == "P57_DESMOE"
                cRet := Posicione( "SYF", 1, FWxFilial("SYF") + P57->P57_MOEDA, "YF_DESC_SI" )
        EndCase
    EndIf

Return PadR( cRet, TamSX3(cCampo)[1] )
//-------------------------------------------------------------------
/*/{Protheus.doc} F10WhenIn
            WHEN dos campos editáveis só na inclusão.
@author     Joni
@since      19/10/2026
@type       Static Function
@return     logical, .T. na inclusão
/*/
//-------------------------------------------------------------------
Static Function F10WhenIn()
    Local oModel    := FWModelActive()
Return ( oModel != Nil .And. oModel:GetOperation() == MODEL_OPERATION_INSERT )
//-------------------------------------------------------------------
/*/{Protheus.doc} F10NumOk
            Validação do 20-Doc Num na inclusão (CAOA 29/10, rodada 5): o número é a
            chave natural da carta (MIT 1.3.5) e não pode repetir na filial, em
            nenhuma revisão. Com número repetido, a biblioteca soma os vínculos das
            duas cartas (regra P-25, por número), o saldo de uma fica negativo e a
            exclusão de uma apaga a outra. Fora da inclusão não confere nada.
@author     Odair Junior
@since      29/10/2026
@type       Static Function
@param      cNumLC, character, número digitado
@return     logical, .T. se o número pode ser usado
/*/
//-------------------------------------------------------------------
Static Function F10NumOk( cNumLC )
    Local aDup      := {}
    Local cDup      := ""
    Local oModel    := FWModelActive()

    If oModel != Nil .And. oModel:GetOperation() != MODEL_OPERATION_INSERT
        Return .T.
    EndIf

    aDup            := F10NumDup( cNumLC )
    If Len( aDup ) == 0
        Return .T.
    EndIf

    cDup            := "Já existe Carta de Crédito com o " + F10TitCpo( 'P57_NUMLC', '20-Doc Num' ) + " " + AllTrim( aDup[2] ) +;
                       " nesta filial (revisão " + AllTrim( aDup[3] ) + IIf( Empty( aDup[4] ), ", ativa", ", bloqueada" ) +;
                       "; " + F10TitCpo( 'P57_FORNEC', '59-Cod Benef' ) + " " + AllTrim( aDup[5] ) + "/" + AllTrim( aDup[6] ) + ")."

    // Um aviso só: a mensagem vai ao modelo (o Help() aqui saía junto com o "Valor inválido" do MVC - CAOA 13/11)
Return F10Erro( cDup, "Informe outro número. Para mudar o valor ou o vencimento da carta que já existe, use Renovar L/C.", "P57_NUMLC" )
//-------------------------------------------------------------------
/*/{Protheus.doc} F10NumDup
            Procura o número da carta na P57 da filial (todas as revisões, sem
            diferenciar maiúsculas nem espaços nas pontas).
@author     Odair Junior
@since      29/10/2026
@type       Static Function
@param      cNumLC, character, número da carta
@return     array, {nQtd, cNumLC, cRevLC, cBloqRv, cFornec, cLoja}: quantidade de registros e a
            revisão ativa de maior número (sem ativa, a primeira gravada); {} se o número não existe
/*/
//-------------------------------------------------------------------
Static Function F10NumDup( cNumLC )
    Local aArea     := GetArea()
    Local aRet      := {}
    Local cAliQ     := ""
    Local cNum      := ""
    Local nRevMax   := -1

    cNum            := Upper( AllTrim( IIf( ValType( cNumLC ) == "C", cNumLC, "" ) ) )
    If Empty( cNum )
        Return aRet
    EndIf

    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT P57.P57_NUMLC, P57.P57_REVLC, P57.P57_BLOQRV, P57.P57_FORNEC, P57.P57_LOJA
          FROM %table:P57% P57
         WHERE P57.P57_FILIAL = %xfilial:P57%
           AND UPPER(LTRIM(RTRIM(P57.P57_NUMLC))) = %exp:cNum%
           AND P57.%notDel%
         ORDER BY P57.R_E_C_N_O_
    EndSql

    While !(cAliQ)->( Eof() )
        If Len( aRet ) == 0
            aRet    := { 0, (cAliQ)->P57_NUMLC, (cAliQ)->P57_REVLC, (cAliQ)->P57_BLOQRV, (cAliQ)->P57_FORNEC, (cAliQ)->P57_LOJA }
        EndIf
        aRet[1]++
        // mostra a revisão ativa de maior número (a que aparece no browse)
        If Empty( (cAliQ)->P57_BLOQRV ) .And. Val( (cAliQ)->P57_REVLC ) > nRevMax
            nRevMax := Val( (cAliQ)->P57_REVLC )
            aRet[2] := (cAliQ)->P57_NUMLC
            aRet[3] := (cAliQ)->P57_REVLC
            aRet[4] := (cAliQ)->P57_BLOQRV
            aRet[5] := (cAliQ)->P57_FORNEC
            aRet[6] := (cAliQ)->P57_LOJA
        EndIf
        (cAliQ)->( DbSkip() )
    EndDo
    (cAliQ)->( DbCloseArea() )

    RestArea( aArea )

Return aRet
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Rnd
            Arredonda um valor nas casas decimais do campo (sem campo, 2). Zero
            negativo vira zero: o resíduo de ponto flutuante de somas e subtrações
            aparecia como -0,00 nas telas (rodada 5).
@author     Odair Junior
@since      29/10/2026
@type       Static Function
@param      nValor, numeric, valor
@param      cCampo, character, campo que define as casas decimais (opcional)
@return     numeric, valor arredondado
/*/
//-------------------------------------------------------------------
Static Function F10Rnd( nValor, cCampo )
    Local aTam      := {}
    Local nDec      := 2

    If ValType( cCampo ) == "C" .And. !Empty( cCampo )
        aTam        := TamSX3( cCampo )
        If ValType( aTam ) == "A" .And. Len( aTam ) >= 3 .And. !Empty( aTam[3] )
            nDec    := aTam[2]
        EndIf
    EndIf

    nValor          := Round( nValor, nDec )

Return IIf( nValor == 0, 0, nValor )
//-------------------------------------------------------------------
/*/{Protheus.doc} PreVldP57
            Manutenção de Carta de Crédito CAOA
            Pre validação do modelo
                    1-[Alteração/Exclusão não podem ser realizados se a Revisão não estiver ativa]

@author     Alexandre Caetano
@since      02/10/2026
@version    12.1.2510
@history    19/10/2026; Joni; Usa a operação do modelo (Visualizar de revisão antiga liberado);
            guarda se a carta tem vínculos para a trava de 59/32B.
@history    29/10/2026; Odair Junior; Sem a leitura dos vínculos: 59/32B ficam fechados em todo Alterar (CAOA, rodada 5).
/*/
//-------------------------------------------------------------------
Static Function PreVldP57(oModel)
    Local lRet      as logical
    Local cMsgErr   as character
    Local nOper     as numeric

    lRet            := .T.
    cMsgErr         := ""
    nOper           := oModel:GetOperation()

    If nOper == MODEL_OPERATION_UPDATE .Or. nOper == MODEL_OPERATION_DELETE

        If P57->P57_BLOQRV == "S"
            lRet := .F.

            cMsgErr         :=  "Esta revisão não está ativa." + CRLF +;
                                "Não é possível realizar manutenções nesta revisão."

            // mensagem no modelo: a abertura da tela mostra um aviso só (CAOA 13/11)
            F10Erro(cMsgErr, "Use a revisão ativa da carta.", "", oModel)

        Endif

    Endif

Return(lRet)
//-------------------------------------------------------------------
/*/{Protheus.doc} VldTudoP57
            Manutenção de Carta de Crédito CAOA
            Validação do modelo (exclusão: confirmação do desvínculo - P-31)

@author     Alexandre Caetano
@since      02/10/2026
@version    12.1.2510
@history    19/10/2026; Joni; Só confirma; o desvínculo roda no InTTS, dentro da transação do commit.
            "Não" na confirmação agora cancela a exclusão.
@history    26/10/2026; Joni; Inclusão/alteração: 44C (último embarque) não pode ser maior que 31D (expiração).
@history    28/10/2026; Joni; Carta encerrada (P57_FIM) não pode ser excluída (a exclusão desvincula os adiantamentos).
@history    29/10/2026; Odair Junior; Inclusão: 20-Doc Num que já existe na filial é recusado (de novo no confirmar, CAOA rodada 5).
/*/
//-------------------------------------------------------------------
Static Function VldTudoP57(oModel)
    Local aLin          as array
    Local cMsgYN        as character
    Local dExp          as date
    Local dShip         as date
    Local lRet          as logical
    Local nRevs         as numeric

    lRet            := .T.

    // Numero da carta nao repete na filial (CAOA 29/10). Confere de novo no confirmar: outro usuario pode ter
    // gravado o mesmo numero depois da validacao do campo
    If oModel:GetOperation() == MODEL_OPERATION_INSERT .And. !F10NumOk( oModel:GetValue('P57MASTER', 'P57_NUMLC') )
        Return(.F.)
    EndIf

    // Carta encerrada nao se movimenta: a exclusao desvincularia os adiantamentos (CAOA 28/10)
    If oModel:GetOperation() == MODEL_OPERATION_DELETE .And. F10Fim()
        Return F10Erro( F10MsgFim(), "Para excluir, altere a carta e mude " + F10TitFim() + " para Não.", "", oModel )
    EndIf

    // 44C (ultimo embarque) nao pode passar do 31D (vencimento) - CAOA 26/10
    If oModel:GetOperation() == MODEL_OPERATION_INSERT .Or. oModel:GetOperation() == MODEL_OPERATION_UPDATE
        dExp        := oModel:GetValue('P57MASTER', 'P57_DTEXP' )
        dShip       := oModel:GetValue('P57MASTER', 'P57_DTSHIP')
        If !Empty(dExp) .And. !Empty(dShip) .And. dShip > dExp
            Return F10Erro( AllTrim(GetSX3Cache('P57_DTSHIP','X3_TITULO')) + " (" + DToC(dShip) + ") não pode ser maior que " +;
                            AllTrim(GetSX3Cache('P57_DTEXP','X3_TITULO')) + " (" + DToC(dExp) + ").",;
                            "Informe uma data de último embarque igual ou anterior à data de expiração da carta.", "P57_DTSHIP", oModel )
        EndIf
    EndIf

    If oModel:GetOperation() == MODEL_OPERATION_DELETE .And. U_F0122216("TEMDIC")

        aLin        := U_F0122216("LINHAS", P57->P57_ID_LC)
        nRevs       := F10QtdRev(P57->P57_NUMLC)

        If Len(aLin) > 0 .Or. nRevs > 1

            cMsgYN :=   "Confirma a exclusão da Carta de Crédito " + AllTrim(P57->P57_NUMLC) + "?" + CRLF + CRLF

            If Len(aLin) > 0
                cMsgYN += "Existem PR vinculadas a esta carta (" + cValToChar(Len(aLin)) + " linha(s) de vínculo)." + CRLF +;
                          "Todas as PR serão desvinculadas." + CRLF
            EndIf
            If nRevs > 1 .And. U_F0122216("HERDA")
                cMsgYN += "As " + cValToChar(nRevs - 1) + " revisão(ões) anterior(es) da carta também serão excluídas." + CRLF
            EndIf

            If !MsgYesNo(cMsgYN,"Atenção")
                lRet    := F10Erro("Exclusão cancelada pelo usuário.", "", "", oModel)
            Endif

        Endif

    Endif

Return(lRet)
//-------------------------------------------------------------------
/*/{Protheus.doc} F10ProxRev
            Próxima revisão da carta. Começa em "0" e segue 1, 2, 3...; o campo
            P57_REVLC continua com 3 posições, só o número aparece (CAOA 26/10).
@author     Joni
@since      26/10/2026
@type       Static Function
@param      cRevAtu, character, revisão atual (vazio = carta nova)
@return     character, próxima revisão no tamanho do P57_REVLC
/*/
//-------------------------------------------------------------------
Static Function F10ProxRev( cRevAtu )
    Local cRet      := "0"

    If !Empty( cRevAtu )
        cRet        := cValToChar( Val( cRevAtu ) + 1 )
    EndIf

Return PadR( cRet, TamSX3("P57_REVLC")[1] )
//-------------------------------------------------------------------
/*/{Protheus.doc} F10QtdRev
            Quantidade de revisões (P57) do número da carta.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      cNumLC, character, P57_NUMLC
@return     numeric, quantidade
/*/
//-------------------------------------------------------------------
Static Function F10QtdRev(cNumLC)
    Local aAreaP57  := P57->(GetArea())
    Local cChave    := xFilial("P57") + cNumLC
    Local nQtd      := 0

    P57->(DbSetOrder(2))    // P57_FILIAL+P57_NUMLC
    P57->(DbSeek(cChave))
    While !P57->(Eof()) .And. P57->(P57_FILIAL + P57_NUMLC) == cChave
        nQtd++
        P57->(DbSkip())
    EndDo

    RestArea(aAreaP57)

Return nQtd
//-------------------------------------------------------------------
/*/{Protheus.doc} F2210Evt
            Evento do modelo F2210MDL: gravações auxiliares no InTTS
            (dentro da transação do commit).
@author     Joni
@since      19/10/2026
@type       Class
/*/
//-------------------------------------------------------------------
Class F2210Evt From FWModelEvent
    Method New() CONSTRUCTOR
    Method InTTS(oModel, cModelId)
EndClass

//-------------------------------------------------------------------
/*/{Protheus.doc} New
            Construtor do evento.
@author     Joni
@since      19/10/2026
@type       Method
@return     object, Self
/*/
//-------------------------------------------------------------------
Method New() Class F2210Evt
Return Self

//-------------------------------------------------------------------
/*/{Protheus.doc} InTTS
            Dentro da transação do commit: exclusão desvincula tudo (P-31);
            inclusão/alteração grava rastro P55.
@author     Joni
@since      19/10/2026
@type       Method
@param      oModel, object, modelo
@param      cModelId, character, ID do submodelo
@return     nil
/*/
//-------------------------------------------------------------------
Method InTTS(oModel, cModelId) Class F2210Evt
    DelVincLC(oModel)
Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} DelVincLC
            Manutenção de Carta de Crédito CAOA
            Executa a deleção dos vínculos (P58) na exclusão da carta e grava
            o rastro da inclusão/alteração. Roda no InTTS (transação do MVC).

@author     Alexandre Caetano
@since      02/10/2026
@version    12.1.2510
@history    19/10/2026; Joni; Movida para o InTTS (antes rodava na validação, fora da transação
            do commit e sem DisarmTransaction); gravação na biblioteca F0122216 com rastro.
/*/
//-------------------------------------------------------------------
Static Function DelVincLC( oModel )
    Local cIdLC     as character
    Local cNumLC    as character
    Local cRevLC    as character
    Local cChave    as character
    Local nOper     as numeric
    Local oMdlP57   as object

    // o InTTS pode receber o modelo principal ou o submodelo
    If oModel:GetId() == "P57MASTER"
        oMdlP57     := oModel
    Else
        oMdlP57     := oModel:GetModel("P57MASTER")
    EndIf

    nOper           := oMdlP57:GetOperation()
    cIdLC           := oMdlP57:GetValue("P57_ID_LC")
    cNumLC          := oMdlP57:GetValue("P57_NUMLC")
    cRevLC          := oMdlP57:GetValue("P57_REVLC")
    cChave          := cIdLC + cValToChar(nOper) + DToS(Date()) + Time()

    If cChave == __cEvtKey .Or. !U_F0122216("TEMDIC")
        Return(.T.)
    EndIf
    __cEvtKey       := cChave

    If nOper == MODEL_OPERATION_DELETE
        U_F0122216("EXCLUI", cIdLC, cNumLC, cRevLC)
    ElseIf nOper == MODEL_OPERATION_INSERT
        U_F0122216("RASTRO", "H", "Inclusão da carta", cIdLC)     // H = Incluir carta (F0122216)
    ElseIf nOper == MODEL_OPERATION_UPDATE
        U_F0122216("RASTRO", "I", "Alteração da carta", cIdLC)    // I = Alterar carta (F0122216)
    EndIf

Return(.T.)

//-------------------------------------------------------------------
/*/{Protheus.doc} F0122211
            Manutenção de Carta de Crédito CAOA
            Vincular/Desvincular PA

@author     Alexandre Caetano
@since      02/10/2026
@version    12.1.2510
@param      cModo, character, "D" = só desvincular (botão da tela principal); outro = completo
@history    19/10/2026; Joni; Vínculos da carta pela biblioteca (todas as revisões - P-25); colunas do
            associado/pendente; cabeçalho com 31D/44C e os 4 saldos; modo "D" (Desvincular no menu);
            variáveis Private trocadas por parâmetros; GetSX3Cacha (inexistente) trocada por TamSX3.
/*/
//-------------------------------------------------------------------
User Function F0122211(cModo)
    Local aCampos       as array
    Local aColunas      as array
    Local aSize	 	    as array
    Local aTxt          as array
    Local aSays         as array
    Local aTit          as array
    Local cTitWnd       as character
    Local cTitBrw       as character
    Local cAliasPA      as character
    Local lAtiva        as logical
    Local lSoDesv       as logical
    Local oFwLayer      as object
    Local oPanel_A      as object
    Local oPanel_B      as object
    Local oPanel_C      as object
    Local oButton1      as object
    Local oButton2      as object
    Local oButton3      as object
    Local oButton4      as object
	Local oBrwPA        as object
	Local oTable        as object
    Local oDlg58 	    as object
    Local nI            as numeric
    Local nPctTopo      as numeric

    lSoDesv             := ValType(cModo) == "C" .And. AllTrim(cModo) == "D"

    If !U_F0122216("TEMDIC")
        F10Help("Dicionário da carta de crédito (P57/P58) não encontrado.", "Aplique a versão do dicionário do projeto EIC08.")
        Return(NIL)
    EndIf

    lAtiva              := Empty( P57->P57_BLOQRV )

    If lSoDesv .And. !lAtiva
        F10Help("Esta revisão não está ativa.", "Use a revisão ativa da carta.")
        Return(NIL)
    EndIf

    // Rodada 4: carta encerrada só para consulta (sem Vincular/Desvincular)
    If F10Fim()
        If lSoDesv
            F10Help( F10MsgFim(), "Para movimentar, altere a carta e mude " + F10TitFim() + " para Não." )
            Return(NIL)
        EndIf
        lAtiva          := .F.
    EndIf

    cTitWnd             := IIf( lSoDesv, "Desvincular PR da Carta de Crédito", "Manutenção das Vinculações de PR" )
    cTitBrw             := '<span style="font-size: 13px; color: red;"><b>PR Vinculadas</b></span>'
    cAliasPA            := GetNextAlias()

    aCampos             := {}
    aTxt                := {"", "", "", "", "", ""}
    aSays               := {}
    aSize	 	        := FWGetDialogSize( oMainWnd ) 	// Array com tamanho da janela.

    //Adiciona as colunas que serão criadas na temporária
    aAdd(aCampos, F10Cpo("P58_HAWB"     ) )
    aAdd(aCampos, F10Cpo("P58_PARCEL"   ) )
    aAdd(aCampos, F10Cpo("P58_PREFIX"   ) )
    aAdd(aCampos, F10Cpo("P58_NUMDUP"   ) )
    aAdd(aCampos, F10Cpo("P58_TIPTIT"   ) )
    aAdd(aCampos, F10Cpo("P58_PGTANT"   ) )
    aAdd(aCampos, F10Cpo("P58_PGTA_D"   ) )
    aAdd(aCampos, { "VLR_PEND"      ,"N"    ,16     ,2  }   )
    aAdd(aCampos, { "REV_VINC"      ,"C"    ,3      ,0  }   )
    aAdd(aCampos, F10Cpo("P58_RECSWB"   ) )
    aAdd(aCampos, { "RECP58"        ,"N"    ,10     ,0  }   )
    aAdd(aCampos, { "P58_OK"        ,"C"    ,2      ,0  }   )

    aTit                := { {"VLR_PEND", "Valor Pend.", "@E 999,999,999.99"},;
                             {"REV_VINC", "Revisão LC"          , "@!"                    } }

    //Cria a tabela temporária
    oTable:= FWTemporaryTable():New( cAliasPA )
    oTable:SetFields( aCampos )
    oTable:AddIndex( "INDEX1"    ,{ "P58_HAWB" } )
    oTable:Create()

    FWMsgRun(,{ || PAVinc( cAliasPA ) }    ,"Selecionando registros para exibição", "Aguarde...")
    F11Cabec( aTxt )

    oDlg58              := TDialog():New(                                ;
                                            aSize[1] + 020  ,           ;   // 1. nTop
                                            aSize[2] + 020  ,           ;   // 2. nLeft
                                            aSize[3] - 060  ,           ;   // 3. nBottom (15/11/2026: era -100)
                                            aSize[4] - 040  ,           ;   // 4. nRight
                                            cTitWnd         ,           ;   // 5. cCaption (Título)
                                            Nil             ,           ;   // 6. cUdo (Vazio)
                                            DS_MODALFRAME   ,           ;   // 7. nStyle
                                            , , , , ,       ,           ;   // 8 ao 13 (Vazios)
                                            .T.                         ;   // 14. lPixel
                                        )

    //Adiciona as colunas que serão exibidas no FWBrowse
    aColunas            := fCriaCols( aCampos   ,"|RECP58|P58_RECSWB|P58_OK|" ,cAliasPA ,aTit ,F10Larg() )

    oFwLayer 	        := FwLayer():New()
    oFwLayer:init(oDlg58,.F.)
    //---

    // 15/11/2026: altura do cabeçalho pelo conteúdo (5 linhas da carta), não só 25% da janela (cortava em tela menor)
    nPctTopo            := F10Topo( ( aSize[3] - 060 ) - ( aSize[1] + 020 ), 054, 025 )
    oFWLayer:addLine(   "HEADER"	,nPctTopo	    ,.F.		                                                                            )

    oFWLayer:addCollumn("DADOS"	,065	    ,.T.	                    ,"HEADER"                                                   )
    oFWLayer:addCollumn("ACOES"	,035	    ,.T.	                    ,"HEADER"                                                   )

    oFWLayer:addWindow( "DADOS"	,"WIN1"	    ,"Dados da L/C"	            ,100	    ,.F.	,.T.	,{||}	,"HEADER"	    ,Nil    )
    oFWLayer:addWindow( "ACOES"	,"WIN2"	    ,"Ações"	                ,100	    ,.F.	,.T.	,{||}	,"HEADER"	    ,Nil    )
    //---

    oPanel_A            := oFWLayer:getWinPanel("DADOS"	,"WIN1"	,"HEADER"	                                                                )

    aAdd( aSays, TSay():New(002, 002, {|| aTxt[1]} ,oPanel_A  ,"" , ,  , , , .T.,      ,            , 400, 10, , , , , , .T., , ) )
    aAdd( aSays, TSay():New(012, 002, {|| aTxt[2]} ,oPanel_A  ,"" , ,  , , , .T.,      ,            , 400, 10, , , , , , .T., , ) )
    aAdd( aSays, TSay():New(022, 002, {|| aTxt[3]} ,oPanel_A  ,"" , ,  , , , .T.,      ,            , 400, 10, , , , , , .T., , ) )
    aAdd( aSays, TSay():New(032, 002, {|| aTxt[4]} ,oPanel_A  ,"" , ,  , , , .T.,      ,            , 400, 10, , , , , , .T., , ) )
    aAdd( aSays, TSay():New(042, 002, {|| aTxt[5]} ,oPanel_A  ,"" , ,  , , , .T.,      ,            , 400, 10, , , , , , .T., , ) )

    //---
    oPanel_B            := oFWLayer:getWinPanel("ACOES"	,"WIN2"	,"HEADER"	                                                                                )

    IF lAtiva
        oButton1            := TButton():New( 002  ,002    ,"Desvincular"	,oPanel_B,{|| DesvincPa( cAliasPA, oBrwPA, aTxt, aSays ) }	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
        oButton1:cToolTip   := "Desvincula a PR posicionada e devolve o saldo à carta"

        If !lSoDesv
            oButton2            := TButton():New( 002  ,072    ,"Vincular"		,oPanel_B,{|| VinculaPA( cAliasPA, oBrwPA, aTxt, aSays ) }	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
            oButton2:cToolTip   := "Vinculação de PR"
        EndIf
    Endif

    If !lSoDesv
        oButton3            := TButton():New( 016  ,002    ,"Cockpit LC"        ,oPanel_B,{||   U_F0122214()            }	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
        oButton3:cToolTip   := "Exibe dados da Carta de Crédito"
    EndIf

    oButton4            := TButton():New( IIf( lSoDesv, 002, 016 ) ,072    ,"Sair"		        ,oPanel_B,{||   oDlg58:End()            }	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.     )
    oButton4:cToolTip   := "Retorna ao Browser"
    //---

    oFWLayer:addLine(   "BROWSER"	,100 - nPctTopo	    ,.F.				                                                                                        )
    oFWLayer:addCollumn("BRWVINC"	,100	    ,.T.	                        ,"BROWSER"                                                                  )
    oFWLayer:addWindow( "BRWVINC"	,"WIN3"	    ,cTitBrw	                    ,100	    ,.F.	,.T.	,{||}	,"BROWSER"  ,Nil                        )

    oPanel_C 	        := oFWLayer:getWinPanel("BRWVINC"	,"WIN3"	,"BROWSER"	                                                                            )

    oBrwPA              := FWBrowse():New()
    oBrwPA:SetDataTable( .T. )
    oBrwPA:SetAlias(cAliasPA)
    oBrwPA:SetOwner(oPanel_C)
    oBrwPA:SetColumns(aColunas)
    oBrwPA:DisableFilter()
    oBrwPA:DisableReport()
    //---

    oBrwPA:Activate()
    oDlg58:Activate()

    For nI := 1 To Len(aSays)
        aSays[nI]       := Nil
    Next nI

    If Select(oTable:oStruct:cAlias) > 0
        (oTable:oStruct:cAlias)->(DbCloseArea())
    EndIf

    oTable:Delete()

Return(NIL)
//------------------------------------------------------------------
/*/{Protheus.doc} F11Cabec
            Monta os textos do cabeçalho da carta posicionada (P57).
@author     Joni
@since      19/10/2026
@type       Static Function
@param      aTxt, array, textos (atualizado por referência)
@return     nil
@history    17/12/2026; Joni; Chamado 001079 (D-07): "Valor Vinc." e "Valor Neg." no lugar do negociado antigo.
/*/
//-------------------------------------------------------------------
Static Function F11Cabec( aTxt )
    Local cBancLC       as character
    Local cFornLC       as character
    Local cMoedLC       as character
    Local cSitua        as character
    Local cVinc         as character

    cBancLC             :=  AllTrim(P57->P57_BANCO) + "-" + Alltrim( Posicione( "SA6", 1, FWxFilial("SA6") + P57->P57_BANCO, "A6_NOME" ) )
    cFornLC             :=  AllTrim(P57->P57_FORNEC) + "/" + P57->P57_LOJA + "-" + Alltrim( Posicione( "SA2", 1, FWxFilial("SA2") + PadR(P57->P57_FORNEC, TamSX3("A2_COD")[1]) + PadR(P57->P57_LOJA, TamSX3("A2_LOJA")[1]), "A2_NREDUZ" ) )
    cMoedLC             :=  AllTrim(P57->P57_MOEDA) + "-" + Alltrim( Posicione( "SYF", 1, FWxFilial("SYF") + P57->P57_MOEDA, "YF_DESC_SI" ) )

    Do Case
        Case P57->P57_BLOQRV == "S"
            cSitua      := '<span style="color: gray;"><b>Revisão antiga (bloqueada)</b></span>'
        Case F10Fim()
            cSitua      := '<span style="color: black;"><b>Encerrada</b></span>'
        Case !Empty(P57->P57_DTEXP) .And. P57->P57_DTEXP < dDataBase
            cSitua      := '<span style="color: red;"><b>Vencida (31D)</b></span>'
        Otherwise
            cSitua      := '<span style="color: green;"><b>Ativa</b></span>'
    EndCase

    // Rotulos = titulos da tela de cadastro (SX3 / MVC_VIEW_TITULO), pedido da CAOA em 26/10
    aTxt[1]             := '<span style="font-size: 13px;">' + F11Rot('P57_NUMLC') + '<span style="color: blue;"><b>' + AllTrim(P57->P57_NUMLC) + '</b></span>' +;
                           ' &nbsp; ' + F11Rot('P57_REVLC') + '<span style="color: blue;"><b>' + AllTrim(P57->P57_REVLC) + '</b></span> &nbsp; ' + cSitua + '</span>'
    aTxt[2]             := '<span style="font-size: 12px;">' + F11Rot('P57_BANCO') + cBancLC + ' &nbsp; ' + F11Rot('P57_MOEDA') + cMoedLC + '</span>'
    aTxt[3]             := '<span style="font-size: 12px;">' + F11Rot('P57_NOMFOR') + cFornLC + '</span>'
    aTxt[4]             := '<span style="font-size: 12px;">' + F11Rot('P57_DTEXP') + DToC(P57->P57_DTEXP) + ' &nbsp; ' + F11Rot('P57_DTSHIP') + DToC(P57->P57_DTSHIP) +;
                           ' &nbsp; ' + F11Rot('P57_AMOUNT') + F10Vlr(P57->P57_AMOUNT) + '</span>'
    // 001079 (D-07): "Valor Vinc." (P57_VALVIN; sem o campo novo, o P57_VALNEG ainda guarda o vinculado) e
    // "Valor Neg." (P57_VALNEG = soma das PR negociadas, só com P57_VALVIN). Rótulos fixos: não dependem do SX3.
    If P57->( FieldPos("P57_VALVIN") ) > 0
        cVinc           := '<b>Valor Vinc.: </b>' + F10Vlr(P57->( FieldGet( FieldPos("P57_VALVIN") ) )) +;
                           ' &nbsp; <b>Valor Neg.: </b>' + F10Vlr(P57->P57_VALNEG)
    Else
        cVinc           := '<b>Valor Vinc.: </b>' + F10Vlr(P57->P57_VALNEG)
    EndIf
    aTxt[5]             := '<span style="font-size: 12px;">' + F11Rot('P57_SLDDIS') + '<span style="color: blue;"><b>' + F10Vlr(P57->P57_SLDDIS) + '</b></span>' +;
                           ' &nbsp; ' + cVinc +;
                           ' &nbsp; ' + F11Rot('P57_VALLIQ') + F10Vlr(P57->P57_VALLIQ) +;
                           ' &nbsp; ' + F11Rot('P57_VALPEN') + F10Vlr(P57->P57_VALPEN) + '</span>'
    aTxt[6]             := ""

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} F11Rot
            Rótulo do cabeçalho com o título do campo na tela de cadastro.
@author     Joni
@since      26/10/2026
@type       Static Function
@param      cCampo, character, campo da P57
@return     character, '<b>Título: </b>'
/*/
//-------------------------------------------------------------------
Static Function F11Rot( cCampo )
Return '<b>' + F10Acento( AllTrim( StrTran( GetSX3Cache( cCampo, 'X3_TITULO' ), Chr(9), '' ) ) ) + ': </b>'   // titulos do pacote vem com TAB no fim
//------------------------------------------------------------------
/*/{Protheus.doc} F11Atu
            Recarrega a lista de PAs, o cabeçalho e redesenha a tela.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      cAliasPA, character, alias da temporária
@param      oBrwPA, object, browse
@param      aTxt, array, textos do cabeçalho
@param      aSays, array, objetos TSay do cabeçalho
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F11Atu( cAliasPA, oBrwPA, aTxt, aSays )
    Local nI            as numeric

    PAVinc( cAliasPA )
    F11Cabec( aTxt )

    For nI := 1 To Len(aSays)
        If aSays[nI] != Nil
            aSays[nI]:Refresh()
        EndIf
    Next nI

    If oBrwPA != Nil
        oBrwPA:UpdateBrowse()
        oBrwPA:GoTop()
    EndIf

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} F10TipAtu
            001079 r4 item 1: tipo atual do título da parcela (WB_TIPOTIT pelo
            RecNo da SWB, como F0122216 F22NegItn). SWB fora (Eof/apagada): usa o
            tipo gravado no vínculo (P58_TIPTIT).
@author     Joni
@since      21/12/2026
@type       Static Function
@param      nRecSWB, numeric, RecNo da parcela
@param      cTipoVinc, character, P58_TIPTIT
@return     character, tipo
/*/
//-------------------------------------------------------------------
Static Function F10TipAtu( nRecSWB, cTipoVinc )
    Local aAreaSWB      := SWB->( GetArea() )
    Local cRet          := cTipoVinc

    If nRecSWB > 0
        SWB->( DbGoTo( nRecSWB ) )
        If !SWB->( EoF() ) .And. !SWB->( Deleted() )
            cRet        := SWB->WB_TIPOTIT
        EndIf
    EndIf
    RestArea( aAreaSWB )

Return cRet
//-------------------------------------------------------------------
/*/{Protheus.doc} PAVinc
            Consulta Vinculações de PR Existentes para a L/C posicionada (001079; antes PA)
            EIC08-ID01222-Carta de Crédito

@author     Alexandre Caetano
@since      02/10/2026
@version    12.1.2510
@type       Static function
@history    19/10/2026; Joni; Lê as linhas pela biblioteca e agrupa por PA (vínculo + associações _D).
@history    29/10/2026; Odair Junior; Valores arredondados (Valor Pend. aparecia -0,00 com 3 ou mais associações).
@history    21/12/2026; Joni; 001079 r4 item 1: tipo do título = WB_TIPOTIT atual da SWB (F10TipAtu), não a foto do vínculo.
/*/
//-------------------------------------------------------------------
Static Function PAVinc( cAliasPA )
    Local aLin          as array
    Local aPA           as array
    Local nI            as numeric
    Local nPos          as numeric

    aLin                := U_F0122216("LINHAS", P57->P57_ID_LC)
    aPA                 := {}

    // linhas da P58 agrupadas por PA: {recswb, hawb, parcel, prefix, numdup, tiptit, pgtant, pgta_d, revlc, recp58}
    For nI := 1 To Len(aLin)
        nPos            := aScan( aPA, {|x| x[1] == aLin[nI][2] } )
        If nPos == 0
            aAdd( aPA, { aLin[nI][2], aLin[nI][3], aLin[nI][7], aLin[nI][8], aLin[nI][9], aLin[nI][10], 0, 0, "", 0 } )
            nPos        := Len(aPA)
        EndIf
        aPA[nPos][7]    += aLin[nI][11]
        aPA[nPos][8]    += aLin[nI][18]
        If aLin[nI][11] > 0
            aPA[nPos][9]  := aLin[nI][20]
            aPA[nPos][10] := aLin[nI][1]
        EndIf
    Next nI

    F10Zap( cAliasPA )

    For nI := 1 To Len(aPA)
        RecLock(cAliasPA    ,.T.)
            (cAliasPA)->P58_RECSWB  := aPA[nI][1]
            (cAliasPA)->P58_HAWB    := aPA[nI][2]
            (cAliasPA)->P58_PARCEL  := aPA[nI][3]
            (cAliasPA)->P58_PREFIX  := aPA[nI][4]
            (cAliasPA)->P58_NUMDUP  := aPA[nI][5]
            (cAliasPA)->P58_TIPTIT  := F10TipAtu( aPA[nI][1], aPA[nI][6] )     // 001079 r4 item 1: tipo atual (SWB)
            (cAliasPA)->P58_PGTANT  := F10Rnd( aPA[nI][7], "P58_PGTANT" )
            (cAliasPA)->P58_PGTA_D  := F10Rnd( aPA[nI][8], "P58_PGTA_D" )
            (cAliasPA)->VLR_PEND    := F10Rnd( aPA[nI][7] - aPA[nI][8] )      // sem o -0,00 do ponto flutuante (rodada 5)
            (cAliasPA)->REV_VINC    := aPA[nI][9]
            (cAliasPA)->RECP58      := aPA[nI][10]
        (cAliasPA)->( msUnlock() )
    Next nI

    If Len(aPA) == 0       // linha vazia para o FWBrowse
        RecLock(cAliasPA    ,.T.)
        (cAliasPA)->( msUnlock() )
    EndIf

    (cAliasPA)->( dbGoTop() )

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} F10Topo
            Percentual da linha de cima (cabeçalho/Ações) do FWLayer calculado pelo
            conteúdo, para nada ficar cortado em tela menor (retorno da CAOA de
            15/11/2026: botões Confirmar/Cancelar cortados na Vinculação).
            As coordenadas dos controles (TSay/TButton) valem metade das da janela;
            somam-se a barra de título da janela do FWLayer e uma folga.
@author     Joni
@since      15/11/2026
@type       Static Function
@param      nAltDlg, numeric, altura da janela (nBottom - nTop do TDialog)
@param      nAltCont, numeric, linha final do conteúdo (coordenada dos controles)
@param      nPctPad, numeric, percentual de antes (mínimo)
@return     numeric, percentual da linha (entre nPctPad e 60)
/*/
//-------------------------------------------------------------------
Static Function F10Topo( nAltDlg, nAltCont, nPctPad )
    Local nUtil         as numeric
    Local nPix          as numeric
    Local nPct          as numeric

    nUtil               := Max( nAltDlg - 40, 100 )             // tira a barra de título do diálogo
    nPix                := ( nAltCont * 2 ) + 60                // conteúdo + título "Ações"/"Dados da L/C" + folga
    nPct                := Int( ( nPix * 100 / nUtil ) + 0.99 )

Return Min( 60, Max( nPctPad, nPct ) )
//------------------------------------------------------------------
/*/{Protheus.doc} F10Larg
            Larguras das colunas das grades (vinculos, Cockpit, escolha da carta) para caber
            na janela sem coluna cortada (rodada 2 do teste, 20/10/2026).
@author     Joni
@since      20/10/2026
@type       Static Function
@return     array, {campo, largura}
/*/
//-------------------------------------------------------------------
Static Function F10Larg()
Return {   {"P58_HAWB"  ,14}, {"P58_HAWB_D",14}, {"P58_INVO_D",14}, {"WB_HAWB"  ,12}, {"WB_INVOICE",14},;
           {"P58_PARCEL", 6}, {"P58_PARC_D", 6}, {"P58_PREFIX", 6}, {"P58_TIPTIT", 6}, {"P58_NUMDUP",10},;
           {"WB_PARCELA", 6}, {"WB_PREFIXO", 6}, {"WB_TIPOTIT", 6}, {"WB_NUMDUP" , 9}, {"WB_LINHA"  , 6}, {"WB_PO_DI", 6},;
           {"P58_PGTANT",8}, {"P58_PGTA_D",8}, {"VLR_PEND",8}, {"VLR_LIVRE",8}, {"WB_PGTANT",8},;
           {"REV_VINC"  , 8}, {"OBS_ASS"   ,30},;
           {"P57_NUMLC" ,14}, {"P57_REVLC" , 6}, {"P57_BANCO" , 6}, {"P57_DESBAN",20},;
           {"P57_AMOUNT",8}, {"P57_SLDDIS",8}, {"P57_DTEXP" , 9}, {"P57_DTSHIP", 9} }
//-------------------------------------------------------------------
/*/{Protheus.doc} fCriaCols
            EIC08-ID01222-Carta de Crédito
            Monta Colunas para o Browser

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       Static function
@history    19/10/2026; Joni; aTit para colunas que não estão no SX3 (título e máscara).
/*/
//-------------------------------------------------------------------
Static Function fCriaCols(  aStruct     as array        ,;
                            cBrowseNao  as character    ,;
                            cAliasAtu   as character    ,;
                            aTit        as array        ,;
                            aLarg       as array         ;
                         )
    Local aColunas      as array
	Local nAtual        as numeric
    Local nPos          as numeric
    Local cTitulo       as character
    Local cPict         as character
    Local nTam          as numeric
	Local oColumn

    Default aTit        := {}
    Default aLarg       := {}

    nAtual              := 0
    aColunas            := {}
    oColumn             := Nil

	For nAtual := 1 To Len(aStruct)

		If !( "|" + Alltrim( aStruct[nAtual,1] ) + "|" $  cBrowseNao )

            nPos        := aScan( aTit, {|x| x[1] == aStruct[nAtual][1] } )
            If nPos > 0
                cTitulo := aTit[nPos][2]
                cPict   := aTit[nPos][3]
            Else
                cTitulo := F10Acento( AllTrim( GetSX3Cache( aStruct[nAtual][1] ,"X3_TITULO" ) ) )
                cPict   := AllTrim( PesqPict( AllTrim( GetSX3Cache( aStruct[nAtual][1] ,"X3_ARQUIVO" ) ), aStruct[nAtual][1] ) )
            EndIf

            // Rodada 2 (20/10): largura propria (aLarg), mascara do SX3 (PesqPict) e numero alinhado a direita
            nPos        := aScan( aLarg, {|x| x[1] == aStruct[nAtual][1] } )
            nTam        := IIf( nPos > 0, aLarg[nPos][2], aStruct[nAtual][3] )
            If Empty( cPict ) .And. aStruct[nAtual][2] == "N"
                cPict   := "@E 999,999,999.99"
            EndIf
            oColumn := FWBrwColumn():New()
            If aStruct[nAtual][2] == "C"     // 15/11/2026: sem os espaços do fim (em tela menor a coluna mostrava "...")
                oColumn:SetData(&('{|| AllTrim(' + cAliasAtu + '->' + aStruct[nAtual][1] +') }'))
            Else
                oColumn:SetData(&('{|| ' + cAliasAtu + '->' + aStruct[nAtual][1] +'}'))      //Campo
            EndIf
            oColumn:SetTitle( cTitulo )                                                 //Título do campo
            oColumn:SetType(aStruct[nAtual][2])                                         //Tipo
            oColumn:SetSize( nTam )                                                     //Tamanho
            // Cabecalho do grid no webapp e sempre centralizado: numero a direita; data e codigo curto
            // (parcela, prefixo, tipo, revisao) centralizados embaixo do titulo; texto longo a esquerda
            Do Case
                Case aStruct[nAtual][2] == "N"
                    oColumn:SetAlign( CONTROL_ALIGN_RIGHT )
                Case aStruct[nAtual][2] == "D" .Or. nTam <= 10
                    oColumn:SetAlign( "CENTER" )          // FWBrwColumn: 0/"CENTER" (CONTROL_ALIGN_CENTER nao centraliza)
                Otherwise
                    oColumn:SetAlign( CONTROL_ALIGN_LEFT )
            EndCase
            oColumn:SetDecimal(aStruct[nAtual][4])                                      //Decimais
            oColumn:SetPicture( cPict )                                                 //Máscara

            //Adiciona a coluna
            aAdd( aColunas  ,oColumn )

        Endif

	Next

Return aColunas
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Acento
            Acentua os títulos do SX3 usados nos grids (o dicionário do pacote veio sem acento).
@author     Joni
@since      20/10/2026
@type       Static Function
@param      cTit, character, título do SX3
@return     character, título acentuado
/*/
//-------------------------------------------------------------------
Static Function F10Acento( cTit )
    cTit := StrTran( cTit, "Titulo"   , "Título"   )
    cTit := StrTran( cTit, "Revisao"  , "Revisão"  )
    cTit := StrTran( cTit, "Unico"    , "Único"    )
    cTit := StrTran( cTit, "Liquidacao", "Liquidação" )
    cTit := StrTran( cTit, "Observacoes", "Observações" )
Return cTit
//------------------------------------------------------------------
/*/{Protheus.doc} DesvincPa
            EIC08-ID01222-Carta de Crédito
            Realiza a desvinculação de uma PA existente para a L/C posicionada

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       Static function
@history    19/10/2026; Joni; Desvínculo pela biblioteca: transação, todas as linhas do PA (inclusive
            associações _D - P-10), saldos recalculados e rastro P55.
/*/
//-------------------------------------------------------------------
Static Function DesvincPa( cAliasPA, oBrwPA, aTxt, aSays )
    Local aRes          as array
    Local cMsgYN        as character
    Local nRecSWB       as numeric

    aRes                := {.F., ""}

    If (cAliasPA)->( EoF() ) .Or. (cAliasPA)->P58_RECSWB == 0
        F10Help("Não existem PR vinculadas a esta Carta de Crédito.", "")
        Return(Nil)
    EndIf

    nRecSWB             := (cAliasPA)->P58_RECSWB
    cMsgYN              := "Confirma o desvínculo da PR " + AllTrim((cAliasPA)->P58_HAWB) + ", parcela " + AllTrim((cAliasPA)->P58_PARCEL) +;
                           " (valor " + F10Vlr((cAliasPA)->P58_PGTANT) + ")?"

    If (cAliasPA)->P58_PGTA_D > 0
        cMsgYN          += CRLF + CRLF + "Esta parcela já tem associação com invoice (" + F10Vlr((cAliasPA)->P58_PGTA_D) + ")." + CRLF +;
                           "O valor associado sai do Liquidado da carta e Pendente/Liquidado são recalculados." + CRLF +;
                           "A compensação PA x INV no câmbio NÃO é alterada."
    EndIf

    If MsgYesNo(cMsgYN,"Atenção")

        FWMsgRun(,{ || aRes := U_F0122216("DESVINC", P57->P57_ID_LC, nRecSWB, "tela da carta") }, "Desvinculando PR", "Aguarde...")

        If aRes[1]
            MsgInfo(aRes[2], "Carta de Crédito")
        Else
            F10Help(aRes[2], "")
        EndIf

        F11Atu( cAliasPA, oBrwPA, aTxt, aSays )

    Endif

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} VinculaPA
            EIC08-ID01222-Carta de Crédito
            Tela de Vinculação de PR para a L/C posicionada (001079; antes PA)

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       Static function
@history    19/10/2026; Joni; Filtros (processo, título, vencimento); busca real; valor livre (P-09);
            marcação com o saldo real; gravação pela biblioteca (transação, saldos, rastro).
/*/
//-------------------------------------------------------------------
Static Function VinculaPA( cAliasPA, oBrwPA, aTxt, aSays )
    Local aColunas          as array
    Local aCampos           as array
    Local aSize	 	        as array
    Local aFiltro           as array
    Local aSld              as array
    Local aMark             as array
    Local aRes              as array
    Local aTit              as array
    Local cTitWnd           as character
    Local cTitBrw           as character
    Local cTxtSld           as character
    Local cForMsg           as character
    Local cMoeMsg           as character
    Local cMsgYN            as character
    Local cAliasVN          as character
    Local lRet              as logical
    Local nOpcAdt           as numeric
    Local nSaldo            as numeric
    Local oFwLayer          as object
    Local oPanel_B          as object
    Local oPanel_C          as object
    Local oButton1          as object
    Local oButton2          as object
    Local oSayMk            as object
	Local oBrwVN            as object
	Local oTabVN            as object
    Local oDlgVN 	        as object
    Local nPctTopo          as numeric

    cTitWnd                 := "Vinculação de PR"
    cTitBrw                 := '<span style="font-size: 13px; color: red;"><b>PR disponíveis (aprovadas, não liquidadas, sem carta, mesmo fornecedor e moeda)</b></span>'
    cAliasVN                := GetNextAlias()

    aCampos                 := {}
    aMark                   := {0}
    aRes                    := {.F., "", ""}
    lRet                    := .F.
    aSize	 	            := FWGetDialogSize( oMainWnd ) 	// Array com tamanho da janela.
    nOpcAdt                 := 0
    cMsgYN                  := ""

    If !Empty( P57->P57_BLOQRV )
        F10Help("Esta revisão não está ativa.", "Use a revisão ativa da carta.")
        Return(Nil)
    EndIf

    aSld                    := U_F0122216("SALDOS", P57->P57_ID_LC)
    nSaldo                  := aSld[1]

    If nSaldo <= 0
        F10Help("Esta Carta de Crédito não possui saldo disponível.", "Para vincular novas PR, renove a carta com valor adicional/reforço.")
        Return(Nil)
    EndIf

    // 001079: filtro com seleção de filiais (aFiltro[5] = filiais marcadas)
    aFiltro                 := F11Filtro()
    If Len(aFiltro) == 0
        Return(Nil)
    EndIf

    //Adiciona as colunas que serão criadas na temporária
    aAdd(aCampos, { "WB__XOK"       ,"C"    ,2      ,0  }   )
    aAdd(aCampos, F10Cpo("WB_FILIAL"    ) )
    aAdd(aCampos, F10Cpo("WB_HAWB"      ) )
    aAdd(aCampos, F10Cpo("WB_PARCELA"   ) )
    aAdd(aCampos, F10Cpo("WB_PREFIXO"   ) )
    aAdd(aCampos, F10Cpo("WB_NUMDUP"    ) )
    aAdd(aCampos, F10Cpo("WB_TIPOTIT"   ) )
    aAdd(aCampos, F10Cpo("WB_DT_VEN"    ) )
    aAdd(aCampos, F10Cpo("WB_CA_DT"     ) )
    aAdd(aCampos, F10Cpo("WB_PGTANT"    ) )
    aAdd(aCampos, { "VLR_LIVRE"     ,"N"    ,16     ,2  }   )
    aAdd(aCampos, F10Cpo("WB_INVOICE"   ) )
    aAdd(aCampos, F10Cpo("WB_LINHA"     ) )
    aAdd(aCampos, F10Cpo("WB_PO_DI"     ) )
	aAdd(aCampos, { "RECPWB"        ,"N"    ,10     ,0  }   )

    aTit                    := { {"VLR_LIVRE", "A vincular", "@E 999,999,999.99"} }

	//Cria a tabela temporária
	oTabVN                  := FWTemporaryTable():New( cAliasVN )
	oTabVN:SetFields( aCampos )
	oTabVN:AddIndex( "INDEX1"    ,{ "WB_HAWB" } )
	oTabVN:Create()

    FWMsgRun(,{ ||lRet      := AchaPA( cAliasVN, aFiltro ) }    ,"Selecionando registros para exibição", "Aguarde...")

    If lRet

        cTxtSld             := '<span style="font-size: 12px;"><b>Saldo disponível da carta: </b><span style="color: blue;"><b>' + F10Vlr(nSaldo) + '</b></span></span>'

        oDlgVN              := TDialog():New(                               ;
                                                aSize[1] + 040  ,           ;   // 1. nTop    (15/11/2026: era +120)
                                                aSize[2] + 020  ,           ;   // 2. nLeft   (15/11/2026: era +050)
                                                aSize[3] - 060  ,           ;   // 3. nBottom (15/11/2026: era -150)
                                                aSize[4] - 020  ,           ;   // 4. nRight
                                                cTitWnd         ,           ;   // 5. cCaption (Título)
                                                Nil             ,           ;   // 6. cUdo (Vazio)
                                                DS_MODALFRAME   ,           ;   // 7. nStyle
                                                , , , , ,       ,           ;   // 8 ao 13 (Vazios)
                                                .T.                         ;   // 14. lPixel
                                            )

        //Adiciona as colunas que serão exibidas no FWBrowse
        aColunas            := fCriaCols( aCampos   ,"|RECPWB|WB__XOK|WB_INVOICE|WB_LINHA|WB_PO_DI|WB_CA_DT|"  ,cAliasVN ,aTit ,F10Larg() )   // invoice/linha/tipo do PA so repetem o processo (rodada 2)

        oFwLayer 	        := FwLayer():New()
        oFwLayer:init(oDlgVN,.F.)
        //---

        // 15/11/2026: altura das Ações pelo conteúdo (botões + saldo + total marcado); em tela menor os 20% cortavam os botões
        nPctTopo            := F10Topo( ( aSize[3] - 060 ) - ( aSize[1] + 040 ), 024, 020 )
        oFWLayer:addLine(   "HEADER"	,nPctTopo    ,.F.		                                                                                    )
        oFWLayer:addCollumn("ACOES"	    ,100    ,.T.	                    ,"HEADER"                                                           )
        oFWLayer:addWindow( "ACOES"	    ,"WIN1" ,"Ações"	                ,100	    ,.F.	,.T.	,{||}	,"HEADER"	    ,Nil            )

        oPanel_B            := oFWLayer:getWinPanel("ACOES"	,"WIN1"	,"HEADER"	                                                                )

        oButton1            := TButton():New( 002  ,002    ,"Confirmar" 	,oPanel_B,{||   nOpcAdt   := 1                                               ,;
                                                                                        oDlgVN:end() }  ,60,10,,,.F.,.T.,.F.,,.F.,,,.F.         )
        oButton1:cToolTip   := "Vincular as PR marcadas"

        oButton2            := TButton():New( 002  ,072    ,"Cancelar"	,oPanel_B,{||   nOpcAdt   := 0                                               ,;
                                                                                        oDlgVN:end() }	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.         )
        oButton2:cToolTip   := "Nenhuma ação é executada"

        TSay():New(002, 150, {|| cTxtSld } ,oPanel_B  ,"" , ,  , , , .T.,      ,            , 300, 10, , , , , , .T., , )
        oSayMk              := TSay():New(012, 150, {|| '<span style="font-size: 12px;"><b>Total marcado: </b>' + F10Vlr(aMark[1]) + '</span>' } ,oPanel_B  ,"" , ,  , , , .T., , , 300, 10, , , , , , .T., , )
        //---

        oFWLayer:addLine(   "BROWSER"	,100 - nPctTopo	    ,.F.				                                                                        )
        oFWLayer:addCollumn("BRWADT"	,100	    ,.T.	                        ,"BROWSER"                                                  )
        oFWLayer:addWindow( "BRWADT"	,"WIN2"	    ,cTitBrw	                    ,100	    ,.F.	,.T.	,{||}	,"BROWSER"  ,Nil        )

        oPanel_C 	        := oFWLayer:getWinPanel("BRWADT"	,"WIN2"	,"BROWSER"	                                                            )

        oBrwVN              := FWBrowse():New()
        oBrwVN:SetDataTable( .T. )
        oBrwVN:SetAlias(cAliasVN)
        oBrwVN:SetOwner(oPanel_C)
        oBrwVN:DisableFilter()
        oBrwVN:DisableReport()
        oBrwVN:AddMarkColumns({|| iIf( !Empty( (cAliasVN)->WB__XOK ) ,"LBOK" ,"LBNO" )   }   ,;
                              {|| FMarkOne( cAliasVN, oBrwVN, aMark, nSaldo ), oSayMk:Refresh() }, ;
                              {|| FMarkAll( cAliasVN, oBrwVN, aMark, nSaldo ), oSayMk:Refresh() } )
        oBrwVN:SetColumns(aColunas)
        oBrwVN:SetDoubleClick( {|| FMarkOne( cAliasVN, oBrwVN, aMark, nSaldo ), oSayMk:Refresh() } )   // duplo clique em qualquer coluna marca (rodada 2)
        //---

        oBrwVN:Activate()
        oDlgVN:Activate()

        if nOpcAdt  == 1

            If aMark[1] <= 0
                F10Help("Nenhuma PR foi marcada.", "Marque as PR e confirme.")
            Else
                cMsgYN          :=  "As PR marcadas (total " + F10Vlr(aMark[1]) + ") serão vinculadas a esta carta." + CRLF +;
                                    "Confirma a vinculação?"

                if MsgYesNo( cMsgYN ,"Atenção")
                    FWMsgRun(,{ || aRes := GrvVincPA( cAliasVN ) }, "Vinculando PR", "Aguarde...")
                    If aRes[1]
                        F11Log( aRes[3] )
                    Else
                        F10Help( aRes[2], "" )
                    EndIf
                    F11Atu( cAliasPA, oBrwPA, aTxt, aSays )
                Endif
            EndIf

        Endif

    Else

        cForMsg             :=  AllTrim(P57->P57_FORNEC) + "/" + P57->P57_LOJA   + "-" + Alltrim( Posicione("SA2", 1, FWxFilial("SA2") + PadR(P57->P57_FORNEC, TamSX3("A2_COD")[1]) + PadR(P57->P57_LOJA, TamSX3("A2_LOJA")[1]), "A2_NREDUZ") )
        cMoeMsg             :=  AllTrim(P57->P57_MOEDA) + "-" + Alltrim( Posicione("SYF", 1, FWxFilial("SYF") + P57->P57_MOEDA, "YF_DESC_SI") )

        F10Help( "Não foram localizadas PR elegíveis para vinculação nesta L/C." + CRLF + CRLF +;
                 "Filtros aplicados: fornecedor " + cForMsg + "; moeda " + cMoeMsg + "; parcela tipo F não liquidada (PR)" +;
                 " aprovada; sem carta; sem nenhuma associação a invoice; filiais selecionadas; e os filtros informados.", "" )

    Endif

    If Select(oTabVN:oStruct:cAlias) > 0
        (oTabVN:oStruct:cAlias)->(DbCloseArea())
    EndIf

    oTabVN:Delete()

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} F11Filtro
            Filtros da MIT para a seleção de PR (nº do processo, nº do título,
            vencimento de/até) e, desde o chamado 001079, as filiais (a carta é da
            Tesouraria Matriz e vincula PR de qualquer filial). Fornecedor/loja e
            moeda vêm da carta.
@author     Joni
@since      19/10/2026
@type       Static Function
@history    17/12/2026; Joni; Chamado 001079: rótulos PA -> PR; seleção de filiais (F10SelFil) depois dos filtros.
@return     array, {cProcesso, cTitulo, dVencDe, dVencAte, aFiliais} ou {} se cancelado
/*/
//-------------------------------------------------------------------
Static Function F11Filtro()
    Local aPar          as array
    Local aRet          as array
    Local aFil          as array

    aPar                := {}
    aRet                := {}

    aAdd( aPar, {1, "Processo (contém)"   , Space(TamSX3("WB_HAWB")[1])   , "@!", "", "", "", 080, .F.} )
    aAdd( aPar, {1, "Nº do título (PR)"   , Space(TamSX3("WB_NUMDUP")[1]) , "@!", "", "", "", 060, .F.} )
    aAdd( aPar, {1, "Vencimento de"       , CToD("")                      , ""  , "", "", "", 050, .F.} )
    aAdd( aPar, {1, "Vencimento até"      , CToD("")                      , ""  , "", "", "", 050, .F.} )

    If !ParamBox( aPar, "Filtro das PR", @aRet, , , .T., , , , , .F., .F. )
        Return {}
    EndIf

    aFil                := F10SelFil( "Filiais das PR a vincular" )
    If ValType( aFil ) <> "A" .Or. Len( aFil ) == 0
        Return {}
    EndIf
    aSize( aRet, 4 )
    aAdd( aRet, aFil )

Return aRet
//------------------------------------------------------------------
/*/{Protheus.doc} AchaPA
            EIC08-ID01222-Carta de Crédito
            Consulta PR disponíveis para Vinculação em L/Cs (001079; antes PA)

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       Static function
@history    19/10/2026; Joni; Busca real (sem os 3 registros fixos de teste): parcela tipo F liquidada,
            mesmo fornecedor/loja e moeda da carta, sem P58, valor livre > 0 (P-09) e filtros da MIT.
@history    26/10/2026; Joni; P-09 respondida pela CAOA: só PA sem nenhuma associação, pelo valor total.
@history    17/12/2026; Joni; Chamado 001079: busca PR (parcela tipo F não liquidada) nas filiais selecionadas (sem o
            WB_CA_DT preenchido e sem a filial logada fixa); elegibilidade pela biblioteca (VLDPR: tipo PR, aprovada
            D-01, não liquidada, sem carta, sem associação) e valor pelo PRLIVRE. O vínculo existente (P58) é procurado
            em todas as filiais, pelo R_E_C_N_O_ da SWB.
/*/
//-------------------------------------------------------------------
Static Function AchaPA( cAliasVN, aFiltro )
    Local aFil          as array
    Local cAliasWB      as character
    Local cForn         as character
    Local cLoja         as character
    Local cMoeda        as character
    Local cDtVaz        as character
    Local cProc         as character
    Local cTit          as character
    Local cInFil        as character
    Local dVencDe       as date
    Local dVencAte      as date
    Local lRet          as logical
    Local nLivre        as numeric
    Local nI            as numeric

    cAliasWB            := GetNextAlias()
    cForn               := PadR( P57->P57_FORNEC, TamSX3("WB_FORN")[1] )
    cLoja               := PadR( P57->P57_LOJA  , TamSX3("WB_LOJA")[1] )
    cMoeda              := PadR( P57->P57_MOEDA , TamSX3("WB_MOEDA")[1] )
    cDtVaz              := Space(8)
    cProc               := Upper( AllTrim( aFiltro[1] ) )
    cTit                := AllTrim( aFiltro[2] )
    dVencDe             := aFiltro[3]
    dVencAte            := aFiltro[4]
    aFil                := IIf( Len( aFiltro ) >= 5 .And. ValType( aFiltro[5] ) == "A", aFiltro[5], { cFilAnt } )
    lRet                := .F.

    // filiais selecionadas -> lista do IN, no tamanho do WB_FILIAL (xFilial de cada uma)
    cInFil              := ""
    For nI := 1 To Len( aFil )
        cInFil          += IIf( Empty( cInFil ), "", "," ) + "'" + xFilial( "SWB", aFil[nI] ) + "'"
    Next nI
    cInFil              := "%(" + cInFil + ")%"

    // PR: parcela tipo F ainda não liquidada (WB_CA_DT vazio). Aprovação, carta e associação: VLDPR (biblioteca)
    BeginSql Alias cAliasWB
        SELECT SWB.R_E_C_N_O_ AS RECPWB, SWB.WB_FILIAL, SWB.WB_HAWB, SWB.WB_PARCELA, SWB.WB_PREFIXO, SWB.WB_NUMDUP,
               SWB.WB_TIPOTIT, SWB.WB_DT_VEN, SWB.WB_CA_DT, SWB.WB_PGTANT, SWB.WB_INVOICE,
               SWB.WB_LINHA, SWB.WB_PO_DI
          FROM %table:SWB% SWB
         WHERE SWB.WB_FILIAL IN %exp:cInFil%
           AND SWB.WB_PO_DI  = 'F'
           AND SWB.WB_CA_DT  = %exp:cDtVaz%
           AND SWB.WB_FORN   = %exp:cForn%
           AND SWB.WB_LOJA   = %exp:cLoja%
           AND SWB.WB_MOEDA  = %exp:cMoeda%
           AND SWB.%notDel%
           AND NOT EXISTS ( SELECT P58.P58_RECSWB
                              FROM %table:P58% P58
                             WHERE P58.P58_RECSWB = SWB.R_E_C_N_O_
                               AND P58.%notDel% )
         ORDER BY SWB.WB_FILIAL, SWB.WB_HAWB, SWB.WB_LINHA
    EndSql

    TCSetField( cAliasWB, "WB_DT_VEN", "D", 8, 0 )
    TCSetField( cAliasWB, "WB_CA_DT" , "D", 8, 0 )

    While !(cAliasWB)->( EoF() )

        Do Case
            Case !Empty(cProc) .And. !( cProc $ Upper((cAliasWB)->WB_HAWB) )
            Case !Empty(cTit)  .And. !( AllTrim((cAliasWB)->WB_NUMDUP) == cTit )
            Case !Empty(dVencDe)  .And. ( Empty((cAliasWB)->WB_DT_VEN) .Or. (cAliasWB)->WB_DT_VEN < dVencDe )
            Case !Empty(dVencAte) .And. ( Empty((cAliasWB)->WB_DT_VEN) .Or. (cAliasWB)->WB_DT_VEN > dVencAte )
            Case !Empty( U_F0122216("VLDPR", (cAliasWB)->RECPWB) )       // motivo da recusa (001079)
            Otherwise
                nLivre  := U_F0122216("PRLIVRE", (cAliasWB)->RECPWB)
                If nLivre > 0
                    RecLock(cAliasVN    ,.T.)
                        (cAliasVN)->WB__XOK     := "  "
                        (cAliasVN)->WB_FILIAL   := (cAliasWB)->WB_FILIAL
                        (cAliasVN)->WB_HAWB     := (cAliasWB)->WB_HAWB
                        (cAliasVN)->WB_PARCELA  := (cAliasWB)->WB_PARCELA
                        (cAliasVN)->WB_PREFIXO  := (cAliasWB)->WB_PREFIXO
                        (cAliasVN)->WB_NUMDUP   := (cAliasWB)->WB_NUMDUP
                        (cAliasVN)->WB_TIPOTIT  := (cAliasWB)->WB_TIPOTIT
                        (cAliasVN)->WB_DT_VEN   := (cAliasWB)->WB_DT_VEN
                        (cAliasVN)->WB_CA_DT    := (cAliasWB)->WB_CA_DT
                        (cAliasVN)->WB_PGTANT   := (cAliasWB)->WB_PGTANT
                        (cAliasVN)->VLR_LIVRE   := nLivre
                        (cAliasVN)->WB_INVOICE  := (cAliasWB)->WB_INVOICE
                        (cAliasVN)->WB_LINHA    := (cAliasWB)->WB_LINHA
                        (cAliasVN)->WB_PO_DI    := (cAliasWB)->WB_PO_DI
                        (cAliasVN)->RECPWB      := (cAliasWB)->RECPWB
                    (cAliasVN)->( msUnlock() )
                    lRet    := .T.
                EndIf
        EndCase

        (cAliasWB)->( dbSkip() )
    Enddo

    (cAliasWB)->( dbCloseArea() )
    (cAliasVN)->( dbGoTop() )

Return(lRet)
//------------------------------------------------------------------
/*/{Protheus.doc} GrvVincPA
            EIC08-ID01222-Carta de Crédito
            Vinculação de PR confirmada pelo usuário (001079; antes PA)
            1-Grava P58 pela biblioteca (transação, saldo relido com a carta travada, rastro)
            2-Monta o log de processamento

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       Static function
@history    19/10/2026; Joni; Gravação pela biblioteca F0122216 (valor = livre, P-09); log não é mais
            gravado automaticamente no servidor (o usuário salva pelo botão).
@return     array, {lOk, cMsg, cLog}
/*/
//-------------------------------------------------------------------
Static Function GrvVincPA( cAliasVN )
    Local aPAs          as array
    Local aLog          as array
    Local aRes          as array
    Local cLogProc      as character
    Local cForMsg       as character
    Local cMoeMsg       as character
    Local cBanMsg       as character
    Local cHoraIni      as character

    aPAs                := {}
    aLog                := {}
    cHoraIni            := Time()

    cForMsg             :=  AllTrim(P57->P57_FORNEC) + "/" + P57->P57_LOJA + "-" + Alltrim( Posicione("SA2", 1, FWxFilial("SA2") + PadR(P57->P57_FORNEC, TamSX3("A2_COD")[1]) + PadR(P57->P57_LOJA, TamSX3("A2_LOJA")[1]), "A2_NREDUZ") )
    cMoeMsg             :=  AllTrim(P57->P57_MOEDA) + "-" + Alltrim( Posicione("SYF", 1, FWxFilial("SYF") + P57->P57_MOEDA, "YF_DESC_SI") )
    cBanMsg             :=  AllTrim(P57->P57_BANCO) + "-" + Alltrim( Posicione("SA6", 1, FWxFilial("SA6") + P57->P57_BANCO, "A6_NOME") )

    (cAliasVN)->( dbGoTop() )
    Do While !(cAliasVN)->( EoF() )
        If !Empty( (cAliasVN)->WB__XOK )
            aAdd( aPAs, { (cAliasVN)->RECPWB, (cAliasVN)->VLR_LIVRE } )
            aAdd( aLog, AllTrim((cAliasVN)->WB_FILIAL) + ";" + AllTrim((cAliasVN)->WB_HAWB) + ";" + (cAliasVN)->WB_PARCELA + ";" + F10Vlr((cAliasVN)->VLR_LIVRE) + ";" +;
                        AllTrim((cAliasVN)->WB_NUMDUP) + ";" + AllTrim((cAliasVN)->WB_PREFIXO) + ";" + AllTrim((cAliasVN)->WB_TIPOTIT) )
        Endif
        (cAliasVN)->( dbSkip() )
    Enddo

    If Len(aPAs) == 0
        Return {.F., "Nenhuma PR marcada.", ""}
    EndIf

    aRes                := U_F0122216("VINCULA", P57->P57_ID_LC, aPAs, "CARTA")

    cLogProc            :=  "LOG de processamento Vinculação de PR L/C [F0122210]"                                                     + CRLF +;
                            "Data: " + DtoC( Date() ) + "|" + Time() + "| Usuário: " + RetCodUsr() + "-" + AllTrim( UsrRetName( RetCodUsr() ) )     + CRLF +;
                            Replicate( "-"   ,80 )                                                                                                  + CRLF +;
                            "Carta de Crédito: " + AllTrim(P57->P57_NUMLC) + "| Revisão: " + AllTrim(P57->P57_REVLC)                                         +;
                            "| Fornecedor: " + cForMsg + "| Banco: " + cBanMsg + "| Moeda: " + cMoeMsg                                              + CRLF +;
                            Replicate( "-"   ,80 )                                                                                                  + CRLF +;
                            "PR Vinculadas "                                                                                                        + CRLF + CRLF +;
                            "Filial;Processo;Parcela;Valor;Título;Prefixo;Tipo"                                                                     + CRLF +;
                            ArrTokStr( aLog, CRLF )                                                                                                 + CRLF +;
                            Replicate( "-"   ,80 )                                                                                                  + CRLF +;
                            "Resultado: " + aRes[2]                                                                                                 + CRLF +;
                            "Métricas ---------------"                                                                                              + CRLF +;
                            "  Hora Inicio: " + cHoraIni                                                                                            + CRLF +;
                            "  Hora Final : " + Time()                                                                                              + CRLF +;
                            "  Total de Vinculações: " + StrZero( Len(aPAs), 10, 0 )

Return {aRes[1], aRes[2], cLogProc}
//------------------------------------------------------------------
/*/{Protheus.doc} F11Log
            Exibe o log da vinculação (com opção de salvar em arquivo).
@author     Alexandre Caetano
@since      06/10/2026
@type       Static Function
@param      cLogProc, character, texto do log
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F11Log( cLogProc, cPref )
    Local oDlgFim       as object
    Local oFont         as object
    Local oMemo         as object

    Default cPref       := "eic08_vinculacao_"      // 001079: a negociação usa o mesmo log com outro nome de arquivo

    Define Font oFont Name "Mono AS" Size 5, 12

    Define MsDialog oDlgFim Title "Atualização concluída." From 3, 0 to 440, 620 Pixel

        @ 5, 5 Get oMemo Var cLogProc Memo Size 300, 190 Of oDlgFim Pixel
        oMemo:bRClicked := { || AllwaysTrue() }
        oMemo:oFont     := oFont

        Define SButton From 200, 175 Type  2 Action oDlgFim:End() Enable Of oDlgFim Pixel
        // 15/11/2026: o cGetFile abria o diálogo de ABRIR arquivo (sem nome); no webapp o Salvar ficava desabilitado
        Define SButton From 200, 145 Type 13 Action F11Salva( cLogProc, cPref ) Enable Of oDlgFim Pixel

    Activate MsDialog oDlgFim Center

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} F11Salva
            Salva o log da vinculação na máquina do usuário (retorno da CAOA de
            15/11/2026: o Salvar pedia o caminho e não gravava). Grava um
            temporário no servidor com nome sugerido e copia para o usuário:
            - webapp (GetRemoteType() == 5): CpyS2TW, o navegador baixa o arquivo
              (mesmo caminho do YEXCEL da CAOA e do log do EIC09);
            - SmartClient: o usuário escolhe a pasta (cGetFile com
              GETF_RETDIRECTORY) e o CpyS2T copia.
            O temporário do servidor é apagado no fim.
@author     Joni
@since      15/11/2026
@type       Static Function
@param      cLogProc, character, texto do log
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F11Salva( cLogProc, cPref )
    Local cNome         as character
    Local cDirSrv       as character
    Local cArqSrv       as character
    Local cDirLoc       as character
    Local lOk           as logical
    Local xRet
    Local bErro

    Default cPref       := "eic08_vinculacao_"

    cNome               := cPref + AllTrim( StrTran( StrTran( P57->P57_NUMLC, "/", "-" ), " ", "" ) ) + "_" +;
                           DToS( Date() ) + "_" + StrTran( Time(), ":", "" ) + ".txt"
    cDirSrv             := IIf( ExistDir( "\spool" ), "\spool\", "\system\" )
    cArqSrv             := cDirSrv + cNome
    cDirLoc             := ""
    lOk                 := .F.

    If !MemoWrite( cArqSrv, cLogProc )
        F10Help( "Não foi possível gerar o arquivo do log no servidor.", "Tente novamente; se persistir, copie o texto da tela (Ctrl+A, Ctrl+C)." )
        Return(Nil)
    EndIf

    bErro               := ErrorBlock( {|oErr| Break(oErr) } )
    Begin Sequence
        If GetRemoteType() == 5
            xRet        := CpyS2TW( cArqSrv, .T. )
            lOk         := IIf( ValType(xRet) == "N", xRet == 0, IIf( ValType(xRet) == "L", xRet, .T. ) )
            If lOk
                FWAlertSuccess( "O log foi enviado para download pelo navegador (pasta de downloads):" + CRLF + cNome, "Carta de Crédito" )
            EndIf
        Else
            cDirLoc     := cGetFile( "Arquivos Texto (*.TXT)|*.txt|", "Pasta para salvar o log", 1, "C:\", .F.,;
                                     GETF_LOCALHARD + GETF_NETWORKDRIVE + GETF_RETDIRECTORY, .F. )
            If Empty( cDirLoc )
                lOk     := .T.          // desistiu de escolher a pasta
            Else
                lOk     := CpyS2T( cArqSrv, cDirLoc )
                If lOk
                    FWAlertSuccess( "Log salvo em " + cDirLoc + cNome, "Carta de Crédito" )
                EndIf
            EndIf
        EndIf
    Recover
        lOk             := .F.
    End Sequence
    ErrorBlock( bErro )

    If File( cArqSrv )
        FErase( cArqSrv )
    EndIf

    If !lOk
        F10Help( "Não foi possível copiar o log para a sua máquina.", "No navegador, confira se o download não foi bloqueado; no SmartClient, confira a pasta escolhida." )
    EndIf

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} F0122212 [REVISÃO L/C]
            EIC08-ID01222-Carta de Crédito
            Revisão da Carta de Crédito [PARAMBOX]
            Esta ação bloqueia a revisão anterior, não será permitido nenhuma manutenção na revisão anterior
            Vínculos: regra P-25 na biblioteca F0122216 (F22_HERDA). Com a sugestão adotada, os vínculos
            pertencem à carta (número) e o saldo da nova revisão = novo montante - negociado.

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
@history    19/10/2026; Joni; Renovação em transação (cópia + bloqueio da anterior + recálculo + rastro);
            validação do novo vencimento e do reforço obrigatório sem saldo; texto conforme a regra P-25;
            variáveis não declaradas (cMsgErr/cMsgSol) e picture de P57_NUM_LC corrigidas.
/*/
//-------------------------------------------------------------------
User Function F0122212()
    Local aParParamBox 	    as array
	Local aRetParamBox 	    as array
    Local aRes              as array
    Local cNewRevisa        as character
    Local cMsgYN            as character
    Local dNewVencto        as date
    Local nRecAtu           as numeric
    Local nValorAdic        as numeric
    Local lVlrObr           as logical

    Private nNovoVlr        := P57->P57_AMOUNT + 0     // usado pela validação U_F0122213 dentro do ParamBox

    aParParamBox 	        := {}
    aRetParamBox 	        := {}
    aRes                    := {.F., "", 0}
    nRecAtu                 := 0
    dNewVencto              := CtoD( Space(8) )
    nValorAdic              := 0
    cNewRevisa              := ""
    lVlrObr                 := .F.

    If !U_F0122216("TEMDIC")
        F10Help("Dicionário da carta de crédito (P57/P58) não encontrado.", "Aplique a versão do dicionário do projeto EIC08.")
        Return(Nil)
    EndIf

    If U_F0122216("HERDA")
        cMsgYN              :=  "Confirma a geração de uma nova revisão?"                                                   + CRLF  + CRLF  +;
                                "A revisão atual será bloqueada e não poderá mais ser alterada."                            + CRLF  + CRLF  +;
                                "As PR vinculadas continuam valendo para a carta: o saldo da nova revisão " +;
                                "será o novo montante menos o valor negociado."
    Else
        cMsgYN              :=  "Confirma a geração de uma nova revisão?"                                                   + CRLF  + CRLF  +;
                                "A revisão atual será bloqueada e não poderá mais ser alterada."                            + CRLF  + CRLF  +;
                                "A nova revisão não herdará as vinculações desta revisão."
    EndIf

    If !Empty( P57->P57_BLOQRV )
        F10Help("Esta revisão não está ativa (carta já renovada).", "Renove a partir da revisão ativa.")
        Return(Nil)
    EndIf

    If F10Fim()
        F10Help(F10MsgFim(), "Para movimentar, altere a carta e mude " + F10TitFim() + " para Não.")
        Return(Nil)
    EndIf

    If P57->P57_SLDDIS <= 0
        lVlrObr             := .T.
        F10Help("Esta Carta de Crédito não possui saldo disponível.", "Para renovar, informe um valor adicional/reforço.")
    Endif

    //01
    aAdd( aParParamBox 	,{	1, "Carta de Crédito"                        , P57->P57_NUMLC     , GetSX3Cache( "P57_NUMLC" ,"X3_PICTURE" ), ""             , "", ".F.", 100, .F.     } )
    //02
    aAdd( aParParamBox 	,{	1, "Revisão Atual"                           , P57->P57_REVLC     , GetSX3Cache( "P57_REVLC" ,"X3_PICTURE" ), ""             , "", ".F.", 040, .F.     } )
    //03
    aAdd( aParParamBox 	,{	1, "Vencimento da L/C Atual"                 , P57->P57_DTEXP     , GetSX3Cache( "P57_DTEXP" ,"X3_PICTURE" ), ""             , "", ".F.", 060, .F.     } )
    //04
    aAdd( aParParamBox 	,{	1, "Valor de Abertura Atual"                 , P57->P57_AMOUNT    , GetSX3Cache( "P57_AMOUNT","X3_PICTURE" ), ""             , "", ".F.", 100, .F.     } )
    //05
    aAdd( aParParamBox 	,{	1, "Novo Vencimento"                         , CtoD( Space( 8 ) ) , GetSX3Cache( "P57_DTEXP" ,"X3_PICTURE" ), ""             , "", ".T.", 060, .T.     } )
    //06
    aAdd( aParParamBox 	,{	1, "Valor Adicional/Reforço"                 , 0                  , GetSX3Cache( "P57_AMOUNT","X3_PICTURE" ), "U_F0122213()" , "", ""   , 100, lVlrObr  } )
    //07
    aAdd( aParParamBox 	,{	1, "Valor Total L/C Revisão " + AllTrim( F10ProxRev( P57->P57_REVLC ) ), nNovoVlr , GetSX3Cache( "P57_AMOUNT","X3_PICTURE" ), ""     , "", ".F.", 100, .F.     } )
    //08
    aAdd( aParParamBox 	,{	1, "Nova Revisão"                            , F10ProxRev( P57->P57_REVLC ), GetSX3Cache( "P57_REVLC" ,"X3_PICTURE" ), ""        , "", ".F.", 040, .F.     } )

    if  ParamBox(	aParParamBox													        ,;//01 - < aParametros > - Vetor com as configurações
                    "Revisão Carta de Crédito" 										        ,;//02 - < cTitle >      - Título da janela
                    @aRetParamBox													        ,;//03 - < aRet >        - Vetor passado por referencia
                    { || F12VldOk( lVlrObr ) }   									        ,;//04 - < bOk >         - Validação do botão Ok
                                                                                            ,;//05 - < aButtons >
                    .T.																        ,;//06 - < lCentered >
                                                                                            ,;//07 - < nPosX >
                                                                                            ,;//08 - < nPosY >
                                                                                            ,;//09 - < oDlgWizard >
                                                                                            ,;//10 - < cLoad >
                    .F.																        ,;//11 - < lCanSave >
                    .F.	 															         ;//12 - < lUserSave >
                )

        if MsgYesNo( cMsgYN ,"Atenção")
            dNewVencto  := aRetParamBox[5]
            nValorAdic  := aRetParamBox[6]
            cNewRevisa  := aRetParamBox[8]

            nRecAtu     := P57->( recno() )

            FWMsgRun(,{ || aRes := F12Renova( nRecAtu, dNewVencto, nValorAdic, cNewRevisa ) }    ,"Processando Revisão da L/C", "Aguarde...")

            If aRes[1]
                P57->( dbGoTo( aRes[3] ) )
                MsgInfo( "Revisão " + AllTrim(cNewRevisa) + " gerada. A revisão " + AllTrim(P57->P57_REVLC) + " é a ativa da carta " + AllTrim(P57->P57_NUMLC) + ".", "Carta de Crédito" )
            Else
                P57->( dbGoTo( nRecAtu ) )
                F10Help( aRes[2], "" )
            EndIf

        Endif

    Endif

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} F12VldOk
            Validação do OK da renovação: novo vencimento obrigatório e não
            anterior à emissão (31C) nem ao último embarque (44C, 26/10);
            reforço obrigatório quando não há saldo.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      lVlrObr, logical, reforço obrigatório
@return     logical, .T. se válido
/*/
//-------------------------------------------------------------------
Static Function F12VldOk( lVlrObr )
    Local lRet      := .T.

    If Empty( MV_PAR05 )
        F10Help("Informe o novo vencimento (31D).", "")
        lRet        := .F.
    ElseIf !Empty( P57->P57_DTISSU ) .And. MV_PAR05 < P57->P57_DTISSU
        F10Help("O novo vencimento (31D) não pode ser anterior à emissão (31C) " + DToC(P57->P57_DTISSU) + ".", "")
        lRet        := .F.
    ElseIf !Empty( P57->P57_DTSHIP ) .And. MV_PAR05 < P57->P57_DTSHIP
        F10Help("O novo vencimento (31D) não pode ser anterior ao último embarque (44C) " + DToC(P57->P57_DTSHIP) + ".", "")
        lRet        := .F.
    ElseIf MV_PAR06 < 0
        F10Help("O valor adicional/reforço não pode ser negativo.", "")
        lRet        := .F.
    ElseIf lVlrObr .And. MV_PAR06 <= 0
        F10Help("Esta carta não tem saldo disponível.", "Informe um valor adicional/reforço maior que zero.")
        lRet        := .F.
    EndIf

Return lRet
//------------------------------------------------------------------
/*/{Protheus.doc} F12Renova
            Renovação numa transação só: cria a revisão nova (RevLC), bloqueia a
            anterior (P57_BLOQRV = "S"), recalcula os saldos da nova (regra P-25
            na biblioteca) e grava o rastro.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      nRecAtu, numeric, RecNo da revisão atual
@param      dNewVencto, date, novo 31D
@param      nValorAdic, numeric, reforço
@param      cNewRevisa, character, nova revisão
@return     array, {lOk, cMsg, nRecNovo}
/*/
//-------------------------------------------------------------------
Static Function F12Renova( nRecAtu, dNewVencto, nValorAdic, cNewRevisa )
    Local cMsg      := ""
    Local cRevAnt   := ""
    Local lOk       := .T.
    Local nRecNew   := 0

    Begin Transaction

        P57->( dbGoTo( nRecAtu ) )
        If !RecLock( "P57", .F. )
            lOk     := .F.
            cMsg    := "A carta está em uso por outro usuário. Tente novamente."
        ElseIf !Empty( P57->P57_BLOQRV )
            lOk     := .F.
            cMsg    := "Esta revisão já foi renovada por outro usuário."
        EndIf

        If lOk
            cRevAnt := P57->P57_REVLC
            nRecNew := RevLC( dNewVencto, nValorAdic, cNewRevisa )

            P57->( dbGoTo( nRecAtu ) )
            If RecLock( "P57", .F. )
                P57->P57_BLOQRV := "S"
                P57->( msUnLock() )
            Else
                lOk  := .F.
                cMsg := "Não foi possível bloquear a revisão anterior."
            EndIf
        EndIf

        If lOk
            P57->( dbGoTo( nRecNew ) )
            lOk     := U_F0122216( "RECALC", P57->P57_ID_LC )
            If lOk
                U_F0122216( "RASTRO", "E", "Renovação: revisão " + AllTrim(cRevAnt) + " para " + AllTrim(cNewRevisa) +;
                            " - reforço " + F10Vlr(nValorAdic) + " - novo 31D " + DToC(dNewVencto), P57->P57_ID_LC )   // E = Renovar carta
            Else
                cMsg := "Não foi possível calcular os saldos da nova revisão."
            EndIf
        EndIf

        If !lOk
            DisarmTransaction()
        EndIf

        // dentro da transação o MsUnlock só libera no End Transaction
        P57->( dbGoTo( nRecAtu ) )
        P57->( msUnLock() )

    End Transaction

Return { lOk, cMsg, nRecNew }
//------------------------------------------------------------------
/*/{Protheus.doc} F0122213
            EIC08-ID01222-Carta de Crédito
            Validação do valor adicional da revisão (ParamBox): soma ao valor total

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
@history    19/10/2026; Joni; Variável do valor total renomeada (nNovoVlr, numérica).
/*/
//-------------------------------------------------------------------
User Function F0122213()
    Local lRet      as logical

    lRet            := .T.

    if Positivo(MV_PAR06)
        nNovoVlr        := P57->P57_AMOUNT + MV_PAR06
        MV_PAR07        := nNovoVlr
    Else
        //valor negativo
        lRet        := .F.
    Endif

Return(lRet)
//------------------------------------------------------------------
/*/{Protheus.doc} RevLC
            EIC08-ID01222-Carta de Crédito
            Revisão da Carta de Crédito [Execução da Cópia]
            Copia a revisão posicionada com novo ID, vencimento, valor e revisão.
            Os 4 saldos e o bloqueio NÃO são copiados (recalculados em seguida).

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       Static function
@history    19/10/2026; Joni; Não copia saldos/bloqueio; devolve o RecNo da nova revisão.
@return     numeric, RecNo da nova revisão
/*/
//-------------------------------------------------------------------
Static Function RevLC(  dNewVencto  as date         ,;
                        nValorAdic  as numeric      ,;
                        cNewRevisa  as character     ;
                        )
    Local aCampos       as array
    Local aDadosP57     as array
    Local cCampo        as character
    Local cNaoCopia     as character
    Local nI            as numeric
    Local nValorTot     as numeric
    Local xDado

    aCampos             := FWSX3Util():GetAllFields("P57", .F.) // O '.F.' já garante que campos Virtuais (X3_CONTEXT = 'V') sejam ignorados
    aDadosP57           := {}
    nI                  := 0
    cCampo              := ""
    cNaoCopia           := "|P57_SLDDIS|P57_VALVIN|P57_VALNEG|P57_VALLIQ|P57_VALPEN|P57_BLOQRV|"     // 001079: + P57_VALVIN
    nValorTot           := nValorAdic + P57->P57_AMOUNT

    For nI := 1 To Len(aCampos)
        cCampo := AllTrim( aCampos[nI] )

        // FieldGet com FieldPos é mais rápido e seguro que macro substituição
        xDado := P57->( FieldGet( FieldPos( cCampo ) ) )

        If cCampo == "P57_ID_LC"
            aAdd( aDadosP57, { cCampo   ,FWUUIDV4()     } )
        ElseIf cCampo == "P57_DTEXP"
            aAdd( aDadosP57, { cCampo   ,dNewVencto     } )
        ElseIf cCampo == "P57_AMOUNT"
            aAdd( aDadosP57, { cCampo   ,nValorTot      } )
        ElseIf cCampo == "P57_REVLC"
            aAdd( aDadosP57, { cCampo   ,cNewRevisa     } )
        ElseIf cCampo == "P57_SLDDIS"
            aAdd( aDadosP57, { cCampo   ,nValorTot      } )     // provisório; o recálculo acerta
        ElseIf "|" + cCampo + "|" $ cNaoCopia
            Loop
        ElseIf !Empty(xDado) .and. P57->( FieldPos( cCampo ) ) > 0
            aAdd( aDadosP57, { cCampo, xDado } )
        EndIf
    Next

    RecLock( "P57", .T. )
        For nI := 1 to Len(aDadosP57)
            P57->( FieldPut( FieldPos( aDadosP57[nI, 1] ), aDadosP57[nI, 2] ) )
        Next
    P57->( msUnLock() )

Return P57->( RecNo() )
//-------------------------------------------------------------------
/*/{Protheus.doc} F0122214
            Cockpit L/C: carta, 4 saldos, datas 31D/44C, PAs vinculados e
            associações (desembaraço). Botão para ver o embarque/desembaraço.

@type       User function
@author     Alexandre Caetano
@since      12/10/2026
@version    12.1.2510
@history    19/10/2026; Joni; Cockpit feito (antes só um MsgAlert de teste). O embarque abre pela
            visualização da capa (AxVisual da SW6): o DI500Manut só funciona dentro do DI500Main
            (eicdi500.prw:124-230 monta dezenas de Private e works) e nenhum fonte padrão o chama de fora.
/*/
//-------------------------------------------------------------------
User Function F0122214()
    Local aCmpPA        as array
    Local aCmpAs        as array
    Local aColPA        as array
    Local aColAs        as array
    Local aTit          as array
    Local aTxt          as array
    Local aSays         as array
    Local aSize         as array
    Local cAliPA        as character
    Local cAliAs        as character
    Local nI            as numeric
    Local oTabPA        as object
    Local oTabAs        as object
    Local oDlgCk        as object
    Local oLayer        as object
    Local oPnlA         as object
    Local oPnlB         as object
    Local oPnlC         as object
    Local oPnlD         as object
    Local oBrwP         as object
    Local oBrwA         as object
    Local oBtn1         as object
    Local oBtn2         as object
    Local oBtn3         as object
    Local nPctTopo      as numeric

    If !U_F0122216("TEMDIC")
        F10Help("Dicionário da carta de crédito (P57/P58) não encontrado.", "Aplique a versão do dicionário do projeto EIC08.")
        Return(Nil)
    EndIf

    aSize               := FWGetDialogSize( oMainWnd )
    aTxt                := {"", "", "", "", "", ""}
    aSays               := {}
    cAliPA              := GetNextAlias()
    cAliAs              := GetNextAlias()

    aCmpPA              := {}
    aAdd(aCmpPA, F10Cpo("P58_HAWB"   ) )
    aAdd(aCmpPA, F10Cpo("P58_PARCEL" ) )
    aAdd(aCmpPA, F10Cpo("P58_PREFIX" ) )
    aAdd(aCmpPA, F10Cpo("P58_NUMDUP" ) )
    aAdd(aCmpPA, F10Cpo("P58_TIPTIT" ) )
    aAdd(aCmpPA, F10Cpo("P58_PGTANT" ) )
    aAdd(aCmpPA, F10Cpo("P58_PGTA_D" ) )
    aAdd(aCmpPA, { "VLR_PEND"   ,"N" ,16 ,2 } )
    aAdd(aCmpPA, { "REV_VINC"   ,"C" ,3  ,0 } )
    aAdd(aCmpPA, F10Cpo("P58_RECSWB" ) )
    aAdd(aCmpPA, { "RECP58"     ,"N" ,10 ,0 } )

    aCmpAs              := {}
    aAdd(aCmpAs, F10Cpo("P58_HAWB"   ) )
    aAdd(aCmpAs, F10Cpo("P58_PARCEL" ) )
    aAdd(aCmpAs, F10Cpo("P58_HAWB_D" ) )
    aAdd(aCmpAs, F10Cpo("P58_INVO_D" ) )
    aAdd(aCmpAs, F10Cpo("P58_PARC_D" ) )
    aAdd(aCmpAs, F10Cpo("P58_PGTA_D" ) )
    aAdd(aCmpAs, { "OBS_ASS"    ,"C" ,40 ,0 } )
    aAdd(aCmpAs, F10Cpo("P58_RECS_D" ) )

    aTit                := { {"VLR_PEND", "Valor Pend.", "@E 999,999,999.99"},;
                             {"REV_VINC", "Revisão LC"          , "@!"                    },;
                             {"OBS_ASS" , "Observação"          , "@!"                    } }

    oTabPA              := FWTemporaryTable():New( cAliPA )
    oTabPA:SetFields( aCmpPA )
    oTabPA:AddIndex( "INDEX1", { "P58_HAWB" } )
    oTabPA:Create()

    oTabAs              := FWTemporaryTable():New( cAliAs )
    oTabAs:SetFields( aCmpAs )
    oTabAs:AddIndex( "INDEX1", { "P58_HAWB_D" } )
    oTabAs:Create()

    FWMsgRun(,{ || F14Carga( cAliPA, cAliAs ) }, "Carregando o Cockpit da L/C", "Aguarde...")
    F11Cabec( aTxt )

    oDlgCk              := TDialog():New( aSize[1] + 020, aSize[2] + 020, aSize[3] - 060, aSize[4] - 040,;
                                          "Cockpit L/C - " + AllTrim(P57->P57_NUMLC), Nil, DS_MODALFRAME, , , , , , , .T. )

    oLayer              := FwLayer():New()
    oLayer:init( oDlgCk, .F. )

    // 15/11/2026: cabeçalho pelo conteúdo (5 linhas da carta / 3 botões); as duas grades dividem o resto
    nPctTopo            := F10Topo( ( aSize[3] - 060 ) - ( aSize[1] + 020 ), 054, 024 )
    oLayer:addLine(    "HEADER" ,nPctTopo ,.F. )
    oLayer:addCollumn( "DADOS"  ,070 ,.T. ,"HEADER" )
    oLayer:addCollumn( "ACOES"  ,030 ,.T. ,"HEADER" )
    oLayer:addWindow(  "DADOS"  ,"WIN1" ,"Carta de Crédito" ,100 ,.F. ,.T. ,{||} ,"HEADER" ,Nil )
    oLayer:addWindow(  "ACOES"  ,"WIN2" ,"Ações"            ,100 ,.F. ,.T. ,{||} ,"HEADER" ,Nil )

    oPnlA               := oLayer:getWinPanel( "DADOS" ,"WIN1" ,"HEADER" )
    aAdd( aSays, TSay():New(002, 002, {|| aTxt[1]} ,oPnlA ,"" , , , , , .T., , , 450, 10, , , , , , .T., , ) )
    aAdd( aSays, TSay():New(012, 002, {|| aTxt[2]} ,oPnlA ,"" , , , , , .T., , , 450, 10, , , , , , .T., , ) )
    aAdd( aSays, TSay():New(022, 002, {|| aTxt[3]} ,oPnlA ,"" , , , , , .T., , , 450, 10, , , , , , .T., , ) )
    aAdd( aSays, TSay():New(032, 002, {|| aTxt[4]} ,oPnlA ,"" , , , , , .T., , , 450, 10, , , , , , .T., , ) )
    aAdd( aSays, TSay():New(042, 002, {|| aTxt[5]} ,oPnlA ,"" , , , , , .T., , , 450, 10, , , , , , .T., , ) )

    oPnlB               := oLayer:getWinPanel( "ACOES" ,"WIN2" ,"HEADER" )
    oBtn1               := TButton():New( 002 ,002 ,"Visualizar embarque" ,oPnlB ,{|| F14VerEmb( cAliAs ) } ,80 ,10 ,,,.F.,.T.,.F.,,.F.,,,.F. )
    oBtn1:cToolTip      := "Abre o processo de embarque/desembaraço da associação posicionada (somente visualização)"
    oBtn2               := TButton():New( 016 ,002 ,"Recalcular saldos"   ,oPnlB ,{|| F14Recalc( cAliPA, cAliAs, oBrwP, oBrwA, aTxt, aSays ) } ,80 ,10 ,,,.F.,.T.,.F.,,.F.,,,.F. )
    oBtn2:cToolTip      := "Confere os vínculos com o câmbio (estornos) e recalcula os 4 saldos"
    oBtn3               := TButton():New( 030 ,002 ,"Fechar"              ,oPnlB ,{|| oDlgCk:End() } ,80 ,10 ,,,.F.,.T.,.F.,,.F.,,,.F. )

    oLayer:addLine(    "LINPA"  ,Int( ( 100 - nPctTopo ) / 2 ) ,.F. )
    oLayer:addCollumn( "COLPA"  ,100 ,.T. ,"LINPA" )
    oLayer:addWindow(  "COLPA"  ,"WIN3" ,"PR vinculadas" ,100 ,.F. ,.T. ,{||} ,"LINPA" ,Nil )
    oPnlC               := oLayer:getWinPanel( "COLPA" ,"WIN3" ,"LINPA" )

    oLayer:addLine(    "LINAS"  ,100 - nPctTopo - Int( ( 100 - nPctTopo ) / 2 ) ,.F. )
    oLayer:addCollumn( "COLAS"  ,100 ,.T. ,"LINAS" )
    oLayer:addWindow(  "COLAS"  ,"WIN4" ,"Associações PA x Invoice (desembaraço)" ,100 ,.F. ,.T. ,{||} ,"LINAS" ,Nil )
    oPnlD               := oLayer:getWinPanel( "COLAS" ,"WIN4" ,"LINAS" )

    aColPA              := fCriaCols( aCmpPA ,"|P58_RECSWB|RECP58|" ,cAliPA ,aTit ,F10Larg() )
    aColAs              := fCriaCols( aCmpAs ,"|P58_RECS_D|" ,cAliAs ,aTit ,F10Larg() )

    oBrwP               := FWBrowse():New()
    oBrwP:SetDataTable( .T. )
    oBrwP:SetAlias( cAliPA )
    oBrwP:SetOwner( oPnlC )
    oBrwP:SetColumns( aColPA )
    oBrwP:DisableFilter()
    oBrwP:DisableReport()
    oBrwP:Activate()

    oBrwA               := FWBrowse():New()
    oBrwA:SetDataTable( .T. )
    oBrwA:SetAlias( cAliAs )
    oBrwA:SetOwner( oPnlD )
    oBrwA:SetColumns( aColAs )
    oBrwA:SetDoubleClick( {|| F14VerEmb( cAliAs ) } )
    oBrwA:DisableFilter()
    oBrwA:DisableReport()
    oBrwA:Activate()

    oDlgCk:Activate()

    For nI := 1 To Len(aSays)
        aSays[nI]       := Nil
    Next nI

    If Select( cAliPA ) > 0
        (cAliPA)->( DbCloseArea() )
    EndIf
    oTabPA:Delete()

    If Select( cAliAs ) > 0
        (cAliAs)->( DbCloseArea() )
    EndIf
    oTabAs:Delete()

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F14Carga
            Carrega as temporárias do Cockpit (PAs e associações).
@author     Joni
@since      19/10/2026
@type       Static Function
@param      cAliPA, character, temporária dos PAs
@param      cAliAs, character, temporária das associações
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F14Carga( cAliPA, cAliAs )
    Local aLin          as array
    Local nI            as numeric

    PAVinc( cAliPA )

    F10Zap( cAliAs )
    aLin                := U_F0122216("LINHAS", P57->P57_ID_LC)
    For nI := 1 To Len(aLin)
        If aLin[nI][17] > 0      // P58_RECS_D
            RecLock( cAliAs, .T. )
                (cAliAs)->P58_HAWB      := aLin[nI][3]
                (cAliAs)->P58_PARCEL    := aLin[nI][7]
                (cAliAs)->P58_HAWB_D    := aLin[nI][12]
                (cAliAs)->P58_INVO_D    := aLin[nI][14]
                (cAliAs)->P58_PARC_D    := aLin[nI][16]
                (cAliAs)->P58_PGTA_D    := aLin[nI][18]
                (cAliAs)->P58_RECS_D    := aLin[nI][17]
                (cAliAs)->OBS_ASS       := IIf( aLin[nI][18] == 0 .And. aLin[nI][11] == 0, "Anterior ao vínculo (fora da carta)", "" )
            (cAliAs)->( MsUnlock() )
        EndIf
    Next nI
    (cAliAs)->( DbGoTop() )

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F14Recalc
            Botão "Recalcular saldos" do Cockpit: concilia a carta com o câmbio
            e recalcula os 4 saldos; recarrega a tela.
@author     Joni
@since      19/10/2026
@type       Static Function
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F14Recalc( cAliPA, cAliAs, oBrwP, oBrwA, aTxt, aSays )
    Local nQtd          as numeric
    Local nI            as numeric

    nQtd                := 0

    FWMsgRun(,{ || nQtd := U_F0122216("SINCLC", P57->P57_ID_LC) }, "Conferindo vínculos e recalculando saldos", "Aguarde...")

    F14Carga( cAliPA, cAliAs )
    F11Cabec( aTxt )
    For nI := 1 To Len(aSays)
        aSays[nI]:Refresh()
    Next nI
    oBrwP:UpdateBrowse()
    oBrwP:GoTop()
    oBrwA:UpdateBrowse()
    oBrwA:GoTop()

    MsgInfo( "Saldos recalculados. Correções de vínculo: " + cValToChar(nQtd) + ".", "Cockpit L/C" )

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F14VerEmb
            Abre o processo de embarque/desembaraço (SW6) da associação
            posicionada, somente visualização.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      cAliAs, character, temporária das associações
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F14VerEmb( cAliAs )
    Local aAreaSW6      := SW6->( GetArea() )
    Local cHawb         := ""

    If (cAliAs)->( EoF() ) .Or. Empty( (cAliAs)->P58_HAWB_D )
        F10Help("Nenhuma associação posicionada.", "Posicione numa associação PA x Invoice.")
        Return(Nil)
    EndIf

    cHawb               := PadR( AllTrim( (cAliAs)->P58_HAWB_D ), TamSX3("W6_HAWB")[1] )

    SW6->( DbSetOrder(1) )      // W6_FILIAL+W6_HAWB
    If SW6->( DbSeek( xFilial("SW6") + cHawb ) )
        // 26/10: tela padrao do embarque (como a manutencao EICDI501); se falhar, a capa por AxVisual
        If !F14Embarq( SW6->( RecNo() ), cHawb )
            F14AxVis( SW6->( RecNo() ), cHawb )
        EndIf
    Else
        F10Help("Processo " + AllTrim(cHawb) + " não encontrado no embarque/desembaraço (SW6).", "")
    EndIf

    RestArea( aAreaSW6 )

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F14Embarq
            Abre o processo na manutenção padrão do embarque (DI500Manut),
            opção Visualizar, com as Ações Relacionadas do padrão (Invoices etc.).
            O DI500Manut depende das Private que o DI500Main cria antes do browse
            (eicdi500.prw:124-300, 12.1.2510); elas são criadas aqui do mesmo jeito,
            sem o browse. Mesmo caminho do CAOTRA01 (Tracking do Câmbio da CAOA).
@author     Joni
@since      26/10/2026
@type       Static Function
@param      nRecSW6, numeric, RecNo da SW6
@param      cHawb, character, processo
@return     logical, .F. se a tela padrão não pôde ser aberta
/*/
//-------------------------------------------------------------------
Static Function F14Embarq( nRecSW6, cHawb )
    Local bErro         := Nil
    Local bErroAnt      := Nil
    Local cErro         := ""
    Local cFunAntEmb       := FunName()
    Local lRet          := .T.

    // erro em qualquer ponto (inclusive na preparacao abaixo) volta para a capa por AxVisual
    bErro               := {|oErr| cErro := oErr:Description + CRLF + oErr:ErrorStack, Break(oErr) }
    bErroAnt            := ErrorBlock( bErro )

    Begin Sequence

    // DI500Main (eicdi500.prw:47-50 e 136-213)
    Private cCadastro   := "Embarques"
    Private cTitulo     := "Fechamento do Embarque"
    Private MOpcao      := "1"          // FECHTO_EMBARQUE
    Private _Declaracao := .F.
    Private aEmbarques  := Nil
    Private cAvStaticCall := "EICDI501" // origem do MenuDef do padrão (AvMnuFnc)
    Private lSchedule   := .F.
    Private aCabAuto    := Nil
    Private aCabItem    := Nil
    Private lDespAuto   := .F.
    Private nOpcAuto    := Nil
    Private cMoeDolar   := BuscaDolar()
    Private lFinanceiro := EasyGParam("MV_EASYFIN",,"N") == "S"
    Private aDelFile    := {}, aTabelas := {}, aTabHouse := {}
    Private lAntDumpBaseICMS := GetNewPar("MV_ANDUBIC",.F.)
    Private lTemAdicao  := EasyGParam("MV_TEM_DI",.F.)
    Private lTemDSI     := GetNewPar("MV_TEM_DSI",.F.)
    Private cMarca      := GetMark(), lInverte := .F.
    Private lFilDa      := EasyGParam("MV_FIL_DA")
    Private nTamReg     := AvSX3("W1_REG",3)
    Private nDecimais   := AvSX3("W9_FOB_TOT",4)
    Private lIntDraw    := EasyGParam("MV_EIC_EDC",,.F.)
    Private lMensDrawback := EasyGParam("MV_MENSDRA",,.T.)
    Private cAntImp     := EasyGParam("MV_ANT_IMP",,"1")
    Private lTem_ECO    := EasyGParam("MV_EIC_ECO",,"N") $ "1SY"   // cSim do Average.ch
    Private cEasy       := EasyGParam("MV_EASY")
    Private lEnvDesp    := EasyGParam("MV_ENVDESP",,.F.)
    Private lExiste_Midia := !( EasyGParam("MV_SOFTWAR",,"N") == "N" )
    Private lGravaFin_EIC := EasyGParam("MV_FIN_EIC",,.F.) .And. !lFinanceiro
    Private cFilED3, cFilED4, cFilED2, cFilSB1 := xFilial("SB1"), cFilSA5 := xFilial("SA5")
    Private cFilSW5     := xFilial("SW5"), cFilED0, cFilEDD
    Private cFilSW8     := xFilial("SW8"), cFilSW9 := xFilial("SW9")
    Private cFilSWB     := xFilial("SWB")
    Private lIn327      := EasyGParam("MV_IN327",,.F.)
    Private lZeraDesPis := EasyGParam("MV_ZDESPIS",,.T.)
    Private lICMSMidiaDupl := EasyGParam("MV_ICMSDUP",,.F.)
    Private lPesoMid    := SA5->(ColumnPos("A5_PESOMID")) > 0 .And. SW7->(ColumnPos("W7_PESOMID")) > 0
    Private lTemRECOF   := .F.
    Private lCposAdto   := EasyGParam("MV_PG_ANT",,.F.)
    Private lDespBaseIcms := .T.
    Private lQbgOperaca := .T.
    Private lTemDI      := lTemAdicao .And. SW6->(ColumnPos("W6_TEM_DI")) > 0
    Private lW2ConaPro  := EasyGParam("MV_AVG0170",,.F.)
    Private lVlUnid     := .T.
    Private lREGIPIW8   := .T.
    Private lAUTPCDI    := DI500AUTPCDI()
    Private lSegInc     := .T.
    Private lExisteSEQ_ADI := .T.
    Private aCores      := {}
    Private lAltInv     := EasyGParam("MV_EIC0002",,.F.)
    Private lCambInicial := .F.
    Private lInvAnt     := .T.
    Private lAvIntFinEIC := AvFlags("AVINT_FINANCEIRO_EIC")
    Private lAvIntDesp  := AvFlags("AVINT_PR_EIC") .Or. AvFlags("AVINT_PRE_EIC")
    Private lEncerraDes := EasyGParam("MV_EIC0007",,.F.)
    Private lPesoBruto  := .T.
    Private lDECapa     := .F.
    Private lEIJIPIPauta := .T.
    Private cWorkName   := ""
    Private lContAdm    := .F.
    Private aPOAdm      := {}
    Private nContPo     := 0
    Private aEnv_PO     := {}
    Private lChangeEmb  := .F.
    Private lValNegativo := .F.
    Private cMoedaFrt   := ""
    Private cMoedaSeg   := ""
    Private lValida     := .T.
    Private aRotina     := FWLoadMenuDef("EICDI500")
    Private lMV_TXSIRAT := EasyGParam("MV_TXSIRAT",,.F.)
    Private _PictPrUn   := AllTrim(X3Picture("W3_PRECO")), _PictQtde := AllTrim(X3Picture("W3_QTDE"))
    Private _PictPO     := AllTrim(X3Picture("W2_PO_NUM"))
    Private lMostMsgNVE := .T.
    Private lEJ9        := ChkFile("EJ9",.F.)
    Private lWB_TP_CON  := .T.
    Private lGeraFrete  := EasyGParam("MV_CAMBFRE",,.F.)
    Private lGeraSeg    := EasyGParam("MV_CAMBSEG",,.F.)
    Private lGeraCom    := EasyGParam("MV_CAMBCOM",,.F.)
    Private aFilters    := {}
    Private aVisions    := {}
    Private lMUserEDC   := FindFunction("EDCMultiUser")
    Private lICMS_Dif   := SWZ->( FieldPos("WZ_ICMSUSP") > 0 .And. FieldPos("WZ_ICMSDIF") > 0 .And. FieldPos("WZ_ICMS_CP") > 0 .And. FieldPos("WZ_ICMS_PD") > 0 ) .And.;
                           SWN->( FieldPos("WN_VICM_PD") > 0 .And. FieldPos("WN_VICMDIF") > 0 .And. FieldPos("WN_VICM_CP") > 0 ) .And.;
                           SW8->( FieldPos("W8_VICMDIF") ) > 0 .And. SW8->( FieldPos("W8_VICM_CP") ) > 0 .And. SW8->( FieldPos("W8_VLICMDV") ) > 0
    Private lICMS_Dif2  := SWZ->( FieldPos("WZ_PCREPRE") ) > 0 .And. SWN->( FieldPos("WN_PICM_PD") > 0 .And. FieldPos("WN_PICMDIF") > 0 .And. FieldPos("WN_PICM_CP") > 0 .And. FieldPos("WN_PLIM_CP") > 0 ) .And.;
                           SW8->( FieldPos("W8_PICMDIF") ) > 0 .And. SW8->( FieldPos("W8_PICM_CP") ) > 0 .And. SW8->( FieldPos("W8_PCREPRE") ) > 0 .And. SW8->( FieldPos("W8_ICMS_PD") ) > 0
    Private nVal_Dif    := 0, nVal_CP := 0, nVal_ICM := 0
    Private lCposNFDesp := SWD->(FieldPos("WD_B1_COD")) # 0 .And. SWD->(FieldPos("WD_DOC")) # 0 .And. SWD->(FieldPos("WD_SERIE")) # 0 .And.;
                           SWD->(FieldPos("WD_ESPECIE")) # 0 .And. SWD->(FieldPos("WD_EMISSAO")) # 0 .And. SWD->(FieldPos("WD_B1_QTDE")) # 0 .And.;
                           SWD->(FieldPos("WD_TIPONFD")) # 0
    Private cCodRatPeso := "10/13"
    Private lCpsICMSPt  := SB1->(FieldPos("B1_VLR_ICM")) # 0 .And. SWZ->(FieldPos("WZ_TPPICMS")) # 0 .And. SW8->(FieldPos("W8_VLICMDV")) # 0 .And. EIJ->(FieldPos("EIJ_VLICMD")) # 0
    Private cMV_CALCICM := EasyGParam("MV_CALCICM",,"0")
    Private lAtuTabSisc := .F.
    Private lCposNVEPLI := EIM->(FieldPos("EIM_FASE")) # 0 .And. SW5->(FieldPos("W5_NVE")) # 0
    Private lCposCofMj  := SYD->(FieldPos("YD_MAJ_COF")) > 0 .And. SYT->(FieldPos("YT_MJCOF")) > 0 .And. SWN->(FieldPos("WN_VLCOFM")) > 0 .And.;
                           SWN->(FieldPos("WN_ALCOFM")) > 0 .And. SWZ->(FieldPos("WZ_TPCMCOF")) > 0 .And. SWZ->(FieldPos("WZ_ALCOFM")) > 0 .And.;
                           EIJ->(FieldPos("EIJ_ALCOFM")) > 0 .And. SW8->(FieldPos("W8_VLCOFM")) > 0 .And. EI2->(FieldPos("EI2_VLCOFM")) > 0
    Private lCposPisMj  := SYD->(FieldPos("YD_MAJ_PIS")) > 0 .And. SYT->(FieldPos("YT_MJPIS")) > 0 .And. SWN->(FieldPos("WN_VLPISM")) > 0 .And.;
                           SWN->(FieldPos("WN_ALPISM")) > 0 .And. SWZ->(FieldPos("WZ_TPCMPIS")) > 0 .And. SWZ->(FieldPos("WZ_ALPISM")) > 0 .And.;
                           EIJ->(FieldPos("EIJ_ALPISM")) > 0 .And. SW8->(FieldPos("W8_VLPISM")) > 0 .And. EI2->(FieldPos("EI2_VLPISM")) > 0
    Private oBufferUM   := tHashMap():New()
    Private lTop        := .T.
    Private lCriouOK    := .F.
    Private lNoBaixa    := .T.
    Private bExecute    := {|| .T. }
    Private LCAMBIO_EIC := AvFlags("AVINT_CAMBIO_EIC")
    Private __KeepUsrFiles

        If lIntDraw
            cFilED4     := xFilial("ED4")
            cFilED3     := xFilial("ED3")
            cFilED2     := xFilial("ED2")
            cFilED0     := xFilial("ED0")
            cFilEDD     := xFilial("EDD")
            EDD->(DbSetOrder(2))
        EndIf

        SetFunName("EICDI501")
        DI500aEMB()
        E_Init()
        DI500Fil(.T.)
        SW6->(DbSetOrder(1))
        EIJ->(DbSetOrder(1))
        DI500TstCpoPeso()
        __KeepUsrFiles  := AvFlags("EIC_EAI")      // = SaveTempFiles() (Static do eicdi500.prw:18297)

        SW6->(DbGoTo(nRecSW6))
        cCadastro       := "Embarques - Processo " + AllTrim(cHawb) + " (visualização)"
        DI500Manut("SW6", nRecSW6, 2)       // 2 = Visualizar

        DI500Fil(.F.)
        DI500Final()
    Recover
        lRet            := .F.
    End Sequence

    ErrorBlock( bErroAnt )
    SetFunName( cFunAntEmb )

    If !lRet
        FWLogMsg("ERROR", , "EIC08", "F0122210", , "F14Embarq", "EIC08 Visualizar embarque " + AllTrim(cHawb) + ": " + cErro)
        U_F0122216("SPYLOG", "F0122210/F14Embarq", AllTrim(cHawb) + " " + cErro)
        F10Help("Não foi possível abrir a manutenção padrão do embarque " + AllTrim(cHawb) + ".",;
                "Será aberta a capa do processo. Para ver as invoices, use Atualizações > Embarque > Manutenção.")
    EndIf

Return lRet
//-------------------------------------------------------------------
/*/{Protheus.doc} F14AxVis
            Visualização da capa do processo (SW6) isolada do menu de quem chamou.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      nRecSW6, numeric, RecNo da SW6
@param      cHawb, character, processo
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F14AxVis( nRecSW6, cHawb )
    Private cCadastro   := "Embarque/Desembaraço - Processo " + AllTrim(cHawb) + " (visualização)"

    // aRotina vem do browse da carta (MenuDef); a posição 2 é Visualizar
    AxVisual( "SW6", nRecSW6, 2 )

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F0122215
            Vínculo do PA com a carta pela liquidação do câmbio. Chamado pelo PE
            EICAP100 (APOS_GRAVA) para cada parcela tipo F liquidada com a Carta
            L/C informada (WB_XLC) e sem carta. Vincula direto à carta informada
            (validada no campo pelo F3/X3_VALID) e avisa o resultado; se não der,
            a biblioteca limpa o campo e a mensagem diz o motivo.

@type       User function
@author     Alexandre Caetano
@since      12/10/2026
@version    12.1.2510
@param      nRecSWB, numeric, RecNo da parcela tipo F (PA)
@return     logical, .T. se vinculou
@history    19/10/2026; Joni; Recebe o PA por parâmetro (sem a Private cAliasVN); tela de escolha da
            carta; gravação pela biblioteca (transação, saldos, rastro).
@history    28/10/2026; Joni; CAOA (rodada 4): a carta vem do campo Carta L/C da parcela (F3 + validação);
            sai a tela de escolha (F15Carga/F15Mark) e o vínculo é automático.
/*/
//-------------------------------------------------------------------
User Function F0122215( nRecSWB )
    Local aRes          as array
    Local lRet          as logical

    Default nRecSWB     := 0

    lRet                := .F.
    aRes                := {0, ""}

    If nRecSWB <= 0 .Or. !U_F0122216("TEMDIC")
        Return(lRet)
    EndIf

    FWMsgRun(,{ || aRes := U_F0122216("VINCXLC", nRecSWB) }, "Vinculando o adiantamento à Carta de Crédito", "Aguarde...")

    If aRes[1] == 1
        MsgInfo( aRes[2], "Carta de Crédito" )
        lRet            := .T.
    ElseIf aRes[1] == 2
        F10Help( aRes[2], "" )
    EndIf

Return(lRet)
//-------------------------------------------------------------------
/*/{Protheus.doc} FMarkOne
            Marca o registro corrente do browser (valida o saldo disponível).

@type       Static function
@author     Alexandre Caetano
@since      12/10/2026
@version    12.1.2510
@history    19/10/2026; Joni; Corrigido: VldSldP57 devolve lógico (era usado como array) e recebe
            o total marcado e o saldo real; total marcado em array (referência).
/*/
//-------------------------------------------------------------------
Static Function FMarkOne( cAliasVN, oBrwVN, aMark, nSaldo )

    If (cAliasVN)->( EoF() )
        Return Nil
    EndIf

    RecLock(cAliasVN, .F.)
        If Empty((cAliasVN)->WB__XOK)

            //Valida se existe saldo disponível na L/C para vincular o Adiantamento selecionado
            If VldSldP57( aMark[1], (cAliasVN)->VLR_LIVRE, nSaldo, .T. )
                aMark[1]                := aMark[1] + (cAliasVN)->VLR_LIVRE
                (cAliasVN)->WB__XOK     := __cMarca
            Endif

        Else
            aMark[1]                    := aMark[1] - (cAliasVN)->VLR_LIVRE
            (cAliasVN)->WB__XOK         := "  "
        EndIf
    (cAliasVN)->(MsUnLock())

    // So a linha marcada: o Refresh() redesenhava a grade a partir dela e as linhas de cima sumiam (CAOA, 11/11)
    oBrwVN:LineRefresh()

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} FMarkAll
            Marca todos (até onde o saldo da carta alcança); se todos já estão
            marcados, desmarca todos.

@type       Static function
@author     Alexandre Caetano
@since      12/10/2026
@version    12.1.2510
@history    19/10/2026; Joni; Corrigido: Exit antes do MsUnLock, mistura de aliases e uso do
            retorno lógico como array; avisa quantos ficaram de fora por saldo.
/*/
//-------------------------------------------------------------------
Static Function FMarkAll( cAliasVN, oBrwVN, aMark, nSaldo )
    Local lHaDesm       as logical
    Local nPulou        as numeric

    lHaDesm             := .F.
    nPulou              := 0

    (cAliasVN)->( DbGoTop() )
    While !(cAliasVN)->( Eof() )
        If Empty( (cAliasVN)->WB__XOK ) .And. (cAliasVN)->RECPWB > 0
            lHaDesm     := .T.
            Exit
        EndIf
        (cAliasVN)->( DbSkip() )
    EndDo

    (cAliasVN)->( DbGoTop() )
    While !(cAliasVN)->( Eof() )
        RecLock(cAliasVN, .F.)
            If lHaDesm
                If Empty( (cAliasVN)->WB__XOK )
                    If VldSldP57( aMark[1], (cAliasVN)->VLR_LIVRE, nSaldo, .F. )
                        aMark[1]            := aMark[1] + (cAliasVN)->VLR_LIVRE
                        (cAliasVN)->WB__XOK := __cMarca
                    Else
                        nPulou++
                    EndIf
                EndIf
            Else
                (cAliasVN)->WB__XOK := "  "
            EndIf
        (cAliasVN)->(MsUnLock())
        (cAliasVN)->( DbSkip() )
    EndDo

    If !lHaDesm
        aMark[1]        := 0
    EndIf

    // Grade inteira a partir do topo (Refresh() sem parametro redesenha a partir do registro atual)
    (cAliasVN)->( DbGoTop() )
    oBrwVN:Refresh( .T. )

    If nPulou > 0
        MsgAlert( cValToChar(nPulou) + " PR não foi(ram) marcada(s): o saldo disponível da carta não alcança.", "Atenção" )
    EndIf

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} VldSldP57
            Valida se é possível realizar a vinculaçao do Adiantamento na L/C
            Saldo Disponível não pode ficar menor que zero

@type       Static function
@author     Alexandre Caetano
@since      12/10/2026
@version    12.1.2510
@history    19/10/2026; Joni; Recebe total marcado, valor do PA e saldo real (antes lia P57_SLDDIS de teste).
@return     logical, .T. se cabe no saldo
/*/
//-------------------------------------------------------------------
Static Function VldSldP57( nVlrMark, nValor, nSaldo, lMsg )
    Local lRet      as logical
    Local cTxtErr   as character

    lRet            := .T.

    if Round( nVlrMark + nValor, 2 ) > Round( nSaldo, 2 )
        lRet        := .F.

        If lMsg
            cTxtErr :=  "Saldo disponível: " + F10Vlr( nSaldo - nVlrMark ) + CRLF +;
                        "Valor da PR: " + F10Vlr( nValor )

            F10Help( "Esta Carta de Crédito não possui saldo disponível para esta vinculação." + CRLF + CRLF + cTxtErr, "" )
        EndIf
    Endif

Return(lRet)
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Cpo
            Estrutura de campo para a FWTemporaryTable a partir do SX3.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      cCampo, character, campo
@return     array, {cCampo, cTipo, nTam, nDec}
/*/
//-------------------------------------------------------------------
Static Function F10Cpo( cCampo )
    Local aTam      := TamSX3( cCampo )
Return { cCampo, aTam[3], aTam[1], aTam[2] }
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Zap
            Apaga todos os registros de uma temporária.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      cAlias, character, alias
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F10Zap( cAlias )
    (cAlias)->( DbGoTop() )
    While !(cAlias)->( EoF() )
        RecLock( cAlias, .F. )
            (cAlias)->( DbDelete() )
        (cAlias)->( MsUnlock() )
        (cAlias)->( DbSkip() )
    EndDo
Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Vlr
            Valor formatado para mensagens.
@author     Joni
@since      19/10/2026
@type       Static Function
@param      nValor, numeric, valor
@return     character, valor formatado
/*/
//-------------------------------------------------------------------
Static Function F10Vlr( nValor )
Return AllTrim( Transform( nValor, "@E 999,999,999,999.99" ) )
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Help
            Help no padrão CAOA (problema + solução).
@author     Joni
@since      19/10/2026
@type       Static Function
@param      cMsg, character, problema
@param      cSol, character, solução
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F10Help( cMsg, cSol )
    Default cSol    := ""
    Help( NIL, NIL, "F0122210", NIL, cMsg, 1, 0, NIL, NIL, NIL, NIL, .F., { cSol } )
Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Erro
            Erro das validações do MVC (valid de campo, TudoOk e abertura da tela):
            a mensagem vai ao modelo (oModel:SetErrorMessage) e o MVC mostra um
            aviso só. Com Help() dentro do valid saíam dois avisos: o Help e o
            "Valor inválido" do próprio MVC (retorno da CAOA, 13/11/2026). Sem
            modelo ativo, cai no Help.
@author     Joni
@since      13/11/2026
@type       Static Function
@param      cMsg, character, problema
@param      cSol, character, solução
@param      cCampo, character, campo (vazio na confirmação/abertura)
@param      oModel, object, modelo (opcional; padrão FWModelActive())
@return     logical, sempre .F.
/*/
//-------------------------------------------------------------------
Static Function F10Erro( cMsg, cSol, cCampo, oModel )
    Default cSol    := ""
    Default cCampo  := ""
    Default oModel  := FWModelActive()

    If ValType( oModel ) == "O"
        oModel:SetErrorMessage( "P57MASTER", cCampo, "P57MASTER", cCampo, "F0122210", cMsg, cSol )
    Else
        F10Help( cMsg, cSol )
    EndIf

Return .F.
//-------------------------------------------------------------------
/*/{Protheus.doc} F10Fim
            A carta posicionada na P57 está encerrada (P57_FIM = "1")? Sem o
            campo no dicionário, nenhuma está (rodada 4, 28/10/2026).
@author     Joni
@since      28/10/2026
@type       Static Function
@return     logical, .T. se encerrada
/*/
//-------------------------------------------------------------------
Static Function F10Fim()
    Local nPos      := P57->( FieldPos("P57_FIM") )
Return ( nPos > 0 .And. !P57->( Eof() ) .And. P57->( FieldGet(nPos) ) == "1" )
//-------------------------------------------------------------------
/*/{Protheus.doc} F10MsgFim
            Mensagem de carta encerrada (P57 posicionada).
@author     Joni
@since      28/10/2026
@type       Static Function
@return     character, mensagem
/*/
//-------------------------------------------------------------------
Static Function F10MsgFim()
Return "A Carta de Crédito " + AllTrim( P57->P57_NUMLC ) + " (revisão " + AllTrim( P57->P57_REVLC ) + ") está encerrada e não pode ser movimentada."
//-------------------------------------------------------------------
/*/{Protheus.doc} F10TitFim
            Título do campo de encerramento, para as mensagens.
@author     Joni
@since      28/10/2026
@type       Static Function
@return     character, título
/*/
//-------------------------------------------------------------------
Static Function F10TitFim()
    Local cTit      := GetSX3Cache( "P57_FIM", "X3_TITULO" )

    cTit            := IIf( ValType( cTit ) == "C", AllTrim( StrTran( cTit, Chr(9), "" ) ), "" )

Return '"' + IIf( Empty( cTit ), "Encerrada", cTit ) + '"'
//-------------------------------------------------------------------
/*/{Protheus.doc} F10SelFil
            Janela de seleção de filiais (chamado 001079), mesma lógica da janela de
            filiais do monitor EIC03 (F0121606, chamado 001050): filiais do grupo
            logado (FWLoadSM0), Marcar Tudo / Desmarcar Tudo, as da mesma empresa
            da filial logada (FWCompany, ex.: 2010) já marcadas.
@author     Joni
@since      17/12/2026
@type       Static Function
@param      cTit, character, título da janela
@return     array, filiais marcadas ({} se cancelou)
/*/
//-------------------------------------------------------------------
Static Function F10SelFil( cTit )
    Local aLst          := F10FilLst()
    Local aRet          := {}
    Local aCols         := {}
    Local oDlg          := Nil
    Local oPnCim        := Nil
    Local oPnBai        := Nil
    Local oPnGrd        := Nil
    Local oBrwF         := Nil
    Local lOk           := .F.
    Local nI            := 0

    Default cTit        := "Filiais"

    DEFINE MSDIALOG oDlg TITLE cTit FROM 0, 0 TO 440, 700 PIXEL

    oPnCim              := TPanel():New(0, 0, "", oDlg, , , , , , 0, 018, .F., .F.)
    oPnCim:Align        := CONTROL_ALIGN_TOP
    oPnBai              := TPanel():New(0, 0, "", oDlg, , , , , , 0, 020, .F., .F.)
    oPnBai:Align        := CONTROL_ALIGN_BOTTOM
    oPnGrd              := TPanel():New(0, 0, "", oDlg, , , , , , 0, 0, .F., .F.)
    oPnGrd:Align        := CONTROL_ALIGN_ALLCLIENT

    TButton():New(003, 004, "Marcar Tudo"   , oPnCim, {|| F10FilMk(aLst, 0, .T.), oBrwF:Refresh(.T.)}, 060, 012, , , .F., .T., .F., , .F., , , .F.)
    TButton():New(003, 070, "Desmarcar Tudo", oPnCim, {|| F10FilMk(aLst, 0, .F.), oBrwF:Refresh(.T.)}, 060, 012, , , .F., .T., .F., , .F., , , .F.)
    TButton():New(004, 220, "Confirmar"     , oPnBai, {|| IIf(F10FilQt(aLst) > 0, (lOk := .T., oDlg:End()), MsgAlert("Marque ao menos uma filial.", "Atenção"))}, 060, 013, , , .F., .T., .F., , .F., , , .F.)
    TButton():New(004, 286, "Cancelar"      , oPnBai, {|| oDlg:End()}, 060, 013, , , .F., .T., .F., , .F., , , .F.)

    oBrwF               := FWBrowse():New()
    oBrwF:SetOwner(oPnGrd)
    oBrwF:SetDataArray()
    oBrwF:SetArray(aLst)
    oBrwF:DisableConfig()
    oBrwF:DisableReport()
    oBrwF:DisableFilter()
    oBrwF:AddMarkColumns( ;
        {|| IIf(aLst[Max(oBrwF:At(), 1)][1], "LBOK", "LBNO")}, ;
        {|| F10FilMk(aLst, oBrwF:At(), !aLst[Max(oBrwF:At(), 1)][1]), oBrwF:LineRefresh()}, ;
        {|| F10FilMk(aLst, 0, F10FilQt(aLst) < Len(aLst)), oBrwF:Refresh(.T.)} )
    F17AddCol( aCols, oBrwF, aLst, "Filial", 2, "C", 12, "@!" )
    F17AddCol( aCols, oBrwF, aLst, "Nome"  , 3, "C", 40, "@!" )
    oBrwF:SetColumns(aCols)
    oBrwF:Activate()

    ACTIVATE MSDIALOG oDlg CENTERED

    If lOk
        For nI := 1 To Len(aLst)
            If aLst[nI][1]
                aAdd(aRet, aLst[nI][2])
            EndIf
        Next nI
    EndIf

Return aRet
//-------------------------------------------------------------------
/*/{Protheus.doc} F10FilLst
            Filiais do grupo logado (FWLoadSM0) em ordem de código; marcadas as da
            mesma empresa da filial logada (FWCompany) e a própria logada.
@author     Joni
@since      17/12/2026
@type       Static Function
@return     array, {lMarcada, cFilial, cNome}
/*/
//-------------------------------------------------------------------
Static Function F10FilLst()
    Local aSM0          := FWLoadSM0()
    Local aLst          := {}
    Local cEmpF         := AllTrim( FWCompany() )
    Local cFilX         := ""
    Local nI            := 0

    For nI := 1 To Len(aSM0)
        If AllTrim(aSM0[nI][1]) <> AllTrim(cEmpAnt)
            Loop
        EndIf
        cFilX           := PadR(aSM0[nI][2], Len(cFilAnt))
        aAdd(aLst, { cFilX == cFilAnt .Or. (!Empty(cEmpF) .And. Left(cFilX, Len(cEmpF)) == cEmpF), cFilX, AllTrim(aSM0[nI][7]) })
    Next nI
    If Len(aLst) == 0
        aAdd(aLst, {.T., cFilAnt, AllTrim(FWFilialName(cEmpAnt, cFilAnt))})
    EndIf
    aSort(aLst, , , {|x, y| x[2] < y[2]})

Return aLst
//-------------------------------------------------------------------
/*/{Protheus.doc} F10FilMk
            Marca/desmarca uma linha de uma lista {lMarca, ...} (nLin = 0: todas).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      aLst, array, lista
@param      nLin, numeric, linha (0 = todas)
@param      lMar, logical, .T. marca
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F10FilMk( aLst, nLin, lMar )
    Local nI            := 0

    For nI := 1 To Len(aLst)
        If nLin == 0 .Or. nLin == nI
            aLst[nI][1] := lMar
        EndIf
    Next nI

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F10FilQt
            Quantidade de linhas marcadas numa lista {lMarca, ...}.
@author     Joni
@since      17/12/2026
@type       Static Function
@param      aLst, array, lista
@return     numeric, quantidade
/*/
//-------------------------------------------------------------------
Static Function F10FilQt( aLst )
    Local nQtd          := 0

    aEval(aLst, {|x| nQtd += IIf(x[1], 1, 0)})

Return nQtd
//-------------------------------------------------------------------
/*/{Protheus.doc} F17AddCol
            Coluna de FWBrowse sobre array (bloco montado aqui para não capturar a
            variável do laço).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      aCols, array, colunas (atualizado)
@param      oBrw, object, browse
@param      aArr, array, dados
@param      cTit, character, título
@param      nPos, numeric, posição no array
@param      cTipo, character, tipo
@param      nTam, numeric, largura
@param      cPict, character, máscara
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17AddCol( aCols, oBrw, aArr, cTit, nPos, cTipo, nTam, cPict )
    Local oCol          := FWBrwColumn():New()

    oCol:SetData( {|| IIf( Len(aArr) == 0, Nil, aArr[Max(oBrw:At(), 1)][nPos] ) } )
    oCol:SetTitle( cTit )
    oCol:SetType( cTipo )
    oCol:SetSize( nTam )
    oCol:SetDecimal( IIf( cTipo == "N", 2, 0 ) )
    oCol:SetPicture( cPict )
    oCol:SetAlign( IIf( cTipo == "N", CONTROL_ALIGN_RIGHT, CONTROL_ALIGN_LEFT ) )
    aAdd( aCols, oCol )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17TemDic
            Dicionário da negociação: carta (P57/P58, TEMDIC da biblioteca) e as
            tabelas novas do chamado 001079 (P59 capa e P63 itens).
@author     Joni
@since      17/12/2026
@type       Static Function
@return     logical, .T. se existe
/*/
//-------------------------------------------------------------------
Static Function F17TemDic()
Return U_F0122216("TEMDIC") .And. AliasInDic("P59") .And. AliasInDic("P63") .And. P59->( FieldPos("P59_NUMNEG") ) > 0 .And. P59->( FieldPos("P59_ID_LC") ) > 0
//-------------------------------------------------------------------
/*/{Protheus.doc} F0122217
            Negociações da Carta de Crédito (chamado 001079, item 3 do projeto lógico):
            janela no modelo da PR Vinculadas: Dados da L/C, Ações da capa (Nova
            Negociação, Liquidar Negociação, Estornar Liquidação, Excluir
            Negociação, Sair), browse das negociações (P59) da carta e, embaixo,
            markbrowse dos itens (P63) da negociação posicionada com Nova Parcela
            e Excluir Parcela.
@history    21/12/2026; Joni; 001079 r4 item 4: botão Excluir Negociação abaixo de Negociações da LC (F17Excl).
@history    22/12/2026; Joni; 001079 r5 (Alexandre 22/12): sai o botão Negociações da LC (os itens vêm para esta
            tela, F17Lista retirada); botões Liquidar Negociação (F17Liq) e Estornar Liquidação (F17EstL) na capa;
            Nova Parcela (F17NovPa) e Excluir Parcela (F17Desv) nos itens; colunas sem o ID único, Contrato na
            posição 2 e Situação (Em aberto/Liquidada) na 3.
@author     Joni
@since      17/12/2026
@version    12.1.2510
@type       User Function
@return     nil
/*/
//-------------------------------------------------------------------
User Function F0122217()
    Local aSize         := {}
    Local aTxt          := {"", "", "", "", "", ""}
    Local aSays         := {}
    Local aStru         := {}
    Local aColunas      := {}
    Local aColIt        := {}
    Local aIt           := {}
    Local aSitTxt       := {""}
    Local cAliasNg      := ""
    Local lAtiva        := .F.
    Local nI            := 0
    Local nPctTopo      := 0
    Local nPctNeg       := 0
    Local oDlgNg        := Nil
    Local oFwLayer      := Nil
    Local oPanel_A      := Nil
    Local oPanel_B      := Nil
    Local oPanel_C      := Nil
    Local oPanel_D      := Nil
    Local oPnBai        := Nil
    Local oPnGrd        := Nil
    Local oButton       := Nil
    Local oSaySit       := Nil
    Local oBrwNg        := Nil
    Local oBrwIt        := Nil
    Local oTabNg        := Nil

    If !F17TemDic()
        F10Help("Dicionário das negociações da carta de crédito (P59/P63) não encontrado.", "Aplique a atualização de dicionário do chamado 001079 (tabelas P59 e P63).")
        Return(Nil)
    EndIf

    lAtiva              := Empty( P57->P57_BLOQRV ) .And. !F10Fim()

    cAliasNg            := GetNextAlias()
    aStru               := F17Stru()
    oTabNg              := FWTemporaryTable():New( cAliasNg )
    oTabNg:SetFields( aStru )
    oTabNg:AddIndex( "INDEX1", { "P59_NUMNEG" } )
    oTabNg:Create()

    FWMsgRun(,{ || F17CarP59( cAliasNg ), F17CarIt( cAliasNg, aIt ) }, "Selecionando negociações", "Aguarde...")
    F11Cabec( aTxt )
    F17SitTx( cAliasNg, aSitTxt )

    aSize               := FWGetDialogSize( oMainWnd )
    oDlgNg              := TDialog():New( aSize[1] + 020, aSize[2] + 020, aSize[3] - 060, aSize[4] - 040, "Negociações da Carta de Crédito",;
                                          Nil, DS_MODALFRAME, , , , , , , .T. )

    // r5 itens 2.3/2.4: sem o ID único (P59_ID_LC) e sem o código do status (a Situação diz em texto)
    aColunas            := fCriaCols( aStru, "|P59_FILIAL|RECP59|P59_ID_LC|P59_STATUS|", cAliasNg, { { "SITNEG", "Situação", "@!" } }, F10Larg() )

    oFwLayer            := FwLayer():New()
    oFwLayer:init(oDlgNg, .F.)

    nPctTopo            := F10Topo( ( aSize[3] - 060 ) - ( aSize[1] + 020 ), 054, 025 )
    nPctNeg             := Int( ( 100 - nPctTopo ) * 0.40 )
    oFWLayer:addLine(   "HEADER", nPctTopo, .F. )
    oFWLayer:addCollumn("DADOS" , 065, .T., "HEADER" )
    oFWLayer:addCollumn("ACOES" , 035, .T., "HEADER" )
    oFWLayer:addWindow( "DADOS" , "WIN1", "Dados da L/C", 100, .F., .T., {||}, "HEADER", Nil )
    oFWLayer:addWindow( "ACOES" , "WIN2", "Ações"       , 100, .F., .T., {||}, "HEADER", Nil )

    oPanel_A            := oFWLayer:getWinPanel("DADOS", "WIN1", "HEADER")
    For nI := 1 To 5
        aAdd( aSays, F17Say( oPanel_A, aTxt, nI ) )
    Next nI

    oPanel_B            := oFWLayer:getWinPanel("ACOES", "WIN2", "HEADER")
    If lAtiva
        oButton             := TButton():New( 002, 002, "Nova Negociação"     , oPanel_B, {|| F17Nova( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit ) }, 60, 10, , , .F., .T., .F., , .F., , , .F. )
        oButton:cToolTip    := "Nova negociação com PR vinculadas e livres (pergunta se liquida agora)"
        oButton             := TButton():New( 002, 072, "Liquidar Negociação" , oPanel_B, {|| F17Liq( cAliasNg, aIt ), F17Atu( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit ) }, 60, 10, , , .F., .T., .F., , .F., , , .F. )
        oButton:cToolTip    := "Liquida (PR -> PA) todas as parcelas em aberto da negociação posicionada"
        oButton             := TButton():New( 016, 002, "Estornar Liquidação" , oPanel_B, {|| F17EstL( cAliasNg, aIt ), F17Atu( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit ) }, 60, 10, , , .F., .T., .F., , .F., , , .F. )
        oButton:cToolTip    := "Estorna (PA -> PR) todas as parcelas liquidadas da negociação posicionada"
        oButton             := TButton():New( 016, 072, "Excluir Negociação"  , oPanel_B, {|| F17Excl( cAliasNg ), F17Atu( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit ) }, 60, 10, , , .F., .T., .F., , .F., , , .F. )
        oButton:cToolTip    := "Exclui a negociação posicionada: estorna as parcelas liquidadas (PA -> PR) e as PR continuam na carta"
    EndIf
    oButton             := TButton():New( IIf( lAtiva, 030, 002 ), 002, "Sair", oPanel_B, {|| oDlgNg:End() }, 60, 10, , , .F., .T., .F., , .F., , , .F. )
    oButton:cToolTip    := "Retorna ao Browser"

    oFWLayer:addLine(   "BROWSER", nPctNeg, .F. )
    oFWLayer:addCollumn("BRWNEG" , 100, .T., "BROWSER" )
    oFWLayer:addWindow( "BRWNEG" , "WIN3", '<span style="font-size: 13px; color: red;"><b>Negociações</b></span>', 100, .F., .T., {||}, "BROWSER", Nil )
    oPanel_C            := oFWLayer:getWinPanel("BRWNEG", "WIN3", "BROWSER")

    oFWLayer:addLine(   "ITENS"  , 100 - nPctTopo - nPctNeg, .F. )
    oFWLayer:addCollumn("BRWIT"  , 100, .T., "ITENS" )
    oFWLayer:addWindow( "BRWIT"  , "WIN4", '<span style="font-size: 13px; color: red;"><b>Itens da negociação</b></span>', 100, .F., .T., {||}, "ITENS", Nil )
    oPanel_D            := oFWLayer:getWinPanel("BRWIT", "WIN4", "ITENS")

    oPnBai              := TPanel():New( 0, 0, "", oPanel_D, , , , , , 0, 016, .F., .F. )
    oPnBai:Align        := CONTROL_ALIGN_TOP
    oPnGrd              := TPanel():New( 0, 0, "", oPanel_D, , , , , , 0, 0, .F., .F. )
    oPnGrd:Align        := CONTROL_ALIGN_ALLCLIENT
    If lAtiva
        oButton             := TButton():New( 002, 002, "Nova Parcela"  , oPnBai, {|| F17NovPa( cAliasNg ), F17Atu( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit ) }, 60, 11, , , .F., .T., .F., , .F., , , .F. )
        oButton:cToolTip    := "Inclui PR vinculadas e livres na negociação posicionada (só em aberto)"
        oButton             := TButton():New( 002, 068, "Excluir Parcela", oPnBai, {|| F17Desv( cAliasNg, aIt ), F17Atu( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit ) }, 60, 11, , , .F., .T., .F., , .F., , , .F. )
        oButton:cToolTip    := "Exclui da negociação as parcelas marcadas (só em aberto); a PR continua na carta"
    EndIf
    oSaySit             := TSay():New( 004, 140, {|| '<span style="font-size: 12px;"><b>' + aSitTxt[1] + '</b></span>' }, oPnBai, "", , , , , .T., , , 400, 10, , , , , , .T., , )

    oBrwNg              := FWBrowse():New()
    oBrwNg:SetDataTable( .T. )
    oBrwNg:SetAlias( cAliasNg )
    oBrwNg:SetOwner( oPanel_C )
    oBrwNg:SetColumns( aColunas )
    oBrwNg:DisableFilter()
    oBrwNg:DisableReport()
    oBrwNg:SetChange( {|| F17CarIt( cAliasNg, aIt ), F17SitTx( cAliasNg, aSitTxt ), IIf( oBrwIt != Nil, oBrwIt:Refresh(.T.), Nil ), IIf( oSaySit != Nil, oSaySit:Refresh(), Nil ) } )
    oBrwNg:Activate()

    oBrwIt              := FWBrowse():New()
    oBrwIt:SetOwner( oPnGrd )
    oBrwIt:SetDataArray()
    oBrwIt:SetArray( aIt )
    oBrwIt:DisableConfig()
    oBrwIt:DisableReport()
    oBrwIt:DisableFilter()
    oBrwIt:AddMarkColumns( ;
        {|| IIf( Len(aIt) > 0 .And. aIt[Max(oBrwIt:At(), 1)][1], "LBOK", "LBNO" ) }, ;
        {|| F17MkIt( aIt, oBrwIt:At() ), oBrwIt:LineRefresh() }, ;
        {|| F17MkIt( aIt, 0 ), oBrwIt:Refresh(.T.) } )
    F17AddCol( aColIt, oBrwIt, aIt, "Filial"   , 3 , "C", 10, "@!" )
    F17AddCol( aColIt, oBrwIt, aIt, "Processo" , 4 , "C", 14, "@!" )
    F17AddCol( aColIt, oBrwIt, aIt, "Parcela"  , 5 , "C", 6 , "@!" )
    F17AddCol( aColIt, oBrwIt, aIt, "Prefixo"  , 6 , "C", 6 , "@!" )
    F17AddCol( aColIt, oBrwIt, aIt, "Título"   , 7 , "C", 10, "@!" )
    F17AddCol( aColIt, oBrwIt, aIt, "Tipo"     , 8 , "C", 4 , "@!" )
    F17AddCol( aColIt, oBrwIt, aIt, "Valor"    , 9 , "N", 12, "@E 999,999,999.99" )
    F17AddCol( aColIt, oBrwIt, aIt, "Situação" , 10, "C", 6 , "@!" )
    F17AddCol( aColIt, oBrwIt, aIt, "Status"   , 14, "C", 12, "" )      // P63_STATUS descrito (F17DesSt)
    F17AddCol( aColIt, oBrwIt, aIt, "Mensagem" , 12, "C", 40, "" )      // P63_MSG
    oBrwIt:SetColumns( aColIt )
    oBrwIt:Activate()

    oDlgNg:Activate()

    For nI := 1 To Len(aSays)
        aSays[nI]       := Nil
    Next nI
    If Select( cAliasNg ) > 0
        (cAliasNg)->( DbCloseArea() )
    EndIf
    oTabNg:Delete()

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Say
            Linha do cabeçalho Dados da L/C (bloco montado fora do laço).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      oPanel, object, painel
@param      aTxt, array, textos
@param      nLin, numeric, linha (1 a 5)
@return     object, TSay
/*/
//-------------------------------------------------------------------
Static Function F17Say( oPanel, aTxt, nLin )
Return TSay():New( 002 + ( (nLin - 1) * 10 ), 002, {|| aTxt[nLin] }, oPanel, "", , , , , .T., , , 400, 10, , , , , , .T., , )
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Stru
            Estrutura da temporária das negociações: campos reais da P59 (sem memo)
            e o R_E_C_N_O_ (RECP59). r5: Número, Contrato e Situação (SITNEG,
            derivada dos itens) nas posições 1 a 3.
@author     Joni
@since      17/12/2026
@type       Static Function
@return     array, estrutura
/*/
//-------------------------------------------------------------------
Static Function F17Stru()
    Local aDb           := P59->( DbStruct() )
    Local aStru         := {}
    Local nI            := 0
    Local nPos          := 0

    nPos                := aScan( aDb, {|x| AllTrim(x[1]) == "P59_NUMNEG" } )
    If nPos > 0
        aAdd( aStru, { aDb[nPos][1], aDb[nPos][2], aDb[nPos][3], aDb[nPos][4] } )
    EndIf
    nPos                := aScan( aDb, {|x| AllTrim(x[1]) == "P59_CONTRA" } )
    If nPos > 0
        aAdd( aStru, { aDb[nPos][1], aDb[nPos][2], aDb[nPos][3], aDb[nPos][4] } )
    EndIf
    aAdd( aStru, { "SITNEG", "C", 18, 0 } )
    For nI := 1 To Len(aDb)
        If aDb[nI][2] <> "M" .And. !( AllTrim(aDb[nI][1]) $ "|P59_NUMNEG|P59_CONTRA|" )
            aAdd( aStru, { aDb[nI][1], aDb[nI][2], aDb[nI][3], aDb[nI][4] } )
        EndIf
    Next nI
    aAdd( aStru, { "RECP59", "N", 10, 0 } )

Return aStru
//-------------------------------------------------------------------
/*/{Protheus.doc} F17CarP59
            Carrega as negociações (P59) da carta posicionada (P59_ID_LC = P57_ID_LC,
            todas as revisões). r5: Situação pela biblioteca (NEGSIT).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      cAlias, character, temporária
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17CarP59( cAlias )
    Local cAliasQ       := GetNextAlias()
    Local cIdLC         := P57->P57_ID_LC
    Local cNumLC        := P57->P57_NUMLC
    Local nI            := 0
    Local nPos          := 0
    Local lTem          := .F.

    F10Zap( cAlias )

    // rodada 2: filial da carta (P59 = filial da P57; NEGITENS/NEGESTOR/NEGDESV procuram por xFilial("P59")) e
    // todas as revisões pelo número (a negociação grava o ID da revisão ativa)
    BeginSql Alias cAliasQ
        SELECT P59.R_E_C_N_O_ AS RECP59
          FROM %table:P59% P59
         WHERE P59.P59_FILIAL = %xfilial:P59%
           AND ( P59.P59_ID_LC = %exp:cIdLC% OR P59.P59_NUMLC = %exp:cNumLC% )
           AND P59.%notDel%
         ORDER BY P59.P59_NUMNEG
    EndSql

    While !(cAliasQ)->( EoF() )
        P59->( DbGoTo( (cAliasQ)->RECP59 ) )
        RecLock( cAlias, .T. )
            For nI := 1 To (cAlias)->( FCount() )
                nPos    := P59->( FieldPos( (cAlias)->( FieldName(nI) ) ) )
                If nPos > 0
                    (cAlias)->( FieldPut( nI, P59->( FieldGet(nPos) ) ) )
                EndIf
            Next nI
            (cAlias)->RECP59 := (cAliasQ)->RECP59
            (cAlias)->SITNEG := F17SitNg( P59->P59_NUMNEG )
        (cAlias)->( MsUnlock() )
        lTem            := .T.
        (cAliasQ)->( DbSkip() )
    EndDo
    (cAliasQ)->( DbCloseArea() )

    If !lTem                // linha vazia para o FWBrowse
        RecLock( cAlias, .T. )
        (cAlias)->( MsUnlock() )
    EndIf
    (cAlias)->( DbGoTop() )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17SitNg
            001079 r5: situação da negociação em texto, derivada dos itens
            (NEGSIT): Em aberto, Liquidada ou Liquidada em parte.
@author     Joni
@since      22/12/2026
@type       Static Function
@param      cNum, character, P59_NUMNEG
@return     character, situação
/*/
//-------------------------------------------------------------------
Static Function F17SitNg( cNum )
    Local aSit          := U_F0122216( "NEGSIT", cNum )
    Local cRet          := "Em aberto"

    If ValType( aSit ) == "A" .And. Len( aSit ) >= 4 .And. aSit[1] == "L"
        cRet            := IIf( aSit[4] > 0, "Liquidada em parte", "Liquidada" )
    EndIf

Return cRet
//-------------------------------------------------------------------
/*/{Protheus.doc} F17SitTx
            001079 r5: texto da barra dos itens ("Itens da negociação - 001 -
            Em aberto").
@author     Joni
@since      22/12/2026
@type       Static Function
@param      cAliasNg, character, temporária das negociações
@param      aSitTxt, array, {cTexto} (referência do TSay)
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17SitTx( cAliasNg, aSitTxt )
    Local cNum          := IIf( (cAliasNg)->( EoF() ), "", (cAliasNg)->P59_NUMNEG )

    aSitTxt[1]          := IIf( Empty( cNum ), "Nenhuma negociação", "Itens da negociação - " + AllTrim( cNum ) + " - " + AllTrim( (cAliasNg)->SITNEG ) )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Atu
            Recarrega negociações, itens e cabeçalho (P57 relida: saldos recalculados).
@history    22/12/2026; Joni; 001079 r5: recarrega também os itens da negociação (agora nesta tela).
@author     Joni
@since      17/12/2026
@type       Static Function
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17Atu( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit )
    Local nI            := 0

    P57->( DbGoTo( P57->( Recno() ) ) )
    F17CarP59( cAliasNg )
    F11Cabec( aTxt )
    For nI := 1 To Len(aSays)
        If aSays[nI] != Nil
            aSays[nI]:Refresh()
        EndIf
    Next nI
    If oBrwNg != Nil
        oBrwNg:UpdateBrowse()
        oBrwNg:GoTop()
    EndIf
    (cAliasNg)->( DbGoTop() )
    F17CarIt( cAliasNg, aIt )
    F17SitTx( cAliasNg, aSitTxt )
    If oBrwIt != Nil
        oBrwIt:SetArray( aIt )
        oBrwIt:Refresh( .T. )
    EndIf
    If oSaySit != Nil
        oSaySit:Refresh()
    EndIf

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Nova
            Nova Negociação: filiais (todas do grupo, empresa da logada marcada) ->
            PR vinculadas e livres (NEGPEND) -> pergunta se liquida agora:
            Sim = dados da baixa -> NEGOCIA liquidando (Cancelar nos dados da
            baixa volta ao markbrowse, nada é gravado); Não = NEGOCIA em aberto
            (liquida depois pelo Liquidar Negociação) -> log.
@history    22/12/2026; Joni; 001079 r5 item 4: pergunta "Deseja liquidar a negociação agora?".
@author     Joni
@since      17/12/2026
@type       Static Function
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17Nova( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit )
    Local aFil          := {}
    Local aLst          := {}
    Local aDad          := {}
    Local aNeg          := {}
    Local aRec          := {}
    Local nI            := 0
    Local nSaldo        := 0
    Local nOpc          := 0
    Local cHoraIni      := ""
    Local lLiq          := .F.

    If !Empty( P57->P57_BLOQRV ) .Or. F10Fim()
        F10Help( "Esta revisão não está ativa ou a carta está encerrada.", "Use a revisão ativa da carta." )
        Return Nil
    EndIf

    aFil                := F10SelFil( "Filiais da negociação" )
    If Len( aFil ) == 0
        Return Nil
    EndIf

    nSaldo              := F17Pend( aFil, aLst )
    If Len( aLst ) == 0
        F10Help( "Não há PR vinculadas e livres (fora de outra negociação) nas filiais selecionadas.", "Vincule PR à carta (PR Vinculadas > Vincular) ou selecione outras filiais." )
        Return Nil
    EndIf

    While .T.
        nOpc            := F17MkPR( aLst, nSaldo, "Nova Negociação" )
        If nOpc <> 1
            Exit
        EndIf
        If F17Tot( aLst ) <= 0
            F10Help( "Nenhuma PR foi marcada.", "Marque as PR a negociar e confirme." )
            Loop
        EndIf
        lLiq            := MsgYesNo( "Deseja liquidar a negociação agora?" + CRLF + CRLF +;
                                     "Não: a negociação fica em aberto e pode ser liquidada depois pelo botão Liquidar Negociação.", "Nova Negociação" )
        If lLiq
            aDad        := F17Dados( aLst )
            If aDad[1] <> 1
                Loop    // Cancelar dos dados da baixa volta para o markbrowse (nada gravado)
            EndIf
            cHoraIni    := Time()
            FWMsgRun(,{ || aNeg := U_F0122216( "NEGOCIA", P57->P57_ID_LC, aDad[3], aDad[2], .T. ) }, "Negociando e liquidando as PR", "Aguarde...")
        Else
            aRec        := {}
            For nI := 1 To Len( aLst )
                If aLst[nI][1]
                    aAdd( aRec, aLst[nI][10] )
                EndIf
            Next nI
            aDad        := { 1, { "", "", "", "", CToD(""), "", 0 }, aRec, {}, F17Tot( aLst ), 0 }
            cHoraIni    := Time()
            FWMsgRun(,{ || aNeg := U_F0122216( "NEGOCIA", P57->P57_ID_LC, aRec, {}, .F. ) }, "Gravando a negociação em aberto", "Aguarde...")
        EndIf
        F11Log( F17LogNeg( aNeg, aDad, aLst, cHoraIni, lLiq ), "eic08_negociacao_" )
        F17Atu( cAliasNg, oBrwNg, aTxt, aSays, aIt, oBrwIt, aSitTxt, oSaySit )
        Exit
    EndDo

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Pend
            001079 r5: PR vinculadas e livres (NEGPEND: fora de negociação ativa)
            das filiais escolhidas, no formato do markbrowse F17MkPR.
@author     Joni
@since      22/12/2026
@type       Static Function
@param      aFil, array, filiais
@param      aLst, array, lista (preenchida no lugar)
@return     numeric, saldo (soma das PR)
/*/
//-------------------------------------------------------------------
Static Function F17Pend( aFil, aLst )
    Local aPend         := U_F0122216( "NEGPEND", P57->P57_ID_LC )
    Local nSaldo        := 0
    Local nI            := 0

    If ValType( aPend ) <> "A"
        aPend           := {}
    EndIf
    // NEGPEND: {nRecP58, nRecSWB, cFilSWB, cHawb, cParc, cPrefixo, cNum, cTipo, nValor, dVenc}
    For nI := 1 To Len( aPend )
        If aScan( aFil, {|f| xFilial( "SWB", f ) == aPend[nI][3] } ) > 0
            aAdd( aLst, { .F., aPend[nI][3], aPend[nI][4], aPend[nI][5], aPend[nI][6], aPend[nI][7], aPend[nI][8],;
                          aPend[nI][9], aPend[nI][10], aPend[nI][1], aPend[nI][2] } )
            nSaldo      += aPend[nI][9]
        EndIf
    Next nI

Return nSaldo
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Tot
            Total marcado de uma lista da negociação ({lMarca, ..., [8] valor}).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      aLst, array, lista
@return     numeric, total
/*/
//-------------------------------------------------------------------
Static Function F17Tot( aLst )
    Local nTot          := 0

    aEval( aLst, {|x| nTot += IIf( x[1], x[8], 0 ) } )

Return Round( nTot, 2 )
//-------------------------------------------------------------------
/*/{Protheus.doc} F17MkPR
            Markbrowse das PR vinculadas e não negociadas, no modelo do Vincular:
            Confirmar/Cancelar, saldo disponível para negociação e total marcado.
@author     Joni
@since      17/12/2026
@type       Static Function
@param      aLst, array, PR (F17Nova)
@param      nSaldo, numeric, saldo disponível para negociação
@param      cTitulo, character, título da janela (r5: Nova Negociação ou Nova Parcela)
@return     numeric, 1 = Confirmar, 0 = Cancelar
/*/
//-------------------------------------------------------------------
Static Function F17MkPR( aLst, nSaldo, cTitulo )
    Local aSize         := FWGetDialogSize( oMainWnd )
    Local aCols         := {}
    Local nOpc          := 0
    Local nPctTopo      := 0
    Local oDlg          := Nil
    Local oFwLayer      := Nil
    Local oPanel_B      := Nil
    Local oPanel_C      := Nil
    Local oSayMk        := Nil
    Local oBrw          := Nil

    Default cTitulo     := "Nova Negociação"

    oDlg                := TDialog():New( aSize[1] + 040, aSize[2] + 020, aSize[3] - 060, aSize[4] - 020, cTitulo,;
                                          Nil, DS_MODALFRAME, , , , , , , .T. )
    oFwLayer            := FwLayer():New()
    oFwLayer:init( oDlg, .F. )

    nPctTopo            := F10Topo( ( aSize[3] - 060 ) - ( aSize[1] + 040 ), 024, 020 )
    oFWLayer:addLine(   "HEADER", nPctTopo, .F. )
    oFWLayer:addCollumn("ACOES" , 100, .T., "HEADER" )
    oFWLayer:addWindow( "ACOES" , "WIN1", "Ações", 100, .F., .T., {||}, "HEADER", Nil )
    oPanel_B            := oFWLayer:getWinPanel( "ACOES", "WIN1", "HEADER" )

    TButton():New( 002, 002, "Confirmar", oPanel_B, {|| nOpc := 1, oDlg:End() }, 60, 10, , , .F., .T., .F., , .F., , , .F. )
    TButton():New( 002, 072, "Cancelar" , oPanel_B, {|| nOpc := 0, oDlg:End() }, 60, 10, , , .F., .T., .F., , .F., , , .F. )
    TSay():New( 002, 150, {|| '<span style="font-size: 12px;"><b>Saldo disponível para negociação: </b><span style="color: blue;"><b>' + F10Vlr(nSaldo) + '</b></span></span>' },;
                oPanel_B, "", , , , , .T., , , 300, 10, , , , , , .T., , )
    oSayMk              := TSay():New( 012, 150, {|| '<span style="font-size: 12px;"><b>Total marcado: </b>' + F10Vlr( F17Tot(aLst) ) + '</span>' },;
                                       oPanel_B, "", , , , , .T., , , 300, 10, , , , , , .T., , )

    oFWLayer:addLine(   "BROWSER", 100 - nPctTopo, .F. )
    oFWLayer:addCollumn("BRWPR"  , 100, .T., "BROWSER" )
    oFWLayer:addWindow( "BRWPR"  , "WIN2", '<span style="font-size: 13px; color: red;"><b>PR vinculadas e livres (fora de negociação)</b></span>', 100, .F., .T., {||}, "BROWSER", Nil )
    oPanel_C            := oFWLayer:getWinPanel( "BRWPR", "WIN2", "BROWSER" )

    oBrw                := FWBrowse():New()
    oBrw:SetOwner( oPanel_C )
    oBrw:SetDataArray()
    oBrw:SetArray( aLst )
    oBrw:DisableConfig()
    oBrw:DisableReport()
    oBrw:DisableFilter()
    oBrw:AddMarkColumns( ;
        {|| IIf( aLst[Max(oBrw:At(), 1)][1], "LBOK", "LBNO" ) }, ;
        {|| F10FilMk( aLst, oBrw:At(), !aLst[Max(oBrw:At(), 1)][1] ), oBrw:LineRefresh(), oSayMk:Refresh() }, ;
        {|| F10FilMk( aLst, 0, F10FilQt(aLst) < Len(aLst) ), oBrw:Refresh(.T.), oSayMk:Refresh() } )
    F17AddCol( aCols, oBrw, aLst, "Filial"    , 2, "C", 10, "@!" )
    F17AddCol( aCols, oBrw, aLst, "Processo"  , 3, "C", 14, "@!" )
    F17AddCol( aCols, oBrw, aLst, "Parcela"   , 4, "C", 6 , "@!" )
    F17AddCol( aCols, oBrw, aLst, "Prefixo"   , 5, "C", 6 , "@!" )
    F17AddCol( aCols, oBrw, aLst, "Título"    , 6, "C", 10, "@!" )
    F17AddCol( aCols, oBrw, aLst, "Tipo"      , 7, "C", 4 , "@!" )
    F17AddCol( aCols, oBrw, aLst, "Valor"     , 8, "N", 12, "@E 999,999,999.99" )
    F17AddCol( aCols, oBrw, aLst, "Vencimento", 9, "D", 10, "" )
    oBrw:SetColumns( aCols )
    oBrw:SetDoubleClick( {|| F10FilMk( aLst, oBrw:At(), !aLst[Max(oBrw:At(), 1)][1] ), oBrw:LineRefresh(), oSayMk:Refresh() } )
    oBrw:Activate()

    oDlg:Activate()

Return nOpc
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Dados
            Dados da baixa da negociação: Contrato (C30 livre), Banco (F3 SA6),
            Agência, Conta, Dt. Liquidação (>= data-base, D-04), Motivo (F3 F7G,
            precisa movimentar banco), Taxa (N 11,4) e, informativos, Valor Total
            Moeda (só parcelas das filiais com banco/agência/conta, NEGBCO) e Valor
            Total Reais (Moeda x Taxa).
@author     Joni
@since      17/12/2026
@history    22/12/2026; Joni; 001079 r5 item 3: banco/agência/conta (F17VlBco) e motivo (F17VlMot) conferidos no
            VALID do campo; o Confirmar (F17VldDad) continua conferindo tudo.
@type       Static Function
@param      aLst, array, PR (marcadas em [1])
@return     array, {nOpc, aDados, aRec baixáveis (P58 na Nova Negociação, P63 no Liquidar), aSem filiais sem banco, nTotMoe, nTotRs}
/*/
//-------------------------------------------------------------------
Static Function F17Dados( aLst )
    Local aFilMk        := {}
    Local aVal          := { 0, 0, {} }         // {nTotMoe, nTotRs, aSem}
    Local aRet          := { 0, {}, {}, {}, 0, 0 }
    Local aRec          := {}
    Local cContr        := Space( 30 )
    Local cBco          := Space( TamSX3("A6_COD")[1] )
    Local cAge          := Space( TamSX3("A6_AGENCIA")[1] )
    Local cCta          := Space( TamSX3("A6_NUMCON")[1] )
    Local cMot          := Space( TamSX3("WB_MOTBX")[1] )
    Local dLiq          := dDataBase
    Local nTaxa         := 0
    Local nOpc          := 0
    Local nI            := 0
    Local oDlg          := Nil
    Local oSay1         := Nil
    Local oSay2         := Nil

    For nI := 1 To Len( aLst )
        If aLst[nI][1] .And. aScan( aFilMk, {|f| f == aLst[nI][2] } ) == 0
            aAdd( aFilMk, aLst[nI][2] )
        EndIf
    Next nI

    F17Calc( aLst, aFilMk, cBco, cAge, cCta, nTaxa, aVal )

    DEFINE MSDIALOG oDlg TITLE "Dados da baixa da negociação" FROM 0, 0 TO 330, 520 PIXEL

        @ 010, 010 SAY "Contrato"         SIZE 060, 008 OF oDlg PIXEL
        @ 008, 080 MSGET cContr           SIZE 150, 010 OF oDlg PIXEL PICTURE "@!"
        @ 025, 010 SAY "Cod. Banco"       SIZE 060, 008 OF oDlg PIXEL
        @ 023, 080 MSGET cBco             SIZE 030, 010 OF oDlg PIXEL PICTURE "@!" F3 "SA6" VALID ( F17VlBco( aFilMk, cBco, cAge, cCta, 1 ) .And. F17Calc( aLst, aFilMk, cBco, cAge, cCta, nTaxa, aVal, oSay1, oSay2 ) )
        @ 040, 010 SAY "Agência"          SIZE 060, 008 OF oDlg PIXEL
        @ 038, 080 MSGET cAge             SIZE 040, 010 OF oDlg PIXEL PICTURE "@!" VALID ( F17VlBco( aFilMk, cBco, cAge, cCta, 2 ) .And. F17Calc( aLst, aFilMk, cBco, cAge, cCta, nTaxa, aVal, oSay1, oSay2 ) )
        @ 055, 010 SAY "Conta"            SIZE 060, 008 OF oDlg PIXEL
        @ 053, 080 MSGET cCta             SIZE 070, 010 OF oDlg PIXEL PICTURE "@!" VALID ( F17VlBco( aFilMk, cBco, cAge, cCta, 3 ) .And. F17Calc( aLst, aFilMk, cBco, cAge, cCta, nTaxa, aVal, oSay1, oSay2 ) )
        @ 070, 010 SAY "Dt. Liquidação"   SIZE 060, 008 OF oDlg PIXEL
        @ 068, 080 MSGET dLiq             SIZE 050, 010 OF oDlg PIXEL
        @ 085, 010 SAY "Motivo Baixa"     SIZE 060, 008 OF oDlg PIXEL
        @ 083, 080 MSGET cMot             SIZE 030, 010 OF oDlg PIXEL PICTURE "@!" F3 "F7G" VALID F17VlMot( cMot )
        @ 100, 010 SAY "Taxa"             SIZE 060, 008 OF oDlg PIXEL
        @ 098, 080 MSGET nTaxa            SIZE 060, 010 OF oDlg PIXEL PICTURE "@E 999,999.9999" VALID ( nTaxa >= 0 .And. F17Calc( aLst, aFilMk, cBco, cAge, cCta, nTaxa, aVal, oSay1, oSay2 ) )
        @ 116, 010 SAY "Valor Total Moeda" SIZE 065, 008 OF oDlg PIXEL
        @ 116, 080 SAY oSay1 PROMPT F10Vlr( aVal[1] ) SIZE 100, 008 OF oDlg PIXEL
        @ 128, 010 SAY "Valor Total Reais" SIZE 065, 008 OF oDlg PIXEL
        @ 128, 080 SAY oSay2 PROMPT F10Vlr( aVal[2] ) SIZE 100, 008 OF oDlg PIXEL

        TButton():New( 145, 140, "Confirmar", oDlg, {|| IIf( F17VldDad( aLst, aFilMk, cContr, cBco, cAge, cCta, dLiq, cMot, nTaxa, aVal ), ( nOpc := 1, oDlg:End() ), Nil ) }, 055, 012, , , .F., .T., .F., , .F., , , .F. )
        TButton():New( 145, 200, "Cancelar" , oDlg, {|| nOpc := 0, oDlg:End() }, 055, 012, , , .F., .T., .F., , .F., , , .F. )

    ACTIVATE MSDIALOG oDlg CENTERED

    If nOpc == 1
        For nI := 1 To Len( aLst )
            If aLst[nI][1] .And. aScan( aVal[3], {|f| f == aLst[nI][2] } ) == 0
                aAdd( aRec, aLst[nI][10] )
            EndIf
        Next nI
        aRet            := { 1, { cContr, cBco, cAge, cCta, dLiq, cMot, nTaxa }, aRec, aVal[3], aVal[1], aVal[2] }
    EndIf

Return aRet
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Calc
            Recalcula os informativos: filiais sem banco/agência/conta (NEGBCO),
            Valor Total Moeda (só as baixáveis) e Valor Total Reais (x Taxa).
            Sem banco/agência/conta completos, soma todas as marcadas.
@author     Joni
@since      17/12/2026
@type       Static Function
@return     logical, .T. (só informa; a recusa fica no Confirmar)
/*/
//-------------------------------------------------------------------
Static Function F17Calc( aLst, aFilMk, cBco, cAge, cCta, nTaxa, aVal, oSay1, oSay2 )
    Local nI            := 0
    Local nTot          := 0

    aVal[3]             := {}
    If !Empty( cBco ) .And. !Empty( cAge ) .And. !Empty( cCta )
        aVal[3]         := U_F0122216( "NEGBCO", aFilMk, cBco, cAge, cCta )
        If ValType( aVal[3] ) <> "A"
            aVal[3]     := {}
        EndIf
    EndIf

    For nI := 1 To Len( aLst )
        If aLst[nI][1] .And. aScan( aVal[3], {|f| f == aLst[nI][2] } ) == 0
            nTot        += aLst[nI][8]
        EndIf
    Next nI
    aVal[1]             := Round( nTot, 2 )
    aVal[2]             := Round( nTot * nTaxa, 2 )

    If oSay1 != Nil
        oSay1:Refresh()
    EndIf
    If oSay2 != Nil
        oSay2:Refresh()
    EndIf

Return .T.
//-------------------------------------------------------------------
/*/{Protheus.doc} F17VldDad
            Confirmar dos dados da baixa: banco/agência/conta obrigatórios e
            cadastrados ao menos numa filial; filiais sem cadastro avisadas e
            confirmadas; Dt. Liquidação >= data-base (D-04); motivo que movimenta
            banco (MOTMOV); taxa > 0 (D-03); confirmação final com os totais.
@author     Joni
@since      17/12/2026
@type       Static Function
@return     logical, .T. pode negociar
/*/
//-------------------------------------------------------------------
Static Function F17VldDad( aLst, aFilMk, cContr, cBco, cAge, cCta, dLiq, cMot, nTaxa, aVal )
    Local cSem          := ""
    Local nI            := 0

    If Empty( cBco ) .Or. Empty( cAge ) .Or. Empty( cCta )
        F10Help( "Informe o banco, a agência e a conta da baixa.", "Use a consulta (F3) do banco." )
        Return .F.
    EndIf
    If Empty( dLiq ) .Or. dLiq < dDataBase
        F10Help( "A data de liquidação deve ser igual ou posterior à data-base (" + DToC( dDataBase ) + ").", "Informe outra data." )
        Return .F.
    EndIf
    If Empty( cMot ) .Or. !U_F0122216( "MOTMOV", cMot )
        F10Help( "O motivo de baixa informado não movimenta banco.", "É obrigatório selecionar um motivo de baixa que movimente banco (consulta F3)." )
        Return .F.
    EndIf
    If nTaxa <= 0
        F10Help( "Informe a taxa da negociação.", "A taxa é obrigatória e vale para todas as parcelas da negociação." )
        Return .F.
    EndIf

    F17Calc( aLst, aFilMk, cBco, cAge, cCta, nTaxa, aVal )

    If Len( aVal[3] ) >= Len( aFilMk )
        F10Help( "Banco " + AllTrim(cBco) + ", agência " + AllTrim(cAge) + " e conta " + AllTrim(cCta) + " não estão cadastrados em nenhuma filial das PR marcadas.", "Informe um banco/agência/conta cadastrado." )
        Return .F.
    EndIf
    If Len( aVal[3] ) > 0
        For nI := 1 To Len( aVal[3] )
            cSem        += IIf( Empty(cSem), "", ", " ) + AllTrim( aVal[3][nI] )
        Next nI
        If !MsgYesNo( "A baixa somente será realizada para as filiais com banco/agência/conta cadastrados." + CRLF + CRLF +;
                      "As filiais " + cSem + " não possuem banco e(ou) agência e(ou) conta cadastrados e as PR delas não serão baixadas." + CRLF + CRLF +;
                      "Valor Total Moeda (só as baixáveis): " + F10Vlr( aVal[1] ) + CRLF + "Confirma?", "Atenção" )
            Return .F.
        EndIf
    EndIf

Return MsgYesNo( "Confirma a negociação?" + CRLF + CRLF +;
                 "Valor Total Moeda: " + F10Vlr( aVal[1] ) + CRLF +;
                 "Taxa: " + AllTrim( Transform( nTaxa, "@E 999,999.9999" ) ) + CRLF +;
                 "Valor Total Reais: " + F10Vlr( aVal[2] ) + CRLF +;
                 "Dt. Liquidação: " + DToC( dLiq ), "Atenção" )
//-------------------------------------------------------------------
/*/{Protheus.doc} F17LogNeg
            Texto do log da negociação (mesmo modelo do log da vinculação).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      aNeg, array, retorno do NEGOCIA {lOk, cNumNeg, aLog}
@param      aDad, array, F17Dados
@param      aLst, array, PR da negociação
@param      cHoraIni, character, hora de início
@param      lLiq, logical, r5: .F. = negociação gravada em aberto (sem liquidação)
@return     character, log
/*/
//-------------------------------------------------------------------
Static Function F17LogNeg( aNeg, aDad, aLst, cHoraIni, lLiq )
    Local aLin          := {}
    Local aLog          := {}
    Local cNum          := ""
    Local nI            := 0
    Local nOk           := 0

    Default lLiq        := .T.

    If ValType( aNeg ) == "A" .And. Len( aNeg ) >= 3
        cNum            := IIf( ValType( aNeg[2] ) == "C", aNeg[2], "" )
        aLog            := IIf( ValType( aNeg[3] ) == "A", aNeg[3], {} )
    EndIf
    For nI := 1 To Len( aLog )      // {cFilial, cParcela/título, lOk, cMsg}
        aAdd( aLin, AllTrim( cValToChar( aLog[nI][1] ) ) + ";" + AllTrim( cValToChar( aLog[nI][2] ) ) + ";" +;
                    IIf( !lLiq, IIf( aLog[nI][3], "Em aberto (PR)", "Não incluída" ), IIf( aLog[nI][3], "Liquidada (PA)", "Não liquidada (continua PR)" ) ) +;
                    ";" + AllTrim( cValToChar( aLog[nI][4] ) ) )
        nOk             += IIf( lLiq .And. aLog[nI][3], 1, 0 )
    Next nI
    For nI := 1 To Len( aDad[4] )
        aAdd( aLin, AllTrim( aDad[4][nI] ) + ";;Não baixada;Filial sem banco/agência/conta " + AllTrim(aDad[2][2]) + "/" + AllTrim(aDad[2][3]) + "/" + AllTrim(aDad[2][4]) )
    Next nI

Return  "LOG de processamento Negociação L/C [F0122210]"                                                                  + CRLF +;
        "Data: " + DtoC( Date() ) + "|" + Time() + "| Usuário: " + RetCodUsr() + "-" + AllTrim( UsrRetName( RetCodUsr() ) )  + CRLF +;
        Replicate( "-", 80 )                                                                                                 + CRLF +;
        "Carta de Crédito: " + AllTrim(P57->P57_NUMLC) + "| Revisão: " + AllTrim(P57->P57_REVLC) + "| Negociação: " + cNum   + CRLF +;
        "Contrato: " + AllTrim(aDad[2][1]) + "| Banco/Agência/Conta: " + AllTrim(aDad[2][2]) + "/" + AllTrim(aDad[2][3]) + "/" + AllTrim(aDad[2][4]) +;
        "| Dt. Liquidação: " + DToC(aDad[2][5]) + "| Motivo: " + AllTrim(aDad[2][6]) + "| Taxa: " + AllTrim( Transform( aDad[2][7], "@E 999,999.9999" ) ) + CRLF +;
        "Valor Total Moeda: " + F10Vlr( aDad[5] ) + "| Valor Total Reais: " + F10Vlr( aDad[6] )                             + CRLF +;
        Replicate( "-", 80 )                                                                                                 + CRLF +;
        "Filial;Parcela/Título;Situação;Mensagem"                                                                            + CRLF +;
        ArrTokStr( aLin, CRLF )                                                                                              + CRLF +;
        Replicate( "-", 80 )                                                                                                 + CRLF +;
        "Resultado: " + IIf( ValType( aNeg ) == "A" .And. Len( aNeg ) >= 1 .And. aNeg[1], IIf( lLiq, "Negociação liquidada", "Negociação gravada em aberto (sem liquidação)" ), "Negociação com falha ou parcial" ) + CRLF +;
        "Métricas ---------------"                                                                                           + CRLF +;
        "  Hora Inicio: " + cHoraIni                                                                                         + CRLF +;
        "  Hora Final : " + Time()                                                                                           + CRLF +;
        "  Parcelas liquidadas: " + StrZero( nOk, 10, 0 ) + " de " + StrZero( Len( aLog ) + Len( aDad[4] ), 10, 0 )
//-------------------------------------------------------------------
/*/{Protheus.doc} F17CarIt
            Itens (P63) da negociação posicionada no browse de cima, pela
            biblioteca (NEGITENS). Linha: {lMarca, nRecP63, cFilial, cHawb, cParc,
            cPrefixo, cNum, cTipo, nValor, cSituacao PR/PA, lAssociado, cMsg,
            cStatus P63 (A/L/E/F/D), cDescStatus}.
@history    17/12/2026; Joni; Rodada 2: lê o NEGITENS no formato da biblioteca (15 posições).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      cAliasCp, character, temporária das negociações
@param      aIt, array, itens (refeito no lugar, mesma referência do browse)
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17CarIt( cAliasCp, aIt )
    Local aRet          := {}
    Local cNum          := ""
    Local nI            := 0

    aSize( aIt, 0 )
    If !(cAliasCp)->( EoF() )
        cNum            := (cAliasCp)->P59_NUMNEG
    EndIf
    If !Empty( cNum )
        aRet            := U_F0122216( "NEGITENS", cNum )
        // NEGITENS (F0122216/F22NegItn): {1 nRecP63, 2 cNumNeg, 3 cItem, 4 cFilSWB, 5 nRecSWB, 6 cHawb, 7 cParc,
        // 8 cPrefixo, 9 cNum, 10 cTipo, 11 nValor, 12 cStatus (A/L/E/F/D), 13 cTipoAtual (PR/PA), 14 lAssociado, 15 cMsg}
        If ValType( aRet ) <> "A"
            aRet        := {}
        EndIf
        For nI := 1 To Len( aRet )
            If Len( aRet[nI] ) < 15
                Loop
            EndIf
            aAdd( aIt, { .F., aRet[nI][1], aRet[nI][4], aRet[nI][6], aRet[nI][7], aRet[nI][8], aRet[nI][9], aRet[nI][10],;
                         aRet[nI][11], aRet[nI][13], aRet[nI][14], aRet[nI][15], aRet[nI][12], F17DesSt( aRet[nI][12] ) } )
        Next nI
    EndIf
    If Len( aIt ) == 0
        aAdd( aIt, { .F., 0, "", "", "", "", "", "", 0, "", .F., "", "", "" } )
    EndIf

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17DesSt
            Descrição do status do item da negociação (P63_STATUS, X3_CBOX da spec;
            r5: A = Em aberto).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      cSts, character, A/L/E/F/D
@return     character, descrição
/*/
//-------------------------------------------------------------------
Static Function F17DesSt( cSts )
    Local cRet          := ""

    Do Case
        Case cSts == "A"
            cRet        := "Em aberto"
        Case cSts == "L"
            cRet        := "Liquidada"
        Case cSts == "E"
            cRet        := "Estornada"
        Case cSts == "F"
            cRet        := "Falhou"
        Case cSts == "D"
            cRet        := "Excluída"
        Otherwise
            cRet        := AllTrim( cValToChar( cSts ) )
    EndCase

Return cRet
//-------------------------------------------------------------------
/*/{Protheus.doc} F17MkIt
            Marcação de item para o Excluir Parcela (r5): não marca a parcela já
            excluída (D) nem a liquidada (L: a negociação precisa ser estornada
            antes).
@author     Joni
@since      17/12/2026
@type       Static Function
@param      aIt, array, itens
@param      nLin, numeric, linha (0 = todas)
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17MkIt( aIt, nLin )
    Local lMar          := .F.
    Local nI            := 0
    Local nPula         := 0

    If nLin == 0
        lMar            := aScan( aIt, {|x| !x[1] .And. x[2] > 0 .And. !( x[13] $ "DL" ) } ) > 0
        For nI := 1 To Len( aIt )
            If aIt[nI][2] > 0
                If lMar .And. aIt[nI][13] $ "DL"
                    nPula++
                Else
                    aIt[nI][1] := lMar
                EndIf
            EndIf
        Next nI
        If nPula > 0
            MsgAlert( cValToChar(nPula) + " parcela(s) excluída(s) ou liquidada(s) não foi(ram) marcada(s).", "Atenção" )
        EndIf
        Return Nil
    EndIf

    If nLin < 1 .Or. nLin > Len( aIt ) .Or. aIt[nLin][2] == 0
        Return Nil
    EndIf
    If aIt[nLin][1]
        aIt[nLin][1]    := .F.
        Return Nil
    EndIf
    If aIt[nLin][13] == "D"
        MsgAlert( "A parcela " + AllTrim(aIt[nLin][5]) + " do processo " + AllTrim(aIt[nLin][4]) + " já foi excluída desta negociação (continua na carta).", "Atenção" )
        Return Nil
    EndIf
    If aIt[nLin][13] == "L"
        MsgAlert( "A parcela " + AllTrim(aIt[nLin][5]) + " do processo " + AllTrim(aIt[nLin][4]) + " está liquidada." +;
                  " Para excluir parcelas, estorne a liquidação da negociação antes.", "Atenção" )
        Return Nil
    EndIf
    aIt[nLin][1]        := .T.

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Liq
            001079 r5 item 2.1C: Liquidar Negociação. Abre os dados da baixa
            (F17Dados, a mesma tela da Nova Negociação) com as parcelas em aberto
            da negociação posicionada e liquida todas pela biblioteca (NEGLIQ:
            mesmo caminho F22BxTit da Nova Negociação). Mostra o log.
@author     Joni
@since      22/12/2026
@type       Static Function
@param      cAliasNg, character, temporária das negociações
@param      aIt, array, itens da negociação posicionada
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17Liq( cAliasNg, aIt )
    Local aLst          := {}
    Local aDad          := {}
    Local aRes          := {}
    Local cNum          := IIf( (cAliasNg)->( EoF() ), "", (cAliasNg)->P59_NUMNEG )
    Local cHoraIni      := ""
    Local nI            := 0

    If !F17PodeNg( cNum )
        Return Nil
    EndIf
    For nI := 1 To Len( aIt )
        If aIt[nI][2] > 0 .And. !( aIt[nI][13] $ "DL" ) .And. AllTrim( aIt[nI][10] ) == "PR"
            // formato do F17Dados: {lMarca, cFilial, cHawb, cParc, cPrefixo, cNum, cTipo, nValor, dVenc, nRec (P63), nRecSWB}
            aAdd( aLst, { .T., aIt[nI][3], aIt[nI][4], aIt[nI][5], aIt[nI][6], aIt[nI][7], aIt[nI][8], aIt[nI][9], CToD(""), aIt[nI][2], 0 } )
        EndIf
    Next nI
    If Len( aLst ) == 0
        F10Help( "Não há parcelas em aberto para liquidar na negociação " + AllTrim( cNum ) + ".", "Inclua parcelas (Nova Parcela) ou posicione outra negociação." )
        Return Nil
    EndIf

    aDad                := F17Dados( aLst )
    If aDad[1] <> 1 .Or. Len( aDad[3] ) == 0
        Return Nil
    EndIf
    cHoraIni            := Time()
    FWMsgRun(,{ || aRes := U_F0122216( "NEGLIQ", cNum, aDad[2], aDad[3] ) }, "Liquidando a negociação", "Aguarde...")
    If ValType( aRes ) <> "A" .Or. Len( aRes ) < 2
        aRes            := { .F., {} }
    EndIf
    F11Log( F17LogNeg( { aRes[1], cNum, aRes[2] }, aDad, aLst, cHoraIni, .T. ), "eic08_liquidacao_negociacao_" )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17EstL
            001079 r5 item 2.1B: Estornar Liquidação. Estorna todas as parcelas
            liquidadas da negociação posicionada pelo Estornar de antes (F17Estor
            -> NEGESTOR): a associada a desembaraço avisa, pede confirmação e
            fica; as demais voltam a PR e a negociação volta a em aberto.
@author     Joni
@since      22/12/2026
@type       Static Function
@param      cAliasNg, character, temporária das negociações
@param      aIt, array, itens da negociação posicionada
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17EstL( cAliasNg, aIt )
    Local aEst          := {}
    Local cNum          := IIf( (cAliasNg)->( EoF() ), "", (cAliasNg)->P59_NUMNEG )
    Local lTem          := .F.
    Local nI            := 0

    If !F17PodeNg( cNum )
        Return Nil
    EndIf
    For nI := 1 To Len( aIt )
        aAdd( aEst, aClone( aIt[nI] ) )
        aEst[nI][1]     := aIt[nI][2] > 0 .And. aIt[nI][13] == "L"
        lTem            := lTem .Or. aEst[nI][1]
    Next nI
    If !lTem
        F10Help( "A negociação " + AllTrim( cNum ) + " não tem parcelas liquidadas.", "Nada a estornar." )
        Return Nil
    EndIf
    F17Estor( cAliasNg, aEst )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17NovPa
            001079 r5 item 2.2: Nova Parcela. Só com a negociação em aberto:
            filiais -> PR vinculadas e livres (NEGPEND) -> markbrowse -> inclui na
            negociação posicionada (NEGINCL). Mostra o log.
@author     Joni
@since      22/12/2026
@type       Static Function
@param      cAliasNg, character, temporária das negociações
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17NovPa( cAliasNg )
    Local aFil          := {}
    Local aLst          := {}
    Local aRec          := {}
    Local aRes          := {}
    Local cNum          := IIf( (cAliasNg)->( EoF() ), "", (cAliasNg)->P59_NUMNEG )
    Local cHoraIni      := ""
    Local nSaldo        := 0
    Local nI            := 0

    If !F17PodeNg( cNum ) .Or. !F17Aberta( cNum, "incluir parcelas" )
        Return Nil
    EndIf
    aFil                := F10SelFil( "Filiais da nova parcela" )
    If Len( aFil ) == 0
        Return Nil
    EndIf
    nSaldo              := F17Pend( aFil, aLst )
    If Len( aLst ) == 0
        F10Help( "Não há PR vinculadas e livres (fora de outra negociação) nas filiais selecionadas.", "Vincule PR à carta (PR Vinculadas > Vincular) ou selecione outras filiais." )
        Return Nil
    EndIf

    While .T.
        If F17MkPR( aLst, nSaldo, "Nova Parcela - negociação " + AllTrim( cNum ) ) <> 1
            Return Nil
        EndIf
        If F17Tot( aLst ) > 0
            Exit
        EndIf
        F10Help( "Nenhuma PR foi marcada.", "Marque as PR a incluir e confirme." )
    EndDo
    For nI := 1 To Len( aLst )
        If aLst[nI][1]
            aAdd( aRec, aLst[nI][10] )
        EndIf
    Next nI

    cHoraIni            := Time()
    FWMsgRun(,{ || aRes := U_F0122216( "NEGINCL", cNum, aRec ) }, "Incluindo as parcelas", "Aguarde...")
    F11Log( F17LogIt( "Inclusão de parcela", cNum, aRes, {}, cHoraIni ), "eic08_nova_parcela_" )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17PodeNg
            001079 r5: revisão ativa, carta não encerrada e negociação posicionada.
@author     Joni
@since      22/12/2026
@type       Static Function
@param      cNum, character, P59_NUMNEG
@return     logical, .T. pode seguir
/*/
//-------------------------------------------------------------------
Static Function F17PodeNg( cNum )

    If !Empty( P57->P57_BLOQRV ) .Or. F10Fim()
        F10Help( "Esta revisão não está ativa ou a carta está encerrada.", "Use a revisão ativa da carta." )
        Return .F.
    EndIf
    If Empty( cNum )
        F10Help( "Nenhuma negociação posicionada.", "Posicione a negociação no browse Negociações." )
        Return .F.
    EndIf

Return .T.
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Aberta
            001079 r5: a negociação está em aberto (nenhuma parcela liquidada)?
            Senão avisa.
@author     Joni
@since      22/12/2026
@type       Static Function
@param      cNum, character, P59_NUMNEG
@param      cAcao, character, texto da ação ("incluir parcelas")
@return     logical, .T. em aberto
/*/
//-------------------------------------------------------------------
Static Function F17Aberta( cNum, cAcao )
    Local aSit          := U_F0122216( "NEGSIT", cNum )

    If ValType( aSit ) == "A" .And. Len( aSit ) >= 1 .And. aSit[1] == "L"
        F10Help( "A negociação " + AllTrim( cNum ) + " está liquidada.", "Para " + cAcao + ", estorne a liquidação antes (Estornar Liquidação)." )
        Return .F.
    EndIf

Return .T.
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Estor
            Estornar: só itens liquidados (PA) e não associados a desembaraço;
            informa os que ficam presos, pede confirmação, NEGESTOR e log.
@author     Joni
@since      17/12/2026
@type       Static Function
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17Estor( cAliasCp, aIt )
    Local aRec          := {}
    Local aPresos       := {}
    Local aRes          := {}
    Local cNum          := IIf( (cAliasCp)->( EoF() ), "", (cAliasCp)->P59_NUMNEG )
    Local cMsg          := ""
    Local cHoraIni      := Time()
    Local lAssoc        := .F.
    Local nI            := 0

    For nI := 1 To Len( aIt )
        If aIt[nI][1]
            If aIt[nI][11] .Or. AllTrim( aIt[nI][10] ) <> "PA"
                lAssoc  := lAssoc .Or. aIt[nI][11]
                aAdd( aPresos, AllTrim(aIt[nI][3]) + " " + AllTrim(aIt[nI][4]) + "/" + AllTrim(aIt[nI][5]) +;
                               IIf( aIt[nI][11], " (associada a desembaraço)", " (não liquidada: nada a estornar)" ) )
            Else
                aAdd( aRec, aIt[nI][2] )
            EndIf
        EndIf
    Next nI

    If Len( aRec ) == 0
        F10Help( "Nenhuma parcela pode ser estornada." + IIf( Len(aPresos) > 0, CRLF + CRLF + ArrTokStr( aPresos, CRLF ), "" ),;
                 "Parcela associada a desembaraço: estorne a associação antes." )
        Return Nil
    EndIf
    cMsg                := cValToChar( Len(aRec) ) + " parcela(s) terão a liquidação estornada (PA -> PR)."
    If Len( aPresos ) > 0
        cMsg            += CRLF + CRLF + "Não serão estornadas:" + CRLF + ArrTokStr( aPresos, CRLF )
    EndIf
    If lAssoc
        cMsg            += CRLF + CRLF + "Estas parcelas estão associadas a desembaraço e não serão estornadas."
        If !MsgYesNo( cMsg + CRLF + CRLF + "Deseja estornar as demais?", "Atenção" )
            Return Nil
        EndIf
    ElseIf !MsgYesNo( cMsg + CRLF + CRLF + "Confirma o estorno?", "Atenção" )
        Return Nil
    EndIf

    FWMsgRun(,{ || aRes := U_F0122216( "NEGESTOR", cNum, aRec ) }, "Estornando a negociação", "Aguarde...")
    F11Log( F17LogIt( "Estorno", cNum, aRes, aPresos, cHoraIni ), "eic08_estorno_negociacao_" )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Desv
            Excluir Parcela (r5 item 2.2; antes Desvincular): só com a negociação
            em aberto; tira da negociação as parcelas marcadas (NEGDESV: a PR
            continua vinculada à carta e volta a ficar livre). Sem parcela na
            negociação, a biblioteca a exclui. Mostra o log.
@history    22/12/2026; Joni; 001079 r5: Excluir Parcela; recusa com a negociação liquidada; aviso quando todas saem.
@author     Joni
@since      17/12/2026
@type       Static Function
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17Desv( cAliasCp, aIt )
    Local aRec          := {}
    Local aRes          := {}
    Local cNum          := IIf( (cAliasCp)->( EoF() ), "", (cAliasCp)->P59_NUMNEG )
    Local cHoraIni      := Time()
    Local nAtv          := 0
    Local nI            := 0

    If !F17PodeNg( cNum ) .Or. !F17Aberta( cNum, "excluir parcelas" )
        Return Nil
    EndIf
    For nI := 1 To Len( aIt )
        If aIt[nI][2] > 0 .And. !( aIt[nI][13] == "D" )
            nAtv++
            If aIt[nI][1]
                aAdd( aRec, aIt[nI][2] )
            EndIf
        EndIf
    Next nI
    If Len( aRec ) == 0
        F10Help( "Nenhuma parcela foi marcada.", "Marque as parcelas a excluir da negociação." )
        Return Nil
    EndIf
    If !MsgYesNo( cValToChar( Len(aRec) ) + " parcela(s) serão excluídas da negociação " + AllTrim( cNum ) + " e continuarão vinculadas à carta (livres para outra negociação)." +;
                  IIf( Len( aRec ) >= nAtv, CRLF + CRLF + "Todas as parcelas foram marcadas: a negociação será excluída.", "" ) + CRLF + CRLF + "Confirma?", "Atenção" )
        Return Nil
    EndIf

    FWMsgRun(,{ || aRes := U_F0122216( "NEGDESV", cNum, aRec ) }, "Excluindo parcelas", "Aguarde...")
    F11Log( F17LogIt( "Exclusão de parcela", cNum, aRes, {}, cHoraIni ), "eic08_exclusao_parcela_" )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17VlBco
            001079 r5 item 3: VALID de Cod. Banco (nNiv 1), Agência (2) e Conta (3)
            nos dados da baixa: o banco (e a agência/conta, quando informadas)
            precisa existir na SA6 de ao menos uma filial das parcelas, e a conta
            não pode estar bloqueada (A6_BLOCKED = 1, mesmo teste do NEGBCO).
            Campo vazio passa (o Confirmar exige os três).
@author     Joni
@since      22/12/2026
@type       Static Function
@param      aFilMk, array, filiais das parcelas
@param      cBco, character, banco
@param      cAge, character, agência
@param      cCta, character, conta
@param      nNiv, numeric, 1 banco, 2 agência, 3 conta
@return     logical, .T. válido
/*/
//-------------------------------------------------------------------
Static Function F17VlBco( aFilMk, cBco, cAge, cCta, nNiv )
    Local aArea         := GetArea()
    Local aAreaSA6      := {}
    Local cChave        := ""
    Local lAchou        := .F.
    Local lBloq         := .F.
    Local lTemBlq       := .F.
    Local nI            := 0

    If Empty( cBco ) .Or. ( nNiv >= 2 .And. Empty( cAge ) ) .Or. ( nNiv == 3 .And. Empty( cCta ) )
        Return .T.
    EndIf

    DbSelectArea( "SA6" )
    aAreaSA6            := SA6->( GetArea() )
    lTemBlq             := SA6->( FieldPos( "A6_BLOCKED" ) ) > 0
    SA6->( DbSetOrder( 1 ) )    // A6_FILIAL+A6_COD+A6_AGENCIA+A6_NUMCON
    For nI := 1 To Len( aFilMk )
        cChave          := xFilial( "SA6", aFilMk[nI] ) + PadR( cBco, TamSX3("A6_COD")[1] )
        If nNiv >= 2
            cChave      += PadR( cAge, TamSX3("A6_AGENCIA")[1] )
        EndIf
        If nNiv == 3
            cChave      += PadR( cCta, TamSX3("A6_NUMCON")[1] )
        EndIf
        If SA6->( DbSeek( cChave ) )
            If nNiv == 3 .And. lTemBlq .And. SA6->A6_BLOCKED == "1"
                lBloq   := .T.
            Else
                lAchou  := .T.
                Exit
            EndIf
        EndIf
    Next nI
    RestArea( aAreaSA6 )
    RestArea( aArea )

    If !lAchou
        Do Case
            Case lBloq
                F10Help( "A conta " + AllTrim(cCta) + " (banco " + AllTrim(cBco) + ", agência " + AllTrim(cAge) + ") está bloqueada.", "Informe outra conta." )
            Case nNiv == 1
                F10Help( "Banco " + AllTrim(cBco) + " não cadastrado nas filiais das parcelas.", "Use a consulta (F3) do banco." )
            Case nNiv == 2
                F10Help( "Agência " + AllTrim(cAge) + " do banco " + AllTrim(cBco) + " não cadastrada nas filiais das parcelas.", "Use a consulta (F3) do banco." )
            Otherwise
                F10Help( "Conta " + AllTrim(cCta) + " (banco " + AllTrim(cBco) + ", agência " + AllTrim(cAge) + ") não cadastrada nas filiais das parcelas.", "Use a consulta (F3) do banco." )
        EndCase
    EndIf

Return lAchou
//-------------------------------------------------------------------
/*/{Protheus.doc} F17VlMot
            001079 r5 item 3: VALID do Motivo Baixa: precisa movimentar banco
            (MOTMOV, F7G/MovBcoBx, a mesma regra do Confirmar). Vazio passa (o
            Confirmar exige).
@author     Joni
@since      22/12/2026
@type       Static Function
@param      cMot, character, motivo de baixa
@return     logical, .T. válido
/*/
//-------------------------------------------------------------------
Static Function F17VlMot( cMot )

    If !Empty( cMot ) .And. !U_F0122216( "MOTMOV", cMot )
        F10Help( "O motivo de baixa " + AllTrim(cMot) + " não existe ou não movimenta banco.", "Selecione um motivo que movimente banco (consulta F3)." )
        Return .F.
    EndIf

Return .T.
//-------------------------------------------------------------------
/*/{Protheus.doc} F17Excl
            001079 r4 item 4: Excluir Negociação (posicionada no browse da tela
            Negociações da Carta de Crédito). Confirma com o resumo dos itens;
            a biblioteca (NEGEXCL) recusa tudo se algum PA estiver associado a
            desembaraço ou compensado, estorna os liquidados como o Estornar e
            apaga P59/P63; as PR continuam na carta. Mostra o log.
@author     Joni
@since      21/12/2026
@type       Static Function
@param      cAliasNg, character, temporária das negociações
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F17Excl( cAliasNg )
    Local aIt           := {}
    Local aRes          := {}
    Local cNum          := IIf( (cAliasNg)->( EoF() ), "", (cAliasNg)->P59_NUMNEG )
    Local cHoraIni      := Time()
    Local nLiq          := 0
    Local nI            := 0

    If !Empty( P57->P57_BLOQRV ) .Or. F10Fim()
        F10Help( "Esta revisão não está ativa ou a carta está encerrada.", "Use a revisão ativa da carta." )
        Return Nil
    EndIf
    If Empty( cNum )
        F10Help( "Nenhuma negociação posicionada.", "Posicione na negociação a excluir, no browse Negociações." )
        Return Nil
    EndIf

    aIt                 := U_F0122216( "NEGITENS", cNum )
    If ValType( aIt ) <> "A"
        aIt             := {}
    EndIf
    For nI := 1 To Len( aIt )
        If Len( aIt[nI] ) >= 12 .And. aIt[nI][12] == "L"
            nLiq++
        EndIf
    Next nI

    If !MsgYesNo( "Excluir a negociação " + AllTrim( cNum ) + " (" + cValToChar( Len(aIt) ) + " item(ns))?" + CRLF + CRLF +;
                  IIf( nLiq > 0, cValToChar( nLiq ) + " parcela(s) liquidada(s) terão a liquidação estornada (PA -> PR, com estorno contábil)." + CRLF, "" ) +;
                  "As PR continuam vinculadas à carta, livres para nova negociação." + CRLF +;
                  "Se algum PA estiver associado a desembaraço ou compensado, nada é feito." + CRLF +;
                  "Se o financeiro recusar no meio do estorno, o que já foi estornado fica estornado e o log mostra o que faltou." + CRLF + CRLF + "Confirma?", "Atenção" )
        Return Nil
    EndIf

    FWMsgRun(,{ || aRes := U_F0122216( "NEGEXCL", cNum ) }, "Excluindo a negociação", "Aguarde...")
    F11Log( F17LogIt( "Exclusão", cNum, aRes, {}, cHoraIni ), "eic08_exclusao_negociacao_" )

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} F17LogIt
            Log do Estornar/Desvincular (retorno {lOk, aLog} da biblioteca;
            aLog no formato do NEGOCIA: {cFilial, cParcela/título, lOk, cMsg}).
@author     Joni
@since      17/12/2026
@type       Static Function
@return     character, log
/*/
//-------------------------------------------------------------------
Static Function F17LogIt( cAcao, cNum, aRes, aPresos, cHoraIni )
    Local aLin          := {}
    Local aLog          := {}
    Local nI            := 0

    If ValType( aRes ) == "A" .And. Len( aRes ) >= 2 .And. ValType( aRes[2] ) == "A"
        aLog            := aRes[2]
    EndIf
    For nI := 1 To Len( aLog )
        aAdd( aLin, AllTrim( cValToChar( aLog[nI][1] ) ) + ";" + AllTrim( cValToChar( aLog[nI][2] ) ) + ";" +;
                    IIf( aLog[nI][3], "OK", "Falha" ) + ";" + AllTrim( cValToChar( aLog[nI][4] ) ) )
    Next nI
    For nI := 1 To Len( aPresos )
        aAdd( aLin, aPresos[nI] + ";Presa;" + IIf( "associada a desembaraço" $ aPresos[nI], "presa: associada a desembaraço", "Não processada" ) )
    Next nI

Return  "LOG de processamento " + cAcao + " de itens da Negociação L/C [F0122210]"                                       + CRLF +;
        "Data: " + DtoC( Date() ) + "|" + Time() + "| Usuário: " + RetCodUsr() + "-" + AllTrim( UsrRetName( RetCodUsr() ) )  + CRLF +;
        Replicate( "-", 80 )                                                                                                 + CRLF +;
        "Carta de Crédito: " + AllTrim(P57->P57_NUMLC) + "| Revisão: " + AllTrim(P57->P57_REVLC) + "| Negociação: " + AllTrim(cNum) + CRLF +;
        Replicate( "-", 80 )                                                                                                 + CRLF +;
        "Filial;Parcela/Título;Situação;Mensagem"                                                                            + CRLF +;
        ArrTokStr( aLin, CRLF )                                                                                              + CRLF +;
        Replicate( "-", 80 )                                                                                                 + CRLF +;
        "Resultado: " + IIf( ValType( aRes ) == "A" .And. Len( aRes ) >= 1 .And. aRes[1], "Concluído", "Com falha ou parcial" ) + CRLF +;
        "  Hora Inicio: " + cHoraIni + " | Hora Final: " + Time()
