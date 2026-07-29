#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF037
    Grava os logs e Status das integrações do SAFRA - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF037()

Local cTitulo	:= "Logs de integração - Floor Plan"								// Titulo do monitor
Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character	// GAP474 - ANAPOLIS

Begin Sequence

	If !(FwxFilial("ZB2") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF037")
		Break
		
	EndIf

	DbSelectarea("ZB2")
	ZB2->(DbSetOrder(1))
    oBrowse := FWMBrowse():New()

	// Configuracoes do browse principal
	oBrowse:SetAlias("ZB2")
	oBrowse:SetDescription(cTitulo)

	// Configuracoes adicionais do browse
	oBrowse:DisableDetails()
	oBrowse:SetAmbiente(.F.)
	oBrowse:SetWalkThru(.F.)
	oBrowse:ForceQuitButton()    

	// Botao para processar o calculo da Sugestao de compras
	oBrowse:AddButton("Processar Limite de Crédito"   , { || FwMsgRun( , { | _oSay | U_ZFATF032() , oBrowse:Refresh(.T.) } , "Processando Limite de Crédito", "Aguarde..."	   ) } ,,,, .F. , 2 )
	oBrowse:AddButton("Processar Retorno Faturamento" , { || FwMsgRun( , { | _oSay | U_ZFATF033() , oBrowse:Refresh(.T.) } , "Processando Retorno de Faturamento", "Aguarde..." ) } ,,,, .F. , 2 )
	oBrowse:AddButton("Processar Liquidações Diárias" , { || FwMsgRun( , { | _oSay | U_ZFATF034() , oBrowse:Refresh(.T.) } , "Processando Liquidações Diárias", "Aguarde..."	   ) } ,,,, .F. , 2 )

	oBrowse:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
	oBrowse:Activate() 		// Exibe o browse

End Sequence

Return 
