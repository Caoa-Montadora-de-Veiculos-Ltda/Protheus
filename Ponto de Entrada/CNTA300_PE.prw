#include "TOTVS.ch"
#include "FWMVCDEF.ch"

/*/{Protheus.doc} CNTA300
			PE de manutenção de contratos - Ponto de entrada padrão MVC
			Permite adicionar rotinas ao menu na alteração e outros pontos
@type  		Function
@author 	Edson Bella
@since 		19/11/2025
@version 	version
@param 		param_name, param_type, param_descr
@return 	return_var, return_type, return_description
@obs		Ponto de entrada padrão MVC para CNTA300
			ID do ponto "BUTTONBAR" - Para adicionar botões na barra de ferramentas
			ID do ponto "MODELCOMMITNTTS" - Após gravar, fora da transação
			ID do ponto "FORMPRE" - Antes de exibir o formulário
/*/
User Function CNTA300()
    Local aParam		:= PARAMIXB
    Local oObj 			:= ""
    Local cIdPonto 		:= ""
    Local cIdModel 		:= ""
    Local lIsGrid 		:= .F.
    Local cIdCampo 		:= ""
	Local aArea			:= FWGetArea()
	Local lRet			:= .T.
	Local aRotAdic		:= {}

    If aParam <> NIL

        oObj 		:= aParam[1]
        cIdPonto 	:= aParam[2]
        cIdModel 	:= aParam[3]
        cIdCampo 	:= If(Len(aParam)>5, aParam[6],"")
        lIsGrid 	:= (Len(aParam) > 3)

		If cIdPonto == "MODELVLDACTIVE"
			//GAP 131 - Numeração do Contrato unificada - Altera inicilaizador padrão
			lRet := U_F0113101("CNTA300", oObj)
		ElseIf cIdPonto == "MODELCANCEL"
			//GAP 131 - Numeração do contrato unificada - Libera semaforo
			U_F0113103("CNTA300")
        // Ponto de entrada BUTTONBAR para adicionar botões na barra de ferramentas
        ElseIf cIdPonto == "BUTTONBAR"			
			// Adiciona botões customizados na barra de ferramentas
			// Formato: {Título, Ícone, CodeBlock, Tooltip}
			
			aAdd(aRotAdic, {"Audit Trail Itens CTR",    "S4WB011N", {|| U_F0175301()}, "Audit Trail CNB"})
			aAdd(aRotAdic, {"Audit Trail Itens CTR",    "U_F0175301()",0,4,0, Nil})
			aAdd(aRotAdic, {"Audit Trail Fornecedor",   "S4WB011N", {|| U_F0175302()}, "Audit Trail CNC"})
			aAdd(aRotAdic, {"Audit Trail Planilha",     "S4WB011N", {|| U_F0175303()}, "Audit Trail CNA"})			
			aAdd(aRotAdic, {"Audit Trail Itens Rateio", "S4WB011N", {|| U_F0175304()}, "Audit Trail CNZ"})	
			aAdd(aRotAdic, {"Exportar estrutura de importação excel", "S4WB011N", {|| U_ZCOMF358()}, "Exportar estrutura de importação excel"})					
			//Inclusão ou aditivo ou renovação
			If FwIsInCallStack("CN300INCOM") .Or. FwIsInCallStack("CN300RADIT") .Or. FwIsInCallStack("CN300RRENO")
				aAdd(aRotAdic, {"Importar itens", "S4WB011N", {|| U_ZCOMF359()}, "Importar itens"})
			EndIf
			
			// Retorna o array com os botões adicionais
			lRet := aRotAdic

		ElseIf cIdPonto == "MODELCOMMITNTTS"
			
			If Findfunction("u_F0240701") // Chamado 407
				
				lRet := u_F0240701()
			EndIf

			If Findfunction("u_F0261601") // Chamado 616
				
				lRet := u_F0261601()
			EndIf
			U_F0113103("CNTA300")

			// ID60 - Aplica CN9_SITUAC='05' e restaura CN9_APROV (deve ser o ultimo)
			If FindFunction("U_F010601B")
				U_F010601B()
			EndIf

			// ID60 - Copia para a revisao atual as alcadas (SCR) da revisao
			// anterior, com o mesmo status, quando CNB_VLUNIT ou CNA_VLTOT
			// foi alterado (ver VALIDAR em F0106013)
			If FindFunction("U_F0106013")
				U_F0106013()
			EndIf

			/*
			+-----------------------------------------------+
			| Denis Rodrigues - 29/07/2026 - Chamado 000788 |
			| Grava o código do usuário que alterou o       |
			| contrato para posterior envio de notificação  |
			| de aprovação                                  |
			+-----------------------------------------------+
			+-----------------------------------------------+
			| Saulo Colpa - 01/09/2026 - MIT031 ID125       |
			| A gravação passou a ser condicionada. A       |
			| aprovação e a rejeição também transitam por   |
			| este commit e sobrescreviam o campo com o     |
			| usuário aprovador. A regra está na U_F0112508 |
			+-----------------------------------------------+*/
			If FindFunction("U_F0112508")
				U_F0112508(oObj)
			EndIf

			

		ElseIf cIdPonto == "FORMLINEPOS"
			If cIdModel == "CNBDETAIL"
				lRet := .T.
				U_F0161501(oObj)
				//Gap ID051  
				If FindFunction("U_F0105105")
					U_F0105105(@oObj)
				EndIf
				If FindFunction("U_F0105102")
					lRet := U_F0105102(oObj:GetValue("CNB_PRODUT"), oObj:GetValue("CNB_XTPSC"))
				Endif
				//Gap ID051

				//ID 237 - Edson Bella - TOTVS 04/09/2026
				//MIT031 ID244 - 13/11/2026 - exceção do CMV_TESINT e códigos pela U_F0124401
				If !U_F0124401("FILEXC", AllTrim(xFilial()))
					/*
					+-----------------------------------------------+
					| Traz o campo SC1->C1_XMOVEST para CNB_XMOVES  |
					| no momento da importação de    				|
					| Compra para o item do contrato - ID 237   	|
					| Edson Bella 12/08/26							|
					+-----------------------------------------------+*/
					If !Empty(oObj:GetValue("CNB_NUMSC")) .And. !Empty(oObj:GetValue("CNB_ITEMSC"))
						SC1->(DbSetOrder(1)) //C1_FILIAL+C1_NUM+C1_ITEM
						If SC1->(DbSeek(xFilial("SC1") + oObj:GetValue("CNB_NUMSC") + oObj:GetValue("CNB_ITEMSC")))
							oObj:SetValue("CNB_XMOVES", SC1->C1_XMOVEST)
						EndIf
					EndIf

					/*
					+-----------------------------------------------+
					| Não permite avançar a linha do Contrato       |
					| quando o item for de Uso e Consumo            |
					| (CNB_XTPSC = "2" ou "5") e o Gera Estoque     |
					| (CNB_XMOVES) não estiver preenchido 			|
					|  ID 237 - Edson Bella - TOTVS 17/08/2026      |
					|  MIT031 ID244 - 13/11/2026 - era o "4"        |
					+-----------------------------------------------+*/

					If lRet .And. U_F0124401("GERAEST", oObj:GetValue("CNB_XTPSC")) .And. Empty(oObj:GetValue("CNB_XMOVES"))
						lRet := .F.
						Help(Nil, Nil, "Gera Estoque", Nil, "Gera Estoque não informado para a classificação " + AllTrim(oObj:GetValue("CNB_XTPSC")) +;
							" - " + U_F0124401("DESCR", oObj:GetValue("CNB_XTPSC")), 1, 0, Nil, Nil, Nil, Nil, Nil,;
							{"Informar Gera Estoque."})
					EndIf

				EndIf

				lRet := lRet .And. IIf(FindFunction("U_F0122614"), U_F0122614("CNB", 1), .T.)
				/*
				+-----------------------------------------------+
				| Traz o campo SC1->C1_XDESATV para CNB_XDESAT  |
				| no momento da importação de    				|
				| Compra para o item do contrato - ID 237   	|
				| Edson Bella 18/08/26							|         
				+-----------------------------------------------+*/
				
				If !Empty(oObj:GetValue("CNB_NUMSC")) .And. !Empty(oObj:GetValue("CNB_ITEMSC"))
					SC1->(DbSetOrder(1)) //C1_FILIAL+C1_NUM+C1_ITEM
					If SC1->(DbSeek(xFilial("SC1") + oObj:GetValue("CNB_NUMSC") + oObj:GetValue("CNB_ITEMSC")))
						oObj:SetValue("CNB_XDESAT", SC1->C1_XDESATV)
					EndIf
				EndIf
				
				/*
				+-----------------------------------------------+
				| Não permite avançar a linha do Contrato       |
				| quando o item for de Ativo                    |
				| (CNB_XTPSC = "1") e o Cont. Unitar            |
				| (CNB_XDESAT) não estiver preenchido 			|
				|  ID 237 - Edson Bella - TOTVS 18/08/2026      |
				|  MIT031 ID244 - código pela U_F0124401        |
				+-----------------------------------------------+*/

				If lRet .And. U_F0124401("CONTUNIT", oObj:GetValue("CNB_XTPSC")) .And. Empty(oObj:GetValue("CNB_XDESAT"))
					lRet := .F.
					Help(Nil, Nil, "Cont. Unitar", Nil, "Cont. Unitar não informado quando Ativo Fixo", 1, 0, Nil, Nil, Nil, Nil, Nil,;
						{"Informar Cont. Unitar"})
				EndIf

				//MIT031 ID244 - Ordem Interna = Item Contábil (CNB_ITEMCT), obrigatória nas classificações 1 a 4 (U_F0124401)
				If lRet
					lRet := U_F0124401("VALIDOI", oObj:GetValue("CNB_XTPSC"), "CNB",;
						IIf(oObj:GetStruct():HasField("CNB_ITEMCT"), oObj:GetValue("CNB_ITEMCT"), Nil))
				EndIf

			EndIf
		ElseIf cIdPonto == "MODELPOS"
			lRet := lRet .And. IIf(FindFunction("U_F0122614"), U_F0122614("CNB", 2), .T.)
		EndIf
	EndIf
	
	FWRestArea( aArea )

Return(lRet)
