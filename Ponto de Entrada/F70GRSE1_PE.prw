#Include "Totvs.ch"

/*/{Protheus.doc} F70GRSE1  

    Permite que sejam feitas operações após todo processo de baixa ser realizado no sistema.
    
    @type    Function
    @author  Gilvan Reis
    @since   11/08/2026
    @param   Paramixb[1], Character, codigo ocorrencia de cnab
    @return  
    @history 11/08/2026 - Liquidacao de titulos com integração Dealernet
    @history 09/12/2026 - Joni - Chamado 001054 (TSC): dentro da Transferencia de Saldos entre Carteiras o envio fica guardado e vai depois do commit
    @Obs     Este P.E é acionado pelas seguintes rotinas  

             - FINA070 - Baixas a receber individual (validado)
             - FINA450 - Compensacao entre carteiras PAGAR/RECEBER (validado)
             - FINA200 - Retorno de Cobrança / CNAB a Receber (validado)            
    /*/

User Function F70GRSE1()

    Local aArea     := FwGetArea()
    Local aAreaSE1  := SE1->(FwGetArea())
    Local aAreaSE2  := SE2->(FwGetArea())
    Local aAreaSE5  := SE5->(FwGetArea())
    Local lBlind    := Isblind()
    Local aParam    := {cEmpAnt,cFilAnt}

    /*
      Processa e retorna titulo a receber individual
      Processa e retorna compensacao entre carteiras do titulo a receber CR 
      Processa e retorna baixa por cnab a receber     
    */
    IF !Empty(SE1->E1_XIDP45) .AND. SE1->E1_SALDO == 0 
        //Chamado 001054 (TSC): dentro da transferencia o envio fica guardado; o motor (U_F0192731) envia depois do commit
        If Type("_aTSCDeal") == "A"
            aAdd(_aTSCDeal, {"R", aParam, lBlind, SE1->E1_XIDP45, SE1->E1_BAIXA})
        Else
            U_fLiqDeal(aParam,lBlind,SE1->E1_XIDP45,SE1->E1_BAIXA) 
        EndIf
    Endif

    //Processa e retorna o titulo a pagar da compensacao entre carteiras 
    IF IsInCallStack("FINA450")
        If SE2->E2_SALDO == 0 .And. AllTrim(SE2->E2_ORIGEM) == "CTPAGP20" .And. !Empty(SE2->E2_XIDP20)
            U_F01DCPBX(.T.)
        EndIf
    EndIf

    FwRestArea(aArea)
    FwRestArea(aAreaSE1)
    FwRestArea(aAreaSE2)
    FwRestArea(aAreaSE5)
    
Return  

/*
    @type    Function
    @author  Gilvan Reis
    @since   11/08/2026
    @param   
    @return  Nil   
    @history 11/08/2026 - Dealernet - Step 1 - Valido se as rotinas J0170010/J0170020 estao em execucao por outra chamada.
                                      Step 2 - Dispara o Job que gera registro de liquidação.
                                      Step 3 - Dispara o Job de retorno que envia o registro da liquidacao para o Dealernet.
    @history 01/12/2026 - Chamado 001028 - Sem o Sleep(1000) entre os jobs (o StartJob do J0170010 ja espera o fim, lWait .T.).
                                      O J0170020 so e chamado quando o registro de liquidacao (ZZT) foi achado: sem ele o
                                      aRecSel ia {Nil} e o J0170020 rodava sem o filtro do registro (todas as pendencias).
                                      
*/
User Function fLiqDeal(aParam,lBlind,_XIDP45,DtBxTit)

Local nAttempt := 0
Local lExecuta := .F.
Local aRecSel  := {}
Local nRecZZT  := 0

	While !lExecuta .and. nAttempt <= 10

		nAttempt++

		lExecuta	:= U_fGetSemaforo("U_J0170010") //Gera liquidacao
        lExecuta	:= U_fGetSemaforo("U_J0170020") //Retorna liquidacao
               
		If lExecuta 

            If !lBlind
                   
                Processa({|| StartJob("U_J0170010",getenvserver(),.T.,aParam,_XIDP45) }, "Aguarde, Processando Liquidação Dealernet...")             

                //Chamado 001028 - sem Sleep(1000): o StartJob acima ja esperou o J0170010 terminar (lWait .T.)
                nRecZZT := fGetRP45(_XIDP45)

                //Chamado 001028 - sem o registro de liquidacao nao chama o J0170020 (com {Nil} ele rodava sem filtro); o schedule do J0170020 envia depois
                If ValType(nRecZZT) == "N" .And. nRecZZT > 0
                    aRecSel := {nRecZZT}
                    Processa({|| StartJob("U_J0170020",getenvserver(),.T.,aParam,aRecSel,DtBxTit) }, "Aguarde, Enviando retorno de Liquidação  para o Dealernet...")
                EndIf
            Else

                StartJob("U_J0170010",getenvserver(),.T.,aParam,_XIDP45)

                //Chamado 001028 - sem Sleep(1000): o StartJob acima ja esperou o J0170010 terminar (lWait .T.)
                nRecZZT := fGetRP45(_XIDP45)

                //Chamado 001028 - sem o registro de liquidacao nao chama o J0170020 (com {Nil} ele rodava sem filtro); o schedule do J0170020 envia depois
                If ValType(nRecZZT) == "N" .And. nRecZZT > 0
                    aRecSel := {nRecZZT}
                    StartJob("U_J0170020",getenvserver(),.T.,aParam,aRecSel,DtBxTit)
                EndIf
            Endif
        Else
			Sleep(3000) //Se nao conseguiu executar aguarda 3 Segundos para proxima tentativa
		Endif
    EndDo

Return Nil

/*
    Busca o RECNO do documento na tabela muro para posicionar e fazer o retorno.

    @type    Function
    @author  Gilvan Reis
    @since   21/10/2026
    @param   _XIDP45
    @return  nRecRet       
*/
Static Function fGetRP45(_XIDP45)

    Local nRecRet   as numeric
	Local cAliasRec	as character
	
	cAliasRec		:= GetNextAlias()
	
	BeginSQL Alias cAliasRec 
    	
        SELECT 	ZZT.R_E_C_N_O_ AS RECZZT

		FROM 	%table:P45% P45 

                INNER JOIN	%table:ZZT%	ZZT ON	( ZZT_ID = P45_IDZZT 
                                              AND ZZT.%notdel%)

		WHERE P45.P45_IDSE1 = %Exp:_XIDP45%
        AND   P45.%notdel%

    EndSQL

    If (cAliasRec)->( !Eof() )
        nRecRet := (cAliasRec)->RECZZT 
    Endif

    (cAliasRec)->(dbCloseArea())

Return nRecRet
