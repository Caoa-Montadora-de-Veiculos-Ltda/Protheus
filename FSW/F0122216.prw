#include "totvs.ch"
#include "fileio.ch"
//-------------------------------------------------------------------
// EIC08-ID01222-Carta de Crédito (MIT041) - biblioteca comum
//-------------------------------------------------------------------
// Rastro P55 da carta: operacao 3 (Carta de Credito). Sem bloqueio.
#define F22_OPERAC  "3"
#define F22_DSCOPE  "Carta de Credito"
// Ações do rastro P55 da carta (dentro da operação F22_OPERAC)
#define F22_AC_VINC "A"
#define F22_AC_DESV "B"
#define F22_AC_ASSO "C"
#define F22_AC_EASS "D"
#define F22_AC_RENO "E"
#define F22_AC_EXCL "F"
#define F22_AC_ELIQ "G"
#define F22_AC_INCL "H"
#define F22_AC_ALTE "I"
// 001079 (17/12/2026): negociação da carta (P59 capa + P63 itens)
#define F22_AC_NEGO "J"
#define F22_AC_ENEG "K"
#define F22_AC_DNEG "L"
// Status da capa P59 e dos itens P63
#define F22_NG_COMP "1"
#define F22_NG_PARC "2"
#define F22_NG_ESTO "3"
#define F22_NG_ABER "4"     // 001079 r5: em aberto (nenhuma parcela liquidada); fora do X3_CBOX até o próximo UPD
#define F22_IT_LIQ  "L"
#define F22_IT_EST  "E"
#define F22_IT_FAL  "F"
#define F22_IT_DES  "D"
#define F22_IT_ABE  "A"     // 001079 r5: parcela em aberto na negociação (incluída sem liquidar); fora do X3_CBOX até o próximo UPD
// P-25 (sugestão adotada em 19/10/2026): o vínculo pertence à CARTA (P57_NUMLC),
// não à revisão. .T. = os vínculos de todas as revisões valem para a revisão ativa
// (saldo da nova = montante novo - negociado). .F. = cada revisão só enxerga os seus.
#define F22_HERDA   .T.
// P-31: excluir a revisão ativa exclui também as revisões antigas (bloqueadas) da carta.
#define F22_EXCTOD  .T.
// Modo espião (conferência dos momentos do PE EICAP100 no teste)
#define F22_SPYFILE "\eic08_espiao.on"
#define F22_SPYLOG  "\eic08_espiao.log"
#define F22_SPYPAR  "FS_L012222"
// Posições do array devolvido por "LINHAS" (uma linha por registro da P58)
#define L58_REC     1
#define L58_RECSWB  2
#define L58_HAWB    3
#define L58_PODI    4
#define L58_INVOIC  5
#define L58_LINHA   6
#define L58_PARCEL  7
#define L58_PREFIX  8
#define L58_NUMDUP  9
#define L58_TIPTIT  10
#define L58_PGTANT  11
#define L58_HAWBD   12
#define L58_PODID   13
#define L58_INVOD   14
#define L58_LINHD   15
#define L58_PARCD   16
#define L58_RECSD   17
#define L58_PGTAD   18
#define L58_IDLC    19
#define L58_REVLC   20

Static __lSpy  := .F.
Static __nSpyT := -1

//-------------------------------------------------------------------
/*/{Protheus.doc} F0122216
            EIC08-ID01222-Carta de Crédito (MIT041) - biblioteca comum.
            Ponto único de regra da carta: os 4 saldos, vínculo PA x carta,
            lado _D (associação PA x INV), estornos, renovação e rastro P55.
            Uma só User Function (dispatcher), para não colidir nos 8
            caracteres úteis de U_ em fonte .prw.

            Ações (cAcao):
            TEMDIC                         -> lógico: P57 e P58 existem
            HERDA                          -> lógico: regra P-25 (F22_HERDA)
            SPYON                          -> lógico: modo espião ligado
            SPYLOG   cMomento, cTexto      -> lógico: grava linha do espião
            SALDOS   cIdLC                 -> {nSaldo, nVinc, nLiq, nPend, nAmount, nNeg} (001079: D-07;
                                              posição 2 = Valor Vinc., 6 = Valor Neg., Pend = Neg - Liq)
            RECALC   cIdLC                 -> lógico: recalcula e grava os 4 saldos
            LIVRE    nRecSWB               -> numérico: valor do PA a vincular (0 se já teve associação)
            ASSOCPA  nRecSWB               -> array de associações (SWB "P") do PA
            LINHAS   cIdLC                 -> array de linhas da P58 da carta
            CARTAPA  nRecSWB               -> {cIdLC, cNumLC, cRevLC, nPgtAnt, nAssoc} ou {}
            ATIVA    cIdLC                 -> RecNo da revisão ativa da carta (0 = nenhuma)
            VINCULA  cIdLC, aPAs, cOrigem  -> {lOk, cMsg} (aPAs = {{nRecSWB, nValor}, ...})
            DESVINC  cIdLC, nRecSWB, cOrig -> {lOk, cMsg}
            EXCLUI   cIdLC, cNumLC, cRevLC -> lógico (chamado dentro da transação do MVC)
            SINCPROC cHawb, cPoDi          -> array de RecNo SWB pendentes de vínculo (Carta L/C informada)
            SINCLC   cIdLC                 -> numérico: correções feitas na carta
            RASTRO   cAcao, cObs, cIdLC, nRecSWB, nRecD -> lógico
            ENCERR   cIdLC                 -> lógico: carta encerrada (P57_FIM = "1")
            WHENXLC                        -> lógico: X3_WHEN do WB_XLC (só na liquidação de parcela tipo F)
            VLDXLC                         -> lógico: X3_VALID do WB_XLC (carta válida para a parcela)
            FILXLC                         -> lógico: filtro da consulta P57LC (P57 posicionada)
            VINCXLC  nRecSWB               -> {nStatus, cMsg}: vínculo pela Carta L/C da parcela
                                              (0 = nada a fazer, 1 = vinculado, 2 = não vinculado e campo limpo)
            VLDASSO  cHawb, lSoAtual       -> caractere: associações novas da TRB recusadas (vazio = ok)
            ESTASSO                        -> caractere: estorno da associação (TRB posicionada) recusado
                                              por carta encerrada (vazio = ok)
            -- 001079 (17/12/2026) --
            WHENXLC / VLDXLC / FILXLC      -> neutras (.F. / .T. / .T.): WB_XLC visual, sem vínculo automático
            VINCXLC  nRecSWB               -> {0, ""} (vínculo automático retirado)
            PRLIVRE  nRecSWB               -> numérico: valor da PR vinculável (0 = não pode)
            VLDPR    nRecSWB               -> caractere: motivo da recusa da PR (vazio = pode vincular)
            NEGPEND  cIdLC                 -> array de PR vinculadas e não negociadas
                                              {nRecP58, nRecSWB, cFilSWB, cHawb, cParc, cPrefixo, cNum, cTipo, nValor, dVenc}
            NEGBCO   aFiliais, cBco, cAg, cCta -> array das filiais sem o banco/agência/conta (SA6)
            NEGOCIA  cIdLC, aRecP58, aDados -> {lOk, cNumNeg, aLog}; aDados = {cContrato, cBanco, cAgencia,
                                              cConta, dLiq, cMotBx, nTaxa}; aLog = {{cFilial, cTitulo, lOk, cMsg}}
            NEGITENS cNumNeg ou cIdLC      -> array de itens P63
                                              {nRecP63, cNumNeg, cItem, cFilSWB, nRecSWB, cHawb, cParc, cPrefixo,
                                               cNum, cTipo, nValor, cStatus, cTipoAtual(PR/PA), lAssociado, cMsg}
            NEGESTOR cNumNeg, aRecP63      -> {lOk, aLog}: estorna PA para PR (item sem associação)
            NEGDESV  cNumNeg, aRecP63      -> {lOk, aLog}: tira só da negociação a PR não liquidada (a PR fica na carta)
            NEGEXCL  cNumNeg               -> {lOk, aLog}: exclui a negociação; recusa tudo antes de mexer se PA
                                              associado a desembaraço, compensado ou não achado no SE2
            NEGTRAVA nRecSWB, cMomento     -> caractere: recusa no câmbio/financeiro (vazio = ok)
                                              cMomento: "LIQUIDA" (7a), "ESTORNO" (7b), "TITULO" (7c)
            MOTMOV   cMotBx                -> lógico: motivo movimenta banco (F7G_MOVBCO = S)

@type       User Function
@author     Joni
@since      19/10/2026
@version    12.1.2510
@param      cAcao, character, ação (ver lista acima)
@param      xPar1, variant, parâmetro 1 da ação
@param      xPar2, variant, parâmetro 2 da ação
@param      xPar3, variant, parâmetro 3 da ação
@param      xPar4, variant, parâmetro 4 da ação
@param      xPar5, variant, parâmetro 5 da ação
@return     variant, conforme a ação
@history    19/10/2026; Joni; Criação (GAP EIC08 - MIT041 Carta de Crédito V3).
@history    26/10/2026; Joni; LIVRE: PA já associado não vai para a carta (P-09 respondida); revisão ativa comparada pelo número.
@history    28/10/2026; Joni; Retorno da CAOA (rodada 4): WB_XLC guarda o número da carta (F3 P57LC, validação, WHEN só
            na liquidação de tipo F, vínculo automático ao salvar o câmbio); carta encerrada (P57_FIM) sem movimento;
            associação do PA recusada se o embarque (W6_DT_EMB) passa do 44C da carta (VLDASSO).
@history    29/10/2026; Odair Junior; Retorno da CAOA (rodada 5): SALDOS arredondado nas casas dos campos da P57 (o resíduo
            de ponto flutuante das somas aparecia como -0,00 no Cockpit).
@history    03/11/2026; Joni; Retorno da CAOA (rodada 6): vincular e desvincular PA não gravam mais linha na P55; o texto
            da carta vai no P55_OBSERV da linha ativa do PA (F22ObsPA) e sai quando o vínculo é desfeito (desvincular,
            excluir a carta, estorno da liquidação). Os demais rastros da carta continuam.
@history    17/12/2026; Joni; Chamado 001079 (reestruturação): a carta passa a vincular PR aprovada e não liquidada
            de qualquer filial (PRLIVRE/VLDPR, D-01/D-02); fim do vínculo automático pelo câmbio (WHENXLC/VLDXLC/
            FILXLC/VINCXLC neutras, SINCPROC sem pendentes; o estorno da liquidação não tira mais da carta);
            negociação da carta P59/P63 (NEGPEND, NEGBCO, NEGOCIA, NEGITENS, NEGESTOR, NEGDESV, NEGTRAVA, MOTMOV)
            com baixa PR para PA por parcela na filial dela; saldos D-07 (Valor Vinc., Valor Neg., Saldo Disp.,
            Pendente); rastro P55 com P55_NEGOLC/P55_CONTLC.
@history    17/12/2026; Joni; Chamado 001079 (rodada 2, alinhamento com a tela): rastro da negociação acha a carta na
            filial dela (F22Rastro cFilLC); P59 pela ordem P59_FILIAL+P59_NUMNEG do SIX (F22P59Ord); número da P59
            confirmado só com a capa gravada (RollBackSX8 na falha); Private __lNegLC nas baixas/estornos automáticos
            (os PEs do financeiro e do câmbio pulam a NEGTRAVA); DESVINC só PR não liquidada; textos do vínculo
            PA -> PR; retiradas as statics do vínculo automático sem uso (F22PendF, F22WhenX, F22VldX, F22FilX,
            F22VincX e as auxiliares F22PorNum, F22MemTrb, F22CtxPar, F22CartaOk).
@history    21/12/2026; Joni; Chamado 001079 r4 (Alexandre 21/12): P58_TIPTIT acompanha a SWB na baixa/estorno
            (F22P58Tip); estorno da negociação devolve P63_TIPO = PR e NEGITENS mostra o tipo atual da SWB;
            NEGDESV tira a PR só da negociação (F22DesNeg, P58 fica); ação nova NEGEXCL (F22NegExc).
@history    22/12/2026; Joni; Chamado 001079 r5 (Alexandre 22/12): a parcela só pode estar em uma negociação
            (F22NegAtv no NEGPEND, NEGOCIA, NEGINCL e NEGLIQ); NEGOCIA com xPar4 = .F. grava em aberto (item A,
            capa 4); ações novas NEGLIQ (Liquidar Negociação, F22NegLiq), NEGINCL (Nova Parcela, F22NegInc),
            NEGSIT (situação derivada dos itens) e NEGATIVA; NEGDESV (Excluir Parcela) só em aberto e, sem
            parcela ativa, exclui a negociação (F22NegExc); F22P59Sts com Em aberto e totais pelos itens ativos.
/*/
//-------------------------------------------------------------------
User Function F0122216(cAcao, xPar1, xPar2, xPar3, xPar4, xPar5)
    Local xRet      := Nil
    Local aArea     := GetArea()

    Default cAcao   := ""

    cAcao           := Upper(AllTrim(cAcao))

    Do Case
        Case cAcao == "TEMDIC"
            xRet := F22TemDic()
        Case cAcao == "HERDA"
            xRet := F22_HERDA
        Case cAcao == "SPYON"
            xRet := F22SpyOn()
        Case cAcao == "SPYLOG"
            xRet := F22SpyLog(xPar1, xPar2)
        Case cAcao == "SALDOS"
            xRet := F22Saldos(xPar1)
        Case cAcao == "RECALC"
            xRet := F22Recalc(xPar1)
        Case cAcao == "LIVRE"
            xRet := F22Livre(xPar1)
        Case cAcao == "ASSOCPA"
            xRet := F22AssPA(xPar1)
        Case cAcao == "LINHAS"
            xRet := F22Linhas(xPar1)
        Case cAcao == "CARTAPA"
            xRet := F22CartPA(xPar1)
        Case cAcao == "ATIVA"
            xRet := F22Alvo(xPar1)
        Case cAcao == "VINCULA"
            xRet := F22Vinc(xPar1, xPar2, xPar3)
        Case cAcao == "DESVINC"
            xRet := F22Desv(xPar1, xPar2, xPar3)
        Case cAcao == "EXCLUI"
            xRet := F22Exclui(xPar1, xPar2, xPar3)
        Case cAcao == "SINCPROC"
            xRet := F22SincPr(xPar1, xPar2)
        Case cAcao == "SINCLC"
            xRet := F22SincLC(xPar1)
        Case cAcao == "RASTRO"
            xRet := F22Rastro(xPar1, xPar2, xPar3, xPar4, xPar5)
        Case cAcao == "ENCERR"
            xRet := F22EncId(xPar1)
        // 001079 (D-02/D-08): fim do vínculo automático pela Carta L/C do câmbio. O WB_XLC passa a
        // visual; as ações ficam neutras para não quebrar dicionário antigo (WHEN/VALID/F3).
        Case cAcao == "WHENXLC"
            xRet := .F.
        Case cAcao == "VLDXLC"
            xRet := .T.
        Case cAcao == "FILXLC"
            xRet := .T.
        Case cAcao == "VINCXLC"
            xRet := {0, ""}
        Case cAcao == "PRLIVRE"
            xRet := F22PRLiv(xPar1)
        Case cAcao == "VLDPR"
            xRet := F22VldPR(xPar1, .F.)
        Case cAcao == "NEGPEND"
            xRet := F22NegPen(xPar1)
        Case cAcao == "NEGBCO"
            xRet := F22NegBco(xPar1, xPar2, xPar3, xPar4)
        Case cAcao == "NEGOCIA"         // 001079 r5: xPar4 = .F. grava a negociação em aberto, sem liquidar
            xRet := F22Negoc(xPar1, xPar2, xPar3, xPar4)
        Case cAcao == "NEGLIQ"          // 001079 r5: Liquidar Negociação (xPar1 = número, xPar2 = dados, xPar3 = RecNo P63 ou vazio)
            xRet := F22NegLiq(xPar1, xPar3, xPar2)
        Case cAcao == "NEGINCL"         // 001079 r5: Nova Parcela (xPar1 = número, xPar2 = RecNo P58)
            xRet := F22NegInc(xPar1, xPar2)
        Case cAcao == "NEGSIT"          // 001079 r5: {cSituação A/L, nLiquidadas, nAtivas, nEmAberto}
            xRet := F22NegSit(xPar1)
        Case cAcao == "NEGATIVA"        // 001079 r5: negociação ativa da parcela (RecNo SWB), exceto xPar2
            xRet := F22NegAtv(xPar1, xPar2)
        Case cAcao == "NEGITENS"
            xRet := F22NegItn(xPar1)
        Case cAcao == "NEGESTOR"
            xRet := F22NegEst(xPar1, xPar2)
        Case cAcao == "NEGDESV"
            xRet := F22NegDes(xPar1, xPar2)
        Case cAcao == "NEGEXCL"         // 001079 r4 item 4: Excluir Negociação
            xRet := F22NegExc(xPar1)
        Case cAcao == "NEGTRAVA"
            xRet := F22NegTrv(xPar1, xPar2)
        Case cAcao == "MOTMOV"
            xRet := F22MotMov(xPar1)
        Case cAcao == "VLDASSO"
            xRet := F22VldAss(xPar1, xPar2)
        Case cAcao == "ESTASSO"
            xRet := F22EstAss()
        // 001083 (FFC): troca PR -> PA da parcela (xPar1 = RecNo SWB, xPar2 = .T. estorno PA -> PR,
        // xPar3 = {contrato, banco, agência, conta, dtLiq, motBx, taxa}); mesma baixa da carta,
        // sem os campos da negociação (cNumNeg vazio). Roda na transação do chamador, cFilAnt na filial da parcela.
        Case cAcao == "BXPRPA"
            xRet := F22BxTit(xPar1, xPar2, xPar3, "")
        Otherwise
            xRet := Nil
    EndCase

    RestArea(aArea)

Return xRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Id
            Normaliza o ID da carta (P57_ID_LC) no tamanho do campo.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, ID da carta
@return     character, ID com o tamanho do campo
/*/
//-------------------------------------------------------------------
Static Function F22Id(cIdLC)
    Default cIdLC   := ""
Return PadR(AllTrim(cIdLC), TamSX3("P57_ID_LC")[1])

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Rnd
            Arredonda um valor nas casas decimais do campo; zero negativo vira
            zero (o resíduo de ponto flutuante aparecia como -0,00 nas telas).
@type       Static Function
@author     Odair Junior
@since      29/10/2026
@param      nValor, numeric, valor
@param      cCampo, character, campo que define as casas decimais
@return     numeric, valor arredondado
/*/
//-------------------------------------------------------------------
Static Function F22Rnd(nValor, cCampo)
    Local aTam      := {}
    Local nDec      := 2

    If ValType(cCampo) == "C" .And. !Empty(cCampo)
        aTam        := TamSX3(cCampo)
        If ValType(aTam) == "A" .And. Len(aTam) >= 3 .And. !Empty(aTam[3])
            nDec    := aTam[2]
        EndIf
    EndIf

    nValor          := Round(nValor, nDec)

Return IIf(nValor == 0, 0, nValor)

//-------------------------------------------------------------------
/*/{Protheus.doc} F22TemDic
            Indica se o dicionário da carta (P57/P58) existe e abre as tabelas.
@type       Static Function
@author     Joni
@since      19/10/2026
@return     logical, .T. se P57 e P58 existem
/*/
//-------------------------------------------------------------------
Static Function F22TemDic()
    Local lRet      := .F.

    lRet            := FWAliasInDic("P57") .And. FWAliasInDic("P58")

    If lRet
        lRet        := ( Select("P57") > 0 .Or. ChkFile("P57") ) .And. ( Select("P58") > 0 .Or. ChkFile("P58") )
    EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SpyOn
            Modo espião ligado? Arquivo F22_SPYFILE no RootPath ou parâmetro
            FS_L012222 = .T. (se existir). Reavalia a cada 60 s por thread.
@type       Static Function
@author     Joni
@since      19/10/2026
@return     logical, .T. se o espião está ligado
/*/
//-------------------------------------------------------------------
Static Function F22SpyOn()
    Local nAgora    := Seconds()
    Local xPar      := Nil

    If __nSpyT < 0 .Or. Abs(nAgora - __nSpyT) > 60
        __nSpyT     := nAgora
        __lSpy      := File(F22_SPYFILE)
        If !__lSpy
            xPar    := SuperGetMV(F22_SPYPAR, .F., .F.)
            __lSpy  := ( ValType(xPar) == "L" .And. xPar )
        EndIf
    EndIf

Return __lSpy

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SpyLog
            Grava uma linha do espião: momento, pilha, transação e o que está
            posicionado (SWA, SWB, TRB). Só grava com o espião ligado.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cMomento, character, momento (ex.: ParamIxb do PE)
@param      cTexto, character, complemento livre
@return     logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F22SpyLog(cMomento, cTexto)
    Local aPartes   := {}
    Local aPilha    := {}
    Local cLinha    := ""
    Local nI        := 0
    Local nHnd      := 0

    Default cMomento := ""
    Default cTexto   := ""

    If !F22SpyOn()
        Return .F.
    EndIf

    For nI := 2 To 10
        If !Empty(ProcName(nI))
            aAdd(aPilha, ProcName(nI) + "(" + cValToChar(ProcLine(nI)) + ")")
        EndIf
    Next nI

    aAdd(aPartes, DToS(Date()) + " " + Time())
    aAdd(aPartes, "thr " + cValToChar(ThreadId()))
    aAdd(aPartes, "usr " + RetCodUsr())
    aAdd(aPartes, "momento=" + cValToChar(cMomento))
    aAdd(aPartes, "InTransact=" + IIf(InTransact(), "S", "N"))
    aAdd(aPartes, "pilha=" + ArrTokStr(aPilha, "<"))
    aAdd(aPartes, F22SpyCtx())
    If !Empty(cTexto)
        aAdd(aPartes, cTexto)
    EndIf

    cLinha          := ArrTokStr(aPartes, " | ")

    FWLogMsg("INFO", , "EIC08", "F0122216", , "ESPIAO", cLinha)

    nHnd            := FOpen(F22_SPYLOG, FO_READWRITE + FO_SHARED)
    If nHnd < 0
        nHnd        := FCreate(F22_SPYLOG)
    EndIf
    If nHnd >= 0
        FSeek(nHnd, 0, FS_END)
        FWrite(nHnd, cLinha + CRLF)
        FClose(nHnd)
    EndIf

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SpyCtx
            Monta o texto com o contexto posicionado para o espião.
@type       Static Function
@author     Joni
@since      19/10/2026
@return     character, contexto
/*/
//-------------------------------------------------------------------
Static Function F22SpyCtx()
    Local aCtx      := {}

    If Type("M->WA_HAWB") == "C"
        aAdd(aCtx, "M->WA_HAWB=" + AllTrim(M->WA_HAWB))
    EndIf
    If Type("M->WA_PO_DI") == "C"
        aAdd(aCtx, "M->WA_PO_DI=" + M->WA_PO_DI)
    EndIf
    If Select("SWA") > 0
        aAdd(aCtx, "SWA rec=" + cValToChar(SWA->(RecNo())) + " hawb=" + AllTrim(SWA->WA_HAWB) + " podi=" + SWA->WA_PO_DI)
    EndIf
    If Select("SWB") > 0
        aAdd(aCtx, "SWB rec=" + cValToChar(SWB->(RecNo())) + " hawb=" + AllTrim(SWB->WB_HAWB) + " podi=" + SWB->WB_PO_DI +;
                   " tiporeg=" + SWB->WB_TIPOREG + " ca_dt=" + DToS(SWB->WB_CA_DT) + " linha=" + SWB->WB_LINHA +;
                   " numpo=" + AllTrim(SWB->WB_NUMPO) + " pgtant=" + cValToChar(SWB->WB_PGTANT) +;
                   IIf(SWB->(FieldPos("WB_XLC")) > 0, " xlc=" + SWB->(FieldGet(FieldPos("WB_XLC"))), " xlc=(sem campo)"))
    EndIf
    If Select("TRB") > 0
        If TRB->(FieldPos("WB_PO_DI")) > 0 .And. TRB->(FieldPos("WB_CA_DT")) > 0
            aAdd(aCtx, "TRB rec=" + cValToChar(TRB->(RecNo())) +;
                       IIf(TRB->(FieldPos("WB_RECNO")) > 0, " wb_recno=" + cValToChar(TRB->WB_RECNO), "") +;
                       " podi=" + TRB->WB_PO_DI +;
                       IIf(TRB->(FieldPos("WB_TIPOREG")) > 0, " tiporeg=" + TRB->WB_TIPOREG, "") +;
                       " ca_dt=" + DToS(TRB->WB_CA_DT) +;
                       IIf(TRB->(FieldPos("WB_PGTANT")) > 0, " pgtant=" + cValToChar(TRB->WB_PGTANT), "") +;
                       " del=" + IIf(TRB->(Deleted()), "S", "N"))
        EndIf
    EndIf
    If Type("nOpca") == "N"
        aAdd(aCtx, "nOpca=" + cValToChar(nOpca))
    EndIf
    If Type("lEstAdt") == "L"
        aAdd(aCtx, "lEstAdt=" + IIf(lEstAdt, "S", "N"))
    EndIf

Return ArrTokStr(aCtx, " ; ")

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Saldos
            Calcula (sem gravar) os saldos da carta a partir da P58 e da P63.
            001079 (D-07): Valor Vinc. = soma P58_PGTANT; Valor Neg. = soma dos
            itens P63 liquidados; Liquidado = soma P58_PGTA_D; Pendente = Valor
            Neg. - Liquidado; Saldo Disp. = P57_AMOUNT - Valor Vinc.
            Com F22_HERDA as linhas de todas as revisões do mesmo número contam.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC da revisão
@return     array, {nSaldoDisp, nValorVinc, nLiq, nPend, nAmount, nValorNeg}
/*/
//-------------------------------------------------------------------
Static Function F22Saldos(cIdLC)
    Local aRet      := {0, 0, 0, 0, 0, 0}
    Local aAreaP57  := {}
    Local cAliQ     := ""
    Local cNumLC    := ""
    Local nAmount   := 0
    Local nNeg      := 0
    Local nLiq      := 0
    Local nVNeg     := 0

    If !F22TemDic() .Or. Empty(cIdLC)
        Return aRet
    EndIf

    aAreaP57        := P57->(GetArea())
    cIdLC           := F22Id(cIdLC)

    P57->(DbSetOrder(1))    // P57_FILIAL+P57_ID_LC
    If !P57->(DbSeek(xFilial("P57") + cIdLC))
        RestArea(aAreaP57)
        Return aRet
    EndIf

    cNumLC          := P57->P57_NUMLC
    nAmount         := P57->P57_AMOUNT
    cAliQ           := GetNextAlias()

    If F22_HERDA
        BeginSql Alias cAliQ
            SELECT COALESCE(SUM(P58.P58_PGTANT), 0) AS NEG,
                   COALESCE(SUM(P58.P58_PGTA_D), 0) AS LIQ
              FROM %table:P58% P58
             INNER JOIN %table:P57% P57
                ON P57.P57_FILIAL = P58.P58_FILIAL
               AND P57.P57_ID_LC  = P58.P58_ID_LC
               AND P57.%notDel%
             WHERE P58.P58_FILIAL = %xfilial:P58%
               AND P57.P57_NUMLC  = %exp:cNumLC%
               AND P58.%notDel%
        EndSql
    Else
        BeginSql Alias cAliQ
            SELECT COALESCE(SUM(P58.P58_PGTANT), 0) AS NEG,
                   COALESCE(SUM(P58.P58_PGTA_D), 0) AS LIQ
              FROM %table:P58% P58
             WHERE P58.P58_FILIAL = %xfilial:P58%
               AND P58.P58_ID_LC  = %exp:cIdLC%
               AND P58.%notDel%
        EndSql
    EndIf

    TCSetField(cAliQ, "NEG", "N", 16, 2)
    TCSetField(cAliQ, "LIQ", "N", 16, 2)

    If !(cAliQ)->(Eof())
        nNeg        := (cAliQ)->NEG
        nLiq        := (cAliQ)->LIQ
    EndIf
    (cAliQ)->(DbCloseArea())

    // 001079 (D-07): nNeg (P58_PGTANT) passa a ser o "Valor Vinc."; o "Valor Neg." é a soma das PR
    // negociadas (itens P63 liquidados das linhas da carta); Pendente = Negociado - Liquidado(associado)
    nVNeg           := F22SomNeg(cNumLC, cIdLC)

    // arredondado nas casas dos campos da P57: sem o resíduo de ponto flutuante (-0,00 na tela) - rodada 5
    // posições: 1 Saldo Disp. (Montante - Vinculado), 2 Valor Vinc., 3 Liquidado, 4 Pendente, 5 Montante, 6 Valor Neg.
    aRet            := {F22Rnd(nAmount - nNeg, "P57_SLDDIS"), F22Rnd(nNeg, "P57_VALNEG"), F22Rnd(nLiq, "P57_VALLIQ"),;
                        F22Rnd(nVNeg - nLiq, "P57_VALPEN"), nAmount, F22Rnd(nVNeg, "P57_VALNEG")}

    RestArea(aAreaP57)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Alvo
            RecNo da revisão que recebe vínculos e recálculo. Com F22_HERDA é a
            revisão ativa (P57_BLOQRV vazio) do mesmo número; sem herança, a própria.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC de qualquer revisão da carta
@return     numeric, RecNo da P57 (0 se não houver revisão ativa)
/*/
//-------------------------------------------------------------------
Static Function F22Alvo(cIdLC)
    Local aAreaP57  := {}
    Local cChave    := ""
    Local nRevMax   := -1
    Local nRet      := 0

    If !F22TemDic() .Or. Empty(cIdLC)
        Return 0
    EndIf

    aAreaP57        := P57->(GetArea())
    cIdLC           := F22Id(cIdLC)

    P57->(DbSetOrder(1))    // P57_FILIAL+P57_ID_LC
    If P57->(DbSeek(xFilial("P57") + cIdLC))
        If !F22_HERDA .Or. Empty(P57->P57_BLOQRV)
            nRet    := P57->(RecNo())
        Else
            cChave  := xFilial("P57") + P57->P57_NUMLC
            P57->(DbSetOrder(2))    // P57_FILIAL+P57_NUMLC
            P57->(DbSeek(cChave))
            While !P57->(Eof()) .And. P57->(P57_FILIAL + P57_NUMLC) == cChave
                // revisao numerica ("0", "1", ... "10"): compara pelo valor, nao pelo texto (26/10)
                If Empty(P57->P57_BLOQRV) .And. Val(P57->P57_REVLC) > nRevMax
                    nRevMax := Val(P57->P57_REVLC)
                    nRet    := P57->(RecNo())
                EndIf
                P57->(DbSkip())
            EndDo
        EndIf
    EndIf

    RestArea(aAreaP57)

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Recalc
            Recalcula e grava os 4 saldos na revisão alvo (F22Alvo).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC de qualquer revisão da carta
@return     logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F22Recalc(cIdLC)
    Local aAreaP57  := {}
    Local aSld      := {}
    Local lRet      := .F.
    Local nRecAlvo  := 0

    If !F22TemDic()
        Return .F.
    EndIf

    aAreaP57        := P57->(GetArea())
    nRecAlvo        := F22Alvo(cIdLC)

    If nRecAlvo > 0
        P57->(DbGoTo(nRecAlvo))
        aSld        := F22Saldos(P57->P57_ID_LC)
        P57->(DbGoTo(nRecAlvo))
        If RecLock("P57", .F.)
            P57->P57_SLDDIS := aSld[1]
            // 001079 (D-07): com o campo novo P57_VALVIN, ele guarda o vinculado e P57_VALNEG o negociado
            If P57->(FieldPos("P57_VALVIN")) > 0
                P57->P57_VALVIN := aSld[2]
                P57->P57_VALNEG := aSld[6]
            Else
                P57->P57_VALNEG := aSld[2]
            EndIf
            P57->P57_VALLIQ := aSld[3]
            P57->P57_VALPEN := aSld[4]
            P57->(MsUnlock())
            lRet    := .T.
        EndIf
    EndIf

    RestArea(aAreaP57)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Livre
            Valor do PA que pode ir para a carta (P-09 respondida pela CAOA em 26/10):
            só PA sem nenhuma associação (SWB "P"), pelo valor total
            WB_PGTANT - WB_SLDELI. PA já associado, mesmo com sobra, devolve 0.
            Associação identificada como no padrão (isCompensado,
            EICAP100.PRW:13983): WB_NUMPO + WB_LINHA + WB_FORN + WB_LOJA, tipo P.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F (PA)
@return     numeric, valor do PA a vincular (0 = não pode ir para a carta)
/*/
//-------------------------------------------------------------------
Static Function F22Livre(nRecSWB)
    Local aAreaSWB  := SWB->(GetArea())
    Local aAss      := {}
    Local nTot      := 0

    Default nRecSWB := 0

    If nRecSWB <= 0
        Return 0
    EndIf

    SWB->(DbGoTo(nRecSWB))
    If SWB->(Eof()) .Or. SWB->(Deleted()) .Or. !(SWB->WB_PO_DI == "F")
        RestArea(aAreaSWB)
        Return 0
    EndIf

    nTot            := SWB->WB_PGTANT
    If SWB->(FieldPos("WB_SLDELI")) > 0
        nTot        -= SWB->WB_SLDELI
    EndIf

    // P-09 (26/10): PA com qualquer associação nao vai para a carta, mesmo com sobra
    aAss            := F22AssPA(nRecSWB)
    If Len(aAss) > 0
        nTot        := 0
    EndIf

    RestArea(aAreaSWB)

Return Max(Round(nTot, 2), 0)

//-------------------------------------------------------------------
/*/{Protheus.doc} F22AssPA
            Associações (parcelas "P" do câmbio de desembaraço) de um PA.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F (PA)
@return     array, {{nRecP, nValor}, ...}
/*/
//-------------------------------------------------------------------
Static Function F22AssPA(nRecSWB)
    Local aRet      := {}
    Local aAreaSWB  := SWB->(GetArea())
    Local cAliQ     := ""
    Local cHawb     := ""
    Local cLinha    := ""
    Local cForn     := ""
    Local cLoja     := ""
    Local cTipP     := ""

    Default nRecSWB := 0

    If nRecSWB <= 0
        Return aRet
    EndIf

    SWB->(DbGoTo(nRecSWB))
    If SWB->(Eof())
        RestArea(aAreaSWB)
        Return aRet
    EndIf

    cHawb           := AllTrim(SWB->WB_HAWB)
    cLinha          := SWB->WB_LINHA
    cForn           := SWB->WB_FORN
    cLoja           := SWB->WB_LOJA
    cTipP           := PadR("P", TamSX3("WB_TIPOREG")[1])
    cAliQ           := GetNextAlias()

    BeginSql Alias cAliQ
        SELECT SWB.R_E_C_N_O_ AS RECP, SWB.WB_PGTANT
          FROM %table:SWB% SWB
         WHERE SWB.WB_FILIAL  = %xfilial:SWB%
           AND SWB.WB_PO_DI   = 'D'
           AND SWB.WB_TIPOREG = %exp:cTipP%
           AND RTRIM(SWB.WB_NUMPO) = %exp:cHawb%
           AND SWB.WB_LINHA   = %exp:cLinha%
           AND SWB.WB_FORN    = %exp:cForn%
           AND SWB.WB_LOJA    = %exp:cLoja%
           AND SWB.%notDel%
         ORDER BY SWB.R_E_C_N_O_
    EndSql

    While !(cAliQ)->(Eof())
        aAdd(aRet, {(cAliQ)->RECP, (cAliQ)->WB_PGTANT})
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    RestArea(aAreaSWB)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Linhas
            Linhas da P58 da carta (todas as revisões do número com F22_HERDA).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC
@return     array, uma posição por linha (índices L58_*)
/*/
//-------------------------------------------------------------------
Static Function F22Linhas(cIdLC)
    Local aRet      := {}
    Local aAreaP57  := {}
    Local cAliQ     := ""
    Local cNumLC    := ""

    If !F22TemDic() .Or. Empty(cIdLC)
        Return aRet
    EndIf

    aAreaP57        := P57->(GetArea())
    cIdLC           := F22Id(cIdLC)

    P57->(DbSetOrder(1))
    If !P57->(DbSeek(xFilial("P57") + cIdLC))
        RestArea(aAreaP57)
        Return aRet
    EndIf
    cNumLC          := P57->P57_NUMLC
    cAliQ           := GetNextAlias()

    If F22_HERDA
        BeginSql Alias cAliQ
            SELECT P58.R_E_C_N_O_ AS RECP58, P58.P58_RECSWB, P58.P58_HAWB, P58.P58_PO_DI, P58.P58_INVOIC,
                   P58.P58_LINHA, P58.P58_PARCEL, P58.P58_PREFIX, P58.P58_NUMDUP, P58.P58_TIPTIT,
                   P58.P58_PGTANT, P58.P58_HAWB_D, P58.P58_PODI_D, P58.P58_INVO_D, P58.P58_LINH_D,
                   P58.P58_PARC_D, P58.P58_RECS_D, P58.P58_PGTA_D, P58.P58_ID_LC, P57.P57_REVLC
              FROM %table:P58% P58
             INNER JOIN %table:P57% P57
                ON P57.P57_FILIAL = P58.P58_FILIAL
               AND P57.P57_ID_LC  = P58.P58_ID_LC
               AND P57.%notDel%
             WHERE P58.P58_FILIAL = %xfilial:P58%
               AND P57.P57_NUMLC  = %exp:cNumLC%
               AND P58.%notDel%
             ORDER BY P58.P58_HAWB, P58.P58_LINHA, P58.R_E_C_N_O_
        EndSql
    Else
        BeginSql Alias cAliQ
            SELECT P58.R_E_C_N_O_ AS RECP58, P58.P58_RECSWB, P58.P58_HAWB, P58.P58_PO_DI, P58.P58_INVOIC,
                   P58.P58_LINHA, P58.P58_PARCEL, P58.P58_PREFIX, P58.P58_NUMDUP, P58.P58_TIPTIT,
                   P58.P58_PGTANT, P58.P58_HAWB_D, P58.P58_PODI_D, P58.P58_INVO_D, P58.P58_LINH_D,
                   P58.P58_PARC_D, P58.P58_RECS_D, P58.P58_PGTA_D, P58.P58_ID_LC, P57.P57_REVLC
              FROM %table:P58% P58
             INNER JOIN %table:P57% P57
                ON P57.P57_FILIAL = P58.P58_FILIAL
               AND P57.P57_ID_LC  = P58.P58_ID_LC
               AND P57.%notDel%
             WHERE P58.P58_FILIAL = %xfilial:P58%
               AND P58.P58_ID_LC  = %exp:cIdLC%
               AND P58.%notDel%
             ORDER BY P58.P58_HAWB, P58.P58_LINHA, P58.R_E_C_N_O_
        EndSql
    EndIf

    TCSetField(cAliQ, "P58_PGTANT", "N", 16, 2)
    TCSetField(cAliQ, "P58_PGTA_D", "N", 16, 2)

    While !(cAliQ)->(Eof())
        aAdd(aRet, { (cAliQ)->RECP58     ,;
                     (cAliQ)->P58_RECSWB ,;
                     (cAliQ)->P58_HAWB   ,;
                     (cAliQ)->P58_PO_DI  ,;
                     (cAliQ)->P58_INVOIC ,;
                     (cAliQ)->P58_LINHA  ,;
                     (cAliQ)->P58_PARCEL ,;
                     (cAliQ)->P58_PREFIX ,;
                     (cAliQ)->P58_NUMDUP ,;
                     (cAliQ)->P58_TIPTIT ,;
                     (cAliQ)->P58_PGTANT ,;
                     (cAliQ)->P58_HAWB_D ,;
                     (cAliQ)->P58_PODI_D ,;
                     (cAliQ)->P58_INVO_D ,;
                     (cAliQ)->P58_LINH_D ,;
                     (cAliQ)->P58_PARC_D ,;
                     (cAliQ)->P58_RECS_D ,;
                     (cAliQ)->P58_PGTA_D ,;
                     (cAliQ)->P58_ID_LC  ,;
                     (cAliQ)->P57_REVLC  })
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    RestArea(aAreaP57)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22RecP58
            RecNo das linhas da P58 de um PA (em qualquer carta).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@return     array, {{nRecP58, cIdLC, nPgtAnt, nPgtaD, nRecsD}, ...}
/*/
//-------------------------------------------------------------------
Static Function F22RecP58(nRecSWB)
    Local aRet      := {}
    Local cAliQ     := GetNextAlias()

    BeginSql Alias cAliQ
        SELECT P58.R_E_C_N_O_ AS RECP58, P58.P58_ID_LC, P58.P58_PGTANT, P58.P58_PGTA_D, P58.P58_RECS_D
          FROM %table:P58% P58
         WHERE P58.P58_FILIAL = %xfilial:P58%
           AND P58.P58_RECSWB = %exp:nRecSWB%
           AND P58.%notDel%
         ORDER BY P58.R_E_C_N_O_
    EndSql

    TCSetField(cAliQ, "P58_PGTANT", "N", 16, 2)
    TCSetField(cAliQ, "P58_PGTA_D", "N", 16, 2)

    While !(cAliQ)->(Eof())
        aAdd(aRet, {(cAliQ)->RECP58, (cAliQ)->P58_ID_LC, (cAliQ)->P58_PGTANT, (cAliQ)->P58_PGTA_D, (cAliQ)->P58_RECS_D})
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22CartPA
            Carta a que o PA está vinculado.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@return     array, {cIdLC, cNumLC, cRevLC, nPgtAnt, nAssoc} ou {} se não vinculado
/*/
//-------------------------------------------------------------------
Static Function F22CartPA(nRecSWB)
    Local aRet      := {}
    Local aLin      := {}
    Local aAreaP57  := {}
    Local cIdLC     := ""
    Local nPgt      := 0
    Local nAss      := 0
    Local nI        := 0

    Default nRecSWB := 0

    If !F22TemDic() .Or. nRecSWB <= 0
        Return aRet
    EndIf

    aLin            := F22RecP58(nRecSWB)
    If Len(aLin) == 0
        Return aRet
    EndIf

    For nI := 1 To Len(aLin)
        nPgt        += aLin[nI][3]
        nAss        += aLin[nI][4]
        If aLin[nI][3] > 0
            cIdLC   := aLin[nI][2]
        EndIf
    Next nI
    If Empty(cIdLC)
        cIdLC       := aLin[1][2]
    EndIf

    aAreaP57        := P57->(GetArea())
    cIdLC           := F22Id(cIdLC)
    P57->(DbSetOrder(1))
    If P57->(DbSeek(xFilial("P57") + cIdLC))
        aRet        := {cIdLC, P57->P57_NUMLC, P57->P57_REVLC, nPgt, nAss}
    Else
        aRet        := {cIdLC, "", "", nPgt, nAss}
    EndIf
    RestArea(aAreaP57)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22VldPA
            Valida se o PA pode ser vinculado à carta posicionada na P57.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@return     character, mensagem de erro (vazio = ok)
/*/
//-------------------------------------------------------------------
Static Function F22VldPA(nRecSWB)
    // 001079 (D-01/D-02): o vínculo passa a ser de PR aprovada e não liquidada, de qualquer filial
Return F22VldPR(nRecSWB, .T.)

//-------------------------------------------------------------------
/*/{Protheus.doc} F22VldPR
            Valida se a PR (parcela tipo F não liquidada) pode ir para a carta.
            D-01: aprovada = mesma regra da liquidação (EICAP100_PE EIC03Apr/EIC01LiqOk):
            E2_XSTAPRO vazio ou "A" e E2_XBLOCKP fora de B/W. D-02: qualquer filial
            (SE2 por xFilial da filial da parcela). Com lCarta, confere também a
            carta posicionada na P57 (fornecedor, moeda, revisão ativa).
@type       Static Function
@author     Joni
@since      17/12/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@param      lCarta, logical, confere a P57 posicionada
@return     character, motivo da recusa (vazio = ok)
/*/
//-------------------------------------------------------------------
Static Function F22VldPR(nRecSWB, lCarta)
    Local aAreaSWB  := SWB->(GetArea())
    Local cMsg      := ""
    Local cTit      := ""

    Default nRecSWB := 0
    Default lCarta  := .F.

    If nRecSWB <= 0
        Return "Parcela de câmbio não informada."
    EndIf

    SWB->(DbGoTo(nRecSWB))
    cTit            := AllTrim(SWB->WB_FILIAL) + " " + AllTrim(SWB->WB_HAWB) + "/" + AllTrim(SWB->WB_PARCELA)

    Do Case
        Case SWB->(Eof()) .Or. SWB->(Deleted())
            cMsg    := "Parcela de câmbio " + cValToChar(nRecSWB) + " não encontrada."
        Case !(SWB->WB_PO_DI == "F")
            cMsg    := "Parcela " + cTit + " não é adiantamento ao fornecedor (tipo F)."
        Case !Empty(SWB->WB_CA_DT)
            cMsg    := "Parcela " + cTit + " já está liquidada (PA gerado). Só PR não liquidada vai para a carta."
        Case !(AllTrim(SWB->WB_TIPOTIT) == "PR")
            cMsg    := "Parcela " + cTit + " não tem título provisório (PR) no financeiro."
        Case !Empty(F22Aprov(nRecSWB))
            cMsg    := "Parcela " + cTit + ": " + F22Aprov(nRecSWB)
        Case Len(F22RecP58(nRecSWB)) > 0 .Or. Len(F22P58Any(nRecSWB)) > 0     // rodada 2: carta de qualquer filial
            cMsg    := "Parcela " + cTit + " já está vinculada a uma carta de crédito."
        Case Len(F22AssPA(nRecSWB)) > 0
            cMsg    := "Parcela " + cTit + " já foi associada a uma invoice."
        Case lCarta .And. (P57->(Eof()) .Or. Empty(P57->P57_ID_LC))
            cMsg    := "Carta de crédito não posicionada."
        Case lCarta .And. ( !(SWB->WB_FORN == PadR(P57->P57_FORNEC, Len(SWB->WB_FORN))) .Or. !(SWB->WB_LOJA == PadR(P57->P57_LOJA, Len(SWB->WB_LOJA))) )
            cMsg    := "Parcela " + cTit + " é de outro fornecedor/loja (59-Benef da carta: " + AllTrim(P57->P57_FORNEC) + "/" + AllTrim(P57->P57_LOJA) + ")."
        Case lCarta .And. !(AllTrim(SWB->WB_MOEDA) == AllTrim(P57->P57_MOEDA))
            cMsg    := "Parcela " + cTit + " está em outra moeda (32B da carta: " + AllTrim(P57->P57_MOEDA) + ")."
        Case lCarta .And. !Empty(P57->P57_BLOQRV)
            cMsg    := "A revisão " + AllTrim(P57->P57_REVLC) + " da carta " + AllTrim(P57->P57_NUMLC) + " não está ativa."
    EndCase

    RestArea(aAreaSWB)

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Aprov
            D-01: a PR da parcela (SWB posicionada pelo RecNo) está aprovada?
            Mesma regra da liquidação (EICAP100_PE.prw:358-368 e 723-731).
            SE2 é por empresa (C/C/E): xFilial("SE2", filial da parcela).
@type       Static Function
@author     Joni
@since      17/12/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@return     character, motivo (vazio = aprovada)
/*/
//-------------------------------------------------------------------
Static Function F22Aprov(nRecSWB)
    Local aAreaSWB  := SWB->(GetArea())
    Local aAreaSE2  := {}
    Local cMsg      := ""
    Local cSta      := ""
    Local cBlk      := ""

    SWB->(DbGoTo(nRecSWB))
    DbSelectArea("SE2")
    aAreaSE2        := SE2->(GetArea())
    SE2->(DbSetOrder(1))    // E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
    If !SE2->(DbSeek(xFilial("SE2", SWB->WB_FILIAL) + SWB->WB_PREFIXO + SWB->WB_NUMDUP + SWB->WB_PARCELA + SWB->WB_TIPOTIT + SWB->WB_FORN + SWB->WB_LOJA))
        cMsg        := "título " + AllTrim(SWB->WB_PREFIXO) + "/" + AllTrim(SWB->WB_NUMDUP) + " não encontrado no financeiro."
    Else
        If SE2->(FieldPos("E2_XSTAPRO")) > 0
            cSta    := AllTrim(SE2->E2_XSTAPRO)
        EndIf
        If SE2->(FieldPos("E2_XBLOCKP")) > 0
            cBlk    := AllTrim(SE2->E2_XBLOCKP)
        EndIf
        If !Empty(cSta) .And. cSta <> "A"
            cMsg    := "título não aprovado (status " + cSta + ")."
        ElseIf !Empty(cBlk) .And. cBlk $ "B/W"
            cMsg    := "título com bloqueio financeiro (" + cBlk + ")."
        EndIf
    EndIf

    RestArea(aAreaSE2)
    RestArea(aAreaSWB)

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F22PRLiv
            Valor da PR que pode ir para a carta (0 = não pode). Substitui LIVRE para PR.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@return     numeric, valor vinculável
/*/
//-------------------------------------------------------------------
Static Function F22PRLiv(nRecSWB)
    Local aAreaSWB  := SWB->(GetArea())
    Local nTot      := 0

    Default nRecSWB := 0

    If Empty(F22VldPR(nRecSWB, .F.))
        SWB->(DbGoTo(nRecSWB))
        // PROVA: valor da parcela F não liquidada (WB_FOBMOE x WB_PGTANT) a conferir na base
        nTot        := IIf(SWB->WB_PGTANT > 0, SWB->WB_PGTANT, SWB->WB_FOBMOE)
    EndIf

    RestArea(aAreaSWB)

Return Max(Round(nTot, 2), 0)

//-------------------------------------------------------------------
/*/{Protheus.doc} F22GrvP58
            Inclui uma linha na P58 a partir da SWB tipo F posicionada e da
            P57 posicionada. aD (opcional) preenche o lado _D (associação).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nValor, numeric, valor do vínculo (P58_PGTANT)
@param      aD, array, {cHawbD, cPoDiD, cInvoD, cLinhD, cParcD, nRecsD, nPgtaD}
@return     numeric, RecNo da linha incluída
/*/
//-------------------------------------------------------------------
Static Function F22GrvP58(nValor, aD)
    Local nRec      := 0

    Default aD      := {}

    RecLock("P58", .T.)
        P58->P58_FILIAL := xFilial("P58")
        P58->P58_ID_PA  := FWUUIDV4()
        P58->P58_ID_LC  := P57->P57_ID_LC
        P58->P58_HAWB   := SWB->WB_HAWB
        P58->P58_PO_DI  := SWB->WB_PO_DI
        P58->P58_INVOIC := SWB->WB_INVOICE
        P58->P58_LINHA  := SWB->WB_LINHA
        P58->P58_PARCEL := SWB->WB_PARCELA
        P58->P58_RECSWB := SWB->(RecNo())
        If P58->(FieldPos("P58_FILSWB")) > 0     // 001079 (D-02): filial da parcela (campo novo)
            P58->P58_FILSWB := SWB->WB_FILIAL
        EndIf
        P58->P58_PREFIX := SWB->WB_PREFIXO
        P58->P58_NUMDUP := SWB->WB_NUMDUP
        P58->P58_TIPTIT := SWB->WB_TIPOTIT
        P58->P58_PGTANT := Round(nValor, 2)
        If Len(aD) >= 7
            F22PutD(aD)
        EndIf
    P58->(MsUnlock())
    nRec            := P58->(RecNo())

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} F22PutD
            Grava (ou limpa, com aD vazio) o lado _D da linha da P58 travada.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      aD, array, {cHawbD, cPoDiD, cInvoD, cLinhD, cParcD, nRecsD, nPgtaD} ou {}
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F22PutD(aD)
    If Len(aD) >= 7
        P58->P58_HAWB_D := aD[1]
        P58->P58_PODI_D := aD[2]
        P58->P58_INVO_D := aD[3]
        P58->P58_LINH_D := aD[4]
        P58->P58_PARC_D := aD[5]
        P58->P58_RECS_D := aD[6]
        P58->P58_PGTA_D := Round(aD[7], 2)
    Else
        P58->P58_HAWB_D := ""
        P58->P58_PODI_D := ""
        P58->P58_INVO_D := ""
        P58->P58_LINH_D := ""
        P58->P58_PARC_D := ""
        P58->P58_RECS_D := 0
        P58->P58_PGTA_D := 0
    EndIf
Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F22DadosD
            Monta o lado _D a partir da parcela "P" (associação) da SWB.
            Com WB_CHAVE (vinculação à parcela a pagar, EICAP100.PRW:8349-8364)
            a invoice/linha/parcela vêm da parcela a pagar; sem ela, da própria P.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nRecP, numeric, RecNo da parcela "P"
@param      lComValor, logical, .F. grava P58_PGTA_D = 0 (associação anterior ao vínculo)
@return     array, {cHawbD, cPoDiD, cInvoD, cLinhD, cParcD, nRecsD, nPgtaD}
/*/
//-------------------------------------------------------------------
Static Function F22DadosD(nRecP, lComValor)
    Local aAreaSWB  := SWB->(GetArea())
    Local aRet      := {}
    Local cChave    := ""
    Local cInvo     := ""
    Local cLinh     := ""
    Local cParc     := ""
    Local cHawbD    := ""
    Local nValor    := 0

    Default lComValor := .T.

    SWB->(DbGoTo(nRecP))
    cHawbD          := SWB->WB_HAWB
    cInvo           := SWB->WB_INVOICE
    cLinh           := SWB->WB_LINHA
    cParc           := SWB->WB_PARCELA
    nValor          := IIf(lComValor, SWB->WB_PGTANT, 0)

    If SWB->(FieldPos("WB_CHAVE")) > 0 .And. !Empty(SWB->WB_CHAVE)
        cChave      := SWB->WB_CHAVE
        SWB->(DbSetOrder(1))    // WB_FILIAL+WB_HAWB+WB_PO_DI+WB_INVOICE+WB_FORN+WB_LOJA+WB_LINHA
        If SWB->(DbSeek(xFilial("SWB") + cChave))
            cInvo   := SWB->WB_INVOICE
            cLinh   := SWB->WB_LINHA
            cParc   := SWB->WB_PARCELA
        EndIf
    EndIf

    aRet            := {cHawbD, "D", cInvo, cLinh, cParc, nRecP, nValor}

    RestArea(aAreaSWB)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Vinc
            Vincula PAs à carta (tela da carta ou câmbio), numa transação só:
            trava a carta, relê o saldo, grava a P58, registra como marcador as
            associações que o PA já tinha (fora da carta, P58_PGTA_D = 0),
            recalcula os saldos e grava o rastro.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC (vai para a revisão ativa)
@param      aPAs, array, {{nRecSWB, nValor}, ...}
@param      cOrigem, character, "CARTA" ou "CAMBIO"
@return     array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F22Vinc(cIdLC, aPAs, cOrigem)
    Local aAreaP57  := {}
    Local aAreaP58  := {}
    Local aAreaSWB  := SWB->(GetArea())
    Local aSld      := {}
    Local aAss      := {}
    Local cMsg      := ""
    Local lOk       := .T.
    Local nRecP57   := 0
    Local nTotal    := 0
    Local nI        := 0
    Local nJ        := 0

    Default aPAs    := {}
    Default cOrigem := "CARTA"

    If !F22TemDic()
        Return {.F., "Dicionário da carta de crédito (P57/P58) não encontrado."}
    EndIf
    If Len(aPAs) == 0
        Return {.F., "Nenhuma PR informada."}
    EndIf

    aAreaP57        := P57->(GetArea())
    aAreaP58        := P58->(GetArea())

    nRecP57         := F22Alvo(cIdLC)
    If nRecP57 <= 0
        lOk         := .F.
        cMsg        := "A carta não tem revisão ativa."
    Else
        P57->(DbGoTo(nRecP57))
        If F22Fim()
            lOk     := .F.
            cMsg    := F22MsgFim()
        EndIf
    EndIf

    If lOk
        P57->(DbGoTo(nRecP57))
        For nI := 1 To Len(aPAs)
            cMsg    := F22VldPA(aPAs[nI][1])
            If !Empty(cMsg)
                lOk := .F.
                Exit
            EndIf
            If aPAs[nI][2] <= 0
                lOk := .F.
                cMsg := "PR sem valor para vincular."
                Exit
            EndIf
            nTotal  += Round(aPAs[nI][2], 2)
        Next nI
    EndIf

    If lOk
        Begin Transaction

            P57->(DbGoTo(nRecP57))
            If !RecLock("P57", .F.)
                lOk     := .F.
                cMsg    := "A carta " + AllTrim(P57->P57_NUMLC) + " está em uso por outro usuário. Tente novamente."
            EndIf

            If lOk
                aSld    := F22Saldos(P57->P57_ID_LC)     // releitura com a carta travada
                P57->(DbGoTo(nRecP57))
                If nTotal > Round(aSld[1], 2)
                    lOk  := .F.
                    cMsg := "Saldo disponível da carta (" + AllTrim(Transform(aSld[1], "@E 999,999,999,999.99")) +;
                            ") menor que o total a vincular (" + AllTrim(Transform(nTotal, "@E 999,999,999,999.99")) + ")."
                EndIf
            EndIf

            If lOk
                For nI := 1 To Len(aPAs)
                    If Len(F22RecP58(aPAs[nI][1])) > 0        // concorrência: outro usuário vinculou antes
                        lOk  := .F.
                        cMsg := "Uma das PR foi vinculada por outro usuário. Atualize a tela."
                        Exit
                    EndIf
                    SWB->(DbGoTo(aPAs[nI][1]))
                    P57->(DbGoTo(nRecP57))
                    F22GrvP58(aPAs[nI][2])
                    F22SetX(aPAs[nI][1], P57->P57_NUMLC)       // Carta L/C da parcela = carta do vínculo (rodada 4)
                    P57->(DbGoTo(nRecP57))
                    // rodada 6: sem linha nova na P55; o texto vai na linha ativa do PA
                    F22ObsPA(aPAs[nI][1], "Carta " + AllTrim(P57->P57_NUMLC) + " rev. " + AllTrim(P57->P57_REVLC) +;
                             " - Vínculo do PA pela " + IIf(cOrigem == "CAMBIO", "liquidação do câmbio", "tela da carta") +;
                             " - valor " + AllTrim(Transform(aPAs[nI][2], "@E 999,999,999,999.99")))

                    // associações que o PA já tinha antes do vínculo: marcador sem valor
                    aAss := F22AssPA(aPAs[nI][1])
                    For nJ := 1 To Len(aAss)
                        SWB->(DbGoTo(aPAs[nI][1]))
                        P57->(DbGoTo(nRecP57))
                        F22GrvP58(0, F22DadosD(aAss[nJ][1], .F.))
                    Next nJ
                Next nI
            EndIf

            If lOk
                lOk     := F22Recalc(P57->P57_ID_LC)
                If !lOk
                    cMsg := "Não foi possível atualizar os saldos da carta."
                EndIf
            EndIf

            If !lOk
                DisarmTransaction()
            EndIf

            // dentro da transação o MsUnlock só libera no End Transaction
            P57->(DbGoTo(nRecP57))
            P57->(MsUnlock())

        End Transaction
    EndIf

    RestArea(aAreaSWB)
    RestArea(aAreaP58)
    RestArea(aAreaP57)

    If lOk
        cMsg        := cValToChar(Len(aPAs)) + " PR (provisório(s)) vinculada(s) à carta."
    EndIf

Return {lOk, cMsg}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Desv
            Desvincula a PR da carta (001079: só PR não liquidada): apaga todas as linhas da P58 da parcela
            (inclusive as associações _D, decisão P-10: refaz Pend./Liq.),
            recalcula os saldos e grava o rastro. Em transação própria.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC
@param      nRecSWB, numeric, RecNo da parcela tipo F
@param      cOrigem, character, texto da origem para o rastro
@return     array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F22Desv(cIdLC, nRecSWB, cOrigem)
    Local aAreaP57  := {}
    Local aAreaP58  := {}
    Local aAreaSWB  := {}
    Local aLin      := {}
    Local cMsg      := ""
    Local lOk       := .T.
    Local nRecP57   := 0
    Local nI        := 0

    Default cOrigem := "tela da carta"

    If !F22TemDic()
        Return {.F., "Dicionário da carta de crédito (P57/P58) não encontrado."}
    EndIf

    aAreaP57        := P57->(GetArea())
    aAreaP58        := P58->(GetArea())
    nRecP57         := F22Alvo(cIdLC)

    aLin            := F22LinPA(cIdLC, nRecSWB)
    If Len(aLin) == 0
        lOk         := .F.
        cMsg        := "A PR não está vinculada a esta carta."
    ElseIf nRecP57 > 0
        P57->(DbGoTo(nRecP57))
        If F22Fim()
            lOk     := .F.
            cMsg    := F22MsgFim()
        EndIf
    EndIf
    // 001079 (layout): só PR não liquidada sai da carta; a liquidada pela negociação (PA) é estornada antes
    // em Negociações da LC, senão o item da P63 e o Valor Neg. ficariam sem vínculo
    If lOk .And. nRecSWB > 0
        aAreaSWB    := SWB->(GetArea())
        SWB->(DbGoTo(nRecSWB))
        If !SWB->(Eof()) .And. !SWB->(Deleted()) .And. !Empty(SWB->WB_CA_DT)
            lOk     := .F.
            cMsg    := "Só PR não liquidada pode ser desvinculada. Estorne a negociação da parcela antes (Negociações > Negociações da LC)."
        EndIf
        RestArea(aAreaSWB)
    EndIf

    If lOk
        Begin Transaction
            If nRecP57 > 0
                P57->(DbGoTo(nRecP57))
                If !RecLock("P57", .F.)
                    lOk  := .F.
                    cMsg := "A carta está em uso por outro usuário. Tente novamente."
                EndIf
            EndIf

            If lOk
                For nI := 1 To Len(aLin)
                    P58->(DbGoTo(aLin[nI]))
                    If !P58->(Eof()) .And. RecLock("P58", .F.)
                        P58->(DbDelete())
                        P58->(MsUnlock())
                    Else
                        lOk  := .F.
                        cMsg := "Não foi possível travar o vínculo (P58 " + cValToChar(aLin[nI]) + ")."
                        Exit
                    EndIf
                Next nI
            EndIf

            // limpa a Carta L/C da parcela: com ela preenchida, o próximo "salvar" do câmbio vincularia de novo
            If lOk .And. !F22SetX(nRecSWB, "")
                lOk  := .F.
                cMsg := "A parcela da PR está em uso no Controle de Câmbio. Tente novamente depois."
            EndIf

            If lOk
                F22ObsPA(nRecSWB, "")      // rodada 6: limpa o texto da carta na linha ativa do PA, sem linha nova
                If nRecP57 > 0
                    P57->(DbGoTo(nRecP57))
                    lOk  := F22Recalc(P57->P57_ID_LC)
                EndIf
            EndIf

            If !lOk
                DisarmTransaction()
            EndIf

            // dentro da transação o MsUnlock só libera no End Transaction
            If nRecP57 > 0
                P57->(DbGoTo(nRecP57))
                P57->(MsUnlock())
            EndIf
        End Transaction
    EndIf

    RestArea(aAreaP58)
    RestArea(aAreaP57)

    If lOk
        cMsg        := "PR desvinculada e saldo devolvido à carta."
    EndIf

Return {lOk, cMsg}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22LinPA
            RecNo das linhas da P58 de um PA dentro de uma carta (regra F22_HERDA).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC
@param      nRecSWB, numeric, RecNo da parcela tipo F
@return     array, RecNos da P58
/*/
//-------------------------------------------------------------------
Static Function F22LinPA(cIdLC, nRecSWB)
    Local aRet      := {}
    Local aLin      := F22Linhas(cIdLC)
    Local nI        := 0

    For nI := 1 To Len(aLin)
        If aLin[nI][L58_RECSWB] == nRecSWB
            aAdd(aRet, aLin[nI][L58_REC])
        EndIf
    Next nI

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Exclui
            Exclusão da carta (decisão P-31: desvincula tudo). Chamada no InTTS
            do modelo, dentro da transação do MVC, quando a revisão corrente já
            foi apagada pelo commit (por isso recebe número e revisão): apaga as
            linhas da P58 da revisão excluída e, com F22_EXCTOD, as revisões
            antigas do mesmo número com as linhas delas.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC da revisão excluída
@param      cNumLC, character, P57_NUMLC
@param      cRevLC, character, P57_REVLC da revisão excluída
@return     logical, .T. se concluiu
/*/
//-------------------------------------------------------------------
Static Function F22Exclui(cIdLC, cNumLC, cRevLC)
    Local aAreaP57  := {}
    Local aAreaP58  := {}
    Local aRecs     := {}
    Local aRevs     := {}
    Local aIds      := {}
    Local cChave    := ""
    Local lRet      := .T.
    Local nI        := 0
    Local nJ        := 0
    Local nRecSWB   := 0
    Local aAux      := {}

    Default cNumLC  := ""
    Default cRevLC  := ""

    If !F22TemDic()
        Return .T.
    EndIf

    aAreaP57        := P57->(GetArea())
    aAreaP58        := P58->(GetArea())
    cIdLC           := F22Id(cIdLC)
    aAdd(aIds, cIdLC)

    // revisões antigas (bloqueadas) do mesmo número
    If F22_EXCTOD .And. !Empty(cNumLC)
        cChave      := xFilial("P57") + PadR(cNumLC, TamSX3("P57_NUMLC")[1])
        P57->(DbSetOrder(2))    // P57_FILIAL+P57_NUMLC
        P57->(DbSeek(cChave))
        While !P57->(Eof()) .And. P57->(P57_FILIAL + P57_NUMLC) == cChave
            If !(F22Id(P57->P57_ID_LC) == cIdLC)
                aAdd(aRevs, P57->(RecNo()))
                aAdd(aIds, F22Id(P57->P57_ID_LC))
            EndIf
            P57->(DbSkip())
        EndDo
    EndIf

    For nI := 1 To Len(aIds)
        aAux        := F22RecId(aIds[nI])
        For nJ := 1 To Len(aAux)
            aAdd(aRecs, aAux[nJ])
        Next nJ
    Next nI

    F22Rastro(F22_AC_EXCL, "Exclusão da carta " + AllTrim(cNumLC) + " rev. " + AllTrim(cRevLC) + " - " + cValToChar(Len(aRecs)) +;
              " linha(s) de vínculo e " + cValToChar(Len(aRevs)) + " revisão(ões) anterior(es) removida(s)", "", 0, 0)

    For nI := 1 To Len(aRecs)
        P58->(DbGoTo(aRecs[nI]))
        If !P58->(Eof()) .And. RecLock("P58", .F.)
            nRecSWB := P58->P58_RECSWB
            P58->(DbDelete())
            P58->(MsUnlock())
            F22SetX(nRecSWB, "")    // Carta L/C da parcela (rodada 4); parcela em uso fica como está
            F22ObsPA(nRecSWB, "")   // texto da carta na linha ativa do PA (rodada 6)
        Else
            lRet    := .F.
        EndIf
    Next nI

    For nI := 1 To Len(aRevs)
        P57->(DbGoTo(aRevs[nI]))
        If RecLock("P57", .F.)
            P57->(DbDelete())
            P57->(MsUnlock())
        Else
            lRet    := .F.
        EndIf
    Next nI

    RestArea(aAreaP58)
    RestArea(aAreaP57)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22RecId
            RecNo das linhas da P58 de um ID de carta (sem depender da P57,
            que pode já estar apagada).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC
@return     array, RecNos da P58
/*/
//-------------------------------------------------------------------
Static Function F22RecId(cIdLC)
    Local aRet      := {}
    Local cAliQ     := GetNextAlias()

    BeginSql Alias cAliQ
        SELECT P58.R_E_C_N_O_ AS RECP58
          FROM %table:P58% P58
         WHERE P58.P58_FILIAL = %xfilial:P58%
           AND P58.P58_ID_LC  = %exp:cIdLC%
           AND P58.%notDel%
    EndSql

    While !(cAliQ)->(Eof())
        aAdd(aRet, (cAliQ)->RECP58)
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SincPr
            Concilia a P58 com o estado gravado do câmbio (SWA/SWB) no fim da
            manutenção do Controle de Câmbio (PE EICAP100 APOS_GRAVA, que roda
            sempre, gravando ou não - EICAP100.PRW:1231). Não depende da TRB.
            Tipo F: desfaz vínculo de PA estornado/excluído; devolve os PAs
                    liquidados com LC = Sim (WB_XLC = "1") ainda sem carta.
            Tipo D: limpa _D de associação estornada; grava _D de associação nova.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cHawb, character, processo do câmbio (WA_HAWB)
@param      cPoDi, character, tipo do câmbio (WA_PO_DI)
@return     array, RecNo da SWB tipo F pendentes de vínculo (só tipo F)
/*/
//-------------------------------------------------------------------
Static Function F22SincPr(cHawb, cPoDi)
    Local aPend     := {}
    Local aAreaSWA  := SWA->(GetArea())
    Local aAreaSWB  := SWB->(GetArea())

    Default cHawb   := ""
    Default cPoDi   := ""

    If !F22TemDic() .Or. Empty(cHawb)
        Return aPend
    EndIf

    cPoDi           := Left(AllTrim(cPoDi), 1)

    If cPoDi == "F"
        F22SincF(cHawb)
        // 001079: sem vínculo automático pela Carta L/C (F22PendF fora do fluxo)
    ElseIf cPoDi == "D"
        F22SincD(cHawb)
    EndIf

    RestArea(aAreaSWB)
    RestArea(aAreaSWA)

Return aPend

//-------------------------------------------------------------------
/*/{Protheus.doc} F22PAOk
            A parcela tipo F continua válida para o vínculo (existe e liquidada)?
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@return     logical, .T. se válida
/*/
//-------------------------------------------------------------------
Static Function F22PAOk(nRecSWB)
    Local aAreaSWB  := SWB->(GetArea())
    Local lRet      := .F.

    If nRecSWB > 0
        SWB->(DbGoTo(nRecSWB))
        // 001079: a carta guarda PR (não liquidada); estorno da liquidação não tira da carta.
        // Só a parcela excluída perde o vínculo.
        lRet        := !SWB->(Eof()) .And. !SWB->(Deleted()) .And. SWB->WB_PO_DI == "F"
    EndIf

    RestArea(aAreaSWB)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22AssOk
            A associação (parcela "P") da linha da P58 continua existindo?
@type       Static Function
@author     Joni
@since      19/10/2026
@param      nRecP, numeric, RecNo da parcela "P" (P58_RECS_D)
@param      cHawbPA, character, processo do PA (P58_HAWB)
@param      cLinhaPA, character, linha do PA (P58_LINHA)
@return     logical, .T. se a associação existe
/*/
//-------------------------------------------------------------------
Static Function F22AssOk(nRecP, cHawbPA, cLinhaPA)
    Local aAreaSWB  := SWB->(GetArea())
    Local lRet      := .F.

    If nRecP > 0
        SWB->(DbGoTo(nRecP))
        lRet        := !SWB->(Eof()) .And. !SWB->(Deleted()) .And. SWB->WB_PO_DI == "D" .And.;
                       Left(SWB->WB_TIPOREG, 1) == "P" .And.;
                       AllTrim(SWB->WB_NUMPO) == AllTrim(cHawbPA) .And.;
                       AllTrim(SWB->WB_LINHA) == AllTrim(cLinhaPA)
    EndIf

    RestArea(aAreaSWB)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SincF
            Câmbio tipo F: PA da P58 cuja parcela foi excluída ou teve a
            liquidação estornada (ESTORNO_BAIXA limpa WB_CA_DT na TRB,
            EICAP100.PRW:3488-3512, e a gravação leva para a SWB) perde o vínculo.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cHawb, character, processo do câmbio
@return     numeric, quantidade de PAs desvinculados
/*/
//-------------------------------------------------------------------
Static Function F22SincF(cHawb)
    Local aRecs     := {}
    Local aIds      := {}
    Local cFilBkp   := cFilAnt
    Local cAliQ     := GetNextAlias()
    Local cHawbT    := AllTrim(cHawb)
    Local nI        := 0
    Local nPos      := 0
    Local nQtd      := 0

    BeginSql Alias cAliQ
        SELECT P58.R_E_C_N_O_ AS RECP58, P58.P58_RECSWB, P58.P58_ID_LC, P58.P58_FILIAL
          FROM %table:P58% P58
         WHERE RTRIM(P58.P58_HAWB) = %exp:cHawbT%
           AND P58.P58_PO_DI  = 'F'
           AND P58.%notDel%
         ORDER BY P58.P58_RECSWB, P58.R_E_C_N_O_
    EndSql

    While !(cAliQ)->(Eof())
        If !F22PAOk((cAliQ)->P58_RECSWB)
            // 001079 (D-02): a carta (P58) pode estar em outra filial (Tesouraria Matriz)
            aAdd(aRecs, {(cAliQ)->RECP58, (cAliQ)->P58_RECSWB, (cAliQ)->P58_ID_LC, (cAliQ)->P58_FILIAL})
        EndIf
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    If Len(aRecs) == 0
        Return 0
    EndIf

    Begin Transaction
        For nI := 1 To Len(aRecs)
            P58->(DbGoTo(aRecs[nI][1]))
            If !P58->(Eof()) .And. RecLock("P58", .F.)
                P58->(DbDelete())
                P58->(MsUnlock())
            EndIf
            F22SetX(aRecs[nI][2], "")   // liquidação estornada: a parcela sai da carta e a Carta L/C é limpa (rodada 4)
            F22ObsPA(aRecs[nI][2], "")  // texto da carta na linha ativa do PA (rodada 6)
            nPos    := aScan(aIds, {|x| x[1] == aRecs[nI][3] .And. x[2] == aRecs[nI][2]})
            If nPos == 0
                aAdd(aIds, {aRecs[nI][3], aRecs[nI][2], aRecs[nI][4]})
            EndIf
        Next nI
        For nI := 1 To Len(aIds)
            cFilAnt := aIds[nI][3]      // filial da carta (P57/P58 por filial)
            F22Rastro(F22_AC_ELIQ, "Parcela excluída no câmbio " + cHawbT + ": vínculo desfeito", aIds[nI][1], aIds[nI][2], 0)
            F22Recalc(aIds[nI][1])
            cFilAnt := cFilBkp
            nQtd++
        Next nI
    End Transaction
    cFilAnt         := cFilBkp

    F22SpyLog("F0122216/SINCF", "hawb=" + cHawbT + " desvinculados=" + cValToChar(nQtd))

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SincD
            Câmbio de desembaraço (tipo D):
            1) linha da P58 com _D deste processo cuja parcela "P" sumiu
               (Estornar Associação apaga a parcela, EICAP100.PRW:1037/5462):
               linha do vínculo (P58_PGTANT > 0) limpa o _D; linha extra é apagada;
            2) parcela "P" deste processo, ainda sem _D, de PA vinculado:
               grava o _D (decisão P-30: se a linha do PA já tem _D, cria outra).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cHawb, character, processo do câmbio (desembaraço)
@return     numeric, quantidade de alterações
/*/
//-------------------------------------------------------------------
Static Function F22SincD(cHawb)
    Local aEst      := {}
    Local aNov      := {}
    Local aIds      := {}
    Local cAliQ     := GetNextAlias()
    Local cHawbT    := AllTrim(cHawb)
    Local cHawbP    := PadR(AllTrim(cHawb), TamSX3("WB_HAWB")[1])
    Local cTipP     := PadR("P", TamSX3("WB_TIPOREG")[1])
    Local nI        := 0
    Local nQtd      := 0

    // 1) associações gravadas na P58 que não existem mais
    BeginSql Alias cAliQ
        SELECT P58.R_E_C_N_O_ AS RECP58, P58.P58_RECS_D, P58.P58_HAWB, P58.P58_LINHA,
               P58.P58_PGTANT, P58.P58_PGTA_D, P58.P58_ID_LC, P58.P58_RECSWB
          FROM %table:P58% P58
         WHERE P58.P58_FILIAL = %xfilial:P58%
           AND RTRIM(P58.P58_HAWB_D) = %exp:cHawbT%
           AND P58.P58_RECS_D > 0
           AND P58.%notDel%
    EndSql
    TCSetField(cAliQ, "P58_PGTANT", "N", 16, 2)
    TCSetField(cAliQ, "P58_PGTA_D", "N", 16, 2)
    While !(cAliQ)->(Eof())
        If !F22AssOk((cAliQ)->P58_RECS_D, (cAliQ)->P58_HAWB, (cAliQ)->P58_LINHA)
            aAdd(aEst, {(cAliQ)->RECP58, (cAliQ)->P58_PGTANT, (cAliQ)->P58_PGTA_D, (cAliQ)->P58_ID_LC, (cAliQ)->P58_RECSWB, (cAliQ)->P58_RECS_D})
        EndIf
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    // 2) associações novas deste processo ainda sem _D
    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT SWB.R_E_C_N_O_ AS RECP, SWB.WB_NUMPO, SWB.WB_LINHA, SWB.WB_FORN, SWB.WB_LOJA
          FROM %table:SWB% SWB
         WHERE SWB.WB_FILIAL  = %xfilial:SWB%
           AND SWB.WB_HAWB    = %exp:cHawbP%
           AND SWB.WB_PO_DI   = 'D'
           AND SWB.WB_TIPOREG = %exp:cTipP%
           AND SWB.%notDel%
           AND NOT EXISTS ( SELECT P58.P58_RECS_D
                              FROM %table:P58% P58
                             WHERE P58.P58_FILIAL = %xfilial:P58%
                               AND P58.P58_RECS_D = SWB.R_E_C_N_O_
                               AND P58.%notDel% )
         ORDER BY SWB.R_E_C_N_O_
    EndSql
    While !(cAliQ)->(Eof())
        aAdd(aNov, {(cAliQ)->RECP, (cAliQ)->WB_NUMPO, (cAliQ)->WB_LINHA, (cAliQ)->WB_FORN, (cAliQ)->WB_LOJA})
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    If Len(aEst) == 0 .And. Len(aNov) == 0
        Return 0
    EndIf

    Begin Transaction
        For nI := 1 To Len(aEst)
            P58->(DbGoTo(aEst[nI][1]))
            If !P58->(Eof()) .And. RecLock("P58", .F.)
                If aEst[nI][2] > 0
                    F22PutD({})             // linha do vínculo: só limpa o _D
                Else
                    P58->(DbDelete())       // linha extra (associação adicional): sai
                EndIf
                P58->(MsUnlock())
                F22Rastro(F22_AC_EASS, "Associação estornada no câmbio " + cHawbT + " - valor " +;
                          AllTrim(Transform(aEst[nI][3], "@E 999,999,999,999.99")), aEst[nI][4], aEst[nI][5], aEst[nI][6])
                F22AddId(@aIds, aEst[nI][4])
                nQtd++
            EndIf
        Next nI

        For nI := 1 To Len(aNov)
            If F22GrvAss(aNov[nI], cHawbT, @aIds)
                nQtd++
            EndIf
        Next nI

        For nI := 1 To Len(aIds)
            F22Recalc(aIds[nI])
        Next nI
    End Transaction

    F22SpyLog("F0122216/SINCD", "hawb=" + cHawbT + " estornos=" + cValToChar(Len(aEst)) + " novas=" + cValToChar(Len(aNov)) + " alteracoes=" + cValToChar(nQtd))

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} F22GrvAss
            Grava o _D de uma associação nova cujo PA está numa carta.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      aNov, array, {nRecP, cNumPO, cLinha, cForn, cLoja}
@param      cHawbT, character, processo de desembaraço (texto do rastro)
@param      aIds, array, IDs de carta a recalcular (por referência)
@return     logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F22GrvAss(aNov, cHawbT, aIds)
    Local aAreaSWB  := SWB->(GetArea())
    Local aAreaP57  := P57->(GetArea())
    Local aD        := {}
    Local cAliQ     := GetNextAlias()
    Local cNumPO    := AllTrim(aNov[2])
    Local cLinha    := aNov[3]
    Local lRet      := .F.
    Local nRecMain  := 0
    Local nRecSWB   := 0
    Local nRecsD    := 0
    Local cIdLC     := ""

    BeginSql Alias cAliQ
        SELECT P58.R_E_C_N_O_ AS RECP58, P58.P58_RECSWB, P58.P58_RECS_D, P58.P58_ID_LC
          FROM %table:P58% P58
         WHERE P58.P58_FILIAL = %xfilial:P58%
           AND RTRIM(P58.P58_HAWB) = %exp:cNumPO%
           AND P58.P58_PO_DI  = 'F'
           AND P58.P58_LINHA  = %exp:cLinha%
           AND P58.P58_PGTANT > 0
           AND P58.%notDel%
         ORDER BY P58.R_E_C_N_O_
    EndSql
    If !(cAliQ)->(Eof())
        nRecMain    := (cAliQ)->RECP58
        nRecSWB     := (cAliQ)->P58_RECSWB
        nRecsD      := (cAliQ)->P58_RECS_D
        cIdLC       := F22Id((cAliQ)->P58_ID_LC)
    EndIf
    (cAliQ)->(DbCloseArea())

    If nRecMain > 0
        // confere o fornecedor/loja do PA
        SWB->(DbGoTo(nRecSWB))
        If !SWB->(Eof()) .And. SWB->WB_FORN == aNov[4] .And. SWB->WB_LOJA == aNov[5]
            aD      := F22DadosD(aNov[1], .T.)
            If nRecsD == 0
                P58->(DbGoTo(nRecMain))
                If RecLock("P58", .F.)
                    F22PutD(aD)
                    P58->(MsUnlock())
                    lRet := .T.
                EndIf
            Else
                P57->(DbSetOrder(1))
                If P57->(DbSeek(xFilial("P57") + cIdLC))
                    SWB->(DbGoTo(nRecSWB))
                    F22GrvP58(0, aD)        // P-30: nova linha, lado PA repetido com valor 0
                    lRet := .T.
                EndIf
            EndIf
            If lRet
                F22Rastro(F22_AC_ASSO, "Associação PA x INV no câmbio " + cHawbT + " - valor " +;
                          AllTrim(Transform(aD[7], "@E 999,999,999,999.99")), cIdLC, nRecSWB, aNov[1])
                F22AddId(@aIds, cIdLC)
            EndIf
        EndIf
    EndIf

    RestArea(aAreaP57)
    RestArea(aAreaSWB)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22AddId
            Acrescenta um ID de carta na lista, sem repetir.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      aIds, array, lista (por referência)
@param      cIdLC, character, ID da carta
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F22AddId(aIds, cIdLC)
    cIdLC           := F22Id(cIdLC)
    If aScan(aIds, {|x| x == cIdLC}) == 0
        aAdd(aIds, cIdLC)
    EndIf
Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SincLC
            Varredura da carta (botão Recalcular do Cockpit): desfaz vínculo de
            PA estornado/excluído, limpa _D de associação estornada e recalcula.
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cIdLC, character, P57_ID_LC
@return     numeric, quantidade de correções
/*/
//-------------------------------------------------------------------
Static Function F22SincLC(cIdLC)
    Local aLin      := {}
    Local aPAsOk    := {}
    Local lPAOk     := .F.
    Local nI        := 0
    Local nPos      := 0
    Local nQtd      := 0

    If !F22TemDic()
        Return 0
    EndIf

    aLin            := F22Linhas(cIdLC)

    Begin Transaction
        For nI := 1 To Len(aLin)
            nPos    := aScan(aPAsOk, {|x| x[1] == aLin[nI][L58_RECSWB]})
            If nPos == 0
                aAdd(aPAsOk, {aLin[nI][L58_RECSWB], F22PAOk(aLin[nI][L58_RECSWB])})
                nPos := Len(aPAsOk)
                If !aPAsOk[nPos][2]
                    F22Rastro(F22_AC_ELIQ, "Conferência da carta: PA estornado/excluído, vínculo desfeito", aLin[nI][L58_IDLC], aLin[nI][L58_RECSWB], 0)
                    F22ObsPA(aLin[nI][L58_RECSWB], "")     // rodada 6
                EndIf
            EndIf
            lPAOk   := aPAsOk[nPos][2]

            P58->(DbGoTo(aLin[nI][L58_REC]))
            If P58->(Eof())
                Loop
            EndIf

            If !lPAOk
                If RecLock("P58", .F.)
                    P58->(DbDelete())
                    P58->(MsUnlock())
                    nQtd++
                EndIf
            ElseIf aLin[nI][L58_RECSD] > 0 .And. !F22AssOk(aLin[nI][L58_RECSD], aLin[nI][L58_HAWB], aLin[nI][L58_LINHA])
                If RecLock("P58", .F.)
                    If aLin[nI][L58_PGTANT] > 0
                        F22PutD({})
                    Else
                        P58->(DbDelete())
                    EndIf
                    P58->(MsUnlock())
                    F22Rastro(F22_AC_EASS, "Conferência da carta: associação estornada, _D limpo", aLin[nI][L58_IDLC], aLin[nI][L58_RECSWB], aLin[nI][L58_RECSD])
                    nQtd++
                EndIf
            EndIf
        Next nI

        F22Recalc(cIdLC)
    End Transaction

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Rastro
            Rastro da carta na P55, gravado por U_F0121609.
            Operacao 3, sem herdar P55_BLOQUE nem P55_CHAVEA.
            Com RecNo da SWB, a linha ativa vale so entre rastros da carta.
            Sem recno, nasce com P55_ATIVO = N e fica so no monitor analitico.

@type       Static Function
@author     Joni
@since      19/10/2026
@version    1.1.0
@param      cAcao, character, letra da acao (F22_AC_*)
@param      cObs, character, texto da observacao
@param      cIdLC, character, P57_ID_LC (opcional)
@param      nRecSWB, numeric, RecNo do PA (opcional)
@param      nRecD, numeric, RecNo da parcela P da associacao (opcional)
@param      aExtra, array, pares {campo, valor} extras da P55 (001079; só os que existem)
@param      cFilLC, character, filial da carta (001079: com cFilAnt na filial da parcela, a P57 é
            procurada na filial da carta; vazio = xFilial da filial logada)
@return     logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F22Rastro(cAcao, cObs, cIdLC, nRecSWB, nRecD, aExtra, cFilLC)
    Local nI        := 0
    Local aAreaP57  := {}
    Local aAreaSWB  := SWB->(GetArea())
    Local aPares    := {}
    Local aGrv      := {}
    Local cTxtAcao  := ""
    Local cHawb     := ""
    Local cParc     := ""
    Local cMoeda    := ""
    Local cForn     := ""
    Local cLoja     := ""
    Local cNum      := ""
    Local cTipo     := ""
    Local cHawbD    := ""
    Local cCarta    := ""
    Local lRet      := .F.

    Default cAcao   := ""
    Default cObs    := ""
    Default cIdLC   := ""
    Default nRecSWB := 0
    Default nRecD   := 0
    Default aExtra  := {}
    Default cFilLC  := ""

    If !FWAliasInDic("P55")
        Return .F.
    EndIf
    If !FindFunction("U_F0121609")
        Return .F.
    EndIf

    cTxtAcao        := F22TxtAc(cAcao)

    If !Empty(cIdLC) .And. F22TemDic()
        aAreaP57    := P57->(GetArea())
        P57->(DbSetOrder(1))
        If P57->(DbSeek(IIf(Empty(cFilLC), xFilial("P57"), xFilial("P57", cFilLC)) + F22Id(cIdLC)))
            cCarta  := "Carta " + AllTrim(P57->P57_NUMLC) + " rev. " + AllTrim(P57->P57_REVLC)
            cForn   := P57->P57_FORNEC
            cLoja   := P57->P57_LOJA
            cMoeda  := P57->P57_MOEDA
        EndIf
        RestArea(aAreaP57)
    EndIf

    If nRecSWB > 0
        SWB->(DbGoTo(nRecSWB))
        If !SWB->(Eof())
            cHawb   := SWB->WB_HAWB
            cParc   := SWB->WB_PARCELA
            cMoeda  := SWB->WB_MOEDA
            cForn   := SWB->WB_FORN
            cLoja   := SWB->WB_LOJA
            cNum    := SWB->WB_NUMDUP
            cTipo   := SWB->WB_TIPOTIT
        EndIf
    EndIf
    If nRecD > 0
        SWB->(DbGoTo(nRecD))
        If !SWB->(Eof())
            cHawbD  := SWB->WB_HAWB
        EndIf
    EndIf
    RestArea(aAreaSWB)

    aAdd(aPares, {"P55_OPERAC", F22_OPERAC})
    aAdd(aPares, {"P55_DSCOPE", F22_DSCOPE})
    aAdd(aPares, {"P55_ACAO"  , cAcao})
    aAdd(aPares, {"P55_DSCACA", cTxtAcao})
    aAdd(aPares, {"P55_FILORI", xFilial("SWB")})
    aAdd(aPares, {"P55_WAHAWB", cHawb})
    aAdd(aPares, {"P55_WBPARC", cParc})
    aAdd(aPares, {"P55_MOEDA" , cMoeda})
    aAdd(aPares, {"P55_FORN"  , cForn})
    aAdd(aPares, {"P55_LOJA"  , cLoja})
    aAdd(aPares, {"P55_NUMSE2", cNum})
    aAdd(aPares, {"P55_TIPSE2", cTipo})
    If nRecSWB > 0
        aAdd(aPares, {"P55_RECWB", nRecSWB})
    EndIf
    aAdd(aPares, {"P55_W6HAWB", cHawbD})
    aAdd(aPares, {"P55_OBSERV", AllTrim(cCarta + " - " + cObs)})
    aAdd(aPares, {"P55_BLOQUE", ""})
    aAdd(aPares, {"P55_CHAVEA", ""})
    // 001079: P55_NEGOLC / P55_CONTLC da negociação (só se o campo existir)
    If Len(aExtra) > 0 .And. Select("P55") == 0
        ChkFile("P55")
    EndIf
    For nI := 1 To Len(aExtra)
        If P55->(FieldPos(aExtra[nI][1])) > 0
            aAdd(aPares, aClone(aExtra[nI]))
        EndIf
    Next nI

    aGrv := U_F0121609(aPares, .F., 0)
    lRet := ValType(aGrv) == "A" .And. Len(aGrv) >= 1 .And. aGrv[1]

    F22SpyLog("F0122216/RASTRO", "acao=" + cAcao + " ok=" + IIf(lRet, "S", "N") + " " + cCarta + " " + cObs)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22TxtAc
            Descrição da ação do rastro da carta (P55_DSCACA).
@type       Static Function
@author     Joni
@since      19/10/2026
@param      cAcao, character, letra
@return     character, descrição
/*/
//-------------------------------------------------------------------
Static Function F22TxtAc(cAcao)
    Local cTxt      := ""

    Do Case
        Case cAcao == F22_AC_VINC
            cTxt    := "Vincular PA à carta"
        Case cAcao == F22_AC_DESV
            cTxt    := "Desvincular PA da carta"
        Case cAcao == F22_AC_ASSO
            cTxt    := "Associar PA x INV (carta)"
        Case cAcao == F22_AC_EASS
            cTxt    := "Estornar associação (carta)"
        Case cAcao == F22_AC_RENO
            cTxt    := "Renovar carta"
        Case cAcao == F22_AC_EXCL
            cTxt    := "Excluir carta"
        Case cAcao == F22_AC_ELIQ
            cTxt    := "Estorno da liquidação (carta)"
        Case cAcao == F22_AC_INCL
            cTxt    := "Incluir carta"
        Case cAcao == F22_AC_ALTE
            cTxt    := "Alterar carta"
        Case cAcao == F22_AC_NEGO
            cTxt    := "Negociação da carta (PR para PA)"
        Case cAcao == F22_AC_ENEG
            cTxt    := "Estorno da negociação (PA para PR)"
        Case cAcao == F22_AC_DNEG
            cTxt    := "Desvincular PR da negociação"
    EndCase

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Fim
            A carta posicionada na P57 está encerrada (P57_FIM = "1")?
            Sem o campo no dicionário, nenhuma carta está encerrada.
@type       Static Function
@author     Joni
@since      28/10/2026
@return     logical, .T. se encerrada
/*/
//-------------------------------------------------------------------
Static Function F22Fim()
    Local nPos      := P57->(FieldPos("P57_FIM"))
Return ( nPos > 0 .And. !P57->(Eof()) .And. P57->(FieldGet(nPos)) == "1" )

//-------------------------------------------------------------------
/*/{Protheus.doc} F22MsgFim
            Mensagem de carta encerrada (P57 posicionada).
@type       Static Function
@author     Joni
@since      28/10/2026
@return     character, mensagem
/*/
//-------------------------------------------------------------------
Static Function F22MsgFim()
Return "A Carta de Crédito " + AllTrim(P57->P57_NUMLC) + " (revisão " + AllTrim(P57->P57_REVLC) + ") está encerrada e não pode ser movimentada."

//-------------------------------------------------------------------
/*/{Protheus.doc} F22EncId
            A carta (qualquer revisão) está encerrada? Olha a revisão ativa.
@type       Static Function
@author     Joni
@since      28/10/2026
@param      cIdLC, character, P57_ID_LC
@return     logical, .T. se encerrada
/*/
//-------------------------------------------------------------------
Static Function F22EncId(cIdLC)
    Local aAreaP57  := {}
    Local lRet      := .F.
    Local nRec      := 0

    If !F22TemDic() .Or. Empty(cIdLC)
        Return .F.
    EndIf

    aAreaP57        := P57->(GetArea())
    nRec            := F22Alvo(cIdLC)
    If nRec > 0
        P57->(DbGoTo(nRec))
        lRet        := F22Fim()
    EndIf
    RestArea(aAreaP57)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22ObsPA
            Texto da carta no P55_OBSERV da linha ativa do PA (P55_ATIVO = S,
            P55_RECWB = parcela, operação diferente da carta), sem linha nova
            na P55 (CAOA 03/11/2026, rodada 6). Vincular põe o texto no início
            ("Carta <nº> rev. <r> - Vínculo do PA ..."); o que já havia no campo
            (motivo de bloqueio, por exemplo) fica depois de " | ". Desfazer o
            vínculo (cTexto vazio) tira só o texto da carta.
            Sem a P55, sem o campo P55_ATIVO ou sem linha ativa, não faz nada:
            o vínculo segue.
@type       Static Function
@author     Joni
@since      03/11/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F (PA)
@param      cTexto, character, texto da carta ("" limpa)
@return     logical, .T. se gravou
/*/
//-------------------------------------------------------------------
Static Function F22ObsPA(nRecSWB, cTexto)
    Local aAreaP55  := {}
    Local cAliQ     := ""
    Local cAtual    := ""
    Local cResto    := ""
    Local cNovo     := ""
    Local cOperac   := ""
    Local lRet      := .F.
    Local nRecP55   := 0
    Local nPos      := 0

    Default nRecSWB := 0
    Default cTexto  := ""

    If nRecSWB <= 0 .Or. !FWAliasInDic("P55")
        Return .F.
    EndIf
    If Select("P55") == 0 .And. !ChkFile("P55")
        Return .F.
    EndIf
    If P55->(FieldPos("P55_ATIVO")) == 0
        F22SpyLog("F0122216/OBSPA", "sem P55_ATIVO no dicionário; recwb=" + cValToChar(nRecSWB))
        Return .F.
    EndIf

    cOperac         := PadR(F22_OPERAC, TamSX3("P55_OPERAC")[1])
    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT P55.R_E_C_N_O_ AS RECP55
          FROM %table:P55% P55
         WHERE P55.P55_FILIAL = %xfilial:P55%
           AND P55.P55_ATIVO  = 'S'
           AND P55.P55_RECWB  = %exp:nRecSWB%
           AND P55.P55_OPERAC <> %exp:cOperac%
           AND P55.%notDel%
         ORDER BY P55.R_E_C_N_O_ DESC
    EndSql
    If !(cAliQ)->(Eof())
        nRecP55     := (cAliQ)->RECP55
    EndIf
    (cAliQ)->(DbCloseArea())

    If nRecP55 <= 0
        F22SpyLog("F0122216/OBSPA", "PA sem linha ativa na P55; recwb=" + cValToChar(nRecSWB))
        Return .F.
    EndIf

    aAreaP55        := P55->(GetArea())
    P55->(DbGoTo(nRecP55))

    // separa o texto da carta (sempre no início) do que já havia no campo
    cAtual          := AllTrim(P55->P55_OBSERV)
    cResto          := cAtual
    If Left(cAtual, 6) == "Carta " .And. "Vínculo do PA" $ cAtual
        nPos        := At(" | ", cAtual)
        cResto      := IIf(nPos > 0, AllTrim(SubStr(cAtual, nPos + 3)), "")
    EndIf

    If Empty(cTexto)
        cNovo       := cResto
    ElseIf Empty(cResto)
        cNovo       := cTexto
    Else
        cNovo       := cTexto + " | " + cResto
    EndIf

    If cNovo == cAtual
        lRet        := .T.
    ElseIf RecLock("P55", .F.)
        P55->P55_OBSERV := cNovo
        P55->(MsUnlock())
        lRet        := .T.
    EndIf

    F22SpyLog("F0122216/OBSPA", "recwb=" + cValToChar(nRecSWB) + " p55=" + cValToChar(nRecP55) + " ok=" + IIf(lRet, "S", "N") + " obs=" + cNovo)

    RestArea(aAreaP55)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SetX
            Grava a Carta L/C (WB_XLC) na parcela do câmbio. Sem o campo no
            dicionário, ou parcela excluída, não faz nada.
@type       Static Function
@author     Joni
@since      28/10/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@param      cValor, character, número da carta ("" limpa)
@return     logical, .F. só se a parcela estava travada por outro usuário
/*/
//-------------------------------------------------------------------
Static Function F22SetX(nRecSWB, cValor)
    Local aAreaSWB  := SWB->(GetArea())
    Local lRet      := .T.
    Local nPos      := SWB->(FieldPos("WB_XLC"))

    Default cValor  := ""

    If nPos > 0 .And. nRecSWB > 0
        SWB->(DbGoTo(nRecSWB))
        If !SWB->(Eof()) .And. !SWB->(Deleted()) .And. !(AllTrim(SWB->(FieldGet(nPos))) == AllTrim(cValor))
            If RecLock("SWB", .F.)
                SWB->(FieldPut(nPos, cValor))
                SWB->(MsUnlock())
            Else
                lRet    := .F.
            EndIf
        EndIf
    EndIf

    RestArea(aAreaSWB)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22VldAss
            Associação PA x processo de desembaraço (CAOA, 28/10/2026): recusa a
            associação nova (ainda só na TRB) de PA que está numa carta encerrada
            ou cuja carta tem 44C-Late Shi (P57_DTSHIP) anterior à data de
            embarque do processo (W6_DT_EMB). Chamada pelo PE EICAP100 em
            VALIDA_TELA_CAMBIO (bloqueia) e GRV_TRB_CRIAPARC (só avisa).
            Embarque sem data não é conferido.
@type       Static Function
@author     Joni
@since      28/10/2026
@param      cHawb, character, processo de desembaraço (M->WA_HAWB)
@param      lSoAtual, logical, .T. confere só a linha posicionada da TRB
@return     character, motivos (vazio = associações aceitas)
/*/
//-------------------------------------------------------------------
Static Function F22VldAss(cHawb, lSoAtual)
    Local aAreaTRB  := {}
    Local aAreaSW6  := SW6->(GetArea())
    Local aAreaP57  := P57->(GetArea())
    Local cLin      := ""
    Local cMsg      := ""
    Local dEmb      := CToD("")

    Default cHawb   := ""
    Default lSoAtual := .F.

    If !F22TemDic() .Or. Select("TRB") <= 0 .Or. Empty(cHawb)
        Return ""
    EndIf

    SW6->(DbSetOrder(1))    // W6_FILIAL+W6_HAWB
    If SW6->(DbSeek(xFilial("SW6") + PadR(AllTrim(cHawb), TamSX3("W6_HAWB")[1])))
        dEmb        := SW6->W6_DT_EMB
    EndIf

    aAreaTRB        := TRB->(GetArea())

    If lSoAtual
        cMsg        := F22AssTrb(cHawb, dEmb)
    Else
        TRB->(DbGoTop())
        While !TRB->(Eof())
            cLin    := F22AssTrb(cHawb, dEmb)
            If !Empty(cLin)
                cMsg += IIf(Empty(cMsg), "", CRLF + CRLF) + cLin
            EndIf
            TRB->(DbSkip())
        EndDo
    EndIf

    RestArea(aAreaTRB)
    RestArea(aAreaP57)
    RestArea(aAreaSW6)

    F22SpyLog("F0122216/VLDASSO", "hawb=" + AllTrim(cHawb) + " emb=" + DToC(dEmb) + " recusa=" + IIf(Empty(cMsg), "N", "S"))

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F22AssTrb
            Confere a linha posicionada da TRB do câmbio de desembaraço: se for
            associação nova (parcela "P", ainda não gravada) de PA vinculado a
            uma carta, aplica as regras de carta encerrada e de 44C.
@type       Static Function
@author     Joni
@since      28/10/2026
@param      cHawb, character, processo de desembaraço
@param      dEmb, date, W6_DT_EMB do processo
@return     character, motivo da recusa (vazio = aceita)
/*/
//-------------------------------------------------------------------
Static Function F22AssTrb(cHawb, dEmb)
    Local aAreaSWB  := SWB->(GetArea())
    Local aVin      := {}
    Local cMsg      := ""
    Local cTit      := ""
    Local nRec      := 0

    If TRB->(Eof()) .Or. TRB->(Deleted()) .Or. !(Left(TRB->WB_TIPOREG, 1) == "P") .Or. Empty(TRB->WB_NUMPO)
        Return ""
    EndIf

    // associação já gravada (vale a regra do dia em que foi feita)
    If TRB->(FieldPos("WB_RECNO")) > 0 .And. TRB->WB_RECNO > 0
        Return ""
    EndIf
    If F22AssGrv(cHawb)
        Return ""
    EndIf

    aVin            := F22VinPA(TRB->WB_NUMPO, TRB->WB_LINHA, TRB->WB_FORN, TRB->WB_LOJA)
    If Len(aVin) == 0
        RestArea(aAreaSWB)
        Return ""
    EndIf

    nRec            := F22Alvo(aVin[1])
    If nRec > 0
        P57->(DbGoTo(nRec))
        cTit        := "O adiantamento do processo " + AllTrim(TRB->WB_NUMPO) + " está na Carta de Crédito " + AllTrim(P57->P57_NUMLC) +;
                       " (revisão " + AllTrim(P57->P57_REVLC) + ")"
        Do Case
            Case F22Fim()
                cMsg := cTit + ", que está encerrada: a associação não é permitida."
            Case !Empty(dEmb) .And. !Empty(P57->P57_DTSHIP) .And. dEmb > P57->P57_DTSHIP
                cMsg := cTit + ". A data de embarque do processo " + AllTrim(cHawb) + " (" + DToC(dEmb) + ") é posterior ao " +;
                        AllTrim(GetSX3Cache("P57_DTSHIP", "X3_TITULO")) + " da carta (" + DToC(P57->P57_DTSHIP) + "): a associação não é permitida."
        EndCase
    EndIf

    RestArea(aAreaSWB)

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F22EstAss
            Estorno da associação (TRB posicionada numa parcela "P" do câmbio de
            desembaraço): se o PA está numa carta encerrada, o estorno mudaria o
            Liquidado/Pendente da carta - recusa (CAOA 28/10: carta encerrada não
            se movimenta; achado DV-01 da revisão de 28/10).
@type       Static Function
@author     Joni
@since      28/10/2026
@return     character, motivo da recusa (vazio = estorno liberado)
/*/
//-------------------------------------------------------------------
Static Function F22EstAss()
    Local aAreaP57  := {}
    Local aVin      := {}
    Local cMsg      := ""
    Local nRec      := 0

    If !F22TemDic() .Or. Select("TRB") <= 0 .Or. TRB->(Eof())
        Return ""
    EndIf
    If !(Left(TRB->WB_TIPOREG, 1) == "P") .Or. !(Left(TRB->WB_PO_DI, 1) == "D") .Or. Empty(TRB->WB_NUMPO)
        Return ""
    EndIf

    aVin            := F22VinPA(TRB->WB_NUMPO, TRB->WB_LINHA, TRB->WB_FORN, TRB->WB_LOJA)
    If Len(aVin) > 0
        aAreaP57    := P57->(GetArea())
        nRec        := F22Alvo(aVin[1])
        If nRec > 0
            P57->(DbGoTo(nRec))
            If F22Fim()
                cMsg := "O adiantamento do processo " + AllTrim(TRB->WB_NUMPO) + " está na Carta de Crédito " + AllTrim(P57->P57_NUMLC) +;
                        " (revisão " + AllTrim(P57->P57_REVLC) + "), que está encerrada: o estorno da associação não é permitido."
            EndIf
        EndIf
        RestArea(aAreaP57)
    EndIf

    F22SpyLog("F0122216/ESTASSO", "numpo=" + AllTrim(TRB->WB_NUMPO) + " linha=" + TRB->WB_LINHA + " recusa=" + IIf(Empty(cMsg), "N", "S"))

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F22AssGrv
            A associação da linha posicionada da TRB já está gravada na SWB?
@type       Static Function
@author     Joni
@since      28/10/2026
@param      cHawb, character, processo de desembaraço
@return     logical, .T. se já existe
/*/
//-------------------------------------------------------------------
Static Function F22AssGrv(cHawb)
    Local cAliQ     := GetNextAlias()
    Local cHawbP    := PadR(AllTrim(cHawb), TamSX3("WB_HAWB")[1])
    Local cTipP     := PadR("P", TamSX3("WB_TIPOREG")[1])
    Local cNumPO    := TRB->WB_NUMPO
    Local cLinha    := TRB->WB_LINHA
    Local cInvoice  := TRB->WB_INVOICE
    Local lRet      := .F.

    BeginSql Alias cAliQ
        SELECT COUNT(*) AS QTD
          FROM %table:SWB% SWB
         WHERE SWB.WB_FILIAL  = %xfilial:SWB%
           AND SWB.WB_HAWB    = %exp:cHawbP%
           AND SWB.WB_PO_DI   = 'D'
           AND SWB.WB_TIPOREG = %exp:cTipP%
           AND SWB.WB_NUMPO   = %exp:cNumPO%
           AND SWB.WB_LINHA   = %exp:cLinha%
           AND SWB.WB_INVOICE = %exp:cInvoice%
           AND SWB.%notDel%
    EndSql
    lRet            := (cAliQ)->QTD > 0
    (cAliQ)->(DbCloseArea())

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22VinPA
            Carta do PA identificado como na associação do padrão (processo do PA
            em WB_NUMPO e linha em WB_LINHA - isCompensado, EICAP100.PRW:13983).
@type       Static Function
@author     Joni
@since      28/10/2026
@param      cNumPO, character, processo do PA
@param      cLinha, character, linha do PA
@param      cForn, character, fornecedor
@param      cLoja, character, loja
@return     array, {cIdLC, nRecSWB} ou {} se o PA não está numa carta
/*/
//-------------------------------------------------------------------
Static Function F22VinPA(cNumPO, cLinha, cForn, cLoja)
    Local aAreaSWB  := SWB->(GetArea())
    Local aRet      := {}
    Local cAliQ     := GetNextAlias()
    Local cNumT     := AllTrim(cNumPO)

    BeginSql Alias cAliQ
        SELECT P58.P58_ID_LC, P58.P58_RECSWB
          FROM %table:P58% P58
         WHERE P58.P58_FILIAL = %xfilial:P58%
           AND RTRIM(P58.P58_HAWB) = %exp:cNumT%
           AND P58.P58_PO_DI  = 'F'
           AND P58.P58_LINHA  = %exp:cLinha%
           AND P58.P58_PGTANT > 0
           AND P58.%notDel%
         ORDER BY P58.R_E_C_N_O_
    EndSql
    While !(cAliQ)->(Eof()) .And. Len(aRet) == 0
        SWB->(DbGoTo((cAliQ)->P58_RECSWB))
        If !SWB->(Eof()) .And. SWB->WB_FORN == cForn .And. SWB->WB_LOJA == cLoja
            aRet    := {F22Id((cAliQ)->P58_ID_LC), (cAliQ)->P58_RECSWB}
        EndIf
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    RestArea(aAreaSWB)

Return aRet

//-------------------------------------------------------------------
// 001079 (17/12/2026) - NEGOCIAÇÃO DA CARTA (P59 capa + P63 itens)
//-------------------------------------------------------------------

//-------------------------------------------------------------------
/*/{Protheus.doc} F22TemNeg
            Dicionário da negociação existe (P59, P63, WB_XNEGLC/WB_XCONLC)?
@type       Static Function
@author     Joni
@since      17/12/2026
@return     character, motivo da falta (vazio = ok)
/*/
//-------------------------------------------------------------------
Static Function F22TemNeg()
    Local cMsg      := ""

    Do Case
        Case !F22TemDic()
            cMsg    := "Dicionário da carta de crédito (P57/P58) não encontrado."
        Case !FWAliasInDic("P59") .Or. !FWAliasInDic("P63")
            cMsg    := "Tabelas da negociação da carta (P59/P63) não existem neste ambiente. Aplique o UPD do chamado."
        Case !( Select("P59") > 0 .Or. ChkFile("P59") ) .Or. !( Select("P63") > 0 .Or. ChkFile("P63") )
            cMsg    := "Não foi possível abrir as tabelas da negociação (P59/P63)."
        Case SWB->(FieldPos("WB_XNEGLC")) <= 0 .Or. SWB->(FieldPos("WB_XCONLC")) <= 0
            cMsg    := "Campos WB_XNEGLC/WB_XCONLC não existem na SWB. Aplique o UPD do chamado."
    EndCase

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SomNeg
            D-07: Valor Neg. = soma dos itens P63 liquidados das negociações da carta.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cNumLC, character, número da carta (F22_HERDA: todas as revisões)
@param      cIdLC, character, ID da revisão (sem herança)
@return     numeric, valor negociado
/*/
//-------------------------------------------------------------------
Static Function F22SomNeg(cNumLC, cIdLC)
    Local cAliQ     := ""
    Local nRet      := 0

    If !FWAliasInDic("P59") .Or. !FWAliasInDic("P63")
        Return 0
    EndIf

    cAliQ           := GetNextAlias()
    If F22_HERDA
        BeginSql Alias cAliQ
            SELECT COALESCE(SUM(P63.P63_VALOR), 0) AS NEG
              FROM %table:P63% P63
             INNER JOIN %table:P59% P59
                ON P59.P59_FILIAL = P63.P63_FILIAL
               AND P59.P59_NUMNEG = P63.P63_NUMNEG
               AND P59.%notDel%
             WHERE P63.P63_FILIAL = %xfilial:P63%
               AND P59.P59_NUMLC  = %exp:cNumLC%
               AND P63.P63_STATUS = 'L'
               AND P63.%notDel%
        EndSql
    Else
        BeginSql Alias cAliQ
            SELECT COALESCE(SUM(P63.P63_VALOR), 0) AS NEG
              FROM %table:P63% P63
             INNER JOIN %table:P59% P59
                ON P59.P59_FILIAL = P63.P63_FILIAL
               AND P59.P59_NUMNEG = P63.P63_NUMNEG
               AND P59.%notDel%
             WHERE P63.P63_FILIAL = %xfilial:P63%
               AND P59.P59_ID_LC  = %exp:cIdLC%
               AND P63.P63_STATUS = 'L'
               AND P63.%notDel%
        EndSql
    EndIf
    TCSetField(cAliQ, "NEG", "N", 16, 2)
    If !(cAliQ)->(Eof())
        nRet        := (cAliQ)->NEG
    EndIf
    (cAliQ)->(DbCloseArea())

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegPen
            PR vinculadas à carta e ainda não negociadas (parcela não liquidada).
            A que falhou numa negociação (D-05) continua PR e volta aqui.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cIdLC, character, P57_ID_LC
@return     array, {{nRecP58, nRecSWB, cFilSWB, cHawb, cParc, cPrefixo, cNum, cTipo, nValor, dVenc}, ...}
/*/
//-------------------------------------------------------------------
Static Function F22NegPen(cIdLC)
    Local aRet      := {}
    Local aAreaP57  := {}
    Local aAreaSWB  := SWB->(GetArea())
    Local cAliQ     := ""
    Local cNumLC    := ""
    Local dVenc     := CToD("")
    Local nPosVen   := SWB->(FieldPos("WB_DT_VEN"))

    If !F22TemDic() .Or. Empty(cIdLC)
        Return aRet
    EndIf

    aAreaP57        := P57->(GetArea())
    P57->(DbSetOrder(1))
    If !P57->(DbSeek(xFilial("P57") + F22Id(cIdLC)))
        RestArea(aAreaP57)
        Return aRet
    EndIf
    cNumLC          := P57->P57_NUMLC
    RestArea(aAreaP57)

    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT P58.R_E_C_N_O_ AS RECP58, P58.P58_RECSWB, P58.P58_PGTANT
          FROM %table:P58% P58
         INNER JOIN %table:P57% P57
            ON P57.P57_FILIAL = P58.P58_FILIAL
           AND P57.P57_ID_LC  = P58.P58_ID_LC
           AND P57.%notDel%
         WHERE P58.P58_FILIAL = %xfilial:P58%
           AND P57.P57_NUMLC  = %exp:cNumLC%
           AND P58.P58_PO_DI  = 'F'
           AND P58.P58_PGTANT > 0
           AND P58.%notDel%
         ORDER BY P58.P58_RECSWB
    EndSql

    While !(cAliQ)->(Eof())
        SWB->(DbGoTo((cAliQ)->P58_RECSWB))
        // 001079 r5 item 1: a PR que já está numa negociação (item ativo) não volta à seleção
        If !SWB->(Eof()) .And. !SWB->(Deleted()) .And. Empty(SWB->WB_CA_DT) .And. Empty(F22NegAtv((cAliQ)->P58_RECSWB))
            dVenc   := IIf(nPosVen > 0, SWB->(FieldGet(nPosVen)), CToD(""))
            aAdd(aRet, {(cAliQ)->RECP58, (cAliQ)->P58_RECSWB, SWB->WB_FILIAL, SWB->WB_HAWB, SWB->WB_PARCELA,;
                        SWB->WB_PREFIXO, SWB->WB_NUMDUP, SWB->WB_TIPOTIT, (cAliQ)->P58_PGTANT, dVenc})
        EndIf
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    RestArea(aAreaSWB)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegBco
            Filiais em que o banco/agência/conta não existe (ou está bloqueado)
            na SA6 (C/E/E: por empresa+unidade, xFilial de cada filial).
@type       Static Function
@author     Joni
@since      17/12/2026
@param      aFiliais, array, filiais das parcelas
@param      cBanco, character, A6_COD
@param      cAgencia, character, A6_AGENCIA
@param      cConta, character, A6_NUMCON
@return     array, filiais sem o banco
/*/
//-------------------------------------------------------------------
Static Function F22NegBco(aFiliais, cBanco, cAgencia, cConta)
    Local aRet      := {}
    Local aAreaSA6  := {}
    Local cChave    := ""
    Local nI        := 0

    Default aFiliais := {}
    Default cBanco   := ""
    Default cAgencia := ""
    Default cConta   := ""

    DbSelectArea("SA6")
    aAreaSA6        := SA6->(GetArea())
    SA6->(DbSetOrder(1))    // A6_FILIAL+A6_COD+A6_AGENCIA+A6_NUMCON
    For nI := 1 To Len(aFiliais)
        cChave      := xFilial("SA6", aFiliais[nI]) + PadR(cBanco, TamSX3("A6_COD")[1]) +;
                       PadR(cAgencia, TamSX3("A6_AGENCIA")[1]) + PadR(cConta, TamSX3("A6_NUMCON")[1])
        If !SA6->(DbSeek(cChave)) .Or. (SA6->(FieldPos("A6_BLOCKED")) > 0 .And. SA6->A6_BLOCKED == "1")
            If aScan(aRet, {|x| x == aFiliais[nI]}) == 0
                aAdd(aRet, aFiliais[nI])
            EndIf
        EndIf
    Next nI
    RestArea(aAreaSA6)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22MotMov
            O motivo de baixa movimenta banco (F7G_MOVBCO = S)? Mesmo teste do
            padrão (MovBcoBx, FINXFIN.PRX:7251) usado no EIC01MotMov (000986).
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cMotBx, character, motivo de baixa
@return     logical, .T. se movimenta banco
/*/
//-------------------------------------------------------------------
Static Function F22MotMov(cMotBx)
    Default cMotBx  := ""

    If Empty(cMotBx)
        Return .F.
    EndIf

Return MovBcoBx(AllTrim(cMotBx), .T.)   // PROVA: segundo parâmetro (sem help) conferir na release

//-------------------------------------------------------------------
/*/{Protheus.doc} F22P58Any
            Vínculo da parcela em qualquer filial (a carta é da Tesouraria Matriz).
@type       Static Function
@author     Joni
@since      17/12/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@return     array, {cFilP58, cIdLC} ou {}
/*/
//-------------------------------------------------------------------
Static Function F22P58Any(nRecSWB)
    Local aRet      := {}
    Local cAliQ     := GetNextAlias()

    BeginSql Alias cAliQ
        SELECT P58.P58_FILIAL, P58.P58_ID_LC
          FROM %table:P58% P58
         WHERE P58.P58_RECSWB = %exp:nRecSWB%
           AND P58.P58_PGTANT > 0
           AND P58.%notDel%
    EndSql
    If !(cAliQ)->(Eof())
        aRet        := {(cAliQ)->P58_FILIAL, (cAliQ)->P58_ID_LC}
    EndIf
    (cAliQ)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22P58Tip
            001079 r4 item 1: regrava o P58_TIPTIT de todas as linhas de vínculo
            da parcela (em qualquer carta/filial, pelo RecNo da SWB, como o
            F22P58Any) com o tipo atual do título (PR/PA). Chamado dentro da
            transação do F22BxTit: se a baixa/estorno desfizer, volta junto.
@type       Static Function
@author     Joni
@since      21/12/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@param      cTipo, character, tipo novo (PR/PA)
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function F22P58Tip(nRecSWB, cTipo)
    Local aAreaP58  := P58->(GetArea())
    Local cAliQ     := GetNextAlias()

    BeginSql Alias cAliQ
        SELECT P58.R_E_C_N_O_ AS RECP58
          FROM %table:P58% P58
         WHERE P58.P58_RECSWB = %exp:nRecSWB%
           AND P58.%notDel%
    EndSql
    While !(cAliQ)->(Eof())
        P58->(DbGoTo((cAliQ)->RECP58))
        If !P58->(Eof()) .And. !(P58->P58_TIPTIT == PadR(cTipo, Len(P58->P58_TIPTIT))) .And. RecLock("P58", .F.)
            P58->P58_TIPTIT := cTipo
            P58->(MsUnlock())
        EndIf
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())
    RestArea(aAreaP58)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegTrv
            D-06: trava no câmbio e no financeiro (EICAP100_PE e FINA050).
            LIQUIDA (7a): PR vinculada à carta não é liquidada pelo câmbio.
            ESTORNO (7b): PA gerado pela negociação não é estornado pelo câmbio.
            TITULO  (7c): PR vinculada não pode ser alterada/excluída.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@param      cMomento, character, LIQUIDA / ESTORNO / TITULO
@return     character, motivo da recusa (vazio = ok)
/*/
//-------------------------------------------------------------------
Static Function F22NegTrv(nRecSWB, cMomento)
    Local aAreaSWB  := SWB->(GetArea())
    Local aVinc     := {}
    Local cMsg      := ""
    Local cNeg      := ""

    Default nRecSWB  := 0
    Default cMomento := ""

    If nRecSWB <= 0 .Or. !F22TemDic()
        Return ""
    EndIf

    cMomento        := Upper(AllTrim(cMomento))
    SWB->(DbGoTo(nRecSWB))
    If SWB->(Eof()) .Or. !(SWB->WB_PO_DI == "F")
        RestArea(aAreaSWB)
        Return ""
    EndIf
    If SWB->(FieldPos("WB_XNEGLC")) > 0
        cNeg        := AllTrim(SWB->WB_XNEGLC)
    EndIf
    aVinc           := F22P58Any(nRecSWB)

    Do Case
        Case cMomento == "LIQUIDA" .And. Len(aVinc) > 0 .And. Empty(SWB->WB_CA_DT)
            cMsg    := "Parcela vinculada a uma carta de crédito: a liquidação é feita pela Negociação da carta."
        Case cMomento == "ESTORNO" .And. !Empty(cNeg)
            cMsg    := "PA gerado pela negociação " + cNeg + " da carta de crédito: o estorno é feito em Negociações da Carta de Crédito (Estornar Liquidação)."
        Case cMomento == "TITULO" .And. Len(aVinc) > 0
            cMsg    := "Título vinculado a uma carta de crédito: não pode ser alterado nem excluído. Desvincule na carta."
    EndCase

    RestArea(aAreaSWB)

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegItn
            Itens da negociação (P63) com a situação atual da parcela.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cChave, character, P59_NUMNEG ou P57_ID_LC
@return     array, {{nRecP63, cNumNeg, cItem, cFilSWB, nRecSWB, cHawb, cParc, cPrefixo, cNum, cTipo,
                     nValor, cStatus, cTipoAtual, lAssociado, cMsg}, ...}
/*/
//-------------------------------------------------------------------
Static Function F22NegItn(cChave)
    Local aRet      := {}
    Local aAreaSWB  := SWB->(GetArea())
    Local cAliQ     := ""
    Local cNeg      := ""
    Local cId       := ""
    Local cAtual    := ""

    Default cChave  := ""

    If !Empty(F22TemNeg()) .Or. Empty(cChave)
        Return aRet
    EndIf

    cNeg            := PadR(AllTrim(cChave), TamSX3("P59_NUMNEG")[1])
    cId             := F22Id(cChave)
    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT P63.R_E_C_N_O_ AS RECP63
          FROM %table:P63% P63
         INNER JOIN %table:P59% P59
            ON P59.P59_FILIAL = P63.P63_FILIAL
           AND P59.P59_NUMNEG = P63.P63_NUMNEG
           AND P59.%notDel%
         WHERE P63.P63_FILIAL = %xfilial:P63%
           AND ( P63.P63_NUMNEG = %exp:cNeg% OR P59.P59_ID_LC = %exp:cId% )
           AND P63.%notDel%
         ORDER BY P63.P63_NUMNEG, P63.P63_ITEM
    EndSql

    While !(cAliQ)->(Eof())
        P63->(DbGoTo((cAliQ)->RECP63))
        SWB->(DbGoTo(P63->P63_RECSWB))
        cAtual      := IIf(SWB->(Eof()) .Or. SWB->(Deleted()), "", IIf(Empty(SWB->WB_CA_DT), "PR", "PA"))
        // 001079 r4 item 2: coluna Tipo = tipo atual do título na SWB (P63_TIPO é a foto da liquidação
        // e ficava PA depois do estorno); sem a SWB, a foto
        aAdd(aRet, {P63->(RecNo()), P63->P63_NUMNEG, P63->P63_ITEM, P63->P63_FILSWB, P63->P63_RECSWB,;
                    P63->P63_HAWB, P63->P63_PARCEL, P63->P63_PREFIX, P63->P63_NUM,;
                    IIf(Empty(cAtual), P63->P63_TIPO, SWB->WB_TIPOTIT),;
                    P63->P63_VALOR, P63->P63_STATUS, cAtual, Len(F22AssPA(P63->P63_RECSWB)) > 0,;
                    AllTrim(P63->P63_MSG)})
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    RestArea(aAreaSWB)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22Negoc
            Nova negociação da carta: grava P59 (capa) e P63 (itens, em aberto) e,
            se lLiquida, liquida as parcelas pelo F22NegLiq (baixa PR -> PA na
            filial da parcela, uma transação por parcela, D-05: a que falha continua
            PR em aberto na negociação e vai ao log).
@history    22/12/2026; Joni; 001079 r5 (Alexandre 22/12): lLiquida = .F. grava a negociação em aberto (sem
            baixa, sem PA, sem SWA, sem contabilização; rastro P55 da criação); a PR que já está numa
            negociação ativa é recusada (item 1); a liquidação passou para o F22NegLiq (mesmo caminho).
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cIdLC, character, P57_ID_LC
@param      aRecP58, array, RecNo da P58 (linhas de vínculo das PR)
@param      aDados, array, {cContrato, cBanco, cAgencia, cConta, dLiq, cMotBx, nTaxa} (vazio se não liquida)
@param      lLiquida, logical, .T. (padrão) liquida agora; .F. só grava em aberto
@return     array, {lOk, cNumNeg, aLog}; aLog = {{cFilial, cTitulo, lOk, cMsg}, ...}
/*/
//-------------------------------------------------------------------
Static Function F22Negoc(cIdLC, aRecP58, aDados, lLiquida)
    Local aLog      := {}
    Local aItens    := {}
    Local aFil      := {}
    Local aSemBco   := {}
    Local aRecP63   := {}
    Local aRes      := {}
    Local aAreaP57  := {}
    Local aAreaSWB  := SWB->(GetArea())
    Local cMsg      := ""
    Local cNumNeg   := ""
    Local cNegAtv   := ""
    Local cTit      := ""
    Local cFilCarta := cFilAnt
    Local cItem     := ""
    Local nRecP57   := 0
    Local nRecP59   := 0
    Local nTotMoe   := 0
    Local nI        := 0

    Default aRecP58  := {}
    Default aDados   := {}
    Default lLiquida := .T.

    If ValType(lLiquida) <> "L"
        lLiquida    := .T.
    EndIf

    cMsg            := F22TemNeg()
    If Empty(cMsg) .And. Len(aRecP58) == 0
        cMsg        := "Nenhuma PR marcada para a negociação."
    EndIf
    If Empty(cMsg) .And. lLiquida
        cMsg        := F22DadVld(aDados)
    EndIf
    If Empty(cMsg)
        nRecP57     := F22Alvo(cIdLC)
        If nRecP57 <= 0
            cMsg    := "A carta não tem revisão ativa."
        Else
            aAreaP57 := P57->(GetArea())
            P57->(DbGoTo(nRecP57))
            If F22Fim()
                cMsg := F22MsgFim()
            EndIf
        EndIf
    EndIf

    // itens: linha de vínculo da carta, PR não liquidada e fora de outra negociação ativa (r5 item 1)
    If Empty(cMsg)
        For nI := 1 To Len(aRecP58)
            P58->(DbGoTo(aRecP58[nI]))
            If P58->(Eof()) .Or. P58->(Deleted()) .Or. P58->P58_PGTANT <= 0
                cMsg := "Linha da carta " + cValToChar(aRecP58[nI]) + " não encontrada. Atualize a tela."
                Exit
            EndIf
            SWB->(DbGoTo(P58->P58_RECSWB))
            cTit     := AllTrim(SWB->WB_PREFIXO) + "/" + AllTrim(SWB->WB_NUMDUP) + "/" + AllTrim(SWB->WB_PARCELA)
            If SWB->(Eof()) .Or. SWB->(Deleted()) .Or. !Empty(SWB->WB_CA_DT)
                cMsg := "Parcela " + cTit + " não está mais pendente de negociação. Atualize a tela."
                Exit
            EndIf
            cNegAtv  := F22NegAtv(P58->P58_RECSWB)
            If !Empty(cNegAtv)
                cMsg := "Parcela " + cTit + " já está na negociação " + AllTrim(cNegAtv) + ". Uma parcela só pode estar em uma negociação."
                Exit
            EndIf
            If aScan(aItens, {|x| x[2] == P58->P58_RECSWB}) > 0
                Loop        // mesma parcela marcada duas vezes: entra uma vez
            EndIf
            aAdd(aItens, {P58->(RecNo()), P58->P58_RECSWB, SWB->WB_FILIAL, P58->P58_PGTANT, cTit})
            nTotMoe  += P58->P58_PGTANT
            If aScan(aFil, {|x| x == SWB->WB_FILIAL}) == 0
                aAdd(aFil, SWB->WB_FILIAL)
            EndIf
        Next nI
    EndIf
    If Empty(cMsg) .And. lLiquida
        aSemBco     := F22NegBco(aFil, aDados[2], aDados[3], aDados[4])
        If Len(aSemBco) > 0
            cMsg    := "Banco/agência/conta não cadastrado (ou bloqueado) na(s) filial(is): " + ArrTokStr(aSemBco, ", ")
        EndIf
    EndIf

    If !Empty(cMsg)
        If Len(aAreaP57) > 0
            RestArea(aAreaP57)
        EndIf
        RestArea(aAreaSWB)
        Return {.F., "", {{cFilAnt, "", .F., cMsg}}}
    EndIf

    // capa P59 e itens P63 em aberto, numa transação: o número só é confirmado (ConfirmSX8) com a capa
    // gravada; senão volta (RollBackSX8). Os dados da baixa vão para a capa na liquidação (F22NegLiq).
    P57->(DbGoTo(nRecP57))
    cNumNeg         := GetSXENum("P59", "P59_NUMNEG", , F22P59Ord())
    Begin Transaction
        If RecLock("P59", .T.)
            P59->P59_FILIAL := xFilial("P59")
            P59->P59_NUMNEG := cNumNeg
            P59->P59_ID_LC  := P57->P57_ID_LC
            P59->P59_NUMLC  := P57->P57_NUMLC
            P59->P59_REVLC  := P57->P57_REVLC
            P59->P59_DATA   := dDataBase
            P59->P59_VLMOE  := Round(nTotMoe, 2)
            P59->P59_STATUS := F22_NG_ABER
            P59->P59_USER   := RetCodUsr()     // spec do dicionário: código do usuário, C 6 (como P55_USER)
            P59->(MsUnlock())
            nRecP59 := P59->(RecNo())
            For nI := 1 To Len(aItens)
                cItem   := StrZero(nI, TamSX3("P63_ITEM")[1])
                aAdd(aRecP63, F22P63Grv(cNumNeg, cItem, aItens[nI], F22_IT_ABE, IIf(lLiquida, "", "Em aberto desde " + DToC(dDataBase))))
            Next nI
        EndIf
    End Transaction
    If nRecP59 <= 0
        RollBackSX8()
        If Len(aAreaP57) > 0
            RestArea(aAreaP57)
        EndIf
        RestArea(aAreaSWB)
        Return {.F., "", {{cFilAnt, "", .F., "Não foi possível gravar a capa da negociação (P59). Tente novamente."}}}
    EndIf
    ConfirmSX8()

    If lLiquida
        aRes        := F22NegLiq(cNumNeg, aRecP63, aDados)
        aLog        := aRes[2]
    Else
        // rastro da criação (sem baixa): uma linha P55 por parcela, ação J com o texto "em aberto"
        For nI := 1 To Len(aItens)
            cFilAnt := aItens[nI][3]
            F22Rastro(F22_AC_NEGO, "Negociação " + AllTrim(cNumNeg) + " criada em aberto: PR incluída sem liquidar",;
                      P57->P57_ID_LC, aItens[nI][2], 0, {{"P55_NEGOLC", cNumNeg}}, cFilCarta)
            cFilAnt := cFilCarta
            aAdd(aLog, {aItens[nI][3], aItens[nI][5], .T., "Em aberto (PR não liquidada)."})
        Next nI
        aRes        := {.T., aLog}
        F22Recalc(cIdLC)
    EndIf
    cFilAnt         := cFilCarta

    If Len(aAreaP57) > 0
        RestArea(aAreaP57)
    EndIf
    RestArea(aAreaSWB)

Return {aRes[1], cNumNeg, aLog}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22DadVld
            001079 r5: confere os dados da baixa da negociação (antes no F22Negoc).
@type       Static Function
@author     Joni
@since      22/12/2026
@param      aDados, array, {cContrato, cBanco, cAgencia, cConta, dLiq, cMotBx, nTaxa}
@return     character, motivo da recusa (vazio = ok)
/*/
//-------------------------------------------------------------------
Static Function F22DadVld(aDados)
    Local cMsg      := ""

    If ValType(aDados) <> "A" .Or. Len(aDados) < 7
        Return "Dados da negociação incompletos."
    EndIf
    Do Case
        Case Empty(aDados[1])
            cMsg := "Informe o contrato de câmbio."
        Case Empty(aDados[2]) .Or. Empty(aDados[3]) .Or. Empty(aDados[4])
            cMsg := "Informe banco, agência e conta."
        Case ValType(aDados[5]) <> "D" .Or. Empty(aDados[5]) .Or. aDados[5] < dDataBase
            cMsg := "A data de liquidação deve ser maior ou igual à data-base."      // D-04
        Case Empty(aDados[6])
            cMsg := "Informe o motivo de baixa."
        Case !F22MotMov(aDados[6])
            cMsg := "O motivo de baixa " + AllTrim(aDados[6]) + " não movimenta banco."
        Case ValType(aDados[7]) <> "N" .Or. aDados[7] <= 0
            cMsg := "Informe a taxa da negociação."                                  // D-03
    EndCase

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegLiq
            001079 r5: Liquidar Negociação. Liquida as parcelas em aberto da
            negociação (P63 não liquidada nem desvinculada, SWB ainda PR) pelo
            mesmo caminho da Nova Negociação de antes: F22BxTit (DeleDupEIC, PA
            pelo FINA050, SWA, contabilização), uma transação por parcela na
            filial dela (D-05: a que falha fica em aberto, status F, e vai ao
            log); grava os dados da baixa na capa e recalcula capa e carta.
            Recusa a parcela que também está em outra negociação ativa (dado
            antigo duplicado).
@type       Static Function
@author     Joni
@since      22/12/2026
@param      cNumNeg, character, P59_NUMNEG
@param      aRecP63, array, RecNo dos itens (vazio = todos os em aberto)
@param      aDados, array, {cContrato, cBanco, cAgencia, cConta, dLiq, cMotBx, nTaxa}
@return     array, {lOk, aLog}; lOk = ao menos uma parcela liquidada
/*/
//-------------------------------------------------------------------
Static Function F22NegLiq(cNumNeg, aRecP63, aDados)
    Local aLog      := {}
    Local aIt       := {}
    Local aFil      := {}
    Local aSemBco   := {}
    Local aRes      := {}
    Local aAreaP57  := P57->(GetArea())
    Local aAreaSWB  := SWB->(GetArea())
    Local cAliQ     := ""
    Local cMsg      := ""
    Local cIdLC     := ""
    Local cNeg      := ""
    Local cTit      := ""
    Local cNegAtv   := ""
    Local cFilCarta := cFilAnt
    Local nOk       := 0
    Local nRecP57   := 0
    Local nI        := 0

    Default aRecP63 := {}
    Default aDados  := {}

    If ValType(aRecP63) <> "A"
        aRecP63     := {}
    EndIf
    cMsg            := F22TemNeg()
    If Empty(cMsg) .And. !F22P59Pos(cNumNeg)
        cMsg        := "Negociação " + AllTrim(cNumNeg) + " não encontrada."
    EndIf
    If Empty(cMsg)
        cMsg        := F22DadVld(aDados)
    EndIf
    If Empty(cMsg)
        cIdLC       := P59->P59_ID_LC
        nRecP57     := F22Alvo(cIdLC)
        If nRecP57 <= 0
            cMsg    := "A carta não tem revisão ativa."
        Else
            P57->(DbGoTo(nRecP57))
            If F22Fim()
                cMsg := F22MsgFim()
            EndIf
        EndIf
    EndIf
    If !Empty(cMsg)
        RestArea(aAreaP57)
        RestArea(aAreaSWB)
        Return {.F., {{cFilAnt, "", .F., cMsg}}}
    EndIf

    If Len(aRecP63) == 0
        cNeg        := P59->P59_NUMNEG
        cAliQ       := GetNextAlias()
        BeginSql Alias cAliQ
            SELECT P63.R_E_C_N_O_ AS RECP63
              FROM %table:P63% P63
             WHERE P63.P63_FILIAL = %xfilial:P63%
               AND P63.P63_NUMNEG = %exp:cNeg%
               AND P63.%notDel%
             ORDER BY P63.P63_ITEM
        EndSql
        While !(cAliQ)->(Eof())
            aAdd(aRecP63, (cAliQ)->RECP63)
            (cAliQ)->(DbSkip())
        EndDo
        (cAliQ)->(DbCloseArea())
    EndIf

    // parcelas em aberto desta negociação (as outras vão ao log e ficam como estão)
    For nI := 1 To Len(aRecP63)
        P63->(DbGoTo(aRecP63[nI]))
        If P63->(Eof()) .Or. P63->(Deleted()) .Or. !(P63->P63_NUMNEG == P59->P59_NUMNEG)
            Loop
        EndIf
        If P63->P63_STATUS == F22_IT_LIQ .Or. P63->P63_STATUS == F22_IT_DES
            Loop
        EndIf
        cTit        := AllTrim(P63->P63_PREFIX) + "/" + AllTrim(P63->P63_NUM) + "/" + AllTrim(P63->P63_PARCEL)
        SWB->(DbGoTo(P63->P63_RECSWB))
        If SWB->(Eof()) .Or. SWB->(Deleted())
            aAdd(aLog, {P63->P63_FILSWB, cTit, .F., "Parcela não encontrada no câmbio."})
            Loop
        EndIf
        If !Empty(SWB->WB_CA_DT)
            aAdd(aLog, {P63->P63_FILSWB, cTit, .F., "Parcela já liquidada fora desta negociação (" + AllTrim(SWB->WB_XNEGLC) + ")."})
            Loop
        EndIf
        cNegAtv     := F22NegAtv(P63->P63_RECSWB, P63->P63_NUMNEG)
        If !Empty(cNegAtv)
            aAdd(aLog, {P63->P63_FILSWB, cTit, .F., "Parcela também está na negociação " + AllTrim(cNegAtv) + ": exclua-a de uma delas antes."})
            Loop
        EndIf
        aAdd(aIt, {P63->(RecNo()), P63->P63_RECSWB, P63->P63_FILSWB, cTit})
        If aScan(aFil, {|x| x == P63->P63_FILSWB}) == 0
            aAdd(aFil, P63->P63_FILSWB)
        EndIf
    Next nI

    If Len(aIt) == 0
        aAdd(aLog, {cFilAnt, "", .F., "Não há parcelas em aberto para liquidar na negociação " + AllTrim(cNumNeg) + "."})
        RestArea(aAreaP57)
        RestArea(aAreaSWB)
        Return {.F., aLog}
    EndIf
    aSemBco         := F22NegBco(aFil, aDados[2], aDados[3], aDados[4])
    If Len(aSemBco) > 0
        RestArea(aAreaP57)
        RestArea(aAreaSWB)
        Return {.F., {{cFilAnt, "", .F., "Banco/agência/conta não cadastrado (ou bloqueado) na(s) filial(is): " + ArrTokStr(aSemBco, ", ")}}}
    EndIf

    // dados da baixa na capa (os mesmos da baixa de cada parcela)
    If RecLock("P59", .F.)
        P59->P59_DTLIQ  := aDados[5]
        P59->P59_CONTRA := aDados[1]
        P59->P59_BANCO  := aDados[2]
        P59->P59_AGENCI := aDados[3]
        P59->P59_CONTA  := aDados[4]
        P59->P59_MOTBX  := aDados[6]
        P59->P59_TAXA   := aDados[7]
        P59->(MsUnlock())
    EndIf

    // FA050DEL_PE / FA050ALT_PE / EICAP100_PE pulam a trava NEGTRAVA durante a baixa automática da negociação
    Private __lNegLC := .T.

    // uma transação por parcela, na filial dela (D-02/D-05)
    For nI := 1 To Len(aIt)
        cFilAnt     := aIt[nI][3]
        aRes        := {.F., ""}
        Begin Transaction
            aRes    := F22BxTit(aIt[nI][2], .F., aDados, cNumNeg)
            If !aRes[1]
                DisarmTransaction()
            EndIf
        End Transaction
        cFilAnt     := cFilCarta

        // P63 e rastro fora da transação da baixa: o item que falhou fica registrado (D-05)
        Begin Transaction
            P63->(DbGoTo(aIt[nI][1]))
            SWB->(DbGoTo(aIt[nI][2]))
            If RecLock("P63", .F.)
                P63->P63_STATUS := IIf(aRes[1], F22_IT_LIQ, F22_IT_FAL)
                P63->P63_MSG    := Left(aRes[2], TamSX3("P63_MSG")[1])
                If !SWB->(Eof()) .And. !SWB->(Deleted())
                    P63->P63_TIPO := SWB->WB_TIPOTIT
                EndIf
                P63->(MsUnlock())
            EndIf
            If aRes[1]
                cFilAnt := aIt[nI][3]
                F22Rastro(F22_AC_NEGO, "Negociação " + AllTrim(cNumNeg) + " - contrato " + AllTrim(aDados[1]) +;
                          " - PR liquidada (PA) taxa " + AllTrim(Transform(aDados[7], "@E 999,999.9999")),;
                          cIdLC, aIt[nI][2], 0, {{"P55_NEGOLC", cNumNeg}, {"P55_CONTLC", aDados[1]}}, cFilCarta)
                cFilAnt := cFilCarta
            EndIf
        End Transaction

        aAdd(aLog, {aIt[nI][3], aIt[nI][4], aRes[1], IIf(aRes[1], "Liquidada (PA gerado).", aRes[2])})
        If aRes[1]
            nOk++
        EndIf
    Next nI
    cFilAnt         := cFilCarta

    F22P59Sts(cNumNeg)
    F22Recalc(cIdLC)

    RestArea(aAreaP57)
    RestArea(aAreaSWB)

Return {nOk > 0, aLog}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegInc
            001079 r5: Nova Parcela. Inclui PR vinculadas à carta na negociação
            em aberto (nenhuma parcela liquidada); a PR que já está numa
            negociação ativa é recusada (item 1). O item entra em aberto (A).
@type       Static Function
@author     Joni
@since      22/12/2026
@param      cNumNeg, character, P59_NUMNEG
@param      aRecP58, array, RecNo da P58 (linhas de vínculo das PR)
@return     array, {lOk, aLog}
/*/
//-------------------------------------------------------------------
Static Function F22NegInc(cNumNeg, aRecP58)
    Local aLog      := {}
    Local aSit      := {}
    Local aAreaP57  := P57->(GetArea())
    Local aAreaSWB  := SWB->(GetArea())
    Local cAliQ     := ""
    Local cMsg      := ""
    Local cIdLC     := ""
    Local cNumLC    := ""
    Local cNeg      := ""
    Local cTit      := ""
    Local cNegAtv   := ""
    Local cItem     := ""
    Local cFilCarta := cFilAnt
    Local lAlgum    := .F.
    Local nRecP57   := 0
    Local nI        := 0

    Default aRecP58 := {}

    cMsg            := F22TemNeg()
    If Empty(cMsg) .And. !F22P59Pos(cNumNeg)
        cMsg        := "Negociação " + AllTrim(cNumNeg) + " não encontrada."
    EndIf
    If Empty(cMsg) .And. ( ValType(aRecP58) <> "A" .Or. Len(aRecP58) == 0 )
        cMsg        := "Nenhuma PR marcada."
    EndIf
    If Empty(cMsg)
        aSit        := F22NegSit(cNumNeg)
        If aSit[1] == F22_IT_LIQ
            cMsg    := "Negociação " + AllTrim(cNumNeg) + " liquidada: estorne a liquidação antes de incluir parcelas."
        EndIf
    EndIf
    If Empty(cMsg)
        cIdLC       := P59->P59_ID_LC
        cNumLC      := P59->P59_NUMLC
        cNeg        := P59->P59_NUMNEG
        nRecP57     := F22Alvo(cIdLC)
        If nRecP57 <= 0
            cMsg    := "A carta não tem revisão ativa."
        Else
            P57->(DbGoTo(nRecP57))
            If F22Fim()
                cMsg := F22MsgFim()
            EndIf
        EndIf
    EndIf
    If !Empty(cMsg)
        RestArea(aAreaP57)
        RestArea(aAreaSWB)
        Return {.F., {{cFilAnt, "", .F., cMsg}}}
    EndIf

    // próximo item (todas as linhas, inclusive apagadas, para não repetir a chave)
    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT MAX(P63.P63_ITEM) AS ULTITEM
          FROM %table:P63% P63
         WHERE P63.P63_FILIAL = %xfilial:P63%
           AND P63.P63_NUMNEG = %exp:cNeg%
    EndSql
    cItem           := IIf((cAliQ)->(Eof()), "", AllTrim((cAliQ)->ULTITEM))
    (cAliQ)->(DbCloseArea())
    cItem           := StrZero(Val(cItem), TamSX3("P63_ITEM")[1])

    For nI := 1 To Len(aRecP58)
        cMsg        := ""
        cTit        := ""
        P58->(DbGoTo(aRecP58[nI]))
        If P58->(Eof()) .Or. P58->(Deleted()) .Or. P58->P58_PGTANT <= 0
            aAdd(aLog, {cFilAnt, cValToChar(aRecP58[nI]), .F., "Linha da carta não encontrada. Atualize a tela."})
            Loop
        EndIf
        SWB->(DbGoTo(P58->P58_RECSWB))
        If !SWB->(Eof())
            cTit    := AllTrim(SWB->WB_PREFIXO) + "/" + AllTrim(SWB->WB_NUMDUP) + "/" + AllTrim(SWB->WB_PARCELA)
        EndIf
        cNegAtv     := F22NegAtv(P58->P58_RECSWB)
        Do Case
            Case SWB->(Eof()) .Or. SWB->(Deleted()) .Or. !Empty(SWB->WB_CA_DT)
                cMsg := "Parcela não está mais pendente de negociação."
            Case !Empty(cNegAtv)
                cMsg := "Parcela já está na negociação " + AllTrim(cNegAtv) + ". Uma parcela só pode estar em uma negociação."
            Case !F22P58Car(P58->P58_ID_LC, cNumLC)
                cMsg := "Parcela vinculada a outra carta."
        EndCase
        If !Empty(cMsg)
            aAdd(aLog, {SWB->WB_FILIAL, cTit, .F., cMsg})
            Loop
        EndIf
        cItem       := Soma1(cItem)
        Begin Transaction
            F22P63Grv(cNeg, cItem, {P58->(RecNo()), P58->P58_RECSWB, SWB->WB_FILIAL, P58->P58_PGTANT, cTit},;
                      F22_IT_ABE, "Incluída em " + DToC(dDataBase))
            cFilAnt := SWB->WB_FILIAL
            F22Rastro(F22_AC_NEGO, "Parcela incluída na negociação " + AllTrim(cNeg) + " (em aberto, sem liquidar)",;
                      cIdLC, P58->P58_RECSWB, 0, {{"P55_NEGOLC", cNeg}}, cFilCarta)
            cFilAnt := cFilCarta
        End Transaction
        lAlgum      := .T.
        aAdd(aLog, {SWB->WB_FILIAL, cTit, .T., "Incluída na negociação (em aberto)."})
    Next nI
    cFilAnt         := cFilCarta

    F22P59Sts(cNeg)
    F22Recalc(cIdLC)

    RestArea(aAreaP57)
    RestArea(aAreaSWB)

Return {lAlgum, aLog}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22P58Car
            001079 r5: a linha de vínculo (P58_ID_LC) é da mesma carta (número)?
@type       Static Function
@author     Joni
@since      22/12/2026
@param      cIdP58, character, P58_ID_LC
@param      cNumLC, character, P59_NUMLC
@return     logical, .T. se é da carta
/*/
//-------------------------------------------------------------------
Static Function F22P58Car(cIdP58, cNumLC)
    Local aArea     := P57->(GetArea())
    Local lRet      := .F.

    P57->(DbSetOrder(1))    // P57_FILIAL+P57_ID_LC
    lRet            := P57->(DbSeek(xFilial("P57") + cIdP58)) .And. P57->P57_NUMLC == cNumLC
    RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegSit
            001079 r5: situação da negociação, derivada dos itens P63 (sem campo
            novo): Liquidada (L) se ao menos uma parcela ativa está liquidada
            (inclui a liquidada em parte, dado antigo); senão Em aberto (A).
@type       Static Function
@author     Joni
@since      22/12/2026
@param      cNumNeg, character, P59_NUMNEG
@return     array, {cSituação A/L, nLiquidadas, nAtivas (não desvinculadas), nEmAberto}
/*/
//-------------------------------------------------------------------
Static Function F22NegSit(cNumNeg)
    Local cAliQ     := ""
    Local cNeg      := ""
    Local nLiq      := 0
    Local nAtv      := 0

    Default cNumNeg := ""

    If !Empty(F22TemNeg()) .Or. Empty(cNumNeg)
        Return {F22_IT_ABE, 0, 0, 0}
    EndIf
    cNeg            := PadR(AllTrim(cNumNeg), TamSX3("P59_NUMNEG")[1])
    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT P63.P63_STATUS, COUNT(*) AS QTD
          FROM %table:P63% P63
         WHERE P63.P63_FILIAL = %xfilial:P63%
           AND P63.P63_NUMNEG = %exp:cNeg%
           AND P63.%notDel%
         GROUP BY P63.P63_STATUS
    EndSql
    While !(cAliQ)->(Eof())
        If !((cAliQ)->P63_STATUS == F22_IT_DES)
            nAtv    += (cAliQ)->QTD
            If (cAliQ)->P63_STATUS == F22_IT_LIQ
                nLiq += (cAliQ)->QTD
            EndIf
        EndIf
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

Return {IIf(nLiq > 0, F22_IT_LIQ, F22_IT_ABE), nLiq, nAtv, nAtv - nLiq}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegAtv
            001079 r5 item 1: negociação ativa em que a parcela está (item P63
            não apagado e não desvinculado, capa P59 não apagada), em qualquer
            filial. Uma parcela só pode estar em uma negociação.
@type       Static Function
@author     Joni
@since      22/12/2026
@param      nRecSWB, numeric, RecNo da parcela
@param      cExceto, character, negociação a ignorar (a própria)
@return     character, número da negociação (vazio = livre)
/*/
//-------------------------------------------------------------------
Static Function F22NegAtv(nRecSWB, cExceto)
    Local cAliQ     := ""
    Local cRet      := ""

    Default nRecSWB := 0
    Default cExceto := ""

    If nRecSWB <= 0 .Or. !Empty(F22TemNeg())
        Return ""
    EndIf
    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT P63.P63_NUMNEG
          FROM %table:P63% P63
         INNER JOIN %table:P59% P59
            ON P59.P59_FILIAL = P63.P63_FILIAL
           AND P59.P59_NUMNEG = P63.P63_NUMNEG
           AND P59.%notDel%
         WHERE P63.P63_RECSWB = %exp:nRecSWB%
           AND P63.P63_STATUS <> 'D'
           AND P63.%notDel%
         ORDER BY P63.P63_NUMNEG
    EndSql
    While !(cAliQ)->(Eof())
        If Empty(cExceto) .Or. !(AllTrim((cAliQ)->P63_NUMNEG) == AllTrim(cExceto))
            cRet    := (cAliQ)->P63_NUMNEG
            Exit
        EndIf
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22P63Grv
            Inclui o item da negociação na P63.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cNumNeg, character, P59_NUMNEG
@param      cItem, character, item
@param      aIt, array, {nRecP58, nRecSWB, cFilSWB, nValor, cTitulo}
@param      cStatus, character, L/F
@param      cMsg, character, mensagem da baixa
@return     numeric, RecNo
/*/
//-------------------------------------------------------------------
Static Function F22P63Grv(cNumNeg, cItem, aIt, cStatus, cMsg)
    Local aAreaSWB  := SWB->(GetArea())
    Local nRec      := 0

    SWB->(DbGoTo(aIt[2]))
    RecLock("P63", .T.)
        P63->P63_FILIAL := xFilial("P63")
        P63->P63_NUMNEG := cNumNeg
        P63->P63_ITEM   := cItem
        P63->P63_FILSWB := aIt[3]
        P63->P63_RECSWB := aIt[2]
        P63->P63_RECP58 := aIt[1]
        P63->P63_HAWB   := SWB->WB_HAWB
        P63->P63_PARCEL := SWB->WB_PARCELA
        P63->P63_PREFIX := SWB->WB_PREFIXO
        P63->P63_NUM    := SWB->WB_NUMDUP
        P63->P63_TIPO   := SWB->WB_TIPOTIT
        P63->P63_VALOR  := Round(aIt[4], 2)
        P63->P63_STATUS := cStatus
        P63->P63_MSG    := Left(cMsg, TamSX3("P63_MSG")[1])
    P63->(MsUnlock())
    nRec            := P63->(RecNo())
    RestArea(aAreaSWB)

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} F22BxTit
            Baixa PR para PA (lEstorno = .F.) ou estorno PA para PR (lEstorno = .T.)
            de uma parcela tipo F, com cFilAnt já na filial da parcela e dentro da
            transação do chamador. Reproduz a sequência do padrão (EICAP100 + EICFI400):
            grava na SWB WB_CA_TX/WB_CA_DT/WB_BANCO/WB_AGENCIA/WB_CONTA/WB_MOTBX e troca
            o título (exclui o PR e inclui o PA; no estorno, o inverso), como o
            FI400Titulo faz para adiantamento (EicFi400.prw:4720-4763, 5250-5256,
            6917-6980). O padrão não tem ExecAuto do câmbio. Caminho do EIC:
            - PR sai por DeleDupEIC (EicFi400.prw:5096-5104; eicdupl.prw:558/633),
              que grava direto e não passa pelo FINA050;
            - PA entra (e no estorno sai) pelo FINA050 automático com cModulo = "EIC",
              o contexto em que o EICFI400 o chama: o Help FAORIEEC só barra título
              SIGAEIC fora dos módulos do Comex (FINA050.PRX:1709-1711);
            - no estorno a PR volta com emissão/vencimento originais (F22PrOri).
@type       Static Function
@author     Joni
@since      17/12/2026
@param      nRecSWB, numeric, RecNo da parcela tipo F
@param      lEstorno, logical, .T. = estorno (PA para PR)
@param      aDados, array, {cContrato, cBanco, cAgencia, cConta, dLiq, cMotBx, nTaxa}
@param      cNumNeg, character, P59_NUMNEG
@return     array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F22BxTit(nRecSWB, lEstorno, aDados, cNumNeg)
    Local aAreaSE2  := {}
    Local aTit      := {}
    Local aErro     := {}
    Local cMsg      := ""
    Local cTipoOri  := IIf(lEstorno, "PA", "PR")
    Local cTipoNov  := IIf(lEstorno, "PR", "PA")
    Local cChave    := ""
    Local cNatur    := ""
    Local cHist     := ""
    Local dEmis     := CToD("")
    Local dVenc     := CToD("")
    Local nValor    := 0
    Local nMoeda    := 1
    Local nI        := 0
    Local aDel      := {}
    Local aOri      := {}
    Local cMotBx    := ""
    Local aCtb      := {}

    Private lMsErroAuto    := .F.
    Private lMsHelpAuto    := .T.
    Private lAutoErrNoFile := .T.
    // FINA050.PRX:1709-1711: título SIGAEIC só passa com cModulo do Comex; o EICFI400 chama o
    // FINA050 dentro do EIC. Private: vale só durante esta função e volta sozinho no Return.
    Private cModulo        := "EIC"

    Default aDados  := {}
    Default cNumNeg := ""

    SWB->(DbGoTo(nRecSWB))
    If SWB->(Eof()) .Or. SWB->(Deleted())
        Return {.F., "Parcela de câmbio não encontrada."}
    EndIf
    If !lEstorno .And. !Empty(F22Aprov(nRecSWB))
        Return {.F., F22Aprov(nRecSWB)}      // D-01 relido na hora da baixa
    EndIf
    If lEstorno .And. Len(F22AssPA(nRecSWB)) > 0
        Return {.F., "PA associado a desembaraço: estorne a associação antes."}
    EndIf

    DbSelectArea("SE2")
    aAreaSE2        := SE2->(GetArea())
    SE2->(DbSetOrder(1))    // E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
    cChave          := xFilial("SE2") + SWB->WB_PREFIXO + SWB->WB_NUMDUP + SWB->WB_PARCELA +;
                       PadR(cTipoOri, TamSX3("E2_TIPO")[1]) + SWB->WB_FORN + SWB->WB_LOJA
    If !SE2->(DbSeek(cChave))
        RestArea(aAreaSE2)
        Return {.F., "Título " + cTipoOri + " " + AllTrim(SWB->WB_PREFIXO) + "/" + AllTrim(SWB->WB_NUMDUP) + " não encontrado no financeiro."}
    EndIf
    If lEstorno .And. SE2->E2_SALDO < SE2->E2_VALOR
        RestArea(aAreaSE2)
        Return {.F., "PA já compensado/baixado no financeiro: estorno não permitido."}   // como isCompensado (EICAP100.PRW:3422)
    EndIf
    cNatur          := SE2->E2_NATUREZ
    cHist           := SE2->E2_HIST
    dEmis           := SE2->E2_EMISSAO
    dVenc           := SE2->E2_VENCTO
    nValor          := SE2->E2_VALOR
    nMoeda          := SE2->E2_MOEDA
    If lEstorno
        // R1: a PR volta com as datas dela, não com as do PA (gravadas com a data da liquidação)
        aOri        := F22PrOri(SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, SE2->E2_FORNECE, SE2->E2_LOJA)
        If !Empty(aOri[2])
            dEmis   := aOri[1]
            dVenc   := aOri[2]
        Else
            // sem a PR apagada: vencimento da parcela, como o EICFI400 gera a PR (EicFi400.prw:5210/5216)
            dVenc   := SWB->WB_DT_VEN
            dEmis   := IIf(dEmis > dVenc, dVenc, dEmis)
        EndIf
    EndIf

    // 1) tira o título atual
    If !lEstorno
        // PR: como o padrão troca PR por PA (EicFi400.prw:5096-5104): DeleDupEIC grava direto
        // (eicdupl.prw:633 DeletaSE2: confere origem/borderô/baixa, acerta A2_SALDUP e apaga o SE2)
        aDel        := DeleDupEIC(SE2->E2_PREFIXO, SE2->E2_NUM, 0, "PR", SE2->E2_FORNECE, SE2->E2_LOJA,;
                                  "SIGAEIC", .F., SE2->E2_PARCELA)
        SE2->(DbSetOrder(1))
        If Len(aDel) == 0 .Or. aDel[1][2] <> 0 .Or. SE2->(DbSeek(cChave))
            RestArea(aAreaSE2)
            Return {.F., "Exclusão do PR recusada pelo EIC (DeleDupEIC código " +;
                         cValToChar(IIf(Len(aDel) > 0, aDel[1][2], -1)) + ": origem diferente de SIGAEIC, em borderô ou já baixado)."}
        EndIf
        RestArea(aAreaSE2)
    Else
    // PA: FINA050 op. 5 no contexto do EIC (cModulo acima), que desfaz também o movimento bancário (SE5)
    aTit            := {}
    aAdd(aTit, {"E2_PREFIXO", SE2->E2_PREFIXO, Nil})
    aAdd(aTit, {"E2_NUM"    , SE2->E2_NUM    , Nil})
    aAdd(aTit, {"E2_PARCELA", SE2->E2_PARCELA, Nil})
    aAdd(aTit, {"E2_TIPO"   , SE2->E2_TIPO   , Nil})
    aAdd(aTit, {"E2_FORNECE", SE2->E2_FORNECE, Nil})
    aAdd(aTit, {"E2_LOJA"   , SE2->E2_LOJA   , Nil})
    RestArea(aAreaSE2)
    // 001079 (decisão Joni 21/12): estorno do PA contabiliza on-line como a inclusão (EICFI4),
    // para o FINA050 estornar o lançamento da LP 513 (FINA050.PRX:13026-13027)
    aCtb            := F22CtbIni("ESTORNO PA")
    MSExecAuto({|a, b, c, d, e, f, g| FINA050(a, b, c, d, e, f, g)}, aTit, Nil, 5, Nil, Nil, aCtb[1], aCtb[2])
    F22CtbFim(aCtb[3])
    If lMsErroAuto
        aErro       := GetAutoGRLog()
        For nI := 1 To Len(aErro)
            cMsg    += AllTrim(aErro[nI]) + " "
        Next nI
        Return {.F., "Exclusão do " + cTipoOri + " recusada: " + AllTrim(cMsg)}
    EndIf
    EndIf

    // 2) grava a SWB como a tela do câmbio (EICAP100.PRW:3324-3333 / estorno 3482-3483)
    SWB->(DbGoTo(nRecSWB))
    RecLock("SWB", .F.)
        If lEstorno
            SWB->WB_CA_TX   := 0
            SWB->WB_CA_DT   := CToD("")
            SWB->WB_XNEGLC  := ""
            SWB->WB_XCONLC  := ""
        Else
            SWB->WB_CA_TX   := aDados[7]
            SWB->WB_CA_DT   := aDados[5]
            SWB->WB_BANCO   := aDados[2]
            SWB->WB_AGENCIA := aDados[3]
            SWB->WB_CONTA   := aDados[4]
            SWB->WB_MOTBX   := aDados[6]
            // 001083: a liquidação do FFC (ação BXPRPA) não é negociação da carta: sem cNumNeg
            // não grava os campos da carta. A carta sempre passa cNumNeg (GetSXENum, F22Negoc).
            If !Empty(cNumNeg)
                SWB->WB_XNEGLC  := cNumNeg       // D-08: não usa WB_CA_NUM
                SWB->WB_XCONLC  := aDados[1]
            EndIf
        EndIf
        SWB->WB_TIPOTIT := cTipoNov
    SWB->(MsUnlock())

    // 2a) 001079 r4 item 1: o tipo do vínculo na carta (P58_TIPTIT, lido pelo Cockpit, PR Vinculadas,
    //     LINHAS e F01222R1) acompanha a SWB; antes ficava com a foto "PR" do vínculo
    F22P58Tip(nRecSWB, cTipoNov)

    // 2b) 001079 (21/12/2026): saldo do adiantamento na SWA, como a liquidação do câmbio
    //     (EICAP100.PRW:4021-4030). Sem ele o PA não entra em "Associar Adiantamento ao
    //     Fornecedor" (AP100FORAD, EICAP100.PRW:12027 e 12074: só WA_SLDANT > 0).
    F22SldSwa(lEstorno)

    // 3) inclui o título novo (PA com banco e taxa; PR no estorno), como EicFi400.prw:6917-6951
    // PROVA: inclusão do PA pelo FINA050 fora do EIC (E2_ORIGEM, SE5 do PA, E5_MOTBX ajustado em
    //        EicFi400.prw:6965-6980, variação cambial na compensação PA x INV)
    aTit            := {}
    aAdd(aTit, {"E2_PREFIXO", SWB->WB_PREFIXO, Nil})
    aAdd(aTit, {"E2_NUM"    , SWB->WB_NUMDUP , Nil})
    aAdd(aTit, {"E2_PARCELA", SWB->WB_PARCELA, Nil})
    aAdd(aTit, {"E2_TIPO"   , cTipoNov       , Nil})
    aAdd(aTit, {"E2_NATUREZ", cNatur         , Nil})
    aAdd(aTit, {"E2_FORNECE", SWB->WB_FORN   , Nil})
    aAdd(aTit, {"E2_LOJA"   , SWB->WB_LOJA   , Nil})
    aAdd(aTit, {"E2_EMISSAO", IIf(lEstorno, dEmis, aDados[5]), Nil})
    aAdd(aTit, {"E2_VENCTO" , IIf(lEstorno, dVenc, aDados[5]), Nil})
    aAdd(aTit, {"E2_VENCREA", DataValida(IIf(lEstorno, dVenc, aDados[5]), .T.), Nil})
    aAdd(aTit, {"E2_VENCORI", IIf(lEstorno, dVenc, aDados[5]), Nil})     // como EicFi400.prw:6905-6920
    aAdd(aTit, {"E2_VALOR"  , nValor         , Nil})
    aAdd(aTit, {"E2_MOEDA"  , nMoeda         , Nil})
    aAdd(aTit, {"E2_HIST"   , cHist          , Nil})
    aAdd(aTit, {"E2_ORIGEM" , "SIGAEIC"      , Nil})
    If !lEstorno
        aAdd(aTit, {"E2_TXMOEDA", aDados[7]  , Nil})
        aAdd(aTit, {"AUTBANCO"  , aDados[2]  , Nil})
        aAdd(aTit, {"AUTAGENCIA", aDados[3]  , Nil})
        aAdd(aTit, {"AUTCONTA"  , aDados[4]  , Nil})
    EndIf
    lMsErroAuto     := .F.
    If lEstorno
        // PR provisória: sem contabilização, como hoje (só o PA contabiliza)
        MSExecAuto({|x, y, z| FINA050(x, y, z)}, aTit, Nil, 3)
    Else
        // 001079 (decisão Joni 21/12): PA contabiliza on-line como o EIC ao liquidar a PR:
        // PERGUNTE("EICFI4") e 6º/7º parâmetros do FINA050 (EicFi400.prw:7009-7011 e 8834-8835)
        aCtb        := F22CtbIni("INCLUSAO PA")
        MSExecAuto({|a, b, c, d, e, f, g| FINA050(a, b, c, d, e, f, g)}, aTit, Nil, 3, Nil, Nil, aCtb[1], aCtb[2])
        F22CtbFim(aCtb[3])
    EndIf
    If lMsErroAuto
        aErro       := GetAutoGRLog()
        cMsg        := ""
        For nI := 1 To Len(aErro)
            cMsg    += AllTrim(aErro[nI]) + " "
        Next nI
        Return {.F., "Inclusão do " + cTipoNov + " recusada: " + AllTrim(cMsg)}
    EndIf

    // 4) PA: motivo de baixa no movimento bancário, como o EICFI400 faz depois do FINA050 (EicFi400.prw:6965-6980)
    cMotBx          := IIf(lEstorno, "", AllTrim(aDados[6]))
    If !Empty(cMotBx)
        SE5->(DbSetOrder(7))    // E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA+E5_SEQ
        If SE5->(DbSeek(xFilial("SE5") + SWB->WB_PREFIXO + SWB->WB_NUMDUP + SWB->WB_PARCELA +;
                        PadR(cTipoNov, TamSX3("E5_TIPO")[1]) + SWB->WB_FORN + SWB->WB_LOJA))
            RecLock("SE5", .F.)
                SE5->E5_MOTBX := cMotBx
            SE5->(MsUnlock())
        EndIf
    EndIf

Return {.T., ""}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22SldSwa
            Saldo do adiantamento (SWA) da parcela posicionada na SWB, como a
            liquidação do câmbio faz (EICAP100.PRW:4021-4030): liquidar soma o
            WB_PGTANT em WA_SLDANT; estornar a liquidação subtrai. WA_PGTANT não
            muda (o padrão só mexe nele ao incluir/excluir a parcela, :4031).
            No estorno o saldo não fica negativo: negociação feita antes desta
            correção não somou, então o estorno dela não tem o que tirar.
            SWA não localizada: não grava e registra no log.
@type       Static Function
@author     Joni
@since      21/12/2026
@param      lEstorno, logical, .T. = estorno da negociação
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function F22SldSwa(lEstorno)
    Local aAreaSWA  := SWA->(GetArea())
    Local nValor    := SWB->WB_PGTANT
    Local cChave    := SWB->WB_FILIAL + SWB->WB_HAWB + SWB->WB_PO_DI

    SWA->(DbSetOrder(1))    // WA_FILIAL+WA_HAWB+WA_PO_DI, como o AP100FORAD (EICAP100.PRW:12068)
    If SWA->(DbSeek(cChave))
        RecLock("SWA", .F.)
            If lEstorno
                SWA->WA_SLDANT := Max(SWA->WA_SLDANT - nValor, 0)
            Else
                SWA->WA_SLDANT := SWA->WA_SLDANT + nValor
            EndIf
        SWA->(MsUnlock())
    Else
        F22SpyLog("F0122216/SLDSWA", "SWA não localizada: " + AllTrim(cChave))
    EndIf
    RestArea(aAreaSWA)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F22CtbIni
            001079 (decisão Joni 21/12/2026): contabilização on-line do PA como o EIC
            faz ao liquidar a PR. Guarda os MV_PAR do chamador (como EicFi400.prw:4247-4250),
            lê a pergunta EICFI4 (EicFi400.prw:7009/8834; MV_PAR01 = Lançamento on-line,
            MV_PAR02 = Mostrar lançamentos) e devolve o 6º (lExibeLanc) e o 7º (lOnLine)
            parâmetros do FINA050 (FINA050.PRX:466-474 grava em MV_PAR01/MV_PAR04 do FIN050).
            - Sem interface (IsBlind, job): lExibeLanc = .F. (não abre a tela de lançamentos).
            - Pergunta EICFI4 não lida (sem SX1): Nil e Nil = comportamento anterior
              (o FINA050 usa o perfil FIN050 do usuário).
@type       Static Function
@author     Joni
@since      21/12/2026
@param      cMomento, character, texto do log
@return     array, {lExibeLanc, lOnLine, aSalvo}
/*/
//-------------------------------------------------------------------
Static Function F22CtbIni(cMomento)
    Local aSalvo    := {}
    Local cVar      := ""
    Local nI        := 0
    Local lExibe    := Nil
    Local lOnLine   := Nil

    Default cMomento := ""

    For nI := 1 To 60
        cVar        := "MV_PAR" + StrZero(nI, 2)
        If Type(cVar) <> "U"
            aAdd(aSalvo, {cVar, &(cVar)})
        EndIf
    Next nI

    // limpa 01/02 para não confundir o valor do chamador com o da EICFI4 se ela não existir
    If Type("MV_PAR01") <> "U"
        MV_PAR01    := Nil
    EndIf
    If Type("MV_PAR02") <> "U"
        MV_PAR02    := Nil
    EndIf

    Pergunte("EICFI4", .F.)
    If Type("MV_PAR01") == "N"
        lOnLine     := ( MV_PAR01 == 1 )
        lExibe      := ( Type("MV_PAR02") == "N" .And. MV_PAR02 == 1 .And. !IsBlind() )
    EndIf

    FWLogMsg("INFO", , "EIC08", "F0122216", , "CTBPA", "F0122216/CTBPA " + cMomento +;
             " lOnLine=" + cValToChar(lOnLine) + " lExibeLanc=" + cValToChar(lExibe) +;
             " IsBlind=" + cValToChar(IsBlind()) + " MVPAR salvos=" + cValToChar(Len(aSalvo)))
    F22SpyLog("F0122216/CTBPA", cMomento + " lOnLine=" + cValToChar(lOnLine) + " lExibeLanc=" + cValToChar(lExibe))

Return {lExibe, lOnLine, aSalvo}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22CtbFim
            Devolve os MV_PAR do chamador guardados no F22CtbIni (como
            EicFi400.prw:4270-4273); o FINA050 troca-os pelo PERGUNTE("FIN050").
@type       Static Function
@author     Joni
@since      21/12/2026
@param      aSalvo, array, {{cVar, xValor}, ...}
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F22CtbFim(aSalvo)
    Local cVar      := ""
    Local nI        := 0

    For nI := 1 To Len(aSalvo)
        cVar        := aSalvo[nI][1]
        &(cVar)     := aSalvo[nI][2]
    Next nI

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F22PrOri
            Emissão e vencimento originais da PR trocada por PA: a PR apagada pelo
            DeleDupEIC (DbDelete, eicdupl.prw:633) continua no SE2 com D_E_L_E_T_ = '*'.
            Pega a mais recente da mesma chave.
@type       Static Function
@author     Joni
@since      17/12/2026
@return     array, {dEmissao, dVencto} (datas vazias se não achar)
/*/
//-------------------------------------------------------------------
Static Function F22PrOri(cPref, cNum, cParc, cForn, cLoja)
    Local aRet      := {CToD(""), CToD("")}
    Local cAlias    := GetNextAlias()
    Local cTipo     := PadR("PR", TamSX3("E2_TIPO")[1])

    BeginSql Alias cAlias
        SELECT SE2.E2_EMISSAO, SE2.E2_VENCTO
        FROM %table:SE2% SE2
        WHERE SE2.E2_FILIAL  = %xFilial:SE2%
          AND SE2.E2_PREFIXO = %exp:cPref%
          AND SE2.E2_NUM     = %exp:cNum%
          AND SE2.E2_PARCELA = %exp:cParc%
          AND SE2.E2_TIPO    = %exp:cTipo%
          AND SE2.E2_FORNECE = %exp:cForn%
          AND SE2.E2_LOJA    = %exp:cLoja%
          AND SE2.D_E_L_E_T_ = '*'
        ORDER BY SE2.R_E_C_N_O_ DESC
    EndSql

    If !(cAlias)->(Eof())
        aRet        := {SToD((cAlias)->E2_EMISSAO), SToD((cAlias)->E2_VENCTO)}
    EndIf
    (cAlias)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegEst
            Estorna itens liquidados da negociação (PA para PR), só os sem
            associação a desembaraço; a PR continua na carta. Recalcula a capa.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cNumNeg, character, P59_NUMNEG
@param      aRecP63, array, RecNo dos itens
@return     array, {lOk, aLog}
/*/
//-------------------------------------------------------------------
Static Function F22NegEst(cNumNeg, aRecP63)
    Local aLog      := {}
    Local aRes      := {}
    Local cMsg      := ""
    Local cFilCarta := cFilAnt
    Local cIdLC     := ""
    Local cContra   := ""
    Local lAlgum    := .F.
    Local nI        := 0

    Default aRecP63 := {}

    cMsg            := F22TemNeg()
    If Empty(cMsg) .And. !F22P59Pos(cNumNeg)
        cMsg        := "Negociação " + AllTrim(cNumNeg) + " não encontrada."
    EndIf
    If !Empty(cMsg)
        Return {.F., {{cFilAnt, "", .F., cMsg}}}
    EndIf
    cIdLC           := P59->P59_ID_LC
    cContra         := P59->P59_CONTRA

    // FA050DEL_PE / FA050ALT_PE / EICAP100_PE pulam a trava NEGTRAVA durante o estorno automático da negociação
    Private __lNegLC := .T.

    For nI := 1 To Len(aRecP63)
        P63->(DbGoTo(aRecP63[nI]))
        cMsg        := ""
        aRes        := {.F., ""}
        Do Case
            Case P63->(Eof()) .Or. P63->(Deleted()) .Or. !(P63->P63_NUMNEG == P59->P59_NUMNEG)
                cMsg := "Item não pertence à negociação."
            Case !(P63->P63_STATUS == F22_IT_LIQ)
                cMsg := "Item não está liquidado."
            Case Len(F22AssPA(P63->P63_RECSWB)) > 0
                cMsg := "PA associado a desembaraço: estorne a associação antes."
        EndCase
        If Empty(cMsg)
            cFilAnt := P63->P63_FILSWB
            Begin Transaction
                aRes := F22BxTit(P63->P63_RECSWB, .T., {}, cNumNeg)
                If aRes[1]
                    F22Rastro(F22_AC_ENEG, "Estorno da negociação " + AllTrim(cNumNeg) + ": PA voltou a PR (continua na carta)",;
                              cIdLC, P63->P63_RECSWB, 0, {{"P55_NEGOLC", cNumNeg}, {"P55_CONTLC", cContra}}, cFilCarta)
                Else
                    DisarmTransaction()
                EndIf
            End Transaction
            cFilAnt := cFilCarta
            cMsg    := aRes[2]
            If aRes[1]
                P63->(DbGoTo(aRecP63[nI]))
                SWB->(DbGoTo(P63->P63_RECSWB))
                RecLock("P63", .F.)
                    P63->P63_STATUS := F22_IT_EST
                    P63->P63_MSG    := "Estornado em " + DToC(dDataBase)
                    // 001079 r4 item 2: o tipo do item volta com o título (PA -> PR), não fica a foto "PA"
                    If !SWB->(Eof()) .And. !SWB->(Deleted())
                        P63->P63_TIPO := SWB->WB_TIPOTIT
                    EndIf
                P63->(MsUnlock())
                lAlgum := .T.
            EndIf
        EndIf
        aAdd(aLog, {P63->P63_FILSWB, AllTrim(P63->P63_PREFIX) + "/" + AllTrim(P63->P63_NUM) + "/" + AllTrim(P63->P63_PARCEL),;
                    aRes[1], IIf(aRes[1], "Estornado (PR recriado).", cMsg)})
    Next nI
    cFilAnt         := cFilCarta

    F22P59Sts(cNumNeg)
    F22Recalc(cIdLC)

Return {lAlgum, aLog}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegDes
            Tira da negociação a PR não liquidada (falhou ou estornada): marca
            o item D na P63 (F22DesNeg); a PR continua na carta (P58 fica).
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cNumNeg, character, P59_NUMNEG
@param      aRecP63, array, RecNo dos itens
@return     array, {lOk, aLog}
/*/
//-------------------------------------------------------------------
Static Function F22NegDes(cNumNeg, aRecP63)
    Local aLog      := {}
    Local aRes      := {}
    Local cMsg      := ""
    Local cIdLC     := ""
    Local lAlgum    := .F.
    Local nI        := 0

    Default aRecP63 := {}

    cMsg            := F22TemNeg()
    If Empty(cMsg) .And. !F22P59Pos(cNumNeg)
        cMsg        := "Negociação " + AllTrim(cNumNeg) + " não encontrada."
    EndIf
    // 001079 r5 (Excluir Parcela): só com a negociação em aberto (nenhuma parcela liquidada)
    If Empty(cMsg) .And. F22NegSit(cNumNeg)[1] == F22_IT_LIQ
        cMsg        := "Negociação " + AllTrim(cNumNeg) + " liquidada: estorne a liquidação antes de excluir parcelas."
    EndIf
    If !Empty(cMsg)
        Return {.F., {{cFilAnt, "", .F., cMsg}}}
    EndIf
    F22P59Pos(cNumNeg)
    cIdLC           := P59->P59_ID_LC

    For nI := 1 To Len(aRecP63)
        P63->(DbGoTo(aRecP63[nI]))
        cMsg        := ""
        aRes        := {.F., ""}
        SWB->(DbGoTo(P63->P63_RECSWB))
        Do Case
            Case P63->(Eof()) .Or. P63->(Deleted()) .Or. !(P63->P63_NUMNEG == P59->P59_NUMNEG)
                cMsg := "Item não pertence à negociação."
            Case P63->P63_STATUS == F22_IT_DES
                cMsg := "Item já desvinculado."
            Case !SWB->(Eof()) .And. !Empty(SWB->WB_CA_DT)
                cMsg := "Só PR não liquidada pode ser desvinculada. Estorne a negociação do item antes."
        EndCase
        If Empty(cMsg)
            // 001079 r4 item 3 (Alexandre 21/12): desvincula só da negociação; a PR continua vinculada à
            // carta (P58 intacta) e volta a ficar livre para nova negociação (NEGPEND: P58 + SWB sem WB_CA_DT)
            aRes    := F22DesNeg(cNumNeg, cIdLC, "Desvinculada da negociação " + AllTrim(cNumNeg) + " (continua na carta)")
            cMsg    := aRes[2]
            If aRes[1]
                lAlgum := .T.
            EndIf
        EndIf
        aAdd(aLog, {P63->P63_FILSWB, AllTrim(P63->P63_PREFIX) + "/" + AllTrim(P63->P63_NUM) + "/" + AllTrim(P63->P63_PARCEL),;
                    aRes[1], IIf(aRes[1], "Excluída da negociação (PR continua na carta).", cMsg)})
    Next nI

    F22P59Sts(cNumNeg)

    // 001079 r5: sem parcela ativa, a negociação é excluída automaticamente (itens já D: só apaga P63/P59)
    If lAlgum .And. F22NegSit(cNumNeg)[3] == 0
        aRes        := F22NegExc(cNumNeg)
        For nI := 1 To Len(aRes[2])
            aAdd(aLog, aRes[2][nI])
        Next nI
    EndIf
    F22Recalc(cIdLC)

Return {lAlgum, aLog}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22DesNeg
            001079 r4 item 3: tira o item posicionado na P63 (PR não liquidada)
            da negociação: limpa WB_XNEGLC/WB_XCONLC da SWB quando forem desta
            negociação (WB_XLC e a P58 ficam: a PR segue na carta), marca o item
            D e grava o rastro P55 (ação L). Uma transação.
@type       Static Function
@author     Joni
@since      21/12/2026
@param      cNumNeg, character, P59_NUMNEG
@param      cIdLC, character, P57_ID_LC da negociação
@param      cObs, character, texto do rastro/mensagem do item
@return     array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F22DesNeg(cNumNeg, cIdLC, cObs)
    Local cFilCarta := cFilAnt
    Local cContra   := P59->P59_CONTRA
    Local cMsg      := ""
    Local lOk       := .T.
    Local nRecP63   := P63->(RecNo())
    Local nRecSWB   := P63->P63_RECSWB

    Begin Transaction
        SWB->(DbGoTo(nRecSWB))
        If !SWB->(Eof()) .And. !SWB->(Deleted()) .And. AllTrim(SWB->WB_XNEGLC) == AllTrim(cNumNeg)
            If RecLock("SWB", .F.)
                SWB->WB_XNEGLC  := ""
                SWB->WB_XCONLC  := ""
                SWB->(MsUnlock())
            Else
                lOk     := .F.
                cMsg    := "A parcela está em uso no Controle de Câmbio. Tente novamente depois."
            EndIf
        EndIf
        If lOk
            P63->(DbGoTo(nRecP63))
            RecLock("P63", .F.)
                P63->P63_STATUS := F22_IT_DES
                P63->P63_MSG    := Left(cObs + " em " + DToC(dDataBase), TamSX3("P63_MSG")[1])
            P63->(MsUnlock())
            If !SWB->(Eof()) .And. !SWB->(Deleted())
                cFilAnt := P63->P63_FILSWB
                F22Rastro(F22_AC_DNEG, cObs, cIdLC, nRecSWB, 0, {{"P55_NEGOLC", cNumNeg}, {"P55_CONTLC", cContra}}, cFilCarta)
                cFilAnt := cFilCarta
            EndIf
        Else
            DisarmTransaction()
        EndIf
    End Transaction
    cFilAnt         := cFilCarta
    P63->(DbGoTo(nRecP63))

Return {lOk, cMsg}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22NegExc
            001079 r4 item 4: Excluir Negociação. Recusa tudo antes de mexer se
            algum item liquidado tiver o PA associado a desembaraço ou já
            compensado/baixado no financeiro (as mesmas recusas do estorno,
            F22NegEst/F22BxTit). Depois estorna os liquidados pelo mesmo caminho
            do Estornar (F22NegEst: exclui o PA, devolve a PR, WA_SLDANT,
            contabiliza o estorno pela EICFI4); se algum estorno falhar, a
            negociação NÃO é excluída. Sem pendência: tira cada item da
            negociação (F22DesNeg: WB_XNEGLC/WB_XCONLC limpos, PR fica na carta,
            rastro P55 L) e apaga P63 e P59 (DbDelete, como a exclusão da carta
            apaga P57/P58 em F22Exclui).
@type       Static Function
@author     Joni
@since      21/12/2026
@param      cNumNeg, character, P59_NUMNEG
@return     array, {lOk, aLog}; aLog = {{cFilial, cTitulo, lOk, cMsg}, ...}
/*/
//-------------------------------------------------------------------
Static Function F22NegExc(cNumNeg)
    Local aLog      := {}
    Local aRecLiq   := {}
    Local aRecAll   := {}
    Local aRes      := {}
    Local aAreaSE2  := {}
    Local cAliQ     := ""
    Local cMsg      := ""
    Local cNeg      := ""
    Local cIdLC     := ""
    Local cTit      := ""
    Local cObs      := ""
    Local lOk       := .T.
    Local nI        := 0

    cMsg            := F22TemNeg()
    If Empty(cMsg) .And. !F22P59Pos(cNumNeg)
        cMsg        := "Negociação " + AllTrim(cNumNeg) + " não encontrada."
    EndIf
    If !Empty(cMsg)
        Return {.F., {{cFilAnt, "", .F., cMsg}}}
    EndIf
    cIdLC           := P59->P59_ID_LC
    cNeg            := P59->P59_NUMNEG

    cAliQ           := GetNextAlias()
    BeginSql Alias cAliQ
        SELECT P63.R_E_C_N_O_ AS RECP63
          FROM %table:P63% P63
         WHERE P63.P63_FILIAL = %xfilial:P63%
           AND P63.P63_NUMNEG = %exp:cNeg%
           AND P63.%notDel%
         ORDER BY P63.P63_ITEM
    EndSql
    While !(cAliQ)->(Eof())
        aAdd(aRecAll, (cAliQ)->RECP63)
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    // 1) recusas antes de mexer em qualquer item (mesmas do estorno)
    DbSelectArea("SE2")
    aAreaSE2        := SE2->(GetArea())
    SE2->(DbSetOrder(1))    // E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
    For nI := 1 To Len(aRecAll)
        P63->(DbGoTo(aRecAll[nI]))
        If !(P63->P63_STATUS == F22_IT_LIQ)
            Loop
        EndIf
        cTit        := AllTrim(P63->P63_PREFIX) + "/" + AllTrim(P63->P63_NUM) + "/" + AllTrim(P63->P63_PARCEL)
        SWB->(DbGoTo(P63->P63_RECSWB))
        cMsg        := ""
        Do Case
            Case Len(F22AssPA(P63->P63_RECSWB)) > 0
                cMsg := "PA associado a desembaraço: estorne a associação antes."
            Case !SWB->(Eof()) .And. !SWB->(Deleted()) .And. ;
                 SE2->(DbSeek(xFilial("SE2", P63->P63_FILSWB) + SWB->WB_PREFIXO + SWB->WB_NUMDUP + SWB->WB_PARCELA +;
                              PadR("PA", TamSX3("E2_TIPO")[1]) + SWB->WB_FORN + SWB->WB_LOJA)) .And. SE2->E2_SALDO < SE2->E2_VALOR
                cMsg := "PA já compensado/baixado no financeiro: estorno não permitido."
            Case !SWB->(Eof()) .And. !SWB->(Deleted()) .And. ;
                 !SE2->(DbSeek(xFilial("SE2", P63->P63_FILSWB) + SWB->WB_PREFIXO + SWB->WB_NUMDUP + SWB->WB_PARCELA +;
                               PadR("PA", TamSX3("E2_TIPO")[1]) + SWB->WB_FORN + SWB->WB_LOJA))
                cMsg := "PA " + AllTrim(SWB->WB_NUMDUP) + " não encontrado no financeiro."
        EndCase
        If !Empty(cMsg)
            lOk     := .F.
            aAdd(aLog, {P63->P63_FILSWB, cTit, .F., cMsg})
        Else
            aAdd(aRecLiq, aRecAll[nI])
        EndIf
    Next nI
    RestArea(aAreaSE2)
    If !lOk
        aAdd(aLog, {cFilAnt, "", .F., "Negociação " + AllTrim(cNumNeg) + " não excluída: nada foi alterado."})
        Return {.F., aLog}
    EndIf

    // 2) estorna os liquidados pelo caminho do Estornar
    If Len(aRecLiq) > 0
        aRes        := F22NegEst(cNumNeg, aRecLiq)
        For nI := 1 To Len(aRes[2])
            aAdd(aLog, aRes[2][nI])
        Next nI
        For nI := 1 To Len(aRecLiq)
            P63->(DbGoTo(aRecLiq[nI]))
            If P63->P63_STATUS == F22_IT_LIQ
                lOk := .F.
            EndIf
        Next nI
        If !lOk
            aAdd(aLog, {cFilAnt, "", .F., "Negociação " + AllTrim(cNumNeg) + " não excluída: parcela(s) acima não estornada(s); as estornadas ficam estornadas."})
            Return {.F., aLog}
        EndIf
        F22P59Pos(cNumNeg)
    EndIf

    // 3) tira os itens da negociação (PR fica na carta) e apaga P63/P59
    cObs            := "Negociação " + AllTrim(cNumNeg) + " excluída (PR continua na carta)"
    For nI := 1 To Len(aRecAll)
        P63->(DbGoTo(aRecAll[nI]))
        If P63->(Eof()) .Or. P63->(Deleted())
            Loop
        EndIf
        cTit        := AllTrim(P63->P63_PREFIX) + "/" + AllTrim(P63->P63_NUM) + "/" + AllTrim(P63->P63_PARCEL)
        aRes        := {.T., ""}
        If !(P63->P63_STATUS == F22_IT_DES)
            aRes    := F22DesNeg(cNumNeg, cIdLC, cObs)
        EndIf
        If !aRes[1]
            lOk     := .F.
            aAdd(aLog, {P63->P63_FILSWB, cTit, .F., aRes[2]})
            Loop
        EndIf
        P63->(DbGoTo(aRecAll[nI]))
        If RecLock("P63", .F.)
            P63->(DbDelete())
            P63->(MsUnlock())
            aAdd(aLog, {P63->P63_FILSWB, cTit, .T., "Item excluído da negociação (PR continua na carta)."})
        Else
            lOk     := .F.
            aAdd(aLog, {P63->P63_FILSWB, cTit, .F., "Item em uso por outro usuário."})
        EndIf
    Next nI

    If lOk .And. F22P59Pos(cNumNeg) .And. RecLock("P59", .F.)
        P59->(DbDelete())
        P59->(MsUnlock())
        aAdd(aLog, {cFilAnt, "", .T., "Negociação " + AllTrim(cNumNeg) + " excluída."})
    Else
        lOk         := .F.
        F22P59Sts(cNumNeg)
        aAdd(aLog, {cFilAnt, "", .F., "Negociação " + AllTrim(cNumNeg) + " não excluída: item(ns) acima com falha. Tente de novo."})
    EndIf
    F22Recalc(cIdLC)

Return {lOk, aLog}

//-------------------------------------------------------------------
/*/{Protheus.doc} F22P59Pos
            Posiciona a capa da negociação.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cNumNeg, character, P59_NUMNEG
@return     logical, .T. se achou
/*/
//-------------------------------------------------------------------
Static Function F22P59Pos(cNumNeg)
    Default cNumNeg := ""

    P59->(DbSetOrder(F22P59Ord()))    // P59_FILIAL+P59_NUMNEG (a ordem vem do SIX, F22P59Ord)
Return !Empty(cNumNeg) .And. P59->(DbSeek(xFilial("P59") + PadR(AllTrim(cNumNeg), TamSX3("P59_NUMNEG")[1])))

//-------------------------------------------------------------------
/*/{Protheus.doc} F22P59Ord
            Ordem do índice P59_FILIAL+P59_NUMNEG. A spec do dicionário (item 3)
            põe P59_FILIAL+P59_ID_LC+P59_NUMNEG na ordem 1 e P59_FILIAL+P59_NUMNEG
            na 2 (nickname P59NEG): procura pelo nickname e, sem ele, pela chave;
            sem nenhum dos dois, ordem 1.
@type       Static Function
@author     Joni
@since      17/12/2026
@return     numeric, ordem do índice
/*/
//-------------------------------------------------------------------
Static Function F22P59Ord()
    Local aArea     := P59->(GetArea())
    Local cKey      := ""
    Local nOrd      := 0
    Local nI        := 0

    If P59->(DbOrderNickName("P59NEG"))
        nOrd        := P59->(IndexOrd())
    Else
        For nI := 1 To 20
            cKey    := Upper(StrTran(P59->(IndexKey(nI)), " ", ""))
            If Empty(cKey)
                Exit
            EndIf
            If cKey == "P59_FILIAL+P59_NUMNEG"
                nOrd := nI
                Exit
            EndIf
        Next nI
    EndIf
    RestArea(aArea)

Return IIf(nOrd > 0, nOrd, 1)

//-------------------------------------------------------------------
/*/{Protheus.doc} F22P59Sts
            Recalcula o status da capa pelos itens ativos (não desvinculados):
            todos liquidados = Completa; nenhum liquidado = Em aberto (r5; antes
            Estornada); senão Parcial. r5: Valor Moeda da capa = soma dos itens
            ativos e Valor Reais = Moeda x Taxa (Nova/Excluir Parcela mudam o total).
@history    22/12/2026; Joni; 001079 r5: status Em aberto (4) e totais pelos itens ativos.
@type       Static Function
@author     Joni
@since      17/12/2026
@param      cNumNeg, character, P59_NUMNEG
@return     character, status gravado
/*/
//-------------------------------------------------------------------
Static Function F22P59Sts(cNumNeg)
    Local cAliQ     := GetNextAlias()
    Local cNeg      := PadR(AllTrim(cNumNeg), TamSX3("P59_NUMNEG")[1])
    Local cSts      := F22_NG_PARC
    Local nLiq      := 0
    Local nTot      := 0
    Local nVal      := 0

    BeginSql Alias cAliQ
        SELECT P63.P63_STATUS, COUNT(*) AS QTD, SUM(P63.P63_VALOR) AS VALOR
          FROM %table:P63% P63
         WHERE P63.P63_FILIAL = %xfilial:P63%
           AND P63.P63_NUMNEG = %exp:cNeg%
           AND P63.%notDel%
         GROUP BY P63.P63_STATUS
    EndSql
    While !(cAliQ)->(Eof())
        If !((cAliQ)->P63_STATUS == F22_IT_DES)
            nTot    += (cAliQ)->QTD
            nVal    += (cAliQ)->VALOR
            If (cAliQ)->P63_STATUS == F22_IT_LIQ
                nLiq += (cAliQ)->QTD
            EndIf
        EndIf
        (cAliQ)->(DbSkip())
    EndDo
    (cAliQ)->(DbCloseArea())

    Do Case
        Case nTot > 0 .And. nLiq == nTot
            cSts    := F22_NG_COMP
        Case nLiq == 0
            cSts    := F22_NG_ABER
    EndCase

    If F22P59Pos(cNumNeg) .And. RecLock("P59", .F.)
        P59->P59_STATUS := cSts
        If nTot > 0
            P59->P59_VLMOE  := Round(nVal, 2)
            P59->P59_VLREAL := Round(nVal * P59->P59_TAXA, 2)
        EndIf
        P59->(MsUnlock())
    EndIf

Return cSts
