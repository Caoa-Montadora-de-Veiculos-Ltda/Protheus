#include "totvs.ch"
#include "topconn.ch"
#include "fwbrowse.ch"

// Posições da linha da consulta
#define F15_RECPAG  1
#define F15_ORIGEM  2
#define F15_PREF    3
#define F15_NUM     4
#define F15_PARC    5
#define F15_TIPO    6
#define F15_EMIS    7
#define F15_VENC    8
#define F15_VALOR   9
#define F15_SALDO   10
#define F15_SIT     11
#define F15_HIST    12
#define F15_ALIAS   13
#define F15_REC     14

Static __aDad   := {}       // linhas da consulta
Static __oBrw   := Nil      // grade

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121915
            EIC09-ID01219-Claim, Garantia e Reembolso (MIT041) - Financeiro PO.
            Consulta só leitura dos títulos do PO posicionado na Manutenção de
            PO (EICPO400, Outras Ações, PE IPO400MNU):
            - a receber: P56 do PO ou de embarque do PO (todas as ações,
              Repatriamento inclusive), com situação e saldo do SE1. Garantia
              só aparece com PO ou embarque (R-25);
            - a pagar: SE2 do câmbio (SWB) e das despesas (SWD) do PO e dos
              embarques do PO (caminho SWB/SWD -> SE2 a confirmar na bancada).
            Botões: Visualizar título, Rastro (P55 do título a receber), Sair.
            PREMISSA (e): dentro do EIC09; sai se o EIC03 entregar.

@type       User Function
@author     Joni
@since      20/10/2026
@version    12.1.2510
@return     nil
@history    20/10/2026; Joni; Criação (GAP EIC09 ID 219 - MIT041 Claim, Garantia e Reembolso).
/*/
//-------------------------------------------------------------------
User Function F0121915()
    Local aArea     := GetArea()
    Local cPO       := ""
    Local oDlg      := Nil
    Local oPanel    := Nil
    Local aTam      := MsAdvSize()
    Local nLarg     := Int(aTam[5] * 0.9)
    Local nAltu     := Int(aTam[6] * 0.8)

    If Select("SW2") == 0 .Or. SW2->(Eof()) .Or. Empty(SW2->W2_PO_NUM)
        FWAlertWarning("Posicione um PO na Manutenção de PO.", "Financeiro PO")
        Return Nil
    EndIf

    cPO             := SW2->W2_PO_NUM

    FWMsgRun(, {|| __aDad := F15Carga(cPO)}, "Aguarde", "Lendo os títulos do PO...")

    If Empty(__aDad)
        aAdd(__aDad, {"", "(nenhum título para este PO)", "", "", "", "", CToD(""), CToD(""), 0, 0, "", "", "", 0})
    EndIf

    Define MsDialog oDlg Title "Financeiro PO - " + AllTrim(cPO) From 0, 0 To nAltu, nLarg Pixel

        oPanel      := tPanel():New(001, 001, '', oDlg, , , , , , (nLarg/2) - 2, (nAltu/2) - 24)

        __oBrw      := FWBrowse():New(oPanel)
        __oBrw:SetDataArray()
        __oBrw:SetArray(__aDad)
        __oBrw:DisableConfig()
        __oBrw:SetDescription("Títulos a receber e a pagar do PO " + AllTrim(cPO))
        F15Colunas()
        __oBrw:Activate()

        TButton():New((nAltu/2) - 20, (nLarg/2) - 190, "Visualizar título", oDlg, {|| F15Visual()}, 60, 14, , , , .T.)
        TButton():New((nAltu/2) - 20, (nLarg/2) - 125, "Rastro"           , oDlg, {|| F15Rastro()}, 55, 14, , , , .T.)
        TButton():New((nAltu/2) - 20, (nLarg/2) - 65 , "Sair"             , oDlg, {|| oDlg:End()}  , 55, 14, , , , .T.)

    Activate MsDialog oDlg Center

    __oBrw          := Nil
    __aDad          := {}
    RestArea(aArea)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F15Colunas
            Colunas da consulta (número à direita, data e código curtos).
@type       Static Function
@author     Joni
@since      20/10/2026
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F15Colunas()
    Local cPict     := PesqPict("SE1", "E1_VALOR")
    Local aCols     := {}

    aAdd(aCols, F15Col("Rec/Pag"   , {|| F15Val(F15_RECPAG)}, "C", "", 8 , 0))
    aAdd(aCols, F15Col("Origem"    , {|| F15Val(F15_ORIGEM)}, "C", "", 14, 0))
    aAdd(aCols, F15Col("Prefixo"   , {|| F15Val(F15_PREF)}  , "C", "", 5 , 0))
    aAdd(aCols, F15Col("Título"    , {|| F15Val(F15_NUM)}   , "C", "", 10, 0))
    aAdd(aCols, F15Col("Parcela"   , {|| F15Val(F15_PARC)}  , "C", "", 5 , 0))
    aAdd(aCols, F15Col("Tipo"      , {|| F15Val(F15_TIPO)}  , "C", "", 5 , 0))
    aAdd(aCols, F15Col("Emissão"   , {|| F15Val(F15_EMIS)}  , "D", "", 10, 0))
    aAdd(aCols, F15Col("Vencto"    , {|| F15Val(F15_VENC)}  , "D", "", 10, 0))
    aAdd(aCols, F15Col("Valor"     , {|| F15Val(F15_VALOR)} , "N", cPict, 16, 2))
    aAdd(aCols, F15Col("Saldo"     , {|| F15Val(F15_SALDO)} , "N", cPict, 16, 2))
    aAdd(aCols, F15Col("Situação"  , {|| F15Val(F15_SIT)}   , "C", "", 11, 0))
    aAdd(aCols, F15Col("Histórico" , {|| F15Val(F15_HIST)}  , "C", "", 40, 0))

    __oBrw:SetColumns(aCols)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F15Col
            Monta uma coluna da grade.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     object, FWBrwColumn
/*/
//-------------------------------------------------------------------
Static Function F15Col(cTitulo, bDado, cTipo, cPict, nTam, nDec)
    Local oCol      := FWBrwColumn():New()

    oCol:SetTitle(cTitulo)
    oCol:SetData(bDado)
    oCol:SetType(cTipo)
    oCol:SetPicture(cPict)
    oCol:SetSize(nTam)
    oCol:SetDecimal(nDec)
    If cTipo == "N"
        oCol:SetAlign(CONTROL_ALIGN_RIGHT)      //D-06: número à direita
    ElseIf cTipo == "D" .Or. nTam <= 5
        oCol:SetAlign("CENTER")
    Else
        oCol:SetAlign(CONTROL_ALIGN_LEFT)
    EndIf

Return oCol

//-------------------------------------------------------------------
/*/{Protheus.doc} F15Val
            Valor da coluna na linha corrente da grade.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nPos, numeric, posição na linha
@return     variant
/*/
//-------------------------------------------------------------------
Static Function F15Val(nPos)
    Local nLin      := 1

    If ValType(__oBrw) == "O"
        nLin        := __oBrw:At()
    EndIf
    If nLin < 1 .Or. nLin > Len(__aDad)
        Return ""
    EndIf

Return __aDad[nLin][nPos]

//-------------------------------------------------------------------
/*/{Protheus.doc} F15Carga
            Lê os títulos a receber (P56 x SE1) e a pagar (SWB/SWD x SE2) do PO.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cPO, character, PO
@return     array, linhas
/*/
//-------------------------------------------------------------------
Static Function F15Carga(cPO)
    Local aRet      := {}
    Local cAlias    := ""
    Local cQuery    := ""
    Local cEmbPO    := ""
    Local cSit      := ""

    // Embarques do PO
    cEmbPO          := " SELECT SW7.W7_HAWB FROM " + RetSqlName("SW7") + " SW7 "
    cEmbPO          += "  WHERE SW7.W7_FILIAL = '" + xFilial("SW7") + "' "
    cEmbPO          += "    AND SW7.W7_PO_NUM = '" + cPO + "' "
    cEmbPO          += "    AND SW7.D_E_L_E_T_ = ' ' "

    // A receber (P56 do PO ou de embarque do PO)
    If FWAliasInDic("P56")
        cQuery      := " SELECT P56.P56_ACAO, P56.P56_E1PREF, P56.P56_E1NUM, P56.P56_E1PARC, P56.P56_E1TIPO, "
        cQuery      += "        P56.P56_E1EMIS, P56.P56_E1VREA, P56.P56_E1VALO, P56.P56_E1HIST, P56.P56_USUCOM, "
        cQuery      += "        COALESCE(SE1.R_E_C_N_O_, 0) RECSE1, COALESCE(SE1.E1_SALDO, 0) E1_SALDO, COALESCE(SE1.E1_VALOR, 0) E1_VALOR "
        cQuery      += "   FROM " + RetSqlName("P56") + " P56 "
        cQuery      += "   LEFT JOIN " + RetSqlName("SE1") + " SE1 "
        cQuery      += "     ON SE1.E1_FILIAL  = '" + xFilial("SE1") + "' "
        cQuery      += "    AND SE1.E1_PREFIXO = P56.P56_E1PREF "
        cQuery      += "    AND SE1.E1_NUM     = P56.P56_E1NUM "
        cQuery      += "    AND SE1.E1_PARCELA = P56.P56_E1PARC "
        cQuery      += "    AND SE1.E1_TIPO    = P56.P56_E1TIPO "
        cQuery      += "    AND SE1.D_E_L_E_T_ = ' ' "
        cQuery      += "  WHERE P56.P56_FILIAL = '" + xFilial("P56") + "' "
        cQuery      += "    AND P56.D_E_L_E_T_ = ' ' "
        cQuery      += "    AND ( P56.P56_PO_NUM = '" + PadR(cPO, TamSX3("P56_PO_NUM")[1]) + "' "
        cQuery      += "          OR ( P56.P56_W6HAWB <> ' ' AND P56.P56_W6HAWB IN (" + cEmbPO + ") ) ) "
        cQuery      += "  ORDER BY P56.P56_E1EMIS, P56.P56_E1NUM "
        cAlias      := MPSysOpenQuery(ChangeQuery(cQuery))
        While (cAlias)->(!Eof())
            If (cAlias)->RECSE1 == 0
                cSit    := "Sem título"
            ElseIf !Empty((cAlias)->P56_USUCOM)
                cSit    := "Compensado"
            ElseIf (cAlias)->E1_SALDO == 0
                cSit    := "Liquidado"
            ElseIf (cAlias)->E1_SALDO == (cAlias)->E1_VALOR
                cSit    := "Aberto"
            Else
                cSit    := "Parcial"
            EndIf
            aAdd(aRet, {"Receber", AllTrim((cAlias)->P56_ACAO), (cAlias)->P56_E1PREF, (cAlias)->P56_E1NUM, (cAlias)->P56_E1PARC, ;
                        (cAlias)->P56_E1TIPO, F15Dt((cAlias)->P56_E1EMIS), F15Dt((cAlias)->P56_E1VREA), (cAlias)->P56_E1VALO, (cAlias)->E1_SALDO, ;
                        cSit, AllTrim((cAlias)->P56_E1HIST), "SE1", (cAlias)->RECSE1})
            (cAlias)->(DbSkip())
        EndDo
        (cAlias)->(DbCloseArea())
    EndIf

    // A pagar - câmbio (SWB) do PO e dos embarques do PO
    cQuery          := " SELECT SE2.R_E_C_N_O_ RECSE2, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA, SE2.E2_TIPO, "
    cQuery          += "        SE2.E2_EMISSAO, SE2.E2_VENCREA, SE2.E2_VALOR, SE2.E2_SALDO, SE2.E2_HIST "
    cQuery          += "   FROM " + RetSqlName("SE2") + " SE2 "
    cQuery          += "  WHERE SE2.E2_FILIAL = '" + xFilial("SE2") + "' "
    cQuery          += "    AND SE2.D_E_L_E_T_ = ' ' "
    cQuery          += "    AND EXISTS ( SELECT 1 FROM " + RetSqlName("SWB") + " SWB "
    cQuery          += "                  WHERE SWB.WB_FILIAL  = '" + xFilial("SWB") + "' "
    cQuery          += "                    AND SWB.D_E_L_E_T_ = ' ' "
    cQuery          += "                    AND SWB.WB_NUMDUP  <> ' ' "
    cQuery          += "                    AND SWB.WB_PREFIXO = SE2.E2_PREFIXO "
    cQuery          += "                    AND SWB.WB_NUMDUP  = SE2.E2_NUM "
    cQuery          += "                    AND SWB.WB_FORN    = SE2.E2_FORNECE "
    cQuery          += "                    AND SWB.WB_LOJA    = SE2.E2_LOJA "
    cQuery          += "                    AND ( SWB.WB_HAWB = '" + PadR(cPO, TamSX3("WB_HAWB")[1]) + "' "
    cQuery          += "                          OR SWB.WB_HAWB IN (" + cEmbPO + ") ) ) "
    cQuery          += "  ORDER BY SE2.E2_EMISSAO, SE2.E2_NUM "
    F15Pagar(@aRet, cQuery, "Câmbio")

    // A pagar - despesas (SWD) dos embarques do PO
    If FWAliasInDic("SWD") .And. SWD->(FieldPos("WD_CTRFIN1")) > 0 .And. SWD->(FieldPos("WD_PREFIXO")) > 0
        cQuery      := " SELECT SE2.R_E_C_N_O_ RECSE2, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA, SE2.E2_TIPO, "
        cQuery      += "        SE2.E2_EMISSAO, SE2.E2_VENCREA, SE2.E2_VALOR, SE2.E2_SALDO, SE2.E2_HIST "
        cQuery      += "   FROM " + RetSqlName("SE2") + " SE2 "
        cQuery      += "  WHERE SE2.E2_FILIAL = '" + xFilial("SE2") + "' "
        cQuery      += "    AND SE2.D_E_L_E_T_ = ' ' "
        cQuery      += "    AND EXISTS ( SELECT 1 FROM " + RetSqlName("SWD") + " SWD "
        cQuery      += "                  WHERE SWD.WD_FILIAL  = '" + xFilial("SWD") + "' "
        cQuery      += "                    AND SWD.D_E_L_E_T_ = ' ' "
        cQuery      += "                    AND SWD.WD_CTRFIN1 <> ' ' "
        cQuery      += "                    AND SWD.WD_PREFIXO = SE2.E2_PREFIXO "
        cQuery      += "                    AND SWD.WD_CTRFIN1 = SE2.E2_NUM "
        cQuery      += "                    AND SWD.WD_FORN    = SE2.E2_FORNECE "
        cQuery      += "                    AND SWD.WD_LOJA    = SE2.E2_LOJA "
        cQuery      += "                    AND SWD.WD_HAWB IN (" + cEmbPO + ") ) "
        cQuery      += "  ORDER BY SE2.E2_EMISSAO, SE2.E2_NUM "
        F15Pagar(@aRet, cQuery, "Despesa")
    EndIf

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F15Pagar
            Executa a query de títulos a pagar e acrescenta as linhas (sem
            repetir título já listado).
@type       Static Function
@author     Joni
@since      20/10/2026
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F15Pagar(aRet, cQuery, cOrigem)
    Local cAlias    := ""
    Local cSit      := ""
    Local bErro     := ErrorBlock({|oErr| Break(oErr)})

    Begin Sequence
        cAlias      := MPSysOpenQuery(ChangeQuery(cQuery))
        While (cAlias)->(!Eof())
            If AScan(aRet, {|x| x[F15_ALIAS] == "SE2" .And. x[F15_REC] == (cAlias)->RECSE2}) == 0
                If (cAlias)->E2_SALDO == 0
                    cSit := "Liquidado"
                ElseIf (cAlias)->E2_SALDO == (cAlias)->E2_VALOR
                    cSit := "Aberto"
                Else
                    cSit := "Parcial"
                EndIf
                aAdd(aRet, {"Pagar", cOrigem, (cAlias)->E2_PREFIXO, (cAlias)->E2_NUM, (cAlias)->E2_PARCELA, (cAlias)->E2_TIPO, ;
                            F15Dt((cAlias)->E2_EMISSAO), F15Dt((cAlias)->E2_VENCREA), (cAlias)->E2_VALOR, (cAlias)->E2_SALDO, cSit, ;
                            AllTrim((cAlias)->E2_HIST), "SE2", (cAlias)->RECSE2})
            EndIf
            (cAlias)->(DbSkip())
        EndDo
        (cAlias)->(DbCloseArea())
    Recover
        ConOut("[F0121915] falha ao ler títulos a pagar (" + cOrigem + ")")
        If !Empty(cAlias) .And. Select(cAlias) > 0
            (cAlias)->(DbCloseArea())
        EndIf
    End Sequence
    ErrorBlock(bErro)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F15Visual
            Visualiza o título da linha (SE1 ou SE2), só leitura.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F15Visual()
    Local nLin      := __oBrw:At()
    Local cAlias    := ""
    Local nRec      := 0

    Private cCadastro := "Financeiro PO"
    Private aRotina   := {{"Pesquisar", "AxPesqui", 0, 1}, {"Visualizar", "AxVisual", 0, 2}}   //AxVisual lê o aRotina

    If nLin < 1 .Or. nLin > Len(__aDad) .Or. __aDad[nLin][F15_REC] == 0
        FWAlertWarning("Selecione um título.", "Financeiro PO")
        Return Nil
    EndIf

    cAlias          := __aDad[nLin][F15_ALIAS]
    nRec            := __aDad[nLin][F15_REC]
    (cAlias)->(DbGoTo(nRec))
    AxVisual(cAlias, nRec, 2)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F15Rastro
            Rastro (P55) do título a receber da linha.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F15Rastro()
    Local nLin      := __oBrw:At()

    If nLin < 1 .Or. nLin > Len(__aDad) .Or. __aDad[nLin][F15_ALIAS] <> "SE1" .Or. __aDad[nLin][F15_REC] == 0
        FWAlertWarning("O rastro é dos títulos a receber: selecione uma linha 'Receber'.", "Financeiro PO")
        Return Nil
    EndIf

    U_F0121912("CONSULTA", __aDad[nLin][F15_REC])

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F15Dt
            Data da query (texto AAAAMMDD ou data, conforme a conversão do
            MPSysOpenQuery).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      xData, variant, valor lido
@return     date
/*/
//-------------------------------------------------------------------
Static Function F15Dt(xData)
Return IIf(ValType(xData) == "D", xData, SToD(xData))
