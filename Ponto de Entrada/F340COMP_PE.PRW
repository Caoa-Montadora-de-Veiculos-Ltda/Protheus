#Include "TOTVS.CH"

/*/{Protheus.doc} F340COMP
Ponto de entrada permite validar o registro posicionado
@type       User Function
@author     RB
@since      22/09/2025
@project    Caoa
/*/
User Function F340COMP()
	Local lRet := .T.
	LOCAL cFiltro := ""

	If FindFunction("u_EvsRSqlPE")
		cFiltro += u_EvsRSqlPE(1)	//2 Retorna em formato SQL
		//msgalert( cFiltro)  //remover
		If FindFunction("u_EvsVerTit")
			lRet := u_EvsVerTit( cFiltro)
		Endif
	Endif

Return lRet

