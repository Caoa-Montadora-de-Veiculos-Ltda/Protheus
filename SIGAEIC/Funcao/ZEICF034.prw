#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'
#include 'RwMake.ch'

/*
=====================================================================================
Programa.:              ZEIC034
Autor....:              CAOA - Ademar Junior
Data.....:              21/04/2025
Descricao / Objetivo:   Realizar o Update Na Tabela SW7 e SW8
Doc. Origem:            
Solicitante:            Nayara Magalhaes Alves Soares Filho.
Uso......:              
Obs......:
=====================================================================================
*/

#Define CRLF Chr(13) + Chr(10)

User Function ZEICF034()
    Local	aArea 	   := FwGetArea()
	Local	cPro       := Space(15)
	Local	cAprocesso := Space(15)
	Local	aPergs     := {}
	Private	oReport
    //Private cPerg   := PadR ("ZWMSF20X", Len (SX1->X1_GRUPO))

  	aAdd(aPergs, {1,"Do processo: "	 ,cPro, /*Pict*/	,/*Valid*/	,/*F3*/	,/*When*/,50,.T.})  //MV_PAR01
	aAdd(aPergs, {1,"Até o Processo:",cAprocesso, /*Pict*/	,/*Valid*/,/*F3*/ ,/*When*/,50,.T.})  //MV_PAR02

	If ParamBox(aPergs, "Correção da NCM", , , , , , , , , .F., .F.)
		// Verificar se os campos foram preenchidos corretamente
        oReport := ZEICF34()
	EndIf

	FWRestArea(aArea)
	//CriSx1()
	//ZWMSF20A()

Return


Static Function ZEICF34(cArquivo)
    Local cQry		 := " "
	Local cAliasTRB	 := GetNextAlias()
	Local nAtual     := 0
	Local cUPdateW7  := " "
	Local cUPdateW8  := " "
    Local nTotal     := 0
	//Local lFinal     := .F.
	_cHoraIni        := Time()

	If Select( (cAliasTRB) ) > 0
		(cAliasTRB)->(DbCloseArea())
	EndIf

cQry +=" SELECT  W7_HAWB PROCESSO, W7_COD_I PRODUTO,W7.W7_NCM NCM,W7.W7_EX_NCM EX_NCM, B1_POSIPI B1_NCM,B1_EX_NCM,W7.R_E_C_N_O_ AS W7_Recno, W8.R_E_C_N_O_ AS W8_Recno " + CRLF
//cQry +=" 'UPDATE  ABDHDU_PROT.SW7010  SET W7_NCM = '''|| TRIM(B1_POSIPI)||''' ,W7_EX_NCM  ='''||TRIM(' ' FROM B1_EX_NCM)||'''  where r_e_c_n_o_ =' || W7.R_E_C_N_O_ ||'' UPD_W7," + CRLF
//cQry +=" 'UPDATE  ABDHDU_PROT.SW8010  SET W8_TEC = '''|| TRIM(B1_POSIPI)||''' ,W8_EX_NCM  ='''||TRIM(B1_EX_NCM)||'''  where r_e_c_n_o_ =' || W8.R_E_C_N_O_ ||'' UPD_W8 "  + CRLF
cQry +=" FROM "+ RetSQLName( 'SW7' ) + "  W7 " 		    + CRLF
cQry +=" INNER JOIN "+ RetSQLName( 'SW8' ) +"  W8 "     + CRLF
cQry +=" ON W8_COD_I = W7_COD_I "                                 	+ CRLF
cQry +=" AND W7_HAWB BETWEEN " + MV_PAR01 + " AND " + MV_PAR02 + "" + CRLF
cQry +=" AND W7_HAWB = W8_HAWB"                                   	+ CRLF
cQry +=" AND W7_EX_NCM = W8_EX_NCM"                               	+ CRLF
cQry +=" INNER JOIN "+ RetSQLName( 'SB1' ) +" B1 " 		+ CRLF
cQry +=" ON W7_COD_I = B1_COD"           + CRLF
cQry +=" WHERE  W7.D_E_L_E_T_ = ' '"     + CRLF
cQry +=" AND B1.D_E_L_E_T_ = ' ' "       + CRLF
cQry +=" AND W8.D_E_L_E_T_ = ' ' "       + CRLF
cQry +=" AND B1.B1_POSIPI <>  W7.W7_NCM" + CRLF
cQry +=" AND B1.B1_POSIPI <>  W8.W8_TEC" + CRLF
cQry +=" AND W7_HAWB IN (SELECT W6_HAWB FROM "+ RetSQLName( 'SW6' ) +" SW6  WHERE  D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' ') " + CRLF
cQry +=" AND W8_HAWB IN (SELECT W6_HAWB FROM "+ RetSQLName( 'SW6' ) +" SW6  WHERE  D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' ') " + CRLF
cQry +=" AND B1_COD IN (SELECT W7_COD_I FROM "+ RetSQLName( 'SW7' ) +" SW7 "                                                                                 + CRLF
cQry +=" WHERE  D_E_L_E_T_ = ' ' "                                                                                                                                         + CRLF
cQry +=" AND W7_HAWB IN (SELECT W6_HAWB FROM "+ RetSQLName( 'SW6' ) +" SW6 WHERE  D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' '))"+ CRLF

	cQry := ChangeQuery(cQry)

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQry), cAliasTRB, .F., .T. )

	DbSelectArea((cAliasTRB))
	nTotReg := Contar(cAliasTRB,"!Eof()")
	(cAliasTRB)->(dbGoTop())
	
	If (cAliasTRB)->(!Eof())
	
		DbSelectArea((cAliasTRB))
		Count To nTotal
    	ProcRegua(nTotal)
    	(cAliasTRB)->(DbGoTop())
		If MsgYesNo("Essa Atualização será realizada dentro do Banco de Dados, alterando " + cValToChar(nTotal) + " Processo(s), Deseja seguir com a atualização ?")	

			While (cAliasTRB)->(!EoF())
		
				cMensagem := "Iniciado Atualização " + cValToChar(nAtual) + " de " + cValToChar(nTotal) 
             	IncProc(cMensagem, "Etapa " + cValToChar(nAtual))
				nAtual ++
				cB1_POSIPI 	:= 	AllTrim( (cAliasTRB)->B1_NCM)

				if Empty((cAliasTRB)->B1_EX_NCM)
					cB1_EX_NCM 	:= " "
				else
					cB1_EX_NCM 	:= 	AllTrim((cAliasTRB)->B1_EX_NCM)
				EndIf

				cW7_RECNO 	:= 	(cAliasTRB)->W7_Recno
				cW8_RECNO 	:= 	(cAliasTRB)->W8_Recno
				
				//cUPdateW7 := "UPDATE  ABDHDU_PROT.SW7010  SET W7_NCM = '" + cValToChar(cB1_POSIPI)+"',W7_EX_NCM  = '"+cValToChar(cB1_EX_NCM) +"' where r_e_c_n_o_ = "+  cValToChar(cW7_RECNO)
				//cUPdateW8 := "UPDATE  ABDHDU_PROT.SW8010  SET W8_TEC = '" + cValToChar(cB1_POSIPI)+"',W8_EX_NCM  = '"+cValToChar(cB1_EX_NCM) +"' where r_e_c_n_o_ = "+  cValToChar(cW8_RECNO)

                cUPdateW7 :=  " UPDATE " + RetSqlName("SW7") + CRLF
				cUPdateW7 +=  " SET W7_NCM = '" + cValToChar(cB1_POSIPI) + "', " + CRLF
				cUPdateW7 +=  " W7_EX_NCM  = '" + cValToChar(cB1_EX_NCM) + "' " + CRLF
				cUPdateW7 +=  " WHERE r_e_c_n_o_  = '" + cValToChar(cW7_RECNO) + "' " + CRLF
				
				cUPdateW8 :=  " UPDATE " + RetSqlName("SW8") + CRLF
				cUPdateW8 +=  " SET W8_TEC = '" + cValToChar(cB1_POSIPI) + "', " + CRLF
				cUPdateW8 +=  " W8_EX_NCM  = '" + cValToChar(cB1_EX_NCM) + "' " + CRLF
				cUPdateW8 +=  " WHERE r_e_c_n_o_  = '" + cValToChar(cW8_RECNO) + "' " + CRLF
				

				if TcSqlExec(cUPdateW7) < 0
						FWAlertSuccess( "Atualização "+ cValToChar(cUPdateW7)+ "..." )
				EndIf
				if TcSqlExec(cUPdateW8) < 0
						cMensagem := "Falha na atualização do Banco de Dados!" + CRLF + CRLF
						cMensagem += "/* ==== Query: ===== */" + CRLF
						cMensagem += cQry + CRLF + CRLF
						cMensagem += "/* ==== Mensagem: ===== */" + CRLF
						cMensagem += TCSQLError()
						ShowLog(cMensagem)
	
						//Se for para abortar o sistema, será exibido uma mensagem
						//If lFinal
						//	Final("zExecQry: Falha na operação. Contate o Administrador.")
						//EndIf
	
							//Se deu tudo certo, altera a flag de retorno
	                    //					
						//	lDeuCerto := .T.
						//EndIf
					
					EndIf
	           (cAliasTRB)->(DbSkip())

			EndDo
				FWAlertSuccess( "Finalizado a atualização "+ cValToChar(nAtual) + " de " + cValToChar(nTotal) + "..." )
		EndIf
	EndIf
		
Return
