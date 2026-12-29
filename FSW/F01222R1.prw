#include "totvs.ch"

// Parâmetro com os usuários que recebem o e-mail (códigos de usuário e/ou e-mails, separados por ; ou ,)
#define R1_PARAM    "FS_C012221"
#define R1_ROTINA   "F01222R1"
//-------------------------------------------------------------------
/*/{Protheus.doc} F01222R1
            EIC08-ID01222-Carta de Crédito (MIT041) - Relatório das cartas com saldo.
            Lista as cartas na revisão ativa com Saldo Disponível > 0 ou Valor
            Pendente > 0 (P-13 em aberto: adotado "ou").
            - Menu: filial logada; impressão (TReport) e, se o usuário quiser,
              e-mail aos usuários do FS_C012221.
            - Schedule (SchedDef): todas as filiais, sem tela; envia o e-mail.
            E-mail por U_ZGENMAIL (padrão CAOA). Sem o parâmetro, não envia.

@type       User Function
@author     Joni
@since      19/10/2026
@version    12.1.2510
@return     nil
@history    19/10/2026; Joni; Criação (GAP EIC08 - MIT041 Carta de Crédito V3).
@history    15/11/2026; Joni; Retorno da CAOA: relatório e e-mail com os Pagamentos Antecipados,
            PO/PIs e Embarques vinculados a cada carta (MIT, "Informações do Relatório");
            aviso do e-mail diz qual o caso (parâmetro inexistente, vazio ou usuários sem e-mail).
@history    17/12/2026; Joni; Chamado 001079 (EIC08-ID01222): textos PA -> PR (a carta vincula PR, não PA);
            saldo atual passa a "Valor Vinc." (P57_VALVIN) e entra "Valor Neg." (P57_VALNEG, soma das PR negociadas, D-07).
            Depende dos campos novos do UPD (P57_VALVIN).
/*/
//-------------------------------------------------------------------
User Function F01222R1()

    If IsBlind()
        R1Job()
    Else
        R1Menu()
    EndIf

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} SchedDef
            Definição para o Schedule (sem pergunte).
@type       Static Function
@author     Joni
@since      19/10/2026
@return     array, parâmetros do Schedule
/*/
//-------------------------------------------------------------------
Static Function SchedDef()
    Local aParam    := {}

    aParam          := { "P"                                        ,;  // Processo
                         "PARAMDEF"                                 ,;  // sem pergunte
                         ""                                         ,;  // alias
                         {}                                         ,;  // ordens
                         "Cartas de Crédito com saldo (EIC08)"       }   // título

Return aParam

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Menu
            Execução pelo menu: filial logada.
@type       Static Function
@author     Joni
@since      19/10/2026
@return     nil
/*/
//-------------------------------------------------------------------
Static Function R1Menu()
    Local aDados    := {}
    Local aPar      := {}
    Local aRet      := {}
    Local oReport   := Nil

    If !FWAliasInDic("P57")
        Help(NIL, NIL, R1_ROTINA, NIL, "Tabela P57 (Carta de Crédito) não encontrada.", 1, 0, NIL, NIL, NIL, NIL, .F., {"Aplique a versão do dicionário do projeto EIC08."})
        Return Nil
    EndIf

    aAdd(aPar, {2, "Enviar por e-mail", "2-Não", {"1-Sim", "2-Não"}, 50, "", .F.})
    If !ParamBox(aPar, "Cartas de Crédito com saldo", @aRet, , , .T., , , , , .F., .F.)
        Return Nil
    EndIf

    FWMsgRun(, {|| aDados := R1Dados(.F.)}, "Cartas de Crédito com saldo", "Selecionando as cartas...")

    If Len(aDados) == 0
        MsgInfo("Nenhuma carta de crédito ativa com saldo disponível ou pendente na filial " + cFilAnt + ".", "Cartas de Crédito")
        Return Nil
    EndIf

    oReport         := R1Def(aDados)
    oReport:PrintDialog()

    If Left(cValToChar(aRet[1]), 1) == "1"
        R1Mail(aDados, .F.)
    EndIf

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Job
            Execução pelo Schedule: todas as filiais, envia o e-mail.
@type       Static Function
@author     Joni
@since      19/10/2026
@return     nil
/*/
//-------------------------------------------------------------------
Static Function R1Job()
    Local aDados    := {}

    FWLogMsg("INFO", , "EIC08", R1_ROTINA, , "INICIO", "Relatorio de cartas de credito com saldo - inicio")

    If !FWAliasInDic("P57")
        FWLogMsg("WARN", , "EIC08", R1_ROTINA, , "SEMP57", "Tabela P57 nao existe; nada a fazer")
        Return Nil
    EndIf

    aDados          := R1Dados(.T.)

    If Len(aDados) == 0
        FWLogMsg("INFO", , "EIC08", R1_ROTINA, , "VAZIO", "Nenhuma carta com saldo; e-mail nao enviado")
    Else
        R1Mail(aDados, .T.)
    EndIf

    FWLogMsg("INFO", , "EIC08", R1_ROTINA, , "FIM", "Relatorio de cartas de credito com saldo - fim (" + cValToChar(Len(aDados)) + " carta(s))")

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Dados
            Cartas na revisão ativa com saldo disponível ou pendente.
            Schedule: todas as filiais; menu: só a filial logada.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      lTodas, logical, .T. = todas as filiais
@return     array, uma linha por carta
/*/
//-------------------------------------------------------------------
Static Function R1Dados(lTodas)
    Local aRet      := {}
    Local cAliQ     := GetNextAlias()
    Local cFilDe    := ""
    Local cFilAte   := ""
    Local nTamFil   := TamSX3("P57_FILIAL")[1]

    If lTodas
        cFilDe      := Space(nTamFil)
        cFilAte     := Replicate("z", nTamFil)
    Else
        cFilDe      := xFilial("P57")
        cFilAte     := xFilial("P57")
    EndIf

    BeginSql Alias cAliQ
        SELECT P57.P57_FILIAL, P57.P57_NUMLC, P57.P57_REVLC, P57.P57_BANCO,
               P57.P57_FORNEC, P57.P57_LOJA, P57.P57_MOEDA, P57.P57_DTISSU,
               P57.P57_DTEXP, P57.P57_DTSHIP, P57.P57_AMOUNT, P57.P57_VALNEG, P57.P57_VALLIQ,
               P57.P57_VALPEN, P57.P57_SLDDIS, P57.R_E_C_N_O_ P57REC
          FROM %table:P57% P57
         WHERE P57.P57_FILIAL BETWEEN %exp:cFilDe% AND %exp:cFilAte%
           AND P57.P57_BLOQRV = ' '
           AND ( P57.P57_SLDDIS > 0 OR P57.P57_VALPEN > 0 )
           AND P57.%notDel%
         ORDER BY P57.P57_FILIAL, P57.P57_DTEXP, P57.P57_NUMLC
    EndSql

    TCSetField(cAliQ, "P57_DTISSU", "D", 8, 0)
    TCSetField(cAliQ, "P57_DTEXP" , "D", 8, 0)
    TCSetField(cAliQ, "P57_DTSHIP", "D", 8, 0)
    TCSetField(cAliQ, "P57_AMOUNT", "N", 14, 4)
    TCSetField(cAliQ, "P57_VALNEG", "N", 16, 4)
    TCSetField(cAliQ, "P57_VALLIQ", "N", 16, 4)
    TCSetField(cAliQ, "P57_VALPEN", "N", 16, 4)
    TCSetField(cAliQ, "P57_SLDDIS", "N", 16, 4)

    While !(cAliQ)->(Eof())
        aAdd(aRet, { (cAliQ)->P57_FILIAL                                            ,;  // 1
                     AllTrim((cAliQ)->P57_NUMLC)                                    ,;  // 2
                     (cAliQ)->P57_REVLC                                             ,;  // 3
                     AllTrim((cAliQ)->P57_BANCO) + "-" + AllTrim( Posicione("SA6", 1, FWxFilial("SA6") + (cAliQ)->P57_BANCO, "A6_NOME") ) ,;  // 4 (P57_DESBAN e virtual)
                     AllTrim((cAliQ)->P57_FORNEC) + "/" + (cAliQ)->P57_LOJA + "-" + AllTrim( Posicione("SA2", 1, FWxFilial("SA2") + PadR((cAliQ)->P57_FORNEC, TamSX3("A2_COD")[1]) + PadR((cAliQ)->P57_LOJA, TamSX3("A2_LOJA")[1]), "A2_NOME") ) ,;  // 5 (P57_NOMFOR e virtual)
                     AllTrim((cAliQ)->P57_MOEDA)                                    ,;  // 6
                     (cAliQ)->P57_DTISSU                                            ,;  // 7
                     (cAliQ)->P57_DTEXP                                             ,;  // 8
                     (cAliQ)->P57_DTSHIP                                            ,;  // 9
                     (cAliQ)->P57_AMOUNT                                            ,;  // 10
                     (cAliQ)->P57_VALNEG                                            ,;  // 11
                     (cAliQ)->P57_VALLIQ                                            ,;  // 12
                     (cAliQ)->P57_VALPEN                                            ,;  // 13
                     (cAliQ)->P57_SLDDIS                                            ,;  // 14
                     R1Vinc((cAliQ)->P57_FILIAL, (cAliQ)->P57_NUMLC)                ,;  // 15 vinculos (R1Vinc)
                     R1ValVin((cAliQ)->P57REC, (cAliQ)->P57_VALNEG)                 })  // 16 Valor Vinc. (001079)
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} R1ValVin
            Valor vinculado da carta (P57_VALVIN, 001079). Enquanto o campo não
            estiver no dicionário (UPD do projeto do EIC08), devolve o P57_VALNEG,
            que até então guardava o valor vinculado.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      nRecP57, numeric, RecNo da carta na P57
@param      nValNeg, numeric, P57_VALNEG já lido na consulta
@return     numeric, valor vinculado
/*/
//-------------------------------------------------------------------
Static Function R1ValVin(nRecP57, nValNeg)
    Local nRet      := nValNeg

    DbSelectArea("P57")
    If P57->(FieldPos("P57_VALVIN")) > 0
        P57->(DbGoTo(nRecP57))
        If !P57->(Eof())
            nRet    := P57->P57_VALVIN
        EndIf
    EndIf

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Vinc
            PR (provisões de pagamento antecipado) vinculadas à carta (P58, todas as revisões do
            mesmo número, como a biblioteca F0122216 com F22_HERDA), um por PR,
            com o PO/PI e os embarques em que a PR foi associada (lado _D).
            PO/PI: WB_NUMPO da parcela da PR ou, vazio, o processo do adiantamento
            (mesma regra da coluna PO/PI do Monitor Financeiro, F0121606).
@type       Static Function
@author     Joni
@since      15/11/2026
@param      cFil, character, filial da carta
@param      cNumLC, character, número da carta
@return     array, {cProcesso, cParcela, cTitulo, nVinculado, nEmbarcado, cPOPI, aEmbarques, nRecSWB}
/*/
//-------------------------------------------------------------------
Static Function R1Vinc(cFil, cNumLC)
    Local aRet      := {}
    Local cAliV     := GetNextAlias()
    Local cNumPO    := ""
    Local nPos      := 0

    BeginSql Alias cAliV
        SELECT P58.P58_RECSWB, P58.P58_HAWB, P58.P58_PARCEL, P58.P58_PREFIX, P58.P58_NUMDUP, P58.P58_TIPTIT,
               P58.P58_PGTANT, P58.P58_HAWB_D, P58.P58_PGTA_D, SWB.WB_NUMPO
          FROM %table:P58% P58
         INNER JOIN %table:P57% P57
            ON P57.P57_FILIAL = P58.P58_FILIAL
           AND P57.P57_ID_LC  = P58.P58_ID_LC
           AND P57.%notDel%
          LEFT JOIN %table:SWB% SWB
            ON SWB.R_E_C_N_O_ = P58.P58_RECSWB
           AND SWB.%notDel%
         WHERE P58.P58_FILIAL = %exp:cFil%
           AND P57.P57_NUMLC  = %exp:cNumLC%
           AND P58.%notDel%
         ORDER BY P58.P58_HAWB, P58.P58_PARCEL, P58.R_E_C_N_O_
    EndSql

    TCSetField(cAliV, "P58_PGTANT", "N", 16, 2)
    TCSetField(cAliV, "P58_PGTA_D", "N", 16, 2)

    While !(cAliV)->(Eof())
        nPos        := aScan(aRet, {|x| x[8] == (cAliV)->P58_RECSWB})
        If nPos == 0
            cNumPO  := AllTrim(cValToChar((cAliV)->WB_NUMPO))
            aAdd(aRet, { AllTrim((cAliV)->P58_HAWB)                                                       ,;  // 1 processo da PR
                         AllTrim((cAliV)->P58_PARCEL)                                                     ,;  // 2 parcela
                         AllTrim(AllTrim((cAliV)->P58_PREFIX) + " " + AllTrim((cAliV)->P58_NUMDUP) + " " + AllTrim((cAliV)->P58_TIPTIT)) ,;  // 3 título
                         0                                                                                ,;  // 4 valor vinculado
                         0                                                                                ,;  // 5 valor embarcado (associado a invoice)
                         IIf(Empty(cNumPO), AllTrim((cAliV)->P58_HAWB), cNumPO)                           ,;  // 6 PO/PI
                         {}                                                                               ,;  // 7 embarques
                         (cAliV)->P58_RECSWB                                                              })  // 8 RecNo SWB
            nPos    := Len(aRet)
        EndIf
        aRet[nPos][4]   += (cAliV)->P58_PGTANT
        aRet[nPos][5]   += (cAliV)->P58_PGTA_D
        If !Empty((cAliV)->P58_HAWB_D) .And. aScan(aRet[nPos][7], AllTrim((cAliV)->P58_HAWB_D)) == 0
            aAdd(aRet[nPos][7], AllTrim((cAliV)->P58_HAWB_D))
        EndIf
        (cAliV)->(DbSkip())
    EndDo
    (cAliV)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Lista
            Itens distintos de uma posição dos vínculos (PO/PIs ou embarques).
@type       Static Function
@author     Joni
@since      15/11/2026
@param      aVinc, array, vínculos (R1Vinc)
@param      nPos, numeric, 6 = PO/PI, 7 = embarques
@return     array, itens distintos
/*/
//-------------------------------------------------------------------
Static Function R1Lista(aVinc, nPos)
    Local aRet      := {}
    Local aItens    := {}
    Local nI        := 0
    Local nJ        := 0

    For nI := 1 To Len(aVinc)
        aItens      := IIf(ValType(aVinc[nI][nPos]) == "A", aVinc[nI][nPos], {aVinc[nI][nPos]})
        For nJ := 1 To Len(aItens)
            If !Empty(aItens[nJ]) .And. aScan(aRet, aItens[nJ]) == 0
                aAdd(aRet, aItens[nJ])
            EndIf
        Next nJ
    Next nI

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Def
            Definição do TReport (menu).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      aDados, array, linhas (R1Dados)
@return     object, TReport
/*/
//-------------------------------------------------------------------
Static Function R1Def(aDados)
    Local oReport   := Nil
    Local oSec      := Nil
    Local oSec2     := Nil
    Local cPicVlr   := "@E 9,999,999,999.99"

    oReport         := TReport():New(R1_ROTINA, "Cartas de Crédito com saldo (EIC08)", , {|oRep| R1Print(oRep, aDados)},;
                                     "Cartas de crédito na revisão ativa com saldo disponível ou valor pendente de embarque.")
    oReport:SetLandscape()

    oSec            := TRSection():New(oReport, "Cartas de Crédito", {})
    TRCell():New(oSec, "FILIAL" , , "Filial"           , "@!"   , 10)
    TRCell():New(oSec, "NUMLC"  , , "20-Doc Num"       , "@!"   , 25)
    TRCell():New(oSec, "REVLC"  , , "Rev."             , "@!"   , 3 )
    TRCell():New(oSec, "BANCO"  , , "52A-Bank"         , "@!"   , 30)
    TRCell():New(oSec, "BENEF"  , , "59-Benef"         , "@!"   , 40)
    TRCell():New(oSec, "MOEDA"  , , "32B-Moeda"        , "@!"   , 5 )
    TRCell():New(oSec, "DTISSU" , , "31C-Emissão"      , ""     , 10)
    TRCell():New(oSec, "DTEXP"  , , "31D-Vencimento"   , ""     , 10)
    TRCell():New(oSec, "DTSHIP" , , "44C-Últ. Embarque", ""     , 10)
    TRCell():New(oSec, "AMOUNT" , , "32B-Montante"     , cPicVlr, 16)
    TRCell():New(oSec, "VALVIN" , , "Valor Vinc."      , cPicVlr, 16)
    TRCell():New(oSec, "VALNEG" , , "Valor Neg."       , cPicVlr, 16)
    TRCell():New(oSec, "VALLIQ" , , "Liquidado"        , cPicVlr, 16)
    TRCell():New(oSec, "VALPEN" , , "Pendente"         , cPicVlr, 16)
    TRCell():New(oSec, "SLDDIS" , , "Saldo Disp."      , cPicVlr, 16)

    // 15/11/2026: pagamentos antecipados vinculados à carta, com o PO/PI e os embarques (MIT, Informações do Relatório)
    oSec2           := TRSection():New(oSec, "PR vinculadas", {})
    TRCell():New(oSec2, "PALC"   , , "Carta (20-Doc Num)"    , "@!"   , 25)
    TRCell():New(oSec2, "PAPROC" , , "PR (processo)"         , "@!"   , 20)
    TRCell():New(oSec2, "PAPARC" , , "Parc."                 , "@!"   , 5 )
    TRCell():New(oSec2, "PATIT"  , , "Título"                , "@!"   , 22)
    TRCell():New(oSec2, "PAVLR"  , , "Vlr Vinculado"         , cPicVlr, 16)
    TRCell():New(oSec2, "PAASS"  , , "Vlr Embarcado"         , cPicVlr, 16)
    TRCell():New(oSec2, "PAPOPI" , , "PO/PI vinculado"       , "@!"   , 25)
    TRCell():New(oSec2, "PAEMB"  , , "Embarques vinculados"  , "@!"   , 60)
    oSec2:Cell("PAEMB"):SetLineBreak(.T.)

Return oReport

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Print
            Impressão das linhas.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      oReport, object, TReport
@param      aDados, array, linhas
@return     nil
/*/
//-------------------------------------------------------------------
Static Function R1Print(oReport, aDados)
    Local oSec      := oReport:Section(1)
    Local oSec2     := oReport:Section(1):Section(1)
    Local aVinc     := {}
    Local nI        := 0
    Local nJ        := 0

    oReport:SetMeter(Len(aDados))
    oSec:Init()

    For nI := 1 To Len(aDados)
        If oReport:Cancel()
            Exit
        EndIf
        oSec:Cell("FILIAL"):SetValue(aDados[nI][1])
        oSec:Cell("NUMLC" ):SetValue(aDados[nI][2])
        oSec:Cell("REVLC" ):SetValue(aDados[nI][3])
        oSec:Cell("BANCO" ):SetValue(aDados[nI][4])
        oSec:Cell("BENEF" ):SetValue(aDados[nI][5])
        oSec:Cell("MOEDA" ):SetValue(aDados[nI][6])
        oSec:Cell("DTISSU"):SetValue(DToC(aDados[nI][7]))
        oSec:Cell("DTEXP" ):SetValue(DToC(aDados[nI][8]))
        oSec:Cell("DTSHIP"):SetValue(DToC(aDados[nI][9]))
        oSec:Cell("AMOUNT"):SetValue(aDados[nI][10])
        oSec:Cell("VALVIN"):SetValue(aDados[nI][16])
        oSec:Cell("VALNEG"):SetValue(aDados[nI][11])
        oSec:Cell("VALLIQ"):SetValue(aDados[nI][12])
        oSec:Cell("VALPEN"):SetValue(aDados[nI][13])
        oSec:Cell("SLDDIS"):SetValue(aDados[nI][14])
        oSec:PrintLine()

        aVinc       := aDados[nI][15]
        If Len(aVinc) > 0
            oSec2:Init()
            For nJ := 1 To Len(aVinc)
                oSec2:Cell("PALC"  ):SetValue(aDados[nI][2])
                oSec2:Cell("PAPROC"):SetValue(aVinc[nJ][1])
                oSec2:Cell("PAPARC"):SetValue(aVinc[nJ][2])
                oSec2:Cell("PATIT" ):SetValue(aVinc[nJ][3])
                oSec2:Cell("PAVLR" ):SetValue(aVinc[nJ][4])
                oSec2:Cell("PAASS" ):SetValue(aVinc[nJ][5])
                oSec2:Cell("PAPOPI"):SetValue(aVinc[nJ][6])
                oSec2:Cell("PAEMB" ):SetValue(IIf(Len(aVinc[nJ][7]) == 0, "-", ArrTokStr(aVinc[nJ][7], ", ")))
                oSec2:PrintLine()
            Next nJ
            oSec2:Finish()
            // separa o bloco da carta seguinte e repete o cabeçalho das cartas (leitura sem confundir carta com PA)
            oReport:SkipLine()
            oSec:Finish()
            oSec:Init()
        EndIf
        oReport:IncMeter()
    Next nI

    oSec:Finish()

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Mail
            Envia o e-mail (HTML) aos usuários do FS_C012221 por U_ZGENMAIL.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      aDados, array, linhas
@param      lJob, logical, .T. = Schedule (sem tela)
@return     logical, .T. se enviou
/*/
//-------------------------------------------------------------------
Static Function R1Mail(aDados, lJob)
    Local aHtml     := {}
    Local cDest     := ""
    Local cAssunto  := ""
    Local lRet      := .F.
    Local nI        := 0
    Local aDest     := {}

    aDest           := R1Dest()
    cDest           := aDest[1]
    If Empty(cDest)
        R1Aviso(lJob, aDest[2] + " E-mail não enviado.")
        Return .F.
    EndIf
    If !Empty(aDest[2])
        FWLogMsg("WARN", , "EIC08", R1_ROTINA, , "DEST", aDest[2])
    EndIf

    If !FindFunction("U_ZGENMAIL")
        R1Aviso(lJob, "Função de e-mail U_ZGENMAIL não está compilada neste ambiente. E-mail não enviado.")
        Return .F.
    EndIf

    // 15/11/2026: assunto sem acento - o ZGENMAIL manda o assunto sem codificar e o "é" chegava como "?" (teste do envio)
    cAssunto        := "Cartas de Credito com saldo - " + DToC(Date())

    aAdd(aHtml, '<html><head><meta http-equiv="Content-Type" content="text/html; charset=windows-1252"></head><body style="font-family: Arial, sans-serif; font-size: 12px;">')
    aAdd(aHtml, '<p>Cartas de crédito na revisão ativa com saldo disponível ou valor pendente de embarque (' + DToC(Date()) + ' ' + Time() + ').</p>')
    aAdd(aHtml, '<table border="1" cellspacing="0" cellpadding="3" style="border-collapse: collapse; font-size: 11px;">')
    aAdd(aHtml, '<tr style="background-color: #dddddd;"><th>Filial</th><th>20-Doc Num</th><th>Rev.</th><th>52A-Bank</th><th>59-Benef</th>' +;
                '<th>Moeda</th><th>31C-Emissão</th><th>31D-Vencimento</th><th>44C-Últ. Embarque</th><th>32B-Montante</th>' +;
                '<th>Valor Vinc.</th><th>Valor Neg.</th><th>Liquidado</th><th>Pendente</th><th>Saldo Disp.</th>' +;
                '<th>PR vinculadas</th><th>PO/PIs vinculados</th><th>Embarques vinculados</th></tr>')

    For nI := 1 To Len(aDados)
        aAdd(aHtml, '<tr><td>' + R1Esc(aDados[nI][1]) + '</td><td>' + R1Esc(aDados[nI][2]) + '</td><td>' + R1Esc(aDados[nI][3]) +;
                    '</td><td>' + R1Esc(aDados[nI][4]) + '</td><td>' + R1Esc(aDados[nI][5]) + '</td><td>' + R1Esc(aDados[nI][6]) +;
                    '</td><td>' + DToC(aDados[nI][7]) + '</td><td>' + DToC(aDados[nI][8]) + '</td><td>' + DToC(aDados[nI][9]) +;
                    '</td><td align="right">' + R1Vlr(aDados[nI][10]) + '</td><td align="right">' + R1Vlr(aDados[nI][16]) + '</td><td align="right">' + R1Vlr(aDados[nI][11]) +;
                    '</td><td align="right">' + R1Vlr(aDados[nI][12]) + '</td><td align="right">' + R1Vlr(aDados[nI][13]) +;
                    '</td><td align="right"><b>' + R1Vlr(aDados[nI][14]) + '</b></td>' +;
                    '<td>' + R1HtmPA(aDados[nI][15]) + '</td>' +;
                    '<td>' + R1HtmLst(R1Lista(aDados[nI][15], 6)) + '</td>' +;
                    '<td>' + R1HtmLst(R1Lista(aDados[nI][15], 7)) + '</td></tr>')
    Next nI

    aAdd(aHtml, '</table>')
    aAdd(aHtml, '<p style="color: #777777;">Mensagem automática - Protheus (' + R1_ROTINA + ' - EIC08 Carta de Crédito).</p>')
    aAdd(aHtml, '</body></html>')

    lRet            := U_ZGENMAIL(cDest, "", cAssunto, ArrTokStr(aHtml, CRLF), {}, !lJob, !lJob, R1_ROTINA, "EIC08 Carta de Credito")

    FWLogMsg("INFO", , "EIC08", R1_ROTINA, , "EMAIL", "E-mail " + IIf(ValType(lRet) == "L" .And. lRet, "enviado", "nao enviado") + " para " + cDest)

Return ( ValType(lRet) == "L" .And. lRet )

//-------------------------------------------------------------------
/*/{Protheus.doc} R1HtmPA
            PR vinculadas da carta para a célula do e-mail (um por linha).
@type       Static Function
@author     Joni
@since      15/11/2026
@param      aVinc, array, vínculos (R1Vinc)
@return     character, HTML
/*/
//-------------------------------------------------------------------
Static Function R1HtmPA(aVinc)
    Local aLin      := {}
    Local nI        := 0

    For nI := 1 To Len(aVinc)
        aAdd(aLin, R1Esc(aVinc[nI][1]) + "/" + R1Esc(aVinc[nI][2]) + " (" + R1Esc(aVinc[nI][3]) + ") " + R1Vlr(aVinc[nI][4]))
    Next nI

Return IIf(Len(aLin) == 0, "-", '<span style="white-space: nowrap;">' + ArrTokStr(aLin, '</span><br><span style="white-space: nowrap;">') + '</span>')

//-------------------------------------------------------------------
/*/{Protheus.doc} R1HtmLst
            Lista simples para a célula do e-mail (um item por linha).
@type       Static Function
@author     Joni
@since      15/11/2026
@param      aItens, array, itens
@return     character, HTML
/*/
//-------------------------------------------------------------------
Static Function R1HtmLst(aItens)
    Local aEsc      := {}
    Local nI        := 0

    For nI := 1 To Len(aItens)
        aAdd(aEsc, R1Esc(aItens[nI]))
    Next nI

Return IIf(Len(aEsc) == 0, "-", ArrTokStr(aEsc, "<br>"))

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Dest
            Destinatários do FS_C012221: códigos de usuário (e-mail do cadastro
            de usuários) e/ou e-mails diretos, separados por ";" ou "," (P-15).
@type       Static Function
@author     Joni
@since      19/10/2026
            15/11/2026: devolve também o motivo, para o aviso dizer qual o caso.
@return     array, {e-mails separados por ";" (vazio = ninguém), motivo/aviso}
/*/
//-------------------------------------------------------------------
Static Function R1Dest()
    Local aTok      := {}
    Local aMail     := {}
    Local aSemMail  := {}
    Local cPar      := ""
    Local cTok      := ""
    Local cMail     := ""
    Local cMotivo   := ""
    Local xPar      := Nil
    Local nI        := 0

    If !FWSX6Util():ExistsParam(R1_PARAM)
        Return {"", "O parâmetro " + R1_PARAM + " (destinatários do e-mail) não existe no dicionário deste ambiente."}
    EndIf

    xPar            := SuperGetMV(R1_PARAM, .F., "")
    If ValType(xPar) <> "C" .Or. Empty(xPar)
        Return {"", "O parâmetro " + R1_PARAM + " (destinatários do e-mail) está vazio. Informe nele os códigos de usuário e/ou e-mails, separados por ponto e vírgula."}
    EndIf

    cPar            := StrTran(AllTrim(xPar), ",", ";")
    aTok            := StrTokArr(cPar, ";")

    For nI := 1 To Len(aTok)
        cTok        := AllTrim(aTok[nI])
        If Empty(cTok)
            Loop
        EndIf
        If "@" $ cTok
            cMail   := cTok
        Else
            cMail   := AllTrim(UsrRetMail(cTok))
        EndIf
        If Empty(cMail)
            aAdd(aSemMail, cTok)
        ElseIf aScan(aMail, {|x| Lower(x) == Lower(cMail)}) == 0
            aAdd(aMail, cMail)
        EndIf
    Next nI

    If Len(aSemMail) > 0
        cMotivo     := "No parâmetro " + R1_PARAM + ", " + IIf(Len(aSemMail) == 1, "o usuário " + aSemMail[1] + " não existe ou não tem", ;
                       "os usuários " + ArrTokStr(aSemMail, ", ") + " não existem ou não têm") + " e-mail no cadastro de usuários."
    EndIf

Return {ArrTokStr(aMail, ";"), cMotivo}

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Aviso
            Aviso: na tela (menu) ou no log (Schedule).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      lJob, logical, .T. = Schedule
@param      cMsg, character, mensagem
@return     nil
/*/
//-------------------------------------------------------------------
Static Function R1Aviso(lJob, cMsg)
    FWLogMsg("WARN", , "EIC08", R1_ROTINA, , "AVISO", cMsg)
    If !lJob
        MsgAlert(cMsg, "Cartas de Crédito")
    EndIf
Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Esc
            Escapa texto para HTML.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cTxt, character, texto
@return     character, texto escapado
/*/
//-------------------------------------------------------------------
Static Function R1Esc(cTxt)
    Local cRet      := AllTrim(cValToChar(cTxt))

    cRet            := StrTran(cRet, "&", "&amp;")
    cRet            := StrTran(cRet, "<", "&lt;")
    cRet            := StrTran(cRet, ">", "&gt;")

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} R1Vlr
            Valor formatado.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nValor, numeric, valor
@return     character, valor formatado
/*/
//-------------------------------------------------------------------
Static Function R1Vlr(nValor)
Return AllTrim(Transform(nValor, "@E 999,999,999,999.99"))
