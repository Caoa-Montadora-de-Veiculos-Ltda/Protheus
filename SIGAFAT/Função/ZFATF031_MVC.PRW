#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"
//#Include "fw-tlpp-object.th"

#define CRLF chr(13) + chr(10)

/*/{Protheus.doc} U_ZFATF031_MVC
cadastro de autoriza��o de Remessas
@type function
@version 1.0
@author DAC Denilso 
@since 02/07/2025
/*/
Function U_ZFATF031_MVC()

	Local _oBrowse := Nil As OBJECT

    _lRet := U_ZGENUSER( RetCodUsr() ,"ZFATF031" ,.T.)   
	If !_lRet 
		FWAlertWarning("Usuario " + RetCodUsr() + " e ou acesso ZFATF031, n�o possui permiss�o para Acesso Solicita��o Remessa ZFATF031 !","ATENCAO")
		Break
	Endif 

	INCLUI := .T.

  	DBSELECTAREA('ZZR')	// Cadastro solita��o aprova��o Remessa

 	_oBrowse := FWMBrowse():New()
		_oBrowse:SetMenuDef("ZFATF031_MVC")
		_oBrowse:SetDescription("Solicita��o de Remessa de Ve�culos")
		_oBrowse:SetAlias("ZZR")
		_oBrowse:AddLegend("ZZR->ZZR_STATUS=='1'","ORANGE" 	   	,"Problemas Montagem Solicita��o")
		_oBrowse:AddLegend("ZZR->ZZR_STATUS=='2'","WHITE"   	,"Em Aprova��o")
		_oBrowse:AddLegend("ZZR->ZZR_STATUS=='3'","BLUE"   		,"Aguardando Nota Remessa")
		_oBrowse:AddLegend("ZZR->ZZR_STATUS=='4'","YELLOW"   	,"Aguardando Devolu��o")
		_oBrowse:AddLegend("ZZR->ZZR_STATUS=='5'","GREEN"   	,"Devolucao Realizada")
		_oBrowse:AddLegend("ZZR->ZZR_STATUS=='6'","RED"   		,"Em Atraso")
		_oBrowse:AddLegend("ZZR->ZZR_STATUS=='7'","BLACK"   	,"Rejeitado")
		_oBrowse:AddLegend("ZZR->ZZR_STATUS=='8'","BR_CANCEL"   ,"Cancelado")
		_oBrowse:SetUseFilter(.T.)
		_oBrowse:SetLocate()
		_oBrowse:DisableDetails()
		_oBrowse:SetAmbiente(.F.)
		_oBrowse:SetWalkThru(.F.)	
		_oBrowse:DisableDetails()
	_oBrowse:Activate()

	FreeObj(_oBrowse)
Return Nil

/*/{Protheus.doc} MenuDef
Define o Menu
@type function
@version 1.0
@author DAC Denilso 
@since 02/07/2025
@return array, lista de op��es do menu
/*/
Static Function MenuDef()

	Local _aRotina := {}

	ADD OPTION _aRotina TITLE "Visualizar" 				ACTION "VIEWDEF.ZFATF031_MVC" 		OPERATION 2 ACCESS 0
	ADD OPTION _aRotina TITLE "Incluir"    				ACTION "U_ZFT031SR" 				OPERATION 3 ACCESS 0
	ADD OPTION _aRotina TITLE "Preparar Nota "    		ACTION "VIEWDEF.ZFATF031_MVC" 		OPERATION 4 ACCESS 0
	ADD OPTION _aRotina TITLE "Gerar Nota Remessa"   	ACTION "U_ZFT031NR" 				OPERATION 6 ACCESS 0
	ADD OPTION _aRotina TITLE "Retornar Nota "   		ACTION "U_ZFT031RNF" 				OPERATION 6 ACCESS 0
	ADD OPTION _aRotina TITLE "Alcadas"   				ACTION "U_ZFT031VA" 				OPERATION 6 ACCESS 0
	ADD OPTION _aRotina TITLE "Cancelar" 				ACTION "U_ZFT031NC" 				OPERATION 6 ACCESS 0

Return _aRotina

/*/{Protheus.doc} ModelDef
Defini��o do modelo de Dados
@type function
@version 1.0
@author DAC Denilso 
@since 02/07/2025
@return object, modelo do MVC
/*/
Static Function ModelDef()

	Local _oModel		:= Nil                                                      As OBJECT															
	Local _oStr1		:= FWFormStruct( 1, 'ZZR', /*bAvalCampo*/,/*lViewUsado*/ ) 	As OBJECT
	Local _bVldPre 		:= { || .T.            }                                    As CODEBLOCK
	Local _bVldPos 		:= { || fValidOK()     }                                    As CODEBLOCK
	Local _bVldCommit 	:= { || fValidCommit() }                                    As CODEBLOCK
	Local _bVldCan 		:= { || fFechaTela() }								        As CODEBLOCK 			
	Local _bGatilho     := Nil														As CODEBLOCK

	_bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZZR_LOJCLI')}
	_oStr1:AddTrigger( 'ZZR_LOJCLI'	, 'ZZR_NOMCLI', { || .T. }	,_bGatilho )
	_bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZZR_PRODUT')}
	_oStr1:AddTrigger( 'ZZR_PRODUT'	, 'ZZR_DESPRD', { || .T. }	,_bGatilho )
	_bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZZR_USUSOL')}
	_oStr1:AddTrigger( 'ZZR_USUSOL'	, 'ZZR_NOMSOL', { || .T. }	,_bGatilho )
	_bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZZR_MOTIVO')}
	_oStr1:AddTrigger( 'ZZR_MOTIVO'	, 'ZZR_DESMOT', { || .T. }	,_bGatilho )
	_bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZZR_OPER')}
	_oStr1:AddTrigger( 'ZZR_OPER'  	, 'ZZR_OPER', { || .T. }	,_bGatilho )
	_bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZZR_CHASSI')}
	_oStr1:AddTrigger( 'ZZR_CHASSI'	, 'ZZR_CHASSI', { || .T. }	,_bGatilho )
	_bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZZR_CC')}
	_oStr1:AddTrigger( 'ZZR_CC'  	, 'ZZR_DESCCC', { || .T. }	,_bGatilho )

	_oModel := MPFormModel():New('Solicita��o de Remessa de Ve�culos', _bVldPre, _bVldPos, _bVldCommit, _bVldCan) 

	_oStr1:SetProperty("ZZR_CODCLI"	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_LOJCLI"	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_PRODUT"	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_USUSOL"	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_MOTIVO"	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_CHASSI"	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_OPER"  	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_TES" 	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_CONDPG" , MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_OBS" 	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_TRANSP" , MODEL_FIELD_VALID, {|x| fValidPre(x) } )
	_oStr1:SetProperty("ZZR_CC" 	, MODEL_FIELD_VALID, {|x| fValidPre(x) } )
    _oStr1:SetProperty('ZZR_NUM'    , MODEL_FIELD_INIT , {|| fNextNum()})

	_oModel:addFields('ZZR_MASTER', /*cOwner*/ , _oStr1 ) ///*{|_oModel|zFuncao(_oModel)},,*/

	_oModel:SetDescription('Solicita��o de Remessa')
   	_oModel:SetPrimaryKey({})

	// Adiciona a descricao do Componente do Modelo de Dados
	_oModel:getModel('ZZR_MASTER'):SetDescription('Solicita��o Remessa de Ve�culos')
	_oModel:SetVldActivate({ |_oModel| fPreVld(_oModel) })
Return _oModel

/*/{Protheus.doc} ViewDef
Define a interface de exibi��o dos dados
@type function
@version 1.0
@author DAC Denilso 
@since 02/07/2025
@return object, Objeto de exibi��o do MVC
/*/
Static Function ViewDef()

	Local _oView															As OBJECT
	Local _oModel 		:= ModelDef()										As OBJECT
	Local _oStr1		:= FWFormStruct(2, 'ZZR')							As OBJECT
	Local _cChaveMotivo	:= AllTrim(SuperGetMv('CAOA_NFR11',.F.,"SR"))	  	As CHARACTER
	Local _aRet																As ARRAY

	_oView := FWFormView():New()
		_oView:SetModel(_oModel)
		_oView:AddField('Formulario' , _oStr1,'ZZR_MASTER' )

	If FWIsInCallStack("U_ZFT031SR")  //QUANDO FOR INCLUS�O RETIRAR ESTES CAMPOS
		_oStr1:RemoveField( 'ZZR_VALOR' )
		_oStr1:RemoveField( 'ZZR_TOTAL' )
		_oStr1:RemoveField( 'ZZR_OPER' )
		_oStr1:RemoveField( 'ZZR_TES' )
		_oStr1:RemoveField( 'ZZR_CONDPG' )
		_oStr1:RemoveField( 'ZZR_TPFRET' )
		_oStr1:RemoveField( 'ZZR_CF' )
		_oStr1:RemoveField( 'ZZR_USUAPR' )
		_oStr1:RemoveField( 'ZZR_NOMAPR' )
		_oStr1:RemoveField( 'ZZR_DTAPRV' )
		_oStr1:RemoveField( 'ZZR_HRAPRV' )
		_oStr1:RemoveField( 'ZZR_DTLIB' )
		_oStr1:RemoveField( 'ZZR_HRLIB' )
		_oStr1:RemoveField( 'ZZR_NFSREM' )
		_oStr1:RemoveField( 'ZZR_NFSSER' )
		_oStr1:RemoveField( 'ZZR_NFSEMI' )
		_oStr1:RemoveField( 'ZZR_NFSEMI' )
		_oStr1:RemoveField( 'ZZR_NFERET' )
		_oStr1:RemoveField( 'ZZR_NFESER' )
		_oStr1:RemoveField( 'ZZR_NFEEMI' )
		_oStr1:RemoveField( 'ZZR_TRANSP' )
		_oStr1:RemoveField( 'ZZR_OBSNFS' )
		_oStr1:RemoveField( 'ZZR_LIMRET' )
		_oStr1:RemoveField( 'ZZR_NOMTRA' )
		_oStr1:RemoveField( 'ZZR_USUINC' )
		_oStr1:RemoveField( 'ZZR_USUINC' )
		_oStr1:RemoveField( 'ZZR_DTINC' )
		_oStr1:RemoveField( 'ZZR_HRINC' )
		_oStr1:RemoveField( 'ZZR_NOMINC' )
		_oStr1:RemoveField( 'ZZR_PEDIDO' )
		_oStr1:RemoveField( 'ZZR_DTRFIS' ) 
		_oStr1:RemoveField( 'ZZR_OBSMOV' ) 

		_oStr1:SetProperty('ZZR_PRODUT'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_FABMOD'	,MVC_VIEW_CANCHANGE,.F.)
	Else  //CASO N�O FOR INCLUS�O DESABILITAR ESTES CAMPOS 
		_oStr1:SetProperty('ZZR_CODCLI'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_LOJCLI'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_CHASSI'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_PRODUT'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_USUSOL'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_MOTIVO'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_TES'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_CF'		,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_FABMOD'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_DTRCLI'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_OBS'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_OBSMOV'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_CC'		,MVC_VIEW_CANCHANGE,.F.)

		_aRet := FWGetSX5( _cChaveMotivo, ZZR->ZZR_MOTIVO )  
	Endif 

	_oView:CreateHorizontalBox( 'PAI', 100)

	_oView:SetOwnerView('Formulario','PAI')
	_oView:EnableTitleView('Formulario' , 'Solicita��o de Remessa de Ve�culos' )	
	_oView:SetViewProperty('Formulario' , 'SETCOLUMNSEPARATOR', {10})

	_oView:SetCloseOnOk({||.T.})
	_oView:EnableControlBar(.T.)
	_oView:SetProgressBar(.T.)	
Return _oView


/*/{Protheus.doc} fPreVld
Fun��o chamada na cria��o do Modelo de Dados (pr�-valida��o) antes de abrir a tela
@type function
@author 	DAC- Denilso
@since 		04/07/2025
@version 	1.0
/*/
Static Function FPreVld(_oModel)
Local _lRet        := .T.												As LOGICAL 
Local _nOpc        := _oModel:GetOperation()							AS NUMERIC

    If _nOpc == MODEL_OPERATION_INSERT  
		INCLUI := .T.
		ALTERA := .F. 
    ElseIf _nOpc == MODEL_OPERATION_VIEW
		INCLUI := .F.
		ALTERA := .F. 
    ElseIf _nOpc == MODEL_OPERATION_UPDATE
		If !ZZR->ZZR_STATUS $ "3"  //Somente acessar altera��o quando a solicita��o estiver liberada
			FWAlertWarning("N�o permitido Alteracoes. Solicitacao tem que estar Liberada para Faturamento !","ATENCAO")
			_lRet	:= .F.
		Else 
			INCLUI := .F.
			ALTERA := .T.
		Endif
	Else 
		INCLUI := .F.
		ALTERA := .F. 
		If ZZR->ZZR_STATUS <> '0'
        	_lRet := .F.
			FWAlertWarning("N�o � permitida a altera��o !","ATENCAO")
		EndIf	
    Endif
Return _lRet


/*/{Protheus.doc} fValidPre
Fun��o chamada na cria��o do Modelo de Dados (pr�-valida��o) na digita��o do campo
@type function
@author 	DAC- Denilso
@since 		04/07/2025
@version 	1.0
@see		https://www.google.com/search?q=fun%C3%A7%C3%A3o+para+posicionar+SX5&rlz=1C1GCEJ_enBR1057BR1057&oq=fun%C3%A7%C3%A3o+para+posicionar+SX5&gs_lcrp=EgZjaHJvbWUyBggAEEUYOTIHCAEQIRigATIHCAIQIRifBTIHCAMQIRifBTIHCAQQIRifBTIHCAUQIRifBdIBCTkyMTBqMGoxNagCCLACAfEF-CRFrn0SA14&sourceid=chrome&ie=UTF-8
/*/
Static Function FValidPre( _oFields, _xCpoVld, _nOpc )
Local _oModel  		:= _oFields										As OBJECT  		//FWModelActive()
//Local _oModelZZR	:= _oModel:getmodel('ZZR_MASTER')
Local _xCampo 		:= TRIM(READVAR())     							As CHARACTER
Local _cCodCli		:= ""											As CHARACTER
Local _cLojCli		:= ""											As CHARACTER
Local _cChave 		:= ""											As CHARACTER
Local _cMens		:= ""											As CHARACTER
Local _cFabMod		:= ""											As CHARACTER
Local _cRet			:= ""											As CHARACTER
Local _cMotivo		:= ""											As CHARACTER
Local _cChaveMotivo	:= AllTrim(SuperGetMv('CAOA_NFR11',.F.,"SR"))	As CHARACTER
Local _cChaveOper	:= AllTrim(SuperGetMv('CAOA_NFR05',.F.,"DJ"))  	As CHARACTER                                       
Local _cTabela	    := AllTrim(SuperGetMv('CAOA_NFR07',.F.,"OM"))	As CHARACTER
Local _aUsuario		:= {}											As ARRAY
Local _aRet			:= {}											As ARRAY 	
Local _aMsg 		:= {}											As ARRAY
Local _lRet       	:= .F.											As LOGICAL
Local _nPos 														As NUMERIC
Local _lAchou														As LOGICAL

Default _xCpoVld 	:= ""											
Default _lVazio 	:= .T.   	//Indica que quando vazio na~valida	
Default _nOpc       := _oModel:GetOperation()						

Begin Sequence
	//Caso venha informdo o campo
	If !Empty(_xCpoVld)
		_xCampo 	:= _xCpoVld
	Endif

	If Empty(_xCampo)
		Break 
	Endif 	

	If "ZZR_LOJCLI" $ _xCampo  .Or. "ZZR_CODCLI" $ _xCampo
		//_cCcodCli 	:= _oModel:GetValue("ZZR_MASTER","ZZR_CODCLI")
		_cCodCli 	:= _oModel:GetValue("ZZR_CODCLI")
		_cLojCli	:= _oModel:GetValue("ZZR_LOJCLI")
		_cChave 	:= ""
		_cChave 	+= _cCodCli
		If !Empty(_cLojCli)
			_cChave +=_cLojCli
		Endif 
		If !Empty(_cChave)
			SA1->(DbSetOrder(1))
			If !SA1->(MsSeek(FwxFilial("SA1")+_cChave))
				Aadd(_aMsg, "Cliente com c�digo "+_cChave+" n�o localizado !")
				Break
			Endif  
			//Verifica se o Cliente esta Bloqueado
			If SA1->A1_MSBLQL == "1" 
				Aadd(_aMsg, "Cliente "+_cChave+" Bloqueado !")
				Break
			Endif 			
		Endif 
	ElseIf 'ZZR_PRODUT' $ _xCampo   
		_xCpoVld 	:= _oModel:GetValue("ZZR_PRODUT")
		_cFabMod 	:= _oModel:GetValue("ZZR_FABMOD")
		_cChassi 	:= _oModel:GetValue("ZZR_CHASSI")
		_aMsg 		:= fBuscaPrd(_xCpoVld, _cFabMod, _cChassi , .T. /*_lMens*/)  //caso n�o localize ira imprimir a msg
		If Len(_aMsg) > 0 
			Break 
		Endif 
	ElseIf 'ZZR_USUSOL' $ _xCampo 
		_xCpoVld 	:= _oModel:GetValue("ZZR_USUSOL")
		_aUsuario	:= FWSFALLUSERS({_xCpoVld})
		If Len(_aUsuario)  == 0
			Aadd(_aMsg, "N�o localizado Usuario com Codigo "+_xCpoVld+" !")
			Break 
		Endif 
	ElseIf 'ZZR_TES' $ _xCampo .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_TES")
		SF4->(DbSetOrder(1))
		If !SF4->(MsSeek(FWxFilial("SF4")+_xCpoVld)) 
			Aadd(_aMsg, "N�o localizado TES "+_xCpoVld+" para a gera��o da Nota Fiscal de Remessa !")
			Break 
    	Endif
		/* Conforme Marcelo e Aline Fiscal Anapolis existem casos que n�o tem limites de dias 
		If !Empty(SF4->F4_TESDV) .And. 	SF4->F4_XPRZRET <= 0
			Aadd(_aMsg, "TES "+_xCpoVld+" possui TES de Devolu��o, mas n�o informado Prazo de Retorno na TES, Necess�rio informar !")
			Break
		Endif
		*/ 
 	ElseIf 'ZZR_MOTIVO' $ _xCampo 
		_xCpoVld 	:= _oModel:GetValue("ZZR_MOTIVO")
		If !Empty(_xCpoVld)
			_aRet := FWGetSX5( _cChaveMotivo, _xCpoVld )  
			If Len(_aRet) == 0   //Localizou no _aRet[3] consta os campos a descri��o � no aret[3,4]
				Aadd(_aMsg, "Motivo "+_xCpoVld+" para a gera��o da Nota Fiscal de Remessa !")
				Break 
			Endif
		Endif	 	
	ElseIf 'ZZR_OBS' $ _xCampo 
		_nPos	:= SuperGetMv("CAOA_NFR12", .F., 50)  //Tamanho minimo campo observa��o
		_xCpoVld 	:= AllTrim(_oModel:GetValue("ZZR_OBS"))
		If Len(_xCpoVld) < _nPos
			Aadd(_aMsg, "Observa��o n�o prenchida e ou n�o completa, deve possuir no minimo "+AllTrim(STR(_nPos))+" caracteres !")
			Break 
		Endif 
	ElseIf 'ZZR_CHASSI' $ _xCampo //.And. _nOpc <> 3
		_xCpoVld 	:= AllTrim(_oModel:GetValue("ZZR_CHASSI"))  
		//Avalizar Produto 
		_aMsg 		:= fBuscaPrd(/*_cProduto*/, /*_cFabMod*/, _xCpoVld , .T. /*_lMens*/)  //caso n�o localize ira imprimir a msg
		If Len(_aMsg) > 0 
			Break 
		Endif 
		//VERIFICAR SE O VE�CULO PODE SER LIBERADO PARA SAIDAS
		_aMsg 		:= FLiberaChassi(_xCpoVld, _nOpc)  //caso n�o localize ira imprimir a msg
		If Len(_aMsg) > 0 
			Break 
		Endif 
	ElseIf 'ZZR_OPER' $ _xCampo  .And. _nOpc <> 3 //Atualizar numero da TES
		_xCpoVld 	:= _oModel:GetValue("ZZR_OPER")
		//Validar Tipo de Opera��p
		If Empty( _xCpoVld ) 
			Aadd(_aMsg, "Tipo Opera��o � Obrigatorio !")
			Break 
		Endif 
		SX5->(DbSetOrder(1)) // X5_FILIAL + X5_TABELA + X5_CHAVE
    	If !SX5->(MsSeek(FWxFilial("SX5") + _cChaveOper + _xCpoVld))		//Tabela DJ � ref opera��o 
			Aadd(_aMsg, "Tipo de Operacao "+_xCpoVld+" nao localizado !")
			Break
		Endif 
		//Verificar se existe Motivo
		_cMotivo 	:= _oModel:GetValue("ZZR_MOTIVO")
		If Empty(_cMotivo)	
			Aadd(_aMsg, "Necesario preencher campo Motivo para analise da operacao "+_cMotivo+" !")
			Break
		Endif 
    	If !SX5->(MsSeek(FWxFilial("SX5") + _cChaveMotivo + _cMotivo))		//Tabela DJ � ref opera��o 
			Aadd(_aMsg, "Nao localizado Motivo com codigo "+_cMotivo+" !")
			Break
		Endif 
		//Verificar relacionamento Motixo X Tipo Opera��o
    	If !SX5->(MsSeek(FWxFilial("SX5") + _cTabela + _cMotivo))		//Tabela DJ � ref opera��o 
			Aadd(_aMsg, "Nao localizado relacionamento do Tipo de Operacao para o Motivo"+_cMotivo+" !")
			Break
		Endif 
		//Colocado em While pois pode existir mais de um motivo cadastrado 
		_lAchou := .F.
		While SX5->(!Eof()) .And. AllTrim(SX5->X5_TABELA) == _cTabela .And. AllTrim(SX5->X5_CHAVE) == _cMotivo
			If AllTrim(_xCpoVld) $ AllTrim(SX5->X5_DESCRI)
				_lAchou := .T. 
				Exit 
			Endif 	
			SX5->(dbSkip())
		EndDo	
		If !_lAchou 	
			Aadd(_aMsg, "Tipo de Operacao "+_xCpoVld+" n�o relacionada a ao Motivo "+_cMotivo+" !")
			Break
		Endif 
	ElseIf 'ZZR_FABMOD' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_FABMOD")
		If Empty( _xCpoVld ) 
			Aadd(_aMsg, "Data Fabricacao/ Modelo Obrigatorio preenchimento !")
			Break 
		Endif 
	//Inicialmente ser� vaidado somente na libera��o pois conforme pasado pode n�o ter valor para determinados envios,  somente n�o deixar montar nota sem valor	
	ElseIf 'ZZR_VALOR' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_VALOR")
		If _xCpoVld <= 0 
			Aadd(_aMsg, "Valor Veiculo n�o esta correto !")
			Break 
		Endif 
	ElseIf 'ZZR_CONDPG' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_CONDPG")		
		If Empty( _xCpoVld ) 
			Aadd(_aMsg, "Condicao de pagamento obrigatorio o preenchimento !")
			Break 
		Endif 
		//Vaida��o entre a Condi��o de Pagamento e TES 
		_cRet := FVerCondPg(_oModel)
		If !Empty(_cRet)
			Aadd(_aMsg, _cRet)
			Break
		Endif 
	ElseIf 'ZZR_TPFRET' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_TPFRET")
		If Empty( _xCpoVld ) 
			Aadd(_aMsg, "Tipo de Transporte n�o informado !")
			Break 
		Endif 
		_cRet 	:= _oModel:GetValue("ZZR_TRANSP")
		If !Empty(_cRet) .And. _xCpoVld $ " S"  
			Aadd(_aMsg, "O Tipo de Frete n�o permite incluir Transportador !")
			Break
		Endif 
	ElseIf 'ZZR_TRANSP' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_TRANSP")
		_cRet		:= _oModel:GetValue("ZZR_TPFRET")
		//Validar informa��o do Tipo de Frete com Transpordados
		If !_cRet $ " S" .And. Empty(_xCpoVld)
			Aadd(_aMsg, "Obrigat�rio informa��o do Cod. Transportador !")
			Break
		ElseIf _cRet $ " S" .And. !Empty(_xCpoVld)
			Aadd(_aMsg, "O Tipo de Frete n�o permite incluir Transportador !")
			Break
		Endif 
		If !Empty( _xCpoVld ) 
			SA4->(DbSetOrder(01))  //A4_FILIAL+A4_COD
			If !SA4->(MsSeek(FwxFilial("SA4")+_xCpoVld))
				Aadd(_aMsg, "Transportador com codigo "+_xCpoVld+" n�o cadastrada !")
				Break 
			Endif 
		Endif	
	ElseIf 'ZZR_DTRCLI' $ _xCampo  
		_xCpoVld 	:= _oModel:GetValue("ZZR_DTRCLI")
		If !Empty( _xCpoVld ) .And. _xCpoVld < Date()
			Aadd(_aMsg, "Data Retorno do Cliente "+DtoC(_xCpoVld)+" n�o pode ser menor que a dataAtual !")
			Break 
		Endif	
	ElseIf 'ZZR_CC' $ _xCampo  
		_xCpoVld 	:= _oModel:GetValue("ZZR_CC")
		//Verifica se existe grupo de aprova��o para este centro de custo
		If !Empty( _xCpoVld ) .And. !ZFPesqCCSCR(_xCpoVld, @_aMsg)
			Break 
		Endif	
	Endif
	_lRet := .T. 

End  Sequence 
If Len(_aMsg) > 0
	For _nPos := 1 To Len(_aMsg)
		_cMens := AllTrim(_aMsg[_nPos])
		FWAlertWarning(_cMens, "ATENCAO")  //deixar help padr�o
	//oModel:SetErrorMessage("","","","","HELP",_aMsg[_nPos],/*"Selecione outro codigo"*/)
	//	Help(NIL ,NIL, 'Help',NIL, 'Para o Vendedor e Tabela de Comiss�o digitado ja existe tabela de Comiss�o cadastrada.', 1, 0 , NIL, NIL, NIL, NIL, NIL, {"Efetuae o processo de Altera��o."} )
	Next
	//Gravar msgem na Trilha Solicita��o	
	U_ZFT31ZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMens)

Endif	
Return _lRet

/*/{Protheus.doc} fValidOK
Fun��o chamada no clique do bot�o Ok do Modelo de Dados (p�s-valida��o)
@type function
@author 	DAC- Denilso
@since 		04/07/2025
@version 	1.0
@obs 		pode n�o confirmar o faturamento mas gravara as altera��es para no futuro alterar
/*/
Static Function FValidOK(_nOpc)
Local _oModel  		:= FWModelActive()									As OBJECT
Local _oModelZZR   	:= _oModel:getmodel('ZZR_MASTER')					As OBJECT
Local _lRet        	:= .F.												As LOGICAL 
Local _nPos 															As NUMERIC

Local _aValid 		:= {}												As ARRAY

Default _nOpc       := _oModel:GetOperation()							

Begin Sequence 
	Aadd(_aValid, "ZZR_CODCLI")
	Aadd(_aValid, "ZZR_PRODUT")
	Aadd(_aValid, "ZZR_USUSOL")
	Aadd(_aValid, "ZZR_MOTIVO")
	Aadd(_aValid, "ZZR_OBS")
	Aadd(_aValid, "ZZR_TES")
	Aadd(_aValid, "ZZR_OPER")
	Aadd(_aValid, "ZZR_FABMOD")
	Aadd(_aValid, "ZZR_CONDPG")
	Aadd(_aValid, "ZZR_TPFRET")
	Aadd(_aValid, "ZZR_TRANSP")
	Aadd(_aValid, "ZZR_VALOR")
	Aadd(_aValid, "ZZR_DTRCLI")
	Aadd(_aValid, "ZZR_CHASSI")
	Aadd(_aValid, "ZZR_CC")

	//Validar se os campos est�o preenchido pois devido a uma estratagia de inclus�o e altera��o nem todos os campos s�o obrigatorios		
	For _nPos := 1 To Len(_aValid)
		If !FValidPre( _oModelZZR, _aValid[_nPos], _nOpc )
			Break
		Endif 
	Next _nPos
	_lRet       	:= .T.										
End Sequence 
Return _lRet


/*/{Protheus.doc} fValidCommit
Fun��o chamada ap�s validar o ok da rotina para os dados serem salvos
@type function
@author 	DAC- Denilso
@since 		04/05/2025
@version 	1.0
/*/
Static Function FValidCommit()
Local _oModel 		:= FWModelActive() 											As OBJECT
Local _nOpc        	:= _oModel:GetOperation()									AS NUMERIC
Local _lRet      	:= .T.														As LOGICAL
//Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))				As CHARACTER
//Local _cGrupoApv   	:= AllTrim(SuperGetMv("CAOA_NFR10", .F., "000010"))			As CHARACTER
Local _cMsg																		As CHARACTER

//Local _cObsNf																	As CHARACTER	
//Local _cObs																		As CHARACTER	

//Local _oSay																		As OBJECT
//Local _lNovo 		:= .F.    													As LOGICAL

Begin Transaction 
	/*
	//Ajustar observa��o da NF para n�o conter acentos 
	_cObsNf := AllTrim(_oModel:GetValue("ZZR_OBSNFS")) 
	If !Empty(_cObsNf)
		_cObsNf := Upper(FwNoAccent( _cObsNf ))
	Endif 
	_cObs := AllTrim(_oModel:GetValue("ZZR_OBS")) 
	If !Empty(_cObsNf)
		_cObs := Upper(FwNoAccent( _cObs ))
	Endif 

	_oModel:SetValue("ZZR_OBSNFS"	, _cObsNf) 
	_oModel:SetValue("ZZR_OBS"		, _cObs) 
	*/
	If FwFormCommit(_oModel)	
		/* exemplo para grava��o de outros dados
		If _oModel:GetOperation() == MODEL_OPERATION_INSERT
			_lNovo := .T.  //Caso fosse para gravar tabelas paralelas
		Endif 
    	If !RecLock('ZZR', _lNovo)
			_lRet := .F.		
		Else  	
			ZZR->(MsUnlock())	
		Endif 	
		*/
	Else
		_lRet := .F.		
	Endif
	If !_lRet
		DisarmTransaction()
		_cMsg	:= "Problema na gravacao do pedido !"
		Help( ,,"ATENCAO", , _cMsg,1,0)
	Endif 
	ZZR->(MsUnlock())	
	If !_lRet	
		//Gravar msgem na Trilha Solicita��o	
		U_ZFT31ZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMsg)
	Endif
End Transaction

If _lret .And. _nOpc == MODEL_OPERATION_INSERT
	/* passado para ZFATF#!A
	If !U_ZGENSCR(ZZR->ZZR_NUM, _cTpdocPar, _cGrupoApv, ZZR->ZZR_OBS)
		_cMsg 	:= "N�o gerou processo de Aprovacao !"
		Help( ,,"ATENCAO", , _cMsg,1,0)
		//Gravar msgem na Trilha Solicita��o	
		U_ZFT31ZZR(Tipo, Pedido, Nota, Serie, Chassi, Status, _cMsg)
	Endif
	*/
	If 	Reclock("ZZR",.F.)
		ZZR->ZZR_STATUS := "2"
		ZZR->(MsUnlock())
		U_ZFT31ESol( ZZR->(RecNo()), "S" /*Status*/)  //Enviar Email para o Solicitante 
	Endif

//Quando for altera��o podera ser gerada a Nota Fiscal ou n�o
ElseIf _lret .And.  _nOpc == MODEL_OPERATION_UPDATE
	//fun��o para gerar faturamento quando da altera��o
	If ZZR->(FieldPos("ZZR_USUALT")) > 0
		If 	Reclock("ZZR",.F.)
			ZZR->ZZR_USUALT	:= RetCodUsr()
			ZZR->ZZR_DTALT 	:= Date()
			ZZR->ZZR_HSALT	:= SubsTr(Time(),1,5)
			ZZR->(MsUnlock())	
		Endif 
	Endif 	

Endif

Return _lRet


//-------------------------------------------------------------------
/*/{Protheus.doc} ZFGatilho
Gatilho para preenchimento descri��o Familia
@type function
@author 	DAC- Denilso
@since 		04/07/2025
@version 	1.0
/*/
//-------------------------------------------------------------------
Static function ZFGatilho(_oModel, _xCampo)
Local _cCodCli		:= ""														As CHARACTER
Local _cLojCli  	:= ""														As CHARACTER
Local _cEstCli		:= ""														As CHARACTER
Local _cCodProd		:= ""														As CHARACTER
Local _cRet 		:= ""														As CHARACTER	
Local _cOper 																	As CHARACTER
Local _cUsuSol 																	As CHARACTER
Local _cTES																		As CHARACTER
Local _cFabMod																	As CHARACTER
Local _cChaveMotivo	:= AllTrim(SuperGetMv('CAOA_NFR11',.F.,"SR"))	        As CHARACTER

Local _cChassi																	As CHARACTER	
Local _nOpc       	:= _oModel:GetOperation()									As NUMERIC
Local _nDiasEntrega	:= 0														As NUMERIC
Local _nQuant		:= 0														As NUMERIC
//Local _nPosCpo																	As NUMERIC

Local _aRet 		:= {} 														As ARRAY
Local _aUsuario																	As ARRAY

	If Empty(_xCampo)
		Break 
	ElseIf 'ZZR_LOJCLI' $ _xCampo
		_cCodCli 	:= _oModel:GetValue("ZZR_CODCLI")
		_cLojCli 	:= AllTrim(_oModel:GetValue("ZZR_LOJCLI"))
		_aRet 		:= GetAdvFVal('SA1',{'A1_NOME','A1_MUN','A1_EST'},FwxFilial("SA1")+_cCodCli+_cLojCli,1)  //,{'','',}
		_oModel:SetValue("ZZR_NOMCLI"	, AllTrim(_aRet[1]))
		_oModel:SetValue("ZZR_CIDCLI"	, AllTrim(_aRet[2]))
		_oModel:SetValue("ZZR_ESTCLI"	, AllTrim(_aRet[3]))

		If _nOpc == 3
			_oModel:SetValue("ZZR_USUINC"	, RetCodUsr() )
			_oModel:SetValue("ZZR_HRINC"	, SubsTr(Time(),1,5) )
			_oModel:SetValue("ZZR_NOMINC"	, SubsTr(USRRETNAME(RetCodUsr()),1,TamSX3("ZZR_NOMINC")[1]) )
		Endif 
		//Achar a quantidade de dias para devolu��o
		_cEstCli 		:= _aRet[3]
		//no caso de ja estar informado o Usu�rio
		_cUsuSol 	:= _oModel:GetValue("ZZR_USUSOL")
		If !Empty(_cUsuSol)
			_aUsuario	:= FWSFALLUSERS({_cUsuSol})
			_oModel:SetValue("ZZR_NOMSOL",SubsTr(_aUsuario[1,4],1,TamSX3("ZZR_NOMSOL")[1]) )  //Nome do Usuario
		Endif 
		//Endif
		_cRet 		:= _oModel:GetValue("ZZR_NOMCLI") 
	ElseIf 'ZZR_USUSOL' $ _xCampo
		_cUsuSol 	:= _oModel:GetValue("ZZR_USUSOL")
		_aUsuario	:= FWSFALLUSERS({_cUsuSol})
		_oModel:SetValue("ZZR_NOMSOL",SubsTr(_aUsuario[1,4],1,TamSX3("ZZR_NOMSOL")[1]) )  //Nome do Usuario
		_cRet 	:= _oModel:GetValue("ZZR_NOMSOL")
	//ElseIf 'ZZR_PRODUT' $ _xCampo .Or.  'ZZR_FABMOD' $ _xCampo .Or.  'ZZR_CHASSI' $ _xCampo
	ElseIf 'ZZR_CHASSI' $ _xCampo
		_cCodProd 	:= _oModel:GetValue("ZZR_PRODUT")
		_nQuant		:= _oModel:GetValue("ZZR_QUANT")
		_cFabMod 	:= _oModel:GetValue("ZZR_FABMOD")
		_cChassi	:= _oModel:GetValue("ZZR_CHASSI") 
		IF !Empty(_cChassi)  
			_aRet 		:= fBuscaPrd(_cCodProd, _cFabMod, _cChassi)
			If Len(_aRet) > 0  			
				_nQuant		:= If(_nQuant == 0, 1, _nQuant)  //Caso n�o esteja preenchida quantidade deixar como default 1
				//_oModel:SetValue("ZZR_PRODUT"	, AllTrim(_aRet[1]))
				_oModel:SetValue("ZZR_PRODUT"	, _aRet[1])
				_oModel:SetValue("ZZR_DESPRD"	, SubsTr(_aRet[2],1,TamSX3("ZZR_DESPRD")[1]))
				_oModel:SetValue("ZZR_VALOR"	, _aRet[3] )
				_oModel:SetValue("ZZR_QUANT"	, _nQuant )
				_oModel:SetValue("ZZR_TOTAL"	, Round(_nQuant * _aRet[3],2) )
				_oModel:SetValue("ZZR_PESO"		, _aRet[5] )
				_oModel:SetValue("ZZR_LOCAL"	, _aRet[6] )
				_oModel:SetValue("ZZR_FABMOD"	, _aRet[7] )  
			Endif
		Endif
		_cRet 	:= _oModel:GetValue("ZZR_CHASSI")
	ElseIf 'ZZR_MOTIVO' $ _xCampo 
		_cMotivo	:= _oModel:GetValue("ZZR_MOTIVO")
		_aRet := FWGetSX5( _cChaveMotivo, _cMotivo )  
		If Len(_aRet) > 0   //Localizou no _aRet[3] consta os campos a descri��o � no aret[3,4]
			_oModel:SetValue("ZZR_DESMOT",SubsTr(_aRet[1,4],1,TamSX3("ZZR_DESMOT")[1]) )  //Nome do Usuario
		Else 
			_oModel:SetValue("ZZR_DESMOT",Space(TamSX3("ZZR_DESMOT")[1]) )
		Endif
		_cRet := _oModel:GetValue("ZZR_DESMOT")
	ElseIf 'ZZR_TES' $ _xCampo  //Atualizar numero da TES
		_cTES 	:= _oModel:GetValue("ZZR_TES")
		SF4->(DbSetOrder(1)) 	//F4_FILIAL+F4_CODIGO
		If SF4->(MsSeek(FWxFilial("SF4"+_cTES))) 
			_nDiasEntrega := SF4->F4_XPRZRET
			_oModel:SetValue("ZZR_LIMRET"	, _nDiasEntrega )
			_oModel:SetValue("ZZR_DTRFIS"	, Date()+_nDiasEntrega )
		Else 
			_nDiasEntrega := 0 
			_oModel:SetValue("ZZR_LIMRET"	, _nDiasEntrega )
			_oModel:SetValue("ZZR_DTRFIS"	, CtoD(Space(08)) )
		Endif 	
		_cRet := _oModel:SetValue("ZZR_CF"	, SF4->F4_CF )
	ElseIf 'ZZR_OPER' $ _xCampo  //Atualizar numero da OPERA��O E tes TES
		_cCodProd 	:= _oModel:GetValue("ZZR_PRODUT")
		_cCodCli 	:= _oModel:GetValue("ZZR_CODCLI")
		_cLojCli 	:= AllTrim(_oModel:GetValue("ZZR_LOJCLI"))
		_cOper 		:= AllTrim(_oModel:GetValue("ZZR_OPER"))
		If !Empty(_cCodProd) .And. !Empty(_cCodCli) .And. !Empty(_cLojCli) .And. !Empty(_cOper)
        	_cTES 	:= MaTesInt(2,_cOper,_cCodCli,_cLojCli,"C",_cCodProd,)
			If !Empty(_cTES)
				SF4->(DbSetOrder(1))
				If SF4->(MsSeek(FWxFilial("SF4")+_cTES)) 
					_nDiasEntrega := SF4->F4_XPRZRET
					_oModel:SetValue("ZZR_TES"		, _cTES )
					_oModel:SetValue("ZZR_CF"		, SF4->F4_CF )
					_oModel:SetValue("ZZR_LIMRET"	, _nDiasEntrega )
					_oModel:SetValue("ZZR_DTRFIS"	, Date()+_nDiasEntrega )
    			Endif
			Else 
				_nDiasEntrega	:= 0
				_oModel:SetValue("ZZR_TES"		, Space(TamSX3("ZZR_TES")[1]) )
				_oModel:SetValue("ZZR_CF"		, Space(TamSX3("F4_CF")[1]) )  
				_oModel:SetValue("ZZR_LIMRET"	, _nDiasEntrega )
				_oModel:SetValue("ZZR_DTRFIS"	, CtoD(Space(08)) )
			Endif 
			_cRet := _cTES
		Endif 
	ElseIf 'ZZR_CC' $ _xCampo
		_cRet 		:= _oModel:GetValue("ZZR_CC")
		If !Empty(_cRet)
			_oModel:SetValue("ZZR_DESCCC"		, POSICIONE('CTT',1,FWXFILIAL('CTT') + _cRet, 'CTT_DESC01') )  
		Else 
			_oModel:SetValue("ZZR_DESCCC"		, Space(TamSX3("ZZR_DESCCC")[1]) )  
		Endif 		
		_cRet := _oModel:GetValue("ZZR_DESCCC")
	Endif 	
Return _cRet

/*/{Protheus.doc} ZFATF031NFR
Fun��o responsavel monstrar al�ada
@type function
@author 	DAC- Denilso
@since 		08/07/2025
@version 	1.0
/*/
Function U_ZFT031VA()
	Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As CHARACTER
	DbSelectArea("ZZR")
	U_ZGENALCA("ZZR", ZZR->(Recno()), 2 /*nOpcx*/, _cTpdocPar,  .F. /*lStatus*/, /*lResid*/, /*aRotina*/)
Return Nil

////////////////////////////////////////////////////////////////////////////////////////////////////////////

/*/{Protheus.doc} ZFATF031NFR
Fun��o responsavel por criar Solicita��o de Remessa
@type function
@author 	DAC- Denilso
@since 		08/07/2025
@version 	1.0
/*/
Function U_ZFT031SR()
Local aButtons 														As ARRAY
 	aButtons := {{.F.,Nil},{.F.,Nil},{.F.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,"Salvar"},{.T.,"Cancelar"},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil}}
	FWExecView('Inclusao Solicitacao de Remessa Veiculo','ZFATF031_MVC', MODEL_OPERATION_INSERT, , { || .T. }, , ,aButtons )
Return Nil


/*/{Protheus.doc} ZFATF031NFR
Fun��o responsavel por criar NFS de Remessa
@type function
@author 	DAC- Denilso
@since 		08/07/2025
@version 	1.0
/*/
Function U_ZFT031NR(_oView)
Local _oSay 													As OBJECT
Local _oModel 	:= ModelDef()									As OBJECT		
Local _cMsg														As CHARACTER
Local _nOpc 	:= _oModel:GetOperation()						As NUMERIC
Local _nPos														As NUMERIC
Local _aMsg		:= {}											As ARRAY
Local _lRet 	:= .T.											As LOGICAL

//carrega o browse prodfornec com os dados do xml
Local _oModelZZR   	

Begin Sequence 
    //Validar se Usuario pode executar programa 
    _lRet := U_ZGENUSER( RetCodUsr() ,"ZFATF031NS" ,.T.) 
	If !_lRet 
		Aadd(_aMsg, "Usuario "+RetCodUsr()+" n�o possui permiss�o para a gera��o da Nota Fiscal de Remessa ZFATF031NS !")
		Break
	Endif
	//Verificando  dados
	If ZZR->ZZR_STATUS <> '3'
		Aadd(_aMsg,"Registro n�o esta na etapa de APROVADA, para a gera��o da Nota Fiscal de Remessa")
		Break 
	Endif 	

	//Valida campos
	_oModel:Activate()
	_oModelZZR   	:= _oModel:getmodel('ZZR_MASTER')
	If !FValidOK(_nOpc)
		_lRet := .F.    //N�o precisa gravar msg a mesma ja � emitida e gracada na gun��o FvalidK 
	Endif 
	If !U_ZFValidSCR(ZZR->ZZR_NUM, @_aMsg)
		_lRet := .F.    //N�o precisa gravar msg a mesma ja � emitida e gracada na gun��o FvalidK 
	Endif 

	//Desativa o modelo de dados
	_oModel:DeActivate()
	If !_lRet 
		Break 
	Endif 	
	//Salva Campos 
	//If !FValidCommit()
	//	Return .F. 
	//Endif
	If !FWAlertYesNo( "Confirma a gera��o da Nota Fiscal de Remessa", 'ZFATF031_MVC' )
		Break 
	Endif 		
	//incia o processo
	FwMsgRun(,{ |_oSay| ZFNFSRem( @_oSay) }, "Selecionando dados", "Aguarde...")  
End Sequence 
_cMsg := ""
If Len(_aMsg) > 0
	For _nPos := 1 To Len(_aMsg)
		_cMsg += _aMsg[_nPos]+CRLF
	Next 	
Endif 
If !Empty(_cMsg)
	//Atualizar ZZR Solicita��o
	U_ZFT31ZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMsg)
	FWAlertWarning(_cMsg,"ATENCAO")
Endif

Return Nil

/*/{Protheus.doc} ZFNFSRem
Fun��o responsavel por gerar NFS Remessa
@type function
@author 	DAC- Denilso
@since 		08/07/2025
@version 	1.0
/*/
Static Function ZFNFSRem( _oSay )
Local _cSerieNF 	:= SuperGetMv('CAOA_NFR03',.F.,"5  ")					As CHARACTER
Local _cNumPed		:= ""													As CHARACTER
Local _cMsg 		:= ""													As CHARACTER
Local _cNota		:= ""													As CHARACTER
Local _cStatus 		:= ""													As CHARACTER
Local _cSerMotor 	:= ""													As CHARACTER
Local _cNumMotor	:= ""													As CHARACTER
Local _cEspecie		:= ""													As CHARACTER
Local _cEstadoVei	:= ""													As CHARACTER
Local _cRenaVan		:= ""													As CHARACTER
Local _cVin			:= ""													As CHARACTER

Local _aMsg			:= {}													As ARRAY

Local _nTotalPV		:= 0													As NUMERIC
Local _nPos																	As NUMERIC
Local _lRet																	As LOGICAL

//Local _dDataIni		:= Date()												As DATE
//Local _cHsIni		:= SubsTr(Time(),1,5)									As CHARACTER

Begin Sequence 
	//Verificar se possui dados para gravar CD9
	If !U_Z31FGCD9( .F.	, "S"	, ZZR->ZZR_CHASSI, ZZR->ZZR_PRODUT )
		_lRet := .F. 
		Break 
	Endif 
	Begin Transaction 	
		//Gerar Pedido 
		_lRet := ZFCriaPV( @_cNumPed, @_nTotalPV, @_cEstadoVei, @_aMsg, @_oSay )
		//Gerar nota
		If _lRet 
			_lRet := ZFCriaNFS( _cNumPed, _nTotalPV, _cSerieNF, @_cNota, @_cEspecie, @_aMsg, @_oSay)
		Endif 
		If _lRet 
			//Atualizar VV1  gravado neste retorno para depois gravar informa��esdem SZ1 por exemplo
			_lRet := FAtuNFSVV1("S"	, _cNota, _cSerieNF,  ZZR->ZZR_CHASSI, @_cSerMotor, @_cNumMotor ;
									, @_cRenaVan, @_cVin, @_aMsg, @_oSay)	// Verifica se ja houve entrada do Ve�culo, Verificando Ativo Imobilizado
		Endif 
		If !_lRet
			DisarmTransaction()
		Endif 
	End Transaction
	_cStatus := If(_lRet,"4","")
	If _lRet  //somente se passou pela atualiza��o
		//Gravar dados Acessorios para nota fiscal	
		U_Z31FGCD9( .T.	, "S"	    , ZZR->ZZR_CHASSI, ZZR->ZZR_PRODUT, _cEspecie, _cNota, _cSerieNF ;
					,ZZR->ZZR_CODCLI, ZZR->ZZR_LOJCLI, StrZero(01,TamSX3("D2_ITEM")[1]), ZZR->ZZR_FABMOD, _cEstadoVei ; 
					, _cSerMotor, _cNumMotor, _cRenavan, _cVin, @_aMsg, @_oSay )
	Endif 
End Sequence
_cMsg := ""
If Len(_aMsg) > 0
	For _nPos := 1 To Len(_aMsg)
		_cMsg += _aMsg[_nPos]+CRLF
	Next 	
Endif 
//Atualizar ZZR Solicita��o
U_ZFT31ZZR("S", _cNumPed, _cNota, _cSerieNF, ZZR->ZZR_CHASSI, _cStatus, _cMsg)
If !Empty(_cMsg)
	FWAlertWarning(_cMsg,"ATENCAO")
Endif	
Return _lRet


//Cria��o de Pedido de venda 
Static Function ZFCriaPV( _cNumPed, _nTotalPV, _cEstadoVei, _aMsg, _oSay ) 
Local _cCodTransp	:= "" 													As CHARACTER	//criar campo codigo transportador 			
Local _cNatureza 	:= ""													As CHARACTER						
Local _cEspecie 	:= SuperGetMv('CAOA_NFR06 ',.F.,"VEICULO")				As CHARACTER
Local _cItem																As CHARACTER
Local _cItemcta 															As CHARACTER
Local _cConta  																As CHARACTER			
Local _cCLVL    															As CHARACTER
Local _cMsg 															   	As CHARACTER
Local _cFabMod																As CHARACTER

Local _aError																As ARRAY	
Local _aCabSC5		:= {}													As ARRAY
Local _aLinha		:= {}													As ARRAY

Local _nMoeda		:= 1													As NUMERIC
Local _nOpc			:= 3													As NUMERIC 		//inclus�o									
Local _nTam 																As NUMERIC
Local _nPos																	As NUMERIC
Local _lRet 		:= .F. 													As LOGICAL
Local _cTipoCL      := ""

Begin Sequence 
	_oSay:SetText("Aguarde Gerando Pedidos ... Hora: "+Time() )
	ProcessMessage()

	VV1->(DbSetOrder(2))
	If !VV1->(MsSeek(FwxFilial("VV1")+ZZR->ZZR_CHASSI))
		Aadd(_aMsg, "Chassi n�o "+ZZR->ZZR_CHASSI+" n�o localizado na tabela de Veiculos !")
		Break 
	Endif
	If !Empty(ZZR->ZZR_TRANSP)
		_cCodTransp := ZZR->ZZR_TRANSP
	Endif 

	VE1->(DbSetOrder(1))
	VV2->(DbSetOrder(1))
	VVX->(DbSetOrder(1))  //VVX_FILIAL+VVX_CODMAR+VVX_SEGMOD
	SA1->(DbSetOrder(1))
	SB1->(DbSetOrder(1))
	SA1->(MsSeek(FwXFilial("SA1")+ZZR->ZZR_CODCLI+ZZR->ZZR_LOJCLI))

	if Empty(_cNatureza)
		If !Empty(GetNewPar("MV_NATVEIS",""))
				_cNatureza := Left(GetNewPar("MV_NATVEIS","")+space(20),TamSX3("C5_NATUREZ")[1])
		Elseif !Empty(SA1->A1_NATUREZ)
			_cNatureza := SA1->A1_NATUREZ
		Else 
			_cNatureza := SC5->(CriaVar("C5_NATUREZ"))
		Endif
	Endif
If 	Empty(ZZR->ZZR_TIPOCL) 
		_cTipoCL := SA1->A1_TIPO
	Else
		_cTipoCL := ZZR->ZZR_TIPOCL
	Endif
	_cNumPed 	:= "" //GetSxeNum("SC5","C5_NUM")
	_nTotalPV	:= 0
	_aCabSC5 	:= {}		
	Aadd( _aCabSC5, { "C5_FILIAL"	, FWxFilial("SC5")							, Nil } )         
	Aadd( _aCabSC5, { "C5_TIPO"		, "N"										, Nil } )         

	Aadd( _aCabSC5, { "C5_CLIENTE"	, SA1->A1_COD								, Nil } )         
	Aadd( _aCabSC5, { "C5_LOJACLI"	, SA1->A1_LOJA								, Nil } )         
	Aadd( _aCabSC5, { "C5_CLIENT"	, SA1->A1_COD								, Nil } )         
	Aadd( _aCabSC5, { "C5_LOJAENT"	, SA1->A1_LOJA								, Nil } )         
	Aadd( _aCabSC5, { "C5_TIPOCLI"	, _cTipoCL    								, Nil } )         
	Aadd( _aCabSC5, { "C5_EMISSAO"	, Date()									, Nil } )          
	Aadd( _aCabSC5, { "C5_CONDPAG"	, ZZR->ZZR_CONDPG    						, Nil } )          
	Aadd( _aCabSC5, { "C5_NATUREZ"	, _cNatureza   								, Nil } )         
	Aadd( _aCabSC5, { "C5_TIPLIB"	, "1"   									, Nil } )         
	Aadd( _aCabSC5, { "C5_MOEDA"	, _nMoeda									, Nil } )         
	Aadd( _aCabSC5, { "C5_TPFRETE"	, ZZR->ZZR_TPFRET   						, Nil } )         
	Aadd( _aCabSC5, { "C5_TRANSP" 	, _cCodTransp   							, Nil } )    
	Aadd( _aCabSC5, { "C5_VOLUME1" 	, ZZR->ZZR_QUANT   							, Nil } )    
	Aadd( _aCabSC5, { "C5_ESPECI1" 	, _cEspecie   								, Nil } )    
	Aadd( _aCabSC5, { "C5_OBS" 		, ZZR->ZZR_OBS   							, Nil } )       
	Aadd( _aCabSC5, { "C5_XTIPVEN" 	, "01"   									, Nil } )       
	Aadd( _aCabSC5, { "C5_XMENSER" 	, ZZR->ZZR_OBSNFS  							, Nil } )    


	//processar os itens
	_cItem		:= CriaVar("C6_ITEM")
	_nTam 		:= 1
	_aItens		:= {}

	For _nPos := 1 To _nTam
		SB1->(MsSeek(FwXFilial("SB1")+ZZR->ZZR_PRODUT))
		VE1->(MsSeek(FwxFilial("VE1")+VV1->VV1_CODMAR))
		VV2->(MsSeek(FwxFilial("Vv2")+VV1->VV1_CODMAR+VV1->VV1_MODVEI+VV1->VV1_SEGMOD))
		VVX->(MsSeek(FwxFilial("VVX")+VV1->VV1_CODMAR+VV1->VV1_SEGMOD))

		_aLinha		:= {}
		_cContaCt 	:= SB1->B1_CC     
		_cItem 		:= Soma1(_cItem)
		_cItemcta 	:= AllTrim(SB1->B1_ITEMCC)	
		_cConta  	:= AllTrim(SB1->B1_CONTA)
		_cCLVL    	:= AllTrim(SB1->B1_CLVL)
		_cFabMod	:= ZZR->ZZR_FABMOD
		_nTotalPV	+= ZZR->ZZR_VALOR

		Aadd( _aLinha, { "C6_ITEM"		, _cItem							, Nil } )   
		Aadd( _aLinha, { "C6_PRODUTO"	, ZZR->ZZR_PRODUT					, Nil } )   
		Aadd( _aLinha, { "C6_UM"		, SB1->B1_UM						, Nil } )   
		Aadd( _aLinha, { "C6_QTDVEN"	, ZZR->ZZR_QUANT					, Nil } )   
		Aadd( _aLinha, { "C6_PRCVEN"	, ZZR->ZZR_VALOR					, Nil } )   
		Aadd( _aLinha, { "C6_VALOR"		, ZZR->ZZR_VALOR					, Nil } )   
		Aadd( _aLinha, { "C6_PRUNIT"	, ZZR->ZZR_VALOR					, Nil } )   
		Aadd( _aLinha, { "C6_OPER"		, ZZR->ZZR_OPER						, Nil } )   
		Aadd( _aLinha, { "C6_TES"		, ZZR->ZZR_TES						, Nil } )   
		Aadd( _aLinha, { "C6_CHASSI"	, ZZR->ZZR_CHASSI					, Nil })  
		Aadd( _aLinha, { "C6_NUMSERI"	, ZZR->ZZR_CHASSI					, Nil })   
		Aadd( _aLinha, { "C6_LOCAL"		, ZZR->ZZR_LOCAL					, Nil })   
		Aadd( _aLinha, { "C6_CC"		, _cContaCt							, Nil } )   
		Aadd( _aLinha, { "C6_ITEMCTA"	, _cItemcta							, Nil } )   
		Aadd( _aLinha, { "C6_CONTA"		, _cConta							, Nil } )   
		Aadd( _aLinha, { "C6_CLVL"		, _cCLVL							, Nil } )   

		//Aadd( _aLinha, { "C6_LOCALIZ"	, SC6->(CriaVar("C6_LOCALIZ"))		, Nil })   
		//Aadd( _aLinha, { "C6_LOTECTL"	, SC6->(CriaVar("C6_LOTECTL"))		, Nil })   
		//Aadd( _aLinha, { "C6_DTVALID"	, SC6->(CriaVar("C6_DTVALID"))		, Nil })   
		If SC6->(FieldPos("C6_XFABMOD")) > 0	
			Aadd( _aLinha, { "C6_XFABMOD"	, ZZR->ZZR_FABMOD				, Nil } )   
		Endif 
    	If SC6->(FieldPos("C6_XDESMAR")) > 0
			Aadd( _aLinha, { "C6_XDESMAR"	, VE1->VE1_DESMAR				, Nil } )   
		Endif    
    	If SC6->(FieldPos("C6_XCORINT")) > 0
			Aadd( _aLinha, { "C6_XCORINT"	, VV2->VV2_CORINT				, Nil } )   
    	Endif    
    	If SC6->(FieldPos("C6_XCOREXT")) > 0
			Aadd( _aLinha, { "C6_XCOREXT"	, VV2->VV2_COREXT				, Nil } )   
    	Endif    
    	If SC6->(FieldPos("C6_XMODVEI")) > 0
			Aadd( _aLinha, { "C6_XMODVEI"	, VV1->VV1_MODVEI				, Nil } )   
    	Endif    
    	If SC6->(FieldPos("VV2_DESMOD")) > 0
			Aadd( _aLinha, { "C6_XDESMOD"	, VV2->VV2_DESMOD				, Nil } )   
    	Endif    
    	If SC6->(FieldPos("C6_XSEGMOD")) > 0
			Aadd( _aLinha, { "C6_XSEGMOD"	, VV2->VV2_SEGMOD				, Nil } )   
    	Endif    
    	If SC6->(FieldPos("C6_XDESSEG")) > 0
			Aadd( _aLinha, { "C6_XDESSEG"	, VVX->VVX_DESSEG				, Nil } )   
    	Endif   
		/* Ajustar tamano no SX3 esta 13,5 
    	If SC6->(FieldPos("C6_XPRCTAB")) > 0
			Aadd( _aLinha, { "C6_XPRCTAB"	, ZZR->ZZR_VALOR				, Nil } )   
    	EndIf            
    	If SC6->(FieldPos("C6_XVLRPRD")) > 0
			Aadd( _aLinha, { "C6_XVLRPRD"	, ZZR->ZZR_VALOR				, Nil } )   
    	Endif           
    	If SC6->(FieldPos("C6_XVLRMVT")) > 0
			Aadd( _aLinha, { "C6_XVLRMVT"	, ZZR->ZZR_VALOR				, Nil } )   
    	Endif     
		*/	
    	Aadd( _aItens , _aLinha )
	Next _nPos 

	If Len(_aCabSC5) == 0 .Or. Len(_aItens) == 0 
		Aadd(_cMsg,"Nao foi possivel carregar parametros dos campos para o Pedido !")
		Break 
	Endif	

	Private lMsErroAuto 	:= .F.	// vari�vel que define que o help deve ser gravado no arquivo de log e que as informa��es est�o vindo � partir da rotina autom�tica.
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
	MSExecAuto({|a, b, c, d| MATA410(a, b, c, d)}, _aCabSC5, _aItens, _nOpc , .F.)
	//Erro no ExecAuto
	If lMsErroAuto
		_aError		:= {}
		_cMsg 	:= "Erro na gera��o de Pedido para Solicita��o  "+ ZZR->ZZR_NUM + CRLF
		// se estiver em debug, pega o log inteiro do erro para uma analise mais detalhada
		_aError 	:= GetAutoGRLog()
		For _nPos := 1 To Len(_aError)
			If !Empty((AllTrim(_aError[_nPos])))  	
				_cMsg	+= 	Upper(AllTrim(_aError[_nPos])) + CRLF
			EndIf		
		Next _nPos			
		_cNumPed 	:= ""
		Aadd(_aMsg,_cMsg)
		//RollBackSX8() //TESTE - VICTOR
		Break
	Endif
	_cNumPed 	:= SC5->C5_NUM
	If SC5->C5_XTIPVEN $ "02/03/04"
		_cEstadoVei := "1"
	Else
		_cEstadoVei := "0"		//ceiculo novo
	Endif
	
	Aadd(_aMsg, "Gerado Pedido "+SC5->C5_NUM)

	_oSay:SetText("Aguarde Liberando Pedidos "+_cNumPed+" ... Hora: "+Time() )
	ProcessMessage()
	If !FlibPedSaida(_cNumPed, @_aMsg)
		Break
	Endif 	
	_lRet := .T.
End Sequence
Return _lRet


//Libera��o do Pedido
//Fazer a libera��o dos Pedidos
Static Function FlibPedSaida(_cNumPed, _aMsg)
Local _lESTNEG  := GetMV("MV_ESTNEG") == "S" 			As LOGICAL
Local _lCredito := .T.									As LOGICAL
Local _lEstoque := .T.									As LOGICAL
Local _lLiber   := .T.									As LOGICAL
Local _lTransf  := .T.									As LOGICAL
Local _lRet		:= .T. 									As LOGICAL

Begin Sequence 
	SC9->(dbSetOrder(1))
	SC6->(dbSetOrder(1))
	SC6->(DbGoTop())
	SC6->(MsSeek(FwXFilial("SC6") + _cNumPed))
	While !SC6->(Eof()) .and. SC6->C6_FILIAL == FwXFilial("SC6") .and. SC6->C6_NUM == SC5->C5_NUM
		If !SC9->(MsSeek(FWxFilial("SC9")+SC5->C5_NUM+SC6->C6_ITEM))
			_nQtdLib := SC6->C6_QTDVEN
			_nQtdLib := MaLibDoFat(SC6->(RecNo()),_nQtdLib,@_lCredito,@_lEstoque,.F.,(!_lESTNEG),_lLiber,_lTransf)
			If !_lEstoque 
				Aadd(_aMsg, "Pedido "+_cNumPed+" n�o Liberado Para Faturamento, possui bloqueio de Estoque, opera��o Abortada ")
				_lRet := .F. 
				Break 
			Endif 
			If !_lCredito 
				Aadd(_aMsg, "N�o Libera Pedido "+_cNumPed+" Para Faturamento, possui bloqueio de Credito, Opera��o Abortada ")
				_lRet := .F. 
				Break 
			Endif 
		EndIf
		SC6->(dbSkip())
	Enddo
 	RecLock("SC5", .F.)
    SC5->C5_LIBEROK := 'S'           
    SC5->(MsUnlock())	
End Sequence 	
Return _lRet 

//Gerar a Nota Fiscal do Pedido de Saida
Static Function ZFCriaNFS( _cNumPed, _nTotalPV, _cSerieNF, _cNota, _cEspecie, _aMsg, _oSay)
Local _nPrcVen 		:= 0													As NUMERIC
Local _nPos																	As NUMERIC

Local _aPvlDocS 	:= {}													As ARRAY

Local _lRet			:= .F. 													As LOGICAL
Local _lContinua	:= .F. 													As LOGICAL

Local _cSerieId		:= ""													As CHARACTER

Begin Sequence
	_oSay:SetText("Aguarde Gerando Nota Fiscal do Pedidos "+_cNumPed+" ... Hora: "+Time() )
	ProcessMessage()

	_cNota	:= ""
	DbSelectArea("SC5")
    SC5->(DbSetOrder(1))
    If !SC5->(MsSeek(xFilial("SC5")+_cNumPed))
		Aadd(_aMsg, "N�o localizado Pedido "+_cNumPed+" Para Faturamento ")
		Break
	Endif 
   	SC6->(dbSetOrder(1))
    SC6->(MsSeek(xFilial("SC6")+SC5->C5_NUM))
 
    // Obter os dados de cada item do pedido de vendas liberado para gerar o Documento de Sa�da
    While SC6->(!Eof() .And. C6_FILIAL == xFilial("SC6")) .And. SC6->C6_NUM == SC5->C5_NUM
        SC9->(DbSetOrder(1))
        SC9->(MsSeek(xFilial("SC9")+SC6->(C6_NUM+C6_ITEM))) //FILIAL+NUMERO+ITEM
 
        SE4->(DbSetOrder(1))
        SE4->(MsSeek(xFilial("SE4")+SC5->C5_CONDPAG) )  //FILIAL+CONDICAO PAGTO
 
        SB1->(DbSetOrder(1))
        SB1->(MsSeek(xFilial("SB1")+SC6->C6_PRODUTO))    //FILIAL+PRODUTO
 
        SB2->(DbSetOrder(1))
        SB2->(MsSeek(xFilial("SB2")+SC6->(C6_PRODUTO+C6_LOCAL))) //FILIAL+PRODUTO+LOCAL
 
        SF4->(DbSetOrder(1))
        SF4->(MsSeek(xFilial("SF4")+SC6->C6_TES))   //FILIAL+TES
 
        _nPrcVen := If(SC9->C9_PRCVEN > 0,SC9->C9_PRCVEN, _nTotalPV)
        If ( SC5->C5_MOEDA <> 1 )
            _nPrcVen := xMoeda(_nTotalPV ,SC5->C5_MOEDA,1,dDataBase)
        EndIf
 
        If AllTrim(SC9->C9_BLEST) == "" .And. AllTrim(SC9->C9_BLCRED) == ""
            AAdd(_aPvlDocS,	{ 	SC9->C9_PEDIDO,;
                            	SC9->C9_ITEM,;
                            	SC9->C9_SEQUEN,;
                            	SC9->C9_QTDLIB,;
                            	_nPrcVen,;
                            	SC9->C9_PRODUTO,;
                            	.F.,;
                            	SC9->(RecNo()),;
                            	SC5->(RecNo()),;
                            	SC6->(RecNo()),;
                            	SE4->(RecNo()),;
                            	SB1->(RecNo()),;
                            	SB2->(RecNo()),;
                            	SF4->(RecNo())})
        EndIf
         SC6->(DbSkip())
    EndDo
	If Len(_aPvlDocS) == 0
		Aadd(_aMsg, "N�o foi possivel liberar Pedido "+_cNumPed+" Para Faturamento, o mesmo possui Bloqueio ")
		Break
	Endif 
	// O parametro cSerieId deve ser passado para funcao Sx5NumNota afim de tratar a existencia ou nao do mesmo numero na funcao VldSx5Num do MATXFUNA.PRX
    _lContinua := Sx5NumNota(@_cSerieNF,SuperGetMV("MV_TPNRNFS"),,,,@_cSerieId,dDataBase ) 
	If ! _lContinua
		Aadd(_aMsg, "N�o foi possivel verificar serie para o Pedido "+_cNumPed+" Para Faturamento, o mesmo nao sera faturado ")
		Break 
	Endif 

	Private lMsErroAuto 	:= .F.	// vari�vel que define que o help deve ser gravado no arquivo de log e que as informa��es est�o vindo � partir da rotina autom�tica.
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
    //� necess�rio carregar o grupo de perguntas MT460A, se n�o ser� executado com os valores default.
    //Pergunte("MT460A",.F.)
    //SetFunName("MATA461")
    _cNota := MaPvlNfs(  /*aPvlNfs*/       _aPvlDocS,; // 01 - Array com os itens a serem gerados
                       /*cSerieNFS*/       _cSerieNF,;   // 02 - Serie da Nota Fiscal
                       /*lMostraCtb*/      .F.,;       // 03 - Mostra Lan�amento Cont�bil
                       /*lAglutCtb*/       .F.,;       // 04 - Aglutina Lan�amento Cont�bil
                       /*lCtbOnLine*/      .T.,;       // 05 - Contabiliza On-Line
                       /*lCtbCusto*/       .F.,;       // 06 - Contabiliza Custo On-Line
                       /*lReajuste*/       .F.,;       // 07 - Reajuste de pre�o na Nota Fiscal
                       /*nCalAcrs*/        0,;         // 08 - Tipo de Acr�scimo Financeiro
                       /*nArredPrcLis*/    0,;         // 09 - Tipo de Arredondamento
                       /*lAtuSA7*/         .T.,;       // 10 - Atualiza Amarra��o Cliente x Produto
                       /*lECF*/            .F.,;       // 11 - Cupom Fiscal
                       /*cEmbExp*/         ,;  // 12 - N�mero do Embarque de Exporta��o
                       /*bAtuFin*/         ,;      // 13 - Bloco de C�digo para complemento de atualiza��o dos t�tulos financeiros
                       /*bAtuPGerNF*/      ,;      // 14 - Bloco de C�digo para complemento de atualiza��o dos dados ap�s a gera��o da Nota Fiscal
                       /*bAtuPvl*/         ,;      // 15 - Bloco de C�digo de atualiza��o do Pedido de Venda antes da gera��o da Nota Fiscal
                       /*bFatSE1*/         ,; // 16 - Bloco de C�digo para indicar se o valor do Titulo a Receber ser� gravado no campo F2_VALFAT quando o par�metro MV_TMSMFAT estiver com o valor igual a "2".
                       /*dDataMoe*/        ,; // 17 - Data da cota��o para convers�o dos valores da Moeda do Pedido de Venda para a Moeda Forte
                       /*lJunta*/          )        // 18 - Aglutina Pedido Iguais
	If lMsErroauto
		_cErro := "[ZFAT031 - ZFCriaNFS] Problemas no execauto MaPvlNfs " + CRLF
		_aError := GetAutoGRLog()
		For _nPos := 1 To Len(_aError)
			If !Empty((AllTrim(_aError[_nPos])))
				_cErro	+= 	AllTrim(_aError[_nPos]) + CRLF
			EndIf
		Next
		AAdd(_aMsg,_cErro)
		Break 
	Endif

	//Gerar nota fiscal
	If Empty(_cNota)
		Aadd(_aMsg, "N�o foi possivel gerar Nota Fiscal, processo ser� abortado, n�o gerando Pedido !")  //Guardo informa��es
		Break
	Else 
		Aadd(_aMsg, "Gerado Nota Fiscal de Remessa  "+_cNota+" Serie "+_cSerieNF )
		_cEspecie	:= SF2->F2_ESPECIE
	Endif 
	_lRet := .T.

End Sequence 

Return _lRet 


/*---------------------------------------------------------------------------------------
{Protheus.doc} U_ZFT031RNF
Responsavel Gerar nota de Retorno
@author     DAC - Denilso Almeida Carvalho
@single		20/07/2025
@version    P.12
@obs        
@project    
@menu       Nao Informado
@history    
---------------------------------------------------------------------------------------*/
Function U_ZFT031RNF()
Local _lRet 		:= .F.													As LOGICAL								
Local _cTes			:= ""     												As CHARACTER  	//TES a ser utilizada  para a gera��o da  Nota 
Local _cStatus 		:= ""													As CHARACTER
Local _cNota		:= "" 													As CHARACTER	
Local _cSerieNF		:= ""													As CHARACTER
Local _cMsg 		:= ""													As CHARACTER
Local _cSerMotor	:= ""													As CHARACTER
Local _cNumMotor 	:= ""													As CHARACTER
Local _cRenaVan		:= ""													As CHARACTER
Local _cVin			:= ""													As CHARACTER
Local _cEstadoVei	:= ""													As CHARACTER

Local _aMsg			:= {}													As ARRAY

Local _nOpc			:= 3													As NUMERIC
Local _nRegSF2  	:= 0													As NUMERIC
Local _nPos																	As NUMERIC

Local _oSay																	As OBJECT
Begin Sequence
    //Validar se Usuario pode executar programa 
    _lRet := U_ZGENUSER( RetCodUsr() ,"ZFATF031NE" ,.T.) 
	If !_lRet 
		Aadd(_aMsg, "Usuario "+RetCodUsr()+" n�o possui permiss�o para a gera��o da Nota Fiscal de Remessa ZFATF031NE !")
		Break
	Endif 
	If ZZR->ZZR_STATUS <> "4" .Or. Empty(ZZR->ZZR_NFSREM) //no futuro validar pedido tamb�m 
		Aadd(_aMsg, " Status desta Solicita��o n�o permite emiss�o de Retorno da Nota Fiscal")
		Break
	Endif 
	SF4->(DbSetOrder(1))
	If !SF4->(MsSeek(FWxFilial("SF4")+ZZR->ZZR_TES)) 
		Aadd(_aMsg, "N�o localizado TES "+ZZR->ZZR_TES+" para a gera��o da Nota Fiscal de Retorno")
		Break 
    Endif
	_cTes := SF4->F4_TESDV
	//?Verifica se a TES digitada pode ser utilizada na operacao ?
	If ! MaAvalTes("E",_cTes)
		Break
	Endif 
	SF2->(DbSetOrder(1))
	If !SF2->(MsSeek(FwxFilial("SF2")+ZZR->ZZR_NFSREM+ZZR->ZZR_NFSSER+ZZR->ZZR_CODCLI+ZZR->ZZR_LOJCLI))
		Aadd(_aMsg, "N�o localizado Nota Fiscal de Saida "+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" para a gera��o da Nota Fiscal de Retorno")
		Break 
	Endif 
	_nRegSF2 := SF2->(Recno())
	
	//F2_FIMP Campo responsavel por identificar o status da transmissao do documento eletronico transmitido a SEFAZ. 
	//Os possiveis status sao: "[Em Branco]" = NF Nao transmitida; "T" = NF Transmitida; "S" = NF Autorizada; "D" = NF Uso Denegado; "N" = NF Nao Autorizado;
	_lRet := SF2->F2_FIMP  == "S"
	iF !_lRet
		Aadd(_aMsg, "Nota Fiscal de Saida "+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" de Remessa n�o foi Autorizada SEFAZ, n�o � posivel fazer retorno")
		Break 
	Endif 
	If !FWAlertYesNo( "Confirma a gera��o da Retorno da Nota Fiscal Remessa", 'ZFATF031_MVC' )	
		Break 
	Endif

	FwMsgRun(,{ |_oSay| ZFCriaNFE( _nOpc, _nRegSF2, @_oSay) }, "Selecionando dados para gera��o de Retorno", "Aguarde...")  
	SF2->(DbGoto(_nRegSF2))
	//Verifica se nao ha mais saldo para devolucao
	If SF2->F2_FLAGDEV <> "1"
		Aadd(_aMsg,"N�o Foi possivel criar Nota de Devolu��o referente Nota Fiscal de Saida "+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" para a gera��o da Nota Fiscal de Retorno")
		Break 
	Endif 
	//LOCALIZAR A NOTA EMITIDA 
	//D1_FILIAL+D1_NFORI+D1_SERIORI+D1_FORNECE+D1_LOJA 
	//If !SD1->(DbSeek(FWxFilial("SD1")+SF2->F2_DOC+SF2->F2_SERIE))	
	//	Aadd(_aMsg,"N�o Foi localizada Nota de Devolu��o referente Nota Fiscal de Saida "+SF2->F2_DOC+" - "+SF2->F2_SERIE+" para a gera��o da Nota Fiscal de Retorno")
		//Avaliar esta situ��o, a pesquisa do fornecedor se acrescentada desejavel que seja pelo CNPJ cliente e fornecedor
	//Endif 
	_cNota 		:= SF1->F1_DOC
	_cSerieNF	:= SF1->F1_SERIE
	_cStatus 	:= "5"					//Se deu certo atualizar Status 
	_cEstadoVei	:= "0"
	Aadd(_aMsg, "Emitida nota Fiscal de Entrada "+Alltrim(SF1->F1_DOC)+"-"+Alltrim(SF1->F1_SERIE)+", retorno para o Chassi "+AllTrim(ZZR->ZZR_CHASSI)+" Usuario "+RetCodUsr()+" em "+DtoC(Date())+" "+" as "+SubsTr(Time(),1,5) )  
	_lRet := FAtuNFSVV1("E", _cNota, _cSerieNF, ZZR->ZZR_CHASSI, @_cSerMotor, @_cNumMotor, @_cRenaVan, @_cVin, @_aMsg, @_oSay)	// Verifica se ja houve entrada do Ve�culo, Verificando Ativo Imobilizado

	If SF1->F1_FORMUL == "S"  //Formulario Proprio
		U_Z31FGCD9( .T.	,"E"	, ZZR->ZZR_CHASSI, ZZR->ZZR_PRODUT, SF1->F1_ESPECIE, _cNota, _cSerieNF ;
					, SF1->F1_FORNECE, SF1->F1_LOJA, StrZero(01,TamSX3("D1_ITEM")[1]), ZZR->ZZR_FABMOD, _cEstadoVei ;
					, _cSerMotor, _cNumMotor, _cRenavan, _cVin, @_aMsg, @_oSay )
	Endif					
End Sequence
_cMsg := ""
If Len(_aMsg) > 0
	For _nPos := 1 To Len(_aMsg)
		_cMsg += _aMsg[_nPos]+CRLF
	Next 	
Endif 
//Atualizar ZZR Solicita��o
U_ZFT31ZZR("E", /*_cNumPed*/, _cNota, _cSerieNF, ZZR->ZZR_CHASSI, _cStatus,_cMsg)
If !Empty(_cMsg)
	FWAlertWarning(_cMsg,"ATENCAO")
Endif
Return _lRet



//Gera��o Retorno pelo Padr�o
Static Function ZFCriaNFE( _nOpc, _nRegSF2, _oSay)
	
	SF2->(DbGoto(_nRegSF2))
	_oSay:SetText("Aguarde Preparando Nota Fiscal de Entrada ... Hora: "+Time() )
	ProcessMessage(.T.)
	A103ProcDv("SF2",/*NREG*/,_nOpc,.F. /*lCliente*/,SF2->F2_CLIENTE,SF2->F2_LOJA,SF2->F2_DOC+SF2->F2_SERIE, .T./*lFlagDev*/)
Return Nil 

//Atualiza��o VV1 na emiss�o da Nota de Saida/Entrada
Static Function	FAtuNFSVV1(_cTipoNota, _cNota, _cSerieNF, _cChassi, _cSerieMotor, _cNumMotor;
							, _cRenaVan, _cVin, _aMsg, _oSay)	// Verifica se ja houve entrada do Ve�culo, Verificando Ativo Imobilizado
Local _lRet			:= .F. 															As Logical 
Local _cCodProp		:= ZZR->ZZR_CODCLI												As CHARACTER
Local _cLojaProd	:= ZZR->ZZR_LOJCLI												As CHARACTER

Default _cNota 		:= "" 

Begin Sequence 
	If ValType(_oSay) == "O"
		_oSay:SetText("Atualizando movimenta��o Veiculo Nota "+_cNota+" ... Hora: "+Time() )
		ProcessMessage()
	Endif 
	//Atualizar VV1
	VV1->(DBSetOrder(2))	//VV1_FILIAL+VV1_CHASSI
 	If !VV1->(MsSeek(FwxFilial("VV1")+ZZR->ZZR_CHASSI)) 
		Aadd(_aMsg, "Nao localizado Chassi "+ZZR->ZZR_CHASSI+" ref a Nota, "+_cNota)
		Break
	Endif 

	//0=Estoque;1=Vendido;2=Em Transito;3=Remessa;4=Consignado;5=Transferido;6=Reservado;7=Progresso;8=Pedido                         
	VV1->(RecLock('VV1', .F.))
    If _cTipoNota == "S" .And. VV1->VV1_SITVEI <> "3" 
		VV1->VV1_SITVEI	 	:= "3"
		VV1->VV1_PROATU 	:= _cCodProp  // Proprietario Atual
		VV1->VV1_LJPATU 	:= _cLojaProd  // Loja do Proprietario Atual
		VV1->VV1_ULTMOV 	:= "S"
    ElseIf _cTipoNota == "E" .And. VV1->VV1_SITVEI <> "0" 
		VV1->VV1_SITVEI	 	:= "0"
		VV1->VV1_PROATU 	:= " "  // Proprietario Atual
		VV1->VV1_LJPATU 	:= " "  // Loja do Proprietario Atual
		VV1->VV1_ULTMOV 	:= "E"
	Endif 	
	VV1->(MsUnlock())

	_cSerieMotor	:= VV1->VV1_SERMOT
	_cNumMotor		:= VV1->VV1_NUMMOT
	_cRenaVan 		:= VV1->VV1_RENAVA
	_cVin 			:= If(VV1->VV1_PROVEI $ "01", "N", "R" )	

	//If !VV1->VV1_IMOBI $ " 0"  
	//	Aadd(_aMsg, "Nao foi bloqueado Chassi "+ZZR->ZZR_CHASSI+" ref a Nota, "+_cNota)
	//	Break
	//Endif 

/*
	//?Se a ultima Movimentacao for de saida e a saida for por faturamento direto, gravar FATDIR no VV1_TRACPA ?
	If cXUltMov == "S" .and. cSTipMov == "2"
		cEFilMov := "2"
		cENumMov := "FATDIR"
	EndIf
	Local cEFilMov   := "" // Entrada: Filial
Local cENumMov   := "" // Entrada: Numero da Transacao de Entrada
Local cETipMov   := "" // Entrada: Tipo de Faturamento
Local cSFilMov   := "" // Saida: Filial
Local cSNumMov   := "" // Saida: Numero do Transacao de Saida
Local cSTipMov   := "" // Saida: Tipo de Faturamento (TIPFAT)
Local cXUltMov   := "" // Ultima Movimentacao "E"ntrada/"S"aida
Local cXUltOpe   := "" // Ultima Operacao Realizada no Veiculo
	VV1->VV1_FILENT := FwxFilial("VV1") // Filial de Entrada
	VV1->VV1_TRACPA := cENumMov // Numero da Transacao de Entrada  
	VV1->VV1_FILSAI := cSFilMov // Filial de Saida  fILIAL DA ULTIMA MOVIMENTA��O
	VV1->VV1_NUMTRA := cSNumMov // Numero do Transacao de Saida
	VV1->VV1_ULTMOV := cXUltMov // Ultima Movimentacao "E"ntrada/"S"aida
	VV1->VV1_SITVEI := cSitVei
	if VV1->(FieldPos("VV1_TRANSM")) > 0
		VV1->VV1_TRANSM := "0"
	endif
	If cXUltMov == "S" .and. cXUltOpe == "0" // Saida por Venda
		If ( VV1->VV1_PROATU+VV1->VV1_LJPATU ) <> ( cProAtu+cLjpAtu ) // Mudou o Proprietario Atual ou a Loja do Proprietario Atual
			If VV1->(FieldPos("VV1_BLQPRO")) > 0
				VV1->VV1_BLQPRO := "0" // 0 = Veiculo NAO BLOQUEADO para Listas de Prospeccao
			EndIf
		EndIf
	EndIf
	VV1->VV1_PROATU := cProAtu  // Proprietario Atual
	VV1->VV1_LJPATU := cLjpAtu  // Loja do Proprietario Atual
	If VV1->(FieldPos("VV1_DONOVU")) > 0
		If cXUltMov == "E" .and. cXUltOpe $ "0" .and. VV1->VV1_ESTVEI == "1"
			VV1->VV1_DONOVU := "1"
		EndIf
		If cXUltMov == "S" .and. cXUltOpe $ "1" .and. VV1->VV1_DONOVU == "2"
			VV1->VV1_DONOVU := "3"
		EndIf
	EndIf
*/
	_lRet := .T. 
End Sequence 
Return _lRet



/*/{Protheus.doc} U_ZFT031NC
Fun��o responsavel por Cancelar Solicita��o Digitada
@type function
@author 	DAC- Denilso
@since 		10/07/2025
@version 	1.0
/*/
Function U_ZFT031NC()
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As CHARACTER

Local _cMens			:= ""												As CHARACTER		
Local _cQuery																As CHARACTER

Local _lAtualizaSCR 	:= .T. 												As LOGICAL
Local _lCancela			:= .F. 												As LOGICAL

Local _aMsg				:= {}												As ARRAY

Local _nStatus																As NUMERIC
Local _nPos																	As NUMERIC

Begin Sequence
    //Validar se Usuario pode executar programa 
    _lRet := U_ZGENUSER( RetCodUsr() ,"ZFATF031CA" ,.T.) 
	If !_lRet 
		Aadd(_aMsg, "Usuario "+RetCodUsr()+" n�o possui permiss�o para a gera��o da Nota Fiscal de Remessa ZFATF031CA !")
		Break
	Endif 
	_lCancela := .F.
	//Comente se n�o tiver a devolu��o
	If ZZR->ZZR_STATUS == "7" 
		Aadd(_aMsg,"Registro n�o pode ser cancelado foi Rejeitado, Solicita��o "+ZZR->ZZR_NUM+" !")
	ElseIf ZZR->ZZR_STATUS == "8" 
		Aadd(_aMsg,"Registro ja cancelado, Solicita��o "+ZZR->ZZR_NUM+" !")
	ElseIf !Empty(ZZR->ZZR_NFERET)
		Aadd(_aMsg, "Localizado Nota Fiscal de Retorno "+ZZR->ZZR_NFERET+" - "+ZZR->ZZR_NFESER+" n�o sera efetuado cancelamento")
	//Caso teha nota de Remessa avaliar o Status como a mesma esta	
	ElseIf !Empty(ZZR->ZZR_NFSREM)
		//F2_FIMP Campo responsavel por identificar o status da transmissao do documento eletronico transmitido a SEFAZ. 
		//Os possiveis status sao: "[Em Branco]" = NF Nao transmitida; "T" = NF Transmitida; "S" = NF Autorizada; "D" = NF Uso Denegado; "N" = NF Nao Autorizado;
		SF2->(DbSetOrder(1))
		If !SF2->(MsSeek(FwxFilial("SF2")+ZZR->ZZR_NFSREM+ZZR->ZZR_NFSSER+ZZR->ZZR_CODCLI+ZZR->ZZR_LOJCLI))
			Aadd(_aMsg, "N�o localizado Nota Fiscal de Saida Remessa "+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" para cancelamento")
		ElseIf SF2->F2_FIMP == "D"  //Denegada pode ser apagada 
			Aadd(_aMsg, "Nota Fiscal de Saida Remessa"+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" possui Status Denegada, ela ser� apagada !")
			_lCancela  := .T.
		Else 
			Aadd(_aMsg, "N�o permitido cancelar processo nesta fase !")
		Endif 
	ElseIf ZZR->ZZR_STATUS $ " 0123" .And. Empty(ZZR->ZZR_NFSREM)  .And. Empty(ZZR->ZZR_NFERET)
		_lCancela := .T.	
	Else 
		Aadd(_aMsg, "N�o permitido cancelar processo nesta Status "+ZZR->ZZR_STATUS+" !")
	Endif 	

	If !_lCancela
		Break 
	Endif 	
	If !FWAlertYesNo( "Confirma o cancelamento referente ao Veiculo "+AllTrim(ZZR->ZZR_PRODUT)+" ?", 'ZFATF031_MVC' )	
		Break 
	Endif

	//Trava Registro

	SCR->(DbSetOrder(1))
	_lAtualizaSCR := SCR->(MsSeek(FwxFilial("SCR")+_cTpdocPar+ZZR->ZZR_NUM))
	Begin Transaction
		//Atualiza SCR
		If _lCancela .And. _lAtualizaSCR
			_cQuery := ""
			_cQuery += " UPDATE "+RetSqlName("SCR") +" SCR " 				+ CRLF
			_cQuery += " SET SCR.D_E_L_E_T_ 	= '*' "						+ CRLF
			_cQuery += "   	,SCR.R_E_C_D_E_L_ 	= SCR.R_E_C_N_O_ " 			+ CRLF
			//_cQuery += " 	,SCR.CR_OBS 		=  RAWTOHEX('"+_cMens+"' "+ chr(13) + chr(10) +" ||  NVL(UTL_RAW.CAST_TO_VARCHAR2(dbms_lob.substr(SCR->CR_OBS , 2000, 1)),' ') )" + CRLF   
			_cQuery += " WHERE  SCR.CR_FILIAL 	= '" + FwxFilial("SCR") + "'" + CRLF
			_cQuery += "    AND SCR.CR_TIPO 	= 'ZR' " 					+ CRLF
			_cQuery += "    AND SCR.CR_NUM 		= '"+ ZZR->ZZR_NUM + "'" 	+ CRLF
			_cQuery += "    AND SCR.D_E_L_E_T_ = ' '" 						+ CRLF
			_nStatus := TCSqlExec(_cQuery)
			If (_nStatus < 0)
				_cMens := "Problemas encontrados " + TCSQLError()                                    
				Aadd(_aMsg, _cMens)
				_lCancela := .F. 
			EndIf
		Endif 
		//Atualiza ZZR
		If _lCancela .And. RecLock('ZZR', .F.)
			ZZR->ZZR_STATUS := "8"
			If ZZR->(FieldPos("ZZR_USUALT")) > 0
				ZZR->ZZR_USUALT	:= RetCodUsr()
				ZZR->ZZR_DTALT 	:= Date()
				ZZR->ZZR_HSALT	:= SubsTr(Time(),1,5)
			Endif 	
			_cMens := "Solicita��o "+ZZR->ZZR_NUM+" Cancelada pelo Usuario  "+RetCodUsr()+" Em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
			Aadd(_aMsg, _cMens)
			ZZR->(MsUnlock())
		Else 
			_cMens := "N�o foi possivel bloquear registro para cancelar Solicita��o "+ZZR->ZZR_NUM+" !"
			Aadd(_aMsg, _cMens)
			_lCancela := .F.
		Endif
		If !_lCancela
			DisarmTransaction()
		Endif 
	End Transaction
	//Enviar Email quando � Cancelado o processo
	If _lCancela
		U_ZFT31ESol( ZZR->(RecNo()), "S" /*Status*/,"CANCELAMENTO SOLICITACAO REMESSA "+ZZR->ZZR_NUM)  //Enviar Email para o Solicitante 
	Endif 
End Sequence
//prepara infrma��es
_cMens := ""
If Len( _aMsg )
	For _nPos := 1 To Len(_aMsg)
		_cMens += _aMsg[_nPos] + CRLF	
	Next 
Endif 	
If !_lCancela .And. Empty(_cMens)
	_cMens := "N�o foi possivel cancelar registro, comunicar ADM Sistemas !" 
Endif 

//Gravar OBSMOV 
U_ZFT31GRVO( _cMens)   //ZFAT31B
If !Empty(_cMens)
	FWAlertWarning( _cMens,"ATENCAO")
Endif
Return Nil 	


/*/{Protheus.doc} fBuscaPrd
Fun��o responsavel por Localizar chassi e retornar dados
@type function
@author 	DAC- Denilso
@since 		10/07/2025
@version 	1.0
/*/
Static Function fBuscaPrd(_cCodProd, _cFabMod, _cChassi, _lMens)
Local _cAliasPesq  	:= GetNextAlias()								As CHARACTER
Local _cArmazemPad	:= SuperGetMv('CAOA_NFR01',.F.,"VN")			As CHARACTER
Local _cGrupo		:= SuperGetMv('CAOA_NFR08',.F.,"VEIA")			As CHARACTER
Local _cMens		:= ""											As CHARACTER
Local _nValUnit 	:= 0											As NUMERIC
Local _nSaldo 		:= 0											As NUMERIC
Local _aRet			:= {}											As ARRAY

DeFault _cCodProd	:= ""
Default _cChassi	:= ""
Default _cFabMod	:= ""
Default _lMens 		:= .F.									 	

Begin Sequence
	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
        SELECT  ISNULL( VV1.R_E_C_N_O_, 0)  AS  NREGVV1
				,ISNULL( SB1.R_E_C_N_O_, 0) AS  NREGSB1
				,ISNULL( SB2.R_E_C_N_O_, 0) AS  NREGSB2
        FROM %Table:VV1% VV1
        JOIN %Table:SB1% SB1
			ON SB1.%NotDel% 
            AND SB1.B1_FILIAL 	= %xFilial:SB1%
            AND TRIM(SB1.B1_COD)= TRIM(VV1_MODVEI)||TRIM(VV1_SEGMOD) 
		LEFT JOIN %Table:SB2% SB2
			ON  SB2.%NotDel% 
			AND SB2.B2_FILIAL 	= %xFilial:SB2%
			AND SB2.B2_COD		= SB1.B1_COD 
			AND SB2.B2_LOCAL 	= %Exp:_cArmazemPad%
       WHERE VV1.%NotDel% 
            AND VV1.VV1_FILIAL 	= %xFilial:VV1%
            AND VV1.VV1_CHASSI 	= %Exp:_cChassi% 
	EndSql

	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGVV1 == 0
		_cMens := "N�o localizado chassi "+_cChassi
		Break
	EndIf	

	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSB1 == 0
		_cMens := "N�o localizado produto com codigo "+_cCodProd
		Break
	EndIf	
	SB1->(DbGoto((_cAliasPesq)->NREGSB1))
	_cCodProd := SB1->B1_COD

	If !AllTrim(SB1->B1_GRUPO) $ _cGrupo
		_cMens := "Produto "+_cCodProd+" n�o permitido emissao Solicitacao de Remessa !"
		Break
	Endif 
	If SB1->B1_MSBLQL == "1"
		_cMens := "Produto "+_cCodProd+" esta bloqueado !"
		Break
	Endif 
	//Tratar Armazem
	If (_cAliasPesq)->NREGSB2 == 0
		_cMens := "N�o localizado Armazem "+_cArmazemPad+" do Produto "+_cCodProd+" !"
		Break
	Endif 	
	SB2->(DbGoto((_cAliasPesq)->NREGSB2))
	If !Empty(SB2->B2_DTINV) 
		_cMens := "Produto "+_cCodProd+" esta endo inventariado !"
		Break
	Endif 
	If !Empty(_cChassi)
		VV1->(DBSetOrder(2))	//VV1_FILIAL+VV1_CHASSI
 		If !VV1->(MsSeek(FwxFilial("VV1")+_cChassi)) 
			_cMens :=  "Chassi "+_cChassi+" n�o localizado !"
			Break
		Endif 
		//Atualiza Ano de Fabrica��o
		_cFabMod := VV1->VV1_FABMOD
	Endif
	//_nPrcUnit := NoRound(U_ZGENCST(SB2->B2_COD, _cArmazemPad,_cFabMod ),TamSx3("C6_PRCVEN")[02])
	//17/09/2025 - ALTERA��O CONFORME E-MAI AJUSTES VALORES VE�CULOS
	//funcionalidade traz o pre�o medio do SB2, caso informe o ano de Fabrica��o retorna o da tabela de Ve�culo
	//Conforme levantado usavam estes valores anteriormentes funcionalidade em varias rotinas
	_nValUnit := NoRound(U_ZGENCST( _cCodProd ),TamSx3("C6_PRCVEN")[02])  //RES: Solicita��o de NF de rodagem e Transporte (Coast Down- Pirapora-MG)
	//_nValUnit 	:= FBuscaTab(_cCodProd, _cFabMod) 		//SB2->B2_CM1
	If _nValUnit <= 0
		_cMens :=  "Veiculo n�o possui valor cardastrado em tabela !"
		Break
	Endif 
	_nSaldo 	:= SB2->(SaldoSB2())

	AADD( _aRet, _cCodProd)		//01- codigo produto 
	AADD( _aRet, SB1->B1_DESC)	//02- Descri��o Produto
	AADD( _aRet, _nValUnit)	  	//03- valor
	AADD( _aRet, _nSaldo)	  	//04- qunatidade em estoque
	AADD( _aRet, SB1->B1_PESO)	//05- peso produto
	AADD( _aRet, _cArmazemPad)	//06- Armazem Padr�o
	AADD( _aRet, _cFabMod)		//07- Armazem Padr�o
	
End Sequence
//no caso de controlar mensagem � que esta somente validando o retorno passa a ser diferente de gatilho
If _lMens  
	If !Empty(_cMens)
		_aRet := {_cMens}   //Quando existe erro retorar o erro
	Else 
		_aRet := {}
	Endif 	
Endif
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _aRet


//localizar valor do Veiculo
Static Function FBuscaTab( _cCodProd, _cFabMod )
Local _nPrecoTab  	:= 0
Local _cAliasPesq  	:= GetNextAlias()								As CHARACTER

Default _cFabMod	:= ""
	//Sem a identifica��o do ano n�o tem como localizar valores
	If Empty(_cFabMod)
		Return _nPrecoTab
	Endif 
	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
		SELECT VVP_VALTAB VALTAB                      
       	FROM %Table:VVP% VVP 
		JOIN %Table:VV2% VV2
			ON 	VV2.%NotDel%
			AND	VV2.VV2_FILIAL 	= %xFilial:VV2%
			AND CONCAT(TRIM(VV2.VV2_MODVEI) , TRIM(VV2.VV2_SEGMOD) ) = %Exp:AllTrim(_cCodProd)%
	    WHERE 	VVP.%NotDel%	
			AND	VVP.VVP_FILIAL 	= %xFilial:VVP%
 			AND VVP.VVP_CODMAR 	= VV2.VV2_CODMAR 
		    AND VVP.VVP_MODVEI 	= VV2.VV2_MODVEI 
	    	AND VVP.VVP_SEGMOD 	= VV2.VV2_SEGMOD 
        	AND VVP.VVP_FABMOD  = %Exp:_cFabMod% 
        	AND VVP.VVP_DATPRC = (  SELECT MAX(VVPB.VVP_DATPRC)  
                              		FROM %Table:VVP% VVPB 
                                	WHERE  	VVPB.%NotDel%
										AND VVPB.VVP_FILIAL = VVP.VVP_FILIAL 
	                               		AND VVPB.VVP_CODMAR	= VVP.VVP_CODMAR 
	                               		AND VVPB.VVP_MODVEI	= VVP.VVP_MODVEI 
	                               		AND VVPB.VVP_SEGMOD	= VVP.VVP_SEGMOD 
                        				AND VVPB.VVP_FABMOD	= VVP.VVP_FABMOD )

	EndSql

	If (_cAliasPesq)->VALTAB > 0
   		_nPrecoTab := (_cAliasPesq)->VALTAB
	EndIf	

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 

Return _nPrecoTab

/*/{Protheus.doc} ZFNumZZR
Fun��o responsavel por retornar proximo numero de solicita��o
@type function
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		Se n�o informado _cCamoo Retorna todos os campos da SM0 do grupo e filial logados no sistema
/*/
Static Function ZFNumZZR()
Local _cAliasPesq  	:= GetNextAlias()								As CHARACTER
Local _cNumRemessa 	:= ""											As CHARACTER
Local _cNum			:= ZZR->(StrZero(0,TamSX3("ZZR_NUM")[1]))		As CHARACTER
	ZZR->(DbSetOrder(1))
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
		SELECT 	MAX(ZZR.ZZR_NUM) AS CSOLREMESSA
		FROM  	%Table:ZZR% ZZR
		WHERE 	ZZR.%notDel% 
			AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
	EndSql
	if (_cAliasPesq)->(!Eof())
		_cNum := (_cAliasPesq)->CSOLREMESSA
	Endif 
	_cNumRemessa := Soma1(_cNum) 
	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
	Endif
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _cNumRemessa



/////////////////////////////////////////////////////////////////////
/*/{Protheus.doc} U_ZFTSTZZR
Atualiza Status dos documentos
_cStatus 1=Aprovado 	2=Aprovado Al�ada  3=Reprovado   5=Estorno
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		
/*/
Function U_ZFTSTZZR(_cFilSCR, _cNumZZR, _cStatus, _cCodAprv, _cCodLibAprv, _cObs)
Local _lRet			:= .F.													As LOGICAL
Local _nRegZZR 		:= ZZR->(Recno())										As NUMERIC
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _cObsAprv		:= ""													As CHARACTER

DeFault	_cNumZZR	:= ""
Default _cStatus 	:= ""
Default _cCodAprv 	:= "" 
Default _cCodLibAprv:= ""
Default _cObs		:= ""

Begin Sequence
	If Empty(_cNumZZR) .Or. Empty(_cCodAprv)
		Break 
	Endif 
	_cNumZZR := AllTrim(_cNumZZR)
	ZZR->(DbSetOrder(1))
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
		SELECT 	ISNULL( ZZR.R_E_C_N_O_, 0)  AS  NREGZZR
		FROM  	%Table:ZZR% ZZR
		WHERE 	ZZR.%notDel% 
			AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
			AND ZZR.ZZR_NUM		= %Exp:_cNumZZR%		
	EndSql
	if (_cAliasPesq)->(Eof())
		Break
	Endif 
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	//Deixa estornar por exemplo at� a faze de aprovada a solicita��o, caso contrario n�o deixa alterar processo de aprova��o
	If !ZZR->ZZR_STATUS $ " 0123"
		FWAlertWarning("N�o permitido Alterar processo nesta fase !","ATENCAO")
		Break  
	Endif

	//Retornar verdadeiro nesta situa��o
	If Empty(_cStatus) .Or. _cStatus == "5"
		_lRet := .T.
		Break		
	Endif 
	If !ZZR->(RecLock('ZZR',.F.))
		Break 
	Endif 
	ZZR->ZZR_USUAPR 	:=_cCodAprv
	//ZZR->ZZR_DTAPRV		:= Date()
	//ZZR->ZZR_HRAPRV		:= SubsTr(Time(),1,5)
	//no caso de ser aprovador final
	_cObs 		:= AllTrim(_cObs) 
	_cObsAprv	:= ""
	If _cStatus == "1"  
		_cObsAprv 		+= "Liberado Al�ada pelo Aprovador "+RetCodUsr()+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5) 
		ZZR->ZZR_DTAPRV	:= Date()
		ZZR->ZZR_HRAPRV	:= SubsTr(Time(),1,5)
	ElseIf _cStatus == "2"   //Parcial
		_cObsAprv 		+= "Liberado Al�ada pelo Aprovador "+RetCodUsr()+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5) 
		ZZR->ZZR_DTAPRV	:= Date()
		ZZR->ZZR_HRAPRV	:= SubsTr(Time(),1,5)
	ElseIf _cStatus == "3"    //Rejeitado
		_cObsAprv 		+= "N�o Aprovado, cod Aprovador "+RetCodUsr()+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5) 
		ZZR->ZZR_DTAPRV	:= Date()
		ZZR->ZZR_HRAPRV	:= SubsTr(Time(),1,5)
		ZZR->ZZR_STATUS := "7"
		U_ZFT31ESol( ZZR->(RecNo()), "R" /*Status*/)  //Enviar Email para o Solicitante 
	Endif
	ZZR->(MsUnlock()) 
	//Gravar OBSMOV 
	U_ZFT31GRVO( _cObsAprv )   //ZFAT31B
	_lRet := .T.
End Sequence  

ZZR->(DbGoto(_nRegZZR))
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet 

//Verificar se para Centro de Custo tenho Al�ada
Static Function ZFPesqCCSCR( _cCCusto, _aMsg )
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _lRet 		:= .T. 

	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
		SELECT 	ISNULL( MAX(SAL.R_E_C_N_O_), 0)  AS  NREGSAL
		FROM  	%Table:SAL% SAL
		JOIN %Table:DBL% DBL
			ON  DBL.%NotDel% 
			AND DBL.DBL_FILIAL 	= %xFilial:DBL%
			AND DBL.DBL_GRUPO	= SAL.AL_COD
			AND DBL.DBL_CC		= %Exp:_cCCusto% 
		WHERE 	SAL.%notDel% 
			AND SAL.AL_FILIAL 	= %xFilial:SAL%
			AND SAL.AL_DOCZR	= 'T'
			AND SAL.AL_MSBLQL  <> '1'
	EndSql
	if (_cAliasPesq)->(Eof()) .OR. (_cAliasPesq)->NREGSAL == 0
		Aadd(_aMsg, "N�o existe cadastro para Aprovadores neste centro de Custo "+ _cCCusto)
		_lRet := .F. 
	Endif 
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
Endif
Return _lRet 


/*/{Protheus.doc} FLiberaChassi
Fun��o validar chassi veiculo VV1
@type function
@author 	DAC- Denilso
@since 		04/07/2025
@version 	1.0
@obs 		SE A ULTIMA ENTRADA FOR UMA REMESSA/CONSIGNACAO >DE< TERCEIROS NAO REALIZAR
 			NENHUMA SAIDA A NAO SER O RETORNO DESSA REMESSA/CONSIGNACAO
			EXISTEM CASOS EM QUE EH POSSIVEL REALIZAR UMA SAIDA POR REMESSA PARA OUTRA FILIAL ENT�O
			� POSSIVEL FAZER SA�DA POR REMESSA QUANDO A ULTIMA MOVIMENTA��O FOR UMA ENTRADA POR REMESSA

/*/
Static Function FLiberaChassi( _cChassi, _nOpc )
Local _lRet 		:= .F.												As LOGICAL

Local _cAliasPesq  	:= GetNextAlias()									As CHARACTER
Local _cLocaliza 	:= Padr("VEICULO NOVO", TamSX3("BF_LOCALIZ")[1])	As CHARACTER
Local _cWhere		:= ""												As CHARACTER
Local _cTime		:= ""												As CHARACTER

Local _aMsg			:= {}												As ARRAY	

Default _nOpc		:= 0

Begin Sequence 
	If Empty( _cChassi ) 
		Aadd(_aMsg, "Chassi Obrigatorio !")
		Break 
	Endif 	

	//Ira verifica se o chassi possui nota de remessa e se o mesmo n�o foi devolvido com a nota de Retorno
	//Avaliar posteriormente se fazer valida��es na SF2 e VVF
	If _nOpc == 3
		_cWhere  += " AND ZZR.ZZR_STATUS	NOT IN ('5','7','8') "  //Finalizado, rejeitado e cancelado
	Else	
		_cWhere  += " AND ZZR.ZZR_NFSREM	<> ' ' "
		_cWhere  += " AND ZZR.ZZR_NFERET  	=  ' ' "
	Endif 
   _cWhere := "%"+_cWhere+"%"

	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
        SELECT  ISNULL( ZZR.R_E_C_N_O_, 0) AS  NREGZZR
				,ZZR.ZZR_NUM
				,ZZR.ZZR_NFSREM
        FROM %Table:ZZR% ZZR
        WHERE ZZR.%NotDel% 
            AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
            AND ZZR.ZZR_CHASSI 	= %Exp:_cChassi%
			AND ZZR.ZZR_CHASSI <> ' '
            %Exp:_cWhere%								
	EndSql
	//			AND SB2.B2_QATU 	> 0

	If (_cAliasPesq)->(!Eof())
		If _nOpc == 3
			Aadd(_aMsg, "Chassi "+_cChassi+" Esta Informado na Solicita��o "+(_cAliasPesq)->ZZR_NUM+" !")
		Else 	
			Aadd(_aMsg, "Chassi "+_cChassi+" possui Nota de Remessa "+(_cAliasPesq)->ZZR_NFSREM+" em aberto !")
		Endif 
		Break
	EndIf	

	VV1->(DBSetOrder(2))	//VV1_FILIAL+VV1_CHASSI
 	If !VV1->(MsSeek(FwxFilial("VV1")+_cChassi)) 
		Aadd(_aMsg, "Chassi "+_cChassi+" n�o localizado !")
		Break
	Endif 

	// Verifica se ja houve entrada do Ve�culo, Verificando Ativo Imobilizado
	If !VV1->VV1_IMOBI == "1" .and. Empty(VV1->VV1_SITVEI) // n�o Ativo OU Ativo e n�o Sa�da por Venda
		Aadd(_aMsg, "Chassi "+_cChassi+" n�o diponivel para saida de Ve�culos !")
		Break
	Endif 

	// Verifica se a filial � a mesma do Ve�culo
	If !Empty(VV1->VV1_FILENT) .and. Alltrim(VV1->VV1_FILENT) <> Alltrim(cFilAnt)
		Aadd(_aMsg, "Filial do Ve�culo com Chassi "+_cChassi+" n�o � a mesma de emiss�o !")
		Break 
	Endif
	//Caso seja inclus�o n�o verificar saldos
	If _nOpc == 3 
		_lRet := .T. 
		Break
	Endif
	//Avaliar Bloqueio tem que estar bloqueado Conforme Genilson Anapolis
	(_cAliasPesq)->(DbCloseArea())
    _cTime      := left(time(), 2) + substr(time(), 4, 2)
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
		SELECT 	NVL( VB0.R_E_C_N_O_, 0)  AS  NREGVB0
		FROM %Table:VB0% VB0
        WHERE   VB0.%notDel%
            AND VB0.VB0_FILIAL 	= %xFilial:VB0%
            AND VB0.VB0_CHAINT  = %Exp:VV1->VV1_CHAINT%
            AND VB0.VB0_DATDES  = ' '
            AND VB0.VB0_DATBLO <> ' ' 
            AND (   VB0_DATVAL  > %Exp:DtoS(dDataBase)%
                    OR (VB0_DATVAL  = %Exp:DtoS(dDataBase)% AND VB0_HORVAL < %Exp:_cTime% ))
	EndSql
	If (_cAliasPesq)->(EOF()) .Or. (_cAliasPesq)->NREGVB0 == 0
		Aadd(_aMsg, "Ve�culo com Chassi "+_cChassi+" n�o possui Bloqueio na tabela Veiculos Bloqueio !")
        _lRet := .F.
		Break 
	Endif 
                                                                                       
    SBF->(DbSetOrder(1)) ////BF_FILIAL+BF_LOCAL+BF_LOCALIZ+BF_PRODUTO+BF_NUMSERI+BF_LOTECTL+BF_NUMLOTE
    SBF->(MsSeek(xFilial("SBF") + ZZR->ZZR_LOCAL + _cLocaliza + ZZR->ZZR_PRODUT +ZZR->ZZR_CHASSI))
    If SBF->(Eof()) .Or. (SBF->BF_QUANT - SBF->BF_EMPENHO) <= 0  //SaldoSBF( SBF->BF_LOCAL, SBF->BF_LOCALIZ, SBF->BF_PRODUTO, '', '', '', .F. ) <= 0
		Aadd(_aMsg, "Ve�culo com Chassi "+_cChassi+" n�o possui Saldo na tabela Saldos por Endere�o !")
        _lRet := .F.
		Break 
    EndIf

    SB2->(DbSetOrder(1))
	If !SB2->(MsSeek(FWxFilial("SB2") + ZZR->ZZR_PRODUT + ZZR->ZZR_LOCAL))
		Aadd(_aMsg, "Ve�culo com Chassi "+_cChassi+" n�o Cadastrado no Armazem"+ZZR->ZZR_LOCAL+" !")
		Break
	Endif 
	_nSaldo 	:= SB2->(SaldoSB2())
	If _nSaldo <= 0
		Aadd(_aMsg, "Ve�culo com Chassi "+_cChassi+" n�o possui Saldo em Armazem "+ZZR->ZZR_LOCAL+" !")
		Break
	Endif 

//Avaliar se vai atualizar VVF caso sim montar Select 
/*
VVF->(DBSetOrder(1))
VVF->(MsSeek(VV1->VV1_FILENT+VV1->VV1_TRACPA))
VV1->(MsSeek(xFilial("VV1")+_cChassi))
If VVF->VVF_OPEMOV $ "24"
	If VVF->VVF_OPEMOV=="2"
		cOpeTxt := STR0018	//REMESSA
	Else // VVF->VVF_OPEMOV=="4"
		cOpeTxt := STR0020	//CONSIGNACAO
	EndIf
	// ABAIXO VERIfICAMOS SE TRATA-SE DE UMA MOVIMENTACAO DE
	// SAIDA/ENTRADA PARA REMESSA OU CONSIGNADO (RESPECTIVAMENTE)
	If !((VVF->VVF_OPEMOV = "2" .AND. cOpeMov $ "36") .or. (VVF->VVF_OPEMOV = "4" .AND. cOpeMov $ "57") )

		MsgStop(STR0023 + CHR(13) + CHR(10) + CHR(13) + CHR(10) +;
			STR0029+" " + cOpeTxt + "." +;
			CHR(13) + CHR(10) + CHR(13) + CHR(10) + STR0025+": " + VV0->VV0_FILIAL +;
			" "+STR0026+":"+Alltrim(VVF->VVF_NUMNFI)+"-"+Alltrim(VVF->VVF_SERNFI),STR0027)//Impossivel continuar ### A ultima movimentacao do veiculo foi uma ENTRADA por ### Filial ### NF ### Atencao
		Return .f.
	EndIf
EndIf
*/
	_lRet := .T.  //Atualiza para saida passou valida��es
End Sequence 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _aMsg


//Condi��o de pagamento que n�o honera faturamento simples remessa sem Faturamento
Static Function	FVerCondPg(_oModel)
Local _cTES 		:= _oModel:GetValue("ZZR_TES")
Local _cCondPgto 	:= _oModel:GetValue("ZZR_CONDPG")
Local _cRet 		:= ""
Begin Sequence 
	If Empty(_cTES) .Or. Empty(_cCondPgto)	
		Break  //Caso n�o esteja preenchida
	Endif 

	SE4->(DbSetOrder(1)) 	//E4_FILIAL+E4_CODIGO
	If !SE4->(MsSeek(FWxFilial("SE4")+_cCondPgto))
		_cRet := "Condi��o de Pagamento "+_cCondPgto+" n�o cadastrada"
		Break
	Endif  

	SF4->(DbSetOrder(1)) 	//F4_FILIAL+F4_CODIGO
	If !SF4->(MsSeek(FWxFilial("SF4")+_cTES))
		_cRet := "Tipo de Saida (TES) "+_cTES+" n�o cadastrada"
		Break 
	Endif  
	If  SE4->E4_TIPO == "1" .And. AllTrim(SE4->E4_COND) == "0" .And. SF4->F4_DUPLIC <> 'N'
		_cRet := "Condi��o de Pagamento Invalida, em rela��o ao Tipo de Saida !"
		Break 
	ElseIf  SE4->E4_TIPO <> "1" .And. AllTrim(SE4->E4_COND) <> "0" .And. SF4->F4_DUPLIC <> 'S'
		_cRet := "Condi��o de Pagamento Invalida, em rela��o ao Tipo de Saida !"
		Break 
	Endif 
End Sequence	
Return _cRet 


//Atualiza��o VV1 na emiss�o da Nota de Saida
Function U_ZFT31ZZR(_cTipoDoc, _cNumPed, _cNota, _cSerieNF, _cChassi, _cStatus, _cMsg)	// Verifica se ja houve entrada do Ve�culo, Verificando Ativo Imobilizado
Local _lJob 		:= IsBlind()							As Float 	
Local _cMens		:= ""									As Character

Default _cTipoDoc   := ""
Default _cNumPed	:= ""
Default _cNota		:= ""
Default _cSerieNF	:= ""
Default _cStatus 	:= ""

Begin Sequence 
    If !RecLock('ZZR', .F.)
		_cMens := "N�o foi possivel Atualizar a Solicita��o referente dados da Nota "+_cNota  
		If !_lJob
			FWAlertWarning( _cMens,"ATENCAO" )
		Else 
		    U_ZGenConOut(_cMens,"ZFAT031_MVC")
		Endif 
		_lRet := .F. 
		Break
	Endif 
	If _cTipoDoc == "S" 		//Saida
		ZZR->ZZR_PEDIDO		:= If(!Empty(_cNumPed)	, _cNumPed	, ZZR->ZZR_PEDIDO) 
		ZZR->ZZR_NFSREM 	:= If(!Empty(_cNota)  	, _cNota  	, ZZR->ZZR_NFSREM)
		ZZR->ZZR_NFSSER		:= If(!Empty(_cSerieNF)	, _cSerieNF	, ZZR->ZZR_NFESER)
		ZZR->ZZR_NFSEMI		:= If(!Empty(_cNota)	, Date()	, ZZR->ZZR_NFSEMI)
	ElseIf _cTipoDoc == "E" 		//Saida
		ZZR->ZZR_NFERET		:= If(!Empty(_cNota)  	, _cNota  	, ZZR->ZZR_NFERET)
		ZZR->ZZR_NFESER		:= If(!Empty(_cSerieNF)	, _cSerieNF	, ZZR->ZZR_NFESER)
		ZZR->ZZR_NFEEMI		:= If(!Empty(_cNota)	, Date()	, ZZR->ZZR_NFEEMI)
	ElseIf _cTipoDoc == "A" //Aprova��o do Solicitante
		ZZR->ZZR_SOLTPA		:= "A"
		ZZR->ZZR_SOLAPR		:= RetCodUsr()
		ZZR->ZZR_SOLDTA		:= Date()
		ZZR->ZZR_SOLHSA		:= SubsTr(Time(),1,5) 	
	ElseIf _cTipoDoc == "R" //Aprova��o do Solicitante
		ZZR->ZZR_SOLTPA		:= "R"
		ZZR->ZZR_SOLAPR		:= RetCodUsr()
		ZZR->ZZR_SOLDTA		:= Date()
		ZZR->ZZR_SOLHSA		:= SubsTr(Time(),1,5) 	
	Endif
	ZZR->ZZR_STATUS 		:= If(!Empty(_cStatus),_cStatus, ZZR->ZZR_STATUS) 			//Status da opera��o atual
	ZZR->(MsUnlock())	
	//Gravar ONSMOV 
	U_ZFT31GRVO( _cMsg )   //ZFAT31B
	_lRet := .T.	
End Sequence 
Return _lRet


//Verifica se tem processo de aprova��o, caso n�o tenha n�o permitir continuar
Function U_ZFValidSCR(_cNumDoc, _aMsg)
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As CHARACTER
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _lRet			:= .F. 													As LOGICAL

Begin Sequence 
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
		SELECT 	ISNULL( SCR.R_E_C_N_O_, 0)  AS  NREGZZR
		FROM  	%Table:SCR% SCR
		WHERE 	SCR.%notDel% 
			AND SCR.CR_FILIAL 	= %xFilial:SCR%
			AND SCR.CR_NUM		= %Exp:_cNumDoc%
			AND SCR.CR_TIPO		= %Exp:_cTpdocPar%
	EndSql
	If (_cAliasPesq)->(EOF()) .Or. (_cAliasPesq)->NREGZZR == 0
		Aadd( _aMsg, "N�o localizado Al�adas para esta Remessa !")
		Break 
	Endif 
	_lRet := .T.
End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 

Return _lRet

Static Function fFechaTela()

	RollBackSX8()

Return(.T.)

Static Function fNextNum()

	Local cNextNum := GetSXENum("ZZR", "ZZR_NUM")

	While fPesqNum(cNextNum)
		ConfirmSx8()
		cNextNum := GetSXENum("ZZR", "ZZR_NUM")
	End

Return(cNextNum)

Static Function fPesqNum(cNum)

	Local _cAliasPesq := GetNextAlias()	As CHARACTER

	BeginSql Alias _cAliasPesq
		SELECT 	
			ZZR.ZZR_NUM
		FROM
			%Table:ZZR% ZZR
		WHERE
				ZZR.%notDel% 
			AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
			AND ZZR.ZZR_NUM		= %Exp:cNum%
	EndSql

	if (_cAliasPesq)->(Eof())
		Return(.F.)
	Endif 

Return(.T.)

