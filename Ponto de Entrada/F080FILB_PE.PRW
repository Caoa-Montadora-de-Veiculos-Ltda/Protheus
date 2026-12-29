#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} F080FILB
Ponto de Entrada para filtro customizado na Baixa de Títulos (FINA080).
@author Renato B
@since 30/08/2024
@history	31/07/2026,	Plinio Ribeiro,	Ajuste na montagem do Filtro se EvsRSqlPE() retornar vazio
@history	16/09/2026,	Plinio Ribeiro,	Ajuste na montagem do Filtro E2_XBLOCKP - Bloqueio Adm CAOA (ID 006)
@version 1.1
/*/
User Function F080FILB()
	Local lAPROV 	:= GetMv("COA_WFAPRV")
	Local cFiltro	:= ""

	If FindFunction("u_EvsRSqlPE")
		cFiltro := u_EvsRSqlPE(1)	//1 Retorna em formato Sql
	EndIf

	If lAPROV
		If !Empty(cFiltro)
			cFiltro += " AND "
		EndIf
		cFiltro += " E2_XBLOCKP = ' ' AND E2_XSTAPRO NOT IN ('P','R') "
	EndIf

Return cFiltro
