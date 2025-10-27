#INCLUDE "TOTVS.CH"
/*
=====================================================================================
Programa.:              MT250SAL
Autor....:              Atilio Amarilla
Data.....:              05/09/2019
Descricao / Objetivo:   PE na rotina de apontamento simples (MATA250)
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos - GAP ACD003 Apontamento BarCode
Obs......:              - U_CMVPCP13 - Verifica saldo WMS. Recalcula se negativo.
=====================================================================================
*/
User Function MT250SAL()

	Local _aSalWMS	:= PARAMIXB[1]
	
	//MsgStop("MT250SAL")
	
	//MsgStop("FunName() " + FunName() )
	
	If FunName() == "CMVPCP05" .And. IntWms() .And. SuperGetMv("MV_WMSNEW",.F.,.F.)
		//MsgStop("MT250SAL CMVPCP05")
		
		If FindFunction("U_CMVPCP13")
			//MsgStop("MT250SAL CMVPCP05 CMVPCP13")
		
			_aSalWMS	:= U_CMVPCP13( _aSalWMS )

		EndIf
	EndIf
	
	If IntWms() .And. SuperGetMv("MV_WMSNEW",.F.,.F.)
		//fZerEmp()
	EndIf

Return _aSalWMS


Static Function fZerEmp()
Local cUpdate := ""

	//limpa a reserva e qaclass.
	cUpdate += CRLF +  " UPDATE " + RetSqlName("SB2")
	cUpdate	+= CRLF +  " SET B2_QACLASS = 0, B2_RESERVA = 0, B2_QEMP = 0 "
	cUpdate += CRLF +  " WHERE B2_FILIAL = '" + FWxFilial("SB2") + "'"
	cUpdate += CRLF +  " AND B2_LOCAL = 'PRD' "
	cUpdate += CRLF +  " AND ( B2_QACLASS <> 0  OR B2_RESERVA <> 0  OR B2_QEMP <> 0 ) "
	cUpdate += CRLF +  " AND D_E_L_E_T_ = ' ' "
	_nStatus := TcSqlExec(cUpdate)
	
	//limpa a reserva e qaclass.
	cUpdate := " "
	cUpdate += CRLF + " UPDATE " + RetSqlName("SB8")
	cUpdate	+= CRLF + " SET B8_QACLASS = 0, B8_EMPENHO = 0 "
	cUpdate += CRLF + " WHERE B8_FILIAL = '" + FWxFilial("SB8") + "' "
	cUpdate += CRLF + " AND B8_LOCAL = 'PRD' "
	cUpdate += CRLF + " AND ( B8_QACLASS <> 0 OR B8_EMPENHO <> 0 ) "
	cUpdate += CRLF + " AND D_E_L_E_T_ = ' ' "
	_nStatus := TcSqlExec(cUpdate)

Return

/*
User Function MT680VAL()
	Local lRet := .T.       
	
	lRet := MsgYesNo("Deseja continuar?", "Atenção")
	
Return lRet
MT250SAL_PE
WMSSQAB2_PE
WMSQENES_PE
WMSQYSEP_PE

*/
