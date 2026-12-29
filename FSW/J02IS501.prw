#Include "Totvs.ch"
#Include "TopConn.ch"
#Include "FwLibVersion.ch"

#DEFINE DATAOCORRENCIA		2
#DEFINE NUMEROBORDERO		3
#DEFINE CODIGOOCORRENCIA	4
#DEFINE DESCOCORRENCIA		5
#DEFINE TIPOTITULO			6
#DEFINE PREFIXOTITULO		7
#DEFINE NUMTITULO			8
#DEFINE PARCELATITULO		9
#DEFINE CHAVESE1			10
#DEFINE RECNOFI2			11
#DEFINE FILTITULO			12

Static lFWCodFil := .T.
Static __lF151Bor := ExistBlock("F151Bor")
Static __lCachQry := Nil
/* ----------------------------------------------------------------------
Static Function J02IS501
Job para gerar CNABs de ocorrências de tÍ­tulos a receber
@type  Function
@param
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
User Function J02IS501(	aParam	as array )
	Local aArea			:= {} 
	Local aButtons 		:= {}
	Local aSays    		:= {}
	Local nOpcA			:= 0
	Local cMsgFim		:= ""
	Local cUserLoc  	:= ""
    Local cSenhLoc  	:= ""

    Private lBlind  	:= .T.
	Private cDiretorio	:= ""
	Private cArqLog		:= ""
	Private cTxtLog		:= ""
	Private nFI2RecAtu	:= 0

	Default aParam		:= {}

	if Len(aParam) > 0	//Execução via Schedule

	 	cUserLoc	    := GetSrvProfString("FS_RPCUSER","")
    	cSenhLoc	    := GetSrvProfString("FS_RPCPASSWORD","")

		RpcSetEnv(aParam[1]	,aParam[2]	,cUserLoc	,cSenhLoc	,"FIN" )
        
		lBlind := .T.		
        fExecJob()

	else	//Execução via Tela

		aArea 	:= FWGetArea()
        lBlind 	:= .F.

		aAdd(aButtons   ,{ 1,.T.,{ |o|nOpcA := 1 ,o:oWnd:End()   } }     )
		aAdd(aButtons   ,{ 2,.T.,{ |o|nOpcA := 0 ,o:oWnd:End()   } }     )
		
		aAdd(aSays      ,"Esta rotina ira realizar a geração de arquivos CNABs de Títulos a Receber	com"     )
		aAdd(aSays      ,"alterações posteriores ao envio do arquivo ao banco [Nova instrução de envio]"     )
	
		FormBatch( "CAOA68 - Envio de Ocorrências"    ,aSays  ,aButtons )

		If nOpca == 1

       		Processa({ || fExecJob( @cMsgFim ) }	,"Processando CNAB de instrucoes bancarias...")			
			cMsgFim	+= CRLF + "Consuslte o LOG completo " + CRLF + Alltrim( PadR( Alltrim(cArqLog)	,60 ) )
			
		Else

			cMsgFim	:= "Processo abortado pelo operador!"

		Endif		
		
		Aviso( "Final de Processamento"	,cMsgFim	,{"OK"} )		

		FWRestArea(aArea)
	endif 

Return
/* ----------------------------------------------------------------------
Static Function fExecJob
Função que criará ambiente para cada filial e iniciar chamar a rotina de processamento do job
@type  Function
@param
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fExecJob( cMsgFim	as character )
    Local aFil      := {}
    Local nI        := 0  
    Local cFil      := ""
	Local nTotArq	:= 0   
	Local nHdlError	:= 0

	cTxtLog	:= "Arquivo LOG execução CAOA68 [Envio de Ocorrências] - " + FWTimeStamp(2) + CRLF + CRLF

    if !lBlind
		
		//Se por tela, executar somente da filial corrente        
		cTxtLog	+= "EXECUÇÃO [EMPRESA -" + cEmpAnt + "| FILIAL - " + cFilAnt + "]" + CRLF
		cMsgFim	+= cTxtLog
		nTotArq := fExecutar()
		cMsgFim	+= "Gerado(s) - " + Strzero( nTotArq	,10	,0 ) + " Arqruivo(s) CNAB(s)" + CRLF

	else

		//Para job executar em todas as filiais		
		aFil := LoadFils() 

		For nI := 1 to Len(aFil)

			cFil    := aFil[nI]//aEmp[nI][2]
			cFilAnt := cFil
			cNumEmp := cEmpAnt + cFil  

			cTxtLog	+= "EXECUÇÃO [ EMPRESA -" + cEmpAnt + "| FILIAL - " + cFilAnt + "]" + CRLF
			cMsgFim	+= cTxtLog
			nTotArq := fExecutar()
			cMsgFim	+= "Gerado(s) - " + Strzero( nTotArq	,10	,0 ) + " Arqruivo(s) CNAB(s)" + CRLF
			
		Next

    endif
	
	cArqLog		:= "/tmp/"+DtoS( date() ) + StrTran( time()	,":"	,"" ) + "LOG_CAOA68_EnvioOcorrencias.TXT"	
	nHdlError 	:= FCreate( cArqLog, 0 )

	FWrite( nHdlError, cTxtLog 	)
	FClose( nHdlError 			)

Return
/* ----------------------------------------------------------------------
Static Function fExecutar
Função que executará a chamada da geração do CNAB para cada borderô
@type  Static Function
@param número de borderô e atributos bancários
@return 
@author Fabio Andrade
@since 05/01/2026
---------------------------------------------------------------------- */
Static Function fExecutar()
    Local nJ        := 0
    Local aBorderos := {}
    Local cMsg      := ""
	Local nArqGer	:= 0
	Local aAreaFI2	:= FI2->( FWGetArea() )

    cMsg := "Iniciando o processo da filial: " + cFilAnt
    fLogMsg(cMsg)

    FI2->(dbSetOrder(1))	//FI2_FILIAL+FI2_CARTEI+FI2_NUMBOR+FI2_PREFIX+FI2_TITULO+FI2_PARCEL+FI2_TIPO+FI2_CODCLI+FI2_LOJCLI+FI2_OCORR+FI2_GERADO

    aBorderos := fGetBord()

	if !lBlind
		ProcRegua( Len(aBorderos) )
	endif

    cMsg := "Quantidade de borderos: " + cValToChar(Len(aBorderos)) + " da filial " + cFilAnt
    fLogMsg(cMsg)
    
    for nJ := 1 To Len(aBorderos)

        cNumBord := aBorderos[nJ][1]    
        
        //Gerar arquivo de CNAB para cada borderô
        cArqCNAB := fGerarCnab( aBorderos[nJ] ) 
		Sleep(1000) 		

        if !Empty( cArqCNAB )   

			nArqGer++	//Quantidade de Arquivos CNABs gerados
			cTxtLog	+= 	"Borderô - " + Padr( cNumBord	,GetSX3Cache( "E1_NUMBOR"	,"X3_TAMANHO" ) ) +;
						" |Arquivo CNAB - "  + Alltrim( cArqCNAB ) + CRLF
			     			
							
			//Atualiza a tabela Z30
            AtzZ20CNAB(cNumBord, cArqCNAB)

			//Atualiza campo FI2_XRET45='2' não gerado
			fAtuFI2X45(cNumBord, aBorderos[nJ][11])

        endif

    next

    aBorderos := {}

    cMsg := "Fim do processo da filial: " + cFilAnt

    fLogMsg(cMsg)

	FWRestArea( aAreaFI2 )

Return(nArqGer)

/* ----------------------------------------------------------------------
Static Function fGerarCnab
Função que receberá os parâmetros para geração do CNAB utlizando o grupo de perguntas AFI151
@type  Static Function
@param número de borderô e atributos bancários
@return o nome do arquivo gerado
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fGerarCnab(aDados)
    Local cBordero  := aDados[1] 
    Local cBanco    := aDados[2]         
    Local cAgencia  := aDados[3]        
    Local cConta    := aDados[4]       
    Local cSubConta := aDados[5]
    Local cArqConf  := aDados[6] 
    Local cDeData   := aDados[8]
    Local cAteData  := aDados[9]
    Local cFilSE1   := aDados[10]
	Local cArqSaida	:= ""
	Local aAreaFI2	:= FI2->( FWGetArea() )
	Local aArea		:= FWGetArea()

	cDiretorio:= aDados[7]
    //Atribuindo o nome do arquivo
    cArqSaida := U_fGetArqSaida(@cDiretorio, cBanco, cAgencia, cConta, Alltrimm(cFilSE1), Alltrim(aDados[11]))

	//Define local de envio
    PutMV("MV_LOCENV", cDiretorio)
    
    //Carrega grupo de perguntas rotina
    Pergunte("AFI151",.F.)

    mv_par01 := cBordero        // Do Bordero
    mv_par02 := cBordero        // Ate o Bordero 	
    mv_par03 := cArqConf        // Arq.Config 		 
    mv_par04 := cArqSaida       // Arq. Saida    	
    mv_par05 := cBanco          // Banco   
    mv_par06 := cAgencia        // Agencia  
    mv_par07 := cConta          // Conta   		
    mv_par08 := cSubConta       // Sub-Conta  	      
    mv_par09 := 1               // Cnab 1 / Cnab 2    
    mv_par10 := 2               // Considera Filiais  
    mv_par11 := cFilAnt         // De Filial   
    mv_par12 := cFilAnt         // Ate Filial 
    mv_par13 := StoD(cDeData)   //De Ocorrência 
    mv_par14 := StoD(cAteData)  //Até Ocorrência
    mv_par15 := 1               // Considera gerados?	
    mv_par16 := 2               // Considera Filiais

    fXfA151Ger("FI2")

    //Verifica se o arquivo foi gerado e não está vazio
    if !fCheckArq(cDiretorio+cArqSaida)

        fLogMsg("Erro na geracao do arquivo " + cArqSaida)

        cArqSaida := ""
        
		if !lBlind			
            ExibeHelp("J02IS501", "Erro na geracao do arquivo " + cArqSaida, "Verifique as configuracoes de parametros bancarios (SEE).")   
        endif

	Else
			
		FI2->( msGoTo( nFI2RecAtu ) )	
		
		RecLock('FI2',.F.)					
			FI2->FI2_GERADO := "1"
			FI2->FI2_DTGER  := dDataBase
		FI2->( MsUnLock() )		


    endif

	FWRestArea( aAreaFI2 	)
	FWRestArea( aArea 		)

Return(cArqSaida)
/* ----------------------------------------------------------------------
Static Function fGetBord
Função para popular o array com os borderôs e atributos bancários que serão processados
@type  Static Function
@param 
@return array com os borderôs e atributos bancários
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fGetBord()
    Local aBord := {}
    Local cAlias:= GetNextAlias()
    
    BeginSQL Alias cAlias
        SELECT 
            E1_FILIAL, FI2_CARTEI, FI2_NUMBOR, EE_CODIGO, EE_AGENCIA, EE_CONTA, EE_SUBCTA, EE_CFGREC, EE_XDIRREM, MIN(FI2_DTOCOR) MIN_DTOCOR, MAX(FI2_DTOCOR) MAX_DTOCOR
        FROM
            (SELECT FI2_FILIAL, E1_FILIAL, FI2_CARTEI, FI2_TITULO, FI2_PREFIX, FI2_PARCEL, FI2_TIPO, FI2_CODCLI, FI2_LOJCLI, FI2_NUMBOR, FI2_DTOCOR, MAX(FWI_SEQ) FWI_SEQ
                FROM %Table:FI2% FI2
                INNER JOIN %Table:SE1% SE1 ON FI2_FILIAL=E1_FILORIG AND FI2_TITULO=E1_NUM AND FI2_PREFIX=E1_PREFIXO AND FI2_PARCEL=E1_PARCELA AND FI2_TIPO=E1_TIPO 
                INNER JOIN %Table:FWI% FWI ON FI2_FILIAL=E1_FILORIG AND FWI_FILIAL=E1_FILIAL AND FI2_TITULO=FWI_NUMERO AND FI2_PREFIX=FWI_PREFIX AND FI2_PARCEL=FWI_PARCEL AND FI2_TIPO=FWI_TIPO 
                WHERE FI2.%NotDel% AND SE1.%NotDel% AND FWI.%NotDel%  AND FI2.FI2_FILIAL =  %xFilial:FI2%  AND FI2.FI2_GERADO='2'
                GROUP BY FI2_FILIAL, FI2_CARTEI, E1_FILIAL, FI2_TITULO, FI2_PREFIX, FI2_PARCEL, FI2_TIPO, FI2_CODCLI, FI2_LOJCLI, FI2_NUMBOR, FI2_DTOCOR
             ) FI2 
        INNER JOIN %Table:FWI% FWI
            ON FI2.E1_FILIAL=FWI_FILIAL AND FI2_TITULO=FWI_NUMERO AND FI2_PREFIX=FWI_PREFIX AND FI2_PARCEL=FWI_PARCEL AND FI2_TIPO=FWI_TIPO AND FI2.FWI_SEQ=FWI.FWI_SEQ AND FWI.%NotDel%
        INNER JOIN %Table:SEE% SEE 
            ON FI2.E1_FILIAL=EE_FILIAL AND CASE WHEN FWI_BANCO=' ' THEN FWI_BCOANT ELSE FWI_BANCO END=EE_CODIGO AND CASE WHEN FWI_AGENCI=' ' THEN FWI_AGEANT ELSE FWI_AGENCI END=EE_AGENCIA AND CASE WHEN FWI_CONTA=' ' THEN FWI_CONANT ELSE FWI_CONTA END=EE_CONTA AND EE_CFGREC<>' ' AND SEE.%NotDel%            
        GROUP BY 
            E1_FILIAL, FI2_CARTEI, FI2_NUMBOR, EE_CODIGO, EE_AGENCIA, EE_CONTA, EE_SUBCTA, EE_CFGREC, EE_XDIRREM
	EndSQL

    While (cAlias)->(!EOF())
        aADD(aBord,{								;
					(cAlias)->FI2_NUMBOR			; //01-cBordero
					, (cAlias)->EE_CODIGO			; //02-cBanco
					, (cAlias)->EE_AGENCIA			; //03-cAgencia
					, (cAlias)->EE_CONTA			; //04-cConta
					, (cAlias)->EE_SUBCTA			; //05-cSubConta
					, alltrim((cAlias)->EE_CFGREC)	; //06-cArqConf
					, alltrim((cAlias)->EE_XDIRREM)	; //07-cDiretorio
					, (cAlias)->MIN_DTOCOR			; //08-cDeData
					, (cAlias)->MAX_DTOCOR			; //09-cDeData
					, (cAlias)->E1_FILIAL			; //10-cFilSE1
					, (cAlias)->FI2_CARTEI			; //11-Carteira
					})
        (cAlias)->(dbSkip())
    Enddo

    (cAlias)->(DbCloseArea())

Return aBord
/* ----------------------------------------------------------------------
Static Function fGetArqSaida
Função retornar o nome do diretório e do arquivo de saÍ­da conforme parâmetros do banco
@type  Static Function  
@param 
@return string com o nome do diretório e do arquivo de saÍ­da
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
User Function fGetArqSaida(cDiretorio, cBanco, cAgencia, cConta, cFilSE1, cCarteira)
    Local cAux := alltrim(cDiretorio)

    cAux := replace(cAux, "\", "/")
    if right(cAux, 1) != "/" 
        cAux += "/" //camimho do servidor
    Endif
    if left(cAux, 1) != "/" 
        cAux := "/" + cAux //camimho do servidor
    Endif

	cDiretorio := cAux

    cAux += alltrim(cFilSE1) + "/AR/" + AllTrim(Posicione("SA6", 1, FWxFilial("SA6") + cBanco+cAgencia+cConta, "A6_NREDUZ" )) + "/remessa/processados/"
	

    cAux := "AR"+ALLTRIM(cFilSE1)+ALLTRIM(cBanco)+cCarteira+DtoS(date())+STRTRAN(TIME(),":","")+".TXT"    
    
Return cAux
/* ----------------------------------------------------------------------
Static Function fLogMsg
Função que loga as etapas do processo
@type  Static Function
@param 
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fLogMsg(cMsg)
    if !lBlind
        IncProc(cMsg)
    endif
    FWLogMsg("INFO", /*cTransactionId*/, "JOBCAOA", /*cCategory*/, /*cStep*/, /*cMsgId*/, cMsg, /*aMsg*/, /*nMensure*/, /*nElapseTime*/, /*aFilesAccess*/)
    conout(cMsg)
Return
/* ----------------------------------------------------------------------
Static Function fLogMsg
Função que loga as etapas do processo
@type  Static Function
@param 
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fCheckArq(cFile)
    Local lRet := .F.
    Local nTamanho := 0
    Local oFile := Nil

    If !Empty(cFile) .And. File(cFile)
        oFile := FWFileReader():New(cFile)
        If oFile:Open()
            nTamanho := oFile:GetFileSize()
        endif
        oFile:Close()

        if nTamanho > 0
            lRet := .T. 
        endif
    EndIf

Return lRet
/* ----------------------------------------------------------------------
Static Function fAtuFI2X45
Função que atualiza o campo FI2_XRET45
@type  Static Function
@param Numero do Bordero, Numero da Carteira
@return 
@author Fabio Andrade
@since 30/12/2025
---------------------------------------------------------------------- */
Static Function fAtuFI2X45(cNumBord, cCarteira)
	Local aArea		:= FWGetArea()
	Local aAreaFI2	:= FI2->( FWGetArea() )

	dbSelectArea("FI2")
	dbSetOrder(1)

	If FI2->(dbSeek(FWxFilial("FI2")+cCarteira+cNumBord))

		While FI2->(!EOF()) .AND. FI2->FI2_NUMBOR == cNumBord .AND. FI2->FI2_CARTEI == cCarteira 
			
			if FI2->FI2_GERADO == "1" .AND. Empty(FI2->FI2_XREM45)
								
				RecLock("FI2", .F.)
					FI2->FI2_XREM45 := "2"
				FI2->( MsUnlock() )				

			endif

			FI2->(dbSkip())
		Enddo
			
	endif

	FWRestArea( aAreaFI2	)
	FWRestArea( aArea		)

Return(.T.)
/* ----------------------------------------------------------------------
Static Function AtzZ20CNAB
Função para atualizar registros na Z20 com nome do arquivo CNAB 
semelhante ao do fonte CAOA68, porém só com tÍ­tulos da FI2
@type  Function
@param cNumBord, Caractere, Número do borderô
@param cArqCNAB, Caractere, Nome do arquivo CNAB gerado
@return lRet, Lógico, .T. se registros foram atualizados com sucesso
@author Fabio Andrade
@since 05/01/2026
---------------------------------------------------------------------- */
Static Function AtzZ20CNAB(cNumBord, cArqCNAB)
    Local aArea     := FWGetArea()
	Local aAreaZ20	:= Z20->( FwGetArea() )
    Local cAlias    := GetNextAlias()
    Local cQuery    := ""
    Local lRet      := .T.

    // Monta query para buscar tÍ­tulos do borderô
    cQuery := " SELECT Z20_FILIAL, Z20_TITULO "
    cQuery += " FROM " + RetSqlName("Z20") + " Z20 "
    cQuery += " INNER JOIN " + RetSqlName("SE1") + " SE1 ON Z20_FILIAL=E1_FILIAL AND Z20_TITULO=E1_NUM AND Z20_PARCEL=E1_PARCELA AND Z20_PREFIX=E1_PREFIXO AND Z20_TIPO=E1_TIPO "
    cQuery += " INNER JOIN " + RetSqlName("FI2") + " FI2 ON E1_FILORIG=FI2_FILIAL AND FI2_TITULO=E1_NUM AND FI2_PARCEL=E1_PARCELA AND FI2_PREFIX=E1_PREFIXO AND FI2_TIPO=E1_TIPO "
    cQuery += " WHERE Z20.D_E_L_E_T_ = ' ' "
    cQuery += " AND SE1.D_E_L_E_T_ = ' ' "
    cQuery += " AND FI2.D_E_L_E_T_ = ' ' "
    cQuery += " AND Z20_FILIAL = '" + FWxFilial("Z20") + "' "
    cQuery += " AND Z20_BORD = '" + cNumBord + "' "

    // Executa a query
    DbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAlias, .F., .T.)

    // Atualiza os registros
    While !(cAlias)->(EOF())
        dbSelectArea("Z20")
        dbSetOrder(1) // Z20_FILIAL+Z20_TITULO
        If dbSeek((cAlias)->Z20_FILIAL + (cAlias)->Z20_TITULO)
            RecLock("Z20", .F.)
                Z20->Z20_STATUS  := "2" // Status Enviado (2=E)
                Z20->Z20_ARQCNA  := cArqCNAB
                Z20->Z20_USUARI  := RetCodUsr()
                Z20->Z20_LOG     := Z20->Z20_LOG + CRLF + "CNAB gerado em " + DtoC(Date()) + " " + Time() + " por " + UsrRetName(RetCodUsr())
            Z20->(MsUnlock())
        EndIf
        (cAlias)->(DbSkip())
    EndDo

    // Fecha a query
    (cAlias)->(DbCloseArea())

	FwRestArea( aAreaZ20	)
    FWRestArea( aArea		)

Return lRet
/*/{Protheus.doc} fXfA151Ger
			Rotina padrão de geração CNAB [FinA151 - fA151Ger() ] 
            Comunicão Bancária - Envio

@author     Alexandre Caetano 
@since      
@param      cAlias  ,character ,Arquivo temporário 
                             
@version    12.1.2410
/*/
Static Function fXfA151Ger(cAlias)
	LOCAL nTamArq			:=0
	LOCAL lHeader			:=.F.
	Local lFirst			:=.F.
	Local lFirst2			:=.F.
	LOCAL nTam				:= 0
	LOCAL nDec				:= 0
	LOCAL nUltDisco			:=0
	LOCAL nSavRecno 		:= recno()
	LOCAL lFIN151_1 		:= ExistBlock("FIN151_1")
	LOCAL lFIN151_2 		:= ExistBlock("FIN151_2")
	LOCAL lFIN151_3 		:= ExistBlock("FIN151_3")
	LOCAL lFINA151  		:= ExistBlock("FIN151")
	Local lFinCnab2 		:= ExistBlock("FINCNAB2")
	LOCAL nRegEmp 			:= SM0->(RecNo())
	LOCAL cFilDe	
	LOCAL cFilAte	
	LOCAL lIdCnab 			:= .T.
	Local cArqGerado 		:= ""
	Local lF151Sum 			:= ExistBlock("F151SUM")
	Local lAtuDsk 			:= .F.
	Local lCnabEmail 		:= .F.
	Local aItems			:=	{}
	Local nX	
	Local cQuery    		:= ""
	Local oQry151	
	Local nParam 			:= 1
	Local cAliasFI2 		:= ""
	Local lVldAlca  		:= FindFunction('F713VldAlCa') .AND. F713VldAlCa()
	Local lPesqBord 		:= .F.
	Local cApiMSG 			:= ""
	Local nFilAtu			:= 1
	Local aAreas			:= {	SA6->( FWGetArea() )	,;
									SEE->( FWGetArea() )	,; 	
									FI2->( FWGetArea() )	,; 	
									SE1->( FWGetArea() )	,; 	
									SA1->( FWGetArea() )	,; 	
									SE9->( FWGetArea() )	,; 	
									SEA->( FWGetArea() )	 ;
							   }

	Private aSelFil			:= {}
	//Variáveis FINA151
	Private cBanco
	Private cAgencia
	Private xConteudo
	Private nHdlBco    		:= 0
	Private nHdlSaida  		:= 0
	Private nSeq       		:= 0
	Private nSomaValor 		:= 0
	Private xBuffer
	Private nLidos 			:= 0
	Private nTotCnab2 		:= 0 	// Contador de Lay-out nao deletar
	Private nLotCnab2		:= 0 	// Contador de Lotes do arquivo
	Private nLinha 			:= 0 	// Contador de Linhas nao deletar
	Private nQtdLinLote		:= 0 	// Contador de linhas do detalhe do lote
	Private nTotLinArq		:= 0 	// Contador de linhas do CNAB

	//Posiciona no Banco indicado                               
	cBanco  	:= mv_par05
	cAgencia	:= mv_par06
	cConta  	:= mv_par07
	cSubCta 	:= mv_par08

	__lCachQry 	:= IIf(__lCachQry == Nil, FwLibVersion() >= "20211116", __lCachQry)

	
	SA6->( dbSetOrder(1) ) //A6_FILIAL+A6_COD+A6_AGENCIA+A6_NUMCON
	If !SA6->( ( dbSeek( FWxFilial("SA6") + cBanco + cAgencia + cConta ) ) )	

		Help(" ",1,"FA150BCO")

		AEval( aAreas	,{ |area| FWRestArea(area) } )
		Return .F.

	Endif

	SEE->( dbSetOrder(1) ) //EE_FILIAL+EE_CODIGO+EE_AGENCIA+EE_CONTA+EE_SUBCTA	
	If !SEE->( dbSeek(cFilial+cBanco+cAgencia+cConta+cSubCta) )

		Help(" ",1,"PAR150")

		AEval( aAreas	,{ |area| FWRestArea(area) } )
		Return .F.

	Else
		
		If Val(SEE->EE_FAXFIM)-Val(SEE->EE_FAXATU) < 100
			Help(" ",1,"FAIXA150")
		Endif

	Endif

	//mv_par16 = 2 [Valor fixo atribuido pela rotina]
	cFilDe 		:= cFilAnt
	cFilAte		:= cFilAnt
	aSelFil 	:= {cFilAnt}
	cFilOri		:= cFilAnt
	cFilAnt 	:= aSelFil[nFilAtu]

	nParam 		:= 1

	cQuery := " SELECT 	FI2_CARTEI 	,FI2_FILIAL 	,FI2_GERADO	,FI2_DTOCOR	,FI2_NUMBOR	, 					"
	cQuery += " 		FI2_OCORR 	,FI2_DESCOC 	,FI2_TIPO 	,FI2_PREFIX ,FI2_TITULO , FI2_PARCEL	, 	"
	cQuery += " 		FI2_CODCLI 	,FI2_LOJCLI		,R_E_C_N_O_ RECFI2 										"
	cQuery += " FROM ? 	FI2																					"
	cQuery += " WHERE 	FI2_FILIAL = ? AND 																	"
	cQuery += " 		FI2_CARTEI = ? AND 																	"
	cQuery += " 		( FI2_NUMBOR >= ? AND FI2_NUMBOR <= ? ) AND 										"
	cQuery += " 		FI2_DTOCOR BETWEEN ? AND ? AND 														"

	If lVldAlca
		cQuery += " FI2_BORAPI <> ? AND "
	EndIf

	cQuery += " D_E_L_E_T_ = ? "

	cQuery := ChangeQuery(cQuery)

	oQry151 := IIf(__lCachQry, FwExecStatement():New(cQuery), FWPreparedStatement():New(cQuery))

	oQry151:SetUnsafe( nParam++	,RetSqlName("FI2")	)
	oQry151:SetString( nParam++	,FWxFilial("FI2")	)
	oQry151:SetString( nParam++	,"1"				)
	oQry151:SetString( nParam++	,mv_par01			)
	oQry151:SetString( nParam++	,mv_par02			)

	oQry151:SetDate( nParam++	,mv_par13			)
	oQry151:SetDate( nParam++	,mv_par14			)

	If lVldAlca
		oQry151:SetString(nParam++, "S")
	EndIf

	oQry151:SetString(nParam++, " ")

	cAliasFI2 := IIf(__lCachQry, oQry151:OpenAlias(), MpSysOpenQuery(oQry151:GetFixQuery()))

	//Inicia a leitura do arquivo de Titulos		
	FI2->( DbSetOrder(1) )	//FI2_FILIAL+FI2_CARTEI+FI2_NUMBOR+FI2_PREFIX+FI2_TITULO+FI2_PARCEL+FI2_TIPO+FI2_CODCLI+FI2_LOJCLI+FI2_OCORR+FI2_GERADO
	
	While (cAliasFI2)->( !Eof())

		If __lF151Bor
			lPesqBord := ExecBlock('F151Bor',.F.,.F.)
		Else 
			//Pesquisa o Borderô em todas as filiais + Posiciona na SEA			
			lPesqBord := Fa150PesqBord( (cAliasFI2)->FI2_NUMBOR, , 'R')	
		EndIf 
		//---

		//Posiciono na FI2 novamente para leitura do campo memo FI2_APIMSG
		If FI2->( DbSeek(	FWxFilial("FI2")			+;
							(cAliasFI2)->FI2_CARTEI		+;
							(cAliasFI2)->FI2_NUMBOR		+;
							(cAliasFI2)->FI2_PREFIX		+; 
							(cAliasFI2)->FI2_TITULO		+;
							(cAliasFI2)->FI2_PARCEL		+;
							(cAliasFI2)->FI2_TIPO		 ;
						) 								 ;
				)

			cApiMSG := FI2->FI2_APIMSG 

		EndIf

		If (cAliasFI2)->FI2_CARTEI == "1"

			//Mantendo Código padrão FinA151
			If lPesqBord
				//Valida dados do pergunte contra SEA
				If cBanco+cAgencia+cConta != SEA->(EA_PORTADO+EA_AGEDEP+EA_NUMCON)	
					
					if (cBanco+cAgencia+cConta != StrTran(cApiMSG, "|", "")) 
						
					Endif

				EndIf

			EndIf 
			//---

			If (lPesqBord .And. cBanco+cAgencia+cConta == SEA->(EA_PORTADO+EA_AGEDEP+EA_NUMCON)) .Or. (cBanco+cAgencia+cConta == StrTran(cApiMSG, "|", ""))

				AAdd(aItems,{	.T.											,;		//01 - Marca
								Stod( (cAliasFI2)->FI2_DTOCOR )				,;		//02
								(cAliasFI2)->FI2_NUMBOR						,;		//03	
								(cAliasFI2)->FI2_OCORR						,;		//04
								(cAliasFI2)->FI2_DESCOC						,;		//05
								(cAliasFI2)->FI2_TIPO						,;		//06
								(cAliasFI2)->FI2_PREFIX						,;		//07
								(cAliasFI2)->FI2_TITULO						,;		//08
								(cAliasFI2)->FI2_PARCEL						,;		//09
									FWxFilial("SE1")			+;					
									(cAliasFI2)->(	FI2_CODCLI	+;
													FI2_LOJCLI	+;					//10 - Chave
													FI2_PREFIX	+;
													FI2_TITULO	+;
													FI2_PARCEL	+;
													FI2_TIPO	 ;
												 )							,;		
								(cAliasFI2)->RECFI2							,;		//11 - Recno
								FWxFilial("SE1") 						 	 ;		//12 - Filial SE1
							}												 ;
					)

			Endif

		Endif

		(cAliasFI2)->(DbSkip())

	Enddo

	(cAliasFI2)->(DbCloseArea())	
	
	If oQry151 != Nil 
		oQry151:Destroy()
	EndIF

	//Mantendo Código pardrão FinA151
	cFilAnt	:=	cFilOri
	dbSelectArea("SM0")
	dbSeek(cEmpAnt+cFilAnt)
	//---

	If Len(aItems) > 0

		U_fxAbrePar(@cArqGerado)	//Cria arquivo TXT 

		nTotCnab2   := 0
		nSeq 		:= 0

		if !isBlind()
			ProcRegua(Len(aItems))
		Endif

		SE1->( dbSetOrder(2) ) 	//E1_FILIAL+E1_CLIENTE+E1_LOJA+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
		SA1->( dbSetOrder(1) )
		SE9->( dbSetOrder(1) )
		
		For nX := 1 To Len(aItems)

			if !isBlind()
				IncProc() 
			Endif

			If SE1->( MsSeek(aItems[nX][CHAVESE1]) )

				SA1->( dbSeek( FWxFilial("SA1") + SE1->E1_CLIENTE + SE1->E1_LOJA ) )						

				lCnabEmail := (SA1->A1_BLEMAIL == "1")
				
				If lFin151_1
					Execblock("FIN151_1",.F.,.F.)
				Endif
				
				// Posiciona no Contrato bancario 												
				SE9->( dbSeek(FWxFilial("SE9") + SE1->(E1_CONTRAT+E1_PORTADO+E1_AGEDEP)) )				

				nSeq++
				If lF151Sum
					nSomaValor += ExecBlock("F151SUM",.F.,.F.)
				Else
					nSomaValor += SE1->E1_SALDO
				Endif

				RecLock('SE1',.F.)
					SE1->E1_OCORREN := aItems[nX][CODIGOOCORRENCIA]
				SE1->( MsUnLock() )

				//Le Arquivo de Parametrizacao 					
				nLidos:=0
				FSEEK(nHdlBco,0,0)
				nTamArq:=FSEEK(nHdlBco,0,2)
				FSEEK(nHdlBco,0,0)
				lIdCnab := .T.

				While nLidos <= nTamArq
					
					//Verifica o tipo qual registro foi lido
					xBuffer:=Space(85)
					FREAD(nHdlBco,@xBuffer,85)

					Do Case

						Case SubStr(xBuffer,1,1) == CHR(1)
							
							IF lHeader
								nLidos+=85
								Loop
							EndIF

						Case SubStr(xBuffer,1,1) == CHR(2)

							lFirst2 := .F. //Controle do detalhe tipo 5

							IF !lFirst

								lFirst := .T.
								FWRITE(nHdlSaida,CHR(13)+CHR(10))

								If lFina151
									Execblock("FIN151",.F.,.F.)
								Endif

							EndIF

						Case SubStr(xBuffer,1,1) == CHR(4) .and.  lCnabEmail
							
							IF !lFirst2

								nSeq++
								lFirst2 := .T.
								FWRITE(nHdlSaida,CHR(13)+CHR(10))

							Endif

						Case SubStr(xBuffer,1,1) == CHR(3)

							nLidos	+=85
							Loop

						Otherwise

							nLidos+=85
							Loop

					EndCase

					nTam 		:= 1+(Val(SubStr(xBuffer,20,3))-Val(SubStr(xBuffer,17,3)))
					nDec 		:= Val(SubStr(xBuffer,23,1))
					cConteudo	:= SubStr(xBuffer,24,60)

					fA151Grava(nTam,nDec,cConteudo,,lFinCnab2,@lIdCnab)
					
					nLidos+=85
				EndDO

				lAtuDsk := .T.
				
				lIdCnab := .T.	// Para obter novo identificador do registro CNAB na rotina FA151GRAVA

				fWrite(nHdlSaida,CHR(13)+CHR(10))

				IF !lHeader
					lHeader := .T.
				EndIF
				
				nFI2RecAtu	:=  aItems[nX][RECNOFI2]								

				If lFin151_2

					nSeq++
					If !(Execblock("FIN151_2",.f.,.f.))		// Nâ€žo incrementou
						nSeq--
					Endif

				Endif

			Endif

		Next nX

		//Mantendo código padrão
		SM0->(dbgoto(nRegEmp))
		cFilAnt := cFilOri
		//---
		
		//Monta Registro Trailler
		nSeq++
		nLidos	:=0

		FSEEK(nHdlBco,0,0)
		nTamArq	:=FSEEK(nHdlBco,0,2)
		FSEEK(nHdlBco,0,0)

		While nLidos <= nTamArq

			//Tipo qual registro foi lido				
			xBuffer:=Space(85)
			FREAD(nHdlBco,@xBuffer,85)

			IF SubStr(xBuffer,1,1) == CHR(3)

				nTam 		:= 1+(Val(SubStr(xBuffer,20,3))-Val(SubStr(xBuffer,17,3)))
				nDec 		:= Val(SubStr(xBuffer,23,1))
				cConteudo	:= SubStr(xBuffer,24,60)

				fA151Grava( nTam,nDec,cConteudo,.T.,lFinCnab2,.F.)

			Endif

			nLidos+=85

		EndDo

		//Atualiza Numero do ultimo Disco		
		IF !Eof() .and. lAtuDsk

			nUltDisco:=VAL( SEE->EE_ULTDSK ) + 1
			Reclock("SEE"	,.f. )			
				SEE->EE_ULTDSK := StrZero(nUltDisco,TamSx3("EE_ULTDSK")[1])
			SEE->( MsUnlock() )

		EndIF

		// Se nao existir o campo que determina se deve ou nao saltar
		// a linha na gravacao do trailler do arquivo, ou se existir e
		// estiver como "1-Sim", Grava o final de linha (Chr(13)+Chr(10))
		If SEE->EE_FIMLIN == "1"
			FWRITE(nHdlSaida,CHR(13)+CHR(10))
		Endif

		dbSelectArea( cAlias )
		dbGoTo( nSavRecno )

		//Fecha o arquivo gerado
		FCLOSE(nHdlSaida)
		If lFin151_3
			Execblock("FIN151_3",.F.,.F.)
		Endif

	Endif

	AEval( aAreas	,{ |area| FWRestArea(area) } ) 

Return(.T.)
/*/{Protheus.doc} fXfA151Ger
			Rotina padrão de geração CNAB [FinA151 - fa151Grava() ] 
			Rotina de Geracao do Arquivo de Remessa de Comunicacao 

@author     Alexandre Caetano 
@since      
@param      cAlias  ,character ,Arquivo temporário 
                             
@version    12.1.2410
/*/
STATIC Function fA151Grava( nTam,nDec,cConteudo,lTrailler,lFinCnab2,lIdCnab)
	Local cIdCnab
	Local aGetArea   := GetArea()
	Local aOrdSe1    := {}

	DEFAULT lIdCnab := .F.

	lTrailler 	:= IIF( lTrailler==NIL, .F., lTrailler ) 
	lFinCnab2 	:= Iif( lFinCnab2 == Nil, .F., lFinCnab2 )

	// So gera outro identificador, caso o titulo ainda nao o tenha, pois pode ser um re-envio do arquivo
	If !lTrailler .and. lIdCnab .And. Empty(SE1->E1_IDCNAB)

		// Gera identificador do registro CNAB no titulo enviado
		cIdCnab := GetSxENum("SE1", "E1_IDCNAB","E1_IDCNAB"+cEmpAnt,19)
		aOrdSE1 := SE1->(FWGetArea())
		
		dbSelectArea("SE1")
		dbSetOrder(16)		

		While SE1->(dbSeek(FWxFilial("SE1")+cIdCnab))
			
			If ( __lSx8 )
				ConfirmSX8()
			EndIf

			cIdCnab := GetSxENum("SE1", "E1_IDCNAB","E1_IDCNAB"+cEmpAnt,19)
		EndDo

		FWRestArea(aOrdSE1)

		Reclock("SE1"	,.F.)
			SE1->E1_IDCNAB := cIdCnab
		SE1->( MsUnlock() )

		ConfirmSx8()

		lIdCnab := .F. // Gera o identificacao do registro CNAB apenas uma vez no titulo enviado

	Endif

	//Analisa conteudo
	IF Empty(cConteudo)
		cCampo:=Space(nTam)
	Else

		lConteudo := fa151Orig( cConteudo )

		IF !lConteudo

			RestArea(aGetArea)
			Return nRetorno

		Else

			IF ValType(xConteudo)="D"
				cCampo := GravaData(xConteudo,.F.)
			Elseif ValType(xConteudo)="N"
				cCampo:=Substr(Strzero(xConteudo,nTam,nDec),1,nTam)
			Else
				cCampo:=Substr(xConteudo,1,nTam)
			EndIf

		EndIf

	EndIf

	If Len(cCampo) < nTam  //Preenche campo a ser gravado, caso menor
		cCampo:=cCampo+Space(nTam-Len(cCampo))
	EndIf

	Fwrite( nHdlSaida,cCampo,nTam )

	RestArea(aGetArea)

Return(.T.)
/*/{Protheus.doc} fxAbrePar 
			Rotina padrão de geração CNAB [FinA150 - ³AbrePar() ] 
			Abre arquivo de Parametros    

@author     Alexandre Caetano 
@since      
@param      cAlias  ,character ,Arquivo temporário 
                             
@version    12.1.2410
/*/
User Function fxAbrePar(	cArqGerado 	As Character	,;
							lPix		As Logical		 ;
						 )

	Local cArqEnt	As Character
	Local cArqSaida	As Character
	Local cDirEnvio	As Character
	Local cHoraBkp	As Character
	Local nOpcArq	As Numeric
	Local nStatBkp	As Numeric

	Default lPix 	:= .F.

	cArqEnt			:= MV_PAR03
	cArqSaida		:= ""
	cDirEnvio		:= AllTrim(SuperGetMV("MV_LOCENV", .F., .F.))
	cHoraBkp		:= ""
	nOpcArq			:= 0
	nStatBkp		:= 0

	//MV_LOCENV - Parâmetro onde será gravado o diretório
	If Empty(cDirEnvio) .or. (lPix .and. GetRemoteType() <> 2)	// Nao trata Unix

		If AT(".",mv_par04)>0 .and. (AT("/",mv_par04)>0 .or. AT("\",mv_par04)>0)

			cArqSaida:=SubStr(TRIM(mv_par04),1,AT(".",mv_par04)-1)+"."+TRIM(SEE->EE_EXTEN)

		elseif (AT("/",mv_par04)>0 .or. AT("\",mv_par04)>0)

			cArqSaida:= alltrim(mv_par04)+"."+TRIM(SEE->EE_EXTEN)

		else

			Return .F.

		EndIf

	ElseIf !Empty(MV_PAR04) 				.And. 									;
			At(":", MV_PAR04) 		== 0 	.And. 									;
			( At("/", MV_PAR04) 	== 0 	.Or. 	At("\", MV_PAR04) == 0 ) .And.	;
			( At("/", cDirEnvio) 	> 0		.Or.	At("\", cDirEnvio) > 0)

		If At("/", cDirEnvio) > 0 .And. RAt("/", SubStr(cDirEnvio, Len(cDirEnvio), 1)) == 0

			If AT(".",mv_par04)>0

				cArqSaida := cDirEnvio + "/" + SubStr(Trim(MV_PAR04), 1, At(".", MV_PAR04) - 1) + "." + Trim(SEE->EE_EXTEN)

			Else

				cArqSaida := cDirEnvio + "/" + Trim(MV_PAR04) + "." + Trim(SEE->EE_EXTEN)

			Endif

		ElseIf At("/", cDirEnvio) > 0 .And. RAt("/", SubStr(cDirEnvio, Len(cDirEnvio), 1)) > 0

			If AT(".",mv_par04)>0

				cArqSaida := cDirEnvio + SubStr(Trim(MV_PAR04), 1, At(".", MV_PAR04) - 1) + "." + Trim(SEE->EE_EXTEN)

			Else

				cArqSaida := cDirEnvio + Trim(MV_PAR04) + "." + Trim(SEE->EE_EXTEN)

			Endif

		ElseIf At("\" ,cDirEnvio) > 0 .And. RAt("\", SubStr(cDirEnvio, Len(cDirEnvio), 1)) == 0

			If AT(".",mv_par04)>0

				cArqSaida := cDirEnvio + "\" + SubStr(Trim(MV_PAR04), 1, At(".", MV_PAR04) - 1) + "." + Trim(SEE->EE_EXTEN)

			Else

				cArqSaida := cDirEnvio + "\" + Trim(MV_PAR04) + "." + Trim(SEE->EE_EXTEN)

			Endif

		ElseIf At("\", cDirEnvio) > 0 .And. RAt("\", SubStr(cDirEnvio, Len(cDirEnvio), 1)) > 0

			If AT(".",mv_par04)>0

				cArqSaida := cDirEnvio + SubStr(Trim(MV_PAR04), 1, At(".", MV_PAR04) - 1) + "." + Trim(SEE->EE_EXTEN)

			Else

				cArqSaida := cDirEnvio + Trim(MV_PAR04) + "." + Trim(SEE->EE_EXTEN)

			Endif

		 EndIf

	ElseIf Empty(MV_PAR04) .Or. (At("/", MV_PAR04) > 0 .Or. At("\", MV_PAR04) > 0 .Or. At(":", MV_PAR04) > 0)

		Return .F.

	EndIf

	cArqGerado := cArqSaida

	nPosFim := RAt("/", cArqGerado)

	If !(nPosFim > 0)
		nPosFim := RAt("\", cArqGerado)
	EndIf

	If !(ExistDir(Left(cArqGerado, nPosFim))) // Desconsidera WebApp na validação do diretório

		Help("", 1, "NODIR")
		Return .F.

	EndIf

	IF !(File(cArqEnt))

		Help(" ",1,"NOARQPAR")

		//Atualiza o log de processamento com o erro
		ProcLogAtu("ERRO","NOARQPAR",Ap5GetHelp("NOARQPAR"))
		Return .F.
		
	Else

		nHdlBco := FOpen(cArqEnt, 0 + 64)	

	EndIf

	//Cria Arquivo Saida
	cNomeSai := AllTrim(cArqSaida)

	If File(cNomeSai)

		If nOpcArq == 2
			
			cHoraBkp := Time()
			cArqBkp  := AllTrim(cNomeSai) + "_" + DToS(ddatabase) + "_" + SubStr(cHoraBkp, 1, 2) + SubStr(cHoraBkp, 4, 2) + ".bkp"
			nStatBkp := FRenameEx( cNomeSai , cArqBkp )

			If nStatBkp <> 0

				Help(" ",1,"F150ERRBKP",,Str(fError(),4),1,0)
				lAborta := .T.
				Return .F.

			EndIf

		ElseIf nOpcArq == 3

			lAborta := .T.
			Return .F.

		EndIf

	EndIf
	
	nHdlSaida:=MSFCREATE(cArqSaida,0)

Return(.T.)
