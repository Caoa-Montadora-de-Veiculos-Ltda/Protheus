//Bibliotecas
#Include "TOTVS.ch"
#Include "PROTHEUS.ch"
#Include "FWMVCDEF.ch"

//Variáveis estatisticas
Static _cTitulo   	:= "Ajuste de Peso Cubado - Notas Fiscas" 		As Character
Static _cTabPai   	:= "SF2"   										As Character 	//Cabeçalho de NF.
Static _cTabFilho  	:= "GW8"   										As Character	//Itens do documento de carga.

/*/{Protheus.doc} ZGFEF008
Tela para alterar peso cubado e peso bruto de NF emitida.
@author 	DAC denilso
@since 		21/10/2026
@version 	1.0	
@obs        Tela chamda de Lousa 
@project	GAP773 - Rateio do Peso Cubado na Alteração de CCe
@history       
/*/

Function U_ZGFEF009()
Local _cFunBkp  := FunName()		As Character
Local _aArea    := GetArea()		As Array
Local _aRotAnt 	:= aRotina			As Array

Private aRotina := {}				As Array

	//SetFunName("ZGFEF009")
 	_oBrowse := FWMBrowse():New()
	//Definimos o título que será exibido como método SetDescription
	_oBrowse:SetDescription("Cadastro de Notas com CC-e")
    //Definimos a tabela que será exibida na Browse utilizando o método SetAlias
	_oBrowse:SetAlias("SF2")
    _oBrowse:SetMenuDef("ZGFEF009")
    _oBrowse:SetFilterDefault( "F2_IDCCE <> ' ' " ) //Exemplo de como inserir um filtro padrão >>> "TR_ST == 'A'"
	_oBrowse:Activate()
	SetFunName(_cFunBkp)
   	aRotina 	:= _aRotAnt
    RestArea(_aArea)

Return Nil

Static Function MenuDef()
Local _aRotina := {}			As Array
	ADD OPTION _aRotina TITLE "Alterar Peso Cubado Nota"      ACTION "VIEWDEF.ZGFEF009" OPERATION 4 ACCESS 0

Return _aRotina

//Cria o modelo de dados para cadastro
Static Function ModelDef()
Local _oModel											As Object
Local _oStruPai 	:= FWFormStruct(1, _cTabPai)			As Object	
Local _oStruFilho 	:= FWFormStruct(1, _cTabFilho)		As Object
Local _aRelation  	:= {}								As Array
Local _bPre       	:= Nil                				As Variant	//Antes de abrir o formulário.
Local _bPos       	:= Nil  							As Variant	//Ao clicar no confirmar, antes de salvar.
Local _bCommit    	:= {|| ZGenF009BC() }      			As Variant	//Após fechar o formulário quando for salvar.
Local _bCancel    	:= Nil                				As Variant	//Quando o usuário cancelar o formulário

	//Bloqueia alteração no campo (deixa cinza).
	_oStruPai:SetProperty('F2_DOC'     , MODEL_FIELD_WHEN,{|| .F. })
	_oStruPai:SetProperty('F2_SERIE'   , MODEL_FIELD_WHEN,{|| .F. })
	_oStruPai:SetProperty('F2_CLIENTE' , MODEL_FIELD_WHEN,{|| .F. })
	_oStruPai:SetProperty('F2_LOJA'    , MODEL_FIELD_WHEN,{|| .F. })
	_oStruPai:SetProperty('F2_EMISSAO' , MODEL_FIELD_WHEN,{|| .F. })
	_oStruPai:SetProperty('F2_VALBRUT' , MODEL_FIELD_WHEN,{|| .F. })
	_oStruPai:SetProperty('F2_CHVNFE'  , MODEL_FIELD_WHEN,{|| .F. })
	_oStruPai:SetProperty('F2_PBRUTO'  , MODEL_FIELD_WHEN,{|| .F. })

	//_oStruPai:SetProperty('F2_PBRUTO'  , MODEL_FIELD_WHEN,{|| .F. })

	//Bloqueia alteração no campo (deixa cinza).
	_oStruFilho:SetProperty('GW8_SEQ'  		, MODEL_FIELD_WHEN,{|| .F. })
	_oStruFilho:SetProperty('GW8_ITEM' 		, MODEL_FIELD_WHEN,{|| .F. })
	_oStruFilho:SetProperty('GW8_DSITEM' 	, MODEL_FIELD_WHEN,{|| .F. })
	_oStruFilho:SetProperty('GW8_PESOR' 	, MODEL_FIELD_WHEN,{|| .F. })
	_oStruFilho:SetProperty('GW8_PESOC'  	, MODEL_FIELD_WHEN,{|| .F. })
	_oStruFilho:SetProperty('GW8_VALOR' 	, MODEL_FIELD_WHEN,{|| .F. })
	//oStruNeto:SetProperty('GW1_TPFRET'  , MODEL_FIELD_WHEN,{|| .T. })
	//oStruBis:SetProperty('GWU_CDCLFR'   , MODEL_FIELD_WHEN,{|| .F. })

	//Cria o modelo de dados para cadastro
	_oModel := MPFormModel():New('ZGFEF08M', _bPre, _bPos, _bCommit, _bCancel)
	_oModel:AddFields("SF2MASTER", /*cOwner*/, _oStruPai)
	// 3. Terceira Tabela (GW1 - Frete)
    //_oModel:AddFields("GW1DETAIL", "SF2MASTER", oStruNeto)
    //_oModel:SetRelation("GW1DETAIL", {{"GW1_FILIAL", "xFilial('GW1')"}, {"GW1_TPFRET", "GW1_TPFRET"}}, GW1->(IndexKey(1)))
    //_oModel:GetModel("GW1DETAIL"):SetDescription("Tipo do Frete")
	_oModel:AddGrid("GW8GRID","SF2MASTER", _oStruFilho)
	//_oModel:AddGrid("GW1GRID","SF2MASTER", oStruNeto)	
	_oModel:SetDescription(" " + _cTitulo)
	_oModel:GetModel("SF2MASTER"):SetDescription("Dados de - " + _cTitulo)
	_oModel:GetModel("GW8GRID"  ):SetDescription("Grid de - "  + _cTitulo)

	//Fazendo o relacionamento (similar ao left join do sql)
	aAdd(_aRelation, {"GW8_FILIAL", "FWxFilial('GW8')"}) //Na esquerda é o filho e na direitra é o Pai.
	aAdd(_aRelation, {"GW8_NRDC"  , "F2_DOC"}) //Na esquerda é o filho e na direitra é o Pai.
    //_oModel:SetRelation("SF2MASTER",{{"GW1_FILIAL","xFilial('GW1')"},{"GW1_CDTPDC","GW8_CDTPDC"},{"GW1_EMISDC","GW8_EMISDC"},{"GW1_SERDC","GW8_SERDC"},{"GW1_NRDC","GW8_NRDC"}},"GW1_FILIAL+GW1_CDTPDC+GW1_EMISDC+GW1_SERDC+GW1_NRDC")

	_oModel:SetRelation("GW8GRID", _aRelation, GW8->(IndexKey(1)))
	_oModel:SetPrimaryKey({})
Return _oModel

Static Function ViewDef()
Local _oModel     	:= FWLoadModel("ZGFEF009")				As Object
Local _oStruPai   	:= FWFormStruct(2, _cTabPai  , { |x| Alltrim(x) $ 'F2_DOC, F2_SERIE, F2_CLIENTE, F2_LOJA, F2_EMISSAO, F2_CHVNFE, F2_VALBRUT, F2_PBRUTO, F2_XPESOC '})		As Object
Local _oStruFilho 	:= FWFormStruct(2, _cTabFilho, { |x| Alltrim(x) $ 'GW8_SEQ, GW8_ITEM, GW8_DSITEM, GW8_PESOR, GW8_PESOC, GW8_VALOR, GW1_TPFRET, GWU_CDCLFR'})				As Object
Local _oView 	 	:= Nil									As Object

	//Cria a visualizacao de cadastro
	_oView := FWFormView():New()
	_oView:SetModel(_oModel)
	_oView:AddField("VIEW_CAB",_oStruPai    ,"SF2MASTER") 
	_oView:AddGrid("VIEW_GRID",_oStruFilho  ,"GW8GRID")
	//_oView:AddGrid("VIEW_GRID",oStruNeto   ,"GW1GRID")

	//Distribuição da tela
	_oView:CreateHorizontalBox("CABEC", 60)
	_oView:CreateHorizontalBox("GRID" , 40)

	_oView:SetOwnerView("VIEW_CAB" , "CABEC")
	_oView:SetOwnerView("VIEW_GRID", "GRID")

	//Título
	_oView:EnableTitleView("VIEW_CAB" ,"Cabeçalho da Nota Fiscal")
	_oView:EnableTitleView("VIEW_GRID","Itens da Nota Fiscal")
	
	_oStruPai:RemoveField( 'F2_CLIENT' )

	_oStruPai:SetProperty('F2_DOC'  	, MVC_VIEW_ORDEM , '01')
	_oStruPai:SetProperty('F2_SERIE' 	, MVC_VIEW_ORDEM , '02')
	_oStruPai:SetProperty('F2_CLIENTE'  , MVC_VIEW_ORDEM , '03')
	_oStruPai:SetProperty('F2_LOJA' 	, MVC_VIEW_ORDEM , '04')
	_oStruPai:SetProperty('F2_EMISSAO' 	, MVC_VIEW_ORDEM , '05')
	_oStruPai:SetProperty('F2_CHVNFE' 	, MVC_VIEW_ORDEM , '06')
	_oStruPai:SetProperty('F2_VALBRUT' 	, MVC_VIEW_ORDEM , '07')
	_oStruPai:SetProperty('F2_PBRUTO' 	, MVC_VIEW_ORDEM , '08')
	_oStruPai:SetProperty('F2_XPESOC' 	, MVC_VIEW_ORDEM , '09')
	//Definindo que não irá usar o botão "Salvar e Criar Novo"
    _oView:SetCloseOnOk({|| .T.})	

Return _oView

//Após gravação
Static Function ZGenF009BC()
Local _oModelAtiv   := FWModelActive()                      As Object 
Local _oModelCad    := _oModelAtiv:GetModel('SF2MASTER')    As Object    
Local _nPesoCub     := _oModelCad:GetValue('F2_XPESOC')     As Numeric       //Peso Cubado Novo
Local _cDocto 	    := _oModelCad:GetValue('F2_DOC')        As Character     //Documento
Local _cSerie 	    := _oModelCad:GetValue('F2_SERIE')      As Character     //Serie
Local _cCodCli 	    := _oModelCad:GetValue('F2_CLIENTE')    As Character     //Cliente
Local _cLoja 	    := _oModelCad:GetValue('F2_LOJA')       As Character     //Loja
Local _cMsg 		:= ""									As Character	
Local _lRet			:= .T. 									As Logical	
//Local _nOpc        	:= 4									aS Numeric
//Local _nOpc        	:= _oModelCad:GetOperation()							AS NUMERIC

	//Grava novo valor.
    //_oModelCad:LoadValue("SF2MASTER", "F2_PBRUTO", cPBOrig)    
	If !FWAlertYesNo(OemToAnsi("Confirma as Alterações do peso Cbado?"),OemToAnsi("ATENÇÃO"))
        Return .F.
    Endif 
	//oModel 	:= ModelDef() //FWLoadModel( "CAOA225A" ) 
	//_oModelCad:SetOperation(_nOpc)
	//_oModelCad:Activate()
	Begin Transaction
		lRet := .F.
		If RecLock("SF2", .F.) // .T. ou .F. - Indica se é inclusão.
			SF2->F2_XPESOC := _nPesoCub
			SF2->(MsUnLock())
			lRet := .T.
		EndIf
		If !_lRet
        	_cMsg += "Problemas ao alterar peso brcubado, contate ADM. SISTEMAS"
			Disarmtransaction()
		Endif 
	End Transaction
	If _lRet
		U_ZGFEF001( _cDocto, _cSerie, _cCodCli, _cLoja )
        _cMsg += "Peso Cubado Atualizado com Sucesso"
	Endif 
	FWAlertError(_cMsg, "Atenção")

Return _lRet

