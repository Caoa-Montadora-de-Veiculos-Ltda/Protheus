#Include "TOTVS.ch"
#Include "FWMVCDEF.CH"

#Define cSEPARA ";"

Static cErroRot		:= ""
Static __aSM0		:= {}
Static __aCompTab	:= {}
Static __nTamFili	:= 0

#Define POS_TABELA 1
#Define POS_TAMFIL 2

/*/{Protheus.doc} PA102
Rotina de Importação de Dados
@author	 	Plinio Filho
@since	 	18/03/2024
@version 	12.1.2201/2310
@type    	Function
@return  	Nil
@project
/*/
User Function PA102()

	Local oSay      As Object
	Local cFiles  	:= ""
	Local cArq    	:= ""
	Local aSays		:= {}
	Local aButtons	:= {}
	Local nOpca		:= 0
	Local cReduz	:= ""

	Private aVetor 	:= {}
	Private nTotal

	//Inclusão de informações para tela de processamento
	aAdd(aSays," Este programa tem como objetivo realizar carga de dados por arquivo CSV " )

	aAdd(aButtons,{1,.T.,{|o|nOpca:= 1, o:oWnd:End()}})
	aAdd(aButtons,{2,.T.,{|o|o:oWnd:End()			}})

	While AlwaysTrue()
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
				FWMsgRun(,	{|oSay| CursorWait(), cReduz := Importa(cArq,oSay), CursorArrow()},	;
							"Carga de Dados - Etapa de leitura do CSV ",				;
							"Analisando dados"											;
						)
				If Len(avetor) > 0
					MsAguarde({|| u_JA102(cReduz)}, "Aguarde...", "Gravando Registros...")
					MsgInfo("Carga CSV e gravação CSV concluido.")
				EndIf
			EndIf
		Else
			MsgStop("Rotina de Carga por CSV, Abortada pelo usuário", "Atenção")
			Exit
		EndIf
	End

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
	Local lSepFim	as logical
	Local nUltGr	as numeric

	Local oFile		as object

	aVetor 	:={}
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
		MsgStop("Tamanho do Arquivo " + cArq + " excede a capacidade permitida." + CRLF + CRLF + "A importação será Eabortada!", "ERRO")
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
	//Chamado ID 754
	//If nTotRg > 8000
	//	MsgStop("Limite para importação de ate 8000 registros.", "ERRO")
	//	RestArea(aArea)
	//	oFile:Close()
	//	Return
	//EndIf
	//Chamado ID 754

	If nUltLn > 0
		If MsgNoYes("Arquivo " + AllTrim(cReduz) + " já importado!" + CRLF +"Registros encontrados: "+cValToChar(nTotRg)+CRLF+CRLF+"Deseja importar novamente?","ATENÇÃO")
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


	If nUltLn > 0
		If MsgNoYes("Arquivo "+cReduz+"já Eimportado!"+CRLF+"Registros encontrados: "+cValToChar(nTotRg)+CRLF+CRLF+"Deseja importar novamente?","ATENÇÃO")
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
	nUltGr	:= 0

	//Inicia a Importacao do Arquivo
	While (oFile:hasLine())

		nRegLn ++

		If Mod(nRegLn, 100) == 0
			oSay:cCaption	:= "Registro: " + Strzero(nRegLn,10,0) + "/" + Strzero(nUltRg,10,0)
			ProcessMessages()
		EndIf

		If nRegLn <= nUltLn
			oFile:GetLine()
			nUltGr := nRegLn
			Loop
		EndIf

		cDados	:= ""
		cError	:= ""

		//Leitura dos campos do Registro
		cLinha := oFile:GetLine()

		//Chamado 001093 - 23/12/2026 - Linha em branco (somente separadores) não é registro da carga
		If Empty(StrTran(StrTran(StrTran(cLinha,cSEPARA),Chr(9)),Chr(13)))
			Loop
		EndIf

		lSepFim := Right(cLinha,1) == cSEPARA
		If lSepFim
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

		//Chamado 001093 - Última coluna vazia: devolve o campo retirado junto com o separador do final da linha
		If lSepFim .And. Len(aDados) == Len(aCampo) - 1
			aAdd(aDados,"")
		EndIf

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
			//Chamado 001093 - Guarda o pedido da linha rejeitada, para o pedido não ser gravado incompleto
			If cTable == "SC7"
				cDados := ChvPedSC7(aCampo, aDados)
			EndIf
		EndIf

		lLock := P60->(!DbSeek(xFilial("P60") + cReduz + Str(nRegLn,nTamLn,0)))
		RecLock("P60",lLock)
			P60->P60_FILIAL	:= xFilial("P60")
			P60->P60_ARQUIV	:= cReduz
			P60->P60_TABELA	:= cTable
			P60->P60_FUNCAO	:= cFunct
			P60->P60_OPERAC	:= aDados[1]
			P60->P60_TIPO	:= cTpOpc
			P60->P60_STATPR	:= IIf(Empty(cError),"5","4")	//1-Pendente JOB E 5-Pendente Manual / 2-Em processamento / 3-Bem Sucedido / 4-Falha na Carga
			P60->P60_LINHA	:= nRegLn
			P60->P60_DADOS	:= cDados
			P60->P60_DATACS	:= Date()
			P60->P60_HORACS	:= Time()
			P60->P60_DATAPR	:= CTOD("")
			P60->P60_HORAPR	:= ""
			P60->P60_MSGRET	:= cError
		P60->(MsUnlock())
		aAdd(aVetor,P60->(RecNo()))
		nUltGr := nRegLn

	End
 	//Len(aVetor) To nTotal
	oFile:Close()

	//Chamado 001093 - No Oracle, D_E_L_E_T_ = '' não encontra registro: as linhas da carga anterior continuavam na P60
	If TCSqlExec("DELETE FROM "+RetSqlName("P60")+" " 								+	;
				 "WHERE D_E_L_E_T_ = ' ' AND P60_FILIAL = '"+xFilial("P60")+"' " 	+	;
				 "AND P60_ARQUIV = '"+cReduz+"' AND P60_LINHA > "+cValToChar(nUltGr)) < 0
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

Return(cReduz)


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


/*/{Protheus.doc} JA102
			Executa Carga - Sem Grid
			Processo não pode ser executado via JOB
@type       User function
@author     Alexandre Caetano/Plinio Ribeiro
@since     	18/03/2024
@param      aParam	,array	,[1]=Empresa
							 [2]=Filial
@version    12.1.2210/2310
@project
/*/
User Function JA102(	cReduz as character )

	Local aRecPrc	as array
	Local aRecLin	as array
	Local cAlias	as character
	Local cDtPrc	as character
	Local cHrPrc	as character
	Local cQuery	as character
	Local cError	as character
	Local nTotReg	as numeric
	Local lJob		as logical
	Local oGrid		as object
	Local lLock		as logical
	Local nLock		as numeric

	Default aParam	:= {}

	lJob	:= .f.

	aRecPrc	:= {}
	aRecLin	:= {}
	oGrid	:= Nil
	nTotReg := Len( aVetor )

	bErro			:= ErrorBlock( {|e| CtlErrEx(e)} )  // Controle de erros de execução

	BEGIN SEQUENCE

		lLock	:= .f.
		nLock	:= 0

		//
		Do While !lLock

			//Cria Semaforo - Bloqueio até finalizar a rotina
			If !LockByName("J0102" + cEmpAnt,.T.,.F.)
				nLock++
				Sleep(3000)
			Else
				lLock	:= .t.
				Exit
			Endif

			If nLock > 10
				lLock	:= .f.

				FwLogMsg("FATAL", Nil, "J0102", FunName(), "", "", "Bloqueio por Semaforo.", 0, 0, {})
				MsgStop("Bloqueio por Semáforo","J0102")

				Exit

			EndIf

		Enddo

		If !lLock
			Return(.f.)
		Endif

		cAlias	:= GetNextAlias()
		cDtPrc	:= DTOS(Date())
		cHrPrc	:= Time()

		cQuery 	:= 	" UPDATE "+RetSqlName("P60")  																+ ;
					" SET P60_STATPR = '2', P60_DATAPR = '" + cDtPrc + "', P60_HORAPR = '" + cHrPrc + "' " 		+ ;
					" WHERE P60_ARQUIV = '" + cReduz + "' AND P60_STATPR = '5' AND D_E_L_E_T_ = ' ' "

		If TCSqlExec(cQuery) < 0
			nTotReg := 0
		EndIf

		//Libera Semaforo - Desbloqueio da rotina
		UnLockByName("J0102" + cEmpAnt,.T.,.F.)

		if nTotReg  > 0

			U_JA12A( avetor )

			//Restaura o Status dos registros que não foram processados
			cQuery 	:= " UPDATE "+RetSqlName("P60") + " SET P60_STATPR = '5', P60_DATAPR = '', P60_HORAPR = '' "
			cQuery 	+= " WHERE P60_FILIAL = '" + xFilial("P60") + "' AND P60_STATPR = '2' "
			cQuery 	+= " AND P60_DATAPR = '" + cDtPrc + "' AND P60_HORAPR = '" + cHrPrc + "' "
			cQuery 	+= " AND P60_ARQUIV = '" + cReduz + "' "
			cQuery	+= " AND D_E_L_E_T_ = ' ' "

			If TCSqlExec(cQuery) < 0
				cError 	:= "Falha na Restauração do Status dos registros não processados." + CRLF + CRLF + TcSqlError()
				Help(,,"ERROR",,cError,1,0)
			EndIf

		Else
			cError	:= "Falha na reserva dos registros " + CRLF + CRLF + TcSqlError()
			Help(,,"ERROR",,cError,1,0)
		Endif

	END SEQUENCE

	ErrorBlock( bErro )

	If !Empty(cErroRot)

		If !LockByName("J0102" + cEmpAnt,.T.,.F.)
			UnLockByName("J0102" + cEmpAnt,.T.,.F.)
		Endif

		If lJob	//ACSJ CHAMADO 960 - 01/08/2024
			FwLogMsg("FATAL", Nil, "J0102", FunName(), "", "", cErroRot, 0, 0, {})
			RPCClearEnv()
		Else
			MsgStop(cErroRot,"J0102")
		EndIf

	Endif

Return(Nil)

/*/{Protheus.doc} JA12A
Thread para Processamento da Carga
@type       User function
@author     Alexandre Caetano/Plinio Ribeiro
@since     	18/03/2024
@param      aRecPrc	,array	,P60->R_E_C_N_O_
@version    12.1.2210/2310
@project
/*/
User Function JA12A( aRecPrc as array )

	Local aTabM0	as array
	Local aTable	as array
	Local aChave	as array
	Local aCampo	as array
	Local aDados	as array
	Local cError 	as character
	Local cChave	as character
	Local cTable	as character
	Local cToken	as character
	Local cNmArq	as character
	Local lChave	as logical
	Local lX2Mod	as logical
	Local nOpcao	as numeric
	Local n_A		as numeric
	Local n_B		as numeric
	Local n_C		as numeric
	Local nAtuMsg	as numeric
	Local aEmpConex	As Array
	Local aRecSC7	As Array
	Local uRetJob

	Local oJSon		as object

    aTabM0 	:= FWLoadSM0()
	cToken 	:= totvs.framework.users.rpc.getAuthToken()
	cTable 	:= ""
	cNmArq	:= ""
	lX2Mod	:= .F.
	nAtuMsg	:= 2000
	aRecSC7	:= {}

	//nUltRg:=Len(aRecPrc)
 	//Count To nTotal
 	nTotal:=Len(aRecPrc)
	For n_A	:= 1 To Len(aRecPrc)

		If n_A == nAtuMsg
			MsProcTxt("  ")
			MsProcTxt("Gravando registros " + cValToChar(n_A) + " de " + cValToChar(nTotal) + "...")
			nAtuMsg += 2000
		EndIf

		P60->(DbGoTo(aRecPrc[n_A]))

		If P60->(Eof()) .Or. P60->(Deleted())
			Loop
		EndIf

		//Chamado 001093 - Pedido de Compra: as linhas do mesmo pedido são gravadas juntas (cabeçalho e itens)
		If P60->P60_TABELA == "SC7" .And. P60->P60_TIPO == "1"
			aAdd(aRecSC7, aRecPrc[n_A])
			Loop
		EndIf

		oJSon	:= JsonObject():New()
		uRetJob	:= Nil
		cError	:= ""

		BEGIN SEQUENCE

			cError	:= ""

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

			If Empty(cError)
				/*Id 804 - Correção efetuada para que funcione mesmo que a tabela seja 100% compartilhada
					, desde que a filial seja informada.
				*/
				If Len(aEmpConex := RetEmpFil(cTable, aDados, @cError)) == 2 .And. Empty(cError)

					/* #Virada-2510 - INICIO

						- A partir do release 12.1.2510, a variavel publica cEmpAnt nao pode ser modificada em tempo de execucao.
						Por boas praticas, a chamada deve ser feita em uma nova thread, iniciada por funcoes como StartJob
						e alterado o ambiente atraves da funcaoo RPCSetEnv().

						Documentacao: https://tdn.totvs.com.br/pages/releaseview.action?pageId=974812561

						cEmpAnt := aTabM0[n_C][1]
						cFilAnt := aTabM0[n_C][2]
						cNumEmp := cEmpAnt + cFilAnt

					#Virada-2510 - FIM  */

					INCLUI	:= nOpcao == 3
					ALTERA	:= nOpcao == 4

					// Direcionamento inteligente: se for CVD roda fProcCVD, para as demais roda fProcJA12A
					If Upper(AllTrim(cTable)) == "CVD"
						uRetJob := StartJob("U_fThrPA02",GetEnvServer(),.T.,"CVD",{aEmpConex,aRecPrc[n_A],cTable,aChave,aDados,nOpcao,lChave,cToken})
					Else
						uRetJob := StartJob("U_fThrPA02",GetEnvServer(),.T.,"PADRAO",{aEmpConex,aRecPrc[n_A],cTable,aChave,aDados,nOpcao,lChave,cToken})
					EndIf
					//#Virada-2510 - FIM
				EndIf

				FwFreeArray(aEmpConex)
			EndIf

		END SEQUENCE

		FreeObj(oJSon)

		//Chamado 001093 - Só é sucesso quando o processamento termina e devolve texto vazio
		If Empty(cError)
			cError := RetThread(uRetJob)
		EndIf

		RecLock("P60",.F.)
			If Empty(cError)
				P60->P60_STATPR	:= "3"	//Sucesso
				P60->P60_MSGRET	:= "Operação realizada com sucesso!"
			Else
				P60->P60_STATPR	:= "4"	//Erro
				P60->P60_MSGRET	:= cError
			EndIf
			P60->P60_DATAPR	:= Date()
			P60->P60_HORAPR	:= Time()
		P60->(MsUnlock())

	Next

	//Chamado 001093 - Pedidos de Compra
	If Len(aRecSC7) > 0
		CargaSC7(aRecSC7)
	EndIf

	DelStatic()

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

/*/{Protheus.doc} GeraCodCli
Geracao automatica Codigo/Loja para Clientes
@type    	Static Function
@author	 	Plinio Filho
@since	 	01/09/2026
@param		aDados	,Array
@return  	aDados	,Array
/*/
Static Function GeraCodCli(aDados)

	Local aAreas	As Array
	Local cCodigo	As Character
	Local cCodLoj	As Character
	Local cCodAux	As Character
	Local nI		As Numeric

	If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A1_PESSOA"})) > 0 .And. AllTrim(aDados[nI][2]) == "J"

		If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A1_CGC"})) > 0 .And. !Empty(aDados[nI][2])

			aAreas := {SA1->(FwGetArea()),FwGetArea()}

			SA1->(DbSetOrder(3)) //A1_FILIAL+A1_CGC
			cCodAux := Left(AllTrim(aDados[nI][2]),8)

			If SA1->(DbSeek(xFilial("SA1")+cCodAux))

				cCodigo := SA1->A1_COD
				cCodLoj	:= "00"

				SA1->(DbSetOrder(1)) //A1_FILIAL+A1_COD+A1_LOJA
				SA1->(DbSeek(xFilial("SA1")+cCodigo))
				While SA1->(!Eof()) .And. SA1->(A1_FILIAL+A1_COD) == xFilial("SA1")+cCodigo
					cCodLoj  := SA1->A1_LOJA
					SA1->(DbSkip())
				End

				cCodLoj	:= PadR(Soma1(cCodLoj),GetSX3Cache("A1_LOJA","X3_TAMANHO"))

				If cCodLoj <> "00"
					If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A1_COD"})) > 0
						aDados[nI][02] := cCodigo
					Else
						aAdd(aDados,{"A1_COD"	,cCodigo	,Nil})
					EndIf
					If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A1_LOJA"})) > 0
						aDados[nI][02] := cCodLoj
					Else
						aAdd(aDados,{"A1_LOJA"	,cCodLoj	,Nil})
					EndIf
				EndIf

			EndIf

			aEval(aAreas, {|x| FwRestArea(x)})

		EndIf

	EndIf

	If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A1_COD"})) > 0 .And. Empty(aDados[nI][2])
		aDados[nI][2] := U_F0113410("SA1")	//GetSXENum("SA2","A2_COD")
	EndIf

	If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A1_LOJA"})) > 0 .And. Empty(aDados[nI][2])
		aDados[nI][2] := "01"
	EndIf

Return aDados

/*/{Protheus.doc} GeraCodLoj
Geracao automatica Codigo/Loja para Fornecedores
@type    	Static Function
@author	 	Plinio Filho
@since	 	10/03/2026
@history	10/04/2026,	Plinio Ribeiro,	Fornecedores Estrangeiros - ID 134
@param		aDados	,Array
@return  	aDados	,Array
/*/
Static Function GeraCodLoj(aDados)

	Local aAreas	As Array
	Local cCodigo	As Character
	Local cCodLoj	As Character
	Local cTipFor	As Character
	Local cCodAux	As Character
	Local nI		As Numeric

	If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A2_TIPO"})) > 0 .And. AllTrim(aDados[nI][2]) $ "JX"

		cTipFor := AllTrim(aDados[nI][2])

		If (nI := aScan(aDados,{|x| AllTrim(x[1]) == IIf(cTipFor=="J","A2_CGC","A2_XTAXID")})) > 0 .And. !Empty(aDados[nI][2])

			aAreas := {SA2->(FwGetArea()),FwGetArea()}

			If cTipFor == "J"
				SA2->(DbSetOrder(3)) //A2_FILIAL+A2_CGC
				cCodAux := Left(AllTrim(aDados[nI][2]),8)
			Else
				SA2->(DbOrderNickName("XTAXID")) //A2_FILIAL+A2_XTAXID+A2_PAIS
				cCodAux := PadR(aDados[nI][2],GetSX3Cache("A2_XTAXID","X3_TAMANHO"))
				If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A2_PAIS"})) > 0
					cCodAux += PadR(aDados[nI][2],GetSX3Cache("A2_PAIS","X3_TAMANHO"))
				Else
					cCodAux += Space(GetSX3Cache("A2_PAIS","X3_TAMANHO"))
				EndIf
			EndIf

			If SA2->(DbSeek(xFilial("SA2")+cCodAux))

				cCodigo := SA2->A2_COD
				cCodLoj	:= "00"

				SA2->(DbSetOrder(1)) //A2_FILIAL+A2_COD+A2_LOJA
				SA2->(DbSeek(xFilial("SA2")+cCodigo))
				While SA2->(!Eof()) .And. SA2->(A2_FILIAL+A2_COD) == xFilial("SA2")+cCodigo
					cCodLoj  := SA2->A2_LOJA
					SA2->(DbSkip())
				End

				cCodLoj	:= PadR(Soma1(cCodLoj),GetSX3Cache("A2_LOJA","X3_TAMANHO"))

				If cCodLoj <> "00"
					If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A2_COD"})) > 0
						aDados[nI][02] := cCodigo
					Else
						aAdd(aDados,{"A2_COD"	,cCodigo	,Nil})
					EndIf
					If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A2_LOJA"})) > 0
						aDados[nI][02] := cCodLoj
					Else
						aAdd(aDados,{"A2_LOJA"	,cCodLoj	,Nil})
					EndIf
				EndIf

			EndIf

			aEval(aAreas, {|x| FwRestArea(x)})

		EndIf

	EndIf

	If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A2_COD"})) > 0 .And. Empty(aDados[nI][2])
		aDados[nI][2] := U_F0113410("SA2")	//GetSXENum("SA2","A2_COD")
	EndIf

	If (nI := aScan(aDados,{|x| AllTrim(x[1]) == "A2_LOJA"})) > 0 .And. Empty(aDados[nI][2])
		aDados[nI][2] := "01"
	EndIf

Return aDados

/*/{Protheus.doc} fProcJA12A

@author Gilvan Reis
@since 31/07/2025
@history #Virada-2510 - Esta funcao prepara um novo ambiente com Empresa/Filial conforme parametros e
                        elimina a modificaç?o da variavel publica cEmpant em tempo de execucao,
                        esta mudanca nao sera mais permitida a partir do release 2510.

						Documentaç?o: https://tdn.totvs.com.br/pages/releaseview.action?pageId=974812561
/*/
User Function fProcJA12A(aEmpFil, nRecP60, cTable, aChave, aDados, nOpc, lChave, cToken)

	Local aCampo		as array
	Local cChave		as character
	Local cErro			as character
	Local cFunct		as character
	Local cNmArq		as character
	Local lX2Mod		as logical
	Local lTrava		as logical
	Local n_B			as numeric
	Local n_C			as numeric
	Local nAtuMsg		as numeric
	Local cFilBkp		as character
	Local nSM0Recno		as numeric
	Local cChvReg		as character
	Local nUltRec		as numeric

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto    	:= .F.

	Private INCLUI			:= .F.
	Private ALTERA			:= .F.

	//Prepara a empresa/filial
	If Select("SX2") = 0
		//RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
		RPCSetEnv(aEmpFil[1], aEmpFil[2],,, "FIN") //, "U_PA102")
	ElseIf cFilAnt != aEmpFil[2] //trecho para testes sem multi thread
		cFilBkp 	:= cFilAnt
		cFilAnt		:= aEmpFil[2]
		cNumEmp 	:= cEmpAnt + cFilAnt
		nSM0Recno	:= SM0->(RecNo())
		SM0->(DbSeek(cEmpAnt + cFilAnt))
	EndIf

	//PCCRFO - 02/09/2026 - Chamado 804
	If Empty(__cUserID) .And. !Empty(cToken)
		totvs.framework.users.rpc.authByToken(cToken)
	EndIf

	P60->(DbGoTo(nRecP60))

	If P60->(Eof()) .Or. P60->(Deleted())
		If !(Empty(cFilBkp))
			cFilAnt := cFilBkp
			cNumEmp := cEmpAnt + cFilAnt
			SM0->(DbGoTo(nSM0Recno))
		EndIf
		cErro := "Erro: [ Dados nao encontrado ]"
		Return cErro
	EndIf

	cNmArq	:= ""
	cErro 	:= ""
	lX2Mod	:= .F.
	nAtuMsg	:= 2000

	If cTable == "SA1"	//PCCRFO - 01/09/2026 - Chamado 813
		aDados := GeraCodCli(aDados)
	EndIf

	If cTable == "SA2"	//PCCRFO - 10/03/2026 - Chamado 660
		aDados := GeraCodLoj(aDados)
	EndIf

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
				cErro += "Erro: [ Chave Primária '" + Trim(aChave[n_B][1]) + "' não encontrada ]" + CRLF
			EndIf
		Next
		If Empty(cErro) .And. Empty(cChave)
			cErro := "Erro: [ Chave Primária do índice(1) não encontrada ]"
		EndIf
	EndIf

	If Empty(cErro) .And. Len(cChave) > 0
		//Verifica se o Registro existe na Tabela
		(cTable)->(DbSetOrder(1))
		lTrava := (cTable)->(!DbSeek(cChave))
		If nOpc == 3 .And. !(lTrava)
			cErro := "Erro: [ Registro já cadastrado, não pode ser incluido ]" + CRLF
		ElseIf nOpc == 4 .And. lTrava
			cErro := "Erro: [ Registro não cadastrado, não pode ser alterado ]" + CRLF
		ElseIf nOpc == 5 .And. lTrava
			cErro := "Erro: [ Registro não cadastrado, não pode ser excluido ]" + CRLF
		EndIf
	EndIf

	If !Empty(cErro)
		If !(Empty(cFilBkp))
			cFilAnt := cFilBkp
			cNumEmp := cEmpAnt + cFilAnt
			SM0->(DbGoTo(nSM0Recno))
		EndIf
		Return cErro
	EndIf

	INCLUI	:= nOpc == 3
	ALTERA	:= nOpc == 4

	If P60->P60_TIPO == "1"	//Execução via Execauto

		cFunct	:= AllTrim(P60->P60_FUNCAO)
		cChvReg	:= cChave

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
				cErro := "Erro: [ Registro não relacionado na Tabela " + aCampo[1] + " ]"
				If !(Empty(cFilBkp))
					cFilAnt := cFilBkp
					cNumEmp := cEmpAnt + cFilAnt
					SM0->(DbGoTo(nSM0Recno))
				EndIf
				Return cErro
			EndIf
		EndIf

		cErro := "Erro: [ Falha no EXECAUTO, verifique o dicionário de dados da Tabela " + cTable + " ]"

		If cTable $ 'SB1'
			DbSelectArea(Alltrim(cTable))
		EndIf

		aDados := FWVetByDic( aDados, Alltrim(cTable) )

		lMSHelpAuto    	:= .T.
		lAutoErrNoFile 	:= .T.
		lMsErroAuto		:= .F.

		//Chamado 001093 - Último registro da tabela antes da rotina, para conferir a inclusão
		nUltRec := IIf(nOpc == 3, UltRecno(cTable), 0)

		MSExecAuto( &("{|x,y| "+AllTrim(P60->P60_FUNCAO)+" (x,y)}"), aDados, nOpc)

		If lMsErroAuto
			cErro := ErroAuto(cFunct)
		Else
			cErro := ""
			//Chamado 001093 - Inclusão sem erro da rotina: confere se o registro foi gravado. A rotina pode trocar
			//a chave (código gerado), por isso também vale existir registro novo na tabela.
			If nOpc == 3
				DbSelectArea(cTable)
				(cTable)->(DbSetOrder(1))
				If (Empty(cChvReg) .Or. (cTable)->(!DbSeek(cChvReg))) .And. UltRecno(cTable) <= nUltRec
					cErro := "Erro: [ A rotina " + cFunct + " terminou sem gravar o registro na Tabela " + cTable + " ]"
				EndIf
			EndIf
		EndIf

	Else	//Execução via Reclock

		//cErro é atualizado com "" se OK
		cErro := "Erro: [ Falha no RECLOCK, verifique se o registro está bloqueado na Tabela " + cTable + " ]"
		//---
		//Prepara o Registro para Gravação dos campos
		If RecLock(cTable, lTrava)
			cErro := ""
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

	If !(Empty(cFilBkp))
		cFilAnt := cFilBkp
		cNumEmp := cEmpAnt + cFilAnt
		SM0->(DbGoTo(nSM0Recno))
	EndIf
	
Return cErro

/*/{Protheus.doc} fProcCVD
CHAMADO 000836 - Processamento de carga individual para tabelas do Protheus (Suporte a CVD e demais tabelas)
@type       User function
@author     Wanderley Monteiro da Silva
@since      28/09/2026
@version    12.1.2210
/*/
User Function fProcCVD(aEmpFil, nRecP60, cTable, aChave, aDados, nOpc, lChave, cToken)

	Local aError        As Array
	Local cChave        As Character
	Local cErro         As Character
	Local cFilBkp       As Character
	Local cNumConta     As Character
	Local lTrava        As Logical
	Local n_B           As Numeric
	Local n_C           As Numeric
	Local nSM0Recno     As Numeric
	Local oModel        As Object
	Local oModelCT1     As Object
	Local oModelCVD     As Object

	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto    	:= .F.
	Private INCLUI			:= .F.
	Private ALTERA			:= .F.

	Default aEmpFil         := {}
	Default nRecP60         := 0
	Default cTable          := ""
	Default aChave          := {}
	Default aDados          := {}
	Default nOpc            := 3
	Default lChave          := .T.
	Default cToken          := ""

	aError      := {}
	cChave      := ""
	cErro       := ""
	cFilBkp     := ""
	cNumConta   := ""
	lTrava      := .F.
	n_B         := 0
	n_C         := 0
	nSM0Recno   := 0
	oModel      := Nil
	oModelCT1   := Nil
	oModelCVD   := Nil

	// Prepara ambiente multithread / job
	If Select("SX2") == 0
		//RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
		RPCSetEnv(aEmpFil[1], aEmpFil[2],,, "FIN") //, "U_PA102")
	ElseIf cFilAnt != aEmpFil[2]
		cFilBkp 	:= cFilAnt
		cFilAnt		:= aEmpFil[2]
		cNumEmp 	:= cEmpAnt + cFilAnt
		nSM0Recno	:= SM0->(RecNo())
		SM0->(DbSeek(cEmpAnt + cFilAnt))
	EndIf

	If Empty(__cUserID) .And. !Empty(cToken)
		totvs.framework.users.rpc.authByToken(cToken)
	EndIf

	P60->(DbGoTo(nRecP60))

	If P60->(Eof()) .Or. P60->(Deleted())
		If !(Empty(cFilBkp))
			cFilAnt := cFilBkp
			cNumEmp := cEmpAnt + cFilAnt
			SM0->(DbGoTo(nSM0Recno))
		EndIf
		Return "Erro: [ Dados não encontrados na tabela P60 ]"
	EndIf

	BEGIN SEQUENCE

		// Se a tabela for CVD, valida se a Conta Contábil (CVD_CONTA / CT1_CONTA) existe na base
		If cTable == "CVD"
			If (n_C := aScan(aDados, {|x| AllTrim(x[1]) == "CVD_CONTA"})) > 0
				cNumConta := aDados[n_C][2]
			EndIf

			If Empty(cNumConta)
				cErro := "Erro: [ Conta Contábil (CVD_CONTA) não informada ]"
				BREAK
			EndIf

			ChkFile("CT1")
			CT1->(DbSetOrder(1))
			If !CT1->(DbSeek(xFilial("CT1") + cNumConta))
				cErro := "Erro: [ Conta Contábil " + cNumConta + " não cadastrada na tabela CT1. Impossível vincular o plano referencial CVD ]"
				BREAK
			EndIf
		EndIf

		// Monta a Chave Primária para pesquisa exata
		cChave := ""
		If lChave
			For n_B := 1 To Len(aChave)
				If (n_C := aScan(aDados, {|x| AllTrim(x[1]) == aChave[n_B][1]})) > 0
					If aChave[n_B][2] == "D"
						cChave += DTOS(aDados[n_C][2])
					ElseIf aChave[n_B][2] == "C"
						cChave += PadR(aDados[n_C][2], aChave[n_B][3])
					ElseIf aChave[n_B][2] == "N"
						cChave += Str(aDados[n_C][2], aChave[n_B][3], 0)
					Else
						cChave += cValToChar(aDados[n_C][2])
					EndIf
				EndIf
			Next
		EndIf

		ChkFile(cTable)
		(cTable)->(DbSetOrder(1))
		lTrava := (cTable)->(!DbSeek(xFilial(cTable) + cChave))

		If nOpc == 3 .And. !lTrava
			// Se já existe e é inclusão, mudamos para alteração (Update) para garantir que o registro seja atualizado
			nOpc := 4
			lTrava := .F.
		EndIf

		// Gravação direta via RecLock robusto
		cErro := "Erro: [ Falha no RECLOCK, registro bloqueado na Tabela " + cTable + " ]"

		If RecLock(cTable, lTrava)
			cErro := ""
			If nOpc == 5
				(cTable)->(DbDelete())
			Else
				For n_B := 1 To Len(aDados)
					If (cTable)->(FieldPos(aDados[n_B][1])) > 0
						(cTable)->&(aDados[n_B][1]) := aDados[n_B][2]
					EndIf
				Next n_B
				// Garante a gravação correta da filial
				If (cTable)->(FieldPos(cTable + "_FILIAL")) > 0
					(cTable)->&(cTable + "_FILIAL") := xFilial(cTable)
				EndIf
			EndIf
			(cTable)->(MsUnlock())
		EndIf

	END SEQUENCE

	If !(Empty(cFilBkp))
		cFilAnt := cFilBkp
		cNumEmp := cEmpAnt + cFilAnt
		SM0->(DbGoTo(nSM0Recno))
	EndIf

Return cErro

/*/{Protheus.doc} RetEmpFil
Retorna Empresa e Filial para processamento via job.

@author	Rafael Riego
@since	27/08/2026
@param	cTabela, character, tabela atual sendo processada
@param	aDados, character, dados da linha carregada
@param	cErro, character, erro (deve ser informado por referência)
/*/
Static Function RetEmpFil(cTabela As Character, aDados As Array, cErro As Character) As Array

	Local aEmpConex		As Array
	Local cFilialEnc	As Character
	Local nPosFilial	As Numeric
	Local nPosEmpres	As Numeric

	Default cTabela	:= ""
	Default aDados	:= {}
	Default cErro	:= ""

	aEmpConex	:= {}
	cFilialEnc	:= ""

	If Empty(cTabela)
		cErro := "Erro: [ Tabela não informada]"
	ElseIf Empty(aDados)
		cErro := "Erro: [ Não foi possível realizar a carga dos dados da linha atual ]"
	ElseIf (nPosFilial := AScan(aDados,{|dados| Right(dados[1], 7) == "_FILIAL"})) == 0 //Busca pela informação da filial
		cErro := "Erro: [ Filial não informada ]"
	Else
		LoadFilial()
		CarCompTab(cTabela)

		If __nTamFili == 0
			cFilialEnc := cFilAnt //Retorna filial atual logada
		ElseIf (nPosEmpres := AScan(__aSM0, {|filial| Left(filial[SM0_CODFIL], __nTamFili) == AllTrim(aDados[nPosFilial][2])})) > 0
			cFilialEnc := __aSM0[nPosEmpres][SM0_CODFIL]
		Else
			cErro := "Erro : [nenhuma filial encontrada com base na filial informada no arquivo ]"
		EndIf
	EndIf

Return {cEmpAnt, cFilialEnc}

/*/{Protheus.doc} CarCompTab
Efetua carga das variáveis static __nTamFili e __aCompTab com base na tabela informada.
A variável __aCompTab armazena tabela e tamanho da filial para cada tabela nova executada.

@author	Rafael Riego
@since	27/08/2026
@param	cTabela, character, tabela atual sendo processada
/*/
Static Function CarCompTab(cTabela As Character)

	Local cTabEmpCom	As Character
	Local cTabFilCom	As Character
	Local cTabUniCom	As Character
	Local nPosTabela	As Numeric
	Local nTamEmpLay	As Numeric
	Local nTamFilLay	As Numeric
	Local nTamUniLay	As Numeric

	//Se a tabela atual for diferente da que já foi carregada anteriormente
	If (nPosTabela := AScan(__aCompTab, {|tabela| tabela[POS_TABELA] == cTabela})) > 0
		__nTamFili	:= __aCompTab[nPosTabela][POS_TAMFIL]
	Else
		cTabEmpCom := FwModeAccess(cTabela, 1)
		cTabUniCom := FwModeAccess(cTabela, 2)
		cTabFilCom := FwModeAccess(cTabela, 3)
		nTamEmpLay := Len(FwSM0LayOut(, 1))
		nTamUniLay := Len(FwSM0LayOut(, 2))
		nTamFilLay := Len(FwSM0LayOut(, 3))
		__nTamFili := 0

		If cTabFilCom == "E" //Exclusivo por Filial 
			__nTamFili := nTamEmpLay + nTamUniLay + nTamFilLay
		ElseIf cTabUniCom == "E" //Exclusivo por Unidade de Negócio
			__nTamFili := nTamEmpLay + nTamUniLay
		ElseIf cTabEmpCom == "E" //Exclusivo por empresa
			__nTamFili := nTamEmpLay
		EndIf
		AAdd(__aCompTab, {cTabela, __nTamFili})
	EndIf

Return Nil

/*/{Protheus.doc} LoadFilial
Efetua carga da variável static __aSM0 com as filiais do grupo de empresa atual.

@author	Rafael Riego
@since	27/08/2026
/*/
Static Function LoadFilial()

	Local aSM0Bkp	As Array

	If Empty(__aSM0)
		__aSM0 := {}
		aSM0Bkp := FwLoadSM0()
		//Efetua a separação das filiais do grupo de empresa atual e ordena por código de filial
		AEval(aSM0Bkp, {|filial| IIf(filial[SM0_GRPEMP] == cEmpAnt, AAdd(__aSM0, AClone(filial)), Nil)})
		FwFreeArray(aSM0Bkp)
		ASort(__aSM0,,, {|filial_x, filial_y| filial_x[SM0_CODFIL] < filial_y[SM0_CODFIL]})
	EndIf

Return Nil

/*/{Protheus.doc} DelStatic
Zera todas as variáveis static após execução.

@author	Rafael Riego
@since	27/08/2026
/*/
Static Function DelStatic()

	FwFreeArray(__aCompTab)
	FwFreeArray(__aSM0)
	__aCompTab	:= {}
	__aSM0		:= {}
	__cTabela	:= ""
	__nTamFili	:= 0 

Return Nil

/*/{Protheus.doc} fThrPA02
Chamado 001093 - Executa a gravação dentro da thread e devolve como texto o erro de execução, que antes
encerrava a thread sem retorno e era registrado como sucesso.
@type    	User Function
@author	 	Joni
@since	 	23/12/2026
@param		cRotina	,character	,"CVD", "SC7" ou "PADRAO"
@param		aParam	,array		,parâmetros da função de gravação
@return  	variant	,retorno da função de gravação ou o texto do erro
/*/
User Function fThrPA02(cRotina, aParam)

	Local bErro		As Block
	Local cErro		As Character
	Local lFim		As Logical
	Local uRet

	cErro	:= ""
	lFim	:= .F.
	bErro	:= ErrorBlock({|e| cErro := ErroThread(e), Break(e)})

	BEGIN SEQUENCE
		If cRotina == "SC7"
			uRet := U_fProcSC7(aParam[1],aParam[2],aParam[3],aParam[4],aParam[5])
		ElseIf cRotina == "CVD"
			uRet := U_fProcCVD(aParam[1],aParam[2],aParam[3],aParam[4],aParam[5],aParam[6],aParam[7],aParam[8])
		Else
			uRet := U_fProcJA12A(aParam[1],aParam[2],aParam[3],aParam[4],aParam[5],aParam[6],aParam[7],aParam[8])
		EndIf
		lFim := .T.
	END SEQUENCE

	ErrorBlock(bErro)

	//Se a própria rotina tratou o erro e terminou, vale o retorno dela
	If !lFim
		If InTransact()
			DisarmTransaction()
		EndIf
		uRet := cErro
	EndIf

Return uRet

/*/{Protheus.doc} ErroThread
Chamado 001093 - Monta o texto do erro de execução.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
/*/
Static Function ErroThread(oErro)

Return "Erro: [ Falha na execução da gravação: " + AllTrim(oErro:Description) + " ]" + CRLF + Left(AllTrim(oErro:ErrorStack),1000)

/*/{Protheus.doc} RetThread
Chamado 001093 - Interpreta o retorno da thread. Sem retorno (thread encerrada) não é sucesso.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
@return  	character	,vazio quando gravou ou o texto do erro
/*/
Static Function RetThread(uRetJob)

	If ValType(uRetJob) == "C"
		Return uRetJob
	EndIf

Return "Erro: [ O processamento foi interrompido e a gravação não foi confirmada, verifique o log do servidor ]"

/*/{Protheus.doc} ErroAuto
Chamado 001093 - Texto do erro da rotina automática. Log vazio também é erro.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
/*/
Static Function ErroAuto(cFunct)

	Local aError	As Array
	Local cErro		As Character
	Local n_B		As Numeric

	cErro	:= ""
	aError	:= GetAutoGRLog()

	For n_B := 1 To Len(aError)
		cErro += aError[n_B] + CRLF
	Next

	If !Empty(NomeAutoLog())
		fErase(NomeAutoLog())
	EndIf

	If Empty(cErro)
		cErro := "Erro: [ A rotina " + cFunct + " recusou o registro sem informar o motivo ]"
	EndIf

Return cErro

/*/{Protheus.doc} UltRecno
Chamado 001093 - Último R_E_C_N_O_ da tabela, para conferir se a rotina incluiu registro.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
/*/
Static Function UltRecno(cTable)

	Local aArea		As Array
	Local cAlias	As Character
	Local nRecno	As Numeric

	aArea	:= GetArea()
	cAlias	:= GetNextAlias()

	MPSysOpenQuery("SELECT MAX(R_E_C_N_O_) ULTREC FROM " + RetSqlName(cTable), cAlias)
	nRecno := (cAlias)->ULTREC
	(cAlias)->(DbCloseArea())

	RestArea(aArea)

Return nRecno

/*/{Protheus.doc} ChvPedSC7
Chamado 001093 - Json com a filial e o número do pedido da linha rejeitada na leitura.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
/*/
Static Function ChvPedSC7(aCampo, aDados)

	Local cJSon		As Character
	Local cValor	As Character
	Local n_A		As Numeric
	Local n_B		As Numeric
	Local aChave	As Array

	cJSon	:= ""
	aChave	:= {"C7_FILIAL","C7_NUM"}

	For n_A := 1 To Len(aChave)
		n_B := aScan(aCampo, {|x| x == aChave[n_A]})
		cValor := IIf(n_B > 0 .And. n_B <= Len(aDados), AllTrim(StrTran(StrTran(aDados[n_B],'"'),"\")), "")
		cJSon += IIf(n_A > 1,",","") + '"' + aChave[n_A] + '":"' + cValor + '"'
	Next

Return "{" + cJSon + "}"

/*/{Protheus.doc} CargaSC7
Chamado 001093 - Carga do Pedido de Compra: agrupa as linhas do arquivo por filial e número, grava cada pedido
pelo MATA121 (cabeçalho e itens) e registra o resultado em todas as linhas dele.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
@param		aRecSC7	,array		,P60->R_E_C_N_O_
/*/
Static Function CargaSC7(aRecSC7)

	Local aCabec	As Array
	Local aDados	As Array
	Local aEmpConex	As Array
	Local aItens	As Array
	Local aPedido	As Array
	Local aTable	As Array
	Local cChave	As Character
	Local cError	As Character
	Local cMsgOk	As Character
	Local cNum		As Character
	Local lRejeit	As Logical
	Local n_A		As Numeric
	Local n_B		As Numeric
	Local n_C		As Numeric
	Local uRetJob

	//[1]=Chave [2]=Empresa e filial [3]=Número [4]=RecNo das linhas [5]=Campos das linhas [6]=Erro
	aPedido	:= {}
	aTable	:= FWSX3Util():GetListFieldsStruct("SC7",.T.)

	For n_A := 1 To Len(aRecSC7)

		P60->(DbGoTo(aRecSC7[n_A]))

		cError		:= ""
		cNum		:= ""
		aEmpConex	:= {}
		aDados		:= LinhaSC7(aTable, @cError)
		lRejeit		:= P60->P60_STATPR == "4"	//Rejeitada na leitura do arquivo, a mensagem já está gravada

		If (n_C := aScan(aDados,{|x| x[1] == "C7_NUM"})) > 0
			cNum := aDados[n_C][2]
		EndIf

		If Empty(cError) .And. Empty(cNum)
			cError := "Erro: [ Número do pedido (C7_NUM) não informado ]"
		EndIf

		If Empty(cError)
			aEmpConex := RetEmpFil("SC7", aDados, @cError)
		EndIf

		//Sem filial e número não há como relacionar a linha a um pedido
		If !Empty(cError)
			If !lRejeit
				GravaP60(aRecSC7[n_A], cError, "")
			EndIf
			Loop
		EndIf

		If lRejeit
			cError := "rejeitada na leitura do arquivo"
		ElseIf P60->P60_OPERAC <> "I"
			cError := "a carga de Pedido de Compra aceita somente a operação I - Inclusão"
		EndIf

		cChave := aEmpConex[2] + cNum
		If (n_B := aScan(aPedido,{|x| x[1] == cChave})) == 0
			aAdd(aPedido,{cChave,aEmpConex,cNum,{},{},""})
			n_B := Len(aPedido)
		EndIf

		If !lRejeit
			aAdd(aPedido[n_B][4],aRecSC7[n_A])
			aAdd(aPedido[n_B][5],aDados)
		EndIf

		If !Empty(cError) .And. Empty(aPedido[n_B][6])
			aPedido[n_B][6] := "Erro: [ Pedido " + cNum + " não gravado. Linha " + cValToChar(P60->P60_LINHA) + " da carga: " + cError + " ]"
		EndIf

	Next

	For n_A := 1 To Len(aPedido)

		If !IsBlind()
			MsProcTxt("Gravando pedido " + cValToChar(n_A) + " de " + cValToChar(Len(aPedido)) + "...")
		EndIf

		aCabec	:= {}
		aItens	:= {}
		cMsgOk	:= ""
		cError	:= aPedido[n_A][6]

		If Empty(cError)
			cError := MontaSC7(aPedido[n_A][5], @aCabec, @aItens)
		EndIf

		If Empty(cError)
			uRetJob := StartJob("U_fThrPA02",GetEnvServer(),.T.,"SC7",{aPedido[n_A][2],aPedido[n_A][3],aCabec,aItens,totvs.framework.users.rpc.getAuthToken()})
			If ValType(uRetJob) == "A"
				//[1]=Erro [2]=Número gravado, o padrão pode trocar o número informado [3]=Aviso
				cError	:= uRetJob[1]
				cMsgOk	:= "Operação realizada com sucesso!" + CRLF + "Pedido gravado: " + uRetJob[2]
				If AllTrim(uRetJob[2]) <> AllTrim(aPedido[n_A][3])
					cMsgOk += " (número informado no arquivo: " + aPedido[n_A][3] + ")"
				EndIf
				If !Empty(uRetJob[3])
					cMsgOk += CRLF + uRetJob[3]
				EndIf
			Else
				cError	:= RetThread(IIf(Empty(uRetJob),Nil,uRetJob))
			EndIf
		EndIf

		For n_B := 1 To Len(aPedido[n_A][4])
			GravaP60(aPedido[n_A][4][n_B], cError, cMsgOk)
		Next

	Next

Return Nil

/*/{Protheus.doc} LinhaSC7
Chamado 001093 - Campos da linha posicionada na P60. Campo vazio no arquivo não vai para a rotina automática,
para valerem o inicializador e o gatilho do campo.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
/*/
Static Function LinhaSC7(aTable, cError)

	Local aCampo	As Array
	Local aDados	As Array
	Local n_B		As Numeric
	Local n_C		As Numeric
	Local oJSon		As Object
	Local uValor

	aDados	:= {}
	oJSon	:= JsonObject():New()

	If ValType(oJSon:FromJson(StrTran(StrTran(P60->P60_DADOS,Chr(13)),Chr(10)))) == "C"
		cError := "Formato do Json inválido"
	Else
		aCampo := oJSon:GetNames()
		For n_B := 1 To Len(aCampo)
			uValor := oJSon[aCampo[n_B]]
			If !Empty(uValor) .And. (n_C := aScan(aTable,{|x| AllTrim(x[1]) == aCampo[n_B]})) > 0
				If aTable[n_C][2] == "C"
					uValor := PadR(uValor,aTable[n_C][3])
				ElseIf aTable[n_C][2] == "D"
					uValor := CTOD(uValor)
				EndIf
				aAdd(aDados, {aCampo[n_B], uValor, Nil})
			EndIf
		Next
	EndIf

	FreeObj(oJSon)

Return aDados

/*/{Protheus.doc} MontaSC7
Chamado 001093 - Separa o cabeçalho e os itens do pedido.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
@return  	character	,vazio ou o texto do erro
/*/
Static Function MontaSC7(aLinhas, aCabec, aItens)

	Local aItem		As Array
	Local aObrig	As Array
	Local cCampo	As Character
	Local cCpoCab	As Character
	Local n_A		As Numeric
	Local n_B		As Numeric
	Local n_C		As Numeric
	Local nQtdCab	As Numeric

	//Campos que o MATA120 lê do cabeçalho
	cCpoCab := "|C7_NUM|C7_EMISSAO|C7_FORNECE|C7_LOJA|C7_COND|C7_CONTATO|C7_FILENT|C7_MOEDA|C7_TXMOEDA|C7_TPFRETE|C7_DESC1|C7_DESC2|C7_DESC3|"
	cCpoCab += "C7_MSG|C7_REAJUST|C7_NATUREZ|C7_USER|C7_FRETCON|C7_TRANSP|C7_TRANSLJ|"
	aObrig	:= {"C7_EMISSAO","C7_FORNECE","C7_LOJA","C7_COND"}

	For n_A := 1 To Len(aLinhas)

		aItem	:= {}
		nQtdCab	:= 0

		For n_B := 1 To Len(aLinhas[n_A])
			cCampo := aLinhas[n_A][n_B][1]
			If ("|" + cCampo + "|") $ cCpoCab
				nQtdCab ++
				n_C := aScan(aCabec,{|x| x[1] == cCampo})
				If n_A == 1
					aAdd(aCabec,aClone(aLinhas[n_A][n_B]))
				ElseIf n_C == 0 .Or. !(aCabec[n_C][2] == aLinhas[n_A][n_B][2])
					Return "Erro: [ Campo " + cCampo + " do cabeçalho diferente entre as linhas do mesmo pedido ]"
				EndIf
			ElseIf cCampo == "C7_TIPO"
				If aLinhas[n_A][n_B][2] <> 1
					Return "Erro: [ C7_TIPO inválido, a carga grava somente Pedido de Compra (1) ]"
				EndIf
			ElseIf cCampo <> "C7_FILIAL"
				aAdd(aItem,aClone(aLinhas[n_A][n_B]))
			EndIf
		Next

		If nQtdCab <> Len(aCabec)
			Return "Erro: [ Campos do cabeçalho diferentes entre as linhas do mesmo pedido ]"
		EndIf

		aAdd(aItens,aItem)

	Next

	For n_A := 1 To Len(aObrig)
		If aScan(aCabec,{|x| x[1] == aObrig[n_A]}) == 0
			Return "Erro: [ Campo " + aObrig[n_A] + " não informado ]"
		EndIf
	Next

Return ""

/*/{Protheus.doc} GravaP60
Chamado 001093 - Registra o resultado na linha da carga.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
/*/
Static Function GravaP60(nRecP60, cError, cMsgOk)

	P60->(DbGoTo(nRecP60))

	RecLock("P60",.F.)
		P60->P60_STATPR	:= IIf(Empty(cError),"3","4")	//3-Sucesso / 4-Erro
		P60->P60_MSGRET	:= IIf(Empty(cError),cMsgOk,cError)
		P60->P60_DATAPR	:= Date()
		P60->P60_HORAPR	:= Time()
	P60->(MsUnlock())

Return Nil

/*/{Protheus.doc} fProcSC7
Chamado 001093 - Inclui um Pedido de Compra completo pelo MATA121 e confere a gravação na SC7.
@type    	User Function
@author	 	Joni
@since	 	23/12/2026
@param		aEmpFil	,array		,[1]=Empresa [2]=Filial
@param		cNum	,character	,número do pedido informado no arquivo
@param		aCabec	,array		,cabeçalho do pedido
@param		aItens	,array		,itens do pedido
@param		cToken	,character	,autenticação do usuário
@return  	array	,[1]=Erro [2]=Número gravado [3]=Aviso de campo do arquivo não gravado
/*/
User Function fProcSC7(aEmpFil, cNum, aCabec, aItens, cToken)

	Local aCabArq	As Array
	Local aIteArq	As Array
	Local cAviso	As Character
	Local cErro		As Character
	Local cNumGrv	As Character
	Local nItens	As Numeric

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto    	:= .F.
	Private INCLUI			:= .T.
	Private ALTERA			:= .F.
	Private cMat120Num		:= ""	//O MATA120 devolve nesta variável o número gravado

	cAviso	:= ""
	cErro	:= ""

	//O pedido é do módulo de Compras
	RPCSetEnv(aEmpFil[1], aEmpFil[2],,, "COM")

	If Empty(__cUserID) .And. !Empty(cToken)
		totvs.framework.users.rpc.authByToken(cToken)
	EndIf

	DbSelectArea("SC7")
	SC7->(DbSetOrder(1))	//C7_FILIAL+C7_NUM+C7_ITEM+C7_SEQUEN
	If SC7->(DbSeek(xFilial("SC7") + cNum))
		Return {"Erro: [ Pedido " + cNum + " já cadastrado na filial " + cFilAnt + ", não pode ser incluido ]", "", ""}
	EndIf

	aCabArq := aClone(aCabec)
	aIteArq := aClone(aItens)

	aCabec := FWVetByDic(aCabec,"SC7")
	aItens := FWVetByDic(aItens,"SC7",.T.)

	MSExecAuto({|x,y,z| MATA121(x,y,z)}, aCabec, aItens, 3)

	cNumGrv := IIf(Empty(cMat120Num), cNum, cMat120Num)

	If lMsErroAuto
		cErro := ErroAuto("MATA121")
	Else
		//Confere os itens gravados
		nItens := 0
		DbSelectArea("SC7")
		SC7->(DbSetOrder(1))
		SC7->(DbSeek(xFilial("SC7") + cNumGrv))
		While SC7->(!Eof()) .And. SC7->(C7_FILIAL + C7_NUM) == xFilial("SC7") + cNumGrv
			nItens ++
			SC7->(DbSkip())
		End
		If nItens == 0
			cErro := "Erro: [ A rotina MATA121 terminou sem gravar o pedido " + cNumGrv + " na Tabela SC7 ]"
		ElseIf nItens <> Len(aItens)
			cErro := "Erro: [ Pedido " + cNumGrv + " gravado com " + cValToChar(nItens) + " de " + cValToChar(Len(aItens)) + " itens, verifique ]"
		Else
			cAviso := AvisoSC7(cNumGrv, aCabArq, aIteArq)
		EndIf
	EndIf

Return {cErro, cNumGrv, cAviso}

/*/{Protheus.doc} AvisoSC7
Chamado 001093 - Compara o pedido gravado com o arquivo. O MATA120 ignora o campo que não está em uso no item do
pedido (ex.: C7_OBS, a observação em uso é a C7_OBSM), por isso a diferença é avisada no resultado da carga.
@type    	Static Function
@author	 	Joni
@since	 	23/12/2026
@return  	character	,vazio ou o texto do aviso
/*/
Static Function AvisoSC7(cNum, aCabec, aItens)

	Local aCampos	As Array
	Local cCampo	As Character
	Local cDifer	As Character
	Local cNaoGrv	As Character
	Local cRet		As Character
	Local n_A		As Numeric
	Local n_B		As Numeric
	Local n_C		As Numeric
	Local uGravado
	Local uArquivo

	cDifer	:= ""
	cNaoGrv	:= ""
	cRet	:= ""

	For n_A := 1 To Len(aItens)

		n_C := aScan(aItens[n_A],{|x| x[1] == "C7_ITEM"})
		If n_C == 0 .Or. SC7->(!DbSeek(xFilial("SC7") + cNum + aItens[n_A][n_C][2]))
			Loop
		EndIf

		aCampos := aClone(aCabec)
		aEval(aItens[n_A],{|x| aAdd(aCampos,x)})

		For n_B := 1 To Len(aCampos)
			cCampo := aCampos[n_B][1]
			If cCampo == "C7_NUM" .Or. SC7->(FieldPos(cCampo)) == 0
				Loop
			EndIf
			uGravado := SC7->(FieldGet(FieldPos(cCampo)))
			uArquivo := aCampos[n_B][2]
			If ValType(uGravado) $ "CM"
				uGravado := AllTrim(uGravado)
				uArquivo := AllTrim(cValToChar(uArquivo))
			EndIf
			If !(uGravado == uArquivo)
				If Empty(uGravado)
					cNaoGrv += IIf((cCampo + ",") $ (cNaoGrv + ","),"",IIf(Empty(cNaoGrv),"",", ") + cCampo)
				Else
					cDifer += IIf((cCampo + ",") $ (cDifer + ","),"",IIf(Empty(cDifer),"",", ") + cCampo)
				EndIf
			EndIf
		Next

	Next

	If !Empty(cNaoGrv)
		cRet := "Atenção: campo(s) do arquivo não gravado(s) no pedido: " + cNaoGrv
	EndIf
	If !Empty(cDifer)
		cRet += IIf(Empty(cRet),"",CRLF) + "Atenção: campo(s) gravado(s) com conteúdo diferente do arquivo: " + cDifer
	EndIf

Return cRet
