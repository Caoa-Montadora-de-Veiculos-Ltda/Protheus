#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF036
    Monitor de limite de crédito - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    @see 
		Manual técnico Floor Plan
		Configurações para Análise/Bloqueio de Crédito: https://tdn.totvs.com/pages/releaseview.action?pageId=225950030
/*/
User Function ZFATF036()

Local cTitulo	:= "Monitor de Limite de Crédito" 									// Titulo do monitor
Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character	// GAP474 - ANAPOLIS

Begin Sequence

	If !(FwxFilial("ZB0") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF036")
		Break

	EndIf

	DbSelectarea("ZB0")
	ZB0->(DbSetOrder(1))
    oBrowse := FWMBrowse():New()

	// Configuracoes do browse principal
	oBrowse:SetAlias("ZB0")
	oBrowse:SetDescription(cTitulo)

	// Configuracoes adicionais do browse
	oBrowse:DisableDetails()
	oBrowse:SetAmbiente(.F.)
	oBrowse:SetWalkThru(.F.)
	oBrowse:ForceQuitButton()    

	// CRIAR LEGENDA PARA BLOQUEIO DE CRÉDITO
	oBrowse:AddLegend( "ZB0->ZB0_BLOQUE == '1' "	, "DISABLE"	, OemToAnsi("Bloqueado por Crédito")	)
	oBrowse:AddLegend( "ZB0->ZB0_BLOQUE == '2' "	, "ENABLE"	, OemToAnsi("Saldo Disponível")  		)

	// Botao para processar o calculo da Sugestao de compras
	//oBrowse:AddButton("Processar"  	, { || FwMsgRun(,{ | _oSay | ProcSuge( @_oSay) } , "Calculando Sugestao de Compras", "Aguarde..."	)  },,,, .F., 2 )
	oBrowse:AddButton("Enviar NF SAFRA"  	, { || ValidaBlqCli() },,,, .F., 2 )

	oBrowse:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
	oBrowse:Activate() 		// Exibe o browse

End Sequence

Return 

/*/{Protheus.doc} ValidaBlqCli
    Valida se o cliente está bloqueado por crédito
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    @see 
		Manual técnico Floor Plan
		Configurações para Análise/Bloqueio de Crédito: https://tdn.totvs.com/pages/releaseview.action?pageId=225950030
/*/
Static Function ValidaBlqCli()

Local cGrpMon := ZB0->ZB0_GRPMON

// Garante que está na área correta
DbSelectArea("ZB0")

If ZB0->ZB0_BLOQUE == '1'
    FWAlertWarning("Cliente bloqueado por crédito. Operação não permitida.", "Atenção")
    Return
EndIf

FwMsgRun(, { || U_SelNotas(cGrpMon) }, "Localizando Notas Fiscais do Grupo Econômico", "Aguarde..." )

Return
