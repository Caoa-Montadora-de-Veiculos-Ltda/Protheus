#Include "Totvs.CH"
#Include "Protheus.ch"

/*
=====================================================================================
Programa.:              ZFATF014
Autor....:              CAOA - Evandro A Mariano dos Santos 
Data.....:              28/07/2022
Descricao / Objetivo:   Ajusta os limites de Credito
Doc. Origem:            
Solicitante:            Faturamento/Pecas
Uso......:              V.03
Obs......:              
@history    DAC Denilso - 06/04/2023	        
            GRUPO CAOA GAP FIN108 - Revitalização Credito [ Montadora ]
            Unificação Peças com Montadora
			DAC Denilso - 19/10/20256
			GAP758 - Melhoria Limite de Credito a vista
=====================================================================================
*/

User Function ZFATF014(_cCliFat, _cTpCred, _cLoja, _lZera, _cStatusFil)
Local _lRet 		:= .T. 
Local oController 	:= ProcessaLCCliente():New()

Default _cCliFat	:= "" 
Default _cTpCred	:= "" 
Default _cLoja		:= "" 
Default _lZera		:= .F. 
Default _cStatusFil	:= ""

	_lRet :=  oController:Execute(_cCliFat, _cTpCred, _cLoja, _cStatusFil, _lZera)

Return _lRet
