#Include "TOTVS.ch"

#Define cSEPARA ";"

Static cErroRot	:= ""

/*/{Protheus.doc} P0100002
			Rotina de Importação de Dados - CSV x P60
			Esta rotina não executa a gravação dos dados P60 X tabela Destino
			A Gravação dos dados P60 X Tabela Destino é realizada via JOB 
			
			JOB - [J010002] - Execução via Grid dos registros P60 com Status = 1			      

@author	 	Plinio Filho / Alexandre Caetano
@since	 	18/03/2024
@version 	12.1.2201/2310
@type    	Function
@return  	Nil
@project 
/*/
User Function P0102()
	Local oSay      As Object
	Local cFiles  	:= ""
	Local cArq    	:= ""
	Local aSays		:= {}
	Local aButtons	:= {}
	Local nOpca		:= 0

	//Inclusão de informações para tela de processamento
	aAdd(aSays," Este programa tem como objetivo realizar carga de dados por arquivo CSV " )

	aAdd(aButtons,{1,.T.,{|o|nOpca:= 1, o:oWnd:End()}})
	aAdd(aButtons,{2,.T.,{|o|o:oWnd:End()			}})

	FormBatch("Rotina de Carga CSV",aSays,aButtons)

	If nOpca == 1

		cFiles := "Arquivos Excel (csv)|*.csv|"
		cFiles += "Arquivos Texto (txt)|*.txt|"
		
		cArq := cGetFile(cFiles,"Importação de Dados",1,"\",.T.,GETF_LOCALHARD,.T.,)
		
		If !File(cArq)
			If cArq <> ""
				MsgStop("O arquivo " + cArq + " não foi encontrado." + CRLF + CRLF + "A importação será abortada!", "ERRO")		
			EndIf
			Return
		EndIf

		If MsgYesNo("Confirma a Importação do Arquivo?"+CRLF+CRLF+cArq,"ATENÇÃO")
			FWMsgRun(,	{|oSay| CursorWait(), Importa(cArq,oSay), CursorArrow()},	;
						 "Carga de Dados - Etapa de leitura do CSV ",				; 
						 "Analisando dados"											; 
					)
		EndIf	

	Else
		MsgStop("Rotina de Carga por CSV, Abortada pelo usuário", "Atenção")
	EndIf
	
Return
/*/{Protheus.doc} Importa
			Função para validação e Importação do Arquivo selecionado
@author	 	Plinio Filho
@since	 	18/03/2024
@version 	12.1.2201/2310
@type    	Function
@return  	Nil
/*/
Static Function Importa(cArq as character, oSay	as object)
	Local aArea  	as array
	Local aCampo 	as array
	Local aCpEsp	as array
	Local aDados 	as array
	Local aTipo  	as array

	Local cAlias	as character
	Local cLinha 	as character
	Local cTable 	as character
	Local cFunct	as character
	Local cTpOpc	as character
	Local cError  	as character

	Local cHrIni	as character
	Local cDados	as character
	Local cReduz	as character

	Local dDtIni	as date
	
	Local nTotRg 	as numeric
	Local nTotRj	as numeric
	Local nRegLn 	as numeric
	Local nUltRg 	as numeric
	Local nUltLn	as numeric
	Local nTamLn	as numeric
	Local nI     	as numeric

	Local lLock		as logical

	Local oFile		as object

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    := .T.
	Private lAutoErrNoFile := .T.
	Private lMsErroAuto    := .F.

	dDtIni	:= Date()
	cHrIni	:= Time()

	//Armazena somente o Nome do arquivo
	nI := GetSX3Cache("P60_ARQUIV","X3_TAMANHO")
	cReduz	:= Upper(AllTrim(SubStr(cArq,RAT("\",cArq)+1)))
	If Len(cReduz) > nI
		MsgStop("Nome do Arquivo é maior que o permitido!"+CRLF+CRLF+"Tamanho máximo de "+cValToChar(nI)+" posições.", "ATENÇÃO")
		Return
	Else
		cReduz	:= PadR(cReduz,nI)
	EndIf

	//Quantidade de linhas no Arquivo
	If FT_FUse(cArq) = -1
		MsgStop("Erro na abertura do arquivo :" + cArq, "ATENÇÃO")
		Return
	EndIf

	FT_FGoTop()
	nUltRg := FT_FLastRec() - 1
	FT_FUse()

	//Abertura do arquivo de importacao
	If nUltRg <= 0 
		MsgStop("O arquivo " + cArq + " não tem o formato válido." + CRLF + CRLF + "A importação será abortada!", "ERRO")
		Return				
	EndIf

	If nUltRg > 999999999 
		MsgStop("Tamanho do Arquivo " + cArq + " excede a capacidade permitida." + CRLF + CRLF + "A importação será abortada!", "ERRO")
		Return				
	EndIf

	aTipo  	:= {}
	cTable 	:= ""
	cError  := ""	

	//Campos especiais
	aCpEsp	:=	{	"CBCOAUTO"	;
				,	"CAGEAUTO"	;
				,	"CCTAAUTO"	;
				,	"AUTBANCO"	;
				,	"AUTAGENCIA";
				,	"AUTCONTA"	}

	//Abertura do arquivo de importacao
	oFile := FWFileReader():New(cArq)
	oFile:Open()
	
	//Leitura do Header do Arquivo
	cLinha := oFile:GetLine()
	If Right(cLinha,1) == cSEPARA
		cLinha := Left(cLinha, Len(cLinha) - 1)
	EndIf
	//Converte para UTF8 
	cUTF8 := DecodeUTF8(cLinha)
	If cUTF8 <> Nil
		cLinha := cUTF8
	EndIF
	//Remove caracteres (TAB/CR/LF)
	cLinha := StrTran(StrTran(StrTran(AllTrim(cLinha),Chr(9)),Chr(13)),Chr(10))

	//Atruibui o conteudo do Cabecalho
	aCampo := StrTokArr2(cLinha, cSEPARA, .T.)
	

	For nI := 1 To Len(aCampo)
		
		//Retira Aspas do Header
		aCampo[nI] := Upper(AllTrim(StrTran(aCampo[nI],'"')))
		
		If SubStr(aCampo[nI],1,3) == 'E5_'
			aCampo[nI] 	:= replace(aCampo[nI],'E5_','P64_')
			aCampo[nI]	:= SubStr(aCampo[nI],1,10)
		Endif
		If nI == 1 
			If aCampo[1] <> "OPERACAO" 
				cError += "Campo Inexistente: [OPERACAO]" + CRLF
				aAdd(aTipo, "U")
			Else
				aAdd(aTipo, "C")			
			EndIf
		Else
			aDados := FWSX3Util():GetFieldStruct(aCampo[nI])
			//Verifica se o campo do Header existe na SX3
			If !Empty(aDados) 
				aAdd(aTipo, aDados[2])
				If Empty(cTable)
					cTable := GetSX3Cache(aCampo[nI],"X3_ARQUIVO")
				ElseIf cTable <> GetSX3Cache(aCampo[nI],"X3_ARQUIVO") 
					//Verifica se os campos são da mesma Tabela
					cError += "Campo Inválido: [" + aCampo[nI] + "]" + CRLF
				ElseIf GetSX3Cache(aCampo[nI],"X3_CONTEXT") == "V" .And. aDados[2] <> "M" 
					//Verifica se o campos é virtual
					cError += "Campo [" + aCampo[nI] + "] virtual - inválido" + CRLF		
				EndIf
			ElseIf aScan(aCpEsp,aCampo[nI]) > 0
				//Campos Especiais
				aAdd(aTipo, "X")
			Else
				cError += "Campo Inexistente: [" + aCampo[nI] + "]" + CRLF
				aAdd(aTipo, "U")
			EndIf
		EndIf

	Next

	If cTable <> ""	
		//Verifica se a Tabela esta cadastrada para Importacao
		P31->(dbSetOrder(1))
		If P31->(!dbSeek(xFilial("P31")+cTable))
			cError += "Tabela " + cTable + " não encontrada no cadastro de importação." + CRLF
		ElseIf P31->P31_TIPO == "1" .And. Empty(P31->P31_FUNCAO)
			cError += "Tabela " + cTable + " não possui Rotina relacionada." + CRLF 			
		ElseIf P31->P31_TIPO == "3" 
			cError += "Tabela " + cTable + " possui Rotina Específica de importação." + CRLF
		EndIf
		//Verifica todos os Campos Obrigatórios
		aDados := FWSX3Util():GetAllFields(cTable,.T.)
		For nI := 1 To Len(aDados)
			aDados[nI] := AllTrim(aDados[nI])
			If X3Obrigat(aDados[nI])
				If aScan(aCampo,aDados[nI]) == 0
					cError += "Campo Obrigatório: [" + aDados[nI] + "] não encontrado" + CRLF
				EndIf
			EndIf
		Next
		//Verifica os Campos da Chave Primária
		If FWSIXUtil():ExistIndex(cTable,"1")
			aDados := FWSIXUtil():GetAliasIndexes(cTable)[1] 
			For nI := 1 To Len(aDados)
				aDados[nI] := MoveFNm(aDados[nI])
				If aScan(aCampo, aDados[nI]) == 0
					cError += "Chave Primária: [" + Trim(aDados[ nI ]) + "] não encontrada" + CRLF
				EndIf
			Next
		EndIf			
	Else		
		cError += "Tabela não Encontrada: [ Alias inválido ]" + CRLF						
	EndIf	
	
	//Se encontrou erros nao executa a importacao
	If !Empty(cError)
		MsgStop(cError + CRLF + "A importação será abortada!", "ERRO")
		oFile:Close()
		Return
	EndIf

	P60->(DbSetOrder(1))

	aArea	:= GetArea()
	cAlias	:= GetNextAlias()	

	//Ultima linha gravada do Arquivo
	BeginSql Alias cAlias
		SELECT 	
			MAX(P60_LINHA)		AS MAXLIN,
			COUNT(P60_LINHA) 	AS TOTLIN
		FROM 	
			%Table:P60% 
		WHERE 	
			%NotDel%
		AND P60_FILIAL 	= 	%xFilial:P60%
		AND P60_ARQUIV	= 	%Exp:cReduz%
 	EndSQL

	nUltLn	:= (cAlias)->MaxLin
	nTotRg	:= (cAlias)->TotLin
 	(cAlias)->(DbCloseArea())

	If nUltLn > 0 
		If MsgNoYes("Arquivo "+cReduz+"já importado!"+CRLF+"Registros encontrados: "+cValToChar(nTotRg)+CRLF+CRLF+"Deseja importar novamente?","ATENÇÃO")
			If MsgNoYes("Importar novamente todos os registros, escolha [Sim]"+CRLF+CRLF+;
			   			"Somente os registros não importados, escolha [Não]","ATENÇÃO")
				nUltLn := 0
			EndIf
		Else
			RestArea(aArea)
			oFile:Close()
			Return
		EndIf
	EndIf

	cFunct	:= PadR(P31->P31_FUNCAO,GetSX3Cache("P60_FUNCAO","X3_TAMANHO"))
	cTpOpc	:= PadR(P31->P31_TIPO  ,GetSX3Cache("P60_TIPO"  ,"X3_TAMANHO"))
	nTamLn	:= GetSX3Cache("P60_LINHA","X3_TAMANHO")

	nRegLn 	:= 0
	nTotRg 	:= 0
	nTotRj	:= 0
		
	//Inicia a Importacao do Arquivo 
	While (oFile:hasLine())	 

		nRegLn ++

		If Mod(nRegLn, 100) == 0
			oSay:cCaption	:= "Registro: " + Strzero(nRegLn,10,0) + "/" + Strzero(nUltRg,10,0)
			ProcessMessages()
		EndIf

		If nRegLn <= nUltLn
			oFile:GetLine()
			Loop
		EndIf
		
		cDados	:= ""
		cError	:= ""
			
		//Leitura dos campos do Registro
		cLinha := oFile:GetLine()
		If Right(cLinha,1) == cSEPARA
			cLinha := Left(cLinha, Len(cLinha) - 1)
		EndIf

		//Converte para UTF8 
		cUTF8 := DecodeUTF8(cLinha)
		If cUTF8 <> Nil
			cLinha := cUTF8
		EndIF

		//Remove caracteres (TAB/CR/LF)
		cLinha := StrTran(StrTran(StrTran(AllTrim(cLinha),Chr(9)),Chr(13)),Chr(10))

		//Remove o delimitador se estiver encapsulado
		cLinha := MudaChar(cLinha, ";", Chr(149))

		//Atruibui o conteudo do Registro
		aDados := StrTokArr2(cLinha, cSEPARA, .T.)

		//Tipo da Operacao
		aDados[1] := Left(AllTrim(StrTran(aDados[1],'"')),1)
				
		If Len(aCampo) == Len(aDados)

			If aDados[1] $ "IAE"

				//Ajusta a Filial conforme o compartilhamento da Tabela				
				If (nI := aScan(aCampo, {|x| Right(x,7) == "_FILIAL"})) > 0		
					aDados[nI] := FWxFilial(cTable,PadR(aDados[nI],FWSizeFilial()))
				EndIf

				//Gera JSon com as informações dos campos 
				For nI := 2 To Len(aCampo) 

					//Retira Aspas dos Dados
					aDados[nI] := AllTrim(StrTran(aDados[nI],'"'))

					//Converte para o Tipo correto
					Do Case
						Case aTipo[nI] == "C"
							cDados	+= '"' + aCampo[nI] + '":"' + PadR(aDados[nI], GetSX3Cache(aCampo[nI], "X3_TAMANHO")) + '",'+ CRLF
						Case aTipo[nI] == "M"
							cDados	+= '"' + aCampo[nI] + '":"' + StrTran(aDados[nI],Chr(26),CRLF) + '",' 						+ CRLF
						Case aTipo[nI] == "N"
							cDados	+= '"' + aCampo[nI] + '":'  + cValToChar(Val(StrTran(aDados[nI],',','.'))) + ','			+ CRLF
						Case aTipo[nI] == "D"
							cDados	+= '"' + aCampo[nI] + '":"' + DTOC(STOD(aDados[nI])) + '",' 								+ CRLF
						Case aTipo[nI] == "L" 
							cDados	+= '"' + aCampo[nI] + '":'  + IIf(Upper(AllTrim(aDados[nI])) == 'F', "false","true") + ',' 	+ CRLF
						OtherWise
							cDados	+= '"' + aCampo[nI] + '":"' + aDados[nI] + '",' 											+ CRLF
					EndCase

				Next

				cDados	:= "{" + CRLF + Left(cDados,Len(cDados)-3) + CRLF + "}"

				nTotRg ++

			Else
				cError := "Erro: [ OPERACAO inválida: " + aDados[1] + " ]" + CRLF + CRLF			
			EndIf
																		
		Else
				
			cError := "Erro: [ Número inválido de campos: " + cValToChar(Len(aDados)) + " ]" + CRLF + CRLF
			For nI := 1 To Len(aCampo)
				cError += Left(aCampo[nI] + Space(12), 12) + " := " 
				If nI <= Len(aDados)
					cError += cValToChar(aDados[nI]) + CRLF
				Else 
					cError += "< -- Invalido" + CRLF
				EndIf
			Next
			 
		EndIf

		If !Empty(cError)
			nTotRj ++
		EndIf

		lLock := P60->(!DbSeek(xFilial("P60") + cReduz + Str(nRegLn,nTamLn,0)))
		RecLock("P60",lLock)
			P60->P60_FILIAL	:= xFilial("P60")
			P60->P60_ARQUIV	:= cReduz 
			P60->P60_TABELA	:= cTable
			P60->P60_FUNCAO	:= cFunct
			P60->P60_OPERAC	:= aDados[1]
			P60->P60_TIPO	:= cTpOpc
			P60->P60_STATPR	:= IIf(Empty(cError),"1","4")	//1-Pendente / 2-Em processamento / 3-Bem Sucedido / 4-Falha na Carga
			P60->P60_LINHA	:= nRegLn
			P60->P60_DADOS	:= cDados
			P60->P60_DATACS	:= Date() 	
			P60->P60_HORACS	:= Time()
			P60->P60_DATAPR	:= CTOD("")
			P60->P60_HORAPR	:= ""
			P60->P60_MSGRET	:= cError
		P60->(MsUnlock())

	End

	oFile:Close()

	If TCSqlExec("DELETE FROM "+RetSqlName("P60")+" " 								+	;
				 "WHERE D_E_L_E_T_ = '' AND P60_FILIAL = '"+xFilial("P60")+"' " 	+	;
				 "AND P60_ARQUIV = '"+cReduz+"' AND P60_LINHA > "+cValToChar(nRegLn)) < 0
		MsgAlert("Falha na exclusão dos registros da carga anterior!"+CRLF+CRLF+TcSqlError(),"ATENÇÃO")
	EndIf
	
	MsgInfo("Inicio do processamento: " + DTOC(dDtIni) + " - " + cHrIni			+ CRLF			+;
			"Final do processamento:  " + DTOC(Date()) + " - " + Time()			+ CRLF			+;
			"Tempo Total:" 				+ ElapTime(cHrIni,Time())				+ CRLF 	+ CRLF	+;
			"Registros Importados: " 	+ Transform(nTotRg,"@E 999,999,999") 	+ CRLF 			+;
			"Registros Rejeitados: " 	+ Transform(nTotRj,"@E 999,999,999")	+ CRLF 	+ CRLF 	+;
			"Término da Importação do arquivo: " 								+ CRLF 			+;
			"<b>" + cReduz + "</b>"																,;
			"Status - Leitura CSV")

	RestArea(aArea)
		 	 
Return
/*/{Protheus.doc} MudaChar
			Funcao para substituir o delimitador (;) na string encapsulada por aspas (")
@author	 	Plinio Filho
@since	 	18/03/2024
@version 	12.1.2201/2310
@type    	Function
@param   	cString, cOld, cNew
@return  	cStr
/*/
Static Function MudaChar(cString, cOld, cNew)
	Local lOpen := .F.
	Local cStr  := ""
	Local cPos  := ""
	Local nPos  := 0

	For nPos := 1 To Len(cString)
		cPos := SubStr(cString, nPos, 1)
		If cPos == Chr(34) 
			lOpen := !lOpen
		EndIf
		If cPos == cOld .And. lOpen
			cPos := cNew
		EndIf
		cStr += cPos
	Next
   
Return cStr


/*/{Protheus.doc} MoveFNm
Funcao para remover o nome da função no campo que está no índice do arquivo
@author	 	Plinio Filho
@since	 	18/03/2024
@version 	12.1.2201/2310
@type    	Function
@param   	cString, cOld, cNew
@return  	cStr
/*/
Static Function MoveFNm(cString)
	Local cStr  := ""
	Local nIni  := 0
	Local nFim	:= 0

	nIni := RAt("(", cString)
	nFim :=  At(")", cString)
	
	If nIni > 0 .And. nFim > 0
		cStr := SubStr(cString, nIni + 1, nFim - nIni - 1)
		nIni := At(",", cStr)
		If nIni > 0
			cStr := Left(cStr, nIni - 1)
		EndIf
	Else
		cStr := cString
	EndIf
	
	cStr := AllTrim(cStr)
   
Return cStr


/*/{Protheus.doc} J0100002
			JOB VIA SCHEDULE
			Executa a gravação de dados P60 X Tabela Destino
			
			Execução da gravação via Grid
			O Processamento é realizado em lotes e pode não processar 
			um CSV totalmente em apenas uma execução... que será realizada
			em partes conforme o tempo de chamada do Schedule

@type       User function
@author     Alexandre Caetano/Plinio Ribeiro
@since     	18/03/2024
@param      aParam	,array	,[1]=Empresa
							 [2]=Filial
@version    12.1.2210/2310
@project    
/*/
User Function J0102(	aParam	as array )

	Local aRecPrc	as array
	Local aRecLin	as array
	Local cAlias	as character
	Local cDtPrc	as character
	Local cHrPrc	as character
	Local cQuery	as character
	Local cError	as character
	Local cUsrLoc	as character
	Local cPwdLoc	as character
	Local nYThread	as numeric
	Local nQThread	as numeric
	Local nTotReg	as numeric
	Local nTotTop	as numeric
	Local n_A		as numeric
	Local lJob		as logical
	Local bErro		as codeblock
	Local oGrid		as object

	Default aParam	:= {}

	bErro	:= ErrorBlock( {|e| CtlErrEx(e)} )  // Controle de erros de execução

	BEGIN SEQUENCE

		lJob	:= GetRemoteType() == -1 

		aRecPrc	:= {}
		aRecLin	:= {}
		oGrid	:= Nil

		If lJob
			If Len(aParam) == 0	
				aAdd(aParam,"01")
				aAdd(aParam,"1110010166")
			EndIf
			cUsrLoc	:= GetSrvProfString("FS_RPCUSER","")
			cPwdLoc	:= GetSrvProfString("FS_RPCPASSWORD","")
			//RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
			RPCSetEnv(aParam[1],aParam[2],cUsrLoc,cPwdLoc,"FAT") //,"U_J0102")
		EndIf		

		nTotTop	:= SuperGetMV("FS_LOADTOP",.F.,8000)
		If nTotTop <= 0
			If lJob
				RPCClearEnv()
			EndIf
			Return
		EndIf

		If !lJob
			If !MsgYesNo("Deseja executar o JOB de Cargas")
				Return
			EndIf
		EndIf

		//Cria Semaforo - Bloqueio até finalizar a rotina
		If !LockByName("J0102" + cEmpAnt,.T.,.F.)
			If lJob
				FwLogMsg("FATAL", Nil, "J0102", FunName(), "", "", "Bloqueio por Semaforo.", 0, 0, {})
				RPCClearEnv()
			Else
				MsgStop("Bloqueio por Semáforo","J0102")
			EndIf
			Return
		EndIf		

		nTotReg	:= SuperGetMV("FS_LOADTMP",.F.,30)

		//Restaura o Status dos registros que não foram processados nos Jobs anteriores
		cQuery 	:= 	"UPDATE "+RetSqlName("P60") + " " + ;
					"SET P60_STATPR = '1', P60_DATAPR = '', P60_HORAPR = '' " 		+;
					"WHERE D_E_L_E_T_ = '' AND R_E_C_N_O_ IN " 						+;
					"(SELECT R_E_C_N_O_ FROM "+RetSqlName("P60") + " "				+;
					"WHERE P60_FILIAL = '" + xFilial("P60") + "' "					+;
					"AND D_E_L_E_T_='' AND P60_STATPR = '2' "						+;
					"AND DATEDIFF(MINUTE,P60_DATAPR+' '+P60_HORAPR, GETDATE()) > " 	+;
					cValToChar(nTotReg) + ")"
		If TCSqlExec(cQuery) < 0
			cError	:= "Falha na restauração do Status dos Jobs anteriores!" + CRLF
			cError 	+= TcSqlError()
			If lJob
				FwLogMsg("FATAL", Nil, "J0102", FunName(), "", "", cError, 0, 0, {})
			Else
				Help(,,"ERROR",,cError,1,0)
			EndIf
		EndIf

		Sleep(5000)

		cAlias	:= GetNextAlias()
		
		//Seleciona os registros pendentes 
		BeginSql Alias cAlias
			SELECT	TOP %Exp:nTotTop%
				R_E_C_N_O_ 	AS 	RECNRO
			FROM 	
				%Table:P60%
			WHERE	
				%Notdel%
			AND P60_FILIAL 	= 	%xFilial:P60%
			AND P60_STATPR 	= 	'1'
			ORDER BY 
				R_E_C_N_O_
		EndSQL

		Count To nTotReg

		If nTotReg > 0

			//Cálculo de Threads a serem executadas
			nYThread	:= SuperGetMV("FS_LOADMAX",.F.,0)
			If nYThread == 0
				nYThread:= SuperGetMV("MV_YTHREAD",.F.,10)
			EndIf
			nQThread	:= Int(nTotReg / nYThread ) + 1

			//Armazena os registros que serão processados em cada Thread
			n_A	:= 0
			aRecLin := {}

			(cAlias)->(DbGoTop())
			While (cAlias)->(!EoF())
				If n_A > nQThread
					aAdd(aRecPrc,aRecLin)
					n_A	:= 0
					aRecLin := {}
				EndIf
				n_A ++
				aAdd(aRecLin,(cAlias)->RECNRO)
				(cAlias)->(DbSkip())
			End

			If n_A > 0
				aAdd(aRecPrc,aRecLin)
			EndIf

			//Quantidade de Threads que serão executadas no processamento
			nYThread := Len(aRecPrc)

			//Altera o Status, Data e Hora dos registros que serão processados
			cDtPrc	:= DTOS(Date())
			cHrPrc	:= Time()
			cQuery 	:= 	"UPDATE "+RetSqlName("P60") + " " + ;
						"SET P60_STATPR = '2', P60_DATAPR = '" + cDtPrc + "', P60_HORAPR = '" + cHrPrc + "' " + ;
						"WHERE R_E_C_N_O_ IN (SELECT RECNRO FROM (" + Upper(GetLastQuery()[2]) + ") QRY)"

			If TCSqlExec(cQuery) < 0
				nTotReg := 0
			EndIf

		EndIf

		(cAlias)->(DbCloseArea())

		//Libera Semaforo - Desbloqueio da rotina
		UnLockByName("J0102" + cEmpAnt,.T.,.F.)

		If nTotReg > 0

			//Variavel para armazenamento dos Erros
			cError	:= ""
			
			//Objeto do Controlador de Threads (Instancia para Execução das Threads)
			oGrid	:= FWIPCWait():New("JCD"+cEmpAnt+Right(cDtPrc,4)+StrTran(cHrPrc,":"),nQThread)

			//Informa o numero de Threads
			oGrid:SetThreads(nYThread)

			//Informa o Ambiente Para Execução da Thread
			oGrid:SetEnvironment(cEmpAnt,cFilAnt)

			//Função para ser executada na Thread
			oGrid:Start("U_J012A")

			//Se der erro em alguma Thread sai imediatamente.
			oGrid:SetNoErrorStop(.T.) 

			For n_A	:= 1 To nYThread
				If !oGrid:Go(aRecPrc[n_A], cDtPrc, cHrPrc) 
					cError += "Falha na execução da Thread." + CRLF
				EndIf						
				Sleep(5000)				
			Next	

			//Finaliza Grid
			oGrid:Stop()

			//Recupera erro, se houver
			cError += oGrid:GetError()

			FwFreeObj(oGrid)

			Sleep(5000)

			If LockByName("J0102" + cEmpAnt,.T.,.F.)
				//Restaura o Status dos registros que não foram processados no Job atual
				cQuery 	:= "UPDATE " + RetSqlName("P60") + " SET P60_STATPR = '1', P60_DATAPR = '', P60_HORAPR = '' "
				cQuery 	+= "WHERE P60_FILIAL = '" + xFilial("P60") + "' AND P60_STATPR = '2' "
				cQuery 	+= "AND P60_DATAPR = '" + cDtPrc + "' AND P60_HORAPR = '" + cHrPrc + "'"
				If TCSqlExec(cQuery) < 0
					cError += CRLF + CRLF + TcSqlError()
				EndIf
				//Libera Semaforo - Desbloqueio da rotina
				UnLockByName("J0102" + cEmpAnt,.T.,.F.)
			EndIf

			If !Empty(cError)
				//Registra a mensagem de Erro 
				cError 	:= "Falha no processamento Carga de Dados Execução." + CRLF + CRLF + cError
				If lJob
					FwLogMsg("FATAL", Nil, "J0102", FunName(), "", "", cError, 0, 0, {})
				Else
					Help(,,"ERROR",,cError,1,0)
				EndIf
			ElseIf !lJob
				MsgInfo("Processamento Finalizado" + CRLF + CRLF + "Registros Processados: " + cValToChar(nTotReg) + CRLF + "Tempo: " + ElapTime(cHrPrc,Time()),"J0102")
			EndIf

		EndIf

		If lJob
			RPCClearEnv()
		EndIf

	END SEQUENCE

	ErrorBlock( bErro )

	If !Empty(cErroRot)

		If Type("cEmpAnt") == "C" .And. Type("cFilAnt") == "C" .And. !Empty(cDtPrc) .And. !Empty(cHrPrc)
			If LockByName("J0102" + cEmpAnt,.T.,.F.)
				//Restaura o Status dos registros que não foram processados no Job atual
				cQuery 	:= "UPDATE " + RetSqlName("P60") + " SET P60_STATPR = '1', P60_DATAPR = '', P60_HORAPR = '' "
				cQuery 	+= "WHERE P60_FILIAL = '" + xFilial("P60") + "' AND P60_STATPR = '2' "
				cQuery 	+= "AND P60_DATAPR = '" + cDtPrc + "' AND P60_HORAPR = '" + cHrPrc + "'"
				If TCSqlExec(cQuery) < 0
					cErroRot += CRLF + TcSqlError()
				EndIf
			EndIf
		EndIf

		//Libera Semaforo - Desbloqueio da rotina
		UnLockByName("J0102" + cEmpAnt,.T.,.F.)

		If lJob	//ACSJ CHAMADO 960 - 01/08/2024
			FwLogMsg("FATAL", Nil, "J0102", FunName(), "", "", cErroRot, 0, 0, {})
			RPCClearEnv()
		Else
			Help(,,"ERROR",,cErroRot,1,0)
		EndIf

	EndIf

Return


/*/{Protheus.doc} J012A
			Executa efetivamente a gravação dos dados P60 X Tabela Destino
			
			P60_TIPO = 1 
					Execução do msExecAuto cadastro em P60_FUNCAO
			P60_TIPO = 2
					Execução via Reclock na tabela Destino
@type       User function
@author     Alexandre Caetano/Plinio Ribeiro
@since     	18/03/2024
@param      aRecPrc	,array	,P60->R_E_C_N_O_
@version    12.1.2210/2310
@project    
/*/
User Function J012A (aRecPrc as array, cDtPrc as character, cHrPrc as character)

	Local aTabM0	as array
	Local aTable	as array
	Local aChave	as array
	Local aCampo	as array
	Local aDados	as array
	Local cError 	as character
	Local cChave	as character
	Local cFunct	as character
	Local cTable	as character
	Local cNmArq	as character
	Local lChave	as logical
	Local lX2Mod	as logical
	Local nOpcao	as numeric
	Local n_A		as numeric
	Local n_B		as numeric
	Local n_C		as numeric
	Local uRetJob

	Local oJSon		as object

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto    	:= .F.

	Private INCLUI			:= .F.
	Private ALTERA			:= .F.

    aTabM0 	:= FWLoadSM0()
	cTable 	:= ""
	cNmArq	:= ""
	lX2Mod	:= .F.

	For n_A	:= 1 To Len(aRecPrc)

		P60->(DbGoTo(aRecPrc[n_A]))

		If 	P60->(Eof()) .Or. P60->(Deleted()) .Or. P60->P60_STATPR <> "2" .Or. ;
			P60->P60_DATAPR <> STOD(cDtPrc) .Or. P60->P60_HORAPR <> cHrPrc
			Loop
		EndIf

		oJSon	:= JsonObject():New()
		uRetJob	:= Nil

		BEGIN SEQUENCE

			cError	:= ""

			//Chamado 001093 - 23/12/2026 - O Pedido de Compra é gravado completo (cabeçalho e itens), e não linha a linha
			If P60->P60_TABELA == "SC7" .And. P60->P60_TIPO == "1"
				cError	:= "Erro: [ A carga de Pedido de Compra deve ser executada pela rotina PA102 ]"
				BREAK
			EndIf

			If P60->P60_OPERAC == "I" 
				nOpcao	:= 3
			ElseIf P60->P60_OPERAC == "A" 
				nOpcao 	:= 4
			ElseIf P60->P60_OPERAC == "E"
				nOpcao 	:= 5
			Else
				cError 	:= "Erro: [ OPERACAO '" + P60->P60_OPERAC + "' Inválida ]"
				BREAK
			EndIf

			//Valida o Formato do Json
			cChave	:= StrTran(StrTran(P60->P60_DADOS,Chr(13)),Chr(10))
			If Valtype(oJSon:FromJson(cChave)) == "C"	
				cError 	:= "Formato do Json inválido"
				BREAK
			EndIf

			//Nomes dos Campos encontrados no JSon
			aCampo 	:= oJSon:GetNames()	

			If cTable <> P60->P60_TABELA
				//Estrutura dos campos da Tabela
				cTable 	:= P60->P60_TABELA
				aTable	:= FWSX3Util():GetListFieldsStruct(cTable,.T.)
				//Compartilhamento da Tabela
				aDados 	:= FwSX2Util():GetSX2Data(cTable, {"X2_MODO","X2_MODOUN","X2_MODOEMP"}, .F.)
				lX2Mod 	:= "E" $ aDados[1][2]+aDados[2][2]+aDados[3][2]
			EndIf

			If cNmArq <> P60->P60_ARQUIV
				//Campos da Chave Primária do Indice(1)
				cNmArq 	:= P60->P60_ARQUIV
				aChave	:= {}
				If FWSIXUtil():ExistIndex(cTable,"1")
					aDados := FWSIXUtil():GetAliasIndexes(cTable)[1] 
					For n_B := 1 To Len(aDados)
						aDados[n_B] := MoveFNm(aDados[n_B])
						If (n_C := aScan(aTable,{|x| AllTrim(x[1]) == aDados[n_B]})) > 0
							aAdd(aChave, {aDados[n_B], aTable[n_C][2], aTable[n_C][3]})
						Else
							cError += "Erro: [ Chave Primária '" + Trim(aDados[n_B]) + "' não encontrada ]" + CRLF
						EndIf
					Next
				EndIf
				If Empty(aChave)
					cError := "Erro: [ Chave Primária do índice(1) não encontrada ]"
				EndIf
			EndIf

			If !Empty(cError)
				BREAK
			EndIf

			//Valida a Chave Primaria da Tabela
			lChave 	:= .T.

			//Gera o array para o execauto
			aDados	:= {}
			For n_B := 1 To Len(aCampo)
				If P60->P60_TIPO == "1" .And. P60->P60_OPERAC = 'I' .AND. aCampo[n_B] $ "A1_COD|A1_LOJA" .AND. Empty(oJSon[aCampo[n_B]])
					lChave	:= .F.
					Loop
				EndIf
				If (n_C := aScan(aTable,{|x| AllTrim(x[1]) == aCampo[n_B]})) > 0
					If aTable[n_C][2] == "C"
						aAdd(aDados, {aCampo[n_B], PadR(oJSon[aCampo[n_B]],aTable[n_C][3]), Nil})
					ElseIf aTable[n_C][2] == "D"
						aAdd(aDados, {aCampo[n_B], CTOD(oJSon[aCampo[n_B]]), Nil})
					Else
						aAdd(aDados, {aCampo[n_B], oJSon[aCampo[n_B]], Nil})
					EndIf
				Else
					aAdd(aDados, {aCampo[n_B], oJSon[aCampo[n_B]], Nil})
				EndIf
			Next
			If Empty(aDados)
				cError := "Erro: [ Tabela '"+ cTable + "', campos JSon não preenchidos ]"
			EndIf

			If Empty(cError) .And. lX2Mod
				//Posiciona na Empresa e Filial correta
				If (n_B := aScan(aDados,{|x| Right(x[1],7) == "_FILIAL"})) > 0		
					If (n_C := aScan(aTabM0,{|x| x[2] = AllTrim(aDados[n_B][2])})) > 0
						
						/* #Virada-2510 - INICIO

							- A partir do release 12.1.2510, a variavel publica cEmpAnt nao pode ser modificada em tempo de execucao. 
							Por boas praticas, a chamada deve ser feita em uma nova thread, iniciada por funcoes como StartJob
							e alterado o ambiente atraves da funcaoo RPCSetEnv().
									
							Documentacao: https://tdn.totvs.com.br/pages/releaseview.action?pageId=974812561

							cEmpAnt := aTabM0[n_C][1]
							cFilAnt := aTabM0[n_C][2]
							cNumEmp := cEmpAnt + cFilAnt
						*/

						//#Virada-2510 - INICIO
										
						INCLUI	:= nOpcao == 3
						ALTERA	:= nOpcao == 4

						uRetJob := StartJob("U_fProcJ12A",getenvserver(),.T.,"",aTabM0[n_C][1],aTabM0[n_C][2],aRecPrc[n_A],cTable, aChave, aDados, nOpcao, cFunct, lChave)

						//#Virada-2510 - FIM
					Else
						cError += "Erro: [ Filial '" + aDados[n_B][2] + "' Inválida ]"
					EndIf
				EndIf
			EndIf

			If !Empty(cError)
				BREAK
			EndIf

			//Chamado 001093 - Só é sucesso quando a gravação foi executada e devolveu texto vazio
			If ValType(uRetJob) == "C"
				cError := uRetJob
			Else
				cError := "Erro: [ A gravação na Tabela " + cTable + " não foi executada ou foi interrompida, verifique o log do servidor ]"
			EndIf

		END SEQUENCE

		FreeObj(oJSon)

		P60->(DbGoTo(aRecPrc[n_A]))
		If P60->(!Eof()) .And. P60->(!Deleted())
			RecLock("P60",.F.,.F.,.F.,.T.)
				If Empty(cError)
					P60->P60_STATPR	:= "3"	//Sucesso
					P60->P60_MSGRET	:= AllTrim(P60->P60_MSGRET) + CRLF + DTOC(Date()) + " - "+ Time() + " --> Operação realizada com sucesso!"
				Else
					P60->P60_STATPR	:= "4"	//Erro
					P60->P60_MSGRET	:= AllTrim(P60->P60_MSGRET) + CRLF + cError
				EndIf
				P60->P60_DATAPR	:= Date()
				P60->P60_HORAPR	:= Time()
			P60->(MsUnlock())
		EndIf

	Next	

Return .T.
/*/{Protheus.doc} CtlErrEx
			Controle de erro

@type       Static function
@author     fabio.cazarini
@since      21/07/2021
@param      oErroArq, object
@version 	12.1.2210
@project	
/*/
Static Function CtlErrEx(oErroArq)
	Local nI := 2

	If oErroArq:GenCode > 0
		cErroRot := '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + AllTrim(oErroArq:Description) + " | "
	EndIf  

	Do While (!Empty(ProcName(nI)))
		cErroRot += Trim(ProcName(nI)) + "(" + Alltrim(Str(ProcLine(nI))) + ") | " 
		nI ++
	EndDo   

	If Intransact()
		cErroRot += "Transacao desarmada | "
		Disarmtransaction()
	EndIf

    BREAK

Return Nil

/*/{Protheus.doc} fProcCarga

@author Gilvan Reis
@since 31/07/2025
@history #Virada-2510 - Esta funcao prepara um novo ambiente com Empresa/Filial conforme parametros e 
                        elimina a modificaç?o da variavel publica cEmpant em tempo de execucao, 
                        esta mudanca nao sera mais permitida a partir do release 2510.

						Documentaçao: https://tdn.totvs.com.br/pages/releaseview.action?pageId=974812561
/*/
User Function fProcJ12A(cRetJob, _cEmp, _cFil, _nRec, cTable, aChave, aDados, nOpc, cFunct, lChave)

	Local aTabM0	as array
	Local aCampo	as array
	Local aError	as array
	Local cChave	as character
	Local cNmArq	as character
	Local lX2Mod	as logical
	Local lTrava	as logical
	Local n_B		as numeric
	Local n_C		as numeric

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto    	:= .F.

	Private INCLUI			:= .F.
	Private ALTERA			:= .F.

	//Prepara a empresa/filial
	//RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
	RPCSetEnv(_cEmp,_cFil,,,"FIN")//,"U_P0102")

	P60->(DbGoTo(_nRec))

	If P60->(Eof()) .Or. P60->(Deleted())
		cRetJob := "Erro: [ Dados nao encontrado ]"
		Return cRetJob
	EndIf

    aTabM0 	:= FWLoadSM0()
	cRetJob	:= ""
	cNmArq	:= ""
	lX2Mod	:= .F.

	//Monta a Chave Primária para pesquisa na Tabela
	cChave := ""
	If lChave
		For n_B := 1 To Len(aChave)
			If (n_C := aScan(aDados,{|x| AllTrim(x[1]) == aChave[n_B][1]})) > 0
				If aChave[n_B][2] == "D"
					cChave += DTOS(aDados[n_C][2])								    	 
				ElseIf aChave[n_B][2] == "C"
					cChave += PadR(aDados[n_C][2], aChave[n_B][3])
				ElseIf aChave[n_B][2] == "N"
					cChave += Str(aDados[n_C][2], aChave[n_B][3], 0)
				Else
					cChave += cValToChar(aDados[n_C][2])
				EndIf
			Else
				cRetJob += "Erro: [ Chave Primária '" + Trim(aChave[n_B][1]) + "' não encontrada ]" + CRLF
			EndIf
		Next
		If Empty(cRetJob) .And. Empty(cChave)
			cRetJob := "Erro: [ Chave Primária do índice(1) não encontrada ]"
		EndIf
	EndIf

	If Empty(cRetJob) .And. Len(cChave) > 0
		//Verifica se o Registro existe na Tabela
		(cTable)->(DbSetOrder(1))
		lTrava := (cTable)->(!DbSeek(cChave))
		If nOpc == 3 .And. !(lTrava)
			cRetJob := "Erro: [ Registro já cadastrado, não pode ser incluido ]" + CRLF 
		ElseIf nOpc == 4 .And. lTrava
			cRetJob := "Erro: [ Registro não cadastrado, não pode ser alterado ]" + CRLF
		ElseIf nOpc == 5 .And. lTrava
			cRetJob := "Erro: [ Registro não cadastrado, não pode ser excluido ]" + CRLF
		EndIf
	EndIf

	If !Empty(cRetJob)
		Return cRetJob
	EndIf

	INCLUI	:= nOpc == 3
	ALTERA	:= nOpc == 4 

	If P60->P60_TIPO == "1"	//Execução via Execauto

		cFunct	:= AllTrim(P60->P60_FUNCAO)

		aCampo	:= {}	

		//Chave de Pesquisa para rotinas especificas
				
		If cFunct == "FINA040"		//Cadastro de Cliente
			aCampo	:= {"SA1","E1_CLIENTE","E1_LOJA"}
		ElseIf cFunct == "FINA050"	//Cadastro de Fornecedor
			aCampo	:= {"SA2","E2_FORNECE","E2_LOJA"}
		EndIf
				
		If !Empty(aCampo)
			//Adiciona a Filial na Chave de Pesquisa
			cChave := xFilial(aCampo[1])
			//Adiciona os Campos na Chave de Pesquisa
			For n_B := 2 To Len(aCampo)
				If (n_C := aScan(aDados,{|x| AllTrim(x[1]) == aCampo[n_B]})) > 0
					cChave += aDados[n_C][2]
				Else
					cChave += Space(GetSX3Cache(aCampo[n_B],"X3_TAMANHO"))
				EndIf
			Next
			//Verifica se a Chave existe 
			(aCampo[1])->(DbSetOrder(1))
			If (aCampo[1])->(!DbSeek(cChave))
				cRetJob := "Erro: [ Registro não relacionado na Tabela " + aCampo[1] + " ]"
				Return cRetJob
			EndIf
		EndIf	
				
		cRetJob := "Erro: [ Falha no EXECAUTO, verifique o dicionário de dados da Tabela " + cTable + " ]"

		If cTable $ 'SB1'
			DbSelectArea(Alltrim(cTable))
		EndIf

		aDados := FWVetByDic( aDados, Alltrim(cTable) )

		lMSHelpAuto    	:= .T.
		lAutoErrNoFile 	:= .T.
		lMsErroAuto		:= .F.

		MSExecAuto( &("{|x,y| "+AllTrim(P60->P60_FUNCAO)+" (x,y)}"), aDados, nOpc)
				
		If lMsErroAuto
			cRetJob := ""
			aError := GetAutoGRLog()
			For n_B := 1 To Len(aError)
				cRetJob += aError[n_B] + CRLF
			Next			
			fErase(NomeAutoLog())
			//Chamado 001093 - Log vazio também é erro
			If Empty(cRetJob)
				cRetJob := "Erro: [ A rotina " + cFunct + " recusou o registro sem informar o motivo ]"
			EndIf
		Else
			cRetJob := ""		
		EndIf
				
	Else	//Execução via Reclock
						
		cRetJob := "Erro: [ Falha no RECLOCK, verifique se o registro está bloqueado na Tabela " + cTable + " ]"

		//Prepara o Registro para Gravação dos campos
		If RecLock(cTable,lTrava,.F.,.F.,.T.)
			cRetJob := ""
			If nOpc == 5
				(cTable)->(DbDelete())
			Else
				For n_B := 1 To Len(aDados) 			
					(cTable)->&(aDados[n_B][1]) := aDados[n_B][2]						
				Next
			EndIF
			(cTable)->(MsUnlock())
		EndIf
				
	EndIf

Return cRetJob
