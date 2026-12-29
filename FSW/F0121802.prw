#include "TOTVS.CH"
//------------------------------------------------------------------
/*/{Protheus.doc} F0121802
            Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Tela de Seleção de Repatriamentos [Elimina Saldo PA + Gera dados Repatriamento]

            Filtros [Somente Repatriamentos (P56)]
                1-Baixados [P56_E1BAIX <> '']
                2-Mesma Moeda [P56_MOEDA = WB_MOEDA]
                3-Saldo Disponível da parcela = Valor do Repatriamento 
                4-CNPJ do Repatriamento = CNPJ da Parcela

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
@history    18/11/2026; Joni; Chamado 000985: a seleção para compensação mostra só P56_ACAO = "Repatriamento"
            (Claim, Garantia e Reembolso liquidados do EIC09 não entram).
/*/
//-------------------------------------------------------------------
User Function F0121802()
    Local aAreaAtu      as array
    Local aSize	 	    as array
    Local aF01218C      as array
    Local cTitWnd       as character
    Local lRet          as logical
    Local oDlgCP 	    as object
    Local oBrwVn        as object
    Local nOpcA         as numeric
    Local cMsgErr	    as character
    Local cMsgSol       as character
    
    Private cAliasPA    := GetNextAlias()
    Private aCampos     := {}
 
    aAreaAtu            := FWGetArea()
    aSize	 	        := FWGetDialogSize( oMainWnd ) 	// Array com tamanho da janela.
    cTitWnd             := "Seleção de Repatriamento para Compensação"
    lRet                := .F.
    nOpcA               := 0

    //Adiciona as colunas que serão criadas na temporária
    aAdd(aCampos, { "P56_PO_NUM"    ,GetSX3Cacha("P56_PO_NUM"   ,"X3_TIPO") ,GetSX3Cacha("P56_PO_NUM"   ,"X3_TAMANHO") ,GetSX3Cacha("P56_PO_NUM"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "P56_E1NUM"	    ,GetSX3Cacha("P56_E1NUM"    ,"X3_TIPO") ,GetSX3Cacha("P56_E1NUM"    ,"X3_TAMANHO") ,GetSX3Cacha("P56_E1NUM"     ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "P56_E1PREF"    ,GetSX3Cacha("P56_E1PREF"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1PREF"   ,"X3_TAMANHO") ,GetSX3Cacha("P56_E1PREF"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "P56_E1PARC"    ,GetSX3Cacha("P56_E1PARC"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1PARC"   ,"X3_TAMANHO") ,GetSX3Cacha("P56_E1PARC"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "P56_E1TIPO"    ,GetSX3Cacha("P56_E1TIPO"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1TIPO"   ,"X3_TAMANHO") ,GetSX3Cacha("P56_E1TIPO"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "P56_E1MOED"    ,GetSX3Cacha("P56_E1MOED"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1MOED"   ,"X3_TAMANHO") ,GetSX3Cacha("P56_E1MOED"    ,"X3_DECIMAL")  }   )
    aAdd(aCampos, { "P56_E1VALO"    ,GetSX3Cacha("P56_E1VALO"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1VALO"   ,"X3_TAMANHO") ,GetSX3Cacha("P56_E1VALO"    ,"X3_DECIMAL")  }   )
    aAdd(aCampos, { "A1_COD"        ,GetSX3Cacha("A1_COD"       ,"X3_TIPO") ,GetSX3Cacha("A1_COD"       ,"X3_TAMANHO") ,GetSX3Cacha("A1_COD"        ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "A1_LOJA"       ,GetSX3Cacha("A1_LOJA"      ,"X3_TIPO") ,GetSX3Cacha("A1_LOJA"      ,"X3_TAMANHO") ,GetSX3Cacha("A1_LOJA"       ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "A1_NREDUZ"     ,GetSX3Cacha("A1_NREDUZ"    ,"X3_TIPO") ,GetSX3Cacha("A1_NREDUZ"    ,"X3_TAMANHO") ,GetSX3Cacha("A1_NREDUZ"     ,"X3_DECIMAL")  }   )
    aAdd(aCampos, { "RECP56"        ,"N"                                    ,10                                        ,0                                           }   )

	//Cria a tabela temporária
	oTempTable:= FWTemporaryTable():New(cAliasPA)
	oTempTable:SetFields( aCampos )
	oTempTable:AddIndex( "INDEX1"    ,{"P56_PO_NUM" ,"P56_E1MOED"   ,"P56_E1NUM"    ,"P56_E1PARC"   ,"P56_E1VALO"} )
	oTempTable:Create()

    FWMsgRun(,{ ||lRet := AchaRP( @cMsgErr   ,@cMsgSol ) }    ,"Selecionando registros para exibição", "Aguarde...")
    
    If lRet
        
        oDlgCP 	    := TDialog():New( aSize[1] +20	,aSize[2] + 20	,aSize[3] - 100	,aSize[4] - 350	,cTitWnd	,,,,,,,,,.T.    )
        
        //Adiciona as colunas que serão exibidas no FWBrowse
        aColunas    := fCriaCols()

        oFwLayer 	:= FwLayer():New()
        oFwLayer:init(oDlgCP,.F.)
        //---
    
        oFWLayer:addLine(   "BOTOES"	,020	    ,.F.		                                                                            )
        oFWLayer:addCollumn("UNICA1"	,100	    ,.T.	                    ,"BOTOES"                                                   )
        oFWLayer:addWindow( "UNICA1"	,"WIN1"	    ,"Ações"	                ,100	    ,.F.	,.T.	,{||}	,"BOTOES"	    ,Nil    )

        oPanel_A    := oFWLayer:getWinPanel("UNICA1"	,"WIN1"	,"BOTOES"	                                                                ) 

        oButton1 := TButton():New( 002, 002, "Confirmar"	,oPanel_A,{|| nOpcA:= 1,oDlgCP:End() }	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.         )  
        oButton2 := TButton():New( 002, 072, "Sair"		    ,oPanel_A,{|| nOpcA:= 0,oDlgCP:End() }	,60,10,,,.F.,.T.,.F.,,.F.,,,.F.         )  
        //---

        oFWLayer:addLine(   "BROWSER"	,080	    ,.F.				                                                                    )
        oFWLayer:addCollumn("UNICA2"	,100	    ,.T.	                        ,"BROWSER"                                              )
        oFWLayer:addWindow( "UNICA2"	,"WIN2"	    ,"Processos de Repatriamento"	,100	    ,.F.	,.T.	,{||}	,"BROWSER"  ,Nil    )
        
        oPanel_B 	:= oFWLayer:getWinPanel("UNICA2"	,"WIN2"	,"BROWSER"	                                                                ) 

        oBrwVn  := FWBrowse():New()
        oBrwVn:SetDataTable( .T. )
        oBrwVn:SetAlias(cAliasPA)
        oBrwVn:SetOwner(oPanel_B)
        oBrwVn:SetColumns(aColunas)
        oBrwVn:DisableFilter()
        oBrwVn:DisableReport()
        //---
        
        oBrwVn:Activate()

        oDlgCP:Activate()

        if nOpcA == 1

            If AP100ElSdo( "TRB" )

                lRet        := .T.
                aF01218C    := U_F01218G1()

                aAdd(aF01218C    ,nOpcA                 )
                aAdd(aF01218C    ,(cAliasPA)->RECP56    )
                aAdd(aF01218C    ,TRB->WB_HAWB          )
                aAdd(aF01218C    ,TRB->WB_EVENT         )
                aAdd(aF01218C    ,TRB->WB_PARCELA       )
            Else

                cMsgErr	:=  "Compensação não realizada"                                                             + CRLF  + CRLF +;
                            "Para efetuar a Compensação entre Repatriamento e Saldo da parcela"                             + CRLF +;
                            "É necessário confirmar a Eliminaçao do Saldo da parcela"                                       + CRLF +;
                            "Ação abortada pelo operador"           

                cMsgSol :=  "Na rotina de Compensação Repatriamento"                                                + CRLF + CRLF +;
                            "Selecione o processo de Repatriamento e Confirme a Eliminação de Saldo da parcela" 

            Endif

        Else

            cMsgErr	:=  "Nenhum processo de Repatriamento selecionado para Compensação"                             + CRLF +;
                        "Ação abortada pelo operador"

            cMsgSol :=  "Posicione no processo de Repatriamento correto e Confirme para realizar uma Compensação de Repatriamento"

        Endif

    Endif

    IF !lRet

        Help(   NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                "Atenção"   ,;      //Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                NIL         ,;      //Caso informado, substitui o cCampo(Usado para o cMensagem)
                cMsgErr     ,;      //Mensagem apresentada pelo help quando o código não é informado
                1           ,;      //Linha inicial para apresentar a mensagem
                0           ,;      //Coluna inicial para apresentar a mensagem
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                .f.         ,;      //Indica se deve gravar log da mensagem de Help
                {cMsgSol} 	 ;      //Array simples com mensagem de solução para o Help
            )

    Endif

     If Select(oTempTable:oStruct:cAlias) > 0
        (oTempTable:oStruct:cAlias)->(DbCloseArea())
    EndIf

    oTempTable:Delete()

    FWRestArea(aAreaAtu)

Return(lRet)
//------------------------------------------------------------------
/*/{Protheus.doc} AchaRP
            Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Execução Consulta da tabela P56 
            Processamento de inclusão de dados selecionados

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
@history    ACSJ            - 06/10/2026    - Tabela TRB criada pelo produto padrão (registro posicionado na tela [SWB] )
/*/
//-------------------------------------------------------------------
Static Function AchaRP( cMsgErr     as character    ,;
                        cMsgSol     as character     ;
                      )
    Local aAreaAtu  as array
    Local aAreaSA2  as array
    Local cQuery    as character
    Local cAliasBrw as character
    Local cVarCNPJ  as character
    Local lRet      as logical

    cQuery          := ""
    cAliasBrw       := ""
    cVarCNPJ        := ""
    aAreaAtu        := FWGetArea()
    aAreaSA2        := SA2->( FWGetArea() )
    cMsgErr	        := ""
    cMsgSol         := ""
    lRet            := .F.

    SA2->( dbSetOrder(1) )  //A2_FILIAL+A2_COD+A2_LOJA

    if SA2->( msSeek( FWxFilial("SA2") + TRB->WB_FORN + TRB->WB_LOJA ) )
    
        cVarCNPJ    := SA2->A2_CGC

        cQuery += " SELECT DISTINCT                                                                             "
        cQuery += "         P56.P56_PO_NUM          ,                                                           "
        cQuery += "         P56.P56_E1NUM           ,                                                           "
        cQuery += "         P56.P56_E1PREF          ,                                                           "
        cQuery += "         P56.P56_E1PARC          ,                                                           "
        cQuery += "         P56.P56_E1TIPO          ,                                                           "
        cQuery += "         P56.P56_E1MOED          ,                                                           "
        cQuery += "         P56.P56_E1VALO          ,                                                           "
        cQuery += "         SA1.A1_COD              ,                                                           "
        cQuery += "         SA1.A1_LOJA             ,                                                           "
        cQuery += "         SA1.A1_NREDUZ           ,                                                           "
        cQuery += "         P56.R_E_C_N_O_ AS RECP56                                                            "

        cQuery += " FROM " + RetSqlName("P56") + " P56                                                          "

        // ======================================================================================
        // 1. Busca o título real na SE1 
        // ======================================================================================
        cQuery += " INNER JOIN " + RetSqlName("SE1") + " SE1 "                                      
        cQuery += "   ON  SE1.E1_FILIAL  = '" + FWxFilial("SE1") + "'                                           "
        cQuery += "   AND SE1.E1_PREFIXO = P56.P56_E1PREF                                                       "
        cQuery += "   AND SE1.E1_NUM     = P56.P56_E1NUM                                                        "
        cQuery += "   AND SE1.E1_PARCELA = P56.P56_E1PARC                                                       "
        cQuery += "   AND SE1.E1_TIPO    = P56.P56_E1TIPO                                                       "
        cQuery += "   AND SE1.D_E_L_E_T_ = ' '                                                                  "

        // ======================================================================================
        // 2. VALIDAÇÃO DO CNPJ: Agora liga a SE1 na SA1 e aplica o filtro do CNPJ
        // ======================================================================================
        cQuery += " INNER JOIN " + RetSqlName("SA1") + " SA1 "                                      
        cQuery += "   ON  SA1.A1_FILIAL  = '" + FWxFilial("SA1") + "'                                           "
        cQuery += "   AND SA1.A1_COD     = SE1.E1_CLIENTE                                                       "
        cQuery += "   AND SA1.A1_LOJA    = SE1.E1_LOJA                                                          "
        cQuery += "   AND SA1.A1_CGC     = '" + cVarCNPJ + "'                                                   "
        cQuery += "   AND SA1.D_E_L_E_T_ = ' '                                                                  "                                       

        // ======================================================================================
        // 3. BLOCO SWB 
        // ======================================================================================
        cQuery += " INNER JOIN " + RetSqlName("SWB") + " TAB_F "                                        
        cQuery += "   ON  TAB_F.WB_FILIAL  = '" + FWxFilial("SWB") + "'                                         "
        cQuery += "   AND TAB_F.WB_INVOICE = '" + TRB->WB_INVOICE +"'                                           " 
        cQuery += "   AND TAB_F.WB_PARCELA = '" + TRB->WB_PARCELA +"'                                           "
        cQuery += "   AND TAB_F.WB_PO_DI   = 'F'                                                                "
        cQuery += "   AND TAB_F.D_E_L_E_T_ = ' '                                                                "

        cQuery += " LEFT JOIN (                                                                                 "
        cQuery += "     SELECT                                                                                  "
        cQuery += "         WB_FILIAL,                                                                          "
        cQuery += "         WB_INVOICE,                                                                         "
        cQuery += "         WB_PARCELA,                                                                         "
        cQuery += "         SUM(WB_PGTANT) AS SOMA_D                                                            "
        cQuery += "     FROM " + RetSqlName("SWB")  + "                                                         "
        cQuery += "     WHERE D_E_L_E_T_ = ' '                                                                  "
        cQuery += "       AND WB_FILIAL = '" + FWxFilial("SWB") + "'                                            "
        cQuery += "       AND WB_PO_DI = 'D'                                                                    "
        cQuery += "     GROUP BY WB_FILIAL, WB_INVOICE, WB_PARCELA                                              "
        cQuery += " ) TAB_D                                                                                     "
        cQuery += "   ON  TAB_F.WB_FILIAL  = TAB_D.WB_FILIAL                                                    "
        cQuery += "   AND TAB_F.WB_INVOICE = TAB_D.WB_INVOICE                                                   "
        cQuery += "   AND TAB_F.WB_PARCELA = TAB_D.WB_PARCELA                                                   "

        // ======================================================================================
        // 4. WHERE PRINCIPAL 
        // ======================================================================================
        cQuery += " WHERE                                                                                       "   
        cQuery += "         P56.P56_FILIAL      =   '"      + FWxFilial("P56") + "'                             "
        cQuery += "     AND P56.P56_E1BAIX      <>  ''                                                          "
        cQuery += "     AND P56.P56_E1MOED      =   '"      + TRB->WB_MOEDA + "'                                "
        cQuery += "     AND P56.P56_DATCOM      =   ''                                                          "
        //Chamado 000985 (18/11/2026): só a ação Repatriamento (a P56 também guarda Claim, Garantia e Reembolso do EIC09)
        cQuery += "     AND RTRIM(P56.P56_ACAO) =   'Repatriamento'                                             "
        cQuery += "     AND P56.D_E_L_E_T_      =   ' '                                                         "
        
        cQuery += "     AND P56.P56_E1VALO = ((TAB_F.WB_PGTANT - TAB_F.WB_SLDELI) - COALESCE(TAB_D.SOMA_D, 0))  "
        
        cQuery += " ORDER BY P56.P56_PO_NUM, P56.P56_E1MOED, P56.P56_E1NUM, P56.P56_E1PARC, P56.P56_E1VALO      "

        cQuery := ChangeQuery(cQuery)

        // Executa a Query e retorna o Alias aberto
        cAliasBrw := MPSysOpenQuery(cQuery)
        if !(cAliasBrw)->( EoF() )
            
            lRet    := .T.

            Do While !(cAliasBrw)->( EoF() )

                RecLock(cAliasPA    ,.T.)
                    (cAliasPA)->P56_PO_NUM  := (cAliasBrw)->P56_PO_NUM      
                    (cAliasPA)->P56_E1NUM   := (cAliasBrw)->P56_E1NUM       
                    (cAliasPA)->P56_E1PREF  := (cAliasBrw)->P56_E1PREF      
                    (cAliasPA)->P56_E1PARC  := (cAliasBrw)->P56_E1PARC      
                    (cAliasPA)->P56_E1TIPO  := (cAliasBrw)->P56_E1TIPO      
                    (cAliasPA)->P56_E1MOED  := (cAliasBrw)->P56_E1MOED      
                    (cAliasPA)->P56_E1VALO  := (cAliasBrw)->P56_E1VALO      
                    (cAliasPA)->A1_COD      := (cAliasBrw)->A1_COD
                    (cAliasPA)->A1_LOJA     := (cAliasBrw)->A1_LOJA      
                    (cAliasPA)->A1_NREDUZ   := (cAliasBrw)->A1_NREDUZ
                    (cAliasPA)->RECP56      := (cAliasBrw)->RECP56
                (cAliasPA)->( msUnlock() )

                (cAliasBrw)->( dbSkip() )
            Enddo

            (cAliasPA)->( dbGoTop() )

        Else

            cMsgErr	:=  "Não foram localizados Repatriamentos para Compensação"

            cMsgSol :=  "Somente Repatriamentos com as condições abaixo serão exibidos "    + CRLF +;
                        "1-Liquidados"                                                      + CRLF +;
                        "2-Não Compensados"                                                 + CRLF +;
                        "3-Mesma Moeda do Processo de Câmbio"                               + CRLF +;
                        "4-CNPJ Fornecedor igual CNPJ do Repatriamento"                     + CRLF +;
                        "5-Valor disponível da parcela igual Valor do Repatriamento"
            
        Endif

        (cAliasBrw)->( dbCloseArea() )

    Else
        cMsgErr	:=  "Fornecedor informado na parcela de câmbio não localizado!" + CRLF +;
                    "Código " + TRB->WB_FORN + "| Loja " + TRB->WB_LOJA 

        cMsgSol :=  "Entre em contato com o administrador Protheus  "

    Endif

    FWRestArea( aAreaAtu )
    FWRestArea( aAreaSA2 )

Return(lRet)
//------------------------------------------------------------------
/*/{Protheus.doc} fCriaCols
            Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Monta Colunas para o Browser

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
/*/
//-------------------------------------------------------------------
Static Function fCriaCols()
	Local nAtual   := 0
	Local aColunas := {}
	Local aEstrut  := {}
	Local oColumn

	//Adicionando campos que serão mostrados na tela
	//[1] - Campo da Temporaria
	//[2] - Titulo
	//[3] - Tipo
	//[4] - Tamanho
	//[5] - Decimais
	//[6] - Máscara

	aAdd(aEstrut, { 'P56_PO_NUM'    ,'PO do Repatriamento'  ,GetSX3Cacha("P56_PO_NUM"   ,"X3_TIPO") ,GetSX3Cacha("P56_PO_NUM"   ,"X3_TAMANHO")  ,GetSX3Cacha("P56_PO_NUM"   ,"X3_DECIMAL")  ,GetSX3Cache("P56_PO_NUM"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { 'P56_E1NUM'	    ,'Título'	            ,GetSX3Cacha("P56_E1NUM"    ,"X3_TIPO") ,GetSX3Cacha("P56_E1NUM"    ,"X3_TAMANHO") ,GetSX3Cacha("P56_E1NUM"     ,"X3_DECIMAL")  ,GetSX3Cache("P56_E1NUM"    ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { 'P56_E1PREF'	,'Prefixo'			    ,GetSX3Cacha("P56_E1PREF"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1PREF"   ,"X3_TAMANHO")  ,GetSX3Cacha("P56_E1PREF"   ,"X3_DECIMAL")  ,GetSX3Cache("P56_E1PREF"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { 'P56_E1PARC'	,'Parcela'	            ,GetSX3Cacha("P56_E1PARC"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1PARC"   ,"X3_TAMANHO")  ,GetSX3Cacha("P56_E1PARC"   ,"X3_DECIMAL")  ,GetSX3Cache("P56_E1PARC"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { 'P56_E1TIPO'	,'Tipo'	                ,GetSX3Cacha("P56_E1TIPO"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1TIPO"   ,"X3_TAMANHO")  ,GetSX3Cacha("P56_E1TIPO"   ,"X3_DECIMAL")  ,GetSX3Cache("P56_E1TIPO"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { 'P56_E1MOED'	,'Moeda'			    ,GetSX3Cacha("P56_E1MOED"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1MOED"   ,"X3_TAMANHO")  ,GetSX3Cacha("P56_E1MOED"   ,"X3_DECIMAL")  ,GetSX3Cache("P56_E1MOED"   ,"X3_PICTURE" )  }   )
    aAdd(aEstrut, { 'P56_E1VALO'	,'Valor'			    ,GetSX3Cacha("P56_E1VALO"   ,"X3_TIPO") ,GetSX3Cacha("P56_E1VALO"   ,"X3_TAMANHO")  ,GetSX3Cacha("P56_E1VALO"   ,"X3_DECIMAL")  ,GetSX3Cache("P56_E1VALO"   ,"X3_PICTURE" )  }   )
    aAdd(aEstrut, { 'A1_COD'        ,'Cód. Cli'             ,GetSX3Cacha("A1_COD"       ,"X3_TIPO") ,GetSX3Cacha("A1_COD"       ,"X3_TAMANHO")  ,GetSX3Cacha("A1_COD"       ,"X3_DECIMAL")  ,GetSX3Cache("A1_COD"       ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { 'A1_LOJA'       ,'Loja Cli'             ,GetSX3Cacha("A1_LOJA"      ,"X3_TIPO") ,GetSX3Cacha("A1_LOJA"      ,"X3_TAMANHO")  ,GetSX3Cacha("A1_LOJA"      ,"X3_DECIMAL")  ,GetSX3Cache("A1_LOJA"      ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { 'A1_NREDUZ'     ,'Cliente'              ,GetSX3Cacha("A1_NREDUZ"    ,"X3_TIPO") ,GetSX3Cacha("A1_NREDUZ"    ,"X3_TAMANHO")  ,GetSX3Cacha("A1_NREDUZ"    ,"X3_DECIMAL")  ,GetSX3Cache("A1_NREDUZ"    ,"X3_PICTURE" )  }   )
    
	//Percorrendo todos os campos da estrutura
	For nAtual := 1 To Len(aEstrut)
		//Cria a coluna
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasPA + '->' + aEstrut[nAtual][1] +'}'))      //Campo
		oColumn:SetTitle(aEstrut[nAtual][2])                                        //Título do campo
		oColumn:SetType(aEstrut[nAtual][3])                                         //Tipo de caractere
		oColumn:SetSize(aEstrut[nAtual][4])                                         //Definição do tamanho
		oColumn:SetDecimal(aEstrut[nAtual][5])                                      //Decimais
		oColumn:SetPicture(aEstrut[nAtual][6])                                      //Máscara

		//Adiciona a coluna
		aAdd(aColunas, oColumn)
	Next

Return aColunas
