#INCLUDE 'TOTVS.CH'
#INCLUDE 'FWMVCDEF.CH'
/*/{Protheus.doc} F0102510
			Manutenção de Layouts x Ações [LSMW]
            Controle de Acessos MIT031-[IDs 25B/61B]

            Tabela P40

            Os dados Iniciais devem ser incluidos na criação do Layout na tabela P02
            A Exclusão de um Layoyt deve também realizar a exclusão do Controle de Acessos P40/P41

@author 	Alexandre Caetano
@since 		07/08/2025
@version 	12.1.2410
@type 		User function
/*/
User Function F0102510()
	Local oBrowse as object

	//Criação do objeoto Browse
	oBrowse := FWMBrowse():New()

	//Seta o Alias Browse
	oBrowse:SetAlias( 'P40' )

	//Seta a descrição do Browse
	oBrowse:SetDescription( 'Manutenção de Layouts x Ações [LSMW]'              )

    oBrowse:AddLegend( "P40_ATIVO =='S'"   ,"BR_VERDE" 		,"Controle Ativo"   )
    oBrowse:AddLegend( "P40_ATIVO =='N'"   ,"BR_VERMELHO"	,"Controle Inativo" )       
    
	//Grafico
	oBrowse:SetAttach(.T.)
	
	//Define MenuDef ativo em caso de chamada por outro Browser
	oBrowse:SetMenuDef(  "F0102510"                                             )
	oBrowse:SetMainProc( "F0102510"                                             )

	//Ativa o Browse
	oBrowse:Activate()

Return( Nil )
/*/{Protheus.doc} MenuDef
			Manutenção de Layouts x Ações [LSMW] - Menu Funcional
@author 	Alexandre Caetano
@since 		07/08/2025
/*/
Static Function MenuDef()
	Local aRotina as array

	aRotina := {}

	ADD OPTION aRotina TITLE 'Pesquisar'	ACTION 'PesqBrw'				OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0102510'		OPERATION 2 ACCESS 0
    ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.F0102510'		OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Imprimir'		ACTION 'VIEWDEF.F0102510'		OPERATION 8 ACCESS 0
	
Return( aRotina )
/*/{Protheus.doc} ModelDef
			Manutenção de Layouts x Ações [LSMW] - Modelo de Dados
@author 	Alexandre Caetano
@since 		07/08/2025
/*/
Static Function ModelDef()
	// Cria a estrutura a ser usada no Modelo de Dados
	Local oStruP40 	as object
	Local oModel 	as object
	Local bPosVal	as codeblock

	bPosVal			:= { |oModel| PosVal(oModel) }
	
	oStruP40		:= FWFormStruct( 1, 'P40', /*bAvalCampo*/,/*lViewUsado*/                                            )

	// Cria o objeto do Modelo de Dados
	oModel 			:= MPFormModel():New( 'M0102510', /*bPreValidacao*/, bPosVal, /*bCommit*/, /*bCancel*/    )

	// Adiciona ao modelo uma estrutura de formulário de edição por campo
	oModel:AddFields( 'P40MASTER', /*cOwner*/, oStruP40, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/          		)

	//Chave Primaria
	oModel:SetPrimaryKey( {'xFilial("P40")','P40_ID'}                                                              		)

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Manutenção de Layouts x Ações [LSMW]'                                                  		)

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'P40MASTER' ):SetDescription( 'Manutenção de Layouts x Ações [LSMW]'                          		)

Return( oModel )
/*/{Protheus.doc} ViewDef
		Manutenção de Layouts x Ações [LSMW] - Interface com usuário
@author Alexandre Caetano
@since 	07/08/2025
@type 	Static Function
/*/
Static Function ViewDef()
	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel   	as object
	// Cria a estrutura a ser usada na View
	Local oStruP40 	as array
	Local oView 	as object

	oModel   		:= FWLoadModel( 'F0102510'                                 )
	oStruP40 		:= FWFormStruct( 2, 'P40', /*bAvalCampo*/                  )

	// Cria o objeto de View
	oView 			:= FWFormView():New()

	// Define qual o Modelo de dados será utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_P40', oStruP40, 'P40MASTER'                   		)

	// Criar um "box" horizontal para receber algum elemento da view		
	oView:CreateHorizontalBox( 'SUPERIOR' , 100                         		)

	// Relaciona o ID da View com o "box" para exibicao		
	oView:SetOwnerView( 'VIEW_P40', 'SUPERIOR'                          		)

Return( oView )
/*/{Protheus.doc} ViewDef
		Rotina PosValid = TUDOOK

		Atualiza dados dos campos Usuário e Stamp

@author Alexandre Caetano
@since 	18/08/2025
@type 	Static Function
/*/
Static Function PosVal(oModel) 
	Local lRet		as logical
	Local oP40Flds	as object	

	lRet			:= .t.
	oP40Flds 		:= oModel:GetModel( 'P40MASTER' 	)

	oP40Flds:setValue('P40_USUALT'	,__cUserID					)
	oP40Flds:setValue('P40_STAMP'	,DtoS(date())+"-"+time()	)

Return(lRet)
