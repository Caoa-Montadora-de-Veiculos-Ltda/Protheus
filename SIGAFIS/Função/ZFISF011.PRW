#Include "PROTHEUS.CH"
#Include "FWMVCDEF.CH"

//------------------------------------------------------------------------------
/*/{Protheus.doc} U_ImpCsvM600
Importa um CSV e preenche o grid ITENSDETAIL do modelo ativo de MATA600.
/*/
//------------------------------------------------------------------------------
Function U_ZFISF011(oView)
Local aParamBox

	Default oView := FWViewActive()

	If ValType(oView)  <> "O"
		Help(Nil, Nil, "OVIEWERR", Nil, "Problemas com montagem View MVC.", 1, 0)
		Return .F.
	Endif 

	AAdd( aParamBox,{1,"TES"         		,Space(tamSx3("D2_TES")[1])		,"@!",,"SF4",,050,.F.})
	AAdd( aParamBox,{1,"Armazem  "         	,Space(tamSx3("D2_LOCAL")[1])	,"@!",,"SC1",,050,.F.})
	AAdd( aParamBox,{1,"Tipo Operacao"   	,Space(tamSx3("D2_OPER")[1])	,"@!",,"DJ"	,,050,.F.})
	AAdd( aParamBox,{1,"Centro de Custo"   	,Space(tamSx3("D2_CCUSTO")[1])	,"@!",,"CTT",,050,.F.})
	AAdd( aParamBox,{1,"Endereco"        	,Space(tamSx3("D2_LOCALIZ")[1])	,"@!",,"SBE",,050,.F.})

	If ParamBox(aParambox, "Dados complementares da Nota"	, @aRet, , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)
		ZFIS11Prc(oView, aRet)
	Endif 

Return Nil


//Processar  importação
Static Function ZFIS11Prc(oView, aRet)
Local oModel     					As Object
Local oGrid      					As Object

	oModel := If(oView <> Nil .And. oView:IsActive(), oView:GetModel(), FWModelActive())
	If oModel == Nil .Or. oModel:GetOperation() <> MODEL_OPERATION_INSERT
		Return .T.
	EndIf

	oGrid := oModel:GetModel("ITENSDETAIL")
	If oGrid == Nil
		Return .F.
	EndIf

	If !ZFIS11LArq(oView, oGrid)
		Return .F.
	Endif 

	//cCodPrd 	:= oGrid:GetValue("D2_COD")

Return .T.



Static Function ZFIS11LArq(oView, oGrid)
Local aCamposCsv 	:= {}			As Array	
Local aLinhasCsv 	:= {}			As Array
Local lPrimeira  	:= .T.			As Logical
Local lLinhaUmVazia := .F.			As Logical
Local cDelim     	:= ";"			As Character
Local cArquivo   					As Character
Local cLinha     					As Character
Local cCampo     					As Character
Local cValor     					As Character
Local cCpoSX3						As Character
Local xValor     					As Variant
Local aTam       					As Array			
Local nRegSB1						As Numeric
Local nX         					As Numeric
Local nY         					As Numeric
Local nLinhaGrid 					As Numeric

	Default oView := FWViewActive()

	cArquivo := cGetFile("Arquivos CSV (*.csv)|*.csv", "Selecione o arquivo CSV", 0, "C:\", .T., GETF_LOCALHARD, .T.)
	If Empty(cArquivo) .Or. !File(cArquivo)
		Help(Nil, Nil, "CSVARQUIVO", Nil, "Problemas com arquivo csv nao encontrado e ou vazio.", 1, 0)
		Return .F.
	EndIf

	FT_FUse(cArquivo)
	FT_FGoTop()
	While !FT_FEof()
		cLinha := FT_FReadLn()
		FT_FSkip()
		If Empty(AllTrim(cLinha))
			Loop
		EndIf
		If lPrimeira
			aCamposCsv := StrTokArr2(AllTrim(cLinha), cDelim, .T.)
			lPrimeira  := .F.
			Loop
		EndIf

		aAdd(aLinhasCsv, StrTokArr2(cLinha, cDelim, .T.))
	EndDo
	FT_FUse()

	If Len(aLinhasCsv) == 0 .Or. Len(aCamposCsv) == 0
		Help(Nil, Nil, "CSVVAZIO", Nil, "Arquivo CSV sem cabecalho ou sem registros.", 1, 0)
		Return .F.
	EndIf
	lLinhaUmVazia := (oGrid:Length() == 1 .And. Empty(oGrid:GetValue("D2_COD", 1)))
	For nX := 1 To Len(aLinhasCsv)
		If nX == 1 .And. lLinhaUmVazia
			nLinhaGrid := 1
			oGrid:GoLine(1)
		Else
			nLinhaGrid := oGrid:AddLine()
		EndIf
		// Garante D2_ITEM sequencial
		oGrid:LoadValue("D2_ITEM", StrZero(nLinhaGrid, TamSX3("D2_ITEM")[1]))
		For nY := 1 To Min(Len(aCamposCsv), Len(aLinhasCsv[nX]))
			cCampo := AllTrim(Upper(aCamposCsv[nY]))
			cValor := AllTrim(aLinhasCsv[nX][nY])
			If cCampo == "PRODUTO"
				cCpoSX3 := "D2_COD"
			ElseIf cCampo == "QUANTIDADE"
				cCpoSX3 := "D2_QUANT"
			Else
				Loop
			Endif

			aTam := TamSX3(cCpoSX3)
			If Len(aTam) > 0
				If aTam[3] == "N"
					xValor := NoRound(Val(StrTran(StrTran(cValor, ".", ""), ",", ".")), aTam[2])
				ElseIf aTam[3] == "D"
					xValor := If("/" $ cValor, CToD(cValor), SToD(cValor))
				Else
					xValor := PadR(cValor, aTam[1])
				EndIf
			Else
				xValor := cValor
			EndIf
			If cCpoSX3 == "D2_COD"
				nRegSB1 := ZFISF011Prd(xValor, oGrid)
				If nRegSB1 == 0
					Help(Nil, Nil, "CSVPRD", Nil, "Produto "+AllTrim(xValor)+" nao localizado no cadastro de Produtos.", 1, 0)
					Return .F.
				Endif  
			Endif
			//oGrid:SetValue(cCpoSX3, xValor)
			oGrid:LoadValue(cCpoSX3, xValor)
		Next nY
	Next nX

	oGrid:GoLine(1)
	If oView <> Nil .And. oView:IsActive()
		oView:Refresh()
	EndIf

Return .T.


 /*/{Protheus.doc} ZFISF011Prd
	(long_description)
	@type  		Function
	@author 	DAC
	@since 		16/12/2026
	@version 	version
	@param 		param_name, param_type, param_descr
	@return 	return_var, return_type, return_description
	@project 	GAP806 - Pedido de Venda Perda em Estoque
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ZFISF011Prd(_cCodPrd, oGrid)
Local _cAliasPesq   := GetNextAlias()           As character
Local _nRegSB1		:= 0						As Numeric
        BeginSql Alias _cAliasPesq
            SELECT   COALESCE(SB1.R_E_C_N_O_, 0) AS NREGSB1
            FROM     %Table:SB1% SB1
            WHERE    SB1.%notDel% 
                AND  SB1.B1_FILIAL 	= %xFilial:SB1%
                AND  SB1.B1_COD 	= %Exp:_cCodPrd% 
        EndSql
		If (_cAliasPesq)->(!Eof())
			_nRegSB1 := (_cAliasPesq)->NREGSB1
			SB1->(Dbgoto(_nRegSB1))
			If !oGrid:GetStruct():HasField("D2_UM")
				oGrid:LoadValue("D2_UM"		, SB1->B1_UM)
			Endif
			If !oGrid:GetStruct():HasField("D2_CONTA")
				oGrid:LoadValue("D2_CONTA"	, SB1->B1_CONTA)
			Endif
			If !oGrid:GetStruct():HasField("D2_UM")
				oGrid:LoadValue("D2_ITEMCC"	, SB1->B1_ITEMCC)
			Endif
			If !oGrid:GetStruct():HasField("D2_CLVL")
				oGrid:LoadValue("D2_CLVL"	, SB1->B1_CLVL)
			Endif 
			//oGrid:LoadValue("D2_CCUSTO"	, )
		Endif  

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _nRegSB1
