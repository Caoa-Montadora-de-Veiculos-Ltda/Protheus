#Include 'Protheus.ch'
#Include 'FWMVCDEF.ch'

/*/{Protheus.doc} U_ZGENF400
@param  	
@author 	Rodrigo Lima
@version  	P12.1.23
@since  	
@           Valida Faturamento Minimo
@return  	Retorna opção de busca avançada
@obs       
@project    CAOA - BACKOFFICE
@history    
/*/

User Function ZGENF400(nOpcAuto, xAuto)
	Local oBrowse
	
	If xAuto <> NIL
		FWMVCRotAuto(FWLoadModel("ZGENF400"),"ZZ9",nOpcAuto, {"MASTERZZ9",xAuto})
	Else
		oBrowse := FWMBrowse():New()
		oBrowse:SetAlias('ZZ9')
		oBrowse:SetDescription('Cadastro Faturamento Minimo Fornecedor')
		oBrowse:Activate()
	EndIf
	
Return

//Sem cabeçalho
Static Function MenuDef()
Local aRotina := {}

ADD OPTION aRotina TITLE 'Visualizar' ACTION 'VIEWDEF.ZGENF400' OPERATION 2 ACCESS 0
ADD OPTION aRotina TITLE 'Incluir'    ACTION 'VIEWDEF.ZGENF400' OPERATION 3 ACCESS 0
ADD OPTION aRotina TITLE 'Alterar'    ACTION 'VIEWDEF.ZGENF400' OPERATION 4 ACCESS 0
ADD OPTION aRotina TITLE 'Excluir'    ACTION 'VIEWDEF.ZGENF400' OPERATION 5 ACCESS 0
ADD OPTION aRotina TITLE 'Imprimir'   ACTION 'VIEWDEF.ZGENF400' OPERATION 8 ACCESS 0
ADD OPTION aRotina TITLE 'Copiar'     ACTION 'VIEWDEF.ZGENF400' OPERATION 9 ACCESS 0

Return aRotina

//Sem cabeçalho
Static Function ModelDef()
Local oModel
Local oStruZZ9 := FWFormStruct(1,"ZZ9")
	oModel := MPFormModel():New("MD_FORNEC")
	oModel:SetDescription("Cadastro Faturamento Minimo")
    oModel:SetPrimaryKey({'ZZ9_FILIAL','ZZ9_FORNEC'})                 

	
	oModel:addFields('MASTERZZ9',,oStruZZ9)
	oModel:getModel('MASTERZZ9'):SetDescription('Faturamento Minimo')
	 
Return oModel

//Sem cabeçalho
Static Function ViewDef()
Local oModel := ModelDef()
Local oView
Local oStrZZ9:= FWFormStruct(2, 'ZZ9')
	
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField('FORM_FORNEC' , oStrZZ9,'MASTERZZ9' ) 
	oView:CreateHorizontalBox( 'BOX_FORM_FORNEC', 100)
	oView:SetOwnerView('FORM_FORNEC','BOX_FORM_FORNEC')
	oView:SetTimer(10000,{|| Alert("ZGENF400") })
	
Return oView
