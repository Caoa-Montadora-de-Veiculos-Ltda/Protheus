#Include "TOTVS.CH"
#Include "FWMVCDef.CH"
//-----------------------------------------------------------------------------
/*/{Protheus.doc} F01COK01
Cockpit de conciliação de Vendas Cartão / PIX.
@type Function
@author Wanderley M Silva
@since 24/07/2025
@version Final 1.2 - Correção de Padding Oracle no Tratamento de Erros PIX (TRIM)
/*/
//-----------------------------------------------------------------------------
User Function F01COK01()

	Local aArea := GetArea()
	Local cAno
	Local cPerg := "F01COK01"

	Private cCmbMesAno 	   := StrZero(Month(dDataBase),2)
	Private oBrowseDia
	Private oBrowseAdmin
	Private oBrowseCentro
	Private oDlgExemp
	Private oFwLayer
	Private oPanCentro
	Private oPanDia
	Private oPanMeio
	Private aSize 		:= MsAdvSize(.F.)
	Private nJanLarg 	:= aSize[5]
	Private nJanAltu 	:= aSize[6]
	Private cAliasTmp 	:= "TS1_" + RetCodUsr()
	Private cAliasTm2 	:= "TS2_" + RetCodUsr()
	Private cAliasTm3 	:= "TS3_" + RetCodUsr()
	Private aCposDia 	:= {}
	Private aCposAdmin 	:= {}
	Private aCposCentro := {}
	Private aCmbMesAno

	Private oTempTblDia
	Private oTempTblAdmin
	Private oTempTblCentro
	Private dDataSelecionada := CToD('')

	fAjustaSX1(cPerg) //Ajusta os parâmetros do SX1

    IF !Pergunte(cPerg,.T.)  // Pergunta no SX1
		Return
	Endif

	cAno       := "/"+MV_PAR01
	aCmbMesAno := {'01=Jan'+cAno,;
				   '02=Fev'+cAno,;
				   '03=Mar'+cAno,;
				   '04=Abr'+cAno,;
				   '05=Mai'+cAno,;
				   '06=Jun'+cAno,;
				   '07=Jul'+cAno,;
				   '08=Ago'+cAno,;
				   '09=Set'+cAno,;
				   '10=Out'+cAno,;
				   '11=Nov'+cAno,;
				   '12=Dez'+cAno}

	fMontaTela()

	RestArea(aArea)
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fMontaTela
Montagem da tela com componentes gráficos, usando FWLayer.
@type Function
@author Wanderley M Silva
@since 24/07/2025
/*/
//-----------------------------------------------------------------------------
Static Function fMontaTela()
	Local nLargBtn      As Number
	Local nLargPanel    As Number
	Local oPanHeader    As Object
	Local oPanRel       As Object
	Local oPanSair      As Object
	Local oPanMesAno    As Object
	Local oPanBlank     As Object
	Local oSayModulo    As Object
	Local oSayTitulo    As Object
	Local oSaySubTit    As Object
	Local oSayMesAno    As Object
	Local oCmbMesAno    As Object
	Local oBtnSair      As Object
	Local cFontUti      As Character
	Local oFontMod      As Object
	Local oFontSub      As Object
	Local oFontSubN     As Object
	Local oFontBtn      As Object
	Local oFontSay      As Object

	Private aTodasFiliais := {}
	Private aTodasAdmin   := {}

	nLargBtn   := 50
	nLargPanel := 0
	cFontUti   := "Tahoma"
	oFontMod   := TFont():New(cFontUti, , -38)
	oFontSub   := TFont():New(cFontUti, , -20)
	oFontSubN  := TFont():New(cFontUti, , -20, , .T.)
	oFontBtn   := TFont():New(cFontUti, , -14)
	oFontSay   := TFont():New(cFontUti, , -12)

	//Definindo Temps
	aAdd(aCposDia, {"DIA"     , "C", 10, 0 })
	aAdd(aCposDia, {"SITUACAO", "C", 01, 0 })

	oTempTblDia := FWTemporaryTable():New(cAliasTm2)
	oTempTblDia:SetFields(aCposDia)
	oTempTblDia:Create()

	aAdd(aCposAdmin, {"ADMIN_NOME", "C", 15, 0})
	aAdd(aCposAdmin, {"SITUACAO",   "C", 01, 0})
	aAdd(aCposAdmin, {"QTD_ERR",    "N", 05, 0})
	aAdd(aCposAdmin, {"QTD_CV",     "N", 05, 0})
	aAdd(aCposAdmin, {"QTD_RV",     "N", 05, 0})
	aAdd(aCposAdmin, {"QTD_CBK",    "N", 05, 0})
	aAdd(aCposAdmin, {"VLR_CBK",    "N", 15, 2})
	oTempTblAdmin := FWTemporaryTable():New(cAliasTmp)
	oTempTblAdmin:SetFields(aCposAdmin)
	oTempTblAdmin:Create()

	aAdd(aCposCentro, {"EMPRESA",  "C", 04, 0})
	aAdd(aCposCentro, {"FILORI",   "C", 10, 0})
	aAdd(aCposCentro, {"CENTRO",   "C", 06, 0})
	aAdd(aCposCentro, {"SITUACAO", "C", 01, 0})
	aAdd(aCposCentro, {"QTD_ERR",  "N", 05, 0})
	aAdd(aCposCentro, {"QTD_CV",   "N", 05, 0})
	aAdd(aCposCentro, {"QTD_RV",   "N", 05, 0})
	aAdd(aCposCentro, {"QTD_CBK",  "N", 05, 0})
	aAdd(aCposCentro, {"VLR_CBK",  "N", 15, 2})
	oTempTblCentro := FWTemporaryTable():New(cAliasTm3)
	oTempTblCentro:SetFields(aCposCentro)
	oTempTblCentro:Create()


	cQuery := "SELECT M0_CODFIL FROM " + RetSqlName("SM0") + " WHERE D_E_L_E_T_ = ' ' AND SUBSTR(M0_CODFIL, 1, 1) <> '9'"
	TCSqlToArr(ChangeQuery(cQuery), @aTodasFiliais)
	AADD(aTodasFiliais,{"ERROR"})

	cQuery := "SELECT DISTINCT P14_MEIO FROM " + RetSqlName("P14") + " WHERE P14_FILIAL = '"+xFilial("P14")+"' AND D_E_L_E_T_ = ' ' AND P14_MEIO <> ' ' ORDER BY P14_MEIO"
	TCSqlToArr(ChangeQuery(cQuery), @aTodasAdmin)

	fPopulaDias(StrZero(Month(dDataBase),2))

	DEFINE MSDIALOG oDlgExemp TITLE "Cockpit de Conciliação - Vendas Cartão/PIX"  FROM 0, 0 TO (nJanAltu*0.95), nJanLarg PIXEL

	oFwLayer := FwLayer():New()
	oFwLayer:init(oDlgExemp,.F.)

	oFWLayer:addLine("TITULO", 010, .F.)
	oFWLayer:addLine("TOTAIS", 010, .F.)
	oFWLayer:addLine("CORPO",  078, .F.)
	oFWLayer:addLine("RODAPE", 002, .F.)

	oFWLayer:addCollumn("HEADERTEXT",   050, .T., "TITULO")
	oFWLayer:addCollumn("BLANKBTN",     025, .T., "TITULO")
	oFWLayer:addCollumn("BTNREL",       010, .T., "TITULO")
	oFWLayer:addCollumn("BLANKBTN2",    005, .T., "TITULO")
	oFWLayer:addCollumn("BTNSAIR",      010, .T., "TITULO")
	oFWLayer:addCollumn("MESANO",       020, .T., "TOTAIS")
	oFWLayer:addCollumn("BLANK",        080, .T., "TOTAIS")
	oFWLayer:addCollumn("COLDIA",       015, .T., "CORPO")
	oFWLayer:addCollumn("COLMEIO",      035, .T., "CORPO")
	oFWLayer:addCollumn("COLCENTRO",    050, .T., "CORPO")

	oFWLayer:addWindow("COLDIA"   ,'C1_Win01','Diário'             ,100,.T.,.F.,,"CORPO" )
	oFWLayer:addWindow("COLMEIO"  ,'C1_Win02','Meios de Pagamento' ,100,.T.,.F.,,"CORPO" )
	oFWLayer:addWindow("COLCENTRO",'C1_Win03','Centros'            ,100,.T.,.F.,,"CORPO" )

	oPanHeader := oFWLayer:GetColPanel("HEADERTEXT", "TITULO")
	oPanRel    := oFWLayer:GetColPanel("BTNREL"    , "TITULO")
	oPanSair   := oFWLayer:GetColPanel("BTNSAIR"   , "TITULO")
	oPanMesAno := oFWLayer:GetColPanel("MESANO"    , "TOTAIS")
	oPanBlank  := oFWLayer:GetColPanel("BLANK"     , "TOTAIS")

	oPanDia    := oFWLayer:getWinPanel("COLDIA"    ,'C1_Win01',"CORPO")
	oPanMeio   := oFWLayer:getWinPanel("COLMEIO"   ,'C1_Win02',"CORPO")
	oPanCentro := oFWLayer:getWinPanel("COLCENTRO" ,'C1_Win03',"CORPO")

	oSayModulo := TSay():New(004, 003, {|| "CAOA"}                  , oPanHeader, "", oFontMod,  , , , .T., RGB(149, 179, 215), , 200, 30, , , , , , .F., , )
	oSayTitulo := TSay():New(004, 065, {|| "Cockpit"}               , oPanHeader, "", oFontSub,  , , , .T., RGB(031, 073, 125), , 200, 30, , , , , , .F., , )
	oSaySubTit := TSay():New(014, 065, {|| "Conciliação PIX/Cartão"}, oPanHeader, "", oFontSubN, , , , .T., RGB(031, 073, 125), , 300, 30, , , , , , .F., , )

	nLargPanel := (oPanMesAno:nWidth) / 2
	oSayMesAno := TSay():New(004, 003, {|| "Mes/Ano"}, oPanMesAno, "", oFontSay,  , , , .T., RGB(031, 073, 125), , 200, 10, , , , , , .F., , )
	oCmbMesAno := TComboBox():New(014,003, {|u| Iif(PCount() > 0 , cCmbMesAno := u, cCmbMesAno)}, aCmbMesAno, (nLargPanel - 20),, oPanMesAno, , {||sSelmes(cCmbMesAno)}, /*bValid*/, /*nClrText*/, /*nClrBack*/, .T.)

	oBtnSair := TButton():New(006, 001, "&Fechar", oPanSair, {|| oDlgExemp:End()}, nLargBtn, 018, , oFontBtn, , .T.)

	oBrowseDia := FWmBrowse():New()
	oBrowsedia:DisableFilter()
	oBrowsedia:DisableDetails()
	oBrowsedia:DisableConfig()
	oBrowsedia:DisableReport()
	oBrowsedia:DisableSeek()
	oBrowsedia:DisableSaveConfig()
	oBrowseDia:SetAlias(cAliasTm2)
	oBrowseDia:SetDataTable()
	oBrowseDia:SetOwner(oPanDia)
	oBrowseDia:AddLegend( "(cAliasTm2)->SITUACAO == '0'", "BR_PRETO"    , "Sem Movimento.")
	oBrowseDia:AddLegend( "(cAliasTm2)->SITUACAO == '9'", "BR_VERMELHO" , "Erro de Integração.")	
	oBrowseDia:AddLegend( "(cAliasTm2)->SITUACAO == '8'", "BR_AZUL"     , "Chargeback.")
	oBrowseDia:AddLegend( "(cAliasTm2)->SITUACAO == '7'", "BR_AMARELO"  , "Conhecimento de Venda (CV).")
	oBrowseDia:AddLegend( "(cAliasTm2)->SITUACAO == '6'", "BR_VERDE"    , "Venda Recebida (RV).")
	oBrowseDia:SetColumns(fCriaColsDia())
	oBrowseDia:lHeaderClick := .F.
	oBrowseDia:SetCacheView(.F.)
	oBrowseDia:SetDoubleClick({|| ClickBrw1((cAliasTm2)->DIA) })
	oBrowseDia:Activate()
	oBrowseDia:Refresh(.T.)

	oBrowseAdmin := FWmBrowse():New()
	oBrowseAdmin:SetAlias(cAliasTmp)
	oBrowseAdmin:SetDataTable()
	oBrowseAdmin:SetOwner(oPanMeio)
	oBrowseAdmin:AddLegend( "(cAliasTmp)->SITUACAO = '0'" , "BR_PRETO"    , "Sem Movimento.")
	oBrowseAdmin:AddLegend( "(cAliasTmp)->SITUACAO = '2'" , "BR_AMARELO"  , "Conhecimento de Venda (CV).")
	oBrowseAdmin:AddLegend( "(cAliasTmp)->SITUACAO = '3'" , "BR_VERDE"    , "Venda Recebida (RV).")
	oBrowseAdmin:AddLegend( "(cAliasTmp)->SITUACAO = '4'" , "BR_VERMELHO" , "Erros de integração.")
	oBrowseAdmin:AddLegend( "(cAliasTmp)->SITUACAO = '5'" , "BR_AZUL", "Chargeback.")
	oBrowseAdmin:SetColumns(fCriaColsAdmin())
	oBrowseAdmin:lHeaderClick := .F.
	oBrowseAdmin:DisableDetails()
	oBrowseAdmin:DisableFilter()
	oBrowseAdmin:DisableConfig()
	oBrowseAdmin:DisableReport()
	oBrowseAdmin:DisableSeek()
	oBrowseAdmin:DisableSaveConfig()
	oBrowseAdmin:SetCacheView(.F.)
	oBrowseAdmin:SetDoubleClick({|| ClickBrwAdmin((cAliasTmp)->ADMIN_NOME) })
	oBrowseAdmin:Activate()

	oBrowseCentro := FWmBrowse():New()
	oBrowseCentro:SetAlias(cAliasTm3)
	oBrowseCentro:SetDataTable()
	oBrowseCentro:SetOwner(oPanCentro)
	oBrowseCentro:AddLegend( "(cAliasTm3)->SITUACAO = '0'" , "BR_PRETO"    , "Sem Movimento.")
	oBrowseCentro:AddLegend( "(cAliasTm3)->SITUACAO = '2'" , "BR_AMARELO"  , "Conhecimento de Venda (CV).")
	oBrowseCentro:AddLegend( "(cAliasTm3)->SITUACAO = '3'" , "BR_VERDE"    , "Venda Recebida (RV).")
	oBrowseCentro:AddLegend( "(cAliasTm3)->SITUACAO = '4'" , "BR_VERMELHO" , "Erro de Integração.")
	oBrowseCentro:AddLegend( "(cAliasTm3)->SITUACAO = '5'" , "BR_AZUL", "Chargeback.")
	oBrowseCentro:SetColumns(fCriaColsCentro())
	oBrowseCentro:lHeaderClick := .F.
	oBrowseCentro:DisableDetails()
	oBrowseCentro:DisableFilter()
	oBrowseCentro:DisableConfig()
	oBrowseCentro:DisableReport()
	oBrowseCentro:DisableSeek()
	oBrowseCentro:DisableSaveConfig()
	oBrowseCentro:SetCacheView(.F.)
	oBrowseCentro:SetDoubleClick( {|| ClickBrwCentro() })
	oBrowseCentro:Activate()


	oPanMeio:Hide()
	oPanCentro:Hide()

	Activate MsDialog oDlgExemp Centered

	oTempTblDia:Delete()
	oTempTblAdmin:Delete()
	oTempTblCentro:Delete()
Return

//==========================================================
// FUNÇÕES DE CRIAÇÃO DE COLUNAS (FCRIACOLS...)
//==========================================================

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCriaColsDia
Monta as colunas para o browse de resumo diário.
@type Function
@author Wanderley M Silva
@since 24/07/2025
/*/
//-----------------------------------------------------------------------------
Static Function fCriaColsDia()
	Local nAtual   As Number
	Local aColunas As Array
	Local aEstrut  As Array
	Local oColumn  As Object
	nAtual   := 0
	aColunas := {}
	aEstrut  := {}

	aAdd(aEstrut, {"DIA", "Dia", "C", 10, 0, "", 1})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&("{|| "+cAliasTm2+"->" + aEstrut[nAtual][1] +"}"))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		oColumn:SetAlign(aEstrut[nAtual][7]) // Alinhamento (0=Left, 1=Right, 2=Center)
		aAdd(aColunas, oColumn)
	Next
Return aColunas

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCriaColsAdmin
Monta as colunas para o browse de Administradoras.
@type Function
@author Wanderley M Silva
@since 24/07/2025
/*/
//-----------------------------------------------------------------------------
Static Function fCriaColsAdmin()
	Local nAtual   As Number
	Local aColunas As Array
	Local aEstrut  As Array
	Local oColumn  As Object
	nAtual   := 0
	aColunas := {}
	aEstrut  := {}

	aAdd(aEstrut, {"ADMIN_NOME", "Meio Pagto", "C", 15, 0, "@!"      , 1})
	aAdd(aEstrut, {"QTD_ERR",    "Qtd. Erros", "N",  5, 0, "@E 99999", 0})
	aAdd(aEstrut, {"QTD_CV",     "Qtd. CV"   , "N",  5, 0, "@E 99999", 0})
	aAdd(aEstrut, {"QTD_RV",     "Qtd. RV"   , "N",  5, 0, "@E 99999", 0})
	aAdd(aEstrut, {"QTD_CBK",    "Qtd. CBK"  , "N",  5, 0, "@E 99999", 0})
	aAdd(aEstrut, {"VLR_CBK",    "Vlr. CBK"  , "N", 15, 2, "@E 999999999.99", 0})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&("{|| "+cAliasTmp+"->" + aEstrut[nAtual][1] +"}"))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		oColumn:SetAlign(aEstrut[nAtual][7]) // Alinhamento (0=Left, 1=Right, 2=Center)
		aAdd(aColunas, oColumn)
	Next
Return aColunas

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCriaColsCentro
Monta as colunas para o browse de Centros.
@type Function
@author Wanderley M Silva
@since 24/07/2025
/*/
//-----------------------------------------------------------------------------
Static Function fCriaColsCentro()
	Local nAtual   As Number
	Local aColunas As Array
	Local aEstrut  As Array
	Local oColumn  As Object
	nAtual   := 0
	aColunas := {}
	aEstrut  := {}

	aAdd(aEstrut, {"EMPRESA", "Empresa", "C", 05, 0, "@!"      ,0})
	aAdd(aEstrut, {"CENTRO",  "Centro",  "C", 05, 0, "@!"      ,0})
	aAdd(aEstrut, {"QTD_ERR", "Qtd. Erros", "N", 05, 0, "@E 99999",0})
	aAdd(aEstrut, {"QTD_CV",  "Qtd. CV",    "N", 05, 0, "@E 99999",0})
	aAdd(aEstrut, {"QTD_RV",  "Qtd. RV", "N", 05, 0, "@E 99999",0})
	aAdd(aEstrut, {"QTD_CBK", "Qtd. CBK", "N", 05, 0, "@E 99999",0})
	aAdd(aEstrut, {"VLR_CBK", "Vlr. CBK", "N", 15, 2, "@E 999999999.99",0})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&("{|| "+cAliasTm3+"->" + aEstrut[nAtual][1] +"}"))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		oColumn:SetAlign(aEstrut[nAtual][7]) // Alinhamento (0=Left, 1=Right, 2=Center)
		aAdd(aColunas, oColumn)
	Next
Return aColunas

//==========================================================
// FUNÇÕES DE POPULAÇÃO DE DADOS (FPOPULA...)
//==========================================================

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPopulaDias
Popula a tabela temporária com os dias do mês e a situação da conciliação.
@type Function
@author Wanderley M Silva
@since 28/07/2025
@param cMes, string, Mês de dois dígitos a ser processado (ex: '07').
/*/
//-----------------------------------------------------------------------------
Static Function fPopulaDias(cMes)
	Local nDia        As Number
	Local nDiasDoMes  As Number
	Local dDataLoop   As Date
	Local cDataSqlIni As Character
	Local cDataSqlFim As Character
	Local cQuery      As Character
	Local cSituacao   As Character
	Local aResult     As Array
	Local nPos        As Number
	Local cPrefSit    As Character

	nDia        := 0
	nDiasDoMes  := 0
	dDataLoop   := CToD("01/"+cMes+"/"+MV_PAR01)
	aResult     := {}
	nPos        := 0
	cPrefSit     := SuperGetMV( "CMV_PRFSIT" ,,"SIT")

	oTempTblDia:Zap()

	nDiasDoMes  := DiasDoMes(dDataLoop)
	cDataSqlIni := DtoS(dDataLoop)
	cDataSqlFim := DtoS(CToD(StrZero(nDiasDoMes,2)+"/"+cMes+"/"+MV_PAR01))

	//Regra de negocio (Alan/Wanderley, 08/08/2026): CV e' ancorado pela data de
	//EMISSAO da venda (P14_EMISSA), RV/CBK/Erro continuam ancorados pela data de
	//LANCAMENTO/vencimento (P14_DTLANC). Antes tudo usava P14_DTLANC, fazendo o CV
	//de uma venda de dezembro aparecer no dia do vencimento (ex: 19/01) em vez do
	//dia real da venda. Por isso a query virou uma UNION de dois blocos com bases
	//de data diferentes.
	cQuery := " SELECT DIA, MAX(SITUACAO) AS SITUACAO FROM ( "
	// Bloco CV - ancorado por P14_EMISSA
	cQuery += "   SELECT P14.P14_EMISSA AS DIA, '7' AS SITUACAO "
	cQuery += "   FROM " + RetSqlName("P14") + " P14 "
	cQuery += "   WHERE P14.P14_FILIAL >= ' ' AND P14.P14_FILIAL <= 'zzzzzzzzzz' AND P14.D_E_L_E_T_ = ' ' "
	cQuery += "     AND P14.P14_EMISSA BETWEEN '" + cDataSqlIni + "' AND '" + cDataSqlFim + "' "
	cQuery += "     AND P14.P14_STATUS <> 'E' AND ( P14.P14_MEIO = 'SITEF' OR ( P14.P14_SEQPRO = '1' AND TRIM(NVL(P14.P14_REDE,' ')) <> 'PIX' ) ) "
	cQuery += "     "
	cQuery += "   UNION ALL "
	// Bloco RV/CBK/Erro - ancorado por P14_DTLANC (tudo que nao caiu no bloco CV acima)
	cQuery += "   SELECT P14.P14_DTLANC AS DIA, "
	cQuery += "     CASE WHEN P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N') THEN '9' "
	cQuery += "          WHEN P14.P14_SEQPRO IN ('5','6')                    THEN '8' "
	cQuery += "          ELSE '6' END AS SITUACAO "
	cQuery += "   FROM " + RetSqlName("P14") + " P14 "
	cQuery += "   WHERE P14.P14_FILIAL >= ' ' AND P14.P14_FILIAL <= 'zzzzzzzzzz' AND P14.D_E_L_E_T_ = ' ' "
	cQuery += "     AND P14.P14_DTLANC BETWEEN '" + cDataSqlIni + "' AND '" + cDataSqlFim + "' "
	//SITEF sempre CV, nunca aparece neste bloco RV/CBK (exceto se for erro,
	//que continua valendo pra qualquer meio) - convencao Alan/Wanderley 09/08/2026
	cQuery += "     AND ( (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) OR ( P14.P14_MEIO <> 'SITEF' AND ( P14.P14_SEQPRO <> '1' OR TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' "
	cQuery += "           OR EXISTS (SELECT 1 FROM " + RetSqlName("P14") + " P14C WHERE P14C.P14_ID = P14.P14_ID AND P14C.P14_PARCPA = P14.P14_PARCPA AND P14C.D_E_L_E_T_ = ' ' AND P14C.P14_SEQPRO IN ('2','3','4')) ) ) ) "
	//Erros com P14_FILORI em branco sao ignorados - centro nao encontrado na
	//P43 (regra Alan/Wanderley 08/08/2026).
	cQuery += "     AND NOT ( (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) AND P14.P14_FILORI = ' ' ) "
	cQuery += " ) SITDIA "
	cQuery += " GROUP BY DIA "

	TCSqlToArr(cQuery, @aResult)
	/*
	SITUACAO == '0'", "BR_PRETO"    , "Sem Movimento.")
	SITUACAO == '2'", "BR_VERDE"    , "Venda Recebida (RV).")
	SITUACAO == '3'", "BR_AMARELO"  , "Conhecimento de Venda (CV).")
	SITUACAO == '1'", "BR_VERMELHO" , "Erro de Integração.")
	*/
	For nDia := 1 To nDiasDoMes
		dDataLoop := CToD(StrZero(nDia,2)+"/"+cMes+"/"+MV_PAR01)
		cSituacao := "0"
		nPos := AScan(aResult, {|x| x[1] == DtoS(dDataLoop)})
		If nPos > 0
			cSituacao := aResult[nPos, 2]
		EndIf
		RecLock(cAliasTm2, .T.)
		(cAliasTm2)->DIA       := DtoC(dDataLoop)
		(cAliasTm2)->SITUACAO  := cSituacao
		(cAliasTm2)->(MsUnlock())
	Next
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPopulaAdmin
Popula o browse com TODAS as administradoras, e calcula o status consolidado.
@type Function
@author Wanderley M Silva
@since 29/07/2025
@version 9.0 - Lógica final baseada nos campos de data da SE1
@param cDataSel, string, Data selecionada no formato 'DD/MM/AAAA'.
/*/
//-----------------------------------------------------------------------------
Static Function fPopulaAdmin(cDataSel)

	Local nI           As Number
	Local nPos         As Number
	Local aAdminComMov As Array
	Local cQuery       As Character
	Local cDataSql     As Character
	Local cAdminNome   As Character
	Local nQtdCV       As Number
	Local nQtdRV       As Number
	Local cStatusGeral As Character
	Local cPrefSit     As Character

	nI           := 0
	nPos         := 0
	aAdminComMov := {}
	cDataSql     := DtoS(CToD(cDataSel))
	cPrefSit     := SuperGetMV( "CMV_PRFSIT" ,,"SIT")

	oTempTblAdmin:Zap()

	// --- QUERY FINAL E CORRIGIDA ---
	cQuery := " SELECT "
	cQuery += "   P14.P14_MEIO, "
	//PIX sempre conta como RV (recebimento de venda), nunca CV - ja entra direto
	//na conta Bradesco, sem passar pelo ciclo normal de confirmacao de venda de
	//cartao. Regra confirmada por Alan em 04/08/2026.
	//NVL no P14_REDE: se vier NULL (nao apenas vazio), "<> 'PIX'" avalia como
	//NULL no Oracle e a linha inteira some da contagem (nem CV nem RV) - bug
	//reportado por Alan em 07/08/2026, corrigido protegendo com NVL.
	//SEQPRO='2' e' baixa normal (RV), nao CV - ver comentario em GRO06A03.tlpp
	//"1=gera titulos, 2/3/4=baixa normal, 5/6=chargeback". Corrigido 07/08/2026
	//apos Alan reportar titulo baixado (SE1 saldo=0) contando como CV.
	//Data de referencia (Alan/Wanderley 08/08/2026): CV usa P14_EMISSA (data da
	//venda), RV usa P14_DTLANC (data de vencimento/lancamento). Por isso o filtro
	//de data saiu do WHERE geral e entrou dentro de cada CASE; o WHERE agora so
	//restringe a linha bruta a "tem alguma chance de aparecer neste dia".
	//Obs: o filtro "CV fantasma" (NOT EXISTS RV irma) que existia aqui foi
	//removido em 08/08/2026 - com CV e RV ancorados em datas diferentes, o
	//titulo aparece uma vez como CV (em EMISSA) e uma vez como RV (em DTLANC),
	//sem duplicar visualmente; suprimir o CV escondia historico real de venda.
	//SITEF sempre conta como CV, nunca RV - convencao Alan/Wanderley 09/08/2026
	//(alguns registros de SITEF apareciam com SEQPRO<>1 sem explicacao encontrada
	//na origem/GRO06A05; a regra de negocio e' que SITEF nao gera RV, entao a
	//classificacao para o meio SITEF ignora o SEQPRO e forca sempre CV).
	cQuery += "   SUM(CASE WHEN NOT (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) AND P14.P14_EMISSA = '" + cDataSql + "' AND ( P14.P14_MEIO = 'SITEF' OR ( TRIM(NVL(P14.P14_REDE,' ')) <> 'PIX' AND P14.P14_SEQPRO = '1' ) ) THEN 1 ELSE 0 END) AS QTD_CV, "
	cQuery += "   SUM(CASE WHEN NOT (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) AND P14.P14_MEIO <> 'SITEF' AND P14.P14_DTLANC = '" + cDataSql + "' AND ((TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_SEQPRO NOT IN ('5','6')) OR (TRIM(NVL(P14.P14_REDE,' ')) <> 'PIX' AND P14.P14_SEQPRO NOT IN ('1','5','6'))) THEN 1 ELSE 0 END) AS QTD_RV, "
	cQuery += "   SUM(CASE WHEN P14.P14_DTLANC = '" + cDataSql + "' AND P14.P14_SEQPRO IN ('5','6') THEN 1 ELSE 0 END) AS QTD_CBK, "
	cQuery += "   SUM(CASE WHEN P14.P14_DTLANC = '" + cDataSql + "' AND P14.P14_SEQPRO IN ('5','6') THEN P14.P14_BRUTO ELSE 0 END) AS VLR_CBK, "
	//Erros so contam se P14_FILORI estiver preenchido (ou seja, o centro foi
	//encontrado na P43). Se FILORI em branco, o erro e' ignorado no cockpit e
	//relatorio (pedido Alan/Wanderley 08/08/2026).
	cQuery += "   SUM(CASE WHEN P14.P14_DTLANC = '" + cDataSql + "' AND (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) AND P14.P14_FILORI <> ' ' THEN 1 ELSE 0 END) AS QTD_ERR "
    cQuery += " FROM " + RetSqlName("P14") + " P14 "
	cQuery += " WHERE P14.P14_FILIAL >= ' ' AND P14.P14_FILIAL <= 'zzzzzzzzzz' "
	cQuery += "   AND ( P14.P14_EMISSA = '" + cDataSql + "' OR P14.P14_DTLANC = '" + cDataSql + "' ) "
	cQuery += "   AND P14.D_E_L_E_T_ = ' ' "
	cQuery += " GROUP BY P14.P14_MEIO "

	TCSqlToArr(ChangeQuery(cQuery), @aAdminComMov)
	/*
	SITUACAO = '0'" , "BR_PRETO"    , "Sem Movimento.")
	SITUACAO = '2'" , "BR_AMARELO"  , "Conhecimento de Venda (CV).")
	SITUACAO = '3'" , "BR_VERDE"    , "Venda Recebida (RV).")
	SITUACAO = '4'" , "BR_VERMELHO" , "Erros de integração.")
	*/
	If !Empty(aTodasAdmin)
		For nI := 1 To Len(aTodasAdmin)
			cAdminNome   := aTodasAdmin[nI, 1]
			nQtdCV       := 0
			nQtdRV       := 0
			nQtdErr      := 0
			cStatusGeral := "0"

			nPos := AScan(aAdminComMov, {|x| AllTrim(x[1]) == AllTrim(cAdminNome)})
			If nPos > 0
				nQtdCV  := aAdminComMov[nPos, 2]
				nQtdRV  := aAdminComMov[nPos, 3]
				nQtdErr := aAdminComMov[nPos, 6]

				If nQtdErr > 0
					cStatusGeral := "4"
				ElseIf aAdminComMov[nPos, 4] > 0
					cStatusGeral := "5"
				ElseIf nQtdRV > 0
					cStatusGeral := "3"
				ElseIf nQtdCV > 0
					cStatusGeral := "2"
				Endif
			EndIf

			RecLock(cAliasTmp, .T.)
			(cAliasTmp)->ADMIN_NOME := cAdminNome
			(cAliasTmp)->SITUACAO   := cStatusGeral
			(cAliasTmp)->QTD_CV     := nQtdCV
			(cAliasTmp)->QTD_RV     := nQtdRV
			(cAliasTmp)->QTD_ERR    := nQtdErr
			(cAliasTmp)->QTD_CBK    := IIf(nPos > 0, aAdminComMov[nPos, 4], 0)
			(cAliasTmp)->VLR_CBK    := IIf(nPos > 0, aAdminComMov[nPos, 5], 0)
			(cAliasTmp)->(MsUnlock())
		Next
	Endif

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPopulaCentro
Popula o browse de Centros com base na data e administradora selecionadas.
@type Function
@author Wanderley M Silva
@since 29/07/2025
@version 10.0 - Correção definitiva da lógica de NVL na query
@param cDataSel, string, Data no formato 'DD/MM/AAAA'.
@param cAdminSel, string, Nome da administradora selecionada.
/*/
//-----------------------------------------------------------------------------
Static Function fPopulaCentro(cDataSel, cAdminSel)

	Local nI             As Number
	Local aResultStatus  As Array
	Local cQuery         As Character
	Local cDataSql       As Character
	Local cFilAux        As Character
	Local cEmpresa       As Character
	Local cCentro        As Character
	Local nQtdCV         As Number
	Local nQtdRV         As Number
	Local nQtdCBK        As Number
	Local nVlrCBK        As Number
	Local cStatusGeral   As Character
	Local cPrefSit       As Character

	nI             := 0
	aResultStatus  := {}
	cDataSql       := DtoS(CToD(cDataSel))
	cPrefSit     := SuperGetMV( "CMV_PRFSIT" ,,"SIT")

	oTempTblCentro:Zap()

	If !Empty(aTodasFiliais)

		For nI := 1 To Len(aTodasFiliais)

			cFilAux       := AllTrim(aTodasFiliais[nI, 1])
			cEmpresa      := Substr(cFilAux, 1, 4)
			cCentro       := Substr(cFilAux, 7, 4)
			nQtdCV        := 0
			nQtdRV        := 0
			nQtdErr       := 0
			cStatusGeral  := "0"
			aResultStatus := {}

			If cEmpresa == "ERRO"
				//--------------------------------------------------------------
				// Bloco N/ESPEC: agrega tudo que chega com P14_FILORI vazio
				// (RV, CV, CBK e ERROs sem filial identificada na SAFRAPAY).
				//--------------------------------------------------------------
				cQuery := " SELECT "
				//PIX sempre conta como RV, nunca CV (regra Alan 04/08/2026 - ver fPopulaAdmin)
				//NVL protege contra P14_REDE NULL sumindo da contagem (bug 07/08/2026)
				//SEQPRO='2' e' RV, nao CV (bug 07/08/2026 - ver fPopulaAdmin)
				//Data de referencia (08/08/2026): CV usa P14_EMISSA, RV/CBK/Erro usam
				//P14_DTLANC - ver fPopulaAdmin. Filtro "CV fantasma" removido - CV e
				//RV agora aparecem em dias diferentes, sem duplicar visualmente.
				//SITEF sempre CV, nunca RV - convencao Alan/Wanderley 09/08/2026 (ver fPopulaAdmin)
				cQuery += "   NVL(SUM(CASE WHEN NOT (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) AND P14.P14_EMISSA = '"+cDataSql+"' AND ( P14.P14_MEIO = 'SITEF' OR ( TRIM(NVL(P14.P14_REDE,' ')) <> 'PIX' AND P14.P14_SEQPRO = '1' ) ) THEN 1 ELSE 0 END),0) AS QTD_CV, "
				cQuery += "   NVL(SUM(CASE WHEN NOT (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) AND P14.P14_MEIO <> 'SITEF' AND P14.P14_DTLANC = '"+cDataSql+"' AND ((TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_SEQPRO NOT IN ('5','6')) OR (TRIM(NVL(P14.P14_REDE,' ')) <> 'PIX' AND P14.P14_SEQPRO NOT IN ('1','5','6'))) THEN 1 ELSE 0 END),0) AS QTD_RV, "
				cQuery += "   NVL(SUM(CASE WHEN P14.P14_DTLANC = '"+cDataSql+"' AND P14.P14_SEQPRO IN ('5','6')                                   THEN 1 ELSE 0 END),0) AS QTD_CBK, "
				cQuery += "   NVL(SUM(CASE WHEN P14.P14_DTLANC = '"+cDataSql+"' AND P14.P14_SEQPRO IN ('5','6') THEN P14.P14_BRUTO ELSE 0 END),0) AS VLR_CBK, "
				//Erros com P14_FILORI em branco sao ignorados (regra Alan/Wanderley
				//08/08/2026) - como este bloco e' EXCLUSIVAMENTE de FILORI vazio
				//(ver WHERE abaixo), Qtd Erros aqui e' sempre zero.
				cQuery += "   0 AS QTD_ERR "
				cQuery += " FROM " + RetSqlName("P14") + " P14 "
				cQuery += " WHERE P14.P14_FILIAL >= ' ' AND P14.P14_FILIAL <= 'zzzzzzzzzz' "
				cQuery += "   AND ( P14.P14_EMISSA = '"+cDataSql+"' OR P14.P14_DTLANC = '"+cDataSql+"' ) "
				cQuery += "   AND P14.P14_MEIO   = '"+AllTrim(cAdminSel)+"'"
				cQuery += "   AND P14.P14_FILORI = ' ' "
				cQuery += "   AND P14.D_E_L_E_T_ = ' ' "
			Else
				//--------------------------------------------------------------
				// Bloco NORMAL: filiais com P14_FILORI preenchido.
				// Conta direto na P14, particionando pela filial origem
				// (P14_FILORI, resolvida via P43). SEM JOIN com a SE1: o PIX nao
				// gera titulo casavel por E1_NSUTEF/E1_ORIGEM, entao o INNER JOIN
				// descartava as vendas PIX (e podia duplicar quando havia mais de
				// um titulo pro mesmo NSU). Como todas as metricas ja saem de
				// colunas da P14, o JOIN so atribuia centro - papel que o proprio
				// P14_FILORI cumpre. Assim Centros bate com Meios.
				//--------------------------------------------------------------
				cQuery := " SELECT "
				//PIX sempre conta como RV, nunca CV (regra Alan 04/08/2026 - ver fPopulaAdmin)
				//NVL protege contra P14_REDE NULL sumindo da contagem (bug 07/08/2026)
				//SEQPRO='2' e' RV, nao CV (bug 07/08/2026 - ver fPopulaAdmin)
				//Data de referencia (08/08/2026): CV usa P14_EMISSA, RV/CBK usam
				//P14_DTLANC - ver fPopulaAdmin. Filtro "CV fantasma" removido - CV e
				//RV agora aparecem em dias diferentes, sem duplicar visualmente.
				//SITEF sempre CV, nunca RV - convencao Alan/Wanderley 09/08/2026 (ver fPopulaAdmin)
				cQuery += "   NVL(SUM(CASE WHEN NOT (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) AND P14.P14_EMISSA = '"+cDataSql+"' AND ( P14.P14_MEIO = 'SITEF' OR ( TRIM(NVL(P14.P14_REDE,' ')) <> 'PIX' AND P14.P14_SEQPRO = '1' ) ) THEN 1 ELSE 0 END),0) AS QTD_CV, "
				cQuery += "   NVL(SUM(CASE WHEN NOT (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) AND P14.P14_MEIO <> 'SITEF' AND P14.P14_DTLANC = '"+cDataSql+"' AND ((TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_SEQPRO NOT IN ('5','6')) OR (TRIM(NVL(P14.P14_REDE,' ')) <> 'PIX' AND P14.P14_SEQPRO NOT IN ('1','5','6'))) THEN 1 ELSE 0 END),0) AS QTD_RV, "
				cQuery += "   NVL(SUM(CASE WHEN P14.P14_DTLANC = '"+cDataSql+"' AND P14.P14_SEQPRO IN ('5','6')                                   THEN 1 ELSE 0 END),0) AS QTD_CBK, "
				cQuery += "   NVL(SUM(CASE WHEN P14.P14_DTLANC = '"+cDataSql+"' AND P14.P14_SEQPRO IN ('5','6') THEN P14.P14_BRUTO ELSE 0 END),0) AS VLR_CBK, "
				//Erro conta aqui normalmente - este bloco ja exige P14_FILORI <> ' '
				//e batendo com a empresa/centro (ver WHERE abaixo), entao qualquer
				//erro que passe por aqui tem centro encontrado na P43 e deve
				//contar. So o erro com FILORI EM BRANCO e' ignorado (bloco
				//N/ESPEC). Corrigido 08/08/2026 - estava fixo em 0, escondendo
				//erros legitimos que a Meios de Pagamento e o relatorio mostravam.
				cQuery += "   NVL(SUM(CASE WHEN P14.P14_DTLANC = '"+cDataSql+"' AND (P14.P14_STATUS = 'E' OR (TRIM(NVL(P14.P14_REDE,' ')) = 'PIX' AND P14.P14_STATUS = 'N')) THEN 1 ELSE 0 END),0) AS QTD_ERR "
				cQuery += " FROM " + RetSqlName("P14") + " P14 "
				cQuery += " WHERE P14.P14_FILIAL >= ' ' AND P14.P14_FILIAL <= 'zzzzzzzzzz' "
				cQuery += "   AND ( P14.P14_EMISSA = '"+cDataSql+"' OR P14.P14_DTLANC = '"+cDataSql+"' ) "
				cQuery += "   AND P14.P14_MEIO   = '"+AllTrim(cAdminSel)+"' "
				cQuery += "   AND P14.P14_FILORI <> ' ' "
				cQuery += "   AND SUBSTR(P14.P14_FILORI,1,4) = '"+cEmpresa+"' "
				cQuery += "   AND SUBSTR(P14.P14_FILORI,7,4) = '"+cCentro+"' "
				cQuery += "   AND P14.D_E_L_E_T_ = ' ' "
			Endif
			
			TCSqlToArr(ChangeQuery(cQuery), @aResultStatus)
			/*
			SITUACAO = '0'" , "BR_PRETO"    , "Sem Movimento.")
			SITUACAO = '2'" , "BR_AMARELO"  , "Conhecimento de Venda (CV).")
			SITUACAO = '3'" , "BR_VERDE"    , "Venda Recebida (RV).")
			SITUACAO = '4'" , "BR_VERMELHO" , "Erro de Integração.")
			*/
			If !Empty(aResultStatus)
				nQtdCV  := aResultStatus[1, 1]
				nQtdRV  := aResultStatus[1, 2]
				nQtdCBK := IIf(Len(aResultStatus[1]) >= 3, aResultStatus[1, 3], 0)
				nVlrCBK := IIf(Len(aResultStatus[1]) >= 4, aResultStatus[1, 4], 0)
				nQtdErr := IIf(Len(aResultStatus[1]) >= 5, aResultStatus[1, 5], 0)
				// Status: N/ESPEC prioriza ERR > CBK > RV > CV (igual ao browse de meios)
				If nQtdErr > 0
					cStatusGeral := "4"
				ElseIf nQtdCBK > 0
					cStatusGeral := "5"
				ElseIf nQtdRV > 0
					cStatusGeral := "3"
				ElseIf nQtdCV > 0
					cStatusGeral := "2"
				Endif
			Endif

			RecLock(cAliasTm3, .T.)
			(cAliasTm3)->EMPRESA  := IIf(cEmpresa == "ERRO", "N/ESP", cEmpresa)
			(cAliasTm3)->FILORI   := IIf(cEmpresa == "ERRO", "N/ESPEC", cFilAux)
			(cAliasTm3)->CENTRO   := IIf(cEmpresa == "ERRO", "N/ESP", cCentro)
			(cAliasTm3)->SITUACAO := cStatusGeral
			(cAliasTm3)->QTD_CV   := nQtdCV
			(cAliasTm3)->QTD_RV   := nQtdRV
			(cAliasTm3)->QTD_CBK  := nQtdCBK
			(cAliasTm3)->VLR_CBK  := nVlrCBK
			(cAliasTm3)->QTD_ERR  := nQtdErr
			(cAliasTm3)->(MsUnlock())
		Next
	Endif
Return

//==========================================================
// FUNÇÕES DE EVENTO (CLICKS) E UTILITÁRIAS
//==========================================================

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sSelmes
Ação executada ao trocar o mês no ComboBox.
@type Function
@author Wanderley M Silva
@since 23/07/2025
@param cMes, string, Mês selecionado no combo (ex: '07').
/*/
//-----------------------------------------------------------------------------
Static Function sSelmes(cMes)
	If ValType(oBrowseDia) == "O"
		fPopulaDias(cMes)
		oBrowseDia:Refresh(.T.)
		oPanMeio:Hide()
		oPanCentro:Hide()
	Endif
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ClickBrw1
Ação de duplo clique no browse diário.
@type Function
@author Wanderley M Silva
@since 24/07/2025
@param pcDtRec, string, Data da linha que recebeu o duplo clique.
/*/
//-----------------------------------------------------------------------------
Static Function ClickBrw1(pcDtRec)
	dDataSelecionada := CToD(pcDtRec)
	If ValType(oBrowseAdmin) == "O"
		FWMsgRun(, {|| fPopulaAdmin(pcDtRec) }, "Processando", "Buscando dados das administradoras...")
		oBrowseAdmin:Refresh(.T.)
		oPanMeio:Show()
		oPanCentro:Hide()
	Endif
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ClickBrwAdmin
Ação de duplo clique no browse de Administradoras.
@type Function
@author Wanderley M Silva
@since 24/07/2025
@param cAdminNome, string, Nome da administradora selecionada.
/*/
//-----------------------------------------------------------------------------
Static Function ClickBrwAdmin(cAdminNome)
	If ValType(oBrowseCentro) == "O"
		FWMsgRun(, {|| fPopulaCentro(DtoC(dDataSelecionada), AllTrim(cAdminNome)) }, "Processando", "Buscando detalhes por centro...")
		oBrowseCentro:Refresh(.T.)
		oPanCentro:Show()
	Endif
Return

Static Function ClickBrwCentro()
	FWMsgRun(, {|| U_F01105R1(CTOD((cAliasTm2)->DIA),CTOD((cAliasTm2)->DIA),(cAliasTmp)->ADMIN_NOME,AllTrim((cAliasTm3)->EMPRESA),AllTrim((cAliasTm3)->FILORI) ) }, "Processando", "Buscando dados...")
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} DiasDoMes
Retorna com a quantidade de Dias que tem no mes informado
@type Function
@author Atilio
@since 09/03/2022
/*/
//-----------------------------------------------------------------------------
Static Function DiasDoMes(dData)
	Local dUltimoDia As Date
	dUltimoDia := CToD("01/" + StrZero(Month(dData)+1,2) + "/" + AllTrim(Str(Year(dData))))
	If Month(dData) == 12
		dUltimoDia := CToD("01/01/" + AllTrim(Str(Year(dData)+1)))
	Endif
	dUltimoDia := dUltimoDia - 1
Return Day(dUltimoDia)

/*/{Protheus.doc} fAjustaSX1
Monta o SX1
@type function
@version V.12
@author Reinaldo Dias
@since 07/01/2022
/*/
Static Function fAjustaSX1(cPerg)

	Local aArea	    := GetArea()
    Local aEstrut   := {}
    Local aSX1      := {}
    Local aStruDic  := SX1->( dbStruct() )
    Local nI        := 0
    Local nJ        := 0
    Local nTam1     := Len( SX1->X1_GRUPO )
    Local nTam2     := Len( SX1->X1_ORDEM )

    aEstrut := { "X1_GRUPO" , "X1_ORDEM"  , "X1_PERGUNT", "X1_PERSPA" , "X1_PERENG" , "X1_VARIAVL", "X1_TIPO"   , ;
                "X1_TAMANHO", "X1_DECIMAL", "X1_PRESEL" , "X1_GSC"    , "X1_VALID"  , "X1_VAR01"  , "X1_DEF01"  , ;
                "X1_DEFSPA1", "X1_DEFENG1", "X1_CNT01"  , "X1_VAR02"  , "X1_DEF02"  , "X1_DEFSPA2", "X1_DEFENG2", ;
                "X1_CNT02"  , "X1_VAR03"  , "X1_DEF03"  , "X1_DEFSPA3", "X1_DEFENG3", "X1_CNT03"  , "X1_VAR04"  , ;
                "X1_DEF04"  , "X1_DEFSPA4", "X1_DEFENG4", "X1_CNT04"  , "X1_VAR05"  , "X1_DEF05"  , "X1_DEFSPA5", ;
                "X1_DEFENG5", "X1_CNT05"  , "X1_F3"     , "X1_PYME"   , "X1_GRPSXG" , "X1_HELP"   , "X1_PICTURE", ;
                "X1_IDFIL"   }

            //GRUPO,ORDEM,PERGUNT                         ,PERSPA,PERENG,VARIAVL ,TIPO,TAMANHO,DECIMAL,PRESEL,GSC,VALID,VAR01     ,DEF01            ,DEFSPA1,DEFENG1,CNT01,VAR02,DEF02            ,DEFSPA2,DEFENG2,CNT02,VAR03,DEF03            ,DEFSPA3,DEFENG3,CNT03,VAR04,DEF04            ,DEFSPA4,DEFENG4,CNT04,VAR05,DEF05            ,DEFSPA5,DEFENG5,CNT05,F3      ,PYME,GRPSXG,HELP,PICTURE,IDFIL
    AAdd(aSX1,{cPerg,'01','Ano de Referencia?            ',''    ,''    ,'MV_CH1','C' ,04     ,0      ,1     ,'G',''   ,'MV_PAR01','               ',''     ,''     ,''   ,''   ,'               ',''    ,''     ,''   ,''   ,'               ',''     ,''    ,''   ,''   ,'               ',''     ,''     ,''   ,''   ,'               ',''     ,''     ,''  ,''      ,''  ,''    ,''  ,''     ,''  })

    DBSelectArea("SX1")
    DBSetOrder(1)

    For nI := 1 To Len( aSX1 )
		If !SX1->(DBSeek(PadR(aSX1[nI][1],nTam1)+PadR(aSX1[nI][2],nTam2)))
			RecLock( "SX1", .T. )
			For nJ := 1 To Len( aSX1[nI] )
				If aScan( aStruDic, { |aX| PadR(aX[1],10) == PadR(aEstrut[nJ],10)}) > 0
					SX1->( FieldPut(FieldPos(aEstrut[nJ]),aSX1[nI][nJ]))
				EndIf
			Next
			MsUnLock()
		Endif
    Next

    RestArea(aArea)
Return
Return NIL
