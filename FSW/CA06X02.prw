//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"

#DEFINE CRLF Chr(10) + Chr(13)

Static cTitulo:= 'Monitor de Títulos Repetidos'

/*/{Protheus.doc} User Function CA06X02
Monitor de Títulos Repetidos
@author Robson Melo
@since 13/01/2025
@version 1.0
@type function
/*/

User Function CA06X02()
	Local aArea := FWGetArea()
	Local aPergs   := {}
	Local xPar0 := sToD("")
	Local xPar1 := sToD("")
	Local xPar3 := Space(TamSx3('A2_COD')[1])
	Local xPar4 := Space(2)
	Local xPar5 := Space(2)

	//Adicionando os parametros do ParamBox
	aAdd(aPergs, {1, "Emissão de?" , xPar0,  "", ".T.", "", ".T.", 80,  .T.})
	aAdd(aPergs, {1, "Emissão até?", xPar1,  "", ".T.", "", ".T.", 80,  .T.})
	aAdd(aPergs, {1, "Fornecedor:"    ,xPar3,    ""  ,"","SA2","",60,.F.})
	aAdd(aPergs, {1, "Loja De   :"    ,xPar4,""  ,"","","",60,.F.})
	aAdd(aPergs, {1, "Loja Até  :"    ,xPar5,""  ,"","","",60,.F.})
	aAdd(aPergs, {1, "Filial De  :"     ,Space(TamSx3('E2_FILIAL')[1]), ""   ,"","SM0","",60,.F.})
	aAdd(aPergs, {1, "Filial Até  :"    ,Space(TamSx3('E2_FILIAL')[1]), ""  ,"","SM0","",60,.F.})
	//Se a pergunta for confirma, chama a tela
	If ParamBox(aPergs, 'Informe os parâmetros', /*aRet*/, /*bOk*/, /*aButtons*/, /*lCentered*/, /*nPosx*/, /*nPosy*/, /*oDlgWizard*/, /*cLoad*/, .F., .F.)
		fMontaTela()
	EndIf

	FWRestArea(aArea)
Return

/*/{Protheus.doc} User Function fMontaTela
Monitor de Títulos Duplicados
@author Robson Melo
@since 13/01/2025
@version 1.0
@type function
/*/
Static function fMontaTela()

	Local aArea   := FWGetArea()
	Local oBrowse
	Local aCampos := {}
	Local aColunas := {}
	Local aPesquisa := {}
	Private aRotina := {}
	Private cAliasTmp := GetNextAlias()

	//Definicao do menu
	aRotina := MenuDef()
	//Campos da temporária
	aAdd(aCampos, {"TMP_FILIAL",  "C", 06, 0})
	aAdd(aCampos, {"TMP_PREFIX",  "C", 03, 0})
	aAdd(aCampos, {"TMP_NUM",     "C", 09, 0})
	aAdd(aCampos, {"TMP_PARCEL",  "C", 02, 0})
	aAdd(aCampos, {"TMP_TIPO",    "C", 03, 0})
	aAdd(aCampos, {"TMP_FORNEC",  "C", 06, 0})
	aAdd(aCampos, {"TMP_LOJA",    "C", 02, 0})
	aAdd(aCampos, {"TMP_EMISSA",  "D", 08, 0})
	aAdd(aCampos, {"TMP_VENCTO",  "D", 08, 0})
	aAdd(aCampos, {"TMP_VALOR",   "N", 16, 2})
	aAdd(aCampos, {"TMP_USRLGI",  "C", 80, 0})
	aAdd(aCampos, {"TMP_USRLGA",  "C", 80, 0})
	aAdd(aCampos, {"TMP_DUPFIL",  "C", 06, 0})
	aAdd(aCampos, {"TMP_DUPPRE",  "C", 03, 0})
	aAdd(aCampos, {"TMP_DUPNUM",  "C", 09, 0})
	aAdd(aCampos, {"TMP_DUPPAR",  "C", 02, 0})
	aAdd(aCampos, {"TMP_DUPTIP",  "C", 03, 0})
	aAdd(aCampos, {"TMP_DUPFOR",  "C", 06, 0})
	aAdd(aCampos, {"TMP_DUPLOJ",  "C", 02, 0})
	aAdd(aCampos, {"TMP_DUPEMI",  "D", 08, 0})
	aAdd(aCampos, {"TMP_DUPVEN",  "D", 08, 0})
	aAdd(aCampos, {"TMP_DUPVAL",  "N", 16, 2})
	aAdd(aCampos, {"TMP_DUPNOM",  "C", 50, 0})
	aAdd(aCampos, {"TMP_DUPLGI",  "C", 80, 0})
	aAdd(aCampos, {"TMP_DUPLGA",  "C", 80, 0})

	//Cria a temporária
	oTempTable := FWTemporaryTable():New(cAliasTmp)
	oTempTable:SetFields(aCampos)
	oTempTable:AddIndex("1", {"TMP_NUM"} )
	oTempTable:AddIndex("2", {"TMP_FORNEC"} )
	oTempTable:Create()
	//cTitulo += oTempTable:GetRealName()

	Processa({|| fExecQry(@cAliasTmp)}, 'Buscando Títulos Duplicados...')


	//Definindo as colunas que serão usadas no browse
	aAdd(aColunas, {"Filial",    		"TMP_FILIAL",  "C", 10, 0, "@!"})
	aAdd(aColunas, {"Prefixo",  		"TMP_PREFIX",  "C", 3, 0, "@!"})
	aAdd(aColunas, {"Num Tit",   		"TMP_NUM",     "C", 9, 0, "@!"})
	aAdd(aColunas, {"Parcela",   		"TMP_PARCEL",  "C", 3, 0, "@!"})
	aAdd(aColunas, {"Tipo",      		"TMP_TIPO",    "C", 3, 0, "@!"})
	aAdd(aColunas, {"Fornecedor",		"TMP_FORNEC",  "C", 6, 0, "@!"})
	aAdd(aColunas, {"Loja",     		"TMP_LOJA",    "C", 2, 0, "@!"})
	aAdd(aColunas, {"Emissao", 		    "TMP_EMISSA",  "D", 08, 0, "@D"})
	aAdd(aColunas, {"Vencimento Real",  "TMP_VENCTO",  "D", 08, 0, "@D"})
	aAdd(aColunas, {"Valor",     		"TMP_VALOR",   "N", 16, 2, "@E 9,999,999,999,999.99"})
	aAdd(aColunas, {"Usr. Incluiu",     	"TMP_USRLGI",  "C", 80, 0, "@!"})
	aAdd(aColunas, {"Usr. Alterou",     	"TMP_USRLGA",  "C", 80, 0, "@!"})
	aAdd(aColunas, {"Dup - Filial ",   		"TMP_DUPFIL",  "C", 10, 0, "@!"})
	aAdd(aColunas, {"Dup - Prefixo",  		"TMP_DUPPRE",  "C", 3, 0, "@!"})
	aAdd(aColunas, {"Dup - Num Tit Dupl.",    "TMP_DUPNUM",  "C", 9, 0, "@!"})
	aAdd(aColunas, {"Dup - Parcela",   		"TMP_DUPPAR",  "C", 3, 0, "@!"})
	aAdd(aColunas, {"Dup - Tipo",      		"TMP_DUPTIP",  "C", 3, 0, "@!"})
	aAdd(aColunas, {"Dup - Fornecedor", 		"TMP_DUPFOR",  "C", 6, 0, "@!"})
	aAdd(aColunas, {"Dup - Loja",      		"TMP_DUPLOJ",  "C", 2, 0, "@!"})
	aAdd(aColunas, {"Dup - Emissao",    		"TMP_DUPEMI",  "D", 08, 0, "@D"})
	aAdd(aColunas, {"Dup - Vencimento Real",  "TMP_DUPVEN",  "D", 08, 0, "@D"})
	aAdd(aColunas, {"Dup - Valor",            "TMP_DUPVAL",  "N", 16, 2, "@E 9,999,999,999,999.99"})
	aAdd(aColunas, {"Dup - Nome For",     	"TMP_DUPNOM",  "C", 50, 0, "@!"})
	aAdd(aColunas, {"Dup - Usr. Incluiu",     	"TMP_DUPLGI",  "C", 80, 0, "@!"})
	aAdd(aColunas, {"Dup - Usr. Alterou",     	"TMP_DUPLGA",  "C", 80, 0, "@!"})

	//Adiciona os indices para pesquisar
    /*
        [n,1] Título da pesquisa
        [n,2,n,1] LookUp
        [n,2,n,2] Tipo de dados
        [n,2,n,3] Tamanho
        [n,2,n,4] Decimal
        [n,2,n,5] Título do campo
        [n,2,n,6] Máscara
        [n,2,n,7] Nome Físico do campo - Opcional - é ajustado no programa
        [n,3] Ordem da pesquisa
        [n,4] Exibe na pesquisa
    */
	aAdd(aPesquisa, {"Codigo", {{"", "C", 9, 0, "Título", "@!", "TMP_NUM"}} } )
	aAdd(aPesquisa, {"Fornece", {{"", "C", 6, 0, "Fornecedor", "@!", "TMP_FORNEC"}} } )

	//Criando o browse da temporária
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasTmp)
	oBrowse:SetTemporary(.T.)
	oBrowse:SetFields(aColunas)
	oBrowse:DisableDetails()
	oBrowse:SetDescription(cTitulo)
	oBrowse:SetSeek(.T., aPesquisa)
	oBrowse:Activate()

	oTempTable:Delete()
	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} MenuDef
Menu de opcoes na funcao CA06X02
@author Robson Melo
@since 10/03/2022
@version 1.0
/*/

Static Function MenuDef()
	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Visualizar" ACTION "VIEWDEF.CA06X02" OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Atualizar"  ACTION 'U_CA06XATU'     OPERATION 3 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Modelo de dados na funcao CA06X02
@author Robson Melo
@since 10/03/2022
@version 1.0
/*/

Static Function ModelDef()
	Local oModel := Nil
	Local oStTMP := FWFormModelStruct():New()

	//Na estrutura, define os campos e a temporária
	oStTMP:AddTable(cAliasTmp, {'TMP_FILIAL', 'TMP_PREFIX', 'TMP_NUM', 'TMP_PARCEL','TMP_TIPO','TMP_FORNEC','TMP_LOJA', 'TMP_EMISSA','TMP_VENCTO', 'TMP_VALOR', 'TMP_DUPFIL', 'TMP_DUPPRE', 'TMP_DUPNUM', 'TMP_DUPPAR', 'TMP_DUPTIP', 'TMP_DUPFOR', 'TMP_DUPLOJ', 'TMP_DUPEMI', 'TMP_DUPVEN', 'TMP_DUPVAL'}, "Temporaria")

	//Adiciona os campos da estrutura
	oStTmp:AddField(;
		"Filial",;                                                                                  // [01]  C   Titulo do campo
	"Filial",;                                                                                  // [02]  C   ToolTip do campo
	"TMP_FILIAL",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	10,;                                                                                        // [05]  N   Tamanho do campo
	0,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.T.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_FILIAL,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.T.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)                                                                                        // [14]  L   Indica se o campo é virtual
	oStTmp:AddField(;
		"Prefixo",;                                                                               // [01]  C   Titulo do campo
	"Prefixo",;                                                                               // [02]  C   ToolTip do campo
	"TMP_PREFIX",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	3,;                                                                                        // [05]  N   Tamanho do campo
	0,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.T.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_PREFIX,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)                                                                                        // [14]  L   Indica se o campo é virtual
	oStTmp:AddField(;
		"Nro Título",;                                                                                   // [01]  C   Titulo do campo
	"Nro Título",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_NUM",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	9,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_NUM,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)

	oStTmp:AddField(;
		"Parcela",;                                                                                   // [01]  C   Titulo do campo
	"Parcela",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_PARCEL",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	2,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_PARCEL,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)


	oStTmp:AddField(;
		"Tipo",;                                                                                   // [01]  C   Titulo do campo
	"Tipo",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_TIPO",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	3,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_TIPO,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)                                                                                // [14]  L   Indica se o campo é virtual


	oStTmp:AddField(;
		"Fornecedor",;                                                                                   // [01]  C   Titulo do campo
	"Fornecedor",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_FORNEC",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	9,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_FORNEC,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)

	oStTmp:AddField(;
		"Loja",;                                                                                   // [01]  C   Titulo do campo
	"Loja",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_LOJA",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	2,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_LOJA,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)

	oStTmp:AddField(;
		"Emissão",;                                                                                    // [01]  C   Titulo do campo
	"Emissão",;                                                                                    // [02]  C   ToolTip do campo
	"TMP_EMISSA",;                                                                                 // [03]  C   Id do Field
	"D",;                                                                                       // [04]  C   Tipo do campo
	08,;                                                                                        // [05]  N   Tamanho do campo
	0,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_EMISSA,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)


	oStTmp:AddField(;
		"Vencimento",;                                                                                    // [01]  C   Titulo do campo
	"Vencimento",;                                                                                    // [02]  C   ToolTip do campo
	"TMP_VENCTO",;                                                                                 // [03]  C   Id do Field
	"D",;                                                                                       // [04]  C   Tipo do campo
	08,;                                                                                        // [05]  N   Tamanho do campo
	0,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_VENCTO,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)

	oStTmp:AddField(;
		"Valor",;                                                                                    // [01]  C   Titulo do campo
	"Valor",;                                                                                    // [02]  C   ToolTip do campo
	"TMP_VALOR",;                                                                                 // [03]  C   Id do Field
	"N",;                                                                                       // [04]  C   Tipo do campo
	16,;                                                                                        // [05]  N   Tamanho do campo
	2,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_VALOR,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)                                                                                   // [14]  L   Indica se o campo é virtual


	oStTmp:AddField(;
		"Usr Incluiu",;                                                                                   // [01]  C   Titulo do campo
	"Usr Incluiu",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_USRLGI",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	80,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPNOM,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)


	oStTmp:AddField(;
		"Usr Alterou",;                                                                                   // [01]  C   Titulo do campo
	"Usr Alterou",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_USRLGA",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	80,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPNOM,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)


	//Adiciona os campos da estrutura
	oStTmp:AddField(;
		"Dup - Filial",;                                                                                  // [01]  C   Titulo do campo
	"Dup - Filial",;                                                                                  // [02]  C   ToolTip do campo
	"TMP_DUPFIL",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	10,;                                                                                        // [05]  N   Tamanho do campo
	0,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.T.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPFIL,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.T.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)
	oStTmp:AddField(;
		"Dup - Prefixo",;                                                                               // [01]  C   Titulo do campo
	"Dup - Prefixo",;                                                                               // [02]  C   ToolTip do campo
	"TMP_DUPPRE",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	3,;                                                                                        // [05]  N   Tamanho do campo
	0,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.T.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPPRE,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)                                                                                        // [14]  L   Indica se o campo é virtual

	oStTmp:AddField(;
		"Dup - Nro Título",;                                                                                   // [01]  C   Titulo do campo
	"Dup - Nro Título",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_DUPNUM",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	9,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPNUM,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)
	oStTmp:AddField(;
		"Dup - Parcela",;                                                                                   // [01]  C   Titulo do campo
	"Dup - Parcela",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_DUPPAR",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	2,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPPAR,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)


	oStTmp:AddField(;
		"Dup - Tipo",;                                                                                   // [01]  C   Titulo do campo
	"Dup - Tipo",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_DUPTIP",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	3,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPTIP,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)                                                                                // [14]  L   Indica se o campo é virtual


	oStTmp:AddField(;
		"Dup - Fornecedor",;                                                                                   // [01]  C   Titulo do campo
	"Dup - Fornecedor",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_DUPFOR",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	6,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPFOR,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)

	oStTmp:AddField(;
		"Dup - Loja",;                                                                                   // [01]  C   Titulo do campo
	"Dup - Loja",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_DUPLOJ",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	2,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPLOJ,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)

	oStTmp:AddField(;
		"Dup - Emissão",;                                                                                    // [01]  C   Titulo do campo
	"Dup - Emissão",;                                                                                    // [02]  C   ToolTip do campo
	"TMP_DUPEMI",;                                                                                 // [03]  C   Id do Field
	"D",;                                                                                       // [04]  C   Tipo do campo
	08,;                                                                                        // [05]  N   Tamanho do campo
	0,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPEMI,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)


	oStTmp:AddField(;
		"Dup - Vencimento",;                                                                                    // [01]  C   Titulo do campo
	"Dup - Vencimento",;                                                                                    // [02]  C   ToolTip do campo
	"TMP_DUPVEN",;                                                                                 // [03]  C   Id do Field
	"D",;                                                                                       // [04]  C   Tipo do campo
	08,;                                                                                        // [05]  N   Tamanho do campo
	0,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPVEN,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)

	oStTmp:AddField(;
		"Dup - Valor",;                                                                                    // [01]  C   Titulo do campo
	"Dup - Valor",;                                                                                    // [02]  C   ToolTip do campo
	"TMP_DUPVAL",;                                                                                 // [03]  C   Id do Field
	"N",;                                                                                       // [04]  C   Tipo do campo
	16,;                                                                                        // [05]  N   Tamanho do campo
	2,;                                                                                         // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPVAL,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)



	oStTmp:AddField(;
		"Dup - Usr Incluiu",;                                                                                   // [01]  C   Titulo do campo
	"Dup - Usr Incluiu",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_DUPLGI",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	80,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPNOM,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)


	oStTmp:AddField(;
		"Dup - Usr Alterou",;                                                                                   // [01]  C   Titulo do campo
	"Dup - Usr Alterou",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_DUPLGA",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	80,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPNOM,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)

	oStTmp:AddField(;
		"Dup - Nome Fornece",;                                                                                   // [01]  C   Titulo do campo
	"Dup - Nome Fornece",;                                                                                   // [02]  C   ToolTip do campo
	"TMP_DUPNOM",;                                                                                 // [03]  C   Id do Field
	"C",;                                                                                       // [04]  C   Tipo do campo
	20,;                                                                                        // [05]  N   Tamanho do campo
	00,;                                                                                        // [06]  N   Decimal do campo
	Nil,;                                                                                       // [07]  B   Code-block de validação do campo
	Nil,;                                                                                       // [08]  B   Code-block de validação When do campo
	{},;                                                                                        // [09]  A   Lista de valores permitido do campo
	.F.,;                                                                                       // [10]  L   Indica se o campo tem preenchimento obrigatório
	FwBuildFeature( STRUCT_FEATURE_INIPAD, "Iif(!INCLUI,"+cAliasTmp+"->TMP_DUPNOM,'')" ),;         // [11]  B   Code-block de inicializacao do campo
	.F.,;                                                                                       // [12]  L   Indica se trata-se de um campo chave
	.F.,;                                                                                       // [13]  L   Indica se o campo pode receber valor em uma operação de update.
	.F.)


	//Instanciando o modelo
	oModel := MPFormModel():New("CA06X02M",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/)
	oModel:AddFields("FORMTMP",/*cOwner*/,oStTMP)
	oModel:SetPrimaryKey({'TMP_COD'})
	oModel:SetDescription("Modelo de Dados do Cadastro "+cTitulo)
	oModel:GetModel("FORMTMP"):SetDescription("Formulário do Cadastro "+cTitulo)
Return oModel

/*/{Protheus.doc} ViewDef
Visualizacao de dados na funcao CA06X02
@author Robson Melo
@since 10/03/2022
@version 1.0
/*/

Static Function ViewDef()
	Local oModel := FWLoadModel("CA06X02")
	Local oStTMP := FWFormViewStruct():New()
	Local oView := Nil
	//Adicionando campos da estrutura
	oStTmp:AddField(;
		"TMP_FILIAL",;                 // [01]  C   Nome do Campo
	"01",;                      // [02]  C   Ordem
	"Filial",;                  // [03]  C   Titulo do campo
	"Filial",;                  // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	Iif(INCLUI, .T., .F.),;     // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo
	oStTmp:AddField(;
		"TMP_PREFIX",;                 // [01]  C   Nome do Campo
	"02",;                      // [02]  C   Ordem
	"Prefixo",;               // [03]  C   Titulo do campo
	"Prefixo",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_NUM",;                 // [01]  C   Nome do Campo
	"03",;                      // [02]  C   Ordem
	"Nro Título",;               // [03]  C   Titulo do campo
	"Nro Título",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_PARCEL",;                 // [01]  C   Nome do Campo
	"04",;                      // [02]  C   Ordem
	"Parcela",;               // [03]  C   Titulo do campo
	"Parcela",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo



	oStTmp:AddField(;
		"TMP_TIPO",;                 // [01]  C   Nome do Campo
	"05",;                      // [02]  C   Ordem
	"Tipo",;               // [03]  C   Titulo do campo
	"Tipo",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_FORNEC",;                 // [01]  C   Nome do Campo
	"06",;                      // [02]  C   Ordem
	"Fornecedor",;               // [03]  C   Titulo do campo
	"Fornecedor",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_LOJA",;                 // [01]  C   Nome do Campo
	"07",;                      // [02]  C   Ordem
	"Loja ",;               // [03]  C   Titulo do campo
	"Loja",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_EMISSA",;                 // [01]  C   Nome do Campo
	"08",;                      // [02]  C   Ordem
	"Emissão",;                    // [03]  C   Titulo do campo
	"Emissão",;                    // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"D",;                       // [06]  C   Tipo do campo
	"@D",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_VENCTO",;                 // [01]  C   Nome do Campo
	"09",;                      // [02]  C   Ordem
	"Vencimento",;                    // [03]  C   Titulo do campo
	"Vencimento",;                    // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"D",;                       // [06]  C   Tipo do campo
	"@D",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_VALOR",;                 // [01]  C   Nome do Campo
	"10",;                      // [02]  C   Ordem
	"Valor",;                   // [03]  C   Titulo do campo
	"Valor",;                   // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"N",;                       // [06]  C   Tipo do campo
	"@E 9,999,999,999,999.99",;         // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo



	oStTmp:AddField(;
		"TMP_USRLGI",;                 // [01]  C   Nome do Campo
	"11",;                      // [02]  C   Ordem
	"Usr. Incluiu",;                  // [03]  C   Titulo do campo
	"Usr. Incluiu",;                  // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	Iif(INCLUI, .T., .F.),;     // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_USRLGA",;                 // [01]  C   Nome do Campo
	"12",;                      // [02]  C   Ordem
	"Usr. Alterou",;                  // [03]  C   Titulo do campo
	"Usr. Alterou",;                  // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	Iif(INCLUI, .T., .F.),;     // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	.T.)


	oStTmp:AddField(;
		"TMP_DUPFIL",;                 // [01]  C   Nome do Campo
	"13",;                      // [02]  C   Ordem
	"Dup - Filial",;                  // [03]  C   Titulo do campo
	"Dup - Filial",;                  // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	Iif(INCLUI, .T., .F.),;     // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_DUPPRE",;                 // [01]  C   Nome do Campo
	"14",;                      // [02]  C   Ordem
	"Dup - Prefixo",;               // [03]  C   Titulo do campo
	"Dup - Prefixo",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_DUPNUM",;                 // [01]  C   Nome do Campo
	"15",;                      // [02]  C   Ordem
	"Dup - Nro Título",;               // [03]  C   Titulo do campo
	"Dup - Nro Título",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_DUPPAR",;                 // [01]  C   Nome do Campo
	"16",;                      // [02]  C   Ordem
	"Dup - Parcela",;               // [03]  C   Titulo do campo
	"Dup - Parcela",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo
	oStTmp:AddField(;
		"TMP_DUPTIP",;                 // [01]  C   Nome do Campo
	"17",;                      // [02]  C   Ordem
	"Dup - Tipo",;               // [03]  C   Titulo do campo
	"Dup - Tipo",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_DUPFOR",;                 // [01]  C   Nome do Campo
	"18",;                      // [02]  C   Ordem
	"Dup - Fornecedor",;               // [03]  C   Titulo do campo
	"Dup - Fornecedor",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_DUPLOJ",;                 // [01]  C   Nome do Campo
	"19",;                      // [02]  C   Ordem
	"Dup - Loja ",;               // [03]  C   Titulo do campo
	"Dup - Loja",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo


	oStTmp:AddField(;
		"TMP_DUPEMI",;                 // [01]  C   Nome do Campo
	"20",;                      // [02]  C   Ordem
	"Dup - Emissão",;                    // [03]  C   Titulo do campo
	"Dup - Emissão",;                    // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"D",;                       // [06]  C   Tipo do campo
	"@D",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo


	oStTmp:AddField(;
		"TMP_DUPVEN",;                 // [01]  C   Nome do Campo
	"21",;                      // [02]  C   Ordem
	"Dup - Vencimento",;                    // [03]  C   Titulo do campo
	"Dup - Vencimento",;                    // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"D",;                       // [06]  C   Tipo do campo
	"@D",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo
	oStTmp:AddField(;
		"TMP_DUPVAL",;                 // [01]  C   Nome do Campo
	"22",;                      // [02]  C   Ordem
	"Dup - Valor",;                   // [03]  C   Titulo do campo
	"Dup - Valor",;                   // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"N",;                       // [06]  C   Tipo do campo
	"@E 9,999,999,999,999.99",;         // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo


	oStTmp:AddField(;
		"TMP_DUPLGI",;                 // [01]  C   Nome do Campo
	"23",;                      // [02]  C   Ordem
	"Dup - Usr. Incluiu",;                  // [03]  C   Titulo do campo
	"Dup - Usr. Alterou",;                  // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	Iif(INCLUI, .T., .F.),;     // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	oStTmp:AddField(;
		"TMP_DUPLGA",;                 // [01]  C   Nome do Campo
	"24",;                      // [02]  C   Ordem
	"Dup - Usr. Alterou",;                  // [03]  C   Titulo do campo
	"Dup - Usr. Alterou",;                  // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	Iif(INCLUI, .T., .F.),;     // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)


	oStTmp:AddField(;
		"TMP_DUPNOM",;                 // [01]  C   Nome do Campo
	"25",;                      // [02]  C   Ordem
	"Dup - Nome Fornece ",;               // [03]  C   Titulo do campo
	"Dup - Nome Fornece",;               // [04]  C   Descricao do campo
	Nil,;                       // [05]  A   Array com Help
	"C",;                       // [06]  C   Tipo do campo
	"@!",;                      // [07]  C   Picture
	Nil,;                       // [08]  B   Bloco de PictTre Var
	Nil,;                       // [09]  C   Consulta F3
	.T.,;                       // [10]  L   Indica se o campo é alteravel
	Nil,;                       // [11]  C   Pasta do campo
	Nil,;                       // [12]  C   Agrupamento do campo
	Nil,;                       // [13]  A   Lista de valores permitido do campo (Combo)
	Nil,;                       // [14]  N   Tamanho maximo da maior opção do combo
	Nil,;                       // [15]  C   Inicializador de Browse
	Nil,;                       // [16]  L   Indica se o campo é virtual
	Nil,;                       // [17]  C   Picture Variavel
	Nil)                        // [18]  L   Indica pulo de linha após o campo

	//Criando a view que será o retorno da função e setando o modelo da rotina
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_TMP", oStTMP, "FORMTMP")
	oView:CreateHorizontalBox("TELA",100)
	oView:EnableTitleView('VIEW_TMP', 'Dados - '+cTitulo )
	oView:SetCloseOnOk({||.T.})
	oView:SetOwnerView("VIEW_TMP","TELA")

Return oView

/*/{Protheus.doc} ViewDef
Visualizacao de dados na funcao CA06X02
@author Robson Melo
@since 10/03/2022
@version 1.0
/*/
Static Function fExecQry(cAliasTmp)

	Local cQuery:= ''
	Local cAliasQry:= GetNextAlias()
	Local nTotal := 0
	Local nAtual := 0
	Private cRecnoT1:= ''
	Private cRecnoT2:= ''

	DBSelectArea('SE2')
	DBSelectArea('SA2')

	cQuery:=  " SELECT T1.E2_FILIAL AS TMP_FILIAL,                 " + CRLF
	cQuery+=  "        T1.E2_PREFIXO AS TMP_PREFIX,                " + CRLF
	cQuery+=  "        T1.E2_NUM AS TMP_NUM,                       " + CRLF
	cQuery+=  "        T1.E2_PARCELA AS TMP_PARCEL,                " + CRLF
	cQuery+=  "        T1.E2_TIPO AS TMP_TIPO,                     " + CRLF
	cQuery+=  "        T1.E2_FORNECE AS TMP_FORNEC,                " + CRLF
	cQuery+=  "        T1.E2_LOJA AS TMP_LOJA,                     " + CRLF
	cQuery+=  "        T1.E2_EMISSAO AS TMP_EMISSA,                " + CRLF
	cQuery+=  "        T1.E2_VENCREA AS TMP_VENCTO,                " + CRLF
	cQuery+=  "        T1.E2_VALOR AS TMP_VALOR,                   " + CRLF
	cQuery+=  "        T1.E2_USERLGI AS USERLGI,                   " + CRLF
	cQuery+=  "        T1.E2_USERLGA AS USERLGA,                   " + CRLF
	cQuery+=  "        T2.E2_FILIAL  AS TMP_DUPFIL,                " + CRLF
	cQuery+=  "        T2.E2_PREFIXO AS TMP_DUPPRE,                " + CRLF
	cQuery+=  "        T2.E2_NUM     AS TMP_DUPNUM,                " + CRLF
	cQuery+=  "        T2.E2_PARCELA AS TMP_DUPPAR,                " + CRLF
	cQuery+=  "        T2.E2_TIPO    AS TMP_DUPTIP,                " + CRLF
	cQuery+=  "        T2.E2_FORNECE AS TMP_DUPFOR,                " + CRLF
	cQuery+=  "        T2.E2_LOJA    AS TMP_DUPLOJ,                " + CRLF
	cQuery+=  "        T2.E2_EMISSAO AS TMP_DUPEMI,                " + CRLF
	cQuery+=  "        T2.E2_VENCREA  AS TMP_DUPVEN,               " + CRLF
	cQuery+=  "        T2.E2_VALOR   AS TMP_DUPVAL,                " + CRLF
	cQuery+=  "        T2.E2_NOMFOR  AS TMP_DUPNOM,                " + CRLF
	cQuery+=  "        T1.R_E_C_N_O_ AS RECNOT1,                   " + CRLF
	cQuery+=  "        T2.R_E_C_N_O_ AS RECNOT2,                   " + CRLF
	cQuery+=  "        T2.E2_USERLGI AS DUPLGI,                    " + CRLF
	cQuery+=  "        T2.E2_USERLGA AS DUPLGA                     " + CRLF
	cQuery+=  "   FROM "+ RetSqlName("SE2") + " T1                 " + CRLF
	cQuery+=  "  INNER JOIN "+ RetSqlName("SE2") + " T2            " + CRLF
	cQuery+=  "     ON T1.E2_FILIAL  = T2.E2_FILIAL                " + CRLF
	cQuery+=  "    AND T1.E2_FORNECE = T2.E2_FORNECE               " + CRLF
	cQuery+=  "    AND T1.E2_LOJA    = T2.E2_LOJA                  " + CRLF
	cQuery+=  "    AND T1.E2_NUM     = T2.E2_NUM                   " + CRLF
	cQuery+=  "    AND T1.E2_VENCREA = T2.E2_VENCREA               " + CRLF
	cQuery+=  "    AND T1.E2_VALOR   = T2.E2_VALOR                 " + CRLF
	cQuery+=  "    AND T2.D_E_L_E_T_   <>  '*'                     " + CRLF

	If Empty(MV_PAR07)
		cQuery+=  "  WHERE T1.E2_FILORIG BETWEEN '" + MV_PAR06 + "'  AND 'ZZZZZZZZZZ' "   + CRLF
	Else
		cQuery+=  "  WHERE T1.E2_FILORIG BETWEEN '" + MV_PAR06 + "'  AND '" + MV_PAR07 + "' "   + CRLF
	Endif

	cQuery+= "     AND T1.R_E_C_N_O_ > T2.R_E_C_N_O_               " + CRLF
	cQuery+= "     AND T1.D_E_L_E_T_ <> '*'                        " + CRLF
	cQuery+= "     AND T1.E2_EMISSAO  BETWEEN '" + DTOS(MV_PAR01) + "'  AND '" + DTOS(MV_PAR02) + "' "   + CRLF

	If !Empty(Alltrim(MV_PAR03))
		cQuery+= "     AND (T1.E2_FORNECE = '" + MV_PAR03 + "'   AND T1.E2_LOJA BETWEEN '" + MV_PAR04 + "'  AND '" + MV_PAR05 + "' )"   + CRLF
	Endif

	cQuery+= " ORDER BY TMP_FILIAL, RECNOT2 "   + CRLF

	cAliasQry := MPSysOpenQuery(cQuery)

	DbSelectArea((cAliasQry))
	(cAliasQry)->(DbGoTop())

	Count to nTotal
	ProcRegua(nTotal)
	(cAliasQry)->(DbGoTop())

	//Enquanto houver registros, adiciona na temporária
	While ! (cAliasQry)->(EoF())
		nAtual++
		IncProc('Filtrando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

		If !(cValToChar((cAliasQry)->RECNOT1) $ cRecnoT2) .AND. !(cValToChar((cAliasQry)->RECNOT2) $ cRecnoT1)

			RecLock(cAliasTmp, .T.)

			SE2->(DbGoTo((cAliasQry)->RECNOT1))
			(cAliasTmp)->TMP_FILIAL := (cAliasQry)->TMP_FILIAL
			(cAliasTmp)->TMP_PREFIX := (cAliasQry)->TMP_PREFIX
			(cAliasTmp)->TMP_NUM    := (cAliasQry)->TMP_NUM
			(cAliasTmp)->TMP_PARCEL := (cAliasQry)->TMP_PARCEL
			(cAliasTmp)->TMP_TIPO   := (cAliasQry)->TMP_TIPO
			(cAliasTmp)->TMP_FORNEC := (cAliasQry)->TMP_FORNEC
			(cAliasTmp)->TMP_LOJA   := (cAliasQry)->TMP_LOJA
			(cAliasTmp)->TMP_EMISSA := STOD((cAliasQry)->TMP_EMISSA)
			(cAliasTmp)->TMP_VENCTO := STOD((cAliasQry)->TMP_VENCTO)
			(cAliasTmp)->TMP_VALOR  := (cAliasQry)->TMP_VALOR
			(cAliasTmp)->TMP_USRLGI := SE2->(FWLEUSERLG('E2_USERLGI', 1))+ ' - ' +SE2->(FWLEUSERLG('E2_USERLGI', 2))
			(cAliasTmp)->TMP_USRLGA := SE2->(FWLEUSERLG('E2_USERLGA', 1))+ ' - ' +SE2->(FWLEUSERLG('E2_USERLGA', 2))


			SE2->(DbGoTo((cAliasQry)->RECNOT2))
			(cAliasTmp)->TMP_DUPFIL := (cAliasQry)->TMP_DUPFIL
			(cAliasTmp)->TMP_DUPPRE := (cAliasQry)->TMP_DUPPRE
			(cAliasTmp)->TMP_DUPNUM := (cAliasQry)->TMP_DUPNUM
			(cAliasTmp)->TMP_DUPPAR := (cAliasQry)->TMP_DUPPAR
			(cAliasTmp)->TMP_DUPTIP := (cAliasQry)->TMP_DUPTIP
			(cAliasTmp)->TMP_DUPFOR := (cAliasQry)->TMP_DUPFOR
			(cAliasTmp)->TMP_DUPLOJ := (cAliasQry)->TMP_DUPLOJ
			(cAliasTmp)->TMP_DUPNOM := POSICIONE("SA2",1,fwxfilial('SA2')+(cAliasQry)->TMP_DUPFOR+(cAliasQry)->TMP_DUPLOJ,"A2_NOME")
			(cAliasTmp)->TMP_DUPEMI := STOD((cAliasQry)->TMP_DUPEMI)
			(cAliasTmp)->TMP_DUPVEN := STOD((cAliasQry)->TMP_DUPVEN)
			(cAliasTmp)->TMP_DUPVAL := (cAliasQry)->TMP_DUPVAL
			(cAliasTmp)->TMP_DUPLGI := SE2->(FWLEUSERLG('E2_USERLGI', 1))+ ' - ' +SE2->(FWLEUSERLG('E2_USERLGI', 2))
			(cAliasTmp)->TMP_DUPLGA := SE2->(FWLEUSERLG('E2_USERLGA', 1))+ ' - ' +SE2->(FWLEUSERLG('E2_USERLGA', 2))

			(cAliasTmp)->(MsUnlock())

			cRecnoT1+= cValToChar((cAliasQry)->RECNOT1 ) + '/'
			cRecnoT2+= cValToChar((cAliasQry)->RECNOT2 ) + '/'

		Endif

		(cAliasQry)->(DbSkip())

	Enddo

	(cAliasTmp)->(DbGoTop())

Return

/*/{Protheus.doc} CA06XATU
Atualiza a tela novamente
@author Robson Melo
@since 10/03/2022
@version 1.0
/*/
User Function CA06XATU()

	(cAliasTmp)->(dbGotop())

	While !(cAliasTmp)->(EoF())

		RecLock(cAliasTmp, .F.)
		(cAliasTmp)->(dbDelete())
		(cAliasTmp)->(MsUnlock())
		(cAliasTmp)->(DbSkip())

	Enddo

	Processa({|| fExecQry(@cAliasTmp)}, 'Atualizando tela de Títulos Repetidos...')

Return
