#INCLUDE "Totvs.ch"
#INCLUDE "Protheus.ch"
#INCLUDE "Topconn.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 01/10/2025
Descricao: FUNCAO INTERMEDIARIA MANIPULACAO DAS ROTINAS PERSONALIZADAS DO MENU (EICLC100)
*/

#DEFINE _ENTER CHR(13)+CHR(10)

USER FUNCTION HUBEIC08(nOpcao)

	//DOCUMENTACAO
	IF nOpcao == 1
		
		U_IDEIC08()	//ROTINA DOCUMENTACAO DA CARTA DE COBRANCA

	//DESPESAS
	ELSEIF nOpcao == 2

		U_EIC08D() //ROTINA DEPESAS DA CARTA DE COBRANCA

	//BL's
	ELSEIF nOpcao == 3

		U_EIC08B() //ROTINA BLS DA CARTA DE COBRANCA

	//Swift
	ELSEIF nOpcao == 4

		U_EIC08E() //ROTINA SWIFT DA CARTA DE COBRANCA

	//Protocolo Siscomex
	ELSEIF nOpcao == 5

		U_EIC08F() //ROTINA PROTOCOLO SISCOMEX DA CARTA DE COBRANCA

	//Renovar Carta
	ELSEIF nOpcao == 6

		U_EIC08H() //ROTINA PROTOCOLO SISCOMEX DA CARTA DE COBRANCA

	//GERAR TITULO PROVISORIO CARTA DE COBRANCA
	ELSEIF nOpcao == 7
		
		FWMsgRun(, {|| fGeraTit(1) }, "Carta de Credito CAOA", "Carregando os Dados da Carta...")
 
	//EXCLUIR TITULOS PROVISORIO CARTA DE COBRANCA
	ELSEIF nOpcao == 8

		FWMsgRun(, {|| fGeraTit(2) }, "Carta de Credito CAOA", "Carregando os Dados da Carta...") 

	//GERAR TITULO DESPESA
	ELSEIF nOpcao == 9

		FWMsgRun(, {|| fGeraDespesa(1) }, "Carta de Credito CAOA", "Carregando os Dados da Depesa...") 

	//EXCLUIR TITULO DESPESA
	ELSEIF nOpcao == 10

		FWMsgRun(, {|| fGeraDespesa(2) }, "Carta de Credito CAOA", "Carregando os Dados da Depesa...") 

	//ASSOCIACAO EM MASSA
	ELSEIF nOpcao == 11 

		FWMsgRun(, {|| U_EIC08G() }, "Carta de Credito CAOA", "Carregando os Dados PO...") 

	//RASTREAMENTO TRACKING LC
	ELSEIF nOpcao == 12 

		FWMsgRun(, {|| U_EIC08I() }, "Carta de Credito CAOA", "Carregando os Dados da Carta...") 

	ENDIF

RETURN

//Gera Titulo provisorio da Carta de Credito.
Static Function fGeraTit(nOpcao)
	
	Local cQuery := ""
	Local cAlias := GetNextAlias()

	cQuery := " SELECT SE2.R_E_C_N_O_ AS RECNOSE2 "
	cQuery += " FROM " + RetSqlName("SE2") + " SE2 "
	cQuery += " WHERE 1=1 " 
	cQuery += " AND SE2.D_E_L_E_T_ 	= ' ' " 
	cQuery += " AND SE2.E2_TIPO 	= 'PR ' "
	cQuery += " AND SE2.E2_FILIAL 	= '" + SUBSTR(SWC->WC_FILIAL,1,4) + "' "
	cQuery += " AND SE2.E2_FILORIG 	= '" + SWC->WC_FILIAL + "' "
	cQuery += " AND SE2.E2_XLC 		= '" + SWC->WC_LC_NUM + "' "
	
	TCQUERY cQuery NEW ALIAS (cAlias)

	// - INCLUSAO/ALTERACAO
	IF nOpcao = 1

		If (cAlias)->(!Eof())
			
			dbSelectArea("SE2")
			SE2->(dbSetOrder(1))
			SE2->(DbGoTo((cAlias)->RECNOSE2))

			IF SE2->E2_SALDO != SE2->E2_VALOR

				MsgInfo("Titulo ja gerado e possui baixas. Nao poderá ser alterado/excluido." + _ENTER + _ENTER + "Favor estornar as baixas realizadas para proseguir.","Carta de credito CAOA.")
				SE2->(DbCloseArea())
				Return

			ENDIF


			IF MsgYesNo("Titulo ja gerado para esta Carta de Credito" + _ENTER + _ENTER + "Deseja alterar o titulo?","Carta de Creido CAOA")
				
				FinA050(,,4)
				SE2->(DbCloseArea())
				
			ENDIF

		ELSE
						
			//PRIMEIRA INCLUSAO CHAMA A ROTINA FINA050
			FinA050(,,3)
			SE2->(DbCloseArea())

		ENDIF

	//EXCLUSAO
	ELSE

		If (cAlias)->(!Eof())
		
			dbSelectArea("SE2")
			SE2->(dbSetOrder(1))
			SE2->(DbGoTo((cAlias)->RECNOSE2))
			
			FinA050(,,5)
			SE2->(DbCloseArea())
			MsgInfo("Titulo Excluido com sucesso.","Carta de credito CAOA.")

		ELSE
		
			MsgInfo("Titulo nao encontrado para esta Carta de Credito.","Carta de credito CAOA.")
			SE2->(DbCloseArea())
		
		ENDIF


	ENDIF

	(cAlias)->(DbCloseArea())
	
Return

//Gera Titulo da despesa posicionada.
Static Function fGeraDespesa(nOpcao)
	
	Local cQuery := ""
	Local cAlias := GetNextAlias()
	Local cFunBkp := FunName()

	cQuery := " SELECT SE2.R_E_C_N_O_ AS RECNOSE2 "
	cQuery += " FROM " + RetSqlName("SE2") + " SE2 "
	cQuery += " WHERE 1=1 " 
	cQuery += " AND SE2.D_E_L_E_T_ 	= ' ' " 
	cQuery += " AND SE2.E2_TIPO 	= 'TX ' "
	cQuery += " AND SE2.E2_FILIAL 	= '" + SUBSTR(SWC->WC_FILIAL,1,4) + "' "
	cQuery += " AND SE2.E2_FILORIG 	= '" + SWC->WC_FILIAL + "' "
	cQuery += " AND SE2.E2_XLC 		= '" + Z15->Z15_LC + "' "
	cQuery += " AND SE2.E2_XDSPEIC 	= '" + Z15->Z15_DESP + "' "
	
	TCQUERY cQuery NEW ALIAS (cAlias)

	// - INCLUSAO/ALTERACAO
	IF nOpcao = 1
	
		If (cAlias)->(!Eof())
			
			dbSelectArea("SE2")
			SE2->(dbSetOrder(1))
			SE2->(DbGoTo((cAlias)->RECNOSE2))

			IF SE2->E2_SALDO != SE2->E2_VALOR

				MsgInfo("Titulo ja gerado e possui baixas. Nao poderá ser alterado/excluido." + _ENTER + _ENTER + "Favor estornar as baixas realizadas para proseguir.","Carta de credito CAOA.")
				SE2->(DbCloseArea())
				Return

			ENDIF

			IF 	MsgYesNo("Titulo ja gerado para esta Despesa" + _ENTER + _ENTER + "Deseja alterar o titulo?","Carta de Credito CAOA")

				SetFunName("U_EIC08D")
				FinA050(,,4)
				SetFunName(cFunBkp)
				SE2->(DbCloseArea())
			
			ENDIF

		ELSE
			
			//PRIMEIRA INCLUSAO CHAMA A ROTINA FINA050
			SetFunName("U_EIC08D")
			FinA050(,,3)
			SetFunName(cFunBkp)
			SE2->(DbCloseArea())

		ENDIF

	//EXCLUSAO
	ELSE

		If (cAlias)->(!Eof())
			
			dbSelectArea("SE2")
			SE2->(dbSetOrder(1))
			SE2->(DbGoTo((cAlias)->RECNOSE2))
			
			SetFunName("U_EIC08D")
			FinA050(,,5)
			SetFunName(cFunBkp)
			MsgInfo("Titulo Excluido com sucesso.","Carta de credito CAOA.")

		ELSE

			MsgInfo("Titulo nao encontrado para esta Depesa.","Carta de credito CAOA.")
			SE2->(DbCloseArea())
			Return

		ENDIF


	ENDIF

	(cAlias)->(DbCloseArea())

Return
