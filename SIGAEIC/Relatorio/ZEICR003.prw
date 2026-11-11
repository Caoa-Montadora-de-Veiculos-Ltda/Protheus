#include "totvs.ch"
#include "rptdef.ch"

#define ZE_INGLES       1
#define ZE_PORTUGUES    2
#define ZE_SIM          "1SY"

// Área útil da página (coordenadas legadas - lAdjustToLegacy)
#define ZE_ESQ          50
#define ZE_DIR          2300
#define ZE_TOPO         60
#define ZE_LIN_MAX      3250
#define ZE_COL_PAGINA   2450
#define ZE_ALT_TEXTO    100

// Altura das linhas de texto
#define ZE_H_EMP        46      // 10 pt (cabeçalho da empresa)
#define ZE_H_INF        36      // 8 pt (demais textos)
#define ZE_PAD          5       // espaçamento interno dos quadros

// Colunas dos quadros de informação (proporções do EICPO151.APH: 30% / 50% / 5% / 15%)
#define ZE_X_ROT        60      // rótulo
#define ZE_X_VAL        725     // valor
#define ZE_X_ROT2       1850    // rótulo à direita (Tel./Fax/Data)
#define ZE_X_VAL2       1962    // valor à direita
#define ZE_X_MEIO       1175    // número/data do PO (rótulo termina aqui)
#define ZE_X_TOT_ROT    1625    // rótulos dos totais terminam aqui (70%)
#define ZE_X_TOT_VAL    2290    // valores dos totais terminam aqui

// Largura média de um caractere em 8 pt (para quebra de linha dentro das células)
#define ZE_LARG_CHAR    18

// Tamanho do TFont: com lAdjustToLegacy o PDF sai com ~0,903*N - 2,7 pt (medido: 8 -> 4,5 pt; 10 -> 6,3 pt)
#define ZE_FNT_EMP      14      // ~10 pt no PDF (cabeçalho da empresa)
#define ZE_FNT_INF      12      // ~8 pt no PDF (demais textos)

// Linhas desenhadas em traços paralelos de 1 unidade (~0,25 pt cada) para ~0,7 pt de espessura
#define ZE_TRACOS       3

// Índices do array de fontes
#define FNT_EMP_N       1   // Times New Roman 10 negrito
#define FNT_EMP         2   // Times New Roman 10
#define FNT_TIT         3   // Times New Roman 08 negrito
#define FNT_INF         4   // Times New Roman 08

// Alinhamento horizontal do SayAlign (FWMSPrinter)
#define ALN_ESQ         0
#define ALN_DIR         1
#define ALN_CEN         2

Static aZMarcados := {}
Static oZPrn      := Nil
Static aZFonte    := {}
Static aZSM0      := {}
Static aZColItem  := {}
Static nZLin      := 0
Static nZIdioma   := 1
Static nZTotal    := 0
Static nZCont     := 0
Static cZPictPo   := ""
Static cZPictQtd  := ""
Static cZPictPrc  := ""
Static cZPictCom  := ""
Static cZPictPer  := ""
Static lZIdCli    := .F.
Static lZIdEmpr   := .F.
Static lZProfAvg  := .F.
Static lZLoja     := .F.
Static lZCompEnd  := .F.
Static lZPartN    := .F.

/*/{Protheus.doc} ZEICR003
Emissão do Purchase Order (PO) do SIGAEIC com a classe FWMSPrinter (PDF), reproduzindo o
layout do EICPO151 (PO151Imp), cuja impressão padrão (HTML + Web-Agent) não abre o PDF.
Mantém o browse de seleção dos POs (SW2) e a escolha do idioma.
@type User Function
@author Felizardo Luiz
@since 19/10/2026
@version 2.0
@return Nil
/*/
User Function ZEICR003()
    Private cCadastro := "Seleção de Purchase Order"
    Private aRotina   := zMenuDef()
    Private cMarca    := GetMark()
    Private lInverte  := .F.
    Private bZMarca   := {|| zMarca() }
    Private bZImprime := {|| zSelIdioma() }

    aZMarcados := {}
    cZPictPo   := AllTrim(X3Picture("W2_PO_NUM"))

    DbSelectArea("SW2")
    SW2->(MarkBrow("SW2", "W2_OK", , , , cMarca, , , , , "Eval(bZMarca)"))
Return Nil

/*/{Protheus.doc} zMenuDef
Menu do browse de seleção dos POs.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@return array, opções do menu (aRotina)
/*/
Static Function zMenuDef()
    Local aMenu := {}

    aAdd(aMenu, {"Pesquisar", "AxPesqui"       , 0, 1})
    aAdd(aMenu, {"Emissão"  , "Eval(bZImprime)", 0, 0})
Return aMenu

/*/{Protheus.doc} zMarca
Marca/desmarca o PO posicionado e controla a lista de registros marcados.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@return Nil
/*/
Static Function zMarca()
    Local nPos := aScan(aZMarcados, SW2->(RecNo()))

    If SoftLock("SW2")
        If SW2->W2_OK == cMarca
            SW2->W2_OK := ""
            If nPos > 0
                aDel(aZMarcados, nPos)
                aSize(aZMarcados, Len(aZMarcados) - 1)
            EndIf
        Else
            SW2->W2_OK := cMarca
            If nPos == 0
                aAdd(aZMarcados, SW2->(RecNo()))
            EndIf
        EndIf
    EndIf
Return Nil

/*/{Protheus.doc} zSelIdioma
Janela modal para seleção do idioma de impressão (Inglês / Idioma Corrente) e disparo do relatório.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@return Nil
/*/
Static Function zSelIdioma()
    Local oModal   := Nil
    Local oPanel   := Nil
    Local nOpcao   := ZE_INGLES
    Local lConfirm := .F.

    oModal := FWDialogModal():New()
    oModal:SetBackground(.T.)
    oModal:SetTitle("Selecione o idioma para impressão do relatório")
    oModal:SetEscClose(.T.)
    oModal:SetSize(130, 260)
    oModal:EnableFormBar(.T.)
    oModal:CreateDialog()

    oPanel := oModal:GetPanelMain()
    oModal:CreateFormBar()

    TSay():New(010, 010, {|| "Idioma:"}, oPanel, , , , , , .T.)
    TRadMenu():New(022, 010, {"Inglês", "Idioma Corrente"}, {|u| nOpcao := zRadio(u, nOpcao)}, oPanel, , , , , , , , 120, 30, , , , .T.)

    oModal:AddButton("Cancelar" , {|| oModal:DeActivate() }, "Cancelar" , , .T., .F., .F.)
    oModal:AddButton("Confirmar", {|| lConfirm := .T., oModal:DeActivate() }, "Confirmar", , .T., .F., .T.)

    oModal:Activate()

    If lConfirm
        nZIdioma := nOpcao
        zRelat()
    EndIf
Return Nil

/*/{Protheus.doc} zRadio
Bloco get/set do TRadMenu sem IF inline: devolve a opção recebida ou mantém a atual.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param xNovo, variant, opção selecionada (Nil quando o componente só lê o valor)
@param nAtual, numeric, opção atual
@return numeric, opção a manter
/*/
Static Function zRadio(xNovo, nAtual)
    Local nRet := nAtual

    If ValType(xNovo) == "N"
        nRet := xNovo
    EndIf
Return nRet

/*/{Protheus.doc} zRelat
Cria o FWMSPrinter (PDF), imprime os POs marcados e abre o PDF gerado.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@return Nil
/*/
Static Function zRelat()
    Local cArquivo := ""

    If Len(aZMarcados) == 0
        MsgInfo("Não foi selecionado nenhum processo para impressão.", "Atenção")
        Return Nil
    EndIf

    // Parâmetros, pictures e estruturas lidos uma única vez
    lZIdCli   := AllTrim(SuperGetMV("MV_ID_CLI" , .F., "N")) == "S"
    lZIdEmpr  := AllTrim(SuperGetMV("MV_ID_EMPR", .F., "N")) == "S"
    lZProfAvg := ChkFile("EYZ") .And. ChkFile("EW0") .And. SuperGetMV("MV_AVG0186", .F., .F.)
    lZLoja    := EICLoja()
    lZCompEnd := SYT->(FieldPos("YT_COMPEND")) > 0
    lZPartN   := SW3->(FieldPos("W3_PART_N")) > 0
    aZSM0     := FWSM0Util():GetSM0Data(, , {"M0_NOME", "M0_ENDCOB", "M0_CIDCOB", "M0_ESTCOB", "M0_CEPCOB"})
    cZPictQtd := E_TrocaVP(nZIdioma, X3Picture("W3_QTDE"))
    cZPictPrc := E_TrocaVP(nZIdioma, X3Picture("W3_PRECO"))
    cZPictCom := E_TrocaVP(nZIdioma, X3Picture("W2_VAL_COM"))
    cZPictPer := E_TrocaVP(nZIdioma, X3Picture("W2_PER_COM"))

    // Colunas da grade de itens: {início, fim}
    aZColItem := { {50, 126}, {126, 270}, {270, 349}, {349, 1271}, {1271, 1800}, {1800, 1960}, {1960, 2120}, {2120, 2300} }

    // lAdjustToLegacy = .T.: coordenadas na escala TMSPrinter (página com ~2300 de largura)
    cArquivo := "PO_" + DToS(Date()) + "_" + StrTran(Time(), ":", "")
    oZPrn    := FWMSPrinter():New(cArquivo, IMP_PDF, .T., , .T., , , , , , , .T.)
    oZPrn:SetResolution(72)
    oZPrn:SetPortrait()
    oZPrn:SetPaperSize(9) // A4
    oZPrn:SetMargin(0, 0, 0, 0)
    oZPrn:cPathPDF := GetTempPath()

    aZFonte := { ;
        TFont():New("Times New Roman", , ZE_FNT_EMP, , .T.), ;
        TFont():New("Times New Roman", , ZE_FNT_EMP, , .F.), ;
        TFont():New("Times New Roman", , ZE_FNT_INF, , .T.), ;
        TFont():New("Times New Roman", , ZE_FNT_INF, , .F.) }

    Processa({|| zDetalhe() }, "Impressão de PO", "Imprimindo...", .F.)

    oZPrn:Preview()

    FreeObj(oZPrn) // FWMSPrinter não possui método Destroy()
    oZPrn      := Nil
    aZFonte    := {}
    aZMarcados := {}

    SW2->(DbGoTop())
Return Nil

/*/{Protheus.doc} zDetalhe
Imprime cada PO marcado em páginas próprias e marca o PO como emitido.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@return Nil
/*/
Static Function zDetalhe()
    Local cFilSW3 := xFilial("SW3")
    Local nI      := 0

    ProcRegua(Len(aZMarcados))

    For nI := 1 To Len(aZMarcados)
        SW2->(DbGoTo(aZMarcados[nI]))
        IncProc("Imprimindo PO " + AllTrim(SW2->W2_PO_NUM) + "...")

        oZPrn:StartPage()
        nZLin   := ZE_TOPO
        nZTotal := 0
        nZCont  := 0

        zCabec()
        zCabItens()

        SW3->(DbSetOrder(1))
        SW3->(DbSeek(cFilSW3 + SW2->W2_PO_NUM))
        While SW3->(!Eof()) .And. SW3->W3_FILIAL == cFilSW3 .And. SW3->W3_PO_NUM == SW2->W2_PO_NUM
            If SW3->W3_SEQ == 0
                zItem()
            EndIf
            SW3->(DbSkip())
        EndDo

        zTotais()
        zRodape()

        oZPrn:EndPage()

        // Atualiza o flag de PO emitido e desmarca o registro
        If RecLock("SW2", .F.)
            SW2->W2_EMITIDO := "S"
            SW2->W2_OK      := ""
            SW2->(MsUnLock())
        EndIf
    Next nI
Return Nil

/*/{Protheus.doc} zQuebra
Inicia nova página quando a altura informada não couber na página atual.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param nAltura, numeric, altura que será impressa
@param lCabItens, logical, repete o cabeçalho da grade de itens na nova página
@return logical, .T. se houve quebra de página
/*/
Static Function zQuebra(nAltura, lCabItens)
    Local lQuebra := nZLin + nAltura > ZE_LIN_MAX

    If lQuebra
        oZPrn:EndPage()
        oZPrn:StartPage()
        nZLin := ZE_TOPO
        If lCabItens
            zCabItens()
        EndIf
    EndIf
Return lQuebra

/*/{Protheus.doc} zCabec
Imprime o cabeçalho do PO: empresa/importador, número e data do pedido, quadro do fornecedor,
importador, proforma e condição de pagamento, e quadro de incoterms, transporte, destino e agente.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@return Nil
/*/
Static Function zCabec()
    Local cFilEYZ   := ""
    Local cComissao := ""
    Local cTermos   := ""
    Local cTel      := ""
    Local cFax      := ""
    Local aSX5      := {}
    Local aLinhas   := {}
    Local nTop      := 0
    Local nI        := 0
    Local lSeekEYZ  := .F.

    SA1->(DbSetOrder(1))
    SA1->(DbSeek(xFilial("SA1") + SW2->W2_CLIENTE + EICRetLoja("SW2", "W2_CLILOJ")))
    SY1->(DbSetOrder(1))
    SY1->(DbSeek(xFilial("SY1") + SW2->W2_COMPRA))
    SA2->(DbSetOrder(1))
    SA2->(DbSeek(xFilial("SA2") + SW2->W2_FORN + EICRetLoja("SW2", "W2_FORLOJ")))
    SYT->(DbSetOrder(1))
    SYT->(DbSeek(xFilial("SYT") + SW2->W2_IMPORT))
    SY6->(DbSetOrder(1))
    SY6->(DbSeek(xFilial("SY6") + SW2->W2_COND_PA + Str(SW2->W2_DIAS_PA, 3, 0)))
    SY9->(DbSetOrder(2))
    SY9->(DbSeek(xFilial("SY9") + SW2->W2_DEST))
    SY4->(DbSetOrder(1))
    SY4->(DbSeek(xFilial("SY4") + SW2->W2_AGENTE))
    SYQ->(DbSetOrder(1))
    SYQ->(DbSeek(xFilial("SYQ") + SW2->W2_TIPO_EMB))

    // ---------------------------------------------------------------
    // Empresa / importador (centralizado, entre linhas)
    // ---------------------------------------------------------------
    zLinH(nZLin)
    nZLin += ZE_PAD

    If lZIdEmpr
        zSay(nZLin, 1175, AllTrim(zSM0("M0_NOME")), FNT_EMP_N, ALN_CEN)
        nZLin += ZE_H_EMP
        zSay(nZLin, 1175, AllTrim(zSM0("M0_ENDCOB")), FNT_EMP, ALN_CEN)
        nZLin += ZE_H_EMP
        zSay(nZLin, 1175, zJunta({zSM0("M0_CIDCOB"), zSM0("M0_ESTCOB"), zCep(zSM0("M0_CEPCOB"))}), FNT_EMP, ALN_CEN)
    Else
        zSay(nZLin, 1175, AllTrim(SYT->YT_NOME), FNT_EMP_N, ALN_CEN)
        nZLin += ZE_H_EMP
        zSay(nZLin, 1175, zEndImp(), FNT_EMP, ALN_CEN)
        nZLin += ZE_H_EMP
        zSay(nZLin, 1175, zJunta({SYT->YT_CIDADE, SYT->YT_ESTADO, zCep(SYT->YT_CEP)}), FNT_EMP, ALN_CEN)
    EndIf
    nZLin += ZE_H_EMP

    If lZIdCli
        cTel := AllTrim(SA1->A1_TEL)
        cFax := AllTrim(SA1->A1_FAX)
    Else
        cTel := AllTrim(SY1->Y1_TEL)
        cFax := AllTrim(SY1->Y1_FAX)
    EndIf
    If !Empty(cTel)
        zSay(nZLin, 1175, zLit("Tel.", "Fone") + ": " + cTel, FNT_EMP, ALN_CEN)
        nZLin += ZE_H_EMP
    EndIf
    If !Empty(cFax)
        zSay(nZLin, 1175, "Fax:" + cFax, FNT_EMP, ALN_CEN)
        nZLin += ZE_H_EMP
    EndIf

    zLinH(nZLin)
    nZLin += ZE_PAD

    // ---------------------------------------------------------------
    // Número, data e alteração do pedido
    // ---------------------------------------------------------------
    zLinMeio(zLit("Purchase Order Nr", "Número Pedido"), AllTrim(Transform(SW2->W2_PO_NUM, cZPictPo)))
    zLinMeio(zLit("Date", "Data"), zDataMes(SW2->W2_PO_DT))
    If !Empty(SW2->W2_NR_ALTE)
        zLinMeio(zLit("Revision Number", "Alteração Número"), StrZero(SW2->W2_NR_ALTE, 2))
        zLinMeio(zLit("Date", "Data"), zDataMes(SW2->W2_DT_ALTE))
    EndIf
    nZLin += ZE_PAD

    // ---------------------------------------------------------------
    // Quadro 1: fornecedor / importador / proforma / condição de pagamento
    // ---------------------------------------------------------------
    nTop := nZLin
    zLinH(nZLin)
    nZLin += ZE_PAD

    // Fornecedor e representante
    SYA->(DbSetOrder(1))
    SYA->(DbSeek(xFilial("SYA") + SA2->A2_PAIS))

    zLinInf(zLit("Supplier", "Fornecedor"), AllTrim(SA2->A2_NREDUZ) + " - " + zLit("Store", "Loja") + ": " + AllTrim(SA2->A2_LOJA))
    zLinInf(zLit("Address", "Endereço"), AllTrim(SA2->A2_END) + " " + AllTrim(SA2->A2_NR_END))
    If !Empty(SA2->A2_COMPLEM)
        zLinInf("", AllTrim(SA2->A2_COMPLEM))
    EndIf
    zLinInf("", zJunta({SA2->A2_MUN, SA2->A2_BAIRRO, SA2->A2_ESTADO, zLit(SYA->YA_PAIS_I, SYA->YA_DESCR)}))
    zLinInf("", AllTrim(Transform(SA2->A2_CEP, "@R 99999-999")))

    If Empty(SA2->A2_REPRES)
        zLinInf(zLit("Representative", "Representante"), zLit("None", "Não há"))
        cTel := AllTrim(SA2->A2_DDI) + " " + AllTrim(SA2->A2_DDD) + " " + AllTrim(SA2->A2_TEL)
        cFax := AllTrim(SA2->A2_DDI) + " " + AllTrim(SA2->A2_DDD) + " " + AllTrim(SA2->A2_FAX)
    Else
        zLinInf(zLit("Representative", "Representante"), AllTrim(SA2->A2_REPRES))
        cTel := AllTrim(SA2->A2_REPRTEL)
        cFax := AllTrim(SA2->A2_REPRFAX)
    EndIf
    zLinInf(zLit("Address", "Endereço"), AllTrim(SA2->A2_REPR_EN))

    If SW2->W2_COMIS $ ZE_SIM
        cComissao := SW2->W2_MOEDA + " " + Transform(SW2->W2_VAL_COM, cZPictCom) + " "
        If SW2->W2_TIP_COM == "1"
            cComissao += Transform(SW2->W2_PER_COM, cZPictPer) + "%"
        ElseIf SW2->W2_TIP_COM == "4"
            cComissao += AllTrim(SW2->W2_OUT_COM)
        EndIf
    EndIf
    zLinInf(zLit("Commission", "Comissão"), cComissao, zLit("Tel.", "Fone"), AllTrim(cTel))
    zLinInf(zLit("Contact", "Contato"), AllTrim(SA2->A2_CONTATO), "Fax", AllTrim(cFax))

    nZLin += ZE_PAD
    zLinH(nZLin)
    nZLin += ZE_PAD

    // Importador
    SYA->(DbSeek(xFilial("SYA") + SYT->YT_PAIS))
    zLinInf(zLit("Importer", "Importador"), AllTrim(SYT->YT_NOME))
    zLinInf("", zEndImp())
    zLinInf("", zJunta({SYT->YT_CIDADE, SYT->YT_ESTADO, SYA->YA_DESCR}))
    If !Empty(SYT->YT_CGC)
        zLinInf("", AllTrim(AvSX3("YT_CGC", 5)) + " " + Transform(AllTrim(SYT->YT_CGC), "@R 99.999.999/9999-99"))
    EndIf

    nZLin += ZE_PAD
    zLinH(nZLin)
    nZLin += ZE_PAD

    // Proforma (MV_AVG0186: .T. = manutenção de proformas - EYZ; .F. = capa do PO)
    If lZProfAvg
        cFilEYZ := xFilial("EYZ")
        EYZ->(DbSetOrder(2))
        lSeekEYZ := EYZ->(DbSeek(cFilEYZ + SW2->W2_PO_NUM))
    EndIf

    If lSeekEYZ
        nI := 0
        While EYZ->(!Eof()) .And. EYZ->EYZ_FILIAL == cFilEYZ .And. EYZ->EYZ_PO_NUM == SW2->W2_PO_NUM
            nI++
            If nI == 1
                zLinInf("Proforma Invoice", AllTrim(EYZ->EYZ_NR_PRO), zLit("Date", "Data"), zDataMes(EYZ->EYZ_DT_PRO))
            Else
                zLinInf("", AllTrim(EYZ->EYZ_NR_PRO), "", zDataMes(EYZ->EYZ_DT_PRO))
            EndIf
            EYZ->(DbSkip())
        EndDo
    Else
        zLinInf("Proforma Invoice", AllTrim(SW2->W2_NR_PRO), zLit("Date", "Data"), zDataMes(SW2->W2_DT_PRO))
    EndIf

    nZLin += ZE_PAD
    zLinH(nZLin)
    nZLin += ZE_PAD

    // Condição de pagamento (texto com quebra de linha)
    If nZIdioma == ZE_INGLES
        cTermos := MSMM(SY6->Y6_DESC_I, AvSX3("Y6_VM_DESI", 3))
    Else
        cTermos := MSMM(SY6->Y6_DESC_P, AvSX3("Y6_VM_DESP", 3))
    EndIf
    cTermos := StrTran(cTermos, CRLF, " ")
    aLinhas := zQuebraTxt(cTermos, ZE_X_TOT_VAL - ZE_X_VAL)
    For nI := 1 To Len(aLinhas)
        If nI == 1
            zLinInf(zLit("Terms of Payment", "Cond. pagamento"), aLinhas[nI])
        Else
            zLinInf("", aLinhas[nI])
        EndIf
    Next nI

    nZLin += ZE_PAD
    zLinH(nZLin)
    zLinV(nTop, nZLin, {ZE_ESQ, ZE_DIR})

    // ---------------------------------------------------------------
    // Quadro 2: incoterms, via de transporte, destino e agente
    // ---------------------------------------------------------------
    nTop := nZLin
    nZLin += ZE_PAD

    If nZIdioma == ZE_INGLES
        aSX5 := FWGetSX5("Y3", AllTrim(SubStr(SYQ->YQ_COD_DI, 1, 1)), "en")
    Else
        aSX5 := FWGetSX5("Y3", AllTrim(SubStr(SYQ->YQ_COD_DI, 1, 1)))
    EndIf

    zLinInf("Incoterms", AllTrim(SW2->W2_INCOTERMS) + " " + AllTrim(SW2->W2_COMPL_I))
    If Len(aSX5) > 0 .And. Len(aSX5[1]) > 3
        zLinInf(zLit("Mode of delivery", "Via Transporte"), AllTrim(aSX5[1][4]))
    Else
        zLinInf(zLit("Mode of delivery", "Via Transporte"), "")
    EndIf
    zLinInf(zLit("Destination", "Destino"), AllTrim(SW2->W2_DEST) + " - " + AllTrim(SY9->Y9_DESCR))
    zLinInf(zLit("Forwarder", "Agente"), AllTrim(SY4->Y4_NOME))

    nZLin += ZE_PAD
    zLinV(nTop, nZLin, {ZE_ESQ, ZE_DIR})
Return Nil

/*/{Protheus.doc} zCabItens
Imprime o cabeçalho da grade de itens (repetido a cada página).
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@return Nil
/*/
Static Function zCabItens()
    Local aTit  := {}
    Local nAlt  := (2 * ZE_H_INF) + (2 * ZE_PAD)
    Local nI    := 0

    aAdd(aTit, {zLit("It", "IT")                , "Nb"})
    aAdd(aTit, {zLit("Quantity", "Quantidade")  , ""})
    aAdd(aTit, {zLit("Unit", "Unidade")         , ""})
    aAdd(aTit, {zLit("Description", "Descrição"), ""})
    aAdd(aTit, {zLit("Manufacturer", "Fabricante"), ""})
    aAdd(aTit, {zLit("Unit", "Preço")           , zLit("Price", "Unitário")})
    aAdd(aTit, {zLit("Amount", "Total")         , AllTrim(SW2->W2_MOEDA)})
    aAdd(aTit, {zLit("Req. Ship", "Data Prev.") , zLit("Date", "Embarque")})

    zLinH(nZLin)
    For nI := 1 To Len(aTit)
        If Empty(aTit[nI][2])
            zSayCel(nZLin + Int((nAlt - ZE_H_INF) / 2), nI, aTit[nI][1], FNT_TIT, ALN_CEN)
        Else
            zSayCel(nZLin + ZE_PAD, nI, aTit[nI][1], FNT_TIT, ALN_CEN)
            zSayCel(nZLin + ZE_PAD + ZE_H_INF, nI, aTit[nI][2], FNT_TIT, ALN_CEN)
        EndIf
    Next nI
    zGradeItem(nAlt)
Return Nil

/*/{Protheus.doc} zItem
Imprime o item do PO posicionado no SW3, com quebra de texto dentro das células.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@return Nil
/*/
Static Function zItem()
    Local cDescr   := ""
    Local cFabr    := ""
    Local cFabLoj  := ""
    Local cForLoj  := ""
    Local cPartN   := ""
    Local aDescr   := {}
    Local aFabr    := {}
    Local aValores := {}
    Local nLinhas  := 0
    Local nAlt     := 0
    Local nI       := 0
    Local lSeekSA2 := .F.
    Local lSeekSYG := .F.
    Local lSeekSA5 := .F.

    SA2->(DbSetOrder(1))
    lSeekSA2 := SA2->(DbSeek(xFilial("SA2") + SW3->W3_FABR + EICRetLoja("SW3", "W3_FABLOJ")))
    SYG->(DbSetOrder(1))
    lSeekSYG := SYG->(DbSeek(xFilial("SYG") + SW2->W2_IMPORT + SW3->W3_FABR + EICRetLoja("SW3", "W3_FABLOJ") + SW3->W3_COD_I))
    SB1->(DbSetOrder(1))
    SB1->(DbSeek(xFilial("SB1") + SW3->W3_COD_I))
    SA5->(DbSetOrder(3))
    lSeekSA5 := EICSFabFor(xFilial("SA5") + SW3->W3_COD_I + SW3->W3_FABR + SW3->W3_FORN, EICRetLoja("SW3", "W3_FABLOJ"), EICRetLoja("SW3", "W3_FORLOJ"))

    // Descrição + part number + part number do fornecedor + part number opcional + registro no ministério
    If nZIdioma == ZE_INGLES
        cDescr := MSMM(SB1->B1_DESC_I)
    Else
        cDescr := MSMM(SB1->B1_DESC_P)
    EndIf
    aDescr := zQuebraTxt(cDescr, aZColItem[4][2] - aZColItem[4][1])

    If lZPartN
        cPartN := AllTrim(SW3->W3_PART_N)
        If !Empty(cPartN)
            aAdd(aDescr, cPartN)
        EndIf
    EndIf
    If lSeekSA5 .And. !Empty(SA5->A5_CODPRF) .And. AllTrim(SA5->A5_CODPRF) != cPartN
        aAdd(aDescr, AllTrim(SA5->A5_CODPRF))
    EndIf
    If lSeekSA5 .And. !Empty(SA5->A5_PARTOPC)
        zAddTxt(aDescr, zQuebraTxt(AllTrim(SA5->A5_PARTOPC), aZColItem[4][2] - aZColItem[4][1]))
    EndIf
    If lSeekSYG .And. !Empty(SYG->YG_REG_MIN)
        aAdd(aDescr, AllTrim(SYG->YG_REG_MIN))
    EndIf

    // Fabricante e loja
    If lSeekSA2
        cFabr := AllTrim(SA2->A2_NREDUZ)
        If lZLoja
            cFabr += Space(2) + " - " + zLit("Store", "Loja") + ": " + AllTrim(SA2->A2_LOJA)
        EndIf
    EndIf
    aFabr := zQuebraTxt(cFabr, aZColItem[5][2] - aZColItem[5][1])

    If lZLoja
        cFabLoj := SW3->W3_FABLOJ
        cForLoj := SW3->W3_FORLOJ
    EndIf

    nZCont++
    aValores := { ;
        StrZero(nZCont, 3), ;
        Transform(SW3->W3_QTDE, cZPictQtd), ;
        AllTrim(BUSCA_UM(SW3->W3_COD_I + SW3->W3_FABR + SW3->W3_FORN, SW3->W3_CC + SW3->W3_SI_NUM, cFabLoj, cForLoj)), ;
        "", ;
        "", ;
        AllTrim(Transform(SW3->W3_PRECO, cZPictPrc)), ;
        AllTrim(Transform(Round(SW3->W3_QTDE * SW3->W3_PRECO, 2), E_TrocaVP(nZIdioma, "@E 999,999,999,999.99"))), ;
        zDataMes(SW3->W3_DT_EMB) }

    nLinhas := Max(Max(Len(aDescr), Len(aFabr)), 1)
    nAlt    := (nLinhas * ZE_H_INF) + (2 * ZE_PAD)

    zQuebra(nAlt, .T.)

    // Colunas de uma linha ficam centralizadas na vertical
    For nI := 1 To Len(aValores)
        If nI <> 4 .And. nI <> 5
            zSayCel(nZLin + Int((nAlt - ZE_H_INF) / 2), nI, AllTrim(aValores[nI]), FNT_INF, ALN_ESQ)
        EndIf
    Next nI
    zSayLin(nZLin + Int((nAlt - Len(aDescr) * ZE_H_INF) / 2), 4, aDescr)
    zSayLin(nZLin + Int((nAlt - Len(aFabr) * ZE_H_INF) / 2), 5, aFabr)

    zGradeItem(nAlt)

    nZTotal := DI500Trans(nZTotal + SW3->W3_QTDE * SW3->W3_PRECO, 2)
Return Nil

/*/{Protheus.doc} zTotais
Imprime o quadro de totais: total dos itens, despesas, seguro, desconto e total no incoterm/moeda.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@return Nil
/*/
Static Function zTotais()
    Local nTotGeral := 0
    Local nSeguro   := 0
    Local nTop      := 0
    Local cPict     := E_TrocaVP(nZIdioma, "@E 999,999,999,999.99")
    Local cPictTot  := E_TrocaVP(nZIdioma, "@E 99,999,999,999,999.99")

    zQuebra((8 * ZE_H_INF) + (2 * ZE_PAD), .F.)
    nTop := nZLin
    nZLin += ZE_PAD

    // Seguro entra no total quando não estiver incluso no preço (W2_SEGINC <> 1)
    If SW2->W2_SEGINC != "1"
        nSeguro := SW2->W2_SEGURIN
    EndIf

    // Frete incluso (W2_FREINC = 1): despesas internas, embalagem e frete já estão no preço
    If SW2->W2_FREINC == "1"
        nTotGeral := DI500Trans((nZTotal + SW2->W2_OUT_DES) - SW2->W2_DESCONT + nSeguro, 2)
    Else
        nTotGeral := DI500Trans((nZTotal + SW2->W2_INLAND + SW2->W2_PACKING + SW2->W2_FRETEINT + SW2->W2_OUT_DES) - SW2->W2_DESCONT + nSeguro, 2)
    EndIf

    zLinTot("Total"                                          , Transform(Round(nZTotal, 2), cPictTot))
    zLinTot(zLit("Inland Charges" , "Despesas Internas")     , Transform(SW2->W2_INLAND   , cPict))
    zLinTot(zLit("Packing Charges", "Despesas Embalagem")    , Transform(SW2->W2_PACKING  , cPict))
    zLinTot(zLit("Int'l Freight"  , "Frete Internacional")   , Transform(SW2->W2_FRETEINT , cPict))
    zLinTot(zLit("Insurance"      , "Seguro")                , Transform(SW2->W2_SEGURIN  , cPict))
    zLinTot(zLit("Discount"       , "Desconto")              , Transform(SW2->W2_DESCONT  , cPict))
    zLinTot(zLit("Other Expen."   , "Outras Despesas")       , Transform(SW2->W2_OUT_DES  , cPict))
    zLinTot("Total " + AllTrim(SW2->W2_INCOTERMS) + " " + AllTrim(SW2->W2_MOEDA), Transform(DITrans(nTotGeral, 2), cPictTot))

    nZLin += ZE_PAD
    zLinH(nZLin)
    zLinV(nTop, nZLin, {ZE_ESQ, ZE_DIR})
Return Nil

/*/{Protheus.doc} zRodape
Imprime o quadro de observações e o quadro com o nome do cliente/comprador.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@return Nil
/*/
Static Function zRodape()
    Local aObs  := {}
    Local cNome := ""
    Local nAlt  := 0
    Local nTop  := 0

    // Observações (não quebra o quadro entre páginas, como no EICPO151)
    aObs := zQuebraTxt(MSMM(SW2->W2_OBS, 60), ZE_DIR - ZE_X_ROT - 20)
    nAlt := ((Len(aObs) + 1) * ZE_H_INF) + (2 * ZE_PAD)

    nZLin += ZE_H_INF
    zQuebra(nAlt, .F.)
    nTop := nZLin
    zLinH(nZLin)
    nZLin += ZE_PAD
    zSay(nZLin, ZE_X_ROT, zLit("Remarks", "Observações") + ":", FNT_TIT)
    nZLin += ZE_H_INF
    zSayLinX(nZLin, ZE_X_ROT, aObs)
    nZLin += Len(aObs) * ZE_H_INF + ZE_PAD
    zLinH(nZLin)
    zLinV(nTop, nZLin, {ZE_ESQ, ZE_DIR})

    // Cliente ou comprador
    If lZIdCli
        cNome := AllTrim(SA1->A1_NOME)
    Else
        cNome := AllTrim(SY1->Y1_NOME)
    EndIf

    nZLin += ZE_H_INF
    zQuebra(ZE_H_INF + (2 * ZE_PAD), .F.)
    nTop := nZLin
    zLinH(nZLin)
    nZLin += ZE_PAD
    zSay(nZLin, ZE_X_ROT, cNome, FNT_INF)
    nZLin += ZE_H_INF + ZE_PAD
    zLinH(nZLin)
    zLinV(nTop, nZLin, {ZE_ESQ, ZE_DIR})
Return Nil

/*/{Protheus.doc} zLinInf
Imprime uma linha de quadro de informação: rótulo (negrito) e valor, com par opcional à direita
(Tel./Fax/Data). A linha atual avança uma linha de texto.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param cRotulo, character, rótulo (vazio para linha de continuação)
@param cValor, character, valor
@param cRotulo2, character, rótulo à direita (opcional)
@param cValor2, character, valor à direita (opcional)
@return Nil
/*/
Static Function zLinInf(cRotulo, cValor, cRotulo2, cValor2)
    Default cRotulo2 := ""
    Default cValor2  := ""

    If !Empty(cRotulo)
        zSay(nZLin, ZE_X_ROT, cRotulo + ":", FNT_TIT)
    EndIf
    zSay(nZLin, ZE_X_VAL, cValor, FNT_INF)
    If !Empty(cRotulo2)
        zSay(nZLin, ZE_X_ROT2, cRotulo2 + ":", FNT_TIT)
    EndIf
    If !Empty(cValor2)
        zSay(nZLin, ZE_X_VAL2, cValor2, FNT_INF)
    EndIf
    nZLin += ZE_H_INF
Return Nil

/*/{Protheus.doc} zLinMeio
Imprime rótulo alinhado à direita até o meio da página e o valor logo após (número/data do PO).
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param cRotulo, character, rótulo
@param cValor, character, valor
@return Nil
/*/
Static Function zLinMeio(cRotulo, cValor)
    zSay(nZLin, ZE_X_MEIO, cRotulo + ":", FNT_TIT, ALN_DIR)
    zSay(nZLin, ZE_X_MEIO + 15, cValor, FNT_INF)
    nZLin += ZE_H_INF
Return Nil

/*/{Protheus.doc} zLinTot
Imprime uma linha do quadro de totais (rótulo à direita até 70% e valor à direita).
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param cRotulo, character, rótulo
@param cValor, character, valor formatado
@return Nil
/*/
Static Function zLinTot(cRotulo, cValor)
    zSay(nZLin, ZE_X_TOT_ROT, cRotulo + ":", FNT_TIT, ALN_DIR)
    zSay(nZLin, ZE_X_TOT_VAL, AllTrim(cValor), FNT_INF, ALN_DIR)
    nZLin += ZE_H_INF
Return Nil

/*/{Protheus.doc} zSayCel
Imprime um texto de uma linha dentro de uma coluna da grade de itens.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param nLin, numeric, linha
@param nCol, numeric, índice da coluna em aZColItem
@param cTexto, character, texto
@param nFonte, numeric, índice da fonte
@param nAlinha, numeric, ALN_ESQ ou ALN_CEN
@return Nil
/*/
Static Function zSayCel(nLin, nCol, cTexto, nFonte, nAlinha)
    Local nIni  := aZColItem[nCol][1] + ZE_PAD
    Local nLarg := aZColItem[nCol][2] - aZColItem[nCol][1] - (2 * ZE_PAD)

    oZPrn:SayAlign(nLin, nIni, cTexto, aZFonte[nFonte], nLarg, ZE_ALT_TEXTO, , nAlinha, 1)
Return Nil

/*/{Protheus.doc} zSayLin
Imprime várias linhas de texto dentro de uma coluna da grade de itens.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param nLin, numeric, linha inicial
@param nCol, numeric, índice da coluna em aZColItem
@param aLinhas, array, linhas de texto
@return Nil
/*/
Static Function zSayLin(nLin, nCol, aLinhas)
    Local nI := 0

    For nI := 1 To Len(aLinhas)
        zSayCel(nLin + ((nI - 1) * ZE_H_INF), nCol, aLinhas[nI], FNT_INF, ALN_ESQ)
    Next nI
Return Nil

/*/{Protheus.doc} zSayLinX
Imprime várias linhas de texto a partir de uma coluna livre.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param nLin, numeric, linha inicial
@param nCol, numeric, coluna
@param aLinhas, array, linhas de texto
@return Nil
/*/
Static Function zSayLinX(nLin, nCol, aLinhas)
    Local nI := 0

    For nI := 1 To Len(aLinhas)
        zSay(nLin + ((nI - 1) * ZE_H_INF), nCol, aLinhas[nI], FNT_INF)
    Next nI
Return Nil

/*/{Protheus.doc} zGradeItem
Desenha as linhas verticais da grade de itens e a linha inferior, e avança a linha atual.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param nAlt, numeric, altura da linha da grade
@return Nil
/*/
Static Function zGradeItem(nAlt)
    Local aCols := {}
    Local nI    := 0

    For nI := 1 To Len(aZColItem)
        aAdd(aCols, aZColItem[nI][1])
    Next nI
    aAdd(aCols, ZE_DIR)

    zLinV(nZLin, nZLin + nAlt, aCols)
    nZLin += nAlt
    zLinH(nZLin)
Return Nil

/*/{Protheus.doc} zSay
Imprime texto com alinhamento à esquerda, à direita (texto termina em nCol) ou centralizado em nCol.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@param nLin, numeric, linha (topo do texto)
@param nCol, numeric, coluna de referência
@param cTexto, character, texto
@param nFonte, numeric, índice da fonte em aZFonte
@param nAlinha, numeric, ALN_ESQ (padrão), ALN_DIR ou ALN_CEN
@return Nil
/*/
Static Function zSay(nLin, nCol, cTexto, nFonte, nAlinha)
    Local nIni  := nCol
    Local nLarg := 0

    Default nAlinha := ALN_ESQ

    Do Case
        Case nAlinha == ALN_DIR
            nIni  := ZE_ESQ
            nLarg := nCol - ZE_ESQ
        Case nAlinha == ALN_CEN
            nLarg := 2 * Min(nCol - ZE_ESQ, ZE_DIR - nCol)
            nIni  := nCol - Int(nLarg / 2)
        Otherwise
            nLarg := Max(ZE_COL_PAGINA - nCol, 100)
    EndCase

    oZPrn:SayAlign(nLin, nIni, cTexto, aZFonte[nFonte], nLarg, ZE_ALT_TEXTO, , nAlinha, 1)
Return Nil

/*/{Protheus.doc} zLinH
Linha horizontal de largura total.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param nLin, numeric, linha
@return Nil
/*/
Static Function zLinH(nLin)
    Local nI := 0

    For nI := 0 To ZE_TRACOS - 1
        oZPrn:Line(nLin + nI, ZE_ESQ, nLin + nI, ZE_DIR + ZE_TRACOS - 1)
    Next nI
Return Nil

/*/{Protheus.doc} zLinV
Linhas verticais entre duas linhas, nas colunas informadas.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param nTop, numeric, linha inicial
@param nBot, numeric, linha final
@param aCols, array, colunas
@return Nil
/*/
Static Function zLinV(nTop, nBot, aCols)
    Local nI := 0
    Local nJ := 0

    For nI := 1 To Len(aCols)
        For nJ := 0 To ZE_TRACOS - 1
            oZPrn:Line(nTop, aCols[nI] + nJ, nBot + ZE_TRACOS - 1, aCols[nI] + nJ)
        Next nJ
    Next nI
Return Nil

/*/{Protheus.doc} zQuebraTxt
Quebra um texto em linhas que caibam na largura informada (respeita quebras de linha do memo).
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param cTexto, character, texto
@param nLargura, numeric, largura disponível (coordenadas do relatório)
@return array, linhas não vazias
/*/
Static Function zQuebraTxt(cTexto, nLargura)
    Local aRet   := {}
    Local cLinha := ""
    Local nTam   := Max(Int((nLargura - (2 * ZE_PAD)) / ZE_LARG_CHAR), 5)
    Local nI     := 0

    For nI := 1 To MLCount(cTexto, nTam)
        cLinha := AllTrim(MemoLine(cTexto, nTam, nI))
        If !Empty(cLinha)
            aAdd(aRet, cLinha)
        EndIf
    Next nI
Return aRet

/*/{Protheus.doc} zAddTxt
Acrescenta as linhas de um array ao final de outro.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@param aDestino, array, array que recebe as linhas (por referência de objeto)
@param aOrigem, array, linhas a acrescentar
@return Nil
/*/
Static Function zAddTxt(aDestino, aOrigem)
    Local nI := 0

    For nI := 1 To Len(aOrigem)
        aAdd(aDestino, aOrigem[nI])
    Next nI
Return Nil

/*/{Protheus.doc} zLit
Retorna o literal conforme o idioma escolhido.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@param xIngles, variant, valor em inglês
@param xPortugues, variant, valor no idioma corrente
@return variant, valor do idioma selecionado
/*/
Static Function zLit(xIngles, xPortugues)
    Local xRet := xPortugues

    If nZIdioma == ZE_INGLES
        xRet := xIngles
    EndIf
Return xRet

/*/{Protheus.doc} zDataMes
Formata a data como "D Mmm AAAA" (ex.: 10 Jun 2021) no idioma escolhido.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@param dData, date, data
@return character, data formatada ou vazio
/*/
Static Function zDataMes(dData)
    Local cRet := ""
    Local cMes := ""

    If !Empty(dData)
        If nZIdioma == ZE_INGLES
            cMes := SubStr(CMonth(dData), 1, 3)
        Else
            cMes := SubStr(Nome_Mes(Month(dData)), 1, 3)
        EndIf
        cRet := cValToChar(Day(dData)) + " " + cMes + " " + cValToChar(Year(dData))
    EndIf
Return cRet

/*/{Protheus.doc} zEndImp
Endereço do importador (SYT): logradouro, complemento e número.
@type Static Function
@author Felizardo Luiz
@since 20/10/2026
@return character, endereço
/*/
Static Function zEndImp()
    Local cRet := AllTrim(SYT->YT_ENDE) + " "

    If lZCompEnd
        cRet += AllTrim(SYT->YT_COMPEND)
    EndIf
    If !Empty(SYT->YT_NR_END)
        cRet += ", " + AllTrim(Str(SYT->YT_NR_END, 6))
    EndIf
Return AllTrim(cRet)

/*/{Protheus.doc} zJunta
Junta as partes não vazias de um endereço separadas por " - ".
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@param aPartes, array, partes do endereço
@return character, endereço montado
/*/
Static Function zJunta(aPartes)
    Local cRet := ""
    Local nI   := 0

    For nI := 1 To Len(aPartes)
        If !Empty(aPartes[nI])
            If !Empty(cRet)
                cRet += " - "
            EndIf
            cRet += AllTrim(aPartes[nI])
        EndIf
    Next nI
Return cRet

/*/{Protheus.doc} zCep
Formata o CEP (99999-999); vazio quando não informado.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@param cCep, character, CEP
@return character, CEP formatado
/*/
Static Function zCep(cCep)
    Local cRet := ""

    If !Empty(cCep)
        cRet := Transform(cCep, "@R 99999-999")
    EndIf
Return cRet

/*/{Protheus.doc} zSM0
Retorna o valor de um campo da filial logada, lido via FWSM0Util no início do relatório.
@type Static Function
@author Felizardo Luiz
@since 19/10/2026
@param cCampo, character, nome do campo do SM0
@return character, conteúdo do campo ou vazio
/*/
Static Function zSM0(cCampo)
    Local cRet := ""
    Local nPos := aScan(aZSM0, {|x| x[1] == cCampo})

    If nPos > 0
        cRet := aZSM0[nPos][2]
    EndIf
Return cRet
