#Include 'Protheus.ch'
/*/{Protheus.doc} F590CAN
Ponto de entrada no final do cancelamento do titulo no borderô.
@author     Pedro Oliveira
@since      11/08/2026
@version    1.0 
/*/
//---------------------------------------------------------------------
User Function F590CAN()

    Local aArea := GetArea()
	
    RECLOCK("SE2",.F.)
        SE2->E2_XBCOPAG := ""
        SE2->E2_XAGEPAG := ""
        SE2->E2_XCTAPAG := ""
    SE2->(MSUNLOCK())

	RestArea(aArea)

Return()
