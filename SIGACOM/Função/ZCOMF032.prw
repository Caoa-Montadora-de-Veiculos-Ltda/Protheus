#INCLUDE "totvs.ch"
#include "MSGRAPHI.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE 'FONT.CH'
#INCLUDE 'COLORS.CH'
#INCLUDE "rwmake.ch"
#INCLUDE "TBICONN.CH"
#Include "MSMGADD.CH"

/*/{Protheus.doc} ZCOMF032
@author A.Carlos
@since   20/10/2020
@version 2.0
@type function
@history
    v1.0 20/10/2020 A.Carlos    - Criacao - Browse recusa SC1
    v2.0 17/04/2026 R.Dantas    - Filtro multi-filial, comprador, data aprovacao,
                                  botoes REFRESH/PESQUISA, legenda VERDE,
                                  somente SC com C1_APROV='L' (aprovadas/liberadas)
/*/
User Function ZCOMF032()

	Local lMatA110	As Logical

	Private aCampos     := {}
	Private cArqTrb
	Private cIndice1    := ""
	Private cIndice2    := ""
	Private lMarcar     := .F.
	Private aSeek       := {}
	Private aFieFilter  := {}
	Private cQuery      := ""
	Private cAliasSQL   := GetNextAlias()
	Private oBrowse     := Nil
	Private cCadastro   := "Recusa de Solicitacao de Compras"
	Private aParamBox   := {}
	Private aRetPer     := {}
	Private cAliasSC    := 'TRB'
	Private oDlg
	Private nPasso      := 0
	Private lRet        := .T.
	Private _cNomeUs    := cUserName
	Private _cCodUs     := __cUserId
	Private _Vez        := 1
	Private _DesMot     := ""
	Private _cMail      := ""
	Private _cAssu      := "Recusa de Solicitacao de Compras "
	Private _cRot       := "ZCOMF032"
	// Filtros armazenados para reuso em REFRESH e Popular_Temporaria
	Private cFilDe      := Space(GetSx3Cache("C1_FILIAL","X3_TAMANHO"))
	Private cFilAte     := Replicate("Z", GetSx3Cache("C1_FILIAL","X3_TAMANHO"))
	Private cSCDe       := Space(6)
	Private cSCAte      := Replicate("Z", 6)
	Private cFProduto   := Space(GetSx3Cache("B1_COD","X3_TAMANHO"))
	Private cFSolicit   := Space(GetSx3Cache("C1_SOLICIT","X3_TAMANHO"))
	Private cFComprad   := Space(GetSx3Cache("C1_CODCOMP","X3_TAMANHO"))
	Private dDtAproDe   := CtoD("")
	Private dDtAproAte  := CtoD("")
	Private oTmpTab1
	Private aInd1		:= {}	as Array

	If !(U_ZGENUSER(RetCodUsr() ,"ZCOMF032" ,.T.))
		Return Nil
	EndIf

	While .T.	// ID239
		If Select((cAliasSQL)) > 0
			(cAliasSQL)->(DbCloseArea())
		EndIf

		If (lMatA110 := FwIsInCallStack("MATA110"))
			cQuery := ZCOMF032Q(.T.)
		Else
			If !ZCOMF032F()
				Return Nil
			EndIf
			cQuery := ZCOMF032Q(.F.)
		EndIf

		cQuery := ChangeQuery(cQuery)
		DbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasSQL, .T., .T.)

		DbSelectArea((cAliasSQL))
		(cAliasSQL)->(dbGoTop())

		If !(cAliasSQL)->(Eof())

			AAdd(aCampos,{"TR_OK"     ,"C",002,0})
			AAdd(aCampos,{"TR_FILIAL" ,"C",TamSx3("C1_FILIAL")[1],0})
			AAdd(aCampos,{"TR_SC"     ,"C",006,0})
			AAdd(aCampos,{"TR_ITEM"   ,"C",004,0})
			AAdd(aCampos,{"TR_PRODUTO","C",TamSx3("B1_COD")[1],0})
			AAdd(aCampos,{"TR_DESCR"  ,"C",040,0})
			AAdd(aCampos,{"TR_EMISSAO","D",008,0})
			AAdd(aCampos,{"TR_CODSOLI","C",006,0})
			AAdd(aCampos,{"TR_SOLICIT","C",025,0})
			AAdd(aCampos,{"TR_COMPRAD","C",003,0})
			AAdd(aCampos,{"TR_NOMCOMP","C",025,0})
			AAdd(aCampos,{"TR_DTAPRO" ,"D",008,0})

			AAdd(aInd1, {"TR_FILIAL"})			//000816
			AAdd(aInd1, {"TR_SC","TR_ITEM"})
			AAdd(aInd1, {"TR_PRODUTO"})
			AAdd(aInd1, {"TR_DESCR"})			//ID239 - NOVAS BUSCAS
			AAdd(aInd1, {"TR_EMISSAO"})		//ID239 - NOVAS BUSCAS
			AAdd(aInd1, {"TR_CODSOLI"})
			AAdd(aInd1, {"TR_SOLICIT"})		//ID239 - NOVAS BUSCAS
			AAdd(aInd1, {"TR_COMPRAD"})
			AAdd(aInd1, {"TR_NOMCOMP"})		//ID239 - NOVAS BUSCAS
			AAdd(aInd1, {"TR_DTAPRO"})			//ID239 - NOVAS BUSCAS
			U_CriaTabelaTemp(@oTmpTab1, "TRB", aCampos, aInd1)

			(cAliasSQL)->(dbGoTop())
			Popular_Temporaria(.F.)

			TRB->(DbGoTop())
			If TRB->(!Eof())

				aAdd(aSeek,{"Filial"		,{{"","C",TamSx3("C1_FILIAL")[1],0,RetTitle("C1_FILIAL"),PesqPict("SC1", "C1_FILIAL")}} })
				aAdd(aSeek,{"SC"			,{{"","C", 006, 000, "SOLICITACAO", "@!" }} })
				aAdd(aSeek,{"Produto"		,{{"","C",TamSx3("C1_PRODUTO")[1],0,RetTitle("C1_PRODUTO"),PesqPict("SC1", "C1_PRODUTO")}} })
				aAdd(aSeek,{"Desc.Produto"	,{{"","C",TamSx3("C1_DESCRI")[1],0,RetTitle("C1_DESCRI"),PesqPict("SC1", "C1_DESCRI")}} })
				aAdd(aSeek,{"Emissão"		,{{"","D",TamSx3("C1_EMISSAO")[1],0,RetTitle("C1_EMISSAO"),PesqPict("SC1", "C1_EMISSAO")}} })
				aAdd(aSeek,{"Solicitante"   ,{{"","C",TamSx3("C1_CODCOMP")[1],0,RetTitle("C1_CODCOMP"),PesqPict("SC1", "C1_CODCOMP")}} })
				aAdd(aSeek,{"Nome Solicit"  ,{{"","C",TamSx3("C1_NOMCOMP")[1],0,RetTitle("C1_NOMCOMP"),PesqPict("SC1", "C1_NOMCOMP")}} })
				aAdd(aSeek,{"Comprador"	    ,{{"","C",TamSx3("C1_CODCOMP")[1],0,RetTitle("C1_CODCOMP"),PesqPict("SC1", "C1_CODCOMP")}} })
				aAdd(aSeek,{"Nome Comprador",{{"","C",TamSx3("C1_NOMCOMP")[1],0,RetTitle("C1_NOMCOMP"),PesqPict("SC1", "C1_NOMCOMP")}} })
				aAdd(aSeek,{"Data Aprovação",{{"","D",TamSx3("C1_XDTLIBE")[1],0,RetTitle("C1_XDTLIBE"),PesqPict("SC1", "C1_XDTLIBE")}} })

				oBrowse := FWMarkBrowse():New()
				oBrowse:SetDescription(cCadastro)
				oBrowse:SetAlias("TRB")
				oBrowse:SetFieldMark("TR_OK")
				oBrowse:oBrowse:SetDBFFilter(.F.)
				oBrowse:oBrowse:SetUseFilter(.T.)
				oBrowse:oBrowse:SetFixedBrowse(.T.)
				oBrowse:SetWalkThru(.F.)
				oBrowse:SetAmbiente(.T.)
				oBrowse:SetTemporary(.T.)
				oBrowse:oBrowse:SetSeek(.T.,aSeek)
				oBrowse:oBrowse:SetFilterDefault("")
				oBrowse:oBrowse:SetFieldFilter(aFieFilter)
				oBrowse:DisableDetails()

				// Legenda VERDE - Solicitacao Pendente (Aprovada/Liberada - C1_APROV='L')
				oBrowse:AddLegend("!Empty(TRB->TR_SC)", "GREEN", "Solicitacao Pendente (Aprovada)")

				oBrowse:SetColumns(ZCOMF032T("TR_FILIAL" ,"Filial"       ,02,"@!"  ,0,TamSx3("C1_FILIAL")[1],0))
				oBrowse:SetColumns(ZCOMF032T("TR_SC"     ,"Solicitacao"  ,03,"@!"  ,0,006,0))
				oBrowse:SetColumns(ZCOMF032T("TR_ITEM"   ,"Item"         ,04,"@!"  ,1,004,0))
				oBrowse:SetColumns(ZCOMF032T("TR_PRODUTO","Produto"      ,05,"@!"  ,1,006,0))
				oBrowse:SetColumns(ZCOMF032T("TR_DESCR"  ,"Descricao"    ,06,"@!"  ,1,040,0))
				oBrowse:SetColumns(ZCOMF032T("TR_EMISSAO","Emissao"      ,07,"D"   ,1,008,0))
				oBrowse:SetColumns(ZCOMF032T("TR_CODSOLI","Cod.Solicit"  ,08,"@!"  ,1,006,0))
				oBrowse:SetColumns(ZCOMF032T("TR_SOLICIT","Solicitante"  ,09,"@!"  ,1,025,0))
				oBrowse:SetColumns(ZCOMF032T("TR_COMPRAD","Comprador"    ,10,"@!"  ,1,003,0))
				oBrowse:SetColumns(ZCOMF032T("TR_NOMCOMP","Nome Comprad" ,11,"@!"  ,1,025,0))
				oBrowse:SetColumns(ZCOMF032T("TR_DTAPRO" ,"Dt.Aprovacao" ,12,"D"   ,1,008,0))

				oBrowse:AddButton("Recusar Item..."  ,{ || ZCOMF032G() },,,, .F., 2)
				oBrowse:AddButton("Pesquisa"         ,{ || ZCOMF032P() },,,, .F., 2)
				oBrowse:AddButton("Refresh"          ,{ || ZCOMF032R() },,,, .F., 2)

				oBrowse:bAllMark := { || ZCOMF032I(oBrowse:Mark(), lMarcar := !lMarcar), oBrowse:Refresh(.T.) }
				oBrowse:Activate()
				oBrowse:oBrowse:Setfocus()

			Else
				Alert("Não existem solicitações para o processamento com os parâmetros informados, revise os parâmetros!.")
				Return
			EndIf
			If ValType(oTmpTab1) ==	"O"
				oTmpTab1:Delete() //Exclui a temporária
			EndIf
			Exit
		Else
			Alert("Não existem solicitações para o processamento com os parâmetros informados, revise os parâmetros!.")
			If lMatA110
				Exit
			EndIf
		EndIf
	EndDo

Return(.T.)

/*
=====================================================================================
Programa.:  ZCOMF032F
Autor.....:  R.Dantas - v2.0
Descricao:  Janela de filtro inicial de pesquisa (multi-filial)
=====================================================================================
*/
Static Function ZCOMF032F()
	Local lOk       := .F.

	aParamBox := {}
	aRetPer   := {}

	aAdd(aParamBox,{ 1, "Filial De       ", cFilDe   , "!@",  ".T.", "SM0", ".T.", 80,     .F.})
	aAdd(aParamBox,{ 1, "Filial Ate      ", cFilAte  , "!@",  ".T.", "SM0", ".T.", 80,     .T.})
	aAdd(aParamBox,{ 1, "Solicitacao De  ", cSCDe    , "!@",  ".T.", "SC1", ".T.", 25,      .F.})
	aAdd(aParamBox,{ 1, "Solicitacao Ate ", cSCAte   , "!@",  ".T.", "SC1", ".T.", 25,      .T.})
	aAdd(aParamBox,{ 1, "Produto         ", cFProduto, "!@",  ".T.", "SB1", ".T.", 50,      .F.})
	aAdd(aParamBox,{ 1, "Comprador       ", cFComprad, "!@",  ".T.", "SY1", ".T.", 40,      .F.})
	aAdd(aParamBox,{ 1, "Solicitante     ", cFSolicit, "!@",  ".T.", "SAI", ".T.", 80,      .F.})
	aAdd(aParamBox,{ 1, "Dt.Aprov. De    ", dDtAproDe , "@D", ".T.", ""   , ".T.", 80,     .F.})
	aAdd(aParamBox,{ 1, "Dt.Aprov. Ate   ", dDtAproAte, "@D", ".T.", ""   , ".T.", 80,     .T.})

	If (lOk := ParamBox(aParamBox  , "Parâmetros de Pesquisa"  , @aRetPer,,,.T.,,,,"ZCOMF032",.T.,.T.))
		cFilDe    := MV_PAR01
		cFilAte   := MV_PAR02
		cSCDe     := MV_PAR03
		cSCAte    := MV_PAR04
		cFProduto := MV_PAR05
		cFSolicit := MV_PAR07
		cFComprad := MV_PAR06
		dDtAproDe := MV_PAR08
		dDtAproAte:= MV_PAR09
	EndIf

Return lOk

/*
=====================================================================================
Programa.:  ZCOMF032Q
Autor.....:  R.Dantas - v2.0
Descricao:  Monta query da SC1 - somente itens aprovados/liberados (C1_APROV='L')
            lInterna=.T. quando chamado dentro do MATA110
=====================================================================================
*/
Static Function ZCOMF032Q(lInterna)
	Local cQry     := ""
	Local nTamFil  := TamSx3("C1_FILIAL")[1]
	Local cFDePad  := PADR(AllTrim(cFilDe),  nTamFil)
	Local cFAtePad := PADR(AllTrim(cFilAte), nTamFil)

	//C1_DTAPRO

	cQry := " SELECT C1_FILIAL FILIAL, C1_NUM SC, C1_ITEM ITEM,"        + CRLF
	cQry += "        C1_PRODUTO PRODUTO, C1_DESCRI DESCR,"              + CRLF
	cQry += "        C1_EMISSAO EMISSAO, C1_SOLICIT SOLICIT,"           + CRLF
	cQry += "        C1_XCODCOM COMPRAD, C1_XDTLIBE DTAPRO"             + CRLF	// ID239
	cQry += " FROM " + RetSQLName('SC1') + " C1"                        + CRLF
	cQry += " WHERE C1.D_E_L_E_T_ = ' '"                                + CRLF
	//Id 864 - Adiciona	do filtro para Solicitação Pendente ou Solicitação com Produto de Importação
	cQry += " AND ((C1_QUJE = 0 AND C1_COTACAO = ' ' AND C1_APROV IN (' ', 'L') AND C1_XCPARCE = ' ') " + CRLF //Solicitação Pendente
	cQry += " OR (C1_QUJE = 0 AND C1_COTACAO <> ' ' AND C1_IMPORT = 'S' AND C1_APROV IN (' ', 'L'))) " + CRLF //SC com Produto Importado

	If lInterna
		cQry += " AND C1.C1_FILIAL = '" + FWxFilial('SC1') + "'"        + CRLF
		cQry += " AND C1.C1_NUM = '" + SC1->C1_NUM + "'"                + CRLF
	Else
		cQry += " AND C1.C1_FILIAL BETWEEN '" + cFDePad + "' AND '" + cFAtePad + "'" + CRLF
		cQry += " AND C1.C1_NUM BETWEEN '" + cSCDe + "' AND '" + cSCAte + "'"        + CRLF
		If !Empty(AllTrim(cFProduto))
			cQry += " AND C1.C1_PRODUTO = '" + AllTrim(cFProduto) + "'"   + CRLF
		EndIf
		If !Empty(AllTrim(cFSolicit))
			cQry += " AND C1.C1_USER = '" + AllTrim(cFSolicit) + "'"      + CRLF
		EndIf
		If !Empty(AllTrim(cFComprad))
			cQry += " AND C1.C1_XCODCOM = '" + AllTrim(cFComprad) + "'"   + CRLF	//ID239
		EndIf
		If !Empty(dDtAproDe)
			cQry += " AND C1.C1_XDTLIBE >= '" + DTOS(dDtAproDe) + "'"     + CRLF
		EndIf
		If !Empty(dDtAproAte)
			cQry += " AND C1.C1_XDTLIBE <= '" + DTOS(dDtAproAte) + "'"    + CRLF
		EndIf
	EndIf

	cQry += " ORDER BY 1, 2, 3"                                        + CRLF

Return cQry


/*
=====================================================================================
Programa.:  ZCOMF032R - Refresh
Autor.....:  R.Dantas - v2.0
Descricao:  Atualiza os registros sem fechar a rotina (mesmos filtros)
=====================================================================================
*/
Static Function ZCOMF032R()
	Popular_Temporaria()
	TRB->(DbGoTop())
	oBrowse:Refresh(.T.)
Return(.T.)


/*
=====================================================================================
Programa.:  ZCOMF032P - Nova Pesquisa
Autor.....:  R.Dantas - v2.0
Descricao:  Reabre o filtro de pesquisa e recarrega os dados
=====================================================================================
*/
Static Function ZCOMF032P()
	If ZCOMF032F()
		Popular_Temporaria()
		TRB->(DbGoTop())
		oBrowse:Refresh(.T.)
	EndIf
Return(.T.)


/*
=====================================================================================
Programa.:  Popular_Temporaria
Autor....:  A. Oliveira / R.Dantas v2.0
Descricao:  Repopula tabela temporaria TRB (usada por REFRESH e PESQUISA)
=====================================================================================
*/
Static Function Popular_Temporaria(lRefresh)
	Local cQryP  := ""
	Local cAlSQL

	Default lRefresh := .T.

	If lRefresh
		If ValType(oTmpTab1)	==	"O"
			oTmpTab1:Delete() //Exclui a temporária
		EndIf
		U_CriaTabelaTemp(@oTmpTab1, "TRB", aCampos, aInd1)

		cQryP := ZCOMF032Q(FWIsInCallStack("MATA110"))
		cQryP := ChangeQuery(cQryP)
		cAlSQL := GetNextAlias()
		DbUseArea(.T., "TOPCONN", TcGenQry(,,cQryP), cAlSQL, .T., .T.)
		DbSelectArea((cAlSQL))
		(cAlSQL)->(dbGoTop())

	Else
		cAlSQL := cAliasSQL
	EndIf

	(cAlSQL)->(dbGoTop())
	While (cAlSQL)->(!Eof())
		Grv_TRB_TR(cAlSQL)
		(cAlSQL)->(DbSkip())
	EndDo

	(cAlSQL)->(DbCloseArea())

Return(.T.)


/*
=====================================================================================
Programa.:  ZCOMF032I
Autor....:  A. Oliveira
Descricao:  Marca/desmarca todos os registros do grid
=====================================================================================
*/
Static Function ZCOMF032I(cMarca,lMarcar)
	Local aAreaINV := (cAliasSC)->(GetArea())

	dbSelectArea(cAliasSC)
	(cAliasSC)->(dbGoTop())
	While !(cAliasSC)->(Eof())
		RecLock((cAliasSC), .F.)
		(cAliasSC)->TR_OK := IIf(lMarcar, cMarca, '  ')
		MsUnlock()
		(cAliasSC)->(dbSkip())
	EndDo
	RestArea(aAreaINV)

Return(.T.)


/*
=====================================================================================
Programa.:  ZCOMF032T
Autor....:  A. Oliveira
Descricao:  Cria colunas do grid
=====================================================================================
*/
Static Function ZCOMF032T(cCampo,cTitulo,nArrData,cPicture,nAlign,nSize,nDecimal)
	Local aColumn
	Local bData      := {||}
	Default nAlign   := 1
	Default nSize    := 20
	Default nDecimal := 0
	Default nArrData := 0

	If nArrData > 0
		bData := &("{||" + cCampo +"}")
	EndIf

	aColumn := {cTitulo,bData,,cPicture,nAlign,nSize,nDecimal,.F.,{||.T.},.F.,{||.T.},NIL,{||.T.},.F.,.F.,{}}

Return {aColumn}


/*
=====================================================================================
Programa.:  ZCOMF032G
Autor....:  A. Oliveira / R.Dantas v2.0
Descricao:  Recusa SC - atualizado para multi-filial (usa TR_FILIAL no seek)
=====================================================================================
*/
Static Function ZCOMF032G()
	Local nJanAltu  := 430
	Local nJanLarg  := 650
	Local lOk       := .F.
	Local cNum      := ""
	Local cFilSC    := ""
	Local cItem     := ""
	Local cProduto  := ""
	Local cDesc     := ""
	Local dEmis     := STOD("")
	Local cSolic    := ""
	Local cObs      := ""
	Local OObs
	Local cMotivo   := ""
	Local aMotivo   := {}
	Local oMotivo
	Local ny
	Local i
	Local aSizeAut  := MsAdvSize(,.F.,400)
	Private aRadio      := {}
	Private _aObsQ      := {}
	Private cEnvMail    := {}
	Private _aArea      := GetArea()
	Private cMail       := .F.

	aObjects := {}
	AAdd(aObjects, { 0,    41, .T., .F. })
	AAdd(aObjects, { 100, 100, .T., .T. })
	AAdd(aObjects, { 0,    75, .T., .F. })
	aInfo   := { aSizeAut[ 1 ], aSizeAut[ 2 ], aSizeAut[ 3 ], aSizeAut[ 4 ], 3, 3 }
	aPosObj := MsObjSize(aInfo, aObjects)
	aPosGet := MsObjGetPos(aSizeAut[3]-aSizeAut[1],305,;
		{{10,40,95,140,200,234,268,200,225,260,285,260},;
		{10,40,111,140,223,268,63},;
		{5,70,160,205,295},;
		{6,34,200,215},;
		{6,34,80,113,160,185},;
		{6,34,245,268,260},;
		{10,50,150,190},;
		{273,130,190},;
		{8,45,80,103,139,173,200,235,270},;
		{133,190,144,190,289,293},;
		{142,293,140},;
		{9,47,188,148,9,146} })

	// Carrega tabela de motivos SX5 tabela SA
	SX5->(DbSetOrder(1))
	SX5->(DbSeek(xFilial("SX5") + "SA"))
	If SX5->X5_TABELA == "SA"
		While !SX5->(EOF()) .AND. SX5->X5_TABELA == "SA"
			AADD(aMotivo, ALLTRIM(SX5->X5_CHAVE) + " - " + Alltrim(SX5->X5_DESCRI))
			SX5->(dbSkip())
		End
	Else
		Alert("Tabela de Motivos SA, nao encontrada na SX5!")
	EndIf

	TRB->(DbSetOrder(1))
	TRB->(DbGoTop())
	While !TRB->(Eof())

		If !Empty(TRB->TR_OK)

			If TRB->TR_FILIAL + TRB->TR_SC <> cFilSC + cNum

				cFilSC   := TRB->TR_FILIAL
				cNum     := TRB->TR_SC

				RecLock((cAliasSC), .F.)
				(cAliasSC)->TR_OK := '  '
				(cAliasSC)->(MsUnlock())

				cItem    := TRB->TR_ITEM
				cProduto := TRB->TR_PRODUTO
				cDesc    := TRB->TR_DESCR
				dEmis    := TRB->TR_EMISSAO
				cSolic   := TRB->TR_SOLICIT
				cMotivo  := ""
				cObs     := "Recusado por: " + _cCodUs + " - " + _cNomeUs + " Data: " + DTOC(Date()) + " Hora: " + Time()

				DEFINE MSDIALOG oDlgSCt TITLE "Recusa Solicitacao" FROM 000, 000 TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL

				@ 016,007 SAY "N.Solicitacao"  OF oDlgSCt PIXEL SIZE 031,006
				@ 013,060 MSGET cNum     PICTURE PesqPict('SC1','C1_NUM')     When .F. OF oDlgSCt PIXEL SIZE 031,006

				@ 036,007 SAY "Item"         OF oDlgSCt PIXEL SIZE 042,006
				@ 033,060 MSGET cItem    PICTURE PesqPict('SC1','C1_ITEM')    When .F. OF oDlgSCt PIXEL SIZE 031,006

				@ 056,007 SAY "Produto"      OF oDlgSCt PIXEL SIZE 031,006
				@ 053,060 MSGET cProduto PICTURE PesqPict('SC1','C1_PRODUTO') When .F. OF oDlgSCt PIXEL SIZE 100,006

				@ 076,007 SAY "Descricao"    OF oDlgSCt PIXEL SIZE 042,006
				@ 073,060 MSGET cDesc    PICTURE PesqPict('SC1','C1_DESCRI')  When .F. OF oDlgSCt PIXEL SIZE 130,006

				@ 096,007 SAY "Emissao"      OF oDlgSCt PIXEL SIZE 050,006
				@ 093,060 MSGET dEmis    PICTURE PesqPict('SC1','C1_EMISSAO') When .F. OF oDlgSCt PIXEL SIZE 040,006

				@ 116,007 SAY "Solicitante"  OF oDlgSCt PIXEL SIZE 036,006
				@ 113,060 MSGET cSolic   PICTURE PesqPict('SC1','C1_SOLICIT') When .F. OF oDlgSCt PIXEL SIZE 050,006

				@ 136,007 SAY "Motivo"       OF oDlgSCt PIXEL SIZE 050,006
				@ 133,060 MSCOMBOBOX oMotivo VAR cMotivo ITEMS aMotivo SIZE 200,006 PIXEL OF oDlgSCt

				@ 156,007 SAY "Observacao"   OF oDlgSCt PIXEL SIZE 050,006
				@ 153,060 GET OObs VAR cObs MEMO SIZE 240,026 Valid !Empty(cObs) .and. Len(AllTrim(cObs)) >= 06 when .T. PIXEL OF ODLG

				@ 190, 170 BUTTON oBtnOk   PROMPT "Confirmar" SIZE 60, 014 OF oDlgSCt ACTION (lOk := .T., oDlgSCt:End()) PIXEL
				@ 190, 240 BUTTON oBtnSair PROMPT "Sair"      SIZE 60, 014 OF oDlgSCt ACTION (lOk := .F., oDlgSCt:End()) PIXEL

				ACTIVATE MSDIALOG oDlgSCt CENTERED

				_DesMot := cMotivo

				If lOk .AND. !Empty(cObs)
					Grv_SC(cObs, cMotivo, cNum, cItem, cFilSC)
					cMail := .T.
				EndIf

			Else

				cItem := TRB->TR_ITEM
				If lOk .AND. lRet = .T. .AND. !Empty(cObs)
					Grv_SC(cObs, cMotivo, cNum, cItem, cFilSC)
					cMail := .T.
				EndIf

			EndIf

		EndIf

		TRB->(dbSkip())

	EndDo

	If lOk
		MsgInfo("Processamento realizado com sucesso!!")
	EndIf

	If cMail
		cNumAnt := ""
		For i := 1 to len(CENVMAIL)

			cNum    := cEnvMail[i][4]
			If cNum <> cNumAnt
				cNumAnt := cNum
				_cMail  := cEnvMail[i][1]
				_cAssu  := cEnvMail[i][2]
				_cRot   := cEnvMail[i][7]
				cObs	:= StrTokArr(cEnvMail[i][6],Chr(13))
				cObs	:= cObs[1]

				cHtml := "<HTML>" +CRLF
				cHtml := "<br>Recusa da Solicitação de Compras Nº "+cNum+"</br>" +CRLF
				cHtml += '<table border="1">'         +CRLF
				cHtml += '  <thead>'                  +CRLF
				cHtml += '      <tr>'                 +CRLF
				cHtml += '      <th>Item</th>'        +CRLF
				cHtml += '      <th>Produto</th>'     +CRLF
				cHtml += '      <th>Descrição</th>'   +CRLF
				cHtml += '      </tr>'                +CRLF
				cHtml += '  </thead>'                 +CRLF
				cHtml += '  <tbody>'                  +CRLF
				For nY:= 1 To Len(_aObsQ)
					If cNum == _aObsQ[nY][4]
						cHtml += '  <tr>'                           +CRLF
						cHtml +=        '<td>'+_aObsQ[nY][1]+'</td>' +CRLF
						cHtml +=        '<td>'+_aObsQ[nY][2]+'</td>' +CRLF
						cHtml +=        '<td>'+_aObsQ[nY][3]+'</td>' +CRLF
						cHtml += '  </tr>'                          +CRLF
					EndIf
				Next
				cHtml += '      <tr>'                                 +CRLF
				cHtml += '          <th>Motivo</th>'                  +CRLF
				cHtml += '          <td colspan="2">'+cMotivo+'</td>' +CRLF
				cHtml += '      </tr>'                                +CRLF
				cHtml += '      <tr>'                              +CRLF
				cHtml += '          <th>Observação</th>'           +CRLF
				cHtml += '          <td colspan="2">'+cObs+'</td>' +CRLF
				cHtml += '      </tr>'                             +CRLF
				cHtml += '  </tbody>'   +CRLF
				cHtml += '</table>'     +CRLF
				cHtml += "<br></br>"    +CRLF

				U_ZGENMAIL(_cMail,, _cAssu, cHtml,,,,, _cRot,,)
			EndIf
		Next i
	EndIf

	Popular_Temporaria()
	TRB->(dbGotop())
	oBrowse:Refresh(.T.)
Return()


/*
=====================================================================================
Programa.:  Grv_SC
Autor....:  A. Oliveira / R.Dantas v2.0
Descricao:  Salva recusa na SC1 - atualizado para receber filial (multi-filial)
            Trilha de SeguranÃ§a gravada em SZH igual ao processo interno do MATA110
=====================================================================================
*/
Static Function Grv_SC(cObs, cMotivo, cNum, cItem, cFilGrv)
	Local _nReg   := 0
	Local cFilSC1 := PADR(AllTrim(cFilGrv), TamSx3("C1_FILIAL")[1])

	Begin Transaction

		DbSelectArea("SC1")
		SC1->(DbSetOrder(1))
		If SC1->(dbSeek(cFilSC1 + cNum + cItem))
			_nReg  := SC1->(Recno())
			_cMail := Alltrim(SC1->C1_XREQMAI)
			RecLock("SC1",.F.)
			SC1->C1_XOBSMRE := cObs	+ " Motivo: " + cMotivo
			SC1->C1_XMOTR   := cMotivo
			SC1->C1_APROV   := 'R'
			SC1->(MsUnlock())
			U_GRVMOVSC(SC1->C1_FILIAL, SC1->C1_NUM, SC1->C1_ITEM, SC1->C1_PRODUTO, "SC Recusada" ,cMotivo, cObs)	//000816

			AADD(_aObsQ,{cItem, SC1->C1_PRODUTO, SC1->C1_DESCRI, SC1->C1_NUM})	//000734_2
			If _Vez = 1 .OR. FUNNAME() == "ZCOMF032"	//000734_2
				cObs += CRLF + "<br/> Item: " + cItem + " " + SC1->C1_PRODUTO + " " + SC1->C1_DESCRI
			Else
				cObs  = "<br/> Item: " + cItem + " " + SC1->C1_PRODUTO + " " + SC1->C1_DESCRI
			EndIf
			_Vez++
			aadd(cEnvMail,{_cMail, _cAssu, _cAssu, cNum, _DesMot, cObs, _cRot, cItem, SC1->C1_PRODUTO, SC1->C1_DESCRI})
		EndIf

		// Trilha de Seguranca - mesmos dados gravados internamente pelo MATA110
		RecLock("SZH",.T.)
		SZH->ZH_FILIAL  := cFilSC1	//XFilial("SZH") 000734_3
		SZH->ZH_ORIGEM  := "SC"
		SZH->ZH_DOCTO   := cNum
		SZH->ZH_ITEM    := cItem
		SZH->ZH_REVISAO := "001"
		SZH->ZH_OPER    := "A"
		SZH->ZH_CAMPO   := "C1_XMOTR"
		SZH->ZH_INFOANT := ""
		SZH->ZH_INFATUA := cObs
		SZH->ZH_MOTIVO  := _cAssu
		SZH->ZH_NUMREG  := _nReg
		SZH->ZH_CODUSU  := RETCODUSR()
		SZH->ZH_DATAI   := Date()
		SZH->ZH_HORAI   := Time()
		SZH->(MsUnlocK())

	End Transaction

Return()


/*
=====================================================================================
Programa.:  ZCOMF032C
Autor....:  A. Oliveira
Descricao:  Alteracao do Comprador da SC (retirado conforme INC0106792)
=====================================================================================
*/
Static Function ZCOMF032C()
	Local nJanAltu  := 230
	Local nJanLarg  := 450
	Local cComprad  := SPACE(03)
	Local lOk       := .F.
	Local cNum      := ""
	Private aRadio  := {}
	Private _aObsQ  := {}
	Private _aArea  := GetArea()

	TRB->(DbSetOrder(1))
	TRB->(DbGoTop())
	While !TRB->(Eof())

		If !Empty(TRB->TR_OK)

			If TRB->TR_SC <> cNum

				cNum := TRB->TR_SC

				RecLock((cAliasSC), .F.)
				(cAliasSC)->TR_OK := '  '
				MsUnlock()

				DEFINE MSDIALOG oDlgSCt TITLE "Alteracao do Grupo de Comprador" FROM 000, 000 TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL

				@ 036,063 SAY "Codigo do Comprador" OF oDlgSCt PIXEL SIZE 100,010
				@ 033,133 MSGET cComprad When .T. F3 "SY1" OF oDlgSCt PIXEL SIZE 031,006

				@ 090, 030 BUTTON oBtnOk   PROMPT "Confirmar" SIZE 60, 014 OF oDlgSCt ACTION (lOk := .T., oDlgSCt:End()) PIXEL
				@ 090, 140 BUTTON oBtnSair PROMPT "Sair"      SIZE 60, 014 OF oDlgSCt ACTION (lOk := .F., oDlgSCt:End()) PIXEL

				ACTIVATE MSDIALOG oDlgSCt CENTERED

				If lOk .AND. Empty(cComprad)
					ApMsgInfo("Codigo do comprador em branco, A alteracao nao foi efetivada!!!","[ ZCOMF032 ] - Cancelado")
				EndIf

				If lOk .AND. !Empty(cComprad)
					Grv_Comp(cNum, cComprad)
				EndIf

				If !lOk
					EXIT
				EndIf

			EndIf

		EndIf

		TRB->(dbSkip())

	EndDo

	Popular_Temporaria()
	TRB->(dbGotop())
	oBrowse:Refresh(.T.)
Return()


/*
=====================================================================================
Programa.:  Grv_Comp
Autor....:  Sandro Ferreira
Descricao:  Salva alteracao do comprador na SC1
=====================================================================================
*/
Static Function Grv_Comp(cNum, cComp)
	Local cImp := .T.

	Begin Transaction

		DbSelectArea("SC1")
		SC1->(DbSetOrder(1))

		If SC1->(dbSeek(xFilial("SC1")+cNum))

			While SC1->(!Eof()) .And. SC1->C1_NUM == cNUM
				If SC1->C1_IMPORT = "S" .OR. SC1->C1_QUANT > SC1->C1_QUJE
					RecLock("SC1",.F.)
					SC1->C1_CODCOMP := cComp
					SC1->(MsUnlock())
				Else
					cImp := .F.
				EndIf
				SC1->(dbSkip())
			EndDo

			If cImp = .F.
				MsgInfo("Alteracao nao Realizada, valido apenas para Solicitacoes de Compras em aberto ou de produtos Importados!")
			Else
				MsgInfo("Alteracao Realizada com Sucesso!")
			EndIf

		EndIf

	End Transaction

Return()


/*
=====================================================================================
Programa.:              ZCOMF032G
Autor....:              A. Oliveira
Data.....:              20/10/2020
Descricao / Objetivo:   Bloqueia SC
Doc. Origem:            
Solicitante:            Compras
Uso......: 
Obs......:
=====================================================================================
*/
User Function ZHIST032(xPar1,xPar2,xPar3)

	Local nJanAltu    := 430 //180
	Local nJanLarg    := 800 //650
	Local cNumSc      := ""
	Local cItemSc     := ""
	Local cObsSc      := Space(10)

	Private cQryP17	  := ""
	Private cAliasP17 := GetNextAlias()
	Private aLista    := {}
	Private oDlgP17
	Private oMemo

	Default lmenu := .T.
	Default xPar1 := SC1->C1_NUM
	Default xPar2 := SC1->C1_ITEM
	Default xPar3 := FWxFilial('P17')

	cNumSc := xPar1
	cItemSc := xPar2
	If Select((cAliasP17)) > 0
		(cAliasP17)->(DbCloseArea())
	EndIf

	cQryP17 := " SELECT P17_FILIAL, P17_NUM, P17_ITEM, P17_PRODUT, P17_DATA, "       + CRLF
	cQryP17 += " P17_HORA, P17_STATUS, P17_MOTIVO, P17_USER, P17_NOMUSR, "  + CRLF
	cQryP17 += " UTL_RAW.CAST_TO_VARCHAR2(dbms_lob.substr(P17_OBS, 2000, 1)) AS P17OBS "  + CRLF
	cQryP17 += " FROM " + RetSQLName('P17') + " P17 "                               + CRLF
	cQryP17 += " WHERE P17_FILIAL = '" + xPar3 + "' "                + CRLF
	cQryP17 += " AND P17_NUM = '"+cNumSc +"'"                               + CRLF
	cQryP17 += " AND P17_ITEM = '"+cItemSc +"'"                               + CRLF
	cQryP17 += " AND D_E_L_E_T_  = ' ' "                                       + CRLF
	cQryP17 += " ORDER BY P17_DATA, P17_HORA "
	cQryP17 := ChangeQuery(cQryP17)

	DbUseArea(.T., "TOPCONN", TcGenQry(,,cQryP17), cAliasP17, .T., .F.)

	DbSelectArea((cAliasP17))
	(cAliasP17)->(dbGoTop())

	If !(cAliasP17)->(Eof())

		While !(cAliasP17)->(EOF())

			aadd(aLista, { (cAliasP17)->P17_PRODUT,(cAliasP17)->P17_DATA  ,(cAliasP17)->P17_HORA,;
				(cAliasP17)->P17_STATUS,(cAliasP17)->P17_MOTIVO,(cAliasP17)->P17OBS  ,;
				(cAliasP17)->P17_USER  ,(cAliasP17)->P17_NOMUSR})

			(cAliasP17)->(DbSkip())

		EndDo
		(cAliasP17)->(DbCloseArea())

		//Criando a janela
		DEFINE MSDIALOG oDlgP17 TITLE "Histórico da Solicitação" FROM 000, 000 TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL

		@ 011,007 SAY "Solitação de Compra" OF oDlgP17 PIXEL SIZE 031,006
		@ 008,050 MSGET cNumSc PICTURE PesqPict('SC1','C1_NUM') When .F. OF oDlgP17 PIXEL SIZE 031,006

		@ 011,107 SAY "Item" OF oDlgP17 PIXEL SIZE 036,006
		@ 008,150 MSGET cItemSc PICTURE PesqPict('SC1','C1_ITEM') When .F. OF oDlgP17 PIXEL SIZE 120,006

		@ 027,007 SAY 'Observação' PIXEL SIZE 40,10 Of oDlgP17
		@ 024,050 Get oMemo VAR cObsSc MEMO  WHEN .F. Of oDlgP17 PIXEL SIZE 345, 30

		@ 59,05 LISTBOX oList FIELDS HEADER "Produto","Data","Hora","Usuario","Nome","Status","Motivo" PIXEL SIZE 390,130 OF oDlgP17
		//@ 60,05 LISTBOX oList FIELDS HEADER "Item" ,"Produto", "Descrição", "Motivo Recusa", "Observação" PIXEL SIZE 500,200 OF oDlgP17
		oList:SetArray(aLista)
		oList:bChange := {|| cObsSc :=aLista[oList:nAt,6], oMemo:Refresh() }
		oList:bLine := {||{ aLista[oList:nAt,1],;
			aLista[oList:nAt,2],;
			aLista[oList:nAt,3],;
			aLista[oList:nAt,7],;
			aLista[oList:nAt,8],;
			aLista[oList:nAt,4],;
			aLista[oList:nAt,5]}}

		@ 195, 320  BUTTON oBtnSair PROMPT "Sair"      SIZE 60, 014 OF oDlgP17 ACTION (lOk := .F. ,oDlgP17:End()) PIXEL

		ACTIVATE MSDIALOG oDlgP17 CENTERED

	Else
		Alert("Não existe histórico para essa solicitação!.")
	EndIf


Return(.T.)


/*/{Protheus.doc} RetUsrId
Retorna o USR_ID de acordo com o USR_CODIGO existendo no campo

@type       Static Function
@author     Renato B
@since      23/07/2026
@param      cUsrCodigo, character, USR_CODIGO 
@Return     character, ID do usuario (USR_ID)
/*/
Static Function RetUsrId(cUsrCodigo As Character) As Character

	Local cQuery    As Character

	cQuery := " SELECT USR_ID FROM SYS_USR "
	cQuery += " WHERE USR_CODIGO = ? "
	cQuery += " AND D_E_L_E_T_ = ? "
	cQuery += " AND USR_MSBLQL = '2' "
	cQuery := ChangeQuery(cQuery)

Return MpSysExecScalar(cQuery, "USR_ID", {cUsrCodigo, " "})


/*/{Protheus.doc} Grv_TRB_TR
Grava Registro na tabela temporaria, usado na rotina principal e no Refresh

@type       Static Function
@author     Renato B
@since      29/07/2026
@param      cAliassSQL, character, Alias do arquiro temporario 
@Return     nil
/*/
Static Function Grv_TRB_TR(cAliasSQL)
	If RecLock("TRB",.T.)
		TRB->TR_OK      := "  "
		TRB->TR_FILIAL  := (cAliasSQL)->FILIAL
		TRB->TR_SC      := (cAliasSQL)->SC
		TRB->TR_ITEM    := (cAliasSQL)->ITEM
		TRB->TR_PRODUTO := LTRIM((cAliasSQL)->PRODUTO)	//000794_2
		TRB->TR_DESCR   := (cAliasSQL)->DESCR
		TRB->TR_EMISSAO := STOD((cAliasSQL)->EMISSAO)
		TRB->TR_SOLICIT := (cAliasSQL)->SOLICIT
		TRB->TR_COMPRAD := (cAliasSQL)->COMPRAD
		TRB->TR_DTAPRO  := STOD((cAliasSQL)->DTAPRO)
		TRB->TR_CODSOLI := RetUsrId((cAliasSQL)->SOLICIT)	// 000794
		If SY1->(dbSetOrder(1), DbSeek(xfilial("SY1")+(cAliasSQL)->COMPRAD))	// 1 - Y1_FILIAL+Y1_COD
			TRB->TR_NOMCOMP := SY1->Y1_NOME
		EndIf
		TRB->(MsUnLock())
	EndIf
Return Nil
