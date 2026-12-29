#Include 'totvs.ch'

/*/ F240AFIL
Ponto de Entrada que adiciona Filtro nos titulos de Borderô a Pagar
Author : Rodrigo Salomão
Since  : 14/10/2025
Link   : https://tdn.totvs.com/display/public/PROT/DT_F240AFIL_permite_alterar_filtro_selecao_titulos
/*/
User Function F240AFIL()

	////////////////////////
	/// Variaveis Gerais ///
	////////////////////////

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
	Endif

	If FindFunction( "U_F0144001" ) // Filtro Avançado
		cRet += u_F0144001()
	Endif

	cRet += " AND E2_XBLOCKP = ' ' "

Return(cRet)
