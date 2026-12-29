//Bibliotecas
#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "FWBROWSE.CH"

// Situação da linha na seleção
#define F13_ABERTO  "Em aberto"
#define F13_LIQUID  "Liquidado"
// Ação 2 = Garantia (índice do F0121911): ação inicial da tela (chamado 001010: Claim, Garantia ou Reembolso)
#define F13_GARANT  2

Static __oMark  := Nil      // FWMarkBrowse da seleção
Static __cTmp   := ""       // alias da temporária
Static __oSay   := Nil      // rodapé com marcados e total
Static __oDlg   := Nil      // janela da seleção
Static __aFil   := {}       // últimos filtros usados (voltam preenchidos depois do Sair)
Static __nAcao  := F13_GARANT   // ação do lote em uso (1 Claim, 2 Garantia, 3 Reembolso), chamado 001010
Static __cNomFil := ""          // filial do lote e nome, para os títulos (chamado 001010 v2)

/*/{Protheus.doc} F0121913
    Liquidação/Estorno Garantia em lote, com log
    EIC09-ID01219 (MIT041 - Claim Garantia Reembolso), GAP ID 219

    Filial do lote (janela "Filiais", uma por lote) -> filtros (Ação, PO/PI,
    Chassis, Referência, Claim Number, NF Reembolso, Emissão de/até, Títulos
    Abertos, Títulos Liquidados; filtro em branco é ignorado) -> seleção no SE1 pelo
    prefixo do FS_C012191 + natureza e tipo do FS_C012193, só os títulos com
    P56 da ação Garantia (chamado 000985) -> FWMarkBrowse (não deixa marcar situações
    diferentes) -> Baixa ou Estorno, cada título numa transação própria pelo
    mesmo motor da tela (F0121911 "BAIXA"/"ESTBX") -> log texto na tela, com
    botão para o usuário salvar. Sair volta para os filtros.

    Tabelas SE1, SE5, P56, P55

@author     Joni
@since      20/10/2026
@version    12.1.2510
@type       User function
@history    20/10/2026; Joni; Criação (GAP EIC09 ID 219 - MIT041 Claim, Garantia e Reembolso).
@history    10/11/2026; Joni; Retorno da CAOA: banco, agência e conta da baixa do lote obrigatórios só quando
            o motivo movimenta banco (Dação não), como no Repatriamento.
@history    18/11/2026; Joni; Chamado 000985: a seleção mostra só os títulos com P56_ACAO = "Garantia"; título
            incluído direto no Financeiro com prefixo EIC (sem P56) deixa de aparecer.
@history    19/11/2026; Joni; Chamado 000990: colunas Nome do Cliente, Vencimento e Moeda na seleção; "Valor da
            Baixa" sem "(= saldo)"; títulos de moedas diferentes no mesmo lote, com total por moeda no rodapé;
            dados da baixa como a Liquidação do Repatriamento (Contrato, Banco, Agência, Conta, Motivo, Data
            da Baixa e, por moeda marcada, Moeda, Valor e Taxa Contratada; sem Referência e PO). A taxa
            contratada da moeda vai para a baixa de cada título (antes: taxa do dia).
@history    19/11/2026; Joni; Chamado 000990, retorno do Alexandre (14:33): só títulos da mesma moeda no lote.
            A marcação recusa título de outra moeda com mensagem; "marcar todos" marca só a moeda (e a
            situação) já marcada ou, sem nada marcado, a do título posicionado; rodapé com o total da moeda
            do lote; dados da baixa com uma única Moeda/Valor/Taxa Contratada, na ordem do Repatriamento.
@history    25/11/2026; Joni; Chamado 001010 (Alexandre): baixa aglutinada também para Claim e Reembolso. Nos
            parâmetros, opção Ação (Claim, Garantia, Reembolso; uma por vez, começa em Garantia): a seleção traz
            só os títulos da ação escolhida (P56_ACAO e o parâmetro de natureza/tipo da ação), com as mesmas
            regras de lote (mesma situação e mesma moeda) e o mesmo motor de baixa e estorno.
@history    27/11/2026; Joni; Chamado 001010 versão 2 (Érika e Alexandre, 27/11): (1) filtros Claim Number e NF
            Reembolso nos parâmetros; Data Emissão de/até começam vazias (cada abertura da rotina começa com os
            filtros limpos); (2) lote de uma filial só, escolhida antes da execução na janela "Filiais" (as
            filiais da empresa que o usuário acessa, como a janela padrão): seleção, baixa e estorno rodam na
            filial escolhida (cFilAnt trocado durante o lote e devolvido no fim); cancelar os parâmetros volta
            para a escolha da filial; (3) colunas de identificação do processo conforme a ação: Claim = Claim
            Number, PO/PI, HAWB e Invoice; Reembolso = NF/Série, PO/PI, HAWB e Invoice; Garantia como antes
            (Chassis e Referência). Coluna Filial = filial do processo (P56), já que o Contas a Receber é
            compartilhado na empresa.
@history    01/12/2026; Joni; Chamado 001010 versão 3 (Érika e Alexandre, 01/12): seleção sem a coluna Filial (a
            filial do lote já está no título da janela) e colunas de identificação, Nome do Cliente e Valor da
            Baixa mais estreitas, para Emissão, Vencimento, Moeda e Valor da Baixa aparecerem sem arrastar a
            largura dos campos; a rolagem horizontal da grade continua para as telas menores.
@history    09/12/2026; Joni; Chamado 001055 (Érika): conversão para reais na liquidação e no estorno. Dados da
            baixa com o campo Valor em R$ (valor x Taxa Contratada, recalculado ao digitar a taxa); Estorno com
            tela de conferência (moeda, valor, taxa e valor em R$ da liquidação) antes da confirmação; seleção
            com as colunas Taxa e Valor R$ do título liquidado, que passa a mostrar o valor baixado (antes 0,00);
            log da baixa e do estorno com a taxa e o valor em R$.
/*/
User Function F0121913()
    Local aPar      := {}
    Local aFil      := {}
    Local aFiliais  := F13Filiais()
    Local cFilBkp   := cFilAnt
    Local cFilLot   := ""
    Local nRecSM0   := SM0->(RecNo())

    __aFil          := {}       // chamado 001010 v2: cada abertura começa com os filtros limpos (datas vazias)

    // Chamado 001010 v2: lote de uma filial só, escolhida antes da execução (janela "Filiais"). Cancelar a
    // escolha encerra; com uma filial só, não há o que escolher
    While .T.
        cFilLot     := F13SelFil(aFiliais)
        If Empty(cFilLot)
            Exit
        EndIf
        F13TrocFil(cFilLot)

        // Sair da seleção volta para os filtros; cancelar os filtros volta para a escolha da filial
        While .T.
            aFil    := F13Filtro()
            If !aFil[1]
                Exit
            EndIf
            // Chamado 001010: parâmetros (prefixo, natureza e tipo) da ação escolhida
            __nAcao := aFil[9]
            aPar    := U_F0121911("PARAM", __nAcao)
            If !aPar[1]
                Help(,, "F0121913",, aPar[6], 1, 0,,,,,, {aPar[7]})
                Loop
            EndIf
            F13Tela(aPar, aFil)
        EndDo

        F13TrocFil(cFilBkp)
        If Len(aFiliais) <= 1
            Exit
        EndIf
    EndDo

    F13TrocFil(cFilBkp)
    SM0->(DbGoTo(nRecSM0))
    __nAcao         := F13_GARANT
    __cNomFil       := ""

Return Nil
/*/{Protheus.doc} F13Filiais
    Filiais da empresa logada que o usuário acessa (FWLoadSM0: 1 grupo, 2 código,
    3 empresa, 4 unidade, 5 filial, 7 nome, 11 acesso do usuário). Chamado 001010 v2.

@author Joni
@since  27/11/2026
@type   Static Function
@return array, {{cCodigo, cEmpresa, cUnidade, cFilial, cNome}, ...}
/*/
Static Function F13Filiais()
    Local aSM0      := FWLoadSM0()
    Local aRet      := {}
    Local nI        := 0
    Local lAcesso   := .T.

    For nI := 1 To Len(aSM0)
        If AllTrim(aSM0[nI][1]) <> AllTrim(cEmpAnt)
            Loop
        EndIf
        lAcesso     := Len(aSM0[nI]) < 11 .Or. ValType(aSM0[nI][11]) <> "L" .Or. aSM0[nI][11]
        If lAcesso
            aAdd(aRet, {aSM0[nI][2], aSM0[nI][3], aSM0[nI][4], aSM0[nI][5], AllTrim(aSM0[nI][7])})
        EndIf
    Next nI

    If Len(aRet) == 0     // sem a lista do SM0: só a filial logada
        aAdd(aRet, {cFilAnt, "", "", "", AllTrim(FWFilialName(cEmpAnt, cFilAnt))})
    EndIf

Return aRet
/*/{Protheus.doc} F13SelFil
    Janela "Filiais" (uma filial por lote, chamado 001010 v2): Código, Empresa,
    Unidade, Filial e Nome, como a janela padrão de filiais; OK ou duplo clique
    escolhem, Cancelar encerra. Com uma filial só, devolve ela sem janela.

@author Joni
@since  27/11/2026
@type   Static Function
@param  aFiliais, array, F13Filiais
@return character, filial escolhida (vazio = cancelou)
/*/
Static Function F13SelFil(aFiliais)
    Local aCols     := {}
    Local cRet      := ""
    Local oDlg      := Nil
    Local oPanel    := Nil
    Local oBrw      := Nil
    Local nLarg     := 760
    Local nAltu     := 380
    Local bOk       := {|| cRet := aFiliais[Max(oBrw:At(), 1)][1], oDlg:End()}

    If Len(aFiliais) == 1
        Return aFiliais[1][1]
    EndIf

    Define MsDialog oDlg Title "Filiais" From 0, 0 To nAltu, nLarg Pixel

        oPanel      := tPanel():New(001, 001, '', oDlg, , , , , , (nLarg/2) - 2, (nAltu/2) - 24)

        oBrw        := FWBrowse():New(oPanel)
        oBrw:SetDataArray()
        oBrw:SetArray(aFiliais)
        oBrw:DisableConfig()
        oBrw:DisableReport()
        oBrw:SetDescription("Liquidação/Estorno em Lote - escolha a filial do lote")
        aAdd(aCols, F13ColFil("Código" , {|| aFiliais[Max(oBrw:At(), 1)][1]}, 12))
        aAdd(aCols, F13ColFil("Empresa", {|| aFiliais[Max(oBrw:At(), 1)][2]}, 6))
        aAdd(aCols, F13ColFil("Unidade", {|| aFiliais[Max(oBrw:At(), 1)][3]}, 6))
        aAdd(aCols, F13ColFil("Filial" , {|| aFiliais[Max(oBrw:At(), 1)][4]}, 6))
        aAdd(aCols, F13ColFil("Nome"   , {|| aFiliais[Max(oBrw:At(), 1)][5]}, 40))
        oBrw:SetColumns(aCols)
        oBrw:SetDoubleClick(bOk)
        oBrw:Activate()

        TButton():New((nAltu/2) - 20, 006, "OK"      , oDlg, bOk             , 50, 14, , , , .T.)
        TButton():New((nAltu/2) - 20, 062, "Cancelar", oDlg, {|| oDlg:End()} , 50, 14, , , , .T.)

    Activate MsDialog oDlg Centered

Return cRet
/*/{Protheus.doc} F13ColFil
    Coluna da janela "Filiais".

@author Joni
@since  27/11/2026
@type   Static Function
@return object, FWBrwColumn
/*/
Static Function F13ColFil(cTitulo, bDado, nTam)
    Local oCol      := FWBrwColumn():New()

    oCol:SetTitle(cTitulo)
    oCol:SetData(bDado)
    oCol:SetType("C")
    oCol:SetSize(nTam)
    oCol:SetDecimal(0)
    oCol:SetPicture("")
    oCol:SetAlign(CONTROL_ALIGN_LEFT)

Return oCol
/*/{Protheus.doc} F13TrocFil
    Troca a filial corrente (cFilAnt, cNumEmp e SM0) para o lote; a mesma rotina
    devolve a filial logada no fim (chamado 001010 v2).

@author Joni
@since  27/11/2026
@type   Static Function
@param  cFil, character, filial
@return nil
/*/
Static Function F13TrocFil(cFil)

    cFilAnt         := PadR(cFil, Len(cFilAnt))
    If Type("cNumEmp") == "C"
        cNumEmp     := cEmpAnt + cFilAnt
    EndIf
    SM0->(DbSeek(cEmpAnt + cFilAnt))
    __cNomFil       := AllTrim(cFilAnt) + " " + AllTrim(FWFilialName(cEmpAnt, cFilAnt))

Return Nil
/*/{Protheus.doc} F13Tit
    Título das janelas e avisos com a ação do lote (chamado 001010).

@author Joni
@since  25/11/2026
@type   Static Function
@return character
/*/
Static Function F13Tit()
Return "Liquidação/Estorno em Lote - " + F13AcTxt() + IIf(Empty(__cNomFil), "", " - Filial " + __cNomFil)
/*/{Protheus.doc} F13AcTxt
    Texto da ação do lote (Claim, Garantia ou Reembolso).

@author Joni
@since  25/11/2026
@type   Static Function
@return character
/*/
Static Function F13AcTxt()
    Local aAcoes    := U_F0121911("ACOES")
Return aAcoes[IIf(__nAcao >= 1 .And. __nAcao <= 3, __nAcao, F13_GARANT)]
/*/{Protheus.doc} F13Filtro
    Tela de filtros (ParamBox).

@author Joni
@since  20/10/2026
@type   Static Function
@return array, {lOk, cPO, cChassi, cRefer, dDe, dAte, lAbertos, lLiquidados, nAcao, cNrClaim, cNFReemb}
/*/
Static Function F13Filtro()
    Local aPar      := {}
    Local aRet      := {}
    Local aIni      := {}
    Local nAcao     := 0

    If Len(__aFil) == 11
        aIni        := __aFil
    Else
        // Chamado 001010 v2: Data Emissão de/até começam vazias (antes: primeiro e último dia do mês)
        aIni        := {.T., Space(F13Tam("P56_PO_NUM", 30)), Space(F13Tam("P56_CHASSI", 17)), Space(F13Tam("P56_REFERE", 50)), ;
                        CToD(""), CToD(""), .T., .F., F13_GARANT, Space(F13Tam("P56_NRCLAI", 30)), Space(F13Tam("P56_REEMBO", 20))}
    EndIf

    // Chamado 001010: ação do lote em opções (uma por vez): Claim, Garantia ou Reembolso
    aAdd(aPar, {3, "Ação"              , aIni[9], U_F0121911("ACOES"), 120, "", .T.})
    aAdd(aPar, {1, "PO/PI"             , aIni[2], "@!", "", "SW2", "", 100, .F.})
    aAdd(aPar, {1, "Chassis"           , aIni[3], "@!", "", ""   , "", 90 , .F.})
    aAdd(aPar, {1, "Referência"        , aIni[4], ""  , "", ""   , "", 120, .F.})
    // Chamado 001010 v2: Claim Number (ação Claim) e NF Reembolso (ação Reembolso); parte do texto
    aAdd(aPar, {1, "Claim Number"      , aIni[10], "" , "", ""   , "", 120, .F.})
    aAdd(aPar, {1, "NF Reembolso"      , aIni[11], "" , "", ""   , "", 90 , .F.})
    aAdd(aPar, {1, "Data Emissão de"   , aIni[5], ""  , "", ""   , "", 60 , .F.})
    aAdd(aPar, {1, "Data Emissão até"  , aIni[6], ""  , "", ""   , "", 60 , .F.})
    aAdd(aPar, {4, "Títulos Abertos"   , aIni[7], "Títulos Abertos"    , 90, "", .F.})
    aAdd(aPar, {4, "Títulos Liquidados", aIni[8], "Títulos Liquidados" , 90, "", .F.})

    If ParamBox(aPar, IIf(Empty(__cNomFil), "Liquidação/Estorno em Lote - Parâmetros", "Parâmetros do Lote - Filial " + __cNomFil), ;
            @aRet, , , .T., , , , , .F., .F.)
        nAcao       := IIf(ValType(aRet[1]) == "N", aRet[1], Val(cValToChar(aRet[1])))
        If nAcao < 1 .Or. nAcao > 3
            nAcao   := F13_GARANT
        EndIf
        __aFil      := {.T., aRet[2], aRet[3], aRet[4], aRet[7], aRet[8], aRet[9], aRet[10], nAcao, aRet[5], aRet[6]}
        Return __aFil
    EndIf

Return {.F., "", "", "", CToD(""), CToD(""), .F., .F., F13_GARANT, "", ""}
/*/{Protheus.doc} F13Tam
    Tamanho do campo no SX3 (ou o padrão, quando o campo não existe neste
    ambiente). Chamado 001010 v2.

@author Joni
@since  27/11/2026
@type   Static Function
@param  cCampo, character, campo
@param  nPadrao, numeric, tamanho sem o campo
@return numeric
/*/
Static Function F13Tam(cCampo, nPadrao)
    Local nTam      := GetSX3Cache(cCampo, "X3_TAMANHO")

    If ValType(nTam) <> "N" .Or. nTam <= 0
        nTam        := nPadrao
    EndIf

Return nTam
/*/{Protheus.doc} F13Tela
    Seleção dos títulos (FWMarkBrowse sobre temporária).

@author Joni
@since  20/10/2026
@type   Static Function
@param  aPar, array, parâmetros da Garantia (F0121911 "PARAM")
@param  aFil, array, filtros
@return nil
/*/
Static Function F13Tela(aPar, aFil)
    Local aCampos   := {}
    Local aColunas  := {}
    Local aTamanho  := MsAdvSize()
    Local nJanLarg  := aTamanho[5]
    Local nJanAltu  := aTamanho[6]
    Local nTamCha   := IIf(SE1->(FieldPos("E1_XCHASSI")) > 0, TamSX3("E1_XCHASSI")[1], TamSX3("P56_CHASSI")[1])
    Local nTamRef   := IIf(SE1->(FieldPos("E1_XREFER")) > 0, TamSX3("E1_XREFER")[1], TamSX3("P56_REFERE")[1])
    Local nQtd      := 0
    Local oTemp     := Nil
    Local oPanGrid  := Nil
    Local oPanRod   := Nil
    Local oFontGrid := TFont():New("Tahoma", , -14)

    __cTmp          := GetNextAlias()

    aAdd(aCampos, {"OK"        , "C", 2                         , 0})
    aAdd(aCampos, {"STATUS"    , "C", 10                        , 0})
    aAdd(aCampos, {"FILIAL"    , "C", FWSizeFilial()            , 0})
    aAdd(aCampos, {"PREFIXO"   , "C", TamSX3("E1_PREFIXO")[1]   , 0})
    aAdd(aCampos, {"NUMERO"    , "C", TamSX3("E1_NUM")[1]       , 0})
    aAdd(aCampos, {"PARCELA"   , "C", TamSX3("E1_PARCELA")[1]   , 0})
    aAdd(aCampos, {"TIPO"      , "C", TamSX3("E1_TIPO")[1]      , 0})
    aAdd(aCampos, {"CHASSI"    , "C", nTamCha                   , 0})
    aAdd(aCampos, {"REFER"     , "C", nTamRef                   , 0})
    // Chamado 001010 v2: identificação do processo no Claim e no Reembolso (P56)
    aAdd(aCampos, {"NRCLAI"    , "C", F13Tam("P56_NRCLAI", 30)  , 0})
    aAdd(aCampos, {"NFREE"     , "C", F13Tam("P56_REEMBO", 20) + F13Tam("P56_REESER", 3) + 1, 0})
    aAdd(aCampos, {"PONUM"     , "C", F13Tam("P56_PO_NUM", 30)  , 0})
    aAdd(aCampos, {"HAWB"      , "C", F13Tam("P56_W6HAWB", 17)  , 0})
    aAdd(aCampos, {"INVOIC"    , "C", F13Tam("P56_INVOIC", 30)  , 0})
    aAdd(aCampos, {"CLIENTE"   , "C", TamSX3("E1_CLIENTE")[1]   , 0})
    aAdd(aCampos, {"LOJA"      , "C", TamSX3("E1_LOJA")[1]      , 0})
    aAdd(aCampos, {"NOMCLI"    , "C", TamSX3("A1_NOME")[1]      , 0})
    aAdd(aCampos, {"EMISSAO"   , "D", 8                         , 0})
    aAdd(aCampos, {"VENCTO"    , "D", 8                         , 0})
    aAdd(aCampos, {"MOEDA"     , "N", 2                         , 0})
    aAdd(aCampos, {"SIMB"      , "C", 5                         , 0})
    aAdd(aCampos, {"VALOR"     , "N", TamSX3("E1_SALDO")[1]     , TamSX3("E1_SALDO")[2]})
    // Chamado 001055: taxa e valor em R$ da liquidação (só nos títulos liquidados)
    aAdd(aCampos, {"TAXA"      , "N", TamSX3("P56_E1TAXA")[1]   , TamSX3("P56_E1TAXA")[2]})
    aAdd(aCampos, {"VLRRS"     , "N", TamSX3("E1_VLCRUZ")[1]    , TamSX3("E1_VLCRUZ")[2]})
    aAdd(aCampos, {"RECSE1"    , "N", 15                        , 0})

    oTemp           := FWTemporaryTable():New(__cTmp)
    oTemp:SetFields(aCampos)
    oTemp:Create()

    FWMsgRun(, {|| nQtd := F13Carga(aPar, aFil)}, "Aguarde", "Selecionando os títulos de " + F13AcTxt() + "...")

    If nQtd == 0
        FWAlertWarning("Nenhum título de " + F13AcTxt() + " encontrado com os filtros informados.", F13Tit())
        oTemp:Delete()
        Return Nil
    EndIf

    aColunas        := F13Colunas(nTamCha, nTamRef)

    DEFINE MSDIALOG __oDlg TITLE F13Tit() + ' - Seleção' FROM 000, 000 TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL

        oPanGrid    := tPanel():New(001, 001, '', __oDlg, , , , RGB(000,000,000), RGB(254,254,254), (nJanLarg/2)-1, (nJanAltu/2) - 22)
        oPanRod     := tPanel():New((nJanAltu/2) - 20, 001, '', __oDlg, , , , RGB(000,000,000), RGB(240,240,240), (nJanLarg/2)-1, 19)
        __oSay      := TSay():New(004, 006, {|| F13TxtTot()}, oPanRod, , oFontGrid, , , , .T., , , (nJanLarg/2) - 20, 12)

        __oMark     := FWMarkBrowse():New()
        __oMark:SetAlias(__cTmp)
        __oMark:SetDescription(F13AcTxt() + IIf(Empty(__cNomFil), "", ' - filial ' + __cNomFil) + ' - prefixo ' + aPar[2] + ;
                               ', natureza ' + aPar[3] + ', tipo ' + aPar[4])
        __oMark:DisableFilter()
        __oMark:DisableConfig()
        __oMark:DisableSaveConfig()
        __oMark:SetFontBrowse(oFontGrid)
        __oMark:SetFieldMark('OK')
        __oMark:SetTemporary(.T.)
        __oMark:SetColumns(aColunas)
        __oMark:SetIgnoreARotina(.T.)
        __oMark:SetMenuDef("")
        __oMark:SetAfterMark({|| F13AposMar()})
        __oMark:SetAllMark({|| F13MarcaTd()})
        //Um botão por operação principal (3, 4, 2): os três ficam na barra
        __oMark:AddButton("Baixa"   , {|| F13Proc("B")}, , 3)
        __oMark:AddButton("Estorno" , {|| F13Proc("E")}, , 4)
        __oMark:AddButton("Sair"    , {|| __oDlg:End()}, , 2)
        __oMark:SetOwner(oPanGrid)
        __oMark:Activate()

    ACTIVATE MsDialog __oDlg CENTERED

    __oMark:DeActivate()
    oTemp:Delete()
    __oMark         := Nil
    __oSay          := Nil
    __oDlg          := Nil

Return Nil
/*/{Protheus.doc} F13Carga
    Popula a temporária com os títulos da ação no SE1 (prefixo + natureza + tipo
    da ação) que têm P56 da ação na filial do lote. PO pela P56 quando existir.
    Em aberto = sem baixa (saldo = valor); Liquidado = saldo zero.
    Chamado 001010 v2: a P56 entra por junção (uma linha por título, a de maior
    R_E_C_N_O_), com os filtros Claim Number e NF Reembolso e os dados de
    identificação do processo (Claim Number, NF/Série, PO/PI, HAWB, Invoice).
    A P56 é exclusiva por filial e o SE1 é compartilhado na empresa: a filial
    do lote vem do xFilial("P56") da filial escolhida.

@author Joni
@since  20/10/2026
@type   Static Function
@return numeric, quantidade de linhas
/*/
Static Function F13Carga(aPar, aFil)
    Local aArea     := GetArea()
    Local cAlias    := ""
    Local cQuery    := ""
    Local lCha      := .F.
    Local lRef      := .F.
    Local lNrCla    := .F.
    Local lSerie    := .F.
    Local lInvoic   := .F.
    Local lAbe      := aFil[7]
    Local lLiq      := aFil[8]
    Local nQtd      := 0

    DbSelectArea("SE1")
    DbSelectArea("P56")
    RestArea(aArea)
    lCha            := SE1->(FieldPos("E1_XCHASSI")) > 0
    lRef            := SE1->(FieldPos("E1_XREFER")) > 0
    lNrCla          := P56->(FieldPos("P56_NRCLAI")) > 0
    lSerie          := P56->(FieldPos("P56_REESER")) > 0
    lInvoic         := P56->(FieldPos("P56_INVOIC")) > 0

    If !lAbe .And. !lLiq    // nenhum marcado: filtro em branco é ignorado
        lAbe        := .T.
        lLiq        := .T.
    EndIf

    cQuery          := " SELECT SE1.R_E_C_N_O_ RECSE1, SE1.E1_FILIAL, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO, "
    cQuery          += "        SE1.E1_CLIENTE, SE1.E1_LOJA, SE1.E1_EMISSAO, SE1.E1_VENCTO, SE1.E1_MOEDA, SE1.E1_VALOR, SE1.E1_SALDO, "
    cQuery          += "        COALESCE(SA1.A1_NOME, ' ') A1_NOME, P5X.RECP56 "
    cQuery          += IIf(lCha, ", SE1.E1_XCHASSI ", "")
    cQuery          += IIf(lRef, ", SE1.E1_XREFER ", "")
    cQuery          += "   FROM " + RetSqlName("SE1") + " SE1 "
    // Chamado 000985 (18/11/2026): só o título com P56 da ação (P56_ACAO). Título sem P56 (incluído direto
    // no Financeiro com prefixo EIC) e título com P56 de outra ação ficam fora.
    // Chamado 001010 v2: P56 da filial do lote, com os filtros do processo, uma linha por título
    cQuery          += "  INNER JOIN ( SELECT P56.P56_E1PREF, P56.P56_E1NUM, P56.P56_E1PARC, P56.P56_E1TIPO, MAX(P56.R_E_C_N_O_) RECP56 "
    cQuery          += "                 FROM " + RetSqlName("P56") + " P56 "
    cQuery          += "                WHERE P56.P56_FILIAL = '" + xFilial("P56") + "' "
    // Chamado 001010: a ação escolhida no filtro (Claim, Garantia ou Reembolso)
    cQuery          += "                  AND RTRIM(P56.P56_ACAO) = '" + F13AcTxt() + "' "
    If !Empty(aFil[2])
        cQuery      += "                  AND P56.P56_PO_NUM = '" + PadR(aFil[2], TamSX3("P56_PO_NUM")[1]) + "' "
    EndIf
    If !Empty(aFil[10])
        If lNrCla
            cQuery  += "                  AND UPPER(P56.P56_NRCLAI) LIKE '%" + Upper(F13Sql(aFil[10])) + "%' "
        Else
            cQuery  += "                  AND 1 = 0 "     // ambiente sem o campo Claim Number: nenhum título atende ao filtro
        EndIf
    EndIf
    If !Empty(aFil[11])
        cQuery      += "                  AND UPPER(P56.P56_REEMBO) LIKE '%" + Upper(F13Sql(aFil[11])) + "%' "
    EndIf
    cQuery          += "                  AND P56.D_E_L_E_T_ = ' ' "
    cQuery          += "                GROUP BY P56.P56_E1PREF, P56.P56_E1NUM, P56.P56_E1PARC, P56.P56_E1TIPO ) P5X "
    cQuery          += "     ON P5X.P56_E1PREF = SE1.E1_PREFIXO "
    cQuery          += "    AND P5X.P56_E1NUM  = SE1.E1_NUM "
    cQuery          += "    AND P5X.P56_E1PARC = SE1.E1_PARCELA "
    cQuery          += "    AND P5X.P56_E1TIPO = SE1.E1_TIPO "
    // Chamado 000990: nome do cliente na seleção
    cQuery          += "   LEFT JOIN " + RetSqlName("SA1") + " SA1 "
    cQuery          += "     ON SA1.A1_FILIAL  = '" + xFilial("SA1") + "' "
    cQuery          += "    AND SA1.A1_COD     = SE1.E1_CLIENTE "
    cQuery          += "    AND SA1.A1_LOJA    = SE1.E1_LOJA "
    cQuery          += "    AND SA1.D_E_L_E_T_ = ' ' "
    cQuery          += "  WHERE SE1.E1_FILIAL  = '" + xFilial("SE1") + "' "
    cQuery          += "    AND SE1.E1_PREFIXO = '" + PadR(aPar[2], TamSX3("E1_PREFIXO")[1]) + "' "
    cQuery          += "    AND SE1.E1_NATUREZ = '" + PadR(aPar[3], TamSX3("E1_NATUREZ")[1]) + "' "
    cQuery          += "    AND SE1.E1_TIPO    = '" + PadR(aPar[4], TamSX3("E1_TIPO")[1]) + "' "
    cQuery          += "    AND SE1.D_E_L_E_T_ = ' ' "
    If lAbe .And. lLiq
        cQuery      += "    AND ( ( SE1.E1_SALDO = SE1.E1_VALOR AND SE1.E1_SALDO > 0 ) OR SE1.E1_SALDO = 0 ) "
    ElseIf lAbe
        cQuery      += "    AND SE1.E1_SALDO = SE1.E1_VALOR AND SE1.E1_SALDO > 0 "
    Else
        cQuery      += "    AND SE1.E1_SALDO = 0 "
    EndIf
    If !Empty(aFil[3]) .And. lCha
        cQuery      += "    AND SE1.E1_XCHASSI LIKE '%" + F13Sql(aFil[3]) + "%' "
    EndIf
    If !Empty(aFil[4]) .And. lRef
        cQuery      += "    AND SE1.E1_XREFER LIKE '%" + F13Sql(aFil[4]) + "%' "
    EndIf
    If !Empty(aFil[5])
        cQuery      += "    AND SE1.E1_EMISSAO >= '" + DToS(aFil[5]) + "' "
    EndIf
    If !Empty(aFil[6])
        cQuery      += "    AND SE1.E1_EMISSAO <= '" + DToS(aFil[6]) + "' "
    EndIf
    cQuery          += "  ORDER BY SE1.E1_EMISSAO, SE1.E1_NUM, SE1.E1_PARCELA "

    cAlias          := MPSysOpenQuery(ChangeQuery(cQuery))

    While (cAlias)->(!Eof())
        nQtd++
        P56->(DbGoTo((cAlias)->RECP56))
        RecLock(__cTmp, .T.)
            (__cTmp)->OK        := Space(2)
            (__cTmp)->STATUS    := IIf((cAlias)->E1_SALDO == 0, F13_LIQUID, F13_ABERTO)
            // Chamado 001010 v2: filial do processo (P56); o Contas a Receber é compartilhado na empresa
            (__cTmp)->FILIAL    := P56->P56_FILIAL
            (__cTmp)->PREFIXO   := (cAlias)->E1_PREFIXO
            (__cTmp)->NUMERO    := (cAlias)->E1_NUM
            (__cTmp)->PARCELA   := (cAlias)->E1_PARCELA
            (__cTmp)->TIPO      := (cAlias)->E1_TIPO
            (__cTmp)->CHASSI    := IIf(lCha, (cAlias)->E1_XCHASSI, "")
            (__cTmp)->REFER     := IIf(lRef, (cAlias)->E1_XREFER, "")
            (__cTmp)->NRCLAI    := IIf(lNrCla, P56->P56_NRCLAI, "")
            (__cTmp)->NFREE     := AllTrim(P56->P56_REEMBO) + IIf(lSerie .And. !Empty(P56->P56_REESER), "/" + AllTrim(P56->P56_REESER), "")
            (__cTmp)->PONUM     := P56->P56_PO_NUM
            (__cTmp)->HAWB      := P56->P56_W6HAWB
            (__cTmp)->INVOIC    := IIf(lInvoic, P56->P56_INVOIC, "")
            (__cTmp)->CLIENTE   := (cAlias)->E1_CLIENTE
            (__cTmp)->LOJA      := (cAlias)->E1_LOJA
            (__cTmp)->NOMCLI    := (cAlias)->A1_NOME
            (__cTmp)->EMISSAO   := IIf(ValType((cAlias)->E1_EMISSAO) == "D", (cAlias)->E1_EMISSAO, SToD((cAlias)->E1_EMISSAO))
            (__cTmp)->VENCTO    := IIf(ValType((cAlias)->E1_VENCTO) == "D", (cAlias)->E1_VENCTO, SToD((cAlias)->E1_VENCTO))
            (__cTmp)->MOEDA     := Max((cAlias)->E1_MOEDA, 1)
            (__cTmp)->SIMB      := F13Simb((cAlias)->E1_MOEDA)
            (__cTmp)->VALOR     := (cAlias)->E1_SALDO       //Valor da Baixa = saldo, na moeda do título (não editável)
            (__cTmp)->RECSE1    := (cAlias)->RECSE1
        (__cTmp)->(MsUnlock())
        // Chamado 001055: liquidado mostra o valor baixado (a liquidação é sempre total), a taxa e o valor em R$
        If (cAlias)->E1_SALDO == 0
            F13AtuLin((cAlias)->RECSE1, (cAlias)->RECP56)
        EndIf
        (cAlias)->(DbSkip())
    EndDo
    (cAlias)->(DbCloseArea())

    (__cTmp)->(DbGoTop())

Return nQtd
/*/{Protheus.doc} F13AtuLin
    Chamado 001055 (Érika, 09/12/2026): valor, taxa e valor em R$ da linha
    posicionada da seleção, pela situação atual do título. Liquidado: Valor
    da Baixa = valor do título (a liquidação do EIC09 é sempre total), taxa
    e valor em R$ da liquidação (F0121911 "VLRBX"). Em aberto: saldo, sem
    taxa nem valor em R$ (a taxa só existe na liquidação).

@author Joni
@since  09/12/2026
@type   Static Function
@param  nRecSE1, numeric, RecNo do título
@param  nRecP56, numeric, RecNo da P56 (Nil = procura)
@return nil
/*/
Static Function F13AtuLin(nRecSE1, nRecP56)
    Local aAreaE1   := SE1->(GetArea())
    Local aVlr      := {0, 0}
    Local nValor    := 0

    SE1->(DbGoTo(nRecSE1))
    If SE1->(Eof())
        RestArea(aAreaE1)
        Return Nil
    EndIf

    If SE1->E1_SALDO == 0
        nValor      := SE1->E1_VALOR
        aVlr        := U_F0121911("VLRBX", nRecSE1, nRecP56)
    Else
        nValor      := SE1->E1_SALDO
    EndIf

    RecLock(__cTmp, .F.)
        (__cTmp)->VALOR     := nValor
        (__cTmp)->TAXA      := aVlr[1]
        (__cTmp)->VLRRS     := aVlr[2]
    (__cTmp)->(MsUnlock())

    RestArea(aAreaE1)

Return Nil
/*/{Protheus.doc} F13Sql
    Texto do filtro seguro para a query.

@author Joni
@since  20/10/2026
@type   Static Function
@return character
/*/
Static Function F13Sql(cTexto)
Return StrTran(StrTran(AllTrim(cTexto), "'", "''"), "%", "")
/*/{Protheus.doc} F13Colunas
    Colunas da seleção (Prévia: Status, Filial, Prefixo, Título, Parc, Tipo,
    Chassis, Referência, Cliente, Loja, Emissão, Valor da Baixa; chamado
    000990: + Nome do Cliente, Vencimento e Moeda). Chamado 001010 v2: no
    Claim, Claim Number, PO/PI, HAWB e Invoice no lugar de Chassis e
    Referência; no Reembolso, NF/Série, PO/PI, HAWB e Invoice. Chamado 001010
    v3: sem a coluna Filial e com as colunas mais estreitas, para o Valor da
    Baixa aparecer sem arrastar a largura dos campos.

@author Joni
@since  20/10/2026
@type   Static Function
@return array, FWBrwColumn
/*/
Static Function F13Colunas(nTamCha, nTamRef)
    Local aEstrut   := {}
    Local aColunas  := {}
    Local nI        := 0
    Local oColumn   := Nil

    //[1] campo da temporária [2] título [3] tipo [4] tamanho [5] decimais [6] máscara
    //Chamado 001010 v3: sem a coluna Filial (a filial do lote já está no título da janela)
    aAdd(aEstrut, {"STATUS" , "Status"                   , "C", 10                       , 0, ""})
    aAdd(aEstrut, {"PREFIXO", "Prefixo"                  , "C", TamSX3("E1_PREFIXO")[1]  , 0, ""})
    aAdd(aEstrut, {"NUMERO" , "Título"                   , "C", TamSX3("E1_NUM")[1]      , 0, ""})
    aAdd(aEstrut, {"PARCELA", "Parc"                     , "C", TamSX3("E1_PARCELA")[1]  , 0, ""})
    aAdd(aEstrut, {"TIPO"   , "Tipo"                     , "C", TamSX3("E1_TIPO")[1]     , 0, ""})
    //Chamado 001010 v2: identificação do processo conforme a ação (Claim e Reembolso); Garantia como antes
    //Chamado 001010 v3: colunas mais estreitas para Emissão, Vencimento, Moeda e Valor da Baixa caberem na
    //tela sem arrastar (o texto maior que a coluna aparece com "..." e a rolagem horizontal mostra o resto)
    If __nAcao == 1
        aAdd(aEstrut, {"NRCLAI" , "Claim Number"         , "C", 16                       , 0, ""})
        aAdd(aEstrut, {"PONUM"  , "PO/PI"                , "C", 14                       , 0, ""})
        aAdd(aEstrut, {"HAWB"   , "HAWB"                 , "C", 15                       , 0, ""})
        aAdd(aEstrut, {"INVOIC" , "Invoice"              , "C", 13                       , 0, ""})
    ElseIf __nAcao == 3
        aAdd(aEstrut, {"NFREE"  , "NF/Série"             , "C", 14                       , 0, ""})
        aAdd(aEstrut, {"PONUM"  , "PO/PI"                , "C", 14                       , 0, ""})
        aAdd(aEstrut, {"HAWB"   , "HAWB"                 , "C", 15                       , 0, ""})
        aAdd(aEstrut, {"INVOIC" , "Invoice"              , "C", 13                       , 0, ""})
    Else
        //Chamado 000990: Chassis, Referência e Nome do Cliente mais estreitos para Moeda e Valor caberem na tela
        aAdd(aEstrut, {"CHASSI" , "Chassis"              , "C", Min(nTamCha, 20)         , 0, ""})
        aAdd(aEstrut, {"REFER"  , "Referência"           , "C", Min(nTamRef, 25)         , 0, ""})
    EndIf
    aAdd(aEstrut, {"CLIENTE", "Cliente"                  , "C", TamSX3("E1_CLIENTE")[1]  , 0, ""})
    aAdd(aEstrut, {"LOJA"   , "Loja"                     , "C", TamSX3("E1_LOJA")[1]     , 0, ""})
    aAdd(aEstrut, {"NOMCLI" , "Nome do Cliente"          , "C", Min(TamSX3("A1_NOME")[1], 16), 0, ""})
    aAdd(aEstrut, {"EMISSAO", "Emissão"                  , "D", 8                        , 0, ""})
    aAdd(aEstrut, {"VENCTO" , "Vencimento"               , "D", 8                        , 0, ""})
    aAdd(aEstrut, {"SIMB"   , "Moeda"                    , "C", 4                        , 0, ""})
    aAdd(aEstrut, {"VALOR"  , "Valor da Baixa"           , "N", 11                       , TamSX3("E1_SALDO")[2], PesqPict("SE1", "E1_SALDO")})
    //Chamado 001055 (Érika): taxa e valor em R$ da liquidação; em branco no título em aberto (taxa só na liquidação)
    aAdd(aEstrut, {"TAXA"   , "Taxa"                     , "C", 11                       , 0, "", {|| F13TxtTx()}})
    aAdd(aEstrut, {"VLRRS"  , "Valor R$"                 , "C", 12                       , 0, "", {|| F13TxtRS()}})

    For nI := 1 To Len(aEstrut)
        oColumn     := FWBrwColumn():New()
        If Len(aEstrut[nI]) >= 7
            oColumn:SetData(aEstrut[nI][7])
        Else
            oColumn:SetData(&('{|| ' + __cTmp + '->' + aEstrut[nI][1] + '}'))
        EndIf
        oColumn:SetTitle(aEstrut[nI][2])
        oColumn:SetType(aEstrut[nI][3])
        oColumn:SetSize(aEstrut[nI][4])
        oColumn:SetDecimal(aEstrut[nI][5])
        oColumn:SetPicture(aEstrut[nI][6])
        If aEstrut[nI][3] == "N" .Or. Len(aEstrut[nI]) >= 7
            oColumn:SetAlign(CONTROL_ALIGN_RIGHT)       //D-06: número à direita
        ElseIf aEstrut[nI][3] == "D" .Or. aEstrut[nI][4] <= 4
            oColumn:SetAlign("CENTER")
        Else
            oColumn:SetAlign(CONTROL_ALIGN_LEFT)
        EndIf
        aAdd(aColunas, oColumn)
    Next nI

Return aColunas
/*/{Protheus.doc} F13TxtTx
    Chamado 001055: texto da coluna Taxa (vazio sem liquidação).

@author Joni
@since  09/12/2026
@type   Static Function
@return character
/*/
Static Function F13TxtTx()
Return IIf((__cTmp)->TAXA > 0, AllTrim(Transform((__cTmp)->TAXA, F13Pict("P56_E1TAXA", "@E 999,999.99999999"))), "")
/*/{Protheus.doc} F13TxtRS
    Chamado 001055: texto da coluna Valor R$ (vazio sem liquidação).

@author Joni
@since  09/12/2026
@type   Static Function
@return character
/*/
Static Function F13TxtRS()
Return IIf((__cTmp)->VLRRS > 0, AllTrim(Transform((__cTmp)->VLRRS, PesqPict("SE1", "E1_VLCRUZ"))), "")
/*/{Protheus.doc} F13AposMar
    Depois de marcar: não deixa marcar situações diferentes (Em aberto x
    Liquidado) nem moedas diferentes (chamado 000990: só títulos da mesma
    moeda no lote) e atualiza o rodapé.

@author Joni
@since  20/10/2026
@type   Static Function
@return nil
/*/
Static Function F13AposMar()
    Local cMarca    := __oMark:Mark()
    Local cStatus   := (__cTmp)->STATUS
    Local cOutro    := ""
    Local aMoeOut   := {}
    Local nRec      := (__cTmp)->(RecNo())

    If (__cTmp)->OK == cMarca
        cOutro      := F13StMarc(nRec)
        aMoeOut     := F13MoMarc(nRec)
        If !Empty(cOutro) .And. cOutro <> cStatus
            F13Desmar(nRec)
            FWAlertWarning('Não é possível marcar "' + F13_ABERTO + '" e "' + F13_LIQUID + '" juntos.' + CRLF + ;
                "Já há títulos marcados com situação " + cOutro + ".", F13Tit())
        ElseIf aMoeOut[1] > 0 .And. aMoeOut[1] <> (__cTmp)->MOEDA
            // Chamado 000990: só títulos da mesma moeda no mesmo lote
            F13Desmar(nRec)
            FWAlertWarning("Só é possível selecionar títulos da mesma moeda no mesmo lote." + CRLF + ;
                "Já há títulos em " + aMoeOut[2] + " marcados; desmarque-os para selecionar títulos em " + ;
                AllTrim((__cTmp)->SIMB) + ".", F13Tit())
        EndIf
    EndIf

    (__cTmp)->(DbGoTo(nRec))
    F13Rodape()

Return Nil
/*/{Protheus.doc} F13Desmar
    Desmarca o registro informado da seleção.

@author Joni
@since  19/11/2026
@type   Static Function
@param  nRec, numeric, RecNo da temporária
@return nil
/*/
Static Function F13Desmar(nRec)
    (__cTmp)->(DbGoTo(nRec))
    RecLock(__cTmp, .F.)
        (__cTmp)->OK := Space(2)
    (__cTmp)->(MsUnlock())
    __oMark:Refresh()
Return Nil
/*/{Protheus.doc} F13MoMarc
    Moeda dos títulos já marcados (fora o registro informado). Chamado 000990.

@author Joni
@since  19/11/2026
@type   Static Function
@param  nIgnora, numeric, RecNo a ignorar
@return array, {nMoeda, cSimbolo} ou {0, ""} (nada marcado)
/*/
Static Function F13MoMarc(nIgnora)
    Local aRet      := {0, ""}
    Local cMarca    := __oMark:Mark()
    Local nRec      := (__cTmp)->(RecNo())

    Default nIgnora := 0

    (__cTmp)->(DbGoTop())
    While (__cTmp)->(!Eof())
        If (__cTmp)->(RecNo()) <> nIgnora .And. (__cTmp)->OK == cMarca
            aRet    := {(__cTmp)->MOEDA, AllTrim((__cTmp)->SIMB)}
            Exit
        EndIf
        (__cTmp)->(DbSkip())
    EndDo
    (__cTmp)->(DbGoTo(nRec))

Return aRet
/*/{Protheus.doc} F13StMarc
    Situação dos títulos já marcados (fora o registro informado).

@author Joni
@since  20/10/2026
@type   Static Function
@param  nIgnora, numeric, RecNo a ignorar
@return character, situação ou vazio (nada marcado)
/*/
Static Function F13StMarc(nIgnora)
    Local cRet      := ""
    Local cMarca    := __oMark:Mark()
    Local nRec      := (__cTmp)->(RecNo())

    Default nIgnora := 0

    (__cTmp)->(DbGoTop())
    While (__cTmp)->(!Eof())
        If (__cTmp)->(RecNo()) <> nIgnora .And. (__cTmp)->OK == cMarca
            cRet    := (__cTmp)->STATUS
            Exit
        EndIf
        (__cTmp)->(DbSkip())
    EndDo
    (__cTmp)->(DbGoTo(nRec))

Return cRet
/*/{Protheus.doc} F13MarcaTd
    Marcar todos (clique no cabeçalho): marca/desmarca só os títulos da mesma
    situação e da mesma moeda (chamado 000990) dos já marcados ou, se nada
    marcado, do título posicionado. Títulos de outra moeda não são marcados
    e o usuário é avisado.

@author Joni
@since  20/10/2026
@type   Static Function
@return nil
/*/
Static Function F13MarcaTd()
    Local cMarca    := __oMark:Mark()
    Local cStatus   := F13StMarc(0)
    Local aMoe      := F13MoMarc(0)
    Local lTodos    := .T.
    Local lOutraMo  := .F.
    Local nRec      := (__cTmp)->(RecNo())

    If Empty(cStatus)
        cStatus     := (__cTmp)->STATUS
        aMoe        := {(__cTmp)->MOEDA, AllTrim((__cTmp)->SIMB)}
    EndIf

    // Todos daquela situação e moeda já marcados? Então desmarca.
    (__cTmp)->(DbGoTop())
    While (__cTmp)->(!Eof())
        If (__cTmp)->STATUS == cStatus .And. (__cTmp)->MOEDA == aMoe[1] .And. (__cTmp)->OK <> cMarca
            lTodos  := .F.
            Exit
        EndIf
        (__cTmp)->(DbSkip())
    EndDo

    (__cTmp)->(DbGoTop())
    While (__cTmp)->(!Eof())
        RecLock(__cTmp, .F.)
            If lTodos .Or. (__cTmp)->STATUS <> cStatus .Or. (__cTmp)->MOEDA <> aMoe[1]
                (__cTmp)->OK := Space(2)
                If !lTodos .And. (__cTmp)->STATUS == cStatus .And. (__cTmp)->MOEDA <> aMoe[1]
                    lOutraMo := .T.
                EndIf
            Else
                (__cTmp)->OK := cMarca
            EndIf
        (__cTmp)->(MsUnlock())
        (__cTmp)->(DbSkip())
    EndDo

    (__cTmp)->(DbGoTo(nRec))
    __oMark:Refresh(.T.)
    F13Rodape()

    If lOutraMo
        FWAlertInfo("Só é possível selecionar títulos da mesma moeda no mesmo lote: foram marcados só os títulos em " + ;
            aMoe[2] + ". Os títulos em outras moedas ficam para outro lote.", F13Tit())
    EndIf

Return Nil
/*/{Protheus.doc} F13Rodape
    Atualiza o rodapé (quantidade e total marcados).

@author Joni
@since  20/10/2026
@type   Static Function
@return nil
/*/
Static Function F13Rodape()
    If ValType(__oSay) == "O"
        __oSay:SetText(F13TxtTot())
        __oSay:Refresh()
    EndIf
Return Nil
/*/{Protheus.doc} F13TxtTot
    Texto do rodapé: marcados e total.

@author Joni
@since  20/10/2026
@type   Static Function
@return character
/*/
Static Function F13TxtTot()
    Local aTot      := F13Marcad()
    Local cTot      := AllTrim(Transform(0, PesqPict("SE1", "E1_SALDO")))

    // Chamado 000990: o lote é de uma moeda só; o total vem com o símbolo dela
    If Len(aTot[2]) > 0
        cTot        := aTot[2][1][2] + " " + AllTrim(Transform(aTot[2][1][3], PesqPict("SE1", "E1_SALDO")))
    EndIf

Return "Marcados: " + cValToChar(Len(aTot[1])) + "   ·   Total: " + cTot + ;
       "   ·   Marque títulos da mesma situação e da mesma moeda."
/*/{Protheus.doc} F13Marcad
    Títulos marcados, com o total da moeda (chamado 000990; o lote tem uma
    moeda só, a lista por moeda é proteção).

@author Joni
@since  20/10/2026
@type   Static Function
@return array, {aRecTmp, aTotMoeda {{nMoeda, cSimbolo, nTotal}, ...} na ordem da moeda, cStatus}
/*/
Static Function F13Marcad()
    Local aRec      := {}
    Local aTot      := {}
    Local cMarca    := ""
    Local cStatus   := ""
    Local nPos      := 0
    Local nRec      := 0

    If ValType(__oMark) <> "O" .Or. Empty(__cTmp) .Or. Select(__cTmp) == 0
        Return {{}, {}, ""}
    EndIf

    cMarca          := __oMark:Mark()
    nRec            := (__cTmp)->(RecNo())

    (__cTmp)->(DbGoTop())
    While (__cTmp)->(!Eof())
        If (__cTmp)->OK == cMarca
            aAdd(aRec, (__cTmp)->(RecNo()))
            nPos    := aScan(aTot, {|x| x[1] == (__cTmp)->MOEDA})
            If nPos == 0
                aAdd(aTot, {(__cTmp)->MOEDA, AllTrim((__cTmp)->SIMB), 0})
                nPos := Len(aTot)
            EndIf
            aTot[nPos][3] += (__cTmp)->VALOR
            cStatus := (__cTmp)->STATUS
        EndIf
        (__cTmp)->(DbSkip())
    EndDo
    (__cTmp)->(DbGoTo(nRec))

    aSort(aTot, , , {|x, y| x[1] < y[1]})

Return {aRec, aTot, cStatus}
/*/{Protheus.doc} F13Simb
    Símbolo da moeda (MV_SIMBn), como o Financeiro mostra.

@author Joni
@since  19/11/2026
@type   Static Function
@param  nMoeda, numeric, moeda do título (E1_MOEDA)
@return character
/*/
Static Function F13Simb(nMoeda)
    Local cSimb     := ""

    nMoeda          := Max(nMoeda, 1)
    cSimb           := AllTrim(SuperGetMV("MV_SIMB" + cValToChar(nMoeda), .F., ""))

Return IIf(Empty(cSimb), "Moeda " + cValToChar(nMoeda), cSimb)
/*/{Protheus.doc} F13Proc
    Baixa ("B") ou Estorno ("E") dos marcados: dados da baixa pedidos uma vez
    para o lote, com a taxa contratada da moeda do lote (chamado 000990; uma
    moeda por lote; R$ = 1); cada título numa transação própria (erro de um
    não para os outros); log texto no fim.

@author Joni
@since  20/10/2026
@type   Static Function
@param  cOpc, character, "B" baixa, "E" estorno
@return nil
/*/
Static Function F13Proc(cOpc)
    Local aMarc     := F13Marcad()
    Local aRes      := {}
    Local aLin      := {}
    Local aDados    := {}
    Local cAcao     := IIf(cOpc == "B", "Baixa", "Estorno")
    Local cIni      := ""
    Local cLog      := ""
    Local cMsg      := ""
    Local cSep      := "//" + Replicate("-", 74)
    Local nI        := 0
    Local nOk       := 0
    Local nFalha    := 0
    Local nSegIni   := 0
    Local nSegs     := 0
    Local nTaxa     := 0
    Local oBx       := Nil
    Local aVlr      := {}

    If Len(aMarc[1]) == 0
        FWAlertWarning("Nenhum título marcado.", F13Tit())
        Return Nil
    EndIf
    If cOpc == "B" .And. aMarc[3] <> F13_ABERTO
        FWAlertWarning("A Baixa é só para títulos " + F13_ABERTO + ".", F13Tit())
        Return Nil
    EndIf
    If cOpc == "E" .And. aMarc[3] <> F13_LIQUID
        FWAlertWarning("O Estorno é só para títulos " + F13_LIQUID + ".", F13Tit())
        Return Nil
    EndIf
    If Len(aMarc[2]) > 1
        FWAlertWarning("Só é possível selecionar títulos da mesma moeda no mesmo lote. Desmarque os títulos das outras moedas.", ;
            F13Tit())
        Return Nil
    EndIf

    If cOpc == "B"
        aDados      := F13PergBx(aMarc[2][1], aMarc[1])
        If !aDados[1]
            Return Nil
        EndIf
    Else
        // Chamado 001055 (Érika): estorno mostra moeda, valor, taxa e valor em R$ da liquidação antes de confirmar
        If !F13PergEs(aMarc[2][1], aMarc[1])
            Return Nil
        EndIf
    EndIf

    If !MsgYesNo("Confirma " + Lower(cAcao) + " de " + cValToChar(Len(aMarc[1])) + " título(s) de " + F13AcTxt() + ;
            IIf(Empty(__cNomFil), "", " da filial " + __cNomFil) + "?", "Atenção")
        Return Nil
    EndIf

    cIni            := DToC(Date()) + "-" + Time()
    nSegIni         := Seconds()

    For nI := 1 To Len(aMarc[1])
        (__cTmp)->(DbGoTo(aMarc[1][nI]))

        If cOpc == "B"
            SE1->(DbGoTo((__cTmp)->RECSE1))
            // Chamado 000990: taxa contratada informada para a moeda do lote (R$ = 1), como no Repatriamento
            nTaxa           := IIf(SE1->E1_MOEDA > 1, aDados[9], 1)
            oBx             := JsonObject():New()
            oBx["DATA"]     := aDados[2]
            oBx["BANCO"]    := aDados[3]
            oBx["AGENCIA"]  := aDados[4]
            oBx["CONTA"]    := aDados[5]
            oBx["MOTBX"]    := aDados[6]
            oBx["OBS"]      := aDados[7]
            oBx["CONTRATO"] := aDados[8]
            oBx["REFER"]    := ""
            oBx["TAXA"]     := nTaxa
            If nTaxa <= 0
                aRes        := {.F., "Taxa Contratada da moeda " + F13Simb(SE1->E1_MOEDA) + " não informada."}
            Else
                aRes        := U_F0121911("BAIXA", (__cTmp)->RECSE1, oBx)
            EndIf
            FreeObj(oBx)
            // Chamado 001055: o log traz também o valor em R$ da liquidação
            aVlr            := IIf(aRes[1], U_F0121911("VLRBX", (__cTmp)->RECSE1), {0, 0})
            cMsg            := IIf(aRes[1], "Título liquidado com sucesso (" + F13Simb(SE1->E1_MOEDA) + ", taxa " + ;
                               AllTrim(Transform(nTaxa, F13Pict("P56_E1TAXA", "@E 999,999.99999999"))) + ", valor R$ " + ;
                               AllTrim(Transform(aVlr[2], PesqPict("SE1", "E1_VLCRUZ"))) + ")", aRes[2])
        Else
            // Chamado 001055: taxa e valor em R$ da liquidação estornada, lidos antes do estorno
            aVlr            := U_F0121911("VLRBX", (__cTmp)->RECSE1)
            aRes            := U_F0121911("ESTBX", (__cTmp)->RECSE1)
            cMsg            := IIf(aRes[1], "Liquidação estornada com sucesso (taxa " + ;
                               AllTrim(Transform(aVlr[1], F13Pict("P56_E1TAXA", "@E 999,999.99999999"))) + ", valor R$ " + ;
                               AllTrim(Transform(aVlr[2], PesqPict("SE1", "E1_VLCRUZ"))) + ")", aRes[2])
        EndIf

        If aRes[1]
            nOk++
        Else
            nFalha++
        EndIf

        cMsg        := AllTrim(StrTran(StrTran(cMsg, CRLF, " "), Chr(10), " "))
        aAdd(aLin, AllTrim((__cTmp)->FILIAL) + ";" + AllTrim((__cTmp)->NUMERO) + ";" + AllTrim((__cTmp)->PREFIXO) + ";" + ;
                   AllTrim((__cTmp)->PARCELA) + ";" + AllTrim((__cTmp)->TIPO) + ";" + AllTrim((__cTmp)->CLIENTE) + ";" + ;
                   AllTrim((__cTmp)->LOJA) + ";" + IIf(aRes[1], "Sucesso", "Falha") + ";" + cMsg)

        //Atualiza a linha com a situação atual do título
        SE1->(DbGoTo((__cTmp)->RECSE1))
        RecLock(__cTmp, .F.)
            (__cTmp)->OK        := Space(2)
            (__cTmp)->STATUS    := IIf(SE1->E1_SALDO == 0, F13_LIQUID, F13_ABERTO)
        (__cTmp)->(MsUnlock())
        // Chamado 001055: valor, taxa e valor em R$ conforme a situação nova
        F13AtuLin((__cTmp)->RECSE1)
    Next nI

    nSegs           := Seconds() - nSegIni
    If nSegs < 0
        nSegs       += 86400
    EndIf

    cLog            := "[F0121913 - " + DToC(Date()) + "|" + Time() + "] | " + AllTrim(RetCodUsr()) + "-" + ;
                       AllTrim(UsrRetName(RetCodUsr())) + " | " + cAcao + " " + F13AcTxt() + ;
                       IIf(Empty(__cNomFil), "", " | Filial " + __cNomFil) + CRLF
    cLog            += cSep + CRLF
    For nI := 1 To Len(aLin)
        cLog        += aLin[nI] + CRLF
    Next nI
    cLog            += cSep + CRLF
    cLog            += "[Métricas] " + Replicate("-", 63) + CRLF
    cLog            += "Início da execução.......: " + cIni + CRLF
    cLog            += "Fim da execução..........: " + DToC(Date()) + "-" + Time() + CRLF
    cLog            += "Tempo total de execução..: " + cValToChar(Round(nSegs, 0)) + " segundo(s)" + CRLF
    cLog            += "Qtd. sucesso.............: " + cValToChar(nOk) + CRLF
    cLog            += "Qtd. falha...............: " + cValToChar(nFalha) + CRLF
    cLog            += "Total de processados.....: " + cValToChar(nOk + nFalha) + CRLF

    (__cTmp)->(DbGoTop())
    __oMark:Refresh(.T.)
    F13Rodape()

    F13Log(cLog, cAcao)

Return Nil
/*/{Protheus.doc} F13PergBx
    Dados da baixa do lote (uma vez). Chamado 000990 (19/11/2026): janela
    como a Liquidação do Repatriamento (PergLiq do F0121801), na mesma
    ordem, sem Referência e PO: Contrato, Banco, Agência, Conta, Motivo
    Baixa*, Desc. Motivo, Valor (total marcado, na moeda do lote), Data da
    Baixa*, Moeda e Taxa Contratada (* fora do R$; R$ = 1, fixa; outra
    moeda começa em zero, como no Repatriamento), Valor em R$ (chamado
    001055: soma de valor x taxa de cada título, só leitura) e Observações. O lote tem
    uma moeda só. Contrato não é obrigatório; banco, agência e conta são
    exigidos só quando o motivo movimenta banco (a Dação não movimenta).

@author Joni
@since  20/10/2026
@type   Static Function
@param  aMoe, array, moeda do lote {nMoeda, cSimbolo, nTotal} (F13Marcad)
@param  aRecTmp, array, RecNo dos marcados na temporária (chamado 001055: Valor em R$ por título)
@return array, {lOk, dData, cBanco, cAgencia, cConta, cMotivo, cObs, cContrato, nTaxa}
/*/
Static Function F13PergBx(aMoe, aRecTmp)
    Local aPar      := {}
    Local aRet      := {}
    Local lTaxa     := aMoe[1] > 1
    Local nI        := 0
    Local nRecAtu   := 0

    Private cMovBco := ""
    // Chamado 001055: valores dos marcados para o Valor em R$ (U_F01219VR soma a conversão de cada título)
    Private aF13VlBx := {}

    Default aRecTmp := {}

    nRecAtu         := (__cTmp)->(RecNo())
    For nI := 1 To Len(aRecTmp)
        (__cTmp)->(DbGoTo(aRecTmp[nI]))
        aAdd(aF13VlBx, (__cTmp)->VALOR)
    Next nI
    (__cTmp)->(DbGoTo(nRecAtu))

    //01 a 04
    aAdd(aPar, {1, "Contrato"       , Space(TamSX3("P56_CONTRA")[1]), F13Pict("P56_CONTRA", "@!"), "", "", "", 80, .F.})
    //Banco, agência e conta: obrigatórios só quando o motivo movimenta banco (F13VldBx), como no Repatriamento
    aAdd(aPar, {1, "Banco"          , Space(TamSX3("A6_COD")[1])    , "@!", "Vazio() .Or. U_F01219Bc(MV_PAR02)", "SA6", "", 30, .F.})
    aAdd(aPar, {1, "Agência"        , Space(TamSX3("A6_AGENCIA")[1]), "@!", "Vazio() .Or. U_F01219Ag(MV_PAR02, MV_PAR03)", "", "", 40, .F.})
    aAdd(aPar, {1, "Conta"          , Space(TamSX3("A6_NUMCON")[1]) , "@!", "Vazio() .Or. U_F01219Ct(MV_PAR02, MV_PAR03, MV_PAR04)", "", "", 60, .F.})
    //05 e 06
    aAdd(aPar, {1, "Motivo Baixa"   , Space(TamSX3("P56_MOTBAI")[1]), "@!", "U_F01219Mt(MV_PAR05, 'MV_PAR06')", "F7G", "", 40, .T.})
    aAdd(aPar, {1, "Desc. Motivo"   , Space(TamSX3("F7G_DESCRI")[1]), "", "", "", ".F.", 100, .F.})
    //07 a 10
    aAdd(aPar, {1, "Valor"          , aMoe[3], PesqPict("SE1", "E1_SALDO"), "", "", ".F.", 100, .F.})
    aAdd(aPar, {1, "Data da Baixa"  , dDataBase, "", "U_F01219Bx(MV_PAR08, CToD(''))", "", "", 70, .T.})
    aAdd(aPar, {1, "Moeda"          , PadR(aMoe[2], 8), "@!", "", "", ".F.", 40, .F.})
    //Chamado 001055: a taxa recalcula o Valor em R$
    aAdd(aPar, {1, "Taxa Contratada", IIf(lTaxa, 0, 1), F13Pict("P56_E1TAXA", "@E 999,999.99999999"), "U_F01219VR(MV_PAR07, MV_PAR10, 'MV_PAR11')", "", IIf(lTaxa, ".T.", ".F."), 70, lTaxa})
    //11 Chamado 001055 (Érika): Valor em R$ = valor x Taxa Contratada (só leitura; R$ = o próprio valor)
    aAdd(aPar, {1, "Valor em R$"    , IIf(lTaxa, 0, aMoe[3]), PesqPict("SE1", "E1_VLCRUZ"), "", "", ".F.", 100, .F.})
    //12
    aAdd(aPar, {11, "Observações"   , "", ".T.", ".T.", .F.})

    If ParamBox(aPar, "Liquidação " + F13AcTxt() + " - dados da baixa", @aRet, {|| F13VldBx(lTaxa, aMoe[2])}, , .T., , , , , .F., .F.)
        Return {.T., aRet[8], aRet[2], aRet[3], aRet[4], aRet[5], aRet[12], aRet[1], IIf(lTaxa, aRet[10], 1)}
    EndIf

Return {.F., CToD(""), "", "", "", "", "", "", 0}
/*/{Protheus.doc} F13PergEs
    Chamado 001055 (Érika, 09/12/2026): tela do estorno do lote, só leitura,
    com a conversão para reais da liquidação que será estornada: Moeda,
    Valor (soma dos títulos marcados), Taxa da liquidação (a mesma de todos
    ou "várias", com a taxa de cada título na grade) e Valor em R$ (soma do
    valor em R$ de cada liquidação). OK segue para a confirmação do estorno.

@author Joni
@since  09/12/2026
@type   Static Function
@param  aMoe, array, moeda do lote {nMoeda, cSimbolo, nTotal} (F13Marcad)
@param  aRecTmp, array, RecNo dos marcados na temporária
@return logical, .T. = seguir com o estorno
/*/
Static Function F13PergEs(aMoe, aRecTmp)
    Local aPar      := {}
    Local aRet      := {}
    Local cTaxa     := ""
    Local cPict     := F13Pict("P56_E1TAXA", "@E 999,999.99999999")
    Local nI        := 0
    Local nRecAtu   := (__cTmp)->(RecNo())
    Local nTaxa     := -1
    Local nValor    := 0
    Local nValRS    := 0
    Local lVarias   := .F.

    For nI := 1 To Len(aRecTmp)
        (__cTmp)->(DbGoTo(aRecTmp[nI]))
        nValor      += (__cTmp)->VALOR
        nValRS      += (__cTmp)->VLRRS
        If nTaxa < 0
            nTaxa   := (__cTmp)->TAXA
        ElseIf nTaxa <> (__cTmp)->TAXA
            lVarias := .T.
        EndIf
    Next nI
    (__cTmp)->(DbGoTo(nRecAtu))

    If lVarias
        cTaxa       := "Várias (ver a coluna Taxa)"
    Else
        cTaxa       := AllTrim(Transform(Max(nTaxa, 0), cPict))
    EndIf

    aAdd(aPar, {1, "Títulos marcados", cValToChar(Len(aRecTmp)), "", "", "", ".F.", 40, .F.})
    aAdd(aPar, {1, "Moeda"           , PadR(aMoe[2], 8), "@!", "", "", ".F.", 40, .F.})
    aAdd(aPar, {1, "Valor"           , nValor, PesqPict("SE1", "E1_SALDO"), "", "", ".F.", 100, .F.})
    aAdd(aPar, {1, "Taxa"            , PadR(cTaxa, 30), "", "", "", ".F.", 100, .F.})
    aAdd(aPar, {1, "Valor em R$"     , nValRS, PesqPict("SE1", "E1_VLCRUZ"), "", "", ".F.", 100, .F.})

Return ParamBox(aPar, "Estorno " + F13AcTxt() + " - dados da liquidação", @aRet, , , .T., , , , , .F., .F.)
/*/{Protheus.doc} F13VldBx
    Tudo OK dos dados da baixa (chamado 000990), com a mesma regra do
    F01219VT/VldTd do Repatriamento: data e motivo obrigatórios; Taxa
    Contratada obrigatória fora do R$; contrato não; banco,
    agência e conta só quando o motivo movimenta banco (F7G_MOVBCO = S);
    banco informado precisa formar uma conta cadastrada (SA6).

@author Joni
@since  19/11/2026
@type   Static Function
@param  lTaxa, logical, moeda estrangeira (taxa obrigatória)
@param  cSimb, character, símbolo da moeda do lote
@return logical
/*/
Static Function F13VldBx(lTaxa, cSimb)
    Local cAuxMsg   := ""
    Local cMsgErr   := ""
    Local cMsgSol   := ""
    Local cMovBx    := ""
    Local cBanco    := MV_PAR02
    Local cAgencia  := MV_PAR03
    Local cConta    := MV_PAR04
    Local cMotivo   := MV_PAR05
    Local dData     := MV_PAR08
    Local lRet      := .T.

    If !Empty(cMotivo)
        cMovBx      := Posicione("F7G", 1, FWxFilial("F7G") + PadR(cMotivo, GetSX3Cache("F7G_SIGLA", "X3_TAMANHO")), "F7G_MOVBCO")
    EndIf

    If Empty(dData)
        cAuxMsg     += "Data da Baixa" + CRLF
    EndIf
    If Empty(cMotivo)
        cAuxMsg     += "Motivo Baixa" + CRLF
    EndIf
    If lTaxa .And. MV_PAR10 <= 0
        cAuxMsg     += "Taxa Contratada (" + cSimb + ")" + CRLF
    EndIf
    If cMovBx == "S"
        If Empty(cBanco)
            cAuxMsg += "Banco" + CRLF
        EndIf
        If Empty(cAgencia)
            cAuxMsg += "Agência" + CRLF
        EndIf
        If Empty(cConta)
            cAuxMsg += "Conta" + CRLF
        EndIf
    EndIf

    If !Empty(cAuxMsg)
        lRet        := .F.
        cMsgErr     := " " + CRLF + "Existem campo(s) obrigatório(s) não informado(s)" + CRLF + CRLF + cAuxMsg
        cMsgSol     := IIf(cMovBx == "S", "O motivo da baixa " + AllTrim(cMotivo) + " movimenta banco: informe os dados bancários.", ;
                       "Informe os campos obrigatórios")
    ElseIf !Empty(cBanco)
        SA6->(DbSetOrder(1))    //A6_FILIAL+A6_COD+A6_AGENCIA+A6_NUMCON
        If !SA6->(MsSeek(FWxFilial("SA6") + PadR(cBanco, TamSX3("A6_COD")[1]) + PadR(cAgencia, TamSX3("A6_AGENCIA")[1]) + ;
                PadR(cConta, TamSX3("A6_NUMCON")[1])))
            lRet    := .F.
            cMsgErr := "Banco, agência e conta não formam uma conta cadastrada."
            cMsgSol := "Confira os dados bancários (SA6)."
        EndIf
    EndIf

    If !lRet
        Help(NIL, NIL, "Atenção", NIL, cMsgErr, 1, 0, NIL, NIL, NIL, NIL, .F., {cMsgSol})
    EndIf

Return lRet
/*/{Protheus.doc} F13Pict
    Máscara do campo para o ParamBox (X3_PICTURE vazio no webapp não aceita
    digitação; mesmo cuidado do F10Pict do F0121910).

@author Joni
@since  19/11/2026
@type   Static Function
@param  cCampo, character, campo do SX3
@param  cPadrao, character, máscara quando o SX3 não tem
@return character
/*/
Static Function F13Pict(cCampo, cPadrao)
    Local cPict     := AllTrim(GetSX3Cache(cCampo, "X3_PICTURE"))
Return IIf(Empty(cPict), cPadrao, cPict)
/*/{Protheus.doc} F13Log
    Mostra o log na tela (fonte monoespaçada) com botão para salvar.
    Não grava arquivo solto no servidor.

@author Joni
@since  20/10/2026
@type   Static Function
@param  cLog, character, texto do log
@param  cAcao, character, Baixa ou Estorno
@return nil
/*/
Static Function F13Log(cLog, cAcao)
    Local oDlg      := Nil
    Local oFont     := TFont():New("Courier New", , -12)
    Local oMemo     := Nil

    Define MsDialog oDlg Title F13Tit() + " - Log (" + cAcao + ")" From 0, 0 To 460, 980 Pixel

        @ 5, 5 Get oMemo Var cLog Memo Size 480, 195 Of oDlg Pixel
        oMemo:oFont     := oFont
        oMemo:lReadOnly := .T.

        Define SButton From 210, 420 Type 13 Action F13Salva(cLog) Enable Of oDlg Pixel
        Define SButton From 210, 452 Type 2 Action oDlg:End() Enable Of oDlg Pixel

    Activate MsDialog oDlg Center

Return Nil
/*/{Protheus.doc} F13Salva
    Salva o log na máquina do usuário (D-05 do teste 21/10): grava um
    temporário no servidor e copia para o cliente; o temporário é apagado.
    - webapp (GetRemoteType() == 5): CpyS2TW, o navegador baixa o arquivo
      (mesmo caminho do YEXCEL da CAOA);
    - SmartClient: o usuário escolhe a pasta local (cGetFile com
      GETF_LOCALHARD/NETWORKDRIVE/RETDIRECTORY) e o CpyS2T copia.

@author Joni
@since  21/10/2026
@type   Static Function
@param  cLog, character, texto do log
@return nil
/*/
Static Function F13Salva(cLog)
    Local cNome     := "eic09_log_" + DToS(Date()) + "_" + StrTran(Time(), ":", "") + ".txt"
    Local cDirSrv   := IIf(ExistDir("\spool"), "\spool\", "\system\")
    Local cArqSrv   := cDirSrv + cNome
    Local cDirLoc   := ""
    Local lOk       := .F.
    Local bErro     := Nil

    If !MemoWrite(cArqSrv, cLog)
        FWAlertError("Não foi possível gerar o arquivo do log.", F13Tit())
        Return Nil
    EndIf

    bErro           := ErrorBlock({|oErr| Break(oErr)})
    Begin Sequence
        If GetRemoteType() == 5
            lOk     := CpyS2TW(cArqSrv, .T.)
            If ValType(lOk) <> "L"
                lOk := .T.
            EndIf
            F13ApagaT(cArqSrv)      //N-2: apaga já, antes da mensagem
            If lOk
                FWAlertSuccess("O log foi enviado para download pelo navegador (" + cNome + ").", F13Tit())
            EndIf
        Else
            cDirLoc := cGetFile("Arquivos Texto (*.TXT)|*.txt|", "Pasta para salvar o log", 1, "C:\", .F., ;
                       GETF_LOCALHARD + GETF_NETWORKDRIVE + GETF_RETDIRECTORY, .F.)
            If !Empty(cDirLoc)
                lOk := CpyS2T(cArqSrv, cDirLoc)
                F13ApagaT(cArqSrv)
                If lOk
                    FWAlertSuccess("Log salvo em " + cDirLoc + cNome, F13Tit())
                EndIf
            Else
                lOk := .T.      //cancelou a escolha da pasta
            EndIf
        EndIf
    Recover
        lOk         := .F.
    End Sequence
    ErrorBlock(bErro)

    If !lOk
        FWAlertError("Não foi possível copiar o log para a máquina do usuário. No webapp, confira o download do navegador " + ;
            "(ou o WebAgent); no SmartClient, a pasta escolhida.", F13Tit())
    EndIf

    F13ApagaT(cArqSrv)

Return Nil
/*/{Protheus.doc} F13ApagaT
    Apaga o temporário do log no servidor (se ainda existir).

@author Joni
@since  21/10/2026
@type   Static Function
@param  cArqSrv, character, arquivo no servidor
@return nil
/*/
Static Function F13ApagaT(cArqSrv)
    If File(cArqSrv)
        FErase(cArqSrv)
    EndIf
Return Nil
