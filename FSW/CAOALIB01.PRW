#INCLUDE 'TOTVS.CH'


// BIBLIOTECA DE FUNCOES DA TELA BROWSE UTILIZANDO INSERT INTO
/*/{Protheus.doc} CriaTabelaTemp()
Cria Tabela temporaria com FwTemporaryTable
@author Renato B
@since 27/07/26
@version 1.0
@return Nil
/*/
User Function CriaTabelaTemp(oTempTable, cAliasTmp, aFields, aSeek)
	Local _nx

	If SELECT((cAliasTmp)) > 0
		(cAliasTmp)->(DbCloseArea())
	Endif
	
	oTempTable := FWTemporaryTable():New(cAliasTmp) //Cria a temporária
	oTempTable:SetFields( aFields ) 	//Define as colunas usadas

	//Cria índice com colunas setadas anteriormente
	If Valtype(aSeek)	<> "U"	//Habilita a utilização da pesquisa de registros no Browse
		For _nx := 1 To Len(aSeek)
			oTempTable:AddIndex( STRZERO(_nx,2), aSeek[_nx] )
		Next
	Endif

	oTempTable:Create() //	//Efetua a criação da tabela

	//Iremos mostrar uma mensagem para demonstrarmos um select direto no banco
	//ShowLog("SELECT * FROM " + oTempTable:GetRealName())

Return Nil
