//Bibliotecas
#Include "Protheus.ch"
#include "topconn.ch"
#INCLUDE "TBICONN.CH"

#DEFINE CRLF Chr(10) + Chr(13)
/*
* Função.......: CA07XNF
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Função criada para importar os xmls de fornecedores com opção de pré nota ou classificar direto em Documento de Entrada
* Responsável..: R.Melo - TOTVS
* Data.........: 03/10/2024
* Histórico....: 21/10/2026; Joni; Cancelamento DealerNet: o job passa a ler o XML do evento de
*                cancelamento (procEventoNFe, tpEvento 110111), localiza a NF incluída antes pela
*                chave (F2_CHVNFE) e exclui pelo MATA920 (opção 5). O padrão marca o livro fiscal
*                (SF3/SFT) como "NF CANCELADA" com F3_DTCANC = dDataBase, que recebe a data do
*                cancelamento na SEFAZ (dhRegEvento). Monitor Z11: status '2' = NF cancelada.
*                23/10/2026; Joni; Chamado 000894: NF já importada com a mesma chave e TES diferente
*                da que a Z10 retorna hoje é reprocessada: exclui (MATA920 opção 5) e inclui de novo
*                (opção 3) na mesma transação. TES igual continua com o Erro #005.
*                28/10/2026; Joni; Chamados 000888/000894: NF já importada com cancelamento no mesmo
*                lote vai só para o fCanDoc, sem Erro #005. Reprocessamento e cancelamento não abrem
*                o período fiscal: com MV_DATAFIS fechado para a emissão, recusam com o Erro #018.
*                29/10/2026; Joni; Chamado 000894: a mesma NF de novo com a TES igual não é erro: monitor
*                com status '1' (legenda verde) e o Aviso #005; o XML vai para a pasta de importados.
*                03/11/2026; Joni; Chamado 000894 (retorno da funcional): ao atualizar a linha da nota no
*                monitor Z11, grava também cliente e loja (a linha criada pelo Erro #001, antes do cadastro
*                do cliente, não era mais atualizada). NF já existente sem a chave (F2_CHVNFE vazio) é a
*                mesma nota: Aviso #005, legenda verde, sem reprocessar. Chave diferente segue Erro #005.
*                17/11/2026; Joni; Chamado 000976: a NF incluída grava no livro fiscal (SF3) o retorno da
*                SEFAZ do protocolo do XML (F3_CODRSEF = cStat, 100 = autorizada; F3_PROTOC = nProt;
*                F3_DESCRET = xMotivo). Sem protocolo no XML, F3_CODRSEF = 100. A apuração do ICMS só
*                considera NF-e (espécie SPED) com F3_CODRSEF dentro do MV_CODRSEF.
*                17/11/2026; Joni; Chamado 000977: XML com CFOP de entrada (abaixo de 5000) é ignorado na
*                leitura: não vai para o monitor Z11 nem gera NF; o arquivo vai para a pasta IGNORADOS/
*                dentro da pasta de origem, com log em texto. O filtro do chamado 000871 usava Type() com
*                variáveis Local (oDet/nJ), que sempre dá "U": a CFOP nunca era lida e o XML seguia.
*                24/11/2026; Joni; Chamado 000999: o D2_PRCVEN recebia o valor total do item (vProd) e não o
*                preço unitário. Com quantidade 1 (veículos) dava certo; com quantidade maior (ex.: simples
*                remessa de 210 peças) o MATA920 recusava com o help A12003 "Valor total invalido"
*                (D2_PRCVEN x D2_QUANT diferente do D2_TOTAL). Agora o unitário é o total do item / quantidade.
*/
User Function CA07XNF(_aParam)
	Local aButtons		As array
	Local aSays			As array
	Local cIdEmp 		As character
	Local nOpca			:= 0
	Local ljob      	:= IsBlind()  // .T. = JOB/Schedule  .F. = interativo

	Local cDirSai		As Character
	Local cDirLid		As Character
	Local cDirErr		As Character
	Local cDirLog		As Character

	Private cIdFil 		As character
	Private cFilFco		AS Character

	If ValType(_aParam) == "A"
		cIdEmp := _aParam[1]
		cIdFil := _aParam[2]
	Else
		cIdEmp := "01"
		cIdFil := "2010044001"
	EndIF

	// Fluxo baseado em IsBlind(): confiavel e padronizado para detectar JOB/Schedule
	If ljob

		// Execucao via JOB/Schedule: prepara ambiente RPC e processa diretamente
		RpcClearEnv()
		//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

		Prepare Environment Empresa cIdEmp Filial cIdFil Modulo "FIS"

		// Carrega diretorios via parametros SX6 (unico ponto de leitura)
		cDirSai := Alltrim( GetNewPar( "MV_XDIRSAI", "DEALERNET/" ) )
		cDirLid := Alltrim( GetNewPar( "MV_XDIRLID", cDirSai + "IMPORTADOS/" ) )
		cDirErr := Alltrim( GetNewPar( "MV_XDIRERR", cDirSai + "ERRO/" ) )
		cDirLog := Alltrim( GetNewPar( "MV_XDIRLOG", cDirSai + "LOG/" ) )
		// Normaliza separadores para Linux
		cDirSai := StrTran(StrTran(cDirSai, "\\", "/"), "\", "/")
		cDirLid := StrTran(StrTran(cDirLid, "\\", "/"), "\", "/")
		cDirErr := StrTran(StrTran(cDirErr, "\\", "/"), "\", "/")
		cDirLog := StrTran(StrTran(cDirLog, "\\", "/"), "\", "/")
		If Right(cDirSai, 1) != "/"
			cDirSai += "/"
		Endif
		If Right(cDirLid, 1) != "/"
			cDirLid += "/"
		Endif
		If Right(cDirErr, 1) != "/"
			cDirErr += "/"
		Endif
		If Right(cDirLog, 1) != "/"
			cDirLog += "/"
		Endif

		cFilFco := SuperGetMV("CMP_FIL301", .F., "2010033001")

		Conout("[INFO] Inicio da Integracao XML de Saida (JOB)")
		Conout("[INFO] cDirSai=" + cDirSai)
		Conout("[INFO] cDirLid=" + cDirLid)
		Conout("[INFO] cDirErr=" + cDirErr)
		Conout("[INFO] cDirLog=" + cDirLog)
		u_CA07XNFA(cDirSai, cDirLid, cDirErr, cDirLog, ljob)
		Conout("[INFO] Fim da Integracao XML de Saida (JOB)")
		RpcClearEnv()
	Else

		// Carrega diretorios via parametros SX6 (unico ponto de leitura)
		cDirSai := Alltrim( GetNewPar( "MV_XDIRSAI", "DEALERNET/" ) )
		cDirLid := Alltrim( GetNewPar( "MV_XDIRLID", cDirSai + "IMPORTADOS/" ) )
		cDirErr := Alltrim( GetNewPar( "MV_XDIRERR", cDirSai + "ERRO/" ) )
		cDirLog := Alltrim( GetNewPar( "MV_XDIRLOG", cDirSai + "LOG/" ) )
		// Normaliza separadores para Linux
		cDirSai := StrTran(StrTran(cDirSai, "\\", "/"), "\", "/")
		cDirLid := StrTran(StrTran(cDirLid, "\\", "/"), "\", "/")
		cDirErr := StrTran(StrTran(cDirErr, "\\", "/"), "\", "/")
		cDirLog := StrTran(StrTran(cDirLog, "\\", "/"), "\", "/")
		If Right(cDirSai, 1) != "/"
			cDirSai += "/"
		Endif
		If Right(cDirLid, 1) != "/"
			cDirLid += "/"
		Endif
		If Right(cDirErr, 1) != "/"
			cDirErr += "/"
		Endif
		If Right(cDirLog, 1) != "/"
			cDirLog += "/"
		Endif

		cFilFco := SuperGetMV("CMP_FIL301", .F., "2010033001")

		// Execucao interativa: exibe tela de confirmacao antes de processar
		aButtons := {}
		aSays    := {}

		aAdd(aSays, " Este programa tem como objetivo realizar a Integracao - XML de Saida Dealernet ")
		aAdd(aSays, " ")
		aAdd(aSays, " Todos os arquivos XML da pasta origem serao processados ")
		aAdd(aSays, " Pasta Origem: " + cDirSai)
		aAdd(aSays, " ")
		aAdd(aSays, " Parametrizacao da pasta origem: SX6 - MV_XDIRSAI ")

		aAdd(aButtons, {1, .T., {|o| nOpca := 1, o:oWnd:End()}})
		aAdd(aButtons, {2, .T., {|o| o:oWnd:End()            }})

		FormBatch("Integracao - XML de Saida - Dealernet", aSays, aButtons)

		If nOpca == 1
			FWMsgRun(, {|oSay| CursorWait(), u_CA07XNFA(cDirSai, cDirLid, cDirErr, cDirLog, ljob), CursorArrow()},;
				"Carga de Dados - Etapa de leitura dos XMLs",;
				"Analisando dados")
		Endif

	Endif

Return

/*
* Função.......: CA07XNFA
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Função criada para importar os xmls de fornecedores com opção de pré nota ou classificar direto em Documento de Entrada
* Responsável..: R.Melo - TOTVS
* Data.........: 03/10/2024
*/
User Function CA07XNFA(cDirSai, cDirLid, cDirErr, cDirLog, ljob)
	Local aArea       	:= FWGetArea()
	Local aCampos   	:= {}
	Local oTmpTab1

	Private cTesSai   	:= ""
	Private nXML      	:= 0
	Private cCgcEmit	:= ""
	Private cNomeEmit	:= ""
	Private cCgcDest	:= ""
	Private cNomeDest	:= ""
	Private cNumNota	:= ""
	Private cSerie		:= ""
	Private cLogErro	:= ""
	Private cCamFull  	:= ""
	Private cCamFullU 	:= ""

	//Define o caminho full
	cCamFull  := cDirSai + "*.xml"   //Minusculo
	cCamFullU := cDirSai + "*.XML"   //Maiusculo (case sensitive em ambiente Linux/Unix)

	//Campos para criar a estrutura da temporária
	aAdd(aCampos, {"FILIAL",	"C", 010,                   0})
	aAdd(aCampos, {"TIPO",      "C", 010,                   0})
	aAdd(aCampos, {"CODIGO",    "C", TamSX3('A2_COD')[1],   0})
	aAdd(aCampos, {"LOJA",      "C", TamSX3('A2_LOJA')[1],  0})
	aAdd(aCampos, {"RAZAO",     "C", TamSX3('A2_NOME')[1],  0})
	aAdd(aCampos, {"DOCUMENTO", "C", TamSX3('F1_DOC')[1],   0})
	aAdd(aCampos, {"SERIE",     "C", TamSX3('F1_SERIE')[1], 0})
	aAdd(aCampos, {"XML",       "C", 100,                   0})
	aAdd(aCampos, {"NOMEEMIT",	"C", 40,                    0})
	aAdd(aCampos, {"CNPJEMIT",	"C", 14,                    0})
	aAdd(aCampos, {"NOMEDEST",	"C", 40,                    0})
	aAdd(aCampos, {"CNPJDEST",	"C", 14,                    0})
	//Cancelamento DealerNet: dados do evento (TIPO = 'CANCELA')
	aAdd(aCampos, {"CHVNFE",	"C", 44,                    0})
	aAdd(aCampos, {"DTEVENT",	"C", 8,                     0})
	aAdd(aCampos, {"PROTCAN",	"C", 20,                    0})

	//Cria a Temporária
	U_CriaTabelaTemp(@oTmpTab1, "TMP", aCampos, Nil)

	//Carregando os dados da temporária
	fCarrega(cDirSai, cDirLid, cDirErr, cDirLog, ljob)

	DbSelectArea("TMP")
	TMP->(DbGoTop())

	//Se tem arquivos xml para importação
	If nXML > 0
		//Função que gera os dados da nota
		fGerDoc(cDirSai, cDirLid, cDirErr, cDirLog, ljob)

		//Cancelamentos depois das notas: se a NF e o cancelamento chegarem no mesmo lote,
		//a NF já está gravada quando o cancelamento for processado
		fCanDoc(cDirSai, cDirLid, cDirErr, cDirLog, ljob)
	Else
		Conout("Não há XML(s) para importação - Atenção")
	Endif

	//Exclui a temporária
	//TMP->(DbCloseArea())
	//fErase(cArq)
	If ValType(oTmpTab1)	==	"O"
		oTmpTab1:Delete() //Exclui a temporária
	Endif

	RestArea(aArea)
Return

/*
* Função.......: fCarrega
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Função que carrega os dados dos xml na temporária  
* Responsável..: R.Melo - TOTVS
* Data.........: 03/10/2024
*/
Static Function fCarrega(cDirSai, cDirLid, cDirErr, cDirLog, ljob)
	Local nI            := 0
	Local aFiles        := {}
	Local aAux          := {}
	Local aAreas		:= {SA2->(FWGetArea()),SA1->(FWGetArea()) }
	Local cFile         := ""
	Local nHdl          := 0
	Local nTamFile      := 0
	Local cBuffer       := ""
	Local nBtLidos      := 0
	Local cAviso        := ""
	Local cErro         := ""
	Local cDocBranco    := Replicate('0', TamSX3('F1_DOC')[1])
	Local nTamSerie     := TamSX3('F1_SERIE')[1]
	Local cFilTmp		:= ""
	Local cEmissao		:= ''
	Local cNatop		:= ''
	Local _nFor			:= 0
	Local cCFOPEnt      := ""  //Chamado 000977
	Local cDirIgn       := cDirSai + "IGNORADOS/" //Chamado 000977

	Private oNfe
	Private oEmitente
	Private oIdent
	Private oDestino

	Private cTipo       := ''
	Private cCodigo     := ''
	Private cLoja       := ''

	SA2->(DbSetOrder(3)) //A2_FILIAL+A2_CGC
	SA1->(DbSetOrder(3)) //A1_FILIAL+A1_CGC

	//Identificando os arquivos e colocando no array aFile
	aFiles := Directory(cCamFull)                //Busca *.xml (minusculo)
	aAux   := Directory(cCamFullU)               //Busca *.XML (maiusculo - Linux case sensitive)

	If Len(aAux) > 0

//		aFiles := AClone(aFilesb)
//		AEval(aAux, {|x| AAdd(aFiles, x)})       //Unifica os dois arrays

		//Juntar arquivos *.xml (minusculo) com *.XML (maiusculo - Linux case sensitive)

		For _nFor:=1 to Len(aAux)
			If aScan(aFiles, {|x| AllTrim(Upper(x[1])) == aAux[_nFor][1]})<1
				aadd(aFiles,aAux[_nFor])
			End
		Next

	Endif

	If Len(aFiles) == 0
		If ljob
			Conout("Não há arquivos XML para importação - Atenção")
		Else
			MsgInfo("Caminho ou arquivos não encontrado! " + CRLF + CRLF + cCamFull)
		EndIf
	Endif

	//Percorre todos os arquivos
	For nI := 1 To Len(aFiles)

		//Zera as variaveis de log
		cCgcEmit	:= ""
		cNomeEmit	:= ""
		cCgcDest	:= ""
		cNomeDest	:= ""
		cNumNota	:= ""
		cSerie		:= ""
		cLogErro	:= ""
		lInclui		:= .F.  // Reset a cada iteracao - evita herdar valor anterior

		//Pegando o arquivo
		cFile := cDirSai + aFiles[nI][1]

		//Se for a extensão xml, abre o arquivo
		If Upper(Right(cFile, 4)) == ".XML"
			nHdl := fOpen(cFile, 0)

			//Se não foi possível abrir
			If nHdl == -1
				If !Empty(cFile)
					cLogErro := "Erro #001: O arquivo '" + cFile + "' não pode ser aberto!"
					If ljob
						Conout("[ERRO][fCarrega] " + cLogErro)
					Else
						MsgPrint(cLogErro, .T.)
					EndIf
					If !ExistDir(cDirErr)
						MakeDir(cDirErr)
					Endif
					cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(aFiles[nI][1])))
					FRename(cFile, cFileImp)
					fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
				Endif
			Else

				//Pega o conteúdo do arquivo
				nTamFile := fSeek(nHdl, 0, 2)
				fSeek(nHdl, 0, 0)
				cBuffer  := Space(nTamFile)
				nBtLidos := fRead(nHdl, @cBuffer, nTamFile)
				fClose(nHdl)

				//Transforma o XML em Objeto
				cAviso := ""
				cErro  := ""
				oNfe   := XmlParser(cBuffer, "_", @cAviso, @cErro)

				//Caso não tenha erro
				If (Empty(cErro))
					oNF      := Nil
					cTipo    := ''
					cCodigo  := ''
					cLoja    := ''

					//Cancelamento DealerNet: XML de evento (procEventoNFe) não é nota,
					//vai para a temporária como 'CANCELA' e é tratado no fCanDoc
					If XmlChildEx(oNfe, "_PROCEVENTONFE") != Nil
						fCarEvento(cFile, aFiles[nI][1], cDirErr, cDirLog, ljob)
						Loop
					Endif

					//Se tiver a tag NfeProc, pega dela
					If Type("oNFe:_NfeProc") != "U"
						If Type("oNFe:_NfeProc:_NFe") != "U"
							oNF := oNFe:_NFeProc:_NFe
						Endif
					ElseIf Type("oNFe:_Nfe") != "U"
						oNF := oNFe:_NFe
					Endif

					//Se tiver dados de NF
					If oNF != Nil
						//Chamado 000977 (substitui o filtro do 000871): XML com CFOP de entrada (abaixo de 5000)
						//não é NF de saída: é ignorado, sem monitor Z11, e vai para a pasta IGNORADOS/
						cCFOPEnt := fCfopEnt(oNF)
						If !Empty(cCFOPEnt)
							cLogErro := "Aviso #019: XML ignorado na importação de saídas: CFOP de entrada (" + cCFOPEnt + ")"
							oIdent := XmlChildEx(XmlChildEx(oNF, "_INFNFE"), "_IDE")
							If oIdent != Nil
								cNumNota := Right(cDocBranco + fTagTxt(oIdent, "_NNF"), Len(cDocBranco))
								cSerie   := PadR(fTagTxt(oIdent, "_SERIE"), nTamSerie)
							Endif
							Conout("[INFO][fCarrega] " + cLogErro + " - " + cFile)
							If !ExistDir(cDirIgn)
								MakeDir(cDirIgn)
							Endif
							cFileImp := NewNomeArq(Alltrim(cDirIgn + Alltrim(aFiles[nI][1])))
							If FRename(cFile, cFileImp) != 0
								Conout("[ERRO][fCarrega] FRename FALHOU para IGNORADOS: " + cFile)
							Endif
							fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
							Loop
						Endif
						//Fim Chamado 000977
						
						If ljob
							Conout("Transformando em objeto...")
						Else
							MsgPrint("Transformando em objeto...", .F.)
						EndIf

						//Pega as tags para definir as variáveis
						oEmitente  := oNF:_InfNfe:_Emit
						oIdent     := oNF:_InfNfe:_IDE
						oDestino   := oNF:_InfNfe:_Dest

						cCgcEmit  := Alltrim(IIf(Type("oEmitente:_CPF") == "U", oEmitente:_CNPJ:TEXT, oEmitente:_CPF:TEXT))
						cNomeEmit := SubStr(Alltrim(oEmitente:_xNome:TEXT), 1, 40)
						cCgcDest  := Alltrim(IIf(Type("oDestino:_CPF") == "U", oDestino:_CNPJ:Text, oDestino:_CPF:Text))
						cNomeDest := SubStr(Alltrim(oDestino:_xNome:TEXT), 1, 40)
						cNumNota  := Right(cDocBranco + Alltrim(oIdent:_nNF:TEXT), Len(cDocBranco))
						cSerie    := PadR(oIdent:_serie:TEXT, nTamSerie)
						cNatop    := Alltrim(oIdent:_natOp:TEXT)
						cEmissao  := SubStr(Alltrim(oIdent:_dhEmi:TEXT), 1, 4) + SubStr(Alltrim(oIdent:_dhEmi:TEXT), 6, 2) + SubStr(Alltrim(oIdent:_dhEmi:TEXT), 9, 2)

						If ljob
							Conout("Pegando atributos...")
						Else
							MsgPrint("Pegando atributos...", .F.)
						EndIf

						//Se não conseguir posicionar no cliente
						If ! SA1->(DbSeek(FWxFilial("SA1") + cCgcDest))
							cLogErro := "Erro #001: CNPJ Destino não encontrado (CNPJ=" + cCgcDest + ")"
							lInclui  := .F.
							If ljob
								Conout("[ERRO][fCarrega] " + cLogErro)
							Else
								MsgPrint(cLogErro, .T.)
							EndIf
						Else
							//Define as variáveis para inclusão no browse
							cTipo   := 'CLIENTE'
							cCodigo := SA1->A1_COD
							cLoja   := SA1->A1_LOJA
							lInclui := .T.

							//Caso o cliente esteja bloqueado
							If SA1->A1_MSBLQL == '1'
								cLogErro := "Erro #002: Destinatario bloqueado no sistema" + ;
									" (Cod=" + Alltrim(SA1->A1_COD) + "/Loja=" + Alltrim(SA1->A1_LOJA) + ;
									" / A1_MSBLQL == '1')"
								lInclui := .F.
								If ljob
									Conout("[ERRO][fCarrega] " + cLogErro)
								Else
									MsgPrint(cLogErro, .T.)
								EndIf
							Endif
						Endif

						cFilTmp := fRetFil(cCgcEmit)

						If lInclui
							//Se tiver um tipo
							If ! Empty(cTipo)
								RecLock('TMP', .T.)
								TMP->FILIAL    := cFilTmp
								TMP->TIPO      := cTipo
								TMP->CODIGO    := cCodigo
								TMP->LOJA      := cLoja
								TMP->DOCUMENTO := cNumNota
								TMP->SERIE     := cSerie
								TMP->XML       := aFiles[nI][1]
								TMP->NOMEEMIT  := cNomeEmit
								TMP->CNPJEMIT  := cCgcEmit
								TMP->NOMEDEST  := cNomeDest
								TMP->CNPJDEST  := cCgcDest
								TMP->(MsUnlock())
								nXML++
							Endif
						Else
							// -------------------------------------------------------
							// 1. Garante que o diretório de ERRO existe
							// -------------------------------------------------------
							If !ExistDir(cDirErr)
								MakeDir(cDirErr)
							Endif

							// -------------------------------------------------------
							// 2. Registra o erro na Z11 ANTES de mover o arquivo
							// -------------------------------------------------------
							fGeraZ11(cFilTmp, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
								cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)

							If ljob
								Conout("[ERRO][fCarrega] " + cLogErro)
							Else
								FWAlertWarning(cLogErro, "Erro na Importação XML")
							Endif

							// -------------------------------------------------------
							// 3. Move o arquivo para a pasta de ERRO
							// -------------------------------------------------------
							cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(aFiles[nI][1])))
							FRename(cFile, cFileImp)
							fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
						Endif

					Else
						cLogErro := "Erro #008: Arquivo XML inválido, não existem TAGs obrigatórias - " + cFile
						If ljob
							Conout("[ERRO][fCarrega] " + cLogErro)
						Else
							MsgPrint(cLogErro, .T.)
						EndIf
						If !ExistDir(cDirErr)
							MakeDir(cDirErr)
						Endif
						cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(aFiles[nI][1])))
						FRename(cFile, cFileImp)
						fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
					Endif

				Else
					cLogErro := "Erro #003: Falha ao transformar em objeto o XML - '" + cFile + "'!" + CRLF + cErro
					If ljob
						Conout("[ERRO][fCarrega] " + cLogErro)
					Else
						MsgPrint(cLogErro, .T.)
					EndIf
					If !ExistDir(cDirErr)
						MakeDir(cDirErr)
					Endif
					cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(aFiles[nI][1])))
					FRename(cFile, cFileImp)
					fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
				Endif
			Endif
		Endif
	Next

	AEval(aAreas, {|area| FWRestArea(area)})

Return

/*
* Função.......: fGerDoc
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Função que gera os dados da nota 
* Responsável..: R.Melo - TOTVS
* Data.........: 03/10/2024
*/
Static Function fGerDoc(cDirSai, cDirLid, cDirErr, cDirLog, ljob)
	Local nCont
	Local nContLote
	Local nItem        	:= 0
	Local lGera        	:= .T.
	Local cFile        	:= ''
	Local nHdl         	:= 0
	Local nTamFile     	:= 0
	Local cBuffer      	:= ''
	Local nBtLidos     	:= 0
	Local cAviso       	:= ''
	Local cErro        	:= ''
	Local cDocBranco   	:= Replicate('0', TamSX3('F1_DOC')[1])
	Local nTamSerie    	:= TamSX3('F1_SERIE')[1]
	Local lOkItem
	Local cDescProF    	:= ''
	Local nFator
	Local lMed
	Local nTotalMed
	Local nQtdeLote
	Local cLote
	Local cValidade
	Local nDescTT
	Local nValorTT
	Local nDescLote
	Local nValLote
	Local nPrcLote		:= 0
	Local nPosProd
	Local nFrete
	Local nSeguro
	Local nIcmsSubs
	Local nTotalMerc
	Local cData
	Local dData
	Local cChaveNFE
	Local cFileImp
	Local oICMS
	Local nAtuMark     	:= 0
	Local nTotalMark   	:= 0
	Local cProdXML 	   	:= ""
	Local aErroAuto 	:= {}
	Local aArea			:= {SA1->(FWGetArea()), SF2->(FWGetArea()), SB1->(FWGetArea()), SB1->(FWGetArea()) }
	Local nX			:= 0
	Local cCFOP 		:= ""
	Local cAliasSC5 	:= GetNextAlias()
	Local _cFilBkp 		:= cFilAnt
	Local cNatop		:= ''
	Local cEmissao		:= ''
	Local lAltFis		:= .F.
	Local dMVDataFis	:= SuperGetMV("MV_DATAFIS", .F., CtoD(Space(8)))
	Local cTipCli
	Local cXDealer 	   	:= ""
	//Chamado 000894: reprocessamento da NF já importada com TES diferente
	Local lReproc		:= .F.
	Local lExcOk		:= .F.
	Local nRecAnt		:= 0
	Local cTesDif		:= ""
	Local dDataFis		:= CtoD("")

	Private cCodPro
	Private aProd        	:= {}
	Private aCabec       	:= {}
	Private aItens       	:= {}
	Private lAutoErrNoFile 	:= .T.
	Private lMsHelpAuto 	:= .T.
	Private lMsErroAuto 	:= .F.
	Private aRotina      	:= {}
	Private aHeadSD1     	:= {}
	Private cCodigo
	Private cLoja
	Private cCodForn
	Private cUnidad
	Private oNfe
	Private oEmitente
	Private oIdent
	Private oDet
	Private oNFAux

	SA1->( DbSetOrder( 3 ) )  //A1_FILIAL+A1_CGC
	SF2->( DbSetOrder( 1 ) )  //F2_FILIAL+F2_DOC+F2_SERIE+F2_CLIENTE+F2_LOJA+F2_FORMUL+F2_TIPO
	VV1->( dbSetOrder( 2 ) )  //VV1_FILIAL+VV1_CHASSI
	SB1->( DbSetOrder( 1 ) )  //B1_FILIAL+B1_COD
	Z11->( DbSetOrder( 1 ) )  //Z11_FILIAL+Z11_NOTA+Z11_SERIE+Z11_CODCLI+Z11_LOJA

	//Percorre os dados da temporária
	DbSelectArea('TMP')
	TMP->(DbGoTop())
	While ! TMP->(EoF())
		aProd 		:= {}
		lMsErroAuto := .F.
		cCgcEmit	:= ""
		cNomeEmit	:= ""
		cCgcDest	:= ""
		cNomeDest	:= ""
		cNumNota	:= ""
		cSerie		:= ""
		cLogErro	:= ""
		cTesSai		:= ""  // Zera TES a cada XML para evitar reaproveitamento indevido do valor anterior

		//Cancelamento DealerNet: eventos são processados no fCanDoc
		If Alltrim(TMP->TIPO) == "CANCELA"
			TMP->(DbSkip())
			Loop
		Endif

		If cFilAnt != TMP->FILIAL
			cFilAnt := TMP->FILIAL
			FWSM0Util():setSM0PositionBycFilAnt()
		Endif

		nAtuMark++
		Conout("Analisando documento '" + TMP->DOCUMENTO + "' (" + cValToChar(nAtuMark) + " de " + cValToChar(nTotalMark) + ")...")

		nItem  := 0
		lGera  := .T.
		aCabec := {}
		aItens := {}
		lMovido := .F.  // Controla se o arquivo já foi movido
		lReproc := .F.
		lExcOk  := .F.
		nRecAnt := 0
		cTesDif := ""

		//Abrindo o arquivo
		cFile    := cDirSai + Alltrim(TMP->XML)
		nHdl     := fOpen(cFile, 0)

		// Valida se o arquivo foi aberto com sucesso antes de tentar ler
		If nHdl == -1
			cLogErro  := "Erro #009: Nao foi possivel abrir o arquivo XML para processamento - " + cFile
			// Popula variaveis da TMP pois o XML nao foi lido ainda
			cCodigo   := TMP->CODIGO
			cLoja     := TMP->LOJA
			cCgcEmit  := TMP->CNPJEMIT
			cNomeEmit := Alltrim(TMP->NOMEEMIT)
			cCgcDest  := TMP->CNPJDEST
			cNomeDest := Alltrim(TMP->NOMEDEST)
			cNumNota  := Right(cDocBranco + Alltrim(TMP->DOCUMENTO), Len(cDocBranco))
			cSerie    := PadR(Alltrim(TMP->SERIE), nTamSerie)
			// Grava no monitor Z11
			fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
				cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)
			// Move o XML para pasta de ERRO
			If !ExistDir(cDirErr)
				MakeDir(cDirErr)
			Endif
			cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(TMP->XML)))
			If FRename(cFile, cFileImp) == 0
				Conout("[INFO][fGerDoc] Erro #009 - arquivo movido para ERRO: " + cFileImp)
			Else
				Conout("[ERRO][fGerDoc] Erro #009 - FRename FALHOU: " + cFile)
			Endif
			// Grava log em arquivo
			fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
			// Exibe mensagem
			If ljob
				Conout("[ERRO][fGerDoc] " + cLogErro)
			Else
				FWAlertWarning(cLogErro, "Erro na Importacao XML")
			Endif
			TMP->(DbSkip())
			Loop
		Endif

		nTamFile := fSeek(nHdl, 0, 2)
		fSeek(nHdl, 0, 0)
		cBuffer  := Space(nTamFile)
		nBtLidos := fRead(nHdl, @cBuffer, nTamFile)
		fClose(nHdl)

		//Transformando texto em um objeto
		cAviso := ""
		cErro  := ""
		oNfe   := XmlParser(cBuffer, "_", @cAviso, @cErro)

		//Caso tenha a tag NfeProc, pega dentro dela a tag NFe
		If Type("oNFe:_NfeProc") != "U"
			oNF := oNFe:_NFeProc:_NFe
		Else
			oNF := oNFe:_NFe
		Endif

		//Pegando os atributos das tags
		oEmitente  	:= oNF:_InfNfe:_Emit
		oIdent     	:= oNF:_InfNfe:_IDE
		oDet       	:= oNF:_InfNfe:_Det
		oDet       	:= IIf(ValType(oDet) == "O", {oDet}, oDet)
		cTipo      	:= ''
		cTipCli     := ''
		cCodigo    	:= TMP->CODIGO
		cLoja      	:= TMP->LOJA
		cCgcEmit	:= TMP->CNPJEMIT
		cNomeEmit	:= Alltrim(TMP->NOMEEMIT)
		cCgcDest	:= TMP->CNPJDEST
		cNomeDest	:= Alltrim(TMP->NOMEDEST)
		cNumNota	:= Right(cDocBranco + Alltrim(TMP->DOCUMENTO), Len(cDocBranco))
		cSerie     	:= PadR(Alltrim(TMP->SERIE), nTamSerie)
		cNatop		:= Alltrim(oIdent:_natOp:TEXT)
		cEmissao	:= SubStr(Alltrim(oIdent:_dhEmi:TEXT), 1, 4) + SubStr(Alltrim(oIdent:_dhEmi:TEXT), 6, 2) + SubStr(Alltrim(oIdent:_dhEmi:TEXT), 9, 2)

		If SELECT((cAliasSC5)) > 0
			(cAliasSC5)->(DbCloseArea())
			cAliasSC5 := GetNextAlias()
		Endif

		//Se conseguir posicionar na nota
		If SF2->(DbSeek(FWxFilial("SF2") + cNumNota + PadR(Alltrim(cSerie), TamSX3("F2_SERIE")[1]) + cCodigo + cLoja)) .And. !SF2->(Deleted())
			//Chamado 000894: a mesma NF-e (mesma chave) segue para a montagem dos itens com a TES da Z10
			//de hoje; depois dos itens, TES diferente reprocessa e TES igual cai no Erro #005
			If !Empty(SF2->F2_CHVNFE) .And. Alltrim(SF2->F2_CHVNFE) == SubStr(oNF:_InfNfe:_Id:Text, 4, 44)
				//Chamado 000888: o lote traz o cancelamento desta NF; ela fica para o fCanDoc, sem Erro #005
				If fCancLote(Alltrim(SF2->F2_CHVNFE))
					If !ExistDir(cDirLid)
						MakeDir(cDirLid)
					Endif
					cFileImp := NewNomeArq(Alltrim(cDirLid + Alltrim(TMP->XML)))
					FRename(cFile, cFileImp)
					Conout("[INFO][fGerDoc] NF '" + cNumNota + "' já importada e com cancelamento no mesmo lote: segue para o fCanDoc")
					lMovido := .T.

					TMP->(DbSkip())
					Loop
				Endif
				lReproc := .T.
				nRecAnt := SF2->(Recno())
			ElseIf Empty(SF2->F2_CHVNFE)
				//Retorno de 03/11/2026: NF já existente sem a chave gravada é a mesma nota; não reprocessa
				fErro005(cFile, cDirLid, cDirLog, ljob, cEmissao, " A nota no Protheus não tem a chave da NF-e: não foi reprocessada.", .T.)
				lGera   := .F.
				lMovido := .T.

				TMP->(DbSkip())
				Loop
			Else
				//Chave diferente: é outro documento com o mesmo número
				fErro005(cFile, cDirErr, cDirLog, ljob, cEmissao, "")
				lGera   := .F.
				lMovido := .T.

				TMP->(DbSkip())
				Loop
			Endif
		Endif

		//Percorre os itens da Nota
		For nCont := 1 To Len(oDet)
			cTesSai		:= ""  // Zera TES a cada item para não herdar valor de item anterior
			cDescProF 	:= oDet[nCont]:_Prod:_xProd:Text
			cCodBarra 	:= oDet[nCont]:_Prod:_CEAN:Text
			cProdXML  	:= oDet[nCont]:_PROD:_XPROD:TEXT
			nQuant    	:= Val(oDet[nCont]:_Prod:_QCOM:Text)
			nPrcUnBrt 	:= Val(oDet[nCont]:_Prod:_VUNCOM:Text)
			nPrcTtBrt 	:= nQuant * nPrcUnBrt
			nValDesc  	:= 0
			lOkItem   	:= .F.
			cCodPro   	:= ''
			cUnidad   	:= ''
			cCFOP		:= oDet[nCont]:_PROD:_CFOP:TEXT
			cXDealer	:= oDet[nCont]:_PROD:_CPROD:TEXT
			// Identifica a tag ICMS do item (mesmo padrao PIS/COFINS)
			oICMS   := oDet[nCont]:_IMPOSTO:_ICMS
			cCSTICM := IIf(AttIsMemberOf(oICMS,"_ICMS00") ,oICMS:_ICMS00:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS10") ,oICMS:_ICMS10:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS20") ,oICMS:_ICMS20:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS30") ,oICMS:_ICMS30:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS40") ,oICMS:_ICMS40:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS41") ,oICMS:_ICMS41:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS50") ,oICMS:_ICMS50:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS51") ,oICMS:_ICMS51:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS60") ,oICMS:_ICMS60:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS70") ,oICMS:_ICMS70:_CST:TEXT,;
				IIf(AttIsMemberOf(oICMS,"_ICMS90") ,oICMS:_ICMS90:_CST:TEXT,;
				"")))))))))))
			cCSTPIS 	:= IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO:_PIS,"_PISAliq") ,oDet[nCont]:_IMPOSTO:_PIS:_PISAliq:_CST:TEXT,;
				IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO:_PIS,"_PISQtde") ,oDet[nCont]:_IMPOSTO:_PIS:_PISQtde:_CST:TEXT,;
				IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO:_PIS,"_PISNT")   ,oDet[nCont]:_IMPOSTO:_PIS:_PISNT:_CST:TEXT,;
				IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO:_PIS,"_PISOutr") ,oDet[nCont]:_IMPOSTO:_PIS:_PISOutr:_CST:TEXT,;
				""))))
			cCSTCOF   	:= IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO:_COFINS,"_COFINSAliq") ,oDet[nCont]:_IMPOSTO:_COFINS:_COFINSAliq:_CST:TEXT,;
				IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO:_COFINS,"_COFINSQtde") ,oDet[nCont]:_IMPOSTO:_COFINS:_COFINSQtde:_CST:TEXT,;
				IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO:_COFINS,"_COFINSNT")   ,oDet[nCont]:_IMPOSTO:_COFINS:_COFINSNT:_CST:TEXT,;
				IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO:_COFINS,"_COFINSOutr") ,oDet[nCont]:_IMPOSTO:_COFINS:_COFINSOutr:_CST:TEXT,;
				""))))
			cCSTIPI   	:= IIf(AttIsMemberOf(oDet[nCont]:_IMPOSTO, '_IPI'), oDet[nCont]:_IMPOSTO:_IPI:_IPITrib:_CST:TEXT, "")

			If ! Empty(cCFOP) .AND. ! Empty(cCSTICM) .AND. ! Empty(cCSTPIS) .AND. ! Empty(cCSTCOF) .AND. !Empty(cNatop)
				cTesSai := fRetTes(cCFOP, cCSTICM, cCSTPIS, cCSTCOF, cCSTIPI, cNatop)
			Endif

			// -----------------------------------------------------------
			// Erro: TES não encontrada
			// -----------------------------------------------------------
			If Empty(cTesSai)
				cLogErro := "Erro #006: Não foi possível definir a TES do produto" + ;
					" (CFOP=" + cCFOP + " / CST/ICMS=" + cCSTICM + ;
					" / CST/PIS=" + cCSTPIS + " / CST/COF=" + cCSTCOF + ;
					" / CST/IPI=" + cCSTIPI + " / NatOp=" + cNatop + ")"
				fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
					cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)
				lGera := .F.
				If ljob
					Conout("[ERRO][fGerDoc] " + cLogErro)
				Else
					FWAlertWarning(cLogErro, "Erro na Importação XML")
				EndIf
			Endif

			//Se tiver a tag VDESC, pega o valor de desconto
			If XmlChildEx(oDet[nCont]:_PROD, "_VDESC") != Nil
				nValDesc := Val(oDet[nCont]:_Prod:_VDESC:Text)
			Endif

			//Localiza produto na SB1 com origem na VV1
			cCodPro := fRetProd(cProdXML,cXDealer)

			// -----------------------------------------------------------
			// Erro: produto não encontrado
			// -----------------------------------------------------------
			If Empty(cCodPro)
				cLogErro := "Erro #006: Produto não encontrado!" + ;
					" (xProd=" + cProdXML + " / cProd=" + cXDealer + ")"
				fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
					cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)
				lGera := .F.
				If ljob
					Conout("[ERRO][fGerDoc] " + cLogErro)
				Else
					FWAlertWarning(cLogErro, "Erro na Importação XML")
				EndIf
			Endif

			// -----------------------------------------------------------
			// Erro: produto bloqueado
			// -----------------------------------------------------------
			If SB1->B1_MSBLQL == '1' .And. !Empty(cCodPro)
				cLogErro := "Erro #007: Produto '" + Alltrim(SB1->B1_COD) + ;
					"' (" + Alltrim(SB1->B1_DESC) + ") está bloqueado!"
				fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
					cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)
				lGera := .F.
				If ljob
					Conout("[ERRO][fGerDoc] " + cLogErro)
				Else
					FWAlertWarning(cLogErro, "Erro na Importação XML")
				EndIf
			Endif

			// Encerra o loop de itens imediatamente ao detectar falha
			If !lGera
				Exit
			Endif

			// Se não encontrar o item, adiciona no array
			If (aScan(aProd, {|x| x[01] == StrZero(nCont, 3)}) == 0)
				aAdd(aProd, {StrZero(nCont, 3), cCodPro})
			Endif

			//Possui a tag MED
			lMed := XmlChildEx(oDet[nCont]:_Prod, "_MED") != Nil

			If lMed
				If ValType(oDet[nCont]:_PROD:_MED) == "O"
					XmlNode2Arr(oDet[nCont]:_PROD:_MED, "_MED")
				Endif
				nTotalMed := Len(oDet[nCont]:_PROD:_MED)
			Else
				nTotalMed := 1
				nQtdeLote := nQuant
				cLote     := ""
				cValidade := ""
			Endif

			nDescTT  := 0
			nValorTT := 0

			//Percorre os lotes para o produto
			For nContLote := 1 To nTotalMed

				If lMed
					cLote     := oDet[nCont]:_Prod:_MED[nContLote]:_NLote:Text
					cValidade := oDet[nCont]:_Prod:_MED[nContLote]:_DVal:Text
					cValidade := SubStr(cValidade, 9, 2) + "/" + SubStr(cValidade, 6, 2) + "/" + SubStr(cValidade, 1, 4)
					nQtdeLote := Val(oDet[nCont]:_Prod:_MED[nContLote]:_QLote:Text)
				Endif

				If nContLote != nTotalMed
					nDescLote := Round(nValDesc / nQuant * nQtdeLote, 2)
					nValLote  := Round(nPrcTtBrt / nQuant * nQtdeLote, 2)
					nDescTT   += nDescLote
					nValorTT  += nValLote
				Else
					nDescLote := nValDesc  - nDescTT
					nValLote  := nPrcTtBrt - nValorTT
				Endif

				If nFator > 1
					nQtdeLote := nQtdeLote * SB1->B1_CONV
				Endif

				//Chamado 000999: D2_PRCVEN é o preço unitário (total do item / quantidade); o MATA920 confere
				//D2_PRCVEN x D2_QUANT contra o D2_TOTAL (help A12003, tolerância de 0,09)
				nPrcLote := IIf(nQtdeLote > 0, Round(nValLote / nQtdeLote, TamSX3("D2_PRCVEN")[2]), nValLote)

				nItem++
				aLinha   := {}
				nPosProd := aScan(aProd, {|x| x[01] == StrZero(nItem, 3)})
				If (nPosProd == 0)
					nPosProd := 1
				Endif

				cDescAux := Posicione('SB1', 1, FWxFilial('SB1') + aProd[nPosProd][02], 'B1_DESC')

				aAdd(aLinha, {"D2_FILIAL",  FWxFilial("SD2"),    Nil})
				aAdd(aLinha, {"D2_DOC",     cNumNota,            Nil})
				aAdd(aLinha, {"D2_SERIE",   PadR(Alltrim(cSerie), nTamSerie), Nil})
				aAdd(aLinha, {"D2_CLIENTE", cCodigo,             Nil})
				aAdd(aLinha, {"D2_LOJA",    cLoja,               Nil})
				aAdd(aLinha, {"D2_ITEM",    StrZero(nItem, 2),   Nil})
				aAdd(aLinha, {"D2_COD",     aProd[nPosProd][02], Nil})
				aAdd(aLinha, {"D2_QUANT",   nQtdeLote,           Nil})
				aAdd(aLinha, {"D2_PRCVEN",  nPrcLote,            Nil})
				aAdd(aLinha, {"D2_TOTAL",   nValLote,            Nil})
				aAdd(aLinha, {"D2_TES",     cTesSai,             Nil})

				aAdd(aItens, aLinha)
			Next
		Next

		// Se houve falha durante o loop de itens, move o arquivo para ERRO e grava log
		If !lGera
			If !ExistDir(cDirErr)
				MakeDir(cDirErr)
			Endif
			cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(TMP->XML)))
			FRename(cFile, cFileImp)
			fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
			TMP->(DbSkip())
			Loop
		Endif

		//Chamado 000894: NF já existente só é reprocessada se a TES de algum item mudou
		If lReproc
			cTesDif := fTesDif(nRecAnt, aItens)
			If Empty(cTesDif)
				fErro005(cFile, cDirLid, cDirLog, ljob, cEmissao, " A TES da tabela Z10 é a mesma da nota: nada a reprocessar.", .T.)
				lMovido := .T.
				TMP->(DbSkip())
				Loop
			Endif

			//Período fiscal fechado: a rotina não abre o MV_DATAFIS; recusa antes de excluir a NF
			dDataFis := fFisFech(STOD(cEmissao))
			If !Empty(dDataFis)
				cLogErro := "Erro #018: Período fiscal fechado até " + DtoC(dDataFis) + " (MV_DATAFIS) para a emissão " + ;
					DtoC(STOD(cEmissao)) + ". A NF não foi reprocessada com a TES corrigida (" + cTesDif + ") e continua como estava."

				fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
					cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)

				If ljob
					Conout("[ERRO][fGerDoc] " + cLogErro)
				Else
					FWAlertWarning(cLogErro, "Erro na Importação XML — NF " + cNumNota)
				EndIf

				If !ExistDir(cDirErr)
					MakeDir(cDirErr)
				Endif
				cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(TMP->XML)))
				FRename(cFile, cFileImp)
				fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
				lMovido := .T.

				TMP->(DbSkip())
				Loop
			Endif
			Conout("[INFO][fGerDoc] Reprocessando NF '" + cNumNota + "' - TES corrigida: " + cTesDif)
		Endif

		//Se houver itens e não houver falhas para geração
		If Len(aItens) > 0 .And. lGera
			oNFAux := Nil
			Conout("Finalizando dados do documento...")

			If Type("oNFe:_NfeProc") != "U"
				oNFAux := oNFe:_NFeProc:_NFe
			Else
				oNFAux := oNFe:_NFe
			Endif

			nFrete     	:= 0
			nSeguro    	:= Val(oNFAux:_INFNFE:_TOTAL:_ICMSTOT:_VSeg:Text)
			nIcmsSubs  	:= Val(oNFAux:_INFNFE:_TOTAL:_ICMSTOT:_VST:Text)
			nTotalMerc 	:= Val(oNFAux:_INFNFE:_TOTAL:_ICMSTOT:_VPROD:Text)
			cData      	:= Alltrim(oIdent:_dHEmi:TEXT)
			dData      	:= cToD(SubStr(cData, 9, 2) + '/' + SubStr(cData, 6, 2) + '/' + SubStr(cData, 1, 4))
			cChaveNFE  	:= SubStr(oNFAux:_INFNFE:_ID:TEXT, 4, 44)

			aAdd(aCabec, {"F2_FILIAL",  FWxFilial("SF2"), Nil})
			aAdd(aCabec, {"F2_TIPO",    "N",              Nil})
			aAdd(aCabec, {"F2_DOC",     cNumNota,         Nil})
			aAdd(aCabec, {"F2_SERIE",   PadR(Alltrim(cSerie), TamSX3("F2_SERIE")[1]), Nil})
			aAdd(aCabec, {"F2_EMISSAO", dData,            Nil})
			aAdd(aCabec, {"F2_CLIENTE", cCodigo,          Nil})
			aAdd(aCabec, {"F2_LOJA",    cLoja,            Nil})
			aAdd(aCabec, {"F2_CLIENT",  cCodigo,          Nil})
			aAdd(aCabec, {"F2_LOJENT",  cLoja,            Nil})
			aAdd(aCabec, {"F2_TIPOCLI", cTipCli,          Nil})
			aAdd(aCabec, {"F2_ESPECIE", 'SPED',           Nil})
			aAdd(aCabec, {"F2_CHVNFE",  cChaveNFE,        Nil})

			Conout("Gerando documento...")

			lMsErroAuto := .F.

			//Valida data fiscal (no reprocessamento o período já foi conferido e não é aberto)
			If !lReproc .And. dMVDataFis >= STOD(cEmissao)
				PutMV("MV_DATAFIS", (STOD(cEmissao) - 1))
				lAltFis := .T.
			Endif

			//Chamando a inclusão automática
			If lReproc
				//Chamado 000894: exclui a NF anterior e inclui de novo na mesma transação;
				//se a inclusão falhar, a exclusão é desfeita e a NF anterior continua como estava
				Begin Transaction
					lExcOk := fExcAnt(nRecAnt)
					If lExcOk
						lMsErroAuto := .F.
						MSExecAuto({|x, y, z| Mata920(x, y, z)}, aCabec, aItens, 3)
					Else
						lMsErroAuto := .T.
					Endif
					If lMsErroAuto
						DisarmTransaction()
					Endif
				End Transaction
			Else
				MSExecAuto({|x, y, z| Mata920(x, y, z)}, aCabec, aItens, 3)
			Endif

			If lAltFis
				PutMV("MV_DATAFIS", dMVDataFis)
				lAltFis := .F.
			Endif

			//Se não houve erros
			If !lMsErroAuto

				//Chamado 000976: retorno da SEFAZ no livro fiscal (F3_CODRSEF), lido pela apuração do ICMS
				fAtuSF3(cNumNota, cSerie, cCodigo, cLoja, oNFe)

				If lReproc
					cLogErro := "NF reprocessada com a TES corrigida (" + cTesDif + ")"
				Endif

				fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
					cNomeDest, cNumNota, cSerie, cLogErro, , '1', cEmissao)

				If !ExistDir(cDirLid)
					MakeDir(cDirLid)
				Endif

				cFileImp := NewNomeArq(Alltrim(cDirLid + Alltrim(TMP->XML)))
				FRename(cFile, cFileImp)
				fGravaLogArq(cDirLog, cNumNota, cSerie, IIf(lReproc, cLogErro, "Importado com sucesso"))

				lMovido := .T.

				Conout("Nota fiscal de Saída gerada com sucesso!! Série " + cSerie + " / Número NF " + cNumNota)

			Else

				// -------------------------------------------------------
				// Erro no MsExecAuto: consolida todo o log e grava na Z11
				// -------------------------------------------------------
				aErroAuto := {}
				cLogErro  := "Erro #008: Não foi possível incluir NF de saída!" + CRLF
				If lReproc
					cLogErro := IIf(lExcOk, ;
						"Erro #008: Não foi possível incluir a NF com a TES corrigida (" + cTesDif + "). A NF anterior foi mantida." + CRLF, ;
						"Erro #017: Não foi possível excluir a NF anterior para reprocessar com a TES corrigida (" + cTesDif + "). A NF anterior foi mantida." + CRLF)
				Endif

				aErroAuto := GetAutoGRLog()
				For nX := 1 To Len(aErroAuto)
					cLogErro += IIF(ValType(aErroAuto[nX]) == 'C', aErroAuto[nX], '') + CRLF
				Next nX

				// 1. Grava log completo na Z11
				fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
					cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)

				// 2. Exibe feedback
				If ljob
					Conout("[ERRO][fGerDoc] " + cLogErro)
				Else
					FWAlertWarning(cLogErro, "Erro na Importação XML — NF " + cNumNota)
				EndIf

				// 3. Move para pasta de ERRO
				If !ExistDir(cDirErr)
					MakeDir(cDirErr)
					Conout("[INFO][fGerDoc] Pasta ERRO criada: " + cDirErr)
				Endif

				cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(TMP->XML)))

				Conout("[INFO][fGerDoc] Origem  : " + cFile)
				Conout("[INFO][fGerDoc] Destino : " + cFileImp)

				If FRename(cFile, cFileImp) == 0
					Conout("[INFO][fGerDoc] FRename OK: arquivo movido para ERRO")
					lMovido := .T.
				Else
					Conout("[ERRO][fGerDoc] FRename FALHOU - verificar permissao ou caminho")
				Endif

				fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)

			Endif

			//Exclui o xml atual da temporária
			RecLock('TMP', .F.)
			DbDelete()
			TMP->(MsUnlock())
		Endif // Len(aItens) > 0 .And. lGera

		// Fallback: se o arquivo ainda não foi movido por nenhum bloco anterior
		If !lMovido
			If !ExistDir(cDirErr)
				MakeDir(cDirErr)
			Endif
			If !ExistDir(cDirLog)
				MakeDir(cDirLog)
			Endif
			If Empty(cLogErro)
				cLogErro := "Erro: processamento encerrado sem gerar NF. Verificar itens e configuracoes."
			Endif
			// Grava Z11 pois nenhum bloco anterior o fez neste fluxo
			fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
				cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)
			cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(TMP->XML)))
			If FRename(cFile, cFileImp) == 0
				Conout("[INFO][fGerDoc] Arquivo movido para ERRO (fallback): " + cFileImp)
			Else
				Conout("[ERRO][fGerDoc] FRename fallback FALHOU: " + cFile)
			Endif
			fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
		Endif

		TMP->(DbSkip())
	EndDo

	Conout("Final do Processamento" + CRLF + CRLF + ;
		"Todos arquivos disponíveis foram processados" + CRLF + ;
		"Logs gerados na tabela Z11")

	cFilAnt := _cFilBkp
	FWSM0Util():setSM0PositionBycFilAnt()

	AEval(aArea, {|area| FWRestArea(area)})

Return

/*
* Função.......: fRetTes
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Retorna a tes de acordo com a tabela do DE/PARA Z10
* Responsável..: R.Melo - TOTVS
* Data.........: 10/12/2024
*/
Static Function fRetTes(cCFOP, cCstIcm, cCstPIS, cCstCOF, cCSTIPI, cNatop)
	Local cCodTes	:= ""
	Local cQuery	:= ""
	Local cAliasZ10	:= ""

	Default cCFOP   := ""
	Default cCstIcm := ""
	Default cCstCOF := ""
	Default cCstPIS := ""
	Default cCSTIPI := ""
	Default cNatop	:= ""

	cQuery :=  " SELECT Z10_TES "
	cQuery +=  "   FROM " + RetSqlName("Z10") + " Z10"
	cQuery +=  "  WHERE Z10_FILIAL = '" + xFilial("Z10") + "' "
	cQuery +=  "    AND Z10_CFOP   = '" + Alltrim(cCFOP) + "' "
	cQuery +=  "    AND Z10_CST    = '" + Alltrim(cCstIcm) + "' "
	cQuery +=  "    AND Z10_CSTPIS = '" + Alltrim(cCstPIS) + "' "
	cQuery +=  "    AND Z10_CSTCOF = '" + Alltrim(cCstCOF) + "' "
	cQuery +=  "    AND Z10_NATOPE = '" + Alltrim(cNatop) + "' "

	If ! Empty(cCSTIPI)
		cQuery += "    AND Z10_CSTIPI = '" + Alltrim(cCSTIPI) + "' "
	Endif

	cQuery += "    AND D_E_L_E_T_ = ' ' "

	cAliasZ10 := MPSysOpenQuery(cQuery)

	If (cAliasZ10)->(!EOF())
		cCodTes := (cAliasZ10)->Z10_TES
	Endif

	(cAliasZ10)->(DbCloseArea())

Return cCodTes

/*
* Função.......: fRetCST
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Retorna a CST de acordo com a tabela do DE/PARA Z10
* Responsável..: R.Melo - TOTVS
* Data.........: 10/12/2024
*/
Static Function fRetCST(cCFOP)
	Local aAreaZ10 := Z10->(FWGetArea())
	Local cCSTRet  := ""

	Z10->(DbSetOrder(1)) //Z10_FILIAL+Z10_CFOP+Z10_CST

	If Z10->(MsSeek(FWxFilial('Z10') + AvKey(cCFOP, 'Z10_CFOP')))
		cCSTRet := Z10->Z10_CST
	Endif

	FWRestArea(aAreaZ10)
Return cCSTRet

/*
* Função.......: fRetProd
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Localiza o produto na SB1 a partir do xProd do XML (via VV1 - Chassi)
* Responsável..: R.Melo - TOTVS
* Data.........: 10/12/2024
*/
Static Function fRetProd(xProdXML,cXDealer)
	Local cCodProd := ""
	Local cChassi  := ""

	Default xProdXML := ""
	Default cXDealer := ""

	xProdXML := Upper(xProdXML)
	cChassi  := fExtChassi(xProdXML)

	If !Empty(cChassi) .And. VV1->(dbSeek(FWxFilial("VV1") + cChassi))
		cCodProd := Alltrim(VV1->VV1_MODVEI) + Alltrim(VV1->VV1_SEGMOD)

		If cIdFil==cFilFco  //FILIAL FCO DA ROCHA "2010033001"
			cCodProd:="R-"+cCodProd
		End
		SB1->(Dbsetorder(1))
		If !SB1->(dbSeek(FWxFilial("SB1") + cCodProd)) //.Or. AllTrim(cCodProd) <> AllTrim(SB1->B1_COD)
			SB1->( DbOrderNickName("XMLNFS") )  //B1_FILIAL+B1_XDEALER // 			
			If !SB1->(dbSeek(FWxFilial("SB1") + cXDealer))
				cCodProd := ""
			Else
				cCodProd := SB1->B1_COD

				If cIdFil==cFilFco .And. Left(SB1->B1_COD,2)<>"R-"  //FILIAL FCO DA ROCHA "2010033001"
					cCodProd:="R-"+cCodProd
					SB1->( DbSetOrder( 1 ) )  //B1_FILIAL+B1_COD
					If !SB1->(dbSeek(FWxFilial("SB1") + cCodProd)) //.Or. AllTrim(cCodProd) <> AllTrim(SB1->B1_COD)
						cCodProd := ""
					End
				End

			Endif
			SB1->( DbSetOrder( 1 ) )  //B1_FILIAL+B1_COD
		Endif
	Else
		SB1->( DbOrderNickName("XMLNFS") )  //B1_FILIAL+B1_XDEALER
		If SB1->(dbSeek(FWxFilial("SB1") + cXDealer))
			cCodProd := SB1->B1_COD

			If cIdFil==cFilFco .And. Left(SB1->B1_COD,2)<>"R-"  //FILIAL FCO DA ROCHA "2010033001"
				cCodProd:="R-"+cCodProd
				SB1->( DbSetOrder( 1 ) )  //B1_FILIAL+B1_COD
				If !SB1->(dbSeek(FWxFilial("SB1") + cCodProd)) .Or. AllTrim(cCodProd) <> AllTrim(SB1->B1_COD)
					cCodProd := ""
				End
			End

		Endif
		SB1->( DbSetOrder( 1 ) )  //B1_FILIAL+B1_COD
	Endif

Return cCodProd

/*
* Funcao.......: fExtChassi
* Parametros...: cTexto, character, descricao do item (xProd)
* Retorno......: character, token alfanumerico apos CHASSI:
* Objetivo.....: Le o VIN logo depois de CHASSI:, pulando espaco, hifen e barra
*/
Static Function fExtChassi(cTexto)
	Local cChassi := ""
	Local nPos    := 0
	Local nIni    := 0
	Local nFim    := 0
	Local cChar   := ""

	Default cTexto := ""

	cTexto := Upper(AllTrim(cTexto))
	nPos   := RAT("CHASSI:", cTexto)

	If nPos > 0
		nIni := nPos + Len("CHASSI:")

		While nIni <= Len(cTexto)
			cChar := SubStr(cTexto, nIni, 1)
			If fChrVin(cChar)
				Exit
			EndIf
			nIni++
		EndDo

		nFim := nIni
		While nFim <= Len(cTexto)
			cChar := SubStr(cTexto, nFim, 1)
			If !fChrVin(cChar)
				Exit
			EndIf
			nFim++
		EndDo

		If nFim > nIni
			cChassi := SubStr(cTexto, nIni, nFim - nIni)
		EndIf
	EndIf

Return cChassi

/*
* Funcao.......: fChrVin
* Parametros...: cChar, character, um caractere
* Retorno......: logical, .T. se for digito ou letra A-Z
*/
Static Function fChrVin(cChar)
	Local lRet := .F.

	Default cChar := ""

	lRet := (cChar >= "0" .And. cChar <= "9") .Or. (cChar >= "A" .And. cChar <= "Z")

Return lRet

/*
* Função.......: msgPrint
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Printa mensagem no console.log    
* Responsável..: R.Melo - TOTVS
* Data.........: 03/10/2024
*/
Static Function msgPrint(cMsg As character, lTela As logical)
	Default cMsg  := ""
	Default lTela := .T.

	If IsBlind()
		ConOut("[JOB][CA07XNF][" + Dtoc(Date()) + "-" + Time() + "][" + cMsg + "]")
	Else
		If lTela
			FWAlertWarning(cMsg)
		Endif
	Endif

Return(Nil)

/*/{Protheus.doc} fErro005
Erro #005 (NF já importada): grava o monitor, avisa, move o XML para a pasta de erro e grava o log.
É o mesmo tratamento que ficava no fGerDoc, agora chamado de dois pontos (Chamado 000894).
Com lAviso (mesma NF de novo, TES igual): Aviso #005, monitor com status '1' (verde) e o XML na
pasta de importados (29/10/2026).
@type    Static function
@author  Joni
@since   23/10/2026
@version 12.1.2410
@param   cFile,    character, caminho completo do XML na pasta de entrada
@param   cDirDes,  character, pasta para onde o XML vai (erro; importados quando lAviso)
@param   cDirLog,  character, pasta de log
@param   ljob,     logical,   .T. quando roda em JOB
@param   cEmissao, character, emissão da NF (AAAAMMDD)
@param   cComplem, character, texto acrescentado ao fim da mensagem
@param   lAviso,   logical,   .T. = aviso (status '1', verde) em vez de erro (status '9')
/*/
Static Function fErro005(cFile, cDirDes, cDirLog, ljob, cEmissao, cComplem, lAviso)
	Local cFileImp := ""

	Default lAviso := .F.

	cLogErro := IIf(lAviso, "Aviso #005", "Erro #005") + ": Nota '" + cNumNota + "' com a Série '" + cSerie + ;
		"' já foi importada para o Cliente " + cCodigo + "/" + cLoja + "!" + cComplem

	fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
		cNomeDest, cNumNota, cSerie, cLogErro, , IIf(lAviso, '1', '9'), cEmissao)

	If ljob
		Conout(IIf(lAviso, "[INFO][fGerDoc] ", "[ERRO][fGerDoc] ") + cLogErro)
	Else
		MsgPrint(cLogErro, .T.)
	EndIf

	If !ExistDir(cDirDes)
		MakeDir(cDirDes)
	Endif

	cFileImp := NewNomeArq(Alltrim(cDirDes + Alltrim(TMP->XML)))
	FRename(cFile, cFileImp)
	fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)

Return

/*/{Protheus.doc} fTesDif
Compara a TES de cada item montado a partir do XML (TES da Z10 de hoje) com a TES gravada
na NF já existente (SD2), item a item (Chamado 000894).
@type    Static function
@author  Joni
@since   23/10/2026
@version 12.1.2410
@param   nRecAnt, numeric, RECNO da SF2 da NF já existente
@param   aItens,  array,   itens do MATA920 montados no fGerDoc
@return  character, diferenças ("item 01: 501 -> 54D"); vazio quando a TES é a mesma
/*/
Static Function fTesDif(nRecAnt, aItens)
	Local aAreaSF2 := SF2->(FWGetArea())
	Local aAnt     := {}
	Local cQuery   := ""
	Local cAlsQry  := ""
	Local cDif     := ""
	Local cItem    := ""
	Local cTesNova := ""
	Local nPos     := 0
	Local nI       := 0

	SF2->(DbGoto(nRecAnt))

	cQuery := " SELECT D2_ITEM, D2_TES FROM " + RetSqlName("SD2")
	cQuery += " WHERE D2_FILIAL  = '" + SF2->F2_FILIAL  + "' "
	cQuery += "   AND D2_DOC     = '" + SF2->F2_DOC     + "' "
	cQuery += "   AND D2_SERIE   = '" + SF2->F2_SERIE   + "' "
	cQuery += "   AND D2_CLIENTE = '" + SF2->F2_CLIENTE + "' "
	cQuery += "   AND D2_LOJA    = '" + SF2->F2_LOJA    + "' "
	cQuery += "   AND D_E_L_E_T_ = ' ' "
	cAlsQry := MPSysOpenQuery(cQuery)
	While !(cAlsQry)->(EoF())
		aAdd(aAnt, {Alltrim((cAlsQry)->D2_ITEM), Alltrim((cAlsQry)->D2_TES)})
		(cAlsQry)->(DbSkip())
	EndDo
	(cAlsQry)->(DbCloseArea())

	For nI := 1 To Len(aItens)
		cItem    := Alltrim(aItens[nI][aScan(aItens[nI], {|x| x[1] == "D2_ITEM"})][2])
		cTesNova := Alltrim(aItens[nI][aScan(aItens[nI], {|x| x[1] == "D2_TES"})][2])
		nPos     := aScan(aAnt, {|x| x[1] == cItem})
		If nPos == 0
			cDif += IIf(Empty(cDif), "", "; ") + "item " + cItem + ": novo, TES " + cTesNova
		ElseIf !(aAnt[nPos][2] == cTesNova)
			cDif += IIf(Empty(cDif), "", "; ") + "item " + cItem + ": " + aAnt[nPos][2] + " -> " + cTesNova
		Endif
	Next nI

	FWRestArea(aAreaSF2)

Return cDif

/*/{Protheus.doc} fExcAnt
Exclui pelo MATA920 (opção 5) a NF já existente que vai ser reprocessada com a TES corrigida
(Chamado 000894). Roda dentro da transação do fGerDoc, junto com a inclusão nova.
@type    Static function
@author  Joni
@since   23/10/2026
@version 12.1.2410
@param   nRecAnt, numeric, RECNO da SF2 da NF já existente
@return  logical, .T. quando a NF foi excluída
/*/
Static Function fExcAnt(nRecAnt)
	Local aCabExc := {}
	Local aIteExc := {}

	SF2->(DbGoto(nRecAnt))
	aAdd(aCabExc, {"F2_FILIAL",  SF2->F2_FILIAL,  Nil})
	aAdd(aCabExc, {"F2_DOC",     SF2->F2_DOC,     Nil})
	aAdd(aCabExc, {"F2_SERIE",   SF2->F2_SERIE,   Nil})
	aAdd(aCabExc, {"F2_CLIENTE", SF2->F2_CLIENTE, Nil})
	aAdd(aCabExc, {"F2_LOJA",    SF2->F2_LOJA,    Nil})
	aAdd(aCabExc, {"F2_FORMUL",  SF2->F2_FORMUL,  Nil})
	aAdd(aCabExc, {"F2_TIPO",    SF2->F2_TIPO,    Nil})
	aAdd(aCabExc, {"F2_ESPECIE", SF2->F2_ESPECIE, Nil})

	lMsErroAuto := .F.
	MSExecAuto({|x, y, z| Mata920(x, y, z)}, aCabExc, aIteExc, 5)

	//lMsErroAuto = .F. não garante a exclusão: confere se a SF2 foi mesmo apagada
	SF2->(DbGoto(nRecAnt))
	If !lMsErroAuto .And. !SF2->(Deleted())
		lMsErroAuto := .T.
		AutoGrLog("MATA920 voltou sem erro, mas a NF continua ativa na SF2 (RECNO " + cValToChar(nRecAnt) + ")")
	Endif

Return !lMsErroAuto

/*/{Protheus.doc} fCancLote
Verifica se o lote em processamento traz o evento de cancelamento da NF-e (Chamado 000888)
@type    Static function
@author  Joni
@since   28/10/2026
@version 12.1.2410
@param   cChave, character, chave da NF-e
@return  logical, .T. quando há registro TIPO 'CANCELA' com a mesma chave na temporária
/*/
Static Function fCancLote(cChave)
	Local nRecTmp := TMP->(Recno())
	Local lAchou  := .F.

	TMP->(DbGoTop())
	While !TMP->(EoF()) .And. !lAchou
		lAchou := Alltrim(TMP->TIPO) == "CANCELA" .And. Alltrim(TMP->CHVNFE) == cChave
		TMP->(DbSkip())
	EndDo
	TMP->(DbGoto(nRecTmp))

Return lAchou

/*/{Protheus.doc} fFisFech
Período fiscal da filial corrente (cFilAnt) fechado para a data (Chamados 000888/000894).
A rotina não abre o período: quem chama recusa a operação com o Erro #018.
@type    Static function
@author  Joni
@since   28/10/2026
@version 12.1.2410
@param   dEmissao, date, emissão da NF
@return  date, MV_DATAFIS quando o período está fechado para a data; vazio quando está aberto
/*/
Static Function fFisFech(dEmissao)
	//GetMV e não SuperGetMV: lê na filial já posicionada, sem cache
	Local dDataFis := GetMV("MV_DATAFIS")

Return IIf(!Empty(dDataFis) .And. dDataFis >= dEmissao, dDataFis, CtoD(""))

/*/{Protheus.doc} fGeraZ11
Gera um registro de log na tabela Z11
@author Robson Melo
@since  13/12/2024
@param cFilRefL,   character, filial de referência
@param cCgcEmit,   character, CNPJ do emitente
@param cNomeEmit,  character, nome do emitente
@param cCgcDest,   character, CNPJ do destinatário
@param cCodigo,    character, código do cliente
@param cLoja,      character, loja do cliente
@param cNomeDest,  character, nome do destinatário
@param cNumNota,   character, número da nota
@param cSerie,     character, série da nota
@param cLogErro,   character, log de erro
@param cNumPed,    character, número do pedido
@param cStatus,    character, status (1=Sucesso / 9=Erro)
@param cEmissao,   character, data de emissão (AAAAMMDD)
/*/
Static Function fGeraZ11(cFilRefL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
		cNomeDest, cNumNota, cSerie, cLogErro, cNumPed, cStatus, cEmissao)

	Local aAreaZ11 := Z11->(FWGetArea())
	Local cQuery   := ""
	Local cAlsZ11  := ""

	Default cNumPed := ""

	// Nao grava registro sem numero de nota
	If Empty(cNumNota)
		FWRestArea(aAreaZ11)
		Return
	Endif

	// Busca por FILIAL+NOTA+SERIE+CGCDEST para cobrir casos onde cCodigo/cLoja ainda estao vazios
	// Usa R_E_C_N_O_ (campo fisico do Protheus) em vez de RECNO() - compativel com Oracle
	cQuery  := " SELECT R_E_C_N_O_ AS REC FROM " + RetSqlName("Z11") + " Z11 "
	cQuery  += " WHERE Z11_FILIAL = '" + AvKey(cFilRefL, 'Z11_FILIAL') + "' "
	cQuery  += "   AND Z11_NOTA   = '" + AvKey(cNumNota, 'Z11_NOTA')   + "' "
	cQuery  += "   AND Z11_SERIE  = '" + AvKey(cSerie,   'Z11_SERIE')  + "' "
	cQuery  += "   AND Z11_CGCDES = '" + AvKey(cCgcDest, 'Z11_CGCDES') + "' "
	cQuery  += "   AND D_E_L_E_T_ <> '*' "
	cAlsZ11 := MPSysOpenQuery(cQuery)

	If !(cAlsZ11)->(EOF())
		//Atualiza a linha achada pela consulta. A busca pelo cliente não achava a linha gravada
		//antes do cadastro do cliente (Erro #001), que ficava sem cliente e com o status antigo
		Z11->(DbGoto((cAlsZ11)->REC))
		(cAlsZ11)->(DbCloseArea())
		RecLock('Z11', .F.)
		If !Empty(cCodigo)
			Z11->Z11_CODCLI := cCodigo
			Z11->Z11_LOJA   := cLoja
		Endif
		Z11->Z11_ERRO   := cLogErro
		Z11->Z11_NUMPED := cNumPed
		Z11->Z11_STATUS := cStatus
	Else
		(cAlsZ11)->(DbCloseArea())
		RecLock('Z11', .T.)
		Z11->Z11_FILIAL := cFilRefL
		Z11->Z11_CGCEMI := cCgcEmit
		Z11->Z11_NOMEEM := cNomeEmit
		Z11->Z11_CGCDES := cCgcDest
		Z11->Z11_CODCLI := cCodigo
		Z11->Z11_LOJA   := cLoja
		Z11->Z11_NOMEDE := cNomeDest
		Z11->Z11_NOTA   := cNumNota
		Z11->Z11_SERIE  := cSerie
		Z11->Z11_ERRO   := cLogErro
		Z11->Z11_NUMPED := cNumPed
		Z11->Z11_STATUS := cStatus   // 1 = Sucesso, 9 = Erro
		Z11->Z11_EMISSA := Stod(cEmissao)
	Endif

	Z11->(MsUnLock())

	FWRestArea(aAreaZ11)

Return

/*/{Protheus.doc} fRetFil
Verifica a filial a partir do CNPJ do emitente
@author Robson Melo
@since  15/10/2024
@version 1.0
@type function
/*/
Static Function fRetFil(cCnpj)
	Local cFilRet := ""
	Local aSm0    := FWLoadSM0()
	Local nPos    := 0

	nPos := Ascan(aSM0, {|x| Alltrim(x[18]) == Alltrim(cCnpj)})
	If nPos > 0
		cFilRet := aSm0[nPos][02]
	Endif

Return cFilRet

/*/{Protheus.doc} NewNomeArq
Gera nome único para o arquivo destino, incrementando sufixo sequencial caso já exista
@author  Alexandre Caetano
@since   02/12/2025
@version 12.1.2410
@type    Static function
/*/
Static Function NewNomeArq(cFileImp As character)
	Local cNomeAux As character
	Local nSeqAux  As numeric

	Default cFileImp := ""

	nSeqAux  := 0
	cNomeAux := SubStr(cFileImp, 1, (Len(cFileImp) - 4))

	Do While File(cFileImp)
		nSeqAux  ++
		cFileImp := cNomeAux + "_" + cValToChar(nSeqAux) + ".XML"
	Enddo

Return(cFileImp)

/*/{Protheus.doc} fGravaLogArq
Grava arquivo de log em disco na pasta informada
@author  Robson Melo
@since   08/05/2026
@version 12.1.2410
@type    Static function
/*/
Static Function fGravaLogArq(cDirLog, cNota, cSerie, cLog)
	Local cArqLog   := ""
	Local cConteudo := ""
	Local nHdl      := -1
	Local cBaseLog  := ""
	Local nSeqLog   := 0

	Default cDirLog := ""
	Default cNota   := ""
	Default cSerie  := ""
	Default cLog    := ""

	// Aborta se diretorio nao informado
	If Empty(Alltrim(cDirLog))
		Conout("[AVISO][fGravaLogArq] Diretorio nao informado - log nao gerado para nota " + Alltrim(cNota))
		Return
	Endif

	// Garante barra no final do diretorio (Linux/Windows)
	cDirLog := StrTran(cDirLog, "\\", "/")
	cDirLog := StrTran(cDirLog, "\",  "/")
	If Right(cDirLog, 1) != "/"
		cDirLog += "/"
	Endif

	// Cria o diretorio se nao existir
	If !ExistDir(cDirLog)
		MakeDir(cDirLog)
	Endif

	// Nome do arquivo: LOG_NF_<nota>_<serie>_<datahora>.TXT
	cArqLog  := cDirLog + "LOG_NF_" + Alltrim(cNota) + "_" + Alltrim(cSerie) + ;
		"_" + StrTran(DtoC(Date()), "/", "") + "_" + StrTran(Time(), ":", "") + ".TXT"

	// Mesma nota no mesmo segundo (ex.: NF e cancelamento no mesmo lote): não sobrescreve o log anterior
	cBaseLog := SubStr(cArqLog, 1, Len(cArqLog) - 4)
	Do While File(cArqLog)
		nSeqLog++
		cArqLog := cBaseLog + "_" + cValToChar(nSeqLog) + ".TXT"
	Enddo

	cConteudo := "Data/Hora : " + DtoC(Date()) + " " + Time()           + Chr(13) + Chr(10) + ;
		"Nota      : " + Alltrim(cNota)                         + Chr(13) + Chr(10) + ;
		"Serie     : " + Alltrim(cSerie)                        + Chr(13) + Chr(10) + ;
		"Log       : " + Chr(13) + Chr(10) + Alltrim(cLog)      + Chr(13) + Chr(10)

	nHdl := fCreate(cArqLog)
	If nHdl != -1
		fWrite(nHdl, cConteudo, Len(cConteudo))
		fClose(nHdl)
		Conout("[LOG][fGravaLogArq] Arquivo de log gerado: " + cArqLog)
	Else
		Conout("[ERRO][fGravaLogArq] Nao foi possivel criar o arquivo de log: " + cArqLog)
	Endif

Return

/*/{Protheus.doc} fCarEvento
Cancelamento DealerNet: lê o XML de evento (procEventoNFe) e, se for cancelamento
homologado (tpEvento 110111), grava na temporária com TIPO 'CANCELA' para o fCanDoc.
Qualquer outro caso vai para a pasta de ERRO com log.
@type    Static function
@author  Joni
@since   21/10/2026
@version 12.1.2410
@param   cFile,   character, caminho completo do XML na pasta de entrada
@param   cArqXml, character, nome do arquivo XML
@param   cDirErr, character, pasta de erro
@param   cDirLog, character, pasta de log
@param   ljob,    logical,   .T. quando roda em JOB
/*/
Static Function fCarEvento(cFile, cArqXml, cDirErr, cDirLog, ljob)
	Local oProc      := XmlChildEx(oNfe, "_PROCEVENTONFE")
	Local oEvento    := Nil
	Local oInfEve    := Nil
	Local oRetEve    := Nil
	Local cTpEvento  := ""
	Local cChave     := ""
	Local cCStat     := ""
	Local cProtCan   := ""
	Local cDtEvento  := ""
	Local cCnpjEmi   := ""
	Local cFilEve    := ""
	Local cFileImp   := ""
	Local cDocBranco := Replicate('0', TamSX3('F1_DOC')[1])
	Local nTamSerie  := TamSX3('F1_SERIE')[1]
	Local lChaveOk   := .F.
	Local nX         := 0

	cNumNota := ""
	cSerie   := ""
	cLogErro := ""

	//Pedido do evento (assinado pelo emitente)
	oEvento := XmlChildEx(oProc, "_EVENTO")
	If oEvento != Nil
		oInfEve := XmlChildEx(oEvento, "_INFEVENTO")
	Endif
	If oInfEve != Nil
		cTpEvento := fTagTxt(oInfEve, "_TPEVENTO")
		cChave    := fTagTxt(oInfEve, "_CHNFE")
		cCnpjEmi  := fTagTxt(oInfEve, "_CNPJ")
	Endif

	//Retorno da SEFAZ
	oRetEve := XmlChildEx(oProc, "_RETEVENTO")
	If oRetEve != Nil
		oRetEve := XmlChildEx(oRetEve, "_INFEVENTO")
	Endif
	If oRetEve != Nil
		cCStat    := fTagTxt(oRetEve, "_CSTAT")
		cProtCan  := fTagTxt(oRetEve, "_NPROT")
		cDtEvento := fTagTxt(oRetEve, "_DHREGEVENTO")
	Endif

	//Data do cancelamento: registro na SEFAZ (dhRegEvento); sem ela, a data do evento (dhEvento)
	If Empty(cDtEvento) .And. oInfEve != Nil
		cDtEvento := fTagTxt(oInfEve, "_DHEVENTO")
	Endif
	cDtEvento := StrTran(Left(cDtEvento, 10), "-", "")   //AAAA-MM-DD -> AAAAMMDD

	//Chave da NF-e: 44 dígitos (também protege a query do fCanDoc)
	lChaveOk := Len(cChave) == 44
	For nX := 1 To Len(cChave)
		If !(SubStr(cChave, nX, 1) $ "0123456789")
			lChaveOk := .F.
			Exit
		Endif
	Next nX

	//Número, série e filial saem da chave (UF 2, AAMM 4, CNPJ 14, modelo 2, série 3, número 9, ...)
	If lChaveOk
		cNumNota := Right(cDocBranco + SubStr(cChave, 26, 9), Len(cDocBranco))
		cSerie   := PadR(cValToChar(Val(SubStr(cChave, 23, 3))), nTamSerie)
		If Empty(cCnpjEmi)
			cCnpjEmi := SubStr(cChave, 7, 14)
		Endif
		cFilEve := fRetFil(cCnpjEmi)
	Endif

	Do Case
	Case !(cTpEvento == "110111")
		cLogErro := "Erro #010: Evento '" + cTpEvento + "' não tratado pela integração (somente cancelamento 110111) - " + cFile
	Case !lChaveOk
		cLogErro := "Erro #011: Evento de cancelamento sem chave de NF-e válida - " + cFile
	Case Empty(cCStat) .Or. !(cCStat $ "135|136|155")
		cLogErro := "Erro #012: Cancelamento não homologado na SEFAZ (cStat=" + cCStat + ") - chave " + cChave
	Case Empty(SToD(cDtEvento))
		cLogErro := "Erro #016: Cancelamento sem data de registro do evento - chave " + cChave
	Case Empty(cFilEve)
		cLogErro := "Erro #013: CNPJ emitente " + cCnpjEmi + " não pertence a nenhuma filial - chave " + cChave
	EndCase

	If Empty(cLogErro)
		RecLock('TMP', .T.)
		TMP->FILIAL    := cFilEve
		TMP->TIPO      := "CANCELA"
		TMP->DOCUMENTO := cNumNota
		TMP->SERIE     := cSerie
		TMP->XML       := cArqXml
		TMP->CNPJEMIT  := cCnpjEmi
		TMP->CHVNFE    := cChave
		TMP->DTEVENT   := cDtEvento
		TMP->PROTCAN   := cProtCan
		TMP->(MsUnlock())
		nXML++

		If ljob
			Conout("[INFO][fCarEvento] Cancelamento lido: NF " + cNumNota + " / Série " + Alltrim(cSerie) + " / chave " + cChave)
		Endif
	Else
		fGeraZ11(cFilEve, cCnpjEmi, "", "", "", "", "", cNumNota, cSerie, cLogErro, , '9', cDtEvento)

		If ljob
			Conout("[ERRO][fCarEvento] " + cLogErro)
		Else
			FWAlertWarning(cLogErro, "Erro na Importação XML")
		Endif

		If !ExistDir(cDirErr)
			MakeDir(cDirErr)
		Endif
		cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(cArqXml)))
		FRename(cFile, cFileImp)
		fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
	Endif

Return

/*/{Protheus.doc} fCanDoc
Cancelamento DealerNet: para cada evento lido (TIPO 'CANCELA'), localiza a NF incluída
antes pela integração (F2_CHVNFE) e exclui pelo MATA920 (opção 5). Na exclusão o padrão
mantém SF3/SFT com F3_DTCANC/FT_DTCANC = dDataBase e "NF CANCELADA" (IMPXFIS, xFisAtuSF3),
por isso dDataBase recebe a data do cancelamento durante a exclusão.
@type    Static function
@author  Joni
@since   21/10/2026
@version 12.1.2410
@param   cDirSai, character, pasta de entrada
@param   cDirLid, character, pasta de importados
@param   cDirErr, character, pasta de erro
@param   cDirLog, character, pasta de log
@param   ljob,    logical,   .T. quando roda em JOB
/*/
Static Function fCanDoc(cDirSai, cDirLid, cDirErr, cDirLog, ljob)
	Local aArea      := {SA1->(FWGetArea()), SF2->(FWGetArea())}
	Local _cFilBkp   := cFilAnt
	Local dDataBkp   := dDataBase
	Local dDataFis   := CtoD("")
	Local aCabec     := {}
	Local aItens     := {}
	Local aErroAuto  := {}
	Local nX         := 0
	Local nRecSF2    := 0
	Local cQuery     := ""
	Local cAlsQry    := ""
	Local cFile      := ""
	Local cFileImp   := ""
	Local cChave     := ""
	Local cEmissao   := ""
	Local dDtCanc    := CtoD("")
	Local lCancOk    := .F.
	Local lJaCanc    := .F.
	Local cCodigo    := ""
	Local cLoja      := ""

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	DbSelectArea('TMP')
	TMP->(DbGoTop())
	While !TMP->(EoF())

		If !(Alltrim(TMP->TIPO) == "CANCELA")
			TMP->(DbSkip())
			Loop
		Endif

		If cFilAnt != TMP->FILIAL
			cFilAnt := TMP->FILIAL
			FWSM0Util():setSM0PositionBycFilAnt()
		Endif

		cFile     := cDirSai + Alltrim(TMP->XML)
		cChave    := Alltrim(TMP->CHVNFE)
		dDtCanc   := SToD(TMP->DTEVENT)
		cNumNota  := TMP->DOCUMENTO
		cSerie    := TMP->SERIE
		cCgcEmit  := TMP->CNPJEMIT
		cNomeEmit := ""
		cCgcDest  := ""
		cNomeDest := ""
		cCodigo   := ""
		cLoja     := ""
		cEmissao  := TMP->DTEVENT
		cLogErro  := ""
		lCancOk   := .F.
		lJaCanc   := .F.
		nRecSF2   := 0

		Conout("[INFO][fCanDoc] Cancelando NF '" + cNumNota + "' / Série '" + Alltrim(cSerie) + "' - chave " + cChave)

		//Localiza a NF incluída antes pela integração (fGerDoc grava a chave em F2_CHVNFE)
		cQuery := " SELECT R_E_C_N_O_ AS REC FROM " + RetSqlName("SF2")
		cQuery += " WHERE F2_FILIAL = '" + FWxFilial("SF2") + "' "
		cQuery += "   AND F2_CHVNFE = '" + cChave + "' "
		cQuery += "   AND D_E_L_E_T_ = ' ' "
		cAlsQry := MPSysOpenQuery(cQuery)
		If !(cAlsQry)->(EoF())
			nRecSF2 := (cAlsQry)->REC
		Endif
		(cAlsQry)->(DbCloseArea())

		If nRecSF2 == 0
			//Sem NF ativa: se o livro já está cancelado, é reenvio do mesmo evento
			cQuery := " SELECT COUNT(*) AS QTD FROM " + RetSqlName("SF3")
			cQuery += " WHERE F3_FILIAL = '" + FWxFilial("SF3") + "' "
			cQuery += "   AND F3_CHVNFE = '" + cChave + "' "
			cQuery += "   AND F3_DTCANC <> ' ' "
			cQuery += "   AND D_E_L_E_T_ = ' ' "
			cAlsQry := MPSysOpenQuery(cQuery)
			lJaCanc := (cAlsQry)->QTD > 0
			(cAlsQry)->(DbCloseArea())

			If lJaCanc
				cLogErro := "NF já estava cancelada no Protheus (livro fiscal com data de cancelamento) - chave " + cChave
			Else
				cLogErro := "Erro #014: NF não encontrada no Protheus para cancelamento (chave " + cChave + "). " + ;
					"Depois que a nota for importada, devolva este XML para a pasta de entrada."
			Endif
		Else
			SF2->(DbGoto(nRecSF2))
			cCodigo  := SF2->F2_CLIENTE
			cLoja    := SF2->F2_LOJA
			cEmissao := DtoS(SF2->F2_EMISSAO)

			SA1->(DbSetOrder(1)) //A1_FILIAL+A1_COD+A1_LOJA
			If SA1->(DbSeek(FWxFilial("SA1") + cCodigo + cLoja))
				cCgcDest  := Alltrim(SA1->A1_CGC)
				cNomeDest := SubStr(Alltrim(SA1->A1_NOME), 1, 40)
			Endif

			//O cancelamento não pode ficar antes da emissão
			If dDtCanc < SF2->F2_EMISSAO
				dDtCanc := SF2->F2_EMISSAO
			Endif

			aCabec := {}
			aItens := {}
			aAdd(aCabec, {"F2_FILIAL",  SF2->F2_FILIAL,  Nil})
			aAdd(aCabec, {"F2_DOC",     SF2->F2_DOC,     Nil})
			aAdd(aCabec, {"F2_SERIE",   SF2->F2_SERIE,   Nil})
			aAdd(aCabec, {"F2_CLIENTE", SF2->F2_CLIENTE, Nil})
			aAdd(aCabec, {"F2_LOJA",    SF2->F2_LOJA,    Nil})
			aAdd(aCabec, {"F2_FORMUL",  SF2->F2_FORMUL,  Nil})
			aAdd(aCabec, {"F2_TIPO",    SF2->F2_TIPO,    Nil})
			aAdd(aCabec, {"F2_ESPECIE", SF2->F2_ESPECIE, Nil})

			//Período fiscal fechado: a rotina não abre o MV_DATAFIS; recusa sem tentar excluir
			dDataFis := fFisFech(SF2->F2_EMISSAO)
			If !Empty(dDataFis)
				cLogErro := "Erro #018: Período fiscal fechado até " + DtoC(dDataFis) + " (MV_DATAFIS) para a emissão " + ;
					DtoC(SF2->F2_EMISSAO) + ". A NF não foi cancelada no Protheus (chave " + cChave + "). " + ;
					"Depois que o período for aberto, devolva este XML para a pasta de entrada."
			Else
				//Livro fiscal: na exclusão o padrão grava F3_DTCANC/FT_DTCANC = dDataBase
				dDataBase := dDtCanc

				lMsErroAuto := .F.
				Begin Transaction
					MSExecAuto({|x, y, z| Mata920(x, y, z)}, aCabec, aItens, 5)
					If lMsErroAuto
						DisarmTransaction()
					Endif
				End Transaction

				dDataBase := dDataBkp

				//lMsErroAuto = .F. não garante a exclusão: confere se a SF2 foi mesmo apagada
				SF2->(DbGoto(nRecSF2))
				If !lMsErroAuto .And. !SF2->(Deleted())
					lMsErroAuto := .T.
					AutoGrLog("MATA920 voltou sem erro, mas a NF continua ativa na SF2 (RECNO " + cValToChar(nRecSF2) + ")")
				Endif

				If !lMsErroAuto
					lCancOk  := .T.
					cLogErro := "NF cancelada em " + DtoC(dDtCanc) + " (protocolo " + Alltrim(TMP->PROTCAN) + "): " + ;
						"documento excluído e livro fiscal marcado como cancelado"
				Else
					aErroAuto := GetAutoGRLog()
					cLogErro  := "Erro #015: Não foi possível excluir a NF para o cancelamento (chave " + cChave + ")" + CRLF
					For nX := 1 To Len(aErroAuto)
						cLogErro += IIF(ValType(aErroAuto[nX]) == 'C', aErroAuto[nX], '') + CRLF
					Next nX
				Endif
			Endif
		Endif

		If lCancOk .Or. lJaCanc
			//Mesmo registro do monitor da NF (FILIAL+NOTA+SERIE+CGC destino), agora com status '2'
			If lCancOk
				fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
					cNomeDest, cNumNota, cSerie, cLogErro, , '2', cEmissao)
			Endif

			If !ExistDir(cDirLid)
				MakeDir(cDirLid)
			Endif
			cFileImp := NewNomeArq(Alltrim(cDirLid + Alltrim(TMP->XML)))
			FRename(cFile, cFileImp)
			fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
			Conout("[INFO][fCanDoc] " + cLogErro)
		Else
			fGeraZ11(TMP->FILIAL, cCgcEmit, cNomeEmit, cCgcDest, cCodigo, cLoja, ;
				cNomeDest, cNumNota, cSerie, cLogErro, , '9', cEmissao)

			If ljob
				Conout("[ERRO][fCanDoc] " + cLogErro)
			Else
				FWAlertWarning(cLogErro, "Erro no Cancelamento XML — NF " + cNumNota)
			Endif

			If !ExistDir(cDirErr)
				MakeDir(cDirErr)
			Endif
			cFileImp := NewNomeArq(Alltrim(cDirErr + Alltrim(TMP->XML)))
			FRename(cFile, cFileImp)
			fGravaLogArq(cDirLog, cNumNota, cSerie, cLogErro)
		Endif

		TMP->(DbSkip())
	EndDo

	cFilAnt := _cFilBkp
	FWSM0Util():setSM0PositionBycFilAnt()

	AEval(aArea, {|area| FWRestArea(area)})

Return

/*/{Protheus.doc} fTagTxt
Texto de uma tag filha do XML (vazio se a tag não existir)
@type    Static function
@author  Joni
@since   21/10/2026
@version 12.1.2410
@param   oNode, object,    nó do XmlParser
@param   cTag,  character, nome da tag com prefixo e em maiúsculo (ex.: "_CHNFE")
@return  character, texto da tag
/*/
Static Function fTagTxt(oNode, cTag)
	Local oTag := XmlChildEx(oNode, cTag)
Return IIf(oTag != Nil .And. ValType(oTag) == "O", Alltrim(oTag:Text), "")

/*
TESTE EM DEBUG DA MUDANÇA CRIATRAB PARA FWTEMPORARYTABLE
*/
/*
User Function DBG_CriaTabelaTemp()

	RpcSetType(2)
	RpcSetEnv("01","2010022001")

	U_CA07XNFA("cDirSai", "cDirLid", "cDirErr", "cDirLog", .F. )

Return Nil
*/

/*/{Protheus.doc} fCfopEnt
Chamado 000977: devolve a CFOP do primeiro item com CFOP de entrada (abaixo de 5000: começa com
1, 2 ou 3) ou vazio quando todos os itens são de saída. Lê o XML pelo XmlChildEx, que funciona com
variáveis Local (o Type() não enxerga Local e devolvia "U").
@type    Static function
@author  Joni
@since   17/11/2026
@param   oNF, object, tag NFe do XML (XmlParser com prefixo "_")
@return  character, CFOP de entrada achada ou ""
/*/
Static Function fCfopEnt(oNF)
	Local oInf  := XmlChildEx(oNF, "_INFNFE")
	Local xDet  := Nil
	Local oProd := Nil
	Local cCfop := ""
	Local cRet  := ""
	Local nI    := 0

	If oInf != Nil
		xDet := XmlChildEx(oInf, "_DET")
	Endif
	If xDet == Nil
		Return cRet
	Endif
	xDet := IIf(ValType(xDet) == "O", {xDet}, xDet)

	For nI := 1 To Len(xDet)
		oProd := XmlChildEx(xDet[nI], "_PROD")
		cCfop := IIf(oProd != Nil, fTagTxt(oProd, "_CFOP"), "")
		If !Empty(cCfop) .And. Left(cCfop, 1) $ "123"
			cRet := cCfop
			Exit
		Endif
	Next nI

Return cRet

/*/{Protheus.doc} fAtuSF3
Chamado 000976: grava no livro fiscal (SF3) da NF de saída incluída o retorno da SEFAZ que vem no
protocolo do XML (nfeProc/protNFe/infProt): F3_CODRSEF = cStat (100 = autorizado o uso),
F3_PROTOC = nProt e F3_DESCRET = xMotivo, como o monitor da NF-e faz nas notas transmitidas pelo
Protheus. Sem protocolo no XML, F3_CODRSEF = 100. A apuração do ICMS considera a NF-e (espécie SPED)
só com F3_CODRSEF dentro do MV_CODRSEF; o F3_CODRET é controle de transmissão do TSS e não é usado.
Só as linhas de saída (CFOP >= 5000) sem cancelamento da nota recém-incluída.
@type    Static function
@author  Joni
@since   17/11/2026
@param   cNota,  character, número da NF
@param   cSerie, character, série
@param   cCli,   character, cliente
@param   cLoja,  character, loja
@param   oXml,   object,    XML inteiro (XmlParser com prefixo "_")
/*/
Static Function fAtuSF3(cNota, cSerie, cCli, cLoja, oXml)
	Local aAreaSF3 := SF3->(FWGetArea())
	Local oProc    := XmlChildEx(oXml, "_NFEPROC")
	Local oProt    := Nil
	Local oInfProt := Nil
	Local cCodSef  := ""
	Local cProtoc  := ""
	Local cMotivo  := ""
	Local cQuery   := ""
	Local cAls     := ""
	Local lProtoc  := SF3->(FieldPos("F3_PROTOC")) > 0
	Local lDescRet := SF3->(FieldPos("F3_DESCRET")) > 0

	If SF3->(FieldPos("F3_CODRSEF")) == 0
		Return
	Endif

	If oProc != Nil
		oProt := XmlChildEx(oProc, "_PROTNFE")
	Endif
	If oProt != Nil
		oInfProt := XmlChildEx(oProt, "_INFPROT")
	Endif
	If oInfProt != Nil
		cCodSef := fTagTxt(oInfProt, "_CSTAT")
		cProtoc := fTagTxt(oInfProt, "_NPROT")
		cMotivo := fTagTxt(oInfProt, "_XMOTIVO")
	Endif
	If Empty(cCodSef)
		cCodSef := "100"
		cMotivo := IIf(Empty(cMotivo), "Autorizado o uso da NF-e", cMotivo)
	Endif

	cQuery := " SELECT R_E_C_N_O_ REC FROM " + RetSqlName("SF3")
	cQuery += " WHERE F3_FILIAL  = '" + FWxFilial("SF3") + "' "
	cQuery += "   AND F3_NFISCAL = '" + cNota + "' "
	cQuery += "   AND F3_SERIE   = '" + PadR(Alltrim(cSerie), TamSX3("F3_SERIE")[1]) + "' "
	cQuery += "   AND F3_CLIEFOR = '" + cCli + "' "
	cQuery += "   AND F3_LOJA    = '" + cLoja + "' "
	cQuery += "   AND F3_CFO    >= '5' "
	cQuery += "   AND F3_DTCANC  = ' ' "
	cQuery += "   AND D_E_L_E_T_ = ' ' "
	cAls := MPSysOpenQuery(cQuery)

	While !(cAls)->(EoF())
		SF3->(DbGoTo((cAls)->REC))
		RecLock("SF3", .F.)
		SF3->F3_CODRSEF := cCodSef
		If lProtoc .And. !Empty(cProtoc)
			SF3->F3_PROTOC := cProtoc
		Endif
		If lDescRet .And. !Empty(cMotivo)
			SF3->F3_DESCRET := cMotivo
		Endif
		SF3->(MsUnlock())
		(cAls)->(DbSkip())
	EndDo
	(cAls)->(DbCloseArea())

	FWRestArea(aAreaSF3)

Return
