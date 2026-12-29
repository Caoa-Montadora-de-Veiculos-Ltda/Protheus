#include "TOTVS.CH"
/*/{Protheus.doc} J0170010
            Job Liquidação CR
            Analisa dados e gera Muro P45 para envio para o Dealenet
            
@author     Alexandre Caetano 
@since      18/12/2025
@param      aParam  ,array  ,[1]-Empresa
                             [2]-Filial
@version    12.1.2410
@history    01/12/2026 - Chamado 001028 - Titulo unico (U_fLiqDeal): comeca pela filial do job e para na filial em que
            achou o titulo (antes consultava a SE1 em todas as filiais a cada baixa).
/*/
User Function J0170010( aParam  as array, _XIDP45 as character )
    Local aArea         as array
    Local aButtons      as array
    Local aFil 	        as array
    Local aSays         as array
    Local aSM0          as array
    Local cCtrlErr      as character
    Local cEmp          as character
    Local cFil          as character
    Local cMsgExec      as character
    Local cMsgErr       as character               
    Local cMsgSoL       as character
    Local cUserLoc      as character
    Local cSenhLoc      as character
    Local cEmpShare	    as character    
    Local cUnidShare	as character        
    Local cFilShare	    as character  
    Local cMsgAux       as character
    Local cDirLog       as character
    Local lJob          as logical
    Local lRet          as logical
    Local n_Fil         as numeric
    Local nOpca         as numeric
    Local nFilTam	    as numeric
    Local nPosFil       as numeric
    Local oSay          as object
    Local cFilJob       as character

    Private bErro       as codeblock

    Default aParam      := {}
    Default _XIDP45    := ""

    aArea               := FWGetArea()
    lJob                := .f.
    oSay                := Nil
    cCtrlErr		    := ""
    cMsgExec            := ""
    cMsgErr             := ""
    cMsgSoL             := ""
    lRet                := .t.
    aButtons            := {}
    aSays               := {}
    nOpca               := 9

    bErro	            := ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros 

    Begin Sequence

        if Len(aParam) > 0  //Schedule 

            lJob        := .t.

            //Abre empresa
            cEmp        := aParam[1]
            cFil        := aParam[2]
            cUserLoc    := GetSrvProfString( "FS_RPCUSER"       ,"" )
            cSenhLoc    := GetSrvProfString( "FS_RPCPASSWORD"   ,"" )
        
            RpcSetEnv( cEmp ,cFil   ,cUserLoc   ,cSenhLoc   ,"FIN"  )

            aSM0    := FWLoadSM0( .t. , .f. ) 
	        cFilAtu	:= ""

            //Para job executar em todas as filiais		
	        aFil 				:= LoadFils() 

            //Chamado 001028 - titulo unico (_XIDP45, vindo do U_fLiqDeal): comeca pela filial do job e para quando achar
            If !Empty(_XIDP45)
                nPosFil         := Ascan( aFil  ,{|x| Alltrim(x) == Alltrim(cFilAnt) } )
                If nPosFil > 1
                    cFilJob     := aFil[nPosFil]
                    aDel( aFil  ,nPosFil )
                    aIns( aFil  ,1 )
                    aFil[1]     := cFilJob
                Endif
            Endif

	        For n_Fil := 1 to Len(aFil)

                //Verifica compartilhamento da tabela ZZT [Evitar processamento desnecessário]
                nPosFil 		:= Ascan( aSM0	,{|x| Alltrim(x[2]) == aFil[n_Fil] }	)

                if nPosFil == 0

                    cMsgAux :=  FWTimeStamp(2) + " | Filial - " + aFil[n_Fil] + " | [JOB J0170010]  "   + CRLF	+;
                                "Filial não localizada "    											+ CRLF  +;
                                Replicate( "-"	,50 ) 													+ CRLF						
                    			
                    cMsgErr	+= cMsgAux                     	

                    //Log no console
                    fMsgCnsle(cMsgAux)			

                    Loop

                Endif

                cEmpShare		:= FWModeAccess( "SE1"	,1 )
                cUnidShare		:= FWModeAccess( "SE1"	,2 )
                cFilShare		:= FWModeAccess( "SE1"	,3 )

                nFilTam			:= 0

                If cEmpShare == "E"
                    nFilTam		+= Len( Alltrim( aSM0[nPosFil	,13] )	)
                Endif

                If cUnidShare == "E"
                    nFilTam		+= Len( Alltrim( aSM0[nPosFil	,14] )	)
                Endif

                If cFilShare == "E"
                    nFilTam		+= Len( Alltrim( aSM0[nPosFil	,15] )	)
                Endif

                if cFilAtu <> SubStr( aFil[n_Fil]	,1	,nFilTam )

                    cFilAtu	:= SubStr( aFil[n_Fil]	,1	,nFilTam )

                Else

                    //Filial compartilhada não executa sem necessidade
                    Loop

                Endif
                //--------------------------

		        cFilAnt 		:= aFil[n_Fil]
		        cNumEmp 		:= cEmpAnt + cFilAnt

                cDirLog  		:= SuperGetMv( "MV_LOGDEA"	,.f.	,"DEALERNET/LOG/" 		)

                lRet        := FiltroMuro( lJob  ,oSay ,@cMsgExec, _XIDP45 )

                 //Log no console
                cMsgAux     :=  FWTimeStamp(2) + " Final do Processamento J0170010 | Filial - " + cFilAnt   + CRLF  +;
                                "Geração de Muro Liquidação CR "                                            + CRLF  +;
                                cMsgExec        

                cMsgErr     += cMsgAux

                fMsgCnsle( cMsgAux )                   
              
                //Chamado 001028 - titulo unico ja gravado no muro: nao percorre as demais filiais
                If !Empty(_XIDP45) .And. lRet
                    Exit
                Endif
              
            Next

        Else
                
            aAdd(aButtons   ,{ 1,.T.,{ |o|nOpca:= 1 ,o:oWnd:End()   } }     )
		    aAdd(aButtons   ,{ 2,.T.,{ |o|nOpca:= 0 ,o:oWnd:End()   } }     )
            
            aAdd(aSays      ,"Esta rotina tem o objetivo de gerar dados de Liquidações"     )
            aAdd(aSays      ,"de títulos a receber na tabela Muro P45"                      )
            aAdd(aSays      ,"Retorno de dados de títulos liquidados Dealernet"             )
        
            FormBatch( "Geração Liquidação CR"    ,aSays  ,aButtons )

	        If nOpca == 1

                FWMsgRun(	NIL									                                            ,; 
                            {|oSay| CursorWait()                                                            ,;
                                    lRet := FiltroMuro( lJob  ,oSay ,@cMsgExec, _XIDP45 )                            ,;
                                    CursorArrow()                                                            ;
                            }			                                                                    ,;
                            "Aguarde!"							                                            ,; 
                            "Filtrando dados de Liquidação CR"	                                             ;
                        ) 	     

            Endif             

        Endif

        if nOpca == 0
            //Log no console
            cMsgSol     :=  FWTimeStamp(2) + " Final do Processamento J0170010"                     + CRLF  +;
                            "Geração de Muro Liquidação CR "                                        + CRLF  +;
                            "Operação aboratada pelo usuário"

        Else
            //Log no console
            cMsgSol     :=  FWTimeStamp(2) + " Final do Processamento J0170010"                     + CRLF  +;
                            "Geração de Muro Liquidação CR "                                        + CRLF  +;
                            cMsgExec
        Endif
        
        If !lJob 

            Aviso( iif( lRet ,"SUCESSO"  ,"FALHA" ) ,cMsgSol    ,{"Ok"} ) 

        Else

            cArqLog		:= 	GetSrvProfString( "StartPath"	,"" ) + cDirLog + ;
						    DtoS( date() ) + StrTran( time()	,":"	,"" ) + "LOG_J0170010.TXT"	

            nHdlError 	:= FCreate( cArqLog, 0 )

            if nHdlError > 0
                FWrite( nHdlError	,cMsgErr	)
                FClose( nHdlError 				)
            Endif

        Endif

    End Sequence

    ErrorBlock( bErro )	//Fim do Controle de Erro

	If !Empty( cCtrlErr ) //Erro de Execução

        cMsgErr     :=   FWTimeStamp(2) + " Ocorreu um erro crítico e esta rotina foi encerrada "   + CRLF  +;
                        "Retorno Protheus "                                                         + CRLF  +;
                        cCtrlErr            

        cMsgSoL     :=  "Entre em contato com o Administrador Protheus"

        //Log no console
        fMsgCnsle( cMsgErr + CRLF + cMsgSol )

        if !lJob    //Log em Tela 

            //TDN - https://tdn.totvs.com/display/public/framework/Help
            Help(	NIL											,;  //cRotina	Caracter	Mantido por compatibilidade, não utilizar                                                                                                                                                                                                                               
                    NIL											,;  //nLinha	Numérico	Mantido por compatibilidade, não utilizar	                                                                                                                                                                                                                   
                    "J0170010X"                                 ,;  //cCampo	Caracter	Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem                                                                                                                                                                                                                   
                    "J0170010-OutBound CR Liq Dealernet"		,;  //cNome		Caracter	Caso informado, substitui o cCampo(Usado para o cMensagem)                                                                                                                                                                                                                               
                    cMsgErr						                ,;  //cMensagem	Caracter	Mensagem apresentada pelo help quando o código não é informado                                                                                                                                                                                                                  
                    1											,;  //nLinha1	Numérico	Linha inicial para apresentar a mensagem                                                                                                                                                                                                                                
                    0											,;  //nColuna	Numérico	Coluna inicial para apresentar a mensagem                                                                                                                                                                                                                   
                    NIL											,;  //lPop		Lógico		Mantido por compatibilidade, não utilizar                                                                                                                                                                                                                              
                    NIL											,;  //hWnd		Objeto		Mantido por compatibilidade, não utilizar                                                                                                                                                                                                                               
                    NIL											,;  //nHeight	Numérico	Mantido por compatibilidade, não utilizar                                                                                                                                                                                                                               
                    NIL											,;  //nWidth	Numérico	Mantido por compatibilidade, não utilizar                                                                                                                                                                                                                              
                    NIL											,;  //lGravaLog	Lógico		Indica se deve gravar log da mensagem de Help                                                                                                                                                                                                                               
                    {cMsgSol}	                                 ;  //aSoluc	Array		Array simples com mensagem de solução para o Help
                )    

        Endif

	Endif

    FWRestArea( aArea )

Return(nil)
/*/{Protheus.doc} FiltroMuro            
            Analisa dados SE1 x P45            
            
@author     Alexandre Caetano 
@since      18/12/2025
@param      lJob        ,logical    ,Indica se esta sendo executado via Job 
            oSay        ,object     ,Objeto para atualização do texto em tela
            cMsgExec    ,character  ,Mensagem da execução - @Referência
@version    12.1.2410
/*/
Static Function FiltroMuro( lJob        as logical  ,;
                            oSay        as object   ,;
                            cMsgExec    as character,;
                            _XIDP45    as character ;
                          )
    Local cAliasLiq     as character
    Local cInRecP45     as character
    Local cMsgErr       as character
    Local cMsgSol       as character
    Local cUpdP45       as character
    Local lRet          as logical
    
    cInRecP45           := ""
    cMsgSoL             := ""
    lRet                := .t.

    /* REGRA
       - Se foi chamado dentro do P.E F70GRSE1 recebo o ID e processo somente este registro - performance
       - Se foi chamado pelo schedule pega todos os titulos dealernet que sofreram baixa (E1_SALDO  = 0)
    */
    If !Empty(_XIDP45)
        cFiltro := "%AND E1_XIDP45 = '" + alltrim(_XIDP45) + "'%"
    Else
        cFiltro := "%AND E1_SALDO  = 0  %"
    EndIf

    //Filta tí­tulos li­quidados não enviados para o Dealernet
    cAliasLiq           := GetNextAlias()
    BeginSQL Alias cAliasLiq

        SELECT 	    SE1.R_E_C_N_O_ AS RECSE1, P45.R_E_C_N_O_ AS RECP45, P45.P45_STATUS, ZZT.R_E_C_N_O_ AS RECZZT

        FROM	    %table:SE1% SE1

        INNER JOIN	%table:P45%	P45 ON  (	    P45_ID      = E1_XIDP45 
                                          AND 	P45_STAPRC  = '1'
                                          AND   P45_LIQUID  = ' '
                                          AND 	P45.%notdel%
                                        )

        INNER JOIN	%table:ZZT%	ZZT ON	(	    ZZT_ID = P45_IDZZT 
                                          AND 	ZZT.%notdel%
                                        )

        WHERE	E1_FILIAL	= %xfilial:SE1% 
                %Exp:cFiltro%
            AND	SE1.%notdel%

    EndSQL
    //---

    if (cAliasLiq)->( !EoF() )

        //Atualiza P45 [evitar duplicidade]
        //Formata IN para  Update SQL
        Do While (cAliasLiq)->( !EoF() )

            cInRecP45 += Alltrim( Str( (cAliasLiq)->RECP45  ,0 ) ) + ","

            (cAliasLiq)->( dbSkip() )
        Enddo

        (cAliasLiq)->( dbGoTop() )
        //---

        //Atualiza Status P45
        cInRecP45   := SubStr( cInRecP45    ,1  ,Len(cInRecP45)-1 )

        cUpdP45 := " UPDATE " + RetSqlName("P45") 
        cUpdP45 += " SET    P45_STATUS = 'P' "
        cUpdP45 += " WHERE  R_E_C_N_O_ IN (" + cInRecP45 + ")"

        If TCSQLExec(cUpdP45) >= 0  //SUCESSO Update      
        
            if !lJob

                oSay:cCaption    := "Gerando dados na tabela Muro P45"
                ProcessMessages()

            Endif
            
            GravaMuro( lJob ,oSay   ,cAliasLiq  ,@cMsgExec )

        Else                        //FALHA Update

            lRet    := .f.

            cMsgErr :=  "Falha na execução do Update da tabela P45 "    + CRLF  +;
                        "Retorno SQL "                                  + CRLF  +;
                        TCSQLError()            

            cMsgSoL :=  "Entre em contato com o Administrador Protheus"

            //Log no console
            fMsgCnsle( cMsgErr + CRLF + cMsgSol )

            if !lJob    //Log em Tela 

                Help(	NIL											            ,;  
                        NIL											            ,;
                        "J0170010B"                                             ,;
                        "J0170010-OutBound CR Liq Dealernet"		            ,; 
                        cMsgErr						                            ,;
                        1											            ,;	 
                        0											            ,;
                        NIL											            ,; 
                        NIL											            ,; 
                        NIL											            ,; 
                        NIL											            ,; 
                        NIL											            ,; 
                        {cMsgSol}	                                             ;
                    )    

            Endif

        EndIf
        //---

    Else

        lRet    := .f.

        cMsgErr :=  FWTimeStamp(2) + " Liquidação CR"                   + CRLF  +;
                    "Não existem dados para envio para o Dealernet"

        //Log no console
        fMsgCnsle( cMsgErr )

        if !lJob    //Log em Tela 

            Help(	NIL											                ,;  
                    NIL											                ,;
                    "J0170010A"                                                 ,;
                    "J0170010-OutBound CR Liq Dealernet"		                ,; 
                    cMsgErr						                                ,;
                    1											                ,;	 
                    0											                ,;
                    NIL											                ,; 
                    NIL											                ,; 
                    NIL											                ,; 
                    NIL											                ,; 
                    NIL											                ,; 
                    {cMsgSol}	                                                 ;
                )    

        Endif

    Endif

    (cAliasLiq)->( dbCloseArea() )

Return(lRet)
/*/{Protheus.doc} GravaMuro            
            Gera Muro P45 para envio para o Dealenet
            
@author     Alexandre Caetano 
@since      18/12/2025
@param      lJob        ,logical    ,Indica se esta sendo executado via Job 
            oSay        ,object     ,Objeto para atualização do texto em tela
            cAliasLiq   ,character  ,Tabela temporária
            cMsgExec    ,character  ,Mensagem da execução - @Referência

@version    12.1.2410
/*/
Static Function GravaMuro(  lJob        as logical      ,;
                            oSay        as object       ,;
                            cAliasLiq   as character    ,;
                            cMsgExec    as character     ;
                         )
    Local aDadosP45 as array
    Local cMsgREC   as character
    Local cX3Campo  as character
    Local n_CMP     as numeric
    Local xDado

    aDadosP45       := {}
    cMsgREC         := FWTimeStamp(2) + " Registro incluído pela Rotina de Liquidação CR [Aguardando envio Dealernet]"

    SX3->( dbSetOrder(1) )  //X3_ARQUIVO+X3_ORDEM

    //Alias posicionado no TOPO
    Do While (cAliasLiq)->( !EoF() )

        SE1->( dbGoTo((cAliasLiq)->RECSE1) ) 
 	    P45->( dbGoTo((cAliasLiq)->RECP45) ) 
        ZZT->( dbGoTo((cAliasLiq)->RECZZT) ) 

        RecLock( "P45"  ,.f. ) 
            P45->P45_STATUS := (cAliasLiq)->P45_STATUS
            P45->P45_LIQUID := "S"
        P45->( msUnLock() )

        RecLock( "ZZT"  ,.f. ) 
             ZZT->ZZT_MSGULT := cMsgREC
        ZZT->( msUnLock() )

        SX3->( msSeek( "P45" ) )

        Do While SX3->( !EoF() ) .and. SX3->X3_ARQUIVO == "P45"

            If  SX3->X3_CONTEXT <> "V" 

                cX3Campo    := Alltrim(SX3->X3_CAMPO)
                
                if cX3Campo == "P45_ID"                    

                    aAdd( aDadosP45 ,{ cX3Campo      ,FWUUIDV4()        } )
                    aAdd( aDadosP45 ,{ "P45_IDSE1"   ,P45->&(cX3Campo)  } ) 

                Else
                    
                    xDado   := P45->&(cX3Campo)  

                    if !Empty(xDado)    
                        aAdd( aDadosP45 ,{cX3Campo,xDado})
                    Endif

                Endif

            Endif
            
            SX3->( dbSkip() )
        Enddo      
      
        RecLock( "P45"  ,.t.)
        For n_CMP    := 1 to Len(aDadosP45)

           If aDadosP45[n_CMP,1] == "P45_VLRPAG"
                P45->P45_VLRPAG := SE1->E1_VALOR          
            Elseif aDadosP45[n_CMP,1] == "P45_STAREC"
                P45->P45_STAREC := "3"
            Elseif aDadosP45[n_CMP,1] == "P45_DATREC"
                P45->P45_DATREC := date()
            Elseif aDadosP45[n_CMP,1] == "P45_HORREC"
                P45->P45_HORREC := time() 
            Elseif aDadosP45[n_CMP,1] == "P45_MSGREC"
                P45->P45_MSGREC := cMsgREC
            Elseif aDadosP45[n_CMP,1] == "P45_STATUS"
                P45->P45_STATUS := "E"               
            Elseif aDadosP45[n_CMP,1] == "P45_STAPRC"
                P45->P45_STAPRC := "1"                             
            Elseif aDadosP45[n_CMP,1] == "P45_DATPRC"
                P45->P45_DATPRC := CtoD( Space(8) )
            Elseif aDadosP45[n_CMP,1] == "P45_HORPRC"
                P45->P45_HORPRC := ""
            Elseif aDadosP45[n_CMP,1] == "P45_MSGPRC"
                P45->P45_MSGPRC := ""
            Elseif aDadosP45[n_CMP,1] == "P45_TPLIN"
                P45->P45_TPLIN := "3"
            Elseif aDadosP45[n_CMP,1] == "P45_STARET"
                P45->P45_STARET := "0"
            Elseif aDadosP45[n_CMP,1] == "P45_IDRET" //Gilvan - chamado 699 - Idret sequencial e unico para cada baixa
                P45->P45_IDRET  := U_F0162922( 1 ,"B" ) 
            Else
                P45->( FieldPut( FieldPos( aDadosP45[n_CMP,1] ) ,aDadosP45[n_CMP,2] ) )
            Endif
        Next
        P45->( msUnLock() )

        cMsgExec += "Prefixo - "    + SE1->E1_PREFIXO       +; 
                    " | Título - "  + SE1->E1_NUM           +;
                    " | Parcela - " + SE1->E1_PARCELA       +;
                    " | Tipo - "    + SE1->E1_TIPO          +;     
                    CRLF

        (cAliasLiq)->( dbSkip() )
    Enddo

Return(Nil)                        
/*/{Protheus.doc} fMsgCnsle            
            Imprime mensagem no console
            
@author     Alexandre Caetano 
@since      18/12/2025
@paran      ctxt    ,character  ,Texto que será impresso em console
@version    12.1.2410
/*/
Static function fMsgCnsle( ctxt as character )
    Default ctxt := ""

   Conout( FWTimeStamp(2) + ctxt )

Return(Nil)
//--------------------------------
/*/{Protheus.doc} CtrlErro
			Controle de erro

@type       Static function
@author     Alexandre Caetano
@since      16/04/2025
@param      oErroArq    ,object     ,Objeto com o erro
            cRetErr     ,character  ,Texto com erro  
@version 	12.1.2410
/*/
Static Function CtrlErro(oErroArq	,cRetErr)
	Local nI        := 2
    Local cLogErro  := ""

	Default cRetErr	:= ""

	If oErroArq:GenCode > 0
		cLogErro := '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + AllTrim(oErroArq:Description) + " | "
	EndIf  

	Do While (!Empty(ProcName(nI)))
		cLogErro += Trim(ProcName(nI)) + "(" + Alltrim(Str(ProcLine(nI))) + ") | " 
		nI ++
	EndDo   

	If Intransact()
		cLogErro += "Transacao desarmada | "
		Disarmtransaction()
	EndIf

	cRetErr	:= cLogErro

    BREAK

Return Nil
