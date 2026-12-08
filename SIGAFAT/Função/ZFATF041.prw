#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"
//#Include "fw-tlpp-object.th"

#define CRLF chr(13) + chr(10)

/*/{Protheus.doc} ZFATF041
Lançamentos Depositos - Cliente para controle de Credito
@type function
@version 1.0
@author DAC Denilso 
@since 02/07/2025
/*/

/*-----------------------------------------------------------------------------
 Função Principal: ZFATF041
 Objetivo: Montar o Browse da ZA8 filtrado pelo cliente posicionado na SA1
-----------------------------------------------------------------------------*/
User Function ZFATF041()
Local _oBrowse                      As Object
Local _cBkpFunName                  As Character
Local _aRotAntT                     As Array
Local _aArea		:= GetArea()	As Array	
Local _lRet                         As Logicak


    /*
    _lRet := U_ZGENUSER( RetCodUsr() ,"ZFATF041" ,.T.)   
	If !_lRet 
		FWAlertWarning("Usuario " + RetCodUsr() + " e ou acesso ZFATF031, não possui permissão para Acesso Solicitação Remessa ZFATF031 !","ATENCAO")
		Return Nil
	Endif 
    */
    _lRet           := .T.
 	_aRotAntT 		:= If(type("aRotina")=="A",aRotina,{}) //Armazena aRotina para ser utilizada no browse
	aRotina 		:= {}							//Define aRotina para ser utilizada no browse
	_cBkpFunName 	:= FunName()
	SetFunName('ZFATF041')
   
 	_oBrowse := FWMBrowse():New()
		_oBrowse:SetMenuDef("ZFATF041")
		_oBrowse:SetDescription("Solicitação de Remessa de Veículos")
        _oBrowse:SetDescription("Lançamentos Depositos Credito - Cliente: " + SA1->A1_COD + " / " + SA1->A1_NOME)
		_oBrowse:SetAlias("ZA8")
        // Filtro default para exibir apenas os registros do cliente atual da SA1
        _oBrowse:SetFilterDefault("ZA8_FILIAL == '" + FwXFilial("ZA8") + "' .AND. ZA8_CODCLI == '" + SA1->A1_COD + "'")

        // Legenda no Browse de acordo com a regra de saldo
        //0=Aberto;1=Utilizado;2=Saldo Parcial                                                                                        
        _oBrowse:AddLegend("ZA8_STATUS == 'U'", "BLUE"      , "Encerrado")
        _oBrowse:AddLegend("ZA8_STATUS == 'A'", "GREEN"     , "Saldo existente")
        _oBrowse:AddLegend("ZA8_STATUS == 'P'", "YELLOW"    , "Saldo Parcial")
        _oBrowse:AddLegend("ZA8_STATUS == 'C'", "RED"       , "Cancelado")

		_oBrowse:SetUseFilter(.T.)
		_oBrowse:SetLocate()
		_oBrowse:DisableDetails()
		_oBrowse:SetAmbiente(.F.)
		_oBrowse:SetWalkThru(.F.)	
		_oBrowse:DisableDetails()
	_oBrowse:Activate()
	FreeObj(_oBrowse)
    
    If Len(_aRotAntT) > 0
	    aRotina := _aRotAntT
    Endif
    SetFunName(_cBkpFunName)
    RestArea(_aArea)
Return Nil



/*-----------------------------------------------------------------------------
 MenuDef: Definição das opções do Browse
-----------------------------------------------------------------------------*/
Static Function MenuDef()
Local _aRotina := {}             As Array

    ADD OPTION _aRotina TITLE "Pesquisar"  ACTION "PesqBrw"          OPERATION 1 ACCESS 0
    ADD OPTION _aRotina TITLE "Visualizar" ACTION "VIEWDEF.ZFATF041" OPERATION 2 ACCESS 0
    ADD OPTION _aRotina TITLE "Incluir"    ACTION "VIEWDEF.ZFATF041" OPERATION 3 ACCESS 0
    ADD OPTION _aRotina TITLE "Alterar"    ACTION "VIEWDEF.ZFATF041" OPERATION 4 ACCESS 0
    // Operação 7 configurada para gerir o Cancelamento Customizado
    ADD OPTION _aRotina TITLE "Cancelar"   ACTION "VIEWDEF.ZFATF041" OPERATION 9 ACCESS 0
Return _aRotina

/*-----------------------------------------------------------------------------
 ModelDef: Definição da regra de negócio e dados
-----------------------------------------------------------------------------*/
Static Function ModelDef()
Local _oStruct                                      As object
Local _oModel                                       As object
Local _cTitulo := "Controle de Credito a Vista"     As CharacTer
Local _aCampos                                      As Array
Local _nPos                                         As Numeric
Local _cCampo                                       As Character
//Local _bWhen                                        As CodeBlock
Local _bVldPre 		                                As CODEBLOCK
Local _bVldPos 		                                As CODEBLOCK
Local _bVldCommit 	                                As CODEBLOCK
Local _bVldCan 		        						As CODEBLOCK 			

    _oStruct := FWFormStruct(1, "ZA8")
    DbSelectArea("SA6")
    // Aplica a regra de edição dinamicamente no MODELO (FWFormStruct 1)
    _aCampos := _oStruct:GetFields()
    For _nPos := 1 To Len(_aCampos)
        _cCampo := _aCampos[_nPos][3]
        If _cCampo == "ZA8_FILIAL"
            Loop
        EndIf
        // Utiliza macro substituição para amarrar o nome de cada campo no bloco
        //_bWhen := &( "{ |oFld| VldWhenZA8(oFld, '" + _cCampo + "') }" )
        //_oStruct:SetProperty(_cCampo, MODEL_FIELD_WHEN    , _bWhen)
        _oStruct:SetProperty(_cCampo, MODEL_FIELD_WHEN, {|oFld, cCampo| VldWhenZA8(oFld, cCampo) })
	    _oStruct:SetProperty(_cCampo, MODEL_FIELD_VALID   , {|x| fValidPre(x) } )
    Next _nPos
    // ------------------------------------------------------------------------
    // CRIANDO O GATILHO (TRIGGER): 
    // Quando ZA8_VLRDEP for preenchido, joga o mesmo valor para ZA8_SALDO
    // ------------------------------------------------------------------------
    //_oStruct:AddTrigger("ZA8_VLRDEP", "ZA8_SALDO", {|| .T. }, {|| FwFldGet("ZA8_VLRDEP") })
    _bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZA8_BANCO')}
	_oStruct:AddTrigger( 'ZA8_BANCO'	, 'ZA8_CONTA ', { || .T. }	,_bGatilho )    
    _bGatilho := {|_oModel| ZFGatilho(_oModel, 'ZA8_VLRDEP')}
	_oStruct:AddTrigger( 'ZA8_VLRDEP'	, 'ZA8_SALDO ', { || .T. }	,_bGatilho )    
    _bVldCommit 	:= { || fValidCommit() }
    _oModel := MPFormModel():New('L.C. a Vista', _bVldPre, _bVldPos, _bVldCommit, _bVldCan) 
    _oModel:AddFields("ZA8MASTER", /*cOwner*/, _oStruct)
    // Regra de inicialização que foi corrigida anteriormente
    _oModel:SetActivate({|oMod| FwInitZA8(oMod)})
    _oModel:SetDescription(_cTitulo)
   	_oModel:SetPrimaryKey({'R_E_C_N_O_'})

Return _oModel


/*-----------------------------------------------------------------------------
 ViewDef: Definição do Ecrã e Interface
-----------------------------------------------------------------------------*/
Static Function ViewDef()
Local _oModel                            As object
Local _oStruct                           As object
Local _oView                             As object

    _oModel  := FWLoadModel("ZFATF041")
    _oStruct := FWFormStruct(2, "ZA8")
    _oView   := FWFormView():New()
    // O bloqueio de campos não é mais feito na View, pois já está mapeado no ModelDef
    _oView:SetModel(_oModel)
    _oView:AddField("VIEW_ZA8", _oStruct, "ZA8MASTER")
    _oView:CreateHorizontalBox("TELA", 100)
    _oView:SetOwnerView("VIEW_ZA8", "TELA")
	_oView:SetCloseOnOk({||.T.})

Return _oView


Static function ZFGatilho(_oModel, _xCampo)
Local _xRet                 As Variant  
Local _cVar                 As Character

Begin Sequence
	If Empty(_xCampo)
		Break 
	Endif 
    If AllTrim(_xCampo) == "ZA8_BANCO"
        _cVar := _oModel:GetValue("ZA8_BANCO")
        If _cVar == SA6->A6_COD
            _oModel:SetValue("ZA8_NOMBCO"	, AllTrim(SA6->A6_NOME))
            _xRet   := AllTrim(SA6->A6_CONTA)     
        Else 
		    _aRet 	:= GetAdvFVal('SA6',{'A6_COD','A6_AGENCIA','A6_DVAG',"A6_CONTA","A6_NOME"},FwxFilial("SA6")+_cVar,1)  //,{'','',}
            _oModel:SetValue("ZA8_CONTA"	    , AllTrim(_aRet[4]))
            _oModel:SetValue("ZA8_NOMBCO"	, AllTrim(_aRet[5]))
            _xRet   := _aRet[4]
        Endif 
    Else
		_xRet 		:= _oModel:GetValue(_xCampo)
    Endif

End Sequence
Return _xRet 


/*-----------------------------------------------------------------------------
 Função: VldWhenZA8
 Objetivo: Avalia em runtime (tempo de execução) se o campo deve ser editável
-----------------------------------------------------------------------------*/
Static Function VldWhenZA8(oFld, _cCampo)
Local nOper := oFld:GetOperation()
Local lRet  := .F.

    If nOper == 3 // Inclusão
        If _cCampo $ "ZA8_BANCO|ZA8_AGENC|ZA8_DIGITO|ZA8_CONTA|ZA8_DTDEP|ZA8_VLRDEP|ZA8_ATIVO|ZA8_OBS"
            lRet := .T.
        EndIf
    ElseIf nOper == 4 // Alteração
        If _cCampo $ "ZA8_ATIVO|ZA8_OBS" .And.  ZA8->ZA8_STATUS <> "U"  //Somente permite alterar o campo de Ativo e Observação se estiver com status Aberto
            lRet := .T.
        EndIf
    ElseIf nOper == 9 // Cancelamento
        If _cCampo == "ZA8_OBS"
            lRet := .T.
        EndIf
    EndIf

Return lRet

/*-----------------------------------------------------------------------------
 Função de Inicialização (Preenchimento Automático)
-----------------------------------------------------------------------------*/
Static Function FwInitZA8(_oModel)
Local _nOperacao := _oModel:GetOperation()
Local _cNextCod  := ""
Local _oModelZA8 := _oModel:GetModel("ZA8MASTER") // Acessa diretamente a estrutura de campos

    If _nOperacao == 3 // Inclusão
        _cNextCod := GetMaxCodZA8()
        // LoadValue injeta o valor na estrutura de dados ignorando a trava de tela (WHEN)
        _oModelZA8:LoadValue("ZA8_COD"   , _cNextCod)
        _oModelZA8:LoadValue("ZA8_CODCLI", SA1->A1_COD)
        _oModelZA8:LoadValue("ZA8_LOJACL", SA1->A1_LOJA)
        _oModelZA8:LoadValue("ZA8_DTDEP" , dDataBase)
        _oModelZA8:LoadValue("ZA8_DTINC" , dDataBase)
        _oModelZA8:LoadValue("ZA8_DTLIB" , Date())
        _oModelZA8:LoadValue("ZA8_USUINC", RetCodUsr())
        _oModelZA8:LoadValue("ZA8_ATIVO" , "1") // Padrão: Ativo
    ElseIf _nOperacao == 9 // Cancelar
        // Injeta os dados do cancelamento silenciosamente
        _oModelZA8:LoadValue("ZA8_DTCANC", dDataBase)
        _oModelZA8:LoadValue("ZA8_USUCAN", RetCodUsr())
        _oModelZA8:LoadValue("ZA8_STATUS", "C")
    EndIf

Return .T.


/*-----------------------------------------------------------------------------
 Função: GetMaxCodZA8
 Objetivo: Pesquisa o último número utilizado na tabela ZA8 e soma 1
-----------------------------------------------------------------------------*/
Static Function GetMaxCodZA8()
Local _cAliasPesq  	:= GetNextAlias()				            As character
Local _cNumCod      := ZA8->(StrZero(0,TamSX3("ZA8_COD")[1]))   As Character
Local _cProxNum                                                 As Character

	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
		SELECT 	NVL(MAX(ZA8.ZA8_COD),'') AS MAXCOD
		FROM    %Table:ZA8% ZA8
        WHERE   ZA8.%NotDel% 
            AND ZA8.ZA8_FILIAL 	= %xFilial:ZA8%
	EndSql
    If (_cAliasPesq)->(!Eof()) .And. !Empty((_cAliasPesq)->MAXCOD)
        _cNumCod :=  PadL( AllTrim( (_cAliasPesq)->MAXCOD ) , TamSX3("ZA8_COD")[1] , "0" )   
    Endif     
    //Preparo o proximo Numero
    _cProxNum := Soma1(_cNumCod) 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _cProxNum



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
Local _xCampo 		:= TRIM(READVAR())     							As Variant
Local _xVar             										    As Variant  
Local _cMens 		:= ""											As Character
Local _aMsg 		:= {}											As ARRAY
Local _lRet       	:= .F.											As LOGICAL
Local _nPos 														As NUMERIC

Default _xCpoVld 	:= ""											
Default _nOpc       := _oModel:GetOperation()						

Begin Sequence
	//Caso venha informdo o campo
	If !Empty(_xCpoVld)
		_xCampo 	:= _xCpoVld
	Endif
	If Empty(_xCampo)
		Break 
	Endif 	
	If "ZA8_ATIVO" $ _xCampo  .And.( _nOpc == 9 .Or. _nOpc >= 3 .Or. _nOpc <= 4 )  //somente inclusão e alteração
        _xVar :=  _oModel:GetValue("ZA8_STATUS")
        If _xVar $ "U_C_"
            Aadd(_aMsg, "Não é permitido alterar o registro, pois já foi utilizado !")
            Break
        Endif 
	Endif
    If _nOpc == 9   //Cancelamento           
		_xVar :=  _oModel:GetValue("ZA8_STATUS")
        If !_xVar $ "A_ "
            Aadd(_aMsg, "Não é permitido cancelar somente com status em aberto !")
            Break
		Endif
        If !FWAlertYesNo( "Confirma o cancelamento ?", 'ZFATF041' )
            Break
        Endif
    Endif 
	_lRet := .T. 
End  Sequence 
If Len(_aMsg) > 0
	For _nPos := 1 To Len(_aMsg)
		_cMens := AllTrim(_aMsg[_nPos])
		FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
	Next
Endif	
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
//Local _nOpc        	:= _oModel:GetOperation()									AS NUMERIC
Local _lRet      	:= .T.														As LOGICAL
Local _cMsg																		As CHARACTER

Begin Transaction 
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
		_cMsg	:= "Problema na gravacao do LC !"
		Help( ,,"ATENCAO", , _cMsg,1,0)
	Endif 
	ZA8->(MsUnlock())	
End Transaction

If _lret  .And. Valtype(_oModel) =="O"     
    _nOpc       := _oModel:GetOperation()						
    iF _nOpc == MODEL_OPERATION_INSERT
 	    _cCodCli    :=  _oModel:GetValue("ZA8_CODCLI")
 	    _cLoja      :=  _oModel:GetValue("ZA8_LOJA")
    Endif     
    FGravaZA8(_cCodCli, _cLoja)
Endif

Return _lRet



/*/{Protheus.doc} FGravaZA8
Gravar o saldo existente da tabela za8 no cadastro de clientes, saldo a vista
esta funcionalidade será chamado pelo menu
@param      _cCodCli 	- Cliente Faturamento  
			_cLoja		- loja Contratos
@return     Logico
@author     DAC Denilso
@version    
@project	GAP758 - Melhoria Limite de Credito a vista  29/09/2026
@since      29/09/2026
/*/
User Function FGravaZA8(_cCodCli, _cLoja)
Local _lRet         := .F.                                      As Logical
Local _nSaldo       := 0                                        As Numeric
Local _cAliasPesq  	:= GetNextAlias()				            As character
Local _cUtilizado   := "U"                                      As Character 

Default _cCodCli	:= ""
Default _cLoja		:= ""

Begin Sequence 
	If Empty(_cCodCli)
		Break
	Endif 
    If Empty(_cLoja) 
        _cLoja := U_XLJLCREDito(_cCodCli)   //zpecfuna
    Endif 

	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
		SELECT 	NVL(SUM(ZA8.ZA8_SALDO),0) OVER () AS NSALDO
		FROM    %Table:ZA8% ZA8
        WHERE   ZA8.%NotDel% 
            AND ZA8.ZA8_FILIAL 	= %xFilial:ZA8%
            AND ZA8.ZA8_STATUS  NOT IN(%Exp:_cUtilizado%) 
            AND ZA8.ZA8_CODCLI  = %Exp:_cCodCli%
            AND ZA8.ZA8_LOJACL  = %Exp:_cLoja%
	EndSql
    If (_cAliasPesq)->(!Eof()) .And.  (_cAliasPesq)->NSALDO > 0
        _nSaldo := (_cAliasPesq)->NSALDO
    Endif

    If 	Reclock("SA1", .F.)
	    SA1->a1_xlcdepa := _nSaldo
	    SA1->(MsUnlock())
    Else 
		Break
    Endif
	_lRet := .T.
End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet


