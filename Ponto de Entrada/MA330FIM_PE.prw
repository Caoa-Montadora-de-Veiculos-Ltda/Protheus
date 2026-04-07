#Include "Protheus.ch"
#Include "TopConn.ch"

/*/{Protheus.doc} MA330FIM
Ponto de entrada MA330FIM, que será executado após todo o processamento do recalculo do custo médio 
para zerar os valores para os produtos que ficarem sem quantidade no final do perí­odo.
@author Dione Oliveira
@since 16/03/2026
*/

User Function MA330FIM()

	Local cQuery   := ""
	Local lLogProc := SuperGetMV("CAOA_LOGCUS", .F., .F.) //Ativa log de processo para monitoramento e auditoria 
	
	cQuery	+= " UPDATE " + CRLF
	cQuery  += "    " + RetSqlName("SB2") + CRLF
	cQuery  += " SET " + CRLF
	cQuery  += "    B2_VFIM1 = 0 " + CRLF
	cQuery	+= " WHERE " + CRLF
	cQuery	+= "     D_E_L_E_T_ = ' ' " + CRLF
	cQuery	+= " AND B2_FILIAL  = '" + FWxFilial("SB2") + "' " + CRLF
	cQuery	+= " AND B2_QFIM    = 0 " + CRLF
	cQuery	+= " AND (B2_VFIM1 BETWEEN 0.01 AND 0.09 OR B2_VFIM1 BETWEEN -0.09 AND -0.01)" + CRLF
	
	If (TcSqlExec(cQuery)) < 0
		DisarmTransaction()
		If lLogProc
			MemoWrite("\sql\MA330FIM_NaoExecutou.sql",cQuery) 
		EndIf
	Else
		TcSqlExec("Commit")
		If lLogProc
			MemoWrite("\sql\MA330FIM_Executou.sql",cQuery) 
		EndIf
	EndIf

    //Ver se ainda � necess�rio
Return
