#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} F390BFIL
Ponto de Entrada para filtro customizado na Cheques sobre Títulos (FINA390).
@author Renato B
@since 24/10/2024
@version 1.1
/*/
User Function F390BFIL()
	Local cFiltro	:= ""

	If FindFunction("u_EvsRSqlPE")
		cFiltro += u_EvsRSqlPE(1)	//1 Retorna em formato Sql
	Endif

Return cFiltro
