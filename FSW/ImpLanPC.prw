#INCLUDE "TOTVS.CH"

#Define cSEPARA ";"

/*/{Protheus.doc} ImpLanPC
Rotina para Importação dos Pedidos de Compras
@author  Plinio Filho
@since   22/08/2022
@version P12.1.33
@type    Function
@return  Nil
/*/
User Function ImpLanPC()

	Local cFiles  := ""
	Local cArq    := ""

	Private oTmpTab1
	Private oTmpTab2

	cFiles := "Arquivos Excel (csv)|*.csv|"
	cFiles += "Arquivos Texto (txt)|*.txt|"

	cArq := cGetFile(cFiles,"Importação de Pedido de Compras",1,"\",.T.,GETF_LOCALHARD,.T. )

	If !File(cArq)
		If cArq <> ""
			apMsgStop("O arquivo " + cArq + " não foi enncontrado." + CRLF + CRLF + "A importação será abortada!", "ERRO")
		EndIf
		Return
	EndIf

	If apMsgYesNo("Confirma a Importação do Arquivo " + cArq + " ?", "ATENÇÃO")
		Processa({ || Importa(cArq)}, "Importando informações", "Aguarde...", .F.)
		If ValType(oTmpTab1)	==	"O"
			oTmpTab1:Delete() //Exclui a temporária
		Endif
		If ValType(oTmpTab2)	==	"O"
			oTmpTab2:Delete() //Exclui a temporária
		Endif
	EndIf

Return

/*/{Protheus.doc} Importa
Funcao para Leitura do Arquivo e Execução do MSExecAuto 
@author  Plinio Filho
@since   22/08/2022
@param   cArq
/*/
Static Function Importa(cArq)

	Local aArea  := GetArea()
	Local cFilBk := cFilAnt

	Local cLinha := ""

	Local aCampo := {}
	Local aDados := {}
	Local aTipo  := {}

	Local aStru1 := {}
	Local aStru2 := {}

	Local cArq1  := ""
	Local cArq2  := ""

	Local cInd1  := Nil
	Local cInd2  := Nil

	Local nUltRg := 0
	Local nTotRg := 0
	Local nRegLn := 1

	Local cChave := ""

	Local nOpcao := 3 // (3 - Inclusão, 4 - Alteração, 5 - Exclusão)

	Local nI     := 0

	Local aLogAuto := {}
	Local cLogTxt  := ""

	Local oFile

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    := .T.
	Private lAutoErrNoFile := .T.
	Private lMsErroAuto    := .F.

	//Abertura do arquivo de importacao
	oFile := FWFileReader():New(cArq)
	If (oFile:Open())
		While (oFile:hasLine())
			oFile:GetLine()
			nUltRg ++
		End
		oFile:Close()
	EndIf

	If nUltRg <= 1
		apMsgStop("O arquivo " + cArq + " não tem o formato válido." + CRLF + CRLF + "A importação será abortada!", "ERRO")
		Return
	EndIf

	ProcRegua(nUltRg)
	nUltRg := 0

	//Apaga os Logs da Tabela a ser importada
	U_GrvLogP04("SC7", cArq, nRegLn, cLogTxt, .T.)

	//Abertura do arquivo de importacao
	oFile := FWFileReader():New(cArq)
	If (oFile:Open())

		IncProc("Lendo Arquivo '" + cArq + "'...")

		//Leitura do Header do Arquivo
		cLinha := StrTran(StrTran(AllTrim(oFile:GetLine()),Chr(13)),Chr(10))
		If Right(cLinha,1) = cSEPARA
			cLinha := Left(cLinha, Len(cLinha) - 1)
		EndIf

		aCampo := Separa(cLinha,cSEPARA,.T.)

		dbSelectArea("SX3")
		dbSetOrder(2)

		//Retira Aspas do Header
		For nI := 1 To Len(aCampo)

			aCampo[nI] := Upper(Trim(StrTran(aCampo[nI],'"')))

			If nI = 1
				//Verifica o tipo de Operação - [I]ncluir [A]lterar [E]xcluir
				If aCampo[1] <> "OPERACAO"
					cLogTxt += "Campo Inexistente: [OPERACAO]" + CRLF
					aAdd(aTipo, "U")
				Else
					aAdd(aStru1, {"OPERACAO", "C", 1, 0})
					aAdd(aTipo, "C")
				EndIf
			ElseIf Left(aCampo[nI],3) = "C7_" //.Or. Left(aCampo[nI],3) = "C6_"
				//Verifica se o campo do Header existe na SX3
				If SX3->(dbSeek(aCampo[nI]))
					aAdd(aTipo, Trim(SX3->X3_TIPO))
					If X3_Context = "V"
						cLogTxt += "Campo [" + Trim(SX3->X3_Campo) + "] virtual - inválido" + CRLF
					EndIf
					If Left(aCampo[nI],3) = "C7_"
						aAdd(aStru1, {SX3->X3_CAMPO, SX3->X3_TIPO, SX3->X3_TAMANHO, SX3->X3_DECIMAL})
						//Else
						//	aAdd(aStru2, {SX3->X3_CAMPO, SX3->X3_TIPO, SX3->X3_TAMANHO, SX3->X3_DECIMAL})
					EndIf
				Else
					cLogTxt += "Campo Inválido: [" + aCampo[nI] + "]" + CRLF
					aAdd(aTipo, "U")
				EndIf
			Else
				cLogTxt += "Campo Inválido: [" + aCampo[nI] + "]" + CRLF
				aAdd(aTipo, "U")
			EndIf
		Next
		//Lucio
		aStru2 := aClone(aStru1)
		If cLogTxt = ""

			//Campo para adicionar o número da linha do arquivo lido
			aAdd(aStru1, {"LINHA", "N", 10, 0})
			aAdd(aTipo, "N")
			//Criação das Tabelas Temporárias
			U_CriaTabelaTemp(@oTmpTab1, "TRA", aStru1, {{"C7_FILIAL","C7_NUM"}})
			U_CriaTabelaTemp(@oTmpTab2, "TRB", aStru2, {{"C7_FILIAL","C7_NUM","C7_ITEM","C7_PRODUTO"}})

			While (oFile:hasLine())

				IncProc("Lendo Arquivo '" + cArq + "'...")

				//Leitura dos campos do Registro
				cLinha := StrTran(StrTran(AllTrim(oFile:GetLine()),Chr(13)),Chr(10))
				If Right(cLinha, 1) = cSEPARA
					cLinha := Left(cLinha, Len(cLinha) - 1)
				EndIf

				cLinha := MudaChar(cLinha, ";", Chr(149))
				aDados := Separa(cLinha, cSEPARA, .T.)

				nUltRg ++

				If Len( aCampo ) == Len( aDados )

					//Retira Aspas dos Dados
					For nI := 1 To Len(aDados)
						aDados[nI] := StrTran(aDados[nI],'"')
						If nI > 1
							aDados[nI] := PadR(aDados[nI], GetSx3Cache(aCampo[nI], "X3_TAMANHO"))
							aDados[nI] := MudaChar(aDados[nI],Chr(149),";")

							//Converte o Tipo Caracter para Numerico ou Data
							If aTipo[nI] == "N"
								aDados[nI] := Val(aDados[nI])
							ElseIf aTipo[nI] == "D"
								aDados[nI] := STOD(aDados[nI])
							EndIf

						EndIf
					Next

					If !Empty(xFilial("SC7"))
						nI := aScan(aCampo, "C7_FILIAL")
						If nI > 0
							If cFilAnt <> aDados[nI]
								cFilAnt := aDados[nI]
							EndIf
							aDados[nI] := xFilial("SC7")
						EndIf
						nI := aScan(aCampo, "C7_FILIAL")
						If nI > 0
							aDados[nI] := xFilial("SC7")
						EndIf
					EndIf

					If cLogTxt = ""

						cChave := ""

						nI := aScan(aCampo,"C7_FILIAL")
						If nI <> 0
							cChave += aDados[nI]
						EndIf
						nI := aScan(aCampo,"C7_NUM")
						If nI <> 0
							aDados[nI]	:= GetSXENum("SC7"	,"C7_NUM")
							cChave 		+= aDados[nI]
						EndIf

						//Grava os dados do Cabeçalho na Tabela Temporária
						dbSelectArea("TRA")
						If !dbSeek(cChave)
							RecLock("TRA", .T.)
							For nI := 1 To Len(aCampo)
								If nI = 1 .Or. Left(aCampo[nI],3) == "C7_"

									TRA->&(aCampo[nI]) := aDados[nI]
								EndIf
							Next
							TRA->LINHA := nUltRg + 1
							MsUnLock()
						EndIf

						//Grava os dados dos Detalhes na Tabela Temporária
						dbSelectArea("TRB")
						RecLock("TRB", .T.)
						For nI := 1 To Len(aCampo)
							If Left(aCampo[nI],3) == "C7_"
								TRB->&(aCampo[nI]) := aDados[nI]
							EndIf
						Next
						MsUnLock()

					Else

						//Grava Erro no arquivo Log
						cLogTxt := "Mensagem do erro:" + cLogTxt
						U_GrvLogP04("SC7", cArq, nUltRg + 1, cLogTxt, .F.)
						cLogTxt := ""

					EndIf

				Else

					//Grava Erro no arquivo Log
					cLogTxt := "Mensagem do erro: [ Número inválido de campos: " + cValToChar(Len(aDados)) + " ]" + CRLF + CRLF
					For nI := 1 To Len(aCampo)
						cLogTxt += Left(aCampo[nI] + Space(12), 12) + " := "
						If nI <= Len(aDados)
							cLogTxt += aDados[nI] + CRLF
						Else
							cLogTxt += "< -- Invalido" + CRLF
						EndIf
					Next
					U_GrvLogP04("SC7", cArq, nUltRg + 1, cLogTxt, .F.)

				EndIf

			End

			If cLogTxt <> ""
				TRA->(dbCloseArea())
				TRB->(dbCloseArea())
			EndIf

		EndIf

		oFile:Close()

		If cLogTxt <> ""
			apMsgStop(cLogTxt + CRLF + "A importação será abortada!", "ERRO")
			If Select("TRA") > 0
				TRA->(dbCloseArea())
				TRB->(dbCloseArea())
			EndIf
			RestArea(aArea)
			Return
		EndIf

	EndIf

	ProcRegua(nUltRg)

	//Inicia a Importacao do Arquivo
	TRA->(dbGoTop())
	Do While !TRA->(EOF())

		aCab   := {}
		aItem  := {}
		nItem  := 0

		For nI := 2 To Len(aCampo)
			//If Left(aCampo[nI],3) == "C7_"
			IF aCampo[nI] == "C7_NUM" .or. aCampo[nI] == "C7_FILIAL" .or. aCampo[nI] == "C7_EMISSAO" .or. aCampo[nI] == "C7_FORNECE" .or. aCampo[nI] == "C7_LOJA" .or. aCampo[nI] == "C7_COND" .or. aCampo[nI] == "C7_COND" .or. aCampo[nI] == "C7_CONTATO" .or. aCampo[nI] == "C7_FILENT"
				aAdd(aCab,{aCampo[nI], TRA->&(aCampo[nI]), Nil})
			EndIf
		Next

		nRegLn := TRA->LINHA

		If TRA->OPERACAO == "I"
			nOpcao := 3
		ElseIf TRA->OPERACAO == "A"
			nOpcao := 4
		ElseIf TRA->OPERACAO == "E"
			nOpcao := 5
		Else
			nOpcao := 0
		EndIf

		If nOpcao <> 0

			If !Empty(xFilial("SC7"))
				nI := aScan(aCampo, "C7_FILIAL")
				If nI > 0
					If cFilAnt <> TRA->C7_FILIAL
						cFilAnt := TRA->C7_FILIAL
					EndIf
				EndIf
			EndIf

			cChave := TRA->C7_FILIAL + TRA->C7_NUM

			dbSelectArea("TRB")
			dbSeek(cChave)
			Do While !TRB->(EOF()) .And. cChave == TRB->C7_FILIAL + TRB->C7_NUM

				IncProc("Importando Arquivo '" + cArq + "'...")

				aItens := {}

				For nI := 2 To Len(aCampo)
					If Left(aCampo[nI],3) == "C7_" .AND. aCampo[nI] <> "C7_ITEM".and. aCampo[nI] <> "C7_TIPO".AND. aCampo[nI] <> "C7_FILIAL" .and. aCampo[nI] <> "C7_NUM" .AND. aCampo[nI] <> "C7_EMISSAO" .AND. aCampo[nI] <> "C7_FORNECE" .AND. aCampo[nI] <> "C7_LOJA" .AND. aCampo[nI] <> "C7_COND" .AND. aCampo[nI] <> "C7_COND" .AND. aCampo[nI] <> "C7_CONTATO" .AND. aCampo[nI] <> "C7_FILENT"
						aAdd(aItens,{aCampo[nI], TRB->&(aCampo[nI]), Nil})
					EndIf
				Next

				aAdd(aItem, aItens)

				nItem ++

				TRB->(DbSkip())

			Enddo

			If Len(aItem) == 0
				//Grava Erro no arquivo Log
				U_GrvLogP04("SC7", cArq, nRegLn, "Problema ao Carregar os Itens", .F.)
			Else


				Begin Transaction

					lMsErroAuto := .F.

					If nOpcao = 5
						MSExecAuto({|x,y,z| MATA120(x,y,z)}, aCab, {}, nOpcao)
					Else

						MSExecAuto( {|v,x,y,z| MATA120(v,x,y,z)}, 1, aCab, aItem, nOpcao )
					EndIf

					If !lMsErroAuto
						nTotRg := nTotRg + nItem
					Else
						cLogTxt := ""
						//Mensagem de Erro do ExecAuto
						aLogAuto := GetAutoGRLog()
						For nI := 1 To Len(aLogAuto)
							cLogTxt += aLogAuto[nI] + CRLF
						Next
						//Grava Erro no arquivo Log
						U_GrvLogP04("SC7", cArq, nRegLn, cLogTxt, .F.)
					EndIf

				End Transaction

			EndIf

		Else

			U_GrvLogP04("SC7", cArq, nRegLn, "Mensagem do erro: [ OPERACAO '" + TRA->OPERACAO + "' Inválida ]", .F.)

		EndIf

		TRA->(DbSkip())

	Enddo

	TRA->(dbCloseArea())
	TRB->(dbCloseArea())

	cFilAnt := cFilBk
	RestArea(aArea)

	apMsgInfo("Registros Importados: " + cValToChar(nTotRg) + CRLF + "Registros Rejeitados: " + cValToChar(nUltRg-nTotRg) + CRLF + CRLF + "Término da Importação!", "Mensagem")

Return

/*/{Protheus.doc} MudaChar
Funcao para substituir o delimitador (;) na string encapsulada por aspas (")
@author  Plinio Filho
@since   25/06/2021
@param   cString, cOld, cNew
/*/
Static Function MudaChar(cString, cOld, cNew)
	Local lOpen := .F.
	Local cStr  := ""
	Local cPos  := ""
	Local nPos  := 0

	For nPos := 1 To Len(cString)
		cPos := SubStr(cString, nPos, 1)
		If cPos = Chr(34)
			lOpen := !lOpen
		EndIf
		If cPos = cOld .And. lOpen
			cPos := cNew
		EndIf
		cStr += cPos
	Next

Return cStr
/*/{Protheus.doc} GrvLogP04
Função para gravar o log na P04
@author  Reinaldo Dias
@since   14/01/2020
@version P12.1.25
@param   cTabela,cNomArq,mOcorrencia,lDeleta
@return  aRotina
/*/
User Function GrvLogP04(cTabela, cNomArq, nLinha, mOcorrencia, lDeleta)

	Default lDeleta := .F.

/*
	If lDeleta
		TCSqlExec("Delete From " + RetSqlName('P32') + " Where P32_USUARI = '" + AvKey(cUserName, "P32_USUARI") + "' And P32_ARQUIV = '" + AvKey(cNomArq, "P32_ARQUIV") + "'")
	Else
		dbSelectArea("P32")
		RecLock("P32",.T.)
		P32->P32_FILIAL := xFilial("P32")
		P32->P32_ALIAS  := cTabela
		P32->P32_ARQUIV := cNomArq
		P32->P32_LINHA  := nLinha
		P32->P32_DATA   := MsDate()
		P32->P32_HORA   := Time()
		P32->P32_USUARI := Left(cUserName, 15)
		P32->P32_OCORRE := mOcorrencia
		MsUnLock()
	EndIf
*/

Return(Nil)
