#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"
#Include "fw-tlpp-object.th"

#define CRLF chr(13) + chr(10)

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZFATF031_MVC
Rdmake 	responsavel pelo cadastro de autorização de Remessas
@class    	Nao Informado
@from       Nao Informado
@param      Nao Informado
@attrib    	Nao Informado
@protected  Nao Informado
@author     DAC Denilso 
@single		02/07/2025
@version    Nao Informado
@since      Nao Informado  
@return    	Logico
@sample     Nao Informado
@obs        
@project    CAOA
@menu       Nao Informado
@history    
--------------------------------------------------------------------------------------*/

/*Iniciando sua função*/ 
Function U_ZFATF031_MVC()
Local _aArea 		:= GetArea()					As ARRAY
Local _oBrowse										As OBJECT

Begin Sequence
	//Verificar liberação Usuário e se executa na Empresa/Filial
	
    _lRet := U_ZGENUSER( RetCodUsr() ,"ZFATF031" ,.T., .T.)   
	If !_lRet 
		Aadd(_aMsg, "Usuario "+RetCodUsr()+" não possui permissão para Acesso Solicitação Remessa ZFATF031 !")
		Break
	Endif 
	INCLUI := .F.  //inicializar pois dicionario trata variavel
  	DBSELECTAREA('ZZR')	// Cadastro solitação aprovação Remessa
 	_oBrowse := FWMBrowse():New()
	_oBrowse:SetMenuDef("ZFATF031_MVC")
	//Definimos o título que será exibido como método SetDescription
	_oBrowse:SetDescription("Solicitação de Remessa de Veículos")
    //Definimos a tabela que será exibida na Browse utilizando o método SetAlias
	_oBrowse:SetAlias("ZZR")
//	//Legenda da grade, é obrigatório carregar antes de montar as colunas
	//1=Aguardando Aporv;2=Aguardando NFS;3=Aguardando Dev;4=Devolvido;5=Em Atraso;6=Reprovado;7=Cancelado                                        
	_oBrowse:AddLegend("ZZR->ZZR_STATUS=='1'","ORANGE" 	   	,"Problemas Montagem Solicitação")
	_oBrowse:AddLegend("ZZR->ZZR_STATUS=='2'","WHITE"   	,"Em Aprovação")
	_oBrowse:AddLegend("ZZR->ZZR_STATUS=='3'","BLUE"   		,"Aguardando Nota Remessa")
	_oBrowse:AddLegend("ZZR->ZZR_STATUS=='4'","YELLOW"   	,"Aguardando Devolução")
	_oBrowse:AddLegend("ZZR->ZZR_STATUS=='5'","GREEN"   	,"Devolucao Realizada")
	_oBrowse:AddLegend("ZZR->ZZR_STATUS=='6'","RED"   		,"Em Atraso")
	_oBrowse:AddLegend("ZZR->ZZR_STATUS=='7'","BLACK"   	,"Rejeitado")
	_oBrowse:AddLegend("ZZR->ZZR_STATUS=='8'","BR_CANCEL"   ,"Cancelado")

	//_oBrowse:SetSeek(.T.,_aSeek)
  	_oBrowse:SetUseFilter(.T.)
    //_oBrowse:SetDBFFilter(.T.)
    //_oBrowse:SetFilterDefault( "" ) //Exemplo de como inserir um filtro padrão >>> "TR_ST == ‘A‘"
    //_oBrowse:SetFieldFilter(_aFieFilter)
	_oBrowse:SetLocate()
	_oBrowse:DisableDetails()
	_oBrowse:SetAmbiente(.F.)
	_oBrowse:SetWalkThru(.F.)	
	//Adiciona um filtro ao browse
//	_oBrowse:SetFilterDefault( "ZDE_DTCOM = '"+Space(8)+"' " ) //Exemplo de como inserir um filtro padrão >>> "TR_ST == 'A'"
	//Desliga a exibição dos detalhes
	_oBrowse:DisableDetails()
    //Ativamos a classe
	_oBrowse:Activate()
End Sequence
RestArea(_aArea)
Return Nil


//-------------------------------------------------------------------
// Montar o menu Funcional
//-------------------------------------------------------------------
Static Function MenuDef()
Local _aRotina := {}
Begin Sequence
	//ADD OPTION _aRotina TITLE "Pesquisar"  	ACTION 'AxPesqui' 		  		OPERATION 1 ACCESS 0
	//ADD OPTION _aRotina TITLE "Aprovar" 				ACTION "ZFATF031AP" 				OPERATION 1 ACCESS 0
	ADD OPTION _aRotina TITLE "Visualizar" 				ACTION "VIEWDEF.ZFATF031_MVC" 		OPERATION 2 ACCESS 0
	ADD OPTION _aRotina TITLE "Incluir"    				ACTION "U_ZFT031SR" 				OPERATION 3 ACCESS 0
	ADD OPTION _aRotina TITLE "Preparar Nota "    		ACTION "VIEWDEF.ZFATF031_MVC" 		OPERATION 4 ACCESS 0
	//ADD OPTION _aRotina TITLE "Excluir"    	ACTION "VIEWDEF.ZFATF031_MVC" 	OPERATION 5 ACCESS 0
	ADD OPTION _aRotina TITLE "Gerar Nota Remessa"   	ACTION "U_ZFT031NR" 				OPERATION 6 ACCESS 0
	ADD OPTION _aRotina TITLE "Retornar Nota "   		ACTION "U_ZFT031RNF" 				OPERATION 6 ACCESS 0
	ADD OPTION _aRotina TITLE "Alcadas"   				ACTION "U_ZFT031VA" 				OPERATION 6 ACCESS 0
	ADD OPTION _aRotina TITLE "Cancelar" 				ACTION "U_ZFT031NC" 				OPERATION 6 ACCESS 0

	//ADD OPTION _aRotina TITLE "Imprimir" 		ACTION "VIEWDEF.ZFATF031_MVC" 		OPERATION 9 ACCESS 0
//	//ADD OPTION aRotina TITLE "Copiar" 		ACTION "VIEWDEF.ZFATF031_MVC" OPERATION 9 ACCESS 0
//	ADD OPTION aRotina TITLE "Legenda" 	    	ACTION "U_QCB1LEG" 		  OPERATION 6 ACCESS 0
End Sequence	
Return _aRotina


//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Definição do modelo de Dados
@author DAC- Denilso
@since 02/07/2025
@version 1.0
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
Local _oModel																	As OBJECT															
Local _oStr1		:= FWFormStruct( 1, 'ZZR', /*bAvalCampo*/,/*lViewUsado*/ ) 	As OBJECT 		// Construção de uma estrutura de dados
Local _bVldPre 		:= { || .T. } 										As CODEBLOCK	// { || fValidPre() } 	//Antes de abrir a Tela 
Local _bVldPos 		:= { || fValidOK()  } 										As CODEBLOCK	//Validação ao clicar no Confirmar	
Local _bVldCommit 	:= { || fValidCommit() } 									As CODEBLOCK
Local _bVldCan 		:= { || .T. }												As CODEBLOCK 			
Local _bGatilho																	As CODEBLOCK

Begin Sequence	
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

	//Cria o objeto do Modelo de Dados
	_oModel := MPFormModel():New('Solicitação de Remessa de Veículos', _bVldPre, _bVldPos, _bVldCommit, _bVldCan) 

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

    _oStr1:SetProperty('ZZR_NUM' , MODEL_FIELD_INIT,{||ZFNumZZR()} )

	// Adiciona ao modelo uma estrutura de formulário de edição por campo
	_oModel:addFields('ZZR_MASTER', /*cOwner*/ , _oStr1 ) ///*{|_oModel|zFuncao(_oModel)},,*/

	_oModel:SetDescription('Solicitação de Remessa')
   	_oModel:SetPrimaryKey({})

	// Adiciona a descricao do Componente do Modelo de Dados
	_oModel:getModel('ZZR_MASTER'):SetDescription('Solicitação Remessa de Veículos')
	_oModel:SetVldActivate({ |_oModel| fPreVld(_oModel) })
End Begin	
Return _oModel

//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Definição do interface
@author DAC- Denilso
@since 02/07/2025
@version 1.0
/*/
//-------------------------------------------------------------------
Static Function ViewDef()
Local _oView															As OBJECT
Local _oModel 		:= ModelDef()										As OBJECT
Local _oStr1		:= FWFormStruct(2, 'ZZR')							As OBJECT
Local _cChaveMotivo	:= AllTrim(SuperGetMv('CAOA_NFR11',.F.,"SR"))	  	As CHARACTER
Local _aRet																As ARRAY

//Local _oStr1	:= FWFormStruct(2, 'ZZR',{|cCampo| AllTrim(cCampo) $ "ZZR_NUM|ZZR_CODCLI|ZZR_LOJCLI|ZZR_NOMCLI|ZZR_CODCLI|ZZR_ESTCLI|ZZR_PRODUT|ZZR_DESPRD"})
//Local _nOpc 	:= _oModel:GetOperation()							As NUMERIC

Begin Sequence	
	// Cria o objeto de View
	_oView := FWFormView():New()
	// Define qual o Modelo de dados será utilizado
	_oView:SetModel(_oModel)
	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	_oView:AddField('Formulario' , _oStr1,'ZZR_MASTER' )
    //Remove os campos que não irão aparecer	quando da inclusão somente no faturamento
	//	_oStr1:RemoveField( 'ZZR_CHASSI' )

	If FWIsInCallStack("U_ZFT031SR")  //QUANDO FOR INCLUSÃO RETIRAR ESTES CAMPOS
		//_oStr1:RemoveField( 'ZZR_CHASSI' )
		_oStr1:RemoveField( 'ZZR_VALOR' )
		_oStr1:RemoveField( 'ZZR_TOTAL' )
		_oStr1:RemoveField( 'ZZR_OPER' )
		_oStr1:RemoveField( 'ZZR_TES' )
		_oStr1:RemoveField( 'ZZR_CONDPG' )
		_oStr1:RemoveField( 'ZZR_TPFRET' )
		//_oStr1:RemoveField( 'ZZR_PESO' )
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
		//Constar mas não alterar
		_oStr1:SetProperty('ZZR_PRODUT'	,MVC_VIEW_CANCHANGE,.F.)
		_oStr1:SetProperty('ZZR_FABMOD'	,MVC_VIEW_CANCHANGE,.F.)
	Else  //CASO NÃO FOR INCLUSÃO DESABILITAR ESTES CAMPOS 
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
		//If Len(_aRet) > 0   //Localizou no _aRet[3] consta os campos a descrição é no aret[3,4]
		//	_oModel:SetValue("ZZR_DESMOT",SubsTr(_aRet[1,4],1,TamSX3("ZZR_DESMOT")[1]) )  //Nome do Usuario
		//Endif
	Endif 
 	// Criar um "box" horizontal para receber algum elemento da view
	_oView:CreateHorizontalBox( 'PAI', 100)
	// Relaciona o ID da View com o "box" para exibicao
	_oView:SetOwnerView('Formulario','PAI')
	_oView:EnableTitleView('Formulario' , 'Solicitação de Remessa de Veículos' )	
	_oView:SetViewProperty('Formulario' , 'SETCOLUMNSEPARATOR', {10})

    //_oView:addUserButton("Gerar Nota Remessa ",   "MAGIC_BMP", {|_oView| U_ZFT031NR(_oView)}, /*cToolTip*/, /*nShortCut*/, {MODEL_OPERATION_UPDATE},  /*lShowBar*/) 

	//oView:SetViewCanActivate( QCP1VLD(oModel))
	//Força o fechamento da janela na confirmação
	_oView:SetCloseOnOk({||.T.})
	_oView:EnableControlBar(.T.)
	_oView:SetProgressBar(.T.)	
End Begin	
Return _oView


/*/{Protheus.doc} fPreVld
Função chamada na criação do Modelo de Dados (pré-validação) antes de abrir a tela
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
		If !ZZR->ZZR_STATUS $ "3"  //Somente acessar alteração quando a solicitação estiver liberada
			FWAlertWarning("Não permitido Alteracoes. Solicitacao tem que estar Liberada para Faturamento !","ATENCAO")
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
			FWAlertWarning("Não é permitida a alteração !","ATENCAO")
		EndIf	
    Endif
Return _lRet


/*/{Protheus.doc} fValidPre
Função chamada na criação do Modelo de Dados (pré-validação) na digitação do campo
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
				Aadd(_aMsg, "Cliente com código "+_cChave+" não localizado !")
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
		_aMsg 		:= fBuscaPrd(_xCpoVld, _cFabMod, _cChassi , .T. /*_lMens*/)  //caso não localize ira imprimir a msg
		If Len(_aMsg) > 0 
			Break 
		Endif 
	ElseIf 'ZZR_USUSOL' $ _xCampo 
		_xCpoVld 	:= _oModel:GetValue("ZZR_USUSOL")
		_aUsuario	:= FWSFALLUSERS({_xCpoVld})
		If Len(_aUsuario)  == 0
			Aadd(_aMsg, "Não localizado Usuario com Codigo "+_xCpoVld+" !")
			Break 
		Endif 
	ElseIf 'ZZR_TES' $ _xCampo .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_TES")
		SF4->(DbSetOrder(1))
		If !SF4->(MsSeek(FWxFilial("SF4")+_xCpoVld)) 
			Aadd(_aMsg, "Não localizado TES "+_xCpoVld+" para a geração da Nota Fiscal de Remessa !")
			Break 
    	Endif
		/* Conforme Marcelo e Aline Fiscal Anapolis existem casos que não tem limites de dias 
		If !Empty(SF4->F4_TESDV) .And. 	SF4->F4_XPRZRET <= 0
			Aadd(_aMsg, "TES "+_xCpoVld+" possui TES de Devolução, mas não informado Prazo de Retorno na TES, Necessário informar !")
			Break
		Endif
		*/ 
 	ElseIf 'ZZR_MOTIVO' $ _xCampo 
		_xCpoVld 	:= _oModel:GetValue("ZZR_MOTIVO")
		If !Empty(_xCpoVld)
			_aRet := FWGetSX5( _cChaveMotivo, _xCpoVld )  
			If Len(_aRet) == 0   //Localizou no _aRet[3] consta os campos a descrição é no aret[3,4]
				Aadd(_aMsg, "Motivo "+_xCpoVld+" para a geração da Nota Fiscal de Remessa !")
				Break 
			Endif
		Endif	 	
	ElseIf 'ZZR_OBS' $ _xCampo 
		_nPos	:= SuperGetMv("CAOA_NFR12", .F., 10)  //Tamanho minimo campo observação
		_xCpoVld 	:= AllTrim(_oModel:GetValue("ZZR_OBS"))
		If Len(_xCpoVld) < _nPos
			Aadd(_aMsg, "Observação não prenchida e ou não completa, deve possuir no minimo "+AllTrim(STR(_nPos))+" caracteres !")
			Break 
		Endif 
	ElseIf 'ZZR_CHASSI' $ _xCampo //.And. _nOpc <> 3
		_xCpoVld 	:= AllTrim(_oModel:GetValue("ZZR_CHASSI"))  
		//Avalizar Produto 
		_aMsg 		:= fBuscaPrd(/*_cProduto*/, /*_cFabMod*/, _xCpoVld , .T. /*_lMens*/)  //caso não localize ira imprimir a msg
		If Len(_aMsg) > 0 
			Break 
		Endif 
		//VERIFICAR SE O VEÍCULO PODE SER LIBERADO PARA SAIDAS
		_aMsg 		:= FLiberaChassi(_xCpoVld, _nOpc)  //caso não localize ira imprimir a msg
		If Len(_aMsg) > 0 
			Break 
		Endif 
	ElseIf 'ZZR_OPER' $ _xCampo  .And. _nOpc <> 3 //Atualizar numero da TES
		_xCpoVld 	:= _oModel:GetValue("ZZR_OPER")
		//Validar Tipo de Operaçãp
		If Empty( _xCpoVld ) 
			Aadd(_aMsg, "Tipo Operação é Obrigatorio !")
			Break 
		Endif 
		SX5->(DbSetOrder(1)) // X5_FILIAL + X5_TABELA + X5_CHAVE
    	If !SX5->(MsSeek(FWxFilial("SX5") + _cChaveOper + _xCpoVld))		//Tabela DJ é ref operação 
			Aadd(_aMsg, "Tipo de Operacao "+_xCpoVld+" nao localizado !")
			Break
		Endif 
		//Verificar se existe Motivo
		_cMotivo 	:= _oModel:GetValue("ZZR_MOTIVO")
		If Empty(_cMotivo)	
			Aadd(_aMsg, "Necesario preencher campo Motivo para analise da operacao "+_cMotivo+" !")
			Break
		Endif 
    	If !SX5->(MsSeek(FWxFilial("SX5") + _cChaveMotivo + _cMotivo))		//Tabela DJ é ref operação 
			Aadd(_aMsg, "Nao localizado Motivo com codigo "+_cMotivo+" !")
			Break
		Endif 
		//Verificar relacionamento Motixo X Tipo Operação
    	If !SX5->(MsSeek(FWxFilial("SX5") + _cTabela + _cMotivo))		//Tabela DJ é ref operação 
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
			Aadd(_aMsg, "Tipo de Operacao "+_xCpoVld+" não relacionada a ao Motivo "+_cMotivo+" !")
			Break
		Endif 
	ElseIf 'ZZR_FABMOD' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_FABMOD")
		If Empty( _xCpoVld ) 
			Aadd(_aMsg, "Data Fabricacao/ Modelo Obrigatorio preenchimento !")
			Break 
		Endif 
	//Inicialmente será vaidado somente na liberação pois conforme pasado pode não ter valor para determinados envios,  somente não deixar montar nota sem valor	
	ElseIf 'ZZR_VALOR' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_VALOR")
		If _xCpoVld <= 0 
			Aadd(_aMsg, "Valor Veiculo não esta correto !")
			Break 
		Endif 
	ElseIf 'ZZR_CONDPG' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_CONDPG")		
		If Empty( _xCpoVld ) 
			Aadd(_aMsg, "Condicao de pagamento obrigatorio o preenchimento !")
			Break 
		Endif 
		//Vaidação entre a Condição de Pagamento e TES 
		_cRet := FVerCondPg(_oModel)
		If !Empty(_cRet)
			Aadd(_aMsg, _cRet)
			Break
		Endif 
	ElseIf 'ZZR_TPFRET' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_TPFRET")
		If Empty( _xCpoVld ) 
			Aadd(_aMsg, "Tipo de Transporte não informado !")
			Break 
		Endif 
		_cRet 	:= _oModel:GetValue("ZZR_TRANSP")
		If !Empty(_cRet) .And. _xCpoVld $ " S"  
			Aadd(_aMsg, "O Tipo de Frete não permite incluir Transportador !")
			Break
		Endif 
	ElseIf 'ZZR_TRANSP' $ _xCampo  .And. _nOpc <> 3
		_xCpoVld 	:= _oModel:GetValue("ZZR_TRANSP")
		_cRet		:= _oModel:GetValue("ZZR_TPFRET")
		//Validar informação do Tipo de Frete com Transpordados
		If !_cRet $ " S" .And. Empty(_xCpoVld)
			Aadd(_aMsg, "Obrigatório informação do Cod. Transportador !")
			Break
		ElseIf _cRet $ " S" .And. !Empty(_xCpoVld)
			Aadd(_aMsg, "O Tipo de Frete não permite incluir Transportador !")
			Break
		Endif 
		If !Empty( _xCpoVld ) 
			SA4->(DbSetOrder(01))  //A4_FILIAL+A4_COD
			If !SA4->(MsSeek(FwxFilial("SA4")+_xCpoVld))
				Aadd(_aMsg, "Transportador com codigo "+_xCpoVld+" não cadastrada !")
				Break 
			Endif 
		Endif	
	ElseIf 'ZZR_DTRCLI' $ _xCampo  
		_xCpoVld 	:= _oModel:GetValue("ZZR_DTRCLI")
		If !Empty( _xCpoVld ) .And. _xCpoVld < Date()
			Aadd(_aMsg, "Data Retorno do Cliente "+DtoC(_xCpoVld)+" não pode ser menor que a dataAtual !")
			Break 
		Endif	
	ElseIf 'ZZR_CC' $ _xCampo  
		_xCpoVld 	:= _oModel:GetValue("ZZR_CC")
		//Verifica se existe grupo de aprovação para este centro de custo
		If !Empty( _xCpoVld ) .And. !ZFPesqCCSCR(_xCpoVld, @_aMsg)
			Break 
		Endif	
	Endif
	_lRet := .T. 

End  Sequence 
If Len(_aMsg) > 0
	For _nPos := 1 To Len(_aMsg)
		_cMens := AllTrim(_aMsg[_nPos])
		FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
	//oModel:SetErrorMessage("","","","","HELP",_aMsg[_nPos],/*"Selecione outro codigo"*/)
	//	Help(NIL ,NIL, 'Help',NIL, 'Para o Vendedor e Tabela de Comissão digitado ja existe tabela de Comissão cadastrada.', 1, 0 , NIL, NIL, NIL, NIL, NIL, {"Efetuae o processo de Alteração."} )
	Next
	//Gravar msgem na Trilha Solicitação	
	FAtuNFSZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMens)

Endif	
Return _lRet

/*/{Protheus.doc} fValidOK
Função chamada no clique do botão Ok do Modelo de Dados (pós-validação)
@type function
@author 	DAC- Denilso
@since 		04/07/2025
@version 	1.0
@obs 		pode não confirmar o faturamento mas gravara as alterações para no futuro alterar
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

	//Validar se os campos estão preenchido pois devido a uma estratagia de inclusão e alteração nem todos os campos são obrigatorios		
	For _nPos := 1 To Len(_aValid)
		If !FValidPre( _oModelZZR, _aValid[_nPos], _nOpc )
			Break
		Endif 
	Next _nPos
	_lRet       	:= .T.										
End Sequence 
Return _lRet


/*/{Protheus.doc} fValidCommit
Função chamada após validar o ok da rotina para os dados serem salvos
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
	//Ajustar observação da NF para não conter acentos 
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
		/* exemplo para gravação de outros dados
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
		//Gravar msgem na Trilha Solicitação	
		FAtuNFSZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMsg)
	Endif
End Transaction

If _lret .And. _nOpc == MODEL_OPERATION_INSERT
	/* passado para ZFATF#!A
	If !U_ZGENSCR(ZZR->ZZR_NUM, _cTpdocPar, _cGrupoApv, ZZR->ZZR_OBS)
		_cMsg 	:= "Não gerou processo de Aprovacao !"
		Help( ,,"ATENCAO", , _cMsg,1,0)
		//Gravar msgem na Trilha Solicitação	
		FAtuNFSZZR(Tipo, Pedido, Nota, Serie, Chassi, Status, _cMsg)
	Endif
	*/
	If 	Reclock("ZZR",.F.)
		ZZR->ZZR_STATUS := "2"
		ZZR->(MsUnlock())
	Endif

//Quando for alteração podera ser gerada a Nota Fiscal ou não
ElseIf _lret .And.  _nOpc == MODEL_OPERATION_UPDATE
	//função para gerar faturamento quando da alteração
Endif

Return _lRet


//-------------------------------------------------------------------
/*/{Protheus.doc} ZFGatilho
Gatilho para preenchimento descrição Familia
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
		//Achar a quantidade de dias para devolução
		_cEstCli 		:= _aRet[3]
		//no caso de ja estar informado o Usuário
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
				_nQuant		:= If(_nQuant == 0, 1, _nQuant)  //Caso não esteja preenchida quantidade deixar como default 1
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
		If Len(_aRet) > 0   //Localizou no _aRet[3] consta os campos a descrição é no aret[3,4]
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
			_oModel:SetValue("ZZR_DTRFIS"	, DtoC(Space(08)) )
		Endif 	
		_cRet := _oModel:SetValue("ZZR_CF"	, SF4->F4_CF )
	ElseIf 'ZZR_OPER' $ _xCampo  //Atualizar numero da OPERAÇÃO E tes TES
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
				_oModel:SetValue("ZZR_DTRFIS"	, DtoC(Space(08)) )
			Endif 
			_cRet := _cTES
		Endif 
	Endif 	
Return _cRet

/*/{Protheus.doc} ZFATF031NFR
Função responsavel monstrar alçada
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
Função responsavel por criar Solicitação de Remessa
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
Função responsavel por criar NFS de Remessa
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
		Aadd(_aMsg, "Usuario "+RetCodUsr()+" não possui permissão para a geração da Nota Fiscal de Remessa ZFATF031NS !")
		Break
	Endif
	//Verificando  dados
	_oModel:Activate()
	_oModelZZR   	:= _oModel:getmodel('ZZR_MASTER')
	//Valida campos
	If !FValidOK(_nOpc)
		_lRet := .F.    //Não precisa gravar msg a mesma ja é emitida e gracada na gunção FvalidK 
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
	If ZZR->ZZR_STATUS <> '3'
		Aadd(_aMsg,"Registro não esta na etapa de APROVADA, para a geração da Nota Fiscal de Remessa")
		Break 
	Endif 	
	If !FWAlertYesNo( "Confirma a geração da Nota Fiscal de Remessa", 'ZFATF031_MVC' )
		Break 
	Endif 		
	//incia o processo
	FwMsgRun(,{ |_oSay| ZFNFSRem( @_oSay) }, "Selecionando dados", "Aguarde...")  
End Sequence 
Msg := ""
If Len(_aMsg) > 0
	For _nPos := 1 To Len(_aMsg)
		_cMsg += _aMsg[_nPos]+CRLF
	Next 	
Endif 
If !Empty(_cMsg)
	//Atualizar ZZR Solicitação
	FAtuNFSZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMsg)
	FWAlertWarning(_cMsg,"ATENCAO")
Endif

Return Nil

/*/{Protheus.doc} ZFNFSRem
Função responsavel por gerar NFS Remessa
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
	If !ZFGravaCD9( .F.	, "S"	, ZZR->ZZR_CHASSI, ZZR->ZZR_PRODUT )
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
			//Atualizar VV1  gravado neste retorno para depois gravar informaçõesdem SZ1 por exemplo
			_lRet := FAtuNFSVV1("S"	, _cNota, _cSerieNF,  ZZR->ZZR_CHASSI, @_cSerMotor, @_cNumMotor ;
									, @_cRenaVan, @_cVin, @_aMsg, @_oSay)	// Verifica se ja houve entrada do Veículo, Verificando Ativo Imobilizado
		Endif 
		If !_lRet
			DisarmTransaction()
		Endif 
	End Transaction
	_cStatus := If(_lRet,"4","")
	If _lRet  //somente se passou pela atualização
		//Gravar dados Acessorios para nota fiscal	
		ZFGravaCD9( .T.	, "S"	    , ZZR->ZZR_CHASSI, ZZR->ZZR_PRODUT, _cEspecie, _cNota, _cSerieNF ;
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
//Atualizar ZZR Solicitação
FAtuNFSZZR("S", _cNumPed, _cNota, _cSerieNF, ZZR->ZZR_CHASSI, _cStatus, _cMsg)
If !Empty(_cMsg)
	FWAlertWarning(_cMsg,"ATENCAO")
Endif	
//ZRESTPRVMonitor(If(_lRet,"2","1"), /*_cTab*/, ZZR->ZZR_NUM, _cMsg, _dDataIni, _cHsIni, /*_oJson*/, /*_nStatus*/, /*_cStatus,*/ /*_cMens*/ )
Return _lRet


//Criação de Pedido de venda 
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
Local _nOpc			:= 3													As NUMERIC 		//inclusão									
Local _nTam 																As NUMERIC
Local _nPos																	As NUMERIC
Local _lRet 		:= .F. 													As LOGICAL

Begin Sequence 
	_oSay:SetText("Aguarde Gerando Pedidos ... Hora: "+Time() )
	ProcessMessage()

	VV1->(DbSetOrder(2))
	If !VV1->(MsSeek(FwxFilial("ZZR")+ZZR->ZZR_CHASSI))
		Aadd(_aMsg, "Chassi não "+ZZR->ZZR_CHASSI+" não localizado na tabela de Veiculos !")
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
	SA1->(MsSeek(FwXFilial("ZZR")+ZZR->ZZR_CODCLI+ZZR->ZZR_LOJCLI))

	if Empty(_cNatureza)
		If !Empty(GetNewPar("MV_NATVEIS",""))
				_cNatureza := Left(GetNewPar("MV_NATVEIS","")+space(20),TamSX3("C5_NATUREZ")[1])
		Elseif !Empty(SA1->A1_NATUREZ)
			_cNatureza := SA1->A1_NATUREZ
		Else 
			_cNatureza := SC5->(CriaVar("C5_NATUREZ"))
		Endif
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
	Aadd( _aCabSC5, { "C5_TIPOCLI"	, SA1->A1_TIPO   							, Nil } )         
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

	Private lMsErroAuto 	:= .F.	// variável que define que o help deve ser gravado no arquivo de log e que as informações estão vindo à partir da rotina automática.
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
	MSExecAuto({|a, b, c, d| MATA410(a, b, c, d)}, _aCabSC5, _aItens, _nOpc , .F.)
	//Erro no ExecAuto
	If lMsErroAuto
		_aError		:= {}
		_cMsg 	:= "Erro na geração de Pedido para Solicitação  "+ ZZR->ZZR_NUM + CRLF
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


//Liberação do Pedido
//Fazer a liberação dos Pedidos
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
				Aadd(_aMsg, "Pedido "+_cNumPed+" não Liberado Para Faturamento, possui bloqueio de Estoque, operação Abortada "+ CRLF)
				_lRet := .F. 
				Break 
			Endif 
			If !_lCredito 
				Aadd(_aMsg, "Não Libera Pedido "+_cNumPed+" Para Faturamento, possui bloqueio de Credito, Operação Abortada "+ CRLF)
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
		Aadd(_aMsg, "Não localizado Pedido "+_cNumPed+" Para Faturamento ")
		Break
	Endif 
   	SC6->(dbSetOrder(1))
    SC6->(MsSeek(xFilial("SC6")+SC5->C5_NUM))
 
    // Obter os dados de cada item do pedido de vendas liberado para gerar o Documento de Saída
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
		Aadd(_aMsg, "Não foi possivel liberar Pedido "+_cNumPed+" Para Faturamento, o mesmo possui Bloqueio ")
		Break
	Endif 
	// O parametro cSerieId deve ser passado para funcao Sx5NumNota afim de tratar a existencia ou nao do mesmo numero na funcao VldSx5Num do MATXFUNA.PRX
    _lContinua := Sx5NumNota(@_cSerieNF,SuperGetMV("MV_TPNRNFS"),,,,@_cSerieId,dDataBase ) 
	If ! _lContinua
		Aadd(_aMsg, "Não foi possivel verificar serie para o Pedido "+_cNumPed+" Para Faturamento, o mesmo nao sera faturado ")
		Break 
	Endif 

	Private lMsErroAuto 	:= .F.	// variável que define que o help deve ser gravado no arquivo de log e que as informações estão vindo à partir da rotina automática.
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
    //É necessário carregar o grupo de perguntas MT460A, se não será executado com os valores default.
    //Pergunte("MT460A",.F.)
    //SetFunName("MATA461")
    _cNota := MaPvlNfs(  /*aPvlNfs*/       _aPvlDocS,; // 01 - Array com os itens a serem gerados
                       /*cSerieNFS*/       _cSerieNF,;   // 02 - Serie da Nota Fiscal
                       /*lMostraCtb*/      .F.,;       // 03 - Mostra Lançamento Contábil
                       /*lAglutCtb*/       .F.,;       // 04 - Aglutina Lançamento Contábil
                       /*lCtbOnLine*/      .T.,;       // 05 - Contabiliza On-Line
                       /*lCtbCusto*/       .F.,;       // 06 - Contabiliza Custo On-Line
                       /*lReajuste*/       .F.,;       // 07 - Reajuste de preço na Nota Fiscal
                       /*nCalAcrs*/        0,;         // 08 - Tipo de Acréscimo Financeiro
                       /*nArredPrcLis*/    0,;         // 09 - Tipo de Arredondamento
                       /*lAtuSA7*/         .T.,;       // 10 - Atualiza Amarração Cliente x Produto
                       /*lECF*/            .F.,;       // 11 - Cupom Fiscal
                       /*cEmbExp*/         ,;  // 12 - Número do Embarque de Exportação
                       /*bAtuFin*/         ,;      // 13 - Bloco de Código para complemento de atualização dos títulos financeiros
                       /*bAtuPGerNF*/      ,;      // 14 - Bloco de Código para complemento de atualização dos dados após a geração da Nota Fiscal
                       /*bAtuPvl*/         ,;      // 15 - Bloco de Código de atualização do Pedido de Venda antes da geração da Nota Fiscal
                       /*bFatSE1*/         ,; // 16 - Bloco de Código para indicar se o valor do Titulo a Receber será gravado no campo F2_VALFAT quando o parâmetro MV_TMSMFAT estiver com o valor igual a "2".
                       /*dDataMoe*/        ,; // 17 - Data da cotação para conversão dos valores da Moeda do Pedido de Venda para a Moeda Forte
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
		Aadd(_aMsg, "Não foi possivel gerar Nota Fiscal, processo será abortado, não gerando Pedido !")  //Guardo informações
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
Local _cTes			:= ""     												As CHARACTER  	//TES a ser utilizada  para a geração da  Nota 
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
		Aadd(_aMsg, "Usuario "+RetCodUsr()+" não possui permissão para a geração da Nota Fiscal de Remessa ZFATF031NE !")
		Break
	Endif 
	If ZZR->ZZR_STATUS <> "4" .Or. Empty(ZZR->ZZR_NFSREM) //no futuro validar pedido também 
		Aadd(_aMsg, " Status desta Solicitação não permite emissão de Retorno da Nota Fiscal")
		Break
	Endif 
	SF4->(DbSetOrder(1))
	If !SF4->(MsSeek(FWxFilial("SF4")+ZZR->ZZR_TES)) 
		Aadd(_aMsg, "Não localizado TES "+ZZR->ZZR_TES+" para a geração da Nota Fiscal de Retorno")
		Break 
    Endif
	_cTes := SF4->F4_TESDV
	//?Verifica se a TES digitada pode ser utilizada na operacao ?
	If ! MaAvalTes("E",_cTes)
		Break
	Endif 
	SF2->(DbSetOrder(1))
	If !SF2->(MsSeek(FwxFilial("SF2")+ZZR->ZZR_NFSREM+ZZR->ZZR_NFSSER+ZZR->ZZR_CODCLI+ZZR->ZZR_LOJCLI))
		Aadd(_aMsg, "Não localizado Nota Fiscal de Saida "+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" para a geração da Nota Fiscal de Retorno")
		Break 
	Endif 
	_nRegSF2 := SF2->(Recno())
	
	//F2_FIMP Campo responsavel por identificar o status da transmissao do documento eletronico transmitido a SEFAZ. 
	//Os possiveis status sao: "[Em Branco]" = NF Nao transmitida; "T" = NF Transmitida; "S" = NF Autorizada; "D" = NF Uso Denegado; "N" = NF Nao Autorizado;
	_lRet := SF2->F2_FIMP  == "S"
	iF !_lRet
		Aadd(_aMsg, "Nota Fiscal de Saida "+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" de Remessa não foi Autorizada SEFAZ, não é posivel fazer retorno")
		Break 
	Endif 
	If !FWAlertYesNo( "Confirma a geração da Retorno da Nota Fiscal Remessa", 'ZFATF031_MVC' )	
		Break 
	Endif

	FwMsgRun(,{ |_oSay| ZFCriaNFE( _nOpc, _nRegSF2, @_oSay) }, "Selecionando dados para geração de Retorno", "Aguarde...")  
	SF2->(DbGoto(_nRegSF2))
	//Verifica se nao ha mais saldo para devolucao
	If SF2->F2_FLAGDEV <> "1"
		Aadd(_aMsg,"Não Foi possivel criar Nota de Devolução referente Nota Fiscal de Saida "+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" para a geração da Nota Fiscal de Retorno")
		Break 
	Endif 
	//LOCALIZAR A NOTA EMITIDA 
	//D1_FILIAL+D1_NFORI+D1_SERIORI+D1_FORNECE+D1_LOJA 
	//If !SD1->(DbSeek(FWxFilial("SD1")+SF2->F2_DOC+SF2->F2_SERIE))	
	//	Aadd(_aMsg,"Não Foi localizada Nota de Devolução referente Nota Fiscal de Saida "+SF2->F2_DOC+" - "+SF2->F2_SERIE+" para a geração da Nota Fiscal de Retorno")
		//Avaliar esta situção, a pesquisa do fornecedor se acrescentada desejavel que seja pelo CNPJ cliente e fornecedor
	//Endif 
	_cNota 		:= SF1->F1_DOC
	_cSerieNF	:= SF1->F1_SERIE
	_cStatus 	:= "5"					//Se deu certo atualizar Status 
	_cEstadoVei	:= "0"
	Aadd(_aMsg, "Emitida nota Fiscal de Entrada "+Alltrim(SF1->F1_DOC)+"-"+Alltrim(SF1->F1_SERIE)+", retorno para o Chassi "+AllTrim(ZZR->ZZR_CHASSI)+" Usuario "+RetCodUsr()+" em "+DtoC(Date())+" "+" as "+SubsTr(Time(),1,5) )  
	_lRet := FAtuNFSVV1("E", _cNota, _cSerieNF, ZZR->ZZR_CHASSI, @_cSerMotor, @_cNumMotor, @_cRenaVan, @_cVin, @_aMsg, @_oSay)	// Verifica se ja houve entrada do Veículo, Verificando Ativo Imobilizado

	If SF1->F1_FORMUL == "S"  //Formulario Proprio
		ZFGravaCD9( .T.	,"E"	, ZZR->ZZR_CHASSI, ZZR->ZZR_PRODUT, SF1->F1_ESPECIE, _cNota, _cSerieNF ;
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
//Atualizar ZZR Solicitação
FAtuNFSZZR("E", /*_cNumPed*/, _cNota, _cSerieNF, ZZR->ZZR_CHASSI, _cStatus,_cMsg)
If !Empty(_cMsg)
	FWAlertWarning(_cMsg,"ATENCAO")
Endif
Return _lRet



//Geração Retorno pelo Padrão
Static Function ZFCriaNFE( _nOpc, _nRegSF2, _oSay)
	
	SF2->(DbGoto(_nRegSF2))
	_oSay:SetText("Aguarde Preparando Nota Fiscal de Entrada ... Hora: "+Time() )
	ProcessMessage(.T.)
	A103ProcDv("SF2",/*NREG*/,_nOpc,.F. /*lCliente*/,SF2->F2_CLIENTE,SF2->F2_LOJA,SF2->F2_DOC+SF2->F2_SERIE, .T./*lFlagDev*/)
Return Nil 

//Atualização VV1 na emissão da Nota de Saida/Entrada
Static Function	FAtuNFSVV1(_cTipoNota, _cNota, _cSerieNF, _cChassi, _cSerieMotor, _cNumMotor;
							, _cRenaVan, _cVin, _aMsg, _oSay)	// Verifica se ja houve entrada do Veículo, Verificando Ativo Imobilizado
Local _lRet			:= .F. 															As Logical 
Local _cCodProp		:= ZZR->ZZR_CODCLI												As CHARACTER
Local _cLojaProd	:= ZZR->ZZR_LOJCLI												As CHARACTER

Default _cNota 		:= "" 

Begin Sequence 
	If ValType(_oSay) == "O"
		_oSay:SetText("Atualizando movimentação Veiculo Nota "+_cNota+" ... Hora: "+Time() )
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
	VV1->VV1_FILSAI := cSFilMov // Filial de Saida  fILIAL DA ULTIMA MOVIMENTAÇÃO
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


//Atualização VV1 na emissão da Nota de Saida
Static Function	FAtuNFSZZR(_cTipoDoc, _cNumPed, _cNota, _cSerieNF, _cChassi, _cStatus, _cMsg)	// Verifica se ja houve entrada do Veículo, Verificando Ativo Imobilizado
Local _cObs			:= ""				As CHARACTER

Default _cNumPed	:= ""
Default _cNota		:= ""
Default _cSerieNF	:= ""
Default _cStatus 	:= ""

Begin Sequence 
    If !RecLock('ZZR', .F.)
		FWAlertWarning( "Não foi possivel Atualizar a Solicitação referente dados da Nota "+_cNota ,"ATENCAO" )
		_lRet := .F. 
		Break
	Endif 
	_cObs := DtoC(Date())+" "+SubsTr(Time(),1,5)+ CRLF+_cMsg
	If _cTipoDoc == "S" 		//Saida
		ZZR->ZZR_PEDIDO		:= If(!Empty(_cNumPed)	, _cNumPed	, ZZR->ZZR_PEDIDO) 
		ZZR->ZZR_NFSREM 	:= If(!Empty(_cNota)  	, _cNota  	, ZZR->ZZR_NFSREM)
		ZZR->ZZR_NFSSER		:= If(!Empty(_cSerieNF)	, _cSerieNF	, ZZR->ZZR_NFESER)
		ZZR->ZZR_NFSEMI		:= If(!Empty(_cNota)	, Date()	, ZZR->ZZR_NFSEMI)
	ElseIf _cTipoDoc == "E" 		//Saida
		ZZR->ZZR_NFERET		:= If(!Empty(_cNota)  	, _cNota  	, ZZR->ZZR_NFERET)
		ZZR->ZZR_NFESER		:= If(!Empty(_cSerieNF)	, _cSerieNF	, ZZR->ZZR_NFESER)
		ZZR->ZZR_NFEEMI		:= If(!Empty(_cNota)	, Date()	, ZZR->ZZR_NFEEMI)
	Endif
	ZZR->ZZR_STATUS 		:= If(!Empty(_cStatus),_cStatus, ZZR->ZZR_STATUS) 			//Status da operação atual
	ZZR->ZZR_OBSMOV 		:= Upper(_cObs) + CRLF + AllTrim(ZZR->ZZR_OBSMOV)
	ZZR->(MsUnlock())	
	_lRet := .T.	
End Sequence 
Return _lRet



/*/{Protheus.doc} U_ZFT031NC
Função responsavel por Cancelar Solicitação Digitada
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
		Aadd(_aMsg, "Usuario "+RetCodUsr()+" não possui permissão para a geração da Nota Fiscal de Remessa ZFATF031CA !")
		Break
	Endif 
	_lCancela := .F.
	//Comente se não tiver a devolução
	If ZZR->ZZR_STATUS == "7" 
		Aadd(_aMsg,"Registro não pode ser cancelado foi Rejeitado, Solicitação "+ZZR->ZZR_NUM+" !")
	ElseIf ZZR->ZZR_STATUS == "8" 
		Aadd(_aMsg,"Registro ja cancelado, Solicitação "+ZZR->ZZR_NUM+" !")
	ElseIf !Empty(ZZR->ZZR_NFERET)
		Aadd(_aMsg, "Localizado Nota Fiscal de Retorno "+ZZR->ZZR_NFERET+" - "+ZZR->ZZR_NFESER+" não sera efetuado cancelamento")
	//Caso teha nota de Remessa avaliar o Status como a mesma esta	
	ElseIf !Empty(ZZR->ZZR_NFSREM)
		//F2_FIMP Campo responsavel por identificar o status da transmissao do documento eletronico transmitido a SEFAZ. 
		//Os possiveis status sao: "[Em Branco]" = NF Nao transmitida; "T" = NF Transmitida; "S" = NF Autorizada; "D" = NF Uso Denegado; "N" = NF Nao Autorizado;
		SF2->(DbSetOrder(1))
		If !SF2->(MsSeek(FwxFilial("SF2")+ZZR->ZZR_NFSREM+ZZR->ZZR_NFSSER+ZZR->ZZR_CODCLI+ZZR->ZZR_LOJCLI))
			Aadd(_aMsg, "Não localizado Nota Fiscal de Saida Remessa "+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" para cancelamento")
		ElseIf SF2->F2_FIMP == "D"  //Denegada pode ser apagada 
			Aadd(_aMsg, "Nota Fiscal de Saida Remessa"+ZZR->ZZR_NFSREM+" - "+ZZR->ZZR_NFSSER+" possui Status Denegada, ela será apagada !")
			_lCancela  := .T.
		Else 
			Aadd(_aMsg, "Não permitido cancelar processo nesta fase !")
		Endif 
	ElseIf ZZR->ZZR_STATUS $ " 0123" .And. Empty(ZZR->ZZR_NFSREM)  .And. Empty(ZZR->ZZR_NFERET)
		_lCancela := .T.	
	Else 
		Aadd(_aMsg, "Não permitido cancelar processo nesta Status "+ZZR->ZZR_STATUS+" !")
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
			_cMens := "Solicitação "+ZZR->ZZR_NUM+" Cancelada pelo Usuario  "+RetCodUsr()+" Em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
			Aadd(_aMsg, _cMens)
			ZZR->(MsUnlock())
		Else 
			_cMens := "Não foi possivel bloquear registro para cancelar Solicitação "+ZZR->ZZR_NUM+" !"
			Aadd(_aMsg, _cMens)
			_lCancela := .F.
		Endif
		If !_lCancela
			DisarmTransaction()
		Endif 
	End Transaction

End Sequence
//prepara inofrmações
_cMens := ""
If Len( _aMsg )
	For _nPos := 1 To Len(_aMsg)
		_cMens += _aMsg[_nPos] + CRLF	
	Next 
Endif 	
If !_lCancela .And. Empty(_cMens)
	_cMens := "Não foi possivel cancelar registro, comunicar ADM Sistemas !"
Endif 

If RecLock('ZZR', .F.)
	ZZR->ZZR_OBSMOV += CRLF + Upper(_cMens)
	ZZR->(MsUnLock())
Endif 
If !Empty(_cMens)
	FWAlertWarning( _cMens,"ATENCAO")
Endif
Return Nil 	


/*/{Protheus.doc} fBuscaPrd
Função responsavel por Localizar chassi e retornar dados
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
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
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
		_cMens := "Não localizado chassi "+_cChassi
		Break
	EndIf	

	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSB1 == 0
		_cMens := "Não localizado produto com codigo "+_cCodProd
		Break
	EndIf	
	SB1->(DbGoto((_cAliasPesq)->NREGSB1))
	_cCodProd := SB1->B1_COD

	If !AllTrim(SB1->B1_GRUPO) $ _cGrupo
		_cMens := "Produto "+_cCodProd+" não permitido emissao Solicitacao de Remessa !"
		Break
	Endif 
	If SB1->B1_MSBLQL == "1"
		_cMens := "Produto "+_cCodProd+" esta bloqueado !"
		Break
	Endif 
	//Tratar Armazem
	If (_cAliasPesq)->NREGSB2 == 0
		_cMens := "Não localizado Armazem "+_cArmazemPad+" do Produto "+_cCodProd+" !"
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
			_cMens :=  "Chassi "+_cChassi+" não localizado !"
			Break
		Endif 
		//Atualiza Ano de Fabricação
		_cFabMod := VV1->VV1_FABMOD
	Endif
	_nValUnit 	:= FBuscaTab(_cCodProd, _cFabMod) 		//SB2->B2_CM1
	_nSaldo 	:= SB2->(SaldoSB2())

	AADD( _aRet, _cCodProd)		//01- codigo produto 
	AADD( _aRet, SB1->B1_DESC)	//02- Descrição Produto
	AADD( _aRet, _nValUnit)	  	//03- valor
	AADD( _aRet, _nSaldo)	  	//04- qunatidade em estoque
	AADD( _aRet, SB1->B1_PESO)	//05- peso produto
	AADD( _aRet, _cArmazemPad)	//06- Armazem Padrão
	AADD( _aRet, _cFabMod)		//07- Armazem Padrão
	
End Sequence
//no caso de controlar mensagem é que esta somente validando o retorno passa a ser diferente de gatilho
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
	//Sem a identificação do ano não tem como localizar valores
	If Empty(_cFabMod)
		Return _nPrecoTab
	Endif 
	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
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
Função responsavel por retornar proximo numero de solicitação
@type function
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		Se não informado _cCamoo Retorna todos os campos da SM0 do grupo e filial logados no sistema
/*/
Static Function ZFNumZZR()
Local _cAliasPesq  	:= GetNextAlias()								As CHARACTER
Local _cNumRemessa 	:= ""											As CHARACTER
Local _cNum			:= ZZR->(StrZero(0,TamSX3("ZZR_NUM")[1]))		As CHARACTER
	ZZR->(DbSetOrder(1))
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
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
_cStatus 1=Aprovado 	2=Aprovado Alçada  3=Reprovado   5=Estorno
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
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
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
	//Deixa estornar por exemplo atá a faze de aprovada a solicitação, caso contrario não deixa alterar processo de aprovação
	If !ZZR->ZZR_STATUS $ " 0123"
		FWAlertWarning("Não permitido Alterar processo nesta fase !","ATENCAO")
		Break  
	Endif

	//Retornar verdadeiro nesta situação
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
		_cObsAprv 		+= "Liberado Alçada pelo Aprovador "+RetCodUsr()+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
		ZZR->ZZR_DTAPRV	:= Date()
		ZZR->ZZR_HRAPRV	:= SubsTr(Time(),1,5)
		//ZZR->ZZR_DTLIB	:= Date()
		//ZZR->ZZR_HRLIB	:= SubsTr(Time(),1,5)
		If ZZR->(FieldPos("ZZR_OBSMOV")) > 0
			ZZR->ZZR_OBSMOV 	:= 	Upper(_cObsAprv) + CRLF + AllTrim(ZZR->ZZR_OBSMOV) 
		Endif 	  
		//ZZR->ZZR_STATUS := "3"
	ElseIf _cStatus == "2"   //Parcial
		_cObsAprv 		+= "Liberado Alçada pelo Aprovador "+RetCodUsr()+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
		ZZR->ZZR_DTAPRV	:= Date()
		ZZR->ZZR_HRAPRV	:= SubsTr(Time(),1,5)
		//ZZR->ZZR_DTLIB	:= DtoC(Space(08))
		//ZZR->ZZR_HRLIB	:= Space(05)
		If ZZR->(FieldPos("ZZR_OBSMOV")) > 0
			ZZR->ZZR_OBSMOV 	:= 	Upper(_cObsAprv) + CRLF + AllTrim(ZZR->ZZR_OBSMOV) 
		Endif 
	ElseIf _cStatus == "3"    //Rejeitado
		_cObsAprv 		+= "Não Aprovado, cod Aprovador "+RetCodUsr()+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
		ZZR->ZZR_DTAPRV	:= Date()
		ZZR->ZZR_HRAPRV	:= SubsTr(Time(),1,5)
		//ZZR->ZZR_DTLIB	:= DtoC(Space(08))
		//ZZR->ZZR_HRLIB	:= Space(05)
		If ZZR->(FieldPos("ZZR_OBSMOV")) > 0
			ZZR->ZZR_OBSMOV 	:= 	Upper(_cObsAprv) + CRLF + AllTrim(ZZR->ZZR_OBSMOV) 
		Endif 
		ZZR->ZZR_STATUS := "7"
		ZFAT31ESol( ZZR->(RecNo()), .T. /*_lRejeitado*/)  //Enviar Email para o Solicitante 

	Endif
	ZZR->(MsUnlock()) 
	_lRet := .T.
End Sequence  

ZZR->(DbGoto(_nRegZZR))
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet 

//Verificar se para Centro de Custo tenho Alçada
Static Function ZFPesqCCSCR( _cCCusto, _aMsg )
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _lRet 		:= .T. 

	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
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
	if (_cAliasPesq)->(Eof()) .OR. (_cAliasPesq)->NREGSAL
		Aadd(_aMsg, "Não existe cadastro para Aprovadores neste centro de Custo "+ _cCCusto)
		_lRet := .F. 
	Endif 
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
Endif
Return _lRet 






/////////////////////////////////////////////////////////////////////
/*/{Protheus.doc} U_ZFAT31ES
Envia E-mail para Aprovação 
_cStatus 1=Aprovado 	2=Aprovado Alçada  3=Reprovado   5=Estorno
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		
/*/
Function U_ZFAT31ES(_cTipodoc, _cNumDoc, _cCodProd, _cAssunto, _nRegDoc, _lAprovado, _lRejeitado)
Local _cStatus                                                                                  As CHARACTER            
Local _cNomeAprov                                                                               As CHARACTER            
Local _cMens																					As CHARACTER
Local _cAliasPesq  	:= GetNextAlias()															As CHARACTER
Local _cObs 																					As CHARACTER
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))								As CHARACTER

Local _lMens        := IsBlind()                                                                As LOGICAL
//Local _lEnviado     := .F.                                                                      As LOGICAL

Local _aStatus      := {"","Bloqueado","Em Aprovação","Aprovado","Reprovado","Aprov. Usuario"}  As ARRAY
Local _aMsg			:= {}																		As ARRAY
Local _aArea        := GetArea()
Local _aAreaSCR     := SCR->(GetArea())
Local _aAreaZZR     := ZZR->(GetArea())
Local _aMens        := {}                                                                       As ARRAY     

Local _nRegSCR                                                                                  As NUMERIC
Local _nPos                                                                                     As NUMERIC            


Default _cTipodoc   := ""
Default _cNumDoc    := ""
Default _cAssunto   := "APROVACAO ALCADAS SOLICITACAO REMESSA DE VEICULO "+_cNumDoc
Default _nRegZZR    := 0
Default _lRejeitado	:= .F. 

Begin sequence
    //Informação não pode deixar de Existir
    If Empty(_cTipodoc) .Or. Empty(_cNumDoc)
	    Aadd(_aMens, "Problemas com Parametros do envio alçadas para a Solicitação "+_cNumDoc+", comunicar ADM SISTEMAS !")  
        Break
    Endif 

  	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	ISNULL( SCR.R_E_C_N_O_, 0)  AS  NREGSCR
		FROM  	%Table:SCR% SCR
		WHERE 	SCR.%notDel% 
			AND SCR.CR_FILIAL 	= %xFilial:SCR%
			AND SCR.CR_NUM		= %Exp:AllTrim(_cNumDoc)%
			AND SCR.CR_TIPO		= %Exp:_cTipodoc%	
			AND SCR.CR_DATALIB 	= ' '
        ORDER BY SCR.CR_NIVEL 
	EndSql
	//        ORDER BY SCR.CR_NIVEL DESC
    //If (_cAliasPesq)->(Eof())
	    //Aadd(_aMens, "Não localizado alçadas para a Solicitação "+_cNumDoc)  //deixar help padrão
        //Break
    //Endif  
    //Caso loclizou SCR verificar ZZR
    If  _nRegDoc == 0
        If !Empty(ZZR->ZZR_NUM) .And. AllTrim(ZZR->ZZR_NUM) == AllTrim(_cNumDoc)
            _nRegDoc    := ZZR->(Recno())
        ElSeif !Empty(ZZR->ZZR_NUM) .And. ZZR->(MsSeek(FwXFilial("ZZR")+AllTrim(_cNumDoc)))
            _nRegDoc    := ZZR->(Recno())
        Endif 
    Endif 

	If _lRejeitado 
		ZFAT31ESol( _nRegDoc, _lRejeitado)  //Enviar Email para o Solicitante 
		Break
	//Caso não tenha mais itens a serem aprovados enviar e-mail para solicitante e sair
	ElseIf (_cAliasPesq)->(Eof()) .And. !Empty(ZZR->ZZR_DTLIB)
		ZFAT31ESol( _nRegDoc )  //Enviar Email para o Solicitante 
		Break
	Endif 

    ZZR->(DbGoto(_nRegDoc))
    If Empty(_cCodProd)
        _cCodProd := ZZR->ZZR_PRODUT
    Endif     

	VV1->(DbSetOrder(2))
	SB1->(DbSetOrder(1))
	SA1->(DbSetorder(1))
	SX5->(DbSetOrder(1)) // X5_FILIAL + X5_TABELA + X5_CHAVE

    _aMsg := {}
	//verificar por niveis, caso sejam todos iguais a zero enviará todos os workflows caso não enviará somente o primeiro e no retorno deverá tratar os demais
    While (_cAliasPesq)->(!Eof())
        // Configuracao padrao MATA097 Aprovacao de Compras:
        // Para o tipo de WF == "PC"
        // CR_STATUS== "01" Bloqueado p/ sistema (aguardando outros niveis)
        // CR_STATUS== "02" Aguardando Liberacao do usuario
        // CR_STATUS== "03" Pedido Liberado pelo usuario
        // CR_STATUS== "04" Pedido Bloqueado pelo usuario
        // CR_STATUS== "05" Pedido Liberado por outro usuario
        SCR->(DbGoto((_cAliasPesq)->NREGSCR))
        _cStatus := _aStatus[ Val(SCR->CR_STATUS)+1 ] //Somo mais um para não dar erro se estiver zerado
        //Usuarios liberados para envio de workflow
        //If SCR->CR_STATUS == "02"  .And. Empty(SCR->CR_XSOLIC) //Implementado quando enviado o WF Atualizar campo CR_XSOLIC no caso de Envio de Remessa 
        _nRegSCR    := SCR->(Recno())  //Garantir a atualização da alçada
        _cNomeAprov := Upper(AllTrim(FwGetUserName(SCR->CR_USER))) //Retorna o nome completo do usuário  __cUserId
        _cEmails    := AllTrim(UsrRetMail(SCR->CR_USER))
		_cNivel 	:= SCR->CR_NIVEL  //Caso estejam no mesmo nivel
		//Coleta dados para envio		
		_aMsg := ZFAT31ETEX( .F., _nRegDoc, _nRegSCR)
        //If Empty(SCR->CR_XSOLIC) //Implementado quando enviado o WF Atualizar campo CR_XSOLIC no caso de Envio de Remessa 
        lEnviado := ZFAT31ENSR( SCR->CR_USER, _aMsg, AllTrim(SCR->CR_NUM), _cCodProd, _cAssunto, _cEmails, /*_cEMailCopia*/, /*_aAnexos*/,  _lMens)
        //Atualizar SCR e ZZZR 
        If lEnviado
            SCR->(DbGoto(_nRegSCR))
	        If SCR->(RecLock("SCR",.F.))
                SCR->CR_XSOLIC 	:= SCR->CR_USER
				SCR->CR_STATUS  := '02'
                SCR->(MsUnlock())
            Endif
            If _cTipodoc $ _cTpdocPar
                ZZR->(DbGoto(_nRegDoc))
	            If ZZR->(RecLock('ZZR',.F.))
		            _cObs 	:= "Enviado e-mail Alçada para o Aprovador "+SCR->CR_USER+" "+_cNomeAprov+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
                    ZZR->ZZR_USUAPR 	:= SCR->CR_USER  //SCR->CR_APROV
					If ZZR->(FieldPos("ZZR_OBSMOV")) > 0
		            	ZZR->ZZR_OBSMOV 	    := Upper(_cObs) + CRLF + AllTrim(ZZR->ZZR_OBSMOV) 
					Endif 
					ZZR->(MsUnlock())
                Endif 
            Endif 
        Else  //Caso não consiga enviar
            If _cTipodoc $ _cTpdocPar 
                ZZR->(DbGoto(_nRegDoc))
	            If ZZR->(RecLock('ZZR',.F.))
		            _cObs 	:= "Não foi possivel enviar e-mail para "+_cEmails+", referente  Alçada Aprovador "+SCR->CR_USER+" "+_cNomeAprov+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
                    ZZR->ZZR_USUAPR 	:= SCR->CR_USER
		            //ZZR->ZZR_OBS 	    := _cObs + CRLF + AllTrim(ZZR->ZZR_OBS) 
					If ZZR->(FieldPos("ZZR_OBSMOV")) > 0
		            	ZZR->ZZR_OBSMOV 	    := Upper(_cObs) + CRLF + AllTrim(ZZR->ZZR_OBSMOV) 
					Endif 	
					ZZR->(MsUnlock())
                Endif 
            Endif 
        Endif 
        (_cAliasPesq)->(DbSkip()) 
		//Caso estejam no mesmo nivel Sair envia para Cada Aprovador
		SCR->(DbGoto((_cAliasPesq)->NREGSCR))
		If _cNivel 	<> SCR->CR_NIVEL  
			Exit
		Endif	
    Enddo
End Sequence 

If Len(_aMens) > 0
	_cMens := ""
	For _nPos := 1 To Len(_aMens)
		_cMens += CRLF+ _aMens[_nPos]
	Next 
	If _lMens 
		FWAlertWarning(_cMens,"ATENCAO")
	Endif 
	//Gravar msgem na Trilha Solicitação	
	FAtuNFSZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMens)
    U_ZGenConOut("ZFATF031 "+_cMens,"ZFATF031-Email")
Endif 
	
RestArea( _aAreaZZR )
RestArea( _aAreaSCR )
RestArea( _aArea )
If Select((_cAliasPesq)) <> 0
    (_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return Nil



//Envia E-mail para Solicitante
Static Function	ZFAT31ESol( _nRegZZR, _lRejeitado)   //Enviar Email para o Solicitante 
Local _aMsg 													As ARRAY
Local _lEnviado													As LOGICAL
Local _lAprovado := .T.											As LOGICAL
Local _cAssunto													As CHARACTER
Local _cEmails													As CHARACTER
Local _cObs														As CHARACTER
Local _lMens 	:= IsBlind()                                	As LOGICAL

Default _nRegZZR	:= 0
Default _lRejeitado := .F. 

	If !_lRejeitado
		_cAssunto   := "APROVADA SOLICITACAO REMESSA DE VEICULO "+ZZR->ZZR_NUM+" EM "+DtoC(ZZR->ZZR_DTLIB)+" "+ZZR->ZZR_HRLIB 
	Else 
		_cAssunto   := "REJEITADO SOLICITACAO REMESSA DE VEICULO "+ZZR->ZZR_NUM+" EM "+DtoC(Date())+" "+SubsTr(Time(),1,5) 
		_lAprovado  := .F. 
	Endif 
	ZZR->(DbGoto(_nRegZZR))
    _cEmails    := AllTrim(UsrRetMail(ZZR->ZZR_USUSOL))
	//Gravar msgem na Trilha Solicitação	
	//FAtuNFSZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cMens)
	If !Empty(_cEmails)
		_aMsg := ZFAT31ETEX( _lAprovado, _nRegZZR, /*_nRegSCR*/, _lRejeitado)
    	_lEnviado := ZFAT31ENSR( ZZR->ZZR_USUSOL, _aMsg, AllTrim(ZZR->ZZR_NUM), ZZR->ZZR_PRODUT, _cAssunto, _cEmails, /*_cEMailCopia*/, /*_aAnexos*/,  _lMens)
	Else 
		_lEnviado := .F. 
    	_cEmails    := ZZR->ZZR_USUSOL  //Acrescento codigo para gerar informação
	Endif 
	If ZZR->(RecLock('ZZR',.F.))
	    _cObs 	:= If(_lEnviado, "Enviado","Não foi possivel enviar")+"  e-mail para "+_cEmails+", referente  Aprovacao de Envio Remessa "+ZZR->ZZR_NUM+ " em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)
		If ZZR->(FieldPos("ZZR_OBSMOV")) > 0
	    	ZZR->ZZR_OBSMOV 	    := Upper(_cObs) + CRLF + AllTrim(ZZR->ZZR_OBSMOV) 
		Endif 	
		ZZR->(MsUnlock())
    Endif 

Return Nil


//Preparar Testo para envio
Static Function	ZFAT31ETEX( _lAprovada, _nRegZZR, _nRegSCR, _lRejeitado)   //Enviar Email para o Solicitante 
Local _aMsg			:= {}				As ARRAY
Local _cObs								As CHARACTER
Local _cCorExt							As CHARACTER
Local _cNumDoc							As CHARACTER
Local _cUsuAprov	:= ""				As CHARACTER
Local _cNomeAprov	:= ""				As CHARACTER
Local _cChaveMotivo	:= AllTrim(SuperGetMv('CAOA_NFR11',.F.,"SR"))	        As CHARACTER

Default _lAprovada  := .F. 
Default _nRegZZR 	:= 0
Default _nRegSCR	:= 0
Default _lRejeitado := .F. 

Begin Sequence 
	If 	_nRegZZR == 0  //erro não pode acontecer
		Break 
	Else 
		ZZR->(DbGoto(_nRegZZR))
		_cUsuAprov := ZZR->ZZR_USUAPR
	Endif 	
	If _nRegSCR > 0
		SCR->(DbGoto(_nRegSCR))
		_cUsuAprov 	:= SCR->CR_USER
	ElseIf AllTrim(SCR->CR_NUM) = AllTrim(ZZR->ZZR_NUM)
		_cUsuAprov 	:= SCR->CR_USER
	Endif 
	_cNumDoc := ZZR->ZZR_NUM
	_cNomeAprov := Upper(AllTrim(FwGetUserName(_cUsuAprov))) //Retorna o nome completo do usuário  __cUserId

    //If Empty(SCR->CR_XSOLIC) //Implementado quando enviado o WF Atualizar campo CR_XSOLIC no caso de Envio de Remessa 
	VV1->(MsSeek(FwXFilial("VV1")+ZZR->ZZR_CHASSI))
	VV2->(MsSeek(FwxFilial("Vv2")+VV1->VV1_CODMAR+VV1->VV1_MODVEI+VV1->VV1_SEGMOD))
	SB1->(MsSeek(FWxFilial("SB1")+ZZR->ZZR_PRODUT))
	SA1->(MsSeek(FWxFilial("SB1")+ZZR->ZZR_CODCLI+ZZR->ZZR_LOJCLI))
    SX5->(MsSeek(FWxFilial("SX5") + _cChaveMotivo +ZZR->ZZR_MOTIVO ))		//Tabela DJ é ref operação 
	_cObs 		:= ZZR->ZZR_OBS + CRLF
	_cCorExt	:= AllTrim( GetAdvFVal("VVC","VVC_DESCR",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") )
	If _lRejeitado
        Aadd(_aMsg, "SOLICITACAO REJEITADA: "			+_cNumDoc) 
	ElseIf _lAprovada
    	Aadd(_aMsg, "SOLICITACAO APROVADA : "			+_cNumDoc) 
	Else 
        Aadd(_aMsg, "SOLICITACAO AGUARDANDO APROVAÇÃO: "+_cNumDoc) 
	Endif 
    Aadd(_aMsg, "DATA DA SOLICITACAO: "			+ Dtoc(ZZR->ZZR_DTINC)+ " " + ZZR->ZZR_HRINC) 
	Aadd(_aMsg, "SOLICITANTE: "					+ ZZR->ZZR_USUSOL+"-"+Upper(AllTrim(FwGetUserName(ZZR->ZZR_USUSOL))))  
	Aadd(_aMsg, "VEICULO: "						+ ZZR->ZZR_CHASSI+" - "+AllTrim(SB1->B1_DESC)+"     "+_cCorExt )
	Aadd(_aMsg, "MODELO: "						+ VV2->VV2_DESMOD+" ANO/MODELO "+TransForm(ZZR->ZZR_FABMOD, "@R 9999/9999")  )
    Aadd(_aMsg, "DESTINADO AO CLIENTE: "		+ ZZR->ZZR_CODCLI+"-"+ZZR->ZZR_LOJCLI+" "+AllTrim(SA1->A1_NOME)+" "+AllTrim(SA1->A1_END)+" "+AllTrim(SA1->A1_MUN)+"-"+AllTrim(SA1->A1_EST)   )   
	Aadd(_aMsg, "JUSTIFICATIVA: "				+ AllTrim(Upper(_cObs))) 
	Aadd(_aMsg, "MOTIVO := "					+ AllTrim(Upper(SX5->X5_DESCRI)))
	//If !_lAprovada .And. AllTrim(SCR->CR_NUM) = AllTrim(ZZR->ZZR_NUM) 
    Aadd(_aMsg, "APROVADOR RESPONSAVEL "	+ _cUsuAprov+"-"+_cNomeAprov )   
	//Endif 
End Sequecne 
Return _aMsg

/*/{Protheus.doc} FLiberaChassi
Função validar chassi veiculo VV1
@type function
@author 	DAC- Denilso
@since 		04/07/2025
@version 	1.0
@obs 		SE A ULTIMA ENTRADA FOR UMA REMESSA/CONSIGNACAO >DE< TERCEIROS NAO REALIZAR
 			NENHUMA SAIDA A NAO SER O RETORNO DESSA REMESSA/CONSIGNACAO
			EXISTEM CASOS EM QUE EH POSSIVEL REALIZAR UMA SAIDA POR REMESSA PARA OUTRA FILIAL ENTÃO
			É POSSIVEL FAZER SAÍDA POR REMESSA QUANDO A ULTIMA MOVIMENTAÇÃO FOR UMA ENTRADA POR REMESSA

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

	//Ira verifica se o chassi possui nota de remessa e se o mesmo não foi devolvido com a nota de Retorno
	//Avaliar posteriormente se fazer validações na SF2 e VVF
	If _nOpc == 3
		_cWhere  += " AND ZZR.ZZR_STATUS	NOT IN ('5','7','8') "  //Finalizado, rejeitado e cancelado
	Else	
		_cWhere  += " AND ZZR.ZZR_NFSREM	<> ' ' "
		_cWhere  += " AND ZZR.ZZR_NFERET  	=  ' ' "
	Endif 
   _cWhere := "%"+_cWhere+"%"

	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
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
			Aadd(_aMsg, "Chassi "+_cChassi+" Esta Informado na Solicitação "+(_cAliasPesq)->ZZR_NUM+" !")
		Else 	
			Aadd(_aMsg, "Chassi "+_cChassi+" possui Nota de Remessa "+(_cAliasPesq)->ZZR_NFSREM+" em aberto !")
		Endif 
		Break
	EndIf	

	VV1->(DBSetOrder(2))	//VV1_FILIAL+VV1_CHASSI
 	If !VV1->(MsSeek(FwxFilial("VV1")+_cChassi)) 
		Aadd(_aMsg, "Chassi "+_cChassi+" não localizado !")
		Break
	Endif 

	// Verifica se ja houve entrada do Veículo, Verificando Ativo Imobilizado
	If !VV1->VV1_IMOBI == "1" .and. Empty(VV1->VV1_SITVEI) // não Ativo OU Ativo e não Saída por Venda
		Aadd(_aMsg, "Chassi "+_cChassi+" não diponivel para saida de Veículos !")
		Break
	Endif 

	// Verifica se a filial é a mesma do Veículo
	If !Empty(VV1->VV1_FILENT) .and. Alltrim(VV1->VV1_FILENT) <> Alltrim(cFilAnt)
		Aadd(_aMsg, "Filial do Veículo com Chassi "+_cChassi+" não é a mesma de emissão !")
		Break 
	Endif
	//Caso seja inclusão não verificar saldos
	If _nOpc == 3 
		_lRet := .T. 
		Break
	Endif
	//Avaliar Bloqueio tem que estar bloqueado Conforme Genilson Anapolis
	(_cAliasPesq)->(DbCloseArea())
    _cTime      := left(time(), 2) + substr(time(), 4, 2)
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	ISNULL( VB0.R_E_C_N_O_, 0)  AS  NREGVB0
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
		Aadd(_aMsg, "Veículo com Chassi "+_cChassi+" não possui Bloqueio na tabela Veiculos Bloqueio !")
        _lRet := .F.
		Break 
	Endif 
                                                                                       
    SBF->(DbSetOrder(1)) ////BF_FILIAL+BF_LOCAL+BF_LOCALIZ+BF_PRODUTO+BF_NUMSERI+BF_LOTECTL+BF_NUMLOTE
    SBF->(MsSeek(xFilial("SBF") + ZZR->ZZR_LOCAL + _cLocaliza + ZZR->ZZR_PRODUT +ZZR->ZZR_CHASSI))
    If SBF->(Eof()) .Or. (SBF->BF_QUANT - SBF->BF_EMPENHO) <= 0  //SaldoSBF( SBF->BF_LOCAL, SBF->BF_LOCALIZ, SBF->BF_PRODUTO, '', '', '', .F. ) <= 0
		Aadd(_aMsg, "Veículo com Chassi "+_cChassi+" não possui Saldo na tabela Saldos por Endereço !")
        _lRet := .F.
		Break 
    EndIf

    SB2->(DbSetOrder(1))
	If !SB2->(MsSeek(FWxFilial("SB2") + ZZR->ZZR_PRODUT + ZZR->ZZR_LOCAL))
		Aadd(_aMsg, "Veículo com Chassi "+_cChassi+" não Cadastrado no Armazem"+ZZR->ZZR_LOCAL+" !")
		Break
	Endif 
	_nSaldo 	:= SB2->(SaldoSB2())
	If _nSaldo <= 0
		Aadd(_aMsg, "Veículo com Chassi "+_cChassi+" não possui Saldo em Armazem "+ZZR->ZZR_LOCAL+" !")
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
	_lRet := .T.  //Atualiza para saida passou validações
End Sequence 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _aMsg


//Condição de pagamento que não honera faturamento simples remessa sem Faturamento
Static Function	FVerCondPg(_oModel)
Local _cTES 		:= _oModel:GetValue("ZZR_TES")
Local _cCondPgto 	:= _oModel:GetValue("ZZR_CONDPG")
Local _cRet 		:= ""
Begin Sequence 
	If Empty(_cTES) .Or. Empty(_cCondPgto)	
		Break  //Caso não esteja preenchida
	Endif 

	SE4->(DbSetOrder(1)) 	//E4_FILIAL+E4_CODIGO
	If !SE4->(MsSeek(FWxFilial("SE4")+_cCondPgto))
		_cRet := "Condição de Pagamento "+_cCondPgto+" não cadastrada"
		Break
	Endif  

	SF4->(DbSetOrder(1)) 	//F4_FILIAL+F4_CODIGO
	If !SF4->(MsSeek(FWxFilial("SF4")+_cTES))
		_cRet := "Tipo de Saida (TES) "+_cTES+" não cadastrada"
		Break 
	Endif  
	If  SE4->E4_TIPO == "1" .And. AllTrim(SE4->E4_COND) == "0" .And. SF4->F4_DUPLIC <> 'N'
		_cRet := "Condição de Pagamento Invalida, em relação ao Tipo de Saida !"
		Break 
	ElseIf  SE4->E4_TIPO <> "1" .And. AllTrim(SE4->E4_COND) <> "0" .And. SF4->F4_DUPLIC <> 'S'
		_cRet := "Condição de Pagamento Invalida, em relação ao Tipo de Saida !"
		Break 
	Endif 
End Sequence	
Return _cRet 


//Gravar dados dos acessorio para integração com SEFAZ
Static Function ZFGravaCD9(	  _lGrava	, _cTipoNf	, _cChassi	, _cCodProd	, _cEspecie	, _cNota, _cSerieNF ;
							, _cCliFor	, _cLoja 	, _cItem	, _cFabMod	, _cEstadoVei ;
							, _cSerMotor, _cNumMotor, _cRenavan	, _cVin		, _aMsg		, _oSay )

Local _cAliasPesq  	:= GetNextAlias()						As CHARACTER
Local _cTabNF												As CHARACTER

Local _lRet			:= .T. 									As LOGICAL

Default	_cNota  	:= ""
Default _cEstadoVei := ""
Default	_lGrava 	:= .T. 

Begin Sequence
	//Não pode estar com nota em branco
	If _lGrava .And. Empty(_cNota)
		Aadd(_aMsg, "Nao localizado relacionamento NF/Pedido tipo "+_cTipoNf+" para o Chassi dados do Veiculo "+ZZR->ZZR_CHASSI)
		_lRet := .F. 
	Endif  
	/*  Alterado Talyson reclamou de unique constraite 20/08/2025
	If CD9->(DbSeek(FwxFilial("CD9")+_cTipoNf+_cSerieNF+;
					_cNota+_cCliFor+_cLoja+Padr(_cItem,TamSx3("CD9_ITEM")[1])+_cCodProd))     
		//Aadd(_aMsg, "Ja existe Acessorio cadastrados na CD9 referente NF "+_cNota+" "+_cSerieNF+" para o Chassi Chassi "+ZZR->ZZR_CHASSI+" ref a Nota, "+_cNota)
		Break
	Endif 
	*/

	//Atualizar tabela apoio para descrição na nota 
	//Verifica se ja existe CD9, somente quando for para gravar 
	If _lGrava 
		CD9->(DbSetOrder(1))    ////CD9_FILIAL+CD9_TPMOV+CD9_SERIE+CD9_DOC+CD9_CLIFOR+CD9_LOJA+CD9_ITEM+CD9_COD
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
    	    SELECT  ISNULL( CD9.R_E_C_N_O_, 0)  AS  NREGCD9
    	    FROM %Table:CD9% CD9
    	    WHERE CD9.%NotDel% 
				AND CD9.CD9_FILIAL 	= %xFilial:CD9%
				AND CD9.CD9_TPMOV	= %Exp:_cTipoNf%
				AND CD9.CD9_SERIE	= %Exp:_cSerieNF%
				AND CD9.CD9_DOC		= %Exp:_cNota%
				AND CD9.CD9_CLIFOR	= %Exp:_cCliFor%
				AND CD9.CD9_LOJA	= %Exp:_cLoja%
				AND CD9.CD9_ITEM	= %Exp:Padr(_cItem,TamSx3("CD9_ITEM")[1])%
				AND CD9.CD9_COD		= %Exp:_cCodProd%
		EndSql
		//Nota ja existe não incluir
		If (_cAliasPesq)->(!Eof()) .And. (_cAliasPesq)->NREGCD9 > 0
			Break   //no caso de ja existir posso sair e não continuar com a gravação
		Endif 
	Endif 
	If _cTipoNf == "E"
		_cTabNF := "SF1"
	ElseIf _cTipoNf == "S"
		_cTabNF := "SF2"
	Endif
	If Empty(_cEstadoVei)
		_cEstadoVei := "0"
	Endif 
	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
	Endif
	//Atualizar tabela apoio para descrição na nota
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        SELECT  ISNULL( SB1.R_E_C_N_O_, 0)  AS  NREGSB1
				,ISNULL( VV2.R_E_C_N_O_, 0) AS  NREGVV2
        FROM %Table:SB1% SB1
		LEFT JOIN %Table:VV2% VV2
			ON  VV2.%NotDel% 
			AND VV2.VV2_FILIAL 	= %xFilial:VV2%
			AND VV2.VV2_PRODUT	= SB1.B1_COD 
        WHERE SB1.%NotDel% 
			AND SB1.B1_FILIAL 	= %xFilial:SB1%
			AND SB1.B1_COD		= %Exp:_cCodProd%
	EndSql
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSB1 == 0
		Aadd(_aMsg, "Nao localizado relacionamento NF/Pedido para o Chassi dados do Veiculo "+ZZR->ZZR_CHASSI+If(Empty(_cNota),"", " ref a Nota, "+_cNota))
		_lRet := .F. 
		Break
	Endif 
	//Neste momento somente estou validando não é para gravar
	If !_lGrava
		Break  
	Endif 
	SB1->(DbGoto((_cAliasPesq)->NREGSB1))
	VV2->(DbGoto((_cAliasPesq)->NREGVV2))
	RecLock( "CD9", .T. )
		CD9->CD9_FILIAL := FwXfilial(_cTabNF)
		CD9->CD9_TPMOV  := _cTipoNf
		CD9->CD9_DOC    := _cNota
		CD9->CD9_SERIE  := _cSerieNF
		CD9->CD9_ESPEC  := _cEspecie
		CD9->CD9_CLIFOR := _cCliFor
		CD9->CD9_LOJA   := _cLoja
		CD9->CD9_ITEM   := _cItem 
		CD9->CD9_COD    := _cCodProd

		CD9->CD9_TPOPER := _cEstadoVei//Tipo de Operação
		CD9->CD9_CHASSI := _cChassi //Chassi

		CD9->CD9_CORDE  := AllTrim( GetAdvFVal("VVC","VVC_GRUCOR",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") ) //Código da Cor segundo as regras de pré-cadastro do DENATRAN.
		CD9->CD9_CODCOR := AllTrim( GetAdvFVal("VVC","VVC_GRUCOR",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") ) //Codigo da cor definido pela montadora
		CD9->CD9_DSCCOR := AllTrim( GetAdvFVal("VVC","VVC_DESCRI",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") ) //Descrição da Cor

		CD9->CD9_POTENC := cValToChar( VV2->VV2_POTMOT ) //Potência máxima do motor do veículo em cavalo vapor (CV - potência veículo).
		CD9->CD9_CM3POT := VV2->VV2_CM3 //Capacidade voluntária do motor expressa em centímetros cúbicos (CC - cilindradas).
		CD9->CD9_PESOLI := SB1->B1_PESO //Peso Liquido
		CD9->CD9_PESOBR := SB1->B1_PESO //Peso Bruto
		CD9->CD9_SERIAL := _cSerMotor  //VV1->VV1_SERMOT//Serial (série)
		CD9->CD9_TPCOMB := FDeParaComb( VV2->VV2_COMVEI ) //Tipo Combustível
		CD9->CD9_NMOTOR := _cNumMotor //VV1->VV1_NUMMOT //Numero do Motor
		CD9->CD9_CMKG   := cValToChar( VV2->VV2_CAPTRA ) //CMT - Capacidade máxima de tração - em toneladas.
		CD9->CD9_DISTEI := cValToChar( VV2->VV2_DISEIX ) //Distancia entre eixos
		CD9->CD9_RENAVA := Val(_cRenavan) //Val( "0" ) / Val( VV1->VV1_RENAVA ) //Renavam
		CD9->CD9_ANOMOD := Val( AllTrim( SubStr( _cFabMod, 5, 4 ) ) ) //Ano Modelo
		CD9->CD9_ANOFAB := Val( AllTrim( SubStr( _cFabMod, 1, 4 ) ) ) //Ano Frabricação
		CD9->CD9_TPPINT := AllTrim( GetAdvFVal("VVC","VVC_TIPCOR",xFilial( "VVC" ) + VV2->VV2_CODMAR + VV2->VV2_COREXT, 1, "") ) 
		CD9->CD9_TPVEIC := VV2->VV2_TIPVEI //Tipo de Veículo 06 = Automovel; 14 = Caminhao; 07 = Microonibus; 08 = Onibus; 10 = Reboque; 17 = C Trator

		CD9->CD9_ESPVEI := AllTrim( GetAdvFVal("VVE", "VVE_ESPREN", xFilial( "VVE" ) + VV2->VV2_ESPVEI, 1, "") )

		CD9->CD9_CONVIN := _cVin	//"R"  /  IIF( VV1->VV1_PROVEI $ "01", "N", "R" ) //Informe se o veículo tem VIN (chassi) remarcado. 1 = Importado; 2 = Nacional
		CD9->CD9_CONVEI := "1" //Condição do Veículo 1 = Acabado; 2 = Inacabado; 3 = Semi-acabado
		CD9->CD9_CODMOD := VV2->VV2_MODFAB
		CD9->CD9_CILIND := cValToChar( VV2->VV2_CILMOT ) //Cilindradas
		CD9->CD9_TRACAO := cValToChar( VV2->VV2_CAPTRA ) //Máxima Tração
		CD9->CD9_LOTAC  := VV2->VV2_QTDPAS //Quantidade máxima permitida de passageiros sentados, inclusive motorista.
		CD9->CD9_RESTR  := "0" //Restrição
		CD9->( MsUnLock() )
	CD9->( MsUnLock() )
End Sequence

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet


//Funcionalidade de para combustivel
Static Function FDeParaComb( _cCombVV1 )
Local _cRetorno := ""
	Do Case
	Case _cCombVV1 == "0" ; _cRetorno := "02" // Gasolina
	Case _cCombVV1 == "1" ; _cRetorno := "01" // Alcool
	Case _cCombVV1 == "2" ; _cRetorno := "03" // Diesel
	Case _cCombVV1 == "3" ; _cRetorno := "15" // Gas Natural
	Case _cCombVV1 == "4" ; _cRetorno := "16" // Alcool/Gasolina
	Case _cCombVV1 == "5" ; _cRetorno := "17" // Alcool/Gasolina/GNV
	Case _cCombVV1 == "9" ; _cRetorno := ""// Sem Combustivel
	Case _cCombVV1 == "A" ; _cRetorno := "04" // Gasogenio
	Case _cCombVV1 == "B" ; _cRetorno := "05" // Gas Metano
	Case _cCombVV1 == "C" ; _cRetorno := "06" // Eletrico/Fonte Interna
	Case _cCombVV1 == "D" ; _cRetorno := "07" // Eletrico/Fonte Externa
	Case _cCombVV1 == "E" ; _cRetorno := "08" // Gasol/Gas Natural Combustivel
	Case _cCombVV1 == "F" ; _cRetorno := "09" // Alcool/Gas Natural Combustivel
	Case _cCombVV1 == "G" ; _cRetorno := "10" // Diesel/Gas Natural Combustivel
	Case _cCombVV1 == "H" ; _cRetorno := "12" // Alcool/Gas Natural Veicular
	Case _cCombVV1 == "I" ; _cRetorno := "13" // Gasolina/Gas Natural Veicular
	Case _cCombVV1 == "J" ; _cRetorno := "14" // Diesel/Gas Natural Veicular    
	Case _cCombVV1 == "K" ; _cRetorno := "18" // Gasolina/Eletrico
	Case _cCombVV1 == "L" ; _cRetorno := "19" // Gasolina/Alcool/Eletrico
	EndCase 

Return _cRetorno



///////////////////////////////////////////////////////////////////////////
/*
=====================================================================================
Programa.:              ZFAT31ENSR
@param 					_aMens   	= Mensagens de erro 
						_cAssunto   = Assunto do e-mail 
						_cEmails    = Destinatário do e-mail 
						_cEMailCopia= Destinatarios em cópia 
						_aAnexos 	= Localização e nome do arquivo anexo 
						_cRotina    = Rotina que chamou o processo
						lSchedule	= Esta rodando em job se verdadeiro não emitira msg em tela
Autor....:              CAOA - DAC Denilso 
Data.....:              10/07/2020
Descricao / Objetivo:   Funcao para processar o envio das notificacoes
Doc. Origem:            GAP COM027
Solicitante:            Compras
Uso......:              ZCOLF001
Obs......:

=====================================================================================
*/
Static Function ZFAT31ENSR( _cUserApv, _aMsg, _cDoc, _cCodProd, _cAssunto, _cEmails, _cEMailCopia, _aAnexos,  lSchedule)
Local _cTexto   		:= ""
Local _cEmailDest 		:= ""
Local _lMsgOK			:= .T.
Local _lMsgErro			:= .F.
Local _cObsMail			:= ""
Local _cReplyTo			:= ""
Local _cCorItem			:= "FFFFFF"
Local _lEnvia			:= .F.
Local _cLogo  			:= FisxLogo("1") //'https://tinyurl.com/logocaoa'  //"lg_caoa.png"
Local _cNomeUsu 		:= ""  	//Upper(FwGetUserName(RetCodUsr())) //Retorna o nome completo do usuário  __cUserId
Local _cCodUsu			:= ""	//RetCodUsr()
Local _cDescProd		:= ""
Local _cRotina			:= "ZFATF031"
Local _nPos

Default _cUserApv		:= ""
Default _aMsg			:= {}
Default _cCodProd		:= ""
Default _cAssunto		:= Upper("Solicitação Remessa de Veiculo "+AllTrim(_cDoc)+" [ZFATF031]") 
Default _cEmails 		:= "denilso.carvalho@caoa.com" //"evandro.mariano@caoa.com.br"  //E-mail para envio problemas integração  
Default _cEMailCopia	:= ""
Default _aAnexos		:= {}
Default _lSchedule   	:= IsBlind()

Begin Sequence 
	_lMsgErro			:= IF( _lSchedule == .F., .T. , .F. )
	
	If !Empty(_cUserApv)
		_cCodUsu	:= _cUserApv
		_cNomeUsu 	:= Upper(FwGetUserName(_cCodUsu)) //Retorna o nome completo do usuário  __cUserId
	Else 
		_cCodUsu	:= " "
		_cNomeUsu 	:= " "
	Endif 
	//Não foi enviado
	If Empty(_cEmails) 
		_cTexto := "**** Informações de Remessa de Veículo ZFATF031 não informado e_mails****"
		_cTexto += "     Os mesmos serão gravados no log do Sistema conforme informações abaixo" 
        U_ZGenConOut(_cTexto,"ZFATF031")
		For _nPos := 1 To Len(_aMsg)
            U_ZGenConOut(_aMsg[_nPos],"ZFATF031")
		Next 
		Break
	EndIf	

	//localizar o produto
	If !Empty(_cCodProd)
		SB1->(DbSetOrder(1))  //B1_FILIAL+B1_COD
		If SB1->(MsSeek(XFilial("SB1") + _cCodProd))
			_cDescProd := AllTrim(SB1->B1_DESC)
		EndIf
	Endif

	_cEmailDest := _cEmails
	_cHtml := ""
	_cHtml += "<html>"+ CRLF
	_cHtml += "	<head>"+ CRLF
	_cHtml += "		<title>Solicitação de Remessa Veículos [ZFATF031] </title>"+ CRLF
	_cHtml += "	</head>"+ CRLF
	_cHtml += "	<body leftmargin='0' topmargin='0' rightmargin='0' bottommargin='0'>"+ CRLF
	_cHtml += "		<table width='100%' height='100%' border='0' cellpadding='0' cellspacing='0'>"+ CRLF
	_cHtml += "			<tr>"+ CRLF
	_cHtml += "				<th width='1200' height='100%' align='center' valign='top' scope='col'>"+ CRLF
	_cHtml += "					<table width='90%' height='50%' border='0' cellpadding='0' cellspacing='0'>"+ CRLF
	_cHtml += "						<tr>"+ CRLF
	_cHtml += "							<th width='100%' height='100' scope='col'>"+ CRLF
	_cHtml += "								<table width='100%' height='60%' border='3' cellpadding='0' cellspacing='0' >"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<th width='12%' height='0' scope='col'><img src='" + _cLogo + "' width='118' height='40'></th>"+ CRLF
	_cHtml += "										<td width='67%' align='center' valign='middle' scope='col'><font face='Arial' size='+1'><b>Solicitações de Remessa Aprovação</b></font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "								</table>"+ CRLF
	_cHtml += "							</th>"+ CRLF
	_cHtml += "						</tr>"+ CRLF
	_cHtml += "						<tr>"+ CRLF
	_cHtml += "							<th width='100' height='100' scope='col'>"+ CRLF
	_cHtml += "								<table width='100%' height='100%' border='2' cellpadding='2' cellspacing='1' >"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Empresa:	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+AllTrim(FWFilialName(,SM0->M0_CODFIL))+"</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Responsável(is):	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>" + _cCodUsu+"-"+_cNomeUsu + "</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Solicitação :	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+ _cDoc +"</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Produto:	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+ _cCodProd + " - "+_cDescProd+"</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF

	_cHtml += "								</table>"+ CRLF
	_cHtml += "							</th>"+ CRLF
	_cHtml += "						</tr>"+ CRLF
	_cHtml += "						<tr >"+ CRLF
	_cHtml += "							<td height='25' style='padding-top:1em;'>"+ CRLF
	_cHtml += "								<table width='100%' height='100%' border='2' cellpadding='2' cellspacing='0' >"+ CRLF
	_cHtml += "									<tr bgcolor='#4682B4'>"+ CRLF
	_cHtml += "										<th width='10%' height='100%' align='center' valign='middle' scope='col'><font face='Arial' size='2'><b>Ações a serem Efetuadas		</b></font></th>"+ CRLF
	_cHtml += "									</tr>"+ CRLF

	For _nPos := 1 To Len(_aMsg)
		_cHtml += "									<tr> <!--while advpl-->"+ CRLF
		_cMsgErro := _aMsg[_nPos]
		_cHtml += "										<td width='10%' height='16' align='left'	valign='middle' bgcolor='#"+_cCorItem+"' scope='col'><font size='1' face='Arial'>"+_cMsgErro+"</font></td>"+ CRLF
		_cHtml += "									</tr>"+ CRLF
	Next
	
	_cHtml += "					</table>"+ CRLF
	_cHtml += "				</th >"+ CRLF
	_cHtml += "			</tr>"+ CRLF
	_cHtml += "		</table >"+ CRLF
	_cHtml += "	</body >"+ CRLF

    _cHtml +=    "<br/> <br/> <br/> <br/>" 
    _cHtml +=    " <h5>Esse email foi gerado pela rotina " + FunName() + " </h5>"       


	/*
	cMailDestino	- E-mail de Destino
	cMailCopia		- E-mail de cópia
	cAssunto		- Assunto do E-mail
	cHtml			- Corpo do E-mail
	aAnexos			- Anexos que será enviado
	lMsgErro		- .T. Exige msgn na tela - .F. Exibe somente por Conout
	cReplyTo		- Responder para outra pessoa.
	cRotina			- Rotina que está sendo executada.
	cObsMail		- Observação para Gravação do Log.
	*/
	_cEMailCopia := "denilso.carvalho@caoa.com.br"
	If _lSchedule
		_lEnvia := U_ZGENMAIL(_cEmailDest,_cEMailCopia,_cAssunto,_cHtml,_aAnexos,_lMsgErro,_lMsgOK,_cRotina,_cObsMail,_cReplyTo)
	Else
		MsgRun("Enviando e-mail de notificação. Aguarde!!!","CAOA",{|| _lEnvia := U_ZGENMAIL(_cEmailDest,_cEMailCopia,_cAssunto,_cHtml,_aAnexos,_lMsgErro,_lMsgOK,_cRotina,_cObsMail,_cReplyTo) })
	EndIf

	If !_lEnvia
		If lSchedule
			_cTexto := "**** [ ZFATF031 ] - E-mail não enviado por problemas no envio função ZGENMAIL - Solicitar apoio do administrador! (Aprovação Remessa Veiculo"+ CRLF
            U_ZGenConOut(_cTexto,"ZFATF031")
		Else
			_cTexto := "E-mail não enviado - Solicitar apoio do administrador!! (ADM Sistemas)"
			ApMsgInfo(_cTexto,"ERRO EMAIL")
            U_ZGenConOut(_cTexto,"ZFATF031")
		EndIf
		//Gravar msgem na Trilha Solicitação	
		FAtuNFSZZR(/*Tipo*/, /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/, /*Status*/, _cTexto)
	EndIf
End Sequence
Return _lEnvia




////////////////////////////////////////////////////////////////
/*
=====================================================================================
Programa.:              ZRESTPRVMonitor
@param 					_cStatus   	= Status que será gerado no SZ1 1-OK 2-Divergência 
						_cTab		= Tabela principal que esta sendo gravada na integração
						_cDoc   	= Numero do Documento a ser gravado, ja contém a série 
						_cErro    	= mensagem a ser gravada podendo ser de erro e ou exito 
						_dDataIni	= data inicial da importação 
						_cHsIni 	= hora inicial da importação 
						_cJson    	= Json para importação
						_nErro		= numero de retorno que ocasionou erro e ou exito
Autor....:              CAOA - DAC Denilso 
Data		            14/11/2022
Descricao / Objetivo	Funcionalidade que efetuara a gravação de dados no monitor 
Doc. Origem            	PEC020 - Monitor de Integrações WIS
Solicitante            	CAOA
Uso              		ZWSR012
Obs                     Para executar esta função é necessário ter cadastro na tabela SZ2 com dódigo relativo a variavel _cProcesso abaixo
                        Caso seja necessário também envio de e-mail cadatrar inofrmações na tabela SZ3
@menu       			Nao Informado
@menu       			Nao Informado
@return					_lRet 		- Verdadeiro ou falso
@history 				DAC - 	15/02/2023 
								Implementação de envio de campos a serem gravados para SZ1	
=====================================================================================
*/
Static Function	ZRESTPRVMonitor(_cSt, _cTab, _cDoc, _cErro, _dDataIni, _cHsIni, _xJson, _nStatus, _cStatus, _cMens )	
Local _cProcesso	:= "000"			As Character
Local _cOperacao	:= "SRV"			As Character
Local _cUserName 	:= RetCodUsr()		AS Character   
Local _cIdJson		:= ""				As Character

Local _aCampos	 	:= {}				AS Array

Local _lJob			:= IsBlind()		As Logical

Local _nErro							As Numeric

Default _cSt		:= ""
Default _cTab 		:= "ZZR"
Default _cDoc 		:= ""
Default _cErro 		:= ""
Default _dDataIni	:= Date()
Default _cHsIni		:= Time()
Default _xJson		:= ""
Default _nStatus	:= 0
Default _cStatus 	:= "0"
Default _cMens 		:= ""

	If _nStatus == 0
		//Gravar informações recebidas 
		_nErro	:= 0
	Endif 

	//Se vir por job 
	If _lJob
		_cUserName := "ZFATF031"
	Endif 
	_cIdJson	:= "SRVEIC|"+_cDoc + "|"+AllTrim(Str(_nStatus))+ "|"+ DtoS(Date())+SubsTr(Time(),1,2)+SubsTr(Time(),4,2) 
	If !Empty(_cMens)
		_cMens := CRLF+_cMens
	Endif	
	AAdd(_aCampos,{"Z1_IDJSON"	, _cIdJson 	, "id"   		})
	//AAdd(_aCampos,{"Z1_PEDAUT"	, _cDoc 	, "ped autoware"   		})

	//TEMPORARIAMENTE POIS A ESTRUTURA NOVA NÃO ESTA MAIS NO BANCO AJUSTAR ESTRUTURA PARA O CAMPO DE MSG POR ENQUANTO JOGANDO NO CAMPO JSON
	_xJson := _cErro 

	U_CAOA_GRVMONITOR(XFilial(_cTab),;		//Filail
				_cSt,;						//Status
				_cProcesso,;				//Código do Processo
				_cOperacao,;					//Código do tipo
				Upper(_cErro),;				//Mensagem de retorno
				_cDoc,;						//Documento
				_dDataIni,;					//Data Inicio
				_cHsIni,;					//Hora Final
				_xJson,;					//Json
				/*_nRecno*/,; 				//Numero do Registro
				_cUserName,;				//Nome do Usuário na inclusão
				_nErro,;					//Retorno código
				_aCampos,;					//Campos pré definidos para gravar no SZ1 
				/*Upper(_cMens)*/)				//Mensagens referente processo campo memo
Return Nil
//CAOA_GRVMONITOR(_cFil, _cStatus, _cCodint, _cCodtpint, _cErro, _cDocori, _dDataIni, _cHoraIni, _cJSON, _nRecnoDoc, _cUserName, _xHTTP, _aCampos)
