#include "totvs.ch"
#include "topconn.ch"

//-------------------------------------------------------------------
// EIC09-ID01219-Claim, Garantia e Reembolso (MIT041) - rastro P55
//-------------------------------------------------------------------
// Códigos do rastro. Desde 10/11/2026 (retorno da CAOA) o EIC09 grava como o Repatriamento
// (F0121603 operação 4): P55_OPERAC 4 = título a receber do Controle Fin Import (P56), chave
// ativa P55_RECE1 pelo U_F0121609. A ação do EIC09 fica no P55_DSCOPE. Os códigos antigos
// (2, 3 e 4 por ação) colidiam com Invoice Embarque (2) e Carta de Crédito (3).
#define F12_OPCLM   "4"
#define F12_OPGRT   "4"
#define F12_OPREE   "4"
#define F12_DSCLM   "Claim (EIC09)"
#define F12_DSGRT   "Garantia (EIC09)"
#define F12_DSREE   "Reembolso (EIC09)"
// P55_ACAO: IN Incluir, AL Alterar, EX Excluir, LQ Liquidar, ET Estornar.
#define F12_ACOES   "IN|AL|EX|LQ|ET"

Static __cUltErro := ""     // erro da última gravação que falhou (U_F0121912("ULTERRO"))

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121912
            EIC09-ID01219-Claim, Garantia e Reembolso (MIT041) - rastro P55.
            Gravador append-only no padrão do F0121603 (EIC01, que não muda):
            P55_ID = FWUUIDV4, usuário/data/hora, só grava campo que existe
            (FieldPos), P55 protegida por FWAliasInDic + ChkFile. Chamado dentro
            da transação de cada operação. Enquanto o dono da P55 (EIC01/EIC03)
            não cria os campos de título a receber, o resumo do título vai em
            P55_OBSERV; quando os campos existirem, o mesmo gravador os preenche.
            Não usa campos de SE2 (P55_FORN, P55_NUMSE2, P55_RECSE2...).

            Ações:
            GRAVA    cAcaoP55, nAcao, oTit, cDetalhe -> numérico: 1 gravou,
                     0 sem P55 no dicionário, -1 falha (quem chama desfaz a transação)
            CONSULTA nRecSE1                          -> mostra o rastro do título (só leitura)
            ULTERRO                                   -> texto do erro da última gravação que falhou

            oTit (JsonObject, ver U_F0121911("DADOSTIT")): FILIAL, PREFIXO, NUM,
            PARCELA, TIPO, CLIENTE, LOJA, MOEDA, HAWB, CHASSI, REFER, RECSE1, IDP56.

@type       User Function
@author     Joni
@since      20/10/2026
@version    12.1.2510
@param      cOper, character, "GRAVA" ou "CONSULTA"
@param      xPar1, variant, parâmetro 1
@param      xPar2, variant, parâmetro 2
@param      xPar3, variant, parâmetro 3
@param      xPar4, variant, parâmetro 4
@return     variant, conforme a ação
@history    20/10/2026; Joni; Criação (GAP EIC09 ID 219 - MIT041 Claim, Garantia e Reembolso).
@history    10/11/2026; Joni; Retorno da CAOA: o rastro grava pelo U_F0121609, como o Repatriamento
            (P55_OPERAC 4, chave P55_RECE1, P55_ATIVO controlado: a linha nova fica ativa e a anterior
            do título fica inativa), para aparecer no Monitor Financeiro Importação. A consulta do
            rastro procura pelo P55_RECE1.
/*/
//-------------------------------------------------------------------
User Function F0121912(cOper, xPar1, xPar2, xPar3, xPar4)
    Local xRet      := Nil
    Local aArea     := GetArea()

    Default cOper   := ""

    cOper           := Upper(AllTrim(cOper))

    Do Case
        Case cOper == "GRAVA"
            xRet := F12Grava(xPar1, xPar2, xPar3, xPar4)
        Case cOper == "CONSULTA"
            xRet := F12Consul(xPar1)
        Case cOper == "ULTERRO"
            xRet := __cUltErro
    EndCase

    RestArea(aArea)

Return xRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F12TemP55
            P55 existe no dicionário e está aberta?
@type       Static Function
@author     Joni
@since      20/10/2026
@return     logical, .T. se pode gravar/ler
/*/
//-------------------------------------------------------------------
Static Function F12TemP55()
    Local lRet      := .F.

    If FWAliasInDic("P55")
        lRet        := Select("P55") > 0 .Or. ChkFile("P55")
    EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F12Grava
            Grava uma linha de rastro na P55.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cAcaoP55, character, IN/AL/EX/LQ/ET
@param      nAcao, numeric, 1 Claim, 2 Garantia, 3 Reembolso
@param      oTit, object, JsonObject com os dados do título
@param      cDetalhe, character, complemento livre para o P55_OBSERV
@return     numeric, 1 gravou, 0 sem P55, -1 falha
/*/
//-------------------------------------------------------------------
Static Function F12Grava(cAcaoP55, nAcao, oTit, cDetalhe)
    Local bErro     := Nil
    Local cOperac   := ""
    Local cDscOpe   := ""
    Local cAcaoTxt  := ""
    Local cResumo   := ""
    Local nRet      := -1
    Local lIncluiu  := .F.
    Local aPares    := {}
    Local aGrv      := {}

    Default cAcaoP55 := ""
    Default nAcao    := 0
    Default cDetalhe := ""

    cAcaoP55        := Upper(AllTrim(cAcaoP55))
    cAcaoTxt        := F12TxtAc(cAcaoP55)

    Do Case
        Case nAcao == 1
            cOperac := F12_OPCLM
            cDscOpe := F12_DSCLM
        Case nAcao == 2
            cOperac := F12_OPGRT
            cDscOpe := F12_DSGRT
        Case nAcao == 3
            cOperac := F12_OPREE
            cDscOpe := F12_DSREE
    EndCase

    If Empty(cOperac) .Or. Empty(cAcaoTxt) .Or. !(ValType(oTit) $ "OJ")
        Return -1
    EndIf

    If !F12TemP55()
        Return 0
    EndIf

    // <ação>|<pref> <num> <parc> <tipo>|CLI <cli>/<loja>|CH:<chassi>|RF:<ref>
    cResumo         := AllTrim(U_F0121911("ACOES")[nAcao]) + "|" + ;
                       AllTrim(F12Str(oTit["PREFIXO"])) + " " + AllTrim(F12Str(oTit["NUM"])) + " " + ;
                       AllTrim(F12Str(oTit["PARCELA"])) + " " + AllTrim(F12Str(oTit["TIPO"])) + "|" + ;
                       "CLI " + AllTrim(F12Str(oTit["CLIENTE"])) + "/" + AllTrim(F12Str(oTit["LOJA"])) + "|" + ;
                       "CH:" + AllTrim(F12Str(oTit["CHASSI"])) + "|" + ;
                       "RF:" + AllTrim(F12Str(oTit["REFER"]))
    If !Empty(cDetalhe)
        cResumo     += "|" + AllTrim(cDetalhe)
    EndIf

    __cUltErro      := ""

    //Como o Repatriamento (F0121603 operação 4): grava pelo U_F0121609, que controla o P55_ATIVO
    //pela chave P55_RECE1 (a linha nova fica ativa e a anterior do mesmo título fica inativa)
    If F12Ativo(oTit)
        aPares      := {}
        F12Par(@aPares, "P55_OPERAC", cOperac)
        F12Par(@aPares, "P55_DSCOPE", cDscOpe)
        F12Par(@aPares, "P55_ACAO"  , cAcaoP55)
        F12Par(@aPares, "P55_DSCACA", cAcaoTxt)
        F12Par(@aPares, "P55_FILORI", F12Str(oTit["FILIAL"]))
        F12Par(@aPares, "P55_W6HAWB", F12Str(oTit["HAWB"]))
        F12Par(@aPares, "P55_MOEDA" , F12Str(oTit["MOEDA"]))
        F12Par(@aPares, "P55_NUMSE2", F12Str(oTit["NUM"]))
        F12Par(@aPares, "P55_TIPSE2", F12Str(oTit["TIPO"]))
        F12Par(@aPares, "P55_OBSERV", cResumo)
        F12Par(@aPares, "P55_RECE1" , oTit["RECSE1"])
        aGrv        := U_F0121609(aPares, .F., 0)
        If aGrv[1]
            nRet    := 1
        Else
            __cUltErro := aGrv[3]
            ConOut("[F0121912] " + DToC(Date()) + " " + Time() + " falha ao gravar a P55: " + __cUltErro)
        EndIf
        Return nRet
    EndIf

    bErro           := ErrorBlock({|oErr| __cUltErro := oErr:Description, Break(oErr)})
    Begin Sequence
        RecLock("P55", .T.)
        lIncluiu    := .T.
        F12Put("P55_FILIAL", xFilial("P55"))
        F12Put("P55_ID"    , FWUUIDV4())
        F12Put("P55_CODUSR", RetCodUsr())
        F12Put("P55_NOMUSR", UsrRetName(RetCodUsr()))
        F12Put("P55_DATA"  , Date())
        F12Put("P55_HORA"  , Time())
        F12Put("P55_OPERAC", cOperac)
        F12Put("P55_DSCOPE", cDscOpe)
        F12Put("P55_ACAO"  , cAcaoP55)
        F12Put("P55_DSCACA", cAcaoTxt)
        F12Put("P55_FILORI", F12Str(oTit["FILIAL"]))
        F12Put("P55_W6HAWB", F12Str(oTit["HAWB"]))
        F12Put("P55_MOEDA" , F12Str(oTit["MOEDA"]))
        F12Put("P55_OBSERV", cResumo)
        // Campos propostos ao dono da P55 (guia D9): gravados só se existirem.
        F12Put("P55_IDP56" , F12Str(oTit["IDP56"]))
        F12Put("P55_RECSE1", oTit["RECSE1"])
        F12Put("P55_PRESE1", F12Str(oTit["PREFIXO"]))
        F12Put("P55_NUMSE1", F12Str(oTit["NUM"]))
        F12Put("P55_PARSE1", F12Str(oTit["PARCELA"]))
        F12Put("P55_TIPSE1", F12Str(oTit["TIPO"]))
        F12Put("P55_CLIENT", F12Str(oTit["CLIENTE"]))
        F12Put("P55_LOJCLI", F12Str(oTit["LOJA"]))
        F12Put("P55_CHASSI", F12Str(oTit["CHASSI"]))
        F12Put("P55_NUMREF", F12Str(oTit["REFER"]))
        P55->(MsUnlock())
        nRet        := 1
    Recover
        nRet        := -1
        ConOut("[F0121912] " + DToC(Date()) + " " + Time() + " falha ao gravar a P55: " + __cUltErro)
        If lIncluiu     // não deixa linha pela metade (quem chama pode estar fora de transação)
            P55->(DbDelete())
            P55->(MsUnlock())
        EndIf
    End Sequence
    ErrorBlock(bErro)

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F12Ativo
            Grava pelo U_F0121609 (controle do P55_ATIVO)? Precisa do gravador
            do EIC03, dos campos P55_RECE1 e P55_ATIVO e do RecNo do título.
@type       Static Function
@author     Joni
@since      10/11/2026
@param      oTit, object, JsonObject com os dados do título
@return     logical, .T. se grava com controle de linha ativa
/*/
//-------------------------------------------------------------------
Static Function F12Ativo(oTit)
Return FindFunction("U_F0121609") .And. P55->(FieldPos("P55_RECE1")) > 0 .And. P55->(FieldPos("P55_ATIVO")) > 0 .And. ;
       ValType(oTit["RECSE1"]) == "N" .And. oTit["RECSE1"] > 0

//-------------------------------------------------------------------
/*/{Protheus.doc} F12Par
            Acrescenta o par {campo, valor} para o U_F0121609 só se o campo
            existir, com o valor no tipo e no tamanho do campo (o U_F0121609
            grava sem converter).
@type       Static Function
@author     Joni
@since      10/11/2026
@param      aPares, array, pares (por referência)
@param      cCampo, character, nome do campo
@param      xValor, variant, valor
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F12Par(aPares, cCampo, xValor)
    Local nPos      := P55->(FieldPos(cCampo))
    Local cTipo     := ""

    If nPos > 0 .And. xValor <> Nil
        cTipo       := ValType(P55->(FieldGet(nPos)))
        If cTipo == "C" .And. ValType(xValor) <> "C"
            xValor  := cValToChar(xValor)
        ElseIf cTipo == "N" .And. ValType(xValor) == "C"
            xValor  := Val(xValor)
        EndIf
        If cTipo == "C" .And. TamSX3(cCampo)[3] <> "M"
            xValor  := Left(xValor, Len(P55->(FieldGet(nPos))))
        EndIf
        If cTipo == ValType(xValor) .Or. TamSX3(cCampo)[3] == "M"
            aAdd(aPares, {cCampo, xValor})
        EndIf
    EndIf

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F12Str
            Converte Nil em texto vazio.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      xValor, variant, valor
@return     character, texto
/*/
//-------------------------------------------------------------------
Static Function F12Str(xValor)
    Local cRet      := ""

    If ValType(xValor) == "C"
        cRet        := xValor
    ElseIf ValType(xValor) == "N"
        cRet        := cValToChar(xValor)
    EndIf

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F12TxtAc
            Descrição da ação do rastro (P55_DSCACA).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cAcaoP55, character, código
@return     character, descrição (vazio = código inválido)
/*/
//-------------------------------------------------------------------
Static Function F12TxtAc(cAcaoP55)
    Local cTxt      := ""

    Do Case
        Case cAcaoP55 == "IN"
            cTxt    := "Incluir"
        Case cAcaoP55 == "AL"
            cTxt    := "Alterar"
        Case cAcaoP55 == "EX"
            cTxt    := "Excluir"
        Case cAcaoP55 == "LQ"
            cTxt    := "Liquidar"
        Case cAcaoP55 == "ET"
            cTxt    := "Estornar liquidação"
    EndCase

Return cTxt

//-------------------------------------------------------------------
/*/{Protheus.doc} F12Put
            Grava campo da P55 travada só se ele existir, ajustando o tipo e o
            tamanho ao do campo.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cCampo, character, nome do campo
@param      xValor, variant, valor
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F12Put(cCampo, xValor)
    Local nPos      := P55->(FieldPos(cCampo))
    Local cTipo     := ""

    If nPos > 0 .And. xValor <> Nil
        cTipo       := ValType(P55->(FieldGet(nPos)))
        If cTipo == "C" .And. ValType(xValor) <> "C"
            xValor  := cValToChar(xValor)
        ElseIf cTipo == "N" .And. ValType(xValor) == "C"
            xValor  := Val(xValor)
        EndIf
        If cTipo == "C" .And. TamSX3(cCampo)[3] <> "M"
            xValor  := Left(xValor, Len(P55->(FieldGet(nPos))))
        EndIf
        If cTipo == ValType(xValor) .Or. TamSX3(cCampo)[3] == "M"
            P55->(FieldPut(nPos, xValor))
        EndIf
    EndIf

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F12Consul
            Mostra o rastro (P55) de um título a receber do EIC09, só leitura.
            Procura pelos campos novos (P55_NUMSE1...) quando existirem e, antes
            deles, pela chave do título no P55_OBSERV.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nRecSE1, numeric, RecNo do título
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F12Consul(nRecSE1)
    Local cAlias    := ""
    Local cQuery    := ""
    Local cChave    := ""
    Local cTexto    := ""
    Local cLinha    := ""
    Local nQtd      := 0
    Local oDlg      := Nil
    Local oFont     := Nil
    Local oMemo     := Nil

    Default nRecSE1 := 0

    If !F12TemP55()
        FWAlertWarning("A tabela de rastro (P55) não existe neste ambiente.", "Rastro")
        Return Nil
    EndIf

    SE1->(DbGoTo(nRecSE1))
    If nRecSE1 == 0 .Or. SE1->(Eof())
        FWAlertWarning("Título não localizado.", "Rastro")
        Return Nil
    EndIf

    cChave          := AllTrim(SE1->E1_PREFIXO) + " " + AllTrim(SE1->E1_NUM) + " " + AllTrim(SE1->E1_PARCELA) + " " + ;
                       AllTrim(SE1->E1_TIPO) + "|"

    cQuery          := " SELECT P55.R_E_C_N_O_ RECP55 FROM " + RetSqlName("P55") + " P55 "
    cQuery          += " WHERE P55.P55_FILIAL = '" + xFilial("P55") + "' "
    If P55->(FieldPos("P55_RECE1")) > 0
        //Desde 10/11/2026: o rastro do título é achado pelo RecNo (P55_RECE1), como no Repatriamento
        cQuery      += "   AND P55.P55_RECE1 = " + cValToChar(nRecSE1) + " "
    ElseIf P55->(FieldPos("P55_NUMSE1")) > 0
        cQuery      += "   AND ( P55.P55_NUMSE1 = '" + SE1->E1_NUM + "' AND P55.P55_PRESE1 = '" + SE1->E1_PREFIXO + "' "
        cQuery      += "         OR P55.P55_OBSERV LIKE '%|" + cChave + "%' ) "
    Else
        cQuery      += "   AND P55.P55_OBSERV LIKE '%|" + cChave + "%' "
    EndIf
    cQuery          += "   AND P55.D_E_L_E_T_ = ' ' "
    cQuery          += " ORDER BY P55.P55_DATA, P55.P55_HORA "
    cAlias          := MPSysOpenQuery(ChangeQuery(cQuery))

    cTexto          := "Rastro do título " + StrTran(cChave, "|", "") + "- cliente " + AllTrim(SE1->E1_CLIENTE) + "/" + AllTrim(SE1->E1_LOJA) + CRLF + CRLF
    // Colunas de largura fixa (Courier New); a observação vai na linha de baixo, recuada (D-03 do teste 21/10)
    cTexto          += PadR("Data", 11) + PadR("Hora", 9) + PadR("Usuário", 25) + PadR("Operação", 19) + "Ação" + CRLF
    cTexto          += Space(4) + "Observação" + CRLF
    cTexto          += Replicate("-", 92) + CRLF

    While (cAlias)->(!Eof())
        P55->(DbGoTo((cAlias)->RECP55))
        nQtd++
        cLinha      := PadR(DToC(P55->P55_DATA), 11) + PadR(AllTrim(P55->P55_HORA), 9) + ;
                       PadR(Left(AllTrim(P55->P55_CODUSR) + "-" + AllTrim(P55->P55_NOMUSR), 24), 25) + ;
                       PadR(Left(AllTrim(P55->P55_DSCOPE), 18), 19) + AllTrim(P55->P55_ACAO) + "-" + AllTrim(P55->P55_DSCACA) + CRLF + ;
                       F12Quebra(AllTrim(P55->P55_OBSERV), 88, Space(4))
        cTexto      += cLinha + CRLF
        (cAlias)->(DbSkip())
    EndDo
    (cAlias)->(DbCloseArea())

    If nQtd == 0
        cTexto      += "(nenhum registro de rastro para este título)" + CRLF
    EndIf

    oFont           := TFont():New("Courier New",, -12)

    Define MsDialog oDlg Title "Rastro do título (P55)" From 0, 0 To 420, 900 Pixel

        @ 5, 5 Get oMemo Var cTexto Memo Size 440, 180 Of oDlg Pixel
        oMemo:oFont     := oFont
        oMemo:lReadOnly := .T.

        Define SButton From 190, 415 Type 2 Action oDlg:End() Enable Of oDlg Pixel

    Activate MsDialog oDlg Center

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F12Quebra
            Quebra um texto longo em linhas de até nTam posições, cada uma com o
            recuo informado (observação do rastro sem desmontar a tabela).
@type       Static Function
@author     Joni
@since      21/10/2026
@param      cTexto, character, texto
@param      nTam, numeric, posições por linha
@param      cRecuo, character, recuo de cada linha
@return     character, linhas separadas por CRLF
/*/
//-------------------------------------------------------------------
Static Function F12Quebra(cTexto, nTam, cRecuo)
    Local aLin      := {}
    Local cRet      := ""
    Local nI        := 0

    If Empty(cTexto)
        Return cRecuo + "-"
    EndIf

    While Len(cTexto) > nTam
        aAdd(aLin, cRecuo + Left(cTexto, nTam))
        cTexto      := SubStr(cTexto, nTam + 1)
    EndDo
    aAdd(aLin, cRecuo + cTexto)

    For nI := 1 To Len(aLin)
        cRet        += IIf(nI > 1, CRLF, "") + aLin[nI]
    Next nI

Return cRet
