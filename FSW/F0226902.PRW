
#Include 'FWMVCDef.ch'
#Include 'Protheus.Ch'
 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  F0226902  º Autor:Eduardo Bego Mantoan  º Data ³  14/10/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Regras de Aplicação do Percentual de Frete			      º±±
±±º          ³ Gestão de Contratos                    					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
 
User Function F0226902(cContrato,cNumed)

    Local cQuery        := ""
    Local cAlias     

    Local aDados        := {}

    Local nTotal        := 0
    Local nTotF         := 0
    Local nTaxa         := 0

    Default cContrato   := ""
    Default cNumed      := ""
    
    If !Empty(cContrato) .And. !Empty(cNumed)

        aDados := BuscaP70(cContrato)

        If Len(aDados) > 0 // se não tiver dados, executa da forma padrão

            cAlias := GetNextAlias()

            cQuery := " Select CNB_FILIAL,CNB_ITEM,CNB_PRODUT,CNE_VLTOT,CNB_VLTOT,CNE_QUANT,CNE.R_E_C_N_O_ as REC,CN9.R_E_C_N_O_ as REC9 "
            cQuery += " From "+ RetSqlName("CNB") +" CNB "
            cQuery += " Inner Join "+ RetSqlName("CNE") +" CNE on CNE_CONTRA = CNB_CONTRA And CNE_NUMMED = '"+ AllTrim(cNumed) +"' And CNE_PRODUT = CNB_PRODUT And CNE_ITEM = CNB_ITEM "
            cQuery += " Inner Join "+ RetSqlName("CN9") +" CN9 on CNE_CONTRA = CN9_NUMERO And CN9_FILIAL = CNB_FILIAL And CNB_REVISA = CN9_REVISA "
            cQuery += " Where CNB_CONTRA = '"+ AllTrim(cContrato) +"'"
            cQuery += " And CNB.D_E_L_E_T_ = ' ' "
            cQuery += " And CNE.D_E_L_E_T_ = ' ' "
            cQuery += " And CN9.D_E_L_E_T_ = ' ' "
            cQuery += " And CNB_FILIAL = '"+ xFilial("CNB") +"' "

            dbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAlias, .T., .F. )

            While (cAlias)->(!Eof())

                CNE->(DbGoTo((cAlias)->REC))

                If  RecLock("CNE",.F.)

                        CNE->CNE_FRETE  := ((cAlias)->CNE_VLTOT * aDados[4]) / 100 
                        CNE->CNE_XPERFR := aDados[4]

                    CNE->(MsUnLock())

                EndIf 

                nTotF  += ((cAlias)->CNE_VLTOT * aDados[4]) / 100
                
                nTotal += (cAlias)->CNB_VLTOT + ((cAlias)->CNE_VLTOT * aDados[4]) / 100 
                
                (cAlias)->(DbSkip())   
            EndDo
            
            (cAlias)->(DbGoTop())

            If  (cAlias)->(!Eof())
                CN9->(DbGoTo((cAlias)->REC9))

                nTaxa  := aDados[4]

                If  RecLock("CN9",.F.)
                        CN9->CN9_XTOTAL := nTotal
                    CN9->(MsUnLock())
                EndIf 

            EndIf 

            (cAlias)->(DbCloseArea())
        EndIf
    
    EndIf

    If nTotF > 0 .And. nTaxa > 0
        MsgAlert("Valor total do frete que será aplicado: " + Alltrim(Transform(nTotF, "@E 999,999,999,999.9999")) + " / Taxa Aplicada: "+ AllTrim(Str(nTaxa)) + "%" ,"Frete")
    EndIf 

Return .T.

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  BuscaP70  º Autor:Eduardo Bego Mantoan  º Data ³  14/10/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Busca informações na tabela  P70        	    		      º±±
±±º          ³ Gestão de Contratos                    					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
Static Function BuscaP70(cContrato)

    Local aDados        := {}
    Local aBusca        := {}

    Local cQuery        := ""
    Local cAlias2        

    Local aDFil         := {}

    Default cContrato   := ""
   
    If !Empty(cContrato)
           
        fInfo(@aDFil)
     
        If Len(aDFil) >= 6
          
            cAlias2:= GetNextAlias()

            cQuery := " Select * "
            cQuery += " From "+ RetSqlName("P70") +" P70 "
            cQuery += " Where P70.D_E_L_E_T_ = ' ' "
            cQuery += " And P70_NUMERO = '"+ AllTrim(cContrato) +"' "
           // cQuery += " And P70_FILIAL = '"+ xFIlial("P70") +"' "
            cQuery += " And P70_STATUS <> '1' "
            dbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAlias2, .T., .F. )
            
            While (cAlias2)->(!Eof())
                
                If aDFil[6] == (cAlias2)->P70_EST .And. (cAlias2)->P70_CENTRO == xFilial("P70")
                    
                    aDados := {(cAlias2)->P70_FILIAL,(cAlias2)->P70_NUMERO,(cAlias2)->P70_EST,(cAlias2)->P70_PERCEN}

                    exit //encontrou

                EndIf 


                If (aDFil[6] == (cAlias2)->P70_EST .And. Empty((cAlias2)->P70_CENTRO)) .Or. ((cAlias2)->P70_CENTRO == xFilial("P70") .And. Empty((cAlias2)->P70_EST) )
                   
                    aAdd(aBusca,{(cAlias2)->P70_FILIAL,(cAlias2)->P70_NUMERO,(cAlias2)->P70_EST,(cAlias2)->P70_PERCEN})

                EndIf

                (cAlias2)->(DbSkip())   
            EndDo

            If Len(aBusca) = 0 .And. Len(aDados) = 0
                (cAlias2)->(DbGoTop())

                If  (cAlias2)->(!Eof())
                    If Empty((cAlias2)->P70_EST) .And. Empty((cAlias2)->P70_CENTRO)
                        aAdd(aBusca,{(cAlias2)->P70_FILIAL,(cAlias2)->P70_NUMERO,(cAlias2)->P70_EST,(cAlias2)->P70_PERCEN})
                    EndIf     
                EndIf 

            EndIf 

            (cAlias2)->(DbCloseArea())

        EndIf
    EndIf 
    
    If Len(aBusca) > 0
        aDados := aBusca[1]
    EndIf 
    
Return aDados

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  F022692B  º Autor:Eduardo Bego Mantoan  º Data ³  14/10/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Regras de Aplicação do Percentual de Frete			      º±±
±±º          ³ Gestão de Contratos                    					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
User Function F022692B(cContrato,cItem,nTFrete,nPorce,nTot)

    Local lOk := .T.

    Local aDados        := {}

    Default cContrato   := ""

    Default cItem       := ""
    Default nTFrete     := 0
    Default nPorce      := 0
    Default nTot        := 0

    If !Empty(cContrato) 
       
        aDados := BuscaP70(cContrato)

        If Len(aDados) > 0 // se não tiver dados, executa da forma padrão
           
            If nTot > 0
                
                nTFrete  := (nTot * aDados[4]) / 100 
                nPorce   := aDados[4]
             
            Else 

                lOk := .F.  
               
            EndIf 

        Else 
            
            lOk := .F.  
        EndIf
    Else 
        
        lOk := .F.    
    EndIf
    
Return lOk



/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  BICNE269  º Autor:Eduardo Bego Mantoan  º Data ³     21/11/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Busca total de frete na medicao          			      º±±
±±º          ³ Gestão de Contratos                    					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
User Function BICNE269(cNMed,cContra,cFilCne,cItem)

    Local nVFItem    := 0

    Local cAlias 
    Local cQuery    := ""

    Default cNMed   := ""
    Default cContra := ""
    Default cFilCne := ""
    Default cItem   := ""

    cItem := StrZero(Val(cItem),TamSx3("CNE_ITEM")[1])

    If !Empty(cNMed) .And. !Empty(cContra)

        cAlias := GetNextAlias()
        
        cQuery := " Select CNE_FILIAL,CNE_CONTRA,CNE_NUMMED,CNE_FRETE "
        cQuery += " From "+ RetSqlName("CNE") +" CNE "
        cQuery += " Where CNE.D_E_L_E_T_ = ' ' "
        cQuery += " And CNE_FILIAL = '"+ cFilCne +"' "
        cQuery += " And CNE_NUMMED = '"+ cNMed +"' "
        cQuery += " And CNE_CONTRA = '"+ cContra +"' "
        cQuery += " And CNE_ITEM   = '"+ cItem +"' "

        dbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAlias, .T., .F. )
        
        If (cAlias)->(!Eof())
            nVFItem := (cAlias)->CNE_FRETE        
        EndIf 

        (cAlias)->(DbCloseArea())
    EndIf
    
Return nVFItem


/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  BFCNE269  º Autor:Eduardo Bego Mantoan  º Data ³     21/11/25   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Busca total de frete na medicao          			      º±±
±±º          ³ Gestão de Contratos                    					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
User Function BFCNE269(cNMed,cContra,cFilCne,nVFItem)

    Local nTotal    := 0

    Local cAlias 
    Local cQuery    := ""

    Default cNMed   := ""
    Default cContra := ""
    Default cFilCne := ""
    Default nVFItem := 0


    If !Empty(cNMed) .And. !Empty(cContra)

        cAlias := GetNextAlias()
        
        cQuery := " Select CNE_FILIAL,CNE_CONTRA,CNE_NUMMED,SUM(CNE_FRETE) as TOTAL "
        cQuery += " From "+ RetSqlName("CNE") +" CNE "
        cQuery += " Where CNE.D_E_L_E_T_ = ' ' "
        cQuery += " And CNE_FILIAL = '"+ cFilCne +"' "
        cQuery += " And CNE_NUMMED = '"+ cNMed +"' "
        cQuery += " And CNE_CONTRA = '"+ cContra +"' "
        cQuery += " Group By CNE_FILIAL,CNE_CONTRA,CNE_NUMMED "

        dbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAlias, .T., .F. )

        If (cAlias)->(!Eof())
            nTotal := (cAlias)->TOTAL        
        EndIf 

        (cAlias)->(DbCloseArea())
    EndIf

Return nTotal

