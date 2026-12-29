#include "totvs.ch"
#include 'parmtype.ch'

//-----------------------------------------------------------------------------
/*/{Protheus.doc} FA290
Apos a Gravacao da fatura

@author Gilvan Reis
@since 28/01/2026
@version 1.0
/*/

User Function FA290()

    //Define o TP SAP de acordo com a natureza - Chamado 000291/000541
	If ExistBlock("F0129101")                   
		U_F0129101(FUNNAME())
	Endif

Return
