#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"
#Include "fw-tlpp-object.th"

#define CRLF chr(13) + chr(10)

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZATAF31A
Rdmake 	responsavel pelo autorização de Remessas por parte do Solicitanta 
@class    	Nao Informado
@from       Nao Informado
@param      Nao Informado
@attrib    	Nao Informado
@protected  Nao Informado
@author     DAC Denilso 
@single		27/08/2025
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
Function U_ZFATF31A()
Local _aArea 		:= GetArea()											As ARRAY
Local _cUsrSol		:= RetCodUsr()											As CHARACTER
Local _cGrpMot      := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))		As CHARACTER   //Grupo filiisas Montadora
Local _oBrowse																As OBJECT

Begin Sequence
	If !( AllTrim(FWCodFil()) $ _cGrpMot )
		FWAlertWarning("Esta Filial não eta habilitada para acesso, não possui permissão para Acesso Solicitação Remessa ZFATF031 !","ATENCAO")
		Break
	Endif 

	INCLUI  := .F. 
	ALTERA 	:= .F.
	//Verificar liberação Usuário e se executa na Empresa/Filial
  	DBSELECTAREA('ZZR')	// Cadastro solitação aprovação Remessa
 	_oBrowse := FWMBrowse():New()
	_oBrowse:SetMenuDef("ZFATF31A")
	//Definimos o título que será exibido como método SetDescription
	_oBrowse:SetDescription("Aprovação Solicitação de Remessa de Veículos")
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
	//_oBrowse:SetFilterDefault( "ZZR_SOLTPA NOT IN  ('A','R') AND ZZR_USUSOL = '"+_cUsrSol+"'" 
	_oBrowse:SetFilterDefault( "ZZR_USUSOL == '"+_cUsrSol+"' .AND. ZZR_STATUS == '2' .AND. ZZR_SOLAPR == ' ' " )

	//Desliga a exibição dos detalhes
	_oBrowse:DisableDetails()
    //Ativamos a classe
	_oBrowse:Activate()
	//_oTimer := TTimer():New(30000, {|| _oBrowse:ForceRefresh() }, _oBrowse )
	//_oTimer:Activate()

End Sequence
RestArea(_aArea)
Return Nil


//-------------------------------------------------------------------
// Montar o menu Funcional
//-------------------------------------------------------------------
Static Function MenuDef()
Local _aRotina := {}
Begin Sequence
	ADD OPTION _aRotina TITLE "Aprovar" 				ACTION "U_ZFT31APR" 				OPERATION 2 ACCESS 0
	ADD OPTION _aRotina TITLE "Reprovar"    			ACTION "U_ZFT31REP" 				OPERATION 2 ACCESS 0
End Sequence	
Return _aRotina


/*/{Protheus.doc} ZFATF031NFR
Função responsavel por Aprovar Solicitação de Remessa
@type function
@author 	DAC- Denilso
@since 		08/07/2025
@version 	1.0
/*/
Function U_ZFT31APR()
Local _cMsg			:= ""														As CHARACTER
Local _cGrupoApv   	:= AllTrim(SuperGetMv("CAOA_NFR10", .F., "000010"))			As CHARACTER
Local _cTpdocPar   	:= SuperGetMv("CAOA_NFR09", .F., "ZR")						As CHARACTER
Local _cStatus   	:= ""														As CHARACTER
Local _lRet 		:= .F. 														As LOGICAL
Local _nRegZZR 		:= ZZR->(Recno())											AS NUMERIC
Local _aMsg			:= {}														As ARRAY
Local _nPos																		As NUMERIC

Begin Sequence 
	If Empty(ZZR->ZZR_CC)
		Aadd(_aMsg, "Solicitacao de Remessa nao esta informada Centro de Custo !" )
		_cStatus := "1"   //problemas verificar
		Break 
	Endif 

 	//aButtons := {{.F.,Nil},{.F.,Nil},{.F.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,"Salvar"},{.T.,"Cancelar"},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil}}
    //SetFunName("ZFATF031_MVC")
	//FWExecView('Aprovação Solicitacao de Remessa Veiculo','ZFATF031_MVC', MODEL_OPERATION_VIEW, , { || .T. }, , ,aButtons )
	FWExecView('Aprovação Solicitacao de Remessa Veiculo','ZFATF031_MVC', MODEL_OPERATION_VIEW )
	If !FWAlertYesNo( "Confirma a Aprovação da Solicitação de Remessa", 'ZFT31APR' )
		Break 
	Endif 
	_lRet := .T. 
	Begin Transaction 
		_lRet := U_ZGENSCR(ZZR->ZZR_NUM, _cTpdocPar, _cGrupoApv, ZZR->ZZR_OBS)
	End Transaction
	ZZR->(DbGoto(_nRegZZR))
	If _lRet
		Aadd(_aMsg, "Solicitante Aprovou Solicitacao Remessa em "+DtoC(Date())+" "+SubsTr(Time(),1,5))
	Else 
		_cStatus := "1"   //problemas verificar
		Aadd(_aMsg, "Nao gerou processo de Aprovacao, ocorreu erro na gravaçao !")
	Endif
End Sequence 
If Len(_aMsg) > 0
	_cMens := "Ref. Aprovacao Solicitante para Solicitacao Remessa em "+DtoC(Date())+" "+SubsTr(Time(),1,5) 
	For _nPos := 1 To Len(_aMsg)
		_cMens += CRLF + _aMsg[_nPos]
	Next 
	U_ZFT31ZZR("A", /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/,_cStatus, _cMsg)
    U_ZGenConOut("ZFATF031 "+_cMens,"ZFATF31A")
	FWAlertWarning(_cMens,"ATENCAO")
Endif 

Return Nil



/*/{Protheus.doc} U_ZFT31REP
Função responsavel Reprovar Solicitação de Remessa
@type function
@author 	DAC- Denilso
@since 		28/07/2025
@version 	1.0
/*/
Function U_ZFT31REP()
Local _cMsg			:= ""														As CHARACTER
Local _aMsg			:= {}														As ARRAY
Local _nPos																		As NUMERIC

Begin Sequence 
	FWExecView('Aprovação Solicitacao de Remessa Veiculo','ZFATF031_MVC', MODEL_OPERATION_VIEW )
	If !FWAlertYesNo( "Confirma a Rejeicao da Solicitação de Remessa", 'ZFT31APR' )
		Break 
	Endif 
	_cStatus := "7"   //problemas verificar
	Aadd(_aMsg, "Solicitante Rejeitou a Solicitacao de Remessa!")
End Sequence 
If Len(_aMsg) > 0
	_cMens := "Ref. Rejeicao Solicitante para Solicitacao Remessa em "+DtoC(Date())+" "+SubsTr(Time(),1,5)
	For _nPos := 1 To Len(_aMsg)
		_cMens += CRLF + _aMsg[_nPos]
	Next 
	U_ZFT31ZZR("R", /*Pedido*/, /*Nota*/, /*Serie*/, /*Chassi*/,_cStatus, _cMsg)
    U_ZGenConOut("ZFATF031 "+_cMens,"ZFATF31A")
	FWAlertWarning(_cMens,"ATENCAO")
Endif 
Return Nil



