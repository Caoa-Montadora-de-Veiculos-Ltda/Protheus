#Include 'Protheus.ch'
#Include 'TbiConn.ch'

/*/{Protheus.doc} F240AFIL
Ponto de entrada que permite realizar um filtro na abertura do browse de borderô de pagamentos - Bordero
@author Gilvan Reis
@since 12/08/2025
/*/             
User function F240BROWSE()
	//Nao apresenta titulos bloqueados, pendentes de aprovacao ou reprovados
	Local cFiltro := ""

	If FindFunction("u_EvsRSqlPE")
		//Nao apresenta titulos bloqueados, pendentes de aprovacao ou reprovados
		cFiltro += u_EvsRSqlPE(1)   //1 Retorna em formato SQL
		//msgalert( cFiltro)  //remover
	Endif

Return cFiltro
