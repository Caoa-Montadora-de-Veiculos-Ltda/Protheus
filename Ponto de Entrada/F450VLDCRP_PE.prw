#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} F450VLDCRP
Permite a alteração da ordem dos títulos apresentados para seleção, no momento de realizar a compensação entre carteiras.Deve retornar a nova chave para a Indregua
@type     function
@author      Renato B
@since       15/01/2026
/*/
User Function F450VLDCRP()

	Local lRet := .T.

	//Chamado 000577 - Retirar tela de filtro avançado na rotina
	// de troca/placa compensação CAZ02
	If FWIsInCallStack("U_CAZ02X")
		Return lRet
	EndIf
	
	If ExistBlock("F0153201")
		U_F0153201()
	Endif

Return lRet
