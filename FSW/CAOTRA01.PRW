#Include "PROTHEUS.CH"
#Include "DBTREE.CH"

/*/{Protheus.doc} CAOTRA01
description
@type function
@version
@author Luciano Garcia
@since 3/21/2025
@return variant, return_description
/*/
User Function CAOTRA01() // CAOEICM01

    Local aPedidos    := {}
//    Local aEmbarq     := {}
    Local nCont       := 1
  //  Local cBmp1       := "PMSEDT3"
    Local cBmp2       := "PMSDOC"
//    Local oButton1
    Private cCadastro := "Visualizar"
    Private oDlg
    Private oDBTree
    Private ASeek     := {}
    Private cItem     := "001"

    Static oDBTree1

    Private oPanel1

    Static oDlg

    DEFINE MSDIALOG oDlg TITLE "Tracking do Controle de Câmbio" FROM 000, 000  TO 365, 600 COLORS 0, 16777215 PIXEL // 400,600

    @ 020, 025 MSPANEL oPanel1 SIZE 247, 135 OF oDlg COLORS 0, 16777215 LOWERED
    // @ 165, 111 BUTTON oButton1 PROMPT "Sair" SIZE 075, 014 OF oDlg PIXEL ACTION(oDlg:End())

    SWB->(DBSetOrder(1))
    SF1->(DBSetOrder(1))
    SW6->(DBSetOrder(1))
    EW4->(DBSetOrder(1))
    SC1->(DBSetOrder(1))
    SC7->(DBSetOrder(1))
    SW2->(DBSetOrder(1))
    SE2->(DBSetOrder(1))
    SZ0->(DBSetOrder(1))

    //    DEFINE DBTREE oDBTree1 FROM 001, 001 TO 132, 246 OF oPanel1
    oDBTree := dbTree():New(20,25,160,280,oDlg,,,.T.) // Quadrado no qual as 7 opções aparecem
    odbtree:bldblclick := {|| CAOTRA02(odbtree:getcargo())}
 

    //-------------------------------------------------------------------------------------------------------------------------------------
    //--log SZO

    oDBTree:AddTree("Log de Alteração"+Space(24),.T.,,,,,"SZ0")
    SWB->(MsSeek(SWA->WA_FILIAL+SWA->WA_HAWB+SWA->WA_PO_DI))
    cFilSE2 := avkey(SubStr(SWB->WB_FILIAL, 1, 4), "Z0_FILIAL")
    SZ0->(MsSeek(xFilial("SZ0")+'SE2'+avkey(SWB->WB_HAWB, "Z0_CHAVE")))
    while SZ0->Z0_FILIAL = SWB->WB_FILIAL .AND. SZ0->Z0_TAB = "SE2" .AND. SZ0->Z0_CHAVE = avkey(SWB->WB_HAWB, "Z0_CHAVE") .and. SZ0->(!Eof())
        oDBTree:AddTreeItem(SZ0->Z0_CAMPO+"- "+ALLTRIM(SZ0->Z0_NOME),cBmp2,,cItem)
        aadd(aSeek,{cItem,"SZ0",SZ0->Z0_FILIAL+SZ0->Z0_ID}) 
        cItem := soma1(cItem)
        SZ0->(DBSkip())
    enddo 
    oDBTree:EndTree()



    //-------------------------------------------------------------------------------------------------------------------------------------
    /*
    oDBTree:AddTree("Nota Fiscal"+Space(24),.T.,,,,,"SF1")
    SWB->(MsSeek(SWA->WA_FILIAL+SWA->WA_HAWB+SWA->WA_PO_DI))
    while SWB->WB_FILIAL = SWA->WA_FILIAL .AND. SWB->WB_HAWB = SWA->WA_HAWB .AND. SWB->WB_PO_DI = SWA->WA_PO_DI .AND. SWB->(!EOF())
        SF1->(MsSeek(SWB->WB_FILIAL + SWB->WB_NUMDUP + SWB->WB_PREFIXO + SWB->WB_FORN + SWB->WB_LOJA + SWB->WB_TIPOTIT))
        while SF1->F1_FILIAL = SWB->WB_FILIAL .AND. SF1->F1_DOC = SWB->WB_NUMDUP .AND. SF1->F1_SERIE = SWB->WB_PREFIXO .AND. SF1->F1_FORNECE = SWB->WB_FORN .AND. SF1->F1_LOJA = SWB->WB_LOJA .AND. SF1->F1_TIPO = SWB->WB_TIPOTIT .AND. SF1->(!EOF())
            oDBTree:AddTreeItem("SF1-"+SF1->F1_DOC,,,"1.1")
            SF1->(DBSkip())
        enddo
        SWB->(DBSkip())
    enddo
    oDBTree:EndTree() 
    */

    /*
    //-----------------------------------------------------------------------------------------------------------------------------------
    oDBTree:AddTree("Purchase Order"+Space(24),.T.,,,,,"SW2")
    SWB->(MsSeek(SWA->WA_FILIAL+SWA->WA_HAWB+SWA->WA_PO_DI))
    while SWB->WB_FILIAL = SWA->WA_FILIAL .AND. SWB->WB_HAWB = SWA->WA_HAWB .AND. SWB->WB_PO_DI = SWA->WA_PO_DI .AND. SWB->(!EOF())
        SW2->(MsSeek(SWB->WB_FILIAL+SWB->WB_INVOICE))
        while SW2->W2_FILIAL = SWB->WB_FILIAL .AND. SW2->W2_PO_NUM = SWB->WB_INVOICE .AND. SW2->(!EOF())
            if (nPos := aScan(aPedidos, {|x| x[1]+x[2]==SW2->W2_FILIAL+SW2->W2_PO_SIGA})) = 0
                aadd(aPedidos, {SW2->W2_FILIAL, SW2->W2_PO_SIGA})
            endif
            oDBTree:AddTreeItem(SW2->W2_PO_NUM, cBmp2,,cItem)
            aadd(aSeek,{cItem,"SW2",SW2->W2_FILIAL+SW2->W2_PO_NUM})
            cItem := soma1(cItem)
            SW2->(DBSkip())
        enddo
        SWB->(DBSkip())
    enddo
    oDBTree:EndTree()
    */
    SWB->(MsSeek(SWA->WA_FILIAL+SWA->WA_HAWB+SWA->WA_PO_DI))
    while SWB->WB_FILIAL = SWA->WA_FILIAL .AND. SWB->WB_HAWB = SWA->WA_HAWB .AND. SWB->WB_PO_DI = SWA->WA_PO_DI .AND. SWB->(!EOF())
        SW2->(MsSeek(SWB->WB_FILIAL+SWB->WB_INVOICE))
        while SW2->W2_FILIAL = SWB->WB_FILIAL .AND. SW2->W2_PO_NUM = SWB->WB_INVOICE .AND. SW2->(!EOF())
            if (nPos := aScan(aPedidos, {|x| x[1]+x[2]==SW2->W2_FILIAL+SW2->W2_PO_SIGA})) = 0
                aadd(aPedidos, {SW2->W2_FILIAL, SW2->W2_PO_SIGA})
            endif
            SW2->(DBSkip())
        enddo
        SWB->(DBSkip())
    enddo

    //-----------------------------------------------------------------------------------------------------------------------------------
    oDBTree:AddTree("Pedido de Compras"+Space(24),.T.,,,,,"SC7") // MATA121
    aSolic := {}
    for nCont := 1 to len(aPedidos)
        if SC7->(MsSeek(aPedidos[nCont, 1]+aPedidos[nCont, 2]))
            oDBTree:AddTreeItem(aPedidos[nCont, 2], cBmp2,,cItem)
            aadd(aSeek,{cItem,"SC7",aPedidos[nCont, 1]+aPedidos[nCont, 2]})
            cItem := soma1(cItem)
            //--Verifica se existem Solicitações de Compras para esse pedido
            if !Empty(SC7->C7_NUMSC)
                if (nPos := aScan(aSolic, {|x| x[2]==SC7->C7_NUMSC})) = 0
                    aadd(aSolic,{SC7->C7_FILIAL,SC7->C7_NUMSC,SC7->C7_ITEMSC})
                endif
            endif
        EndIf
    next
    oDBTree:EndTree()

    //-------------------------------------------------------------------------------------------------------------------------------------
    oDBTree:AddTree("Solicitação de Compras"+Space(24),.T.,,,,,"SC1") // MATA110
    For nCont := 1 to len(aSolic)
        if SC1->(MsSeek(aSolic[nCont,1]+aSolic[nCont,2]+aSolic[nCont,3]))
            oDBTree:AddTreeItem(aSolic[nCont,2], cBmp2,,cItem)
            aadd(aSeek,{cItem,"SC1",aSolic[nCont,1]+aSolic[nCont,2]+aSolic[nCont,3]})
            cItem := soma1(cItem)
        EndIf
    next
    oDBTree:EndTree()


    /*
    //-------------------------------------------------------------------------------------------------------------------------------------
    oDBTree:AddTree("Invoice Antecipada"+Space(24),.T.,,,,,"EW4")
    SWB->(MsSeek(SWA->WA_FILIAL+SWA->WA_HAWB+SWA->WA_PO_DI))
    while SWB->WB_FILIAL = SWA->WA_FILIAL .AND. SWB->WB_HAWB = SWA->WA_HAWB .AND. SWB->WB_PO_DI = SWA->WA_PO_DI .AND. SWB->(!EOF())
        EW4->(MsSeek(SWB->WB_FILIAL+SWB->WB_INVOICE))
        while EW4->EW4_FILIAL = SWB->WB_FILIAL .AND. EW4->EW4_INVOIC = SWB->WB_INVOICE .AND. EW4->(!EOF())
            oDBTree:AddTreeItem(EW4->EW4_INVOIC,cBmp2,,cItem)
            aadd(aSeek,{cItem,"EW4",EW4->EW4_FILIAL+EW4->EW4_INVOIC+EW4->EW4_FORN+EW4->EW4_FORLOJ})
            cItem := soma1(cItem)
            EW4->(DBSkip())
        enddo
        SWB->(DBSkip())
    enddo
    oDBTree:EndTree()
    */

    /*
    //-------------------------------------------------------------------------------------------------------------------------------------
    oDBTree:AddTree("Embarque"+Space(24),.T.,,,,,"SW6") // Não está funcionando
    SWB->(MsSeek(SWA->WA_FILIAL+SWA->WA_HAWB+SWA->WA_PO_DI))
    while SWB->WB_FILIAL = SWA->WA_FILIAL .AND. SWB->WB_HAWB = SWA->WA_HAWB .AND. SWB->WB_PO_DI = SWA->WA_PO_DI .AND. SWB->(!EOF())
        SW6->(MsSeek(SWB->WB_FILIAL+SWB->WB_HAWB))
        while SW6->W6_FILIAL = SWB->WB_FILIAL .AND. SW6->W6_HAWB = SWB->WB_HAWB .AND. SW6->(!EOF())
            if (nPos := aScan(aEmbarq, {|x| x[1]+x[2]==SW6->W6_FILIAL+SW6->W6_HAWB})) = 0
                aadd(aEmbarq, {SW6->W6_FILIAL, SW6->W6_HAWB})
            endif
            SW6->(DBSkip())
        enddo
        SWB->(DBSkip())
    enddo

    for nCont := 1 to len(aEmbarq)
        //        DBADDITEM oDBTree1 PROMPT "SW6-"+SW6->W6_HAWB
        oDBTree:AddTreeItem(aEmbarq[nCont, 2],,,cItem)
        aadd(aSeek,{cItem,"SW6", aEmbarq[nCont, 1]+aEmbarq[nCont, 2]})
        cItem := soma1(cItem)
    next
    oDBTree:EndTree()
    */

    //-------------------------------------------------------------------------------------------------------------------------------------
    oDBTree:AddTree("Contas a Pagar"+Space(24),.T.,,,,,"SE2")
    SWB->(MsSeek(SWA->WA_FILIAL+SWA->WA_HAWB+SWA->WA_PO_DI))
    cFilSE2 := avkey(SubStr(SWB->WB_FILIAL, 1, 4), "E2_FILIAL")
    while SWB->WB_FILIAL = SWA->WA_FILIAL .AND. SWB->WB_HAWB = SWA->WA_HAWB .AND. SWB->WB_PO_DI = SWA->WA_PO_DI .AND. SWB->(!EOF())
        SE2->(MsSeek(cFilSE2 + SWB->WB_PREFIXO + SWB->WB_NUMDUP  + SWB->WB_PARCELA + SWB->WB_TIPOTIT + SWB->WB_FORN + SWB->WB_LOJA))
        while SE2->E2_FILIAL = cFilSE2 .AND. SE2->E2_NUM = SWB->WB_NUMDUP .AND. SE2->E2_PREFIXO = SWB->WB_PREFIXO .AND. SE2->E2_FORNECE = SWB->WB_FORN .AND. SE2->E2_LOJA = SWB->WB_LOJA .AND. SE2->E2_TIPO = SWB->WB_TIPOTIT .AND. SE2->(!EOF())
            oDBTree:AddTreeItem(SE2->E2_NUM,cBmp2,,cItem)
            aadd(aSeek,{cItem,"SE2",cFilSE2+SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO+SE2->E2_FORNECE+SE2->E2_LOJA})
            cItem := soma1(cItem)
            SE2->(DBSkip())
        enddo
        SWB->(DBSkip())
    enddo
    oDBTree:EndTree()

    ACTIVATE MSDIALOG oDlg CENTERED

Return


static function CAOTRA02(cCargo)

    Local cFunBkp := FunName()
    Private ADELFILE, AEMBARQUES, aSemSX3EIJ := {}
    Private MOpcao := "1" //--nunca entrar na função DI500PROG()
    Private lIntDraw,lAUTPCDI,LCAMBIO_EIC,lTemDSI,lPesoBruto,lMensDrawback,lOperacaoEsp,lcriouok,lschedule := .f.
    Private lFinanceiro := .f.
    PRIVATE nTamReg:=AVSX3("W1_REG",3)
    Private lExiste_Midia := IF(EasyGParam("MV_SOFTWAR",,"N")=="N",.F.,.T.) // LDR - 24/08/04
    Private lGravaFin_EIC := EasyGParam("MV_FIN_EIC",,.F.) .AND. !lFinanceiro
    Private cFilED3, cFilED4, cFilED2, cFilSB1:=xFilial("SB1"), cFilSA5:=xFilial("SA5")
    Private cFilSW5:=xFilial("SW5"), cFilED0
    Private cFilSW8:=xFilial("SW8"), cFilSW9:=xFilial("SW9")
    Private cFilSWB:=xFilial("SWB")//igor chiba 29/09/09
    Private lIn327 := EasyGParam("MV_IN327" ,,.F.) // Bete - 21/02/05
    PRIVATE lZeraDesPis:= EasyGParam("MV_ZDESPIS",,.T.)
    PRIVATE lICMSMidiaDupl:= EasyGParam("MV_ICMSDUP",,.F.)//AWR - 28/06/2006
    SX3->(DBSETORDER(2))
    Private lPesoMid := SX3->(dbSeek("A5_PESOMID")) .AND. SX3->(dbSeek("W7_PESOMID")) // LDR - 24/08/04
    Private lTemRECOF  := EasyGParam("MV_RECOF",,.F.)
    Private lCposAdto  := EasyGParam("MV_PG_ANT",,.F.)
    PRIVATE lDespBaseIcms := SW8->(FIELDPOS("W8_D_BAICM"))#0
    Private lQbgOperaca:= EIJ->(FIELDPOS("EIJ_OPERAC")) # 0 .AND. SW8->(FIELDPOS("W8_OPERACA")) # 0 //AWR - 20/12/2004
    PRIVATE lTemDI     := SX3->(dbSeek("W6_TEM_DI")) .AND. lTemAdicao
    Private lW2ConaPro := SX3->(DbSeek("W2_CONAPRO")) .AND. EasyGParam("MV_AVG0170",,.F.)  //TRP-28/08/08- Teste do parâmetro MV_AVG0170 para definir se habilita Controle de Alçadas no EIC.
    Private lVlUnid    := SX3->(DBSEEK("YD_UM"))  .AND. SX3->(DBSEEK("W8_QTDE_UM")) // LDR - OC - 0048/04 - OS - 0989/04
    Private lREGIPIW8  := SW8->(FIELDPOS("W8_REGIPI")) # 0 .AND. EIJ->(FieldPos("EIJ_REGIPI")) # 0 // NCF - 26/06/09  - Inclusão de verificação de uso do campo EIJ->EIJ_REG_IP
    
    Private lSegInc    := SW9->(FIELDPOS("W9_SEGINC")) # 0 .AND. SW9->(FIELDPOS("W9_SEGURO")) # 0 .AND. ;
        SW8->(FIELDPOS("W8_SEGURO")) # 0 .AND. SW6->(FIELDPOS("W6_SEGINV")) # 0 // EOB - 20/05/08 - tratamento para os incoterms que contenham seguro (CIF,CIP,DAF,DES,DEQ,DDU e DDP)
    Private lExisteSEQ_ADI:= SW8->(FIELDPOS("W8_SEQ_ADI")) # 0 .AND. SW8->(FIELDPOS("W8_GRUPORT")) # 0//AWR - 18/09/08 NFE
    Private aCores := {} // AST - 12/12/08 - Inclusão do parametro aCores
    Private lAltInv:= EasyGParam("MV_EIC0002",,.F.) // TDF - 09/08/10
    PRIVATE lCambInicial:= .F. // TDF - 09/08/10
    Private lInvAnt := SX3->(dbSeek("EW4_INVOIC")) .AND. SX3->(dbSeek("EW5_INVOIC")) .AND.; //DRL - 15/09/09 - Invoices Antecipadas
        SX2->(dbSeek("EW4")) .AND. SX2->(dbSeek("EW5")) .AND. SIX->(dbSeek("EW4")) .AND. SIX->(dbSeek("EW5"))
    PRIVATE lAvIntFinEIC:= AvFlags("AVINT_FINANCEIRO_EIC")
    PRIVATE lAvIntDesp  := AvFlags("AVINT_PR_EIC") .OR. AvFlags("AVINT_PRE_EIC")
    Private lEncerraDes := EasyGParam("MV_EIC0007",,.F.) //Acb - 22/10/2010
    
    PRIVATE lDECapa,lCposCofMj,lCposPisMj,LICMS_DIF,lICMS_Dif2, LCPSICMSPT, LTEMADICAO, LCPOSNVEPLI := .F.//TDF - 01/12/11
    Private lEIJIPIPauta:= EIJ->(FieldPos("EIJ_VLRIPI")) > 0
    //FSM - 15/05/2012
    Private cWorkName := ""
    Private lContAdm := .F.
    Private aPOAdm := {}
    Private nContPo := 0
    Private aEnv_PO := {}
    Private lChangeEmb:=.F. //IGOR CHIBA 02/07/14 SE EXISTE ALTERACAO NO EMBARQUE
    Private lValNegativo := .F. //LGS-10/06/2014
    Private cMoedaFrt := "" //MCF - 27/01/2015
    Private cMoedaSeg := "" //MCF - 27/01/2015
    Private lValida := .T.  // GFP - 19/08/2015
    //    PRIVATE aRotina:= MenuDef(ProcName(1), .T.)
    PRIVATE lMV_TXSIRAT:=EasyGParam("MV_TXSIRAT",,.F.)//AWR -11/01/2005
    Private _PictPrUn := ALLTRIM(X3Picture("W3_PRECO")), _PictQtde := ALLTRIM(X3Picture("W3_QTDE"))
    Private _PictPO := ALLTRIM(X3Picture("W2_PO_NUM"))
    PRIVATE lMostMsgNVE := .T. // GFP - 31/10/2016
    //** TDF - 25/05/11 - Novo tratamento de DE Mercosul
    Private lEJ9 := ChkFile("EJ9",.F.)

    //** GFC - 21/11/05 - Câmbio de frete, seguro, comissão e embarque
    Private lWB_TP_CON := SWB->(FieldPos("WB_TP_CON")) > 0  .and. SW9->(FieldPos("W9_FORNECC")) > 0 .and.;
        SW9->(FieldPos("W9_LOJAC")) > 0   .and. SW9->(FieldPos("W9_COMPV")) > 0   .and.;
        SW9->(FieldPos("W9_PERCOM")) > 0  .and. SW9->(FieldPos("W9_VALCOM")) > 0 .and.;
        SWB->(FieldPos("WB_TIPOCOM")) > 0 .and. SW6->(FieldPos("W6_CONDP_F")) > 0 .and.;
        SW6->(FieldPos("W6_DIASP_F")) > 0 .and. SW6->(FieldPos("W6_CONDP_S")) > 0 .and.;
        SW6->(FieldPos("W6_DIASP_S")) > 0 .and. SWB->(FieldPos("WB_TIPOCOM")) > 0 .and.;
        SWB->(FieldPos("WB_EVENT")) > 0   .and. SWB->(FieldPos("WB_TIPOC")) > 0
    Private lGeraFrete := EasyGParam("MV_CAMBFRE",,.F.)
    Private lGeraSeg   := EasyGParam("MV_CAMBSEG",,.F.)
    Private lGeraCom   := EasyGParam("MV_CAMBCOM",,.F.)
    Private aFilters := {}
    Private aVisions := {}

    Private LREGTRIPO := .F.

    lAUTPCDI := DI500AUTPCDI()	//JWJ 12/05/2006
    lPesoBruto := SW3->(FieldPos("W3_PESO_BR")) > 0 .And. SW5->(FieldPos("W5_PESO_BR")) > 0 .And. SW7->(FieldPos("W7_PESO_BR")) > 0 .And.;
        SW8->(FieldPos("W8_PESO_BR")) > 0 .And. EasyGParam("MV_EIC0014",,.F.) //FSM - 02/09/2011

    if (nPos := aScan(aSeek, {|x| x[1]==cCargo})) > 0
        Do Case
            Case aSeek[nPos,2] = 'SZ0' // Contas à Pagar - Funcionando
                DbSelectArea("SZ0")
                SZ0->(DbSetOrder(2))//FILIAL+ID
                If SZ0->(MsSeek(aSeek[nPos,3]))
                    cCadastro := "Visualizar - Logs"
                    Fa050Visua( 'SZ0', SZ0->(Recno()), 3 ) // 3 - Visualizar
                    SetFunName(cFunBkp)
                EndIf


            Case aSeek[nPos,2] = 'SE2' // Contas à Pagar - Funcionando
                DbSelectArea("SE2")
                SE2->(DbSetOrder(1))
                If SE2->(MsSeek(aSeek[nPos,3]))
                    cCadastro := "Visualizar - Títulos"
                    Fa050Visua( 'SE2', SE2->(Recno()), 3 ) // 3 - Visualizar
                    SetFunName(cFunBkp)
                EndIf


            Case aSeek[nPos,2] = 'SW6' // Embarque
                DbSelectArea("SW6")
                SW6->(DbSetOrder(1))
                If SW6->(MsSeek(aSeek[nPos,3]))
                    cCadastro := "Visualizar - Embarque"
                    //DI500Manut("SW2", SW2->(recno()), 2,,,,,{15,1,FINAL_ENCHOICE,COLUNA_FINAL},,3,,,,oDlg)
                    //EV100MANUT("SW6", SW6->(recno()), 1)
                    DI500Manut("SW6", SW6->(recno()), 2)
                EndIf


            Case aSeek[nPos,2] = 'EW4' // Invoice Antecipada - EICEV100
                DbSelectArea("EW4")
                EW4->(DbSetOrder(1))
                If EW4->(MsSeek(aSeek[nPos,3]))
                    cCadastro := "Visualizar - Invoice Antecipada"
                    EV100MANUT("EW4", EW4->(recno()), 2)
                EndIf



            Case aSeek[nPos,2] = 'SW2' // Purchase Order
                DbSelectArea("SW2")
                SW2->(DbSetOrder(1))

                If SW2->(MsSeek(aSeek[nPos,3]))
                    //                 PO400Visua('SW2', SW2->(Recno()), 2)
                    private cProg := 'PO'
                    cCadastro := "Visualizar - Purchase Order"
                    SetFunName("EICPO400")
                    ExecBlock("EICPO400",.F.,.F.,"BROWSE_VISUALIZAR")
                    //IF(EasyEntryPoint("EICPO400"),ExecBlock("EICPO400",.F.,.F.,"BROWSE_VISUALIZAR"),)
                EndIf


            Case aSeek[nPos,2] = 'SC1' // Solicitação de Compras - Funcionando
                DbSelectArea("SC1")
                SC1->(DbSetOrder(1))
                If SC1->(MsSeek(aSeek[nPos,3]))
                    cCadastro := "Visualizar - Solicitação de Compras"
                    A110Visual("SC1", SC1->(recno()), 2)
                EndIf


            Case aSeek[nPos,2] = 'SC7'// Pedido de Compras - Funcionando
                DbSelectArea("SC7")
                SC7->(DbSetOrder(1))
                If SC7->(MsSeek(aSeek[nPos,3]))
                    cCadastro := "Visualizar - Pedido de Compras"
                    Mata121("Consulta Pedido de Compras",'MATA120',2,,,,)
                EndIf
        endcase
    Endif

return(.t.)
