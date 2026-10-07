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
        // Legenda no Browse de acordo com a regra de saldo
        _oBrowse:AddLegend("ZA8_SALDO == 0", "RED",   "Encerrado")
        _oBrowse:AddLegend("ZA8_SALDO > 0",  "GREEN", "Saldo existente")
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
    ADD OPTION _aRotina TITLE "Cancelar"   ACTION "VIEWDEF.ZFATF041" OPERATION 8 ACCESS 0
Return _aRotina

/*-----------------------------------------------------------------------------
 ModelDef: Definição da regra de negócio e dados
-----------------------------------------------------------------------------*/
Static Function ModelDef()
Local oStruct                                       As object
Local oModel                                        As object
Local _cTitulo := "Controle de Credito a Vista"     As CharacTer
Local aCampos                                       As Array
Local i                                             As Numeric
Local cCampo                                        As Character
Local bWhen                                         As CodeBlock

    oStruct := FWFormStruct(1, "ZA8")
    DbSelectArea("SA6")
    // Aplica a regra de edição dinamicamente no MODELO (FWFormStruct 1)
    aCampos := oStruct:GetFields()
    For i := 1 To Len(aCampos)
        cCampo := aCampos[i][3]
        If cCampo == "ZA8_FILIAL"
            Loop
        EndIf
        // Utiliza macro substituição para amarrar o nome de cada campo no bloco
        bWhen := &( "{ |oFld| VldWhenZA8(oFld, '" + cCampo + "') }" )
        oStruct:SetProperty(cCampo, MODEL_FIELD_WHEN, bWhen)
    Next i

    // ------------------------------------------------------------------------
    // CRIANDO O GATILHO (TRIGGER): 
    // Quando ZA8_VLRDEP for preenchido, joga o mesmo valor para ZA8_SALDO
    // ------------------------------------------------------------------------
    //oStruct:AddTrigger("ZA8_VLRDEP", "ZA8_SALDO", {|| .T. }, {|| FwFldGet("ZA8_VLRDEP") })
    _bGatilho := {|oModel| ZFGatilho(oModel, 'ZA8_BANCO')}
	oStruct:AddTrigger( 'ZA8_BANCO'	, 'ZA8_CONTA ', { || .T. }	,_bGatilho )    

    _bGatilho := {|oModel| ZFGatilho(oModel, 'ZA8_VLRDEP')}
	oStruct:AddTrigger( 'ZA8_VLRDEP'	, 'ZA8_SALDO ', { || .T. }	,_bGatilho )    

    oModel := MPFormModel():New("ZA8MODEL")
    oModel:AddFields("ZA8MASTER", /*cOwner*/, oStruct)
    
    // Regra de inicialização que foi corrigida anteriormente
    oModel:SetActivate({|oMod| FwInitZA8(oMod)})

    oModel:SetDescription(_cTitulo)
   	oModel:SetPrimaryKey({'R_E_C_N_O_'})

Return oModel

Static function ZFGatilho(oModel, _xCampo)
Local _xRet                 As Variant  
Local _cVar                 As Character

Begin Sequence
	If Empty(_xCampo)
		Break 
	Endif 
    If AllTrim(_xCampo) == "ZA8_BANCO"
        _cVar := oModel:GetValue("ZA8_BANCO")
        If _cVar == SA6->A6_COD
            oModel:SetValue("ZA8_NOMBCO"	, AllTrim(SA6->A6_NOME))
            _xRet   := AllTrim(SA6->A6_CONTA)     
        Else 
		    _aRet 	:= GetAdvFVal('SA6',{'A6_COD','A6_AGENCIA','A6_DVAG',"A6_CONTA","A6_NOME"},FwxFilial("SA6")+_cVar,1)  //,{'','',}
            oModel:SetValue("ZA8_CONTA"	    , AllTrim(_aRet[4]))
            oModel:SetValue("ZA8_NOMBCO"	, AllTrim(_aRet[5]))
            _xRet   := _aRet[4]
        Endif 
    Else
		_xRet 		:= oModel:GetValue(_xCampo)
    Endif

End Sequence
Return _xRet 

/*-----------------------------------------------------------------------------
 ViewDef: Definição do Ecrã e Interface
-----------------------------------------------------------------------------*/
Static Function ViewDef()
Local oModel                            As object
Local oStruct                           As object
Local oView                             As object

    oModel  := FWLoadModel("ZFATF041")
    oStruct := FWFormStruct(2, "ZA8")
    oView   := FWFormView():New()

    // O bloqueio de campos não é mais feito na View, pois já está mapeado no ModelDef
    oView:SetModel(oModel)
    oView:AddField("VIEW_ZA8", oStruct, "ZA8MASTER")
    oView:CreateHorizontalBox("TELA", 100)
    oView:SetOwnerView("VIEW_ZA8", "TELA")
	oView:SetCloseOnOk({||.T.})

Return oView

/*-----------------------------------------------------------------------------
 Função: VldWhenZA8
 Objetivo: Avalia em runtime (tempo de execução) se o campo deve ser editável
-----------------------------------------------------------------------------*/
Static Function VldWhenZA8(oFld, cCampo)
Local nOper := oFld:GetOperation()
Local lRet  := .F.

    If nOper == 3 // Inclusão
        If cCampo $ "ZA8_BANCO|ZA8_AGENC|ZA8_DIGITO|ZA8_CONTA|ZA8_DTDEP|ZA8_VLRDEP|ZA8_ATIVO|ZA8_OBS"
            lRet := .T.
        EndIf
    ElseIf nOper == 4 // Alteração
        If cCampo $ "ZA8_ATIVO|ZA8_OBS" .And.  ZA8->ZA8_SALDO > 0 
            lRet := .T.
        EndIf
    ElseIf nOper == 7 // Cancelamento
        If cCampo == "ZA8_OBS"
            lRet := .T.
        EndIf
    EndIf

Return lRet

/*-----------------------------------------------------------------------------
 Função de Inicialização (Preenchimento Automático)
-----------------------------------------------------------------------------*/
Static Function FwInitZA8(oModel)
Local nOperacao := oModel:GetOperation()
Local cNextCod  := ""
Local oModelZA8 := oModel:GetModel("ZA8MASTER") // Acessa diretamente a estrutura de campos

    If nOperacao == 3 // Inclusão
        cNextCod := GetMaxCodZA8()
        
        // LoadValue injeta o valor na estrutura de dados ignorando a trava de tela (WHEN)
        oModelZA8:LoadValue("ZA8_COD"   , cNextCod)
        oModelZA8:LoadValue("ZA8_CODCLI", SA1->A1_COD)
        oModelZA8:LoadValue("ZA8_LOJACL", SA1->A1_LOJA)
        oModelZA8:LoadValue("ZA8_DTINC" , dDataBase)
        oModelZA8:LoadValue("ZA8_USUINC", RetCodUsr())
        oModelZA8:LoadValue("ZA8_ATIVO" , "1") // Padrão: Ativo

    ElseIf nOperacao == 7 // Cancelar
        // Injeta os dados do cancelamento silenciosamente
        oModelZA8:LoadValue("ZA8_DTCANC", dDataBase)
        oModelZA8:LoadValue("ZA8_USUCAN", RetCodUsr())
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

