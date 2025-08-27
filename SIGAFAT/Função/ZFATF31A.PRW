#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"
#Include "fw-tlpp-object.th"

#define CRLF chr(13) + chr(10)

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZATAF31A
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
Function U_ZFATF31A()
Local _aArea 		:= GetArea()					As ARRAY
Local _cUsrSol		:= RetCodUsr()					As CHARACTER
Local _oBrowse										As OBJECT

Begin Sequence
	INCLUI  := .F. 
	ALTERA 	:= .F.

	//Verificar liberação Usuário e se executa na Empresa/Filial
  	DBSELECTAREA('ZZR')	// Cadastro solitação aprovação Remessa
 	_oBrowse := FWMBrowse():New()
	_oBrowse:SetMenuDef("ZATAF31A")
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
	_oBrowse:SetFilterDefault( "ZZR_USUSOL == '"+_cUsrSol+"' .AND. ZZR_STATUS == '2' " )

	//Desliga a exibição dos detalhes
	_oBrowse:DisableDetails()
    //Ativamos a classe
	_oBrowse:Activate()
	_oTimer := TTimer():New(30000, {|| _oBrowse:ForceRefresh() }, _oBrowse )
	_oTimer:Activate()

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
Função responsavel por criar Solicitação de Remessa
@type function
@author 	DAC- Denilso
@since 		08/07/2025
@version 	1.0
/*/
Function U_ZFT31APR()
Local aButtons 																	As ARRAY
Local _cMsg		:= ""															As CHARACTER
Local _cGrupoApv   	:= AllTrim(SuperGetMv("CAOA_NFR10", .F., "000010"))			As CHARACTER

Begin Sequence 
 	aButtons := {{.F.,Nil},{.F.,Nil},{.F.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,"Salvar"},{.T.,"Cancelar"},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil},{.T.,Nil}}
	FWExecView('Aprovação Solicitacao de Remessa Veiculo','ZFATF031_MVC', MODEL_OPERATION_VIEW, , { || .T. }, , ,aButtons )
	If !FWAlertYesNo( "Confirma a Aprovação de Remessa", 'ZFT31APR' )
		Break 
	Endif 
 	RecLock("ZZR", .F.)
	_cMsg := "Solicitante Aprovou Remessa em "+DtoC(Date())+" "+SubsTr(Time(),1,5)
	ZZR->ZZR_SOLTPA		:= "A"
	ZZR->ZZR_SOLAPR		:= RetCodUsr()
	ZZR->ZZR_SOLDTA		:= Date()
	//ZZR->ZZR_SOLHSA		:= SubsTr(Time(),1,5) 	
	//Gravar msgem na Trilha Solicitação	
	ZZR->ZZR_OBSMOV 	:= Upper(_cMsg) + CRLF + AllTrim(ZZR->ZZR_OBSMOV)
	ZZR->(MsUnlock())

	If !U_ZGENSCR(ZZR->ZZR_NUM, _cTpdocPar, _cGrupoApv, ZZR->ZZR_OBS)
		_cMsg 	:= "Não gerou processo de Aprovacao !"
 		RecLock("ZZR", .F.)
		ZZR->ZZR_OBSMOV 	:= Upper(_cMsg) + CRLF + AllTrim(ZZR->ZZR_OBSMOV)
		ZZR->(MsUnlock())
		Help( ,,"ATENCAO", , _cMsg,1,0)
	Endif
End Sequence 

Return Nil


/*
 If SA2->(DbSeek(FWxFilial('SA2') + "F00002"))
        SetFunName("MATA020")
        FWExecView('Visualizacao Teste', 'MATA020', MODEL_OPERATION_VIEW)
        SetFunName(cFunBkp)
*/
