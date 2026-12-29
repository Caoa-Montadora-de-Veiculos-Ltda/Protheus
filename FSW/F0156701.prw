#Include "TOTVS.CH"

User Function F0156701()
    Local lRet      as logical
    
    lRet            := U_VldBordSF2() //Verifica se existem títulos desta NF em borderô

Return(lRet)
/*/{Protheus.doc} VldBordSF2
            Faz a validação da existência de Títulos em borderô no momento do exclusão do Documento de Saída
                        
@author     Alexandre Caetano 
@since      10/02/2025
@param      
@version    12.1.2410
/*/
User Function VldBordSF2()
    Local aRecSE1   as array
    Local cAliasAux as character
    Local cLstSit0  as character
    Local cQuery    as character
    Local cTxtYesNo as character
    Local lBordero  as logical
    Local lUserOK   as logical
    
    cLstSit0        := ""
    lUserOK         := .f.
    lBordero        := .f.
    aRecSE1         := {}
    cTxtYesNo       := "A Nota Fiscal " + SF2->F2_DOC + " Série " + SF2->F2_SERIE + " Possui título(s) em borderô(s)!"      + CRLF + CRLF  +;
                       "Para realizar esta ação, é necessário retirar o(s) Título(s) desta Nota Fiscal do(s) borderô(s)"    + CRLF + CRLF  +;
                       "Confirme a operção para realizar a retirada do(s) Título(s) do(s) borderô(s) automaticamente"

    //Pesquisa títulos gerados pelo Documento de Saída [query baseada em produto padrão]
    cQuery          := "SELECT   SE1.R_E_C_N_O_ AS SE1RECNO "

	cQuery          += "FROM "   +   RetSqlName( "SE1" ) +   " SE1 "

	cQuery          += "WHERE    SE1.E1_FILIAL   ='" + xFilial( "SE1" ) + "' AND "
	cQuery          += "         SE1.E1_PREFIXO  ='" + SF2->F2_SERIE    + "' AND "
	cQuery          += "         SE1.E1_NUM      ='" + SF2->F2_DUPL     + "' AND "
	cQuery          += "         SE1.E1_CLIENTE  ='" + SF2->F2_CLIENTE  + "' AND "
	cQuery          += "         SE1.E1_LOJA     ='" + SF2->F2_LOJA     + "' AND "
	cQuery          += "         SE1.D_E_L_E_T_  =' ' "

	cQuery          += "ORDER BY SE1.E1_PEDIDO DESC, SE1.E1_PARCELA "

    cAliasAux       := MPSysOpenQuery(cQuery)
    //---

    Do While (cAliasAux)->( !EoF() )

        SE1->( dbGoTo( (cAliasAux)->SE1RECNO ) )  
        cLstSit0        := FN022LSTCB(7)    //Função padrão que retorna a carteira do título

        If !(SE1->E1_SITUACA $ cLstSit0 )   

            aAdd( aRecSE1   ,(cAliasAux)->SE1RECNO )
            lBordero    := .t.

        Endif

        (cAliasAux)->( dbSkip() )
    Enddo

    (cAliasAux)->( dbCloseArea() )
    //---

    If lBordero // Se existir títulos em borderô

        if !isBlind()

            //Solicita confirmação do usuário
            If MsgYesNo(cTxtYesNo   ,"Atenção!")

                lUserOK := .t.

            Else

                msgalert("A Nota Fiscal não foi excluída" + CRLF + "Operação cancelada pelo operador")

            Endif

        Else

            lUserOK := .t.

        Endif

        if lUserOK  //Se confirmado retira os títulos de borderô
                    //Realiza msExecAuto FinA060 para todos os Borderôs 

            if isBlind()
                lUserOK    := TiraBord( aRECSE1 ,Nil)             
            Else
               
                FWMsgRun(	NIL									        ,; 
                            {   |oSay| CursorWait()                     ,;
                                lRet := TiraBord( aRECSE1 ,oSay)        ,;
                                CursorArrow()                            ;
                            }			                                ,;
                            "Aguarde!"							        ,; 
                            "Processando dados"	                         ;
                        )

            Endif

        Endif
    
    Else

        lUserOK := .T.

    EndIf

Return(lUserOK)
/*/{Protheus.doc} VldBordSF2
            Processa a retirada dos títulos em borderô antes da exclusão do documento de saída
                        
@author     Alexandre Caetano 
@since      10/02/2025
@param      aRecSE1     ,array      ,recno dos registros em borderô
            oSay        ,object     ,objeto de mensagem em tela
@version    12.1.2410
/*/
Static Function TiraBord( aRecSE1   as array    ,;
                          oSay      as object    ;
                        )

    Local aTitSE1           as array
    Local cBanco            as character
    Local cAgencia          as character
    Local cConta            as character
    Local cNumBco           as character
    Local cLogTxt           as character
    Local n_Bord            as numeric
    Local n_Aux             as numeric
    Local lRet              as logical

    Private lMsHelpAuto 	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.	

    cBanco                  := ""
    cAgencia                := ""
    cConta                  := ""
    cNumBco                 := ""
    lRet                    := .T.
        
    Begin Transaction

        For n_Bord  := 1 to Len( aRecSE1 )  //Percorre todos os recnos SE1 localizados

            SE1->( dbGoTo( aRecSE1[n_Bord] ) )
            lMsErroAuto 	:= .F.	
            aTitSE1 := {}

             if !isBlind()

                oSay:cCaption    := "Atualizando..." +;
                                    " |Título - "   + SE1->E1_NUM       +;
                                    " |Prefixo - "  + SE1->E1_PREFIXO   +;
                                    " |Parcela - "  + SE1->E1_PARCELA   +;
                                    " |Borderô - "  + SE1->E1_NUMBOR
                ProcessMessages()

            Endif
                    
            AAdd( aTitSE1   ,{ "E1_PREFIXO" ,SE1->E1_PREFIXO                           		                ,NIL } )
            AAdd( aTitSE1   ,{ "E1_NUM"     ,SE1->E1_NUM                               		                ,NIL } )
            AAdd( aTitSE1   ,{ "E1_PARCELA" ,SE1->E1_PARCELA                           		                ,NIL } )
            AAdd( aTitSE1   ,{ "E1_TIPO"   	,SE1->E1_TIPO                              		                ,NIL } )
            AAdd( aTitSE1	,{ "AUTDATAMOV"	,dDataBase                                   	                ,Nil } )
            AAdd( aTitSE1	,{ "AUTBANCO"	,PadR( cBanco   ,GetSX3Cache("A6_COD"       ,"X3_TAMANHO")	)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTAGENCIA"	,PadR( cAgencia	,GetSX3Cache("A6_AGENCIA"   ,"X3_TAMANHO")	)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTCONTA"	,PadR( cConta   ,GetSX3Cache("A6_NUMCON"    ,"X3_TAMANHO")	)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTSITUACA"	,PadR( "0"      ,GetSX3Cache("E1_SITUACA"   ,"X3_TAMANHO")	)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTNUMBCO"	,PadR( cNumBco  ,GetSX3Cache("E1_NUMBCO"    ,"X3_TAMANHO")	)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTGRVFI2"	,.T.											                ,Nil } )
          
            MsExecAuto({|operacao, titulo| FINA060(operacao,titulo)}, 2, aTitSE1)       //Transfere para carteira "0"

            If lMsErroAuto
            
                aLogAuto 	:= GetAutoGRLog()
                cLogTxt  	:= "Falha na execução da Rotina Automática - FINA060 " + CRLF + CRLF

                For n_Aux := 1 To Len(aLogAuto)
                    cLogTxt += aLogAuto[n_Aux] + CRLF
                Next

                cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"

                if !IsBlind()

                    Aviso( "Final de Processamento"	,cLogTxt	,{"OK"} )
                Else

                    cLogTxt := "[PE_MS520VLD] - " + FWTimeStamp(2)  + CRLF +;
                               cLogTxt                              + CRLF +;
                               "Final de Processamento"	

                    Conout( cLogTxt )
                Endif

                fErase(NomeAutoLog())  
                lRet    := .F.

                DisarmTransaction()       

            Endif              

        Next
    
    End Transaction

Return(lRet)
