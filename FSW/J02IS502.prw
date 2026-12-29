#Include "Totvs.ch"
#Include "TopConn.ch"

/* ----------------------------------------------------------------------
Static Function J02IS502
Job para atualizar os títulos conforme retorno bancário de cnab de ocorrências
@type  Function
@param
@return 
@author Fabio Andrade
@since 08/01/2026
@history 24/11/2026, Chamado 001002, O Schedule chama U_J02IS502({empresa, filial, usuario, tarefa})
         sem ambiente aberto. O job passa a receber os parametros e abrir o ambiente da empresa/filial
         agendada (mesmo padrao do J01DCPAG/xCadP19 e J01DCOUT/xCadP10), com usuario e senha do
         appserver.ini (FS_RPCUSER/FS_RPCPASSWORD), e processa somente a filial agendada.
---------------------------------------------------------------------- */
User Function J02IS502(aParams)
	Local aArea		:= {}
	Local lOpenEnv	:= .F.
    Private lBlind  := .T.

	Default aParams	:= {}

    if isBlind()
        lBlind := .T.
		//Schedule: ambiente ainda fechado, abre na empresa/filial do agendamento (Chamado 001002)
		If Select("SX2") == 0
			If ValType(aParams) <> "A" .Or. Len(aParams) < 2
				fLogMsg("J02IS502: parametros 'Empresa' e 'Filial' nao informados no agendamento. Nada executado.")
				Return
			EndIf
			//RPCSetType(3) retirado no Chamado 000963; usuario e senha lidos do appserver.ini, nunca fixos no fonte
			If !RpcSetEnv(aParams[1], aParams[2], GetSrvProfString("FS_RPCUSER",""), GetSrvProfString("FS_RPCPASSWORD",""), "FIN")
				fLogMsg("J02IS502: Empresa/Filial " + AllTrim(aParams[1]) + "/" + AllTrim(aParams[2]) + " falha na abertura do ambiente. Nada executado.")
				Return
			EndIf
			lOpenEnv := .T.
		EndIf
        fExecJob()
		If lOpenEnv
			RpcClearEnv()
		EndIf
	else
		aArea := GetArea()
        lBlind := .F.
        Processa({|| fExecJob()}, "Processando CNAB de instrucoes bancarias...")
		RestArea(aArea)
	endif
Return

/* ----------------------------------------------------------------------
Static Function fExecJob
Função que chama a rotina de processamento: na tela, a filial corrente; no job, a filial do agendamento
@type  Function
@param
@return 
@author Fabio Andrade
@since 08/01/2026
---------------------------------------------------------------------- */
Static Function fExecJob()
    Local cChave    := ""
    Local bErroAnt  := Nil

    if !lBlind
		//Se por tela, executar somente da filial corrente
        fExecutar()
	else
		//Job (Schedule): somente a filial do agendamento, ja aberta em U_J02IS502 (Chamado 001002).
		//Cada filial tem a sua linha no Schedule. O laco antigo (LoadFils + RpcSetEnv/RpcClearEnv por filial)
		//exigia o SM0 aberto antes do ambiente (queda "Alias does not exist SM0" em LOADFILS) e repetia todas
		//as filiais em cada agendamento.
		cChave := "J02IS502" + cEmpAnt + cFilAnt
		//Semaforo - evita duas execucoes simultaneas da mesma filial
		If LockByName(cChave, .T., .F.)
			//Se a thread cair no meio, libera o semaforo antes do tratamento de erro padrao (error.log segue igual)
			bErroAnt := ErrorBlock({|oErr| UnLockByName(cChave, .T., .F.), Eval(bErroAnt, oErr)})
			fExecutar()
			ErrorBlock(bErroAnt)
			UnLockByName(cChave, .T., .F.)
		Else
			fLogMsg("J02IS502: filial " + cFilAnt + " ja em processamento por outra execucao (semaforo). Nada executado.")
		EndIf
    endif

Return

/* ----------------------------------------------------------------------
Static Function fExecutar
FunÃ§Ã£o que realizará o tratamento de cada título
@type  Static Function
@param nÃºmero de borderÃ´ e atributos bancÃ¡rios
@return 
@author Fabio Andrade
@since 05/01/2026
---------------------------------------------------------------------- */
Static Function fExecutar()
    Local nJ        := 0
    Local aTitulos  := {}
    Local cMsg      := ""

    Local lAcatou   := .F. //Se o banco acatou ou rejeitou a alteração
    Local lContinua := .T. //Variável de controle para abortar o processo se houve algum erro

    Local cFilSE1       := ""
    Local cBordero      := ""
    Local cTitulo       := ""
    Local cPrefixo      := ""
    Local cParcela      := ""
    Local cTipo         := ""
    Local cOcorrencia   := "" 
    Local cCampo        := ""
    Local cValorAnt     := ""
    Local cBanco        := ""
    Local cAgencia      := ""
    Local cConta        := ""
    Local cIdCNAB       := ""
    Local cIdP45        := ""
    Local cCarteira     := ""
    
    cMsg := "Iniciando o processo da filial: " + cFilAnt
    fLogMsg(cMsg)
    
    dbSelectArea("FI2")
    FI2->(dbSetOrder(1))
    //verifica se hÃ¡ dados em FI2 e posiciona a tabela na filial (requisito da rotina fXfA151Ger)
    if FI2->(dbSeek(cFilAnt))
        //Titulos a serem processados por data de vencimento
        aTitulos := fGetTitulos()
    endif

    if !lBlind
		ProcRegua(Len(aTitulos))
	endif

    cMsg := "Quantidade de títulos: " + cValToChar(Len(aTitulos)) + " da filial " + cFilAnt
    fLogMsg(cMsg)
    
    for nJ := 1 To Len(aTitulos)
        cBordero    := aTitulos[nJ][1]
        cTitulo     := aTitulos[nJ][2]
        cPrefixo    := aTitulos[nJ][3]
        cParcela    := aTitulos[nJ][4]
        cTipo       := aTitulos[nJ][5]
        cOcorrencia := aTitulos[nJ][6]
        cCampo      := aTitulos[nJ][7]
        cValorAnt   := aTitulos[nJ][8]
        cFilSE1     := aTitulos[nJ][9]
        cBanco      := aTitulos[nJ][10]
        cAgencia    := aTitulos[nJ][11]
        cConta      := aTitulos[nJ][12]
        cIdCNAB     := aTitulos[nJ][13]
        cIdP45      := aTitulos[nJ][14]
        cCarteira   := aTitulos[nJ][15]
        
        cMsg := "Processando titulo: " + cTitulo +  " da filial " + cFilAnt
        fLogMsg(cMsg)
        
        //Validar se há retorno do banco (registro em FI1)
        if fValidRetBc(cIdCNAB, cOcorrencia, @lAcatou)
            //Acatado pelo banco
            if lAcatou
                cMsg := "Banco acatou a alteracao de vencimento do titulo " + cTitulo
                fLogMsg(cMsg)
                if cOcorrencia == "06" //Data de vencimento
                    cMsg := "Titulo: " + cTitulo +  " ocorrencia de alteração de vencimento " + cOcorrencia + " da filial " + cFilAnt
                    fLogMsg(cMsg)
                    //Sem ação no título
                elseif cOcorrencia == "02" //Cancelamento de título
                    cMsg := "Titulo: " + cTitulo +  " ocorrencia de cancelamento " + cOcorrencia + " da filial " + cFilAnt
                    fLogMsg(cMsg)
                    //Excluir titulo
                    lContinua := fAtuTitulo(cFilSE1, cTitulo, cPrefixo, cParcela, cTipo, cValorAnt, 5)
                else
                    cMsg := "Titulo: " + cTitulo +  " ocorrencia nao mapeada " + cOcorrencia + " da filial " + cFilAnt
                    fLogMsg(cMsg)
                endif
            //rejeitado pelo banco
            else 
                if cOcorrencia == "06" //Data de vencimento
                    cMsg := "Banco recusou a alteracao de vencimento do titulo " + cTitulo
                    fLogMsg(cMsg)
                    //Voltar da data de vencimento para original
                    lContinua := fAtuTitulo(cFilSE1, cTitulo, cPrefixo, cParcela, cTipo, cValorAnt, 4)
                elseif cOcorrencia == "02" //Cancelamento de título
                    cMsg := "Titulo: " + cTitulo +  " ocorrencia de cancelmento " + cOcorrencia + " da filial " + cFilAnt
                    fLogMsg(cMsg)
                    //Voltar para borderô
                    lContinua :=  fAtuBordTit(cFilSE1, cTitulo, cPrefixo, cParcela, cTipo, cBordero, cBanco, cAgencia, cConta)
                else
                    cMsg := "Titulo: " + cTitulo +  " ocorrencia nao mapeada " + cOcorrencia + " da filial " + cFilAnt
                    fLogMsg(cMsg)
                endif
            endif
            //Atualizar status
            if lContinua .AND. alltrim(cOcorrencia) $ "06|02"    
                //Atualizar FI2_XREM45
                fAtuXREM45(cCarteira, cBordero, cPrefixo, cTitulo, cParcela, cTipo)
                //Atualizar status P45
                fAtuStP45(cIdP45, lAcatou)
            endif
        else //sem retorno do banco
            cMsg := "Não houve devolutiva do banco ate o momento do titulo " + cTitulo   
             fLogMsg(cMsg)
        endif
    next

    aTitulos := {}
    cMsg := "Fim do processo da filial: " + cFilAnt
    fLogMsg(cMsg)

Return

/* ----------------------------------------------------------------------
Static Function fGetTitulos
FunÃ§Ã£o para popular array de títulos já com os atributos bancários, borderô e ocorrencias retornadas do banco
@type  Static Function
@param 
@return array com os títulos e atributos bancÃ¡rios, ocorrências e borderô
@author Fabio Andrade
@since 08/01/2026
---------------------------------------------------------------------- */
Static Function fGetTitulos()
    Local aTitulos := {}
    Local cAlias:= GetNextAlias()
    
    BeginSQL Alias cAlias
        SELECT 
            E1_FILIAL, FI2_NUMBOR, FI2_CARTEI, FI2_TITULO, FI2_PREFIX, FI2_PARCEL, FI2_TIPO, FI2_OCORR, FI2_CAMPO, FI2_VALANT,
            CASE WHEN FWI_BANCO =' '    THEN FWI_BCOANT ELSE FWI_BANCO  END FWI_BANCO,
            CASE WHEN FWI_AGENCI=' '    THEN FWI_AGEANT ELSE FWI_AGENCI END FWI_AGENCI,
            CASE WHEN FWI_CONTA =' '    THEN FWI_CONANT ELSE FWI_CONTA  END FWI_CONTA,
            E1_IDCNAB, E1_XIDP45 
        FROM
            (SELECT FI2_FILIAL, E1_FILIAL, E1_XIDP45, E1_IDCNAB, FI2_CARTEI, FI2_TITULO, FI2_PREFIX, FI2_PARCEL, FI2_TIPO, FI2_CODCLI, FI2_LOJCLI, FI2_NUMBOR, FI2_DTOCOR, FI2_OCORR, FI2_CAMPO, FI2_VALANT, MAX(FWI_SEQ) FWI_SEQ
                FROM %Table:FI2% FI2
                INNER JOIN %Table:SE1% SE1 ON FI2_FILIAL=E1_FILORIG AND FI2_TITULO=E1_NUM AND FI2_PREFIX=E1_PREFIXO AND FI2_PARCEL=E1_PARCELA AND FI2_TIPO=E1_TIPO 
                INNER JOIN %Table:FWI% FWI ON FI2_FILIAL=E1_FILORIG AND FWI_FILIAL=E1_FILIAL AND FI2_TITULO=FWI_NUMERO AND FI2_PREFIX=FWI_PREFIX AND FI2_PARCEL=FWI_PARCEL AND FI2_TIPO=FWI_TIPO 
                WHERE FI2.%NotDel% AND SE1.%NotDel% AND FWI.%NotDel%  AND FI2.FI2_FILIAL =  %xFilial:FI2%  
                    AND FI2.FI2_GERADO='1' AND FI2.FI2_XREM45='2'
                GROUP BY FI2_FILIAL, E1_FILIAL, E1_XIDP45, E1_IDCNAB, FI2_TITULO, FI2_PREFIX, FI2_PARCEL, FI2_TIPO, FI2_CODCLI, FI2_LOJCLI, FI2_NUMBOR, FI2_DTOCOR, FI2_OCORR, FI2_CAMPO, FI2_VALANT, FI2_CARTEI
             ) FI2 
        INNER JOIN %Table:FWI% FWI
            ON FI2.E1_FILIAL=FWI_FILIAL AND FI2_TITULO=FWI_NUMERO AND FI2_PREFIX=FWI_PREFIX AND FI2_PARCEL=FWI_PARCEL AND FI2_TIPO=FWI_TIPO AND FI2.FWI_SEQ=FWI.FWI_SEQ AND FWI.%NotDel%
    EndSQL

    While (cAlias)->(!EOF())
        aADD(aTitulos,{                         ;
                        (cAlias)->FI2_NUMBOR    ;   //1 - cBordero
                        ,(cAlias)->FI2_TITULO   ;   //2 - cTitulo
                        ,(cAlias)->FI2_PREFIX   ;   //3 - cPrefixo
                        ,(cAlias)->FI2_PARCEL   ;   //4 - cParcela
                        ,(cAlias)->FI2_TIPO     ;   //5 - cTipo
                        ,(cAlias)->FI2_OCORR    ;   //6 - cOcorrencia
                        ,(cAlias)->FI2_CAMPO    ;   //7 - cCampo
                        ,(cAlias)->FI2_VALANT   ;   //8 - cValorAnt
                        ,(cAlias)->E1_FILIAL    ;   //9 - cFilSE1
                        ,(cAlias)->FWI_BANCO    ;   //10 - cBanco
                        ,(cAlias)->FWI_AGENCI   ;   //11 - cAgencia
                        ,(cAlias)->FWI_CONTA    ;   //12 - cConta
                        ,(cAlias)->E1_IDCNAB    ;   //13 - cIdCNAB
                        ,(cAlias)->E1_XIDP45    ;   //14 - cIdP45
                        ,(cAlias)->FI2_CARTEI   ;   //15 - cCarteira
                        })
        (cAlias)->(dbSkip())
    Enddo

    (cAlias)->(DbCloseArea())

Return aTitulos

/* ----------------------------------------------------------------------
Static Function fLogMsg
FunÃ§Ã£o que loga as etapas do processo
@type  Static Function
@param 
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fLogMsg(cMsg)
    if !lBlind
        IncProc(cMsg)
        //ProcessMessages()
    endif
    FWLogMsg("INFO", /*cTransactionId*/, "JOBCAOA", /*cCategory*/, /*cStep*/, /*cMsgId*/, cMsg, /*aMsg*/, /*nMensure*/, /*nElapseTime*/, /*aFilesAccess*/)
    conout(cMsg)
Return

/* ----------------------------------------------------------------------
Static Function fAtuVencTit
FunÃ§Ã£o para atualizar o vencimento ou excluir o título
@type  Static Function
@param 
@return 
@author Fabio Andrade
@since 13/01/2026
---------------------------------------------------------------------- */
Static Function fAtuTitulo(cFilSE1, cTitulo, cPrefixo, cParcela, cTipo, cValorAnt, nOperacao)
    Local lRet          := .T.
    Local aVetSE1       := {}
    Local aErroAuto     := {}
    Local cErroRet      := ""
    Local cMsg          := ""
    Local nI            := 0
    Private lMsErroAuto := .F.
    
    aAdd(aVetSE1, {"E1_FILIAL",  cFilSE1,           Nil})
    aAdd(aVetSE1, {"E1_NUM",     cTitulo,           Nil})
    aAdd(aVetSE1, {"E1_PREFIXO", cPrefixo,          Nil})
    aAdd(aVetSE1, {"E1_PARCELA", cParcela,          Nil})
    aAdd(aVetSE1, {"E1_TIPO",    cTipo,             Nil})
    aAdd(aVetSE1, {"E1_VENCTO",  CtoD(cValorAnt),   Nil})
    
    dbSelectArea("SE1")
    SE1->(dbSetOrder(1)) //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
    if SE1->(dbSeek(xFilial("SE1")+cPrefixo+cTitulo+cParcela+cTipo))
        MSExecAuto({|x,y| FINA040(x,y)}, aVetSE1, nOperacao)
        If lMsErroAuto
            if !lBlind
                MostraErro()
                aErroAuto := GetAutoGRLog()
                For nI := 1 To Len(aErroAuto)
                    cErroRet += aErroAuto[nI]
                Next
            endif
            cMsg := "Erro ao atualizar o titulo " + cTitulo + Chr(13) + cErroRet
            lRet := .F.
        else
            cMsg := "Atualizacao com sucesso do titulo " + cTitulo
            lRet := .T.
        EndIf
    else
        cMsg := "Titulo " + cTitulo + " nao encontrado."
        lRet := .F.
    endif

    fLogMsg(cMsg)

Return lRet

/* ----------------------------------------------------------------------
Static Function fRetP45
FunÃ§Ã£o para atualizar o status da tabela P45
@type  Static Function
@param 
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fAtuStP45(cId45, lAcatou)
    Local cAlias    := GetNextAlias()
    Local nP45Rec   := 0

    BeginSQL Alias cAlias
        SELECT 
            R_E_C_N_O_ P45REC
        FROM
            %Table:P45% P45
        WHERE
            P45_FILIAL=%xFilial:P45%
            AND P45_ID=%Exp:cId45%
            AND P45.%NotDel%
    EndSQL

    if (cAlias)->(!EOF())
        nP45Rec := (cAlias)->P45REC
    endif

    (cAlias)->(DbCloseArea())

    if nP45Rec > 0 
        dbSelectArea("P45")
        P45->(DbGoTo(nP45Rec))
        RecLock("P45", .F.)
            P45->P45_STATUS := "E"
            P45->P45_STAPRC := iif(lAcatou, "1", "9") //1-acatou e 9-rejeitou
            P45->P45_LOG 	:= iif(lAcatou, "Acatou", "Rejeitou")
		    P45->P45_MSGPRC	:= P45->P45_MSGPRC 	+ U_F01DealE( ""	,""	,"J02IS502"	,""	,.f.) + iif(lAcatou, "Acatou", "Rejeitou")
        P45->(MsUnlock())
    endif

Return 

/* ----------------------------------------------------------------------
Static Function fRetP45
FunÃ§Ã£o para retornar o que o banco devolveu da ocorrência
@type  Static Function
@param 
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fValidRetBc(cIdCNAB, cOcorrencia, lAcatou)
    Local lRet      := .T.
    Local cAlias    := GetNextAlias()

    BeginSQL Alias cAlias
        SELECT FI1.FI1_FILIAL, FI1.FI1_IDARQ, FI1.FI1_IDTIT, FI1.FI1_OCORB, FI1.FI1_OCORS 
        FROM %Table:FI0% FI0 
        INNER JOIN 
            (SELECT FI1_FILIAL, FI1_IDARQ, FI1_IDTIT, MAX(FI1_SEQ) FI1_SEQ 
            FROM %Table:FI1%
            WHERE %NotDel% AND FI1_FILIAL=%xFilial:FI1% AND FI1_IDTIT=%Exp:cIdCNAB% AND FI1_OCORS=%Exp:cOcorrencia%
            GROUP BY FI1_FILIAL, FI1_IDARQ, FI1_IDTIT) FI1AUX 
        ON FI0_FILIAL=FI1_FILIAL AND FI0_IDARQ=FI1_IDARQ
        INNER JOIN %Table:FI1% FI1 ON FI1.FI1_FILIAL=FI1AUX.FI1_FILIAL AND FI1.FI1_IDARQ=FI1AUX.FI1_IDARQ AND FI1.FI1_IDTIT=FI1AUX.FI1_IDTIT AND FI1.FI1_SEQ=FI1AUX.FI1_SEQ
        WHERE FI1.%NotDel% AND FI0.%NotDel%  
    EndSql

    if (cAlias)->(!Eof())
        lRet := .T.
        if (cAlias)->FI1_OCORB == (cAlias)->FI1_OCORS
            lAcatou :=  .T.
        else
            lAcatou :=  .F.
        endif
    else
        lRet := .F.
    endif

    (cAlias)->(DbCloseArea())

Return lRet

/* ----------------------------------------------------------------------
Static Function fAtuXREM45
FunÃ§Ã£o para atualizar o campo que controla o retorno do banco como gerado FI2_XREM45
@type  Static Function
@param 
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fAtuXREM45(cCarteira, cBordero, cPrefixo, cTitulo, cParcela, cTipo)
    
    dbSelectArea("FI2")
    FI2->(dbSetOrder(1)) //"FI2_FILIAL+FI2_CARTEI+FI2_NUMBOR+FI2_PREFIX+FI2_TITULO+FI2_PARCEL+FI2_TIPO+FI2_CODCLI+FI2_LOJCLI+FI2_OCORR+FI2_GERADO                                           "
    If FI2->(dbSeek(xFilial("FI2")+cCarteira+cBordero+cPrefixo+cTitulo+cParcela+cTipo))
        RecLock("FI2", .F.)
            FI2->FI2_XREM45 := "1"
        FI2->(MsUnlock())
    endif
        
Return

/* ----------------------------------------------------------------------
Static Function fAtuBordTit
FunÃ§Ã£o para retorno o título para o borderô
@type  Static Function
@param 
@return 
@author Fabio Andrade
@since 13/01/2026
---------------------------------------------------------------------- */
Static function fAtuBordTit(cFilSE1, cTitulo, cPrefixo, cParcela, cTipo, cBordero, cBanco, cAgencia, cConta)
    Local lRet          := .F.
    Local aTit          := {}
    Local aBor          := {}
    Local aErroAuto     :={}
    Local cErroRet      :=""
    Local nI            :=0
    Local cMsg          := ""
    Private lMsErroAuto := .F.
    Private lMsHelpAuto := .T.
    Private lAutoErrNoFile := .T.

    aAdd(aTit,{;
                {"E1_FILIAL"    , cFilSE1 },;
                {"E1_PREFIXO"   , cPrefixo },;
                {"E1_NUM"       , cTitulo },;
                {"E1_PARCELA"   , cParcela},;
                {"E1_TIPO"      , cTipo };
            })

    //Informações bacárias para o borderô
    aAdd(aBor, {"AUTBANCO" , PadR(cBanco ,TamSX3("A6_COD")[1]) })
    aAdd(aBor, {"AUTAGENCIA" , PadR(cAgencia ,TamSX3("A6_AGENCIA")[1]) })
    aAdd(aBor, {"AUTCONTA" , PadR(cConta ,TamSX3("A6_NUMCON")[1]) })
    aAdd(aBor, {"AUTSITUACA" , PadR("1" ,TamSX3("E1_SITUACA")[1]) })
    aAdd(aBor, {"AUTNUMBOR" , PadR(" " ,TamSX3("E1_NUMBOR")[1]) }) // Caso não seja passado o número será obtido o próximo pelo padrão do sistema
    aAdd(aBor, {"AUTSUBCONTA" , PadR(" ",TamSX3("EA_SUBCTA")[1]) })
    aAdd(aBor, {"AUTESPECIE" , PadR(" ",TamSX3("EA_ESPECIE")[1]) })

    //MsExecAuto({|operacao, titulo| FINA060(operacao,titulo)}, 3, aTitSE1)
    MSExecAuto({|a, b| FINA060(a, b)}, 3,{aBor,aTit})
    If lMsErroAuto
        if !lBlind
            MostraErro()
            aErroAuto := GetAutoGRLog()
            For nI := 1 To Len(aErroAuto)
                cErroRet += aErroAuto[nI]
            Next
        endif
        cMsg := "Erro ao criar bordero do titulo " + cTitulo + Chr(13) + cErroRet
        lRet := .F.
    else
        cMsg := "Inclusao de bordero com sucesso do titulo " + cTitulo
        lRet := .T.
    EndIf

    fLogMsg(cMsg)


Return lRet
