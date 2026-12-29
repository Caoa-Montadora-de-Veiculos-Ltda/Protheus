#Include 'Protheus.ch'
/*/{Protheus.doc} F590INC
Ponto de entrada no final da inclusão do titulo no borderô.
@author     Pedro Oliveira
@since      11/08/2026
@version    1.0 
/*/
//---------------------------------------------------------------------
User Function F590INC()

    Local aArea := GetArea()
	
    RECLOCK("SE2",.F.)
        SE2->E2_XBCOPAG := cPort590
        SE2->E2_XAGEPAG := cAgen590
        SE2->E2_XCTAPAG := cConta590
    SE2->(MSUNLOCK())

	RestArea(aArea)

Return()
