#Include "Protheus.ch"
#Include "TopConn.ch"

/*/{Protheus.doc} MA330FIM
Ponto de entrada MA330FIM, que será executado após todo o processamento do recalculo do custo médio 
para zerar os valores para os produtos que ficarem sem quantidade no final do perí­odo.
@author Dione Oliveira
@since 16/03/2026
*/

User Function MA330FIM()

	Local cQuery := ""
	
	cQuery	+= "UPDATE " + RetSqlName("SB2") + " SET B2_VFIM1 = 0 " + CRLF
	cQuery	+= "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery	+= "AND B2_FILIAL = '" + FWxFilial("SB2") + "' " + CRLF
	cQuery	+= "AND B2_QFIM = 0 " + CRLF
	cQuery	+= "AND (B2_VFIM1 BETWEEN 0.01 AND 0.09 OR B2_VFIM1 BETWEEN -0.09 AND -0.01)" + CRLF
	
	If (TcSqlExec(cQuery)) < 0
		DisarmTransaction()
		MemoWrite("\sql\MA330FIM_NaoExecutou.sql",cQuery) 
	Else
		TcSqlExec("Commit")
		MemoWrite("\sql\MA330FIM_Executou.sql",cQuery) 
	EndIf

Return
