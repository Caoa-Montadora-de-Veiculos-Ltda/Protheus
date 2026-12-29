#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "FWEditPanel.CH"
#INCLUDE "TBICONN.CH"
#Include "Totvs.ch"

#DEFINE CRLF CHR(13)+CHR(10)
#Define ALIASM		"SC7" //Alias Master
#Define ALIASSL		"SC7" //Alias Slave
#Define MDLTITLE	"Pedido de Compra"
#Define MDLDATA 	"MDLSC7"
#Define MDLMASTER	"SC7_MASTER"
#Define MDLSLAVE	"SC7_SLAVE"

/*/{Protheus.doc} u_EVSGPC() 

Pedido de Compra

@author Victor Ramon
@since 06/09/2024
@version 1.0
/*/

User function EVSGPC()

	Local oBrowse := FWMBrowse():New()

	oBrowse:SetAlias(ALIASM)
	oBrowse:SetDescription(MDLTITLE)

	oBrowse:Activate()

Return

Static Function MenuDef()

	Local aRotina := {}
	ADD OPTION aRotina TITLE "Pesquisar"  	ACTION 'PesqBrw' 		OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar" 	ACTION "VIEWDEF.EVSGPC" OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"    	ACTION "VIEWDEF.EVSGPC" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"    	ACTION "VIEWDEF.EVSGPC" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"    	ACTION "VIEWDEF.EVSGPC" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Imprimir" 	ACTION "VIEWDEF.EVSGPC" OPERATION 8 ACCESS 0

Return aRotina

Static Function ModelDef()
	
	Local oStrMaster 	:= FWFormStruct(1, ALIASM,/*{|x| Alltrim(x)+"|" $ "C7_PRODUTO|"}*/,)
	Local oStrSlave	 	:= FWFormStruct(1, ALIASSL, /**/, /*lViewUsado*/) //Retorna a Estrutura do Alias passado como Parametro (1=Model,2=View)
	Local oModel 		:= MPFormModel():New(MDLDATA, /*bPreValidacao*/, /*bPost*/,/*bCommit*/, /*bCancel*/)

	//Instancia do Objeto de Modelo de Dados Ponto de entrada
	//>> Ponto de Entrada
	oModel	:=	MpFormModel():New("PEEVSGPC",/*Pre-Validacao*/,/*bPosVal1/*Pos-Validacao*/,/*Commit*/,/*Cancel*/)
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
	oStrMaster:AddField(RetTitle("C7_FILIAL"),		RetTitle("C7_FILIAL"),		'XC7_FILIAL',		TamSX3("C7_FILIAL")[3],		TamSX3("C7_FILIAL")[1],		/*TamSX3("C7_NUM")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_FILIAL },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_NUM"),			RetTitle("C7_NUM"),		 	'XC7_NUM',			TamSX3("C7_NUM")[3],		TamSX3("C7_NUM")[1],		/*TamSX3("C7_NUM")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_NUM },			NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_EMISSAO"),		RetTitle("C7_EMISSAO"),	 	'XC7_EMISSAO',		TamSX3("C7_EMISSAO")[3],	TamSX3("C7_EMISSAO")[1],	/*TamSX3("C7_EMISSAO")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_EMISSAO },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_FORNECE"),		RetTitle("C7_FORNECE"),	 	'XC7_FORNECE',		TamSX3("C7_FORNECE")[3],	TamSX3("C7_FORNECE")[1],	/*TamSX3("C7_FORNECE")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_FORNECE },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_LOJA"),		RetTitle("C7_LOJA"),		'XC7_LOJA',			TamSX3("C7_LOJA")[3],		TamSX3("C7_LOJA")[1],		/*TamSX3("C7_LOJA")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_LOJA },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_COND"),		RetTitle("C7_COND"),		'XC7_COND',			TamSX3("C7_COND")[3],		TamSX3("C7_COND")[1],		/*TamSX3("C7_COND")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_COND },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_CONTATO"),		RetTitle("C7_CONTATO"),	 	'XC7_CONTATO',		TamSX3("C7_CONTATO")[3],	TamSX3("C7_CONTATO")[1],	/*TamSX3("C7_CONTATO")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_CONTATO },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_FILENT"),		RetTitle("C7_FILENT"),		'XC7_FILENT',		TamSX3("C7_FILENT")[3],		TamSX3("C7_FILENT")[1],		/*TamSX3("C7_FILENT")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_FILENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_MOEDA"),		RetTitle("C7_MOEDA"),		'XC7_MOEDA',		TamSX3("C7_MOEDA")[3],		TamSX3("C7_MOEDA")[1],		/*TamSX3("C7_MOEDA"),[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_MOEDA },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_TXMOEDA"),		RetTitle("C7_TXMOEDA"),	 	'XC7_TXMOEDA',		TamSX3("C7_TXMOEDA")[3],	TamSX3("C7_TXMOEDA")[1],	/*TamSX3("C7_TXMOEDA")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_TXMOEDA },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XOBSREQ"),		RetTitle("C7_XOBSREQ"),	 	'XC7_XOBSREQ',		TamSX3("C7_XOBSREQ")[3],	TamSX3("C7_XOBSREQ")[1],	/*TamSX3("C7_XOBSREQ")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XOBSREQ },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XOBSCOT"),		RetTitle("C7_XOBSCOT"),	 	'XC7_XOBSCOT',		TamSX3("C7_XOBSCOT")[3],	TamSX3("C7_XOBSCOT")[1],	/*TamSX3("C7_XOBSCOT")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XOBSCOT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XOBSCOM"),		RetTitle("C7_XOBSCOM"),	 	'XC7_XOBSCOM',		TamSX3("C7_XOBSCOM")[3],	TamSX3("C7_XOBSCOM")[1],	/*TamSX3("C7_XOBSCOM")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XOBSCOM },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XOBSFOR"),		RetTitle("C7_XOBSFOR"),	 	'XC7_XOBSFOR',		TamSX3("C7_XOBSFOR")[3],	TamSX3("C7_XOBSFOR")[1],	/*TamSX3("C7_XOBSFOR")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XOBSFOR },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XOBSTST"),		RetTitle("C7_XOBSTST"),	 	'XC7_XOBSTST',		TamSX3("C7_XOBSTST")[3],	TamSX3("C7_XOBSTST")[1],	/*TamSX3("C7_XOBSTST")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XOBSTST },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XFORMAI"),		RetTitle("C7_XFORMAI"),	 	'XC7_XFORMAI',		TamSX3("C7_XFORMAI")[3],	TamSX3("C7_XFORMAI")[1],	/*TamSX3("C7_XFORMAI")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XFORMAI },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XTPPED"),		RetTitle("C7_XTPPED"),		'XC7_XTPPED',		TamSX3("C7_XTPPED")[3],		TamSX3("C7_XTPPED")[1],		/*TamSX3("C7_XTPPED")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XTPPED },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XFCA"),		RetTitle("C7_XFCA"),		'XC7_XFCA',			TamSX3("C7_XFCA")[3],		TamSX3("C7_XFCA")[1],		/*TamSX3("C7_XFCA")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XFCA },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XSOL"),		RetTitle("C7_XSOL"),		'XC7_XSOL',			TamSX3("C7_XSOL")[3],		TamSX3("C7_XSOL")[1],		/*TamSX3("C7_XSOL")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XSOL },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XREQUIS"),		RetTitle("C7_XREQUIS"),	 	'XC7_XREQUIS',		TamSX3("C7_XREQUIS")[3],	TamSX3("C7_XREQUIS")[1],	/*TamSX3("C7_XREQUIS")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XREQUIS },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XMAILRE"),		RetTitle("C7_XMAILRE"),	 	'XC7_XMAILRE',		TamSX3("C7_XMAILRE")[3],	TamSX3("C7_XMAILRE")[1],	/*TamSX3("C7_XMAILRE")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XMAILRE },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_XREQFON"),		RetTitle("C7_XREQFON"),	 	'XC7_XREQFON',		TamSX3("C7_XREQFON")[3],	TamSX3("C7_XREQFON")[1],	/*TamSX3("C7_XREQFON")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_XREQFON },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_ENDENT"),		RetTitle("C7_ENDENT"),		'XC7_ENDENT',		TamSX3("C7_ENDENT")[3],		TamSX3("C7_ENDENT")[1],		/*TamSX3("C7_ENDENT")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_ENDENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_COMPENT"),		RetTitle("C7_COMPENT"),	 	'XC7_COMPENT',		TamSX3("C7_COMPENT")[3],	TamSX3("C7_COMPENT")[1],	/*TamSX3("C7_COMPENT")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_COMPENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_BAIRENT"),		RetTitle("C7_BAIRENT"),	 	'XC7_BAIRENT',		TamSX3("C7_BAIRENT")[3],	TamSX3("C7_BAIRENT")[1],	/*TamSX3("C7_BAIRENT")[2],*/	0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_BAIRENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_ESTENT"),		RetTitle("C7_ESTENT"),		'XC7_ESTENT',		TamSX3("C7_ESTENT")[3],		TamSX3("C7_ESTENT")[1],		/*TamSX3("C7_ESTENT")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_ESTENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_CEPENT"),		RetTitle("C7_CEPENT"),		'XC7_CEPENT',		TamSX3("C7_CEPENT")[3],		TamSX3("C7_CEPENT")[1],		/*TamSX3("C7_CEPENT")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_CEPENT },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_CODMUN"),		RetTitle("C7_CODMUN"),		'XC7_CODMUN',		TamSX3("C7_CODMUN")[3],		TamSX3("C7_CODMUN")[1],		/*TamSX3("C7_CODMUN")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_CODMUN },		NIL,	.T.,	.T.)
	oStrMaster:AddField(RetTitle("C7_CIDENT"),		RetTitle("C7_CIDENT"),		'XC7_CIDENT',		TamSX3("C7_CIDENT")[3],		TamSX3("C7_CIDENT")[1],		/*TamSX3("C7_CIDENT")[2],*/		0,	NIL,	NIL,	NIL,	NIL,	{ || SC7->C7_CIDENT },		NIL,	.T.,	.T.)

	oModel:AddFields(MDLMASTER, /*cOwner*/, oStrMaster, /*bPreValidacao*/, /*bPosValidacao*/,/*{|oMdl| EVSGPCLOAD(oMdl)} /*bCarga*/)
	oModel:AddGrid(MDLSLAVE, MDLMASTER, oStrSlave, /* bLinePre*/ , /*bLinePost*/, /*bPreVal*/, /*bPosVal*/,/*BLoad*/ )

	oModel:SetRelation(MDLSLAVE, {{'C7_FILIAL','XC7_FILIAL' },{'C7_NUM','XC7_NUM'}},SC7->(IndexKey(1)))

	oModel:GetModel(MDLMASTER):SetDescription(MDLTITLE)
	oModel:SetDescription(MDLTITLE)
	oModel:SetPrimaryKey({})

Return oModel

Static Function ViewDef()

	//Local oStrMaster 	:= FWFormStruct(2, ALIASM,{|x| Alltrim(x)+"|" $ "C7_NUM|C7_EMISSAO|C7_FORNECE|C7_LOJA|C7_COND|C7_CONTATO|C7_FILENT|C7_MOEDA|C7_TXMOEDA|"},)
	//Local oStrSlave		:= FWFormStruct(2, ALIASSL,{|x| !Alltrim(x)+"|" $ "C7_NUM|C7_EMISSAO|C7_FORNECE|C7_LOJA|C7_COND|C7_CONTATO|C7_FILENT|C7_MOEDA|C7_TXMOEDA|"}, /*lViewUsado*/) //Retorna a Estrutura do Alias passado como Parametro (1=Model,2=View)
	Local oStrMaster 	:= FWFormStruct(2, ALIASM, /**/)
	Local oStrSlave		:= FWFormStruct(2, ALIASSL, /**/, /*lViewUsado*/)
	Local oModel   	 	:= FWLoadModel("EVSGPC")//Nome do Fonte
	Local oView		 	:= FWFormView():New()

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
	oStrMaster:AddField('XC7_FILIAL',		"00",	RetTitle("C7_NUM"),			RetTitle("C7_NUM"),			NIL, 	'GET',		TRIM(X3PICTURE("C7_NUM")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_NUM',			"01",	RetTitle("C7_NUM"),			RetTitle("C7_NUM"),			NIL, 	'GET',		TRIM(X3PICTURE("C7_NUM")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_EMISSAO',		"02",	RetTitle("C7_EMISSAO"),		RetTitle("C7_EMISSAO"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_EMISSAO")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_FORNECE',		"03",	RetTitle("C7_FORNECE"),		RetTitle("C7_FORNECE"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_FORNECE")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_LOJA',			"04",	RetTitle("C7_LOJA"),		RetTitle("C7_LOJA"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_LOJA")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_COND',			"05",	RetTitle("C7_COND"),		RetTitle("C7_COND"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_COND")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_CONTATO',		"06",	RetTitle("C7_CONTATO"),		RetTitle("C7_CONTATO"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_CONTATO")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_FILENT',		"07",	RetTitle("C7_FILENT"),		RetTitle("C7_FILENT"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_FILENT")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_MOEDA',		"08",	RetTitle("C7_MOEDA"),		RetTitle("C7_MOEDA"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_MOEDA")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_TXMOEDA',		"09",	RetTitle("C7_TXMOEDA"),		RetTitle("C7_TXMOEDA"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_TXMOEDA")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XOBSREQ',		"10",	RetTitle("C7_XOBSREQ"),		RetTitle("C7_XOBSREQ"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XOBSREQ")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XOBSCOT',		"11",	RetTitle("C7_XOBSCOT"),		RetTitle("C7_XOBSCOT"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XOBSCOT")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XOBSCOM',		"12",	RetTitle("C7_XOBSCOM"),		RetTitle("C7_XOBSCOM"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XOBSCOM")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XOBSFOR',		"13",	RetTitle("C7_XOBSFOR"),		RetTitle("C7_XOBSFOR"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XOBSFOR")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XOBSTST',		"14",	RetTitle("C7_XOBSTST"),		RetTitle("C7_XOBSTST"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XOBSTST")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XFORMAI',		"15",	RetTitle("C7_XFORMAI"),		RetTitle("C7_XFORMAI"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XFORMAI")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XTPPED',		"16",	RetTitle("C7_XTPPED"),		RetTitle("C7_XTPPED"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XTPPED")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XFCA',			"17",	RetTitle("C7_XFCA"),		RetTitle("C7_XFCA"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XFCA")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XSOL',			"18",	RetTitle("C7_XSOL"),		RetTitle("C7_XSOL"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XSOL")),			NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XREQUIS',		"19",	RetTitle("C7_XREQUIS"),		RetTitle("C7_XREQUIS"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XREQUIS")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XMAILRE',		"20",	RetTitle("C7_XMAILRE"),		RetTitle("C7_XMAILRE"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XMAILRE")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_XREQFON',		"21",	RetTitle("C7_XREQFON"),		RetTitle("C7_XREQFON"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_XREQFON")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_ENDENT',		"22",	RetTitle("C7_ENDENT"),		RetTitle("C7_ENDENT"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_ENDENT")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_COMPENT',		"23",	RetTitle("C7_COMPENT"),		RetTitle("C7_COMPENT"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_COMPENT")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_BAIRENT',		"24",	RetTitle("C7_BAIRENT"),		RetTitle("C7_BAIRENT"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_BAIRENT")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_ESTENT',		"25",	RetTitle("C7_ESTENT"),		RetTitle("C7_ESTENT"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_ESTENT")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_CEPENT',		"26",	RetTitle("C7_CEPENT"),		RetTitle("C7_CEPENT"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_CEPENT")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_CODMUN',		"27",	RetTitle("C7_CODMUN"),		RetTitle("C7_CODMUN"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_CODMUN")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)
	oStrMaster:AddField('XC7_CIDENT',		"28",	RetTitle("C7_CIDENT"),		RetTitle("C7_CIDENT"),		NIL, 	'GET',		TRIM(X3PICTURE("C7_CIDENT")),		NIL,NIL,.F.,NIL,NIL,NIL,NIL,NIL,.T.,NIL,NIL)

	oView:SetModel(oModel)
	oView:SetCloseOnOk({|| .T.})
	oView:AddField("VIEW_MASTER", oStrMaster, MDLMASTER)

	oView:CreateHorizontalBox( 'ID_HBOX_MASTER',30)
	oView:CreateHorizontalBox( 'ID_HBOX_SLAVE',70)

	oView:AddGrid("VIEW_SLAVE", oStrSlave, MDLSLAVE)

	oView:SetOwnerView('VIEW_MASTER','ID_HBOX_MASTER')
	oView:SetOwnerView('VIEW_SLAVE','ID_HBOX_SLAVE')

Return oView
