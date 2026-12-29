#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*
========================================================================================================================================
Programa.:              ATFA012
Autor....:              Gilvan Reis
Data.....:              29/05/25
Descricao / Objetivo:   executado logo após o commit do model, permitindo realizar operações 
                        adicionais ou validar o estado final dos dados após a execução de uma transação específica. 
                        Esse ponto possibilita a inclusão de regras de negócios ou validações customizadas que devam ocorrer 
                        após a confirmação definitiva das alterações no modelo. Quando o retorno for .F. os dados não serão gravados.
Doc. Origem:
Solicitante:            CAOA Montadora de Veiculos
Uso......:              CAOA Montadora de Veiculos            
========================================================================================================================================
*/
User Function ATFA012()

	Local aParam		As Array 			
	Local oObj      	As Object		
	Local xRet			As Logical			
	Local cIdPonto  	As Character	
	Local _Doc			As Character	
	Local _Serie    	As Character	
	Local _Forn     	As Character	
	Local _loja     	As Character	
	Local _Prod     	As Character	
	Local _Item     	As Character	

	aParam		:= PARAMIXB
	oObj      	:= NIL
	xRet		:= .T.
	cIdPonto  	:= ''
	_Doc		:= '' 
	_Serie    	:= ''
	_Forn     	:= ''
	_loja     	:= ''
	_Prod     	:= ''
	_Item     	:= ''

	If aParam <> NIL
		
		oObj     := aParam[1]
		cIdPonto := aParam[2]

		If cIdPonto == 'MODELVLDACTIVE'
			//Bloqueia campos SN1
			If FindFunction("U_F0160801") .AND. (FWIsInCallStack("ATFA240") .or. FWIsInCallStack("ATFA012"))
                U_F0160801(oObj)
				oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_SLBMCON" , MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".T."))
			EndIf
		EndIf

		//ID029 - Classificacao de ativo de forma automatica - RRD - 22/04/2026
		//MIT031 ID245 - 19/11/2026 - vale tambem para a classificacao automatica dos bens componentes (U_F0124501)
		If cIdPonto == 'FORMPRE'
			If oObj:GetOperation() == 4 .And. aParam[3] == "SN3DETAIL"
				If aParam[6] == "N3_CCONTAB" .And. aparam[5] == "CANSETVALUE"
					If Type("cN3CCONTAB") == "C" .And. (FwIsInCallStack("U_F02ATF12") .Or. FwIsInCallStack("U_F0124501"))
						oObj:LoadValue("N3_CCONTAB",cN3CCONTAB)
					EndIf
				EndIf
			EndIf
		EndIf

		If cIdPonto == 'MODELPOS'
			//Melhoria na passagem de variáveis para a função U_F0100501, 
			//garantindo que os campos necessários sejam corretamente atribuídos 
			//antes da chamada da função. - RRD - 16/10/2026 - ID245

			_Doc		:= oObj:GetValue('SN1MASTER',"N1_NFISCAL")
			_Serie		:= oObj:GetValue('SN1MASTER',"N1_NSERIE")
			_Forn 		:= oObj:GetValue('SN1MASTER',"N1_FORNEC")
			_loja 		:= oObj:GetValue('SN1MASTER',"N1_LOJA")
			_Prod 		:= oObj:GetValue('SN1MASTER',"N1_PRODUTO")
			_Item 		:= oObj:GetValue('SN1MASTER',"N1_NFITEM")

			//Grava campos SN1 de acordo com cofig de TES	
			If FindFunction( "U_F0100501") .AND. (FWIsInCallStack("ATFA240") .OR. FWIsInCallStack("ATFA012"))
                U_F0100501(_Doc, _Serie, _Forn, _loja, _Prod, _Item, oObj)
			EndIf	

		EndIf
	EndIf
 
Return xRet
