#include "TOTVS.CH"

/*/{Protheus.doc} J0170020
            Job de envio dos dados tabela Muro P45 --> Dealernet
            
                        
@author     Alexandre Caetano 
@since      18/12/2025
@version    12.1.2410
@type       User Function
@return     Nil
@history    01/12/2026 - Chamado 001028 - Envio de um registro (U_fLiqDeal) em uma passada so, na filial do job (antes
            repetia em todas as filiais e reenviava quando o DealerNet falhava); sem recno valido nao roda sem filtro;
            limite de espera do TWsdlManager pelo FS_DLRNETT (padrao 30 s).
/*/
User Function J0170020( aParam  as array, aRecSel as array, DtBxTit )
    Local aArea         as array
    Local aButtons      as array
    Local aFil 	        as array
    Local aSays         as array
    Local aSM0          as array
    Local cCtrlErr      as character
    Local cEmp          as character
    Local cFil          as character
    Local cInRecP45     as character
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

    Private bErro       as codeblock

    Default aParam      := {}
    Default aRecSel     := {}
    Default DtBxTit     := Date()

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
    cInRecP45           := ""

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

            //Chamado 001028 - envio de um registro (aRecSel, vindo do U_fLiqDeal): uma passada so, na filial do job.
            //A consulta do FiltroMuro filtra o recno da ZZT e nao a filial: cada volta a mais repetia a consulta e, quando
            //o DealerNet falhava ou recusava (P45 volta a 'E'/'9'), repetia o envio, uma vez por grupo de filial.
            If Len(aRecSel) > 0
                nPosFil         := Ascan( aFil  ,{|x| Alltrim(x) == Alltrim(cFilAnt) } )
                aFil            := { Iif( nPosFil > 0 ,aFil[nPosFil] ,cFilAnt ) }
            EndIf

	        For n_Fil := 1 to Len(aFil)

                //Verifica compartilhamento da tabela ZZT [Evitar processamento desnecessário]
                nPosFil 		:= Ascan( aSM0	,{|x| Alltrim(x[2]) == aFil[n_Fil] }	)

                if nPosFil == 0

                    cMsgAux:= 	FWTimeStamp(2) + " | Filial - " + aFil[n_Fil] + " | [JOB J0170020]  "	+ CRLF	+;
                                "Filial não localizada "    											+ CRLF  +;
                                Replicate( "-"	,50 ) 													+ CRLF						

                    cMsgErr	+= cMsgAux   		

                    //Log no console
                    fMsgCnsle( cMsgAux )			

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

                lRet        := FiltroMuro( lJob  ,oSay ,@cMsgExec  ,@cInRecP45  ,aRecSel, DtBxTit )

                 //Log no console
                cMsgSol     :=  FWTimeStamp(2) + " Final do Processamento J0170020 | Filial - " + cFilAnt  + CRLF  +;
                                "Envio de Dados Dealernet Contas a Receber "                    + CRLF     + CRLF  +;
                                cMsgExec        

                fMsgCnsle( cMsgSol )                   
              
            Next

        ElseIf Len(aRecSel) > 0

            nOpca       := 1

            FWMsgRun(	NIL									                                ,; 
                        {|oSay| CursorWait()                                                ,;
                                lRet := FiltroMuro( lJob  ,oSay ,@cMsgExec  ,@cInRecP45  ,aRecSel, DtBxTit )   ,;
                                CursorArrow()                                                ;
                        }			                                                        ,; 
                        "Aguarde!"							                                ,; 
                        "Enviando registros selecionados"	                                 ;
                    )

        Else
     
            aAdd(aButtons   ,{ 1,.T.,{ |o|nOpca:= 1 ,o:oWnd:End()   } }     )
		    aAdd(aButtons   ,{ 2,.T.,{ |o|nOpca:= 0 ,o:oWnd:End()   } }     )
            
            aAdd(aSays      ,"Esta rotina tem o objetivo de enviar dados pendentes"         )
            aAdd(aSays      ,"de títulos a receber registrados na tabela Muro P45"          )
            aAdd(aSays      ,"Retorno de dados de títulos CR Dealernet"                     )
        
            FormBatch( "Envio de Dados Dealernet Contas a Receber "    ,aSays  ,aButtons    )

	        If nOpca == 1

                FWMsgRun(	NIL									                                ,; 
                            {|oSay| CursorWait()                                                ,;
                                    lRet := FiltroMuro( lJob  ,oSay ,@cMsgExec  ,@cInRecP45  ,aRecSel, DtBxTit )   ,;
                                    CursorArrow()                                                ;
                            }			                                                        ,;
                            "Aguarde!"							                                ,; 
                            "Filtrando dados para envio"	                                     ;
                        ) 	     

            Endif             

        Endif

        cMsgSol     :=  FWTimeStamp(2) + " Final do Processamento J0170020"         + CRLF  +;
                        "Envio de Dados Dealernet "                         + CRLF  + CRLF 

        if nOpca == 0
            cMsgSol += "Operação aboratada pelo usuário"
        Else
            cMsgSol += cMsgExec
        Endif

        //Log no console
        fMsgCnsle( cMsgSol )   

        If !lJob 
            Aviso( "Final de Processamento" ,cMsgSol    ,{"Ok"} )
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
        

        cMsgErr     :=  FWTimeStamp(2) + " |J0170020| Ocorreu um erro crítico e esta rotina foi encerrada "     + CRLF  +;
                        "Retorno Protheus "                                                                     + CRLF  +;
                        cCtrlErr            

        cMsgSoL     :=  "Entre em contato com o Administrador Protheus"

        //Log no console
        fMsgCnsle( cMsgErr + CRLF + cMsgSol )
        

        if !lJob    //Log em Tela 

            //TDN - https://tdn.totvs.com/display/public/framework/Help
            Help(	NIL											,;  //cRotina	Caracter	Mantido por compatibilidade, não utilizar
                    NIL											,;  //nLinha	Numérico	Mantido por compatibilidade, não utilizar
                    "J0170020X"                                 ,;  //cCampo	Caracter	Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                    "J0170020-OutBound Dealernet"		        ,;  //cNome		Caracter	Caso informado, substitui o cCampo(Usado para o cMensagem)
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
            Filtra dados pendentes de envio
                Envios previstos
                Sincronização [Inclusão/Cancelamento/Prorrogação]
                Títulos Liquidados
            
@author     Alexandre Caetano 
@since      18/12/2025
@param      lJob        ,logical    ,Indica se esta sendo executado via Job 
            oSay        ,object     ,Objeto para atualização do texto em tela
            cMsgExec    ,character  ,Mensagem da execução - @Referência
@version    12.1.2410
@see C68DelDev (CAOA68.PRW)
/*/
Static Function FiltroMuro( lJob        as logical      ,;
                            oSay        as object       ,;
                            cMsgExec    as character    ,;
                            cInRecP45   as character    ,;
                            aRecSel     as array        ,;
                            DtBxTit     as date          ;
                          )
    Local aConect       as array  
    Local aRegP45       as array 
    Local aPergs        as array  
    Local cAliasEnv     as character
    Local cMsgErr       as character
    Local cMsgSol       as character
    Local cUpdP45       as character
    Local cFiltro       as character
    Local lRet          as logical
    Local oTWSDLMngr    as object
    Local cInRecZZT     as character
    Local cUpdZZT       as character
    Local cNumDoc       as character
    Local cInZZT        as character
    Local nI            as numeric
    Local lApagou       as logical

    Default aRecSel     := {}

    Private aRegTot     as array
        
    cMsgSoL             := ""
    cMsgErr             := ""
    cNumDoc             := ""
    cFiltro             := "% %"
    cInZZT              := ""
    lRet                := .t.
    aConect             := {.t. ,""}
    oTWSDLMngr          := Nil
    aRegP45             := {}
    aRegTot             := {}
    aPergs              := {}
    cInRecZZT           := ""
    cAliasEnv           := GetNextAlias()

    If Len(aRecSel) > 0

        For nI := 1 To Len(aRecSel)
            If ValType(aRecSel[nI]) == "N" .And. aRecSel[nI] > 0   //Chamado 001028 - so recno valido
                cInZZT += AllTrim(cValToChar(aRecSel[nI])) + ","
            EndIf
        Next

        If !Empty(cInZZT)
            cInZZT  := SubStr(cInZZT, 1, Len(cInZZT) - 1)
            cFiltro := "%AND ZZT.R_E_C_N_O_ IN (" + cInZZT + ")%"
        Else
            //Chamado 001028 - registro pedido sem recno valido: nao roda sem filtro (enviaria todas as pendencias da base)
            cMsgExec    += FWTimeStamp(2) + " J0170020 - registro de liquidacao nao localizado; nada enviado (fica para o schedule)" + CRLF
            Return(.F.)
        EndIf

    EndIf

    BeginSQL Alias cAliasEnv
        
        SELECT 	    P45.R_E_C_N_O_ AS RECP45, 
                    ZZT.R_E_C_N_O_ AS RECZZT, 
                    P45.P45_TPLIN  AS TPLIN, 
                    P45.P45_LIQUID AS LIQUID, 
                    P45.P45_STATUS AS STATP45,
                    P45.P45_STARET AS STARET

        FROM	    %table:P45%	P45        

        INNER JOIN	%table:ZZT%	ZZT ON	(	    ZZT_ID = P45_IDZZT 
                                           AND ZZT.%notdel%
                                        )

        WHERE   P45_STATUS  =  'E'                 
        AND P45_CHVSE1 <> ''                                       
        AND	P45.%notdel%
            %Exp:cFiltro%

        ORDER BY ZZT.R_E_C_N_O_, P45.P45_TPLIN

    EndSQL
    //---

    if (cAliasEnv)->( !EoF() )

        //Atualiza P45 [evitar duplicidade]
        //Formata IN para Update SQL
        Do While (cAliasEnv)->( !EoF() )

            cInRecP45   += Alltrim( Str( (cAliasEnv)->RECP45  ,0 ) ) + ","
            cInRecZZT   += Alltrim( Str( (cAliasEnv)->RECZZT  ,0 ) ) + ","

            (cAliasEnv)->( dbSkip() )
        Enddo

        (cAliasEnv)->( dbGoTop() )
        //---

        //Atualiza Status P45
        cInRecP45       := SubStr( cInRecP45    ,1  ,Len(cInRecP45)-1 )
        cInRecZZT       := SubStr( cInRecZZT    ,1  ,Len(cInRecZZT)-1 )

        cUpdP45         := " UPDATE " + RetSqlName("P45") 
        cUpdP45         += " SET P45_STATUS = 'P' "
        cUpdP45         += " WHERE R_E_C_N_O_ IN (" + cInRecP45 + ")"

        cUpdZZT         := " UPDATE " + RetSqlName("ZZT") 
        cUpdZZT         += " SET ZZT_STATUS = 'P' "
        cUpdZZT         += " WHERE R_E_C_N_O_ IN (" + cInRecZZT + ")"

        If TCSQLExec(cUpdP45) >= 0  .and. TCSQLExec(cUpdZZT) >= 0 //SUCESSO Update      
        
            if !lJob

                oSay:cCaption    := "Enviando dados para Dealernet - Conexão"
                ProcessMessages()

            Endif

            SE1->( dbSetOrder(1) )  //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO

            Do While (cAliasEnv)->( !EoF() ) 
                
                if Ascan( aRegTot	,{|x| x ==  (cAliasEnv)->RECP45 }	) > 0 .AND.  Alltrim((cAliasEnv)->TPLIN) <> '3'
                    (cAliasEnv)->( dbSkip() )
                    Loop                        
                Endif

                ZZT->( dbGoTo( (cAliasEnv)->RECZZT ) )
                P45->( dbGoTo( (cAliasEnv)->RECP45 ) )

                lRet := .T. 

                if ZZT->ZZT_MOTOPE == "1"   
                    //Liquidação
                    // Chamado 000917 - Foi inserida uma camada extra de segurança para enviar apenas para os Regs P45 pendentes de Liquidação
                    If !Empty( P45->P45_IDSE1 ) .AND.  Alltrim((cAliasEnv)->TPLIN) == '3' .AND. Alltrim((cAliasEnv)->STATP45) == 'E' .AND. Alltrim((cAliasEnv)->STARET) $ "0/9" //0=Pendente retorno 9=Falha de retorno(reprocessa)

                        if SE1->( msSeek( Alltrim( P45->P45_CHVSE1 ) ) )

                            if aConect[2] <> "LIQ"                            
                                aConect     := AbreConect( "LIQ"    ,@oTWSDLMngr    ,@cMsgExec  )                           
                            Endif

                            if aConect[1]

                                cTitMsg     := "Liquidação de Título a Receber - "
                                cSoapXML    := GeraXML("LIQ", DtBxTit)     

                            Else

                                lRet := .F. 
                            
                            Endif

                        Else

                            //Atualiza Status
                            cMsgExec    +=  FWTimeStamp(2)  + " ATENÇÃO"                                + CRLF  +;
                                            "Título não localizado na tabela do Contas a Receber "      + CRLF  +;
                                            "Chave SE1 - " + P45->P45_CHVSE1                    + CRLF  + CRLF  +;
                                            "Dados não podem ser enviados para o Dealernet"             + CRLF
                                
                        Endif
                        
                    
                    Else    //Sincronização

                        if aConect[2] <> "RET"                            
                            aConect     := AbreConect( "RET"    ,@oTWSDLMngr    ,@cMsgExec  )                           
                        Endif

                        if aConect[1]

                            aRegP45     := {}
                            cTitMsg     := " Sincronização de Título a Receber - "
                            aRegP45     := PosUltParc()
                            cSoapXML    := GeraXML("RET")                                      

                        Else

                            lRet := .F.  
                        
                        Endif
                    
                    Endif

                Elseif ZZT->ZZT_MOTOPE == "2" // Exclusão / Cancelamento
                    // Chamado 000913
                    // Valida se o título realmente está excluído no Protheus (SE1) 
                    lApagou := !(SE1->( msSeek( Alltrim( P45->P45_CHVSE1 ) ) ))

                    If !lApagou
                            //Atualiza Status
                            cMsgExec    +=  FWTimeStamp(2)  + " ATENÇÃO"                                 + CRLF  +;
                                            "Título ainda não foi excluído na tabela do Ctas a Receber " + CRLF  +;
                                            "Chave SE1 - " + P45->P45_CHVSE1                    + CRLF   + CRLF  +;
                                            "Dados não podem ser enviados para o Dealernet"              + CRLF
                    Else

                        if aConect[2] <> "RET"
                            aConect     := AbreConect( "RET"    ,@oTWSDLMngr    ,@cMsgExec  )
                        Endif
                        
                        if aConect[1]

                            aRegP45     := {}
                            cTitMsg     := "Exclusão de Título a Receber - "
                            aRegP45     := PosUltParc()
                            cSoapXML    := GeraXML("RET")                                                           

                        Else

                            lRet := .F.
                        
                        Endif
                    EndIf

                Elseif ZZT->ZZT_MOTOPE == "4" // Prorrogação

                    if aConect[2] <> "RET"
                        aConect     := AbreConect( "RET"    ,@oTWSDLMngr    ,@cMsgExec  )
                    Endif
                    
                    if aConect[1]

                        aRegP45     := {}
                        cTitMsg     := "Prorrogação de Título a Receber - "
                        aRegP45     := PosUltParc()
                        cSoapXML    := GeraXML("RET")                                                           

                    Else

                        lRet := .F.
                    
                    Endif
                    
                Endif

                if lRet
                    lRet        := EnviaMuro(    lJob    ,oSay           ,cSoapXML  ,@cMsgExec  ,@oTWSDLMngr    ,cTitMsg    ,aRegP45  )
                Endif

                //Valida retorno do Envio
                if !lRet
                    Exit
                Endif
                
                (cAliasEnv)->( dbSkip() )
            Enddo

        Else                        //FALHA Update

            cInRecP45   := ""
            lRet        := .f.

            cMsgErr     :=  FWTimeStamp(2) + " Falha na execução do Update da tabela P45 "  + CRLF  +;
                            "Retorno SQL "                                                  + CRLF  +;
                            TCSQLError()            

            cMsgSoL     :=  "Entre em contato com o Administrador Protheus"              

        EndIf
        //---
            
        If !lRet 

        
            if !lJob

                oSay:cCaption    := "Executando Rollback"
                ProcessMessages()

            Endif

            RollBackP45( cAliasEnv  ,cMsgExec )

        Endif

    Else

        cMsgErr     :=  FWTimeStamp(2) + " J0170020-Envio Dealernet"                        + CRLF  +;
                        "Não existem dados para envio para o Dealernet"
    Endif

    cMsgExec        += cMsgErr + CRLF + cMsgSoL

    (cAliasEnv)->( dbCloseArea() )

Return(lRet)
/*/{Protheus.doc} AbreConect            
            Abre a conexão para consumo do WS
            
@author     Alexandre Caetano 
@since      18/12/2025
@param      cTipo       ,Tipo de Conexão        ,[LIQ/RET]
            oTWSDLMngr  ,objeto                 ,objeto de conexão
            cMsgExec    ,character              ,Mensagem da execução - @Referência
@version    12.1.2410
/*/
Static Function AbreConect( cTipo       as character    ,;
                            oTWSDLMngr  as object       ,;
                            cMsgExec    as character     ;
                          )
    Local aRet                  as array
    Local cMetodo               as character
    Local cURL                  as character
    Local lEnvSucess            as logical
    
    Default cTipo               := ""

    lEnvSucess                  := .T.
    aRet                        := {.T. ,cTipo}
 
    cURL                        := SuperGetMV("FS_DLRNETQ", .F., "http://172.22.9.40/caoa_emergencial/AWS_CAOAProtheus.aspx?wsdl") 
                                                                
    if cTipo == "LIQ"
        cMetodo                 := "BAIXACONTASRECEBER"        
    Elseif cTipo == "RET"
        cMetodo                 := "RETORNOCONTASRECEBER"
    Elseif Empty(cTipo)
        lEnvSucess              := .F.
        aRet                    := {.F. ,cTipo}
    Endif

    if lEnvSucess
        oTWSDLMngr              := TWSDLManager():New()
        oTWSDLMngr:lProcResp    := .F.
        //Chamado 001028 - limite de espera do DealerNet (segundos); sem ele vale o padrao do TWsdlManager (120 s) na leitura do WSDL e no envio.
        //Parametro opcional: sem o FS_DLRNETT no dicionario vale 30.
        oTWSDLMngr:nTimeout     := SuperGetMV( "FS_DLRNETT" ,.F. ,30 )

        If !(oTWSDLMngr:ParseURL(cURL))
            cMsgExec            := FWTimeStamp(2) + " - Erro: Arquivo WSDL informado invalido." + CRLF + Alltrim(oTWSDLMngr:cError) + CRLF
            aRet                := {.F. ,cTipo}
        Else

            // Define a operação
            If !(oTWSDLMngr:SetOperation(cMetodo))
                cMsgExec        := FWTimeStamp(2) + " - Erro: Não foi possível estabelecer a chamada do método " + cMetodo + CRLF
                aRet            := {.F. ,cTipo}
            EndIf

        Endif

    Endif

Return(aRet)
/*/{Protheus.doc} EnviaMuro            
            Faz envio dos dados para o Dealernet
            Integração SOAP 

            Retorno
                <SOAP-ENV:Envelope xmlns:SOAP-ENV="http://schemas.xmlsoap.org/soap/envelope/" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:SOAP-ENC="http://schemas.xmlsoap.org/soap/encoding/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
                    <SOAP-ENV:Body>
                        <WS_CAOAProtheus.BAIXACONTASRECEBERResponse xmlns="DealerNet">
                            <Sdt_protheusretornoresposta>
                                <SDT_ProtheusRetornoResposta.SDT_ProtheusRetornoRespostaItem>
                                <Empresa>2010</Empresa>
                                <Filial>2001</Filial>
                                <Divisao>0177</Divisao>
                                <DocumentoIdentificador>31730031870</DocumentoIdentificador>
                                <CodigoParceiro>D29283192</CodigoParceiro>
                                <CodigoERP>102644</CodigoERP>
                                <Status>1</Status>
                                <Mensagem/>
                                </SDT_ProtheusRetornoResposta.SDT_ProtheusRetornoRespostaItem>
                            </Sdt_protheusretornoresposta>
                        </WS_CAOAProtheus.BAIXACONTASRECEBERResponse>
                    </SOAP-ENV:Body>
                </SOAP-ENV:Envelope>          
            
@author     Alexandre Caetano 
@since      18/12/2025
@param      lJob        ,logical    ,Indica se esta sendo executado via Job 
            oSay        ,object     ,Objeto para atualização do texto em tela
            cSoapXML    ,character  ,Xlm que será enviado 
            cMsgExec    ,character  ,Mensagem da execução - @Referência
            oTWSDLMngr  ,object     ,objeto de conexão 
            cTitMsg     ,character  ,Título de retorno    
            aRegP45     ,array      ,registros P45 deste envio 
@version    12.1.2410
/*/
Static Function EnviaMuro(  lJob        as logical      ,;
                            oSay        as object       ,;
                            cSoapXML    as character    ,;
                            cMsgExec    as character    ,;
                            oTWSDLMngr  as object       ,;
                            cTitMsg     as character    ,;                            
                            aRegP45     as array         ;
                         )    
	Local aSOAPRet      as character     
    Local cAviso        as character          
	Local cErro         as character          
	Local cMetodo       as character          
	Local cMsgErro      as character 
    Local cRetStat      as character 
    Local cRetMsg       as character 
	Local cSOAPRet      as character
    Local cStatus       as character          
	Local cURL          as character          
	Local lEnvSucess    as logical
    Local lUnico        as logical
    Local lok           as logical 
    Local nPosSOAPRet   as numeric   
    Local n_Reg         as numeric 
    Local nQtdReg       as numeric 		
     
    cAviso              := ""
    cErro               := ""
    cMsgErro            := ""
    cSOAPRet            := ""
    cURL                := ""
    lEnvSucess          := .T.
    aSOAPRet            := ""
    nPosSOAPRet         := 0
    cStatus             := ""    
    lUnico              := .F.
    lok                 := .T.

    if !lJob
        oSay:cCaption   :=  "Enviando dados para Dealernet - "          +;  
                            "Prefixo - "    + SE1->E1_PREFIXO           +; 
                            " | Título - "  + SE1->E1_NUM               

        ProcessMessages()
    Endif

    //Valida se a requisição foi montada e enviada com sucesso ao server
    If !(oTWSDLMngr:SendSoapMsg(cSOAPXML))
        cMsgErro        += "Erro: " + cMetodo + " - Erro ao enviar requisição ao servidor " + oTWSDLMngr:cError + CRLF
        lEnvSucess      := .F.           
    Else

        cSOAPRet        := oTWSDLMngr:GetSoapResponse()

        cRetStat        := GetSimples( cSOAPRet , "<Status>", "</Status>" )

        if cRetStat <> "1"
           
            cRetMsg     := DecodeUTF8( GetSimples( cSOAPRet , "<Mensagem>", "</Mensagem>" ) )

            if Empty(cRetMsg)
                cMsgErro    += "Erro: " + cMetodo + " - Erro ao enviar requisição ao servidor | Retorno WS - " + cSOAPRet
            Else
                cMsgErro    += cRetMsg
            Endif

        Endif    

    EndIf  

    //Atualiza Status
    cMsgREC             :=  FWTimeStamp(2)          + " " + cTitMsg + iif( Empty( cMsgErro ) ,"Enviado Sucesso"  ,"Falha de Envio")     + CRLF  +;
                            "Pref-"                 + SE1->E1_PREFIXO                                                                           +; 
                            "|Tit-"                 + SE1->E1_NUM                                                                               +;                         
                            "|Cod Ret Dealernet-"   + P45->P45_IDEXTE                                                                           +;
                            CRLF                    + iif( Empty( cMsgErro ) ,""   ,"Falha retornada - " + cMsgErro)                    + CRLF

    cMsgExec            += cMsgREC + CRLF

    if Len( aRegP45 ) == 0
        nQtdReg := 1
        lUnico  := .T.
    Else
        nQtdReg := Len( aRegP45 )
    Endif

    For n_Reg := 1 to nQtdReg
        
        if !lUnico 
            P45->( dbGoTo( aRegP45[n_Reg] ) )
        Endif

        RecLock( "P45" ,.f. )
            P45->P45_STATUS := iif( Empty( cMsgErro )   ,"S"    ,"E" )
            P45->P45_STARET := iif( Empty( cMsgErro )   ,"1"    ,"9" )
            P45->P45_DATRET := date()
            P45->P45_HORRET := time()   
            P45->P45_MSGPRC := P45->P45_MSGPRC + CRLF + cMsgREC
            P45->P45_MSGULT := cMsgREC
        P45->( msUnLock() )

    Next

    /* SEMPRE AVALIA O STATUS DE TODOS OS ITENS DO DOCUMENTO APÓS O RETORNO PARA ATUALIZAR O STATUS DO CABECALHO */    
    lok := fGetStat(ZZT->ZZT_ID)
    
    RecLock( "ZZT" ,.f. )
        ZZT->ZZT_STATUS := iif( lok   ,"S"    ,"E" ) 
        ZZT->ZZT_MSGPRC := ZZT->ZZT_MSGPRC + CRLF + cMsgREC
        ZZT->ZZT_MSGULT := Substr( Strtran( StrTran( cMsgREC   ,chr(13)    ," ")    ,chr(10)    ,"")    ,1  ,200 )
    ZZT->( msUnLock() )	
       
    //----------------
    
    cMsgErro            := ""
    cMsgREC             := ""       

Return(lEnvSucess)
/*/{Protheus.doc} GeraXML
            Gera xml CR

            INPUT
                <soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/" xmlns:deal="DealerNet">
                    <soapenv:Header/>
                    <soapenv:Body>
                        <WS_CAOAProtheus.BAIXACONTASRECEBER>
                            <Usuario>INTEGRACAO_TOTVS</Usuario>
                            <Senha>Caoa2025**</Senha>
                            <Sdt_protheusretorno>
                                <Sdt_protheusretorno.SDT_ProtheusRetornoItem>
                                <Empresa>2010</Empresa>
                                <Filial>2001</Filial>
                                <Divisao>0177</Divisao>
                                <DocumentoIdentificador>31730031870</DocumentoIdentificador>
                                <CodigoParceiro>D29283192</CodigoParceiro>
                                <CodigoERP>102644</CodigoERP>
                                <Status>1</Status>
                                <Mensagem>Título baixado</Mensagem>
                                <Movimento>
                                    <MovimentoItem>
                                        <IDExterno>D29283192</IDExterno>
                                        <Tipo>T</Tipo>
                                        <Data>10112025</Data>
                                        <Valor>15000.00</Valor>
                                    </MovimentoItem>
                                </Movimento>
                                </Sdt_protheusretorno.SDT_ProtheusRetornoItem>
                            </Sdt_protheusretorno>
                        </WS_CAOAProtheus.BAIXACONTASRECEBER>
                    </soapenv:Body>
                </soapenv:Envelope>
           
@author     Alexandre Caetano 
@since      18/12/2025
@param
@version    12.1.2410
/*/
Static Function GeraXML( cTipo  as character, DtBxTit as date )
    Local cDocId        as character
    Local cDatSE1       as character
    Local cDivP45       as character
    Local cEmpP45       as character
    Local cFilP45       as character
    Local cIdExte       as character
    Local cMsDealern    as character    
    Local cPassDealer   as character    
    Local cRetXML       as character
    Local cRetXMLMT     as character
    Local cStDealern    as character
    Local cTipDoc       as character
    Local cTitAux       as character
    Local cVlrSE1       as character    
    Local cUserDealer   as character  
    Local cIdProt       as character
    Local lCentury      as logical     
    
    cEmpP45             := Alltrim( P45->P45_EMP                                )
    cFilP45             := Alltrim( P45->P45_FIL                                )
    cDivP45             := Alltrim( P45->P45_DIVIS                              )       
    cDocId              := Alltrim( P45->P45_CGC                                )
    cIdExte             := Alltrim( P45->P45_IDEXTE                             )
    cIdProt             := Alltrim( P45->P45_IDRET                              ) 
    cTipDoc             := "T"
    cDatSE1             := ""
    cVlrSE1             := ""
    cUserDealer         := SuperGetMV( "FS_DLRNETO" ,.F.    ,"INTEGRACAO_TOTVS" )
    cPassDealer         := SuperGetMV( "FS_DLRNETP" ,.F.    ,"Caoa2025**"       )
    cRetXMLMT           := "<WS_CAOAProtheus.RETORNOCONTASRECEBER>"   
    cRetXML             := ""
    lCentury            := .F.

    Default DtBxTit     := date()

    If Len(DTOC(DtBxTit)) < 10
        SET CENTURY ON
        lCentury := .T.
    Endif

    If ZZT->ZZT_MOTOPE == "1"

        if Empty(P45->P45_IDSE1)

            If P45->P45_STAPRC == "1"
                
                cTitAux     := "Titulo Incluido - Sucesso"
               
                cDatSE1     := ""
                cVlrSE1     := ""                

            Endif              

        Else

            cTitAux     := "Titulo Liquidado - Sucesso" 
        
            cRetXMLMT   :=  "<WS_CAOAProtheus.BAIXACONTASRECEBER>"
            
            cDatSE1     := StrTran(DTOC(DtBxTit),"/")
            cVlrSE1     := Alltrim( Transform( SE1->E1_VALOR ,GetSX3Cache( "E1_VALOR"  ,"X3_PICTURE" )    ) )            
            
        Endif

    Elseif ZZT->ZZT_MOTOPE == "2"

        cTitAux         := "Titulo Excluido - Sucesso"

    Elseif ZZT->ZZT_MOTOPE == "4"

        cTitAux         := "Titulo Prorrogado - Sucesso" 

        cDatSE1         := ""
        cVlrSE1         := Alltrim( Transform( SE1->E1_VALOR ,GetSX3Cache( "E1_VALOR"  ,"X3_PICTURE" )    ) )

    Endif    

    cMsDealern          := Iif( P45->P45_STAPRC == "1"  ,cTitAux    ,"FALHA - " + FWNoAccent( Substr( Strtran( StrTran( Alltrim( P45->P45_LOG )   ,chr(13)    ," ")    ,chr(10)    ,"")    ,1  ,250 )   ) )
    cStDealern          := Iif( P45->P45_STAPRC == "1"  ,"1"        ,"0"            )

    //Criação do XML 
    //cRetXML           +=  '<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/" xmlns:deal="DealerNet">'   
    cRetXML             +=  '<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/" xmlns="DealerNet">'   
    cRetXML             +=  "<soapenv:Header/>"
    cRetXML             +=  "<soapenv:Body>"  
    cRetXML             +=  cRetXMLMT
    cRetXML             +=   putTag( "Usuario"            ,cUserDealer                          )
    cRetXML             +=   putTag( "Senha"              ,cPassDealer                          ) 
    cRetXML             +=      "<Sdt_protheusretorno>"                
    cRetXML             +=          "<SDT_ProtheusRetorno.SDT_ProtheusRetornoItem>"
    cRetXML             +=              putTag( "Empresa"                ,cEmpP45               )     
    cRetXML             +=              putTag( "Filial"                 ,cFilP45               )     
    cRetXML             +=              putTag( "Divisao"                ,cDivP45               )     
    cRetXML             +=              putTag( "DocumentoIdentificador" ,cDocId                )     
    cRetXML             +=              putTag( "CodigoParceiro"         ,cIdExte               )               
    cRetXML             +=              putTag( "CodigoERP"              ,cIdProt               )     
    cRetXML             +=              putTag( "Status"                 ,cStDealern            )               
    cRetXML             +=              putTag( "Mensagem"               ,cMsDealern            ) 

    if  cTipo == "LIQ"          
        cRetXML             +=              "<Movimento>"
        cRetXML             +=                  "<MovimentoItem>" 
        cRetXML             +=                      putTag( "IDExterno"          ,cIdExte           )
        cRetXML             +=                      putTag( "Tipo"               ,cTipDoc           )  
        cRetXML             +=                      putTag( "Data"               ,cDatSE1           )               
        cRetXML             +=                      putTag( "Valor"              ,SE1->E1_VALOR ,2  )  
        cRetXML             +=                  "</MovimentoItem>"
        cRetXML             +=              "</Movimento>"
    Endif
    
    cRetXML             +=          "</SDT_ProtheusRetorno.SDT_ProtheusRetornoItem>"
    cRetXML             +=      "</Sdt_protheusretorno>"

    if  cTipo == "LIQ"
        cRetXML         +=  "</WS_CAOAProtheus.BAIXACONTASRECEBER>"
    Elseif cTipo == "RET"
        cRetXML         +=  "</WS_CAOAProtheus.RETORNOCONTASRECEBER>"
    Endif
    
    cRetXML             +=  "</soapenv:Body>"
	cRetXML             +=  "</soapenv:Envelope>"

    //Retira caracteres especiais
    cRetXML             := FWNoAccent( cRetXML )

    //Grava XML enviado [sempre no Maior ID Externo]
    RecLock( "P45"  ,.F.) 
        P45->P45_MSGPRC := P45->P45_MSGPRC                                  +;
                           CRLF + CRLF                                      +;
                           FWTimeStamp(2) + " XML Retorno [Sincronização]"  +; 
                           CRLF                                             +;
                           cRetXML                                          +;
                           CRLF
                            
    P45->( msUnLock() )
    //-------------------

    If lCentury
        SET CENTURY OFF
    Endif

Return( cRetXML )
/*/{Protheus.doc} fMsgCnsle            
            Imprime mensagem no console
            
@author     Alexandre Caetano 
@since      18/12/2025
@param      ctxt    ,character  ,Texto que será impresso em console
@version    12.1.2410
/*/
Static function fMsgCnsle( ctxt as character )
    Default ctxt := ""

    Conout( FWTimeStamp(2) + ctxt )

Return(Nil)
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
		cLogErro    := '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + Alltrim(oErroArq:Description) + " | "
	EndIf  

	Do While (!Empty(ProcName(nI)))
		cLogErro    += Trim(ProcName(nI)) + "(" + Alltrim(Str(ProcLine(nI))) + ") | " 
		nI ++
	EndDo   

	If Intransact()
		cLogErro    += "Transacao desarmada | "
		Disarmtransaction()
	EndIf

	cRetErr	        := cLogErro

    BREAK

Return Nil
/*/{Protheus.doc} putTag
@type       Static function
@author     Alexandre Caetano/Plinio Ribeiro
@since      02/04/2026
@param      cTag	,Character  ,Nome da TAG
            xVal	,Undefined	,Conteudo da Tag
@return		cRet	,Character	,Retorno da Tag no formato XML
/*/
Static Function putTag(cTag, xVal, nDec)

	Local 	cRet	As Character
	Default nDec	:= 2

	If ValType(xVal) == "D"
		cRet := StrTran(DTOC(xVal),"/")
	ElseIf ValType(xVal) <> "C"
		cRet := StrTran(Transform(xVal, "@E 999999999"+IIf(nDec>0,"."+Replicate("9",nDec),"")),",",".")
	Else
		cRet := xVal
	EndIf

Return("<"+cTag+">"+AllTrim(cRet)+"</"+cTag+">")
/*/{Protheus.doc} RollBackP45
			Retorna Status do registros não enviados para o Dealernet da P45 em caso de erros

@type       Static function
@author     Alexandre Caetano
@since      02/01/2026
@param      cTag        ,character  ,TAG
            cRetErr     ,character  ,Texto
@version 	12.1.2410
/*/
Static Function RollBackP45( cAliasEnv  as character    ,;
                             cMsgRet    as character     ;
                            ) 
    Local aRecZZT   as array

    Default cMsgRet := ""

    aRecZZT         := {}

    (cAliasEnv)->( dbGoTop() )
    Do While (cAliasEnv)->( !EoF() )

        ZZT->( dbGoTo( (cAliasEnv)->RECZZT ) )
        P45->( dbGoTo( (cAliasEnv)->RECP45 ) )
        
        If P45->P45_STATUS ==  "P"
        
            if Ascan( aRecZZT	,{|x| x ==  (cAliasEnv)->RECZZT }	) == 0

                aAdd( aRecZZT   ,(cAliasEnv)->RECZZT )

                RecLock( "ZZT" ,.f. )
                    ZZT->ZZT_STATUS := "E"                      
                    ZZT->ZZT_MSGULT := Substr( Strtran( StrTran( cMsgRet   ,chr(13)    ," ")    ,chr(10)    ,"")    ,1  ,200 )
                ZZT->( msUnLock() )	

            Endif

            RecLock( "P45" ,.f. )
                P45->P45_STATUS := "E"
                P45->P45_STARET := "9"
                P45->P45_DATRET := date()
                P45->P45_HORRET := time()
                P45->P45_MSGPRC := P45->P45_MSGPRC + CRLF + cMsgRet + CRLF
            P45->( msUnLock() )

        Endif

        (cAliasEnv)->( dbSkip() )
    Enddo

Return()
/*/{Protheus.doc} PosUltParc
			Localiza a última parcela da Integração
            Retorno de sincronização somente é enviado o último ID externo

@type       Static function
@author     Alexandre Caetano
@since      10/03/2026
@param     
@version 	12.1.2410
/*/
Static Function PosUltParc()
    Local aRet      as array
    Local cAliasP45 as character
    Local cIdExtP45 as character
    Local cAliasLiq as character    
    Local nRecOKP45 as numeric

    aRet            := {}
    cIdExtP45       := ""
    nRecOKP45       := P45->( recno() )
    nRecOKSE1       := SE1->( recno() )
    
    cAliasP45       := GetNextAlias()
    BeginSQL Alias cAliasP45

        SELECT      P45_IDZZT ,P45_IDEXTE  ,P45_STAPRC  ,P45.R_E_C_N_O_ AS RECP45    

        FROM        %table:P45% P45       

        WHERE       P45_IDZZT = %exp:ZZT->ZZT_ID%   
            AND     P45_CHVSE1 <> '' 
            AND     P45_TPLIN  <> '3' //Não considera liquidacao                   
            AND     P45.%notdel%

        ORDER BY    P45_IDEXTE
        
    EndSQL

    Do While (cAliasP45)->( !EoF() )

        aAdd(aRet       ,(cAliasP45)->RECP45 )
        aAdd(aRegTot    ,(cAliasP45)->RECP45 )

        if (cAliasP45)->P45_IDEXTE > cIdExtP45

            cIdExtP45   := (cAliasP45)->P45_IDEXTE
            nRecOKP45   := (cAliasP45)->RECP45

        Endif

        (cAliasP45)->( dbSkip() ) 
    Enddo

    (cAliasP45)->( dbCloseArea() )

    P45->( dbGoTo(nRecOKP45) )

    If P45->P45_STAPRC == "1"       //Se sucesso posiciona na SE1

        if SE1->( msSeek( Alltrim( P45->P45_CHVSE1 ) ) )
            //Apenas posicionamento - uso na função GERAXML
        Else
            //Base desbalanceada - não previsto
        Endif

    Endif

    //Agrega ao array o recno das liquidacoes que contenha no documento
    cAliasLiq       := GetNextAlias()
    BeginSQL Alias cAliasLiq

        SELECT      P45_IDZZT ,P45_IDEXTE  ,P45_STAPRC  ,P45.R_E_C_N_O_ AS RECP45    

        FROM        %table:P45% P45       

        WHERE       P45_IDZZT = %exp:ZZT->ZZT_ID%   
            AND     P45_CHVSE1 <> '' 
            AND     P45_TPLIN  = '3'                 
            AND     P45.%notdel%

        ORDER BY    P45_IDEXTE
        
    EndSQL

    Do While (cAliasLiq)->( !EoF() )

        aAdd(aRet       ,(cAliasLiq)->RECP45 )
        aAdd(aRegTot    ,(cAliasLiq)->RECP45 )

        (cAliasLiq)->( dbSkip() ) 
    Enddo

    (cAliasLiq)->( dbCloseArea() )

Return(aRet)


/*
    Atualiza o status do cabecalho de acordo com os itens
*/
Static Function fGetStat(IDZZT)

	Local lRet      := .T.
	Local cAliasZZT	:= GetNextAlias()

	BeginSQL Alias cAliasZZT

		SELECT 	P45_STATUS AS STITEM

		FROM 	%table:ZZT% ZZT

		INNER JOIN	%table:P45%	P45 ON 	( ZZT.ZZT_FILIAL = P45.P45_FILIAL
								    AND	  ZZT.ZZT_ID     = P45.P45_IDZZT
									AND   P45.%notdel% )			

		WHERE	ZZT.ZZT_FILIAL 	= %xFilial:ZZT%
			AND ZZT.ZZT_ID      = %exp:IDZZT%
			AND ZZT.%notdel%
	EndSQL
		
	Do While (cAliasZZT)->( !EoF() )
			
		IF AllTrim((cAliasZZT)->STITEM) == "E" 
			lRet := .F.
			Exit
		Endif

		(cAliasZZT)->( dbSkip() )

	EndDo

	(cAliasZZT)->( dbCloseArea() )	

Return lRet
