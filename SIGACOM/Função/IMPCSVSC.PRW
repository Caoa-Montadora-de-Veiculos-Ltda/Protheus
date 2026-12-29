#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TOTVS.CH"

Static cErroRot

//-------------------------------------------------------------------
/*/{Protheus.doc} IMPCSV
Tela de importacao de arquivos CSV para geracao de Solicitacao de Compra.

@type       function
@author     Luciano Campos de Santana
@since      10/08/2021
@version    1.0
@return     Nil
@obs        Modificado para suportar importacao de arquivos CSV para geracao de 
			Solicitacao de Compra por lotes. 
			GAPID 00752 - Autor: Pedro Oliveira
/*/
//-------------------------------------------------------------------
USER FUNCTION IMPCSV()
	Local oDLG
	Local nBTOP
	Local bOK, bCANCEL, aBUTTONS
	Local cOALIAS
	Local cPICTA, cPICTB, cPICTC, cPICTD, cPICTE, cPICTF, cPICTG, cPICTH, cPICTI
	Local cMask
	Local nModOld := nModulo
	Local cModOld := cModulo

	Private cTipoImp, cClaImp, cDESCIMP, aTpNmImp, cFORNC1, cLOJAC1, cDESFOR, nQTDKIT, cUNIDREQ, cCODCOMPR, cMVTIPO, cMOEDAYF, nMOEDAC1, cCC, cMSG, cMARCA, lINVERTE, lMSErroAuto, aArqArq, ;
		aScInc, oLISTBOX, oOK, oNO, lFIRST, cFILSC1, cSC1SOLIC, cFabr, cFabrLoj, cFILVX5, cxSCDe, cxSCAte, cFile

	Private _cGrpMot := AllTrim(SuperGetMV("CMP_GRPMOT", , "2010022001")) // GAP474 - ANAPOLIS
	Private lAtuEst  := SuperGetMV("CAOA_C1ES", .F., .F.) // .T. forca a NAO atualizacao do estoque
	Private cMaskL   := "*.txt | *.txt"

	//- forca o ajuste de execucao do modulo
	nModulo := 2
	cModulo := "COM"

	cOALIAS     := ALIAS()
	nBTOP       := nMOEDAC1 := 0
	bOK         := {|| nBTOP := 1, IF(FVAL("bOKARQ"), oDLG:END(), nBTOP := 0)}
	bCANCEL     := {|| nBTOP := 0, oDLG:END()}
	aBUTTONS    := {{"LBTIK", {|| FVAL("MARCARQ")}, "Marca/Desmarca Todos"}}
	cFILSC1     := XFILIAL("SC1")
	cFILVX5     := XFILIAL("VX5")
	cSC1SOLIC   := CriaVar("C1_SOLICIT")
	cMask       := "Arquivos CSV" + "(*.CSV)|*.csv|"
	cMARCA      := GETMARK()
	lINVERTE    := .F.
	lMSErroAuto := .F.
	lFirst      := .T.
	aArqArq     := {}
	aScInc      := {}
	oOk         := LoadBitmap(GetResources(), "LBOK")
	oNo         := LoadBitmap(GetResources(), "LBNO")
	cMVTipo     := GETMV("MV_XTIPIMP", , "")
	cPICTA      := AVSX3("ZZ8_CODIGO", 6)
	cPICTB      := AVSX3("C1_UNIDREQ", 6)
	cPICTC      := AVSX3("C1_CODCOMP", 6)
	cPICTD      := AVSX3("C1_QUANT", 6)
	cPICTE      := AVSX3("A2_COD", 6)
	cPICTF      := AVSX3("A2_LOJA", 6)
	cPICTG      := AVSX3("YF_MOEDA", 6)
	cPICTH      := AVSX3("C1_MOEDA", 6)
	cPICTI      := AVSX3("C1_CC", 6)
	cTipoImp    := SPACE(LEN(ZZ8->ZZ8_CODIGO))
	cDESCIMP    := SPACE(LEN(ZZ8->ZZ8_DESC))
	cFORNC1     := SPACE(LEN(ZZ8->ZZ8_FORNEC))
	cLOJAC1     := SPACE(LEN(ZZ8->ZZ8_LOJA))
	cDESFOR     := SPACE(LEN(SA2->A2_NOME))
	nQTDKIT     := 1
	cUNIDREQ    := SPACE(LEN(SC1->C1_UNIDREQ))
	cCODCOMPR   := FVAL("BUSCA_COMPRADOR")
	cClaImp     := SPACE(LEN(ZZ8->ZZ8_TIPO))
	aTpNmImp    := ""
	cMOEDAYF    := SPACE(LEN(SYF->YF_MOEDA))
	cCC         := SPACE(LEN(SC1->C1_CC))

	If (AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
		cMsg := "Os layouts possiveis sao:" + CRLF + CRLF + ;
			"Kit: - 04 campos:" + CRLF + ;
			"Cod Prod, Quant, Vl Und, Proforma" + CRLF + CRLF + ;
			"Carro - 09 campos:" + CRLF + ;
			"Cod Base, Ano, Modelo, Opcional, Cor Int, Cor Ext, Quant, Vl Und, Proforma" + CRLF
	Else
		cMsg := "Os layouts possiveis sao:" + CRLF + CRLF + ;
			"Kit: - 04 campos:" + CRLF + ;
			"Cod Prod, Quant, Vl Und, Proforma" + CRLF + CRLF + ;
			"Carro - 09 campos:" + CRLF + ;
			"Cod Base, Ano, Modelo, Opcional, Cor Int, Cor Ext, Quant, Vl Und, Proforma" + CRLF + ;
			"Pecas Barueri - 07 campos:" + CRLF + ;
			"[01] Codigo, [02] Descricao, [03] Quantidade, [04] Pc Unitario,[05] Valor Total, [06] Data Receb(dd/mm/aaaa), [07] Num Pedido Fornecedor"
	EndIf

	cFabr := cFabrLoj := cxSCDe := cxSCAte := ""
	Aadd(aArqArq, {.F., ""})

	DEFINE MSDIALOG oDLG TITLE "Importacao de Arquivos CSV" FROM 0,0 TO 430,680 OF oMainWnd PIXEL

	@ 040,007 SAY "Tipo Importacao" PIXEL OF oDLG
	@ 050,007 MSGET cTipoImp PICTURE cPICTA VALID(FVAL("TIPOIMP")) F3 "ZZ8" SIZE 035,08 PIXEL OF oDLG
	@ 050,046 MSGET cDESCIMP PICTURE WHEN .F. SIZE 115,08 PIXEL OF oDLG

	@ 040,185 SAY "Unid. Requis." PIXEL OF oDLG
	@ 050,185 MSGET cUnidReq PICTURE cPICTB VALID(FVAL("UNIDREQ", cUnidReq)) F3 CpoRetF3("C1_UNIDREQ") SIZE 035,08 PIXEL OF oDLG

	@ 040,230 SAY "Comprador" PIXEL OF oDLG PIXEL
	@ 050,230 MSGET cCodCompr PICTURE cPICTC VALID(FVAL("CODCOMP", cCodCompr)) F3 "SY1" SIZE 035,08 PIXEL OF oDLG

	@ 040,270 SAY "Quant.Kit" PIXEL OF oDlg
	@ 050,270 MSGET nQtdKIT PICTURE cPICTD VALID(nQtdKIT > 0) WHEN xWhenKit(cTipoImp, cMVTipo) SIZE 035,08 PIXEL OF oDLG

	@ 070,007 SAY "Fornecedor" PIXEL OF oDlg
	@ 080,007 MSGET cFornC1 PICTURE cPICTE VALID(FVAL("FORNEC1")) F3 "SA2" SIZE 035,08 PIXEL OF oDlg

	@ 070,046 SAY "Lj" PIXEL OF oDlg
	@ 080,046 MSGET cLojaC1 PICTURE cPICTF VALID(FVAL("LOJAC1")) SIZE 015,08 PIXEL OF oDlg

	@ 070,066 SAY "Nome" PIXEL OF oDlg
	@ 080,066 MSGET cDesFor PICTURE WHEN .F. SIZE 115,08 PIXEL OF oDlg

	@ 070,185 SAY "Moeda" PIXEL OF oDlg
	@ 080,185 MSGET cMoedaYf PICTURE cPICTG VALID(FVAL("MOEDAC1")) F3 "SYF" SIZE 035,08 PIXEL OF oDlg

	@ 070,230 SAY "Moeda" PIXEL OF oDlg
	@ 080,230 MSGET nMoedaC1 PICTURE cPICTH WHEN .F. SIZE 25,08 PIXEL OF oDlg

	@ 070,275 SAY "Centro Custo" PIXEL OF oDlg
	@ 080,275 MSGET cCC PICTURE cPICTI VALID(FVAL("CC")) WHEN .T. F3 "CTT" SIZE 40,08 PIXEL OF oDlg

	@ 090,007 SAY "Selecione o arquivo a importar:" PIXEL OF oDLG
	Define SButton FROM 100,007 Type 14 Action (ApMsgInfo(cMsg, "IMPCSV"), cFile := cGetFile(cMask, "Selecione o arquivo a ser importado", 1, , .T.), If(cFile == "", .T., ATULIST()), oListBox:Refresh()) Enable Of oDlg Pixel

	@ 110,150 SAY "Lista de arquivos a importar:" PIXEL OF oDLG
	@ 120,007 LISTBOX oListBox Fields, HEADER "", "Nome do Arquivo CSV" SIZE 330,90 OF oDlg PIXEL ColSizes 10,320
	oListBox:SetArray(aArqArq)
	oListBox:bLine := {|| {IIf(aArqArq[oListBox:nAt, 1], oOk, oNo), aArqArq[oListBox:nAt][2]}}
	oListBox:BlDblClick := {|| aArqArq[oListBox:nAt, 1] := !aArqArq[oListBox:nAt, 1], oListBox:Refresh()}

	ACTIVATE MSDIALOG oDLG ON INIT ENCHOICEBAR(oDLG, bOK, bCANCEL, , aBUTTONS) CENTERED

	If nBTOP == 1
		If (AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
			FWMsgRun(, {|oSay| ImpCsv01(oSay) }, "Importacao CSV para Sol. Compra", "Aguarde...")
		Else
			FWMsgRun(, {|oSay| ImpCsv02(oSay) }, "Importacao CSV para Sol. Compra", "Aguarde...")
		EndIf
	EndIf

	If !EMPTY(cOALIAS)
		DBSELECTAREA(cOALIAS)
	EndIf

	//- restaura o modulo em uso
	nModulo := nModOld
	cModulo := cModOld

RETURN(NIL)

//-------------------------------------------------------------------
/*/{Protheus.doc} FVAL
Validacoes dos campos da tela e acoes auxiliares de marcacao de arquivos.

@type       function
@param      cP_ACAO, character, Acao/validacao a ser executada
@param      xVar, logical, Indica se deve atualizar campos dependentes
@param      yVar, character, Parametro auxiliar
@return     variant, Resultado da validacao
/*/
//-------------------------------------------------------------------
STATIC FUNCTION FVAL(cP_ACAO, xVar, yVar)
	Local cOALIAS
	Local lRET := .T.
	Local aORD
	Local nX
	Local cKSA2

	cOALIAS := ALIAS()
	cP_ACAO := IF(cP_ACAO == NIL, "", UPPER(cP_ACAO))
	xVar    := IF(xVar == NIL, .T., xVar)

	If cP_ACAO == "TIPOIMP"
		If EMPTY(cTipoImp)
			MSGINFO("Nenhum Tipo de Importacao selecionado!", "Atencao!")
			lRET := .F.
		Else
			aORD := {{ZZ8->(INDEXORD()), ZZ8->(RECNO())}, {SA2->(INDEXORD()), SA2->(RECNO())}}

			ZZ8->(DBSETORDER(1))
			If !ZZ8->(MSSEEK(fwXFILIAL("ZZ8") + cTipoImp))
				MSGINFO("Tipo de importacao Invalido !", "Atencao")
				lRET := .F.
			ElseIf xVar
				cDescImp := ZZ8->ZZ8_DESC
				cFornC1  := ZZ8->ZZ8_FORNEC
				cLojaC1  := ZZ8->ZZ8_LOJA
				cClaImp  := AllTrim(ZZ8->ZZ8_TIPO)
				SA2->(DBSETORDER(1))
				SA2->(MSSEEK(XFILIAL("SA2") + cFORNC1 + cLOJAC1))
				cDesFor  := SA2->A2_NOME
				nQtdKIT  := 1
			EndIf
			ZZ8->(DBSETORDER(aORD[1, 1])) ; ZZ8->(DBGOTO(aORD[1, 1]))
			SA2->(DBSETORDER(aORD[2, 1])) ; SA2->(DBGOTO(aORD[2, 1]))
		EndIf
	ElseIf cP_ACAO == "UNIDREQ"
		If Empty(cUnidReq)
			MSGINFO("Unidade Requisitante nao foi informada!", "Atencao!")
			lRET := .F.
		Else
			lRET := A110UnidReq(cUnidReq)
		EndIf
	ElseIf cP_ACAO == "BUSCA_COMPRADOR"
		aORD      := {{SY1->(INDEXORD()), SY1->(RECNO())}}
		cCODCOMPR := SPACE(LEN(SY1->Y1_COD))
		SY1->(DBSETORDER(1))
		If SY1->(MSSEEK(XFILIAL("SY1") + __cUserID))
			cCODCOMPR := SY1->Y1_COD
		EndIf
		SY1->(DBSETORDER(aORD[1, 1])) ; SY1->(DBGOTO(aORD[1, 1]))
		lRET := cCODCOMPR
	ElseIf cP_ACAO == "CODCOMP"
		If EMPTY(cCODCOMPR)
			MSGINFO("Codigo do comprador nao informado !", "Atencao")
			lRET := .F.
		Else
			lRET := A110CodCompr(cCodCompr)
		EndIf
	ElseIf cP_ACAO == "FORNEC1"
		aORD := {{SA2->(INDEXORD()), SA2->(RECNO())}}
		If Empty(cFornC1)
			MSGINFO("Nenhum Fornecedor selecionado!", "Atencao!")
			lRET := .F.
		Else
			cKSA2 := cFORNC1 + IF(!EMPTY(cLOJAC1), cLOJAC1, "")
			SA2->(DBSETORDER(1))
			If !(SA2->(MSSEEK(XFILIAL("SA2") + cKSA2)))
				MSGINFO("Fornecedor nao cadastrado!", "Atencao!")
				lRET := .F.
			Else
				cDesFor := SA2->A2_NOME
			EndIf
		EndIf
		SA1->(DBSETORDER(aORD[1, 1])) ; SA1->(DBGOTO(aORD[1, 1]))
	ElseIf cP_ACAO == "LOJAC1"
		aORD := {{SA2->(INDEXORD()), SA2->(RECNO())}}
		If Empty(cLOJAC1)
			MSGINFO("Nenhuma loja de Fornecedor selecionada!", "Atencao!")
			lRET := .F.
		Else
			cKSA2 := cFORNC1 + cLOJAC1
			SA2->(DBSETORDER(1))
			If !(SA2->(MSSEEK(XFILIAL("SA2") + cKSA2)))
				MSGINFO("Fornecedor nao cadastrado!", "Atencao!")
				lRET := .F.
			Else
				cDesFor := SA2->A2_NOME
			EndIf
		EndIf
		SA1->(DBSETORDER(aORD[1, 1])) ; SA1->(DBGOTO(aORD[1, 1]))
	ElseIf cP_ACAO == "MOEDAC1"
		aORD := {{SYF->(INDEXORD()), SYF->(RECNO())}}
		If Empty(cMoedaYF)
			MSGINFO("Moeda nao informada!", "Atencao!")
			lRET := .F.
		Else
			SYF->(DBSETORDER(1))
			If !(SYF->(MSSEEK(XFILIAL("SYF") + cMOEDAYF)))
				MSGINFO("Moeda nao encontrada!", "Atencao!")
				lRET := .F.
			Else
				nMoedaC1 := SYF->YF_MOEFAT
			EndIf
			If nMoedaC1 == 0
				MSGINFO("Moeda nao vinculada no SigaEIC!", "Atencao!")
				lRET := .F.
			EndIf
		EndIf
		SYF->(DBSETORDER(aORD[1, 1])) ; SYF->(DBGOTO(aORD[1, 1]))
	ElseIf cP_ACAO == "CC"
		If Empty(cCC)
			MSGINFO("O Centro de custo e obrigatorio e nao informado, verifique.", "Atencao!")
			lRET := .F.
		EndIf
	ElseIf cP_ACAO == UPPER("bOKARQ")
		If !FVAL("UNIDREQ", cUnidReq) .OR. ;
			!FVAL("CODCOMP", cCodCompr) .OR. ;
			!FVAL("TIPOIMP", .F.) .OR. ;
			!FVAL("MOEDAC1") .OR. ;
			!FVAL("FORNEC1")
			lRET := .F.
		Else
			lRET := .F.
			For nX := 1 To Len(aArqArq)
				If aArqArq[nX, 1]
					lRET := .T.
					EXIT
				EndIf
			Next nX
			If !lRET
				MSGINFO("Nenhum arquivo foi selecionado!", "Atencao!")
			EndIf
		EndIf
	ElseIf AllTrim(cP_ACAO) == "MARCARQ"
		For nX := 1 To Len(aArqArq)
			aArqArq[nX, 1] := !aArqArq[nX, 1]
		Next nX
	EndIf

	If !EMPTY(cOALIAS)
		DBSELECTAREA(cOALIAS)
	EndIf
RETURN(lRET)

//-------------------------------------------------------------------
/*/{Protheus.doc} xWhenKit
Habilita o campo Quant.Kit apenas para classes de importacao do tipo kit.

@type       function
@param      cTipoImp, character, Tipo de importacao
@param      cMVTipo, character, Tipos parametrizados em MV_XTIPIMP
@return     logical, .T. quando o campo deve ser habilitado
/*/
//-------------------------------------------------------------------
Static Function xWhenKit(cTipoImp, cMVTipo)
	Local cOALIAS := ALIAS()
	Local lRET    := .F.

	If cClaImp $ cMVTipo
		lRet := .T.
	EndIf

	If !EMPTY(cOALIAS)
		DBSELECTAREA(cOALIAS)
	EndIf
RETURN(lRET)

//-------------------------------------------------------------------
/*/{Protheus.doc} AtuList
Atualiza a lista de arquivos selecionados para importacao.

@type       function
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function AtuList()
	If lFirst
		aArqArq := {}
		lFirst  := .F.
	EndIf

	Aadd(aArqArq, {.T., cFile})
	oListBox:SetArray(aArqArq)
	oListBox:bLine := {|| {IIf(aArqArq[oListBox:nAt, 1], oOk, oNo), aArqArq[oListBox:nAt][2]}}
	oListBox:BlDblClick := {|| aArqArq[oListBox:nAt, 1] := !aArqArq[oListBox:nAt, 1], oListBox:Refresh()}
Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} fMontaCabSC1
Monta o array de cabecalho (aCab) para o MsExecAuto da SC1.

@type       function
@param      cNumSc, character, Numero da Solicitacao de Compra
@return     array, Estrutura do cabecalho da SC1
/*/
//-------------------------------------------------------------------
Static Function fMontaCabSC1(cNumSc)
	Local aCab := {}

	Aadd(aCab, {"C1_FILIAL"  , cFILSC1   , Nil}) // Filial
	Aadd(aCab, {"C1_NUM"     , cNumSc    , Nil}) // Num. da Solic.Compra
	Aadd(aCab, {"C1_EMISSAO" , dDataBase , Nil}) // Data Emissao
	Aadd(aCab, {"C1_TIPO"    , 0         , Nil}) // Tipo
	Aadd(aCab, {"C1_SOLICIT" , cSC1SOLIC , Nil}) // Solicitante
	Aadd(aCab, {"C1_UNIDREQ" , cUnidReq  , Nil}) // Unidade Requisitante
	Aadd(aCab, {"C1_CODCOMP" , cCodCompr , Nil}) // Comprador
	Aadd(aCab, {"C1_XTPIMP"  , cTipoImp  , Nil}) // Tipo Import
	Aadd(aCab, {"C1_XCLAIMP" , cClaImp   , Nil}) // Class.Import
	Aadd(aCab, {"C1_MOEDA"   , nMoedaC1  , Nil}) // Moeda
	aCab := FWVetByDic(aCab ,"SC1",.F.)
Return aCab

//-------------------------------------------------------------------
/*/{Protheus.doc} fAbreQryProd
Abre a query de validacao do produto/fabricante/cor, retornando o alias.

@type       function
@param      cProduto, character, Codigo do produto
@return     character, Alias da query aberta (necessario fechar pelo chamador)
/*/
//-------------------------------------------------------------------
Static Function fAbreQryProd(cProduto)
	Local cAliasQry := GetNextAlias()
	Local cA5Bloq   := ""
	Local aA5       := aClone(FWSX3Util():GetFieldStruct("A5_MSBLQL"))

	If Len(aA5) <> 0
		cA5Bloq := "AND SA5.A5_MSBLQL <> '1'"
	EndIf
	cA5Bloq := "%" + cA5Bloq + "%"

	BeginSql Alias cAliasQry
		SELECT B1_COD,
			B1_LOCREC,
			ISNULL(A5_FABR, ' ') A5_FABR,
			ISNULL(A5_FALOJA, ' ') A5_FALOJA,
			ISNULL(VV2_CORINT, ' ') VV2_CORINT
		FROM %TABLE:SB1% SB1
		LEFT JOIN %TABLE:SA5% SA5
				ON SA5.%NOTDEL%
			AND SA5.A5_FILIAL = %xFilial:SA5%
			AND SA5.A5_PRODUTO = SB1.B1_COD
			AND SA5.A5_FORNECE = %Exp:cFornC1%
			AND SA5.A5_LOJA = %Exp:cLojaC1%
			AND SA5.A5_FABR <> ' '
			%Exp:cA5Bloq%
		LEFT JOIN %TABLE:VV2% VV2
				ON VV2.%NOTDEL%
			AND VV2.VV2_FILIAL = %xFilial:VV2%
			AND VV2.VV2_PRODUT = SB1.B1_COD
		WHERE SB1.%NOTDEL%
			AND SB1.B1_FILIAL = %xFilial:SB1%
			AND SB1.B1_COD = %Exp:cProduto%
			AND SB1.B1_IMPORT = 'S'
	EndSql
Return cAliasQry

//-------------------------------------------------------------------
/*/{Protheus.doc} fMontaItemSC1
Monta o array de um item (aCpImp) para o MsExecAuto da SC1.

@type       function
@param      cNumIt, character, Numero do item
@param      cProduto, character, Codigo do produto (B1_COD)
@param      cLocal, character, Armazem (B1_LOCREC)
@param      nQtde, numeric, Quantidade
@param      nVlUnit, numeric, Valor unitario
@param      cAnoFab, character, Ano de fabricacao
@param      cAnoMod, character, Ano modelo
@param      cOpcion, character, Opcionais
@param      cCorInt, character, Cor interna
@param      cCorExt, character, Cor externa
@param      cProforma, character, Numero da proforma
@param      lAprov, logical, Grava C1_APROV = "B" quando .T.
@param      dDtEntr, date, Data de entrega/proforma (C1_DATPRF)
@param      lVetByDic, logical, Aplica FWVetByDic quando .T.
@return     array, Estrutura de um item da SC1
/*/
//-------------------------------------------------------------------
Static Function fMontaItemSC1(cNumIt, cProduto, cLocal, nQtde, nVlUnit, cAnoFab, cAnoMod, cOpcion, cCorInt, cCorExt, cProforma, lAprov, dDtEntr, lVetByDic)
	Local aCpImp := {}

	Default lAprov    := .F.
	Default dDtEntr   := CToD("")
	Default lVetByDic := .F.

	Aadd(aCpImp, {"C1_FILIAL"  , cFILSC1                          , Nil})   // Filial
	Aadd(aCpImp, {"C1_ITEM"    , cNumIt                           , Nil})   // Num. do Item
	Aadd(aCpImp, {"C1_FORNECE" , cFornC1                          , Nil})   // Fornecedor
	Aadd(aCpImp, {"C1_LOJA"    , cLojaC1                          , Nil})   // Loja
	Aadd(aCpImp, {"C1_PRODUTO" , cProduto                         , Nil})   // Produto
	Aadd(aCpImp, {"C1_LOCAL"   , cLocal                           , Nil})   // Armazem
	Aadd(aCpImp, {"C1_QUANT"   , nQtde                            , Nil})   // Quantidade
	Aadd(aCpImp, {"C1_FABR"    , cFabr                            , Nil})   // Fabricante
	Aadd(aCpImp, {"C1_FABRLOJ" , cFabrLoj                         , Nil})   // Loja Fabricante
	Aadd(aCpImp, {"C1_XTPIMP"  , Alltrim(cTipoImp)                , Nil}) // Tipo Import
	Aadd(aCpImp, {"C1_XCLAIMP" , Alltrim(cClaImp)                 , Nil}) // Class.Import
	Aadd(aCpImp, {"C1_XVLUNIT" , nVlUnit                          , Nil})   // Valor Unitario
	Aadd(aCpImp, {"C1_XCODCOM" , cCodCompr                        , Nil})   // Cod. Comprador
	Aadd(aCpImp, {"C1_OBS"     , "Sol. importada de arquivo csv." , Nil})   // Observacao
	Aadd(aCpImp, {"C1_ORIGEM"  , FunName()                        , Nil})   // Rotina Geradora
	Aadd(aCpImp, {"C1_MOEDA"   , nMoedaC1                         , ".T."}) // Moeda
	Aadd(aCpImp, {"C1_CC"      , cCC                              , Nil})   // Centro de Custo

	If lAprov
		Aadd(aCpImp, {"C1_APROV", "B", Nil}) // Aprovacao
	EndIf
	If !lAtuEst
		Aadd(aCpImp, {"C1_ESTOQUE", "N", Nil}) // Indica que NAO havera atualizacao de estoque
	EndIf
	If !EMPTY(cAnoFab)
		Aadd(aCpImp, {"C1_ANOFAB", cAnoFab, Nil}) // Ano Fabricacao
	EndIf
	If !EMPTY(cAnoMod)
		Aadd(aCpImp, {"C1_ANOMOD", cAnoMod, Nil}) // Ano Modelo
	EndIf
	If !EMPTY(cOpcion)
		Aadd(aCpImp, {"C1_OPCION", cOpcion, Nil}) // Opcionais
	EndIf
	If !EMPTY(cCorInt)
		Aadd(aCpImp, {"C1_CORINT", cCorInt, Nil}) // Cor Interna
	EndIf
	If !EMPTY(cCorExt)
		Aadd(aCpImp, {"C1_COREXT", cCorExt, Nil}) // Cor Externa
	EndIf
	If !EMPTY(cProforma)
		Aadd(aCpImp, {"C1_NR_PRO", cProforma, Nil}) // Proforma
	EndIf
	If !EMPTY(dDtEntr)
		Aadd(aCpImp, {"C1_DATPRF", dDtEntr, Nil}) // Data Proforma
	EndIf

	
	aCpImp := FWVetByDic(aCpImp, "SC1")
	
Return aCpImp

//-------------------------------------------------------------------
/*/{Protheus.doc} fExibeErros
Exibe em tela (e permite salvar) o relatorio de solicitacoes nao importadas.

@type       function
@param      aErros, array, Lista de erros {mensagem, produto}
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function fExibeErros(aErros)
	Local oDlgMemo
	Local oMemo
	Local oFont
	Local cTextoE := ""
	Local cFileL  := ""
	Local nX      := 0

	aSort(aErros, , , {|x, y| x[2] < y[2]})

	cTextoE := "Linha Produto" + CRLF
	cTextoE += "----- -------" + CRLF
	For nX := 1 To Len(aErros)
		cTextoE += aErros[nX, 1] + CRLF
	Next nX

	Define Font oFont Name "Mono AS" Size 5, 12
	DEFINE MSDIALOG oDlgMemo TITLE "Solicitacoes nao importadas!" FROM 3,0 TO 340,417 OF oMainWnd PIXEL
	@ 5,5 Get oMemo Var cTextoE Memo Size 200,145 Of oDlgMEMO Pixel
	oMemo:oFont := oFont
	Define SButton From 153,175 Type 1 Action oDlgMemo:End() Enable Of oDlgMemo Pixel
	Define SButton From 153,145 Type 13 Action (cFileL := cGetFile(cMaskL, "", , , .F., , .F.), If(cFileL == "", .T., MemoWrite(cFileL, cTextoE))) Enable Of oDlgMemo Pixel
	ACTIVATE MSDIALOG oDlgMemo CENTERED
Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} ImpCsv01
Processa a importacao dos arquivos CSV para a filial de Anapolis (kits/veiculos).

@type       function
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function ImpCsv01(oSay)
	Local nA, nB, nI
	Local cSep      := ";"
	Local oFile, cArq, aLinhas, aCpLn, nCp
	Local aErros    := {}
	Local aCab, aItem
	Local cNumSc, cNumIt, nCont
	Local lValid, lKit
	Local cProduto, cAnoFab, cAnoMod, cOpcion, cCorInt, cCorExt
	Local nQuant, nVlUnit, cProforma, cLErro
	Local cAliasQry
	Local nTotal, nQtde, nQtdMsg, nTotMsg
	Local cSimb
	oSay:cCaption := "Importacao CSV para Sol. Compra - iniciando..."
	ProcessMessages()
	If Vazio(cTipoImp) .OR. Vazio(cClaImp)
		ApMsgInfo("Tipo de importacao nao informado.", "IMPCSV")
		Return Nil
	EndIf
	If Empty(cCC)
		ApMsgInfo("O Centro de custo e obrigatorio e nao informado, verfique.", "IMPCSV")
		Return Nil
	EndIf

	For nA := 1 To Len(aArqArq)
		oSay:cCaption := "Processando arquivo " + AllTrim(Str(nA)) + " de " + AllTrim(Str(Len(aArqArq))) + "..."
		ProcessMessages()
		cArq := AllTrim(aArqArq[nA, 2])

		If !aArqArq[nA, 1] // processa somente arquivo marcado
			ApMsgInfo("O arquivo " + cArq + " esta desmarcado, nao sera avaliado.", "IMPCSV")
			Loop
		EndIf

		oFile := FWFileReader():New(cArq)
		If !oFile:Open()
			ApMsgStop("Nao foi possivel efetuar a leitura do arquivo." + cArq)
			Loop
		EndIf

		nCont   := nTotal := nQtdMsg := nTotMsg := 0
		cNumIt  := ""
		SC1->(DbSetOrder(1)) //C1_FILIAL+C1_NUM+C1_ITEM+C1_ITEMGRD
		cNumSc := GetSXENum("SC1","C1_NUM")
		While SC1->(DbSeek(xFilial("SC1") + cNumSc))
			ConfirmSX8()
			cNumSc := GetSXENum("SC1","C1_NUM")
		End		
		aCab    := fMontaCabSC1(cNumSc)
		aItem   := {}
		aErros  := {}

		aLinhas := oFile:GetAllLines()
		For nB := 1 To Len(aLinhas)
			oSay:cCaption := "Processando item " + AllTrim(Str(nB)) + " de " + AllTrim(Str(Len(aLinhas))) + "..."
			ProcessMessages()
			aCpLn := Separa(aLinhas[nB], cSep)

			nCp := 9
			If Len(aCpLn) < 9
				nCp := 4
			EndIf
			If Len(aCpLn) < nCp .OR. !WmsVlStr(aCpLn[nCp])
				Aadd(aErros, {"Arquivo: " + AllTrim(aArqArq[nA, 2]) + " invoice contem caracteres especiais na linha " + cValToChar(nB), ""})
				Loop
			EndIf

			lValid := .T.
			If Len(aCpLn) == 4 // Kits
				lKit      := .T.
				cProduto  := aCpLn[1]
				cAnoFab   := cAnoMod := cOpcion := cCorInt := cCorExt := ""
				nQuant    := Val(StrTran(aCpLn[2], ",", "."))
				nVlUnit   := Val(StrTran(aCpLn[3], ",", "."))
				cProforma := aCpLn[4]
			ElseIf Len(aCpLn) == 9 // Veiculos
				lKit      := .F.
				nQtdKIT   := 1
				cProduto  := AllTrim(aCpLn[1]) + AllTrim(aCpLn[4]) + AllTrim(aCpLn[5]) + AllTrim(aCpLn[6])
				cAnoFab   := aCpLn[2]
				cAnoMod   := aCpLn[3]
				cOpcion   := aCpLn[4]
				cCorInt   := aCpLn[5]
				cCorExt   := aCpLn[6]
				nQuant    := Val(StrTran(aCpLn[7], ",", "."))
				nVlUnit   := Val(StrTran(aCpLn[8], ",", "."))
				cProforma := aCpLn[9]
			Else
				lValid := .F.
				Aadd(aErros, {"Layout incorreto, verifique a quantidade de campos (4-Kits, 9-Veiculos)", ""})
			EndIf

			cLErro := STRZERO(nCont, 5) + " "
			If !lValid
				Loop
			EndIf

			cProduto  := AllTrim(STRTRAN(cProduto, "-", ""))
			cAliasQry := fAbreQryProd(cProduto)

			If (cAliasQry)->(EOF())
				lValid := .F.
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Produto nao cadastrado ou nao esta como importado !", AllTrim(cProduto)})
			EndIf
			If !Empty((cAliasQry)->A5_FABR)
				cFabr    := (cAliasQry)->A5_FABR
				cFabrLoj := (cAliasQry)->A5_FALOJA
			Else
				lValid := .F.
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Nao existe amarracao de fabricante ou o Produto esta Bloqueado . Fornecedor: " + cFornC1 + " - Loja: " + cLojaC1, AllTrim(cProduto)})
			EndIf
			If nQuant <= 0
				lValid := .F.
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Quantidade invalida", AllTrim(cProduto)})
			EndIf
			If nVlUnit <= 0
				lValid := .F.
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Preco unitario invalido", AllTrim(cProduto)})
			EndIf

			If !lKit
				If lValid
					lValid := .F.
					Do While !(cAliasQry)->(EOF())
						If AllTrim(cCorInt) == AllTrim((cAliasQry)->VV2_CORINT)
							lValid := .T.
							Exit
						EndIf
						(cAliasQry)->(dbSkip())
					EndDo
					If !lValid
						Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Modelo de Veiculo nao cadastrado ou " + ;
							"cor interna (" + cCORINT + ") invalida para este veiculo !", AllTrim(cProduto)})
					EndIf
				EndIf
				If !Empty(cCorInt)
					VX5->(dbSetOrder(1))
					If !(VX5->(dbSeek(cFILVX5 + "066" + cCorInt)))
						lValid := .F.
						Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Cor interna nao cadastrada: " + AllTrim(cCorInt), AllTrim(cProduto)})
					EndIf
				EndIf
				If !Empty(cCorExt)
					VX5->(dbSetOrder(1))
					If !(VX5->(dbSeek(cFILVX5 + "067" + cCorExt)))
						lValid := .F.
						Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Cor externa nao cadastrada: " + AllTrim(cCorExt), AllTrim(cProduto)})
					EndIf
				EndIf
				If !Empty(cOpcion)
					VX5->(dbSetOrder(1))
					If !(VX5->(dbSeek(cFILVX5 + "068" + cOpcion)))
						lValid := .F.
						Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Opcional nao cadastrado: " + AllTrim(cOpcion), AllTrim(cProduto)})
					EndIf
				EndIf
			EndIf

			//- Monta os itens para o MsExecAuto da SC
			If lValid
				If lKit
					nTotal := 1
					nQTde  := nQuant * nQtdKIT
				Else
					nTotal := nQuant
					nQTde  := 1
				EndIf

				For nI := 1 To nTotal
					nQtdMsg++
					nTotMsg += nVlUnit
					nCont++
					cNumIt := Strzero(nCont, 4)
					Aadd(aItem, fMontaItemSC1(cNumIt, (cAliasQry)->B1_COD, (cAliasQry)->B1_LOCREC, nQTde, nVlUnit, ;
						cAnoFab, cAnoMod, cOpcion, cCorInt, cCorExt, cProforma, .T.))
				Next nI
			EndIf
			(cAliasQry)->(DBCLOSEAREA())
		Next nB

		If Len(aErros) == 0 .AND. Len(aItem) > 0
			oSay:cCaption := "Processando SC " + AllTrim(Str(nA)) + " de " + AllTrim(Str(Len(aArqArq))) + "..."
			ProcessMessages()		
			fExecAutoSC1Lote(aCab, aItem, cNumSc, cLErro, cProduto, aErros,cNumSc)
		EndIf

		If Len(aErros) == 0
			FWAlertSuccess("SC Gerada Com Sucesso: " + cNumSC, "SC GERADA")

			If MsgYesNo("Deseja Imprimir o Relatorio?", "Deseja Imprimir o Relatorio?")
				U_RELIMPSC()
			ElseIf !Empty(cNumSC)
				cSimb := xSbMoed(nMoedaC1)
				AVISO("SC Gerada Com Sucesso", "SC              : " + cNumSC + CRLF + ;
					"Quant Itens     : " + AllTrim(Str(nQtdMsg)) + CRLF + ;
					"Total           : " + cSimb + " " + TRANSFORM(nTotMsg, PesqPict("SC1", "C1_XVLUNIT")) ;
					, {"Fechar"}, 3)
			EndIf
		Else
			fExibeErros(aErros)
		EndIf
	Next nA
RETURN(NIL)

//-------------------------------------------------------------------
/*/{Protheus.doc} ImpCsv02
Processa a importacao dos arquivos CSV para as demais filiais (kits/veiculos/pecas).

@type       function
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function ImpCsv02(oSay)
	Local nA, nB, nI
	Local cSep      := ";"
	Local oFile, cArq, aLinhas, aCpLn
	Local aErros    := {}
	Local aCab, aItem
	Local cNumSc, cNumIt, nCont
	Local lValid, lKit
	Local cProduto, cAnoFab, cAnoMod, cOpcion, cCorInt, cCorExt
	Local nQuant, nVlUnit, cProforma, cLErro, dDtEntr
	Local cAliasQry
	Local nTotal, nQtde, nQtdMsg, nTotMsg
	Local cSimb
	Local aRec      := {}
	Local nRec      := 0
	Local bErrBlq   := NIL
	Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT", , "2010022001"))
	Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC", , "2010033001"))

	Private lAutoErrNoFile := .T.

	cErroRot := ""
	oSay:cCaption := "Importacao CSV para Sol. Compra - iniciando..."
	ProcessMessages()

	//- Controle de erros de execucao
	bErrBlq := ErrorBlock({|e| CtlErrEx(e)})

	If Vazio(cTipoImp) .OR. Vazio(cClaImp)
		ApMsgInfo("Tipo de importacao nao informado.", "IMPCSV")
		Return Nil
	EndIf
	If Empty(cCC)
		ApMsgInfo("O Centro de custo e obrigatorio e nao informado, verfique.", "IMPCSV")
		Return Nil
	EndIf

	For nA := 1 To Len(aArqArq)		
		oSay:cCaption := "Processando arquivo " + AllTrim(Str(nA)) + " de " + AllTrim(Str(Len(aArqArq))) + "..."
		ProcessMessages()
		cArq := AllTrim(aArqArq[nA, 2])

		If !aArqArq[nA, 1] // processa somente arquivo marcado
			ApMsgInfo("O arquivo " + cArq + " esta desmarcado, nao sera avaliado.", "IMPCSV")
			Loop
		EndIf

		oFile := FWFileReader():New(cArq)
		If !oFile:Open()
			ApMsgStop("Nao foi possivel efetuar a leitura do arquivo." + cArq)
			Loop
		EndIf

		nCont   := nTotal := nQtdMsg := nTotMsg := 0
		cNumIt  := ""
		SC1->(DbSetOrder(1)) //C1_FILIAL+C1_NUM+C1_ITEM+C1_ITEMGRD
		cNumSc := GetSXENum("SC1","C1_NUM")
		While SC1->(DbSeek(xFilial("SC1") + cNumSc))
			ConfirmSX8()
			cNumSc := GetSXENum("SC1","C1_NUM")
		End
		aCab    := fMontaCabSC1(cNumSc)
		aItem   := {}
		aErros  := {}

		aLinhas := oFile:GetAllLines()
		For nB := 1 To Len(aLinhas)
			oSay:cCaption := "Processando item " + AllTrim(Str(nB)) + " de " + AllTrim(Str(Len(aLinhas))) + "..."
			ProcessMessages()
			aCpLn := Separa(aLinhas[nB], cSep)

			lValid := .T.
			If Len(aCpLn) == 4 .AND. (AllTrim(FWCodFil()) $ _cGrpMot) // Kits - Anapolis (GAP474)
				lKit      := .T.
				cProduto  := aCpLn[1]
				cAnoFab   := cAnoMod := cOpcion := cCorInt := cCorExt := ""
				nQuant    := Val(StrTran(aCpLn[2], ",", "."))
				nVlUnit   := Val(StrTran(aCpLn[3], ",", "."))
				cProforma := aCpLn[4]
			ElseIf Len(aCpLn) == 9 .AND. (AllTrim(FWCodFil()) $ _cGrpMot) // Veiculos - Anapolis (GAP474)
				lKit      := .F.
				nQtdKIT   := 1
				cProduto  := AllTrim(aCpLn[1]) + AllTrim(aCpLn[4]) + AllTrim(aCpLn[5]) + AllTrim(aCpLn[6])
				cAnoFab   := aCpLn[2]
				cAnoMod   := aCpLn[3]
				cOpcion   := aCpLn[4]
				cCorInt   := aCpLn[5]
				cCorExt   := aCpLn[6]
				nQuant    := Val(StrTran(aCpLn[7], ",", "."))
				nVlUnit   := Val(StrTran(aCpLn[8], ",", "."))
				cProforma := aCpLn[9]
			ElseIf Len(aCpLn) == 7 .AND. (AllTrim(FWCodFil()) $ _cGrpPec) // Pecas - Franco da Rocha (GAP474)
				lKit      := .F.
				cProduto  := aCpLn[1]
				nQuant    := Val(StrTran(aCpLn[3], ",", "."))
				nVlUnit   := Val(StrTran(aCpLn[4], ",", "."))
				dDtEntr   := Ctod(AllTrim(aCpLn[6]))
				cProforma := aCpLn[7]
			Else
				lValid := .F.
				Aadd(aErros, {"Layout incorreto na linha " + PadL(nB, 5, "0") + " Verifique a quantidade de campos (4-Kits, 9-Veiculos, 7-Pecas)", ""})
				Loop
			EndIf

			If !WmsVlStr(cProforma)
				Aadd(aErros, {"Arq: " + AllTrim(aArqArq[nA, 2]) + ", proforma: " + AllTrim(cProforma) + " contem caracteres especiais, linha " + cValToChar(nB), ""})
				Loop
			EndIf

			cLErro := STRZERO(nCont, 5) + " "

			If (AllTrim(FWCodFil()) $ _cGrpMot) // Anapolis (GAP474)
				cProduto := AllTrim(STRTRAN(cProduto, "-", ""))
			EndIf

			cAliasQry := fAbreQryProd(cProduto)

			If (cAliasQry)->(EOF())
				lValid := .F.
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Produto nao cadastrado ou nao esta como importado !", AllTrim(cProduto)})
			EndIf
			If !Empty((cAliasQry)->A5_FABR)
				cFabr    := (cAliasQry)->A5_FABR
				cFabrLoj := (cAliasQry)->A5_FALOJA
			Else
				lValid := .F.
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Nao existe amarracao de fabricante ou Produto esta Bloqueado. Fornecedor: " + cFornC1 + " - Loja: " + cLojaC1, AllTrim(cProduto)})
			EndIf
			If nQuant <= 0
				lValid := .F.
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Quantidade invalida", AllTrim(cProduto)})
			EndIf
			If nVlUnit <= 0
				lValid := .F.
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Preco unitario invalido", AllTrim(cProduto)})
			EndIf

			If !lKit
				If lValid
					lValid := .F.
					Do While !(cAliasQry)->(EOF())
						If AllTrim(cCorInt) == AllTrim((cAliasQry)->VV2_CORINT)
							lValid := .T.
							Exit
						EndIf
						(cAliasQry)->(dbSkip())
					EndDo
					If !lValid
						Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Modelo de Veiculo nao cadastrado ou cor interna (" + cCORINT + ") invalida para este veiculo !", AllTrim(cProduto)})
					EndIf
				EndIf
				If !Empty(cCorInt)
					VX5->(dbSetOrder(1))
					If !(VX5->(dbSeek(cFILVX5 + "066" + cCorInt)))
						lValid := .F.
						Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Cor interna nao cadastrada: " + AllTrim(cCorInt), AllTrim(cProduto)})
					EndIf
				EndIf
				If !Empty(cCorExt)
					VX5->(dbSetOrder(1))
					If !(VX5->(dbSeek(cFILVX5 + "067" + cCorExt)))
						lValid := .F.
						Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Cor externa nao cadastrada: " + AllTrim(cCorExt), AllTrim(cProduto)})
					EndIf
				EndIf
				If !Empty(cOpcion)
					VX5->(dbSetOrder(1))
					If !(VX5->(dbSeek(cFILVX5 + "068" + cOpcion)))
						lValid := .F.
						Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Opcional nao cadastrado: " + AllTrim(cOpcion), AllTrim(cProduto)})
					EndIf
				EndIf
			EndIf

			//- Monta os itens para o MsExecAuto da SC
			If lValid
				If !lKit
					nTotal := 1
					nQTde  := nQuant * nQtdKIT
				Else
					nTotal := nQuant
					nQTde  := 1
				EndIf

				For nI := 1 To nTotal
					nQtdMsg += nQTde
					nTotMsg += nQTde * nVlUnit
					nCont++
					cNumIt := Strzero(nCont, 4)
					Aadd(aItem, fMontaItemSC1(cNumIt, (cAliasQry)->B1_COD, (cAliasQry)->B1_LOCREC, nQTde, nVlUnit, ;
						cAnoFab, cAnoMod, cOpcion, cCorInt, cCorExt, cProforma, .F., dDtEntr, .T.))

					//- Coleta recnos do estoque (SB2) para eventual checagem de lock
					If !Vazio(Posicione("SB2", 1, FwXfilial("SB2") + (cAliasQry)->B1_COD + (cAliasQry)->B1_LOCREC, "SB2->B2_COD"))
						nRec := Posicione("SB2", 1, FwXfilial("SB2") + (cAliasQry)->B1_COD + (cAliasQry)->B1_LOCREC, "SB2->(Recno())")
						If nRec > 0
							Aadd(aRec, nRec)
						EndIf
					EndIf
				Next nI
			EndIf
			(cAliasQry)->(DBCLOSEAREA())
		Next nB

		If Len(aErros) == 0 .AND. Len(aItem) > 0
			oSay:cCaption := "Processando SC " + AllTrim(Str(nA)) + " de " + AllTrim(Str(Len(aArqArq))) + "..."
			ProcessMessages()		
			fExecAutoSC1Lote(aCab, aItem, cNumSc, cLErro, cProduto, aErros,cNumSc)

			//- Restaura o tratamento de erro e analisa se houve falha
			ErrorBlock(bErrBlq)
			If !Empty(cErroRot)
				FWAlertError("O Execauto retornou erro: " + cErroRot, "ERRO Execauto")
			EndIf
		EndIf

		If Len(aErros) == 0
			FWAlertSuccess("SC Gerada Com Sucesso: " + cNumSC, "SC GERADA")

			If MsgYesNo("Deseja Imprimir o Relatorio?", "Deseja Imprimir o Relatorio?")
				U_RELIMPSC()
			ElseIf !Empty(cNumSC)
				cSimb := xSbMoed(nMoedaC1)
				AVISO("SC Gerada Com Sucesso", "SC              : " + cNumSC + CRLF + ;
					"Quant Itens     : " + AllTrim(Str(nQtdMsg)) + CRLF + ;
					"Total           : " + cSimb + " " + TRANSFORM(nTotMsg, "@E 999,999,999.999999") ;
					, {"Fechar"}, 3)
			EndIf
		Else
			fExibeErros(aErros)
		EndIf
	Next nA
RETURN(NIL)

//-------------------------------------------------------------------
/*/{Protheus.doc} fExecAutoSC1Lote
Executa o MsExecAuto da MATA110 em lotes de itens para a mesma solicitacao de compra.

@type       function
@param      aCab, array, Cabecalho da SC1 para o ExecAuto
@param      aItem, array, Itens da SC1 para o ExecAuto
@param      cNumSc, character, Numero da solicitacao de compra
@param      cLErro, character, Prefixo da linha para mensagem de erro
@param      cProduto, character, Produto referencia para mensagem de erro
@param      aErros, array, Lista de erros da importacao (por referencia)
@param      nTamLote, numeric, Quantidade de itens por lote (default: MV CMP_LOTESC ou 100)
@return     logical, .T. quando todos os lotes foram processados com sucesso
/*/
//-------------------------------------------------------------------
Static Function fExecAutoSC1Lote(aCab, aItem, cNumSc, cLErro, cProduto, aErros,cNumSc)
	Local nIni      := 0
	Local nFim      := 0
	Local nI        := 0
	Local nCount    := 0
	Local nOpAuto   := 3
	Local aItemLote := {}
	Local aErroAuto := {}
	Local lErroLote := .F.
	Local lRet      := .T.
	Local nTamLote  := SuperGetMV("FS_N017521",.F.,150)
	nTamLote := If(nTamLote > 0, nTamLote, len(aItem))
	If Len(aItem) == 0
		Return .F.
	EndIf

	Private lMSHelpAuto     := .T.
	Private lAutoErrNoFile  := .T.
	
	For nIni := 1 To Len(aItem) Step nTamLote

		nFim      := Min(nIni + nTamLote - 1, Len(aItem))
		aItemLote := {}
		cErroRot  := ""

		For nI := nIni To nFim
			Aadd(aItemLote, aItem[nI])
		Next nI

		lMsErroAuto := .F.
		MsExecAuto({|v, x, y, z| MATA110(v, x, y, z)}, aCab, aItemLote, nOpAuto, .F.)

		If lMsErroAuto
			aErroAuto := GetAutoGRLog()
			For nCount := 1 To Len(aErroAuto)
				cErroRot += StrTran(StrTran(aErroAuto[nCount], "<", ""), "-", "") + " "
			Next nCount

			MostraErro(cErroRot)
			RollBackSx8()
			Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Inconsistencias na inclusao da solicitacao (lote " + ;
				cValToChar(Int((nIni - 1) / nTamLote) + 1) + ")", " "})
			lErroLote := .T.
			lRet      := .F.
			Exit
		EndIf

		nOpAuto := 4

	Next nIni

	If !lErroLote
		//- Utilizado no relatorio: cxSCDe e cxSCAte
		If Empty(cxSCDe)
			cxSCDe := cNumSc
		EndIf
		cxSCAte := cNumSc
		fGravaSC1(cNumSc, nMoedaC1, cTipoImp, cClaImp)
		ConfirmSX8()
		Aadd(aScInc, cNumSc)
	else
		SC1->(dbSetOrder(1))
		If SC1->(dbSeek(xFilial("SC1") + cNumSc))
			lMsErroAuto := .f.
			MsExecAuto({|v, x, y, z| MATA110(v, x, y, z)}, aCab, aItem, 5, .F.)
			If lMsErroAuto
				aErroAuto := GetAutoGRLog()
				For nCount := 1 To Len(aErroAuto)
					cErroRot += StrTran(StrTran(aErroAuto[nCount], "<", ""), "-", "") + " "
				Next nCount

				MostraErro(cErroRot)
				RollBackSx8()
				Aadd(aErros, {cLErro + AllTrim(cProduto) + " - Inconsistencias na exclusao da solicitacao (lote " + ;
					cValToChar(Int((nIni - 1) / nTamLote) + 1) + ")", " "})
				lErroLote := .T.
				lRet      := .F.			
			EndIf
		EndIf
	EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} fGravaSC1
Funcao auxiliar utilizada para atualizar algumas informacoes na SC1 apos sua inclusao.

@author     FSW - DWC Consult
@since      01/04/2019
@version    1.0
@param      cNum, character, Numero da solicitacao
@param      nMoeda, numeric, Codigo da moeda
@param      cTipoImp, character, Tipo de importacao
@param      cClaImp, character, Classe de importacao
@type       function
/*/
//-------------------------------------------------------------------
Static Function fGravaSC1(cNum, nMoeda, cTipoImp, cClaImp)
	Local aAreaSC1 := SC1->(GetArea())
	Local cChave   := xFilial("SC1") + PadR(cNum, TamSX3("C1_NUM")[1])

	// Chamado 001025: o MATA110 automatico nao grava o tipo de importacao (no aCab so le os
	// campos padrao da capa e, nos itens, o C1_XTPIMP tem X3_NIVEL 9, acima do nivel dos
	// usuarios) e devolve o C1_MOEDA zerado. Esta funcao e quem grava moeda, tipo e classe:
	// - a chave passa a ter o numero no tamanho do C1_NUM: com numero menor que o campo
	//   (ex.: SC "U" na PRJ) a comparacao exata do While falhava e nada era gravado;
	// - grava sempre, em todos os itens (antes so quando a moeda do 1o item divergia).
	SC1->(DbSetOrder(1))
	If SC1->(DbSeek(cChave))
		While SC1->(!EOF()) .AND. SC1->(C1_FILIAL + C1_NUM) == cChave
			RecLock("SC1",.F.)
				SC1->C1_MOEDA   := nMoeda
				SC1->C1_XTPIMP  := cTipoImp
				SC1->C1_XCLAIMP := cClaImp
			SC1->(MsUnlock())
			SC1->(DbSkip())
		EndDo
	EndIf

	RestArea(aAreaSC1)
Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} xSbMoed
Retorna o simbolo da moeda informada (MV_SIMBx).

@type       function
@param      nMoed, numeric, Codigo da moeda
@return     character, Simbolo da moeda
/*/
//-------------------------------------------------------------------
Static Function xSbMoed(nMoed)
	Local cRet   := ""
	Local cMVPar := "MV_SIMB" + AllTrim(Str(nMoed))

	cRet := AllTrim(SuperGetMv(cMVPar))
Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} zChkLock
Verifica se ha locks na tabela de estoque (SB2) para os produtos informados.

@type       function
@param      aRec, array, Lista de recnos da SB2
@return     logical, .T. se houver lock ativo
/*/
//-------------------------------------------------------------------
Static Function zChkLock(aRec)
	Local i     := 1
	Local j     := 1
	Local lLock := .T.
	Local lCont := .T.
	Local nCont := 0

	While lCont
		nCont++

		For i := 1 To 5
			If !lLock
				Exit
			EndIf

			lLock := u_ZGENLOCK("Lock SB2", "SB2", aRec)

			If lLock
				ProcRegua(3)
				For j := 1 To 3 // Reduzido de 10 para 3 segundos por nova tentativa
					IncProc(PadL(i, 2, "0") + " Ha itens em processamento, nova tentativa em " + PadL(3 - j, 2, "0"))
					Sleep(1000)
				Next j
			EndIf
		Next i

		//- Serao feitas 3 tentativas para verificar se a SB2 nao esta sendo utilizada
		If nCont < 3
			If lLock
				lCont := MsgYesNo("Existem itens com estoque em processamento, deseja tentar novamente? ", "Impcsv")
			Else
				lCont := .F.
			EndIf
		Else
			//- Apos as tentativas o processo sera abortado
			MsgStop("Existem itens com Estoque em processamento." + CRLF + "Processo sera Abortado." + CRLF + " contate o Administrador", "Impcsv")
			lCont := .F.
			lLock := .T.
		EndIf
	EndDo
Return lLock

//-------------------------------------------------------------------
/*/{Protheus.doc} GetTrace
Gera o arquivo de Log do Trace do DbAccess.

@author     Reinaldo Rabelo
@since      18/01/2024
@type       function
@param      nOp, numeric, Operacao (1-inicia, 3-finaliza)
@param      cLog, character, Identificador do log
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function GetTrace(nOp, cLog)
	Local cMessage := ""
	Local cArq     := "IMPCSVC_" + Dtos(Date()) + "_" + StrTran(Time(), ":")
	Local lTrace   := .T.

	DEFAULT cLog := FunName()
	DEFAULT nOp  := 0

	If lTrace // Variavel de controle para habilitar o log
		If nOp > 0 .And. nOp < 7
			Do Case
			Case nOp == 1
				//- Verifica se o SqlReplay esta implementado
				If TCSqlReplay(1, @cMessage) == .F.
					ConOut("Nao existe a implementacao")
					Return Nil
				EndIf

				//- Inicia o TCSqlReplay
				cMessage := "\temp\" + cArq + "_" + cLog + "_Trace.log"
				TCSqlReplay(2, @cMessage)

				cMessage := ""
				//- Verifica se foi iniciado
				If TCSqlReplay(4, @cMessage) == .T.
					ConOut("TCSqlReplay foi iniciado")
				EndIf

				//- Liga o log de rotinas internas da sessao ativa
				cMessage := "1"
				TCSqlReplay(6, @cMessage)
			Case nOp == 3
				//- Finaliza o TCSqlReplay
				TCSqlReplay(3, @cMessage)
			EndCase
		Else
			ConOut("Parametro invalido ")
		EndIf
	EndIf
Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} GetLog
Gera o arquivo de Log do Trace do DbAccess.

@author     Reinaldo Rabelo
@since      18/01/2024
@type       function
@param      cLog, character, Conteudo a ser gravado no log
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function GetLog(cLog)
	Local cArq   := "ZPECF013_" + Dtos(Date()) + "_" + StrTran(Time(), ":")
	Local lTrace := .T.

	DEFAULT cLog := ""

	If lTrace // Variavel de controle para habilitar o log
		MemoWrite("\temp\" + cArq + "_log.Log", cLog)
	EndIf
Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} CtlErrEx
Controle de erro do MsExecAuto.

@type       function
@author     Ronaldo Dantas
@since      21/01/2022
@version    1.0
@param      oErroArq, object, Objeto com o erro
@return     Nil
/*/
//-------------------------------------------------------------------
Static Function CtlErrEx(oErroArq)
	Local nI := 2

	If oErroArq:GenCode > 0
		cErroRot := "(" + AllTrim(Str(oErroArq:GenCode)) + ") : " + AllTrim(oErroArq:Description) + " | "
	EndIf

	Do While (!Empty(ProcName(nI)))
		cErroRot += Trim(ProcName(nI)) + "(" + AllTrim(Str(ProcLine(nI))) + ") | "
		nI++
	EndDo

	//- Caso seja falso positivo desarma a transacao
	If Intransact()
		cErroRot += "Transacao desarmada | "
		Disarmtransaction()
	EndIf

	BREAK
Return Nil
