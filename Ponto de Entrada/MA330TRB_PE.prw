#include "totvs.ch"
#include "topconn.ch"
#include "tbiconn.ch"
#include "apwebsrv.ch"
#include "apwebex.ch"
#define CRLF chr(13) + chr(10)             
/*
==========================================================================================================
Programa.:              MA330TRB
Autor....:              Joni Lima         
Data.....:              06/05/2019 
Descricao / Objetivo:   Altera as movimentacoes na rotina do calculo do custo medio                         
Doc. Origem:            http://tdn.totvs.com/pages/releaseview.action?pageId=6087642, http://tdn.totvs.com/display/public/mp/Ponto+de+Entrada+MA330TRB
Solicitante:            Cliente
Uso......:              CAOA
==========================================================================================================
*/
User Function MA330TRB()
	
	Local cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
	Local cQuery   := ""
	Local cOpLst   := ""
	Local lLogProc := SuperGetMV("CAOA_LOGCUS", .F., .F.) //Ativa log de processo para monitoramento e auditoria 
	Local aAreaTRB := TRB->(GetArea())
		
	If !(AllTrim(FWCodFil()) $ cGrpPec)
		RestArea(aAreaTRB)
		Return()
	EndIf

	While !TRB->(EOF());
		.AND. TRB->TRB_ALIAS == "SD3"
		
		If !Empty(TRB->TRB_OP) 
			cOpLst += "'" + TRB->TRB_OP + "',"
		EndIf
		
		TRB->(dbSkip())
	End	

	If Empty(cOpLst)
		RestArea(aAreaTRB)
	Return()
	
	cQuery := " UPDATE "
	cQuery += "    " + RetSqlName("SD3") 
	cQuery += " SET "
	cQuery += "    D3_DTLANC = ' ' "
	cQuery += " WHERE 
	cQuery += "	       D_E_L_E_T_ = ' ' "
	cQuery += "    AND D3_FILIAL = '" + xFilial("SD3") + "' "
	cQuery += "    AND D3_OP IN (" + Left(cOpLst, Len(cOpLst) - 1) + ") "
	cQuery += "    AND D3_DTLANC <> ' ' " // Atualiza apenas quem precisa
        
    If TCSqlExec(cQuery) < 0
		cMsg := "Erro ao atualizar SD3 - Erro: " + AllTrim(TCSqlError()) + " + DTOC(Date()) + " - " + Time()
		If lLogProc
			ConOut(cMsg)
		Else
			MsgAlert(cMsg, "Atenção")	
		EndIf
	EndIf

	RestArea(aAreaTRB)
Return
