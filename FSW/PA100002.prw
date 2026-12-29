#Include "TOTVS.ch"
#Define cSEPARA ";"

/*/{Protheus.doc} PA100002
Rotina de Importação de Dados
@author	 	Enzo
@since	 	25/04/2025
@type    	Function
@return  	Nil.
@project 
@history	06/12/2026; Joni Lima; Coluna FKF_NATREN (natureza de rendimento) na carga de títulos a pagar (001045)
/*/
User Function PA100002()

	Local oSay      As Object
	Local cFiles  	:= ""
	Local aSays		:= {}
	Local aButtons	:= {}
	Local nOpca		:= 0
	Local cReduz	:= ""
	Local lAcesso	:= .f.

	Private aVetor	:= {}
	Private nTotal
	Private _cNaoObrigat	:= SuperGetMv( "PA100002B", .F., "FINA070|FINA330|FINA050")
	Private aTipo  	as array
	Private	_lIsCancel	:= IIF(P02->P02_ACAO$"ST",.T.,.F.)	//Estorno/Cancelamento da Compensação ou Baixa
	Private cArq    	:= ""

	lAcesso	:= U_F0102530( 	P02->P02_LAYOUT	    ,;		//Código do Layout
	__cUserID		,;		//Usuário
	P02->P02_ACAO	 ;
		)

	//Inclusão de informações para tela de processamento
	aAdd(aSays," Este programa tem como objetivo realizar carga de dados por arquivo CSV " )

	if lAcesso
		aAdd(aButtons,{1,.T.,{|o|nOpca:= 1, o:oWnd:End()}})
	Else
		aAdd(aSays," " )
		aAdd(aSays," " )
		aAdd(aSays," USUÁRIO SEM PERMISSÃO PARA ESTA AÇAO! " )
	Endif

	aAdd(aButtons,{2,.T.,{|o|o:oWnd:End()			}})

	FormBatch("Rotina de Carga CSV",aSays,aButtons)

	If nOpca == 1

		cFiles := "Arquivos Excel (csv)|*.csv|"
		cFiles += "Arquivos Texto (txt)|*.txt|"
		If _lIsCancel
			cArq := fMontaTela()
		Else
			cArq := cGetFile(cFiles,"Importação de Dados",1,"\",.T.,GETF_LOCALHARD,.T.,)
		Endif
		If !File(cArq)
			If cArq <> ""
				MsgStop("O arquivo " + cArq + " não foi encontrado." + CRLF + CRLF + "A importação será abortada!", "ERRO")
			EndIf
			Return
		EndIf

		If MsgYesNo("Confirma a Importação do Arquivo?"+CRLF+CRLF+cArq,"ATENÇÃO")
			FWMsgRun(,	{|oSay| CursorWait(), cReduz:=Importa(cArq,oSay), CursorArrow()	},;
				"Carga de Dados - Etapa de leitura do CSV ", "Analisando dados"	)
			If Len(avetor) > 0
				MsAguarde({|| u_JA100002(cReduz)}, "Aguarde...", "Gravando Registros...")
				MsgInfo("Processamento iniciado, utilize a opção de consulta de log para mais informações.")
			EndIf
		EndIf

	Else
		MsgStop("Rotina de Carga por CSV, Abortada pelo usuário", "Atenção")
	EndIf
Return
/*/{Protheus.doc} Importa
Função para validação e Importação do Arquivo selecionado
@author	 	Enzo
@since	 	25/04/2025
@type    	Function
@return  	Nil
/*/
Static Function Importa(cArq as character, oSay	as object)

	Local aArea  	as array
	Local aCampo 	as array
	Local aCpEsp	as array
	Local aDados 	as array

	Local cAlias	as character
	Local cLinha 	as character
	Local cTable 	as character
	Local cFunct	as character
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
	Local oFile		as object

	Local cLote		:= ""
	Local cAcao		:= ""
	Local nCtt

	Local cPerg1
	Local cExec		:= ""

	Local _aForeignK := {}
	Local _lExistCpo
	Local _cP02F_KEY

	Local lNatRen	as logical	//Arquivo de contas a pagar com a natureza de rendimento (FKF_NATREN) - Chamado 001045
	Local lSepFim	as logical	//Linha terminada com o separador - Chamado 001045

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    := .T.

	dDtIni	:= Date()
	cHrIni	:= Time()
	aVetor 	:= {}
	aArea	:= FWGetArea()
	//Armazena somente o Nome do arquivo
	nI := GetSX3Cache("P60_ARQUIV","X3_TAMANHO")
	cReduz	:= Upper(AllTrim(SubStr(cArq,RAT("\",cArq)+1)))
	If Len(cReduz) > nI
		MsgStop("Nome do Arquivo é maior que o permitido!"+CRLF+CRLF+"Tamanho máximo de "+cValToChar(nI)+" posições.", "ATENÇÃO")
		FWRestArea(aArea)
		Return
	Else
		cReduz	:= PadR(cReduz,nI)
	EndIf

	//Quantidade de linhas no Arquivo
	If FT_FUse(cArq) = -1
		MsgStop("Erro na abertura do arquivo :" + cArq, "ATENÇÃO")
		FWRestArea(aArea)
		Return
	EndIf

	FT_FGoTop()
	nUltRg := FT_FLastRec() - 1
	FT_FUse()

	//Abertura do arquivo de importacao
	If nUltRg <= 0
		MsgStop("O arquivo " + cArq + Iif(nUltRg=0," está sem linhas.", " não tem o formato válido.") + CRLF + CRLF + "A importação será abortada!", "ERRO")
		FWRestArea(aArea)
		Return
	EndIf

	If nUltRg > 999999999
		MsgStop("Tamanho do Arquivo " + cArq + " excede a capacidade permitida." + CRLF + CRLF + "A importação será abortada!", "ERRO")
		FWRestArea(aArea)
		Return
	EndIf

	aTipo  	:= {}
	cTable 	:= ""
	cError  := ""

	aCpEsp	:=	{}	//Campos especiais
	AAdd( aCpEsp, {"CBCOAUTO"	, "C"}	)	// Inc de CP , tipo "PA" - FINA050 ; Inc de CR , tipo "RA" - FINA040
	AAdd( aCpEsp, {"CAGEAUTO"	, "C"}	)
	AAdd( aCpEsp, {"CCTAAUTO"	, "C"}	)

	AAdd( aCpEsp, {"AUTVALREC"	, "N"} 	)
	AAdd( aCpEsp, {"AUTBANCO"	, "C"}	)	// Baixas a Receber - FINA070
	AAdd( aCpEsp, {"AUTAGENCIA"	, "C"}	)
	AAdd( aCpEsp, {"AUTCONTA"	, "C"} 	)
	AAdd( aCpEsp, {"AUTMOTBX"	, "C"} 	)
	AAdd( aCpEsp, {"AUTHIST"	, "C"} 	)

	AAdd( aCpEsp, {"CMPMOEDA"	, "D"} 	)	// Compensacao de CR - FINA330
	AAdd( aCpEsp, {"CMPTAXA"	, "C"} 	)
	AAdd( aCpEsp, {"CMPPREFIXO"	, "C"} 	)
	AAdd( aCpEsp, {"CMPNUM"		, "C"} 	)
	AAdd( aCpEsp, {"CMPPARCELA"	, "C"} 	)
	AAdd( aCpEsp, {"CMPTIPO"	, "C"} 	)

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
	lNatRen := .F.

	For nI := 1 To Len(aCampo)

		//Retira Aspas do Header
		aCampo[nI] := Upper(AllTrim(StrTran(aCampo[nI],'"')))
		If SubStr(aCampo[nI],1,3) == 'E5_'
			aCampo[nI] 	:= replace(aCampo[nI],'E5_','P64_')
			aCampo[nI]	:= SubStr(aCampo[nI],1,10)
		Endif
		//Natureza de rendimento do complemento do título a pagar (FKF): aceita junto dos campos da SE2 - Chamado 001045
		If aCampo[nI] == "FKF_NATREN" .And. AllTrim(P02->P02_TABELA) == "SE2" .And. AllTrim(P02->P02_FUNCAO) == "FINA050"
			aAdd(aTipo, "C")
			lNatRen := .T.
			Loop
		EndIf
		aDados := FWSX3Util():GetFieldStruct(aCampo[nI])
		//Verifica se o campo do Header existe na SX3
		If !Empty(aDados)
			aAdd(aTipo, aDados[2])
			If Empty(cTable)
				cTable := GetSX3Cache(aCampo[nI],"X3_ARQUIVO")
			ElseIf cTable <> GetSX3Cache(aCampo[nI],"X3_ARQUIVO")					//Verifica se os campos são da mesma Tabela
				cError += "Campo Inválido: [" + aCampo[nI] + "]" + CRLF
			ElseIf GetSX3Cache(aCampo[nI],"X3_CONTEXT") == "V" .And. aDados[2] <> "M"					//Verifica se o campos é virtual
				cError += "Campo [" + aCampo[nI] + "] virtual - inválido" + CRLF
			EndIf
		ElseIf (nCtt := aScan(aCpEsp, {|x| AllTrim(x[1]) == aCampo[nI]})) > 0				//Campos Especiais
			aAdd(aTipo, aCpEsp[ nCtt][2])
		Else
			cError += "Campo Inexistente: [" + aCampo[nI] + "]" + CRLF
			aAdd(aTipo, "U")
		EndIf
	Next

	//Na alteração, a natureza de rendimento vai sozinha: só a chave do título e a FKF_NATREN - Chamado 001045
	If lNatRen .And. P02->P02_ACAO == "A"
		For nI := 1 To Len(aCampo)
			If !(aCampo[nI] $ "E2_FILIAL|E2_FILORIG|E2_PREFIXO|E2_NUM|E2_PARCELA|E2_TIPO|E2_FORNECE|E2_LOJA|FKF_NATREN")
				cError += "Campo [" + aCampo[nI] + "] não permitido junto com FKF_NATREN na alteração" + CRLF
			EndIf
		Next
	EndIf

	//PCCRFO - 29/09/2026 - Chamado 000833
	If (nI := aScan(aCampo,{ |x| "_FILORI" $ x })) = 0
		cError += "Campo Filial Origem não encontrado." + CRLF
	EndIf

	If cTable <> ""
		If Alltrim(cTable) <> Alltrim(P02->P02_TABELA)			//Verifica se a Tabela esta cadastrada para Importacao
			cError += "Tabela " + cTable + " não posicionada no cadastro de importação." + CRLF
		EndIf

		If ! Alltrim(P02->P02_FUNCAO) $ _cNaoObrigat	//Se Rotina exigir, Verifica todos os Campos Obrigatórios
			aDados := FWSX3Util():GetAllFields(cTable,.T.)
			For nI := 1 To Len(aDados)
				aDados[nI] := AllTrim(aDados[nI])
				If X3Obrigat(aDados[nI])
					If aScan(aCampo,aDados[nI]) == 0
						cError += "Campo Obrigatório: [" + aDados[nI] + "] não encontrado" + CRLF
					EndIf
				EndIf
			Next
		Endif

		If FWSIXUtil():ExistIndex(cTable,"1")	//Verifica os Campos da Chave Primária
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

	If !Empty(cError)		//Se encontrou erros nao executa a importacao
		MsgStop(cError + CRLF + "A importação será abortada!", "ERRO")
		oFile:Close()
		FWRestArea(aArea)
		Return
	EndIf

	DbSelectArea("P60")
	P60->(DbSetOrder(1))
	cAlias	:= GetNextAlias()
	//Ultima linha gravada do Arquivo
	BeginSql Alias cAlias
		SELECT
			MAX(P60_LINHA)		AS MAXLIN,
			COUNT(P60_LINHA) 	AS TOTLIN,
			P60_OPERAC
		FROM
			%Table:P60%
		WHERE
			%NotDel%
		AND P60_FILIAL 	= 	%xFilial:P60%
		AND P60_ARQUIV	= 	%Exp:cReduz%
		Group by P60_OPERAC
	EndSQL

	nUltLn	:= (cAlias)->MaxLin
	nTotRg	:= (cAlias)->TotLin
	cAcao := (cAlias)->P60_OPERAC
	(cAlias)->(DbCloseArea())

	If nUltLn > 0 .and. Alltrim(P02->P02_ACAO) == Alltrim(cAcao)
		If MsgNoYes("Arquivo "+ AllTrim(cReduz) +" já importado!"+CRLF+"Registros encontrados: "+cValToChar(nTotRg)+CRLF+CRLF+"Deseja importar novamente?","ATENÇÃO")
			If MsgNoYes("Importar novamente todos os registros, escolha [Sim]"+CRLF+CRLF+;
					"Somente os registros não importados, escolha [Não]","ATENÇÃO")
				nUltLn := 0
			EndIf
		Else
			FWRestArea(aArea)
			oFile:Close()
			Return
		EndIf
	Else

		nUltLn := 0
	EndIf

	cPerg1	:= "LAMDEXE"
	If Pergunte(cPerg1,.T.)

		_cP02F_KEY := P02->P02_F_KEY
		_lExistCpo := IIf( ! Empty( _cP02F_KEY), .T. , .F.) // Tratamento para verificação de Chave Estrangeira
		If _lExistCpo
			_aForeignK := ArrForkey( _cP02F_KEY)
		Endif

		cExec := mv_par01
		cFunct	:= PadR(P02->P02_FUNCAO,GetSX3Cache("P60_FUNCAO","X3_TAMANHO"))
		nTamLn	:= GetSX3Cache("P60_LINHA","X3_TAMANHO")

		nRegLn 	:= 0
		nTotRg 	:= 0
		nTotRj	:= 0

		cLote := UlLot()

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
			lSepFim := Right(cLinha,1) == cSEPARA	//Chamado 001045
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

			//FKF_NATREN na última coluna e em branco: o separador final descartado era a própria coluna - Chamado 001045
			If lNatRen .And. lSepFim .And. aTail(aCampo) == "FKF_NATREN" .And. Len(aDados) == Len(aCampo) - 1
				aAdd(aDados, "")
			EndIf

			If Len(aCampo) == Len(aDados)

				//Ajusta a Filial conforme o compartilhamento da Tabela
				If (nI := aScan(aCampo, {|x| Right(x,7) == "_FILIAL"})) > 0
					aDados[nI] := FWxFilial(cTable,PadR(aDados[nI],FWSizeFilial()))
				EndIf
				//Gera JSon com as informações dos campos
				For nI := 1 To Len(aCampo)

					//Retira Aspas dos Dados
					aDados[nI] := AllTrim(StrTran(aDados[nI],'"'))
					cDados	+= '"' + aCampo[nI] + '":"'
					//Converte para o Tipo correto
					Do Case
					Case aTipo[nI] == "M"
						xDados := StrTran(aDados[nI],Chr(26),CRLF)
					Case aTipo[nI] == "N"
						xDados := StrTran(aDados[nI],',','.')
					Case aTipo[nI] == "D"
						xDados := aDados[nI]
					Case aTipo[nI] == "L"
						xDados := IIf(Upper(AllTrim(aDados[nI])) == 'F', "false","true")
					OtherWise
						xDados := aDados[nI]
					EndCase
					cDados	+= xDados + '",' 						+ CRLF

					If _lExistCpo
						AjuForkey( @_aForeignK,  aCampo[nI], xDados)
					Endif
				Next

				If _lExistCpo
					cError := ChkForkey( _aForeignK)
				Endif
				If Empty(cError)
					cDados	:= "{" + CRLF + Left(cDados,Len(cDados)-3) + CRLF + "}"
					nTotRg ++
				Endif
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

			RecLock("P60",.T.)
			P60->P60_FILIAL	:= xFilial("P60")
			P60->P60_ARQUIV	:= cReduz
			P60->P60_TABELA	:= cTable
			P60->P60_FUNCAO	:= cFunct
			P60->P60_OPERAC	:= P02->P02_ACAO
			P60->P60_TIPO	:= cValToChar(cExec)
			P60->P60_STATPR	:= IIf(Empty(cError),IIf(cValToChar(cExec)=="1","1","5"),"4")	//1-Pendente JOB E 5-Pendente Manual / 2-Em processamento / 3-Bem Sucedido / 4-Falha na Carga
			P60->P60_LINHA	:= nRegLn
			P60->P60_DADOS	:= cDados
			P60->P60_DATACS	:= Date()
			P60->P60_HORACS	:= Time()
			P60->P60_DATAPR	:= CTOD("")
			P60->P60_HORAPR	:= ""
			P60->P60_MSGRET	:= cError
			P60->P60_LOTE	:= cLote
			P60->P60_USUINC	:= Alltrim(UsrRetName(RetCodUsr()))
			P60->P60_PASTA	:= cArq
			P60->(MsUnlock())
			If ! P60->P60_STATPR	==	"4" //Processa apenas se não tiver erro ; 000495
				aAdd(aVetor,P60->(RecNo()))
			Endif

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

		FWRestArea(aArea)
	Endif
Return(cReduz)


/*/{Protheus.doc} MudaChar
Funcao para substituir o delimitador (;) na string encapsulada por aspas (")
@author	 	Enzo
@since	 	25/04/2025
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
@author	 	Enzo
@since	 	25/04/2025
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


/*/{Protheus.doc} JA100002
			Executa Carga - Sem Grid 
			Processo não pode ser executado via JOB
@type       User function
@author	 	Enzo
@since	 	25/04/2025
@project    
/*/
User Function JA100002(	cReduz as character )

	Local cQuery	as character
	Local cError	as character
	Local lLock		as logical
	Local nLock		as numeric

	lLock	:= .F.
	nLock	:= 0

	While !lLock

		//Cria Semaforo - Bloqueio até finalizar a rotina
		If !(lLock := LockByName("J0100002" + cEmpAnt,.T.,.F.))
			If ++nLock > 10
				FwLogMsg("FATAL", Nil, "J0100002", FunName(), "", "", "Bloqueio por Semaforo.", 0, 0, {})
				MsgStop("Bloqueio por Semáforo","J0100002")
				Exit
			EndIf
			Sleep(3000)
		EndIf

	End

	If lLock

		cQuery 	:= 	" UPDATE "+RetSqlName("P60")+;
			" SET P60_STATPR = '2', P60_DATAPR = '"+DTOS(Date())+"', P60_HORAPR = '"+Time()+"' "+;
			" WHERE P60_ARQUIV = '"+cReduz+"' AND P60_STATPR = '5' AND D_E_L_E_T_ = ' ' "

		lLock := TCSqlExec(cQuery) >= 0

		UnLockByName("J0100002" + cEmpAnt,.T.,.F.)	//Libera Semaforo - Desbloqueio da rotina

		If lLock
			StartJob("U_JA10002A",getenvserver(),.F.,avetor,cEmpAnt,cFilAnt,_lIsCancel,_CNAOOBRIGAT,aTipo)
			Sleep(5000)
		Else
			cError	:= "Falha na reserva dos registros " + CRLF + CRLF + TcSqlError()
			Help(,,"ERROR",,cError,1,0)
		EndIf

	EndIf

Return(lLock)

/*/{Protheus.doc} JA10002A
Thread para Processamento da Carga
@type       User function
@author	 	Enzo
@since	 	25/04/2025
@param      aRecPrc	,array	,P60->R_E_C_N_O_
@project    
@history	20/10/2025; Renato B ; Adicionado parametro aTipo por ser Job (000880)
@history	20/10/2026; Renato B ; ErrorBlock no processamento e gravacao do erro apos o END SEQUENCE (000884)
@history	03/11/2026; Renato B ; cChaveEst por parametro e removido FWRestArea(aArea) fora do RPCSetEnv (000939)
@history	12/11/2026; Renato B ; cChaveEst removido por posicionar incorretamente o titulo (000939_03)
/*/
User Function JA10002A( aRecPrc, _cEmp, _cFil, _lIsCancel, _CNAOOBRIGAT, aTipo)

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
	Local lLjPDV	as logical
	//	Local lX2Mod	as logical
	Local nOpcao	as numeric
	Local n_A		as numeric
	Local n_B		as numeric
	Local n_C		as numeric
	Local nAtuMsg	as numeric
	Local oJSon		as object
	Local bErro		as codeblock

	Private INCLUI			:= .F.
	Private ALTERA			:= .F.

	//Prepara a empresa/filial
	//RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
	If RPCSetEnv(_cEmp,_cFil,,,"FIN") //,"U_PA100002")

		cGlbQtExec 	:= "nQExPA1002"
		PutGlbValue( cGlbQtExec   ,"000000" )

		aTabM0 		:= FWLoadSM0()
		cTable 		:= ""
		cNmArq		:= ""
		lLjPDV 		:= AllTrim(SuperGetMV("MV_LJCTPDV",.F.,"2")) == "1"
		//lX2Mod		:= .F.
		nAtuMsg		:= 2000

		nTotal:=Len(aRecPrc)
		For n_A	:= 1 To Len(aRecPrc)

			If !IsBlind() .And. Type("oText") == "O" .And. n_A == nAtuMsg
				MsProcTxt("  ")
				MsProcTxt("Gravando registros " + cValToChar(n_A) + " de " + cValToChar(nTotal) + "...")
				nAtuMsg += 2000
			EndIf

			P60->(DbGoTo(aRecPrc[n_A]))

			If P60->(Eof()) .Or. P60->(Deleted())
				Loop
			EndIf

			If P60->P60_TIPO == "1" //Automatica - Processa em tela

				oJSon	:= JsonObject():New()

				//Timer de execucao das threads
				While .T.

					cQtdExec := GetGlbValue( cGlbQtExec )

					If Val(cQtdExec) < SuperGetMv("FS_C01PA01", Nil, 20)

						cQtdExec := Soma1( cQtdExec )
						PutGlbValue( cGlbQtExec, cQtdExec )

						bErro	:= ErrorBlock( {|e| CtrlErro(e,@cError)} )	//Controle de erros de execução, retorna em cError - Chamado 000884

						BEGIN SEQUENCE		//PCCRFO - 13/02/2026 - Chamado 000592

							cError	:= ""
							If P60->P60_OPERAC $ "IBC"		//["I"]-Inclusão ["B"]-Baixa | Compensação
								nOpcao	:= 3
							ElseIf P60->P60_OPERAC $ "A"	//["A"]-Alteração ["C"]-Compensação
								nOpcao 	:= 4
							ElseIf P60->P60_OPERAC $ "EST"	//["E"]-Exclusão ["S"]-Estorno Baixa ["T"]-Estorno Compensação
								nOpcao 	:= 5
							Else
								cError 	:= "Erro: [ OPERACAO '" + P60->P60_OPERAC + "' Inválida ]"
								BREAK
							EndIf

							cChave	:= StrTran(StrTran( P60->P60_DADOS, Chr(13)),Chr(10))
							If Valtype(oJSon:FromJson(cChave)) == "C"
								cError 	:= "Formato do Json inválido"
								BREAK
							EndIf

							//Nomes dos Campos encontrados no JSon
							aCampo 	:= oJSon:GetNames()

							If ALLTRIM(cTable) <> ALLTRIM(P60->P60_TABELA)
								//Estrutura dos campos da Tabela
								cTable 	:= P60->P60_TABELA
								aTable	:= FWSX3Util():GetListFieldsStruct(cTable,.T.)
								//Compartilhamento da Tabela - PCCRFO - 29/09/2026 - Comentado no Chamado 000833
								//aDados 	:= FwSX2Util():GetSX2Data(cTable, {"X2_MODO","X2_MODOUN","X2_MODOEMP"}, .F.)
								//lX2Mod 	:= "E" $ aDados[1][2]+aDados[2][2]+aDados[3][2]
							EndIf

							If ALLTRIM(cNmArq) <> ALLTRIM(P60->P60_ARQUIV)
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

							cFunct	:= AllTrim(P60->P60_FUNCAO)
							//Gera o array para o execauto
							aDados	:= {}
							For n_B := 1 To Len(aCampo)
								If lLjPDV .And. P60->P60_TIPO == "1" .And. (aCampo[n_B] == "A1_COD" .Or. aCampo[n_B] == "A1_LOJA")
									Loop
								EndIf
								If (n_C := aScan(aTable,{|x| AllTrim(x[1]) == aCampo[n_B]})) > 0
									If aTable[n_C][2] == "C"
										aAdd(aDados, {aCampo[n_B], PadR(oJSon[aCampo[n_B]],aTable[n_C][3]), Nil})
									ElseIf aTable[n_C][2] == "D"
										aAdd(aDados, {aCampo[n_B], CTOD(oJSon[aCampo[n_B]]), Nil})
									ElseIf aTable[n_C][2] == "N"	// 000498
										aAdd(aDados, {aCampo[n_B], Val( cValToChar( oJSon[aCampo[n_B]])), Nil})
									Else
										aAdd(aDados, {aCampo[n_B], oJSon[aCampo[n_B]], Nil})
									EndIf
								ElseIf aCampo[n_B] == "FKF_NATREN"	//Chamado 001045
									aAdd(aDados, {aCampo[n_B], AllTrim(oJSon[aCampo[n_B]]), Nil})
								Else
									If aTipo[n_B] == "D"
										aAdd(aDados, {aCampo[n_B], CTOD(oJSon[aCampo[n_B]]), Nil})
									ElseIf aTipo[n_B] == "N"	// 000718
										aAdd(aDados, {aCampo[n_B], VAL(oJSon[aCampo[n_B]]), Nil})
									Else
										aAdd(aDados, {aCampo[n_B], oJSon[aCampo[n_B]], Nil})
									Endif
								EndIf
							Next
							If Empty(aDados)
								cError := "Erro: [ Tabela '"+ cTable + "', campos JSon não preenchidos ]"
							EndIf

							If Empty(cError) //.And. lX2Mod
								//Posiciona na Empresa e Filial correta através da filial de origem devido ao compartilhamento
								//_FILORI pois o processamento pode conter tabela com 3 digitos de prefixo. Ex.: CT2_FILORI/E1_FILORIG/E2_FILORIG
								If (n_B := aScan(aDados,{|x| "_FILORI" $ AllTrim(x[1])})) > 0
									If (n_C := aScan(aTabM0,{|x| x[2] = AllTrim(aDados[n_B][2])})) > 0

										/* #Virada-2510 - INICIO

										- A partir do release 12.1.2510, a variavel publica cEmpAnt nao pode ser modificada em tempo de execucao. 
										Por boas praticas, a chamada deve ser feita em uma nova thread, iniciada por funcoes como StartJob
										e alterado o ambiente atraves da funcaoo RPCSetEnv().
										
										Documentacao: https://tdn.totvs.com.br/pages/releaseview.action?pageId=974812561

										cEmpAnt := aTabM0[n_C][1]
										cFilAnt := aTabM0[n_C][2]
										cNumEmp := cEmpAnt + cFilAnt
										
										#Virada-2510 - FIM */

										//#Virada-2510 - INICIO
										INCLUI	:= nOpcao == 3
										ALTERA	:= nOpcao == 4
										If aTabM0[n_C][1] == cEmpAnt //.And. aTabM0[n_C][2] == cFilAnt
											U_fProcCarga(/*@cError*/,aTabM0[n_C][1],aTabM0[n_C][2],aRecPrc[n_A],cTable, aChave, aDados, nOpcao, cFunct, _cNaoObrigat)
										Else
											StartJob("U_fProcCarga",getenvserver(),.F.,/*@cError*/,aTabM0[n_C][1],aTabM0[n_C][2],aRecPrc[n_A],cTable, aChave, aDados, nOpcao, cFunct, _cNaoObrigat)
										EndIf
										//#Virada-2510 - FIM

									Else
										cError += "Erro: [ Filial '" + aDados[n_B][2] + "' Inválida ]"
									EndIf
								Else
									cError += "Erro: [Filial Origem não encontrada]"	//PCCRFO - 29/09/2026 - Chamado 000833
								EndIf
							EndIf

						END SEQUENCE		//PCCRFO - 13/02/2026 - Chamado 000592

						ErrorBlock( bErro )	//Restaura o controle de erros - Chamado 000884

						//Grava o erro apos o END SEQUENCE para tratar BREAK e erro de execucao - Chamado 000884
						If !Empty(cError)
							//PCCRFO - 29/09/2026 - Chamado 000833
							cQtdExec := GetGlbValue( cGlbQtExec )
							cQtdExec := Tira1( cQtdExec )
							PutGlbValue( cGlbQtExec, cQtdExec )

							RecLock("P60",.F.)
								P60->P60_STATPR	:= "4"	//Erro
								P60->P60_MSGRET	:= cError
								P60->P60_DATAPR	:= Date()
								P60->P60_HORAPR	:= Time()
							P60->(MsUnlock())
						EndIf

						Exit

					EndIf

					Sleep(1000)

				End

				FreeObj(oJSon)

			EndIf

		Next

		RpcClearEnv()

	EndIf

Return .T.


/*/{Protheus.doc} UlLot()
	(long_description)
	@type  Static Function
	@author Enzo
	@since 02/06/2025
	@version 
	@param , , 
	@return , , 
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function UlLot()

	Local cQryDados	:= ""
	Local cNum		:= ""
	Local QRYDADTMP := GetNextAlias()

	cQryDados += "SELECT MAX(P60_LOTE) LOTE "		+ CRLF
	cQryDados += "FROM "+RetSqlName("P60")+" P60 "		+ CRLF

	cQryDados := ChangeQuery(cQryDados)

	If Select((QRYDADTMP)) <> 0
		(QRYDADTMP)->(dbCloseArea())
	EndIf
	DBUseArea(.T.,"TOPCONN",TCGENQRY(,,cQryDados),(QRYDADTMP),.F.,.T.)

	DbSelectArea((QRYDADTMP))

	(QRYDADTMP)->(DbGoTop())

	iF (QRYDADTMP)->(!Eof())
		cNum := Soma1((QRYDADTMP)->LOTE)
	Else
		cNum := "000001"
	Endif


Return cNum


/*/{Protheus.doc} ExecFina330
	(long_description)
	@type  Static Function
	@author RB
	@since 01/08/2025
	@version 
	@param , , 
	@return , , 
	@example
	(examples)
/*/
Static Function ExecFina330( aDados, nOpcao, nRecP60 )
	Local cFilNF		:= 	Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "E1_FILIAL" }),2]	,TAMSX3('E1_FILIAL')[1])
	Local cPrefixoNF 	:= 	Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "E1_PREFIXO" }),2]	,TAMSX3('E1_PREFIXO')[1])
	Local cNumNF 		:= 	Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "E1_NUM" }),2]		,TAMSX3('E1_NUM')[1])
	Local cParcelaNF 	:= 	Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "E1_PARCELA" }),2]	,TAMSX3('E1_PARCELA')[1])
	Local cTipoNF		:=  Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "E1_TIPO" }),2]		,TAMSX3('E1_TIPO')[1])
	Local cPrefixoCmp 	:= 	Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "CMPPREFIXO" }),2]	,TAMSX3('E1_PREFIXO')[1])
	Local cNumCmp 		:= 	Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "CMPNUM" }),2]		,TAMSX3('E1_NUM')[1])
	Local cParcelaCmp	:= 	Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "CMPPARCELA" }),2]	,TAMSX3('E1_PARCELA')[1])
	Local cTipoCmp 		:= 	Padr( aDados[AScan(aDados,{|x| alltrim(x[1]) == "CMPTIPO" }),2]		,TAMSX3('E1_TIPO')[1])
	Local nSaldoComp	:= 	aDados[AScan(aDados,{|x| alltrim(x[1]) == "AUTVALREC" }),2]
	Local nRecno1
	Local nTaxaCM := 0.00
	Local aTxMoeda := {}

	Private cMsgRet		:= ""

	SE1->(DbSetOrder(1))//E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
	If SE1->( dbSeek(cFilNF + cPrefixoNF + cNumNF + cParcelaNF + cTipoNF))	// Busca o título RA (Principal)
		nRecnoE1 := SE1->( RECNO())
		IF nOpcao 	== 5	// Estorno da Compensação
			ESTORCMP( nRecnoE1,SE1->E1_PREFIXO + SE1->E1_NUM + SE1->E1_PARCELA + SE1->E1_TIPO + SE1->E1_LOJA, SE1->E1_FILIAL,SE1->E1_TIPO)
		Else
			If SE1->( dbSeek(cFilNF + cPrefixoCmp + cNumCmp + cParcelaCmp + cTipoCmp))	// Titulos que serão compensados
				nRecno1 := SE1->( RECNO())
				// Se ambos os títulos foram encontrados, executa a compensação
				PERGUNTE("FIN330", .F.)
				lContabiliza := (MV_PAR09 == 1) // Contabiliza On Line ?
				lDigita := (MV_PAR07 == 1) // Mostra Lanc Contab ?
				lAglutina := .F.

				SE1->(dbSetOrder(1)) //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_FORNECE+E1_LOJA
				aRecRA := { nRecnoE1 }
				aRecSE1 := { nRecno1 }
				// Data a ser considerada na compensação
				If ! MaIntBxCR(3, aRecSE1, , aRecRA, , {lContabiliza, lAglutina, lDigita, .F., .F., .F.}, , , , , nSaldoComp, , , , nTaxaCM, aTxMoeda)
					cMsgRet := "Erro na compensação: Falha na execução do MaIntBxCR - " + DToc(Date()) + " - " + Time()
				Endif
			Else	//Chamado 000884
				cMsgRet := "Erro: [ Título a compensar não encontrado: " + cFilNF + "/" + cPrefixoCmp + "/" + cNumCmp + "/" + cParcelaCmp + "/" + cTipoCmp + "]"
			Endif
		Endif
	Else	//Chamado 000884
		cMsgRet := "Erro: [ Título principal não encontrado: " + cFilNF + "/" + cPrefixoNF + "/" + cNumNF + "/" + cParcelaNF + "/" + cTipoNF + "]"
	Endif
	U_PA10002G( nRecP60, cMsgRet )	//Grava o resultado no P60 - Chamado 000939
Return cMsgRet


Static Function fMontaTela()

	Local lRet          := .F.
	Local lDimPixels    := .T.   //Dimensões dos botões em pixels

	Local aCampos       := {} //Array com campos que vão nas colunas da grid.
	Local aColunas      := {} //Colunas da Grid.
	Local oTempTable    := Nil //Objeto da tabela temporaria

	//Tamanho da Janela
	Private nJanLarg    := 700
	Private nJanAltu    := 320//320
	//Tamanho e tipo de fonte
	Private cFontNome   := 'Tahoma'
	Private oFontPadrao := TFont():New(cFontNome, , -12)
	//Obj1 - Botão SELECIONAR
	Private oBtnObj1
	Private cBtnObj1    := "Selecionar" //Label botão
	Private bBtnObj1    := {|| lRet := .T., oDlg:End(), fSelecionar() }  //Bloco de código
	//Obj2 - Botão CANCELAR
	Private oBtnObj2
	Private cBtnObj2    := "Cancelar" //Label botão
	Private bBtnObj2    := {|| lRet := .F., oDlg:End() }  //Bloco de código

	//Tamanho dos botões
	Private nBotLarg    := 0
	Private nBotAltu    := 0
	//Posição dos botões
	Private nBotLinha   := 0
	Private nBotColun   := 0
	//Janela e componentes
	Private oDlg     //Objeto da Dialog
	Private oPanGrid //Objeto da Grid
	Private oBrowse  //Objeto da tela
	Private cAliasTmp := GetNextAlias() //Alias da tabela temporária

	//Adiciona as colunas que serão criadas na temporária
	aAdd(aCampos, { 'CPARQUIV'	, 'C', 50, 0})
	aAdd(aCampos, { 'CPDATAPR'	, 'D', 08, 0})
	aAdd(aCampos, { 'CPLOTE'	, 'C', 06, 0})
	aAdd(aCampos, { 'CPRECNO'	, 'N', 18, 0})

	//Cria a tabela temporária
	oTempTable:= FWTemporaryTable():New(cAliasTmp)
	oTempTable:SetFields( aCampos )
	oTempTable:AddIndex("1", {"CPRECNO"})
	oTempTable:Create()

	//Popula a tabela temporária com régua de processamento - Chamado 000939_04
	Processa( {|| fPopula() }, "Aguarde...", "Carregando arquivos compensados...", .F. )	//Chamado 000939_04

	//Adiciona as colunas que serão exibidas no FWBrowse
	aColunas := fCriaCols()

	//Criando a janela
	DEFINE MSDIALOG oDlg TITLE "Arquivos Compensados" FROM 000, 000 TO nJanAltu,nJanLarg COLORS 0, 16777215 PIXEL

	//Dados
	oPanGrid := tPanel():New(002, 002, '', oDlg, , , , RGB(000,000,000), RGB(254,254,254), ((nJanLarg/2)-1),133/*110*/) //((nJanLarg/2)-1),((nJanAltu/2) - 1))
	oBrowse  := FWBrowse():New()
	oBrowse:SetAlias(cAliasTmp)
	oBrowse:DisableFilter()
	oBrowse:DisableReport()
	oBrowse:SetFontBrowse(oFontPadrao)
	oBrowse:SetDoubleClick( {|| lRet := .T., oDlg:End(), fSelecionar()} )
	oBrowse:SetDataTable()
	oBrowse:SetInsert(.F.)
	oBrowse:SetDelete(.F., { || .F. })
	oBrowse:lHeaderClick := .T.
	oBrowse:SetColumns(aColunas)
	oBrowse:SetOwner(oPanGrid)
	oBrowse:Activate()

	//Obj1 - Botão SELECIONAR
	nBotLarg    := 45
	nBotAltu    := 15
	nBotLinha   := 140
	nBotColun   := 305
	oBtnObj1    := TButton():New(nBotLinha, nBotColun, cBtnObj1, oDlg, bBtnObj1, nBotLarg, nBotAltu, , oFontPadrao, , lDimPixels)
	oBtnObj1:SetCSS("TButton { font: bold;     background-color: qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #0D9CBF);    color: #FFFFFF;     border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:focus {    padding:0px; outline-width:1px; outline-style:solid; outline-color: #51DAFC; outline-radius:3px; border-color:#369CB5;}TButton:hover {    color: #FFFFFF;     background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #3DAFCC, stop: 1 #1188A6);    border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:pressed {    color: #FFF;     background-color : qlineargradient(x1: 0, y1: 0, x2: 0, y2: 1,stop: 0 #1188A6, stop: 1 #3DAFCC);    border-width: 1px;     border-style: solid;     border-radius: 3px;     border-color: #369CB5; }TButton:disabled {    color: #FFFFFF;     background-color: #4CA0B5; }")

	//Obj2 - Botão CANCELAR
	nBotLarg    := 40
	nBotAltu    := 15
	nBotLinha   := 140
	nBotColun   := 260
	oBtnObj2    := TButton():New(nBotLinha, nBotColun, cBtnObj2, oDlg, bBtnObj2, nBotLarg, nBotAltu, , oFontPadrao, , lDimPixels)

	ACTIVATE MSDIALOG oDlg CENTER

Return cArq


//Popula tabela temporária com informações que vão aparecer na grid.
//Alltrim(P02->P02_FUNCAO)
//AND P60_FUNCAO = 'FINA330'
/*/{Protheus.doc} fPopula
Popula a tabela temporária com os arquivos processados que vão aparecer na grid.
@type function
@history 18/11/2026; Renato B ; Incluída régua de processamento (ProcRegua/IncProc) - executada via Processa() no fMontaTela (000939_04)
/*/
Static Function fPopula()
	Local	cAlias		:= getNextAlias()
	Local	__cRetSql
	Local	_nDiasLim	:= SuperGetMv( "PA100002A", .F., 45)
	Local cNomUsr		:=	Alltrim(UsrRetName(RetCodUsr()))
	Local _cDataLim		:= DTOS( dDatabase - _nDiasLim)
	Local nTotReg		:= 0	//Chamado 000939_04
	Local nAtual		:= 0	//Chamado 000939_04

	BeginSql Alias cAlias

		SELECT  P60_ARQUIV, MAX( P60.R_E_C_N_O_) P60RECNO
		FROM %Table:P60% P60
		WHERE
		P60.P60_FILIAL = %xFilial:P60%
		AND P60_TABELA = 'SE1'
		AND P60_DATAPR >= %Exp:_cDataLim%
		AND P60_FUNCAO = %Exp:Alltrim(P02->P02_FUNCAO)%
		AND P60_TIPO = '1'
		AND P60_USUINC = %Exp:cNomUsr%
		AND P60_STATPR = '3'
		AND P60.%NotDel%
		GROUP BY P60_ARQUIV
	EndSql
	__cRetSql	:= GetLastQuery()[2]
	DbSelectArea( cAlias)
	Count To nTotReg	//Chamado 000939_04
	ProcRegua( nTotReg )	//Chamado 000939_04
	(cAlias)->(DbGoTop())
	//Enquanto houver registros, adiciona na temporária
	While ! (cAlias)->(EoF())
		nAtual++	//Chamado 000939_04
		IncProc( "Carregando arquivo " + cValToChar( nAtual ) + " de " + cValToChar( nTotReg ) + "..." )	//Chamado 000939_04
		P60->( DbGoTo( (cAlias)->P60RECNO))
		RecLock(cAliasTmp, .T.)
			(cAliasTmp)->CPARQUIV	:= (cAlias)->P60_ARQUIV
			(cAliasTmp)->CPRECNO	:= (cAlias)->P60RECNO
			(cAliasTmp)->CPDATAPR	:= P60->P60_DATAPR
			(cAliasTmp)->CPLOTE		:= P60->P60_LOTE
		(cAliasTmp)->(MsUnlock())
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())
	(cAliasTmp)->(DbGoTop())
Return

//Cria colunas na Grid.
Static Function fCriaCols()
	Local nAtual   := 0
	Local aColunas := {}
	Local aEstrut  := {}
	Local oColumn

	//Adicionando campos que serão mostrados na tela
	//[1] - Campo da Temporaria
	//[2] - Titulo
	//[3] - Tipo
	//[4] - Tamanho
	//[5] - Decimais
	//[6] - Máscara
	aAdd(aEstrut, { 'CPARQUIV'	, 'Arquivo Origem'	, 'C', 50, 0, ''})
	aAdd(aEstrut, { 'CPDATAPR'	, 'Data Process'	, 'D', 08, 0, ''})
	aAdd(aEstrut, { 'CPLOTE'	, 'Lote'			, 'C', 06, 0, ''})

	//Percorrendo todos os campos da estrutura
	For nAtual := 1 To Len(aEstrut)
		//Cria a coluna
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasTmp + '->' + aEstrut[nAtual][1] +'}')) //Campo
		oColumn:SetTitle(aEstrut[nAtual][2])   //Título do campo
		oColumn:SetType(aEstrut[nAtual][3])    //Tipo de cadactere
		oColumn:SetSize(aEstrut[nAtual][4])    //Definição do tamanho
		oColumn:SetDecimal(aEstrut[nAtual][5]) //Decimais
		oColumn:SetPicture(aEstrut[nAtual][6]) //Máscara

		//Adiciona a coluna
		aAdd(aColunas, oColumn)
	Next
Return aColunas


Static Function fSelecionar() //Ação dos botões Duplo clique, Selecionar ou Cancelar
	P60->( DbGoTo( (cAliasTmp)->CPRECNO))
	cArq		:= AllTrim( P60->P60_PASTA)
Return


//-----------------------------------------------------------------------------
/*/{Protheus.doc} ESTORCMP
Executa o estorno de compensação para um título específico e seus vinculados,
e atualiza o status na Z13.
@author Alan Oliveira
@since 10/06/2025   
@history 31/07/2025; Wanderley M Silva; Adicionada chamada para fUpdateZ13Status.
		 18/11/2026; Renato B ; 000939-04 - Estorno ao inves do cancelamento
@type function
@param _nRecRA, Number, RECNO do título principal.
@param _cDocSe1, Character, Documento concatenado da SE1.
@param _cFilial, Character, Filial.
@param _cTipo, Character, Tipo de título.
/*/
//-----------------------------------------------------------------------------
Static Function ESTORCMP(_nRecRA,_cDocSe1,_cFilial,_cTipo)
	//--- Declaração de Variáveis ---
	Local aSE1       As Array
	Local aBaixa     As Array
	Local aParam     As Array
	Local aEstorno   As Array
	Local oMovements As Object
	Local cIdComp    As Character
	Local _aSE1COM   As Array
	Local _nX        As Number
	Local _nQtdExcl  As Number
	//--- Inicialização de Variáveis ---
	aSE1       := {}
	aParam     := {}
	oMovements := Nil
	cIdComp    := ""
	_aSE1COM   := {}
	_nX        := 0

	_aSE1COM := getDocumen(_cDocSe1,_cFilial,_cTipo)
	_nQtdExcl := Len(_aSE1COM)

	If _nQtdExcl > 0

		For _nX:=1 To _nQtdExcl
			Begin Transaction
				DbSelectArea("SE1")
				SE1->(DbGoto(_aSE1COM[_nX][1]))

				// 1. Array com o Recno do título na SE1
				aSE1 := { SE1->( Recno() ) }
				aBaixa     := {}
				aEstorno   := {}

				// 2. Array com os dados da baixa/estorno
				aAdd(aBaixa, {"AUTMOTBX"  , "NOR"             , Nil}) // Motivo da baixa original
				aAdd(aBaixa, {"AUTDTBAIXA", dDataBase         , Nil}) // Data do estorno
				aAdd(aBaixa, {"AUTDTCRED" , dDataBase         , Nil}) // Data de crédito
				aAdd(aBaixa, {"AUTHIST"   , "ESTORNO VIA ADVPL", Nil}) // Histórico do estorno

				// 3. Array de parâmetros de controle de tela/contabilização
				// [1] Mostra Lanc. Contab (.T./.F.)
				// [2] Aglutina Lanc. (.T./.F.)
				// [3] Contabiliza On-Line (.T./.F.)
				// [4] lDesconto  := aParam[04]
				// [5] lJuros     - FIN33015 = "N"
				// [6] lComisNCC  - FIN33006 = "S"
				aParam := {.F., .F., .F.,.F., .F., .T.}

				DbSelectArea("SE5")
				SE5->(DbGoto(_aSE1COM[_nX][2]))

				If FindClass('totvs.protheus.backoffice.fin.movements.Movements') .And. Len(aSE1) > 0
					oMovements  := totvs.protheus.backoffice.fin.movements.Movements():New()
					cIdComp := oMovements:getIdComp(aSE1[1], "R", SE5->E5_SEQ)
					oMovements:clear()
				EndIf

				// 4. Array de controle do Estorno (Obrigatório para nOperacao 5 ou 6)
				If !Empty(cIdComp)
					aAdd(aEstorno, {"","", cIdComp})
				Else
					aAdd(aEstorno, {SE5->E5_DOCUMEN,SE5->E5_SEQ})
				EndIf

				lRet := MaIntBxCR( 3, aSE1, aBaixa, /*aNCC_RA*/, /*aLiquidacao*/, aParam, /*bBlock*/, aEstorno, /*aSE1Dados*/, /*aNewSE1*/, /*nSaldoComp*/, /*aCpoUser*/, /*aNCC_RA_New*/, /*lConsdJuros*/)
				If lRet
					//cMsgRet retorna apenas erros para o cRetJob do fProcCarga - Chamado 000884
					//cMsgRet += "A compensação foi estornada com sucesso:"+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
				Else
					cMsgRet += "Não foi possível realizar o estorno da compensacao:"+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
					DisarmTransaction()
				EndIf

			End Transaction
		Next _nX

		aSize( aSE1, 0 )
		aSE1 := Nil
		aSize( aEstorno, 0 )
		aEstorno := Nil
	Else
		cMsgRet += "Não foi encontrado titulo para estorno da compensacao:"+_cDocSe1 + CRLF
	Endif
Return Nil

//-----------------------------------------------------------------------------
/*/{Protheus.doc} getDocumen
Busca os documentos da SE1 relacionados a um documento de compensação da SE5.
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc e variáveis.
@type function
@param _cDocSe1, Character, Documento da SE1.
@param _cFilial, Character, Filial.
@param _cTipo, Character, Tipo de título.
@return _aTit, Array, Array com RECNOs da SE1 e SE5.
/*/
//-----------------------------------------------------------------------------
static function getDocumen(_cDocSe1,_cFilial,_cTipo)
	//--- Declaração de Variáveis ---
	Local _aTit      As Array
	Local _cAlias    As Character
	//--- Inicialização de Variáveis ---
	_aTit      := {}
	_cAlias    := GetNextAlias()
	Default _cDocSe1 := ""
	Default _cTipo   := ""
	Default _cFilial := ""

	BeginSql Alias _cAlias
		SELECT DISTINCT
			SE1.R_E_C_N_O_ AS RECSE1, SE5.R_E_C_N_O_ RECSE5
		FROM
			%Table:SE5% SE5 INNER JOIN %Table:SE1% SE1
		ON
			SE1.E1_PREFIXO = SE5.E5_PREFIXO
		AND SE1.E1_NUM     = SE5.E5_NUMERO
		AND SE1.E1_PARCELA = SE5.E5_PARCELA
		AND SE1.E1_TIPO    = SE5.E5_TIPO
		AND SE1.E1_LOJA    = SE5.E5_LOJA
		AND SE1.E1_CLIENTE = SE5.E5_CLIFOR
		AND SE1.E1_FILIAL  = SE5.E5_FILIAL
		AND SE1.D_E_L_E_T_ = ' '

		WHERE
			SE5.E5_DOCUMEN IN (%EXP:_cDocSe1%)
		AND SE5.E5_TIPO <> %EXP:_cTipo%
		AND SE5.E5_FILIAL = %EXP:_cFilial%
		AND SE5.E5_MOTBX  = 'CMP'
		AND SE5.E5_TIPODOC = 'CP'
		AND SE5.E5_RECPAG = 'R'
		AND NOT REGEXP_LIKE (SE5.E5_HISTOR,'CANCEL.|ESTORNO','i')
		AND SE5.E5_SEQ NOT IN(SELECT S5.E5_SEQ FROM %Table:SE5% S5 WHERE S5.E5_FILIAL = %EXP:_cFilial% AND S5.E5_DOCUMEN IN (%EXP:_cDocSe1%)  AND S5.E5_RECPAG = 'P' AND S5.D_E_L_E_T_ = ' ' )
		AND SE5.D_E_L_E_T_ = ' '
	EndSql

	(_cAlias)->(DbGoTop())
	While (_cAlias)->(!Eof())
		aadd(_aTit,{(_cAlias)->RECSE1,(_cAlias)->RECSE5})
		(_cAlias)->(DbSkip())
	EndDo
	(_cAlias)->(DbCloseArea())
return _aTit


// Monta array previamente
//_aForeignK := ArrForkey( "SA2+E2_FILORIG+E2_FORNEC+E2_LOJA|ZE8+E2_FILORIG+E2_XTPSAP")
Static Function ArrForkey( cForeiKey )
	Local _aForKey := {}
	Local _aForeiKey := {}
	Local nX
	Local nY
	Local aTmpArr
	Local aDadTmp
	Local cTable

	_aForKey := StrTokArr( cForeiKey, "|")
	For nX := 1 to Len( _aForKey )
		aTmpArr := StrTokArr( _aForKey[nX], "+")
		cTable := aTmpArr[1]
		(cTable)->(DbSetOrder(1))	// Prepara para a busca por linha
		_aForeiKey := {}
		AAdd( _aForeiKey, cTable)
		AAdd( _aForeiKey, {})
		For nY := 2 to Len( aTmpArr )
			AAdd( _aForeiKey[2], aTmpArr[ nY])
		Next
		aDadTmp 	:= FwSX2Util():GetSX2Data(cTable, {"X2_MODO","X2_MODOUN","X2_MODOEMP"}, .F.)
		If "C" $ aDadTmp[1][2]+aDadTmp[2][2]+aDadTmp[3][2]
			AAdd( _aForeiKey, XFILIAL( cTable))
		Else
			AAdd( _aForeiKey, "")
		Endif
		_aForKey[nX] := _aForeiKey

	Next

Return _aForKey


Static Function ChkForkey( aKeyLine )
	Local cQualErr := ""
	Local nX
	Local nY
	Local cOqBuscar
	Local cTable

	For nX := 1 to Len( aKeyLine)
		cOqBuscar := ""
		cTable := aKeyLine[ nX][1]
		For nY := 1 to Len( aKeyLine[ nX][2])
			If nY == 1 .and. Len( aKeyLine[ nX][3]) > 0
				cOqBuscar += aKeyLine[ nX][3]
			Else
				cOqBuscar += aKeyLine[ nX][2][ nY]
			Endif
		Next
		If (cTable)->(!DbSeek(cOqBuscar))	// Ordem 1 como default
			cQualErr := "Erro: [ Não achou : " + cTable + "=>" + cOqBuscar + " ]" + CRLF + CRLF
		Endif
	Next

Return cQualErr


Static Function AjuForkey( _aForeignK,  _cNomCpo, _cConteudo)
	Local nX
	Local npos

	For nX := 1 to Len( _aForeignK)
		If ( npos := Ascan( _aForeignK[ nX][2], _cNomCpo)) > 0
			_aForeignK[ nX][2][npos] := _cConteudo
		Endif
	Next

Return Nil


User Function PA10002B(	cFunct		as character 		,;
	aCab		as array			,;
	aItens		as array			,;
	nOpcao 		as numeric			,;
	nRecP60		as numeric			,;
	cEmpAtu		as character		,;
	cFilAtu		as character 		,;
	cError		as character		;
	)

	Local n_B				as numeric
	Local cUserLoc			as character
	Local cSenhLoc			as character
	Local cCtrlErr			as character
	Local aError			as array
	Local bErro				as codeblock

	Local lOpenEnv			as logical
	Local lExecuta			as logical

	Local cNatRen			as character	//Chamado 001045
	Local cMsgOk			as character	//Chamado 001045
	Local lNatRen			as logical		//Chamado 001045

	Default	cError			:= ""

	//Variáveis de controle do ExecAuto
	Private lAutoErrNoFile 	:= .T.
	Private lMsHelpAuto 	:= .T.
	Private lMsErroAuto 	:= .F.

	aError			:= {}
	cError			:= ""
	cNatRen			:= ""
	cMsgOk			:= ""
	lNatRen			:= .F.

	//PCCRFO - 30/09/2026 - Chamado 000833
	If (lOpenEnv := Select("SX2") = 0)
		//RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
		cUserLoc :=	GetSrvProfString( "FS_RPCUSER"		,"" )
		cSenhLoc :=	GetSrvProfString( "FS_RPCPASSWORD"	,"" )
		lExecuta :=	RpcSetEnv( cEmpAtu	,cFilAtu	,cUserLoc	,cSenhLoc	,"FIN"	)
	Else
		lExecuta := .T.
	EndIf

	If lExecuta

		cCtrlErr := ""
		bErro	 := ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução

		BEGIN SEQUENCE

			dbSelectArea("P60")
			P60->( dbGoTo(nRecP60) )

			if cFunct == "CTBA102"
				MSExecAuto( &("{|x,y,z| "+cFunct+" (x,y,z)}"), aCab, aItens, nOpcao)
			Elseif cFunct == "FINA050"
				//Natureza de rendimento (FKF_NATREN): não é campo da SE2, sai do vetor do título - Chamado 001045
				If (n_B := aScan(aCab,{|x| AllTrim(x[1]) == "FKF_NATREN"})) > 0
					lNatRen := .T.
					cNatRen := AllTrim(aCab[n_B][2])
					aDel(aCab, n_B)
					aSize(aCab, Len(aCab) - 1)
				EndIf

				If lNatRen .And. nOpcao == 4	//Título já gravado: só a natureza de rendimento, pelo Complemento do Título
					cError := U_F0110451(aCab, cNatRen, @cMsgOk)
					lMsErroAuto := .F.	//O resultado é o do retorno: não repete no log a ajuda do FINA986
				ElseIf nOpcao == 3 .And. !Empty(cNatRen) .And. !ExistCpo("FKX", cNatRen, 1, , .F.)	//Motivo claro no log: o FINA050 só diz que o complemento falhou
					cError := "Erro: [ Natureza de rendimento não encontrada: " + cNatRen + " ]"
				Else
					If nOpcao == 3 .And. !Empty(cNatRen)	//Inclusão: segue para o FINA050 como complemento do título
						aAdd(aCab, {"AUTCMTIT", {{"FKF_NATREN", cNatRen, Nil}}, Nil})
					EndIf
					MSExecAuto( &("{|x,y,z| "+AllTrim(P60->P60_FUNCAO)+" (x,y,z)}"), aCab,, nOpcao)
					If nOpcao == 3 .And. !Empty(cNatRen) .And. !lMsErroAuto
						cError := U_F0110452(aCab, cNatRen)
					EndIf
				EndIf
			Else
				MSExecAuto( &("{|x,y| "+AllTrim(P60->P60_FUNCAO)+" (x,y)}"), aCab, nOpcao)
			Endif

			If lMsErroAuto

				aError	:= GetAutoGRLog()

				For n_B := 1 To Len(aError)
					cError += aError[n_B] + CRLF
				Next

				fErase(NomeAutoLog())

			EndIf

		END SEQUENCE

		ErrorBlock( bErro )

		If !Empty( cCtrlErr ) //Erro de Execução [Log em console]
			cError := cCtrlErr
		EndIf

		U_PA10002G( nRecP60, cError, cMsgOk )	//Grava o resultado no P60 (tambem quando executada via StartJob) - Chamado 000939

		If lOpenEnv
			RpcClearEnv()
		EndIf

	Else
		cError := "Erro: [ Não foi possivel abrir o ambiente da empresa/filial ]"
	EndIf

Return(Nil)
//--------------------------------
/*/{Protheus.doc} CtrlErro
			Controle de erro
@type       Static function
@author     Alexandre Caetano
@since      16/04/2025
@param      oErroArq, object, Objeto com o erro
@version 	12.1.2410
@project	
/*/
Static Function CtrlErro(oErroArq	,cRetErr)
	Local cLogErro      as character
	Local nI            as numeric

	Default cRetErr	:= ""

	nI        := 2
	cLogErro  := ""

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

/*/{Protheus.doc} fProcCarga

@author Gilvan Reis
@since 31/07/2025
@history #Virada-2510 - Esta funcao prepara um novo ambiente com Empresa/Filial conforme parametros e 
                        elimina a modificaç?o da variavel publica cEmpant em tempo de execucao, 
                        esta mudanca nao sera mais permitida a partir do release 2510.

						Documentaçao: https://tdn.totvs.com.br/pages/releaseview.action?pageId=974812561
@history 21/10/2026; Renato B ; ErrorBlock no processamento e retorno do ExecFina330 em cRetJob (000884)
/*/
User Function fProcCarga(cRetJob, _cEmp, _cFil, _nRec, cTable, aChave, aDados, nOpc, cFunct, _cNaoObrigat)

	Local aTabM0	 as array
	Local aCampo	 as array
	Local cChave	 as character
	Local cFilIni	 as character
	Local cGlbQtExec as character
	Local cQtdExec	 as character
	Local lLjPDV	 as logical
	Local lOpenEnv	 as logical
	Local lExecuta   as logical
	Local n_B		 as numeric
	Local n_C		 as numeric
	Local nAtuMsg	 as numeric
	Local bErro		 as codeblock
	Local lP60Grv	 as logical	//P60 ja gravado pela rotina chamada (ExecFina330/PA10002B) - Chamado 000939

	Default cRetJob := ""

	lP60Grv := .F.

	Private INCLUI			:= .F.
	Private ALTERA			:= .F.

	//PCCRFO - 29/09/2026 - Chamado 000833
	If (lOpenEnv := Select("SX2") = 0)
		//RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
		lExecuta := RPCSetEnv(_cEmp,_cFil,,,"FIN") //,"U_PA100002")
	Else
		cFilIni := cFilAnt
		If cFilAnt <> _cFil
			cFilAnt := _cFil
			cNumEmp := cEmpAnt + cFilAnt
		EndIf
		lExecuta := .T.
	EndIf

	If lExecuta

		bErro	:= ErrorBlock( {|e| CtrlErro(e,@cRetJob)} )	//Controle de erros de execução, retorna em cRetJob - Chamado 000884

		BEGIN SEQUENCE

			P60->(DbGoTo(_nRec))

			If P60->(Eof()) .Or. P60->(Deleted())
				cRetJob := "Erro: [ Dados nao encontrado ]"
				BREAK
			EndIf

			aTabM0 	:= FWLoadSM0()
			cRetJob := ""
			lLjPDV 	:= AllTrim(SuperGetMV("MV_LJCTPDV",.F.,"2")) == "1"
			nAtuMsg	:= 2000

			//Monta a Chave Primária para pesquisa na Tabela
			cChave := ""
			If !(lLjPDV .And. P60->P60_TIPO == "1" .And. cTable == "SA1")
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
						cRetJob += "Erro: [ Chave Primária '" + AllTrim(aChave[n_B]) + "' não encontrada ]" + CRLF
					EndIf
				Next
				If Empty(cRetJob) .And. Empty(cChave)
					cRetJob := "Erro: [ Chave Primária do índice(1) não encontrada ]"
				EndIf
			EndIf

			If !Empty(cRetJob)
				BREAK
			EndIf

			//INCLUI	:= nOpc == 3
			//ALTERA	:= nOpc == 4
			If P60->P60_TIPO = "1"

				If Empty(cRetJob) .And. Len(cChave) > 0
					//Verifica se o Registro existe na Tabela
					(cTable)->(DbSetOrder(1))
					lTrava := (cTable)->(!DbSeek(cChave))
					If nOpc == 3 .And. ! cFunct $ _cNaoObrigat .and. !(lTrava)	//FINA070 não inclui registro, mas nOpc é 3
						cRetJob := "Erro: [ Registro já cadastrado, não pode ser incluido ]" + CRLF
					ElseIf nOpc == 4 .And. lTrava .and. cFunct <>"CTBA102"
						cRetJob := "Erro: [ Registro não cadastrado, não pode ser alterado ]" + CRLF
					ElseIf nOpc == 5 .And. lTrava
						cRetJob := "Erro: [ Registro não cadastrado, não pode ser excluido ]" + CRLF
					EndIf
				EndIf

				If !Empty(cRetJob)
					cRetJob += "Verifique a chave : "+cChave+ CRLF
					BREAK
				EndIf

				aCampo	:= {}
				//Chave de Pesquisa para rotinas especificas
				If cFunct == "FINA040"		//Cadastro de Cliente
					aCampo	:= {"SA1","E1_CLIENTE","E1_LOJA"}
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
						BREAK
					EndIf
				EndIf

				If cFunct == "CTBA102"

					nPosCt2 := AScan(aDados,{|x| alltrim(x[1]) == "CT2_FILORI"})
					If nPosCt2 > 0
						cFilAnt := aDados[nPosCt2][2]
					EndIf
					cNumEmp := cEmpAnt + cFilAnt

					aCab    := {}
					aItens  := {}

					aAdd(aCab, {'DDATALANC'   ,aDados[AScan(aDados,{|x| alltrim(x[1]) == "CT2_DATA"    }),2] ,NIL} )
					aAdd(aCab, {'CLOTE'       ,aDados[AScan(aDados,{|x| alltrim(x[1]) == "CT2_LOTE"    }),2] ,NIL} )
					aAdd(aCab, {'CSUBLOTE'    ,aDados[AScan(aDados,{|x| alltrim(x[1]) == "CT2_SBLOTE"  }),2] ,NIL} )
					aAdd(aCab, {'CDOC'        ,aDados[AScan(aDados,{|x| alltrim(x[1]) == "CT2_DOC"     }),2] ,NIL} )
					aAdd(aCab, {'CPADRAO'     ,''  ,NIL} )
					aAdd(aCab, {'NTOTINF'     ,0   ,NIL} )
					aAdd(aCab, {'NTOTINFLOT'  ,0   ,NIL} )
					aAdd(aItens, aDados)

					StartJob(   "U_PA10002B"        ,;
						GetEnvServer()      ,;
						.F.                 ,;
						cFunct              ,;
						aCab                ,;
						aItens              ,;
						nOpc                ,;
						P60->( recno() )    ,;
						cEmpAnt             ,;
						cFilAnt              ;
						)
					lP60Grv := .T.	//A thread do PA10002B grava o P60 (referencia nao retorna entre threads) - Chamado 000939

				ElseIf cFunct == "FINA330"
					cRetJob := ExecFina330( aDados, nOpc, P60->( Recno() ) )	//Chamado 000884
					lP60Grv := .T.

				Else
					U_PA10002B(cFunct,aDados,{},nOpc,P60->(recno()),cEmpAnt,cFilAnt,@cRetJob)
					lP60Grv := .T.

				EndIf

			EndIf

		END SEQUENCE

		ErrorBlock( bErro )	//Restaura o controle de erros - Chamado 000884

		If !lP60Grv	//Erros de validacao/execucao antes da rotina gravar o P60
			U_PA10002G( _nRec, cRetJob )
		EndIf

		//Variável Global [controle de Threads]
		cGlbQtExec 	:= "nQExPA1002"
		cQtdExec 	:= GetGlbValue( cGlbQtExec )
		cQtdExec 	:= Tira1( cQtdExec )

		PutGlbValue( cGlbQtExec   ,cQtdExec )   //Controle de Execuções

		If lOpenEnv
			RpcClearEnv()
		ElseIf cFilAnt <> cFilIni
			cFilAnt := cFilIni
			cNumEmp := cEmpAnt + cFilAnt
		EndIf

	Else
		cRetJob := "Erro: [ Não foi possivel abrir o ambiente da empresa/filial ]"
	Endif

Return cRetJob

/*/{Protheus.doc} PA10002G
Grava o resultado do processamento no registro da P60
@type       User function
@author     Renato B
@since      03/11/2026
@param      nRecP60, numeric  , P60->R_E_C_N_O_
@param      cRetJob, character, Mensagem de erro (vazio = sucesso)
@param      cMsgOk , character, Mensagem de sucesso (vazio = mensagem padrão) - Chamado 001045
@history    03/11/2026; Renato B ; Criada para gravar o P60 na propria thread (ExecFina330/PA10002B/fProcCarga) (000939)
/*/
User Function PA10002G( nRecP60 as numeric, cRetJob as character, cMsgOk as character )

	Default cRetJob := ""
	Default cMsgOk  := ""

	P60->( DbGoTo( nRecP60 ) )

	If P60->( !Eof() )
		RecLock( "P60"	,.F. )
			If Empty( cRetJob )
				P60->P60_STATPR	:= "3"	//Sucesso
				P60->P60_MSGRET	:= IIf(Empty(cMsgOk), "Operação realizada com sucesso!", cMsgOk)
			Else
				P60->P60_STATPR	:= "4"	//Erro
				P60->P60_MSGRET	:= cRetJob
			EndIf
			P60->P60_DATAPR	:= Date()
			P60->P60_HORAPR	:= Time()
		P60->( MsUnlock() )
	EndIf

Return Nil
