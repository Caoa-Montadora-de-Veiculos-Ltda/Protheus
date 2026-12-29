#include "totvs.ch"
#include "topconn.ch"

//-------------------------------------------------------------------
// EIC09-ID01219-Claim, Garantia e Reembolso (MIT041) - biblioteca
//-------------------------------------------------------------------
// Texto gravado em P56_ACAO (PREMISSA (c) - a confirmar). A ordem é o
// índice da ação usado em todo o EIC09: 1 Claim, 2 Garantia, 3 Reembolso.
#define F11_ACAO1   "Claim"
#define F11_ACAO2   "Garantia"
#define F11_ACAO3   "Reembolso"
// Parâmetros (PREMISSA (a) - a confirmar). Só esta biblioteca lê os quatro:
// 191 = prefixo; 192/193/194 = "natureza|tipo" de Claim/Garantia/Reembolso.
#define F11_PARPRE  "FS_C012191"
#define F11_PARCLM  "FS_C012192"
#define F11_PARGRT  "FS_C012193"
#define F11_PARREE  "FS_C012194"
#define F11_SEPPAR  "|"
// Origem gravada no título (E1_ORIGEM); a trava do SIGAFIN olha este valor.
#define F11_ORIGEM  "F0121910"
// Histórico do título: 40 posições pela MIT (corta só a parte variável).
#define F11_HISTMAX 40
#define F11_PARCELA "01"
// Consultas F3 da nova versão do dicionário (sem elas, vale o X3_F3).
#define F11_XBW6    "F219W6"
#define F11_XBA1    "F219A1"
#define F11_XBW2    "F219W2"
// Tipos de cliente aceitos como importador (A1_TIPCLI): 1 Importador, 4 Todos.
#define F11_TIPCLI  "14"

// Cache do filtro da consulta F219W2: POs do último embarque consultado (a consulta avalia o filtro
// registro a registro; a SW7 é lida uma vez por embarque).
Static __cW2Hawb    := Nil
Static __aW2POs     := {}

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121911
            EIC09-ID01219-Claim, Garantia e Reembolso (MIT041) - biblioteca.
            Ponto único das regras do EIC09: parâmetros por ação, campos e
            obrigatórios por ação, validações, histórico, filtros de consulta,
            motor do título (FINA040/FINA070 automáticos) e trava do SIGAFIN.
            Uma só User Function (despacho por ação), para não colidir nos 8
            caracteres úteis de U_ em fonte .prw.

            Ações (cAcao):
            ACOES                              -> {"Claim","Garantia","Reembolso"}
            ACAOIDX   cTexto                   -> numérico: 1, 2, 3 (0 = não é do EIC09)
            PARAM     nAcao                    -> {lOk, cPref, cNatu, cTipo, cXTps, cMsg, cSol}
            PREFIXO                            -> prefixo do FS_C012191 (sem validar)
            CAMPOS    nAcao                    -> {{cCampo, cGrupo, cRotulo}, ...} na ordem da tela
            OBRIG     nAcao                    -> {cCampo, ...} obrigatórios da ação
            CPOOBS    nAcao                    -> campo de observação da ação
            VLDPO     cPO, lHelp               -> lógico: PO existe
            VLDW6     cHawb, cPO, nAcao, lHelp -> {lOk, cPOAuto, nRecW6, cMsg}
            VLDCLI    cCli, cLoja, lHelp       -> lógico: importador tipo 1 ou 4, loja não bloqueada
            VLDPOM    cPO, cHawb               -> {lOk, cMsg, cSol}: PO existe e é do embarque (sem Help)
            VLDCOD    cCli                     -> {lOk, cMsg, cSol}: código existe em alguma loja (sem Help)
            VLDCLIM   cCli, cLoja              -> {lOk, cMsg, cSol}: o mesmo do VLDCLI, sem Help
            FILW2                              -> lógico: SW2 posicionado é PO do embarque da tela (consulta F219W2)
            HIST      nAcao, cHawb, cChassi, cRefer, cNF, cSerie, cNrClaim -> histórico do título
            VLDINV    cInvoice                 -> {lOk, cMsg, cSol}: invoice existe na SW9 (sem Help)
            TEMSXB    cConsulta                -> lógico: consulta existe no SXB
            XB        cTipo ("W6","A1","W2")   -> nome da consulta F3 do EIC09
            FILW6                              -> lógico: SW6 posicionado vale para a tela
            FILA1                              -> lógico: SA1 posicionado é importador
            TITINC    oTit (JsonObject)        -> {lOk, cMsg, nRecSE1}
            TITALT    nRecSE1, dVenc, dVencRea, cRef, oCtb -> {lOk, cMsg} (cRef: E1_XREFER; Nil = não mexe;
                      oCtb: JsonObject CONTAB/CCUSTO/CLVL/ITEMCT da P56; Nil = não mexe)
            TITEXC    nRecSE1                  -> {lOk, cMsg}
            BAIXA     nRecSE1, oBx (JsonObject), nRecP56 -> {lOk, cMsg}
            ESTBX     nRecSE1, nRecP56         -> {lOk, cMsg}
            VLRBX     nRecSE1, nRecP56         -> {nTaxa, nValorR$} da liquidação do título (chamado 001055)
            P56TIT    nRecSE1                  -> RecNo da P56 do título (0 = sem P56)
            DADOSTIT  nRecSE1, nRecP56         -> JsonObject com os dados do título para o rastro
            EMEIC09                            -> lógico: rotina automática chamada pelo EIC09
            TRAVA     cOperacao, cHelpId       -> lógico: .F. = título do EIC09 fora do EIC09
            ORIGEM                             -> origem gravada no título (E1_ORIGEM)

@type       User Function
@author     Joni
@since      20/10/2026
@version    12.1.2510
@param      cAcao, character, ação (ver lista acima)
@param      xPar1, variant, parâmetro 1 da ação
@param      xPar2, variant, parâmetro 2 da ação
@param      xPar3, variant, parâmetro 3 da ação
@param      xPar4, variant, parâmetro 4 da ação
@param      xPar5, variant, parâmetro 5 da ação
@return     variant, conforme a ação
@history    20/10/2026; Joni; Criação (GAP EIC09 ID 219 - MIT041 Claim, Garantia e Reembolso).
@history    11/11/2026; Joni; Retorno da CAOA (Alexandre): tela com HAWB antes do PO/PI, sem Desconto e com a
            Referência (P56_E1XREF) em Dados Gerais; validações sem Help (VLDPOM, VLDCOD, VLDCLIM) para o MVC
            mostrar uma mensagem só; importador valida só o código e a loja valida o bloqueio (A1_MSBLQL);
            embarque com vários POs não é mais recusado (o PO é escolhido depois, na consulta F219W2 filtrada
            pelo embarque - FILW2); alteração leva a Referência ao título (E1_XREFER); liquidação em lote e
            estorno não apagam a Referência; título da rotina "Claim, Garantia e Reembolso".
@history    17/11/2026; Joni; PRJ (Erika): liquidação do Claim com contabilização on-line caía com
            "variable does not exist CVALTX01 on DETPROVA". Baixa e estorno (FINA070 automático) passam a
            rodar com FunName "FINA070" (F11Fina070), para o FINVARCTB criar as variáveis contábeis dos
            lançamentos padrão (inclusive as dos valores acessórios, como cValTx01) como na baixa manual.
@history    25/11/2026; Joni; Chamado 001010 (Alexandre): tela do Claim com a estrutura do Reembolso (Chassis,
            Referência; embarque e PO/PI não obrigatórios) e Claim Number (P56_NRCLAI) obrigatório; Série da NF
            do Reembolso (P56_REESER); Invoice (P56_INVOIC) nas três ações, não obrigatória, validada só pela
            existência na SW9 (VLDINV); históricos C|Nr:<claim>|US:, G|RF:<referência>|US: e
            R|NF:<nf>/<série>|US:, com o tamanho do histórico do título e da P56 (80 na CAOA; antes 40).
@history    09/12/2026; Joni; Chamado 001055 (Érika): VLRBX devolve a taxa e o valor em R$ da liquidação do
            título, para as telas de estorno (Claim/Reembolso e lote) mostrarem a conversão para reais.
@history    18/12/2026; Joni; Chamado 001081 (Alexandre): o título (FINA040 automático) leva os campos contábeis
            do lançamento: E1_CREDIT = P56_CONTAB, E1_CCUSTO = P56_CCUSTO, E1_CLVL = P56_CLVL e
            E1_ITEMCTA = P56_ITEMCT (campo novo), na inclusão e, quando mudam, na alteração; Item Contábil na tela.
/*/
//-------------------------------------------------------------------
User Function F0121911(cAcao, xPar1, xPar2, xPar3, xPar4, xPar5, xPar6, xPar7)
    Local xRet      := Nil
    Local aArea     := GetArea()

    Default cAcao   := ""

    cAcao           := Upper(AllTrim(cAcao))

    Do Case
        Case cAcao == "ACOES"
            xRet := {F11_ACAO1, F11_ACAO2, F11_ACAO3}
        Case cAcao == "ACAOIDX"
            xRet := F11AcaoIdx(xPar1)
        Case cAcao == "PARAM"
            xRet := F11Param(xPar1)
        Case cAcao == "PREFIXO"
            xRet := AllTrim(SuperGetMV(F11_PARPRE, .F., ""))
        Case cAcao == "CAMPOS"
            xRet := F11Campos(xPar1)
        Case cAcao == "OBRIG"
            xRet := F11Obrig(xPar1)
        Case cAcao == "CPOOBS"
            xRet := F11CpoObs(xPar1)
        Case cAcao == "VLDPO"
            xRet := F11VldPO(xPar1, xPar2)
        Case cAcao == "VLDW6"
            xRet := F11VldW6(xPar1, xPar2, xPar3, xPar4)
        Case cAcao == "VLDCLI"
            xRet := F11VldCli(xPar1, xPar2, xPar3)
        Case cAcao == "VLDPOM"
            xRet := F11VldPOM(xPar1, xPar2)
        Case cAcao == "VLDCOD"
            xRet := F11VldCod(xPar1)
        Case cAcao == "VLDCLIM"
            xRet := F11CliMsg(xPar1, xPar2)
        Case cAcao == "FILW2"
            xRet := F11FilW2()
        Case cAcao == "HIST"
            xRet := F11Hist(xPar1, xPar2, xPar3, xPar4, xPar5, xPar6, xPar7)
        Case cAcao == "VLDINV"
            xRet := F11VldInv(xPar1)
        Case cAcao == "TEMSXB"
            xRet := F11TemSXB(xPar1)
        Case cAcao == "XB"
            xRet := F11XB(xPar1)
        Case cAcao == "FILW6"
            xRet := F11FilW6()
        Case cAcao == "FILA1"
            xRet := F11FilA1()
        Case cAcao == "TITINC"
            xRet := F11TitInc(xPar1)
        Case cAcao == "TITALT"
            xRet := F11TitAlt(xPar1, xPar2, xPar3, xPar4, xPar5)
        Case cAcao == "TITEXC"
            xRet := F11TitExc(xPar1)
        Case cAcao == "BAIXA"
            xRet := F11Baixa(xPar1, xPar2, xPar3)
        Case cAcao == "ESTBX"
            xRet := F11EstBx(xPar1, xPar2)
        Case cAcao == "VLRBX"
            xRet := F11VlrBx(xPar1, xPar2)
        Case cAcao == "P56TIT"
            xRet := F11P56Tit(xPar1)
        Case cAcao == "DADOSTIT"
            xRet := F11DadTit(xPar1, xPar2)
        Case cAcao == "EMEIC09"
            xRet := F11EmEIC09()
        Case cAcao == "TRAVA"
            xRet := F11Trava(xPar1, xPar2)
        Case cAcao == "ORIGEM"
            xRet := F11_ORIGEM
        Otherwise
            xRet := Nil
    EndCase

    RestArea(aArea)

Return xRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11AcaoIdx
            Índice da ação pelo texto gravado em P56_ACAO.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cTexto, character, conteúdo do P56_ACAO
@return     numeric, 1 Claim, 2 Garantia, 3 Reembolso, 0 = não é do EIC09
/*/
//-------------------------------------------------------------------
Static Function F11AcaoIdx(cTexto)
    Local nRet      := 0
    Local cAux      := ""

    Default cTexto  := ""

    cAux            := Upper(AllTrim(cTexto))

    Do Case
        Case cAux == Upper(F11_ACAO1)
            nRet    := 1
        Case cAux == Upper(F11_ACAO2)
            nRet    := 2
        Case cAux == Upper(F11_ACAO3)
            nRet    := 3
    EndCase

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11Param
            Lê e valida os parâmetros da ação: prefixo (FS_C012191) e
            "natureza|tipo" (FS_C012192/193/194). Tipo precisa existir na SX5
            tabela 05; natureza na SED com Tipo Doc CAOA (ED_XTIPO) preenchido,
            mesma exigência do ValidaOK do Repatriamento (F0121801).
            Não há valor padrão para natureza e tipo: parâmetro vazio ou
            inválido devolve lOk = .F. com a mensagem para o Help.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nAcao, numeric, 1 Claim, 2 Garantia, 3 Reembolso
@return     array, {lOk, cPrefixo, cNatureza, cTipo, cTipoCAOA, cMsg, cSolucao}
/*/
//-------------------------------------------------------------------
Static Function F11Param(nAcao)
    Local aRet      := {.F., "", "", "", "", "", ""}
    Local aAreaSX5  := {}
    Local aAreaSED  := {}
    Local aTok      := {}
    Local cPar      := ""
    Local cConteudo := ""
    Local cPref     := ""
    Local cNatu     := ""
    Local cTipo     := ""
    Local cXTps     := ""
    Local cMsg      := ""
    Local cSol      := ""

    Default nAcao   := 0

    Do Case
        Case nAcao == 1
            cPar    := F11_PARCLM
        Case nAcao == 2
            cPar    := F11_PARGRT
        Case nAcao == 3
            cPar    := F11_PARREE
    EndCase

    If Empty(cPar)
        cMsg        := "Ação do EIC09 não informada."
        cSol        := "Escolha Claim, Garantia ou Reembolso."
    Else
        cPref       := AllTrim(SuperGetMV(F11_PARPRE, .F., ""))
        cConteudo   := AllTrim(SuperGetMV(cPar, .F., ""))
        aTok        := StrTokArr2(cConteudo, F11_SEPPAR, .T.)

        If Len(aTok) >= 1
            cNatu   := AllTrim(aTok[1])
        EndIf
        If Len(aTok) >= 2
            cTipo   := AllTrim(aTok[2])
        EndIf

        If Empty(cPref)
            cMsg    := "Parâmetro " + F11_PARPRE + " (prefixo do título) vazio ou inexistente."
            cSol    := "Peça ao administrador para informar o prefixo (ex.: EIC) no " + F11_PARPRE + "."
        ElseIf Empty(cNatu) .Or. Empty(cTipo)
            cMsg    := "Parâmetro " + cPar + " (" + F11AcaoTxt(nAcao) + ") sem natureza e tipo."
            cSol    := "Peça ao administrador para informar 'natureza|tipo' no " + cPar + " (ex.: 10103|BOL)."
        Else
            aAreaSX5 := SX5->(GetArea())
            SX5->(DbSetOrder(1)) // X5_FILIAL+X5_TABELA+X5_CHAVE
            If !SX5->(MsSeek(xFilial("SX5") + "05" + PadR(cTipo, Len(SX5->X5_CHAVE))))
                cMsg := "Tipo '" + cTipo + "' do parâmetro " + cPar + " não existe na tabela 05 (tipos de título)."
                cSol := "Corrija o tipo no " + cPar + " (formato 'natureza|tipo')."
            EndIf
            RestArea(aAreaSX5)

            If Empty(cMsg)
                aAreaSED := SED->(GetArea())
                SED->(DbSetOrder(1)) // ED_FILIAL+ED_CODIGO
                If !SED->(MsSeek(xFilial("SED") + PadR(cNatu, TamSX3("ED_CODIGO")[1])))
                    cMsg := "Natureza '" + cNatu + "' do parâmetro " + cPar + " não existe."
                    cSol := "Corrija a natureza no " + cPar + " (formato 'natureza|tipo')."
                ElseIf SED->(FieldPos("ED_XTIPO")) == 0
                    cMsg := "Campo ED_XTIPO (Tipo Doc CAOA) não existe no dicionário."
                    cSol := "O campo é exigido para o título (E1_XTPSAP). Peça ao administrador do dicionário."
                ElseIf Empty(SED->ED_XTIPO)
                    cMsg := "A natureza '" + cNatu + "' (" + cPar + ") não tem Tipo Doc. CAOA (ED_XTIPO)."
                    cSol := "Informe o Tipo Doc. CAOA na natureza ou use outra natureza no " + cPar + "."
                Else
                    cXTps := SED->ED_XTIPO
                EndIf
                RestArea(aAreaSED)
            EndIf
        EndIf
    EndIf

    aRet            := {Empty(cMsg), cPref, cNatu, cTipo, cXTps, cMsg, cSol}

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11AcaoTxt
            Texto da ação pelo índice.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nAcao, numeric, 1, 2 ou 3
@return     character, texto da ação
/*/
//-------------------------------------------------------------------
Static Function F11AcaoTxt(nAcao)
    Local cRet      := ""

    Do Case
        Case nAcao == 1
            cRet    := F11_ACAO1
        Case nAcao == 2
            cRet    := F11_ACAO2
        Case nAcao == 3
            cRet    := F11_ACAO3
    EndCase

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11Campos
            Campos da tela por ação, na ordem da Prévia, com o grupo da View:
            GRUPO01 Dados Gerais (cadastro, com P56_REFERE e, só leitura, P56_E1NUM -
            chamado 001084), GRUPO03 Dados do Título (preenchidos pelo sistema, fora
            da tela) e GRUPO02 Liquidação (só leitura).
            O 3º elemento é o rótulo da Prévia (o do pacote 000127 é outro: "Tp. Prc.
            Rcb", "P.Importacao", "Cod. Import."...); vale só na tela do EIC09.
            Nunca na tela: P56_ID, P56_OBSINC, compensação, auditoria,
            P56_STATUS/P56_DESSTA, P56_W6RECN (P56_VLCRUZ entrou no chamado 001061).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nAcao, numeric, 1 Claim, 2 Garantia, 3 Reembolso
@return     array, {{cCampo, cGrupo, cRotulo}, ...}
/*/
//-------------------------------------------------------------------
Static Function F11Campos(nAcao)
    Local aRet      := {}

    Default nAcao   := 0

    aAdd(aRet, {"P56_ACAO"   , "GRUPO01", "Ação"})
    //HAWB antes do PO/PI: o PO é escolhido entre os do embarque (retorno da CAOA, 11/11/2026)
    aAdd(aRet, {"P56_W6HAWB" , "GRUPO01", "HAWB (embarque)"})
    aAdd(aRet, {"P56_PO_NUM" , "GRUPO01", "PO/PI"})
    //Chamado 001010: o Claim usa a mesma estrutura do Reembolso (Chassis e Referência nas três ações); cada ação
    //mostra só o seu documento: Claim Number no Claim, NF e Série no Reembolso (a Garantia não tem)
    aAdd(aRet, {"P56_CHASSI" , "GRUPO01", "Chassis"})
    aAdd(aRet, {"P56_REFERE" , "GRUPO01", "Referência"})
    If nAcao == 1
        aAdd(aRet, {"P56_NRCLAI" , "GRUPO01", "Claim Number"})
    EndIf
    If nAcao == 3
        aAdd(aRet, {"P56_REEMBO" , "GRUPO01", "NF Reembolso"})
        aAdd(aRet, {"P56_REESER" , "GRUPO01", "Série NF"})
    EndIf
    aAdd(aRet, {"P56_INVOIC" , "GRUPO01", "Invoice"})
    //Referência do título (E1_XREFER), como no Repatriamento: digitável na inclusão e na alteração (11/11/2026).
    //A tela já tem a "Referência" da MIT (P56_REFERE): o rótulo diferencia
    aAdd(aRet, {"P56_E1XREF" , "GRUPO01", "Referência Título"})
    //Chamado 001084: Título (P56_E1NUM) na tela, só visualização, logo após a Referência Título (o número é gravado pelo F0121910 depois do FINA040)
    aAdd(aRet, {"P56_E1NUM"  , "GRUPO01", "Título"})
    aAdd(aRet, {"P56_E1EMIS" , "GRUPO01", "Emissão"})
    aAdd(aRet, {"P56_E1VENC" , "GRUPO01", "Vencto"})
    aAdd(aRet, {"P56_E1VREA" , "GRUPO01", "Vencto Real"})
    aAdd(aRet, {"P56_E1MOED" , "GRUPO01", "Moeda"})
    aAdd(aRet, {"P56_DESMOE" , "GRUPO01", "Desc. Moeda"})
    aAdd(aRet, {"P56_E1TXIN" , "GRUPO01", "Taxa Moeda"})
    aAdd(aRet, {"P56_E1VALO" , "GRUPO01", "Valor"})
    //Chamado 001061: Valor em R$ (calculado, só leitura), Centro de Custo, Conta Contábil e Centro de Lucro (depois do UPD)
    aAdd(aRet, {"P56_VLCRUZ" , "GRUPO01", "Valor em R$"})
    If !Empty(GetSX3Cache("P56_CCUSTO", "X3_TIPO"))
        aAdd(aRet, {"P56_CCUSTO" , "GRUPO01", "Centro de Custo"})
    EndIf
    If !Empty(GetSX3Cache("P56_CONTAB", "X3_TIPO"))
        aAdd(aRet, {"P56_CONTAB" , "GRUPO01", "Conta Contábil"})
    EndIf
    If !Empty(GetSX3Cache("P56_CLVL", "X3_TIPO"))
        aAdd(aRet, {"P56_CLVL"   , "GRUPO01", "Centro de Lucro"})
    EndIf
    //Chamado 001081: Item Contábil (P56_ITEMCT, UPD do projeto 000127 de 18/12/2026) vai ao E1_ITEMCTA do título
    If !Empty(GetSX3Cache("P56_ITEMCT", "X3_TIPO"))
        aAdd(aRet, {"P56_ITEMCT" , "GRUPO01", "Item Contábil"})
    EndIf
    //Sem Desconto (P56_E1DESC) na tela desde 11/11/2026 (retorno da CAOA)
    aAdd(aRet, {"P56_E1CLIE" , "GRUPO01", "Importador"})
    aAdd(aRet, {"P56_E1LOJA" , "GRUPO01", "Loja"})
    aAdd(aRet, {"P56_NOMCLI" , "GRUPO01", "Nome Importador"})
    aAdd(aRet, {"P56_E1HIST" , "GRUPO01", "Histórico"})
    If !Empty(F11CpoObs(nAcao))
        aAdd(aRet, {F11CpoObs(nAcao), "GRUPO01", "Observação"})
    EndIf

    aAdd(aRet, {"P56_E1PREF" , "GRUPO03", "Prefixo"})
    aAdd(aRet, {"P56_E1PARC" , "GRUPO03", "Parcela"})
    aAdd(aRet, {"P56_E1TIPO" , "GRUPO03", "Tipo"})
    aAdd(aRet, {"P56_E1NATU" , "GRUPO03", "Natureza"})
    aAdd(aRet, {"P56_E1XTPS" , "GRUPO03", "Tipo CAOA"})

    aAdd(aRet, {"P56_CONTRA" , "GRUPO02", "Nr. Contrato"})
    aAdd(aRet, {"P56_E1BAIX" , "GRUPO02", "Data Liquidação"})
    aAdd(aRet, {"P56_E1TAXA" , "GRUPO02", "Taxa Liquidação"})
    aAdd(aRet, {"P56_E1BANC" , "GRUPO02", "Banco"})
    aAdd(aRet, {"P56_E1AGEN" , "GRUPO02", "Agência"})
    aAdd(aRet, {"P56_E1CONT" , "GRUPO02", "Conta"})
    aAdd(aRet, {"P56_MOTBAI" , "GRUPO02", "Motivo da baixa"})
    aAdd(aRet, {"P56_BXHIST" , "GRUPO02", "Histórico Liq."})
    aAdd(aRet, {"P56_OBSLIQ" , "GRUPO02", "Observação Liq."})
    aAdd(aRet, {"P56_DATELQ" , "GRUPO02", "Dt Estorno Liq."})

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11Obrig
            Campos obrigatórios por ação (tabela da lista, bloco B). Chassi ou
            referência (Garantia) e a taxa (moeda diferente de R$) são
            conferidos no TudoOk do F0121910.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nAcao, numeric, 1 Claim, 2 Garantia, 3 Reembolso
@return     array, campos obrigatórios
/*/
//-------------------------------------------------------------------
Static Function F11Obrig(nAcao)
    Local aRet      := {"P56_E1EMIS", "P56_E1VENC", "P56_E1VREA", "P56_E1MOED", "P56_E1VALO", "P56_E1CLIE", "P56_E1LOJA"}

    Default nAcao   := 0

    //Chamado 001010: no Claim o embarque e o PO/PI deixam de ser obrigatórios; o Claim Number é obrigatório
    If nAcao == 1
        aAdd(aRet, "P56_NRCLAI")
    ElseIf nAcao == 3
        aAdd(aRet, "P56_REEMBO")
    EndIf

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11CpoObs
            Campo de observação da ação.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nAcao, numeric, 1 Claim, 2 Garantia, 3 Reembolso
@return     character, nome do campo
/*/
//-------------------------------------------------------------------
Static Function F11CpoObs(nAcao)
    Local cRet      := ""

    Do Case
        Case nAcao == 1
            cRet    := "P56_OBSCLM"
        Case nAcao == 2
            cRet    := "P56_OBSGRT"
        Case nAcao == 3
            cRet    := "P56_OBSREE"
    EndCase

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11VldPO
            PO existente (só existência: a aprovação W2_CONAPRO é regra do
            Repatriamento, não da MIT do EIC09).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cPO, character, número do PO
@param      lHelp, logical, mostra Help se não existir
@return     logical, .T. se existe (ou vazio)
/*/
//-------------------------------------------------------------------
Static Function F11VldPO(cPO, lHelp)
    Local lRet      := .T.
    Local cAlias    := ""
    Local cQuery    := ""

    Default cPO     := ""
    Default lHelp   := .T.

    If !Empty(cPO)
        cQuery      := " SELECT COUNT(*) QTD FROM " + RetSqlName("SW2") + " SW2 "
        cQuery      += " WHERE SW2.W2_FILIAL = '" + xFilial("SW2") + "' "
        cQuery      += "   AND SW2.W2_PO_NUM = '" + PadR(cPO, TamSX3("W2_PO_NUM")[1]) + "' "
        cQuery      += "   AND SW2.D_E_L_E_T_ = ' ' "
        cAlias      := MPSysOpenQuery(ChangeQuery(cQuery))
        lRet        := (cAlias)->QTD > 0
        (cAlias)->(DbCloseArea())

        If !lRet .And. lHelp
            Help(,, "F0121911",, "PO " + AllTrim(cPO) + " não localizado.", 1, 0,,,,,, ;
                {"Informe um PO existente (use a lupa)."})
        EndIf
    EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11VldPOM
            PO da tela: existe e, com embarque informado, é um dos POs do
            embarque. Sem Help: quem chama (valid do MVC) passa a mensagem ao
            modelo, para a tela mostrar um aviso só (retorno da CAOA, 11/11/2026).
@type       Static Function
@author     Joni
@since      11/11/2026
@param      cPO, character, número do PO
@param      cHawb, character, embarque da tela
@return     array, {lOk, cMsg, cSol}
/*/
//-------------------------------------------------------------------
Static Function F11VldPOM(cPO, cHawb)
    Local aPOs      := {}
    Local cMsg      := ""
    Local cSol      := ""

    Default cPO     := ""
    Default cHawb   := ""

    If !Empty(cPO)
        If !F11VldPO(cPO, .F.)
            cMsg    := "PO " + AllTrim(cPO) + " não localizado."
            cSol    := "Informe um PO existente (use a lupa)."
        ElseIf !Empty(cHawb)
            aPOs    := F11POsW6(cHawb)
            If AScan(aPOs, {|x| x == AllTrim(cPO)}) == 0
                cMsg := "PO " + AllTrim(cPO) + " não é do embarque " + AllTrim(cHawb) + "."
                cSol := "Escolha um PO do embarque na lupa do campo PO/PI."
            EndIf
        EndIf
    EndIf

Return {Empty(cMsg), cMsg, cSol}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11POsW6
            POs do embarque (SW7: W7_HAWB x W7_PO_NUM).
            Ligação embarque x PO pelo padrão - conferir na bancada.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cHawb, character, embarque
@return     array, POs distintos do embarque
/*/
//-------------------------------------------------------------------
Static Function F11POsW6(cHawb)
    Local aRet      := {}
    Local cAlias    := ""
    Local cQuery    := ""

    cQuery          := " SELECT DISTINCT SW7.W7_PO_NUM PONUM FROM " + RetSqlName("SW7") + " SW7 "
    cQuery          += " WHERE SW7.W7_FILIAL = '" + xFilial("SW7") + "' "
    cQuery          += "   AND SW7.W7_HAWB = '" + PadR(cHawb, TamSX3("W7_HAWB")[1]) + "' "
    cQuery          += "   AND SW7.D_E_L_E_T_ = ' ' "
    cAlias          := MPSysOpenQuery(ChangeQuery(cQuery))
    While (cAlias)->(!Eof())
        If !Empty((cAlias)->PONUM)
            aAdd(aRet, AllTrim((cAlias)->PONUM))
        EndIf
        (cAlias)->(DbSkip())
    EndDo
    (cAlias)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11Nacion
            Embarque nacionalizado: Data de Desembaraço, Nº da DI, Data de
            Registro da DI e Data de Pagamento dos Impostos preenchidos.
            SW6 deve estar posicionado.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     logical, .T. se nacionalizado
/*/
//-------------------------------------------------------------------
Static Function F11Nacion()
Return !Empty(SW6->W6_DT_DESE) .And. !Empty(SW6->W6_DI_NUM) .And. !Empty(SW6->W6_DTREG_D) .And. !Empty(SW6->W6_DT)

//-------------------------------------------------------------------
/*/{Protheus.doc} F11VldW6
            Valida o embarque da tela: existe; no Claim, nacionalizado; é do PO
            informado. Sem PO informado: se o embarque tem um PO só, devolve
            esse PO para preencher a tela (P-09); com mais de um, exige o PO.
            No Claim o PO sempre fica preenchido pelo embarque (P-10).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cHawb, character, embarque
@param      cPO, character, PO da tela
@param      nAcao, numeric, 1 Claim, 2 Garantia, 3 Reembolso
@param      lHelp, logical, mostra Help na falha
@return     array, {lOk, cPOAuto, nRecW6, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F11VldW6(cHawb, cPO, nAcao, lHelp)
    Local aAreaW6   := SW6->(GetArea())
    Local aPOs      := {}
    Local cMsg      := ""
    Local cSol      := ""
    Local cPOAuto   := ""
    Local nRecW6    := 0

    Default cHawb   := ""
    Default cPO     := ""
    Default nAcao   := 0
    Default lHelp   := .T.

    cPO             := AllTrim(cPO)

    If !Empty(cHawb)
        SW6->(DbSetOrder(1)) // W6_FILIAL+W6_HAWB
        If !SW6->(MsSeek(xFilial("SW6") + PadR(cHawb, TamSX3("W6_HAWB")[1])))
            cMsg    := "Embarque " + AllTrim(cHawb) + " não localizado."
            cSol    := "Informe um embarque existente (use a lupa)."
        Else
            nRecW6  := SW6->(RecNo())
            If nAcao == 1 .And. !F11Nacion()
                cMsg := "Embarque " + AllTrim(cHawb) + " ainda não está nacionalizado."
                cSol := "No Claim o embarque precisa ter Data de Desembaraço, Nº da DI, Data de Registro da DI e " + ;
                        "Data de Pagamento dos Impostos preenchidos."
            Else
                aPOs := F11POsW6(cHawb)
                If !Empty(cPO)
                    If AScan(aPOs, {|x| x == cPO}) == 0
                        cMsg := "Embarque " + AllTrim(cHawb) + " não pertence ao PO " + cPO + "."
                        cSol := "Informe um embarque do PO (use a lupa) ou corrija o PO."
                    EndIf
                ElseIf Len(aPOs) == 1
                    cPOAuto := aPOs[1]
                ElseIf Len(aPOs) > 1
                    //Vários POs: o PO é escolhido depois do embarque (11/11/2026); antes era recusado aqui
                ElseIf nAcao == 1
                    cMsg := "Embarque " + AllTrim(cHawb) + " não tem PO ligado (SW7)."
                    cSol := "No Claim o PO vem do embarque. Confira o embarque."
                EndIf
            EndIf
        EndIf
    EndIf

    RestArea(aAreaW6)

    If !Empty(cMsg) .And. lHelp
        Help(,, "F0121911",, cMsg, 1, 0,,,,,, {cSol})
    EndIf

Return {Empty(cMsg), cPOAuto, nRecW6, cMsg + IIf(Empty(cSol), "", " " + cSol)}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11VldCli
            Importador existente e com A1_TIPCLI 1 (Importador) ou 4 (Todos).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cCli, character, código
@param      cLoja, character, loja
@param      lHelp, logical, mostra Help na falha
@return     logical, .T. se válido
/*/
//-------------------------------------------------------------------
Static Function F11VldCli(cCli, cLoja, lHelp)
    Local aRes      := {}

    Default lHelp   := .T.

    aRes            := F11CliMsg(cCli, cLoja)

    If !aRes[1] .And. lHelp
        Help(,, "F0121911",, aRes[2], 1, 0,,,,,, {aRes[3]})
    EndIf

Return aRes[1]

//-------------------------------------------------------------------
/*/{Protheus.doc} F11CliMsg
            Importador e loja: existe, tem A1_TIPCLI 1 ou 4 e a loja não está
            bloqueada (A1_MSBLQL = 1). O bloqueio é da loja: é aqui, e não no
            código, que ele é conferido (retorno da CAOA, 11/11/2026).
@type       Static Function
@author     Joni
@since      11/11/2026
@param      cCli, character, código
@param      cLoja, character, loja
@return     array, {lOk, cMsg, cSol}
/*/
//-------------------------------------------------------------------
Static Function F11CliMsg(cCli, cLoja)
    Local aAreaA1   := SA1->(GetArea())
    Local cMsg      := ""
    Local cSol      := ""

    Default cCli    := ""
    Default cLoja   := ""

    If !Empty(cCli) .And. !Empty(cLoja)
        SA1->(DbSetOrder(1)) // A1_FILIAL+A1_COD+A1_LOJA
        If !SA1->(MsSeek(xFilial("SA1") + PadR(cCli, TamSX3("A1_COD")[1]) + PadR(cLoja, TamSX3("A1_LOJA")[1])))
            cMsg    := "Importador " + AllTrim(cCli) + "/" + AllTrim(cLoja) + " não localizado."
            cSol    := "Informe uma loja cadastrada do importador (use a lupa)."
        ElseIf SA1->(FieldPos("A1_TIPCLI")) > 0 .And. !(SA1->A1_TIPCLI $ F11_TIPCLI)
            cMsg    := "Cliente " + AllTrim(cCli) + "/" + AllTrim(cLoja) + " não é importador (Tipo Cliente " + ;
                       AllTrim(SA1->A1_TIPCLI) + ")."
            cSol    := "Informe um cliente com Tipo Cliente 1 (Importador) ou 4 (Todos)."
        ElseIf SA1->(FieldPos("A1_MSBLQL")) > 0 .And. SA1->A1_MSBLQL == "1"
            cMsg    := "Importador " + AllTrim(cCli) + " loja " + AllTrim(cLoja) + " está bloqueado."
            cSol    := "Informe outra loja do importador."
        EndIf
    EndIf

    RestArea(aAreaA1)

Return {Empty(cMsg), cMsg, cSol}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11VldCod
            Código do importador: só confere se existe em alguma loja. O
            bloqueio fica para a loja: com a loja 01 bloqueada o usuário
            precisa sair do código para informar a loja 02 (retorno da CAOA,
            11/11/2026; antes o ExistCpo olhava a primeira loja e prendia o campo).
@type       Static Function
@author     Joni
@since      11/11/2026
@param      cCli, character, código
@return     array, {lOk, cMsg, cSol}
/*/
//-------------------------------------------------------------------
Static Function F11VldCod(cCli)
    Local aAreaA1   := SA1->(GetArea())
    Local cMsg      := ""
    Local cSol      := ""

    Default cCli    := ""

    If !Empty(cCli)
        SA1->(DbSetOrder(1)) // A1_FILIAL+A1_COD+A1_LOJA
        If !SA1->(MsSeek(xFilial("SA1") + PadR(cCli, TamSX3("A1_COD")[1])))
            cMsg    := "Importador " + AllTrim(cCli) + " não localizado."
            cSol    := "Informe um importador cadastrado (use a lupa)."
        EndIf
    EndIf

    RestArea(aAreaA1)

Return {Empty(cMsg), cMsg, cSol}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11Hist
            Histórico automático do título e do lançamento (chamado 001010, 25/11/2026):
            Claim     C|Nr:<Claim Number>|US:<usuário>
            Garantia  G|RF:<referência>|US:<usuário> (sem referência, que a Garantia
                      aceita quando tem chassi: G|CH:<chassi>|US:<usuário>)
            Reembolso R|NF:<nf>/<série>|US:<usuário> (sem série: R|NF:<nf>|US:...)
            Tamanho: o menor entre o E1_HIST e o P56_E1HIST (80 na CAOA; até
            25/11 eram 40 posições pela MIT); o corte é só na parte variável.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nAcao, numeric, 1 Claim, 2 Garantia, 3 Reembolso
@param      cHawb, character, embarque (não usado desde 25/11/2026)
@param      cChassi, character, chassi
@param      cRefer, character, referência
@param      cNF, character, NF de reembolso
@param      cSerie, character, série da NF de reembolso
@param      cNrClaim, character, Claim Number
@return     character, histórico
/*/
//-------------------------------------------------------------------
Static Function F11Hist(nAcao, cHawb, cChassi, cRefer, cNF, cSerie, cNrClaim)
    Local cPre      := ""
    Local cVar      := ""
    Local cUsr      := "|US:" + AllTrim(RetCodUsr())
    Local nMax      := Min(TamSX3("E1_HIST")[1], TamSX3("P56_E1HIST")[1])

    Default nAcao   := 0
    Default cHawb   := ""
    Default cChassi := ""
    Default cRefer  := ""
    Default cNF     := ""
    Default cSerie  := ""
    Default cNrClaim := ""

    Do Case
        Case nAcao == 1
            cPre    := "C|Nr:"
            cVar    := AllTrim(cNrClaim)
        Case nAcao == 2
            If Empty(cRefer) .And. !Empty(cChassi)
                cPre := "G|CH:"
                cVar := AllTrim(cChassi)
            Else
                cPre := "G|RF:"
                cVar := AllTrim(cRefer)
            EndIf
        Case nAcao == 3
            cPre    := "R|NF:"
            cVar    := AllTrim(cNF) + IIf(Empty(cSerie), "", "/" + AllTrim(cSerie))
    EndCase

    If Empty(cPre)
        Return ""
    EndIf

    cVar            := Left(cVar, Max(0, nMax - Len(cPre) - Len(cUsr)))

Return cPre + cVar + cUsr

//-------------------------------------------------------------------
/*/{Protheus.doc} F11VldInv
            Invoice da tela (P56_INVOIC, chamado 001010): só confere se existe na
            capa de invoices do EIC (SW9) da filial, sem amarrar a embarque,
            fornecedor ou PO. Vazia passa (não obrigatória). Sem Help: quem chama
            (valid do MVC) passa a mensagem ao modelo.
@type       Static Function
@author     Joni
@since      25/11/2026
@param      cInv, character, invoice digitada
@return     array, {lOk, cMsg, cSol}
/*/
//-------------------------------------------------------------------
Static Function F11VldInv(cInv)
    Local cAlias    := ""
    Local cQuery    := ""
    Local cMsg      := ""
    Local cSol      := ""

    Default cInv    := ""

    cInv            := AllTrim(cInv)
    If !Empty(cInv)
        cQuery      := " SELECT COUNT(*) QTD FROM " + RetSqlName("SW9") + " SW9 "
        cQuery      += " WHERE SW9.W9_FILIAL = '" + xFilial("SW9") + "' "
        cQuery      += "   AND SW9.W9_INVOICE = '" + PadR(StrTran(cInv, "'", "''"), TamSX3("W9_INVOICE")[1]) + "' "
        cQuery      += "   AND SW9.D_E_L_E_T_ = ' ' "
        cAlias      := MPSysOpenQuery(ChangeQuery(cQuery))
        If (cAlias)->QTD == 0
            cMsg    := "Invoice " + cInv + " não localizada."
            cSol    := "Informe uma invoice cadastrada no EIC (use a lupa) ou deixe o campo em branco."
        EndIf
        (cAlias)->(DbCloseArea())
    EndIf

Return {Empty(cMsg), cMsg, cSol}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11TemSXB
            Consulta F3 existe no dicionário (SXB)?
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cConsulta, character, código da consulta
@return     logical, .T. se existe
/*/
//-------------------------------------------------------------------
Static Function F11TemSXB(cConsulta)
    Local lRet      := .F.
    Local bErro     := Nil
    Local aAreaXB   := {}

    Default cConsulta := ""

    If Empty(cConsulta)
        Return .F.
    EndIf

    bErro           := ErrorBlock({|oErr| Break(oErr)})
    Begin Sequence
        aAreaXB     := SXB->(GetArea())
        SXB->(DbSetOrder(1)) // XB_ALIAS+XB_TIPO+XB_SEQ+XB_COLUNA
        lRet        := SXB->(MsSeek(PadR(cConsulta, Len(SXB->XB_ALIAS))))
        RestArea(aAreaXB)
    Recover
        lRet        := .F.
    End Sequence
    ErrorBlock(bErro)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11XB
            Nome da consulta F3 do EIC09 para a View, se existir no SXB.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cTipo, character, "W6" embarque, "A1" importador, "W2" PO
@return     character, consulta ou vazio (vale o X3_F3 do campo)
/*/
//-------------------------------------------------------------------
Static Function F11XB(cTipo)
    Local cRet      := ""

    Default cTipo   := ""

    Do Case
        Case cTipo == "W6"
            cRet    := F11_XBW6
        Case cTipo == "A1"
            cRet    := F11_XBA1
        Case cTipo == "W2"
            cRet    := F11_XBW2
    EndCase

    If !F11TemSXB(cRet)
        cRet        := ""
    EndIf

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11FilW6
            Filtro da consulta F3 de embarque (F219W6), avaliado com a SW6
            posicionada: embarque do PO da tela e, no Claim, nacionalizado.
            Fora da tela do EIC09 não filtra.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     logical, .T. se o embarque aparece na consulta
/*/
//-------------------------------------------------------------------
Static Function F11FilW6()
    Local lRet      := .T.
    Local oModel    := FWModelActive()
    Local nAcao     := 0
    Local cPO       := ""
    Local aPOs      := {}

    If ValType(oModel) == "O" .And. oModel:GetId() == "F2191MDL"
        nAcao       := F11AcaoIdx(oModel:GetValue("MODEL_P56", "P56_ACAO"))
        cPO         := AllTrim(oModel:GetValue("MODEL_P56", "P56_PO_NUM"))
        If nAcao == 1
            lRet    := F11Nacion()
        EndIf
        If lRet .And. !Empty(cPO)
            aPOs    := F11POsW6(SW6->W6_HAWB)
            lRet    := AScan(aPOs, {|x| x == cPO}) > 0
        EndIf
    EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11FilW2
            Filtro da consulta F3 de PO (F219W2, tipo 6 da SXB), avaliado com a
            SW2 posicionada: com embarque na tela, só os POs do embarque (SW7);
            sem embarque, todos. Fora da tela do EIC09 não filtra.
            Retorno da CAOA, 11/11/2026.
@type       Static Function
@author     Joni
@since      11/11/2026
@return     logical, .T. se o PO aparece na consulta
/*/
//-------------------------------------------------------------------
Static Function F11FilW2()
    Local lRet      := .T.
    Local oModel    := FWModelActive()
    Local cHawb     := ""

    If ValType(oModel) == "O" .And. oModel:GetId() == "F2191MDL"
        cHawb       := AllTrim(oModel:GetValue("MODEL_P56", "P56_W6HAWB"))
        If !Empty(cHawb)
            If ValType(__cW2Hawb) <> "C" .Or. !(__cW2Hawb == cHawb)
                __cW2Hawb   := cHawb
                __aW2POs    := F11POsW6(cHawb)
            EndIf
            lRet    := AScan(__aW2POs, {|x| x == AllTrim(SW2->W2_PO_NUM)}) > 0
        EndIf
    EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11FilA1
            Filtro da consulta F3 de importador (F219A1): A1_TIPCLI 1 ou 4.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     logical, .T. se o cliente aparece na consulta
/*/
//-------------------------------------------------------------------
Static Function F11FilA1()
Return SA1->(FieldPos("A1_TIPCLI")) == 0 .Or. SA1->A1_TIPCLI $ F11_TIPCLI

//-------------------------------------------------------------------
/*/{Protheus.doc} F11AutoLog
            Junta o log da rotina automática (GetAutoGRLog) num texto.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     character, mensagem
/*/
//-------------------------------------------------------------------
Static Function F11AutoLog()
    Local aLog      := GetAutoGRLog()
    Local cMsg      := ""
    Local nI        := 0

    For nI := 1 To Len(aLog)
        cMsg        += AllTrim(aLog[nI]) + CRLF
    Next nI

    If Empty(cMsg)
        cMsg        := "A rotina automática do Financeiro recusou a operação (sem mensagem)."
    EndIf

Return cMsg

//-------------------------------------------------------------------
/*/{Protheus.doc} F11AddCpo
            Acrescenta campo no array da rotina automática só se ele existir na
            SE1 (campos customizados da CAOA: E1_XTPSAP, E1_XCHASSI, E1_XREFER).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      aCab, array, array da rotina automática (por referência)
@param      cCampo, character, campo da SE1
@param      xValor, variant, valor
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F11AddCpo(aCab, cCampo, xValor)
    Local nTam      := 0

    If SE1->(FieldPos(cCampo)) > 0
        If ValType(xValor) == "C"
            nTam    := TamSX3(cCampo)[1]
            xValor  := Left(AllTrim(xValor), nTam)
        EndIf
        aAdd(aCab, {cCampo, xValor, Nil})
    EndIf

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F11CtbCpo
            Campos contábeis do título que vêm do lançamento (chamado 001081):
            {campo da SE1, chave do JsonObject (oTit/oCtb)}. A chave é o campo
            da P56 sem o prefixo (CONTAB = P56_CONTAB, ITEMCT = P56_ITEMCT...).
@type       Static Function
@author     Joni
@since      18/12/2026
@return     array, {{cCampoSE1, cChave}, ...}
/*/
//-------------------------------------------------------------------
Static Function F11CtbCpo()
Return {{"E1_CREDIT" , "CONTAB"}, ;
        {"E1_CCUSTO" , "CCUSTO"}, ;
        {"E1_CLVL"   , "CLVL"  }, ;
        {"E1_ITEMCTA", "ITEMCT"}}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11TitInc
            Inclui o título a receber pelo FINA040 automático (opção 3).
            Não abre transação: quem chama (commit do F0121910) já está dentro
            de uma. A numeração (GetSXENum) também é de quem chama.
            oTit: PREFIXO, NUM, PARCELA, TIPO, XTPSAP, NATUREZA, CLIENTE, LOJA,
            EMISSAO, VENCTO, VENCREA, VALOR, HIST, MOEDA (numérica), TXMOEDA,
            DECRESC, CHASSI, REFER e, desde o chamado 001081, CONTAB, CCUSTO,
            CLVL e ITEMCT (E1_CREDIT, E1_CCUSTO, E1_CLVL, E1_ITEMCTA; vazio não vai).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      oTit, object, JsonObject com os dados do título
@return     array, {lOk, cMsg, nRecSE1}
/*/
//-------------------------------------------------------------------
Static Function F11TitInc(oTit)
    Local aTitulo   := {}
    Local aAreaSE1  := SE1->(GetArea())
    Local aCtb      := {}
    Local cMsg      := ""
    Local lOk       := .F.
    Local nI        := 0
    Local nRecSE1   := 0

    Private lEIC09Mot       := .T.  // libera a rotina nos PEs do SIGAFIN (F040BLQ/FA070CHK/FA070CA3)
    Private lMsErroAuto     := .F.
    Private lMsHelpAuto     := .T.
    Private lAutoErrNoFile  := .T.

    aAdd(aTitulo, {"E1_FILIAL" , xFilial("SE1")     , Nil})
    aAdd(aTitulo, {"E1_PREFIXO", oTit["PREFIXO"]    , Nil})
    aAdd(aTitulo, {"E1_NUM"    , oTit["NUM"]        , Nil})
    aAdd(aTitulo, {"E1_PARCELA", oTit["PARCELA"]    , Nil})
    aAdd(aTitulo, {"E1_TIPO"   , oTit["TIPO"]       , Nil})
    F11AddCpo(@aTitulo, "E1_XTPSAP", oTit["XTPSAP"])
    aAdd(aTitulo, {"E1_NATUREZ", oTit["NATUREZA"]   , Nil})
    aAdd(aTitulo, {"E1_CLIENTE", oTit["CLIENTE"]    , Nil})
    aAdd(aTitulo, {"E1_LOJA"   , oTit["LOJA"]       , Nil})
    aAdd(aTitulo, {"E1_EMISSAO", oTit["EMISSAO"]    , Nil})
    aAdd(aTitulo, {"E1_VENCTO" , oTit["VENCTO"]     , Nil})
    aAdd(aTitulo, {"E1_VENCREA", oTit["VENCREA"]    , Nil})
    aAdd(aTitulo, {"E1_VALOR"  , oTit["VALOR"]      , Nil})
    aAdd(aTitulo, {"E1_HIST"   , Left(oTit["HIST"], TamSX3("E1_HIST")[1]), Nil})
    aAdd(aTitulo, {"E1_MOEDA"  , oTit["MOEDA"]      , Nil})
    aAdd(aTitulo, {"E1_TXMOEDA", oTit["TXMOEDA"]    , Nil})
    If oTit["DECRESC"] <> Nil .And. oTit["DECRESC"] > 0
        aAdd(aTitulo, {"E1_DECRESC", oTit["DECRESC"], Nil})   // P-07: desconto = decréscimo do título
    EndIf
    If !Empty(oTit["CHASSI"])
        F11AddCpo(@aTitulo, "E1_XCHASSI", oTit["CHASSI"])
    EndIf
    If !Empty(oTit["REFER"])
        F11AddCpo(@aTitulo, "E1_XREFER", oTit["REFER"])
    EndIf
    aAdd(aTitulo, {"E1_ORIGEM" , F11_ORIGEM         , Nil})
    //Chamado 001081: campos contábeis do lançamento (P56) no título; vazio não vai (fica o padrão do Financeiro)
    aCtb            := F11CtbCpo()
    For nI := 1 To Len(aCtb)
        If ValType(oTit[aCtb[nI][2]]) == "C" .And. !Empty(oTit[aCtb[nI][2]])
            F11AddCpo(@aTitulo, aCtb[nI][1], oTit[aCtb[nI][2]])
        EndIf
    Next nI

    aTitulo         := FwVetByDic(aTitulo, "SE1")

    MsExecAuto({|x, y| FINA040(x, y)}, aTitulo, 3)

    lEIC09Mot       := .F.

    If lMsErroAuto
        cMsg        := F11AutoLog()
    Else
        SE1->(DbSetOrder(1)) // E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
        If SE1->(MsSeek(xFilial("SE1") + PadR(oTit["PREFIXO"], TamSX3("E1_PREFIXO")[1]) + ;
                PadR(oTit["NUM"], TamSX3("E1_NUM")[1]) + PadR(oTit["PARCELA"], TamSX3("E1_PARCELA")[1]) + ;
                PadR(oTit["TIPO"], TamSX3("E1_TIPO")[1])))
            lOk     := .T.
            nRecSE1 := SE1->(RecNo())
        Else
            cMsg    := "O Financeiro não devolveu erro, mas o título " + AllTrim(oTit["PREFIXO"]) + " " + ;
                       AllTrim(oTit["NUM"]) + " não foi encontrado."
        EndIf
    EndIf

    RestArea(aAreaSE1)
    If nRecSE1 > 0
        SE1->(DbGoTo(nRecSE1))
    EndIf

Return {lOk, cMsg, nRecSE1}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11TitAlt
            Altera vencimento e vencimento real do título (FINA040 opção 4).
            Só título sem baixa. Não abre transação (quem chama abre).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nRecSE1, numeric, RecNo do título
@param      dVenc, date, novo vencimento
@param      dVencRea, date, novo vencimento real
@return     array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F11TitAlt(nRecSE1, dVenc, dVencRea, cRef, oCtb)
    Local aTitulo   := {}
    Local aCtb      := {}
    Local aCtbAlt   := {}
    Local cCtb      := ""
    Local cMsg      := ""
    Local lRef      := .F.
    Local nI        := 0

    Private lEIC09Mot       := .T.
    Private lMsErroAuto     := .F.
    Private lMsHelpAuto     := .T.
    Private lAutoErrNoFile  := .T.

    SE1->(DbGoTo(nRecSE1))
    If SE1->(Eof()) .Or. SE1->(Deleted())
        Return {.F., "Título não localizado no Financeiro."}
    EndIf
    If SE1->E1_SALDO <> SE1->E1_VALOR
        Return {.F., "Título com baixa não pode ser alterado. Estorne a liquidação antes."}
    EndIf

    //Referência do título (E1_XREFER), alterável na tela desde 11/11/2026
    If ValType(cRef) == "C" .And. SE1->(FieldPos("E1_XREFER")) > 0
        cRef        := PadR(cRef, TamSX3("E1_XREFER")[1])
        lRef        := !(SE1->E1_XREFER == cRef)
    EndIf

    //Chamado 001081: campos contábeis do lançamento (P56) que mudaram vão ao título
    If ValType(oCtb) == "J"
        aCtb        := F11CtbCpo()
        For nI := 1 To Len(aCtb)
            If SE1->(FieldPos(aCtb[nI][1])) > 0 .And. ValType(oCtb[aCtb[nI][2]]) == "C"
                cCtb    := PadR(AllTrim(oCtb[aCtb[nI][2]]), TamSX3(aCtb[nI][1])[1])
                If !(SE1->(FieldGet(FieldPos(aCtb[nI][1]))) == cCtb)
                    aAdd(aCtbAlt, {aCtb[nI][1], cCtb, Nil})
                EndIf
            EndIf
        Next nI
    EndIf

    If SE1->E1_VENCTO <> dVenc .Or. SE1->E1_VENCREA <> dVencRea .Or. lRef .Or. Len(aCtbAlt) > 0
        aAdd(aTitulo, {"E1_FILIAL" , SE1->E1_FILIAL , Nil})
        aAdd(aTitulo, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil})
        aAdd(aTitulo, {"E1_NUM"    , SE1->E1_NUM    , Nil})
        aAdd(aTitulo, {"E1_PARCELA", SE1->E1_PARCELA, Nil})
        aAdd(aTitulo, {"E1_TIPO"   , SE1->E1_TIPO   , Nil})
        aAdd(aTitulo, {"E1_VENCTO" , dVenc          , Nil})
        aAdd(aTitulo, {"E1_VENCREA", dVencRea       , Nil})
        If lRef
            aAdd(aTitulo, {"E1_XREFER", cRef        , Nil})
        EndIf
        For nI := 1 To Len(aCtbAlt)
            aAdd(aTitulo, aCtbAlt[nI])
        Next nI
        aTitulo     := FwVetByDic(aTitulo, "SE1")

        MsExecAuto({|x, y| FINA040(x, y)}, aTitulo, 4)

        If lMsErroAuto
            cMsg    := F11AutoLog()
        EndIf
    EndIf

    lEIC09Mot       := .F.

Return {Empty(cMsg), cMsg}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11TitExc
            Exclui o título (FINA040 opção 5). Só título sem baixa
            (E1_SALDO = E1_VALOR). Não abre transação (quem chama abre).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nRecSE1, numeric, RecNo do título
@return     array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F11TitExc(nRecSE1)
    Local aTitulo   := {}
    Local cMsg      := ""

    Private lEIC09Mot       := .T.
    Private lMsErroAuto     := .F.
    Private lMsHelpAuto     := .T.
    Private lAutoErrNoFile  := .T.

    SE1->(DbGoTo(nRecSE1))
    If SE1->(Eof()) .Or. SE1->(Deleted())
        Return {.F., "Título não localizado no Financeiro."}
    EndIf
    If SE1->E1_SALDO <> SE1->E1_VALOR
        Return {.F., "Título com baixa não pode ser excluído. Estorne a liquidação antes."}
    EndIf

    aAdd(aTitulo, {"E1_FILIAL" , SE1->E1_FILIAL , Nil})
    aAdd(aTitulo, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil})
    aAdd(aTitulo, {"E1_NUM"    , SE1->E1_NUM    , Nil})
    aAdd(aTitulo, {"E1_PARCELA", SE1->E1_PARCELA, Nil})
    aAdd(aTitulo, {"E1_TIPO"   , SE1->E1_TIPO   , Nil})

    MsExecAuto({|x, y| FINA040(x, y)}, aTitulo, 5)

    lEIC09Mot       := .F.

    If lMsErroAuto
        cMsg        := F11AutoLog()
    EndIf

Return {Empty(cMsg), cMsg}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11P56Tit
            Registro da P56 (ações do EIC09) do título a receber.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nRecSE1, numeric, RecNo do título
@return     numeric, RecNo da P56 (0 = título sem P56, ex.: LSMW)
/*/
//-------------------------------------------------------------------
Static Function F11P56Tit(nRecSE1)
    Local nRet      := 0
    Local cAlias    := ""
    Local cQuery    := ""

    If !FWAliasInDic("P56")
        Return 0
    EndIf

    SE1->(DbGoTo(nRecSE1))
    If SE1->(Eof())
        Return 0
    EndIf

    cQuery          := " SELECT P56.R_E_C_N_O_ RECP56 FROM " + RetSqlName("P56") + " P56 "
    cQuery          += " WHERE P56.P56_FILIAL = '" + xFilial("P56") + "' "
    cQuery          += "   AND P56.P56_E1PREF = '" + SE1->E1_PREFIXO + "' "
    cQuery          += "   AND P56.P56_E1NUM  = '" + SE1->E1_NUM + "' "
    cQuery          += "   AND P56.P56_E1PARC = '" + SE1->E1_PARCELA + "' "
    cQuery          += "   AND P56.P56_E1TIPO = '" + SE1->E1_TIPO + "' "
    cQuery          += "   AND RTRIM(P56.P56_ACAO) IN ('" + F11_ACAO1 + "','" + F11_ACAO2 + "','" + F11_ACAO3 + "') "
    cQuery          += "   AND P56.D_E_L_E_T_ = ' ' "
    cAlias          := MPSysOpenQuery(ChangeQuery(cQuery))
    If (cAlias)->(!Eof())
        nRet        := (cAlias)->RECP56
    EndIf
    (cAlias)->(DbCloseArea())

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11DadTit
            Dados do título para o rastro P55 (F0121912), lidos da SE1 e, quando
            houver, da P56.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nRecSE1, numeric, RecNo do título
@param      nRecP56, numeric, RecNo da P56 (0 = sem P56)
@return     object, JsonObject
/*/
//-------------------------------------------------------------------
Static Function F11DadTit(nRecSE1, nRecP56)
    Local oTit      := JsonObject():New()

    Default nRecSE1 := 0
    Default nRecP56 := 0

    oTit["FILIAL"]  := xFilial("SE1")
    oTit["PREFIXO"] := ""
    oTit["NUM"]     := ""
    oTit["PARCELA"] := ""
    oTit["TIPO"]    := ""
    oTit["CLIENTE"] := ""
    oTit["LOJA"]    := ""
    oTit["MOEDA"]   := ""
    oTit["HAWB"]    := ""
    oTit["CHASSI"]  := ""
    oTit["REFER"]   := ""
    oTit["RECSE1"]  := nRecSE1
    oTit["IDP56"]   := ""

    If nRecSE1 > 0
        SE1->(DbGoTo(nRecSE1))
        If !SE1->(Eof())
            oTit["FILIAL"]  := SE1->E1_FILIAL
            oTit["PREFIXO"] := SE1->E1_PREFIXO
            oTit["NUM"]     := SE1->E1_NUM
            oTit["PARCELA"] := SE1->E1_PARCELA
            oTit["TIPO"]    := SE1->E1_TIPO
            oTit["CLIENTE"] := SE1->E1_CLIENTE
            oTit["LOJA"]    := SE1->E1_LOJA
            oTit["MOEDA"]   := cValToChar(SE1->E1_MOEDA)
            If SE1->(FieldPos("E1_XCHASSI")) > 0
                oTit["CHASSI"] := SE1->E1_XCHASSI
            EndIf
            If SE1->(FieldPos("E1_XREFER")) > 0
                oTit["REFER"]  := SE1->E1_XREFER
            EndIf
        EndIf
    EndIf

    If nRecP56 > 0
        P56->(DbGoTo(nRecP56))
        If !P56->(Eof())
            oTit["MOEDA"]   := P56->P56_E1MOED
            oTit["HAWB"]    := P56->P56_W6HAWB
            oTit["IDP56"]   := P56->P56_ID
            If !Empty(P56->P56_CHASSI)
                oTit["CHASSI"] := P56->P56_CHASSI
            EndIf
            If !Empty(P56->P56_REFERE)
                oTit["REFER"]  := P56->P56_REFERE
            EndIf
        EndIf
    EndIf

Return oTit

//-------------------------------------------------------------------
/*/{Protheus.doc} F11Baixa
            Liquida (baixa total) o título pelo FINA070 automático (opção 3),
            atualiza a P56 (se houver) e grava o rastro P55 "LQ", tudo numa
            transação. Usado pela tela (Claim/Reembolso) e pelo lote (Garantia).
            oBx: DATA, BANCO, AGENCIA, CONTA, MOTBX, TAXA, CONTRATO, REFER, OBS.
            Histórico da baixa = histórico do título (Prévia).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nRecSE1, numeric, RecNo do título
@param      oBx, object, JsonObject com os dados da baixa
@param      nRecP56, numeric, RecNo da P56 (Nil = procura)
@return     array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F11Baixa(nRecSE1, oBx, nRecP56)
    Local aBaixa    := {}
    Local cMsg      := ""
    Local cHist     := ""
    Local lOk       := .F.
    Local nAcao     := 0
    Local nGrv      := 0
    Local oTit      := Nil

    Private lEIC09Mot       := .F.
    Private lMsErroAuto     := .F.
    Private lMsHelpAuto     := .T.
    Private lAutoErrNoFile  := .T.

    If nRecP56 == Nil
        nRecP56     := F11P56Tit(nRecSE1)
    EndIf

    SE1->(DbGoTo(nRecSE1))
    If SE1->(Eof()) .Or. SE1->(Deleted())
        Return {.F., "Título não localizado no Financeiro."}
    EndIf
    If SE1->E1_SALDO <= 0
        Return {.F., "Título já liquidado."}
    EndIf
    If SE1->E1_SALDO <> SE1->E1_VALOR
        Return {.F., "Título com baixa parcial: a liquidação do EIC09 é sempre total."}
    EndIf
    If oBx["DATA"] < SE1->E1_EMISSAO .Or. oBx["DATA"] > dDataBase
        Return {.F., "Data da baixa " + DToC(oBx["DATA"]) + " fora do período: entre a emissão (" + ;
            DToC(SE1->E1_EMISSAO) + ") e a data base (" + DToC(dDataBase) + ")."}
    EndIf

    cHist           := SE1->E1_HIST
    nAcao           := 2
    If nRecP56 > 0
        P56->(DbGoTo(nRecP56))
        nAcao       := F11AcaoIdx(P56->P56_ACAO)
    EndIf

    aAdd(aBaixa, {"E1_FILIAL"   , SE1->E1_FILIAL    , Nil})
    aAdd(aBaixa, {"E1_PREFIXO"  , SE1->E1_PREFIXO   , Nil})
    aAdd(aBaixa, {"E1_NUM"      , SE1->E1_NUM       , Nil})
    aAdd(aBaixa, {"E1_PARCELA"  , SE1->E1_PARCELA   , Nil})
    aAdd(aBaixa, {"E1_TIPO"     , SE1->E1_TIPO      , Nil})
    aAdd(aBaixa, {"AUTMOTBX"    , oBx["MOTBX"]      , Nil})
    aAdd(aBaixa, {"AUTBANCO"    , oBx["BANCO"]      , Nil})
    aAdd(aBaixa, {"AUTAGENCIA"  , oBx["AGENCIA"]    , Nil})
    aAdd(aBaixa, {"AUTCONTA"    , oBx["CONTA"]      , Nil})
    aAdd(aBaixa, {"AUTDTBAIXA"  , oBx["DATA"]       , Nil})
    aAdd(aBaixa, {"AUTDTCREDITO", oBx["DATA"]       , Nil})
    aAdd(aBaixa, {"AUTHIST"     , cHist             , Nil})
    aAdd(aBaixa, {"AUTJUROS"    , 0                 , Nil, .T.})
    aAdd(aBaixa, {"AUTTXMOEDA"  , oBx["TAXA"]       , Nil})
    aBaixa          := FwVetByDic(aBaixa, "SE1")

    Begin Transaction

        lEIC09Mot   := .T.
        F11Fina070(aBaixa, 3)
        lEIC09Mot   := .F.

        If lMsErroAuto
            cMsg    := F11AutoLog()
            DisarmTransaction()
        Else
            If nRecP56 > 0
                P56->(DbGoTo(nRecP56))
                RecLock("P56", .F.)
                    P56->P56_CONTRA := oBx["CONTRATO"]
                    P56->P56_E1BANC := oBx["BANCO"]
                    P56->P56_E1AGEN := oBx["AGENCIA"]
                    P56->P56_E1CONT := oBx["CONTA"]
                    //A Referência vem da inclusão (11/11/2026): a liquidação em lote manda vazio e não apaga
                    If !Empty(oBx["REFER"])
                        P56->P56_E1XREF := oBx["REFER"]
                    EndIf
                    P56->P56_MOTBAI := oBx["MOTBX"]
                    P56->P56_E1TAXA := oBx["TAXA"]
                    P56->P56_OBSLIQ := oBx["OBS"]
                    P56->P56_BXHIST := cHist
                    P56->P56_E1BAIX := oBx["DATA"]
                    P56->P56_USUBAI := RetCodUsr()
                P56->(MsUnLock())
            EndIf

            oTit    := F11DadTit(nRecSE1, nRecP56)
            nGrv    := U_F0121912("GRAVA", "LQ", nAcao, oTit, "Baixa " + DToC(oBx["DATA"]) + " mot. " + ;
                        AllTrim(oBx["MOTBX"]) + " bco " + AllTrim(oBx["BANCO"]))
            If nGrv < 0
                cMsg := "Falha ao gravar o rastro (P55). A liquidação foi desfeita." + " " + U_F0121912("ULTERRO")
                DisarmTransaction()
            Else
                lOk  := .T.
            EndIf
        EndIf

    End Transaction

    If ValType(oTit) $ "OJ"
        FreeObj(oTit)
    EndIf

Return {lOk, cMsg}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11Fina070
            Chama o FINA070 automático (baixa ou cancelamento) com o FunName
            "FINA070", como a baixa feita pela tela do Financeiro.
            Motivo (PRJ, 17/11/2026, "variable does not exist CVALTX01 on
            DETPROVA"): na contabilização on-line, o HeadProva chama o
            FINVARCTB, que cria com zero as variáveis contábeis usadas nos
            lançamentos padrão (PIS, COFINS, JUROS1..., e as dos valores
            acessórios da FKC, como cValTx01) no escopo da rotina do FunName,
            e só se essa rotina estiver na pilha. Chamado pelo menu do EIC09,
            o FunName é "F0121910" (na pilha a função é U_F0121910): as
            variáveis não eram criadas e o LP que usa cValTx01 caía.
            Com "FINA070" (que está na pilha durante a rotina automática) elas
            são criadas como na baixa manual. O FunName anterior volta no fim.
@type       Static Function
@author     Joni
@since      17/11/2026
@param      aBaixa, array, campos da rotina automática
@param      nOpc, numeric, 3 baixa, 5 cancelamento da baixa
/*/
//-------------------------------------------------------------------
Static Function F11Fina070(aBaixa, nOpc)
    Local cFunAnt   := FunName()

    SetFunName("FINA070")
    MSExecAuto({|x, y| FINA070(x, y)}, aBaixa, nOpc)
    SetFunName(cFunAnt)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F11EstBx
            Estorna a liquidação: cancela a baixa (FINA070 opção 5, P-11, como o
            Repatriamento), limpa a liquidação na P56 (grava data e usuário do
            estorno) e grava o rastro P55 "ET", tudo numa transação.
            Banco, agência, conta e motivo vêm da P56 ou, sem P56 (LSMW), da
            última baixa do título na SE5.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      nRecSE1, numeric, RecNo do título
@param      nRecP56, numeric, RecNo da P56 (Nil = procura)
@return     array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
Static Function F11EstBx(nRecSE1, nRecP56)
    Local aBaixa    := {}
    Local aSE5      := {}
    Local cMsg      := ""
    Local cBanco    := ""
    Local cAgencia  := ""
    Local cConta    := ""
    Local cMotBx    := ""
    Local lOk       := .F.
    Local nAcao     := 2
    Local nGrv      := 0
    Local oTit      := Nil

    Private lEIC09Mot       := .F.
    Private lMsErroAuto     := .F.
    Private lMsHelpAuto     := .T.
    Private lAutoErrNoFile  := .T.

    If nRecP56 == Nil
        nRecP56     := F11P56Tit(nRecSE1)
    EndIf

    SE1->(DbGoTo(nRecSE1))
    If SE1->(Eof()) .Or. SE1->(Deleted())
        Return {.F., "Título não localizado no Financeiro."}
    EndIf
    If SE1->E1_SALDO == SE1->E1_VALOR
        Return {.F., "Título sem baixa: não há liquidação para estornar."}
    EndIf

    If nRecP56 > 0
        P56->(DbGoTo(nRecP56))
        If !Empty(P56->P56_USUCOM)
            Return {.F., "Lançamento compensado não pode ter a liquidação estornada."}
        EndIf
        nAcao       := F11AcaoIdx(P56->P56_ACAO)
        cBanco      := P56->P56_E1BANC
        cAgencia    := P56->P56_E1AGEN
        cConta      := P56->P56_E1CONT
        cMotBx      := P56->P56_MOTBAI
    EndIf
    If Empty(cMotBx)
        aSE5        := F11UltBx()
        If !Empty(aSE5)
            cBanco  := aSE5[1]
            cAgencia:= aSE5[2]
            cConta  := aSE5[3]
            cMotBx  := aSE5[4]
        EndIf
    EndIf

    aAdd(aBaixa, {"E1_FILIAL"   , SE1->E1_FILIAL    , Nil})
    aAdd(aBaixa, {"E1_PREFIXO"  , SE1->E1_PREFIXO   , Nil})
    aAdd(aBaixa, {"E1_NUM"      , SE1->E1_NUM       , Nil})
    aAdd(aBaixa, {"E1_PARCELA"  , SE1->E1_PARCELA   , Nil})
    aAdd(aBaixa, {"E1_TIPO"     , SE1->E1_TIPO      , Nil})
    aAdd(aBaixa, {"E1_VALOR"    , SE1->E1_VALOR     , Nil})
    aAdd(aBaixa, {"AUTMOTBX"    , cMotBx            , Nil})
    aAdd(aBaixa, {"AUTBANCO"    , cBanco            , Nil})
    aAdd(aBaixa, {"AUTAGENCIA"  , cAgencia          , Nil})
    aAdd(aBaixa, {"AUTCONTA"    , cConta            , Nil})
    aAdd(aBaixa, {"AUTDTBAIXA"  , dDataBase         , Nil})
    aAdd(aBaixa, {"AUTDTCREDITO", dDataBase         , Nil})
    aAdd(aBaixa, {"AUTJUROS"    , 0                 , Nil, .T.})
    aAdd(aBaixa, {"AUTVALREC"   , SE1->E1_VALOR     , Nil})

    Begin Transaction

        lEIC09Mot   := .T.
        F11Fina070(aBaixa, 5)
        lEIC09Mot   := .F.

        SE1->(DbGoTo(nRecSE1))
        If lMsErroAuto .Or. SE1->E1_SALDO <> SE1->E1_VALOR
            cMsg    := IIf(lMsErroAuto, F11AutoLog(), "O Financeiro não cancelou a baixa do título.")
            DisarmTransaction()
        Else
            If nRecP56 > 0
                P56->(DbGoTo(nRecP56))
                RecLock("P56", .F.)
                    P56->P56_DATELQ := dDataBase
                    P56->P56_USUELQ := RetCodUsr()
                    P56->P56_CONTRA := ""
                    P56->P56_E1BANC := ""
                    P56->P56_E1AGEN := ""
                    P56->P56_E1CONT := ""
                    //P56_E1XREF fica: é a Referência digitada na inclusão (11/11/2026)
                    P56->P56_MOTBAI := ""
                    P56->P56_E1TAXA := 0
                    P56->P56_BXHIST := ""
                    P56->P56_OBSLIQ := ""
                    P56->P56_E1BAIX := CToD("")
                    P56->P56_USUBAI := ""
                P56->(MsUnLock())
            EndIf

            oTit    := F11DadTit(nRecSE1, nRecP56)
            nGrv    := U_F0121912("GRAVA", "ET", nAcao, oTit, "Cancelamento da baixa")
            If nGrv < 0
                cMsg := "Falha ao gravar o rastro (P55). O estorno foi desfeito." + " " + U_F0121912("ULTERRO")
                DisarmTransaction()
            Else
                lOk  := .T.
            EndIf
        EndIf

    End Transaction

    If ValType(oTit) $ "OJ"
        FreeObj(oTit)
    EndIf

Return {lOk, cMsg}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11UltBx
            Banco, agência, conta e motivo da última baixa do título (SE1
            posicionado) na SE5.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     array, {cBanco, cAgencia, cConta, cMotBx} ou {} se não achou
/*/
//-------------------------------------------------------------------
Static Function F11UltBx()
    Local aRet      := {}
    Local cAlias    := ""
    Local cQuery    := ""

    cQuery          := " SELECT SE5.E5_BANCO, SE5.E5_AGENCIA, SE5.E5_CONTA, SE5.E5_MOTBX, SE5.E5_SEQ "
    cQuery          += "   FROM " + RetSqlName("SE5") + " SE5 "
    cQuery          += "  WHERE SE5.E5_FILIAL  = '" + xFilial("SE5") + "' "
    cQuery          += "    AND SE5.E5_PREFIXO = '" + SE1->E1_PREFIXO + "' "
    cQuery          += "    AND SE5.E5_NUMERO  = '" + SE1->E1_NUM + "' "
    cQuery          += "    AND SE5.E5_PARCELA = '" + SE1->E1_PARCELA + "' "
    cQuery          += "    AND SE5.E5_TIPO    = '" + SE1->E1_TIPO + "' "
    cQuery          += "    AND SE5.E5_CLIFOR  = '" + SE1->E1_CLIENTE + "' "
    cQuery          += "    AND SE5.E5_LOJA    = '" + SE1->E1_LOJA + "' "
    cQuery          += "    AND SE5.E5_RECPAG  = 'R' "
    cQuery          += "    AND SE5.E5_SITUACA <> 'C' "
    cQuery          += "    AND SE5.D_E_L_E_T_ = ' ' "
    cQuery          += "  ORDER BY SE5.E5_SEQ DESC "
    cAlias          := MPSysOpenQuery(ChangeQuery(cQuery))
    If (cAlias)->(!Eof())
        aRet        := {(cAlias)->E5_BANCO, (cAlias)->E5_AGENCIA, (cAlias)->E5_CONTA, (cAlias)->E5_MOTBX}
    EndIf
    (cAlias)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F11VlrBx
            Chamado 001055 (Érika, 09/12/2026): taxa e valor em R$ da liquidação
            do título, para as telas de estorno. Taxa: a contratada gravada na
            liquidação (P56_E1TAXA) ou, sem ela, a da baixa no Financeiro (SE5).
            Valor em R$: o da baixa no Financeiro (E5_VALOR, moeda nacional) ou,
            sem a baixa, valor do título x taxa. Título em R$: taxa 1.
@type       Static Function
@author     Joni
@since      09/12/2026
@param      nRecSE1, numeric, RecNo do título
@param      nRecP56, numeric, RecNo da P56 (Nil = procura; 0 = sem P56)
@return     array, {nTaxa, nValorR$} ({0, 0} sem título)
/*/
//-------------------------------------------------------------------
Static Function F11VlrBx(nRecSE1, nRecP56)
    Local aAreaE1   := SE1->(GetArea())
    Local aAreaP56  := P56->(GetArea())
    Local cAlias    := ""
    Local cQuery    := ""
    Local nTaxa     := 0
    Local nValRS    := 0
    Local nTaxaE5   := 0
    Local nValE5    := 0

    Default nRecSE1 := 0

    If nRecSE1 <= 0
        Return {0, 0}
    EndIf
    If nRecP56 == Nil
        nRecP56     := F11P56Tit(nRecSE1)
    EndIf

    SE1->(DbGoTo(nRecSE1))
    If SE1->(Eof())
        RestArea(aAreaP56)
        RestArea(aAreaE1)
        Return {0, 0}
    EndIf

    If SE1->E1_MOEDA <= 1
        nTaxa       := 1
        nValRS      := SE1->E1_VALOR
    Else
        If nRecP56 > 0
            P56->(DbGoTo(nRecP56))
            If !P56->(Eof())
                nTaxa := P56->P56_E1TAXA
            EndIf
        EndIf

        //Última baixa do título que não foi cancelada (valor principal)
        cQuery      := " SELECT SE5.E5_VALOR, SE5.E5_TXMOEDA, SE5.E5_SEQ "
        cQuery      += "   FROM " + RetSqlName("SE5") + " SE5 "
        cQuery      += "  WHERE SE5.E5_FILIAL  = '" + xFilial("SE5") + "' "
        cQuery      += "    AND SE5.E5_PREFIXO = '" + SE1->E1_PREFIXO + "' "
        cQuery      += "    AND SE5.E5_NUMERO  = '" + SE1->E1_NUM + "' "
        cQuery      += "    AND SE5.E5_PARCELA = '" + SE1->E1_PARCELA + "' "
        cQuery      += "    AND SE5.E5_TIPO    = '" + SE1->E1_TIPO + "' "
        cQuery      += "    AND SE5.E5_CLIFOR  = '" + SE1->E1_CLIENTE + "' "
        cQuery      += "    AND SE5.E5_LOJA    = '" + SE1->E1_LOJA + "' "
        cQuery      += "    AND SE5.E5_RECPAG  = 'R' "
        cQuery      += "    AND SE5.E5_TIPODOC IN ('VL','BA') "
        cQuery      += "    AND SE5.E5_SITUACA <> 'C' "
        cQuery      += "    AND SE5.D_E_L_E_T_ = ' ' "
        cQuery      += "  ORDER BY SE5.E5_SEQ DESC "
        cAlias      := MPSysOpenQuery(ChangeQuery(cQuery))
        If (cAlias)->(!Eof())
            nValE5  := (cAlias)->E5_VALOR
            nTaxaE5 := (cAlias)->E5_TXMOEDA
        EndIf
        (cAlias)->(DbCloseArea())

        If nTaxa <= 0
            nTaxa   := nTaxaE5
        EndIf
        If nValE5 > 0
            nValRS  := nValE5
        Else
            nValRS  := Round(SE1->E1_VALOR * nTaxa, 2)
        EndIf
    EndIf

    RestArea(aAreaP56)
    RestArea(aAreaE1)

Return {nTaxa, nValRS}

//-------------------------------------------------------------------
/*/{Protheus.doc} F11EmEIC09
            A rotina automática em execução foi chamada pelo motor do EIC09?
            (variável Private lEIC09Mot, ligada antes de cada FINA040/FINA070 e
            desligada depois). Não usa Type("lMsErroAuto"), que o F040BLQ_PE já
            usa para o DealerNet.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     logical, .T. se é o EIC09
/*/
//-------------------------------------------------------------------
Static Function F11EmEIC09()
Return Type("lEIC09Mot") == "L" .And. lEIC09Mot

//-------------------------------------------------------------------
/*/{Protheus.doc} F11Trava
            Trava do SIGAFIN: título gerado pelo Claim, Garantia e Reembolso (antes Controle Fin Import)
            (E1_ORIGEM = F0121910, SE1 posicionado) só é movimentado pelo EIC09.
            Títulos da LSMW e do Repatriamento não têm trava (P-28/P-14).
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cOperacao, character, texto da operação para a mensagem
@param      cHelpId, character, código do Help (nome do PE)
@return     logical, .T. libera; .F. bloqueia (com Help)
/*/
//-------------------------------------------------------------------
Static Function F11Trava(cOperacao, cHelpId)
    Local lRet      := .T.

    Default cOperacao := "movimentado"
    Default cHelpId   := "F0121911"

    If AllTrim(SE1->E1_ORIGEM) == F11_ORIGEM .And. !F11EmEIC09()
        lRet        := .F.
        Help(,, cHelpId,, "O título " + AllTrim(SE1->E1_PREFIXO) + " " + AllTrim(SE1->E1_NUM) + " é controlado pela " + ;
            "Importação (Claim, Garantia e Reembolso) e não pode " + IIf(Lower(Left(cOperacao, 4)) == "ter ", "", "ser ") + cOperacao + ;
            " pelo Financeiro.", 1, 0,,,,,, ;
            {"Peça ao setor de Importação para fazer a operação em SIGAEIC > Atualizações > Claim, Garantia e Reembolso."})
    EndIf

Return lRet
