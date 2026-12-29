//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TopConn.ch"
#Include "TbiConn.ch"

//Variveis Estaticas
Static cTitulo := "Controle de Títulos CNAB"
Static cAliasMVC := "Z20"

/*/{Protheus.doc} CAOA68            
            Controle de Títulos CNAB     
            
@author     Alexandre Caetano 
@since      
@param      
@version    12.1.2410
@history    26/11/2026; Wanderley M Silva; Chamado 001000 - fProcCancDealer: titulo de cancelamento
            manual ('12') sem saldo (MEMO/PVM cancelada no pedido de veiculo) sai do bordero
            direto (fBorSemSld), porque o FINA060 recusa transferir titulo sem saldo.
@history    30/11/2026; Wanderley M Silva; Chamado 001021 - U_CAO68JB: bordero com Z20 status 2 e sem
            arquivo CNAB volta a ter o arquivo gerado pelo job (fBordSemCNAB), sem cancelar o bordero
            e sem informar de novo o nosso numero. O motivo da falha na geracao do CNAB passa a ser
            gravado no Z20_LOG dos titulos do bordero (fLogZ20Err). EE_CNABRC vazio passa a ser
            erro de configuracao no log, sem chamar a FA150Gera (abortava a thread).
@history    15/12/2026; Wanderley M Silva; Chamado 001075 - ajustes na versao do Joni: fGeraGrp confere o
            bordero em todos os titulos do lote (nao so no primeiro) e fTitReg identifica titulo
            registrado somente pelo status da Z20.
@history    21/12/2026; Wanderley M Silva; Chamado 001078 - fWhrElg e CAO68ELE: o titulo so vai para
            bordero/remessa (job ou manual) quando a regra da CAOAZ08 da forma de pagamento dele
            (Z08_TPBC = E1_XFORMA) estiver com Gera Banco = 1-Sim (Z08_GERBCO).
@history    22/12/2026; Wanderley M Silva; Chamado 001078 - GeratrbCAOA: resumo da selecao no rodape da
            tela Selecao de Titulos para Bordero (carteiras, quantidade e valor dos titulos marcados),
            no modelo da tela do Executar JOB (fSelCart).
@history    22/12/2026; Wanderley M Silva; Chamado 001078 - cancelamento imediato: U_C68CANIM/U_C68CANJB enviam
            em segundo plano o pedido de baixa do titulo marcado (E1_INSTR1 02 ou 12 + Z20 7), sem esperar o
            Schedule. Trava por filial (fTravCan) entre o imediato e o U_CAO68JB. Falha gravada no Z20_LOG.
/*/
User Function CAOA68()
	Local aArea         := FWGetArea()
	
    Private cMarca      := ""
    Private oBrowse     := Nil
    Private oView       := Nil
    Private oDlgMark1   := Nil
	Private aRotina     := {}
    Private aBcos       := {}
    Private aBords      := {}
    Private lRPC        := IsBlind()                   // Indica chamada por JOB
    Private cAliasTmp   := GetNextAlias()
    Private cTipTit     := ""                       // Parâmetro para controle do tipo de geração de borderô
    Private lJob        := .F.
    Private cFilAvanc   := ""	

    //Definicao do menu
	aRotina := MenuDef()
    
	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()   
    oBrowse:SetMenuDef("CAOA68")

    U_CAO68FIL()

    // MIT044/GAP019 (ID068) - 3.05: legendas visuais conforme novo dominio de Z20_STATUS
    oBrowse:AddLegend("Z20_STATUS=='1'", "BR_AMARELO", "Pendente")
    oBrowse:AddLegend("Z20_STATUS=='2'", "BR_CINZA",   "Borderô Gerado")
    oBrowse:AddLegend("Z20_STATUS=='3'", "BR_AZUL",    "CNAB Gerado")
    oBrowse:AddLegend("Z20_STATUS=='4'", "BR_VERDE",   "Registrado Banco")
    oBrowse:AddLegend("Z20_STATUS=='5'", "BR_LARANJA", "Ocorrência")
    oBrowse:AddLegend("Z20_STATUS=='6'", "BR_VERMELHO","Encerrado")
    oBrowse:AddLegend("Z20_STATUS=='7'", "BR_PINK",  "Aguardando Cancelamento/Prorrogação")
    oBrowse:AddLegend("Z20_STATUS=='8'", "BR_MARROM",  "Aguardando Compensação")
    oBrowse:AddLegend("Z20_STATUS=='9'", "BR_VIOLETA", "Erro")

    //Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)

Return Nil
/*/{Protheus.doc} MenuDef            
            Menu FWMBrowse
            
@author     Alexandre Caetano 
@since     
@param     
@version    12.1.2410
/*/
Static Function MenuDef()
    Local aRotina := {}	   

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Visualizar"    		ACTION "VIEWDEF.CAOA68"     OPERATION 1 ACCESS 0
    ADD OPTION aRotina TITLE "Incluir" 	     		ACTION "VIEWDEF.CAOA68"     OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar" 	     		ACTION "VIEWDEF.CAOA68"     OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"       		ACTION "VIEWDEF.CAOA68"     OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Copiar"     	 		ACTION "VIEWDEF.CAOA68"     OPERATION 9 ACCESS 0
    ADD OPTION aRotina TITLE "Imprimir"             ACTION "VIEWDEF.CAOA68"     OPERATION 8 ACCESS 0
    ADD OPTION aRotina TITLE "Gerar Borderô" 		ACTION "U_CAO68GB()"        OPERATION 3 ACCESS 0	
	ADD OPTION aRotina TITLE "Executar Job"  		ACTION "U_CAO68JB()"        OPERATION 3 ACCESS 0
    ADD OPTION aRotina TITLE "CNAB - Retorno"       ACTION "U_CAO68PRET()"      OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Filtro Avançado CAOA" ACTION "U_CAO68FIL()"       OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Cancelar Borderô"     ACTION "U_CAO68CANC()"      OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Títulos Elegíveis"    ACTION "U_CAO68ELE()"       OPERATION 2 ACCESS 0



    //ACSJ 20/05/2026 - CHAMADO 743 - retirado
	//ADD OPTION aRotina TITLE "Testar Config" 		ACTION "U_CAO68TS()"        OPERATION 3 ACCESS 0    
    //----------

    //ACSJ - 20/05/2026 - CHAMADO 743 <PROVISORIAMENTE>
    // Botões retirados por solicitação do Éder Celestino
    // Estas ações estão sendo revistas e serão retratadas em novo documento     
    //
	//ADD OPTION aRotina TITLE "Envio Ocorrencia"     ACTION "U_J02IS501()"       OPERATION 3 ACCESS 0
    //ADD OPTION aRotina TITLE "Retorno Ocorrencia"   ACTION "U_J02IS502()"       OPERATION 3 ACCESS 0		
    //
    //--- <ACSJ - 20/05/2026 - CHAMADO 743>

Return aRotina
/*/{Protheus.doc} ModelDef            
            ModelDef
            
@author     Alexandre Caetano 
@since     
@param     
@version    12.1.2410
/*/
Static Function ModelDef()
	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("CAOA68M", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("CAOA68MASTER", /*cOwner*/, oStruct)
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("CAOA68MASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:SetPrimaryKey({})

Return oModel
/*/{Protheus.doc} ViewDef            
            ViewDef
            
@author     Alexandre Caetano 
@since     
@param     
@version    12.1.2410
/*/
Static Function ViewDef()
	Local oModel    := FWLoadModel("CAOA68")
	Local oStruct   := FWFormStruct(2, cAliasMVC)
	
	//Cria a visualizacao do cadastro
	oView   := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_CAOA68", oStruct, "CAOA68MASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_CAOA68", "TELA")

Return oView
/* ----------------------------------------------------------------------
User Function CAO68JB
            Job para geração automática de borderô e CNAB conforme especificação
@type       Function
@author     Fabio Favaretto
@since      04/04/2025
@history    30/11/2026; Wanderley M Silva; Chamado 001021 - reprocessa o CNAB de bordero ja gerado
            que ficou sem arquivo (fBordSemCNAB), no job e na execucao manual, com semaforo.
@history    07/12/2026; Wanderley M Silva; Chamado 001021 - execucao manual: a pergunta "Forma de envio
            separado por |" da lugar a tela de selecao das carteiras ativas da P36 por filial, com
            quantidade e valor elegiveis (fSelCart); o bordero de cada filial usa so as carteiras
            marcadas para ela. O job (Schedule) nao muda.
---------------------------------------------------------------------- */
User Function CAO68JB(aParam)
    Local aArea         := {}                       //GetArea()
    Local aSelFil       := {}
    Local cFil          := ""
    Local cFilBKP       := ""                       // Variável para controle de filial anterior
    Local aBorderos     := {}
    Local nX    
    Local _lProc        := .T.    
    Local cFilCopy      := ""
    Local cArqLog	    := ""
    Local nHdlError     := 0
    Local nQtdCancDealer:= 0
    Local nQtdProrDealer:= 0
    Local cUserLoc      := ""
    Local cSenhLoc      := ""
    Local lArqLog       := GetMV("FS_CAO68LG",, .F.)
    Local aBordPend     := {}                       // Chamado 001021 - borderos sem arquivo CNAB
    Local nPend         := 0
    Local nOkPend       := 0
    Local aSelCar       := {}                       // Chamado 001021 - {filial, carteira} marcadas na tela da P36
    Local lSemCart      := .F.                      // Chamado 001021 - filial sem carteira marcada (manual)
    Local lTravCan      := .F.                      // Chamado 001078 - trava do cancelamento da filial
    
    Private cMsgLog     := "Arquivo LOG execução CAOA68 [EXECUTA JOB] - " + FWTimeStamp(2) + CRLF + CRLF   
    Private aBcos       := {}                       // Dados dos bancos
    Private aBords      := {}                       // Array com relação de borderôs gerados
    Private lRPC        := IsBlind() // Indica chamada por JOB
    Private nTotBords   := 0
    Private cUserExec   := cUserName

    Private oTempTable  As Object   
    Private cAliasTmp       := GetNextAlias()
    Private lMsHelpAuto 	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.
    Private cMsgFim         := ""
       
    DEFAULT aParam      := {"01","2010022001"}

    lJob := IsBlind() .Or. ( Type("cEmpAnt") <> "C" )

    // Prepara ambiente - necessário quando executar como JOB
    If lJob
        
        cUserLoc	    := GetSrvProfString("FS_RPCUSER","")
    	cSenhLoc	    := GetSrvProfString("FS_RPCPASSWORD","")

		RpcSetEnv(aParam[1]	,aParam[2]	,cUserLoc	,cSenhLoc	,"FIN" )
        cFilAnt := aParam[2]
        cNumEmp := cEmpAnt + cFilAnt

        aArea := SE1->(FWGetArea())

        cUserExec := "job.auto"

        fMsgConsole("[CAOA68 > EXECUTA JOB] Inicio de Processamento" + FWTimeStamp(2) )
    Else 

        cFilCopy    := cFilAnt
        aArea       := SE1->(FWGetArea())  

        // Chamado 001021 - selecao das carteiras pela P36 no lugar da digitacao separada por |
        cUserExec   := cUserName

        _lProc := fSelCart(@aSelCar)

    EndIf

    // Chamado 001021 - na execucao manual as carteiras vem da fSelCart, por filial (dentro do laco)
    If lJob
        cTipTit  := MV_PAR01 // Parâmetro para controle do tipo de geração de borderô
    EndIf

    If _lProc
        
        // 1. Selecionar filiais para processamento (conforme regra do cliente)
        aSelFil := LoadFils() // Processa todas as filiais
        
        // 2. Para cada filial, processa os títulos
        For nX := 1 To Len(aSelFil)

            cFil := aSelFil[nX]
            // Muda para a filial de processamento
            If cFil <> cFilBKP
                cFilBKP := cFil

                If lJob
                    RpcClearEnv()
                    RpcSetEnv( aParam[1], cFilBKP, cUserLoc, cSenhLoc, "FIN" )
                EndIf

                cFilAnt := cFilBKP
                cNumEmp := cEmpAnt + cFilAnt
            EndIf      

            cMsgLog += "EXECUÇÃO [ EMPRESA -" + cEmpAnt + "| FILIAL - " + cFilAnt + "]" + CRLF                  

            // MIT044/GAP019 (ID213) - 17/09/2026, orientacao Eder Celestino:
            // detecta titulo com cancelamento pendente vindo do Dealer
            // (E1_INSTR1='02' + Z20_STATUS='7', gravados pela rotina de
            // inbound do Dealernet) e gera a instrucao bancaria de fato via
            // U_C68GERIN (que mantem Z20_STATUS='5' ao final - confirmado,
            // nao alterar). So roda em job, junto da geracao de bordero.

            // Chamado 001078 - mesma trava do cancelamento imediato (U_C68CANJB): evita enviar duas vezes
            // o pedido de baixa do mesmo titulo. Sem a trava, os pendentes ficam para a proxima execucao
            lTravCan := fTravCan(cFilAnt, 60)
            If lTravCan
                // Chamado 000886
                aRecsDevolucao := C68MonDv(cFilAnt)

                nQtdDevolucao := len(aRecsDevolucao)
                If nQtdDevolucao > 0
                    cMsgFim += "Cancelamentos por Devolução processados: " + cValToChar(nQtdDevolucao) + " para filial " + cFilAnt + CRLF
                EndIf

                // Chamado 000926 - nova tentativa de exclusao (instrucao 02 ja enviada)
                aRecsRetry := fRetryExc(cFilAnt)
                If Len(aRecsRetry) > 0
                    cMsgFim += "Exclusões reprocessadas: " + cValToChar(C68DelDev(aRecsRetry)) + ;
                               " de " + cValToChar(Len(aRecsRetry)) + " para filial " + cFilAnt + CRLF
                EndIf

                nQtdCancDealer := fProcCancDealer(cFilAnt)
                If nQtdCancDealer > 0
                    cMsgFim += "Cancelamentos processados: " + cValToChar(nQtdCancDealer) + " para filial " + cFilAnt + CRLF
                EndIf

                nQtdProrDealer := fProcProrDealer(cFilAnt)
                If nQtdProrDealer > 0
                    cMsgFim += "Prorrogações processadas: " + cValToChar(nQtdProrDealer) + " para filial " + cFilAnt + CRLF
                EndIf

                // Exclui da SE1 os títulos que já tiveram o cancelamento enviado (Z20_STATUS = '5')
                If Len(aRecsDevolucao) > 0
                    nQtdExcluidos := C68DelDev(aRecsDevolucao)
                    cMsgFim += "Cancelamentos por Devolução processados e títulos excluídos: " + cValToChar(nQtdExcluidos) + " para filial " + cFilAnt + CRLF
                EndIf
                fSoltCan(cFilAnt)
            Else
                cMsgLog += "   [CANCEL] Cancelamento imediato em andamento na filial " + cFilAnt + " - pendentes ficam para a próxima execução." + CRLF
            EndIf

            // Chamado 001021 - bordero ja gerado que ficou sem arquivo CNAB (Z20 status 2):
            // gera o arquivo de novo no mesmo bordero, sem novo nosso numero. Roda no job e na
            // execucao manual; o semaforo (filial da Z20) evita duas execucoes simultaneas
            // gerando arquivo para o mesmo bordero
            If LockByName("CAO68CNAB" + xFilial("Z20"), .T., .F.)
                aBordPend := fBordSemCNAB()
                If Len(aBordPend) > 0
                    cMsgLog += "   Reprocessamento de CNAB de borderô sem arquivo - filial " + cFilAnt + CRLF
                    GeraCNABsCAOA(aBordPend, aBcos, cFilBKP)
                    nOkPend := 0
                    For nPend := 1 To Len(aBordPend)
                        If !Empty(aBordPend[nPend][5])
                            nOkPend++
                        EndIf
                    Next nPend
                    cMsgFim += "Borderôs sem arquivo CNAB reprocessados: " + cValToChar(nOkPend) + " de " + cValToChar(Len(aBordPend)) + " para filial " + cFilAnt + CRLF
                EndIf
                aBordPend := {}
                UnLockByName("CAO68CNAB" + xFilial("Z20"), .T., .F.)
            Else
                cMsgLog += "   [CNAB PENDENTE] Reprocessamento em andamento em outra execução - ignorado nesta." + CRLF
            EndIf

            // Chamado 001021 - execucao manual: so as carteiras marcadas para esta filial
            lSemCart := .F.
            If !lJob
                cTipTit  := fTipFil(aSelCar, cFilAnt)
                lSemCart := Empty(cTipTit)
            EndIf

            // 3. Chama função para gerar borderôs
            If lSemCart
                aBorderos := {}
                cMsgLog   += "   Nenhuma carteira marcada para a filial " + cFilAnt + ": borderô não gerado." + CRLF
            ElseIf !lJob .and. ( Alltrim(cTipTit) == "D|" .OR. Alltrim(cTipTit) == "B|" )   
                aBorderos := GeratrbCAOA(@aBcos, cFilBKP)   
            Else
                If lJob
                    aBorderos := GeraBordsCAOA(@aBcos, cFilBKP)
                Else                    
                    Processa({ || aBorderos := GeraBordsCAOA(@aBcos, cFilBKP) }	,"Analisando Dados Filial - " + cFilant)	
                Endif
            Endif
  
            If !Empty(aBorderos)
                cMsgFim     += "Borderôs gerados: " + cValToChar( nTotBords ) + " para filial " + cFilant + CRLF               
                nTotBords   := 0
                cMsgLog     += "   Geração de arquivos CNAB filial " + cFilant + CRLF

                // 4. Gera os CNABs dos borderôs
                GeraCNABsCAOA(aBorderos, aBcos, cFilBKP)
                aBorderos := {} 
            ElseIf !lSemCart	// Chamado 001021 - filial sem carteira marcada nao e interrupcao
                // Se ocorreu erro no FINA060, o log já registrou o motivo detalhado
                cMsgFim += "Processamento interrompido ou nenhum título processado para a filial " + cFilant + CRLF
                cMsgLog += "Processamento interrompido devido a erro crítico no borderô." + CRLF 
            EndIf
  
            cMsgLog += Replicate("-",20) + CRLF + CRLF

        Next nX

        //Ao sair do processamento, volta ao array de Origem
        arotina := {}
        arotina := MenuDEf()
        
        // 5. Finaliza o processamento
        // LOG (21/09/2026): resumo por filial incluido no proprio log, para
        // que tela e arquivo mostrem exatamente o mesmo conteudo.
        cMsgLog += CRLF + "========== RESUMO ==========" + CRLF + cMsgFim
        cMsgLog += CRLF + "[CAOA68 > EXECUTA JOB] Final de Processamento " + FWTimeStamp(2)
        fMsgConsole(cMsgLog)

        // AJUSTE (18/09/2026, pedido do usuario): geracao do arquivo de
        // log fisico agora condicionada ao parametro FS_CAO68LG - estava
        // gerando incondicionalmente a cada execucao, produzindo milhares
        // de arquivos por dia em /tmp. Default .F. (nao gera) quando o
        // parametro ainda nao existir no SX6.
        If lArqLog

            cArqLog		:= "/temp/"+DtoS( date() ) + StrTran( time()	,":"	,"" ) + "LOG_CAOA68_ExecutaJob.TXT"	
	        nHdlError 	:= FCreate( cArqLog, 0 )

	        FWrite( nHdlError, cMsgLog 	)
	        FClose( nHdlError 			)

            cMsgFim	+= CRLF + "Consuslte o LOG completo " + CRLF + Alltrim( PadR( Alltrim(cArqLog)	,59 ) )

        EndIf

    EndIf

    If !lJob
        // LOG (21/09/2026): tela exibe o mesmo conteudo do arquivo de log
        Aviso( "Final de Processamento"	,cMsgLog + IIf( Empty(cArqLog), "", CRLF + CRLF + "Arquivo de log: " + cArqLog )	,{"OK"} )
        cFilAnt := cFilCopy
        cNumEmp := cEmpAnt + cFilAnt
    EndIf    

    FWRestArea(aArea)

Return

/* ----------------------------------------------------------------------
Static Function GeratrbCAOA
Função para geração de borderôs da CAOA conforme especificação
@type  Function
@param aBcos, Array, Dados dos bancos (retorno)
@param cFilAnt, Caractere, Filial atual
@return aBords, Array, Lista de borderôs gerados
@author Fabio Favaretto
@since 04/04/2025
---------------------------------------------------------------------- */
Static Function GeratrbCAOA(aBcos, cFilBKP)    
    Local oFontGrid     As Object
    Local oPanRod       As Object
    Local oFntTit       As Object
    Local oFntVal       As Object
    Local nClrVal       As Number
    Local nQtd          As Number

	Private aTamanho    := MsAdvSize()
	Private nJanLarg    := aTamanho[5]
	Private nJanAltu    := aTamanho[6]
    Private oMarkBrowse As Object    
    Private oPanGrid    As Object
    Private aBorSay     := {}                       // Chamado 001078 - textos do rodape
    Private aBorRes     := {0, 0, 0, ""}            // Chamado 001078 - resumo da selecao (fBorRes)

    nQtd                := 0
    aCampos             := {}
    cFontPad            := 'Tahoma'

    aBords              := {}

    oFontGrid  := TFont():New(cFontPad,,-14)
    oFntTit    := TFont():New("Arial", , -12, , .T.)
    oFntVal    := TFont():New("Arial", , -16, , .T.)
    nClrVal    := RGB(0, 51, 153)
    oTempTable:= Nil
    
    //Define a filial atual
    cFilAnt := cFilBKP

    CriaArqTMP()
    Processa( {|| nQtd  := fPopula() }, 'Analisando dados Filial ' + cFilAnt )

    If nQtd > 0       
     
        aColunas := fCriaCols()

        aRotina := MenuDf()
        aBcos   := {}

        DEFINE MSDIALOG oDlgMark1 TITLE 'Seleção de Títulos para Borderô' FROM 000, 000  TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL

            // Chamado 001078 - a grid cede 40 pontos embaixo para o resumo da selecao (modelo: fSelCart)
            oPanGrid := tPanel():New(001, 001, '', oDlgMark1, , , , RGB(000,000,000), RGB(254,254,254), (nJanLarg/2)-1, (nJanAltu/2 - 41))
            oPanRod  := tPanel():New((nJanAltu/2) - 40, 001, '', oDlgMark1, , , , RGB(000,000,000), RGB(254,254,254), (nJanLarg/2)-1, 39)
            TSay():New(002, 005, {|| "Resumo da seleção"}, oPanRod,, oFntTit,,,, .T.,,, 100, 10)
            AAdd(aBorSay, TSay():New(003, 120, {|| cValToChar(aBorRes[1]) + " de " + cValToChar(aBorRes[2]) + " selecionados"}, oPanRod,,,,,, .T.,,, 200, 08))
            TSay():New(013, 005, {|| "Carteiras"}, oPanRod,,,,,, .T.,,, 100, 08)
            TSay():New(013, 120, {|| "Qtd. títulos"}, oPanRod,,,,,, .T.,,, 100, 08)
            TSay():New(013, 235, {|| "Valor selecionado (saldo)"}, oPanRod,,,,,, .T.,,, 110, 08)
            AAdd(aBorSay, TSay():New(022, 005, {|| aBorRes[4]}, oPanRod,, oFntVal,,,, .T.,,, 110, 12))
            AAdd(aBorSay, TSay():New(022, 120, {|| AllTrim(Transform(aBorRes[1], "@E 999,999,999"))}, oPanRod,, oFntVal,,,, .T., nClrVal,, 100, 12))
            AAdd(aBorSay, TSay():New(022, 235, {|| "R$ " + AllTrim(Transform(aBorRes[3], "@E 999,999,999,999.99"))}, oPanRod,, oFntVal,,,, .T., nClrVal,, 150, 12))

            oMarkBrowse := FWMarkBrowse():New()            
            cMarca      := oMarkBrowse:Mark()

            oMarkBrowse:SetAlias(cAliasTmp)       
            oMarkBrowse:SetDescription('Seleção de Títulos para Borderô na Filial '+cFilAnt)
            oMarkBrowse:SetFontBrowse(oFontGrid)
            oMarkBrowse:SetFieldMark("OK")
            oMarkBrowse:SetMark(cMarca,cAliasTmp,"OK")
            oMarkBrowse:SetTemporary(.T.)
            oMarkBrowse:SetColumns(aColunas)
            oMarkBrowse:AllMark()
            oMarkBrowse:SetAfterMark({|| fBorRes()})                                // Chamado 001078
            oMarkBrowse:SetAllMark({|| oMarkBrowse:AllMark(), fBorRes()})           // Chamado 001078
            oMarkBrowse:SetOwner(oPanGrid)     
            oMarkBrowse:Activate()
            fBorRes()                                                               // Chamado 001078

        ACTIVATE MsDialog oDlgMark1 CENTERED

        oMarkBrowse:DeActivate()
    Else           
        aBords  := {}     
    Endif
      
   
    (cAliasTmp)->( dbCloseArea() )
    oTempTable:Delete()
    FreeObj(oTempTable)

Return( aBords )

/* ----------------------------------------------------------------------
Static Function fBorRes
Chamado 001078 - resumo dos titulos marcados na tela Selecao de Titulos para
Bordero. Conta com o mesmo teste de marca da fMontaGrp e atualiza o rodape.
@type   Static Function
@author Wanderley M Silva
@since  22/12/2026
@return Logical, .T.
---------------------------------------------------------------------- */
Static Function fBorRes()
    Local aCart  := {}
    Local cCart  := ""
    Local cMarc  := oMarkBrowse:Mark()
    Local nRec   := (cAliasTmp)->(RecNo())

    aBorRes := {0, 0, 0, ""}
    (cAliasTmp)->(DbGoTop())
    While (cAliasTmp)->(!Eof())
        aBorRes[2]++
        If AllTrim((cAliasTmp)->OK) == cMarc
            aBorRes[1]++
            aBorRes[3] += (cAliasTmp)->E1_SALDO
            cCart := AllTrim((cAliasTmp)->E1_XCONVEN)
            If AScan(aCart, {|x| x == cCart}) == 0
                AAdd(aCart, cCart)
            EndIf
        EndIf
        (cAliasTmp)->(DbSkip())
    EndDo
    (cAliasTmp)->(DbGoTo(nRec))

    ASort(aCart)
    aBorRes[4] := cValToChar(Len(aCart))
    If Len(aCart) > 0
        aBorRes[4] += " (" + ArrTokStr(aCart, ", ") + ")"
    EndIf
    AEval(aBorSay, {|x| x:Refresh()})

Return .T.

/* ----------------------------------------------------------------------
Static Function GeraCNABsCAOA
Função para gerar CNABs validando estritamente a criação física do arquivo
@type  Function
@param aBorderos, Array, Lista de borderôs gerados
@param aBcos, Array, Dados dos bancos (mantido por compatibilidade de assinatura)
@param cFilBKP, Caractere, Filial atual
@return lRet, Lógico, .T. se CNABs foram gerados com sucesso
@author Fabio Favaretto / Refatorado
@since 04/04/2025
---------------------------------------------------------------------- */
Static Function GeraCNABsCAOA(aBorderos, aBcos, cFilBKP)
    Local nCont     := 0
    Local lRet      := .T.
    Local cArqSaida := ""
    Local cDirDest  := ""
    Local cConteudo := ""
    Local oFileRd   := Nil
    Local oFileWr   := Nil
    Local lGerouFis := .F.
    Local cAliasSE1 := GetNextAlias()
    Local cQuery    := ""
    Local aDadBco   := {}
    Local cErrBor   := ""                   // Chamado 001021 - motivo da falha, gravado no Z20_LOG
    Local aHlpCnab  := {}
    Local nHlp      := 0

    Private lAborta := .F.      
    Private nTecla 	:= 1
	Private cNomeSai:= ""
    Private cArqBkp := ""

    cFilAnt := cFilBKP

    // Carrega grupo de perguntas padrão em memória (cria as privadas mv_par01 a mv_par14)
    Pergunte("AFI150", .F.)    

    For nCont := 1 to Len(aBorderos)

        If Empty(aBorderos[nCont][1])
            cMsgLog += "   [ERRO CNAB] Borderô vazio no array aBorderos para o índice " + cValToChar(nCont) + CRLF
            Loop
        EndIf

        cMsgLog += "   [CNAB] Processando borderô: " + AllTrim(aBorderos[nCont][1]) + CRLF
        cErrBor := ""

        // Posiciona no SE1 via query para obter os dados exatos do borderô
        cQuery := "SELECT R_E_C_N_O_ AS RECSE1, E1_FILIAL, E1_XBANCO, E1_XAGENCI, E1_XNUMCON, E1_XDVCTA, E1_XSUBCON, E1_XCONVEN "
        cQuery += "  FROM " + RetSqlName("SE1") + " "
        cQuery += " WHERE D_E_L_E_T_ = ' ' "
        cQuery += "   AND E1_FILIAL  = '" + xFilial("SE1") + "' "
        cQuery += "   AND E1_NUMBOR  = '" + aBorderos[nCont][1] + "' "

        cQuery := ChangeQuery(cQuery)
        MPSysOpenQuery(cQuery, cAliasSE1)

        If (cAliasSE1)->(EoF())
            cMsgLog += "   [ERRO CNAB] Nenhum registro encontrado na SE1 para o borderô " + aBorderos[nCont][1] + CRLF
            (cAliasSE1)->(DbCloseArea())
            fLogZ20Err(aBorderos[nCont][1], "nenhum título encontrado na SE1 com este borderô")    //Chamado 001021
            Loop
        EndIf

        SE1->(DbGoTo((cAliasSE1)->RECSE1))
        (cAliasSE1)->(DbCloseArea())

        // Obtém os dados bancários diretamente da SEE para este título específico
        aDadBco := RetDadBco(SE1->E1_FILIAL, SE1->E1_XBANCO, SE1->E1_XAGENCI, SE1->E1_XNUMCON, SE1->E1_XDVCTA, SE1->E1_XSUBCON, SE1->E1_XCONVEN,SE1->E1_FILORIG)

        If Empty(aDadBco)
            cMsgLog += "   [ERRO CNAB] Parâmetro SEE não encontrado para Banco: " + AllTrim(SE1->E1_XBANCO) + ;
                       " Agência: " + AllTrim(SE1->E1_XAGENCI) + " Conta: " + AllTrim(SE1->E1_XNUMCON) + CRLF
            fLogZ20Err(aBorderos[nCont][1], "parâmetros do banco (SEE) não encontrados - Banco " + AllTrim(SE1->E1_XBANCO) + ;
                       " Agência " + AllTrim(SE1->E1_XAGENCI) + " Conta " + AllTrim(SE1->E1_XNUMCON) + " Subconta " + AllTrim(SE1->E1_XSUBCON))    //Chamado 001021
            Loop
        EndIf

        cDirDest := Alltrim(aDadBco[7])
        If Empty(cDirDest)
            cMsgLog += "   [ERRO CNAB] Diretório de remessa vazio na configuração do banco." + CRLF
            fLogZ20Err(aBorderos[nCont][1], "diretório de remessa vazio na configuração do banco")    //Chamado 001021
            Loop
        EndIf

        If Right(cDirDest, 1) <> "\" .and. Right(cDirDest, 1) <> "/"
            cDirDest += IIf("\\" $ cDirDest .or. Left(cDirDest, 2) == "\\", "\", "/")
        EndIf

        // 1. Define o nome do arquivo ANTES de atribuir aos parâmetros
        cArqSaida := Alltrim( "AR"+ALLTRIM(Alltrim(SE1->E1_FILIAL))+ALLTRIM(SE1->E1_XBANCO)+AllTrim(SE1->E1_XCONVEN)+DtoS(date())+STRTRAN(TIME(),":","")+".TXT")

        // 2. Preenche os parâmetros da rotina CNAB (AFI150) em memória
        mv_par01 := aBorderos[nCont][1]                     
        mv_par02 := aBorderos[nCont][1]                     	
        mv_par03 := AllTrim(aDadBco[5])                     // Layout Cnab (EE_CFGREC)
        mv_par04 := cArqSaida  	                            
        mv_par05 := SE1->E1_XBANCO                          
        mv_par06 := aDadBco[2]                              // Agencia
        mv_par07 := aDadBco[3]                              // Conta
        mv_par08 := aDadBco[4]                              // SubConta
        mv_par09 := Int(Val(aDadBco[6]))                    // Modelo Cnab (EE_CNABRC)
        mv_par10 := 2                                       
        mv_par11 := SE1->E1_FILIAL                          
        mv_par12 := SE1->E1_FILIAL                          
        mv_par13 := 1                                       	
        mv_par14 := 2                                           

        // Chamado 001021 - a FINA150 so monta a leitura dos titulos com modelo 1 ou 2 (mv_par09);
        // com EE_CNABRC vazio ela aborta a thread com "Alias does not exist" (cAliasTrb vazio)
        If mv_par09 <> 1 .And. mv_par09 <> 2
            cMsgLog += "   [ERRO CNAB] Modelo do CNAB (EE_CNABRC) inválido na configuração do banco: '" + AllTrim(aDadBco[6]) + "'" + CRLF
            fLogZ20Err(aBorderos[nCont][1], "modelo do CNAB (EE_CNABRC) vazio ou inválido na configuração do banco - Banco " + AllTrim(aDadBco[1]) + ;
                       " Agência " + AllTrim(aDadBco[2]) + " Conta " + AllTrim(aDadBco[3]) + " Subconta " + AllTrim(aDadBco[4]))
            lRet := .F.
            Loop
        EndIf

        PutMV("MV_LOCENV", cDirDest )                               	

        lAborta 	:= .F.
        nTecla 		:= 1
        cNomeSai    := cDirDest + cArqSaida
        cArqBkp     := ""

        cMsgLog += "   [CNAB] Executando FA150Gera para arquivo: " + cNomeSai + CRLF

        // Chamado 001021 - descarta mensagens anteriores para capturar so as da FA150Gera
        GetAutoGRLog()

        // Executa rotina padrão de geração de CNAB
        FA150Gera("SE1")      

        // Chamado 001021 - mensagem de Help da rotina padrao (ex.: NOARQPAR, NODIR)
        aHlpCnab := GetAutoGRLog()
        For nHlp := 1 To Len(aHlpCnab)
            If !Empty(aHlpCnab[nHlp])
                cErrBor += IIf(Empty(cErrBor), "", " ") + AllTrim(aHlpCnab[nHlp])
            EndIf
        Next nHlp
        If !Empty(cErrBor)
            cMsgLog += "   [CNAB] Mensagem da rotina padrão (FINA150): " + cErrBor + CRLF
        EndIf

        lGerouFis := .F.

        If !ExistDir(cDirDest)
            FWMakeDir(cDirDest)
        EndIf

        If !ExistDir(cDirDest)
            cMsgLog += "   [ERRO CNAB] Pasta de destino não existe e não pôde ser criada: " + cDirDest + CRLF
            cErrBor := "pasta de destino não existe e não pôde ser criada: " + cDirDest + IIf(Empty(cErrBor), "", " | " + cErrBor)
        Else
            If File(cNomeSai)
                oFileRd := FWFileReader():New(cNomeSai)
                If !oFileRd:Open()
                    cMsgLog += "   [ERRO CNAB] Falha ao abrir arquivo CNAB de origem: " + cNomeSai + CRLF
                    cErrBor := "falha ao abrir o arquivo CNAB: " + cNomeSai
                Else
                    cConteudo := oFileRd:FullRead()
                    oFileRd:Close()

                    oFileWr := FWFileWriter():New( cNomeSai, .F. )
                    If !oFileWr:Create()
                        cMsgLog += "   [ERRO CNAB] Falha ao criar arquivo CNAB de destino: " + cNomeSai + CRLF
                        cErrBor := "falha ao criar o arquivo CNAB: " + cNomeSai
                    Else
                        If !oFileWr:Write(cConteudo)
                            cMsgLog += "   [ERRO CNAB] Falha ao gravar conteúdo no arquivo CNAB: " + cNomeSai + CRLF
                            cErrBor := "falha ao gravar o conteúdo do arquivo CNAB: " + cNomeSai
                        Else
                            lGerouFis := .T.
                        EndIf
                        oFileWr:Close()
                    EndIf
                EndIf
            Else
                cMsgLog += "   [ERRO CNAB] O arquivo CNAB não foi gerado pela rotina padrão em: " + cNomeSai + CRLF
                cErrBor := "arquivo CNAB não gerado pela rotina padrão na pasta " + cDirDest + IIf(Empty(cErrBor), "", " | " + cErrBor)
            EndIf
        EndIf
        
        Sleep(1000)     

        // Validação baseada na existência física real do arquivo em disco
        If lGerouFis
            cMsgLog += "   [CNAB] Arquivo gerado com sucesso - " + cNomeSai + " | Borderô - " + aBorderos[nCont][1] + CRLF                       
            aBorderos[nCont][5] := cNomeSai 
            PutMV("MV_LOCENV"," ") 
        
            AtzZ20CNAB(aBorderos[nCont][1], aBorderos[nCont][5])
        Else
            cMsgLog += "   [ERRO CNAB] Falha na validação física do arquivo CNAB para o borderô " + aBorderos[nCont][1] + CRLF
            fLogZ20Err(aBorderos[nCont][1], IIf(Empty(cErrBor), "falha na validação física do arquivo CNAB", cErrBor))    //Chamado 001021
            lRet := .F.
        EndIf

    Next nCont

Return lRet

/* ----------------------------------------------------------------------
Static Function RetDadBco
Obtém os dados do banco na SEE e valida o diretório base conforme o
tipo de execução da carteira na P36 (Automático 'A' vs Manual 'M').
@type   Static Function
@param  cFilialTit, Caractere, Filial do título
@param  cBco, Caractere, Código do banco
@param  cAgenc, Caractere, Agência
@param  cConta, Caractere, Conta
@param  cDvCta, Caractere, Dígito da conta
@param  cSubCta, Caractere, Subconta
@return aRet, Array, Dados do banco [Banco, Agencia, Conta, SubConta, Layout, Modelo, Dir.Remessa]
@author Wanderley M Silva
@since 10/10/2026
---------------------------------------------------------------------- */
Static Function RetDadBco(cFilialTit, cBco, cAgenc, cConta, cDvCta, cSubCta, cCart, cFilOrig)
    Local aRet      := {}
    Local cDirBase  := ""
    Local cPathRet  := ""
    Local cAliasP36 := GetNextAlias()
    Local cQueryP36 := ""
    Local cTpExec   := "A"
    Local cDirP36   := ""   

    cBco    := PadR(cBco, GetSX3Cache("EE_CODIGO", "X3_TAMANHO"))
    cAgenc  := PadR(cAgenc, GetSX3Cache("EE_AGENCIA", "X3_TAMANHO"))
    cConta  := PadR(cConta, GetSX3Cache("EE_CONTA", "X3_TAMANHO"))
    cSubCta := PadR(cSubCta, GetSX3Cache("EE_SUBCTA", "X3_TAMANHO"))

    DbSelectArea("SEE")
    SEE->(DbSetOrder(1)) // EE_FILIAL+EE_CODIGO+EE_AGENCIA+EE_CONTA+EE_SUBCTA

    If SEE->(MsSeek(cFilialTit + cBco + cAgenc + cConta + cSubCta))

        aAdd(aRet, SEE->EE_CODIGO)                 // [01] Banco
        aAdd(aRet, SEE->EE_AGENCIA)                // [02] Agencia
        aAdd(aRet, SEE->EE_CONTA)                  // [03] Conta
        aAdd(aRet, SEE->EE_SUBCTA)                 // [04] SubConta
        aAdd(aRet, AllTrim(SEE->EE_CFGREC))        // [05] Layout Cnab
        aAdd(aRet, SEE->EE_CNABRC)                 // [06] Modelo Cnab (1 ou 2)

        // Consulta o cadastro de carteiras (P36) para verificar tipo de execução e diretório específico
        If !Empty(cCart)
            cQueryP36 := "SELECT P36_TPEXEC, P36_DIRREM "
            cQueryP36 += "  FROM " + RetSqlName("P36") + " "
            cQueryP36 += " WHERE D_E_L_E_T_ = ' ' "
            cQueryP36 += "   AND P36_FILIAL = '" + xFilial("P36",cFilOrig) + "' "
            cQueryP36 += "   AND P36_CARTEI = '" + cCart + "' "
            cQueryP36 += "   AND P36_BANCO  = '" + cBco + "' "
            cQueryP36 += "   AND P36_AGENCI = '" + cAgenc + "' "
            cQueryP36 += "   AND P36_CONTA  = '" + cConta + "' "
            cQueryP36 += "   AND P36_SUBCTA = '" + cSubCta + "' "

            cQueryP36 := ChangeQuery(cQueryP36)
            MPSysOpenQuery(cQueryP36, cAliasP36)

            If (cAliasP36)->(!EoF())
                cTpExec := AllTrim((cAliasP36)->P36_TPEXEC)
                cDirP36 := AllTrim((cAliasP36)->P36_DIRREM)
            EndIf
            (cAliasP36)->(DbCloseArea())
        EndIf

        // Define o diretório base: se for tipo 'M' e P36_DIRREM preenchido, usa P36_DIRREM; senão, usa EE_XDIRREM
        If cTpExec == 'M' .And. !Empty(cDirP36)
            cDirBase := cDirP36
        Else
            cDirBase := AllTrim(SEE->EE_XDIRREM)
        EndIf

        cDirBase += iif(Right(Alltrim(cDirBase), 1) == "/", "", "/") 

        // Garante barra final padronizada
        cPathRet := AllTrim(cDirBase )
        If Right(cPathRet, 1) <> "\" .And. Right(cPathRet, 1) <> "/"
            cPathRet += IIf("\\" $ cPathRet .Or. Left(cPathRet, 2) == "\\", "\", "/")
        EndIf

        aAdd(aRet, cPathRet) // [07] Path de geração do arquivo CNAB

    EndIf  

Return aRet

/* ----------------------------------------------------------------------
Static Function GrvZ20CAOA
Função para gravar registros na tabela Z20 durante geração de borderô
@type  Function
@param cNumBord, Caractere, Número do borderô
@param cPrefixo, Caractere, Prefixo do título
@param cNumero, Caractere, Número do título
@param cParcela, Caractere, Parcela do título
@param cTipo, Caractere, Tipo do título
@param cFormaEnv, Caractere, Forma de envio (L/Y)
@param cXBlqPag, Caractere, Bloqueio de pagamento (S/N)
@return lRet, Lógico, .T. se registro foi gravado com sucesso
@author Fabio Favaretto
@since 04/04/2025
@history 25/09/2026; Wanderley M Silva; Preenchimento dos campos complementares da Z20 e busca via SQL.
---------------------------------------------------------------------- */
Static Function GrvZ20CAOA(cNumBord, cPrefixo, cNumero, cParcela, cTipo, cFormaEnv, cXBlqPag, nRecSE1)
    Local lRet          := .T.
    Local cFormaEnvZ20  := ""
    Local cXBlqPagZ20   := "2" // Default para não bloqueado (2=N)
    Local cStatusZ20    := "2" // MIT044/ID068: Status 2 = Bordero Gerado (registro ja criado com borderao vinculado)
    Local lNovo         := .T.
    Local cLogZ20       := ""
	Local cAliasZ20     := GetNextAlias()
	Local cQuery        := ""
	Local nRecZ20       := 0
	Local lAbriuZ20     := .F.
    Local cInstrZ20     := "" 

    // Formata a forma de envio conforme domínio da Z20 (1=L, 2=Y)
    If cFormaEnv == "L"
        cFormaEnvZ20    := "1" // L = 1 na Z20
    ElseIf cFormaEnv == "Y"
        cFormaEnvZ20    := "2" // Y = 2 na Z20
    ElseIf cFormaEnv == "B"
        cFormaEnvZ20    := "3" // B = 3 na Z20 automático
    ElseIf cFormaEnv == "D"
        cFormaEnvZ20    := "4" // D = 4 na Z20 manual
    Else
        cFormaEnvZ20    := "1" // Default L
    EndIf    
    
    // Verifica o bloqueio de pagamento
    If cXBlqPag == "S"
        cXBlqPagZ20     := "1" // S = 1 na Z20
    Else
        cXBlqPagZ20     := "2" // N = 2 na Z20
    EndIf

	If Select("Z20") == 0
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf

	// Localiza registro existente na Z20 via SQL pelo indice do banco
	cQuery := "SELECT R_E_C_N_O_ AS RECZ20 "
	cQuery += "  FROM " + RetSqlName("Z20") + " Z20 "
	cQuery += " WHERE Z20.D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20.Z20_FILIAL = '" + xFilial("Z20") + "' "
	cQuery += "   AND Z20.Z20_TITULO = '" + cNumero + "' "
	cQuery += "   AND Z20.Z20_PREFIX = '" + cPrefixo + "' "
	cQuery += "   AND Z20.Z20_PARCEL = '" + cParcela + "' "
	cQuery += "   AND Z20.Z20_TIPO   = '" + cTipo + "' "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAliasZ20)

	If (cAliasZ20)->(!Eof())
		nRecZ20 := (cAliasZ20)->RECZ20
		lNovo   := .F.
	EndIf
	(cAliasZ20)->(DbCloseArea())

	If !lNovo
		Z20->(DbGoTo(nRecZ20))
		cLogZ20 := AllTrim(Z20->Z20_LOG) + CRLF + "Atualizado em " + DtoC(Date()) + " " + Time() + " por " + Alltrim(cUserExec) + " - Forma: " + cFormaEnv
	Else
		cLogZ20 := "Bordero "+Alltrim(cNumBord)+" criado em " + DtoC(Date()) + " " + Time() + " por " + Alltrim(cUserExec)
	EndIf

    Do Case
		Case AllTrim(SE1->E1_INSTR1) == "02"
			cInstrZ20 := "02"
		Case AllTrim(SE1->E1_INSTR1) == "12"
			cInstrZ20 := "12"
		Case AllTrim(SE1->E1_INSTR1) == "06"
			cInstrZ20 := "06"
		Otherwise
			cInstrZ20 := "01"
	EndCase

    // ByPass no Padrao que limpa o campo E1_INSTR1 após o Execauto. 06/10/26
    If Empty(SE1->E1_INSTR1)
        SE1->( dbGoTo( nRecSE1 ) )
        RecLock("SE1",.F.)  
            SE1->E1_INSTR1  := cInstrZ20
        SE1->(MsUnlock())
    EndIf

	DbSelectArea("Z20")
    RecLock("Z20"   ,lNovo)
        Z20->Z20_FILIAL  := xFilial("Z20")
        Z20->Z20_TITULO  := cNumero
        Z20->Z20_PARCEL  := cParcela
        Z20->Z20_PREFIX  := cPrefixo
        Z20->Z20_NUMDOC  := SE1->E1_NUM
        Z20->Z20_TIPO    := cTipo
        Z20->Z20_FORENV  := cFormaEnvZ20
        Z20->Z20_STATUS  := cStatusZ20 // MIT044/ID068: 2 = Bordero Gerado
        Z20->Z20_DTGERA  := Date()
        Z20->Z20_HRGERA  := Time()
        Z20->Z20_USUARI  := cUserExec
        Z20->Z20_BORD    := cNumBord
        Z20->Z20_BANCO   := SE1->E1_PORTADO
        Z20->Z20_CARTEI  := SE1->E1_XCONVEN // MIT044/ID068: correcao - campo correto de carteira (antes gravava E1_SITUACA por engano)
        Z20->Z20_BLQPAG  := cXBlqPagZ20
		Z20->Z20_LOG     := cLogZ20
		Z20->Z20_NUMATR  := SE1->E1_XNUMATR
		Z20->Z20_TPCAOA  := SE1->E1_XTPSAP
		Z20->Z20_CLIENT  := SE1->E1_CLIENTE
		Z20->Z20_LOJA    := SE1->E1_LOJA
		Z20->Z20_INSTR1  := cInstrZ20
		Z20->Z20_NUMBCO  := SE1->E1_NUMBCO
		Z20->Z20_IDCNAB  := SE1->E1_IDCNAB
		Z20->Z20_DTBORD  := IIf(!Empty(SE1->E1_DATABOR), SE1->E1_DATABOR, dDataBase)
	Z20->(MsUnlock())

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf


Return lRet
/* ----------------------------------------------------------------------
Static Function AtzZ20CNAB
Função para atualizar registros na Z20 com nome do arquivo CNAB
@type  Function
@param cNumBord, Caractere, Número do borderô
@param cArqCNAB, Caractere, Nome do arquivo CNAB gerado
@return lRet, Lógico, .T. se registros foram atualizados com sucesso
@author Fabio Favaretto
@since 04/04/2025
@history 25/09/2026; Wanderley M Silva; Preenchimento de Z20_XDIRRE, Z20_IDCNAB, Z20_NUMBCO e loop para todos os titulos do bordero.
---------------------------------------------------------------------- */
Static Function AtzZ20CNAB(cNumBord, cArqCNAB, cPrefixo, cNumTit, cParcela, cTipo)
    Local aArea     := GetArea()
    Local cAlias    := GetNextAlias()
    Local cQuery    := ""
    Local lRet      := .T.
	Local cDirRem   := ""
	Local nPosBar   := 0
	Local lAbriuZ20 := .F.

    Default cPrefixo := ""
    Default cNumTit  := ""
    Default cParcela := ""
    Default cTipo    := ""

	// Extrai o diretorio onde o arquivo foi criado
	nPosBar := RAt("/", AllTrim(cArqCNAB))
	If nPosBar == 0
		nPosBar := RAt("\", AllTrim(cArqCNAB))
	EndIf

	If nPosBar > 0
		cDirRem := SubStr(AllTrim(cArqCNAB), 1, nPosBar)
	ElseIf Select("SEE") > 0
		cDirRem := AllTrim(SEE->EE_XDIRREM)
	EndIf

	If Select("Z20") == 0
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf

	cQuery := "SELECT Z20.R_E_C_N_O_ AS RECZ20, "
	cQuery += "       SE1.E1_IDCNAB, SE1.E1_NUMBCO, SE1.E1_DATABOR, "
	cQuery += "       SE1.E1_XNUMATR, SE1.E1_XTPSAP, SE1.E1_CLIENTE, SE1.E1_LOJA "
	cQuery += "  FROM " + RetSqlName("Z20") + " Z20 "
	cQuery += "  LEFT JOIN " + RetSqlName("SE1") + " SE1 "
	cQuery += "    ON SE1.D_E_L_E_T_ = ' ' "
	cQuery += "   AND SE1.E1_FILIAL  = Z20.Z20_FILIAL "
	cQuery += "   AND SE1.E1_PREFIXO = Z20.Z20_PREFIX "
	cQuery += "   AND SE1.E1_NUM     = Z20.Z20_TITULO "
	cQuery += "   AND SE1.E1_PARCELA = Z20.Z20_PARCEL "
	cQuery += "   AND SE1.E1_TIPO    = Z20.Z20_TIPO "
	cQuery += " WHERE Z20.D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20.Z20_FILIAL = '" + xFilial("Z20") + "' "
	cQuery += "   AND Z20.Z20_BORD   = '" + cNumBord + "' "

    // Chamado 000926 - em remessa de ocorrencia (C68GerOcor) atualiza somente
	// o titulo da instrucao, e nao o bordero inteiro.
	If !Empty(cNumTit)
		cQuery += "   AND Z20.Z20_PREFIX = '" + cPrefixo + "' "
		cQuery += "   AND Z20.Z20_TITULO = '" + cNumTit  + "' "
		cQuery += "   AND Z20.Z20_PARCEL = '" + cParcela + "' "
		cQuery += "   AND Z20.Z20_TIPO   = '" + cTipo    + "' "
	EndIf

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAlias)

	While (cAlias)->(!EoF())

		Z20->(DbGoTo((cAlias)->RECZ20))

		If Z20->(!EoF())
			RecLock("Z20", .F.)
				Z20->Z20_STATUS := "3"
				Z20->Z20_ARQCNA := SubStr(AllTrim(cArqCNAB), 1, GetSX3Cache("Z20_ARQCNA", "X3_TAMANHO"))
				Z20->Z20_XDIRRE := SubStr(cDirRem, 1, GetSX3Cache("Z20_XDIRRE", "X3_TAMANHO"))
                Z20->Z20_DTGERA := Date()
				Z20->Z20_HRGERA := Time()
				Z20->Z20_USUARI  := cUserExec
				If !Empty((cAlias)->E1_IDCNAB)
					Z20->Z20_IDCNAB := (cAlias)->E1_IDCNAB
				EndIf
				If !Empty((cAlias)->E1_NUMBCO)
					Z20->Z20_NUMBCO := (cAlias)->E1_NUMBCO
				EndIf
				If Empty(Z20->Z20_DTBORD)
					Z20->Z20_DTBORD := IIf(!Empty((cAlias)->E1_DATABOR), StoD((cAlias)->E1_DATABOR), dDataBase)
				EndIf
				If Empty(Z20->Z20_NUMATR) .And. !Empty((cAlias)->E1_XNUMATR)
					Z20->Z20_NUMATR := (cAlias)->E1_XNUMATR
				EndIf
				If Empty(Z20->Z20_TPCAOA) .And. !Empty((cAlias)->E1_XTPSAP)
					Z20->Z20_TPCAOA := (cAlias)->E1_XTPSAP
				EndIf
				If Empty(Z20->Z20_CLIENT) .And. !Empty((cAlias)->E1_CLIENTE)
					Z20->Z20_CLIENT := (cAlias)->E1_CLIENTE
					Z20->Z20_LOJA   := (cAlias)->E1_LOJA
				EndIf

                Z20->Z20_LOG := AllTrim(Z20->Z20_LOG) + CRLF + ;
					IIf(Empty(cNumTit), "CNAB gerado", "CNAB de ocorrência " + Alltrim(Z20->Z20_INSTR1) + " gerado") + ;
					" em " + DtoC(Date()) + " " + Time() + " por " + Alltrim(cUserExec)

			Z20->(MsUnlock())
		EndIf

		(cAlias)->(DbSkip())
	EndDo

	(cAlias)->(DbCloseArea())

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

	RestArea(aArea)
Return lRet
/* ----------------------------------------------------------------------
User Function CAO68GB
Função para gerar borderô manualmente
@type  Function
@author Fabio Favaretto
@since 04/04/2025
---------------------------------------------------------------------- */
User Function CAO68GB()
    Local aBorderos    := {}
    Local aBcos        := {}
    Local cFilAnt      := xFilial("SE1")
    Local lContingencia:= .F.

    // MIT044/ID213 - correcao (20/08/2026): a lista de carteiras manuais
    // estava fixa no codigo ("Y|D|"), nao consultava a P36 (Complemento
    // de Carteira). Isso causava 2 problemas reais: carteiras marcadas
    // como Automatico na P36 (ex: Y) podiam ser reprocessadas manualmente
    // por engano, e carteiras marcadas como Manual (ex: B) nunca eram
    // processadas por aqui, pois nao estavam na lista fixa. Agora monta
    // dinamicamente a partir do cadastro, respeitando o principio da MIT
    // de nao exigir alteracao de codigo para novas carteiras.
    // MIT044/ID213 (20/08/2026) - conforme orientacao do Eder: todo processo
    // automatico deve ter uma contingencia manual. Por padrao, o Gerar
    // Bordero manual processa somente as carteiras Manuais (P36_TPEXEC='M').
    // Se o usuario confirmar, tambem inclui as carteiras Automaticas
    // (P36_TPEXEC='A') nesta execucao - uso pensado para quando o job da
    // CFG010 (J0121301) estiver indisponivel ou tiver falhado.
    lContingencia   := MsgYesNo("Deseja incluir também as carteiras AUTOMÁTICAS nesta execução manual?" + CRLF + ;
        "Use esta opção apenas em contingência (ex: job da CFG010 fora do ar)." + CRLF + ;
        "Se responder NÃO, somente as carteiras manuais serão processadas.", "CAOA68 - Gerar Borderô")

    cTipTit         := fMontaTipManual(lContingencia)
    lJob            := .F.

    If Empty(cTipTit)
        MsgAlert("Nenhuma carteira ativa encontrada para o critério selecionado (" + IIf(lContingencia,"Manual + Automática","somente Manual") + ")." + CRLF + ;
            "Verifique o cadastro de carteiras (P36) antes de gerar borderô manualmente.", "CAOA68")
        Return
    EndIf

    If MsgYesNo("Deseja gerar borderôs e CNABs agora? (carteiras: " + StrTran(cTipTit, "|", " ") + ")" + IIf(lContingencia, CRLF+"ATENÇÃO: execução de CONTINGÊNCIA incluindo carteiras automáticas.", ""))

        aBorderos := GeratrbCAOA(@aBcos, cFilAnt)
        
        If !Empty(aBorderos)
            GeraCNABsCAOA(aBorderos, aBcos, cFilAnt)
            MsgInfo("Processamento concluído! Borderôs gerados: " + cValToChar(Len(aBorderos)), "Sucesso")
        Else
            MsgInfo("Nenhum título encontrado para processamento", "Aviso")
        EndIf

    EndIf

Return

/* ----------------------------------------------------------------------
Static Function fSelCart
Chamado 001021 - tela do Executar JOB manual: carteiras ativas da P36 por
filial, com a quantidade e o valor (saldo) dos titulos elegiveis para
bordero (mesmo filtro da fPopula, pela fWhrElg). Substitui a digitacao das
carteiras separadas por |. Os filtros de filial e tipo de execucao so mudam
o que aparece; o que vale para a execucao e o que estiver marcado.
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@param  aSelCar, Array, retorno por referencia: {filial, carteira} marcadas
@return Logical, .T. = executar o job
---------------------------------------------------------------------- */
Static Function fSelCart(aSelCar)
    Local oDlgCar
    Local oPnlCar
    Local oColumn
    Local oFntTit := TFont():New("Arial", , -12, , .T.)
    Local oFntVal := TFont():New("Arial", , -16, , .T.)
    Local nClrVal := RGB(0, 51, 153)
    Local aTipOpc := {"Todos", "Automático", "Manual"}
    Local aCols   := {{"Filial / Unidade", 3, 22, "C", ""}, {"Cart.", 4, 4, "C", ""}, {"Descrição", 5, 18, "C", ""}, ;
                      {"Tipo Exec.", 7, 9, "C", ""}, {"Freq.", 8, 7, "C", ""}, {"Banco/Ag./Conta/Sub.", 9, 22, "C", ""}, ;
                      {"Qtd.", 10, 6, "N", "@E 999,999"}, {"Valor Total (R$)", 11, 14, "N", "@E 999,999,999,999.99"}}
    Local lExec   := .F.
    Local nX      := 0

    Private aCarTod := {}
    Private aCarVis := {}
    Private aCarFOp := {"Todas"}
    Private aCarSay := {}
    Private cCarFil := "Todas"
    Private cCarTip := "Todos"
    Private oBrwCar

    aSelCar := {}
    MsAguarde({|| fCarCarga()}, "Executar JOB", "Apurando os títulos elegíveis por filial e carteira...")
    fCarFiltra(.F.)

    DEFINE MSDIALOG oDlgCar FROM 000,000 TO 540,920 TITLE "Executar JOB - Controle de Títulos no Banco" PIXEL
        TSay():New(007, 005, {|| "Filial / Unidade"}, oDlgCar,,,,,,.T.,,,050,08)
        TComboBox():New(005, 055, {|u| IIf(PCount() > 0, cCarFil := u, cCarFil)}, aCarFOp, 150, 012, oDlgCar,, {|| fCarFiltra(.T.)},,,, .T.)
        TSay():New(007, 215, {|| "Tipo de execução"}, oDlgCar,,,,,,.T.,,,055,08)
        TComboBox():New(005, 270, {|u| IIf(PCount() > 0, cCarTip := u, cCarTip)}, aTipOpc, 080, 012, oDlgCar,, {|| fCarFiltra(.T.)},,,, .T.)
        TButton():New(005, 400, "Atualizar", oDlgCar, {|| MsAguarde({|| fCarCarga()}, "Executar JOB", "Apurando os títulos elegíveis..."), fCarFiltra(.T.)}, 55, 12,,,.F.,.T.,.F.,,.F.,,,.F.)

        oPnlCar := TPanel():New(022, 005, "", oDlgCar, , , , , , 450, 140, .F., .F.)
        oBrwCar := FWBrowse():New(oPnlCar)
        oBrwCar:DisableFilter()
        oBrwCar:DisableConfig()
        oBrwCar:DisableReport()
        oBrwCar:DisableSeek()
        oBrwCar:DisableSaveConfig()
        oBrwCar:SetDataArrayoBrowse()
        oBrwCar:SetArray(aCarVis)
        oBrwCar:AddMarkColumns({|| IIf(fCarMarc(), "LBOK", "LBNO")}, {|| fCarTroca()}, {|| fCarMarcaV(!fCarTodV())})
        For nX := 1 To Len(aCols)
            oColumn := FWBrwColumn():New()
            oColumn:SetTitle(aCols[nX][1])
            oColumn:SetType(aCols[nX][4])
            oColumn:SetSize(aCols[nX][3])
            oColumn:SetDecimal(IIf(aCols[nX][2] == 11, 2, 0))
            oColumn:SetPicture(aCols[nX][5])
            oColumn:SetData(fCarBlk(aCols[nX][2]))
            oBrwCar:SetColumns({oColumn})
        Next nX
        If ValType(oBrwCar:aColumns) == "A" .And. Len(oBrwCar:aColumns) > 0
            oBrwCar:aColumns[1]:SetTitle("Sel.")
        EndIf
        oBrwCar:SetChange({|| fCarSayRef()})
        oBrwCar:Activate()

        TButton():New(166, 005, "Marcar todas", oDlgCar, {|| fCarMarcaV(.T.)}, 55, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
        TButton():New(166, 065, "Desmarcar todas", oDlgCar, {|| fCarMarcaV(.F.)}, 60, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
        AAdd(aCarSay, TSay():New(168, 255, {|| fCarTxt(1)}, oDlgCar,,,, .T.,, .T.,,, 200, 08))

        TSay():New(184, 005, {|| "Dados bancários"}, oDlgCar,, oFntTit,,,, .T.,,, 100, 10)
        AAdd(aCarSay, TSay():New(195, 005, {|| fCarTxt(2)}, oDlgCar,,,,,, .T.,,, 450, 08))

        TSay():New(209, 005, {|| "Resumo da seleção"}, oDlgCar,, oFntTit,,,, .T.,,, 100, 10)
        TSay():New(220, 005, {|| "Configurações"}, oDlgCar,,,,,, .T.,,, 100, 08)
        TSay():New(220, 120, {|| "Unidades"}, oDlgCar,,,,,, .T.,,, 100, 08)
        TSay():New(220, 235, {|| "Qtd. títulos"}, oDlgCar,,,,,, .T.,,, 100, 08)
        TSay():New(220, 345, {|| "Valor selecionado"}, oDlgCar,,,,,, .T.,,, 110, 08)
        AAdd(aCarSay, TSay():New(229, 005, {|| cValToChar(fCarRes()[1])}, oDlgCar,, oFntVal,,,, .T.,,, 100, 12))
        AAdd(aCarSay, TSay():New(229, 120, {|| cValToChar(fCarRes()[2])}, oDlgCar,, oFntVal,,,, .T.,,, 100, 12))
        AAdd(aCarSay, TSay():New(229, 235, {|| AllTrim(Transform(fCarRes()[3], "@E 999,999,999"))}, oDlgCar,, oFntVal,,,, .T., nClrVal,, 100, 12))
        AAdd(aCarSay, TSay():New(229, 345, {|| "R$ " + AllTrim(Transform(fCarRes()[4], "@E 999,999,999,999.99"))}, oDlgCar,, oFntVal,,,, .T., nClrVal,, 110, 12))

        AAdd(aCarSay, TSay():New(251, 005, {|| fCarTxt(3)}, oDlgCar,,,,,, .T.,,, 300, 08))
        TButton():New(248, 340, "Executar JOB", oDlgCar, {|| IIf(fCarOk(), (lExec := .T., oDlgCar:End()), Nil)}, 55, 14,,,.F.,.T.,.F.,,.F.,,,.F.)
        TButton():New(248, 400, "Cancelar", oDlgCar, {|| oDlgCar:End()}, 55, 14,,,.F.,.T.,.F.,,.F.,,,.F.)
    ACTIVATE MSDIALOG oDlgCar CENTERED

    If lExec
        For nX := 1 To Len(aCarTod)
            If aCarTod[nX][1]
                AAdd(aSelCar, {aCarTod[nX][2], aCarTod[nX][4]})
            EndIf
        Next nX
    EndIf

Return lExec

/* ----------------------------------------------------------------------
Static Function fCarCarga
Chamado 001021 - linhas da tela do Executar JOB: para cada filial (LoadFils),
todas as carteiras ativas da P36, com quantidade e saldo elegiveis (zero sem titulo).
Mantem as marcacoes ja feitas (filial + carteira) no Atualizar.
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Nil
---------------------------------------------------------------------- */
Static Function fCarCarga()
    Local aFils   := LoadFils()
    Local aMarc   := {}
    Local aP36    := {}
    Local aQtd    := {}
    Local cFilBkp := cFilAnt
    Local cChvP36 := ""
    Local cDesFil := ""
    Local nPos    := 0
    Local nX      := 0
    Local nY      := 0

    AEval(aCarTod, {|x| IIf(x[1], AAdd(aMarc, x[2] + "|" + x[4]), Nil)})
    aCarTod := {}
    ASize(aCarFOp, 1)

    For nX := 1 To Len(aFils)
        cFilAnt := aFils[nX]
        // P36 lida uma vez por filial da P36 (compartilhada = uma leitura so)
        If !(cChvP36 == xFilial("P36") + "#")
            cChvP36 := xFilial("P36") + "#"
            aP36    := fCarP36()
        EndIf
        If Empty(aP36)
            Loop
        EndIf
        aQtd    := fCarQtd()
        cDesFil := AllTrim(cFilAnt) + " - " + AllTrim(FWFilialName(cEmpAnt, cFilAnt))
        // Todas as carteiras ativas da P36 da filial; sem titulo elegivel ficam com quantidade e valor zerados
        For nY := 1 To Len(aP36)
            nPos := AScan(aQtd, {|x| x[1] == aP36[nY][1]})
            AAdd(aCarTod, {AScan(aMarc, {|x| x == cFilAnt + "|" + aP36[nY][1]}) > 0, cFilAnt, cDesFil, aP36[nY][1], ;
                           aP36[nY][2], aP36[nY][3], IIf(aP36[nY][3] == "M", "Manual", "Automático"), ;
                           aP36[nY][4], aP36[nY][5], IIf(nPos > 0, aQtd[nPos][2], 0), IIf(nPos > 0, aQtd[nPos][3], 0)})
        Next nY
        If !Empty(aP36) .And. AScan(aCarFOp, {|x| x == cDesFil}) == 0
            AAdd(aCarFOp, cDesFil)
        EndIf
    Next nX

    cFilAnt := cFilBkp

Return Nil

/* ----------------------------------------------------------------------
Static Function fCarP36
Chamado 001021 - carteiras ativas da P36 da filial corrente, uma linha por
carteira: descricao (SX5 PZ), tipo de execucao, frequencia e as contas cadastradas.
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Array, {carteira, descricao, tipo (A/M), frequencia, contas}
---------------------------------------------------------------------- */
Static Function fCarP36()
    Local aRet   := {}
    Local cAlias := GetNextAlias()
    Local cQuery := ""
    Local cCart  := ""
    Local cConta := ""
    Local nPos   := 0

    // P36_DESCRI e virtual (SX5 tabela PZ pela carteira): mesma leitura do CAO68POC
    cQuery := "SELECT P36_CARTEI, NVL(X5.X5_DESCRI, ' ') P36_DESCRI, P36_TPEXEC, P36_PERIOD, P36_PERQTD, P36_BANCO, P36_AGENCI, P36_CONTA, P36_SUBCTA "
    cQuery += "  FROM " + RetSqlName("P36") + " P36 "
    cQuery += "  LEFT JOIN " + RetSqlName("SX5") + " X5 "
    cQuery += "    ON X5.X5_FILIAL = '" + xFilial("SX5") + "' AND X5.X5_TABELA = 'PZ' "
    cQuery += "   AND X5.X5_CHAVE = P36.P36_CARTEI AND X5.D_E_L_E_T_ = ' ' "
    cQuery += " WHERE P36.D_E_L_E_T_ = ' ' "
    cQuery += "   AND P36.P36_FILIAL = '" + xFilial("P36") + "' "
    cQuery += "   AND P36.P36_ATIVO  = 'S' "
    cQuery += " ORDER BY P36_CARTEI, P36_BANCO, P36_AGENCI, P36_CONTA, P36_SUBCTA "
    MPSysOpenQuery(ChangeQuery(cQuery), cAlias)

    While (cAlias)->(!Eof())
        cCart  := AllTrim((cAlias)->P36_CARTEI)
        cConta := AllTrim((cAlias)->P36_BANCO) + "/" + AllTrim((cAlias)->P36_AGENCI) + "/" + AllTrim((cAlias)->P36_CONTA) + "/" + AllTrim((cAlias)->P36_SUBCTA)
        nPos   := AScan(aRet, {|x| x[1] == cCart})
        If nPos == 0
            AAdd(aRet, {cCart, AllTrim((cAlias)->P36_DESCRI), AllTrim((cAlias)->P36_TPEXEC), ;
                        fCarFreq((cAlias)->P36_PERIOD, (cAlias)->P36_PERQTD), cConta})
        Else
            aRet[nPos][5] += " | " + cConta
        EndIf
        (cAlias)->(DbSkip())
    EndDo
    (cAlias)->(DbCloseArea())

Return aRet

/* ----------------------------------------------------------------------
Static Function fCarFreq
Chamado 001021 - frequencia da P36 em texto (P36_PERQTD + P36_PERIOD).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@param  cPer, Character, P36_PERIOD (M minutos, H horas, D dias)
@param  nQtd, Numeric  , P36_PERQTD
@return Character, ex.: "5 min"
---------------------------------------------------------------------- */
Static Function fCarFreq(cPer, nQtd)
    Local cRet := ""

    nQtd := Val(cValToChar(nQtd))
    If nQtd > 0
        cRet := cValToChar(nQtd) + IIf(cPer == "H", " h", IIf(cPer == "D", " dia(s)", " min"))
    EndIf

Return cRet

/* ----------------------------------------------------------------------
Static Function fCarQtd
Chamado 001021 - quantidade e saldo dos titulos elegiveis para bordero da
filial corrente por carteira ativa da P36 (mesmo filtro da fPopula).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Array, {carteira, quantidade, saldo}
---------------------------------------------------------------------- */
Static Function fCarQtd()
    Local aRet   := {}
    Local cAlias := GetNextAlias()
    Local cQuery := ""

    cQuery := "SELECT E1_XCONVEN CARTEI, COUNT(*) QTD, SUM(E1_SALDO) SALDO "
    cQuery += "  FROM " + RetSqlName("SE1") + " SE1 "
    cQuery += fWhrElg()
    cQuery += "   AND E1_XCONVEN IN ( SELECT P36_CARTEI FROM " + RetSqlName("P36") + " P36 " + ;
              "                        WHERE P36.D_E_L_E_T_ = ' ' " + ;
              "                          AND P36.P36_FILIAL = '" + xFilial("P36") + "' " + ;
              "                          AND P36.P36_ATIVO  = 'S' ) "
    cQuery += " GROUP BY E1_XCONVEN "
    MPSysOpenQuery(ChangeQuery(cQuery), cAlias)

    While (cAlias)->(!Eof())
        AAdd(aRet, {AllTrim((cAlias)->CARTEI), Val(cValToChar((cAlias)->QTD)), Val(cValToChar((cAlias)->SALDO))})
        (cAlias)->(DbSkip())
    EndDo
    (cAlias)->(DbCloseArea())

Return aRet

/* ----------------------------------------------------------------------
Static Function fCarFiltra
Chamado 001021 - linhas visiveis pelos filtros Filial / Unidade e Tipo de
execucao (as marcacoes ficam nas linhas, filtradas ou nao).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@param  lRef, Logical, .T. = atualiza a grid e os totais
@return Nil
---------------------------------------------------------------------- */
Static Function fCarFiltra(lRef)
    Local nX := 0

    aCarVis := {}
    For nX := 1 To Len(aCarTod)
        If (cCarFil == "Todas" .Or. aCarTod[nX][3] == cCarFil) .And. (cCarTip == "Todos" .Or. aCarTod[nX][7] == cCarTip)
            AAdd(aCarVis, aCarTod[nX])
        EndIf
    Next nX

    If lRef
        oBrwCar:SetArray(aCarVis)
        oBrwCar:Refresh(.T.)
        fCarSayRef()
    EndIf

Return Nil

/* ----------------------------------------------------------------------
Static Function fCarBlk
Chamado 001021 - bloco de dados da coluna da grid do Executar JOB.
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@param  nPos, Numeric, posicao na linha
@return Block, bloco da coluna
---------------------------------------------------------------------- */
Static Function fCarBlk(nPos)
Return {|| fCarCel(nPos)}

/* ----------------------------------------------------------------------
Static Function fCarCel
Chamado 001021 - valor da celula da grid do Executar JOB (grid vazia protegida).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@param  nPos, Numeric, posicao na linha
@return Undefined, valor da celula
---------------------------------------------------------------------- */
Static Function fCarCel(nPos)
    Local nAt := oBrwCar:nAt

    If nAt < 1 .Or. nAt > Len(aCarVis)
        Return IIf(nPos >= 10, 0, "")
    EndIf

Return aCarVis[nAt][nPos]

/* ----------------------------------------------------------------------
Static Function fCarMarc
Chamado 001021 - linha em foco marcada (grid do Executar JOB).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Logical, .T. = marcada
---------------------------------------------------------------------- */
Static Function fCarMarc()
    Local nAt := IIf(Type("oBrwCar") == "O", oBrwCar:nAt, 0)

    If nAt < 1 .Or. nAt > Len(aCarVis)
        Return .F.
    EndIf

Return aCarVis[nAt][1]

/* ----------------------------------------------------------------------
Static Function fCarTroca
Chamado 001021 - marca/desmarca a linha em foco (grid do Executar JOB).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Nil
---------------------------------------------------------------------- */
Static Function fCarTroca()
    Local nAt := oBrwCar:nAt

    If nAt >= 1 .And. nAt <= Len(aCarVis)
        aCarVis[nAt][1] := !aCarVis[nAt][1]
        oBrwCar:Refresh()
        fCarSayRef()
    EndIf

Return Nil

/* ----------------------------------------------------------------------
Static Function fCarMarcaV
Chamado 001021 - marca ou desmarca as linhas visiveis (botoes Marcar todas /
Desmarcar todas e duplo clique no cabecalho Sel.).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@param  lMarca, Logical, .T. = marcar
@return Nil
---------------------------------------------------------------------- */
Static Function fCarMarcaV(lMarca)
    Local nX := 0

    For nX := 1 To Len(aCarVis)
        aCarVis[nX][1] := lMarca
    Next nX
    oBrwCar:Refresh()
    fCarSayRef()

Return Nil

/* ----------------------------------------------------------------------
Static Function fCarTodV
Chamado 001021 - todas as linhas visiveis estao marcadas?
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Logical, .T. = todas marcadas (e ha linhas)
---------------------------------------------------------------------- */
Static Function fCarTodV()
    Local nX := 0

    For nX := 1 To Len(aCarVis)
        If !aCarVis[nX][1]
            Return .F.
        EndIf
    Next nX

Return Len(aCarVis) > 0

/* ----------------------------------------------------------------------
Static Function fCarRes
Chamado 001021 - resumo das linhas marcadas (filtradas ou nao).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Array, {configuracoes, unidades, titulos, valor, manuais, automaticas}
---------------------------------------------------------------------- */
Static Function fCarRes()
    Local aRet := {0, 0, 0, 0, 0, 0}
    Local aFil := {}
    Local nX   := 0

    For nX := 1 To Len(aCarTod)
        If aCarTod[nX][1]
            aRet[1]++
            aRet[3] += aCarTod[nX][10]
            aRet[4] += aCarTod[nX][11]
            If aCarTod[nX][6] == "M"
                aRet[5]++
            Else
                aRet[6]++
            EndIf
            If AScan(aFil, {|x| x == aCarTod[nX][2]}) == 0
                AAdd(aFil, aCarTod[nX][2])
            EndIf
        EndIf
    Next nX
    aRet[2] := Len(aFil)

Return aRet

/* ----------------------------------------------------------------------
Static Function fCarTxt
Chamado 001021 - textos da tela do Executar JOB.
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@param  nTxt, Numeric, 1 = marcadas, 2 = dados bancarios da linha em foco, 3 = manual/automatico
@return Character, texto
---------------------------------------------------------------------- */
Static Function fCarTxt(nTxt)
    Local aRes := fCarRes()
    Local nAt  := IIf(Type("oBrwCar") == "O", oBrwCar:nAt, 0)
    Local cRet := ""

    Do Case
        Case nTxt == 1
            cRet := cValToChar(aRes[1]) + " de " + cValToChar(Len(aCarTod)) + " selecionados"
        Case nTxt == 2
            If nAt < 1 .Or. nAt > Len(aCarVis)
                cRet := IIf(Empty(aCarTod), "Nenhuma carteira ativa na P36 para as filiais do usuário.", "Posicione uma linha para ver os dados bancários.")
            Else
                cRet := "Carteira " + aCarVis[nAt][4] + " - Banco/Agência/Conta/Subconta: " + aCarVis[nAt][9]
            EndIf
        Otherwise
            cRet := "Manual: " + cValToChar(aRes[5]) + " | Automático: " + cValToChar(aRes[6])
    EndCase

Return cRet

/* ----------------------------------------------------------------------
Static Function fCarSayRef
Chamado 001021 - atualiza os textos e totais da tela do Executar JOB.
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Nil
---------------------------------------------------------------------- */
Static Function fCarSayRef()

    AEval(aCarSay, {|x| x:Refresh()})

Return Nil

/* ----------------------------------------------------------------------
Static Function fCarOk
Chamado 001021 - confirma o Executar JOB com as carteiras marcadas.
Sem marcacao, o job roda so cancelamentos, prorrogacoes, exclusoes e CNAB
de bordero sem arquivo (nenhum bordero novo).
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@return Logical, .T. = confirmado
---------------------------------------------------------------------- */
Static Function fCarOk()
    Local aRes := fCarRes()

    If aRes[1] == 0
        Return MsgYesNo("Nenhuma carteira marcada: nenhum borderô novo será gerado." + CRLF + ;
            "O JOB executará somente cancelamentos, prorrogações, exclusões e CNAB de borderô sem arquivo. Continuar?", "CAOA68 - Executar JOB")
    EndIf

Return MsgYesNo("Executar o JOB para " + cValToChar(aRes[1]) + " configuração(ões) em " + cValToChar(aRes[2]) + " unidade(s)?" + CRLF + ;
    "Títulos elegíveis: " + cValToChar(aRes[3]) + " - R$ " + AllTrim(Transform(aRes[4], "@E 999,999,999,999.99")), "CAOA68 - Executar JOB")

/* ----------------------------------------------------------------------
Static Function fTipFil
Chamado 001021 - carteiras marcadas na tela do Executar JOB para a filial,
no formato da cTipTit ("B|D|").
@type   Static Function
@author Wanderley M Silva
@since  07/12/2026
@param  aSelCar, Array    , {filial, carteira} marcadas
@param  cFil   , Character, filial em processamento
@return Character, carteiras separadas por | (vazio = nenhuma)
---------------------------------------------------------------------- */
Static Function fTipFil(aSelCar, cFil)
    Local cRet := ""
    Local nX   := 0

    For nX := 1 To Len(aSelCar)
        If AllTrim(aSelCar[nX][1]) == AllTrim(cFil)
            cRet += aSelCar[nX][2] + "|"
        EndIf
    Next nX

Return cRet

/* ----------------------------------------------------------------------
Static Function fMontaTipManual
Monta a lista de carteiras (formato "X|Y|") aptas para a execucao manual
do Gerar Bordero (CAO68GB), substituindo a lista antes fixa no codigo.
Se lContingencia = .F. (padrao): retorna somente carteiras Manuais
(P36_TPEXEC='M'). Se lContingencia = .T.: retorna Manuais + Automaticas
(P36_TPEXEC IN ('M','A')), para uso como contingencia quando o job da
CFG010 (J0121301) nao puder rodar.
@type   Static Function
@author Wanderley M Silva
@since  20/08/2026
---------------------------------------------------------------------- */
Static Function fMontaTipManual(lContingencia)
    Local cAlias      := GetNextAlias()
    Local cRet        := ""
    Local cFiltroExec := IIf(lContingencia, "'M','A'", "'M'")
    Local cQuery      := ""

    cQuery := "SELECT DISTINCT P36_CARTEI FROM " + RetSqlName("P36") + " P36 " + ;
              " WHERE P36.D_E_L_E_T_ = ' ' " + ;
              "   AND P36_ATIVO  = 'S' " + ;
              "   AND P36_TPEXEC IN (" + cFiltroExec + ") "

    cQuery := ChangeQuery(cQuery)

    MPSysOpenQuery(cQuery, cAlias)

    (cAlias)->(DbGoTop())

    While (cAlias)->(!Eof())
        cRet += AllTrim((cAlias)->P36_CARTEI) + "|"
        (cAlias)->(DbSkip())
    EndDo

    (cAlias)->(DbCloseArea())

Return cRet

/* ----------------------------------------------------------------------
User Function CAO68TS
Função para testar configurações do sistema
@type  Function
@author Fabio Favaretto
@since 04/04/2025
---------------------------------------------------------------------- */
User Function CAO68TS()
    Local cMsg       := ""
    Local cParam     := ""
    Local cNaoExist  := GetMark()+GetMark()+GetMark()
    Local nCont      := 0
    Local aBancos    := {"001", "237", "341", "756"} // Bancos comuns
    
    cMsg := "=== TESTE DE CONFIGURAÇÕES CAOA68 ===" + CRLF + CRLF
    
    // Testa parâmetros dos bancos
    cMsg += "1. PARÂMETROS BANCÁRIOS:" + CRLF
    For nCont := 1 To Len(aBancos)
        cParam := "MV_XCNB" + aBancos[nCont]
        If GetNewPar(cParam, cNaoExist) <> cNaoExist
            cMsg += "   ? " + cParam + " = " + GetNewPar(cParam, cNaoExist) + CRLF
        Else
            cMsg += "   ? " + cParam + " = NÃO CONFIGURADO" + CRLF
        EndIf
    Next nCont
    
    cMsg += CRLF + "2. PARÂMETROS DO SISTEMA:" + CRLF
    cMsg += "   MV_NUMBORR = " + IIf(Empty(GetMV("MV_NUMBORR")), "NÃO CONFIGURADO", GetMV("MV_NUMBORR")) + CRLF
    cMsg += "   MV_LOCENV = " + IIf(Empty(GetMV("MV_LOCENV")), "NÃO CONFIGURADO", GetMV("MV_LOCENV")) + CRLF
    
    cMsg += CRLF + "3. TABELAS:" + CRLF
    cMsg += "   SE1 (Títulos) = " + IIf(SE1->(dbInfo(DBI_FILE_NAME)) == "", "ERRO", "OK") + CRLF
    cMsg += "   SEA (Borderôs) = " + IIf(SEA->(dbInfo(DBI_FILE_NAME)) == "", "ERRO", "OK") + CRLF
    cMsg += "   SEE (Bancos) = " + IIf(SEE->(dbInfo(DBI_FILE_NAME)) == "", "ERRO", "OK") + CRLF
    cMsg += "   Z20 (Controle) = " + IIf(Z20->(dbInfo(DBI_FILE_NAME)) == "", "ERRO", "OK") + CRLF
    
    cMsg += CRLF + "4. TÍTULOS DISPONÍVEIS:" + CRLF
    cMsg += "   Total em SE1: " + cValToChar(SE1->(RecCount())) + CRLF
    cMsg += "   Com saldo > 0: " + cValToChar(SE1->(dbEval({||IIF(SE1->E1_SALDO > 0, nCont++, Nil)}, {||nCont := 0}))) + CRLF
    
    MsgInfo(cMsg, "Teste de Configurações")
Return
/* ----------------------------------------------------------------------
Static Function fProcProrDealer
MIT044/GAP019 (ID213) - espelha fProcCancDealer, mas para pedido de
prorrogacao (Alteracao de Vencimento) vindo do Dealernet, sinalizado
pela rotina de inbound do Dealer (fora deste escopo) via
E1_INSTR1='06' + Z20_STATUS='7'.

Fluxo completo (orientacao Eder Celestino, 18/09/2026):
1. Dealer manda prorrogacao -> rotina de inbound grava E1_INSTR1='06'
   e Z20_STATUS='7' (aguardando processamento).
2. ESTA FUNCAO detecta esse estado e chama U_C68GERIN com ocorrencia
   '06', que gera a FI2 (Alteracao de Vencimento) e muda Z20_STATUS
   para '5'-Ocorrencia - mesmo tratamento dado ao cancelamento.

Diferenca chave em relacao ao cancelamento (confirmado com o analista
funcional): o titulo de prorrogacao NAO sai do bordero em nenhum
momento deste fluxo - so recebe uma nova instrucao bancaria. O
C68GERIN ja nao mexe em Z20_BORD, entao nenhum ajuste adicional foi
necessario alem de passar a ocorrencia correta.

Roda uma vez por filial, dentro do job (U_CAO68JB/J0121301), junto da
geracao normal de bordero - nunca em rotina de menu/interativa.
@param cFilProc  Filial sendo processada nesta passada do job
@type   Static Function
@author Wanderley M Silva
@since  18/09/2026
---------------------------------------------------------------------- */
Static Function fProcProrDealer(cFilProc)
	Local cAliasPror := GetNextAlias()
	Local cQueryPror := ""
	Local nRecSE1    := 0
	Local cBordAtual := ""
	Local lAbriuSE1  := .F.
	Local lAbriuZ20  := .F.
	Local lRetGerIn  := .F.
	Local nAchados   := 0
	Local nQtdSucesso:= 0
    Local cDtFI2     := ''

	If Select("SE1") == 0
		ChkFile("SE1")
		lAbriuSE1 := .T.
	EndIf

    SE1->(DbSetOrder(1)) 

    If Select("Z20") == 0
        ChkFile("Z20")
        lAbriuZ20 := .T.
    EndIf
    Z20->(DbSetOrder(1)) 

	cQueryPror := "SELECT SE1.R_E_C_N_O_ RECSE1, Z20.Z20_BORD BORD "
	cQueryPror += "  FROM " + RetSqlName("SE1") + " SE1 "
	cQueryPror += "  INNER JOIN " + RetSqlName("Z20") + " Z20 "
	cQueryPror += "    ON  Z20.Z20_FILIAL = SE1.E1_FILIAL "
	cQueryPror += "    AND Z20.Z20_PREFIX = SE1.E1_PREFIXO "
	cQueryPror += "    AND Z20.Z20_TITULO = SE1.E1_NUM "
	cQueryPror += "    AND Z20.Z20_PARCEL = SE1.E1_PARCELA "
    cQueryPror += "    AND Z20.Z20_TIPO   = SE1.E1_TIPO "    
	cQueryPror += "    AND Z20.D_E_L_E_T_ = ' ' "
	cQueryPror += " WHERE SE1.D_E_L_E_T_ = ' ' "
	cQueryPror += "   AND SE1.E1_FILIAL  = '" + xFilial("SE1") + "' "
    cQueryPror += "   AND SE1.E1_FILORIG = '" + cFilProc + "' " 
	cQueryPror += "   AND SE1.E1_INSTR1  = '06' "
	cQueryPror += "   AND Z20.Z20_STATUS = '7' "

	cQueryPror := ChangeQuery(cQueryPror)
	MPSysOpenQuery(cQueryPror, cAliasPror)

	DbSelectArea("SE1")

	While (cAliasPror)->(!Eof())
		nAchados++
		nRecSE1    := (cAliasPror)->RECSE1
		cBordAtual := (cAliasPror)->BORD

		SE1->(DbGoTo(nRecSE1))

		If !SE1->(Eof())

			cMsgLog += "   [PRORROG DEALER] Processando " + Alltrim(SE1->E1_PREFIXO) + "/" + Alltrim(SE1->E1_NUM) + "/" + Alltrim(SE1->E1_PARCELA) + ;
				" - E1_INSTR1=" + SE1->E1_INSTR1 + " - Borderô atual: " + Alltrim(cBordAtual) + CRLF

			// Chamado 000926 - reaproveita FI2 ja gravada pelo padrao (FINA040)
			cDtFI2 := fFI2Pend("06")
			If !Empty(cDtFI2)
				cMsgLog += "   [PRORROG DEALER] FI2 pendente já existente (ocorrência 06 de " + DtoC(StoD(cDtFI2)) + ") - reaproveitada." + CRLF
				lRetGerIn := .T.
			Else
				lRetGerIn := U_C68GERIN(cBordAtual, "Job Prorrogação Dealer", "06")
				cDtFI2    := DtoS(dDataBase)
			EndIf


			If lRetGerIn
				nQtdSucesso++
				cMsgLog += "   [PRORROG DEALER] Instrução de prorrogação gerada com sucesso." + CRLF
                
                // Corrigido para passar '06' em vez de '02'
                U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, "06", "7")
				
				// Dispara imediatamente a geração da remessa CNAB para o borderô afetado
				If !Empty(cBordAtual)
                    If !U_C68GerOcor(cBordAtual, SE1->E1_PORTADO, SE1->E1_AGEDEP, SE1->E1_NUMCON, SE1->E1_SUBCON, SE1->E1_XCONVEN, SE1->E1_FILORIG, StoD(cDtFI2))
                        cMsgLog += "   [PRORROG DEALER] Remessa NÃO gerada - título permanece aguardando (status 7)." + CRLF
                    EndIf
				EndIf

			Else
				cMsgLog += "   [PRORROG DEALER] FALHA ao gerar instrução - conferir SEB, FI2 duplicada ou E1_IDCNAB vazio." + CRLF
			EndIf
		EndIf

		(cAliasPror)->(DbSkip())
	EndDo

	If nAchados == 0
		cMsgLog += "   [PRORROG DEALER] Nenhum título com prorrogação pendente para a filial " + cFilProc + CRLF
	EndIf

	(cAliasPror)->(DbCloseArea())

	If lAbriuSE1
		SE1->(DbCloseArea())
	EndIf
	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

Return (nQtdSucesso)

/* ----------------------------------------------------------------------
Static Function fProcCancDealer
MIT044/GAP019 (ID213) - detecta titulos com pedido de cancelamento
(E1_INSTR1 '02' ou '12' + Z20_STATUS='7'), gera a instrucao bancaria
de Pedido de Baixa (ocorrencia CNAB '02'), gera a remessa e define o
destino do titulo conforme a origem do cancelamento:

  E1_INSTR1 = '02' (Dealer)  -> titulo EXCLUIDO da SE1 logo apos o envio
                                da instrucao (C68DelDev).
  E1_INSTR1 = '12' (Manual)  -> titulo MANTIDO na SE1. A marca '12' e
                                interna (nao existe como ocorrencia de
                                envio na SEB) - para o banco a instrucao
                                enviada e sempre '02'. O C68GERIN
                                sobrescreve E1_INSTR1 com '02', por isso a
                                marca '12' e restaurada apos a remessa.

@history 05/11/2026; Wanderley M Silva; Chamado 000926 - reaproveita FI2
         pendente, preserva marca '12' de cancelamento manual e nao
         exclui titulos de cancelamento manual.
@history 26/11/2026; Wanderley M Silva; Chamado 001000 - cancelamento manual
         de titulo sem saldo (MEMO cancelada pelo U_VA060FIN) sai do bordero
         por fBorSemSld, sem o FINA060 (help FA060BAIX).
@history 22/12/2026; Wanderley M Silva; Chamado 001078 - nRecImed (opcional):
         processa so o titulo do cancelamento imediato (U_C68CANJB). A falha
         na instrucao ou na remessa passa a ser gravada no Z20_LOG (fLogCan).
---------------------------------------------------------------------- */
Static Function fProcCancDealer(cFilProc, nRecImed)
	Local cAliasCanc := GetNextAlias()
	Local cQueryCanc := ""
	Local nRecSE1    := 0
	Local cBordAtual := ""
	Local lAbriuSE1  := .F.
	Local lAbriuZ20  := .F.
	Local lRetGerIn  := .F.
	Local nAchados   := 0
	Local nQtdSucesso:= 0
	Local nQtdExcl   := 0
	Local aRecsProc  := {}
	Local cDtFI2     := ""
	Local cInstrOrig := ""
	Local lManual    := .F.
	Local cTag       := ""
    Local nDesc      := 0
    Local lGerou     := .F.
	Local nTamLog    := 0

	Default nRecImed := 0	// Chamado 001078 - 0 = todos os pendentes da filial (Schedule / Executar Job)

	If Select("SE1") == 0
		ChkFile("SE1")
		lAbriuSE1 := .T.
	EndIf

	If Select("Z20") == 0
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf

	cQueryCanc := "SELECT SE1.R_E_C_N_O_ RECSE1, Z20.Z20_BORD BORD "
	cQueryCanc += "  FROM " + RetSqlName("SE1") + " SE1 "
	cQueryCanc += "  INNER JOIN " + RetSqlName("Z20") + " Z20 "
	cQueryCanc += "    ON  Z20.Z20_FILIAL = SE1.E1_FILIAL "
	cQueryCanc += "    AND Z20.Z20_PREFIX = SE1.E1_PREFIXO "
	cQueryCanc += "    AND Z20.Z20_TITULO = SE1.E1_NUM "
	cQueryCanc += "    AND Z20.Z20_PARCEL = SE1.E1_PARCELA "
	cQueryCanc += "    AND Z20.Z20_TIPO   = SE1.E1_TIPO "
	cQueryCanc += "    AND Z20.D_E_L_E_T_ = ' ' "
	cQueryCanc += " WHERE SE1.D_E_L_E_T_ = ' ' "
	cQueryCanc += "   AND SE1.E1_FILIAL  = '" + xFilial("SE1") + "' "
	cQueryCanc += "   AND SE1.E1_FILORIG = '" + cFilProc + "' "
	cQueryCanc += "   AND SE1.E1_INSTR1  IN ('02','12') "
	cQueryCanc += "   AND Z20.Z20_STATUS = '7' "
	If nRecImed > 0	// Chamado 001078
		cQueryCanc += "   AND SE1.R_E_C_N_O_ = " + cValToChar(nRecImed) + " "
	EndIf

	cQueryCanc := ChangeQuery(cQueryCanc)
	MPSysOpenQuery(cQueryCanc, cAliasCanc)

	DbSelectArea("SE1")

	While (cAliasCanc)->(!Eof())

		nAchados++
		nRecSE1    := (cAliasCanc)->RECSE1
		cBordAtual := (cAliasCanc)->BORD

		SE1->(DbGoTo(nRecSE1))

		If !SE1->(Eof())

			// Chamado 000926 - guarda a origem ANTES do C68GERIN sobrescrever E1_INSTR1
			cInstrOrig := AllTrim(SE1->E1_INSTR1)
			lManual    := ( cInstrOrig == "12" )
			cTag       := IIf(lManual, "[CANCEL MANUAL]", "[CANCEL DEALER]")

			cMsgLog += "   " + cTag + " Processando " + Alltrim(SE1->E1_PREFIXO) + "/" + Alltrim(SE1->E1_NUM) + "/" + Alltrim(SE1->E1_PARCELA) + ;
				" - E1_INSTR1=" + cInstrOrig + " - Borderô atual: " + Alltrim(cBordAtual) + CRLF

			// Ocorrencia bancaria e sempre '02' (Pedido de Baixa), manual ou Dealer
			cDtFI2 := fFI2Pend("02")
			If !Empty(cDtFI2)
				cMsgLog += "   " + cTag + " FI2 pendente já existente (ocorrência 02 de " + DtoC(StoD(cDtFI2)) + ") - reaproveitada." + CRLF
				lRetGerIn := .T.
			Else
				lRetGerIn := U_C68GERIN(cBordAtual, IIf(nRecImed > 0, "Cancelamento Imediato", IIf(lManual, "Job Cancelamento Manual", "Job Cancelamento Dealer")), "02")
				cDtFI2    := DtoS(dDataBase)
			EndIf

			If lRetGerIn
				nQtdSucesso++
				cMsgLog += "   " + cTag + " Instrução de cancelamento pronta para remessa." + CRLF

				U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, cInstrOrig, "7")

                // Chamado 000926 - cancelamento posterior descarta prorrogacao ainda nao enviada
				nDesc := fDescFI2("06", "cancelamento posterior")
				If nDesc > 0
					cMsgLog += "   " + cTag + " Prorrogação pendente descartada (" + cValToChar(nDesc) + " FI2 06) - prevalece o cancelamento." + CRLF
				EndIf

				If lManual .And. AllTrim(SE1->E1_INSTR1) <> "02"
					RecLock("SE1", .F.)
						SE1->E1_INSTR1 := "02"
					SE1->(MsUnlock())
				EndIf

				lGerou  := .F.
				nTamLog := Len(cMsgLog)	// Chamado 001078 - o que a remessa gravar no log daqui em diante e o motivo da falha
				If !Empty(cBordAtual)
					lGerou := U_C68GerOcor(cBordAtual, SE1->E1_PORTADO, SE1->E1_AGEDEP, SE1->E1_NUMCON, SE1->E1_SUBCON, ;
					                       SE1->E1_XCONVEN, SE1->E1_FILORIG, StoD(cDtFI2))
				EndIf

				If !lGerou
					fLogCan(nRecSE1, "remessa não gerada. " + SubStr(cMsgLog, nTamLog + 1))	// Chamado 001078
					cMsgLog += "   " + cTag + " Remessa NÃO gerada - título permanece aguardando (status 7) para nova tentativa." + CRLF
				ElseIf lManual
                // Chamado 000926 Item 5 (Eder): manual sai do bordero, NAO e excluido e nao volta para bordero
					SE1->(DbGoTo(nRecSE1))
					If !Empty(SE1->E1_NUMBOR)
						If SE1->E1_SALDO <= 0
							//Chamado 001000 - titulo sem saldo (MEMO cancelada no pedido de veiculo pelo U_VA060FIN):
							//o FINA060 recusa transferir titulo sem saldo (help FA060BAIX), entao retira direto
							If fBorSemSld(nRecSE1)
								cMsgLog += "   " + cTag + " Remessa gerada e título sem saldo retirado do borderô (mantido na SE1)." + CRLF
							Else
								cMsgLog += "   " + cTag + " Remessa gerada, mas FALHA ao retirar do borderô o título sem saldo." + CRLF
							EndIf
						ElseIf U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, .F.)
							cMsgLog += "   " + cTag + " Remessa gerada e título retirado do borderô (mantido na SE1)." + CRLF
						Else
							cMsgLog += "   " + cTag + " Remessa gerada, mas FALHA ao retirar do borderô." + CRLF
						EndIf
					EndIf
					// Padrao limpa E1_INSTR1 no ExecAuto - restaura a marca que bloqueia novo bordero
					SE1->(DbGoTo(nRecSE1))
					RecLock("SE1", .F.)
						SE1->E1_INSTR1 := "12"
					SE1->(MsUnlock())
					U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, "12", "3")

					cMsgLog += "   " + cTag + " Título mantido na SE1 (cancelamento manual não é excluído)." + CRLF
				Else
					AAdd(aRecsProc, nRecSE1)
				EndIf
			Else
				cMsgLog += "   " + cTag + " FALHA ao gerar instrução - conferir E1_IDCNAB vazio ou ocorrência 02 na SEB." + CRLF
				fLogCan(nRecSE1, "instrução 02 não gerada. Conferir E1_IDCNAB vazio ou ocorrência 02 na SEB.")	// Chamado 001078
			EndIf
		EndIf

		(cAliasCanc)->(DbSkip())
	EndDo

	If nAchados == 0
		cMsgLog += "   [CANCEL] Nenhum título com cancelamento pendente para a filial " + cFilProc + CRLF
	EndIf

	(cAliasCanc)->(DbCloseArea())

	// Somente cancelamentos do Dealer ('02') sao excluidos da SE1
	If Len(aRecsProc) > 0
		nQtdExcl := C68DelDev(aRecsProc)
		cMsgFim  += "Cancelamentos Dealer excluídos da SE1: " + cValToChar(nQtdExcl) + " para filial " + cFilProc + CRLF
	EndIf

	If lAbriuSE1
		SE1->(DbCloseArea())
	EndIf
	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

Return (nQtdSucesso)

/* ----------------------------------------------------------------------
User Function C68CANIM
Chamado 001078 - Aciona em segundo plano o cancelamento bancario do titulo
recem-marcado (E1_INSTR1 02 ou 12 + Z20_STATUS 7), sem esperar o Schedule.
So dispara a thread: quem chama nao espera e nao depende do resultado. Se a
thread nao concluir, o titulo continua no status 7 e o Schedule processa.
Parametro FS_C68CANI = .F. desliga o acionamento (sem o parametro: ligado).
@type   Function
@author Wanderley M Silva
@since  22/12/2026
@param  nRecSE1, Numeric, RECNO do titulo na SE1
@return Logical, .T. se a thread foi acionada
---------------------------------------------------------------------- */
User Function C68CANIM(nRecSE1)
	Local aArea    := FWGetArea()
	Local aAreaSE1 := SE1->(FWGetArea())
	Local lRet     := .F.

	Default nRecSE1 := SE1->(Recno())

	If SuperGetMV("FS_C68CANI", .F., .T.)
		SE1->(DbGoTo(nRecSE1))
		If SE1->(!EoF()) .And. !Empty(SE1->E1_FILORIG) .And. (AllTrim(SE1->E1_INSTR1) == "02" .Or. AllTrim(SE1->E1_INSTR1) == "12")
			StartJob("U_C68CANJB", GetEnvServer(), .F., cEmpAnt, SE1->E1_FILORIG, nRecSE1, cUserName)
			lRet := .T.
		EndIf
	EndIf

	FWRestArea(aAreaSE1)
	FWRestArea(aArea)

Return lRet

/* ----------------------------------------------------------------------
User Function C68CANJB
Chamado 001078 - Thread do cancelamento imediato (U_C68CANIM). Espera a
transacao de origem confirmar a marca, pega a trava da filial e executa a
mesma regra do Schedule (fProcCancDealer) so para o titulo informado: 02 envia
o pedido de baixa, retira do bordero e exclui; 12 envia, retira e mantem.
@type   Function
@author Wanderley M Silva
@since  22/12/2026
@param  cEmp   , Character, empresa
@param  cFil   , Character, filial de origem do titulo (E1_FILORIG)
@param  nRecSE1, Numeric  , RECNO do titulo na SE1
@param  cUsrOri, Character, usuario que originou o cancelamento
---------------------------------------------------------------------- */
User Function C68CANJB(cEmp, cFil, nRecSE1, cUsrOri)
	Local cUserLoc := ""
	Local cSenhLoc := ""

	Private cMsgLog        := ""
	Private cMsgFim        := ""
	Private cUserExec      := ""
	Private lRPC           := .T.
	Private aBcos          := {}
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.
	Private lMsErroAuto    := .F.

	Default cEmp    := ""
	Default cFil    := ""
	Default nRecSE1 := 0
	Default cUsrOri := ""

	If Empty(cEmp) .Or. Empty(cFil) .Or. nRecSE1 <= 0
		Conout("[CAOA68 > C68CANJB] Empresa, filial ou titulo nao informados - cancelamento imediato nao processado.")
		Return Nil
	EndIf

	cUserLoc := GetSrvProfString("FS_RPCUSER", "")
	cSenhLoc := GetSrvProfString("FS_RPCPASSWORD", "")

	RpcSetEnv(cEmp, cFil, cUserLoc, cSenhLoc, "FIN")

	cUserExec := IIf(Empty(cUsrOri), "job.auto", AllTrim(cUsrOri))
	cMsgLog   := "[CAOA68 > C68CANJB] Cancelamento imediato - filial " + cFil + " - RECNO SE1 " + cValToChar(nRecSE1) + ;
	             " - acionado por " + cUserExec + " - " + FWTimeStamp(2) + CRLF

	If !fEspCan(cFil, nRecSE1, 300)
		cMsgLog += "   Título não está mais aguardando cancelamento, ou a origem não confirmou a gravação em 5 minutos." + CRLF
	ElseIf !fTravCan(cFil, 300)
		cMsgLog += "   Outra execução em andamento na filial há mais de 5 minutos - o título fica para o Schedule." + CRLF
	Else
		fProcCancDealer(cFil, nRecSE1)
		fSoltCan(cFil)
	EndIf

	Conout(cMsgLog + cMsgFim + "[CAOA68 > C68CANJB] Fim - " + FWTimeStamp(2))

	RpcClearEnv()

Return Nil

/* ----------------------------------------------------------------------
Static Function fEspCan
Chamado 001078 - Espera a marca do cancelamento ficar gravada na base e o
titulo ficar livre. A origem pode estar em transacao (exclusao da NF,
documento de entrada, integracao DealerNet): antes do commit a marca nao
aparece aqui e, se a transacao for desfeita, nada e enviado ao banco.
@type   Static Function
@author Wanderley M Silva
@since  22/12/2026
@param  cFil   , Character, filial de origem do titulo
@param  nRecSE1, Numeric  , RECNO do titulo na SE1
@param  nSegMax, Numeric  , espera maxima em segundos
@return Logical, .T. = titulo marcado e livre
---------------------------------------------------------------------- */
Static Function fEspCan(cFil, nRecSE1, nSegMax)
	Local cAlias := ""
	Local cQuery := ""
	Local lRet   := .F.
	Local nVez   := 0

	If Select("SE1") == 0
		ChkFile("SE1")
	EndIf

	cQuery := "SELECT SE1.R_E_C_N_O_ RECSE1 "
	cQuery += "  FROM " + RetSqlName("SE1") + " SE1 "
	cQuery += "  INNER JOIN " + RetSqlName("Z20") + " Z20 "
	cQuery += "    ON  Z20.Z20_FILIAL = SE1.E1_FILIAL "
	cQuery += "    AND Z20.Z20_PREFIX = SE1.E1_PREFIXO "
	cQuery += "    AND Z20.Z20_TITULO = SE1.E1_NUM "
	cQuery += "    AND Z20.Z20_PARCEL = SE1.E1_PARCELA "
	cQuery += "    AND Z20.Z20_TIPO   = SE1.E1_TIPO "
	cQuery += "    AND Z20.Z20_STATUS = '7' "
	cQuery += "    AND Z20.D_E_L_E_T_ = ' ' "
	cQuery += " WHERE SE1.D_E_L_E_T_ = ' ' "
	cQuery += "   AND SE1.R_E_C_N_O_ = " + cValToChar(nRecSE1) + " "
	cQuery += "   AND SE1.E1_FILORIG = '" + cFil + "' "
	cQuery += "   AND SE1.E1_INSTR1  IN ('02','12') "
	cQuery := ChangeQuery(cQuery)

	For nVez := 1 To Int(nSegMax / 2)
		cAlias := GetNextAlias()
		MPSysOpenQuery(cQuery, cAlias)
		lRet := (cAlias)->(!EoF())
		(cAlias)->(DbCloseArea())

		If lRet
			// Titulo ainda preso pela origem (tela da FINA040, por exemplo): espera liberar
			SE1->(DbGoTo(nRecSE1))
			lRet := SE1->(MsRLock())
			If lRet
				SE1->(MsUnlock())
				Exit
			EndIf
		EndIf

		Sleep(2000)
	Next nVez

Return lRet

/* ----------------------------------------------------------------------
Static Function fTravCan
Chamado 001078 - Trava do cancelamento bancario da filial, usada pelo Schedule
/ Executar Job (U_CAO68JB) e pelo cancelamento imediato (U_C68CANJB). Evita dois
pedidos de baixa do mesmo titulo e dois arquivos com o mesmo nome (o nome leva
filial, banco, data e hora). Liberar com fSoltCan.
@type   Static Function
@author Wanderley M Silva
@since  22/12/2026
@param  cFil   , Character, filial
@param  nSegMax, Numeric  , espera maxima em segundos
@return Logical, .T. = trava obtida
---------------------------------------------------------------------- */
Static Function fTravCan(cFil, nSegMax)
	Local lRet := .F.
	Local nVez := 0

	For nVez := 1 To nSegMax
		lRet := LockByName("CAO68CIMD" + AllTrim(cFil), .T., .F.)
		If lRet
			Exit
		EndIf
		Sleep(1000)
	Next nVez

Return lRet

/* ----------------------------------------------------------------------
Static Function fSoltCan
Chamado 001078 - Libera a trava da fTravCan.
@type   Static Function
@author Wanderley M Silva
@since  22/12/2026
@param  cFil, Character, filial
---------------------------------------------------------------------- */
Static Function fSoltCan(cFil)

	UnLockByName("CAO68CIMD" + AllTrim(cFil), .T., .F.)

Return Nil

/* ----------------------------------------------------------------------
Static Function fLogCan
Chamado 001078 - Grava no Z20_LOG do titulo o motivo de o pedido de baixa nao
ter saido. O status continua 7, para nova tentativa do Schedule. O mesmo
motivo nao e repetido a cada tentativa.
@type   Static Function
@author Wanderley M Silva
@since  22/12/2026
@param  nRecSE1, Numeric  , RECNO do titulo na SE1
@param  cMotivo, Character, motivo da falha
---------------------------------------------------------------------- */
Static Function fLogCan(nRecSE1, cMotivo)
	Local aArea  := FWGetArea()
	Local cAlias := GetNextAlias()
	Local cQuery := ""
	Local cErro  := "Erro no cancelamento: " + AllTrim(StrTran(cMotivo, CRLF, " "))

	SE1->(DbGoTo(nRecSE1))

	cQuery := "SELECT R_E_C_N_O_ RECZ20 FROM " + RetSqlName("Z20") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20_FILIAL = '" + SE1->E1_FILIAL  + "' "
	cQuery += "   AND Z20_PREFIX = '" + SE1->E1_PREFIXO + "' "
	cQuery += "   AND Z20_TITULO = '" + SE1->E1_NUM     + "' "
	cQuery += "   AND Z20_PARCEL = '" + SE1->E1_PARCELA + "' "
	cQuery += "   AND Z20_TIPO   = '" + SE1->E1_TIPO    + "' "
	cQuery += "   AND Z20_STATUS = '7' "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAlias)

	While (cAlias)->(!EoF())
		Z20->(DbGoTo((cAlias)->RECZ20))
		If Z20->(!EoF()) .And. !(cErro $ Z20->Z20_LOG)
			RecLock("Z20", .F.)
				Z20->Z20_LOG := AllTrim(Z20->Z20_LOG) + CRLF + cErro + " - em " + DtoC(Date()) + " " + Time() + " por " + AllTrim(cUserExec)
			Z20->(MsUnlock())
		EndIf
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

	FWRestArea(aArea)

Return Nil

/* ----------------------------------------------------------------------
Static Function GeraBordsCAOA
Função para geração de borderôs da CAOA com interrupção imediata em caso de erro
@type  Function
@param aBcos, Array, Dados dos bancos (retorno)
@param cFilAnt, Caractere, Filial atual
@return aBords, Array, Lista de borderôs gerados (vazio se houver erro)
@author Fabio Favaretto / Refatorado
@since 04/04/2025
---------------------------------------------------------------------- */
Static Function GeraBordsCAOA(aBcos, cFilBKP)
    Local nQtd      := 0
    Local aGrupos   := {}

    Private lMsHelpAuto 	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.

    If Type("cMarca") == "U"
        Private cMarca := ""
    EndIf

    cFilAnt := cFilBKP
    aBords  := {}

    SEA->( dbSetOrder(1) )

    CriaArqTMP()
    nQtd    := fPopula()

    cMsgLog += "   Títulos elegíveis encontrados (fPopula): " + cValToChar(nQtd) + CRLF

    If nQtd > 0 .And. !lRPC
        ProcRegua(nQtd)
    Endif

    // 001075 - antes: dados bancarios lidos dos campos E1_X* do titulo, quebra por
    // banco+carteira e interrupcao de toda a filial na primeira falha da FINA060.
    // Agora: configuracao pela P36 (validada na SA6/SEE) em fMontaGrp, um bordero por
    // filial origem + carteira + banco + agencia + conta + subconta em fGeraGrp; lote
    // com falha fica fora de aBords (sem CNAB) e o motivo vai para o log.
    aGrupos := fMontaGrp("")
    fGeraGrp(aGrupos)

    (cAliasTmp)->( dbCloseArea() )
    oTempTable:Delete()
    FreeObj(oTempTable)

Return( aBords )

/* ----------------------------------------------------------------------
Static Function fCfgBco
001075 - Configuracao bancaria do titulo (SE1 posicionada) para o bordero.
Obrigatorios: filial origem (E1_FILORIG), carteira (E1_XCONVEN) e nosso
numero (E1_NUMBCO). Com filial origem + carteira localiza a configuracao
ativa na P36 (respeitando o compartilhamento da P36 no SX2 via xFilial) e
valida a conta na SA6 (existe e nao bloqueada) e na SEE (parametros do
banco; digito da conta em EE_DVCTA). Titulo ja registrado no banco mantem
os dados bancarios originais gravados no titulo (E1_X*), validados do
mesmo modo.
@type   Static Function
@author Joni
@since  15/12/2026
@return Array, {banco, agencia, conta, digito, subconta, motivo da recusa
        (vazio = ok), titulo ja registrado (logico)}
---------------------------------------------------------------------- */
Static Function fCfgBco()
    Local aRet      := {"", "", "", "", "", "", .F.}
    Local aArea     := GetArea()
    Local aAreaSA6  := SA6->(GetArea())
    Local aAreaSEE  := SEE->(GetArea())
    Local cAlias    := ""
    Local cQuery    := ""
    Local cFilOri   := SE1->E1_FILORIG
    Local cCart     := AllTrim(SE1->E1_XCONVEN)
    Local nTamBco   := GetSX3Cache("A6_COD",     "X3_TAMANHO")
    Local nTamAge   := GetSX3Cache("A6_AGENCIA", "X3_TAMANHO")
    Local nTamCta   := GetSX3Cache("A6_NUMCON",  "X3_TAMANHO")
    Local nTamSub   := GetSX3Cache("EE_SUBCTA",  "X3_TAMANHO")
    Local nQtd      := 0
    Local lAchou    := .F.
    Local lIgual    := .F.
    Local cConta    := ""

    Do Case
        Case Empty(cFilOri)
            aRet[6] := "filial de origem (E1_FILORIG) em branco"
        Case Empty(cCart)
            aRet[6] := "carteira de cobranca (E1_XCONVEN) em branco"
        Case Empty(SE1->E1_NUMBCO)
            aRet[6] := "nosso numero (E1_NUMBCO) em branco"
    EndCase

    If Empty(aRet[6])
        aRet[7] := fTitReg()

        If aRet[7]
            // Titulo ja registrado no banco: preserva os dados bancarios originais
            // (cancelamento e prorrogacao dependem deles)
            aRet[1] := PadR(AllTrim(SE1->E1_XBANCO),  nTamBco)
            aRet[2] := PadR(AllTrim(SE1->E1_XAGENCI), nTamAge)
            aRet[3] := PadR(AllTrim(SE1->E1_XNUMCON), nTamCta)
            aRet[4] := SE1->E1_XDVCTA
            aRet[5] := PadR(AllTrim(SE1->E1_XSUBCON), nTamSub)
        Else
            cAlias := GetNextAlias()
            cQuery := "SELECT P36_BANCO, P36_AGENCI, P36_CONTA, P36_SUBCTA "
            cQuery += "  FROM " + RetSqlName("P36") + " P36 "
            cQuery += " WHERE P36.D_E_L_E_T_ = ' ' "
            cQuery += "   AND P36.P36_FILIAL = '" + xFilial("P36", cFilOri) + "' "
            cQuery += "   AND P36.P36_ATIVO  = 'S' "
            cQuery += "   AND TRIM(P36.P36_CARTEI) = '" + cCart + "' "
            cQuery += " ORDER BY P36_BANCO, P36_AGENCI, P36_CONTA, P36_SUBCTA "
            MPSysOpenQuery(ChangeQuery(cQuery), cAlias)

            While (cAlias)->(!Eof())
                nQtd++
                // Com mais de uma conta ativa para a carteira, fica a que o titulo ja indica
                lIgual := AllTrim((cAlias)->P36_BANCO)  == AllTrim(SE1->E1_XBANCO)  .And. ;
                          AllTrim((cAlias)->P36_AGENCI) == AllTrim(SE1->E1_XAGENCI) .And. ;
                          AllTrim((cAlias)->P36_CONTA)  == AllTrim(SE1->E1_XNUMCON) .And. ;
                          AllTrim((cAlias)->P36_SUBCTA) == AllTrim(SE1->E1_XSUBCON)
                If !lAchou .And. (nQtd == 1 .Or. lIgual)
                    aRet[1] := PadR(AllTrim((cAlias)->P36_BANCO),  nTamBco)
                    aRet[2] := PadR(AllTrim((cAlias)->P36_AGENCI), nTamAge)
                    aRet[3] := PadR(AllTrim((cAlias)->P36_CONTA),  nTamCta)
                    aRet[5] := PadR(AllTrim((cAlias)->P36_SUBCTA), nTamSub)
                    lAchou  := lIgual
                EndIf
                (cAlias)->(DbSkip())
            EndDo
            (cAlias)->(DbCloseArea())

            If nQtd == 0
                aRet[6] := "carteira " + cCart + " sem configuracao ativa no Complemento de Carteiras (P36) para a filial " + AllTrim(cFilOri)
            ElseIf nQtd > 1 .And. !lAchou
                aRet[6] := "carteira " + cCart + " com mais de uma configuracao ativa no Complemento de Carteiras (P36) para a filial " + AllTrim(cFilOri) + ;
                           ": nao e possivel definir a conta"
            EndIf
        EndIf
    EndIf

    cConta := AllTrim(aRet[1]) + "/" + AllTrim(aRet[2]) + "/" + AllTrim(aRet[3]) + "/" + AllTrim(aRet[5])

    // Conta no cadastro de bancos (SA6)
    If Empty(aRet[6])
        If Empty(aRet[1]) .Or. Empty(aRet[2]) .Or. Empty(aRet[3]) .Or. Empty(aRet[5])
            aRet[6] := "banco/agencia/conta/subconta incompletos (" + cConta + ")"
        Else
            SA6->(DbSetOrder(1)) // A6_FILIAL+A6_COD+A6_AGENCIA+A6_NUMCON
            If !SA6->(MsSeek(xFilial("SA6") + aRet[1] + aRet[2] + aRet[3]))
                aRet[6] := "conta " + cConta + " nao cadastrada no cadastro de bancos (SA6)"
            ElseIf (SA6->(FieldPos("A6_BLOCKED")) > 0 .And. SA6->A6_BLOCKED == "1") .Or. ;
                   (SA6->(FieldPos("A6_MSBLQL"))  > 0 .And. SA6->A6_MSBLQL  == "1")
                aRet[6] := "conta " + cConta + " bloqueada no cadastro de bancos (SA6)"
            EndIf
        EndIf
    EndIf

    // Parametros do banco (SEE), mesma chave usada na RetDadBco / GeraCNABsCAOA
    If Empty(aRet[6])
        SEE->(DbSetOrder(1)) // EE_FILIAL+EE_CODIGO+EE_AGENCIA+EE_CONTA+EE_SUBCTA
        If !SEE->(MsSeek(SE1->E1_FILIAL + PadR(AllTrim(aRet[1]), GetSX3Cache("EE_CODIGO", "X3_TAMANHO")) + ;
                                          PadR(AllTrim(aRet[2]), GetSX3Cache("EE_AGENCIA", "X3_TAMANHO")) + ;
                                          PadR(AllTrim(aRet[3]), GetSX3Cache("EE_CONTA", "X3_TAMANHO")) + aRet[5]))
            aRet[6] := "parametros do banco (SEE) nao encontrados para a conta " + cConta
        ElseIf !aRet[7] .And. SEE->(FieldPos("EE_DVCTA")) > 0
            aRet[4] := SEE->EE_DVCTA
        EndIf
    EndIf

    // Sem digito na SEE, mantem o que ja estiver no titulo
    If Empty(aRet[4])
        aRet[4] := SE1->E1_XDVCTA
    EndIf

    RestArea(aAreaSEE)
    RestArea(aAreaSA6)
    RestArea(aArea)

Return aRet

/* ----------------------------------------------------------------------
Static Function fTitReg
001075 - Indica se o titulo (SE1 posicionada) ja foi registrado no banco,
para preservar os dados bancarios originais (E1_X*). Considera registrado
o titulo com dados bancarios gravados e controle na Z20 em situacao de
remessa enviada (3 CNAB gerado, 4 registrado, 5 ocorrencia, 7 aguardando
cancelamento/prorrogacao, 8 aguardando compensacao). Titulo devolvido para
carteira (CAO68CANC / FEBA) volta ao status 1 e usa a P36: so sai do bordero
o que nao foi enviado ou foi rejeitado pelo banco.
@type   Static Function
@author Joni
@since  15/12/2026
@return Logico
---------------------------------------------------------------------- */
Static Function fTitReg()
    Local lRet      := .F.
    Local aArea     := GetArea()
    Local cAlias    := ""
    Local cQuery    := ""

    If !Empty(SE1->E1_XBANCO) .And. !Empty(SE1->E1_XNUMCON)
        If Select("Z20") == 0
            ChkFile("Z20")
        EndIf

        cAlias := GetNextAlias()
        cQuery := "SELECT R_E_C_N_O_ AS RECZ20 "
        cQuery += "  FROM " + RetSqlName("Z20") + " Z20 "
        cQuery += " WHERE Z20.D_E_L_E_T_ = ' ' "
        cQuery += "   AND Z20.Z20_FILIAL = '" + xFilial("Z20") + "' "
        cQuery += "   AND Z20.Z20_TITULO = '" + SE1->E1_NUM + "' "
        cQuery += "   AND Z20.Z20_PREFIX = '" + SE1->E1_PREFIXO + "' "
        cQuery += "   AND Z20.Z20_PARCEL = '" + SE1->E1_PARCELA + "' "
        cQuery += "   AND Z20.Z20_TIPO   = '" + SE1->E1_TIPO + "' "
        MPSysOpenQuery(ChangeQuery(cQuery), cAlias)

        While !lRet .And. (cAlias)->(!Eof())
            Z20->(DbGoTo((cAlias)->RECZ20))
            lRet := AllTrim(Z20->Z20_STATUS) $ "3|4|5|7|8"    // 001075 - o texto do Z20_LOG nao indica registro no banco
            (cAlias)->(DbSkip())
        EndDo
        (cAlias)->(DbCloseArea())
    EndIf

    RestArea(aArea)

Return lRet

/* ----------------------------------------------------------------------
Static Function fSincBco
001075 - Grava no titulo (SE1 posicionada) os dados bancarios validados
em fCfgBco. Titulo ja registrado no banco nao e alterado.
@type   Static Function
@author Joni
@since  15/12/2026
@param  aCfg, Array, retorno da fCfgBco
@return Caractere, linha de log (vazia quando nada mudou)
---------------------------------------------------------------------- */
Static Function fSincBco(aCfg)
    Local cLog := ""

    If !aCfg[7] .And. ( AllTrim(SE1->E1_XBANCO)  <> AllTrim(aCfg[1]) .Or. ;
                        AllTrim(SE1->E1_XAGENCI) <> AllTrim(aCfg[2]) .Or. ;
                        AllTrim(SE1->E1_XNUMCON) <> AllTrim(aCfg[3]) .Or. ;
                        AllTrim(SE1->E1_XDVCTA)  <> AllTrim(aCfg[4]) .Or. ;
                        AllTrim(SE1->E1_XSUBCON) <> AllTrim(aCfg[5]) )

        cLog := "   [DADOS BANCARIOS] Titulo " + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA) + ;
                " atualizado pela P36: de " + AllTrim(SE1->E1_XBANCO) + "/" + AllTrim(SE1->E1_XAGENCI) + "/" + AllTrim(SE1->E1_XNUMCON) + ;
                "-" + AllTrim(SE1->E1_XDVCTA) + "/" + AllTrim(SE1->E1_XSUBCON) + " para " + AllTrim(aCfg[1]) + "/" + AllTrim(aCfg[2]) + ;
                "/" + AllTrim(aCfg[3]) + "-" + AllTrim(aCfg[4]) + "/" + AllTrim(aCfg[5]) + CRLF

        RecLock("SE1", .F.)
            SE1->E1_XBANCO  := aCfg[1]
            SE1->E1_XAGENCI := aCfg[2]
            SE1->E1_XNUMCON := aCfg[3]
            SE1->E1_XDVCTA  := aCfg[4]
            SE1->E1_XSUBCON := aCfg[5]
        SE1->(MsUnlock())
    EndIf

Return cLog

/* ----------------------------------------------------------------------
Static Function fMontaGrp
001075 - Percorre a tabela temporaria (cAliasTmp), recupera a configuracao
bancaria de cada titulo (fCfgBco), sincroniza os dados no titulo e agrupa
por filial origem + carteira + banco + agencia + conta + subconta. Titulo
recusado vai para o log com o motivo. Usado pelo job e pela execucao manual.
@type   Static Function
@author Joni
@since  15/12/2026
@param  cMarcaSel, Caractere, marca do browse (vazio = todos os registros)
@return Array, grupos {chave, banco, agencia, conta, subconta, carteira,
        diretorio, aTit, log dos titulos}
---------------------------------------------------------------------- */
Static Function fMontaGrp(cMarcaSel)
    Local aGrupos   := {}
    Local aCfg      := {}
    Local aDad      := {}
    Local cChave    := ""
    Local cTit      := ""
    Local nPos      := 0

    Default cMarcaSel := ""

    (cAliasTmp)->(DbGoTop())

    While (cAliasTmp)->(!Eof())

        If Empty(cMarcaSel) .Or. AllTrim((cAliasTmp)->OK) == cMarcaSel

            SE1->(DbGoTo((cAliasTmp)->RECSE1))

            cTit := "Filial " + AllTrim(SE1->E1_FILIAL) + " | " + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + ;
                    "/" + AllTrim(SE1->E1_PARCELA) + "/" + AllTrim(SE1->E1_TIPO) + " | Carteira " + AllTrim(SE1->E1_XCONVEN)

            aCfg := fCfgBco()
            aDad := {}

            If Empty(aCfg[6])
                aDad := RetDadBco(SE1->E1_FILIAL, aCfg[1], aCfg[2], aCfg[3], aCfg[4], aCfg[5], SE1->E1_XCONVEN, SE1->E1_FILORIG)
                If Empty(aDad)
                    aCfg[6] := "parametros do banco (SEE) nao encontrados"
                EndIf
            EndIf

            If !Empty(aCfg[6])
                cMsgLog += "   [TITULO NAO PROCESSADO] " + cTit + " - " + aCfg[6] + CRLF
            Else
                cMsgLog += fSincBco(aCfg)

                cChave := SE1->E1_FILORIG + SE1->E1_XCONVEN + aCfg[1] + aCfg[2] + aCfg[3] + aCfg[5]
                nPos   := AScan(aGrupos, {|x| x[1] == cChave})
                If nPos == 0
                    AAdd(aGrupos, {cChave, aCfg[1], aCfg[2], aCfg[3], aCfg[5], AllTrim(SE1->E1_XCONVEN), AllTrim(aDad[7]), {}, ""})
                    nPos := Len(aGrupos)
                EndIf

                AAdd(aGrupos[nPos][8], { ;
                                        {"E1_FILIAL"    ,SE1->E1_FILIAL  } ,;
                                        {"E1_PREFIXO"   ,SE1->E1_PREFIXO } ,;
                                        {"E1_NUM"       ,SE1->E1_NUM     } ,;
                                        {"E1_PARCELA"   ,SE1->E1_PARCELA } ,;
                                        {"E1_TIPO"      ,SE1->E1_TIPO    }  ;
                                       } )

                aGrupos[nPos][9] += "   Filial-"    + SE1->E1_FILIAL   + " |Prefixo-" + SE1->E1_PREFIXO + ;
                                    " |Título-"     + SE1->E1_NUM      + " |Parcela-" + SE1->E1_PARCELA + ;
                                    " |Tipo-"       + SE1->E1_TIPO     + IIf(aCfg[7], " |dados bancarios originais preservados (titulo ja registrado)", "") + CRLF
            EndIf

            If !lRPC
                IncProc()
            EndIf

        EndIf

        (cAliasTmp)->(DbSkip())

    EndDo

Return aGrupos

/* ----------------------------------------------------------------------
Static Function fGeraGrp
001075 - Gera um bordero (FINA060) por grupo montado em fMontaGrp, com
banco/agencia/conta/subconta da configuracao validada e situacao de
cobranca simples ("1") nos dois modos. So entra em aBords (e portanto no
CNAB) o bordero efetivamente gravado; lote com falha vai para o log com o
motivo e nao gera arquivo. Uma falha nao impede os demais lotes.
@type   Static Function
@author Joni
@since  15/12/2026
@param  aGrupos, Array, retorno da fMontaGrp
---------------------------------------------------------------------- */
Static Function fGeraGrp(aGrupos)
    Local nG        := 0
    Local nAux      := 0
    Local aBor      := {}
    Local aTit      := {}
    Local aLogAuto  := {}
    Local cLogTxt   := ""
    Local cCab      := ""
    Local cNumBor   := ""
    Local nQtdTit   := 0
    Local nVlrTit   := 0

    For nG := 1 To Len(aGrupos)

        aTit := aGrupos[nG][8]
        aBor := {}
        aAdd( aBor  ,{ "AUTBANCO"       ,PadR( aGrupos[nG][2]   ,GetSX3Cache( "A6_COD"      ,"X3_TAMANHO")  )   } )
        aAdd( aBor  ,{ "AUTAGENCIA"     ,PadR( aGrupos[nG][3]   ,GetSX3Cache( "A6_AGENCIA"  ,"X3_TAMANHO")  )   } )
        aAdd( aBor  ,{ "AUTCONTA"       ,PadR( aGrupos[nG][4]   ,GetSX3Cache( "A6_NUMCON"   ,"X3_TAMANHO")  )   } )
        aAdd( aBor  ,{ "AUTSITUACA"     ,PadR( "1"              ,GetSX3Cache( "E1_SITUACA"  ,"X3_TAMANHO")  )   } )   // cobranca simples (FN022SITCB exige situacao "em banco")
        aAdd( aBor  ,{ "AUTNUMBOR"      ,PadR( " "              ,GetSX3Cache( "E1_NUMBOR"   ,"X3_TAMANHO")  )   } )   // vazio = proximo numero
        aAdd( aBor  ,{ "AUTSUBCONTA"    ,PadR( aGrupos[nG][5]   ,GetSX3Cache( "EA_SUBCTA"   ,"X3_TAMANHO")  )   } )
        aAdd( aBor  ,{ "AUTESPECIE"     ,PadR( " "              ,GetSX3Cache( "EA_ESPECIE"  ,"X3_TAMANHO")  )   } )

        cCab := " | Carteira " + aGrupos[nG][6] + " | Banco " + AllTrim(aGrupos[nG][2]) + " | Agencia " + AllTrim(aGrupos[nG][3]) + ;
                " | Conta " + AllTrim(aGrupos[nG][4]) + " | SubConta " + AllTrim(aGrupos[nG][5])

        lMsErroAuto := .F.
        MSExecAuto( { |a,b| FINA060(a,b) }, 3, { aBor, aTit } )

        cLogTxt := "   Rotina Automática - FINA060" + cCab + CRLF + aGrupos[nG][9] + "   LOG : " + CRLF
        cNumBor := ""

        If !lMsErroAuto
            // 001075 - procura o bordero em todos os titulos do lote: o FA060VLD pode recusar
            // o primeiro e a FINA060 gerar o bordero com os demais
            SE1->(DbSetOrder(1))
            For nAux := 1 To Len(aTit)
                If SE1->(MsSeek(aTit[nAux][1][2] + aTit[nAux][2][2] + aTit[nAux][3][2] + aTit[nAux][4][2] + aTit[nAux][5][2])) .And. ;
                   !Empty(SE1->E1_NUMBOR)
                    cNumBor := SE1->E1_NUMBOR
                    Exit
                EndIf
            Next nAux
        EndIf

        If lMsErroAuto .Or. Empty(cNumBor)
            If lMsErroAuto
                aLogAuto := GetAutoGRLog()
                For nAux := 1 To Len(aLogAuto)
                    cLogTxt += aLogAuto[nAux] + CRLF
                Next nAux
                fErase(NomeAutoLog())
            Else
                cLogTxt += "Borderô não gravado nos títulos do lote." + CRLF
            EndIf
            lMsErroAuto := .F.
            cMsgLog     += "   [FALHA FINA060] Borderô não gerado; títulos do lote não processados e sem arquivo CNAB." + CRLF + cLogTxt + "//---" + CRLF
        Else
            nTotBords++
            nQtdTit := 0
            nVlrTit := 0

            // Grava na Z20 os titulos do lote que receberam o bordero
            For nAux := 1 To Len(aTit)
                SE1->(DbSetOrder(1))
                If SE1->(MsSeek(aTit[nAux][1][2] + aTit[nAux][2][2] + aTit[nAux][3][2] + aTit[nAux][4][2] + aTit[nAux][5][2]))
                    If SE1->E1_NUMBOR == cNumBor
                        nQtdTit++
                        nVlrTit += SE1->E1_SALDO
                        GrvZ20CAOA(SE1->E1_NUMBOR, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, SE1->E1_XCONVEN, SE1->E1_XBLQREC, SE1->(RecNo()))
                    Else
                        cLogTxt += "   [TITULO NAO PROCESSADO] " + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA) + ;
                                   " - não entrou no borderô " + AllTrim(cNumBor) + CRLF
                    EndIf
                EndIf
            Next nAux

            aAdd(aBords, {cNumBor, aGrupos[nG][2], nQtdTit, nVlrTit, "", aGrupos[nG][7]})

            cMsgLog += cLogTxt + "   Borderô " + AllTrim(cNumBor) + " Gerado com sucesso" + cCab + CRLF + "   //---------------------" + CRLF
        EndIf

    Next nG

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPopula
Executa a query SQL apropriada com base na seleção do usuário e popula a
tabela temporária usada no browse.
@author Alan Oliveira / Wanderley M Silva
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Adicionados novos campos e otimizada a busca de nome.
@history 04/08/2025; Wanderley M Silva; Unificado parâmetro de Empresa para multi-seleção.
@history 13/08/2026; Wanderley M Silva; Elegibilidade passa a consultar a CAOAZ08 (Z08) em vez de lista fixa de carteiras.
@history 07/12/2026; Wanderley M Silva; Chamado 001021 - filtro de elegibilidade movido para a fWhrElg, sem mudanca de regra (reusado na tela fSelCart).
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fPopula()
	//--- Declaração de Variáveis ---
    Local nForqt        As Number
    Local cQuery        As Character
    Local _aConven      As Array 
    Local aAreaSE1      as array
    Local nQtdRec       as numeric
    Local cAliasSE1     as character

    aAreaSE1    := SE1->( FWGetArea() )
    _aConven    := StrToArray(cTipTit,"|")
    nForqt      := 0
    nQtdRec     := 0
    cAliasSE1   := GetNextAlias()

    // Monta a query a ser executada - CONFORME ESPECIFICAÇÃO CAOA
    cQuery := "SELECT E1_PORTADO,E1_FILIAL,E1_XBANCO,E1_XAGENCI,E1_XNUMCON,E1_XDVCTA,E1_XSUBCON, " + ;
              "       SE1.R_E_C_N_O_ E1RECNO, E1_XCONVEN "  
    cQuery += "  FROM " + RetSqlName("SE1") + " SE1 "   
    // Chamado 001021 - filtro de elegibilidade na fWhrElg (o mesmo da contagem da tela fSelCart)
    cQuery += fWhrElg()

   If lJob
        // Job processa exclusivamente carteiras automáticas (P36_TPEXEC = 'A')
        cQuery += "   AND E1_XCONVEN IN ( SELECT P36_CARTEI FROM " + RetSqlName("P36") + " P36 " + ;
                  "                        WHERE P36.D_E_L_E_T_ = ' ' " + ;
                  "                          AND P36.P36_FILIAL = '" + xFilial("P36") + "' " + ;
                  "                          AND P36.P36_ATIVO  = 'S' " + ;
                  "                          AND P36.P36_TPEXEC = 'A' ) "
    ElseIf Len(_aConven) == 0
        cQuery += "   AND E1_XCONVEN IN ( SELECT P36_CARTEI FROM " + RetSqlName("P36") + " P36 " + ;
                  "                        WHERE P36.D_E_L_E_T_ = ' ' " + ;
                  "                          AND P36.P36_FILIAL = '" + xFilial("P36") + "' " + ;
                  "                          AND P36.P36_ATIVO  = 'S' ) "
    Else
        For nForqt:=1 To Len(_aConven)
            If nForqt==1
                cQuery += "   AND E1_XCONVEN IN ("
            Else
                cQuery += ", "
            End
            cQuery += "'"+_aConven[nForqt] + "'"                                // Parametrizado (ex: 'L%' ou 'D%')
        Next
        cQuery += ")"
    EndIf

    cQuery += " ORDER BY E1_XCONVEN, E1_PREFIXO, E1_NUM, E1_PARCELA "    // 001075 - o agrupamento e feito em fMontaGrp	

    cQuery := ChangeQuery(cQuery)   

    MPSysOpenQuery(cQuery, cAliasSE1)

    (cAliasSE1)->(DbGoTop())
        
    Do While (cAliasSE1)->( !Eof() )

        // Posiciono no título a receber disponível
        SE1->(dbGoTo((cAliasSE1)->E1RECNO))
        
        nQtdRec++

        RecLock(cAliasTmp, .T.)
            (cAliasTmp)->OK          := cMarca
            (cAliasTmp)->E1_FILORIG  := SE1->E1_FILORIG
            (cAliasTmp)->E1_FILIAL   := SE1->E1_FILIAL
            (cAliasTmp)->E1_XDIVIS   := SE1->E1_XDIVIS
            (cAliasTmp)->E1_PREFIXO  := SE1->E1_PREFIXO
            (cAliasTmp)->E1_NUM      := SE1->E1_NUM
            (cAliasTmp)->E1_TIPO     := SE1->E1_TIPO
            (cAliasTmp)->E1_PARCELA  := SE1->E1_PARCELA
            (cAliasTmp)->E1_CLIENTE  := SE1->E1_CLIENTE
            (cAliasTmp)->E1_LOJA     := SE1->E1_LOJA
            (cAliasTmp)->E1_XNOME    := UPPER(Alltrim(Posicione("SA1",1,xFilial("SA1")+SE1->E1_CLIENTE+SE1->E1_LOJA,"A1_NOME")))
            (cAliasTmp)->E1_EMISSAO  := SE1->E1_EMISSAO
            (cAliasTmp)->E1_VALOR    := SE1->E1_VALOR
            (cAliasTmp)->RECSE1      := (cAliasSE1)->E1RECNO
            (cAliasTmp)->E1_XNUMATR  := SE1->E1_XNUMATR
            (cAliasTmp)->E1_XREFER   := SE1->E1_XREFER
            (cAliasTmp)->E1_XTPSAP   := SE1->E1_XTPSAP
            (cAliasTmp)->E1_XCONVEN  := SE1->E1_XCONVEN        // Chamado 001078 - resumo da selecao (fBorRes)
            (cAliasTmp)->E1_SALDO    := SE1->E1_SALDO          // Chamado 001078 - resumo da selecao (fBorRes)
        (cAliasTmp)->(MsUnlock())

        (cAliasSE1)->(DbSkip())

    EndDo
  
	(cAliasSE1)->( DbCloseArea() )
	(cAliasTmp)->( DbGoTop() )

    FWRestArea( aAreaSE1 )

Return(nQtdRec)
//-----------------------------------------------------------------------------
/*/{Protheus.doc} fWhrElg
Chamado 001021 - clausula WHERE da elegibilidade do titulo para bordero (sem o
filtro de carteiras), retirada da fPopula sem mudanca de regra para servir
tambem a contagem da tela de selecao das carteiras (fSelCart). Usa a filial
corrente (cFilAnt / xFilial).
@type    Static Function
@author  Wanderley M Silva
@since   07/12/2026
@return  Character, trecho " WHERE ..." da consulta na SE1 (alias SE1)
/*/
//-----------------------------------------------------------------------------
Static Function fWhrElg()
    Local cQuery := ""

    cQuery += " WHERE SE1.D_E_L_E_T_ = ' ' "                                
    cQuery += "   AND E1_FILIAL      = '" + xFilial("SE1")         + "' "   
    cQuery += "   AND E1_SALDO       > 0 "                                      // Somente títulos em aberto
    // AJUSTE (16/09/2026, critério oficial do Eder Celestino): titulo só
    // pode ir para borderô se já tiver Nosso Número atribuido (pré-
    // requisito confirmado - E1_NUMBCO é preenchido por processo anterior
    // a esta rotina, não pela geração do borderô em si).
    cQuery += "   AND E1_NUMBCO      <> '" + CriaVar("E1_NUMBCO",.F.) + "' "
    cQuery += "   AND E1_NUMBOR      = '" + CriaVar("E1_NUMBOR",.F.) + "' "     // Somente o que ainda não foi gerado bordero
    // AJUSTE (16/09/2026, orientação Eder Celestino): titulo com instrucao
    // de Pedido de Baixa/Cancelamento ja enviada (E1_INSTR1="02", gravada
    // em U_C68GERIN/F0121303.PRW) NAO pode voltar a entrar em bordero -
    // sem essa checagem, o job reincluia o titulo assim que o vinculo era
    // removido pelo cancelamento, gerando loop (remove -> reinclui -> ...).
    cQuery += "   AND ( E1_INSTR1 IS NULL OR E1_INSTR1 NOT IN ('02','12') ) "

    cQuery += "   AND E1_SITUACA NOT IN ('B','E','I','R') "                     // Situações específicas
    // 001075 - os dados bancarios do titulo (E1_XBANCO/E1_XAGENCI/E1_XNUMCON/E1_XDVCTA/E1_XSUBCON)
    // deixam de ser pre-requisito: a configuracao vem da P36 (filial origem + carteira) e o
    // programa sincroniza esses campos depois de validar (fCfgBco). Obrigatorios: filial origem,
    // carteira (E1_XCONVEN) e nosso numero (E1_NUMBCO, acima).
    cQuery += "   AND E1_XCONVEN  <> ' ' "                                      // 001075 - sem carteira nao processa
    cQuery += "   AND E1_XBLQREC  <> 'A'  "                                     //Chamado 000404 -- NAO PROCESSAR BLOQ = A
    cQuery += "   AND E1_FILORIG  = '"+cFilAnt+"' "                             //Chamado 000401

    // MIT044/GAP019 (ID068) - 3.02: elegibilidade bancaria passa a validar a regra
    // cadastrada na CAOAZ08 (Z08), em vez de considerar toda a lista fixa elegivel.
    // 001075 - o banco da regra Z08 passa a vir da configuracao ativa da P36 da carteira
    // (com a conta validada na SA6), e nao mais dos campos E1_X* do titulo.
    // Chamado 001078 - a regra e a da forma de pagamento do titulo (Z08_TPBC = E1_XFORMA, como na
    // BuscaZ08) e precisa estar com Gera Banco = 1-Sim: com 2-Nao nao vai para o banco (job ou manual).
    cQuery += "   AND EXISTS ( SELECT 1 FROM " + RetSqlName("P36") + " P36 " + ;
              "                 INNER JOIN " + RetSqlName("SA6") + " SA6 " + ;
              "                   ON  SA6.A6_FILIAL  = '" + xFilial("SA6") + "' " + ;
              "                   AND TRIM(SA6.A6_COD)     = TRIM(P36.P36_BANCO) " + ;
              "                   AND TRIM(SA6.A6_AGENCIA) = TRIM(P36.P36_AGENCI) " + ;
              "                   AND TRIM(SA6.A6_NUMCON)  = TRIM(P36.P36_CONTA) " + ;
              "                   AND SA6.D_E_L_E_T_ = ' ' " + ;
              "                 INNER JOIN " + RetSqlName("Z08") + " Z08 " + ;
              "                   ON  Z08.D_E_L_E_T_ = ' ' " + ;
              "                   AND Z08_EMP     = SE1.E1_FILIAL "  + ;
              "                   AND Z08_TIPDOC  = SE1.E1_XTPSAP "  + ;
              "                   AND TRIM(Z08_BCO) = TRIM(P36.P36_BANCO) "  + ;
              "                   AND Z08_BCOEMP  = SA6.A6_XBCOEM "  + ;
              "                   AND Z08_TPPAGD  = SE1.E1_XCONVEN "  + ;       // campo rotulado "MP" no SX3, mas guarda a carteira (L/Y/D/B)
              "                   AND Z08_TPBC    = SE1.E1_XFORMA "   + ;       // Chamado 001078
              "                   AND Z08_GERBCO  = '1' "             + ;       // Chamado 001078
              "                 WHERE P36.D_E_L_E_T_ = ' ' " + ;
              "                   AND P36.P36_FILIAL = '" + xFilial("P36") + "' " + ;
              "                   AND P36.P36_ATIVO  = 'S' " + ;
              "                   AND TRIM(P36.P36_CARTEI) = TRIM(SE1.E1_XCONVEN) ) "

Return cQuery

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCriaCols
Define e cria a estrutura de colunas para o browse de marcação (FWMarkBrowse).
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Adicionadas novas colunas de visualização.
@type function
@return aColunas, Array, Array de objetos FWBrwColumn para o browse.
/*/
//-----------------------------------------------------------------------------
Static Function fCriaCols()
	Local nAtual   As Number
	Local aColunas As Array
	Local aEstrut  As Array
	Local oColumn  As Object
	nAtual   := 0
	aColunas := {}
	aEstrut  := {}

	aAdd(aEstrut, { 'E1_FILORIG', 'Filial'      , 'C', GetSx3Cache("E1_FILORIG","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_FILIAL' , 'Empresa'     , 'C', GetSx3Cache("E1_FILIAL"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XDIVIS' , 'Divisao'     , 'C', GetSx3Cache("E1_XDIVIS" ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_PREFIXO', 'Prefixo'     , 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_NUM'    , 'Numero'      , 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_TIPO'   , 'Tipo'        , 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_PARCELA', 'Parcela'     , 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_CLIENTE', 'Cod. Cliente', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_LOJA'   , 'Loja'        , 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNOME'  , 'Nome Cliente', 'C', GetSx3Cache("A1_NOME"  ,"X3_TAMANHO") , 0, ''})
	aAdd(aEstrut, { 'E1_EMISSAO', 'Emissao'     , 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_VALOR'  , 'Valor'       , 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2, '@E 9,999,999,999,999.99'})
	aAdd(aEstrut, { 'E1_BAIXA'  , 'Dt. Baixa'   , 'D', GetSx3Cache("E1_BAIXA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNUMATR', 'Num. Apolice', 'C', GetSx3Cache("E1_XNUMATR" ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XREFER' , 'Referencia'  , 'C', GetSx3Cache("E1_XREFER"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XTPSAP' , 'Tp. SAP'     , 'C', GetSx3Cache("E1_XTPSAP"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'RECSE1'    , 'RECSE1'      , 'N', 15, 0, ''})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasTmp + '->' + aEstrut[nAtual][1] +'}'))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		aAdd(aColunas, oColumn)
	Next
Return aColunas
//-----------------------------------------------------------------------------
/*/{Protheus.doc} fProces68
Percorre os registros marcados na tabela temporária e executa a operação
de estorno ou exclusão apropriada, gerando um log ao final.
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc e variáveis.
@type function
/*/
//-----------------------------------------------------------------------------
User Function fProces68()
	//--- Declaração de Variáveis ---
	Local aArea     As Array
	Local aGrupos   As Array

    Private lMsHelpAuto 	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.

	aArea       := FWGetArea()
	aGrupos     := {}

    // 001075 - execucao manual usa os mesmos criterios do job: configuracao bancaria
    // pela P36 (filial origem + carteira) validada na SA6/SEE, agrupamento por
    // filial origem + carteira + banco + agencia + conta + subconta, situacao de
    // cobranca simples na FINA060 e nenhum bordero com numero vazio (antes era um
    // item por titulo em aBords, AUTSITUACA = E1_SITUACA "0" e AUTSUBCONTA em branco)
    aGrupos := fMontaGrp(oMarkBrowse:Mark())
    fGeraGrp(aGrupos)

    //Fecha MArkBrowse
	oDlgMark1:End()

	FWRestArea(aArea)

Return
//-----------------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Define o menu de botões (Ações Relacionadas) para o browse de estornos.
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc.
@type function
@return aRotina, Array, Array com as definições de menu.
/*/
//-----------------------------------------------------------------------------
Static Function MenuDf()

	Local aRotina As Array
	aRotina := {}

	ADD OPTION aRotina TITLE 'Processa Borderô'  ACTION 'U_fProces68'     OPERATION 2 ACCESS 0
Return aRotina
/*/{Protheus.doc} CAOA68            
            Controle de Títulos CNAB     
            
@author     Alexandre Caetano 
@since      
@param      cMsg    ,character  ,Mensagem que será impressa no console
@version    12.1.2410
/*/
Static Function fMsgConsole( cMsg   as character)
    Default cMsg    := ""    
    Conout(cMsg)
Return(.t.)
/*/{Protheus.doc} CAOA68            
            Controle de Títulos CNAB     
            
@author     Alexandre Caetano 
@since      
@param      cMsg    ,character  ,Mensagem que será impressa no console
@version    12.1.2410
/*/
Static Function CriaArqTMP()
    Local aCampos       As Array
    
    aCampos             := {}

    //Adiciona as colunas que serão criadas na temporária
	aAdd(aCampos, { 'OK'		, 'C', 2, 0})
	aAdd(aCampos, { 'E1_FILORIG', 'C', GetSx3Cache("E1_FILORIG","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_FILIAL'	, 'C', GetSx3Cache("E1_FILIAL" ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XDIVIS'	, 'C', GetSx3Cache("E1_XDIVIS" ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_PREFIXO', 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_NUM'	, 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_TIPO'	, 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_PARCELA', 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_CLIENTE', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_LOJA'	, 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XNOME'	, 'C', GetSx3Cache("A1_NOME"   ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_EMISSAO', 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_VALOR'	, 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2})
	aAdd(aCampos, { 'E1_BAIXA',   'D', GetSx3Cache("E1_BAIXA",  "X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XNUMATR', 'C', GetSx3Cache("E1_XNUMATR","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XREFER',  'C', GetSx3Cache("E1_XREFER", "X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XTPSAP',  'C', GetSx3Cache("E1_XTPSAP", "X3_TAMANHO"), 0})
	aAdd(aCampos, { 'RECSE1'	, 'N', 15                                    , 0})
	aAdd(aCampos, { 'E1_XCONVEN', 'C', GetSx3Cache("E1_XCONVEN","X3_TAMANHO"), 0}) // Chamado 001078
	aAdd(aCampos, { 'E1_SALDO'	, 'N', GetSx3Cache("E1_SALDO"  ,"X3_TAMANHO"), 2}) // Chamado 001078

	cAliasTmp   := GetNextAlias()

    oTempTable:= FWTemporaryTable():New(cAliasTmp)
	oTempTable:SetFields( aCampos )
	oTempTable:Create()

Return()

/* ----------------------------------------------------------------------
User Function CAO68PRET
MIT044/GAP019 (ID068) - 3.05: aciona manualmente o processamento de
retorno CNAB (FINA205), em carater de contingencia/reprocessamento,
fora da janela do Schedule padrao.
@type   Function
@author Wanderley M Silva
@since  13/08/2026
@history 25/11/2026; Wanderley M Silva; Chamado 001021 (ID213 FEBA) - a FINA205
         so processa quando recebe o array de parametros do Schedule e
         executa RpcSetEnv: chamada sem array dentro da sessao, saia na
         validacao sem processar nada e a tela informava sucesso. Passa a
         disparar a FINA205 em thread propria (StartJob de U_C68RETJB),
         com a mesma preparacao de ambiente do U_CAO68JB.
---------------------------------------------------------------------- */
User Function CAO68PRET()

	If FWAlertYesNo("Deseja acionar agora o processamento do retorno bancário (FINA205)?"+CRLF+;
	            "Utilize apenas em caráter de contingência/reprocessamento.", "CAOA68 - Processar Retorno")

		// Chamado 001021 - a FINA205 so processa com o array do Schedule e
		// executa RpcSetEnv, por isso roda em thread propria (U_C68RETJB).
		// Antes, testa a mesma trava da FINA205 (LockByName("FINA205",.T.,.T.))
		// para avisar se o retorno desta filial ja esta em processamento.
		If !LockByName("FINA205", .T., .T.)
			FWAlertWarning("O retorno bancário desta filial já está em processamento (Schedule ou outra contingência)."+CRLF+;
			               "Aguarde o término e confira o resultado no xCADZI0.", "CAOA68 - Processar Retorno")
		Else
			UnLockByName("FINA205", .T., .T.)

			StartJob("U_C68RETJB", GetEnvServer(), .F., cEmpAnt, cFilAnt, cUserName)

			FWAlertSuccess("Processamento do retorno CNAB enviado para execução em segundo plano."+CRLF+;
			               "Confira o resultado no xCADZI0 em alguns minutos.", "CAOA68 - Processar Retorno")
		EndIf

	EndIf

Return

/* ----------------------------------------------------------------------
User Function C68RETJB
Chamado 001021 (ID213 FEBA) - executa a FINA205 (retorno CNAB a receber) em
thread propria, disparada pela contingencia U_CAO68PRET.
Prepara o ambiente como o U_CAO68JB (usuario/senha FS_RPCUSER e
FS_RPCPASSWORD do appserver.ini, modulo FIN): a FINA205 valida a licenca
do SIGAFIN (AmIIn) antes do proprio RpcSetEnv. Em seguida chama a
FINA205 com o array {empresa, filial}, que e o que ela exige para
processar (sem array ela sai sem processar).
@param  cEmp     Empresa
@param  cFil     Filial
@param  cUsrOri  Usuario que acionou a contingencia (somente para log)
@type   Function
@author Wanderley M Silva
@since  25/11/2026
---------------------------------------------------------------------- */
User Function C68RETJB(cEmp, cFil, cUsrOri)
	Local cUserLoc := ""
	Local cSenhLoc := ""

	Default cEmp    := ""
	Default cFil    := ""
	Default cUsrOri := ""

	If Empty(cEmp) .Or. Empty(cFil)
		Conout("[CAOA68 > C68RETJB] Empresa/filial nao informadas - retorno CNAB nao processado.")
		Return Nil
	EndIf

	cUserLoc := GetSrvProfString("FS_RPCUSER", "")
	cSenhLoc := GetSrvProfString("FS_RPCPASSWORD", "")

	RpcSetEnv(cEmp, cFil, cUserLoc, cSenhLoc, "FIN")

	Conout("[CAOA68 > C68RETJB] Inicio do retorno CNAB (FINA205) - empresa " + cEmp + " filial " + cFil + ;
	       " - acionado por " + IIf(Empty(cUsrOri), "usuario nao identificado", AllTrim(cUsrOri)) + " - " + FWTimeStamp(2))

	FINA205({cEmp, cFil})

	Conout("[CAOA68 > C68RETJB] Fim do retorno CNAB (FINA205) - empresa " + cEmp + " filial " + cFil + " - " + FWTimeStamp(2))

	RpcClearEnv()

Return Nil


//-----------------------------------------------------------------------------
/*/{Protheus.doc} CAO68FIL
Programa desenvolvido para realizar filtro avançado no Funções 
Contas a Receber
@type function
@author Edson Bella - TOTVS
@since 11/12/2025
@version 2.0
/*/
//-----------------------------------------------------------------------------
User Function CAO68FIL()
	//--- Declaração de Variáveis ---
	Local aArea    As Array
	Local aPergs   As Array
	Local aRet         := {}

	//--- Inicialização de Variáveis ---
	aArea    := FWGetArea()
	aPergs   := {}

    Private xPar1    As Character
	Private _aParInf 	:= {}
	Private cProFilFil	:= ""
	Private c1Avancado  := ""
	Private c1CpAvanc   := ""
	Private c2Avancado  := ""
	Private c2CpAvanc   := ""
	Private c3Avancado  := ""
	Private c3CpAvanc   := ""
	Private c4Avancado  := ""
	Private c4CpAvanc   := ""
	Private c5Avancado  := ""
	Private c5CpAvanc   := ""
	Private c6Avancado  := ""
	Private c6CpAvanc   := ""
    Private cFiltro
    
	//Adicionando os parametros do ParamBox
	aAdd(aPergs, {3,"Filtro Avançado 1:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 2:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 3:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 4:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 5:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 6:", 2, {"Sim","Não"},80,"",.F.})

	If ParamBox(aPergs, "Informe os parametros", @aRet , , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)
		fCriaFil()
	EndIf


Return cFiltro
//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCriaFil
Executa a query SQL apropriada com base na seleção do usuário e popula a
tabela temporária usada no browse.
@author Edson Bella - TOTVS
@since 03/12/2025
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fCriaFil()
	//--- Declaração de Variáveis ---
	Local cFiltroFil As Character

	cFiltroFil	:= ""

    IF MV_PAR01 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAO68FAV('1')
    EndIF
    IF MV_PAR02 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAO68FAV('2')
    EndIF
    IF MV_PAR03 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAO68FAV('3')
    EndIF
    IF MV_PAR04 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAO68FAV('4')
    EndIF
    IF MV_PAR05 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAO68FAV('5')
    EndIF
    IF MV_PAR06 = 1
        cFiltroFil	+= If(!Empty(cFiltroFil), " .And. ", "") + U_CAO68FAV('6')
    EndIF

	oBrowse:SetFilterDefault( cFiltroFil )
   	oBrowse:Refresh()


Return

/* ----------------------------------------------------------------------
User Function CAO68FAV
MIT044/GAP019 (ID068) - 3.05: Filtro Avancado CAOA - permite colar uma
lista de titulos, nosso numero ou borderos (um valor por linha) para
filtrar o browse da CAOA68 em massa.
Baseado no padrao fFilAvanc/fGrvFilAdv do ZCREXECREL.prw.
@type   Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
User Function CAO68FAV(cStr)
	Local oDlgFAv
	Local oComboFAv
	Local oMemoFAv
	Local cFilAdv    := ""
    Local cFilAdv2   := ""
	Local aOpcCpo    := {"Nro. Titulo ","Prefixo","Status","DT Ger. Reg.","Nro Bordero","Cod. Banco","Cod Carteira","Matricula","Tipo CAOA","Cliente","Instrucao","Nosso Nro","Data Bordero"}
	Local aCpoReal   := {"Z20_TITULO","Z20_PREFIX","Z20_STATUS","Z20_DTGERA","Z20_BORD","Z20_BANCO","Z20_CARTEI","Z20_NUMATR","Z20_TPCAOA","Z20_CLIENT","Z20_INSTR1","Z20_NUMBCO","Z20_DTBORD"}
	Local cStatSel   := aOpcCpo[1]

	DEFINE MSDIALOG oDlgFAv FROM 05,10 TO 455,560 TITLE "Filtro Avançado CAOA " + cStr PIXEL

	@ 010,010 TO 200,270 LABEL "" OF oDlgFAv PIXEL

	@ 020, 015 SAY "Campo:" SIZE 070, 010 OF oDlgFAv PIXEL
	@ 030, 015 MSCOMBOBOX oComboFAv VAR cStatSel ITEMS aOpcCpo SIZE 120, 011 OF oDlgFAv PIXEL

	@ 050, 015 SAY "Lista (um valor por linha):" SIZE 120, 010 OF oDlgFAv PIXEL
	@ 060, 015 GET oMemoFAv VAR cFilAdv OF oDlgFAv MEMO SIZE 245,120 PIXEL

	TButton():New(190, 230, "Aplicar", oDlgFAv, {|| cFilAdv2:= fAplicaFAv(cFilAdv, aCpoReal[Max(1, aScan(aOpcCpo, {|x| x == cStatSel}))], oDlgFAv) }, 040,011, ,,,.T.,,,,,,)
	//TButton():New(190, 190, "Limpar Filtro", oDlgFAv, {|| fLimpaFAv(oDlgFAv) }, 040,011, ,,,.T.,,,,,,)

	ACTIVATE MSDIALOG oDlgFAv CENTERED

Return(cFilAdv2)

/* ----------------------------------------------------------------------
Static Function fAplicaFAv
Monta uma clausula .Or. de igualdade (AllTrim(campo)=='valor') a partir
do texto colado (um valor por linha) e aplica como filtro adicional no
browse da CAOA68 via SetFilterDefault.

CORRECAO (08/09/2026): a versao anterior montava a clausula no formato
SQL "campo IN ('v1','v2')". Esse browse (Z20 via CAOA68) usa o caminho
NATIVO de filtro do FWBrowse (DbSetFilter compilado via macro AdvPL,
no lugar de TCSqlSetFilter) - confirmado por THREAD ERROR em producao/
desenvolvimento: "invalid macro source (SSYacc0105e: Error token
failed, no valid token)" ao tentar compilar "Z20_TITULO IN (...)" como
bloco de codigo AdvPL. "IN" nao e operador valido em expressao AdvPL/
xBase (e sintaxe SQL) - so funciona quando o filtro realmente passa
pelo TCSqlSetFilter, o que NAO e o caso aqui. A cadeia .Or. com
AllTrim()== e valida tanto para compilacao nativa quanto evita
problemas de largura fixa do campo (AllTrim dos dois lados).
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fAplicaFAv(cFilAdv, cCampo, oDlgFAv)
	Local aTxt      := {}
	Local cAvancado := ""
	Local nI

	If Empty(AllTrim(cFilAdv))
		MsgInfo("Informe ao menos um valor na lista.", "Filtro Avançado")
		Return
	EndIf

    aTxt := StrTokArr(cFilAdv, Chr(13)+Chr(10))

	For nI := 1 To Len(aTxt)
		If !Empty(AllTrim(aTxt[nI]))
            If GetSX3Cache(cCampo, "X3_TIPO") == "D"
                dDataTmp:= CTOD(AllTrim(aTxt[nI]))
                cDataTmp:= DTOS(dDataTmp)
                cAvancado += If(!Empty(cAvancado), " .Or. ", "") + "DTOS(" + cCampo + ") == '" + cDataTmp + "'"
			Else
                cAvancado += If(!Empty(cAvancado), " .Or. ", "") + "AllTrim(" + cCampo + ") == '" + AllTrim(aTxt[nI]) + "'"
            EndIf
		EndIf
	Next nI

	If Empty(cAvancado)
		MsgInfo("Nenhum valor válido encontrado na lista.", "Filtro Avançado")
	EndIf

	oDlgFAv:End()

Return(cAvancado)

/* ----------------------------------------------------------------------
Static Function fLimpaFAv
Remove o filtro avancado aplicado, voltando o browse ao estado padrao.
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fLimpaFAv(oDlgFAv)

	oBrowse:SetFilterDefault("")
	oBrowse:Refresh()

	oDlgFAv:End()

Return

/* ----------------------------------------------------------------------
User Function CAO68CANC
MIT044/GAP019 (ID068) - 3.05: Cancelar Bordero - remove o vinculo de
bordero do titulo posicionado na Z20, devolvendo-o para carteira
(situacao 0) via Transferencia nativa da FINA060 (U_C68CANCT).
Nao permite cancelamento apos confirmacao do banco (Z20_STATUS >= 4).
@history 16/11/2026; Wanderley M Silva; Correcoes para uso pela tela:
         cUserExec inexistente fora do job, FI2 de baixa indevida
         (lGrvFI2=.F.), transacao unica SE1+Z20, conferencia da situacao
         apos a transferencia, bloqueio de titulos em cancelamento (02/12)
         e tratamento de titulo fora de bordero com situacao <> 0.
@history 17/11/2026; Wanderley M Silva; Permite retirar do bordero o
         titulo com Entrada Rejeitada no retorno (status 5 + E1_INSTR2
         03/24).
@type   Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
User Function CAO68CANC()
	Local aArea    := FWGetArea()
	Local cStatus  := AllTrim(Z20->Z20_STATUS)
	Local cTitulo  := Z20->Z20_TITULO
	Local cParcel  := Z20->Z20_PARCEL
	Local cPrefix  := Z20->Z20_PREFIX
	Local cTipo    := Z20->Z20_TIPO
	Local cBorAnt  := AllTrim(Z20->Z20_BORD)
	Local cArqAnt  := AllTrim(Z20->Z20_ARQCNA)
	Local nRecZ20  := Z20->(Recno())
	Local nRecSE1  := 0
	Local cChave   := AllTrim(cPrefix) + "/" + AllTrim(cTitulo) + "/" + AllTrim(cParcel)
	Local lTransf  := .F.
	Local lOk      := .F.
	Local cErro    := ""
	Local aLog     := {}
	Local nI       := 0
	Local lEntRej  := .F.

	// 1. Localiza o titulo no Contas a Receber
	SE1->(DbSetOrder(1)) // E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
	If !SE1->(MsSeek(Z20->Z20_FILIAL + cPrefix + cTitulo + cParcel + cTipo))
		FWAlertError("Título " + cChave + " não localizado no Contas a Receber.", "CAOA68 - Cancelar Borderô")
		FWRestArea(aArea)
		Return
	EndIf
	nRecSE1 := SE1->(Recno())

	// 2. Validacoes de bloqueio
	// 17/11/2026 - Entrada Rejeitada pelo banco (retorno 03/24 -> status 5,
	// E1_INSTR2 03/24) pode sair do bordero: o titulo nao foi registrado.
	lEntRej := cStatus == "5" .And. AllTrim(SE1->E1_INSTR2) $ "03|24"

	If cStatus >= "4" .And. !lEntRej
		Help(, , "CAO68CANC", , "Título já possui confirmação bancária (Registrado Banco ou superior)."+CRLF+;
			"Não é possível cancelar o borderô diretamente - utilize a instrução de Pedido de Baixa/Cancelamento.", 1, 0, , , , , , {"Consulte a rotina de Cancelamento (FINA151)."})
		FWRestArea(aArea)
		Return
	EndIf

	If AllTrim(SE1->E1_INSTR1) $ "02|12"
		FWAlertWarning("O título " + cChave + " está em fluxo de cancelamento (instrução " + AllTrim(SE1->E1_INSTR1) + ")." + CRLF + ;
			"Ele não pode voltar para borderô.", "CAOA68 - Cancelar Borderô")
		FWRestArea(aArea)
		Return
	EndIf

	If SE1->E1_SALDO <= 0
		FWAlertError("O título " + cChave + " não possui saldo em aberto.", "CAOA68 - Cancelar Borderô")
		FWRestArea(aArea)
		Return
	EndIf

	// Transfere se ainda estiver em bordero OU fora dele mas sem voltar para carteira (situacao <> 0)
	lTransf := !Empty(SE1->E1_NUMBOR) .Or. AllTrim(SE1->E1_SITUACA) <> "0"

	If !lTransf .And. cStatus == "1"
		FWAlertInfo("O título " + cChave + " já está fora de borderô e em carteira. Nada a fazer.", "CAOA68 - Cancelar Borderô")
		FWRestArea(aArea)
		Return
	EndIf

	// 3. Confirmacao
	If lEntRej
		If !FWAlertYesNo("O banco REJEITOU a entrada do título " + cChave + " (ocorrência " + AllTrim(SE1->E1_INSTR2) + ")" + ;
				IIf(Empty(cBorAnt), "", " - borderô " + cBorAnt) + "." + CRLF + CRLF + ;
				"Deseja retirar o título do borderô e devolvê-lo para carteira para corrigir e reenviar?", "CAOA68 - Cancelar Borderô")
			FWRestArea(aArea)
			Return
		EndIf
	ElseIf cStatus == "3"
		If !FWAlertYesNo("O título <b>" + cChave + "</b> já possui remessa CNAB gerada" + ;
				IIf(Empty(cBorAnt), "", " (Borderô <b>" + cBorAnt + "</b>)") + ".<br><br>" + ;
				"<b><font color='#B00000'>ATENÇÃO:</font></b><br>" + ;
				"Antes de continuar, confirme que a remessa CNAB <b>não foi enviada ao banco</b> " + ;
				"ou que o banco <b>rejeitou o registro</b> do título.<br><br>" + ;
				"Caso o título já esteja registrado no banco, sua remoção do borderô poderá permitir " + ;
				"a geração de uma nova remessa, ocasionando <b>duplicidade de registro ou cobrança</b>.<br><br>" + ;
				"<b>Deseja realmente remover o título do borderô e devolvê-lo à carteira?</b>", ;
				"CAOA68 - Remover Título do Borderô")


			FWRestArea(aArea)
			Return
		EndIf
	Else
		If !FWAlertYesNo("Deseja realmente remover o título " + cChave + ;
				IIf(Empty(cBorAnt), "", " do borderô " + cBorAnt) + " e devolvê-lo à carteira?", ;
				"CAOA68 - Remover Título do Borderô")
			FWRestArea(aArea)
			Return
		EndIf
	EndIf

	// 4. Transferencia (FINA060) + atualizacao da Z20 numa unica transacao
	Begin Transaction

		lOk := .T.

		If lTransf
			// .F. = nao grava FI2 de pedido de baixa (nenhuma rotina enviaria essa instrucao)
			lOk := U_C68CANCT(cPrefix, cTitulo, cParcel, cTipo, .F.)

			If !lOk
				aLog := GetAutoGRLog()
				For nI := 1 To Len(aLog)
					cErro += AllTrim(aLog[nI]) + CRLF
				Next nI
				DisarmTransaction()
			Else
				// Confere se o titulo realmente voltou para carteira
				SE1->(DbGoTo(nRecSE1))
				If !Empty(SE1->E1_NUMBOR) .Or. AllTrim(SE1->E1_SITUACA) <> "0"
					lOk   := .F.
					cErro := "Após a transferência o título ficou com borderô '" + AllTrim(SE1->E1_NUMBOR) + ;
					         "' e situação '" + AllTrim(SE1->E1_SITUACA) + "' (esperado: sem borderô e situação 0)."
					DisarmTransaction()
				EndIf
			EndIf
		EndIf

		If lOk
			SE1->(DbGoTo(nRecSE1))
			Z20->(DbGoTo(nRecZ20))
			fAtuZ20Canc(cBorAnt, cArqAnt)
		EndIf

	End Transaction

	// 5. Retorno ao usuario
	Z20->(DbGoTo(nRecZ20))

	If lOk
        
		FWAlertSuccess("Título <b>" + cChave + "</b> removido do borderô <b>" + IIf(Empty(cBorAnt), "", " " + cBorAnt) + ;
			"</b> e devolvido para <b>Carteira 0</b>.<br><br>" + ;
			"Para gerar uma nova remessa bancária, preencha o <b>Nosso Número</b> no título, na rotina <b>Contas a Receber</b>.", ;
			"CAOA68 - Remover Título do Borderô")

	Else
		FWAlertError("Não foi possível remover o título <b>" + cChave + "</b> do borderô. Nada foi alterado." + CRLF + CRLF + ;
			IIf(Empty(cErro), "Sem detalhe do erro.", cErro), "CAOA68 - Remover Título do Borderô")
	EndIf    

	oBrowse:Refresh()
	FWRestArea(aArea)

Return

/* ----------------------------------------------------------------------
User Function C68CANCT
Remove o titulo do bordero via Transferencia nativa da FINA060
(operacao 2, transferindo para carteira "0" - banco/agencia/conta e
nosso numero em branco). Array validado com base no ponto de
integracao nativo GRR (changeCollectionStatus) e documentacao TDN.
PROMOVIDA para User Function em 20/08/2026 para reaproveitamento
a partir de outros fontes (ex: F040BLQ.PRW).
@type   Function
@author Wanderley M Silva
@since  13/08/2026
@param  cNumBco Nosso Numero a manter (opcional; vazio = limpa, como antes)
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - parametro opcional cNumBco: a Nova Remessa da FEBA (F0121309) devolve o titulo rejeitado para a carteira mantendo o Nosso Numero (AUTNUMBCO - padrao:FINA060.PRX:816, :1717). Chamadas antigas nao mudam.
---------------------------------------------------------------------- */
User Function C68CANCT(cPrefixo, cNum, cParcela, cTipo, lGrvFI2, cNumBco)
	Local aBill := {}

    Default lGrvFI2 := .T.
    Default cNumBco := ""	// Chamado 001021 - Nova Remessa da FEBA

	AAdd(aBill, {"E1_PREFIXO",   cPrefixo,                                  Nil})
	AAdd(aBill, {"E1_NUM",       cNum,                                      Nil})
	AAdd(aBill, {"E1_PARCELA",   cParcela,                                  Nil})
	AAdd(aBill, {"E1_TIPO",      cTipo,                                     Nil})
	AAdd(aBill, {"AUTDATAMOV",   dDataBase,                                 Nil})
	AAdd(aBill, {"AUTBANCO",     PadR("", GetSX3Cache("A6_COD", "X3_TAMANHO")),             Nil})
	AAdd(aBill, {"AUTAGENCIA",   PadR("", GetSX3Cache("A6_AGENCIA", "X3_TAMANHO")),         Nil})
	AAdd(aBill, {"AUTCONTA",     PadR("", GetSX3Cache("A6_NUMCON", "X3_TAMANHO")),          Nil})
	AAdd(aBill, {"AUTSITUACA",   PadR("0", GetSX3Cache("E1_SITUACA", "X3_TAMANHO")),        Nil})
	AAdd(aBill, {"AUTNUMBCO",    PadR(cNumBco, GetSX3Cache("E1_NUMBCO", "X3_TAMANHO")),     Nil})	// Chamado 001021 - vazio = limpa (como antes)
	AAdd(aBill, {"AUTGRVFI2",    lGrvFI2,                                   Nil})

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	MsExecAuto({|nOperation, aBill| FINA060(nOperation, aBill)}, 2, aBill)   // 2 = Transferencia

Return !lMsErroAuto

/* ----------------------------------------------------------------------
Static Function fAtuZ20Canc
Atualiza a Z20 (posicionada) apos a retirada do bordero: volta o status
para "1" (Pendente), limpa os dados da remessa anterior e registra no
Z20_LOG o bordero e o arquivo cancelados, preservando a rastreabilidade.
Espera a SE1 posicionada no titulo (ja transferido).
@history 16/11/2026; Wanderley M Silva; cUserName no lugar de cUserExec
         (inexistente fora do job), limpeza dos dados da remessa anterior
         e registro do arquivo cancelado no log.
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fAtuZ20Canc(cBorAnt, cArqAnt)
	Local aArea := GetArea()

	Default cArqAnt := ""

	RecLock("Z20", .F.)
		Z20->Z20_LOG    := AllTrim(Z20->Z20_LOG) + CRLF + ;
			"Retirado do borderô " + IIf(Empty(cBorAnt), "(sem borderô)", cBorAnt) + ;
			IIf(Empty(cArqAnt), "", " / arquivo " + cArqAnt) + ;
			" e devolvido para carteira em " + DtoC(Date()) + " " + Time() + " por " + AllTrim(cUserName)
		Z20->Z20_BORD   := Space(Len(Z20->Z20_BORD))
		Z20->Z20_ARQCNA := Space(Len(Z20->Z20_ARQCNA))
		Z20->Z20_XDIRRE := Space(Len(Z20->Z20_XDIRRE))
		Z20->Z20_NUMBCO := SE1->E1_NUMBCO      // reflete o titulo apos a transferencia
		Z20->Z20_STATUS := "1"
	Z20->(MsUnLock())

	RestArea(aArea)

Return

//---------------------------------------------------------------------- */
/*/{Protheus.doc} U_CAOAGI1
Grava a última instrução bancária enviada ao banco no campo E1_INSTR1
da SE1, conforme código de movimento CNAB 400 Bradesco (MIT044).

@param cAlias   Alias posicionado no registro da SE1 a atualizar
@param cCodInst Código de instrução (2 dígitos): "01" Remessa,
                "02" Pedido de Baixa, "06" Alteração de Vencimento
@return lRet    .T. se gravou com sucesso
/*/
//---------------------------------------------------------------------- */
User Function CAOAGI1(cAlias, cCodInst)
Local lRet := .F.

    If Empty(cCodInst) .Or. Len(cCodInst) != 2
        Return .F.
    EndIf

    If (cAlias)->(FieldPos("E1_INSTR1")) > 0
        RecLock(cAlias, .F.)
        (cAlias)->E1_INSTR1 := cCodInst
        (cAlias)->(MsUnLock())
        lRet := .T.
    EndIf

Return lRet

/* ----------------------------------------------------------------------
User Function CAO68ELE
Tela com títulos elegíveis a borderô e diagnóstico de não conformidades.
Abre em janela modal separada para não sobrepor o browse principal da Z20.
@history 16/11/2026; Wanderley M Silva; Diagnostico alinhado ao job:
         passa a exibir titulos que ja possuem Z20 (reenvio), nosso numero
         vira coluna de diagnostico, P36/SA6 avaliadas pela filial de origem
         do titulo e nova coluna de conferencia da chave completa da P36
         (carteira+banco+agencia+conta+subconta), como no RetDadBco.
@type   Function
@author Seu Nome
@since  23/09/2026
---------------------------------------------------------------------- */
User Function CAO68ELE()
	Local aArea      := SE1->( FWGetArea() )
	Local cEmpSE1    := xFilial("SE1")
	Local cCondP36   := fCondFil("P36.P36_FILIAL", "P36")
	Local cCondSA6   := fCondFil("SA6.A6_FILIAL" , "SA6")
	Local cExP36     := ""
	Local cExP36Ch   := ""
	Local cExZ08     := ""
	Local cExSEE     := ""
	Local aTamanho   := MsAdvSize()
	Local oDlgEle

	Private cAliasEle := GetNextAlias()
	Private oBrwEle   := Nil
	Private aColunas  := {}
	Private cQuery    := ""

	// --- Subconsultas de diagnostico (mesmas regras do fPopula / RetDadBco) ---

	// Carteira ativa na P36 da filial de origem do titulo
	cExP36 := "EXISTS (SELECT 1 FROM " + RetSqlName("P36") + " P36 " + ;
	          " WHERE P36.D_E_L_E_T_ = ' ' AND " + cCondP36 + ;
	          "   AND P36.P36_CARTEI = SE1.E1_XCONVEN AND P36.P36_ATIVO = 'S')"

	// Chave completa da P36 (carteira+banco+agencia+conta+subconta)
	cExP36Ch := "EXISTS (SELECT 1 FROM " + RetSqlName("P36") + " P36 " + ;
	            " WHERE P36.D_E_L_E_T_ = ' ' AND " + cCondP36 + ;
	            "   AND P36.P36_CARTEI = SE1.E1_XCONVEN " + ;
	            "   AND TRIM(P36.P36_BANCO)  = TRIM(SE1.E1_XBANCO) " + ;
	            "   AND TRIM(P36.P36_AGENCI) = TRIM(SE1.E1_XAGENCI) " + ;
	            "   AND TRIM(P36.P36_CONTA)  = TRIM(SE1.E1_XNUMCON) " + ;
	            "   AND TRIM(P36.P36_SUBCTA) = TRIM(SE1.E1_XSUBCON))"

	// Regra Z08 + conta SA6 da filial de origem (Chamado 001078 - forma do titulo e Gera Banco = 1-Sim)
	cExZ08 := "EXISTS (SELECT 1 FROM " + RetSqlName("Z08") + " Z08 " + ;
	          " INNER JOIN " + RetSqlName("SA6") + " SA6 ON SA6.D_E_L_E_T_ = ' ' AND " + cCondSA6 + ;
	          "   AND SA6.A6_COD = SE1.E1_XBANCO AND SA6.A6_AGENCIA = SE1.E1_XAGENCI AND SA6.A6_NUMCON = SE1.E1_XNUMCON " + ;
	          " WHERE Z08.D_E_L_E_T_ = ' ' AND Z08_EMP = SE1.E1_FILIAL AND Z08_TIPDOC = SE1.E1_XTPSAP " + ;
	          "   AND Z08_BCO = SE1.E1_XBANCO AND Z08_BCOEMP = SA6.A6_XBCOEM AND Z08_TPPAGD = SE1.E1_XCONVEN " + ;
	          "   AND Z08_TPBC = SE1.E1_XFORMA AND Z08_GERBCO = '1')"

	// Parametro de banco na SEE (mesma chave do RetDadBco: EE_FILIAL = E1_FILIAL)
	cExSEE := "EXISTS (SELECT 1 FROM " + RetSqlName("SEE") + " SEE " + ;
	          " WHERE SEE.D_E_L_E_T_ = ' ' AND SEE.EE_FILIAL = SE1.E1_FILIAL " + ;
	          "   AND TRIM(SEE.EE_CODIGO)  = TRIM(SE1.E1_XBANCO) " + ;
	          "   AND TRIM(SEE.EE_AGENCIA) = TRIM(SE1.E1_XAGENCI) " + ;
	          "   AND TRIM(SEE.EE_CONTA)   = TRIM(SE1.E1_XNUMCON) " + ;
	          "   AND TRIM(SEE.EE_SUBCTA)  = TRIM(SE1.E1_XSUBCON))"

	// --- Query ---
	cQuery := "SELECT SE1.E1_FILIAL FILIAL, SE1.E1_FILORIG FILORIG, SE1.E1_PREFIXO PREFIX, SE1.E1_NUM TITULO, SE1.E1_PARCELA PARCEL, "
	cQuery += "       SE1.E1_CLIENTE CLIENTE, SE1.E1_LOJA LOJA, SE1.E1_XCONVEN CARTEI, SE1.E1_XSUBCON SUBCTA, SE1.E1_PORTADO BANCO, "
	cQuery += "       SE1.E1_VALOR VALOR, SE1.E1_VENCTO VENCTO, SE1.E1_EMISSAO DTGERA, SE1.R_E_C_N_O_ RECSE1, "
	cQuery += "       NVL(Z20.Z20_STATUS, ' ') Z20STAT, "

	// Flag global para a legenda (O = OK, F = Falha)
	cQuery += "       CASE "
	cQuery += "            WHEN SE1.E1_NUMBCO = ' ' THEN 'F' "
	cQuery += "            WHEN SE1.E1_INSTR1 IN ('02','12') THEN 'F' "
	cQuery += "            WHEN SE1.E1_XBLQREC = 'A' THEN 'F' "
	cQuery += "            WHEN SE1.E1_SITUACA IN ('B','E','I','R') THEN 'F' "
	cQuery += "            WHEN SE1.E1_XBANCO = ' ' OR SE1.E1_XAGENCI = ' ' OR SE1.E1_XNUMCON = ' ' OR SE1.E1_XDVCTA = ' ' OR SE1.E1_XSUBCON = ' ' THEN 'F' "
	cQuery += "            WHEN NOT " + cExP36   + " THEN 'F' "
	cQuery += "            WHEN NOT " + cExP36Ch + " THEN 'F' "
	cQuery += "            WHEN NOT " + cExZ08   + " THEN 'F' "
	cQuery += "            WHEN NOT " + cExSEE   + " THEN 'F' "
	cQuery += "            ELSE 'O' "
	cQuery += "       END ST_DIAG, "

	// Colunas detalhadas de diagnóstico
	cQuery += "       CASE WHEN SE1.E1_NUMBCO <> ' ' THEN 'OK' ELSE 'FALHA' END C03_NOSSONUM, "
	cQuery += "       CASE WHEN SE1.E1_INSTR1 IS NULL OR SE1.E1_INSTR1 NOT IN ('02','12') THEN 'OK' ELSE 'FALHA' END C04_INSTR1, "
	cQuery += "       CASE WHEN SE1.E1_XBLQREC <> 'A' THEN 'OK' ELSE 'FALHA' END C05_BLQREC, "
	cQuery += "       CASE WHEN SE1.E1_SITUACA NOT IN ('B','E','I','R') THEN 'OK' ELSE 'FALHA' END C06_SITUACA, "
	cQuery += "       CASE WHEN SE1.E1_XBANCO <> ' ' AND SE1.E1_XAGENCI <> ' ' AND SE1.E1_XNUMCON <> ' ' AND SE1.E1_XDVCTA <> ' ' AND SE1.E1_XSUBCON <> ' ' THEN 'OK' ELSE 'FALHA' END C07_DADOSBCO, "
	cQuery += "       CASE WHEN " + cExP36   + " THEN 'OK' ELSE 'FALHA' END C09_P36, "
	cQuery += "       CASE WHEN " + cExP36Ch + " THEN 'OK' ELSE 'FALHA' END C12_P36CHV, "
	cQuery += "       CASE WHEN " + cExZ08   + " THEN 'OK' ELSE 'FALHA' END C10_Z08SA6, "
	cQuery += "       CASE WHEN " + cExSEE   + " THEN 'OK' ELSE 'FALHA' END C11_SEE "

	cQuery += "  FROM " + RetSqlName("SE1") + " SE1 "
	cQuery += "  LEFT JOIN " + RetSqlName("Z20") + " Z20 "
	cQuery += "    ON  Z20.D_E_L_E_T_ = ' ' "
	cQuery += "    AND Z20.Z20_FILIAL = SE1.E1_FILIAL "
	cQuery += "    AND Z20.Z20_PREFIX = SE1.E1_PREFIXO "
	cQuery += "    AND Z20.Z20_TITULO = SE1.E1_NUM "
	cQuery += "    AND Z20.Z20_PARCEL = SE1.E1_PARCELA "
	cQuery += "    AND Z20.Z20_TIPO   = SE1.E1_TIPO "
	cQuery += " WHERE SE1.D_E_L_E_T_   = ' ' "
	cQuery += "   AND SE1.E1_FILIAL    = '" + cEmpSE1 + "' "

	// Universo: titulos em aberto, com carteira e fora de bordero
	// (inclui titulos que ja passaram por bordero - reenvio)
	cQuery += "   AND SE1.E1_SALDO     > 0 "
	cQuery += "   AND SE1.E1_NUMBOR    = ' ' "
	cQuery += "   AND SE1.E1_XBLQREC  <> 'A' "
	cQuery += "   AND SE1.E1_XCONVEN  <> ' ' "
	cQuery += " ORDER BY SE1.E1_XBANCO, SE1.E1_XCONVEN, SE1.E1_FILORIG "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAliasEle)

	// Criação da Janela Modal adaptada à resolução do usuário
	DEFINE MSDIALOG oDlgEle TITLE "Diagnóstico de Títulos Elegíveis para Remessas CNAB" FROM 020, 020 TO aTamanho[6]-20, aTamanho[5]-20 COLORS 0, 16777215 PIXEL

	oBrwEle := FWMBrowse():New()
	oBrwEle:SetAlias(cAliasEle)
	oBrwEle:SetOwner(oDlgEle)
	oBrwEle:SetDescription("Diagnóstico de Títulos Elegíveis para Remessas CNAB - atenção: um título com falha pode segurar o lote do mesmo banco/carteira")
	oBrwEle:DisableDetails()

    arotina := MenuDefEle()

	oBrwEle:AddLegend("ST_DIAG == 'O'", "BR_VERDE", "Elegível - OK")
	oBrwEle:AddLegend("ST_DIAG == 'F'", "BR_VERMELHO", "Não Conformidade (Verifique colunas de diagnóstico)")

	oBrwEle:SetMenuDef("CAO68ELE")

	AAdd(aColunas, fColEle(cAliasEle, "FILIAL" , "Empresa"    , "C", 06, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "FILORIG", "Filial Orig", "C", 10, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "PREFIX" , "Prefixo"    , "C", 03, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "TITULO" , "Título"     , "C", 09, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "PARCEL" , "Parcela"    , "C", 03, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "CLIENTE", "Cliente"    , "C", 06, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "LOJA"   , "Loja"       , "C", 02, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "CARTEI" , "Carteira"   , "C", 02, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "SUBCTA" , "Subconta"   , "C", 03, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "BANCO"  , "Banco"      , "C", 03, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "VALOR"  , "Valor"      , "N", 16, 2, "@E 999,999,999.99" ))
	AAdd(aColunas, fColEle(cAliasEle, "VENCTO" , "Vencimento" , "D", 08, 0, ""                  ))
	AAdd(aColunas, fColEle(cAliasEle, "Z20STAT", "Status Z20" , "C", 02, 0, ""                  ))

	AAdd(aColunas, fColEle(cAliasEle, "C03_NOSSONUM", "Nosso Nº"  , "C", 5, 0, "" ))
	AAdd(aColunas, fColEle(cAliasEle, "C04_INSTR1"  , "Instrução" , "C", 5, 0, "" ))
	AAdd(aColunas, fColEle(cAliasEle, "C05_BLQREC"  , "Bloqueio"  , "C", 5, 0, "" ))
	AAdd(aColunas, fColEle(cAliasEle, "C06_SITUACA" , "Situação"  , "C", 5, 0, "" ))
	AAdd(aColunas, fColEle(cAliasEle, "C07_DADOSBCO", "Dados Bco" , "C", 5, 0, "" ))
	AAdd(aColunas, fColEle(cAliasEle, "C09_P36"     , "P36 Ativa" , "C", 5, 0, "" ))
	AAdd(aColunas, fColEle(cAliasEle, "C12_P36CHV"  , "P36 Conta" , "C", 5, 0, "" ))
	AAdd(aColunas, fColEle(cAliasEle, "C10_Z08SA6"  , "Z08/SA6"   , "C", 5, 0, "" ))
	AAdd(aColunas, fColEle(cAliasEle, "C11_SEE"     , "SEE"       , "C", 5, 0, "" ))

	oBrwEle:SetColumns(aColunas)
	oBrwEle:Activate()

	ACTIVATE MSDIALOG oDlgEle CENTERED

	If Select(cAliasEle) > 0
		(cAliasEle)->( DbCloseArea() )
	EndIf

	SE1->( RestArea(aArea) )

    arotina := MenuDef()

Return

/* ----------------------------------------------------------------------
Static Function fCondFil
Monta a condicao SQL de filial de uma tabela avaliada pela filial de ORIGEM
do titulo (SE1.E1_FILORIG), como o job faz ao processar filial a filial.
Tabela compartilhada: compara com o xFilial (em branco). Tabela exclusiva
ou por unidade: compara com o prefixo da E1_FILORIG no tamanho do xFilial.
@type   Static Function
@author Wanderley M Silva
@since  16/11/2026
---------------------------------------------------------------------- */
Static Function fCondFil(cCampo, cTab)
	Local cXFil := xFilial(cTab)
	Local nTam  := Len(AllTrim(cXFil))

	If nTam == 0
		Return cCampo + " = '" + cXFil + "'"
	EndIf

Return "TRIM(" + cCampo + ") = SUBSTR(SE1.E1_FILORIG, 1, " + cValToChar(nTam) + ")"

/* ----------------------------------------------------------------------
Static Function fColEle
Cria e RETORNA uma coluna FWBrwColumn pronta para AAdd() no array de colunas.
---------------------------------------------------------------------- */
Static Function fColEle(cAlias, cCampo, cTitulo, cTipo, nTam, nDec, cPic)
	Local oColumn := FWBrwColumn():New()

	oColumn:SetData( &("{||" + cAlias + "->" + cCampo + "}") )
	oColumn:SetTitle(cTitulo)
	oColumn:SetType(cTipo)
	oColumn:SetSize(nTam)
	oColumn:SetDecimal(nDec)

	If !Empty(cPic)
		oColumn:SetPicture(cPic)
	EndIf

Return oColumn


/* ----------------------------------------------------------------------
Static Function MenuDefEle
Menu da tela de titulos elegiveis (U_CAO68ELE) - somente a acao de
gerar o registro Z20 Pendente. Nome diferente de MenuDef() (a funcao
do browse principal) para nao colidir - AdvPL nao permite duas Static
Function com o mesmo nome no mesmo fonte.
@type   Static Function
@author Wanderley M Silva
@since  15/09/2026
---------------------------------------------------------------------- */
Static Function MenuDefEle()
	Local aRotinaEle := {}

	//ADD OPTION aRotinaEle TITLE "Gerar Registro Z20"  ACTION "U_CAO68GRZ()"  OPERATION 4 ACCESS 0
 
Return aRotinaEle

/* ----------------------------------------------------------------------
User Function CAO68GRZ
Cria o registro na Z20 (status "1"-Pendente, sem bordero vinculado
ainda) a partir do titulo selecionado na tela U_CAO68ELE. Mesmo
mapeamento de campos usado em GrvZ20CAOA na geracao de bordero, apenas
sem numero de bordero (ainda nao foi gerado) e status "1" em vez de "2".
@type   Function
@author Wanderley M Silva
@since  15/09/2026
@history 25/09/2026; Wanderley M Silva; Preenchimento dos campos complementares da Z20.
---------------------------------------------------------------------- */
User Function CAO68GRZ()
	Local aArea      := GetArea()
	Local nRecSE1    := 0
	Local cFormaEnvZ20 := ""
	Local cXBlqPagZ20  := "2"
	Local lAbriuSE1    := .F.
	Local lAbriuZ20    := .F.
    Local cInstrZ20     := "" 

	If (cAliasEle)->( Eof() ) .Or. Empty((cAliasEle)->TITULO)
		MsgAlert("Selecione um título elegível para gerar o registro.", "CAO68GRZ")
		Return
	EndIf

	If !MsgYesNo("Confirma a geração do registro Z20 (status Pendente) para o título " + ;
		AllTrim((cAliasEle)->PREFIX) + "/" + AllTrim((cAliasEle)->TITULO) + "/" + AllTrim((cAliasEle)->PARCEL) + "?", "CAO68GRZ")
		Return
	EndIf

	nRecSE1 := (cAliasEle)->RECSE1

	If Select("SE1") == 0
		ChkFile("SE1")
		lAbriuSE1 := .T.
	EndIf

	DbSelectArea("SE1")
	SE1->( DbGoTo(nRecSE1) )

	If SE1->( Eof() )
		MsgAlert("Título não localizado na SE1 (RECNO " + cValToChar(nRecSE1) + ").", "CAO68GRZ")
		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
		RestArea(aArea)
		Return
	EndIf

	// Mesmo mapeamento L/Y/B/D -> 1/2/3/4 usado em GrvZ20CAOA
	If SE1->E1_XCONVEN == "L"
		cFormaEnvZ20 := "1"
	ElseIf SE1->E1_XCONVEN == "Y"
		cFormaEnvZ20 := "2"
	ElseIf SE1->E1_XCONVEN == "B"
		cFormaEnvZ20 := "3"
	ElseIf SE1->E1_XCONVEN == "D"
		cFormaEnvZ20 := "4"
	Else
		cFormaEnvZ20 := "1"
	EndIf

	If SE1->E1_XBLQREC == "A"
		cXBlqPagZ20 := "1"
	Else
		cXBlqPagZ20 := "2"
	EndIf

	If Select("Z20") == 0
		ChkFile("Z20")
		Z20->( DbSetOrder(1) )
		lAbriuZ20 := .T.
	EndIf

	DbSelectArea("Z20")
	RecLock("Z20", .T.)
		Z20->Z20_FILIAL  := SE1->E1_FILIAL
		Z20->Z20_TITULO  := SE1->E1_NUM
		Z20->Z20_PARCEL  := SE1->E1_PARCELA
		Z20->Z20_PREFIX  := SE1->E1_PREFIXO
		Z20->Z20_NUMDOC  := SE1->E1_NUM
		Z20->Z20_TIPO    := SE1->E1_TIPO
		Z20->Z20_FORENV  := cFormaEnvZ20
		Z20->Z20_STATUS  := "1" // MIT044/ID068: 1 = Pendente
		Z20->Z20_DTGERA  := Date()
		Z20->Z20_HRGERA  := Time()
		Z20->Z20_USUARI  := cUserExec
		Z20->Z20_BANCO   := SE1->E1_PORTADO
		Z20->Z20_CARTEI  := SE1->E1_XCONVEN
		Z20->Z20_BLQPAG  := cXBlqPagZ20
		Z20->Z20_NUMATR  := SE1->E1_XNUMATR
		Z20->Z20_TPCAOA  := SE1->E1_XTPSAP
		Z20->Z20_CLIENT  := SE1->E1_CLIENTE
		Z20->Z20_LOJA    := SE1->E1_LOJA
		Z20->Z20_INSTR1  := cInstrZ20
		Z20->Z20_NUMBCO  := SE1->E1_NUMBCO
		Z20->Z20_IDCNAB  := SE1->E1_IDCNAB
		Z20->Z20_LOG     := "Solicitação de Borderô criada em " + DtoC(Date()) + " " + Time() + " por " + Alltrim(cUserExec) + " (via Títulos Elegíveis)"
	Z20->( MsUnlock() )

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf
	If lAbriuSE1
		SE1->(DbCloseArea())
	EndIf

	MsgInfo("Registro Z20 criado com sucesso (status Pendente).", "CAO68GRZ")

	If ValType(oBrwEle) == "O"
		oBrwEle:Refresh()
	EndIf

	RestArea(aArea)

Return

/* ----------------------------------------------------------------------
{Protheus.doc} C68UPZ20
Atualiza o status e a instrução na tabela Z20 para títulos em borderô.
@type   User Function
@author Wanderley M Silva
@since  21/10/2026
@param  cFilTit, Character, Filial do título
@param  cPref, Character, Prefixo do título
@param  cNum, Character, Número do título
@param  cParc, Character, Parcela do título
@param  cTipo, Character, Tipo do título
@param  cInst, Character, Código da instrução (ex: '06')
@param  cStatus, Character, Status da Z20 (ex: '7')
@see    F040ALT_PE.prw
----------------------------------------------------------------------*/

User Function C68UPZ20(cFilTit, cPref, cNum, cParc, cTipo, cInst, cStatus)
    Local aArea     As Array
    Local cAliasZ20
    Local cQuery   
    Local lAbriuZ20 As Logical

    aArea       := GetArea()
    cAliasZ20   := GetNextAlias()
    cQuery      := ""
    lAbriuZ20   := .F.

    If Select("Z20") == 0
        ChkFile("Z20")
        lAbriuZ20 := .T.
    EndIf

    cQuery := "SELECT R_E_C_N_O_ AS RECZ20 FROM " + RetSqlName("Z20") + " "
    cQuery += " WHERE D_E_L_E_T_ = ' ' "
    cQuery += "   AND Z20_FILIAL = '" + cFilTit + "' "
    cQuery += "   AND Z20_PREFIX = '" + cPref + "' "
    cQuery += "   AND Z20_TITULO = '" + cNum + "' "
    cQuery += "   AND Z20_PARCEL = '" + cParc + "' "
    cQuery += "   AND Z20_TIPO   = '" + cTipo + "' "

    cQuery := ChangeQuery(cQuery)
    MPSysOpenQuery(cQuery, cAliasZ20)

    While (cAliasZ20)->(!EoF())
        Z20->(DbGoTo((cAliasZ20)->RECZ20))
        If Z20->(!EoF())
            RecLock("Z20", .F.)
                Z20->Z20_STATUS := cStatus
                Z20->Z20_INSTR1 := cInst
                Z20->Z20_LOG := AllTrim(Z20->Z20_LOG) + CRLF + "Status " + cStatus + " / instrução " + cInst + ;
                " em " + DtoC(Date()) + " " + Time() + " por " + AllTrim(cUserName)
            Z20->(MsUnlock())
         EndIf
        (cAliasZ20)->(DbSkip())
    EndDo

    (cAliasZ20)->(DbCloseArea())

    If lAbriuZ20
        Z20->(DbCloseArea())
    EndIf

    RestArea(aArea)
Return Nil

#Include "Totvs.ch"
#Include "TopConn.ch"

/*/--------------------------------------------------------------------------
{Protheus.doc} C68MonDv
MIT044/GAP019 (ID064) - Monitora títulos com borderô que sofreram devolução
de NF (D1_NFORI). Utiliza a lógica de duas etapas: primeiro coleta as
matrículas na SD1/SF1/SE1, depois busca na SE1 cruzando com a Z20 filtrando
estritamente o status '3' (CNAB Gerado), emitindo a instrução de cancelamento
(Z20_STATUS = '5') e excluindo o título da SE1.
@type   Static Function
@author Wanderley M Silva
@since  21/10/2026
------------------------------------------------------------------------/*/
Static Function C68MonDv(cFilProc)
	Local aArea       As Array
	Local cAliasDev   As Character
	Local cQueryDev   As Character
	Local aNumAtr     As Array
	Local cInAtr      As Character
	Local nX          As Numeric
	Local lAbriuSE1   As Logical
	Local lRetGerIn   As Logical
	Local nRecSE1     As Numeric
	Local cBordAtual  As Character
	Local aRecsProc   As Array
    Local lGerou      As Logical

	aArea       := GetArea()
	cAliasDev   := GetNextAlias()
	cQueryDev   := ""
	aNumAtr     := {}
	cInAtr      := ""
	lAbriuSE1   := .F.
	lRetGerIn   := .F.
	nRecSE1     := 0
	cBordAtual  := ""
	aRecsProc   := {}
    lGerou      := .F.

	Begin Sequence
		If Select("SE1") == 0
			ChkFile("SE1")
			lAbriuSE1 := .T.
		EndIf

		If Select("Z20") == 0
			ChkFile("Z20")
			Z20->(DbSetOrder(1))
		EndIf

		// Etapa 1: Mantida exatamente como validada e testada
		cQueryDev := "SELECT DISTINCT SE1.E1_XNUMATR AS NUMATR "
		cQueryDev += "  FROM " + RetSqlName("SD1") + " SD1 "
		cQueryDev += "  INNER JOIN " + RetSqlName("SF1") + " SF1 "
		cQueryDev += "    ON  SF1.F1_FILIAL  = SD1.D1_FILIAL "
		cQueryDev += "    AND SF1.F1_DOC     = SD1.D1_DOC "
		cQueryDev += "    AND SF1.F1_SERIE   = SD1.D1_SERIE "
		cQueryDev += "    AND SF1.F1_FORNECE = SD1.D1_FORNECE "
		cQueryDev += "    AND SF1.F1_LOJA    = SD1.D1_LOJA "
		cQueryDev += "    AND SF1.D_E_L_E_T_ = ' ' "
		cQueryDev += "  INNER JOIN " + RetSqlName("SE1") + " SE1 "
		cQueryDev += "    ON  SE1.E1_FILORIG = SD1.D1_FILIAL "
		cQueryDev += "    AND SE1.E1_CLIENTE = SF1.F1_FORNECE "
		cQueryDev += "    AND SE1.E1_LOJA    = SF1.F1_LOJA "
		cQueryDev += "    AND ( "
		cQueryDev += "          SE1.E1_NUM = SD1.D1_NFORI "
        cQueryDev += "          OR ( TRIM(SD1.D1_NFORI) IS NOT NULL AND SE1.E1_XNUMATR LIKE '%' || TRIM(SD1.D1_NFORI) || '%' ) "
		cQueryDev += "        ) "
		cQueryDev += "    AND SE1.D_E_L_E_T_ = ' ' "
		cQueryDev += " WHERE SD1.D_E_L_E_T_ = ' ' "
		cQueryDev += "   AND SD1.D1_FILIAL  = '" + cFilProc + "' "
        // Chamado 000926 - somente NF de DEVOLUCAO (F1_FORNECE = cliente SA1)
		// e que referencie uma NF de origem. Compra comum de fornecedor com
		// mesmo codigo do cliente, ou NFORI em branco, nao pode cancelar titulo.
		cQueryDev += "   AND SF1.F1_TIPO    = 'D' "
		cQueryDev += "   AND SD1.D1_TIPO    = 'D' "
		cQueryDev += "   AND SD1.D1_NFORI  <> ' ' "
		cQueryDev += "   AND SE1.E1_SALDO   > 0 "

		cQueryDev := ChangeQuery(cQueryDev)
		MPSysOpenQuery(cQueryDev, cAliasDev)

		While (cAliasDev)->(!Eof())
			If !Empty((cAliasDev)->NUMATR)
				AAdd(aNumAtr, AllTrim((cAliasDev)->NUMATR))
			EndIf
			(cAliasDev)->(DbSkip())
		EndDo
		(cAliasDev)->(DbCloseArea())

		If Len(aNumAtr) == 0
			cMsgLog += "   [CANCEL DEVOLUCAO] Nenhuma devolução pendente via D1_NFORI para a filial " + cFilProc + CRLF
			Break
		EndIf

		// Monta a string IN para a segunda consulta
		cInAtr := ""
		For nX := 1 To Len(aNumAtr)
			cInAtr += "'" + aNumAtr[nX] + "'"
			If nX < Len(aNumAtr)
				cInAtr += ", "
			EndIf
		Next nX

		// Etapa 2: Busca os registros na SE1 cruzando com a Z20 e filtrando o status '3' (CNAB Gerado)
		cQueryDev := "SELECT SE1.R_E_C_N_O_ AS RECSE1, SE1.E1_NUMBOR AS BORD "
		cQueryDev += "  FROM " + RetSqlName("SE1") + " SE1 "
		cQueryDev += "  INNER JOIN " + RetSqlName("Z20") + " Z20 "
		cQueryDev += "    ON  Z20.Z20_FILIAL = SE1.E1_FILIAL "
		cQueryDev += "    AND Z20.Z20_PREFIX = SE1.E1_PREFIXO "
		cQueryDev += "    AND Z20.Z20_TITULO = SE1.E1_NUM "
		cQueryDev += "    AND Z20.Z20_PARCEL = SE1.E1_PARCELA "
		cQueryDev += "    AND Z20.Z20_TIPO   = SE1.E1_TIPO "
		// 17/11/2026 - inclui '4' (Registrado Banco): apos o retorno CNAB o
		// titulo sai do '3', e a devolucao de titulo registrado e justamente
		// o caso que exige instrucao de baixa.
		cQueryDev += "    AND Z20.Z20_STATUS IN ('3','4') "
		cQueryDev += "    AND Z20.D_E_L_E_T_ = ' ' "
		cQueryDev += " WHERE SE1.D_E_L_E_T_ = ' ' "
		cQueryDev += "   AND SE1.E1_XNUMATR IN (" + cInAtr + ") "
		cQueryDev += "   AND SE1.E1_NUMBOR <> ' ' "
        cQueryDev += "   AND (SE1.E1_INSTR1 IS NULL OR SE1.E1_INSTR1 NOT IN ('02','12')) "

		cQueryDev := ChangeQuery(cQueryDev)
		MPSysOpenQuery(cQueryDev, cAliasDev)

		DbSelectArea("SE1")

		While (cAliasDev)->(!Eof())
			nRecSE1    := (cAliasDev)->RECSE1
			cBordAtual := (cAliasDev)->BORD

			SE1->(DbGoTo(nRecSE1))

			If !SE1->(Eof())
				cMsgLog += "   [CANCEL DEVOLUCAO] Processando título E1_NUM: " + Alltrim(SE1->E1_NUM) + " - Borderô: " + Alltrim(cBordAtual) + CRLF

				// 1. Marca instrução de baixa/cancelamento
				RecLock("SE1", .F.)
					SE1->E1_INSTR1 := '02'
				SE1->(MsUnlock())

				// 2. Aciona a geração real da instrução bancária
				lRetGerIn := U_C68GERIN(cBordAtual, "Job Cancelamento por Devolução")

                If lRetGerIn    
					// 3. Atualiza Z20_STATUS para '5' (Ocorrência) provisoriamente antes da remessa
					U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, "02", "7")

					nDesc := fDescFI2("06", "cancelamento por devolução")
					If nDesc > 0
						cMsgLog += "   [CANCEL DEVOLUCAO] Prorrogação pendente descartada - prevalece o cancelamento." + CRLF
					EndIf

					// 4. Dispara imediatamente a geração da remessa CNAB de ocorrência via motor AFI151 (FI2)
					lGerou := .F.
					If !Empty(cBordAtual)
						lGerou := U_C68GerOcor(cBordAtual, SE1->E1_PORTADO, SE1->E1_AGEDEP, SE1->E1_NUMCON, SE1->E1_SUBCON, ;
						                       SE1->E1_XCONVEN, SE1->E1_FILORIG)
					EndIf

					If lGerou
    					// Armazena o recno processado com sucesso para retornar ao Job
						AAdd(aRecsProc, nRecSE1)
						cMsgLog += "   [CANCEL DEVOLUCAO] Instrução e remessa CNAB geradas com sucesso (Z20 Status '3')." + CRLF
					Else
						cMsgLog += "   [CANCEL DEVOLUCAO] Remessa NÃO gerada - título permanece aguardando (status 7)." + CRLF
					EndIf
	
				Else
					cMsgLog += "   [CANCEL DEVOLUCAO] FALHA ao gerar instrução de baixa para o título " + SE1->E1_NUM + CRLF
				EndIf

			EndIf

			(cAliasDev)->(DbSkip())
		EndDo

		(cAliasDev)->(DbCloseArea())

		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
	Recover
		If Select(cAliasDev) > 0
			(cAliasDev)->(DbCloseArea())
		EndIf
		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
	End Sequence

	RestArea(aArea)
Return (aRecsProc)


/* ----------------------------------------------------------------------
Static Function C68DelDev
Remove o título do borderô (se houver via U_C68CANCT) e executa a exclusão 
oficial via MSExecAuto da FINA040 (Operação 5), garantindo a integridade 
contábil e referencial no Protheus.
@type   Static Function
@author Wanderley M Silva
@since  21/10/2026
@see FiltroMuro (J0170020.PRW)
---------------------------------------------------------------------- */
Static Function C68DelDev(aRecs)
	Local nX        As Numeric
	Local nQtdDel   As Numeric
	Local lAbriuSE1 As Logical
	Local aTitDel   As Array
	Local lOk       As Logical
	Local cEtapa    As Character

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	nQtdDel   := 0
	lAbriuSE1 := .F.

	If Len(aRecs) == 0
		Return 0
	EndIf

	If Select("SE1") == 0
		ChkFile("SE1")
		lAbriuSE1 := .T.
	EndIf

	DbSelectArea("SE1")

	For nX := 1 To Len(aRecs)
		SE1->(DbGoTo(aRecs[nX]))

		If SE1->(!Eof()) .And. SE1->E1_SALDO > 0 .And. SE1->E1_INSTR1 <> '12'
			lOk    := .T.
			cEtapa := ""

			Begin Transaction

				If !Empty(SE1->E1_NUMBOR)
					If !U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, .F.)
						lOk    := .F.
						cEtapa := "FINA060 - retirada do borderô"
					EndIf
				EndIf

				If lOk
					// Chamado 000913 - limpeza dos dados bancarios (como hoje)
					RecLock("SE1", .F.)
						SE1->E1_PORTADO := PadR("", GetSX3Cache("E1_PORTADO", "X3_TAMANHO"))
						SE1->E1_AGEDEP  := PadR("", GetSX3Cache("E1_AGEDEP", "X3_TAMANHO"))
						SE1->E1_NUMBCO  := PadR("", GetSX3Cache("E1_NUMBCO", "X3_TAMANHO"))
						SE1->E1_NUMBOR  := PadR("", GetSX3Cache("E1_NUMBOR", "X3_TAMANHO"))
						SE1->E1_DATABOR := CTOD('')
						SE1->E1_MOVIMEN := CTOD('')
						SE1->E1_IDCNAB  := PadR("", GetSX3Cache("E1_IDCNAB", "X3_TAMANHO"))
						SE1->E1_LA      := PadR("", GetSX3Cache("E1_LA", "X3_TAMANHO"))
					SE1->(MsUnlock())

					aTitDel := {}
					AAdd(aTitDel, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil})
					AAdd(aTitDel, {"E1_NUM"    , SE1->E1_NUM    , Nil})
					AAdd(aTitDel, {"E1_PARCELA", SE1->E1_PARCELA, Nil})
					AAdd(aTitDel, {"E1_TIPO"   , SE1->E1_TIPO   , Nil})

					lMsErroAuto := .F.
					MSExecAuto({|x,y| FinA040(x,y)}, aTitDel, 5)	//Chamado 001023 - a FINA040 recebe o array primeiro e a operacao depois (estava 5, aTitDel: type mismatch on ascan)

					If lMsErroAuto
						lOk    := .F.
						cEtapa := "FINA040 - exclusão"
					EndIf
				EndIf

				// Chamado 000926 - qualquer falha desfaz retirada do bordero + limpeza
				If !lOk
					DisarmTransaction()
				EndIf

			End Transaction

			If lOk
				nQtdDel++
				cMsgLog += "   [EXCLUSAO SE1] Título " + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + " excluído com sucesso via FINA040." + CRLF
			Else
				SE1->(DbGoTo(aRecs[nX]))   // relê o registro já desfeito
				fLogFalha(cEtapa)
			EndIf
		EndIf
	Next nX

	If lAbriuSE1
		SE1->(DbCloseArea())
	EndIf

Return (nQtdDel)

/* ----------------------------------------------------------------------
{Protheus.doc} C68GerOcor
Gera o arquivo CNAB de ocorrência (Instruções 02/06/12) utilizando o grupo 
AFI151, validando o diretório de remessa na P36 (Automático vs Manual) 
e atualiza a tabela Z20 para o status "3" (CNAB Gerado).
@type   User Function
@author Wanderley M Silva
@since  19/10/2026
@history 03/11/2026; Ajustado para consultar o diretório específico na P36
         quando a carteira for do tipo manual.
---------------------------------------------------------------------- */
User Function C68GerOcor(cBordero, cBanco, cAgencia, cConta, cSubCta, cCarteira, cFilOrig, dDtIni)
    Local cArqConf   := ""
    Local cDiretorio := ""
    Local cArqSaida  := ""
    Local aArea      := GetArea()
    Local cPrefTit   := SE1->E1_PREFIXO
    Local cNumTit    := SE1->E1_NUM
    Local cParcTit   := SE1->E1_PARCELA
    Local cTipoTit   := SE1->E1_TIPO
    Local lGerou     := .F.
    Local nRecSEE    := 0
    Local aFI2Ger    := {} 
    Local nX         := 0

    Default cSubCta   := Space(Len(SEE->EE_SUBCTA))
    Default cCarteira := ""
    Default cFilOrig  := cFilAnt
    Default dDtIni    := dDataBase - 5

    // Chamado 000926 - mesma configuracao bancaria da remessa original
    // (SEE + P36 com chaves completas, subconta e modelo CNAB corretos)
    aDadBco := RetDadBco(SE1->E1_FILIAL, SE1->E1_XBANCO, SE1->E1_XAGENCI, SE1->E1_XNUMCON, ;
                         SE1->E1_XDVCTA, SE1->E1_XSUBCON, SE1->E1_XCONVEN, SE1->E1_FILORIG)
                         
    nRecSEE := SEE->(Recno())      // RetDadBco deixa a SEE posicionada

    If Empty(aDadBco)
        cMsgLog += "   [OCORRENCIA CNAB] SEE não encontrada - Banco " + AllTrim(SE1->E1_XBANCO) + ;
                   " Ag " + AllTrim(SE1->E1_XAGENCI) + " Cta " + AllTrim(SE1->E1_XNUMCON) + ;
                   " SubCta " + AllTrim(SE1->E1_XSUBCON) + CRLF
        RestArea(aArea)
        Return .F.
    EndIf

    cArqConf   := AllTrim(aDadBco[5])
    cDiretorio := AllTrim(aDadBco[7])

    If Empty(cDiretorio) .Or. Empty(cArqConf)
        cMsgLog += "   [OCORRENCIA CNAB] Layout (EE_CFGREC) ou diretório de remessa vazio na configuração." + CRLF
        RestArea(aArea)
        Return .F.
    EndIf

    If !ExistDir(cDiretorio)
        FWMakeDir(cDiretorio)
    EndIf

    cArqSaida := "AR" + AllTrim(cFilAnt) + AllTrim(cBanco) + DtoS(Date()) + StrTran(Time(), ":", "") + ".TXT"

    // Parametros AFI151 em memoria - o layout (.REM) pode referenciar mv_parXX
    Pergunte("AFI151", .F.)
    mv_par01 := cBordero
    mv_par02 := cBordero
    mv_par03 := cArqConf
    mv_par04 := cArqSaida
    mv_par05 := aDadBco[1]
    mv_par06 := aDadBco[2]
    mv_par07 := aDadBco[3]
    mv_par08 := aDadBco[4]
    mv_par09 := 1
    mv_par10 := 2
    mv_par11 := cFilAnt
    mv_par12 := cFilAnt
    mv_par13 := dDtIni
    mv_par14 := dDataBase
    mv_par15 := 2
    mv_par16 := 2
    mv_par17 := 2

    If !ExistDir(cDiretorio)
        FWMakeDir(cDiretorio)
    EndIf

    // Chamado 000926 - gerador de INSTRUCOES (equivalente ao fA151Ger da FINA151).
    // FA150Gera e o gerador da FINA150 (AFI150) e nao serve para FI2.
    aFI2Ger := fGerInstr(cDiretorio + cArqSaida, cArqConf, nRecSEE, cBordero, dDtIni, ;
                         cPrefTit, cNumTit, cParcTit, cTipoTit)
    Sleep(1000)

    lGerou := Len(aFI2Ger) > 0 .And. File(cDiretorio + cArqSaida)

    If lGerou
        For nX := 1 To Len(aFI2Ger)
            FI2->(DbGoTo(aFI2Ger[nX]))
            If FI2->(!EoF())
                RecLock("FI2", .F.)
                    FI2->FI2_GERADO := "1"
                    FI2->FI2_DTGER  := dDataBase
                FI2->(MsUnlock())
            EndIf
        Next nX

        cMsgLog += "   [OCORRENCIA CNAB] Arquivo gerado: " + cDiretorio + cArqSaida + ;
                   " (" + cValToChar(Len(aFI2Ger)) + " instrução(ões))" + CRLF
        AtzZ20CNAB(cBordero, cDiretorio + cArqSaida, cPrefTit, cNumTit, cParcTit, cTipoTit)
    Else
        cMsgLog += "   [OCORRENCIA CNAB] Nenhuma instrução pendente gerada para " + ;
                   AllTrim(cPrefTit) + "/" + AllTrim(cNumTit) + " (FI2 de " + DtoC(dDtIni) + " a " + DtoC(dDataBase) + ")" + CRLF
    EndIf

    RestArea(aArea)
Return (lGerou)

/* ----------------------------------------------------------------------
Static Function fFI2Pend
Chamado 000926 - Verifica se ja existe FI2 pendente (FI2_GERADO='2') para
o titulo posicionado na SE1 e a ocorrencia informada. O FINA040 padrao
grava a FI2 automaticamente ao alterar titulo em bordero; nesse caso o
U_C68GERIN recusa por duplicidade e o job deve apenas reaproveitar a FI2.
@return cDtOcor  Menor FI2_DTOCOR pendente (AAAAMMDD) ou "" se nao houver
@author Wanderley M Silva
@since  05/11/2026
---------------------------------------------------------------------- */
Static Function fFI2Pend(cOcorr)
    Local cAliasFI2 := GetNextAlias()
    Local cQuery    := ""
    Local cDtOcor   := ""

    cQuery := "SELECT MIN(FI2_DTOCOR) AS DTOCOR "
    cQuery += "  FROM " + RetSqlName("FI2") + " "
    cQuery += " WHERE D_E_L_E_T_ = ' ' "
    cQuery += "   AND FI2_FILIAL = '" + SE1->E1_FILORIG + "' "
    cQuery += "   AND FI2_PREFIX = '" + SE1->E1_PREFIXO + "' "
    cQuery += "   AND FI2_TITULO = '" + SE1->E1_NUM     + "' "
    cQuery += "   AND FI2_PARCEL = '" + SE1->E1_PARCELA + "' "
    cQuery += "   AND FI2_TIPO   = '" + SE1->E1_TIPO    + "' "
    cQuery += "   AND FI2_OCORR  = '" + cOcorr          + "' "
    cQuery += "   AND FI2_GERADO = '2' "

    cQuery := ChangeQuery(cQuery)
    MPSysOpenQuery(cQuery, cAliasFI2)

    If (cAliasFI2)->(!EoF())
        cDtOcor := AllTrim((cAliasFI2)->DTOCOR)
    EndIf
    (cAliasFI2)->(DbCloseArea())

Return cDtOcor

/* ----------------------------------------------------------------------
Static Function fDescFI2
Chamado 000926 (orientacao Eder Celestino) - descarta instrucoes
pendentes (FI2_GERADO='2') de uma ocorrencia para o titulo posicionado
na SE1. Usada para descartar a prorrogacao (06) ainda nao enviada quando
chega um cancelamento (02) posterior para o mesmo titulo. Exclusao
logica, preservando o registro para auditoria.
@param  cOcorr   Ocorrencia a descartar (ex: "06")
@param  cMotivo  Texto para o log
@return nDesc    Quantidade de FI2 descartadas
@author Wanderley M Silva
@since  05/11/2026
---------------------------------------------------------------------- */
Static Function fDescFI2(cOcorr, cMotivo)
    Local cAliasFI2 := GetNextAlias()
    Local cAliasZ20 := GetNextAlias()
    Local cQuery    := ""
    Local nDesc     := 0

    If Select("FI2") == 0
        ChkFile("FI2")
    EndIf

    cQuery := "SELECT R_E_C_N_O_ AS RECFI2 FROM " + RetSqlName("FI2") + " "
    cQuery += " WHERE D_E_L_E_T_ = ' ' "
    cQuery += "   AND FI2_FILIAL = '" + SE1->E1_FILORIG + "' "
    cQuery += "   AND FI2_PREFIX = '" + SE1->E1_PREFIXO + "' "
    cQuery += "   AND FI2_TITULO = '" + SE1->E1_NUM     + "' "
    cQuery += "   AND FI2_PARCEL = '" + SE1->E1_PARCELA + "' "
    cQuery += "   AND FI2_TIPO   = '" + SE1->E1_TIPO    + "' "
    cQuery += "   AND FI2_OCORR  = '" + cOcorr          + "' "
    cQuery += "   AND FI2_GERADO = '2' "

    cQuery := ChangeQuery(cQuery)
    MPSysOpenQuery(cQuery, cAliasFI2)

    While (cAliasFI2)->(!EoF())
        FI2->(DbGoTo((cAliasFI2)->RECFI2))
        If FI2->(!EoF())
            RecLock("FI2", .F.)
                FI2->(DbDelete())
            FI2->(MsUnlock())
            nDesc++
        EndIf
        (cAliasFI2)->(DbSkip())
    EndDo
    (cAliasFI2)->(DbCloseArea())

    // Registra o descarte no historico do titulo
    If nDesc > 0
        cQuery := "SELECT R_E_C_N_O_ AS RECZ20 FROM " + RetSqlName("Z20") + " "
        cQuery += " WHERE D_E_L_E_T_ = ' ' "
        cQuery += "   AND Z20_FILIAL = '" + SE1->E1_FILIAL  + "' "
        cQuery += "   AND Z20_PREFIX = '" + SE1->E1_PREFIXO + "' "
        cQuery += "   AND Z20_TITULO = '" + SE1->E1_NUM     + "' "
        cQuery += "   AND Z20_PARCEL = '" + SE1->E1_PARCELA + "' "
        cQuery += "   AND Z20_TIPO   = '" + SE1->E1_TIPO    + "' "

        cQuery := ChangeQuery(cQuery)
        MPSysOpenQuery(cQuery, cAliasZ20)

        If (cAliasZ20)->(!EoF())
            Z20->(DbGoTo((cAliasZ20)->RECZ20))
            RecLock("Z20", .F.)
                Z20->Z20_LOG := AllTrim(Z20->Z20_LOG) + CRLF + ;
                    "Instrução " + cOcorr + " pendente descartada (" + cMotivo + ") em " + ;
                    DtoC(Date()) + " " + Time() + " por " + AllTrim(cUserExec)
            Z20->(MsUnlock())
        EndIf
        (cAliasZ20)->(DbCloseArea())
    EndIf

Return nDesc

/* ----------------------------------------------------------------------
Static Function fGerInstr
Chamado 000926 - Gera o arquivo CNAB de INSTRUCOES (FI2) para UM titulo,
equivalente ao fA151Ger padrao da FINA151 (o FA150Gera e da FINA150 e
usa o grupo AFI150 - por isso dava "type mismatch" com parametros AFI151).
Le o layout (EE_CFGREC) no formato padrao de 85 bytes por linha:
  CHR(1)=Header  CHR(2)=Detalhe  CHR(3)=Trailer
@param  cArqSai   Caminho completo do arquivo de saida
@param  cArqConf  Arquivo de configuracao CNAB (ex: 237.REM)
@param  nRecSEE   RECNO da SEE (parametros do banco)
@return aRecFI2   RECNOs das FI2 gravadas no arquivo (vazio = nada gerado)
@author Wanderley M Silva
@since  05/11/2026
---------------------------------------------------------------------- */
Static Function fGerInstr(cArqSai, cArqConf, nRecSEE, cBordero, dDtIni, cPref, cNum, cParc, cTipo)
    Local aArea     := GetArea()
    Local aAreaSE1  := SE1->(GetArea())
    Local aRecFI2   := {}
    Local cAliasFI2 := GetNextAlias()
    Local cQuery    := ""
    Local nTamArq   := 0
    Local nTam      := 0
    Local nDec      := 0
    Local lHeader   := .F.
    Local lFirst    := .F.
    Local lErro     := .F.

    // Variaveis que o layout (.REM) da FINA151 pode referenciar
    Private cBanco     := mv_par05
    Private cAgencia   := mv_par06
    Private cConta     := mv_par07
    Private cSubCta    := mv_par08
    Private xConteudo  := Nil
    Private xBuffer    := ""
    Private nHdlBco    := 0
    Private nHdlSaida  := 0
    Private nSeq       := 0
    Private nSomaValor := 0
    Private nLidos     := 0
    Private nTotCnab2  := 0
    Private nLotCnab2  := 0
    Private nLinha     := 0
    Private nQtdLinLote:= 0
    Private nTotLinArq := 0

    SEE->(DbGoTo(nRecSEE))

    // Somente as instrucoes PENDENTES deste titulo
    cQuery := "SELECT R_E_C_N_O_ RECFI2, FI2_OCORR FROM " + RetSqlName("FI2") + " "
    cQuery += " WHERE D_E_L_E_T_ = ' ' "
    cQuery += "   AND FI2_FILIAL = '" + FWxFilial("FI2") + "' "
    cQuery += "   AND FI2_CARTEI = '1' "
    cQuery += "   AND FI2_NUMBOR = '" + cBordero + "' "
    cQuery += "   AND FI2_PREFIX = '" + cPref + "' "
    cQuery += "   AND FI2_TITULO = '" + cNum  + "' "
    cQuery += "   AND FI2_PARCEL = '" + cParc + "' "
    cQuery += "   AND FI2_TIPO   = '" + cTipo + "' "
    cQuery += "   AND FI2_GERADO = '2' "
    cQuery += "   AND FI2_DTOCOR BETWEEN '" + DtoS(dDtIni) + "' AND '" + DtoS(dDataBase) + "' "
    cQuery += " ORDER BY FI2_DTOCOR, R_E_C_N_O_ "

    cQuery := ChangeQuery(cQuery)
    MPSysOpenQuery(cQuery, cAliasFI2)

    If (cAliasFI2)->(EoF())
        (cAliasFI2)->(DbCloseArea())
        RestArea(aAreaSE1)
        RestArea(aArea)
        Return aRecFI2
    EndIf

    // Abre layout e cria arquivo de saida
    If !File(cArqConf)
        cMsgLog += "   [OCORRENCIA CNAB] Arquivo de configuração não encontrado: " + cArqConf + CRLF
        (cAliasFI2)->(DbCloseArea())
        RestArea(aAreaSE1)
        RestArea(aArea)
        Return aRecFI2
    EndIf

    nHdlBco   := FOpen(cArqConf, 0 + 64)
    nHdlSaida := MSFCreate(cArqSai, 0)

    If nHdlBco < 0 .Or. nHdlSaida < 0
        cMsgLog += "   [OCORRENCIA CNAB] Falha ao abrir layout ou criar " + cArqSai + " (FError " + cValToChar(FError()) + ")" + CRLF
        If nHdlBco >= 0;   FClose(nHdlBco);   EndIf
        If nHdlSaida >= 0; FClose(nHdlSaida); EndIf
        (cAliasFI2)->(DbCloseArea())
        RestArea(aAreaSE1)
        RestArea(aArea)
        Return aRecFI2
    EndIf

    nTamArq := FSeek(nHdlBco, 0, 2)

    SE1->(DbSetOrder(1))

    While (cAliasFI2)->(!EoF()) .And. !lErro

        FI2->(DbGoTo((cAliasFI2)->RECFI2))

        If SE1->(MsSeek(xFilial("SE1") + cPref + cNum + cParc + cTipo))

            nSeq++
            nSomaValor += SE1->E1_SALDO

            // Layout usa E1_OCORREN como codigo da instrucao do registro
            RecLock("SE1", .F.)
                SE1->E1_OCORREN := (cAliasFI2)->FI2_OCORR
            SE1->(MsUnlock())

            // Header (uma vez) + Detalhe
            nLidos := 0
            lFirst := .F.
            FSeek(nHdlBco, 0, 0)

            While nLidos <= nTamArq .And. !lErro
                xBuffer := Space(85)
                FRead(nHdlBco, @xBuffer, 85)

                Do Case
                    Case SubStr(xBuffer, 1, 1) == Chr(1)
                        If lHeader
                            nLidos += 85
                            Loop
                        EndIf
                    Case SubStr(xBuffer, 1, 1) == Chr(2)
                        If !lFirst
                            lFirst := .T.
                            FWrite(nHdlSaida, CRLF)
                        EndIf
                    Otherwise
                        nLidos += 85
                        Loop
                EndCase

                nTam := 1 + (Val(SubStr(xBuffer, 20, 3)) - Val(SubStr(xBuffer, 17, 3)))
                nDec := Val(SubStr(xBuffer, 23, 1))
                lErro := !fGrvCampo(nTam, nDec, SubStr(xBuffer, 24, 60))

                nLidos += 85
            EndDo

            lHeader := .T.
            AAdd(aRecFI2, (cAliasFI2)->RECFI2)
        EndIf

        (cAliasFI2)->(DbSkip())
    EndDo

    (cAliasFI2)->(DbCloseArea())

    // Trailer
    If !lErro .And. Len(aRecFI2) > 0
        FWrite(nHdlSaida, CRLF)
        nSeq++
        nLidos := 0
        FSeek(nHdlBco, 0, 0)

        While nLidos <= nTamArq .And. !lErro
            xBuffer := Space(85)
            FRead(nHdlBco, @xBuffer, 85)
            If SubStr(xBuffer, 1, 1) == Chr(3)
                nTam := 1 + (Val(SubStr(xBuffer, 20, 3)) - Val(SubStr(xBuffer, 17, 3)))
                nDec := Val(SubStr(xBuffer, 23, 1))
                lErro := !fGrvCampo(nTam, nDec, SubStr(xBuffer, 24, 60))
            EndIf
            nLidos += 85
        EndDo

        If SEE->EE_FIMLIN == "1"
            FWrite(nHdlSaida, CRLF)
        EndIf

        // Ultimo disco, como no padrao
        RecLock("SEE", .F.)
            SEE->EE_ULTDSK := StrZero(Val(SEE->EE_ULTDSK) + 1, GetSX3Cache("EE_ULTDSK", "X3_TAMANHO"))
        SEE->(MsUnlock())
    EndIf

    FClose(nHdlBco)
    FClose(nHdlSaida)

    // Falha na montagem: descarta o arquivo e nao marca nenhuma FI2
    If lErro
        FErase(cArqSai)
        aRecFI2 := {}
    EndIf

    RestArea(aAreaSE1)
    RestArea(aArea)

Return aRecFI2

/* ----------------------------------------------------------------------
Static Function fGrvCampo
Avalia a formula da linha do layout (.REM) e grava o campo no arquivo,
no tamanho/decimais definidos (equivalente ao fA151Grava padrao).
@return lOk  .F. se a formula do layout der erro
---------------------------------------------------------------------- */
Static Function fGrvCampo(nTam, nDec, cForm)
    Local cCampo := ""
    Local bErro  := ErrorBlock({|e| Break(e)})
    Local lOk    := .T.

    If Empty(cForm)
        cCampo := Space(nTam)
    Else
        Begin Sequence
            xConteudo := &(AllTrim(cForm))
        Recover
            lOk := .F.
        End Sequence

        If !lOk
            cMsgLog += "   [OCORRENCIA CNAB] Erro na fórmula do layout: " + AllTrim(cForm) + CRLF
            ErrorBlock(bErro)
            Return .F.
        EndIf

        Do Case
            Case ValType(xConteudo) == "D"
                cCampo := GravaData(xConteudo, .F.)
            Case ValType(xConteudo) == "N"
                cCampo := SubStr(StrZero(xConteudo, nTam, nDec), 1, nTam)
            Otherwise
                cCampo := SubStr(cValToChar(xConteudo), 1, nTam)
        EndCase
    EndIf

    ErrorBlock(bErro)

    If Len(cCampo) < nTam
        cCampo += Space(nTam - Len(cCampo))
    EndIf

    FWrite(nHdlSaida, cCampo, nTam)

Return .T.


/* ----------------------------------------------------------------------
Static Function fLogFalha
Chamado 000926 - registra no log do job e no Z20_LOG do titulo posicionado
a falha de ExecAuto do C68DelDev, com o detalhe do GetAutoGRLog().
---------------------------------------------------------------------- */
Static Function fLogFalha(cEtapa)
    Local aLog   := GetAutoGRLog()
    Local cDet   := ""
    Local nI     := 0

    For nI := 1 To Min(Len(aLog), 3)
        cDet += AllTrim(aLog[nI]) + " | "
    Next nI

    cMsgLog += "   [ERRO EXCLUSAO SE1] " + cEtapa + " - " + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + ;
               "/" + AllTrim(SE1->E1_PARCELA) + ": " + IIf(Empty(cDet), "sem detalhe", cDet) + CRLF

    U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, ;
               AllTrim(SE1->E1_INSTR1), "9")   // 9 = Erro - job tenta excluir de novo
Return


/* ----------------------------------------------------------------------
Static Function fRetryExc
Chamado 000926 - titulos com instrucao 02 ja enviada ao banco cuja exclusao
falhou (Z20_STATUS='9'). Reprocessa somente a exclusao, sem nova remessa.
---------------------------------------------------------------------- */
Static Function fRetryExc(cFilProc)
	Local cAlias := GetNextAlias()
	Local cQuery := ""
	Local aRecs  := {}

	cQuery := "SELECT SE1.R_E_C_N_O_ RECSE1 "
	cQuery += "  FROM " + RetSqlName("SE1") + " SE1 "
	cQuery += "  INNER JOIN " + RetSqlName("Z20") + " Z20 "
	cQuery += "    ON  Z20.Z20_FILIAL = SE1.E1_FILIAL "
	cQuery += "    AND Z20.Z20_PREFIX = SE1.E1_PREFIXO "
	cQuery += "    AND Z20.Z20_TITULO = SE1.E1_NUM "
	cQuery += "    AND Z20.Z20_PARCEL = SE1.E1_PARCELA "
	cQuery += "    AND Z20.Z20_TIPO   = SE1.E1_TIPO "
	cQuery += "    AND Z20.Z20_STATUS = '9' "
	cQuery += "    AND Z20.Z20_INSTR1 = '02' "
	cQuery += "    AND Z20.D_E_L_E_T_ = ' ' "
	cQuery += " WHERE SE1.D_E_L_E_T_ = ' ' "
	cQuery += "   AND SE1.E1_FILIAL  = '" + xFilial("SE1") + "' "
	cQuery += "   AND SE1.E1_FILORIG = '" + cFilProc + "' "
	cQuery += "   AND SE1.E1_INSTR1  = '02' "
	cQuery += "   AND SE1.E1_SALDO   > 0 "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAlias)

	While (cAlias)->(!EoF())
		AAdd(aRecs, (cAlias)->RECSE1)
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return aRecs

/*/{Protheus.doc} fBordSemCNAB
Chamado 001021 - Borderos ja gerados pelo job que ficaram sem arquivo CNAB
(Z20_STATUS = '2' e Z20_ARQCNA vazio). O job so seleciona titulo sem
bordero (fPopula), entao esses titulos nunca mais seriam enviados ao banco.
Devolve os borderos para a GeraCNABsCAOA gerar o arquivo de novo, no mesmo
bordero e com o mesmo nosso numero.
Trava contra remessa em duplicidade: o bordero so volta se nenhum titulo dele
tiver E1_IDCNAB, que a FINA150 grava quando o titulo entra no arquivo.
Mesmos filtros da fPopula: titulo em aberto, sem instrucao de cancelamento
('02'/'12') e carteira automatica ativa (P36_TPEXEC = 'A').
@type   Static Function
@author Wanderley M Silva
@since  30/11/2026
@return Array, borderos no formato do aBords {Bordero, Banco, Qtd, Valor, Arquivo, Diretorio}
/*/
Static Function fBordSemCNAB()
	Local cAlias := GetNextAlias()
	Local cQuery := ""
	Local aRet   := {}

	cQuery := "SELECT DISTINCT Z20.Z20_BORD BORDERO, SE1.E1_XBANCO BANCO "
	cQuery += "  FROM " + RetSqlName("Z20") + " Z20 "
	cQuery += "  INNER JOIN " + RetSqlName("SE1") + " SE1 "
	cQuery += "    ON  SE1.E1_FILIAL  = Z20.Z20_FILIAL "
	cQuery += "    AND SE1.E1_PREFIXO = Z20.Z20_PREFIX "
	cQuery += "    AND SE1.E1_NUM     = Z20.Z20_TITULO "
	cQuery += "    AND SE1.E1_PARCELA = Z20.Z20_PARCEL "
	cQuery += "    AND SE1.E1_TIPO    = Z20.Z20_TIPO "
	cQuery += "    AND SE1.E1_NUMBOR  = Z20.Z20_BORD "
	cQuery += "    AND SE1.D_E_L_E_T_ = ' ' "
	cQuery += " WHERE Z20.D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20.Z20_FILIAL = '" + xFilial("Z20") + "' "
	cQuery += "   AND Z20.Z20_STATUS = '2' "
	cQuery += "   AND Z20.Z20_ARQCNA = ' ' "
	cQuery += "   AND Z20.Z20_BORD   <> ' ' "
	cQuery += "   AND SE1.E1_FILIAL  = '" + xFilial("SE1") + "' "
	cQuery += "   AND SE1.E1_SALDO   > 0 "
	cQuery += "   AND ( SE1.E1_INSTR1 IS NULL OR SE1.E1_INSTR1 NOT IN ('02','12') ) "
	cQuery += "   AND SE1.E1_XCONVEN IN ( SELECT P36_CARTEI FROM " + RetSqlName("P36") + " P36 "
	cQuery += "                            WHERE P36.D_E_L_E_T_ = ' ' "
	cQuery += "                              AND P36.P36_FILIAL = '" + xFilial("P36") + "' "
	cQuery += "                              AND P36.P36_ATIVO  = 'S' "
	cQuery += "                              AND P36.P36_TPEXEC = 'A' ) "
	//Nenhum titulo do bordero pode ter ido para arquivo (evita remessa em duplicidade)
	cQuery += "   AND NOT EXISTS ( SELECT 1 FROM " + RetSqlName("SE1") + " SE1B "
	cQuery += "                     WHERE SE1B.D_E_L_E_T_ = ' ' "
	cQuery += "                       AND SE1B.E1_FILIAL  = SE1.E1_FILIAL "
	cQuery += "                       AND SE1B.E1_NUMBOR  = Z20.Z20_BORD "
	cQuery += "                       AND SE1B.E1_IDCNAB  <> ' ' ) "
	cQuery += " ORDER BY Z20.Z20_BORD "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAlias)

	While (cAlias)->(!EoF())
		AAdd(aRet, {(cAlias)->BORDERO, (cAlias)->BANCO, 0, 0, "", ""})
		cMsgLog += "   [CNAB PENDENTE] Borderô " + AllTrim((cAlias)->BORDERO) + " sem arquivo CNAB - nova geração." + CRLF
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

	If Len(aRet) == 0
		cMsgLog += "   [CNAB PENDENTE] Nenhum borderô sem arquivo CNAB para reprocessar." + CRLF
	EndIf

Return aRet

/*/{Protheus.doc} fLogZ20Err
Chamado 001021 - Grava no Z20_LOG dos titulos do bordero o motivo da falha
na geracao do arquivo CNAB. So altera os registros ainda sem arquivo
(Z20_STATUS = '2' e Z20_ARQCNA vazio); o status nao muda, para o job tentar
de novo (fBordSemCNAB). Se a ultima linha do log ja for o mesmo erro, nao
grava de novo (o job roda varias vezes ao dia).
@type   Static Function
@author Wanderley M Silva
@since  30/11/2026
@param  cNumBord, Character, numero do bordero
@param  cMotivo,  Character, motivo da falha
@return Nil
/*/
Static Function fLogZ20Err(cNumBord, cMotivo)
	Local aArea   := GetArea()
	Local cAlias  := GetNextAlias()
	Local cQuery  := ""
	Local cErro   := "Erro na geração do CNAB: " + AllTrim(cMotivo)
	Local cLogAtu := ""
	Local cUltLin := ""
	Local nPosLin := 0

	If Select("Z20") == 0
		ChkFile("Z20")
	EndIf

	cQuery := "SELECT R_E_C_N_O_ RECZ20 "
	cQuery += "  FROM " + RetSqlName("Z20") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20_FILIAL = '" + xFilial("Z20") + "' "
	cQuery += "   AND Z20_BORD   = '" + cNumBord + "' "
	cQuery += "   AND Z20_STATUS = '2' "
	cQuery += "   AND Z20_ARQCNA = ' ' "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAlias)

	While (cAlias)->(!EoF())
		Z20->(DbGoTo((cAlias)->RECZ20))
		If Z20->(!EoF())
			cLogAtu := AllTrim(Z20->Z20_LOG)
			nPosLin := RAt(CRLF, cLogAtu)
			cUltLin := IIf(nPosLin > 0, SubStr(cLogAtu, nPosLin + 2), cLogAtu)

			//Mesmo erro da execucao anterior: nao repete a linha
			If Left(cUltLin, Len(cErro)) <> cErro
				RecLock("Z20", .F.)
					Z20->Z20_LOG := cLogAtu + IIf(Empty(cLogAtu), "", CRLF) + cErro + ;
						" - em " + DtoC(Date()) + " " + Time() + " por " + AllTrim(cUserExec)
				Z20->(MsUnlock())
			EndIf
		EndIf
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

	RestArea(aArea)

Return Nil

/* ----------------------------------------------------------------------
User Function C68RETZ20
MIT044/GAP019 (ID068) - Retorno CNAB: atualiza a Z20 (status) e o
E1_INSTR2 do titulo a partir da ocorrencia retornada pelo banco.
Chamada pelo PE FA200POS, uma vez por linha de detalhe do arquivo de
retorno processado pela FINA205 (Schedule ou CNAB - Retorno).
Na fA200Ger (FINA200) o FA200POS roda logo apos o posicionamento da SEB,
ANTES da localizacao do titulo na SE1 e FORA do BEGIN TRANSACTION do
titulo: dispara tambem para titulo inexistente, e a SE1 ainda nao esta
travada pelo padrao. Em contrapartida, a gravacao da Z20 nao e desfeita
se o padrao falhar depois na baixa (o status reflete o que o banco
informou, nao o resultado da baixa no Protheus).

A Z20 e localizada pelo IDCNAB da linha (Z20_IDCNAB), e NAO pela SE1:
os cancelamentos do Dealer ja foram excluidos da SE1 (C68DelDev) quando
o retorno da instrucao 02 chega. O IDCNAB tambem impede que o retorno de
uma remessa antiga (antes de Cancelar Bordero + reenvio) altere o
registro atual.

Mapeamento Bradesco CNAB 400 (banco 237) -> Z20_STATUS:
  02        -> 4 Registrado Banco (entrada confirmada)
  14        -> 4 Registrado Banco (vencimento alterado)
  03/24     -> 5 Ocorrencia (entrada rejeitada)
  27/30/32  -> 5 Ocorrencia (baixa/alteracao/instrucao rejeitada)
  06/15/17  -> 6 Encerrado (liquidacao)
  09/10     -> 6 Encerrado (baixa)
  demais    -> somente log (ex: 28 tarifas)

Regra de nao regredir - Z20_STATUS:
  - 6 e final: nenhuma ocorrencia altera.
  - 9 com instrucao 02 (exclusao pendente - fRetryExc): somente log;
    quem encerra o titulo e a exclusao.
  - 7/8 (aguardando instrucao/compensacao): somente ocorrencia de
    encerramento (6) altera, para nao tirar o titulo da fila do job.
  - 1/2 (sem CNAB vinculado): somente log.
  - 4 nao sobrescreve 5.

Regra de nao regredir - E1_INSTR2 (prioridade do MIT, 1 = mais relevante):
  1=06/15/17  2=09/10  3=27/30/32  4=03/24  5=14  6=02
  Grava somente se a nova ocorrencia tiver prioridade maior (numero
  menor) que a ja gravada. Com a Z20 em 3 (remessa nova, ainda sem
  retorno) inicia novo ciclo e grava sem comparar.

@param  cIdCnab  IDCNAB da linha do retorno (cNumTit)
@param  cOcorr   Ocorrencia do banco (cOcorr)
@param  dBaixa   Data da ocorrencia/baixa (dBaixa)
@param  cMotBan  Motivo do banco (cMotBan)
@type   Function
@author Wanderley M Silva
@since  17/11/2026
---------------------------------------------------------------------- */
User Function C68RETZ20(cIdCnab, cOcorr, dBaixa, cMotBan)
	Local aArea     := GetArea()
	Local cAliasZ20 := GetNextAlias()
	Local cQuery    := ""
	Local nRecZ20   := 0
	Local cStAtu    := ""
	Local cStNovo   := ""
	Local cMotivo   := ""
	Local cBanco    := ""
	Local lAltera   := .F.
	Local cUsr      := ""
	Local cTxtLog   := ""

	Default cIdCnab := ""
	Default cOcorr  := ""
	Default dBaixa  := dDataBase
	Default cMotBan := ""

	// Mesmo criterio do FINA200 ao localizar o titulo (indice 16/19):
	// IDCNAB = inicio do campo "numero do titulo" da linha, no tamanho do E1_IDCNAB
	cIdCnab := AllTrim(SubStr(cValToChar(cIdCnab), 1, GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")))
	cOcorr  := AllTrim(cValToChar(cOcorr))
	cMotBan := AllTrim(cValToChar(cMotBan))

	If ValType(dBaixa) <> "D" .Or. Empty(dBaixa)
		dBaixa := dDataBase
	EndIf

	If Empty(cIdCnab) .Or. Empty(cOcorr)
		RestArea(aArea)
		Return Nil
	EndIf

	If Select("Z20") == 0
		ChkFile("Z20")
	EndIf

	// Registro mais recente do IDCNAB (PadR para usar o indice, sem TRIM na coluna).
	// Sem filtro de filial: no FA200POS o cFilAnt ainda e a filial do job (o
	// padrao so troca para a filial do titulo depois de localiza-lo), e o
	// IDCNAB e unico - o proprio FINA200 busca pelo indice 19 sem filial.
	cQuery := "SELECT R_E_C_N_O_ RECZ20 FROM " + RetSqlName("Z20") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20_IDCNAB = '" + PadR(cIdCnab, GetSX3Cache("Z20_IDCNAB", "X3_TAMANHO")) + "' "
	cQuery += " ORDER BY R_E_C_N_O_ DESC "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAliasZ20)

	If (cAliasZ20)->(!EoF())
		nRecZ20 := (cAliasZ20)->RECZ20
	EndIf
	(cAliasZ20)->(DbCloseArea())

	If nRecZ20 == 0
		Conout("[CAOA68 > RETORNO] IDCNAB " + cIdCnab + " ocorrencia " + cOcorr + " sem controle na Z20 - ignorado.")
		RestArea(aArea)
		Return Nil
	EndIf

	Z20->(DbGoTo(nRecZ20))
	cStAtu := AllTrim(Z20->Z20_STATUS)
	cBanco := AllTrim(Z20->Z20_BANCO)

	// Mapeamento validado somente para Bradesco CNAB 400
	If cBanco <> "237"
		cMotivo := "banco " + IIf(Empty(cBanco), "não informado", cBanco) + " sem mapeamento de ocorrências"
	Else
		cStNovo := fRetStDest(cOcorr)

		Do Case
			Case Empty(cStNovo)
				cMotivo := "ocorrência sem alteração de status"
			Case cStAtu == "6"
				cMotivo := "título já encerrado"
			Case cStAtu == "9" .And. AllTrim(Z20->Z20_INSTR1) == "02"
				cMotivo := "exclusão pendente (status 9) - encerramento pela exclusão do título"
			Case (cStAtu == "7" .Or. cStAtu == "8") .And. cStNovo <> "6"
				cMotivo := "aguardando instrução/compensação (status " + cStAtu + ")"
			Case cStAtu == "1" .Or. cStAtu == "2"
				cMotivo := "registro sem CNAB vinculado (status " + cStAtu + ")"
			Case cStNovo == "4" .And. cStAtu == "5"
				cMotivo := "não regride Ocorrência para Registrado Banco"
			Case cStNovo == cStAtu
				cMotivo := "status mantido"
			Otherwise
				lAltera := .T.
		EndCase

		// E1_INSTR2 antes de gravar a Z20: a regra de novo ciclo usa o status anterior
		fRetInstr2(cOcorr, cStAtu)
	EndIf

	cUsr := IIf(Type("cUserName") == "C" .And. !Empty(cUserName), AllTrim(cUserName), "job.retorno")

	cTxtLog := "Retorno CNAB ocorrência " + cOcorr + IIf(Empty(cMotBan), "", " motivo " + cMotBan) + ;
	           " de " + DtoC(dBaixa) + " processado em " + DtoC(Date()) + " " + Time() + " por " + cUsr + ": " + ;
	           IIf(lAltera, "status " + cStAtu + " -> " + cStNovo, "sem alteração de status (" + cMotivo + ")")

	Z20->(DbGoTo(nRecZ20))
	RecLock("Z20", .F.)
		If lAltera
			Z20->Z20_STATUS := cStNovo
			If cStNovo == "6"
				If Z20->(FieldPos("Z20_DTBAIX")) > 0
					Z20->Z20_DTBAIX := dBaixa
				EndIf
				If Z20->(FieldPos("Z20_MOTBAI")) > 0
					Z20->Z20_MOTBAI := cOcorr
				EndIf
			EndIf
		EndIf
		Z20->Z20_LOG := AllTrim(Z20->Z20_LOG) + CRLF + cTxtLog
	Z20->(MsUnlock())

	RestArea(aArea)

Return Nil

/* ----------------------------------------------------------------------
Static Function fRetStDest
Status de destino da Z20 para a ocorrencia do retorno (Bradesco 400).
@return cStatus  "" = ocorrencia sem alteracao de status (somente log)
@author Wanderley M Silva
@since  17/11/2026
---------------------------------------------------------------------- */
Static Function fRetStDest(cOcorr)
	Local cRet := ""

	Do Case
		Case AScan({"02","14"}, cOcorr) > 0
			cRet := "4"     // Registrado Banco
		Case AScan({"03","24","27","30","32"}, cOcorr) > 0
			cRet := "5"     // Ocorrencia (rejeicao)
		Case AScan({"06","15","17","09","10"}, cOcorr) > 0
			cRet := "6"     // Encerrado
	EndCase

Return cRet

/* ----------------------------------------------------------------------
Static Function fRankOco
Prioridade da ocorrencia para o E1_INSTR2 (tabela do MIT044).
@return nRank  1 = mais relevante ... 6; 0 = ocorrencia fora da tabela
@author Wanderley M Silva
@since  17/11/2026
---------------------------------------------------------------------- */
Static Function fRankOco(cOcorr)
	Local nRet := 0

	Do Case
		Case AScan({"06","15","17"}, cOcorr) > 0
			nRet := 1       // Liquidacao
		Case AScan({"09","10"}, cOcorr) > 0
			nRet := 2       // Baixa / cancelamento confirmado
		Case AScan({"27","30","32"}, cOcorr) > 0
			nRet := 3       // Instrucao rejeitada
		Case AScan({"03","24"}, cOcorr) > 0
			nRet := 4       // Entrada rejeitada
		Case cOcorr == "14"
			nRet := 5       // Vencimento alterado
		Case cOcorr == "02"
			nRet := 6       // Entrada confirmada
	EndCase

Return nRet

/* ----------------------------------------------------------------------
Static Function fRetInstr2
Grava a ocorrencia no E1_INSTR2 do titulo da Z20 posicionada, aplicando
a regra de nao regredir por prioridade. Nao faz nada se o titulo nao
existir mais na SE1 (cancelamento do Dealer ja excluido).
@param  cOcorr  Ocorrencia do banco
@param  cStAtu  Status da Z20 antes deste retorno
@author Wanderley M Silva
@since  17/11/2026
---------------------------------------------------------------------- */
Static Function fRetInstr2(cOcorr, cStAtu)
	Local aAreaSE1 := SE1->(GetArea())
	Local nRankNov := fRankOco(cOcorr)
	Local nRankAtu := 0

	If nRankNov == 0 .Or. SE1->(FieldPos("E1_INSTR2")) == 0
		RestArea(aAreaSE1)
		Return Nil
	EndIf

	SE1->(DbSetOrder(1)) // E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
	If SE1->(MsSeek(Z20->Z20_FILIAL + Z20->Z20_PREFIX + Z20->Z20_TITULO + Z20->Z20_PARCEL + Z20->Z20_TIPO))

		nRankAtu := fRankOco(AllTrim(SE1->E1_INSTR2))

		// Z20 em 3 = remessa nova sem retorno: novo ciclo, grava sem comparar
		If cStAtu == "3" .Or. nRankAtu == 0 .Or. nRankNov < nRankAtu
			RecLock("SE1", .F.)
				SE1->E1_INSTR2 := cOcorr
			SE1->(MsUnlock())
		EndIf

	EndIf

	RestArea(aAreaSE1)

Return Nil

/*/{Protheus.doc} fBorSemSld
Chamado 001000 - Retira do bordero, sem o FINA060, o titulo de cancelamento
manual ('12') que ja esta sem saldo. Caso da MEMO (PVM) cancelada pelo pedido
de veiculo montadora: o U_VA060FIN (VEIA060CAOA_PE.prw) zera o saldo antes do
job, e o FINA060 recusa a transferencia de titulo sem saldo (help FA060BAIX).
Faz o mesmo que a transferencia para carteira do U_C68CANCT: exclui o registro
do titulo na SEA e limpa os dados do bordero e do banco na SE1.
O E1_IDCNAB e mantido: o retorno do pedido de baixa (09/10) localiza o titulo
e a Z20 por ele (FINA200 / U_C68RETZ20).
@type   Static Function
@author Wanderley M Silva
@since  26/11/2026
@param  nRecSE1, Numeric, RECNO do titulo na SE1
@return Logical, .T. se retirou do bordero
/*/
Static Function fBorSemSld(nRecSE1)
	Local aArea    := FWGetArea()
	Local cAliasEA := GetNextAlias()
	Local cQuery   := ""
	Local lRet     := .F.

	SE1->(DbGoTo(nRecSE1))
	If SE1->(EoF()) .Or. SE1->E1_SALDO > 0 .Or. Empty(SE1->E1_NUMBOR)
		FWRestArea(aArea)
		Return .F.
	EndIf

	If Select("SEA") == 0
		ChkFile("SEA")
	EndIf

	cQuery := "SELECT R_E_C_N_O_ RECSEA FROM " + RetSqlName("SEA") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND EA_FILIAL  = '" + xFilial("SEA")  + "' "
	cQuery += "   AND EA_NUMBOR  = '" + SE1->E1_NUMBOR  + "' "
	cQuery += "   AND EA_PREFIXO = '" + SE1->E1_PREFIXO + "' "
	cQuery += "   AND EA_NUM     = '" + SE1->E1_NUM     + "' "
	cQuery += "   AND EA_PARCELA = '" + SE1->E1_PARCELA + "' "
	cQuery += "   AND EA_TIPO    = '" + SE1->E1_TIPO    + "' "
	cQuery += "   AND EA_CART    = 'R' "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAliasEA)

	Begin Transaction
		//Registro do titulo no bordero (o padrao exclui a SEA na transferencia para carteira)
		While (cAliasEA)->(!EoF())
			SEA->(DbGoTo((cAliasEA)->RECSEA))
			If SEA->(!EoF())
				RecLock("SEA", .F.)
					SEA->(DbDelete())
				SEA->(MsUnlock())
			EndIf
			(cAliasEA)->(DbSkip())
		EndDo

		//Mesmos campos que a transferencia do U_C68CANCT limpa (carteira, sem banco e sem nosso numero)
		SE1->(DbGoTo(nRecSE1))
		RecLock("SE1", .F.)
			SE1->E1_SITUACA := PadR("0", GetSX3Cache("E1_SITUACA", "X3_TAMANHO"))
			SE1->E1_PORTADO := PadR("",  GetSX3Cache("E1_PORTADO", "X3_TAMANHO"))
			SE1->E1_AGEDEP  := PadR("",  GetSX3Cache("E1_AGEDEP",  "X3_TAMANHO"))
			SE1->E1_CONTA   := PadR("",  GetSX3Cache("E1_CONTA",   "X3_TAMANHO"))
			SE1->E1_NUMBCO  := PadR("",  GetSX3Cache("E1_NUMBCO",  "X3_TAMANHO"))
			SE1->E1_NUMBOR  := PadR("",  GetSX3Cache("E1_NUMBOR",  "X3_TAMANHO"))
			SE1->E1_DATABOR := CToD("")
		SE1->(MsUnlock())

		lRet := .T.
	End Transaction

	(cAliasEA)->(DbCloseArea())

	FWRestArea(aArea)

Return lRet
