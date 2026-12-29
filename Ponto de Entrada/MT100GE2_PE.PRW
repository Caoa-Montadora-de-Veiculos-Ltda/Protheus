#include "totvs.ch"
#include 'parmtype.ch'

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MT100GE2
Complementa a Gravação dos Títulos Financeiros a Pagar

@author Roberto Marques
@since 18/01/2025
@version 1.0
@see https://tdn.totvs.com/pages/releaseview.action?pageId=6085781
@history 14/03/2025;Wanderley M Silva;Ajustes de padronização de finte e validação para Entrega
/*/

User Function MT100GE2()

Local nOpc      := PARAMIXB[2]

    /*
    PARAMIXB[1]	Array of Record	ACols dos títulos financeiro a pagar	
    PARAMIXB[2]	Numérico	1=inclusão de títulos / 2=exclusão de títulos	
    PARAMIXB[3]	Array of Record	AHeader dos títulos financeiros a pagar	
    PARAMIXB[4]	Numérico	Numero da parcela sendo processada	
    PARAMIXB[5]	Numérico	Array das parcelas do titulo	
    */

    If nOpc == 1 // 1=inclusão de títulos, 2=exclusão de títulos
        SE2->E2_XTNATUR	:= SE2->E2_NATUREZ // Natureza de Operacao
    Endif

	//Define o TP SAP de acordo com a natureza - Chamado 000291/000541
	If ExistBlock("F0129101") .AND. nOpc == 1                     
		U_F0129101(FUNNAME())
	Endif

Return(Nil)
