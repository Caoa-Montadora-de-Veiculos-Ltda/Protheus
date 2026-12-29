#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOTVS.ch"
#INCLUDE "TOPCONN.CH"
#INCLUDE 'FWBROWSE.CH'
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} ZF1ROT
@Description..: Formularios de Cadastro Rotina ZF1ROT (Amarracao Inteligente.)
@Author.......: Eduardo Filho  
@Since........: 04/04/2025
@Version......: 1.0
@Type.........: function
/*/

User Function ZF1FORM(nOpcao)

    //MsAdvSize() - 1 -> Linha inicial área trabalho.       | _aSize[1] = 0
    //MsAdvSize() - 2 -> Coluna inicial área trabalho.      | _aSize[2] = 30
    //MsAdvSize() - 3 -> Linha final área trabalho.         | _aSize[3] = 953
    //MsAdvSize() - 4 -> Coluna final área trabalho.        | _aSize[4] = 450
    //MsAdvSize() - 5 -> Coluna final dialog (janela).      | _aSize[5] = 1906
    //MsAdvSize() - 6 -> Linha final dialog (janela).       | _aSize[6] = 900
    //MsAdvSize() - 7 -> Linha inicial dialog (janela).     | _aSize[7] = 0
    Local _aSize := MsAdvSize(.T.)
    Local nAltura := _aSize[6]
    Local nLargura := _aSize[5]
    Local nTamV := _aSize[4]
    Local nTamH := _aSize[3] 

    //Fontes
    Private    cFontUti   := "Tahoma"
    Private    oFontSub   := TFont():New(cFontUti,,-20)
    //Private    oFontAno   := TFont():New(cFontUti,,-38)    
    //Private    oFontSubN  := TFont():New(cFontUti,,-20,,.T.)
    //Private    oFontBtn   := TFont():New(cFontUti,,-14)
    
    //variaveis de controle
    Private _oOk 		 := LoadBitmap( GetResources(), "LBOK" )
	Private _oNo 		 := LoadBitmap( GetResources(), "LBNO" )

    //Objetos
    Private oDlg 
    Private oVar01
    Private oVar02
    Private oVar03
    Private oLbxFromPg
    Private oLbxTipoPg

    //Variaveis
    Private cCodZF1 := IF(nOpcao=2,fProxCod("ZF1","ZF1_COD"),ZF1->ZF1_COD)
    Private cFormPg := IF(nOpcao=2,Space(2),ZF1->ZF1_FORMPG)
    Private cDescFp := IF(nOpcao=2,"",ZF1->ZF1_DESCFP)
    //Private cTipoPg

    //Listas
    Private aFormPg := {}
    Private aTipoPg := {}

    fMontaLista(nOpcao)

    oDlg := TDialog():New(0,0,nAltura,nLargura,'Amarracao Inteligente.',,,,nOr(WS_VISIBLE,WS_POPUP),,,,,.T.,,,,,,.F.)        
        @ 005, 003 SAY "CAOA |"                           SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(149,179,215) PIXEL
        If nOpcao = 1
            @ 005, 040 SAY "Amarracao Inteligente. - Visualização "          SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(031,073,125) PIXEL
        Elseif nOpcao = 2
            @ 005, 040 SAY "Amarracao Inteligente. - Inclusão "          SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(031,073,125) PIXEL
        Elseif nOpcao = 3
            @ 005, 040 SAY "Amarracao Inteligente. - Alteração "          SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(031,073,125) PIXEL
        Else
            @ 005, 040 SAY "Amarracao Inteligente. - Exclusão "          SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(031,073,125) PIXEL
        Endif

        @ 030,010 TO 105,(nTamH-20) LABEL "" OF oDlg PIXEL

        @ 040, 015 SAY oTit01 PROMPT "Codigo "                   SIZE 070, 020 OF oDlg PIXEL
        @ 050, 015 MSGET oVar01 VAR cCodZF1                      SIZE 040, 011 PIXEL OF oDlg WHEN .F. Picture "@!"
        
        @ 070, 015 SAY oTit02 PROMPT "From. Pg. "                SIZE 070, 020 OF oDlg PIXEL
        @ 080, 015 MSGET oVar02 VAR cFormPg                      SIZE 040, 011 PIXEL OF oDlg F3 "SX5" WHEN .F. Picture "@!"

        @ 070, 080 SAY oTit03 PROMPT "Descrição "                SIZE 070, 020 OF oDlg PIXEL
        @ 080, 080 MSGET oVar03 VAR cDescFp                      SIZE 140, 011 PIXEL OF oDlg WHEN .F. Picture "@!"

        //SE FOR INCLUSAO
        IF nOpcao = 2
        
            @ 115,010 TO (nTamV-20),260 LABEL "Selecione a Forma de Pagamento" OF oDlg PIXEL
            
            @ 125, 015 LISTBOX oLbxFromPg FIELDS HEADER " ","Codigo","Froma Pg" SIZE 240,(nTamV-155) OF oDlg PIXEL ON DBLCLICK(fMarcaBox(1))
            oLbxFromPg:SetArray( aFormPg )    
            oLbxFromPg:bLine := {||{ ;   
            Iif(aFormPg[oLbxFromPg:nAt,01],_oOk,_oNo),;
            aFormPg[oLbxFromPg:nAt,02],;
            aFormPg[oLbxFromPg:nAt,03];
            }}
            oLbxFromPg:Refresh()

            @ 115,270 TO (nTamV-20),(nTamH-20) LABEL "Selecione o Tipo de pagamento (Possiveis o Aceitos)" OF oDlg PIXEL
            
            @ 125,280 LISTBOX oLbxTipoPg FIELDS HEADER " ","Codigo","Tipo Pagamento" SIZE (nTamH-310),(nTamV-155) OF oDlg PIXEL ON DBLCLICK(fMarcaBox(2))
            oLbxTipoPg:SetArray( aTipoPg )    
            oLbxTipoPg:bLine := {||{ ;   
            Iif(aTipoPg[oLbxTipoPg:nAt,01],_oOk,_oNo),;
            aTipoPg[oLbxTipoPg:nAt,02],;
            aTipoPg[oLbxTipoPg:nAt,03];
            }}
            oLbxTipoPg:Refresh()
        
        ELSE

            @ 115,010 TO (nTamV-20),260 LABEL "Tipos de Pagamento." OF oDlg PIXEL
            
            IF nOpcao = 3
                @ 125, 015 LISTBOX oLbxTipoPg FIELDS HEADER "Principal","Codigo","Tipo Pagamento" SIZE 240,(nTamV-155) OF oDlg PIXEL ON DBLCLICK(fMarcaBox(2))
            ELSE
                @ 125, 015 LISTBOX oLbxTipoPg FIELDS HEADER "Principal","Codigo","Tipo Pagamento" SIZE 240,(nTamV-155) OF oDlg PIXEL
            ENDIF
            oLbxTipoPg:SetArray( aTipoPg )    
            oLbxTipoPg:bLine := {||{ ;   
            Iif(aTipoPg[oLbxTipoPg:nAt,01],_oOk,_oNo),;
            aTipoPg[oLbxTipoPg:nAt,02],;
            aTipoPg[oLbxTipoPg:nAt,03];
            }}
            oLbxTipoPg:Refresh()

        ENDIF

        TButton():New( 005, (nTamH-100), "Salvar",          oDlg,{|| fSalva(nOpcao)},       040,015, ,,,.T.,,,,,,)
        TButton():New( 005, (nTamH-50),  "Voltar",          oDlg,{|| oDlg:End()},       040,015, ,,,.T.,,,,,,)

    ACTIVATE DIALOG oDlg CENTER


Return


Static Function fMontaLista(nOpcao)

    Local cQuery58
    Local cQuery59
    Local cQueryZF2
    Local cAlias58 := GetNextAlias()
    Local cAlias59 := GetNextAlias()
    Local cAliasZF2 := GetNextAlias()
    
    //CARREGAR AS TABELAS 58 E 59 DA SX5
    IF nOpcao = 2
        
        aFormPg := {}
        aTipoPg := {}

        cQuery58 := " SELECT  "
        cQuery58 += " SX5.X5_CHAVE AS CHAVE, "
        cQuery58 += " SX5.X5_DESCRI AS DESCRICAO "
        cQuery58 += " FROM " + RetSqlName("SX5") + " SX5 "
        cQuery58 += " WHERE 1=1 "
        cQuery58 += " AND SX5.D_E_L_E_T_ = ' ' "
        cQuery58 += " AND SX5.X5_TABELA = '58' "
        cQuery58 += " AND SX5.X5_CHAVE <> '00' "

        TCQUERY cQuery58 NEW ALIAS (cAlias58)

        While (cAlias58)->(!Eof())

            aadd(aFormPg, {.F.,(cAlias58)->CHAVE,(cAlias58)->DESCRICAO})

            (cAlias58)->(dBskip())

        EndDo

        cQuery59 := " SELECT  "
        cQuery59 += " SX5.X5_CHAVE AS CHAVE, "
        cQuery59 += " SX5.X5_DESCRI AS DESCRICAO "
        cQuery59 += " FROM " + RetSqlName("SX5") + " SX5 "
        cQuery59 += " WHERE 1=1 "
        cQuery59 += " AND SX5.D_E_L_E_T_ = ' ' "
        cQuery59 += " AND SX5.X5_TABELA = '59' "
        cQuery58 += " AND SX5.X5_CHAVE <> '00' "

        TCQUERY cQuery59 NEW ALIAS (cAlias59)

        While (cAlias59)->(!Eof())

            aadd(aTipoPg, {.F.,(cAlias59)->CHAVE,(cAlias59)->DESCRICAO})

            (cAlias59)->(dBskip())

        EndDo
                
        (cAlias58)->(DbCloseArea())
        (cAlias59)->(DbCloseArea())

    //SEGUIR COM O QUE ESTIVER NO CADASTRO ZF1 | ZF2
    ELSE

        cQueryZF2 := " SELECT  "
        cQueryZF2 += " ZF2.ZF2_TIPPG    AS CODTIP, "
        cQueryZF2 += " ZF2.ZF2_DESCTP   AS DESCRICAO, "
        cQueryZF2 += " ZF2.ZF2_USO      AS USO "
        cQueryZF2 += " FROM " + RetSqlName("ZF2") + " ZF2 "
        cQueryZF2 += " WHERE 1=1 "
        cQueryZF2 += " AND ZF2.D_E_L_E_T_ = ' ' "
        cQueryZF2 += " AND ZF2.ZF2_CODZF1 = '"+ZF1->ZF1_COD+"' "

        TCQUERY cQueryZF2 NEW ALIAS (cAliasZF2)

        While (cAliasZF2)->(!Eof())

            aadd(aTipoPg, {IF((cAliasZF2)->USO="S",.T.,.F.),(cAliasZF2)->CODTIP,(cAliasZF2)->DESCRICAO})

            (cAliasZF2)->(dBskip())

        EndDo
                
        (cAliasZF2)->(DbCloseArea())

    ENDIF
    

Return


Static Function fMarcaBox(lList)

    // Marca o box das Formas de Pagamento
    IF lList = 1

        if oLbxFromPg:ColPos() == 1
            aFormPg[oLbxFromPg:nAt, 1] := !aFormPg[oLbxFromPg:nAt, 1]
            oLbxFromPg:refresh()
        endif

    Endif

    // Marca o box dos Tipos de Pagamento
    IF lList = 2

        if oLbxTipoPg:ColPos() == 1
            aTipoPg[oLbxTipoPg:nAt, 1] := !aTipoPg[oLbxTipoPg:nAt, 1]
            oLbxTipoPg:refresh()
        endif
        
    Endif

Return


Static Function fProxCod(cTab,cCampo)
    
    Local cNovaChave := ""
    Local aArea := GetArea()
    Local cChave 
    Local nIndex := 0

    If cTab == "ZF1"
        ZF1->(dbSetOrder(1))//ZF1_FILIAL+ZF1_COD+ZF1_FORMPG
        nIndex := 1	
        cChave := "ZF1_FILIAL+ZF1_COD+ZF1_FORMPG"
    EndIf

    While .T.
        (cTab)->(dbSetOrder(nIndex))
        cNovaChave := GetSXEnum(cTab,cCampo,cChave,nIndex)
        ConfirmSX8()  
        If cTab == "ZF1" 
            If (cTab)->(!dbSeek(xFilial(cTab) + cNovaChave) )
                Exit
            EndIf
        Else
            If (cTab)->(!dbSeek(cNovaChave) )  
                Exit
            EndIf
        EndIf
    EndDo

    RestArea(aArea)

Return cNovaChave


Static function fSalva(nOpcao)

    Local nI
    Local nFormPgOk := 0
    Local nTipoPgOk := 0 
    Local cFPg      := ""
    Local cDesc
    Local cTpPg
    Local cQryZF1
    Local cUpdZF1
    Local cUpdZF2
    Local aTrueTPG := {}
    Local cAliasValid := GetNextAlias()
    

    //1 - VISUALIZACAO
    IF nOpcao = 1

        oDlg:End()

    //2 - INCLUSAO
    ELSEIF nOpcao = 2
    
        FOR nI := 1 to Len(aFormPg)
            
            IF aFormPg[nI,1] = .T.
                nFormPgOk   := nFormPgOk + 1
                cFPg        := aFormPg[nI,2]
                cDesc       := aFormPg[nI,3]
            ENDIF

        Next nI
        
        FOR nI := 1 to Len(aTipoPg)
            
            IF aTipoPg[nI,1] = .T.
                nTipoPgOk := nTipoPgOk + 1
                aadd(aTrueTPG,Alltrim(aTipoPg[nI,2]) + " - " + Alltrim(aTipoPg[nI,3]))
            ENDIF

        Next nI

        cQryZF1 := " SELECT  "
        cQryZF1 += " COUNT(*)    AS QTDZF1 "
        cQryZF1 += " FROM " + RetSqlName("ZF1")
        cQryZF1 += " WHERE 1=1 "
        cQryZF1 += " AND D_E_L_E_T_ = ' ' "
        cQryZF1 += " AND ZF1_FORMPG = '"+cFPg+"' "

        TCQUERY cQryZF1 NEW ALIAS (cAliasValid)

        //VALIDACOES
        IF nFormPgOk = 0
        
            MsgInfo("Selecione uma Forma de Pagamento.", "Amarracao Inteligente.")
        
        Elseif nFormPgOk > 1
            
            MsgInfo("Selecione apenas uma Forma de Pagamento.", "Amarracao Inteligente.")
        
        Elseif nTipoPgOk = 0
            
            MsgInfo("Selecione um Tipo de Pagamento.", "Amarracao Inteligente.")              

        Elseif (cAliasValid)->QTDZF1 >= 1
            
            MsgInfo("Forma de Pagamento ja Cadastrada. " + CRLF + CRLF + "Selecione outra forma de pagamento.", "Amarracao Inteligente.")

        Else


            DEFINE MSDIALOG oDlgTPP FROM 05,10 TO 120,330 TITLE " Selecione Tipo de Pagamento Principal " PIXEL

                @ 010,008 SAY oTitutlo PROMPT "Tipo Pg. "                SIZE 030, 020 OF oDlgTPP PIXEL
                @ 008,035 MSCOMBOBOX oComboBo1 VAR cTpPg ITEMS aTrueTPG  SIZE 120, 012 OF oDlgTPP WHEN .T. COLORS 0, 16777215 PIXEL

                TButton():New( 030, 123, "Ok", oDlgTPP,         {|| oDlgTPP:End() },       030,011, ,,,.T.,,,,,,)

            ACTIVATE MSDIALOG oDlgTPP CENTER


            IF RecLock("ZF1", .T.)

                ZF1->ZF1_COD    := cCodZF1
                ZF1->ZF1_FORMPG := cFPg
                ZF1->ZF1_DESCFP := cDesc
                ZF1->ZF1_TIPPG  := SubStr(cTpPg,1,2)
                ZF1->(MsUnlock())
                ConfirmSX8() 

            ELSE 

                RollbackSx8()

            ENDIF

            FOR nI := 1 To Len(aTipoPg)

                IF aTipoPg[Ni,1] = .T.

                    IF RecLock("ZF2", .T.)
                       
                        ZF2->ZF2_COD    := cCodZF1
                        ZF2->ZF2_TIPPG  := aTipoPg[Ni,2]
                        ZF2->ZF2_DESCTP := aTipoPg[Ni,3]
                        ZF2->ZF2_CODZF1 := cCodZF1
                        ZF2->ZF2_USO    := If(Alltrim(aTipoPg[Ni,2])=SubStr(cTpPg,1,2),"S","")
                        ZF2->(MsUnlock())
                        ConfirmSX8() 

                    ELSE 
                        
                        RollbackSx8()

                    ENDIF

                ENDIF

            Next nI

            MsgInfo("Registro Salvo com Sucesso.", "Amarracao Inteligente.")
            oDlg:End()

        Endif


    //3- ALTERACAO
    ELSEIF nOpcao = 3
        
        For nI := 1 to len(aTipoPg)
            
            IF aTipoPg[nI,1] = .T.
                nTipoPgOk := nTipoPgOk + 1
                cTpPg := aTipoPg[nI,2]
            ENDIF

        Next nI

        IF nTipoPgOk = 0
            
            MsgInfo("Selecione um Tipo de Pagamento.", "Amarracao Inteligente.")

        ELSEIF nTipoPgOk > 1

            MsgInfo("Selecione apenas um Tipo de Pagamento.", "Amarracao Inteligente.")

        ELSE

            RecLock("ZF1", .F.)
                ZF1->ZF1_TIPPG  := cTpPg
            ZF1->(MsUnlock())

            For nI := 1 to len(aTipoPg)
            
                IF aTipoPg[nI,1] = .T.

                    DbSelectArea('ZF2')
                    ZF2->(DbSetOrder(2))
                    ZF2->(DbSeek(xFilial("ZF2")+ZF1->ZF1_COD+aTipoPg[nI,2]))
                    
                    RecLock("ZF2", .F.)
                    ZF2->ZF2_USO  := "S"
                    ZF2->(MsUnlock())
                    
                    ZF2->(DbCloseArea())

                ELSE

                    DbSelectArea('ZF2')
                    ZF2->(DbSetOrder(2))
                    ZF2->(DbSeek(xFilial("ZF2")+ZF1->ZF1_COD+aTipoPg[nI,2]))
                    
                    RecLock("ZF2", .F.)
                        ZF2->ZF2_USO  := ""
                    ZF2->(MsUnlock())
                    
                    ZF2->(DbCloseArea())

                ENDIF

            Next nI

            MsgInfo("Registro Alterado com Sucesso.", "Amarracao Inteligente.")
            oDlg:End()
            
        ENDIF


    //4- EXCLUSAO
    ELSE 
        
        If MsgYesno("Deseja Excluir o Registro?", "Amarracao Inteligente.")
            
            cUpdZF1 := " UPDATE " + RetSqlName('ZF1')  + " SET D_E_L_E_T_ = '*' "
            //cUpdZF1 += " FROM  " + RetSqlName('ZF1') + " ZF1 "
            cUpdZF1 += " WHERE 1=1 "
            cUpdZF1 += " AND D_E_L_E_T_ = ' '  "
            cUpdZF1 += " AND ZF1_FILIAL = '"+xFilial('ZF1')+"'  "
            cUpdZF1 += " AND ZF1_COD = '"+ZF1->ZF1_COD+"'  "

            Begin Transaction

                //Tenta executar o update
                nErro := TcSqlExec(cUpdZF1)

                //Se houve erro, mostra a mensagem e cancela a transacao
                If nErro != 0
                    MsgStop("Erro na execucao da query: "+TcSqlError(), "Atencao")
                    //ABORTA O UPDATE
                    DisarmTransaction()          
                EndIf

            End Transaction


            cUpdZF2 := " UPDATE " + RetSqlName('ZF2')  + " SET D_E_L_E_T_ = '*' "
            //cUpdZF2 += " FROM  " + RetSqlName('ZF2') + " ZF2 "
            cUpdZF2 += " WHERE 1=1 "
            cUpdZF2 += " AND D_E_L_E_T_ = ' '  "
            cUpdZF1 += " AND ZF2_FILIAL = '"+xFilial('ZF2')+"'  "
            cUpdZF2 += " AND ZF2_COD = '"+ZF1->ZF1_COD+"'  "

            Begin Transaction

                //Tenta executar o update
                nErro := TcSqlExec(cUpdZF2)

                //Se houve erro, mostra a mensagem e cancela a transacao
                If nErro != 0
                    MsgStop("Erro na execucao da query: "+TcSqlError(), "Atencao")
                    //ABORTA O UPDATE
                    DisarmTransaction()     
                EndIf

            End Transaction
            
            MsgInfo("Registro deletado com sucesso.","Amarracao Inteligente.")
            oDlg:End()

        ELSE
            
            MsgInfo("Cancelado pelo usuario.","Amarracao Inteligente.")
            oDlg:End()

        Endif
        

    ENDIF

Return

