#Include "TOTVS.ch"

#Define STR_PULA	Chr(13)+Chr(10)


//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZFIN003A
Processamento de Arquivo .csv  Ctas Pagar com Codigos de Barras

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw

/*/
User Function ZFIN003A()

	Local cArquivo := cGetFile("Arquivos CSV (*.CSV) |*.csv|", "Selecione o arquivo a ser importado", 1, "C:\")

	If Empty(cArquivo)
		Return
	EndIf
	//ImportCSV(cArquivo)
	Processa({|| ImportCSV(cArquivo)})

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ImportCSV
Processamento de Arquivo .csv  Ctas Pagar com Codigos de Barras

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw

/*/
Static Function ImportCSV(cArqCSV)

	Local cLinha    := ""
	Local aCab      := {}
	Local aReg      := {}
	Local nReg      := 0
	Local nSucesso  := 0
	Local cPasta    := SuperGetMV( "CMV_FLGBAR" ,,"")  //Local de armazenamento do arquivo
	Local cArquivo  := "LOG_ZFIN003A_"+StrTran(DToC(Date()), "/", "") + "_" + StrTran(Time(), ":", "")+".txt"
	Local lHora     := .T.

	Private nLenField := 10
	Private cArqLog   := ""
	Private cConLog   := ""
	Private oLogGen

	AutoGrLog('')
	FErase(NomeAutoLog())
	ProcRegua(FT_FLASTREC())
	FT_FUse(cArqCSV)
	If ! FT_FEof()
		IncProc()
		cLinha := FT_FREADLN()
		aCab := StrTokArr(cLinha, ";")
		FT_FSkip()
	EndIf
	If len(aCab) <> nLenField
		AutoGrLog("Quantidade de colunas no cabeçalho inválida!")
		MostraErro()
		Return
	EndIf

	If Empty(cPasta)
		cPasta := cGetFile("","Informe a pasta para LOG", 0, "C:\", .F., GETF_LOCALHARD + GETF_LOCALFLOPPY + GETF_RETDIRECTORY)
	EndIf

	//Cria o log
	oLogGen  := LogDataload():New(cPasta, cArquivo, lHora)

	cArqLog := "log_"+dToS(dDataBase)+"_"+StrTran(Time(), ":", "-")+"_codbarra.txt"
	cConLog += "Usuario:  "+UsrRetName(RetCodUsr())+STR_PULA
	cConLog += "Ambiente: "+GetEnvServer()+STR_PULA
	cConLog += "Data: "+dToC(dDataBase)+STR_PULA
	cConLog += "Hora: "+Time()+STR_PULA
	cConLog += "----"+STR_PULA

	While ! FT_FEof()
		IncProc()
		cLinha := FT_FREADLN()
		If Empty(cLinha)
			FT_FSkip()
			Loop
		EndIf
		aReg := MyStrTokArr(cLinha, ";")
		If GrvCodBar(++nReg, aCab, aReg)
			nSucesso++
		EndIf
		FT_FSkip()
	Enddo

	//Log do processamento
	oLogGen:Finish()

	FT_FUSE()
	If nSucesso > 0
		FWAlertSuccess("Importado ..." + AllTrim(Str(nSucesso)) + " linha(s) com sucesso!","ZFIN003A")
	Else
		FWAlertWarning("Importação falhou. Revise o Arquivo fornecido..." ,"ZFIN003A")
	EndIf


Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MyStrTokArr
Converte String em Array com delimitador

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw

/*/
Static Function MyStrTokArr(cConteudo, cDeli)
	Local nx:= 0
	Local aRet:= {}
	Local cByte:= ""
	Local cLinha:= ""

	If Right(cConteudo,1) <> cDeli
		cConteudo += cDeli
	EndIf

	For nx:= 1 to len(cConteudo)
		cByte := Subs(cConteudo,nx,1)
		If cByte == cDeli
			aadd(aRet, cLinha)
			cLinha:= ""
			Loop
		End
		cLinha += cByte
	Next
Return aClone(aRet)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} GrvCodBar
Processamento do CSV com Codigo de Barras

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw

/*/
Static Function GrvCodBar(nLinCSV, aCampos, aRegLinha)

	Local lOK       := .F.
	Local lCodBar   := .F.

	Local nCampo    := 1
	Local cCampo    := ""
	Local uConteudo := NIL
	Local nPCampo   := 0
	Local cFilArq   := ""
	Local cPrefixo  := ""
	Local cNum      := ""
	Local cParcela  := ""
	Local cTipo     := ""
	Local cFornece  := ""
	Local cLoja     := ""
	Local cCODBAR   := ""
	Local cLINDIG   := ""
	Local lRetVld   := .T.
	Local aCamSX3   := { ;
		{"E2_FILIAL"	, "E2_FILIAL" }, ;
		{"E2_PREFIXO" 	, "E2_PREFIXO"}, ;
		{"E2_NUM"   	, "E2_NUM"}, ;
		{"E2_PARCELA"   , "E2_PARCELA"}, ;
		{"E2_TIPO"		, "E2_TIPO"}, ;
		{"E2_FORNECE"   , "E2_FORNECE"}, ;
		{"E2_LOJA"   	, "E2_LOJA"}, ;
		{"E2_VALOR"   	, "E2_VALOR"}, ;
		{"E2_VENCTO"   	, "E2_VENCTO"}, ;
		{"E2_LINDIG"    , "E2_LINDIG"} }


	For nCampo := 1 To Len(aCampos)

		cCampo    := aCamSX3[nCampo, 2]
		uConteudo := StrTran(aRegLinha[nCampo],"'","") // Retira caractere ' caso exista no campo
		nPCampo   := SE2->(FieldPos(cCampo))
		If Empty(nPCampo)
			Loop
		EndIf

		Do Case
		Case cCampo == "E2_FILIAL"
			cFilArq := PadR(uConteudo, TamSx3('E2_FILIAL') [1])
			lOK = .T.
		Case cCampo == "E2_PREFIXO"
			cPrefixo := PadR(uConteudo, TamSx3('E2_PREFIXO') [1])
			lOK = .T.
		Case cCampo == "E2_NUM"
			cNum := PadR(uConteudo, TamSx3('E2_NUM') [1])
			if Empty(cNum)
				lOK = .F.
			endif
			lOK = .T.
		Case cCampo == "E2_PARCELA"
			cParcela :=PadR(uConteudo, TamSx3('E2_PARCELA') [1])
			lOK = .T.
		Case cCampo == "E2_TIPO"
			cTipo := PadR(uConteudo, TamSx3('E2_TIPO') [1])
			lOK = .T.
		Case cCampo == "E2_FORNECE"
			cFornece := PadR(uConteudo, TamSx3('E2_FORNECE') [1])
			lOK = .T.
			if Empty(cFornece)
				lOK = .F.
			endif
		Case cCampo == "E2_LOJA"
			cLoja := PadR(uConteudo, TamSx3('E2_LOJA') [1])
			lOK = .T.

		Case cCampo == "E2_LINDIG"
			uConteudo :=StrTran(uConteudo,".","")
			uConteudo :=StrTran(uConteudo," ","")
			cLINDIG := ALLTRIM(PadR(uConteudo, TamSx3('E2_LINDIG') [1]))
			lOK = .T.
			if Empty(cCODBAR)
				cCODBAR := FinLDCB(cLINDIG)
			endif

		Case cCampo == ""
			lOK :=	.F.
		EndCase

		If ! lOK
			Exit
		EndIf

	Next nCampo

	lOK :=	.F.

	DbSelectArea("SE2")
	SE2-> (DbSetOrder(1))//E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
	If (SE2->(MsSeek(cFilArq+cPrefixo+cNum+cParcela+cTipo+cFornece+cLoja)))
		if !Empty(SE2->E2_CODBAR)
			lCodBar := .T.
		Endif

		lRetVld := FinVldCB(cCODBAR,.F.)
		if !lRetVld
			cConLog := "Codigo de Barra inválido - Prefixo:"+cPrefixo+" - Titulo:"+cNum+" - Parcela:"+cParcela+" - Tipo: "+cTipo+" - Fornecedor:"+cFornece+" - Loja: "+ cLoja +STR_PULA
			oLogGen:AddText(cConLog)
			lOK := .F.
		Else
			lRetVld := FinVldLD(cLINDIG,.F.)
			if !lRetVld
				cConLog := "Linha digitável inválido - Prefixo:"+cPrefixo+" - Titulo:"+cNum+" - Parcela:"+cParcela+" - Tipo: "+cTipo+" - Fornecedor:"+cFornece+" - Loja: "+ cLoja +STR_PULA
				oLogGen:AddText(cConLog)
				lOK := .F.
			Else
				if(lCodBar == .F.)
					Reclock( 'SE2', .F. )
					SE2->E2_CODBAR   := cCODBAR
					SE2->E2_LINDIG   := cLINDIG
					SE2->( MsUnlock() )
					cConLog := "Cod.barra e Linha digitável válido - Prefixo:"+cPrefixo+" - Titulo:"+cNum+" - Parcela:"+cParcela+" - Tipo: "+cTipo+" - Fornecedor:"+cFornece+" - Loja: "+ cLoja +STR_PULA
					oLogGen:AddText(cConLog)
					lOK := .T.
				else
					Reclock( 'SE2', .F. )
					SE2->E2_CODBAR   := cCODBAR
					SE2->E2_LINDIG   := cLINDIG
					SE2->( MsUnlock() )
					cConLog := "Cod.barra e Linha digitável novo válido - Prefixo:"+cPrefixo+" - Titulo:"+cNum+" - Parcela:"+cParcela+" - Tipo: "+cTipo+" - Fornecedor:"+cFornece+" - Loja: "+ cLoja +STR_PULA
					oLogGen:AddText(cConLog)
					lOK := .T.
				Endif
			Endif

		Endif


	Else
		cConLog := "Titulo não encontado - Prefixo:"+cPrefixo+" - Titulo:"+cNum+" - Parcela:"+cParcela+" - Tipo: "+cTipo+" - Fornecedor:"+cFornece+" - Loja: "+ cLoja +STR_PULA
		oLogGen:AddText(cConLog)
		lOK := .F.
	Endif


Return lOK

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fRetCSV
Log de processamento em Tela.

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw

/*/

Static Function fRetCSV(aRetSE2)
	Local nX 		:= 1
	Local nLenRet	:= 0
	Local aArea		:= FWGetArea()
	Local aRet 		:= {}
	Local _nRgSE2 	:= 0
	Local aCampos	:= {}
	Local oTmpTab1

	Private aCores 	:= {}

	AAdd(	aRet,{"STATUS" 			,"C"					,01					  	,0						})
	AAdd(	aRet,{"E2_FILIAL" 		,AVSX3("E2_FILIAL",2)	,AVSX3("E2_FILIAL",3)	,AVSX3("E2_FILIAL",4)	})
	AAdd(	aRet,{"E2_PREFIXO" 		,AVSX3("E2_PREFIXO",2)	,AVSX3("E2_PREFIXO",3)	,AVSX3("E2_PREFIXO",4)	})
	AAdd(	aRet,{"E2_NUM" 			,AVSX3("E2_NUM",2)		,AVSX3("E2_NUM",3)		,AVSX3("E2_NUM",4)		})
	AAdd(	aRet,{"E2_PARCELA" 		,AVSX3("E2_PARCELA",2)	,AVSX3("E2_PARCELA",3)	,AVSX3("E2_PARCELA",4)	})
	AAdd(	aRet,{"E2_TIPO" 		,AVSX3("E2_TIPO",2)		,AVSX3("E2_TIPO",3)		,AVSX3("E2_TIPO",4)		})
	AAdd(	aRet,{"E2_FORNECE"	 	,AVSX3("E2_FORNECE",2)	,AVSX3("E2_FORNECE",3)	,AVSX3("E2_FORNECE",4)	})
	AAdd(	aRet,{"E2_LOJA" 		,AVSX3("E2_LOJA",2)		,AVSX3("E2_LOJA",3)		,AVSX3("E2_LOJA",4)		})
	U_CriaTabelaTemp(@oTmpTab1, "TMP", aRet, {{"E2_FILIAL","E2_PREFIXO","E2_NUM","E2_PARCELA","E2_TIPO","E2_FORNECE","E2_LOJA"}})

	nLenRet := Len(aRetSE2)
	For nX  := 1 to nLenRet

		IF!Empty(aRetSE2[nX,4])

			RecLock( "TMP", .T. )
			TMP->STATUS 	:= aRetSE2[nX,1]
			TMP->E2_FILIAL 	:= aRetSE2[nX,2]
			TMP->E2_PREFIXO := aRetSE2[nX,3]
			TMP->E2_NUM 	:= aRetSE2[nX,4]
			TMP->E2_PARCELA := aRetSE2[nX,5]
			TMP->E2_TIPO 	:= aRetSE2[nX,6]
			TMP->E2_FORNECE := aRetSE2[nX,7]
			TMP->E2_LOJA	:= aRetSE2[nX,8]
			TMP->( MsUnlock() )
			_nRgSE2 := _nRgSE2 + 1

		Endif
	Next nX

	aCampos:={	{	"Proposta"	,"E2_FILIAL"	},;
		{   "Prefixo"	,"E2_PREFIXO" 	},;
		{   "Documento"	,"E2_NUM" 		},;
		{   "Parcela"	,"E2_PARCELA" 	},;
		{   "Tipo"		,"E2_TIPO" 		},;
		{   "Fornecedor","E2_FORNECE" 	},;
		{   "Loja"		,"E2_LOJA" 		}}
	If _nRgSE2 > 0
		DBSelectArea("TMP")
		DBSetOrder(1)
		oBrowse := FWMBrowse():New()
		oBrowse:SetAlias('TMP')
		oBrowse:SetDescription('Retorno de processamento')
		oBrowse:AddLegend( "TMP->STATUS == '0'", "GREEN", "Processado com sucesso."  )
		oBrowse:AddLegend( "TMP->STATUS == '1'", "RED"  , "Erro processamento do titulo."  )
		oBrowse:AddLegend( "TMP->STATUS == '2'", "BLUE"  ,"Atualizado com novo cod.barra."  )
		oBrowse:SetMenuDef('ZRFIN03')
		oBrowse:SetFields(aCampos)
		oBrowse:Activate()

	EndIf
	If ValType(oTmpTab1)	==	"O"
		oTmpTab1:Delete() //Exclui a temporária
	Endif

	FWRestArea(aArea)

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZFIN003B
Processamento de Arquivo .csv  Ctas Pagar com Codigos de Barras

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw
/*/

User Function ZFIN003B()
	Local cFileName	:= ""
	Local cQuery	:= ""
	Local cAliasTrb	:= GetNextAlias()
	Local cPerg		:= Padr("ZFIN003B", Len(SX1->X1_GRUPO))

	// Filtro Avançado
	Private _aParInf    := {}
	Private cProFilFil  := ""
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

	If !Pergunte(cPerg, .T.)
		Return(NIL)
	EndIf

	u_ZAPEXECREL( XFILIAL("ZAP"), SuperGetMV("CAOA_PROR3",.F.,"000001"), 4)

	cFileName  := cGetFile("Arquivos (*.csv) |*.csv|","Informe o arquivo", 0, "C:\", .F., GETF_LOCALHARD + GETF_LOCALFLOPPY + GETF_NETWORKDRIVE)

	// Monta a query SQL
	cQuery := " SELECT "
	cQuery += " 	E2_FILIAL, E2_PREFIXO, E2_NUM, E2_PARCELA, E2_TIPO, "
	cQuery += " 	E2_FORNECE, E2_LOJA, E2_VALOR, E2_VENCTO, E2_LINDIG "
	cQuery += " FROM " + RetSQLName("SE2") + " SE2 "
	cQuery += " WHERE E2_FILIAL  BETWEEN '" + LEFT(MV_PAR01,LEN(ALLTRIM(XFILIAL("SE2")))) + "' AND '" + LEFT(MV_PAR02,LEN(ALLTRIM(XFILIAL("SE2")))) + "' "
	cQuery += " 	AND E2_FORNECE BETWEEN '" + MV_PAR07 + "' AND '" + MV_PAR09 + "' "
	cQuery += " 	AND E2_LOJA    BETWEEN '" + MV_PAR08 + "' AND '" + MV_PAR10 + "' "
	cQuery += " 	AND E2_EMISSAO BETWEEN '" + DTOS(MV_PAR03) + "' AND '" + DTOS(MV_PAR04) + "' "
	cQuery += " 	AND E2_VENCTO  BETWEEN '" + DTOS(MV_PAR05) + "' AND '" + DTOS(MV_PAR06) + "' "
	cQuery += " 	AND E2_CODBAR = ' ' "
	cQuery += " 	AND D_E_L_E_T_ = ' ' "
    cQuery += U_ExecFilAvanc( .T.) // FILTRO AVANCADO

	cQuery := ChangeQuery(cQuery) // Ajuste para sintaxe correta

	// Executa a query e abre no alias
	dbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasTrb, .T., .F.)

	(cAliasTrb)->(dbGoTop())

	If (cAliasTrb)->(EOF())
		MsgAlert("Erro ao executar a query ou nenhum registro encontrado!", "Erro")
		Return
	EndIf

	// Inicia a barra de progresso

	FWMsgRun(, {|lEnd| ExportCSV(cAliasTrb,cFilename) }, "Processando", "Gerando CSV...")

	(cAliasTrb)->(dbCloseArea())

	// Mensagem de sucesso
	FWAlertSuccess("Arquivo exportado com sucesso! " + cFilename, "Exportação CSV")

	ShellExecute("open", cFilename, "", "", 1)

Return(Nil)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ExportCSV
Processamento de geração do Arquivo .csv  Ctas Pagar com Codigos de Barras

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw
/*/

Static Function ExportCSV(cAliasTrb,cFilename)
	Local cFile := ""
	Local cAliasTst := cAliasTrb
	Private lAbortPrint := .F.

	cFile := cFilename

	If Empty(cFile)
		Return .F.
	Endif

	If ! Lower(Right(cFile, 4)) == ".csv"
		cFile += ".csv"
	EndIf

	If File(cFile)
		If ! FWAlertYesNo("Confirma a substituição do arquivo?")
			Return .F.
		EndIf
		FErase(cFile)
	EndIF

	ProcCSV(cAliasTst, cFile)

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ProcCSV
Processamento de geração do Arquivo .csv  Ctas Pagar com Codigos de Barras

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw
/*/
Static Function ProcCSV(cAliasCSV, cArquivo)
	Local nRec := (cAliasCSV)->(Recno())

	(cAliasCSV)->(GrvCabCSV(cArquivo))

	(cAliasCSV)->(DbGoTop())
	While (cAliasCSV)->(! Eof())

		(cAliasCSV)->(GrvLinCSV(cArquivo))

		(cAliasCSV)->(DbSkip())
	End
	(cAliasCSV)->(DbGoTo(nRec))

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} GrvCabCSV
Processamento de geração do Arquivo .csv  Grava Cabeçalho

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw
/*/
Static Function GrvCabCSV(cArquivo)
	Local cCab  := ""
	Local aFields := dbStruct()
	Local nFields := Len(aFields)
	Local nx    := 0

	For nx:= 1 to nFields
		cCab +=  aFields[nx, 1] + ";"
	Next
	GrvArq(cArquivo, cCab)
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} GrvLinCSV
Processamento de geração do Arquivo .csv  Grava Linhas

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw
/*/
Static Function GrvLinCSV(cArquivo)
	Local aFields := dbStruct()
	Local nFields := Len(aFields)
	Local cLinha  := ""
	Local nx      := 0

	Default cArquivo := __Export

	cLinha := ""
	For nx:= 1 to nFields
		If  Alltrim(aFields[nX][1]) == 'E2_VENCTO'
			cAux  := Fieldget(nX)
			If Type("cAux") == "D"
				cLinha += Dtoc(Fieldget(nX))
			Else
				cLinha += "'"+RIGHT(cAux,2)+'/'+SUBSTR(cAux,5,2)+'/'+LEFT(cAux,4)
			Endif
		ElseIf Alltrim(aFields[nX][1]) $ 'E2_FILIAL,E2_FORNECE,E2_LOJA,E2_PREFIXO,E2_NUM,E2_PARCELA' // Feito isso para gerar os Zeros za Esquerda
			cLinha += "'"+Fieldget(nX)
		ElseIf aFields[nX][2] == "N"
			cLinha += StrTran(Str(FieldGet(nx),16,2), ".", ",")
		ElseIf aFields[nX][2] == "C"
			cLinha += Fieldget(nX)
		ElseIf aFields[nX][2] == "D"
			cLinha += Dtoc(Fieldget(nX))
		ElseIf aFields[nX][2] == "L"
			cLinha += If(Fieldget(nX), "TRUE","FALSE")
		Else
			cLinha += cValToChar(FieldGet(nx))
		EndIf
		cLinha += ";"
	Next
	GrvArq(cArquivo, cLinha)

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} GrvArq
Grava Arquivo .csv

@author Wanderley Silva
@since 18/03/2025
@version 1.0
@see F050ROT.prw
/*/	
Static Function GrvArq(cArquivo,cLinha)
	If ! File(cArquivo)
		If (nHandle2 := MSFCreate(cArquivo,0)) == -1
			Return
		EndIf
	Else
		If (nHandle2 := FOpen(cArquivo,2)) == -1
			Return
		EndIf
	EndIf
	FSeek(nHandle2,0,2)
	FWrite(nHandle2,cLinha+CRLF)
	FClose(nHandle2)
Return


//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZFIN003C
Processamento de Arquivo .csv  Ctas Pagar Alt.Em Msssa (Bloqueio/Desbloqueio)

@author Renato
@since 07/10/2025
@version 1.0
@see EVSCAMPO.PRW

EXEMPLO DO NOME DO LOG: Desbloqueio29092025080233totvs.marcelo.couto 

/*/
User Function ZFIN003C( cAliasTrb, cNomeOpera)
	Local cFileName  := ""

	cFileName  := cDirCsvLog
	cFileName  += cNomeOpera
	cFileName  += dtos( dDataBase)+STRTRAN( TIME(),":","")
	cFileName  += UsrRetName(RetCodUsr())
	cFileName  := STRTRAN( cFileName, ".","_")

	// Inicia a barra de progresso
	FWMsgRun(, {|lEnd| ExportCSV(cAliasTrb,cFilename) }, "Processando", "Gerando CSV...")

	// Mensagem de sucesso
	FWAlertSuccess("Arquivo exportado com sucesso! " + cFilename, "Exportação CSV")
//	ShellExecute("open", cFilename, "", "", 1)
Return(Nil)

/*
TESTE EM DEBUG DA MUDANÇA CRIATRAB PARA FWTEMPORARYTABLE
*/
User Function DBG_CriaTabelaTemp()

	//RpcSetType(2) ==> PCCRFO - 13/11/2026 - Chamado 000963
	RpcSetEnv("01","2010022001")

	fRetCSV({})

Return Nil
