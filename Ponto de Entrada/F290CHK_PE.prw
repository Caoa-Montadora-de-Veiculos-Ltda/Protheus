#Include "TOTVS.Ch"

/*/{Protheus.doc} F290CHK 
    Ponto de entrada que permite substituir filtro padrão para seleção de títulos - Fatura
    @type  Function
    @author Gilvan Reis
    @since 12/08/2025
/*/

User function F290CHK()
	Local cFiltro := PARAMIXB

	If FindFunction("u_EvsRSqlPE")
		cFiltro += u_EvsRSqlPE(1)	//2 Retorna em formato SQL
		//msgalert( cFiltro)  //remover
	Endif

Return cFiltro
