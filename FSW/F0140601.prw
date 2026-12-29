#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} F0140601
Ajusta o campo F25_STATUS com o conteudo "P" (Pendente) apos a exclusao pelo MATA901
@type function
@version 12.1.2210
@author Renato B
@since 24/11/2025
/*/
User Function F0140601()
	Local cQryTmp   := "" as character
	Local _nRecnP25 as numeric

	cQryTmp += "SELECT DISTINCT P25.R_E_C_N_O_ RECP25 FROM " + RetSqlname("P25")+" P25 " +CRLF
	cQryTmp += "WHERE P25_CHVNFE = ? AND P25_STATUS = ? AND P25.D_E_L_E_T_ = ? " +CRLF
	cQryTmp := ChangeQuery(cQryTmp)
	If (_nRecnP25 := MPSysExecScalar(cQryTmp, 'RECP25', {SF1->F1_CHVNFE, 'S', ' '})) > 0
		P25->(DBGOTO( _nRecnP25))
		If RECLOCK("P25",.F.)
			P25->P25_STATUS := "P"
			P25->( MsUnlock())
		Endif
	Endif

Return
