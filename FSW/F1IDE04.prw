//Bibliotecas
#include "protheus.ch"
#include "totvs.ch"
#include "fwmbrowse.ch"
#include "fwmvcdef.ch"

// Filtro avançado CAOA (Chamado 000871): o mesmo do monitor de importação XML (CAA05X01)
#define FAV_QTD_FILTROS       6          // filtros avançados da pergunta
#define FAV_SIM               1          // opção "Sim" da pergunta
#define FAV_NAO               2          // opção "Não" da pergunta
#define FAV_TAM_CPF           11         // dígitos do CPF
#define FAV_TAM_CNPJ          14         // dígitos do CNPJ

// Exclusão no monitor (Chamado 000995): usuários e grupos que podem excluir
#define EXC_PARAM             "FS_EXCDLRE"

//Variveis Estaticas
Static cTitulo := "MONITOR - INTEGRAÇÃO DE ENTRADA DEALERNET"
Static cTabPai := "P25"
Static cTabFilho := "P26"
Static oBrwP25 := Nil    // browse ativo do monitor: o filtro avançado do menu (F1IDE04F) é aplicado nele
Static cFiltAv := ""     // filtro avançado CAOA em uso no monitor: a lista do Excluir (F1IDE04E) traz os registros dele

/*/{Protheus.doc} User Function F1IDE04
Monitor de integração de entradas
@author Gilvan Reis
@since 27/12/2024
@version 1.0
@type function
@history 19/11/2026, Odair Junior, Filtro avançado CAOA igual ao do monitor de importação XML (CAA05X01, Chamado 000871): pergunta na abertura do monitor e opção "Filtro Avançado CAOA" no menu (F1IDE04F).
@history 24/11/2026, Joni (TOTVS), Chamado 000995: opção "Excluir" no menu (F1IDE04E), como a do monitor de XML de saídas (CAA05X01). Marca um ou vários registros e exclui da P25 os pendentes ou com erro, com os itens da P26 do mesmo documento; nota integrada (S) e registro de cancelamento são recusados e aparecem no resumo. Só para os usuários e grupos do parâmetro FS_EXCDLRE (vazio: ninguém). Nada é alterado no Livro Fiscal.
/*/

User Function F1IDE04()

	Local aArea     := FWGetArea()
	Local oBrowse
	Local nIgnore   := 1

	Private aRotina := {}

	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cTabPai)
	oBrowse:SetDescription(cTitulo)

	oBrowse:AddLegend( "P25->P25_STATUS == 'P' ",	"YELLOW",	"Pendente de integração" )
	oBrowse:AddLegend( "P25->P25_STATUS == 'E' ",	"RED"   ,	"Erro de integração" )
	oBrowse:AddLegend( "P25->P25_STATUS == 'S' ",	"GREEN" ,	"Nota integrada")
	
	//Filtro avançado CAOA na abertura, como no CAA05X01 (Chamado 000871)
	oBrwP25 := oBrowse
	FiltroAv(.F.)

	//Ativa a Browse
	oBrowse:Activate()
	oBrwP25 := Nil
	cFiltAv := ""

	//Tratativa para ignorar warnings de ViewDef e ModelDef nunca chamados
	If nIgnore == 0
		ModelDef()
		ViewDef()
	EndIf

	FWRestArea(aArea)

Return Nil

/*/{Protheus.doc} MenuDef
Menu de opcoes na funcao F1IDE04
@author Gilvan Reis
@since 27/12/2024
@version 1.0
@type function
@history 19/11/2026, Odair Junior, Opção "Filtro Avançado CAOA" (F1IDE04F).
@history 24/11/2026, Joni (TOTVS), Chamado 000995: opção "Excluir" (F1IDE04E), um ou vários registros marcados, só para o parâmetro FS_EXCDLRE.
/*/

Static Function MenuDef()

	Local aRotina := {}

	//Adicionando opcoes do menu
    ADD OPTION aRotina TITLE "Processa"           ACTION 'u_fProcInt'      OPERATION 6                      ACCESS 0
	ADD OPTION aRotina TITLE "Imp.CSV"            ACTION 'u_fImpCsv'       OPERATION 8                      ACCESS 0
	ADD OPTION aRotina TITLE 'Altera Doc'         ACTION 'VIEWDEF.F1IDE04' OPERATION MODEL_OPERATION_UPDATE ACCESS 0 
    Add Option aRotina Title "Visualiza Doc."     ACTION 'VIEWDEF.F1IDE04' OPERATION OP_VISUALIZAR	        ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'            ACTION 'u_F1IDE04E'      OPERATION 5                      ACCESS 0  //Chamado 000995
	ADD OPTION aRotina TITLE 'Legenda'	          ACTION 'u_fLegenda'	   OPERATION 7			            ACCESS 0
	ADD OPTION aRotina TITLE 'Relatorio Logs'	  ACTION 'u_F01235R1'	   OPERATION 6			            ACCESS 0
	ADD OPTION aRotina TITLE 'Filtro Avançado CAOA' ACTION 'u_F1IDE04F'  OPERATION 9			            ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Modelo de dados na funcao F1IDE04
@author Gilvan Reis
@since 27/12/2024
@version 1.0
@type function
/*/

Static Function ModelDef()
	Local oStruPai    := FWFormStruct(1, cTabPai)
	Local oStr1  := FWFormStruct(1, cTabFilho)
	Local oStr2 := FWFormStruct(1, cTabFilho)
	Local aRel1       := {}
	Local aRel2       := {}
	Local oModel
	Local bPre        := Nil
	Local bPos        := Nil
	Local bCancel     := Nil

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("F1IDE04M", bPre, bPos, /*bCommit*/, bCancel)

	oModel:AddFields("P25MASTER", /*cOwner*/, oStruPai)
	oModel:AddGrid("P26DETAIL","P25MASTER",oStr1,/*bLinePre*/, /*bLinePost*/,/*bPre - Grid Inteiro*/,/*bPos - Grid Inteiro*/,/*bLoad - Carga do modelo manualmente*/)
	oModel:AddGrid("P26DETAIL","P25MASTER",oStr2,/*bLinePre*/, /*bLinePost*/,/*bPre - Grid Inteiro*/,/*bPos - Grid Inteiro*/,/*bLoad - Carga do modelo manualmente*/)

	oModel:SetDescription(cTitulo)
	oModel:GetModel("P25MASTER"):SetDescription( "Dados")
	oModel:GetModel("P26DETAIL"):SetDescription( "Grid")
	oModel:SetPrimaryKey({})

	//Fazendo o relacionamento
	aAdd(aRel1, {"P26_FILIAL", "FWxFilial('P25')"} )
	aAdd(aRel1, {"P26_NUMDOC", "P25_NUMDOC"})
	aAdd(aRel1, {"P26_SERIE", "P25_SERIE"})

	aAdd(aRel2, {"P26_FILIAL", "FWxFilial('P25')"} )
	aAdd(aRel2, {"P26_NUMDOC", "P25_NUMDOC"})
	aAdd(aRel2, {"P26_SERIE", "P25_SERIE"})

	oModel:SetRelation("P26DETAIL", aRel1, P26->(IndexKey(1)))
	oModel:SetRelation("P26DETAIL", aRel2, P26->(IndexKey(1)))

Return oModel

/*/{Protheus.doc} ViewDef
Visualizacao de dados na funcao F1IDE04
@author Gilvan Reis
@since 27/12/2024
@version 1.0
@type function
/*/

Static Function ViewDef()

	Local oModel    := FWLoadModel("F1IDE04")
	Local oStruPai  := FWFormStruct(2, cTabPai  , {|cCampo| AllTrim(cCampo) $ "P25_ERPORI|P25_CGCCAO|P25_NUMDOC|P25_SERIE|P25_TPDOC|P25_ESPECI|P25_CODCLI|P25_CGC|P25_DTEMIS|P25_DTDIGI|"+;
	                                                                          "P25_CHVNFE|P25_STATUS|P25_LOGIMP|P25_DTIMPO|P25_DESCON|P25_FRETE|P25_DESPES|P25_SEGURO|P25_BASPIS|P25_VLRPIS|"+;
																			  "P25_BASCOF|P25_VALCOF|P25_BASIPI|P25_VALIPI|P25_BASICM|P25_VLRICM|P25_BASIST|P25_VLRIST"})

	Local oStr1     := FWFormStruct(2, cTabFilho, {|cCampo| AllTrim(cCampo) $ "P26_ERPORI|P26_CGCCAO|P26_NUMDOC|P26_SERIE|P26_TPDOC|P26_ESPECI|P26_CODCLI|P26_CGC|P26_DTEMIS|P26_DTDIGI|"+;
	                                                                          "P26_ITEM|P26_QUANT|P26_VUNIT|P26_TOTAL|P26_CFOP|P26_VALDES|P26_VALFRE|P26_VALDPS|P26_VALSEG|P26_BASPIS|P26_ALQPIS|"+;
																			  "P26_VALPIS|P26_BASCOF|P26_ALQCOF|P26_VALCOF|P26_BASIPI|P26_ALQIPI|P26_VALIPI|P26_BASICM|P26_ALQICM|P26_VALICM|P26_BASIST|"+;
																			  "P26_ALQIST|P26_VALIST|P26_CSTICM|P26_CSTPIS|P26_CSTCOF|P26_CSTIPI|P26_NATOPE|P26_DOCORI|"})
																			  
	Local oStr2     := FWFormStruct(2, cTabFilho, {|cCampo| AllTrim(cCampo) $ "P26_CODPRO|P26_DESCRI|P26_TPPROD|P26_UM|P26_NCM|P26_ORIGEM|P26_LOCPAD|P26_GRUPO|P26_ITEMCT|"+;
	                                                                          "P26_LOCREC|P26_INTERG|P26_CLVL|P26_CONTA"})
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_P25"  ,  oStruPai  ,  "P25MASTER")
	oView:AddGrid("VIEW_FILHO1",  oStr1     ,  "P26DETAIL")
	oView:AddGrid("VIEW_FILHO2",  oStr2     ,  "P26DETAIL")

	oView:CreateHorizontalBox("CABEC", 60)
	oView:CreateHorizontalBox("GRID", 40)

	//CRIANDO FLDER
	oView:CreateFolder('PASTA_FILHOS','GRID')
	oView:AddSheet('PASTA_FILHOS','ABA_FILHO1','Dados para NF')
	oView:AddSheet('PASTA_FILHOS','ABA_FILHO2','Produtos Dealernet')

	//CRIANDO VINCULOS
	oView:CreateHorizontalBox('ITENS_FILHO1',100,,,'PASTA_FILHOS','ABA_FILHO1')
	oView:CreateHorizontalBox('ITENS_FILHO2',100,,,'PASTA_FILHOS','ABA_FILHO2')
	
	oView:SetOwnerView("VIEW_P25", "CABEC")
	oView:SetOwnerView("VIEW_FILHO1", "ITENS_FILHO1")
	oView:SetOwnerView("VIEW_FILHO2", "ITENS_FILHO2")

	oView:EnableTitleView("VIEW_P25", "Cabeçalho")
	
Return oView

/*/{Protheus.doc} fLegenda
Função para mostrar a legenda
@version 1.0
/*/
User Function fLegenda()

	Local aLegenda := {}

	//Monta as cores
	AADD(aLegenda,{"BR_VERDE"   ,   "Nota integrada."  })
	AADD(aLegenda,{"BR_VERMELHO",	"Erro de integração."})
	AADD(aLegenda,{"BR_AMARELO" ,	"Pendente de integração."})

	BrwLegenda("STATUS INTEGRAÇÃO", "Status", aLegenda)

Return

/*/{Protheus.doc} fImpCsv
Função para importar um CSV
@version 1.0    
/*/
User Function fImpCsv()

	U_F01IDE01()

Return Nil

/*/{Protheus.doc} fProcInt
Função para processar a integração
@version 1.0    
/*/
User Function fProcInt()

	U_F01IDE02()

Return Nil

/*/{Protheus.doc} F1IDE04F
Opção "Filtro Avançado CAOA" do menu do monitor: o mesmo filtro avançado do monitor de importação XML (CAA05X01,
Chamado 000871), com os campos da P25.
@type user function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@return nil
/*/
User Function F1IDE04F()

	FiltroAv(.T.)

Return Nil

/*/{Protheus.doc} F1IDE04E
Opção "Excluir" do menu do monitor (Chamado 000995), como a do monitor de XML de saídas (CAA05X01): tira registros da
fila da integração (P25 e itens da P26 do mesmo documento). Abre a lista para marcar um ou vários registros e excluir de
uma vez; no fim mostra o resumo com os excluídos e os recusados, com o motivo.
Quem pode excluir: os usuários e grupos do parâmetro FS_EXCDLRE (ExcPode). Parâmetro vazio ou inexistente: ninguém exclui.
A lista traz os registros do Filtro Avançado CAOA em uso (qualquer status) ou, sem ele, os pendentes e com erro, sempre
com o registro posicionado no monitor em primeiro (duplo clique marca; clique no cabeçalho marca todos).
Só exclui registro pendente (P) ou com erro (E) que não seja cancelamento. Recusa a nota integrada (S), que já está no
Livro Fiscal, e o registro de cancelamento enviado pelo DealerNet (formulário próprio e cancelada = S), porque sem ele a
nota continuaria ativa no Livro Fiscal. Nada é alterado na SF1/SD1/SF3/SFT.
@type user function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@return nil
/*/
User Function F1IDE04E()

	Local aArea     As Array
	Local cMotivo   As Character
	Local nRecAtu   As Numeric

	aArea   := FWGetArea()
	cMotivo := ""
	nRecAtu := 0

	If !ExcPode(@cMotivo)
		FWAlertWarning(cMotivo, "Excluir")
		FWRestArea(aArea)
		Return Nil
	EndIf

	DbSelectArea("P25")
	If !P25->(Eof()) .And. !P25->(Deleted())
		nRecAtu := P25->(Recno())
	EndIf

	ExcTela(nRecAtu)

	FWRestArea(aArea)

	//Volta o monitor para o início: o registro posicionado pode ter sido excluído
	P25->(DbGoTop())
	If oBrwP25 != Nil
		oBrwP25:Refresh(.T.)
	EndIf

Return Nil

/*/{Protheus.doc} ExcPode
Confere se o usuário pode excluir no monitor pelo parâmetro FS_EXCDLRE: códigos ou logins de usuário e grupos com o
prefixo G: (ex.: 000123;joao.silva;G:000045), separados por ; (também aceita | , e /). Vazio ou inexistente: ninguém.
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@param cMotivo, character, Mensagem da recusa (por referência)
@return logical, .T. quando o usuário está liberado
/*/
Static Function ExcPode(cMotivo)

	Local aGrupos   As Array
	Local aItens    As Array
	Local cCodUsr   As Character
	Local cItem     As Character
	Local cLista    As Character
	Local cLogin    As Character
	Local lPode     As Logical
	Local nItem     As Numeric
	Local xLista

	xLista  := SuperGetMV(EXC_PARAM, .F., "")
	cLista  := IIf(ValType(xLista) == "C", Upper(AllTrim(xLista)), "")
	cCodUsr := RetCodUsr()
	cLogin  := AllTrim(UsrRetName(cCodUsr))
	aGrupos := {}
	aItens  := {}
	cItem   := ""
	lPode   := .F.
	nItem   := 0

	If Empty(cLista)
		cMotivo := "Exclusão não liberada: o parâmetro " + EXC_PARAM + " está vazio, então nenhum usuário pode excluir." + CRLF + CRLF + ;
			"Peça ao administrador para informar no parâmetro os usuários (código ou login) e os grupos (G:código) que podem excluir."
		Return .F.
	EndIf

	aGrupos := UsrRetGrp(cLogin, cCodUsr)
	If ValType(aGrupos) != "A"
		aGrupos := {}
	EndIf

	cLista := StrTran(StrTran(StrTran(cLista, "|", ";"), ",", ";"), "/", ";")
	aItens := StrTokArr(cLista, ";")

	For nItem := 1 To Len(aItens)
		cItem := AllTrim(aItens[nItem])
		If Left(cItem, 2) == "G:"
			cItem := AllTrim(SubStr(cItem, 3))
			lPode := !Empty(cItem) .And. aScan(aGrupos, {|cGrp| AllTrim(cGrp) == cItem}) > 0
		Else
			lPode := !Empty(cItem) .And. (cItem == cCodUsr .Or. cItem == Upper(cLogin))
		EndIf
		If lPode
			Exit
		EndIf
	Next nItem

	If !lPode
		cMotivo := "O usuário " + cLogin + " (" + cCodUsr + ") não tem permissão para excluir registros do monitor." + CRLF + CRLF + ;
			"A exclusão é liberada pelo parâmetro " + EXC_PARAM + ", com os usuários e grupos autorizados. Fale com o administrador."
	EndIf

Return lPode

/*/{Protheus.doc} ExcTela
Lista para marcar os registros a excluir (FWMarkBrowse sobre tabela temporária, como no F0102011), com os botões
"Excluir marcados" e "Sair". Clicar no cabeçalho da marcação marca ou desmarca todos.
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@param nRecAtu, numeric, RECNO da P25 posicionada no monitor (0 quando não há)
@return nil
/*/
Static Function ExcTela(nRecAtu)

	Local aEstru    As Array
	Local cAliTmp   As Character
	Local nRegs     As Numeric
	Local oMark     As Object
	Local oTmpTab   As Object

	cAliTmp := GetNextAlias()
	nRegs   := 0
	oMark   := Nil
	aEstru  := {}

	aAdd(aEstru, {"TMP_OK"    , "C", 2, 0})
	aAdd(aEstru, {"TMP_STATUS", "C", 1, 0})
	aAdd(aEstru, {"TMP_SITUA" , "C", 9, 0})
	aAdd(aEstru, {"TMP_TIPO"  , "C", 12, 0})
	aAdd(aEstru, {"TMP_NUMDOC", "C", TamSX3("P25_NUMDOC")[1], 0})
	aAdd(aEstru, {"TMP_SERIE" , "C", TamSX3("P25_SERIE")[1], 0})
	aAdd(aEstru, {"TMP_CGC"   , "C", TamSX3("P25_CGC")[1], 0})
	aAdd(aEstru, {"TMP_CGCCAO", "C", TamSX3("P25_CGCCAO")[1], 0})
	aAdd(aEstru, {"TMP_DTEMIS", "D", 8, 0})
	aAdd(aEstru, {"TMP_CODCLI", "C", TamSX3("P25_CODCLI")[1], 0})
	aAdd(aEstru, {"TMP_CHVNFE", "C", TamSX3("P25_CHVNFE")[1], 0})
	aAdd(aEstru, {"TMP_RECNO" , "N", 12, 0})

	oTmpTab := FWTemporaryTable():New(cAliTmp)
	oTmpTab:SetFields(aEstru)
	oTmpTab:Create()

	nRegs := ExcCarga(cAliTmp, nRecAtu)

	If nRegs == 0
		oTmpTab:Delete()
		FWAlertInfo(IIf(Empty(cFiltAv), "Não há registros pendentes ou com erro no monitor.", ;
			"Nenhum registro no Filtro Avançado CAOA em uso."), "Excluir")
		Return Nil
	EndIf

	(cAliTmp)->(DbGoTop())

	oMark := FWMarkBrowse():New()
	oMark:SetAlias(cAliTmp)
	oMark:SetTemporary(.T.)
	oMark:SetDescription("Excluir do monitor de entradas DealerNet - " + ;
		IIf(Empty(cFiltAv), "registros pendentes e com erro", "registros do Filtro Avançado CAOA em uso") + ;
		" (duplo clique marca o registro; clique no cabeçalho marca todos)")
	oMark:SetFieldMark("TMP_OK")
	oMark:AddLegend("TMP_STATUS == 'P'", "YELLOW", "Pendente de integração")
	oMark:AddLegend("TMP_STATUS == 'E'", "RED"   , "Erro de integração")
	oMark:AddLegend("TMP_STATUS == 'S'", "GREEN" , "Nota integrada (não é excluída)")
	oMark:SetColumns(ExcCols(cAliTmp))
	oMark:SetIgnoreARotina(.T.)
	oMark:SetMenuDef("")
	oMark:DisableDetails()
	oMark:SetAllMark({|| oMark:AllMark()})

	oMark:AddButton("Excluir marcados", {|| ExcProc(oMark, cAliTmp)}, , 4)
	oMark:AddButton("Sair"            , {|| CloseBrowse()}, , 5)

	oMark:Activate()

	oTmpTab:Delete()

Return Nil

/*/{Protheus.doc} ExcCarga
Carrega a lista: com o Filtro Avançado CAOA em uso, os registros do filtro (qualquer status); sem ele, os pendentes e com
erro. O registro posicionado no monitor sempre entra, em primeiro.
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@param cAliTmp, character, Alias da tabela temporária
@param nRecAtu, numeric, RECNO da P25 posicionada no monitor
@return numeric, Quantidade de registros na lista
/*/
Static Function ExcCarga(cAliTmp, nRecAtu)

	Local bFiltro
	Local cAliQry   As Character
	Local cTodos    As Character
	Local lEntra    As Logical
	Local nRegs     As Numeric

	cAliQry := GetNextAlias()
	cTodos  := IIf(Empty(cFiltAv), "N", "S")
	bFiltro := IIf(Empty(cFiltAv), Nil, &("{|| " + cFiltAv + "}"))
	lEntra  := .F.
	nRegs   := 0

	BeginSQL Alias cAliQry
		Column P25_DTEMIS As Date
		SELECT P25.P25_STATUS, P25.P25_NUMDOC, P25.P25_SERIE, P25.P25_CGC, P25.P25_CGCCAO, P25.P25_DTEMIS, P25.P25_CODCLI,
			P25.P25_CHVNFE, P25.P25_FORMUL, P25.P25_CANC, P25.R_E_C_N_O_ RECP25,
			CASE WHEN P25.R_E_C_N_O_ = %Exp:nRecAtu% THEN 0 ELSE 1 END ORDEM
		FROM %Table:P25% P25
		WHERE P25.P25_FILIAL = %xFilial:P25%
		AND ( %Exp:cTodos% = 'S' OR P25.P25_STATUS IN ('P', 'E') OR P25.R_E_C_N_O_ = %Exp:nRecAtu% )
		AND P25.%NotDel%
		ORDER BY ORDEM, P25.P25_DTEMIS, P25.P25_NUMDOC, P25.R_E_C_N_O_
	EndSQL

	While (cAliQry)->(!Eof())
		lEntra := (cAliQry)->RECP25 == nRecAtu .Or. bFiltro == Nil
		If !lEntra
			//O filtro avançado usa os nomes dos campos da P25, que são os mesmos da consulta
			lEntra := (cAliQry)->(Eval(bFiltro))
		EndIf
		If lEntra
			RecLock(cAliTmp, .T.)
			(cAliTmp)->TMP_OK     := ""
			(cAliTmp)->TMP_STATUS := (cAliQry)->P25_STATUS
			(cAliTmp)->TMP_SITUA  := IIf((cAliQry)->P25_STATUS == "S", "Integrada", IIf((cAliQry)->P25_STATUS == "E", "Erro", "Pendente"))
			(cAliTmp)->TMP_TIPO   := IIf(Upper(AllTrim((cAliQry)->P25_FORMUL)) == "S" .And. ;
				Upper(AllTrim((cAliQry)->P25_CANC)) == "S", "Cancelamento", "Nota")
			(cAliTmp)->TMP_NUMDOC := (cAliQry)->P25_NUMDOC
			(cAliTmp)->TMP_SERIE  := (cAliQry)->P25_SERIE
			(cAliTmp)->TMP_CGC    := (cAliQry)->P25_CGC
			(cAliTmp)->TMP_CGCCAO := (cAliQry)->P25_CGCCAO
			(cAliTmp)->TMP_DTEMIS := (cAliQry)->P25_DTEMIS
			(cAliTmp)->TMP_CODCLI := (cAliQry)->P25_CODCLI
			(cAliTmp)->TMP_CHVNFE := (cAliQry)->P25_CHVNFE
			(cAliTmp)->TMP_RECNO  := (cAliQry)->RECP25
			(cAliTmp)->(MsUnlock())
			nRegs++
		EndIf
		(cAliQry)->(DbSkip())
	EndDo
	(cAliQry)->(DbCloseArea())

Return nRegs

/*/{Protheus.doc} ExcCols
Colunas da lista de exclusão.
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@param cAliTmp, character, Alias da tabela temporária
@return array, Objetos FWBrwColumn
/*/
Static Function ExcCols(cAliTmp)

	Local aCols     As Array
	Local aDef      As Array
	Local nCol      As Numeric
	Local oCol      As Object

	aCols := {}
	aDef  := {}
	nCol  := 0
	oCol  := Nil

	aAdd(aDef, {"Situação"        , "TMP_SITUA" , "C", 9, ""})
	aAdd(aDef, {"Tipo"            , "TMP_TIPO"  , "C", 12, ""})
	aAdd(aDef, {"Num. Nota"       , "TMP_NUMDOC", "C", TamSX3("P25_NUMDOC")[1], "@!"})
	aAdd(aDef, {"Série"           , "TMP_SERIE" , "C", TamSX3("P25_SERIE")[1], "@!"})
	aAdd(aDef, {"Emitente (CNPJ)" , "TMP_CGC"   , "C", TamSX3("P25_CGC")[1], "@!"})
	aAdd(aDef, {"Dt. Emissão"     , "TMP_DTEMIS", "D", 8, ""})
	aAdd(aDef, {"CNPJ CAOA"       , "TMP_CGCCAO", "C", TamSX3("P25_CGCCAO")[1], "@!"})
	aAdd(aDef, {"Cod. DealerNet"  , "TMP_CODCLI", "C", TamSX3("P25_CODCLI")[1], "@!"})
	aAdd(aDef, {"Chave NFe"       , "TMP_CHVNFE", "C", TamSX3("P25_CHVNFE")[1], "@!"})

	For nCol := 1 To Len(aDef)
		oCol := FWBrwColumn():New()
		oCol:SetData(&("{|| " + cAliTmp + "->" + aDef[nCol][2] + "}"))
		oCol:SetTitle(aDef[nCol][1])
		oCol:SetType(aDef[nCol][3])
		oCol:SetSize(aDef[nCol][4])
		oCol:SetDecimal(0)
		oCol:SetPicture(aDef[nCol][5])
		aAdd(aCols, oCol)
	Next nCol

Return aCols

/*/{Protheus.doc} ExcProc
Botão "Excluir marcados": pede a confirmação, exclui um a um (ExcReg), mostra o resumo e volta ao monitor.
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@param oMark, object, Lista de exclusão
@param cAliTmp, character, Alias da tabela temporária
@return nil
/*/
Static Function ExcProc(oMark, cAliTmp)

	Local aExcl     As Array
	Local aRecus    As Array
	Local cMarca    As Character
	Local nMarcad   As Numeric

	aExcl   := {}
	aRecus  := {}
	cMarca  := oMark:Mark()
	nMarcad := 0

	(cAliTmp)->(DbGoTop())
	While (cAliTmp)->(!Eof())
		If (cAliTmp)->TMP_OK == cMarca
			nMarcad++
		EndIf
		(cAliTmp)->(DbSkip())
	EndDo

	If nMarcad == 0
		FWAlertWarning("Nenhum registro marcado. Marque os registros a excluir.", "Excluir")
		(cAliTmp)->(DbGoTop())
		Return Nil
	EndIf

	If !FWAlertYesNo("Excluir " + cValToChar(nMarcad) + " registro(s) marcado(s) do monitor?" + CRLF + CRLF + ;
			"Os registros saem do monitor e deixam de ser processados pela integração. Nada é alterado no Livro Fiscal." + CRLF + CRLF + ;
			"Nota já integrada (verde) e registro de cancelamento não são excluídos: aparecem no resumo como recusados.", "Excluir")
		(cAliTmp)->(DbGoTop())
		Return Nil
	EndIf

	Processa({|| ExcLote(cAliTmp, cMarca, nMarcad, aExcl, aRecus)}, "Excluir", "Excluindo registros do monitor...", .F.)

	ExcResumo(aExcl, aRecus)

	CloseBrowse()

Return Nil

/*/{Protheus.doc} ExcLote
Exclui os registros marcados, um a um, e separa os excluídos dos recusados (com o motivo).
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@param cAliTmp, character, Alias da tabela temporária
@param cMarca, character, Marca da lista
@param nMarcad, numeric, Quantidade de marcados (régua)
@param aExcl, array, Excluídos (texto por registro), preenchido aqui
@param aRecus, array, Recusados (texto por registro com o motivo), preenchido aqui
@return nil
/*/
Static Function ExcLote(cAliTmp, cMarca, nMarcad, aExcl, aRecus)

	Local cDesc     As Character
	Local cMotivo   As Character
	Local nOutros   As Numeric
	Local nQtdP26   As Numeric

	ProcRegua(nMarcad)

	(cAliTmp)->(DbGoTop())
	While (cAliTmp)->(!Eof())
		If (cAliTmp)->TMP_OK == cMarca
			cDesc   := "Nota " + AllTrim((cAliTmp)->TMP_NUMDOC) + " série " + AllTrim((cAliTmp)->TMP_SERIE) + ;
				", emitente " + AllTrim((cAliTmp)->TMP_CGC)
			cMotivo := ""
			nOutros := 0
			nQtdP26 := 0
			IncProc(cDesc)

			If ExcReg((cAliTmp)->TMP_RECNO, @cMotivo, @nQtdP26, @nOutros)
				aAdd(aExcl, cDesc + ": excluído; " + IIf(nOutros > 0, ;
					"itens mantidos, porque há outro registro do mesmo documento no monitor.", ;
					"itens excluídos: " + cValToChar(nQtdP26) + "."))
			Else
				aAdd(aRecus, cDesc + ": " + cMotivo)
			EndIf
		EndIf
		(cAliTmp)->(DbSkip())
	EndDo

Return Nil

/*/{Protheus.doc} ExcReg
Exclui um registro da P25 e os itens da P26 do mesmo documento. O documento é a chave usada pelo F01IDE01/F01IDE02:
CNPJ CAOA + número (com e sem zeros à esquerda) + série + CNPJ do emitente. Se houver outro registro ativo do mesmo
documento na P25, os itens da P26 ficam, porque o F01IDE02 usa esses itens para o outro registro.
Não usa a exclusão do MVC (VIEWDEF, operação 5) porque a relação P25 x P26 do modelo é só filial + número + série:
apagaria também itens de outro emitente com o mesmo número e série.
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@param nRecP25, numeric, RECNO da P25
@param cMotivo, character, Motivo da recusa (por referência)
@param nQtdP26, numeric, Itens da P26 excluídos (por referência)
@param nOutros, numeric, Outros registros ativos do mesmo documento (por referência)
@return logical, .T. quando excluiu
/*/
Static Function ExcReg(nRecP25, cMotivo, nQtdP26, nOutros)

	Local cAliasQry As Character
	Local cCgc      As Character
	Local cCgcCao   As Character
	Local cDoc      As Character
	Local cDocPad   As Character
	Local cDocSZ    As Character
	Local cSerie    As Character
	Local lExcluiu  As Logical

	cAliasQry := ""
	lExcluiu  := .F.
	nQtdP26   := 0
	nOutros   := 0

	DbSelectArea("P25")
	P25->(DbGoTo(nRecP25))

	If P25->(Eof()) .Or. P25->(Deleted())
		cMotivo := "o registro não existe mais no monitor (já foi excluído)."
		Return .F.
	EndIf

	If P25->P25_STATUS == "S"
		cMotivo := MsgIntegr()
		Return .F.
	EndIf

	If Upper(AllTrim(P25->P25_FORMUL)) == "S" .And. Upper(AllTrim(P25->P25_CANC)) == "S"
		cMotivo := "registro de cancelamento enviado pelo DealerNet: não é excluído pelo monitor, porque sem ele a nota " + ;
			"continuaria ativa no Livro Fiscal."
		Return .F.
	EndIf

	cDoc    := AllTrim(P25->P25_NUMDOC)
	cDocPad := PadL(cDoc, 9, "0")
	cDocSZ  := IIf(Val(cDoc) > 0, cValToChar(Val(cDoc)), cDoc)
	cSerie  := P25->P25_SERIE
	cCgc    := P25->P25_CGC
	cCgcCao := P25->P25_CGCCAO

	//Outro registro ativo do mesmo documento (ex.: a nota integrada e um reenvio dela)
	cAliasQry := GetNextAlias()
	BeginSQL Alias cAliasQry
		SELECT COUNT(*) QTD
		FROM %Table:P25% P25
		WHERE P25.P25_CGCCAO = %Exp:cCgcCao%
		AND P25.P25_NUMDOC IN ( %Exp:AvKey(cDocPad, "P25_NUMDOC")%, %Exp:AvKey(cDocSZ, "P25_NUMDOC")% )
		AND P25.P25_SERIE = %Exp:cSerie%
		AND P25.P25_CGC = %Exp:cCgc%
		AND P25.R_E_C_N_O_ <> %Exp:nRecP25%
		AND P25.%NotDel%
	EndSQL
	nOutros := (cAliasQry)->QTD
	(cAliasQry)->(DbCloseArea())

	DbSelectArea("P26")

	Begin Transaction

		P25->(DbGoTo(nRecP25))
		RecLock("P25", .F.)

		//A integração pode ter processado o registro enquanto a lista estava na tela
		If P25->(Deleted()) .Or. P25->P25_STATUS == "S"
			cMotivo := IIf(P25->(Deleted()), "o registro não existe mais no monitor (já foi excluído).", MsgIntegr())
			P25->(MsUnlock())
		Else
			P25->P25_LOGIMP := AllTrim(P25->P25_LOGIMP) + CRLF + "Registro excluido pelo monitor (F1IDE04) por " + ;
				AllTrim(UsrRetName(RetCodUsr())) + " em " + DtoC(Date()) + " " + Time() + "."
			P25->(DbDelete())
			P25->(MsUnlock())
			lExcluiu := .T.

			If nOutros == 0
				cAliasQry := GetNextAlias()
				BeginSQL Alias cAliasQry
					SELECT P26.R_E_C_N_O_ RECP26
					FROM %Table:P26% P26
					WHERE P26.P26_CGCCAO = %Exp:cCgcCao%
					AND P26.P26_NUMDOC IN ( %Exp:AvKey(cDocPad, "P26_NUMDOC")%, %Exp:AvKey(cDocSZ, "P26_NUMDOC")% )
					AND P26.P26_SERIE = %Exp:cSerie%
					AND P26.P26_CGC = %Exp:cCgc%
					AND P26.%NotDel%
				EndSQL

				While (cAliasQry)->(!Eof())
					P26->(DbGoTo((cAliasQry)->RECP26))
					RecLock("P26", .F.)
					P26->(DbDelete())
					P26->(MsUnlock())
					nQtdP26++
					(cAliasQry)->(DbSkip())
				EndDo
				(cAliasQry)->(DbCloseArea())
			EndIf
		EndIf

	End Transaction

	If lExcluiu
		FWLogMsg("INFO", , "F1IDE04", "F1IDE04E", , , "Chamado 000995: P25 RECNO " + cValToChar(nRecP25) + " excluido (nota " + ;
			cDoc + " serie " + AllTrim(cSerie) + " emitente " + AllTrim(cCgc) + "), itens P26 excluidos: " + cValToChar(nQtdP26))
	EndIf

Return lExcluiu

/*/{Protheus.doc} ExcResumo
Resumo do fim da exclusão: os excluídos e os recusados, com o motivo.
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@param aExcl, array, Excluídos
@param aRecus, array, Recusados com o motivo
@return nil
/*/
Static Function ExcResumo(aExcl, aRecus)

	Local cTexto    As Character
	Local cTitulo   As Character
	Local nLin      As Numeric
	Local oDlg      As Object
	Local oMemo     As Object

	cTitulo := "Excluídos: " + cValToChar(Len(aExcl)) + "    Recusados: " + cValToChar(Len(aRecus))
	cTexto  := "EXCLUÍDOS (" + cValToChar(Len(aExcl)) + ")" + CRLF
	For nLin := 1 To Len(aExcl)
		cTexto += "- " + aExcl[nLin] + CRLF
	Next nLin
	cTexto += CRLF + "RECUSADOS (" + cValToChar(Len(aRecus)) + ")" + CRLF
	For nLin := 1 To Len(aRecus)
		cTexto += "- " + aRecus[nLin] + CRLF
	Next nLin
	oDlg  := Nil
	oMemo := Nil

	DEFINE MSDIALOG oDlg TITLE "Excluir - resumo" FROM 000, 000 TO 400, 820 PIXEL
	@ 006, 006 SAY cTitulo SIZE 300, 010 OF oDlg PIXEL
	@ 018, 005 GET oMemo VAR cTexto MEMO SIZE 400, 158 OF oDlg PIXEL READONLY
	@ 182, 355 BUTTON "Fechar" SIZE 050, 012 OF oDlg PIXEL ACTION oDlg:End()
	ACTIVATE MSDIALOG oDlg CENTERED

Return Nil

/*/{Protheus.doc} MsgIntegr
Motivo da recusa da nota já integrada (status S), que não é excluída pelo monitor.
@type static function
@author Joni (TOTVS)
@since 24/11/2026
@version 12.2510
@return character, Texto do motivo
/*/
Static Function MsgIntegr()

Return "nota já integrada (legenda verde): já está no Livro Fiscal e não é excluída pelo monitor. Para retirar a nota, " + ;
	"envie o cancelamento pelo DealerNet (formulário próprio e cancelada = S) ou exclua a nota pelo Livros Fiscais."

/*/{Protheus.doc} FiltroAv
Pergunta quais dos filtros avançados usar (FAV_QTD_FILTROS) e, para cada um marcado como "Sim", pede o campo e a lista
de valores (ListaFAv). Cada filtro fica entre parênteses e os filtros entram juntos (.And.) no filtro padrão do browse.
Com todos em "Não", o filtro avançado sai; cancelando a pergunta, o filtro atual fica como está.
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param lAtivo, logical, .T. quando o browse já está na tela (opção do menu): atualiza a lista na hora
@return nil
/*/
Static Function FiltroAv(lAtivo)

	Local aPergs    As Array
	Local aRet      As Array
	Local cParte    As Character
	Local cFiltro   As Character
	Local nFiltro   As Numeric

	aPergs  := {}
	aRet    := {}
	cParte  := ""
	cFiltro := ""
	nFiltro := 0

	For nFiltro := 1 To FAV_QTD_FILTROS
		aAdd(aPergs, {3, "Filtro Avançado " + cValToChar(nFiltro) + ":", FAV_NAO, {"Sim", "Não"}, 80, "", .F.})
	Next nFiltro

	If oBrwP25 != Nil
		If ParamBox(aPergs, "Filtro Avançado CAOA", @aRet, , , .T., 0, 0, , "F1IDE04F", .T., .T.)
			For nFiltro := 1 To FAV_QTD_FILTROS
				If aRet[nFiltro] == FAV_SIM
					cParte := ListaFAv(nFiltro)
					If !Empty(cParte)
						If !Empty(cFiltro)
							cFiltro += " .And. "
						EndIf
						// Entre parênteses: o .And. entre os filtros não se mistura com o .Or. da lista
						cFiltro += "(" + cParte + ")"
					EndIf
				EndIf
			Next nFiltro

			oBrwP25:SetFilterDefault(cFiltro)
			cFiltAv := cFiltro  //Chamado 000995: a lista do Excluir usa o mesmo filtro
			If lAtivo
				oBrwP25:Refresh(.T.)
			EndIf
		EndIf
	EndIf

Return Nil

/*/{Protheus.doc} ListaFAv
Tela de um filtro avançado, a mesma do CAA05X01: escolhe o campo da P25 e cola a lista de valores (um por linha).
O botão Aplicar só fecha a tela quando a lista gera um filtro.
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param nFiltro, numeric, Número do filtro (vai no título da tela)
@return character, Expressão do filtro ou "" quando a tela é fechada sem aplicar
/*/
Static Function ListaFAv(nFiltro)

	Local aOpcoes   As Array
	Local aCampos   As Array
	Local cOpcao    As Character
	Local cLista    As Character
	Local cExpr     As Character
	Local oDlg      As Object
	Local oCombo    As Object
	Local oMemo     As Object

	aOpcoes := {"Emitente (CNPJ)", "Destinatario (CNPJ CAOA)", "Num. Nota", "Serie", "Status (P, E ou S)", ;
				"Cod. DealerNet", "Dt. Emissao", "Chave NFe"}
	aCampos := {"P25_CGC", "P25_CGCCAO", "P25_NUMDOC", "P25_SERIE", "P25_STATUS", "P25_CODCLI", "P25_DTEMIS", "P25_CHVNFE"}
	cOpcao  := aOpcoes[1]
	cLista  := ""
	cExpr   := ""
	oDlg    := Nil
	oCombo  := Nil
	oMemo   := Nil

	DEFINE MSDIALOG oDlg FROM 05, 10 TO 455, 560 TITLE "Filtro Avançado CAOA " + cValToChar(nFiltro) PIXEL

	@ 010, 010 TO 200, 270 LABEL "" OF oDlg PIXEL
	@ 020, 015 SAY "Campo:" SIZE 070, 010 OF oDlg PIXEL
	@ 030, 015 MSCOMBOBOX oCombo VAR cOpcao ITEMS aOpcoes SIZE 160, 011 OF oDlg PIXEL
	@ 050, 015 SAY "Lista (um valor por linha; data em dd/mm/aaaa):" SIZE 200, 010 OF oDlg PIXEL
	@ 060, 015 GET oMemo VAR cLista OF oDlg MEMO SIZE 245, 120 PIXEL

	TButton():New(190, 230, "Aplicar", oDlg, ;
		{|| cExpr := ExprFAv(cLista, aCampos[Max(1, aScan(aOpcoes, {|cItem| cItem == cOpcao}))]), FechaFAv(oDlg, cExpr)}, ;
		040, 011, , , , .T.)

	ACTIVATE MSDIALOG oDlg CENTERED

Return cExpr

/*/{Protheus.doc} FechaFAv
Fecha a tela do filtro avançado quando a lista gerou um filtro (botão Aplicar).
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param oDlg, object, Tela do filtro avançado
@param cExpr, character, Expressão montada pela ExprFAv
@return nil
/*/
Static Function FechaFAv(oDlg, cExpr)

	If !Empty(cExpr)
		oDlg:End()
	EndIf

Return Nil

/*/{Protheus.doc} ExprFAv
Monta a expressão do filtro avançado a partir da lista colada: um valor por linha (também aceita ; e TAB), ligados por
.Or.. Texto: AllTrim(campo) == 'valor'; data: DTOS(campo) == 'AAAAMMDD'. O filtro do browse é compilado como AdvPL,
por isso não usa o IN do SQL (como explicado no CAA05X01). Tira aspas e | dos valores, ignora repetidos e avisa a data
inválida, que fica de fora. As variações de CNPJ/CPF e do número da nota estão na VarFAv.
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param cLista, character, Valores colados na tela
@param cCampo, character, Campo da P25 escolhido
@return character, Expressão do filtro ("" quando nenhum valor for válido)
/*/
Static Function ExprFAv(cLista, cCampo)

	Local aLinhas   As Array
	Local aValores  As Array
	Local aVar      As Array
	Local cTexto    As Character
	Local cValor    As Character
	Local cExpr     As Character
	Local cErradas  As Character
	Local dData     As Date
	Local lData     As Logical
	Local nTam      As Numeric
	Local nLinha    As Numeric
	Local nVar      As Numeric

	cTexto   := StrTran(cLista, Chr(13), Chr(10))
	cTexto   := StrTran(cTexto, Chr(9), Chr(10))
	cTexto   := StrTran(cTexto, ";", Chr(10))
	aLinhas  := StrTokArr(cTexto, Chr(10))
	aValores := {}
	aVar     := {}
	cValor   := ""
	cExpr    := ""
	cErradas := ""
	dData    := CToD("")
	lData    := (TamSX3(cCampo)[3] == "D")
	nTam     := TamSX3(cCampo)[1]
	nLinha   := 0
	nVar     := 0

	For nLinha := 1 To Len(aLinhas)
		cValor := Upper(AllTrim(aLinhas[nLinha]))
		cValor := StrTran(StrTran(StrTran(cValor, "'", ""), '"', ""), "|", "")
		aVar   := {}

		If !Empty(cValor) .And. lData
			dData := CToD(cValor)
			If Empty(dData)
				cErradas += cValor + " "
			Else
				aAdd(aVar, DToS(dData))
			EndIf
		ElseIf !Empty(cValor)
			aVar := VarFAv(cCampo, cValor, nTam)
		EndIf

		For nVar := 1 To Len(aVar)
			If aScan(aValores, {|cItem| cItem == aVar[nVar]}) == 0
				aAdd(aValores, aVar[nVar])
				If !Empty(cExpr)
					cExpr += " .Or. "
				EndIf
				If lData
					cExpr += "DTOS(" + cCampo + ") == '" + aVar[nVar] + "'"
				Else
					cExpr += "AllTrim(" + cCampo + ") == '" + aVar[nVar] + "'"
				EndIf
			EndIf
		Next nVar
	Next nLinha

	If !Empty(cErradas)
		FWAlertWarning("Datas inválidas (use dd/mm/aaaa), ficaram fora do filtro: " + AllTrim(cErradas), "Filtro Avançado")
	EndIf
	If Empty(cExpr)
		FWAlertInfo("Informe ao menos um valor válido na lista.", "Filtro Avançado")
	EndIf

Return cExpr

/*/{Protheus.doc} VarFAv
Valores a procurar para um item da lista, conforme o campo. CNPJ/CPF: sem pontuação e, quando o Excel tirou os zeros
à esquerda, completado como CPF (11) e como CNPJ (14). Número da nota: com e sem os zeros à esquerda, porque a P25
tem notas gravadas dos dois jeitos. Os outros campos: o valor como foi colado.
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param cCampo, character, Campo da P25 escolhido
@param cValor, character, Valor da lista (sem espaços nas pontas e em maiúsculas)
@param nTam, numeric, Tamanho do campo no dicionário
@return array, Valores a comparar com o campo
/*/
Static Function VarFAv(cCampo, cValor, nTam)

	Local aVar      As Array
	Local cNum      As Character

	aVar := {}
	cNum := ""

	If cCampo == "P25_CGC" .Or. cCampo == "P25_CGCCAO"
		cNum := StrTran(StrTran(StrTran(StrTran(cValor, ".", ""), "/", ""), "-", ""), " ", "")
		If !SoDigito(cNum) .Or. Len(cNum) >= FAV_TAM_CNPJ
			aAdd(aVar, cNum)
		Else
			If Len(cNum) <= FAV_TAM_CPF
				aAdd(aVar, PadL(cNum, FAV_TAM_CPF, "0"))
			EndIf
			aAdd(aVar, PadL(cNum, FAV_TAM_CNPJ, "0"))
		EndIf
	ElseIf cCampo == "P25_NUMDOC" .And. SoDigito(cValor) .And. Len(cValor) <= nTam
		cNum := cValToChar(Val(cValor))
		aAdd(aVar, cNum)
		aAdd(aVar, PadL(cNum, nTam, "0"))
	Else
		aAdd(aVar, cValor)
	EndIf

Return aVar

/*/{Protheus.doc} SoDigito
Indica se o texto tem só dígitos (0 a 9).
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param cTexto, character, Texto a verificar
@return logical, .T. quando não está vazio e só tem dígitos
/*/
Static Function SoDigito(cTexto)

	Local lOk       As Logical
	Local nPos      As Numeric

	lOk  := !Empty(cTexto)
	nPos := 0

	For nPos := 1 To Len(cTexto)
		If !(SubStr(cTexto, nPos, 1) $ "0123456789")
			lOk := .F.
			Exit
		EndIf
	Next nPos

Return lOk
