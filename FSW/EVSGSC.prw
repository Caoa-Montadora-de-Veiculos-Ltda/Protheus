#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "FWEditPanel.CH"
#INCLUDE "TBICONN.CH"
#Include "Totvs.ch"

#DEFINE CRLF CHR(13)+CHR(10)

#Define CR chr(13)+ chr(10)
#Define ALIASM		"SC1" //Alias Master
#Define ALIASSL		"SC1" //Alias Slave
#Define MDLTITLE	"Consulta Solicitação de Compras"
#Define MDLDATA 	"MDLSC1"
#Define MDLMASTER	"SC1_MASTER"
#Define MDLSLAVE	"SC1_SLAVE"

/*/{Protheus.doc} u_EVSGSC() 

Consulta Solicitação de Compras

@author Victor Ramon
@since 06/09/2024
@version 1.0
/*/

User function EVSGSC()

	Local oBrowse := FWMBrowse():New()

	oBrowse:SetAlias(ALIASM)
	oBrowse:SetDescription(MDLTITLE)

	oBrowse:Activate()

Return

Static Function MenuDef()

	Local aRotina := {}
	ADD OPTION aRotina TITLE "Pesquisar"  	ACTION 'PesqBrw' 		OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar" 	ACTION "VIEWDEF.EVSGSC" OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"    	ACTION "VIEWDEF.EVSGSC" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"    	ACTION "VIEWDEF.EVSGSC" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"    	ACTION "VIEWDEF.EVSGSC" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Imprimir" 	ACTION "VIEWDEF.EVSGSC" OPERATION 8 ACCESS 0

Return aRotina

Static Function ModelDef()
	Local oStrMaster := FWFormStruct(1, ALIASM,,) 	
	Local oStrSlave	 := FWFormStruct(1, ALIASSL, /**/, /*lViewUsado*/) //Retorna a Estrutura do Alias passado como Parametro (1=Model,2=View)
	Local oModel 		:= MPFormModel():New(MDLDATA, /*bPreValidacao*/, /*bPost*/,/*bCommit*/, /*bCancel*/)

	oStrSlave:RemoveField("C1_LEGMEMO")

	//Instancia do Objeto de Modelo de Dados Ponto de entrada
	//>> Ponto de Entrada
	oModel	:=	MpFormModel():New("PEEVSGSC",/*Pre-Validacao*/,/*bPosVal1/*Pos-Validacao*/,/*Commit*/,/*Cancel*/)
	//<<

	//reseta os campos da master
	oStrMaster:aFields := {}

	// [01] Titulo do campo
	// [02] ToolTip do campo
	// [03] Id do Field
	// [04] Tipo do campo
	// [05] Tamanho do campo
	// [06] Decimal do campo
	// [07] Code-block de validação do campo
	// [08] Code-block de validação When do campo
	// [09] Lista de valores permitido do campo
	// [10] Indica se o campo tem preenchimento obrigatório
	// [11] Code-block de inicializacao do campo
	// [12] Indica se trata-se de um campo chave
	// [13] Indica se o campo pode receber valor em uma operação de update.
	// [14] Indica se o campo é virtual
	oStrMaster:AddField(RetTitle("C1_FILIAL"),		RetTitle("C1_FILIAL"),		'XC1_FILIAL',		TamSX3("C1_FILIAL")[3],			TamSX3("C1_FILIAL")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_FILIAL },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_NUM"),			RetTitle("C1_NUM"),			'XC1_NUM',			TamSX3("C1_NUM")[3],			TamSX3("C1_NUM")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_NUM },			NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_SOLICIT"),		RetTitle("C1_SOLICIT"),		'XC1_SOLICIT',		TamSX3("C1_SOLICIT")[3],		TamSX3("C1_SOLICIT")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_SOLICIT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_EMISSAO"),		RetTitle("C1_EMISSAO"),		'XC1_EMISSAO',		TamSX3("C1_EMISSAO")[3],		TamSX3("C1_EMISSAO")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_EMISSAO },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_UNIDREQ"),		RetTitle("C1_UNIDREQ"),		'XC1_UNIDREQ',		TamSX3("C1_UNIDREQ")[3],		TamSX3("C1_UNIDREQ")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_UNIDREQ },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_CODCOMP"),		RetTitle("C1_CODCOMP"),		'XC1_CODCOMP',		TamSX3("C1_CODCOMP")[3],		TamSX3("C1_CODCOMP")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_CODCOMP },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_FILENT"),		RetTitle("C1_FILENT"),		'XC1_FILENT',		TamSX3("C1_FILENT")[3],			TamSX3("C1_FILENT")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_FILENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XTPIMP"),		RetTitle("C1_XTPIMP"),		'XC1_XTPIMP',		TamSX3("C1_XTPIMP")[3],			TamSX3("C1_XTPIMP")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XTPIMP },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_NR_PRO"),		RetTitle("C1_NR_PRO"),		'XC1_NR_PRO',		TamSX3("C1_NR_PRO")[3],			TamSX3("C1_NR_PRO")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_NR_PRO },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_MOEDA"),		RetTitle("C1_MOEDA"),		'XC1_MOEDA',		TamSX3("C1_MOEDA")[3],			TamSX3("C1_MOEDA")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_MOEDA },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XTPREQ"),		RetTitle("C1_XTPREQ"),		'XC1_XTPREQ',		TamSX3("C1_XTPREQ")[3],			TamSX3("C1_XTPREQ")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XTPREQ },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XSOL"),		RetTitle("C1_XSOL"),		'XC1_XSOL',			TamSX3("C1_XSOL")[3],			TamSX3("C1_XSOL")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XSOL },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XREQUIS"),		RetTitle("C1_XREQUIS"),		'XC1_XREQUIS',		TamSX3("C1_XREQUIS")[3],		TamSX3("C1_XREQUIS")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XREQUIS },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XREQFON"),		RetTitle("C1_XREQFON"),		'XC1_XREQFON',		TamSX3("C1_XREQFON")[3],		TamSX3("C1_XREQFON")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XREQFON },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XMAILRE"),		RetTitle("C1_XMAILRE"),		'XC1_XMAILRE',		TamSX3("C1_XMAILRE")[3],		TamSX3("C1_XMAILRE")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XMAILRE },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XREQMAI"),		RetTitle("C1_XREQMAI"),		'XC1_XREQMAI',		TamSX3("C1_XREQMAI")[3],		TamSX3("C1_XREQMAI")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XREQMAI },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XOBSREQ"),		RetTitle("C1_XOBSREQ"),		'XC1_XOBSREQ',		TamSX3("C1_XOBSREQ")[3],		TamSX3("C1_XOBSREQ")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XOBSREQ },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_XOBSITE"),		RetTitle("C1_XOBSITE"),		'XC1_XOBSITE',		TamSX3("C1_XOBSITE")[3],		TamSX3("C1_XOBSITE")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_XOBSITE },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_ENDENT"),		RetTitle("C1_ENDENT"),		'XC1_ENDENT',		TamSX3("C1_ENDENT")[3],			TamSX3("C1_ENDENT")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_ENDENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_COMPENT"),		RetTitle("C1_COMPENT"),		'XC1_COMPENT',		TamSX3("C1_COMPENT")[3],		TamSX3("C1_COMPENT")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_COMPENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_BAIRENT"),		RetTitle("C1_BAIRENT"),		'XC1_BAIRENT',		TamSX3("C1_BAIRENT")[3],		TamSX3("C1_BAIRENT")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_BAIRENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_ESTENT"),		RetTitle("C1_ESTENT"),		'XC1_ESTENT',		TamSX3("C1_ESTENT")[3],			TamSX3("C1_ESTENT")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_ESTENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_CEPENT"),		RetTitle("C1_CEPENT"),		'XC1_CEPENT',		TamSX3("C1_CEPENT")[3],			TamSX3("C1_CEPENT")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_CEPENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_CODMUN"),		RetTitle("C1_CODMUN"),		'XC1_CODMUN',		TamSX3("C1_CODMUN")[3],			TamSX3("C1_CODMUN")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_CODMUN },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_CIDENT"),		RetTitle("C1_CIDENT"),		'XC1_CIDENT',		TamSX3("C1_CIDENT")[3],			TamSX3("C1_CIDENT")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_CIDENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_FORNECE"),		RetTitle("C1_FORNECE"),		'XC1_FORNECE',		TamSX3("C1_FORNECE")[3],		TamSX3("C1_FORNECE")[1],		0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_FORNECE },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C1_LOJA "),		RetTitle("C1_LOJA "),		'XC1_LOJA',			TamSX3("C1_LOJA")[3],			TamSX3("C1_LOJA")[1],			0,	NIL,	NIL,	NIL,	NIL,	{ || SC1->C1_LOJA },		NIL,	.T.,	.T.)

	oModel:AddFields(MDLMASTER, /*cOwner*/, oStrMaster, /*bPreValidacao*/, /*bPosValidacao*/, /*{|oMdl| EVSGSCLOAD(oMdl)}*/ /*bCarga*/)
	oModel:AddGrid(MDLSLAVE, MDLMASTER, oStrSlave, /* bLinePre*/ , /*bLinePost*/, /*bPreVal*/, /*bPosVal*/,/*BLoad*/ )

	oModel:SetRelation(MDLSLAVE, {{'C1_FILIAL','XC1_FILIAL' },{'C1_NUM','XC1_NUM'}},SC1->(IndexKey(1)))

	oModel:GetModel(MDLMASTER):SetDescription(MDLTITLE)
	oModel:SetDescription(MDLTITLE)
	oModel:SetPrimaryKey({})

Return oModel

Static Function ViewDef()

	//Local oStrMaster 	:= FWFormStruct(2, ALIASM,{|x| Alltrim(x)+"|" $ "C1_NUM|C1_SOLICIT|C1_EMISSAO|C1_UNIDREQ|C1_CODCOMP|C1_FILENT|"},)
	//Local oStrSlave		:= FWFormStruct(2, ALIASSL, {|x| !Alltrim(x)+"|" $ "C1_NUM|C1_SOLICIT|C1_EMISSAO|C1_UNIDREQ|C1_CODCOMP|C1_FILENT|"}, /*lViewUsado*/) //Retorna a Estrutura do Alias passado como Parametro (1=Model,2=View)	
	Local oStrMaster 	:= FWFormStruct(2, ALIASM, /**/)
	Local oStrSlave		:= FWFormStruct(2, ALIASSL, /**/, /*lViewUsado*/)
	Local oModel   	 	:= FWLoadModel("EVSGSC")//Nome do Fonte
	Local oView		 	:= FWFormView():New()
	
	oStrSlave:RemoveField("C1_LEGMEMO")

	//reseta os campos da master
	oStrMaster:aFields := {}

  	// [01] Campo
	// [02] Ordem
	// [03] Titulo
	// [04] Descricao
	// [05] Help
	// [06] Tipo do campo   COMBO, Get ou CHECK
	// [07] Picture
	// [08] PictVar
	// [09] F3
	// [10] Editavel
	// [11] Folder
	// [12] Group
	// [13] Lista Combo
	// [14] N   Tamanho maximo da maior opção do combo
	// [15] C   Inicializador de Browse
	// [16] L   Indica se o campo é virtual
	// [17] C   Picture Variavel
	// [18] L   Indica pulo de linha após o campo
	oStrMaster:AddField('XC1_FILIAL',		"00",	RetTitle("C1_FILIAL"),			RetTitle("C1_FILIAL"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_FILIAL")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_NUM',			"01",	RetTitle("C1_NUM"),				RetTitle("C1_NUM"),				NIL, 	'GET',		TRIM(X3PICTURE("C1_NUM")),				NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_SOLICIT',		"02",	RetTitle("C1_SOLICIT"),			RetTitle("C1_SOLICIT"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_SOLICIT")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_EMISSAO',		"03",	RetTitle("C1_EMISSAO"),			RetTitle("C1_EMISSAO"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_EMISSAO")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_UNIDREQ',		"04",	RetTitle("C1_UNIDREQ"),			RetTitle("C1_UNIDREQ"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_UNIDREQ")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_CODCOMP',		"05",	RetTitle("C1_CODCOMP"),			RetTitle("C1_CODCOMP"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_CODCOMP")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_FILENT',		"06",	RetTitle("C1_FILENT"),			RetTitle("C1_FILENT"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_FILENT")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XTPIMP',		"07",	RetTitle("C1_XTPIMP"),			RetTitle("C1_XTPIMP"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XTPIMP")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_NR_PRO',		"08",	RetTitle("C1_NR_PRO"),			RetTitle("C1_NR_PRO"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_NR_PRO")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_MOEDA',		"09",	RetTitle("C1_MOEDA"),			RetTitle("C1_MOEDA"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_MOEDA")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XTPREQ',		"10",	RetTitle("C1_XTPREQ"),			RetTitle("C1_XTPREQ"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XTPREQ")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XSOL',			"11",	RetTitle("C1_XSOL"),			RetTitle("C1_XSOL"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XSOL")),				NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XREQUIS',		"12",	RetTitle("C1_XREQUIS"),			RetTitle("C1_XREQUIS"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XREQUIS")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XREQFON',		"13",	RetTitle("C1_XREQFON"),			RetTitle("C1_XREQFON"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XREQFON")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XMAILRE',		"14",	RetTitle("C1_XMAILRE"),			RetTitle("C1_XMAILRE"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XMAILRE")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XREQMAI',		"15",	RetTitle("C1_XREQMAI"),			RetTitle("C1_XREQMAI"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XREQMAI")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XOBSREQ',		"16",	RetTitle("C1_XOBSREQ"),			RetTitle("C1_XOBSREQ"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XOBSREQ")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_XOBSITE',		"17",	RetTitle("C1_XOBSITE"),			RetTitle("C1_XOBSITE"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_XOBSITE")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_ENDENT',		"18",	RetTitle("C1_ENDENT"),			RetTitle("C1_ENDENT"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_ENDENT")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_COMPENT',		"19",	RetTitle("C1_COMPENT"),			RetTitle("C1_COMPENT"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_COMPENT")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_BAIRENT',		"20",	RetTitle("C1_BAIRENT"),			RetTitle("C1_BAIRENT"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_BAIRENT")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_ESTENT',		"21",	RetTitle("C1_ESTENT"),			RetTitle("C1_ESTENT"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_ESTENT")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_CEPENT',		"22",	RetTitle("C1_CEPENT"),			RetTitle("C1_CEPENT"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_CEPENT")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_CODMUN',		"23",	RetTitle("C1_CODMUN"),			RetTitle("C1_CODMUN"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_CODMUN")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_CIDENT',		"24",	RetTitle("C1_CIDENT"),			RetTitle("C1_CIDENT"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_CIDENT")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_FORNECE',		"25",	RetTitle("C1_FORNECE"),			RetTitle("C1_FORNECE"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_FORNECE")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC1_LOJA',			"26",	RetTitle("C1_LOJA"),			RetTitle("C1_LOJA"),			NIL, 	'GET',		TRIM(X3PICTURE("C1_LOJA")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)

	oView:SetModel(oModel)
	oView:AddField("VIEW_MASTER", oStrMaster, MDLMASTER)
	oView:SetCloseOnOk({|| .T.})

	oView:CreateHorizontalBox( 'ID_HBOX_MASTER',30)
	oView:CreateHorizontalBox( 'ID_HBOX_SLAVE',70)	

	oView:AddGrid("VIEW_SLAVE", oStrSlave, MDLSLAVE)

	oView:SetOwnerView('VIEW_MASTER','ID_HBOX_MASTER')
	oView:SetOwnerView('VIEW_SLAVE','ID_HBOX_SLAVE')

Return oView
