#Include "TOTVS.CH"

/*/{Protheus.doc} F340FLCP
Ponto de entrada permite implementar uma expressão complementar no filtro de títulos.
@type       User Function
@author     RB
@since      25/08/2025
@project    Caoa
/*/
User Function F340FLCP()
	Local cFiltro := ""

	If FindFunction("u_EvsRSqlPE")
		cFiltro += u_EvsRSqlPE(1)	//2 Retorna em formato SQL
		//msgalert( cFiltro)  //remover
	Endif

Return cFiltro
