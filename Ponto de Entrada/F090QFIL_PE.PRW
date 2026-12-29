#include 'totvs.ch'

/*/{Protheus.doc} F090QFIL
Ponto de entrada para selecionar os títulos com filtros avençados personalizados 
da rotina u_F0144001.

@type user function
@author Fábio Andrade
@since 20/01/2025
/*/ 

User Function F090QFIL()

    Local cFiltro := PARAMIXB[1]
	Local cRet    := cFiltro
	Local aVars   := U_F0102005() //<== Carrega os Dados Salvos
	Local cRef2   := aVars[2]

	///////////////////////
	/// Adiciona Filtro ///
	///////////////////////

	U_F0102006("__cRef2") //<== Limpa as Variaveis após usar

	///Se tiver informado Referencia 2
	if !Empty(AllTrim(cRef2))
		cRet += " AND E2_XREFER2 LIKE ('%"+cRef2+"%') "
	EndIf 

	/* 
	+------------------------------------------------+
	| Denis Rodrigues - 12/06/2026 - GAP006          |
	| Realiza filtro para não mostrar os titulos que |
	| foram bloqueados pela rotina                   |
	| Bloqueio Adm. CAOA (F0100610.prw)              |
	+------------------------------------------------+ */
	cRet += " AND E2_XBLOCKP = ' ' AND E2_XSTAPRO NOT IN ('P','R') " //PCCRFO - 16/09/2026 - MIT031 (ID 006)

	If FindFunction( "U_F0144001" ) // Filtro Avançado
		cRet += u_F0144001()
	EndIf 

Return(cRet)
